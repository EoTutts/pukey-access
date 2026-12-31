return function(api)
    local call, field, valid = api.call, api.field, api.valid
    local settings = {}
    local name = "Pukey Access"
    local languages = { "game", "pt", "en", "es", "es-419", "fr", "tr", "de", "it", "pl", "ru", "ja", "ko", "th", "zh-CN", "zh-TW" }
    local path = (os.getenv("LOCALAPPDATA") or api.directory) .. "/PukeyAccess.ini"
    local bindingsPath = (os.getenv("LOCALAPPDATA") or api.directory) .. "/PukeyAccess-keys.ini"
    local controls = {
        { "help", "F1", "Ajuda contextual", "Contextual help" },
        { "repeat", "F2", "Repetir ação", "Repeat action" },
        { "status", "T", "Ler turno e placar", "Read turn and score" },
        { "hand", "M", "Abrir status ou mão", "Open status or hand" },
        { "drinks", "B", "Ler bebidas", "Read drinks" },
        { "coins", "C", "Ler moedas", "Read coins" },
        { "previous", "U", "Objeto anterior", "Previous object" },
        { "next", "I", "Próximo objeto", "Next object" },
        { "navigate", "P", "Autonavegação", "Auto-navigation" },
        { "face", "F5", "Mirar no alvo", "Face target" },
        { "interact", "E", "Interagir com alvo", "Interact with target" },
        { "left", "J", "Girar câmera à esquerda", "Turn camera left" },
        { "right", "L", "Girar câmera à direita", "Turn camera right" },
        { "historyPrevious", "Comma", "Fala anterior no histórico", "Previous dialogue in history" },
        { "historyNext", "Period", "Próxima fala no histórico", "Next dialogue in history" },
        { "nextTab", "Tab", "Próxima aba", "Next settings tab" },
        { "previousTab", "Shift+Tab", "Aba anterior", "Previous settings tab" },
        { "sliderUp", "Page Up", "Aumentar valor", "Increase slider value" },
        { "sliderDown", "Page Down", "Diminuir valor", "Decrease slider value" },
    }
    local keyValues, keyOrder = {}, {}
    local function addKey(label, value)
        keyValues[label] = value
        keyOrder[#keyOrder + 1] = label
    end
    for value = 65, 90 do addKey(string.char(value), value) end
    for value = 48, 57 do addKey(string.char(value), value) end
    for index = 1, 12 do addKey("F" .. index, 111 + index) end
    for index = 0, 9 do addKey("Num" .. index, 96 + index) end
    addKey("Comma", 188)
    addKey("Period", 190)
    addKey("Minus", 189)
    addKey("Plus", 187)
    addKey("Slash", 191)
    addKey("Semicolon", 186)
    addKey("Quote", 222)
    addKey("Backslash", 220)
    addKey("Left bracket", 219)
    addKey("Right bracket", 221)
    addKey("Tab", 9)
    addKey("Page Up", 33)
    addKey("Page Down", 34)
    local modifiers = { { "", {} }, { "Ctrl+", { ModifierKey.CONTROL } },
        { "Shift+", { ModifierKey.SHIFT } }, { "Ctrl+Shift+", { ModifierKey.CONTROL, ModifierKey.SHIFT } },
        { "Alt+", { ModifierKey.ALT } } }
    local bindings, allowed = {}, {}
    for _, modifier in ipairs(modifiers) do
        for _, key in ipairs(keyOrder) do
            local shortcut = modifier[1] .. key
            if shortcut ~= "Alt+F4" and shortcut ~= "Alt+Tab" then allowed[shortcut] = true end
        end
    end
    for _, control in ipairs(controls) do bindings[control[1]] = control[2] end
    local savedBindings = io.open(bindingsPath, "r")
    if savedBindings then
        local loaded = {}
        for line in savedBindings:lines() do
            local id, key = line:match("^([%w]+)=(.+)%s*$")
            if bindings[id] and allowed[key] then loaded[id] = key end
        end
        savedBindings:close()
        -- Keep existing custom shortcuts when migrating to new actions. Reserve the new
        -- history defaults if the old configuration did not contain history bindings.
        local seen = {}
        for _, id in ipairs({ "historyPrevious", "historyNext" }) do
            if not loaded[id] then seen[bindings[id]] = id end
        end
        for _, control in ipairs(controls) do
            local id, key = control[1], loaded[control[1]]
            if key and (not seen[key] or seen[key] == id) then
                bindings[id], seen[key] = key, id
            end
        end
        for _, control in ipairs(controls) do
            local id = control[1]
            if seen[bindings[id]] ~= id then
                local key = control[2]
                if seen[key] then
                    for _, candidate in ipairs(keyOrder) do
                        if not seen[candidate] then key = candidate; break end
                    end
                end
                bindings[id], seen[key] = key, id
            end
        end
    end
    local language, subtitles, detailed, checkOnStartup = 1, true, false, true
    local page, attempted
    local hiddenCaptions = {}
    local hooks, activate = {}, nil
    local modal, check, approvedUpdate, approvedAt, startupStarted, startupControls
    local checkCounter = 0

    local file = io.open(path, "r")
    if file then
        for line in file:lines() do
            local key, value = line:match("^([a-z]+)=([%w%-]+)%s*$")
            if key == "language" then
                for i, code in ipairs(languages) do
                    if code == value then language = i; break end
                end
            elseif key == "subtitles" and (value == "0" or value == "1") then
                subtitles = value == "1"
            elseif key == "verbosity" and (value == "short" or value == "detailed") then
                detailed = value == "detailed"
            elseif key == "checkonstartup" and (value == "0" or value == "1") then
                checkOnStartup = value == "1"
            end
        end
        file:close()
    end

    local controlTexts = {
        "Contextual help", "Repeat action", "Read turn and score", "Open status or hand", "Read drinks", "Read coins",
        "Previous object", "Next object", "Auto-navigation", "Face target", "Interact with target", "Turn camera left", "Turn camera right",
        "Remap controls",
        "Reset to defaults", "Press a new key", "Press a new key. Escape cancels.", "Controls reset to defaults.", "Remapping canceled.",
        "Reserved key. Choose another key.", "That key is already in use. Choose another.", "Control changed to %s.",
    }
    local controlTranslations = {
        es = "Ayuda contextual|Repetir acción|Leer turno y marcador|Abrir estado o mano|Leer bebidas|Leer monedas|Objeto anterior|Objeto siguiente|Navegación automática|Mirar al objetivo|Interactuar con el objetivo|Girar cámara a la izquierda|Girar cámara a la derecha|Reasignar controles|Restablecer valores predeterminados|Pulsa una nueva tecla|Pulsa una nueva tecla. Escape cancela.|Controles restablecidos.|Reasignación cancelada.|Tecla reservada. Elige otra.|Esa tecla ya está en uso. Elige otra.|Control cambiado a %s.",
        fr = "Aide contextuelle|Répéter l’action|Lire le tour et le score|Ouvrir le statut ou la main|Lire les boissons|Lire les pièces|Objet précédent|Objet suivant|Navigation automatique|Faire face à la cible|Interagir avec la cible|Tourner la caméra à gauche|Tourner la caméra à droite|Réattribuer les commandes|Rétablir les commandes par défaut|Appuyez sur une nouvelle touche|Appuyez sur une nouvelle touche. Échap annule.|Commandes réinitialisées.|Réattribution annulée.|Touche réservée. Choisissez-en une autre.|Cette touche est déjà utilisée. Choisissez-en une autre.|Commande modifiée en %s.",
        tr = "Bağlamsal yardım|Eylemi tekrarla|Turu ve skoru oku|Durumu veya eli aç|İçecekleri oku|Jetonları oku|Önceki nesne|Sonraki nesne|Otomatik gezinme|Hedefe dön|Hedefle etkileşime gir|Kamerayı sola çevir|Kamerayı sağa çevir|Tuşları yeniden ata|Varsayılanları geri yükle|Yeni bir tuşa basın|Yeni bir tuşa basın. Escape iptal eder.|Tuşlar varsayılana sıfırlandı.|Yeniden atama iptal edildi.|Ayrılmış tuş. Başka bir tuş seçin.|Bu tuş zaten kullanımda. Başka bir tuş seçin.|Tuş %s olarak değiştirildi.",
        de = "Kontexthilfe|Aktion wiederholen|Zug und Punktestand lesen|Status oder Hand öffnen|Getränke lesen|Münzen lesen|Vorheriges Objekt|Nächstes Objekt|Automatische Navigation|Zum Ziel ausrichten|Mit Ziel interagieren|Kamera nach links drehen|Kamera nach rechts drehen|Steuerung neu belegen|Standard wiederherstellen|Neue Taste drücken|Neue Taste drücken. Escape bricht ab.|Standardbelegung wiederhergestellt.|Neubelegung abgebrochen.|Reservierte Taste. Andere Taste wählen.|Diese Taste wird bereits verwendet. Andere Taste wählen.|Taste geändert auf %s.",
        it = "Aiuto contestuale|Ripeti azione|Leggi turno e punteggio|Apri stato o mano|Leggi bevande|Leggi monete|Oggetto precedente|Oggetto successivo|Navigazione automatica|Guarda il bersaglio|Interagisci con il bersaglio|Ruota visuale a sinistra|Ruota visuale a destra|Riassegna comandi|Ripristina impostazioni predefinite|Premi un nuovo tasto|Premi un nuovo tasto. Escape annulla.|Comandi ripristinati.|Riassegnazione annullata.|Tasto riservato. Scegline un altro.|Tasto già in uso. Scegline un altro.|Comando modificato in %s.",
        pl = "Pomoc kontekstowa|Powtórz akcję|Odczytaj turę i wynik|Otwórz stan lub rękę|Odczytaj napoje|Odczytaj monety|Poprzedni obiekt|Następny obiekt|Automatyczna nawigacja|Skieruj się na cel|Interakcja z celem|Obróć kamerę w lewo|Obróć kamerę w prawo|Zmień klawisze sterowania|Przywróć domyślne|Naciśnij nowy klawisz|Naciśnij nowy klawisz. Escape anuluje.|Przywrócono domyślne sterowanie.|Anulowano zmianę.|Klawisz zarezerwowany. Wybierz inny.|Ten klawisz jest już używany. Wybierz inny.|Zmieniono klawisz na %s.",
        ru = "Контекстная помощь|Повтор действия|Прочитать ход и счёт|Открыть статус или руку|Прочитать напитки|Прочитать монеты|Предыдущий объект|Следующий объект|Автонавигация|Повернуться к цели|Взаимодействовать с целью|Повернуть камеру влево|Повернуть камеру вправо|Переназначить управление|Восстановить по умолчанию|Нажмите новую клавишу|Нажмите новую клавишу. Escape отменяет.|Управление сброшено.|Переназначение отменено.|Зарезервированная клавиша. Выберите другую.|Клавиша уже используется. Выберите другую.|Клавиша изменена на %s.",
        ja = "状況別ヘルプ|操作を繰り返す|ターンとスコアを読む|状態または手札を開く|飲み物を読む|コインを読む|前の対象|次の対象|自動移動|対象を向く|対象を調べる|カメラを左に回す|カメラを右に回す|キー割り当てを変更|初期設定に戻す|新しいキーを押してください|新しいキーを押してください。Escape でキャンセル。|キー設定を初期化しました。|変更をキャンセルしました。|予約済みのキーです。別のキーを選んでください。|このキーは使用中です。別のキーを選んでください。|キーを %s に変更しました。",
        ko = "상황별 도움말|행동 반복|턴과 점수 읽기|상태 또는 손패 열기|음료 읽기|코인 읽기|이전 물체|다음 물체|자동 이동|대상 바라보기|대상과 상호작용|카메라 왼쪽 회전|카메라 오른쪽 회전|조작 키 변경|기본값 복원|새 키를 누르세요|새 키를 누르세요. Escape로 취소합니다.|조작 키가 초기화되었습니다.|키 변경을 취소했습니다.|예약된 키입니다. 다른 키를 선택하세요.|이미 사용 중인 키입니다. 다른 키를 선택하세요.|조작 키가 %s로 변경되었습니다.",
        th = "ความช่วยเหลือตามบริบท|ทำซ้ำการกระทำ|อ่านเทิร์นและคะแนน|เปิดสถานะหรือไพ่ในมือ|อ่านเครื่องดื่ม|อ่านเหรียญ|วัตถุก่อนหน้า|วัตถุถัดไป|นำทางอัตโนมัติ|หันหน้าไปยังเป้าหมาย|โต้ตอบกับเป้าหมาย|หมุนกล้องไปทางซ้าย|หมุนกล้องไปทางขวา|เปลี่ยนปุ่มควบคุม|คืนค่าเริ่มต้น|กดปุ่มใหม่|กดปุ่มใหม่ กด Escape เพื่อยกเลิก|คืนค่าปุ่มควบคุมแล้ว|ยกเลิกการเปลี่ยนปุ่มแล้ว|ปุ่มสงวนไว้ เลือกปุ่มอื่น|ปุ่มนี้ถูกใช้อยู่ เลือกปุ่มอื่น|เปลี่ยนปุ่มเป็น %s แล้ว",
        ["zh-CN"] = "上下文帮助|重复当前操作|朗读回合和比分|打开状态或手牌|朗读酒水|朗读金币|上一个物体|下一个物体|自动导航|朝向目标|与目标互动|向左旋转视角|向右旋转视角|重新映射按键|恢复默认设置|按下新按键|按下新按键。Escape 取消。|已恢复默认按键。|已取消重新映射。|保留按键，请选择其他按键。|该按键已被使用，请选择其他按键。|按键已更改为 %s。",
        ["zh-TW"] = "情境說明|重複目前操作|朗讀回合和比分|開啟狀態或手牌|朗讀酒水|朗讀金幣|上一個物件|下一個物件|自動導航|朝向目標|與目標互動|向左旋轉視角|向右旋轉視角|重新設定按鍵|恢復預設值|按下新按鍵|按下新按鍵。Escape 取消。|已恢復預設按鍵。|已取消重新設定。|保留按鍵，請選擇其他按鍵。|該按鍵已被使用，請選擇其他按鍵。|按鍵已變更為 %s。",
    }
    local controlLocale = {}
    for code, translations in pairs(controlTranslations) do
        local entries, index = {}, 1
        for entry in translations:gmatch("[^|]+") do entries[controlTexts[index]] = entry; index = index + 1 end
        controlLocale[code] = entries
    end
    local extraControlTexts = { "Next settings tab", "Previous settings tab", "Increase slider value", "Decrease slider value", "Menu navigation help" }
    local extraControlTranslations = {
        es = { "Siguiente pestaña", "Pestaña anterior", "Aumentar valor", "Disminuir valor", "Usa las flechas y Enter en los menús. Escape vuelve atrás. Durante la exploración, arriba y abajo permiten caminar; izquierda y derecha giran la cámara." },
        fr = { "Onglet suivant", "Onglet précédent", "Augmenter la valeur", "Diminuer la valeur", "Utilisez les flèches et Entrée dans les menus. Échap revient en arrière. En exploration, haut et bas permettent de marcher, gauche et droite tournent la caméra." },
        tr = { "Sonraki sekme", "Önceki sekme", "Değeri artır", "Değeri azalt", "Menülerde okları ve Enter tuşunu kullanın. Escape geri döner. Keşifte yukarı ve aşağı yürür, sol ve sağ kamerayı çevirir." },
        de = { "Nächste Registerkarte", "Vorherige Registerkarte", "Wert erhöhen", "Wert verringern", "Verwende in Menüs die Pfeiltasten und Enter. Escape geht zurück. Beim Erkunden bewegen dich Hoch und Runter, Links und Rechts drehen die Kamera." },
        it = { "Scheda successiva", "Scheda precedente", "Aumenta valore", "Diminuisci valore", "Nei menu usa le frecce e Invio. Escape torna indietro. In esplorazione, su e giù fanno camminare, sinistra e destra ruotano la visuale." },
        pl = { "Następna karta", "Poprzednia karta", "Zwiększ wartość", "Zmniejsz wartość", "W menu używaj strzałek i Enter. Escape wraca. Podczas eksploracji góra i dół pozwalają chodzić, lewo i prawo obracają kamerę." },
        ru = { "Следующая вкладка", "Предыдущая вкладка", "Увеличить значение", "Уменьшить значение", "В меню используйте стрелки и Enter. Escape возвращает назад. При исследовании вверх и вниз перемещают персонажа, влево и вправо поворачивают камеру." },
        ja = { "次のタブ", "前のタブ", "値を増やす", "値を減らす", "メニューでは矢印キーと Enter を使います。Escape で戻ります。探索中は上下キーで移動し、左右キーで視点を回転します。" },
        ko = { "다음 탭", "이전 탭", "값 늘리기", "값 줄이기", "메뉴에서는 화살표와 Enter를 사용하세요. Escape는 돌아갑니다. 탐색 중 위아래 화살표로 걷고 좌우 화살표로 카메라를 돌립니다." },
        th = { "แท็บถัดไป", "แท็บก่อนหน้า", "เพิ่มค่า", "ลดค่า", "ใช้ลูกศรและ Enter ในเมนู กด Escape เพื่อย้อนกลับ เมื่อสำรวจใช้ขึ้นลงเพื่อเดินและซ้ายขวาเพื่อหมุนกล้อง" },
        ["zh-CN"] = { "下一标签页", "上一标签页", "增加参数值", "减少参数值", "在菜单中使用方向键和 Enter。Escape 返回。探索时，上下方向键移动，左右方向键旋转视角。" },
        ["zh-TW"] = { "下一分頁", "上一分頁", "增加數值", "減少數值", "在選單中使用方向鍵和 Enter。Escape 返回。探索時，上下方向鍵移動，左右方向鍵旋轉視角。" },
    }
    for code, entries in pairs(extraControlTranslations) do
        for index, value in ipairs(entries) do controlLocale[code][extraControlTexts[index]] = value end
    end
    local historyTexts = { "Previous dialogue in history", "Next dialogue in history", "Comma (,)", "Period (.)", "No dialogue in history.", "Beginning of dialogue history.", "End of dialogue history." }
    local historyTranslations = {
        es = { "Diálogo anterior del historial", "Diálogo siguiente del historial", "Coma (,)", "Punto (.)", "No hay diálogos en el historial.", "Inicio del historial de diálogos.", "Fin del historial de diálogos." },
        fr = { "Dialogue précédent dans l’historique", "Dialogue suivant dans l’historique", "Virgule (,)", "Point (.)", "Aucun dialogue dans l’historique.", "Début de l’historique des dialogues.", "Fin de l’historique des dialogues." },
        tr = { "Geçmişteki önceki diyalog", "Geçmişteki sonraki diyalog", "Virgül (,)", "Nokta (.)", "Geçmişte diyalog yok.", "Diyalog geçmişinin başı.", "Diyalog geçmişinin sonu." },
        de = { "Vorheriger Dialog im Verlauf", "Nächster Dialog im Verlauf", "Komma (,)", "Punkt (.)", "Keine Dialoge im Verlauf.", "Anfang des Dialogverlaufs.", "Ende des Dialogverlaufs." },
        it = { "Dialogo precedente nella cronologia", "Dialogo successivo nella cronologia", "Virgola (,)", "Punto (.)", "Nessun dialogo nella cronologia.", "Inizio della cronologia dei dialoghi.", "Fine della cronologia dei dialoghi." },
        pl = { "Poprzedni dialog w historii", "Następny dialog w historii", "Przecinek (,)", "Kropka (.)", "Brak dialogów w historii.", "Początek historii dialogów.", "Koniec historii dialogów." },
        ru = { "Предыдущая реплика в истории", "Следующая реплика в истории", "Запятая (,)", "Точка (.)", "В истории нет реплик.", "Начало истории диалогов.", "Конец истории диалогов." },
        ja = { "会話履歴の前の台詞", "会話履歴の次の台詞", "コンマ (,)", "ピリオド (.)", "会話履歴はありません。", "会話履歴の先頭です。", "会話履歴の末尾です。" },
        ko = { "대화 기록의 이전 대사", "대화 기록의 다음 대사", "쉼표 (,)", "마침표 (.)", "대화 기록이 없습니다.", "대화 기록의 처음입니다.", "대화 기록의 끝입니다." },
        th = { "บทสนทนาก่อนหน้าในประวัติ", "บทสนทนาถัดไปในประวัติ", "จุลภาค (,)", "จุด (.)", "ไม่มีบทสนทนาในประวัติ", "ต้นประวัติของบทสนทนา", "ท้ายประวัติของบทสนทนา" },
        ["zh-CN"] = { "历史中的上一句对话", "历史中的下一句对话", "逗号 (,)", "句号 (.)", "没有对话记录。", "对话历史开头。", "对话历史末尾。" },
        ["zh-TW"] = { "歷史中的上一句對話", "歷史中的下一句對話", "逗號 (,)", "句號 (.)", "沒有對話記錄。", "對話歷史開頭。", "對話歷史末尾。" },
    }
    for code, entries in pairs(historyTranslations) do
        for index, value in ipairs(entries) do controlLocale[code][historyTexts[index]] = value end
    end
    controlLocale["es-419"] = controlLocale.es
    local function phrase(pt, en)
        local locale = controlLocale[api.language()]
        return locale and locale[en] or api.phrase(pt, en)
    end

    local function keyLabel(key)
        key = key:gsub("Comma$", function() return phrase("Vírgula (,)", "Comma (,)") end)
        return (key:gsub("Period$", function() return phrase("Ponto (.)", "Period (.)") end))
    end

    function settings.historyMessage(boundary)
        if boundary == "empty" then return phrase("Nenhuma fala no histórico.", "No dialogue in history.") end
        if boundary == "start" then return phrase("Início do histórico de falas.", "Beginning of dialogue history.") end
        return phrase("Fim do histórico de falas.", "End of dialogue history.")
    end

    function settings.historyHelp()
        return keyLabel(bindings.historyPrevious) .. ": " .. phrase("Fala anterior no histórico", "Previous dialogue in history")
            .. ". " .. keyLabel(bindings.historyNext) .. ": " .. phrase("Próxima fala no histórico", "Next dialogue in history")
    end

    function settings.bindings()
        return bindings, controls, keyValues, keyOrder, modifiers, allowed
    end

    function settings.keyHints(message)
        -- Replace tokens in one pass so swapping shortcuts cannot replace a new key twice.
        local replacements = {}
        for _, control in ipairs(controls) do
            local default = control[2]:match("[^+]+$")
            if not control[2]:find("+", 1, true) and bindings[control[1]] ~= control[2] then
                replacements[default] = bindings[control[1]]
            end
        end
        return (message:gsub("%f[%w][A-Z][0-9]*%f[^%w]", function(key) return replacements[key] or key end))
    end

    local function saveBindings(nextBindings)
        local config = io.open(bindingsPath, "w")
        local saved = config ~= nil
        if config then
            for _, control in ipairs(controls) do
                if not config:write(control[1], "=", nextBindings[control[1]], "\n") then saved = false end
            end
            if not config:close() then saved = false end
        end
        if not saved then
            api.send("review", phrase("Não foi possível salvar as preferências do mod.", "Could not save mod preferences."))
            return false
        end
        bindings = nextBindings
        return true
    end

    function settings.language()
        return languages[language]
    end

    function settings.subtitlesEnabled()
        return subtitles
    end

    function settings.detailed()
        return detailed
    end

    local function setText(widget, value)
        if valid(widget) and api.text(call(widget, "GetText")) ~= value then
            call(widget, "SetText", FText(value))
        end
    end

    local function namedChild(root, childName)
        local found
        api.walk(root, { remaining = 260 }, function(widget)
            if api.name(widget) == childName then found = widget end
            if found then return false end
        end)
        return found
    end

    local function copySlot(slot, source)
        call(slot, "SetPadding", field(source, "Padding"))
        call(slot, "SetHorizontalAlignment", field(source, "HorizontalAlignment"))
        call(slot, "SetVerticalAlignment", field(source, "VerticalAlignment"))
        local size = field(source, "Size")
        if size and type(api.safe(function() return size.Value end)) == "number" then
            call(slot, "SetSize", size)
        end
    end

    local function languageNames()
        return { phrase("Mesmo do jogo", "Same as game"), "Português (Brasil)", "English", "Español (España)",
            "Español (Latinoamérica)", "Français", "Türkçe", "Deutsch", "Italiano", "Polski", "Русский",
            "日本語", "한국어", "ไทย", "简体中文", "繁體中文" }
    end

    local function displayValues()
        if not page then return end
        setText(field(page.rows[1], "NavText"), phrase("Idioma do mod", "Mod language"))
        setText(field(page.rows[1], "ValueText"), languageNames()[language])
        setText(field(page.rows[2], "NavText"), phrase("Legendas", "Subtitles"))
        setText(field(page.rows[2], "ValueText"), subtitles and phrase("Sim", "Yes") or phrase("Não", "No"))
        setText(field(page.rows[3], "NavText"), phrase("Verbosidade", "Verbosity"))
        setText(field(page.rows[3], "ValueText"), detailed and phrase("Detalhado", "Detailed") or phrase("Curto", "Short"))
        setText(field(page.rows[4], "NavText"), phrase("Remapear controles", "Remap controls"))
        setText(field(page.rows[4], "ValueText"), "")
        setText(field(page.rows[5], "NavText"), phrase("Buscar por atualizações ao abrir o jogo", "Check for updates on startup"))
        setText(field(page.rows[5], "ValueText"), checkOnStartup and phrase("Sim", "Yes") or phrase("Não", "No"))
        setText(field(page.rows[6], "NavText"), phrase("Buscar atualizações", "Check for updates"))
        setText(field(page.rows[6], "ValueText"), "")
        setText(field(page.menu, "DescriptionText"),
            phrase("As opções são salvas ao alterar. Legendas controlam o texto e a leitura das falas.",
                "Changes are saved immediately. Subtitles control dialogue text and screen reader speech."))
    end

    local function bindButton(target, button, index, action)
        if not valid(button) then return false end
        -- The native switcher only registered the three original sections. Its
        -- spare no-argument section callbacks can relay the new native buttons.
        local functionName = "OnSectionButtonPressed" .. index
        if not hooks[functionName] then
            local path = "/Script/UINavigation.UINavWidget:" .. functionName
            hooks[functionName] = api.safe(function()
                RegisterHook(path, function() end, function(context)
                    local address = call(context:get(), "GetAddress")
                    local target = modal and modal.address == address and modal or page and page.address == address and page
                    local action = target and target.actions and target.actions[index]
                    if action then action() end
                end)
                return true
            end)
        end
        if not hooks[functionName] then return false end
        return api.safe(function()
            button.OnClicked:Add(target.menu, functionName)
            target.actions[index] = action
            return true
        end) == true
    end

    function settings.ensure(menu)
        local address = call(menu, "GetAddress")
        if not address or not api.isSettings(menu) then return end
        if attempted == address then return end
        attempted, page = address, nil
        local switcher = field(menu, "UINavSwitcher")
        local tabs = field(menu, "UINavSectionsPanel")
        local count = call(switcher, "GetChildrenCount")
        if count ~= 3 or call(tabs, "GetChildrenCount") ~= count then return end
        local firstTab = call(tabs, "GetChildAt", 0)
        local basic = call(switcher, "GetWidgetAtIndex", 0)
        local firstColumn = call(basic, "GetChildAt", 0)
        local secondColumn = call(basic, "GetChildAt", 1)
        local rowTemplate = call(firstColumn, "GetChildAt", 0)
        local player = call(menu, "GetOwningPlayer")
        local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
        local tab = call(library, "Create", menu, call(firstTab, "GetClass"), player)
        local rowClass = call(rowTemplate, "GetClass")
        local rows = {}
        for i = 1, 6 do
            rows[i] = call(library, "Create", menu, rowClass, player)
            if not valid(rows[i]) then
                api.log("Could not create a native Pukey Access settings row.")
                return
            end
        end
        local tree = field(menu, "WidgetTree")
        local horizontal = StaticFindObject("/Script/UMG.HorizontalBox")
        local vertical = StaticFindObject("/Script/UMG.VerticalBox")
        if not (valid(tab) and valid(tree) and valid(horizontal) and valid(vertical) and valid(rowTemplate)) then
            api.log("Could not create the native Pukey Access settings controls.")
            return
        end
        local panel = StaticConstructObject(horizontal, tree)
        local options = StaticConstructObject(vertical, tree)
        local space = StaticConstructObject(vertical, tree)
        if not (valid(panel) and valid(options) and valid(space)) then return end
        copySlot(call(panel, "AddChildToHorizontalBox", options), field(firstColumn, "Slot"))
        copySlot(call(panel, "AddChildToHorizontalBox", space), field(secondColumn, "Slot"))
        for _, row in ipairs(rows) do
            copySlot(call(options, "AddChildToVerticalBox", row), field(rowTemplate, "Slot"))
        end
        local panelSlot = call(switcher, "AddChild", panel)
        local tabSlot = call(tabs, "AddChildToHorizontalBox", tab)
        if not (valid(panelSlot) and valid(tabSlot)) then
            call(panel, "RemoveFromParent")
            call(tab, "RemoveFromParent")
            return
        end
        copySlot(panelSlot, field(basic, "Slot"))
        copySlot(tabSlot, field(firstTab, "Slot"))
        setText(namedChild(tab, "Label"), name)
        local width = field(namedChild(firstTab, "SizeBox_Root"), "WidthOverride")
        if type(width) == "number" and width > 0 then
            for i = 0, count do
                call(namedChild(call(tabs, "GetChildAt", i), "SizeBox_Root"), "SetWidthOverride", width * count / (count + 1))
            end
        end
        page = { menu = menu, address = address, switcher = switcher, tabs = tabs, tab = tab,
            rows = rows, index = count, clickBound = {}, actions = {}, tick = 0 }
        local function bindRow(button, slot)
            local index = page.index + 1 + slot
            return bindButton(page, button, index, function() activate(slot, "native") end)
        end
        bindRow(field(tab, "SectionButton"), 0)
        for i, row in ipairs(rows) do
            page.clickBound[i] = bindRow(field(row, "NavButton"), i)
        end
    end

    local function belongs(menu)
        return page and page.address == call(menu, "GetAddress") and valid(page.switcher)
    end

    local function selected()
        return page and call(page.switcher, "GetActiveWidgetIndex") == page.index
    end

    local function synchronize()
        local index = call(page.switcher, "GetActiveWidgetIndex")
        if index ~= page.lastIndex then
            for i = 0, page.index do
                call(call(page.tabs, "GetChildAt", i), "SetTabSelected", i == index)
            end
            local description = field(page.menu, "DescriptionText")
            if index == page.index then
                page.nativeButtons = {}
                for _, key in ipairs({ "DefaultButton", "DecideButton" }) do
                    local button = field(page.menu, key)
                    page.nativeButtons[#page.nativeButtons + 1] = { button, call(button, "GetVisibility") }
                    call(button, "SetVisibility", 1)
                end
                displayValues()
            elseif page.nativeButtons then
                for _, entry in ipairs(page.nativeButtons) do
                    if entry[2] ~= nil then call(entry[1], "SetVisibility", entry[2]) end
                end
                page.nativeButtons = nil
                local descriptions = field(page.menu, "TabDescriptions")
                local value = api.safe(function() return api.text(descriptions[index + 1]) end)
                if value and value ~= "" then setText(description, value) end
            end
            page.lastIndex = index
        end
    end

    local function focusModRow(index)
        local row = page.rows[index]
        call(row, "SetFocus")
        call(field(row, "NavButton"), "SetUserFocus", call(page.menu, "GetOwningPlayer"))
    end

    local function switchToMod()
        page.lastActivation = nil
        call(page.switcher, "SetActiveWidgetIndex", page.index)
        synchronize()
        page.firstFocusPending = true
        focusModRow(1)
    end

    function settings.openTab(menu, index)
        if belongs(menu) and index == page.index then
            switchToMod()
            return true
        end
        return false
    end

    local function change(index, value)
        local nextLanguage = index == 1 and value or language
        local nextSubtitles, nextDetailed, nextStartup = subtitles, detailed, checkOnStartup
        if index == 2 then nextSubtitles = not subtitles end
        if index == 3 then nextDetailed = not detailed end
        if index == 5 then nextStartup = not checkOnStartup end
        local config = io.open(path, "w")
        local saved
        if config then
            local written = config:write("language=", languages[nextLanguage], "\nsubtitles=", nextSubtitles and "1" or "0",
                "\nverbosity=", nextDetailed and "detailed" or "short",
                "\ncheckonstartup=", nextStartup and "1" or "0", "\n")
            local closed = config:close()
            saved = written and closed
        end
        if not saved then
            api.send("review", phrase("Não foi possível salvar as preferências do mod.", "Could not save mod preferences."))
            return
        end
        local subtitlesChanged = subtitles ~= nextSubtitles
        language, subtitles, detailed, checkOnStartup = nextLanguage, nextSubtitles, nextDetailed, nextStartup
        api.languageChanged()
        if subtitlesChanged then api.subtitlesChanged() end
        displayValues()
    end

    local function checkForUpdates(startup)
        if check or approvedUpdate or (modal and modal.kind == "update") then
            if not startup then api.send("review", phrase("Já há uma busca de atualizações em andamento.", "An update check is already in progress.")) end
            return
        end
        local directory = os.getenv("LOCALAPPDATA")
        if not directory then return end
        checkCounter = checkCounter + 1
        local filename = "PukeyAccess-check-" .. os.time() .. "-" .. math.random(100000, 999999) .. "-" .. checkCounter .. ".txt"
        if not startup then api.send("review", phrase("Buscando atualizações.", "Checking for updates.")) end
        check = { path = directory .. "\\" .. filename, filename = filename, started = os.time(), startup = startup }
    end

    function settings.startStartupCheck()
        if startupStarted then return end
        startupStarted = true
        if checkOnStartup then checkForUpdates(true) end
    end

    local function closeModal(target)
        if modal ~= target then return end
        modal = nil
        if page and (target.kind == "language" or target.kind == "controls") then
            page.restoreRow = target.kind == "language" and 1 or 4
        end
        if call(target.menu, "IsInViewport") then call(target.menu, "ReturnToParent", false, 0) end
    end

    local function selectLanguage(target, index)
        if modal ~= target then return end
        closeModal(target)
        change(1, index)
        if page and selected() then call(page.rows[1], "SetFocus") end
    end

    local function focusedListRow(target)
        local address = call(field(target.menu, "CurrentComponent"), "GetAddress")
        for index, row in ipairs(target.rows) do
            if call(row, "HasAnyUserFocus") or call(field(row, "NavButton"), "HasAnyUserFocus") then return index end
        end
        for index, row in ipairs(target.rows) do
            if address and address == call(row, "GetAddress") then return index end
        end
    end

    local function refreshList(target)
        local names = target.kind == "language" and languageNames()
        for index, row in ipairs(target.rows) do
            local label
            if names then
                label = names[index]
                call(row, "SetChoiceSelected", index == language)
            elseif controls[index] then
                local control = controls[index]
                label = phrase(control[3], control[4]) .. ": " .. keyLabel(bindings[control[1]])
                if target.capture == index then
                    label = phrase(control[3], control[4]) .. ": " .. phrase("Pressione uma nova tecla", "Press a new key")
                end
            else
                label = phrase("Redefinir padrão", "Reset to defaults")
            end
            setText(field(row, "NavText") or namedChild(row, "NavText"), label)
        end
    end

    local function activateListRow(target, index)
        if modal ~= target or not target.rows[index] then return end
        if target.kind == "language" then
            selectLanguage(target, index)
        elseif not target.capture then
            if controls[index] then
                target.capture = index
                if api.captureStarted then api.captureStarted() end
                refreshList(target)
                target.pendingSpeech = { phrase("Pressione uma nova tecla. Escape cancela.", "Press a new key. Escape cancels.") }
            else
                local defaults = {}
                for _, control in ipairs(controls) do defaults[control[1]] = control[2] end
                if saveBindings(defaults) then
                    refreshList(target)
                    target.pendingSpeech = { phrase("Controles redefinidos para o padrão.", "Controls reset to defaults.") }
                end
            end
        end
    end

    function settings.captureKey(key)
        local target = modal
        if not target or target.kind ~= "controls" or not target.capture then return false end
        local index = target.capture
        if key == "Escape" then
            target.capture = nil
            refreshList(target)
            call(target.rows[index], "SetFocus")
            target.pendingSpeech = { phrase("Remapeamento cancelado.", "Remapping canceled.") }
            return true
        end
        if not allowed[key] then
            target.pendingSpeech = { phrase("Tecla reservada. Escolha outra tecla.", "Reserved key. Choose another key.") }
            return true
        end
        local id = controls[index][1]
        local updated = {}
        for _, control in ipairs(controls) do
            local otherId = control[1]
            updated[otherId] = bindings[otherId]
            if otherId ~= id and bindings[otherId] == key then
                target.pendingSpeech = { phrase("Essa tecla já está em uso. Escolha outra.", "That key is already in use. Choose another.") }
                return true
            end
        end
        updated[id] = key
        if saveBindings(updated) then
            target.capture = nil
            refreshList(target)
            call(target.rows[index], "SetFocus")
            target.pendingSpeech = { phrase("Controle alterado para %s.", "Control changed to %s."):format(keyLabel(key)) }
        end
        return true
    end

    function settings.shortcutsHelp()
        local items = {}
        for _, control in ipairs(controls) do
            items[#items + 1] = keyLabel(bindings[control[1]]) .. ": " .. phrase(control[3], control[4])
        end
        return table.concat(items, ". ")
    end

    function settings.navigationHelp()
        local locale = controlLocale[api.language()]
        if locale then return locale["Menu navigation help"] end
        return api.phrase("Use as setas e Enter nos menus. Escape volta. Na exploração, cima e baixo caminham e esquerda e direita giram a câmera.",
            "Use the arrows and Enter in menus. Escape goes back. During exploration, Up and Down walk and Left and Right turn the camera.")
    end

    function settings.hasRemappedControls()
        for _, control in ipairs(controls) do
            if bindings[control[1]] ~= control[2] then return true end
        end
        return false
    end

    function settings.isCapturing()
        return modal and modal.kind == "controls" and modal.capture ~= nil
    end

    function settings.isControlList()
        return modal and modal.kind == "controls"
    end

    function settings.ownsList()
        return modal and (modal.kind == "controls" or modal.kind == "language")
    end

    local function openList(kind)
        if modal or not page then return end
        local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
        local player = call(page.menu, "GetOwningPlayer")
        local list = call(library, "Create", page.menu, field(page.menu, "OptionListClass"), player)
        local panel, itemClass = field(list, "ItemPanel"), field(list, "ItemClass")
        if not (valid(list) and valid(panel) and valid(itemClass)) then return end
        local root = field(list, "ListRoot")
        local scroll = field(list, "ItemScrollBox") or call(panel, "GetParent")
        if not (valid(scroll) and valid(root)) then return end
        call(scroll, "SetScrollWhenFocusChanges", 1)
        call(scroll, "SetScrollbarVisibility", 0)
        call(scroll, "SetOrientation", 1)
        call(root, "SetHeightOverride", 560)
        call(root, "SetWidthOverride", kind == "controls" and 850 or 560)
        local slot = field(root, "Slot")
        call(slot, "SetAnchors", { Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } })
        call(slot, "SetAlignment", { X = 0.5, Y = 0.5 })
        call(slot, "SetPosition", { X = 0, Y = 0 })
        local target = { kind = kind, menu = list, address = call(list, "GetAddress"), rows = {}, actions = {}, clickBound = {}, scroll = scroll }
        local count = kind == "language" and #languages or #controls + 1
        for index = 1, count do
            local item = call(library, "Create", list, itemClass, player)
            if not valid(item) then return end
            target.rows[index] = item
            call(panel, "AddChildToVerticalBox", item)
            -- Every item uses the same callback; the native focused component identifies the choice.
            target.clickBound[index] = bindButton(target, field(item, "NavButton"), 1, function()
                local focused = focusedListRow(target)
                if focused then activateListRow(target, focused) end
            end)
        end
        modal = target
        local opened = call(page.menu, "GoToBuiltWidget", list, false, false, 100)
        if not valid(opened) and not call(list, "IsInViewport") then modal = nil; return end
        target.initialFocus = kind == "language" and language or 1
    end

    local function updateList(target)
        if target.initialFocus then
            -- The native widget's Construct event resets button text. Populate labels
            -- only after the list and its children have entered the viewport.
            refreshList(target)
            local row = target.rows[target.initialFocus]
            call(row, "SetFocus")
            call(target.scroll, "ScrollWidgetIntoView", row, false, 0, 8)
            target.initialFocus = nil
        end
        local index = focusedListRow(target)
        if index and index ~= target.lastFocus then
            target.lastFocus = index
            call(target.scroll, "ScrollWidgetIntoView", target.rows[index], false, 0, 8)
        end
    end

    local function acceptUpdate(target, answer, native)
        if modal ~= target then return end
        if native then modal = nil else closeModal(target) end
        if answer and target.version then approvedUpdate, approvedAt = target.version, os.time() end
    end

    local function releaseNotePages(body)
        body = (body or ""):gsub("\r\n", "\n"):gsub("\r", "\n")
        local portuguese = body:match("### Português %(Brasil%)%s*\n(.-)\n### English")
        local english = body:match("### English%s*\n(.+)$")
        body = (api.language() == "pt" and portuguese) or english or body
        body = body:gsub("!?%[([^%]]+)%]%([^%)]+%)", "%1"):gsub("```[^\n]*", "")
            :gsub("`", ""):gsub("%*%*", ""):gsub("__", "")
        local pages, current = {}, ""
        for line in body:gmatch("[^\n]+") do
            line = api.text(line:gsub("^%s*#+%s*", ""):gsub("^%s*[-*+]%s+", ""))
            while line ~= "" do
                local available = 240 - (utf8.len(current) or 0)
                if current ~= "" then available = available - 1 end
                local length = utf8.len(line) or 0
                if length <= available then
                    current = current .. (current ~= "" and "\n" or "") .. line
                    line = ""
                elseif current ~= "" then
                    pages[#pages + 1], current = current, ""
                else
                    local cut = utf8.offset(line, available + 1) or (#line + 1)
                    local slice = line:sub(1, cut - 1)
                    local space = slice:match(".*() ")
                    if space and space > #slice / 2 then cut = space end
                    pages[#pages + 1] = line:sub(1, cut - 1)
                    line = line:sub(cut):match("^%s*(.-)%s*$")
                end
            end
        end
        if current ~= "" then pages[#pages + 1] = current end
        if #pages == 0 then pages[1] = phrase("Nenhuma nota de atualização disponível.", "No release notes available.") end
        return pages
    end

    local function notesButtonLabel(target)
        if not target.notePage then return phrase("O que há de novo?", "What's new?") end
        if target.notePage < #target.notes then return phrase("Próxima página", "Next page") end
        return phrase("Voltar à atualização", "Back to update")
    end

    local function showReleaseNotes(target)
        if modal ~= target then return end
        if target.notePage and target.notePage == #target.notes then
            target.notePage = nil
            call(target.menu, "SetMessage", FText(target.message))
            target.pendingSpeech = { target.message }
        else
            local first = not target.notePage
            target.notePage = (target.notePage or 0) + 1
            local heading = phrase("O que há de novo?", "What's new?")
            local number = #target.notes > 1 and "\n" .. phrase("Página %d de %d.", "Page %d of %d."):format(target.notePage, #target.notes) or ""
            call(target.menu, "SetMessage", FText(heading .. number .. "\n" .. target.notes[target.notePage]))
            target.pendingSpeech = { heading .. " " .. target.notes[target.notePage] }
            if first then
                for index = 2, #target.notes do target.pendingSpeech[#target.pendingSpeech + 1] = target.notes[index] end
            end
        end
        setText(field(target.rows[3], "NavText"), notesButtonLabel(target))
        call(target.rows[3], "SetFocus")
    end

    function settings.announcePending()
        local pending = modal and modal.pendingSpeech
        if not pending then return end
        while #pending > 0 do
            if not api.send(pending.started and "dialogue" or "review", pending[1]) then return end
            pending.started = true
            table.remove(pending, 1)
        end
        modal.pendingSpeech = nil
    end

    local function openUpdateDialog(menu, message, version, notes)
        if modal or not valid(menu) then return false end
        local class = field(menu, "ConfirmDialogClass")
        if not valid(class) then
            local path = "/Game/Bacchus/Art/UI/Setting/WB_Setting_Confirm.WB_Setting_Confirm_C"
            class = StaticFindObject(path)
            if not valid(class) then class = api.safe(LoadAsset, path) end
        end
        if not valid(class) then return false end
        local dialog = call(menu, "GoToWidget", class, false, false, 100)
        if not valid(dialog) then return false end
        local target = { kind = "update", version = version, message = message, menu = dialog,
            address = call(dialog, "GetAddress"), actions = {} }
        modal = target
        call(dialog, "SetMessage", FText(message))
        local yes, no = field(dialog, "YesButton"), field(dialog, "NoButton")
        target.rows = { yes, no }
        if not hooks.submitAnswer then
            hooks.submitAnswer = api.safe(function()
                RegisterHook("/Script/Bacchus.BCS_SettingConfirmDialog:SubmitAnswer", function(context, answer)
                    local current = modal
                    if current and current.kind == "update" and current.address == call(context:get(), "GetAddress") then
                        acceptUpdate(current, answer:get() == true, true)
                    end
                end)
                return true
            end)
        end
        target.clickBound = {
            bindButton(target, field(yes, "NavButton"), 1, function() acceptUpdate(target, true) end),
            bindButton(target, field(no, "NavButton"), 2, function() acceptUpdate(target, false) end),
        }
        if not version then
            setText(field(yes, "NavText"), "OK")
            call(no, "SetVisibility", 1)
            call(yes, "SetFocus")
        else
            setText(field(yes, "NavText"), phrase("Sim", "Yes"))
            setText(field(no, "NavText"), phrase("Não", "No"))
            local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
            local parent = call(no, "GetParent")
            local button = call(library, "Create", dialog, call(no, "GetClass"), call(dialog, "GetOwningPlayer"))
            if valid(button) and valid(parent) then
                local slot = call(parent, "AddChild", button)
                if valid(slot) then
                    copySlot(slot, field(no, "Slot"))
                    target.rows[3] = button
                    target.notes = releaseNotePages(notes)
                    target.clickBound[3] = bindButton(target, field(button, "NavButton"), 3, function() showReleaseNotes(target) end)
                    setText(field(button, "NavText"), notesButtonLabel(target))
                end
            end
            call(no, "SetFocus")
        end
        return true
    end

    local function updateCheck(menu)
        if approvedUpdate then
            if api.send("update-install", api.language() .. "\t" .. approvedUpdate) then
                approvedUpdate, approvedAt = nil, nil
                api.send("review", phrase("Baixando a atualização. O jogo será reiniciado após a verificação.",
                    "Downloading the update. The game will restart after verification."))
            elseif os.time() - approvedAt >= 10 then
                approvedUpdate, approvedAt = nil, nil
                api.send("review", phrase("Não foi possível iniciar o atualizador.", "Could not start the updater."))
            end
        end
        if not check then return end
        if not check.launched and not check.state then
            if api.send("update-check", api.language() .. "\t" .. check.filename) then
                check.launched = true
                check.started = os.time()
            elseif os.time() - check.started >= 10 then
                check.state = "error"
            end
        end
        if not check.state then
            local file = io.open(check.path, "r")
            if file then
                local result = file:read("*a")
                file:close()
                os.remove(check.path)
                local first, notes = result:match("^([^\n]*)\n(.*)$")
                check.state, check.version = (first or result):match("^(%a+)\t([%d%.]*)$")
                check.notes = notes
                if not check.state then check.state = "error" end
            elseif os.time() - check.started >= 35 then
                check.state = "error"
            end
        end
        local title = (call(menu, "GetFullName") or ""):match("^WB_Title_C ") ~= nil
        if check.startup and title and not startupControls then
            startupControls = {}
            for _, name in ipairs({ "Button_NewGame", "Button_Continue", "Button_Challenge" }) do
                local button = field(menu, name)
                if valid(button) then
                    startupControls[#startupControls + 1] = { button, call(button, "GetIsEnabled") }
                    call(button, "SetIsEnabled", false)
                end
            end
        end
        local function restoreStartupControls()
            for _, item in ipairs(startupControls or {}) do
                if item[2] ~= nil then call(item[1], "SetIsEnabled", item[2]) end
            end
            startupControls = nil
        end
        if not check.state then return end
        if check.startup and check.state ~= "available" then check = nil; restoreStartupControls(); return end
        if not (title or api.isSettings(menu) or (call(menu, "GetFullName") or ""):match("^WB_GameMenu_C ")) or modal then return end
        check.readyAt = check.readyAt or os.time()
        local message, version
        if check.state == "available" and check.version:match("^%d+%.%d+%.%d+$") then
            version = check.version
            message = phrase("Pukey Access %s está disponível. Deseja atualizar agora? O jogo será reiniciado.",
                "Pukey Access %s is available. Update now? The game will restart."):format(version)
        elseif check.state == "current" then
            message = phrase("O Pukey Access %s está atualizado.", "Pukey Access %s is up to date."):format(check.version)
        else
            message = phrase("Não foi possível buscar atualizações.", "Could not check for updates.")
        end
        if openUpdateDialog(menu, message, version, check.notes) then check = nil; restoreStartupControls()
        elseif os.time() - check.readyAt >= 10 then
            if not check.startup then api.send("review", phrase("Não foi possível abrir a confirmação de atualização.",
                "Could not open the update confirmation.")) end
            check = nil
            restoreStartupControls()
        end
    end

    activate = function(slot, source)
        if modal then return end
        if slot == 0 then
            switchToMod()
        elseif selected() then
            -- Native button clicks and the mod's keyboard callback may arrive in
            -- either order for a single Enter. Consume the other callback once.
            local last = page.lastActivation
            if source and last and last.slot == slot and last.source ~= source and page.tick - last.tick <= 1 then
                page.lastActivation = nil
                return
            end
            page.lastActivation = { slot = slot, source = source, tick = page.tick }
            focusModRow(slot)
            if slot == 1 then openList("language")
            elseif slot == 4 then openList("controls")
            elseif slot == 6 then checkForUpdates(false)
            else change(slot) end
        end
    end

    local function focusedRow(menu)
        if not belongs(menu) or not selected() then return end
        local focus = call(field(menu, "CurrentComponent"), "GetAddress")
        for i, row in ipairs(page.rows) do
            local button = field(row, "NavButton")
            if (focus and (focus == call(row, "GetAddress") or focus == call(button, "GetAddress")))
                or call(button, "HasAnyUserFocus") == true then return i end
        end
    end

    function settings.adjust(menu, direction)
        if modal and modal.address == call(menu, "GetAddress") then return false end
        local row = focusedRow(menu)
        if row then
            if row == 2 or row == 3 or row == 5 then change(row) end
            return true
        end
        return false
    end

    function settings.confirm(menu)
        if modal and modal.address == call(menu, "GetAddress") then
            local target = modal
            if target.kind == "language" or target.kind == "controls" then
                local index = focusedListRow(target)
                if index and not target.clickBound[index] then activateListRow(target, index) end
                return true
            end
            local focus = call(field(menu, "CurrentComponent"), "GetAddress")
            for index, row in ipairs(target.rows or {}) do
                if focus == call(row, "GetAddress") and not target.clickBound[index] then
                    if index == 3 then showReleaseNotes(target)
                    else acceptUpdate(target, index == 1) end
                    break
                end
            end
            return true
        end
        local row = focusedRow(menu)
        if not row and belongs(menu) and selected() and page.firstFocusPending then
            page.firstFocusPending = nil
            activate(1, "keyboard")
            return true
        end
        if not row then return false end
        -- When the button has focus, the game's own OnClicked is authoritative.
        -- The fallback is only for a tab whose initial focus has not settled yet.
        -- This also prevents Enter on a closing dialog from activating its opener.
        if not page.clickBound[row] or page.firstFocusPending then activate(row, "keyboard") end
        return true
    end

    function settings.cancel(menu)
        if not modal then return false end
        if settings.captureKey("Escape") then return true end
        if modal.address == call(menu, "GetAddress") or not call(modal.menu, "IsInViewport") then
            closeModal(modal)
            return true
        end
        return false
    end

    function settings.update(menu)
        if modal and not call(modal.menu, "IsInViewport") then closeModal(modal) end
        if modal and (modal.kind == "language" or modal.kind == "controls") then updateList(modal) end
        if modal and modal.kind == "update" and modal.rows[3] then
            setText(field(modal.rows[3], "NavText"), notesButtonLabel(modal))
        end
        updateCheck(menu)
        settings.ensure(menu)
        if belongs(menu) then
            page.tick = page.tick + 1
            if page.restoreRow then
                local row = page.restoreRow
                page.restoreRow = nil
                switchToMod()
                focusModRow(row)
            end
            synchronize()
            if selected() then
                displayValues()
                if page.firstFocusPending then
                    -- Native tab selection can finish after SetActiveWidgetIndex and
                    -- replace the initial focus. Restore the first row after layout.
                    local row = focusedRow(menu) or 1
                    local button = field(page.rows[row], "NavButton")
                    if call(button, "HasAnyUserFocus") ~= true then focusModRow(row) end
                    if call(button, "HasAnyUserFocus") == true then page.firstFocusPending = nil end
                end
            else
                page.firstFocusPending = nil
            end
        end
        if not subtitles then
            local current = {}
            for _, widget in ipairs(FindAllOf("BCS_DialogueTextWidget") or {}) do
                for _, key in ipairs({ "TextBlock_1Line", "TextBlock_2Line_0", "TextBlock_2Line_1" }) do
                    local label = field(widget, key)
                    local address = call(label, "GetAddress")
                    if address and not (call(label, "GetFullName") or ""):find(" /Game/", 1, true) then
                        local opacity = call(label, "GetRenderOpacity")
                        if opacity and opacity ~= 0 then
                            current[address] = { label, opacity }
                            call(label, "SetRenderOpacity", 0)
                        else
                            current[address] = hiddenCaptions[address] or { label, opacity }
                        end
                    end
                end
            end
            hiddenCaptions = current
        elseif next(hiddenCaptions) then
            for _, entry in pairs(hiddenCaptions) do
                if entry[2] ~= nil then call(entry[1], "SetRenderOpacity", entry[2]) end
            end
            hiddenCaptions = {}
        end
    end

    function settings.reset()
        page, attempted, modal = nil, nil, nil
        startupControls = nil
    end

    return settings
end
