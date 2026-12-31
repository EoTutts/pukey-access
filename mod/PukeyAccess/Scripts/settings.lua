return function(api)
    local call, field, valid = api.call, api.field, api.valid
    local settings = {}
    local name = "Pukey Access"
    local languages = { "game", "pt", "en", "es", "es-419", "fr", "tr", "de", "it", "pl", "ru", "ja", "ko", "th", "zh-CN", "zh-TW" }
    local pageSize = 8
    local path = (os.getenv("LOCALAPPDATA") or api.directory) .. "/PukeyAccess.ini"
    local language, subtitles, detailed, checkOnStartup = 1, true, false, true
    local page, attempted
    local hiddenCaptions = {}
    local hooks, activate = {}, nil
    local modal, check, approvedUpdate, startupStarted, startupControls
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

    local phrase = api.phrase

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
        setText(field(page.rows[4], "NavText"), phrase("Buscar por atualizações ao abrir o jogo", "Check for updates on startup"))
        setText(field(page.rows[4], "ValueText"), checkOnStartup and phrase("Sim", "Yes") or phrase("Não", "No"))
        setText(field(page.rows[5], "NavText"), phrase("Buscar atualizações", "Check for updates"))
        setText(field(page.rows[5], "ValueText"), "")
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
        for i = 1, 5 do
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
            rows = rows, index = count, clickBound = {}, actions = {} }
        local function bindRow(button, slot)
            local index = page.index + 1 + slot
            return bindButton(page, button, index, function() activate(slot) end)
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

    local function switchToMod()
        call(page.switcher, "SetActiveWidgetIndex", page.index)
        synchronize()
        call(page.rows[1], "SetFocus")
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
        if index == 4 then nextStartup = not checkOnStartup end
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

    local function launchUpdater(arguments)
        local updater = api.directory .. "\\..\\Update.ps1"
        local script = io.open(updater, "rb")
        if not script or updater:find('[%%!"%c]') then
            if script then script:close() end
            api.send("review", phrase("O atualizador está indisponível. Execute o instalador do Pukey Access.",
                "The updater is unavailable. Run the Pukey Access installer."))
            return false
        end
        script:close()
        local launched = os.execute('start "" /b powershell.exe -NoLogo -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "'
            .. updater .. '" -InGame -Language ' .. api.language() .. arguments)
        if not launched then
            api.send("review", phrase("Não foi possível iniciar o atualizador.", "Could not start the updater."))
        end
        return launched == true or launched == 0
    end

    local function checkForUpdates(startup)
        if check or approvedUpdate or (modal and modal.kind == "update") then
            if not startup then api.send("review", phrase("Já há uma busca de atualizações em andamento.", "An update check is already in progress.")) end
            return
        end
        local directory = os.getenv("LOCALAPPDATA") or api.directory
        checkCounter = checkCounter + 1
        local path = directory .. "\\PukeyAccess-check-" .. os.time() .. "-" .. math.random(100000, 999999) .. "-" .. checkCounter .. ".txt"
        if path:find('[%%!"%c]') then return end
        if not startup then api.send("review", phrase("Buscando atualizações.", "Checking for updates.")) end
        if launchUpdater(' -CheckResultPath "' .. path .. '"') then
            check = { path = path, started = os.time(), startup = startup }
        end
    end

    function settings.startStartupCheck()
        if startupStarted then return end
        startupStarted = true
        if checkOnStartup then checkForUpdates(true) end
    end

    local function closeModal(target)
        if modal ~= target then return end
        modal = nil
        if call(target.menu, "IsInViewport") then call(target.menu, "ReturnToParent", false, 0) end
    end

    local function selectLanguage(target, index)
        if modal ~= target then return end
        closeModal(target)
        change(1, index)
        if page and selected() then call(page.rows[1], "SetFocus") end
    end

    local function languagePage(target, pageNumber)
        target.page = pageNumber
        target.options = {}
        local first = (pageNumber - 1) * pageSize + 1
        local last = math.min(first + pageSize - 1, #languages)
        for index = first, last do target.options[#target.options + 1] = index end
        if pageNumber > 1 then target.options[#target.options + 1] = "previous" end
        if last < #languages then target.options[#target.options + 1] = "next" end
        target.initialFocus = true
    end

    local function chooseLanguageRow(target, row)
        if modal ~= target then return end
        local option = target.options[row]
        if option == "next" then languagePage(target, target.page + 1)
        elseif option == "previous" then languagePage(target, target.page - 1)
        elseif type(option) == "number" then selectLanguage(target, option) end
    end

    local function openLanguage()
        if modal or not page then return end
        local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
        local player = call(page.menu, "GetOwningPlayer")
        local list = call(library, "Create", page.menu, field(page.menu, "OptionListClass"), player)
        local panel, itemClass = field(list, "ItemPanel"), field(list, "ItemClass")
        if not (valid(list) and valid(panel) and valid(itemClass)) then return end
        local target = { kind = "language", menu = list, address = call(list, "GetAddress"), rows = {}, actions = {}, clickBound = {} }
        modal = target
        languagePage(target, math.floor((language - 1) / pageSize) + 1)
        -- Each page uses at most ten native button callbacks and fits the settings panel.
        for index = 1, pageSize + 2 do
            local item = call(library, "Create", list, itemClass, player)
            if not valid(item) then modal = nil; return end
            target.rows[index] = item
            call(panel, "AddChildToVerticalBox", item)
            target.clickBound[index] = bindButton(target, field(item, "NavButton"), index, function()
                chooseLanguageRow(target, index)
            end)
        end
        local root = field(list, "ListRoot")
        local slot = field(root, "Slot")
        call(root, "SetWidthOverride", 560)
        call(slot, "SetAnchors", { Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } })
        call(slot, "SetAlignment", { X = 0.5, Y = 0.5 })
        call(slot, "SetPosition", { X = 0, Y = 0 })
        local opened = call(page.menu, "GoToBuiltWidget", list, false, false, 100)
        if not valid(opened) and not call(list, "IsInViewport") then modal = nil; return end
        target.initialFocus = true
    end

    local function updateLanguageList(target)
        local names, focus = languageNames(), target.rows[1]
        for index, row in ipairs(target.rows) do
            local option = target.options[index]
            local visibility = option and 0 or 1
            if call(row, "GetVisibility") ~= visibility then call(row, "SetVisibility", visibility) end
            if option then
                local label = names[option] or (option == "next" and phrase("Próxima página", "Next page")
                    or phrase("Página anterior", "Previous page"))
                setText(field(row, "NavText") or namedChild(row, "NavText"), label)
                if target.initialFocus then
                    call(row, "SetChoiceSelected", option == language)
                    if option == language then focus = row end
                end
            end
        end
        if target.initialFocus then
            call(focus, "SetFocus")
            target.initialFocus = false
        end
    end

    local function acceptUpdate(target, answer, native)
        if modal ~= target then return end
        if native then modal = nil else closeModal(target) end
        if answer and target.version then approvedUpdate = target.version end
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
            local version = approvedUpdate
            approvedUpdate = nil
            api.send("review", phrase("Baixando a atualização. O jogo será reiniciado após a verificação.",
                "Downloading the update. The game will restart after verification."))
            launchUpdater(" -ApprovedVersion " .. version)
        end
        if not check then return end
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

    activate = function(slot)
        if slot == 0 then
            switchToMod()
        elseif selected() then
            call(page.rows[slot], "SetFocus")
            if slot == 1 then openLanguage()
            elseif slot == 5 then checkForUpdates(false)
            else change(slot) end
        end
    end

    local function focusedRow(menu)
        if not belongs(menu) or not selected() then return end
        local focus = call(field(menu, "CurrentComponent"), "GetAddress")
        for i, row in ipairs(page.rows) do
            if focus == call(row, "GetAddress") then return i end
        end
    end

    function settings.adjust(menu, direction)
        if modal and modal.address == call(menu, "GetAddress") then return false end
        local row = focusedRow(menu)
        if row then
            if row >= 2 and row <= 4 then change(row) end
            return true
        end
        return false
    end

    function settings.confirm(menu)
        if modal and modal.address == call(menu, "GetAddress") then
            local target = modal
            local focus = call(field(menu, "CurrentComponent"), "GetAddress")
            for index, row in ipairs(target.rows or {}) do
                if focus == call(row, "GetAddress") and not target.clickBound[index] then
                    if target.kind == "language" then chooseLanguageRow(target, index)
                    elseif index == 3 then showReleaseNotes(target)
                    else acceptUpdate(target, index == 1) end
                    break
                end
            end
            return true
        end
        local row = focusedRow(menu)
        if not row then return false end
        if not page.clickBound[row] then activate(row) end
        return true
    end

    function settings.cancel(menu)
        if not modal then return false end
        if modal.address == call(menu, "GetAddress") or not call(modal.menu, "IsInViewport") then
            closeModal(modal)
            return true
        end
        return false
    end

    function settings.update(menu)
        if modal and not call(modal.menu, "IsInViewport") then modal = nil end
        if modal and modal.kind == "language" then updateLanguageList(modal) end
        if modal and modal.kind == "update" and modal.rows[3] then
            setText(field(modal.rows[3], "NavText"), notesButtonLabel(modal))
        end
        updateCheck(menu)
        settings.ensure(menu)
        if belongs(menu) then
            synchronize()
            if selected() then displayValues() end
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
