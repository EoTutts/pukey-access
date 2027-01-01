return function(api)
    local call, field, valid, text = api.call, api.field, api.valid, api.text
    local game, classes, objects = {}, {}, {}
    local stateKey, announcedGlassPrompt, announcedTarget, previousGlass, activeAction, activeGlassHelp, previousMeters
    local cachedStatus, statusCheckedAt
    local nearby = { seen = {} }
    local searchControls = {}
    local NEARBY_RANGE = 650
    local INTERACT_RANGE = 185
    local BAR_DOOR_ID = 15
    local BAR_DOOR_WALK_RANGE = 105
    local navigationRoute, motionTick, motionEnabled, lookLibrary
    local tutorialOpen, tutorialUntil, queuedRadarStep, queuedNavigation
    local leftKey, rightKey
    -- EBCS_SearchModeInteractPointID. Some objects only expose "Talk" or "Check" in the HUD.
    local interactNames = {
        [1] = { "Entrada do bar", "Bar entrance" },
        [2] = { "Porta dos fundos", "Back room door" },
        [3] = { "Gramofone", "Gramophone" },
        [4] = { "Caixa do gramofone", "Gramophone box" },
        [5] = { "Pilha de livros", "Stack of books" },
        [6] = { "Espelho da parede", "Wall mirror" },
        [7] = { "Quadro da direita", "Painting on the right" },
        [8] = { "Quadro da esquerda", "Painting on the left" },
        [9] = { "Armadura", "Armor" },
        [10] = { "Prateleira do balcão", "Counter shelf" },
        [11] = { "Carteira de Femme", "Femme's wallet" },
        [12] = { "Espelho do banheiro", "Bathroom mirror" },
        [13] = { "Banqueta", "Stool" },
        [14] = { "Porta do banheiro", "Bathroom door" },
        [15] = { "Porta para o bar", "Door to the bar" },
        [16] = { "Ponto de interesse 1", "Point of interest 1" },
        [17] = { "Ponto de interesse 2", "Point of interest 2" },
        [18] = { "Ponto de interesse especial", "Special point of interest" },
        [19] = { "Quadro do banheiro", "Bathroom painting" },
        [20] = { "Mesa do bar", "Bar table" },
        [21] = { "Caixa", "Box" },
        [22] = { "Lateral do quarto de Femme", "Side of Femme's room" },
        [23] = { "Embaixo da mesa de Femme", "Under Femme's table" },
        [24] = { "Canto do banheiro", "Bathroom corner" },
        [25] = { "Baú", "Chest" },
        [26] = { "Porta do quarto de Femme", "Femme's room door" },
        [27] = { "Documentos de Femme", "Femme's documents" },
        [28] = { "Cadeira de Femme", "Femme's chair" },
        [29] = { "Bilhete de Femme", "Femme's note" },
        [30] = { "Banqueta da armadura", "Stool by the armor" },
        [31] = { "Quadro do bar", "Bar painting" },
        [32] = { "Quadro do quarto de Femme", "Painting in Femme's room" },
        [33] = { "Quadro ao lado da porta do banheiro", "Painting by the bathroom door" },
    }
    local drinkTurn, drinkPreview, previewCheckedAt

    local phrase = api.phrase

    local function find(name)
        local object = objects[name]
        if not valid(object) then
            object = FindFirstOf(name)
            objects[name] = object
        end
        return object
    end

    local function coinAmount(amount)
        local unit = amount == 1 and phrase("moeda", "coin") or phrase("moedas", "coins")
        return ("%d %s"):format(amount, unit)
    end

    local function coinBalance()
        return call(find("BCS_PlayerProgressSubsystem"), "GetCoin")
    end

    function game.readCoins()
        local amount = coinBalance()
        if type(amount) == "number" then return coinAmount(amount) .. "." end
        return phrase("Saldo de moedas indisponível.", "Coin balance unavailable.")
    end

    local function isClass(object, name)
        if not valid(object) then return false end
        if not valid(classes[name]) then classes[name] = StaticFindObject("/Script/Bacchus." .. name) end
        return valid(classes[name]) and call(object, "IsA", classes[name]) == true
    end

    local function inPhase(name)
        local phase = find(name)
        if field(phase, "bIsGamePhase") == true or call(phase, "IsInGamePhase") == true then return phase end
    end

    function game.describeDrinkReplacement(control, menu)
        if not isClass(menu, "BCS_HandChoiceWidget") then return end
        local side = api.name(control):match("^NavButton(Left)$") or api.name(control):match("^NavButton(Right)$")
        if not side then return end
        local label
        if inPhase("BCS_SearchModeSubsystem") then
            label = api.namedText(menu, "TextBox_" .. side)
            if label == "" then label = text(field(menu, "Text_" .. side)) end
            if label == "" then return end
        elseif side == "Left" then
            label = phrase("Trocar bebidas", "Replace drinks")
        else
            return
        end
        local price = api.namedText(menu, "TextBox_UseCoin_" .. side .. "_01")
        local amount = price:match("^%d[%d,. ]*$") and tonumber((price:gsub("[,. ]", "")))
        if amount == 0 then
            label = label .. phrase(". Grátis", ". Free")
        elseif amount and amount > 0 then
            label = label .. phrase(". Custa ", ". Costs ") .. coinAmount(amount)
        end
        if api.detailed() then
            local balance = coinBalance()
            if type(balance) == "number" then label = label .. phrase(". Saldo de ", ". Balance of ") .. coinAmount(balance) end
        end
        return label
    end

    local function skillItem(control)
        for _, property in ipairs({ "SkillData", "SkillItem", "SkillItemData", "SkillItemDataAsset", "SourceSkillItem" }) do
            local item = field(control, property)
            if isClass(item, "BCS_SkillItemDataAsset") then return item end
        end
        local item = call(control, "GetSkillItem")
        if isClass(item, "BCS_SkillItemDataAsset") then return item end
    end

    local function uiLabel(control, menu)
        local name = api.name(control)
        if name == "HelpNav" or name == "HelpButton" or isClass(control, "BCS_HelpOpenButton") then
            return phrase("Ajuda", "Help")
        end
        if isClass(menu, "BCS_HandChoiceWidget") and not inPhase("BCS_SearchModeSubsystem") then
            if name == "NavButtonRight" then return phrase("Jogar com esta seleção", "Play with these drinks") end
        end
        if name == "HelpNav_DrinkDeck" then return phrase("Informações sobre as bebidas", "Drink information") end
        if name == "HelpNav_Round" then return phrase("Informações sobre a rodada", "Round information") end
        if name == "HelpNav_Coin" then return phrase("Informações sobre as moedas", "Coin information") end
        if name == "HelpNav_Level" then return phrase("Informações sobre o nível", "Level information") end
        if name == "HelpNav_DrunkTrick" then return phrase("Ajuda sobre truques", "Trick help") end
        if name:match("^HelpNav_.*FamTrick2?$") then return phrase("Regra de Femme", "Femme's rule") end
        if name == "SoulTrickNav" then return phrase("Truque de alma", "Soul trick") end
        if name == "HandCheckNav" then return phrase("Ver mão", "View hand") end
        if name == "StatusCheckNav" then return phrase("Ver status", "View status") end
        if name == "PreviousPageButton" then return phrase("Página anterior", "Previous page") end
        if name == "NextPageButton" then return phrase("Próxima página", "Next page") end
        if name == "BackButton" then return phrase("Voltar", "Back") end
        if name == "OkButton" then return phrase("Confirmar", "Confirm") end
    end

    local function cardLabel(control)
        local item = skillItem(control)
        if not valid(item) then return end
        if field(item, "bIsFaceDown") == true then return phrase("Carta virada para baixo", "Face-down card") end
        local name = text(field(item, "ItemName"))
        if name == "" then return end
        if field(item, "bIsSealed") == true then name = name .. phrase(". Selada", ". Sealed") end
        return name
    end

    local function useMessage(menu, item, main, readOnly)
        if field(menu, "bDiscardMode") == true then
            if call(field(menu, "DiscardSelection"), "IsSelected", item) == true then
                return phrase("Marcada para descarte. Enter desmarca.", "Marked for discard. Press Enter to unmark.")
            end
            return phrase("Enter marca esta carta para descarte.", "Press Enter to mark this card for discard.")
        end
        if field(item, "bIsSealed") == true then
            return phrase("Não pode usar agora. Carta selada.", "Cannot use now. The card is sealed.")
        end
        if field(item, "bCanSelect") == false then
            return phrase("Esta carta não é de uso manual.", "This card is not played manually.")
        end
        local out = {}
        local usable = call(main, "CanUseTrick", item, out)
        if usable == false then
            -- EBCS_TrickUseDenyReason from the game.
            local reason = out.OutReason
            if reason == 3 then return phrase("Não pode usar agora. Embriaguez insuficiente.", "Cannot use now. Intoxication is too low.") end
            if reason == 4 then return phrase("Não pode usar agora. Uma regra de Femme impede o uso.", "Cannot use now. A rule from Femme prevents it.") end
            if reason == 5 then return phrase("Não pode usar agora. Este tipo de truque está bloqueado.", "Cannot use now. This type of trick is locked.") end
            if reason == 6 then return phrase("Não pode usar agora. Moedas insuficientes.", "Cannot use now. Not enough coins.") end
            if reason == 7 then return phrase("Não pode usar agora. Carta selada.", "Cannot use now. The card is sealed.") end
            if reason == 8 then return phrase("Não pode usar agora. Nenhum copo válido para esta carta.", "Cannot use now. No eligible glass for this card.") end
            return phrase("Não pode usar agora.", "Cannot use now.")
        end
        if usable ~= true then
            return phrase("Disponibilidade não informada pelo jogo.", "The game did not report availability.")
        end
        if readOnly then
            return phrase("Atende às condições. Pode jogar na fase de truques.", "Requirements met. You can play it during the trick phase.")
        end
        if call(find("BCS_InputLockSubsystem"), "IsInputLocked") == true then
            return phrase("Aguarde a ação atual para usar.", "Wait for the current action to finish.")
        end
        return phrase("Pode usar agora.", "You can use it now.")
    end

    function game.describeHandCard(control, menu)
        local readOnly = isClass(menu, "BCS_HandCheckWidget")
        if not readOnly and not isClass(menu, "BCS_HandCardsWidget") then return nil end
        local item = skillItem(control)
        if not item then
            if readOnly and api.name(control):match("^HandCard_") then
                local details = api.read(field(menu, "Dialogue"))
                if details ~= "" then return details end
            end
            return nil
        end
        if field(item, "bIsFaceDown") == true then
            return phrase("Carta virada para baixo", "Face-down card")
        end

        local main = inPhase("BCS_MainGameSubsystem")
        local name = text(field(item, "ItemName"))
        if name == "" then name = phrase("Carta em foco", "Focused card") end
        local availability = useMessage(menu, item, main, readOnly):gsub("%.$", "")
        local library = StaticFindObject("/Script/Bacchus.Default__BCS_SkillDataFunctionLibrary")
        local rank = call(library, "GetEffectiveTrickRank", main, item)
        local requirement = call(library, "GetEffectiveTrickRequiredAlcohol", main, item)
        local effects = {}
        local map = field(item, "SkillDataMap")
        if map and type(rank) == "number" then
            api.safe(function()
                map:ForEach(function(key, value)
                    local effect = text(call(library, "GetSkillDescriptionMain", value:get(), rank))
                    effects[key:get()] = effect:gsub("[%.%s]+$", "")
                end)
            end)
        end
        local lines = { name }
        -- ActiveSkill, Immediately, BuffDebuff.
        local seen = {}
        for _, kind in ipairs({ 1, 0, 2 }) do
            local effect = effects[kind]
            if effect and effect ~= "" and not seen[effect] then
                lines[#lines + 1] = effect
                seen[effect] = true
            end
        end
        if type(requirement) == "number" and requirement >= 0 then
            lines[#lines + 1] = phrase("Embriaguez necessária %d", "Required intoxication %d"):format(requirement)
        end
        lines[#lines + 1] = availability
        return table.concat(lines, ". ")
    end

    function game.controlLabel(control, menu)
        local label = uiLabel(control, menu) or cardLabel(control)
        if label then return label end
        if isClass(menu, "BCS_HandCardsWidget") and api.name(control):lower():find("card", 1, true) then
            local details = api.read(field(menu, "Dialogue"))
            return details ~= "" and details or phrase("Carta em foco", "Focused card")
        end
        return ""
    end

    local function updateDrinkPreview(menu, force)
        local main = inPhase("BCS_MainGameSubsystem")
        local turn = field(main, "CurrentTurn")
        local key
        if type(turn) == "number" then
            local progress = find("BCS_PlayerProgressSubsystem")
            key = table.concat({
                tostring(call(main, "GetAddress")), tostring(turn), tostring(call(progress, "GetCurrentGameLevel")),
                tostring(call(progress, "GetCurrentLevelRoundIndex")),
            }, ":")
        end
        if drinkTurn ~= key then
            drinkTurn, drinkPreview, previewCheckedAt = key, nil, nil
        end
        if not key or (not isClass(menu, "BCS_HandChoiceWidget") and not isClass(menu, "BCS_StatusCheckWidget")) then return end
        local now = os.clock()
        if not force and previewCheckedAt and now - previewCheckedAt < 0.35 then return end
        previewCheckedAt = now

        -- Only the displayed bottles contribute to the list. The shuffled glass actors are never consulted.
        local grouped, entries = {}, {}
        for _, bottle in ipairs(FindAllOf("BCS_Drink") or {}) do
            if valid(bottle) and field(bottle, "bHidden") ~= true then
                local drink = field(bottle, "DrinkData")
                local strength = field(drink, "Alcohol")
                if type(strength) == "number" then
                    local name = text(field(drink, "DrinkName"))
                    local id = name .. "\t" .. tostring(strength)
                    if not grouped[id] then
                        grouped[id] = { name = name, strength = strength, count = 0 }
                        entries[#entries + 1] = grouped[id]
                    end
                    grouped[id].count = grouped[id].count + 1
                end
            end
        end
        if #entries == 0 then return end
        table.sort(entries, function(a, b)
            if a.strength == b.strength then return a.name < b.name end
            return a.strength > b.strength
        end)
        drinkPreview = entries
    end

    function game.readDrinks(menu)
        updateDrinkPreview(menu, true)
        if not drinkPreview then
            return phrase("Ainda não há uma seleção de bebidas anunciada neste turno.",
                "No drink selection has been shown this turn.")
        end
        local lines = { phrase("Bebidas da roleta.", "Drinks shown for this turn.") }
        for _, drink in ipairs(drinkPreview) do
            local amount = drink.count == 1 and phrase("1 dose", "1 serving")
                or phrase("%d doses", "%d servings"):format(drink.count)
            local name = drink.name ~= "" and phrase(" de ", " of ") .. drink.name or ""
            lines[#lines + 1] = amount .. name .. phrase(", teor %d.", ", strength %d."):format(drink.strength)
        end
        return table.concat(lines, " ")
    end

    function game.menuPrompt(menu, count, control)
        if isClass(menu, "BCS_HandChoiceWidget") then
            if inPhase("BCS_SearchModeSubsystem") then return phrase("Escolha uma opção.", "Choose an option.") end
            return phrase("Escolha as bebidas da roleta.", "Choose the drinks for the roulette.")
        end
        if isClass(menu, "BCS_ChoiceListWidget") then
            return api.detailed() and phrase("Escolha uma opção.", "Choose an option.") or ""
        end
        if isClass(menu, "BCS_TutorialDialogWidget") then
            return api.detailed() and phrase("Instruções.", "Instructions.") or ""
        end
        if isClass(menu, "BCS_HandCheckWidget") then
            return phrase("Sua mão.", "Your hand.")
        end
        if isClass(menu, "BCS_StatusCheckWidget") then
            return phrase("Status do duelo.", "Showdown status.")
        end
        if isClass(menu, "BCS_HandCardsWidget") then
            if not valid(control) or (count or 0) == 0
                or call(find("BCS_InputLockSubsystem"), "IsInputLocked") == true then return "" end
            local discard = field(menu, "DiscardSelection")
            local required = call(discard, "GetRequiredCount")
            if type(required) == "number" and required > 0 then
                return phrase("Escolha %d carta(s) para descartar.", "Choose %d card(s) to discard."):format(required)
            end
            return api.detailed() and phrase("Escolha um truque ou uma ação.", "Choose a trick or action.")
                or phrase("Escolha um truque.", "Choose a trick.")
        end
        if api.detailed() and (count or 0) > 1 and (inPhase("BCS_MainGameSubsystem") or inPhase("BCS_SearchModeSubsystem")) then
            return phrase("Escolha uma opção.", "Choose an option.")
        end
        return ""
    end

    local function glassOptions(main, selection)
        local handler = field(main, "GlassPlacementHandler")
        local glasses = field(handler, "GlassesOnBoard")
        local registry = field(selection, "RegisteredActors")
        local board, options = {}, {}
        if not glasses or not registry then return options end
        for i = 1, #glasses do
            local glass = glasses[i]
            if valid(glass) then
                local index = call(handler, "GetDisplayIndex", glass)
                board[#board + 1] = { object = glass, index = type(index) == "number" and index or i, original = i }
            end
        end
        table.sort(board, function(a, b)
            if a.index == b.index then return a.original < b.original end
            -- DisplayIndex is relative to Femme; from the player's side a higher index is farther left.
            return a.index > b.index
        end)
        for position, entry in ipairs(board) do
            if api.safe(function() return registry:Contains(entry.object) end) then
                entry.position, entry.count = position, #board
                options[#options + 1] = entry
            end
        end
        return options
    end

    local function describeGlass(entry, targetIndex, targetCount)
        local glass, position, count = entry.object, entry.position, entry.count
        local numbered = phrase("Copo %d de %d", "Glass %d of %d"):format(position, count)
        local label = numbered
        if count == 3 then
            if api.detailed() then
                local sides = { phrase("esquerda", "left"), phrase("centro", "center"), phrase("direita", "right") }
                label = numbered .. ", " .. sides[position]
            else
                local sides = { phrase("Copo da esquerda", "Left glass"), phrase("Copo do centro", "Center glass"),
                    phrase("Copo da direita", "Right glass") }
                label = sides[position]
            end
        end
        if targetIndex then
            label = phrase("Alvo %d de %d. ", "Target %d of %d. "):format(targetIndex, targetCount) .. label
        end
        if field(glass, "bIsOpenedToPlayer") ~= true then
            return label .. phrase(". Teor oculto.", ". Hidden strength.")
        end
        local drink = field(glass, "DrinkData")
        local name = text(field(drink, "DrinkName"))
        local strength = text(field(glass, "GlassLabel"))
        if strength == "" then
            local alcohol = field(drink, "Alcohol")
            if type(alcohol) == "number" then strength = tostring(alcohol) end
        end
        if name ~= "" then label = label .. ". " .. name end
        if strength ~= "" then label = label .. phrase(". Teor ", ". Strength ") .. strength end
        return label .. "."
    end

    local function statusButton()
        local cached = field(cachedStatus, "OpenButton")
        if api.visible(cachedStatus) and api.visible(cached) and call(cached, "GetIsEnabled") == true then
            return cachedStatus, cached
        end
        local now = os.clock()
        if statusCheckedAt and now - statusCheckedAt < 0.6 then return end
        statusCheckedAt = now
        for _, widget in ipairs(FindAllOf("BCS_StatusCheckButton") or {}) do
            local button = field(widget, "OpenButton")
            if api.visible(widget) and api.visible(button) and call(button, "GetIsEnabled") == true then
                cachedStatus = widget
                return widget, button
            end
        end
    end

    local function objectName(actor)
        local names = interactNames[field(actor, "InteractPointID")]
        if names then return phrase(names[1], names[2]) end
        local name = text(field(actor, "FocusingText"))
        if name == "" then name = text(call(actor, "GetInteractActionText")) end
        return name
    end

    local function aimedObject()
        local search = inPhase("BCS_SearchModeSubsystem")
        local candidates = field(search, "InteractObjects")
        if not candidates then return end
        for i = 1, #candidates do
            local actor = candidates[i]
            if field(actor, "bIsFocused") == true and call(actor, "CanAcceptInteractInput") == true then
                local name = objectName(actor)
                local action = text(call(actor, "GetInteractActionText"))
                if action == "" then action = text(field(actor, "InteractActionText")) end
                local label = name ~= "" and name or action
                if name ~= "" and action ~= "" and name ~= action then label = name .. ". " .. action end
                if label ~= "" then return actor, label end
            end
        end
    end

    local function activeMeters(main)
        local player = field(field(main, "Player"), "DrinkerStatus")
        local femme = field(field(main, "Bartender"), "DrinkerStatus")
        local mine, myLimit = field(player, "AlcoholCurrent"), field(player, "AlcoholMax")
        local hers, herLimit = field(femme, "AlcoholCurrent"), field(femme, "AlcoholMax")
        if type(mine) ~= "number" or type(myLimit) ~= "number" or type(hers) ~= "number"
            or type(herLimit) ~= "number" or myLimit < 1 or herLimit < 1 then return end
        return { mine = mine, myLimit = myLimit, hers = hers, herLimit = herLimit, turn = field(main, "CurrentTurn") }
    end

    local function fullMeters(meters)
        return phrase("Sua embriaguez: %d de %d. Femme: %d de %d.", "Your intoxication: %d of %d. Femme: %d of %d.")
            :format(meters.mine, meters.myLimit, meters.hers, meters.herLimit)
    end

    local function announceMeterChanges(main)
        local current = activeMeters(main)
        local previous = previousMeters
        local detailed = api.detailed()
        if not current or not previous
            or (not detailed and type(current.turn) == "number" and type(previous.turn) == "number" and current.turn < previous.turn) then
            previousMeters = current
            return
        end
        local changes = {}
        local function addChange(key, label)
            local change = current[key] - previous[key]
            if change == 0 then return end
            local direction = change > 0 and phrase("mais", "plus") or phrase("menos", "minus")
            changes[#changes + 1] = ("%s, %s %d."):format(label, direction, math.abs(change))
        end
        addChange("mine", phrase("Sua embriaguez", "Your intoxication"))
        addChange("hers", phrase("Embriaguez de Femme", "Femme's intoxication"))
        addChange("myLimit", phrase("Seu limite de embriaguez", "Your intoxication limit"))
        addChange("herLimit", phrase("Limite de embriaguez de Femme", "Femme's intoxication limit"))
        if #changes == 0 or api.send("dialogue", detailed and fullMeters(current) or table.concat(changes, " ")) then
            previousMeters = current
        end
    end

    function game.readStatus()
        local meters = activeMeters(inPhase("BCS_MainGameSubsystem"))
        if not meters then return phrase("Sem placar de duelo nesta tela.", "No showdown scoreboard on this screen.") end
        local summary = fullMeters(meters)
        if type(meters.turn) == "number" then
            summary = phrase("Turno %d. ", "Turn %d. "):format(meters.turn + 1) .. summary
        end
        return summary
    end

    function game.openStatus(menu)
        if inPhase("BCS_MainGameSubsystem") and call(find("BCS_InputLockSubsystem"), "IsInputLocked") ~= true then
            local status = find("BCS_StatusCheckSubsystem")
            if isClass(menu, "BCS_StatusCheckWidget") and call(status, "IsStatusCheckOpen") == true then
                call(status, "CloseStatusCheck")
                return
            end
            local widget
            if isClass(menu, "BCS_HandChoiceWidget") then
                widget = field(menu, "HandCheckButton")
            elseif not valid(menu) or isClass(menu, "BCS_HandCardsWidget") then
                widget = statusButton()
            end
            local button = field(widget, "OpenButton")
            if api.visible(widget) and api.visible(button) and call(button, "GetIsEnabled") == true then
                call(widget, "HandleClicked")
                return
            end
        end
        api.send("review", phrase("Ver status ou Ver mão indisponível nesta tela.",
            "View status or View hand is unavailable on this screen."))
    end

    local function distanceSquared(a, b)
        return api.safe(function()
            return (a.X - b.X)^2 + (a.Y - b.Y)^2 + (a.Z - b.Z)^2
        end)
    end

    local function exploration(menu)
        if valid(menu) or call(find("BCS_InputLockSubsystem"), "IsInputLocked") == true then return end
        local search = inPhase("BCS_SearchModeSubsystem")
        if not search or valid(field(search, "CurrentInteractingObject")) then return end
        local controller = find("BCS_PlayerController")
        local camera = field(controller, "PlayerCameraManager")
        local origin = call(camera, "GetCameraLocation")
        if origin then return search, controller, camera, origin end
    end

    local function closingTutorial()
        return tutorialUntil and os.clock() < tutorialUntil and inPhase("BCS_SearchModeSubsystem")
    end

    local function prepareSearchControls()
        if valid(searchControls.context) then return end
        local context = StaticFindObject("/Game/Bacchus/Gameplay/Input/IMC_Search.IMC_Search")
        local library = StaticFindObject("/Script/EnhancedInput.Default__EnhancedInputLibrary")
        local defaults = field(context, "DefaultKeyMappings")
        local mappings = defaults and api.safe(function() return defaults.Mappings end) or field(context, "Mappings")
        if not mappings or not valid(library) then return end

        api.safe(function()
            local interact, changed
            for i = #mappings, 1, -1 do
                local mapping = mappings[i]
                local action = api.name(mapping.Action)
                local key = text(mapping.Key.KeyName)
                if action == "IA_Interact" then interact = mapping.Action end
                if (action == "IA_Move" and (key == "Left" or key == "Right"))
                    or (action == "IA_Interact" and key == "E") then
                    context:UnmapKey(mapping.Action, mapping.Key)
                    changed = true
                end
            end
            if changed then
                library:RequestRebuildControlMappingsUsingContext(context, true)
            end
            for i = 1, #mappings do
                local mapping = mappings[i]
                local action, key = api.name(mapping.Action), text(mapping.Key.KeyName)
                if (action == "IA_Move" and (key == "Left" or key == "Right"))
                    or (action == "IA_Interact" and key == "E") then return end
            end
            if valid(interact) then
                searchControls = { context = context, interact = interact, library = library }
            end
        end)
    end

    local function availableObject(actor)
        return valid(actor) and field(actor, "bHidden") ~= true
            and call(actor, "GetActorEnableCollision") ~= false
    end

    local function nearbyOptions(search, origin)
        local candidates = field(search, "InteractObjects")
        local options = {}
        if not candidates then return options end
        for i = 1, #candidates do
            local actor = candidates[i]
            local position = call(actor, "K2_GetActorLocation")
            local distance = position and distanceSquared(origin, position)
            local address = call(actor, "GetAddress")
            if distance and address and availableObject(actor) then
                local name = objectName(actor)
                if name == "" then name = phrase("Objeto interativo %d", "Interactive object %d"):format(i) end
                options[#options + 1] = {
                    actor = actor, name = name, position = position, address = address, distance = math.sqrt(distance),
                }
            end
        end
        table.sort(options, function(a, b)
            if a.distance == b.distance then return a.address < b.address end
            return a.distance < b.distance
        end)
        return options
    end

    local function selectedOption(options)
        for i, option in ipairs(options or {}) do
            if option.address == nearby.target then return option, i end
        end
    end

    local function updateTargetPosition(option, origin)
        option.position = call(option.actor, "K2_GetActorLocation") or option.position
        option.distance = math.sqrt(distanceSquared(origin, option.position) or option.distance ^ 2)
    end

    local function validApproach(actor, origin, position)
        if field(actor, "bInteractOnlyFromFront") ~= true then return true end
        local rotation = call(actor, "K2_GetActorRotation")
        return api.safe(function()
            local yaw = math.rad(rotation.Yaw + (field(actor, "InteractFrontYawOffset") or 0))
            return (origin.X - position.X) * math.cos(yaw) + (origin.Y - position.Y) * math.sin(yaw) >= 0
        end) == true
    end

    local function withinReach(option, controller, origin)
        local actor = option.actor
        if option.distance > INTERACT_RANGE or call(actor, "CanAcceptInteractInput") ~= true then return false end
        if field(actor, "bIsFocused") == true then return true end
        if not validApproach(actor, origin, option.position) then return false end
        local clear = call(controller, "LineOfSightTo", actor, origin, false) == true
        if not clear then
            local pawn = call(controller, "K2_GetPawn")
            local body = call(pawn, "K2_GetActorLocation")
            clear = body ~= nil and call(controller, "LineOfSightTo", actor, body, false) == true
        end
        local now = os.clock()
        if clear then
            nearby.clearAddress, nearby.clearAt = option.address, now
            return true
        end
        -- Keep a just-confirmed route when the camera reaches the surface of the same object.
        return option.distance <= 80 and nearby.clearAddress == option.address and now - nearby.clearAt <= 0.55
    end

    local function bearing(camera, origin, position)
        local rotation = call(camera, "GetCameraRotation")
        return api.safe(function()
            local yaw = math.rad(rotation.Yaw)
            local dx, dy = position.X - origin.X, position.Y - origin.Y
            local side = -math.sin(yaw) * dx + math.cos(yaw) * dy
            local front = math.cos(yaw) * dx + math.sin(yaw) * dy
            local length = math.sqrt(side * side + front * front)
            return { pan = length > 0 and side / length or 0, behind = front < 0 }
        end) or { pan = 0, behind = false }
    end

    local function cuePacket(kind, direction)
        local gain = kind == "target" and 0.85 or 0.72
        if direction.behind then gain = gain * 0.72 end
        return ("%s %.3f %.3f"):format(kind, direction.pan, gain):gsub(",", ".")
    end

    local function targetText(option, camera, origin, full)
        local direction = bearing(camera, origin, option.position)
        local label = direction.pan < -0.42 and phrase("à esquerda", "left")
            or direction.pan > 0.42 and phrase("à direita", "right")
            or direction.behind and phrase("atrás", "behind") or phrase("à frente", "ahead")
        if direction.behind and math.abs(direction.pan) > 0.42 then
            label = label .. phrase(", para trás", ", behind")
        end
        if not full and not api.detailed() then return option.name .. ". " .. label .. ".", direction end
        local distance = math.floor(option.distance / 10 + 0.5) / 10
        local unit = distance == 1 and phrase("metro", "meter") or phrase("metros", "meters")
        local number = ("%.1f"):format(distance):gsub("%.0$", "")
        local locale = api.language()
        if locale == "pt" or locale == "es" or locale == "es-419" or locale == "fr" or locale == "tr"
            or locale == "de" or locale == "it" or locale == "pl" or locale == "ru" then
            number = number:gsub("%.", ",")
        end
        return option.name .. ". " .. label .. ", " .. number .. " " .. unit .. ".", direction
    end

    function game.chooseNearby(menu, step)
        local search, controller, camera, origin = exploration(menu)
        if not search then
            if closingTutorial() then queuedRadarStep = (queuedRadarStep or 0) + step end
            return
        end
        local options = nearby.options
        if not options or #options == 0 then
            options = nearbyOptions(search, origin)
            nearby.options = options
        end
        local _, current = selectedOption(options)
        local index = current or (step < 0 and 1 or #options)
        for _ = 1, #options do
            index = (index - 1 + step) % #options + 1
            local chosen = options[index]
            if availableObject(chosen.actor) then
                updateTargetPosition(chosen, origin)
                nearby.target = chosen.address
                navigationRoute = nil
                nearby.nextBeep = os.clock() + 0.39
                local label, direction = targetText(chosen, camera, origin)
                if api.detailed() then label = label .. phrase(" Objeto %d de %d.", " Object %d of %d."):format(index, #options) end
                api.send("tracked-target", cuePacket("target", direction) .. "\t" .. label)
                return
            end
        end
        nearby.scanAt = nil
        api.send("review", phrase("Nenhum objeto interativo próximo.", "No nearby interactive objects."))
    end

    function game.focusNearby(menu)
        local search, controller, _, origin = exploration(menu)
        if not search then return end
        local options = nearbyOptions(search, origin)
        local chosen = selectedOption(options) or options[1]
        if not chosen then
            api.send("review", phrase("Nenhum objeto interativo próximo.", "No nearby interactive objects."))
            return
        end
        nearby.target = chosen.address
        nearby.options, nearby.scanAt = options, nil
        local mathLibrary = StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
        local rotation = call(mathLibrary, "FindLookAtRotation", origin, chosen.position)
        if rotation and api.safe(function()
            controller:SetControlRotation(rotation)
            return true
        end) then
            api.send("review", phrase("Mirando em ", "Looking toward ") .. chosen.name .. ".")
        else
            api.send("review", phrase("Objeto próximo: ", "Nearby object: ") .. chosen.name .. ".")
        end
    end

    local function turnCamera(controller, degrees)
        local rotation = call(controller, "GetControlRotation")
        if rotation then
            api.safe(function()
                rotation.Yaw = rotation.Yaw + degrees
                controller:SetControlRotation(rotation)
            end)
        end
    end

    function game.turnInExploration(menu, step, arrow)
        local search, controller = exploration(menu)
        if search and (not arrow or valid(searchControls.context)) then
            turnCamera(controller, step * (arrow and 4 or 20))
        end
    end

    local function stopNavigation(message)
        navigationRoute = nil
        if message then api.send("review", message) end
    end

    local function playWalkingStep(route, search, pawn, position, grounded)
        local previous = route.stepPosition
        route.stepPosition = grounded and { X = position.X, Y = position.Y } or nil
        if not previous or not grounded then
            route.stepDistance = 25
            return
        end
        local dx, dy = position.X - previous.X, position.Y - previous.Y
        local distance = math.sqrt(dx * dx + dy * dy)
        if distance == 0 then return end
        if distance > 90 then
            route.stepDistance = 25
            return
        end
        route.stepDistance = route.stepDistance + distance
        if route.stepDistance < 55 then return end
        route.stepDistance = route.stepDistance - 55
        route.rightFoot = not route.rightFoot
        local surface = call(search, "IsLoseSearch") == true and "Toilet" or "Bar"
        local name = "Footstep_" .. surface .. (route.rightFoot and "_R" or "_L")
        local sound = StaticFindObject("/Game/Bacchus/Audio/SE/Footstep/" .. name .. "." .. name)
        local audio = StaticFindObject("/Script/Engine.Default__GameplayStatics")
        if valid(sound) then
            call(audio, "SpawnSound2D", pawn, sound, 0.8, 1, 0, nil, false, true)
        end
    end

    local function lookAtTarget(controller, origin, position, walking)
        if not valid(lookLibrary) then lookLibrary = StaticFindObject("/Script/Engine.Default__KismetMathLibrary") end
        local rotation = call(lookLibrary, "FindLookAtRotation", origin, position)
        if rotation then
            if walking and math.abs(position.Z - origin.Z) > 185 then
                api.safe(function() rotation.pitch = math.max(-20, math.min(20, rotation.pitch)) end)
            end
            call(controller, "SetControlRotation", rotation)
        end
    end

    local function announceArrival(chosen, controller, origin)
        lookAtTarget(controller, origin, chosen.position)
        stopNavigation(chosen.name .. phrase(". Ao alcance. Pressione E.", ". In reach. Press E."))
    end

    local traceColor = { R = 0, G = 0, B = 0, A = 0 }
    local gridStep = 48
    local entranceStopRange = 215
    local gridMoves = { {1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1} }

    local function supportedPoint(search, x, y, fromZ)
        local feet = fromZ - search.height
        local hit = {}
        local found = call(search.trace, "LineTraceSingle", search.pawn,
            { X = x, Y = y, Z = feet + 42 }, { X = x, Y = y, Z = feet - 50 },
            0, false, {}, 0, hit, true, traceColor, traceColor, 0)
        local result = hit.OutHit or hit
        local point, normal = result.ImpactPoint, result.ImpactNormal
        if found == true and point and normal and normal.Z >= 0.7 then
            return { X = x, Y = y, Z = point.Z + search.height }
        end
    end

    local function beginDetour(route, pawn, position, goal, eyeHeight)
        local capsule = field(pawn, "CapsuleComponent")
        local start = { X = position.X, Y = position.Y, Z = position.Z }
        route.search = { pawn = pawn, start = start, goal = goal, eyeHeight = eyeHeight,
            trace = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"),
            radius = call(capsule, "GetScaledCapsuleRadius") or 34,
            height = call(capsule, "GetScaledCapsuleHalfHeight") or 88,
            profile = call(capsule, "GetCollisionProfileName"),
            open = { { point = start, x = 0, y = 0, cost = 0, score = 0 } }, costs = { ["0:0"] = 0 },
            expanded = 0, staging = route.entrance ~= nil, stopRange = math.min(140, route.arrivalRange),
            bathroomExit = route.bathroomExit and math.abs(position.Z - goal.Z) < 150 }
        route.replans = route.replans + 1
        if not route.entrance then
            api.send("dialogue", phrase("Procurando outra passagem.", "Looking for another passage."))
        end
    end

    local function pathFromNode(node)
        local points = {}
        while node.previous do
            table.insert(points, 1, node.point)
            node = node.previous
        end
        return points
    end

    local function findDetour(search, controller, target)
        for _ = 1, 3 do
            if #search.open == 0 or search.expanded >= 2400 then
                if search.closest and search.closest.previous then
                    return pathFromNode(search.closest), true
                end
                return nil, true
            end
            local index = 1
            for i = 2, #search.open do
                if search.open[i].score < search.open[index].score then index = i end
            end
            local node = table.remove(search.open, index)
            search.expanded = search.expanded + 1
            local point = node.point
            local eyes = { X = point.X, Y = point.Y, Z = point.Z + search.eyeHeight }
            local range = search.staging and entranceStopRange or search.stopRange
            local distance = distanceSquared(eyes, search.goal) or math.huge
            if search.staging and distance < (search.closestDistance or math.huge) then
                search.closest, search.closestDistance = node, distance
            end
            -- In the bathroom the door mesh can block Unreal's visibility test even from
            -- the open aisle. The capsule sweep checks the route and arrival checks interaction.
            if node.previous and distance <= (search.staging and range or INTERACT_RANGE) ^ 2
                and (search.staging or (validApproach(target, eyes, search.goal)
                    and (search.bathroomExit or call(controller, "LineOfSightTo", target, eyes, false) == true
                        or call(controller, "LineOfSightTo", target, point, false) == true))) then
                if distance <= range ^ 2 then return pathFromNode(node), true end
                if distance < (search.closestDistance or math.huge) then
                    search.closest, search.closestDistance = node, distance
                end
            end
            for _, move in ipairs(gridMoves) do
                local i, j = node.x + move[1], node.y + move[2]
                local x, y = search.start.X + i * gridStep, search.start.Y + j * gridStep
                local cost = node.cost + gridStep * math.sqrt(move[1]^2 + move[2]^2)
                local key = i .. ":" .. j
                if cost < (search.costs[key] or math.huge) then
                    local nextPoint = supportedPoint(search, x, y, point.Z)
                    local middle = nextPoint and supportedPoint(search, (point.X + x) / 2, (point.Y + y) / 2, point.Z)
                    if middle then
                        local profile = search.profile
                        local hit = call(search.trace, profile and "CapsuleTraceSingleByProfile" or "CapsuleTraceSingle",
                            search.pawn, point, nextPoint, search.radius * 0.92,
                            math.max(search.radius, search.height - 10), profile or 0,
                            false, {}, 0, {}, true, traceColor, traceColor, 0)
                        if hit == false then
                            search.costs[key] = cost
                            local remaining = math.sqrt((x - search.goal.X)^2 + (y - search.goal.Y)^2)
                            search.open[#search.open + 1] = { point = nextPoint, x = i, y = j,
                                cost = cost, score = cost + remaining, previous = node }
                        end
                    end
                end
            end
        end
    end

    local function bathroomEntrance(search, chosen, position)
        -- DoorToBar is the bathroom-side return door, below the main bar.
        if field(chosen.actor, "InteractPointID") ~= BAR_DOOR_ID or position.Z - chosen.position.Z < 185 then return end
        local actors = field(search, "InteractObjects")
        for i = 1, actors and #actors or 0 do
            local actor = actors[i]
            if field(actor, "InteractPointID") == 14 then
                local entrance = call(actor, "K2_GetActorLocation")
                if entrance and math.abs(entrance.Z - position.Z) < 150 then
                    return { actor = actor, position = entrance }
                end
            end
        end
    end

    local function announceEntrance(entrance)
        if availableObject(entrance.actor) then
            stopNavigation(phrase("Selecione a Porta do banheiro no radar e pressione E para abrir a passagem.",
                "Select the bathroom door on the radar and press E to open the passage."))
            return
        end
        local detail = text(field(entrance.actor, "FocusingText"))
        stopNavigation(detail ~= "" and detail
            or phrase("A passagem do banheiro está fechada.", "The bathroom passage is closed."))
    end

    function game.toggleNavigation(menu, dialogue)
        if navigationRoute or queuedNavigation then
            queuedNavigation = nil
            stopNavigation(phrase("Autonavegação cancelada.", "Auto-navigation cancelled."))
            return
        end
        local search, controller, _, origin = exploration(menu)
        if not search or call(dialogue, "IsWaitingForNext") == true then
            if closingTutorial() then queuedNavigation = true end
            return
        end
        if queuedRadarStep then
            queuedNavigation = true
            return
        end
        if not nearby.options then nearby.options = nearbyOptions(search, origin) end
        local chosen = selectedOption(nearby.options)
        if not chosen or not availableObject(chosen.actor) then
            api.send("review", phrase("Escolha um alvo com U ou I.", "Select a target with U or I."))
            return
        end
        updateTargetPosition(chosen, origin)
        lookAtTarget(controller, origin, chosen.position, true)
        local barDoor = field(chosen.actor, "InteractPointID") == BAR_DOOR_ID
        local arrivalRange = barDoor and BAR_DOOR_WALK_RANGE or INTERACT_RANGE
        if chosen.distance <= arrivalRange and withinReach(chosen, controller, origin) then
            announceArrival(chosen, controller, origin)
            return
        end
        local pawn = call(controller, "K2_GetPawn")
        local start = call(pawn, "K2_GetActorLocation")
        if not start then return end
        local goal = { X = chosen.position.X, Y = chosen.position.Y, Z = start.Z }
        local library = StaticFindObject("/Script/NavigationSystem.Default__NavigationSystemV1")
        local path = call(library, "FindPathToLocationSynchronously", pawn, start, goal, pawn, nil)
        local waypoints = {}
        local points = field(path, "PathPoints")
        if points and call(path, "IsPartial") ~= true then
            for i = 2, #points do
                local point = points[i]
                waypoints[#waypoints + 1] = { X = point.X, Y = point.Y, Z = point.Z }
            end
        end
        local direct = #waypoints == 0
        if direct then waypoints[1] = goal end
        navigationRoute = { target = chosen.address, points = waypoints, index = 1,
            progress = { X = start.X, Y = start.Y, Z = start.Z }, progressAt = os.clock(),
            replans = 0, arrivalRange = arrivalRange, bathroomExit = barDoor and call(search, "IsLoseSearch") == true }
        api.send("review", phrase("Caminhando até ", "Walking toward ") .. chosen.name .. ".")
        if direct and call(controller, "LineOfSightTo", chosen.actor, origin, false) ~= true then
            beginDetour(navigationRoute, pawn, start, chosen.position, origin.Z - start.Z)
        end
    end

    function game.motionActive()
        return motionEnabled or navigationRoute ~= nil or queuedNavigation or queuedRadarStep ~= nil
    end

    function game.updateMotion(menu, dialogue)
        local now = os.clock()
        local elapsed = motionTick and math.min(0.05, now - motionTick) or 0
        motionTick = now
        local search, controller, _, origin = exploration(menu)
        if not search or call(dialogue, "IsWaitingForNext") == true then
            if closingTutorial() then return end
            queuedNavigation, queuedRadarStep = nil, nil
            stopNavigation()
            return
        end
        if queuedRadarStep then
            local delta = queuedRadarStep
            queuedRadarStep = nil
            local step = delta < 0 and -1 or 1
            for _ = 1, math.abs(delta) do game.chooseNearby(menu, step) end
        end
        if queuedNavigation then
            queuedNavigation = nil
            game.toggleNavigation(menu, dialogue)
        end
        if not navigationRoute and valid(searchControls.context) then
            leftKey = leftKey or { KeyName = FName("Left") }
            rightKey = rightKey or { KeyName = FName("Right") }
            local left = call(controller, "IsInputKeyDown", leftKey) == true
            local right = call(controller, "IsInputKeyDown", rightKey) == true
            if left ~= right then turnCamera(controller, (right and 1 or -1) * 120 * elapsed) end
        end
        local route = navigationRoute
        if not route then return end
        local chosen = selectedOption(nearby.options)
        if not chosen or chosen.address ~= route.target or not availableObject(chosen.actor) then
            stopNavigation()
            return
        end
        updateTargetPosition(chosen, origin)
        lookAtTarget(controller, origin, chosen.position, true)
        if chosen.distance <= route.arrivalRange and withinReach(chosen, controller, origin) then
            announceArrival(chosen, controller, origin)
            return
        end
        local pawn = call(controller, "K2_GetPawn")
        local position = call(pawn, "K2_GetActorLocation")
        if not position then stopNavigation(); return end
        local falling = call(call(pawn, "GetMovementComponent"), "IsFalling") == true
        playWalkingStep(route, search, pawn, position, not falling)
        if falling then return end
        if route.entrance and (distanceSquared(origin, route.entrance.position) or math.huge) <= entranceStopRange ^ 2 then
            announceEntrance(route.entrance)
            return
        end
        if route.search then
            local points, finished = findDetour(route.search, controller, chosen.actor)
            if not finished then return end
            route.search = nil
            if not points then
                if withinReach(chosen, controller, origin) then
                    announceArrival(chosen, controller, origin)
                    return
                end
                if route.entrance then
                    stopNavigation(phrase("A Porta para o bar fica além da entrada do banheiro. Não encontrei uma passagem livre.",
                        "The door to the bar is beyond the bathroom entrance. No open passage was found."))
                    return
                end
                local entrance = bathroomEntrance(search, chosen, position)
                if entrance then
                    route.entrance = entrance
                    api.send("dialogue", phrase("Vou até a entrada do banheiro.", "Heading to the bathroom entrance."))
                    beginDetour(route, pawn, position, entrance.position, origin.Z - position.Z)
                    return
                end
                stopNavigation(phrase("Não encontrei uma passagem até o alvo.", "No passage to the target was found."))
                return
            end
            route.points, route.index, route.progressAt = points, 1, now
        end
        if (distanceSquared(position, route.progress) or 0) >= 8 ^ 2 then
            route.progress = { X = position.X, Y = position.Y, Z = position.Z }
            route.progressAt = now
        end
        while route.index <= #route.points do
            local point = route.points[route.index]
            local x, y = point.X - position.X, point.Y - position.Y
            local distance = math.sqrt(x * x + y * y)
            if distance > (route.replans > 0 and 14 or 22) then
                if now - route.progressAt > 0.65 then
                    break
                end
                call(pawn, "AddMovementInput", { X = x / distance, Y = y / distance, Z = 0 },
                    math.min(0.55, distance / 65), false)
                return
            end
            route.index = route.index + 1
        end
        if route.entrance and route.index > #route.points then
            announceEntrance(route.entrance)
            return
        end
        if route.index > #route.points and withinReach(chosen, controller, origin) then
            announceArrival(chosen, controller, origin)
            return
        end
        if route.replans < 3 then
            beginDetour(route, pawn, position, route.entrance and route.entrance.position or chosen.position,
                origin.Z - position.Z)
            return
        end
        stopNavigation(phrase("Autonavegação interrompida. Não foi possível alcançar o alvo.",
            "Auto-navigation stopped. Could not reach the target."))
    end

    local function suspendTracking()
        stopNavigation()
        queuedNavigation, queuedRadarStep = nil, nil
        motionEnabled, motionTick = false, nil
        if nearby.nextBeep then api.send("earcon-stop", "") end
        nearby.nextBeep, nearby.options, nearby.scanAt = nil, nil, nil
        nearby.clearAddress, nearby.clearAt = nil, nil
    end

    function game.interactNearby(menu, dialogue, priority)
        if not priority and (tutorialOpen or isClass(menu, "BCS_TutorialDialogWidget")) then
            tutorialUntil = os.clock() + 2.5
            return
        end
        local search, controller, _, origin = exploration(menu)
        if not search or call(dialogue, "IsWaitingForNext") == true then return end
        prepareSearchControls()
        local ownsKey = priority and valid(searchControls.context)
        if not ownsKey and valid(aimedObject()) then return end
        local now = os.clock()
        if nearby.usedAt and now - nearby.usedAt < 0.4 then return end

        local chosen = selectedOption(nearby.options)
        local target
        if chosen and availableObject(chosen.actor) then
            updateTargetPosition(chosen, origin)
            if withinReach(chosen, controller, origin) then target = chosen.actor end
        end
        if not target and ownsKey then
            local subsystem = find("EnhancedInputLocalPlayerSubsystem")
            local pressed = call(searchControls.library, "MakeInputActionValueOfType", 1, 0, 0, 0)
            if pressed and api.safe(function()
                subsystem:InjectInputForAction(searchControls.interact, pressed, {}, {})
                return true
            end) then
                return
            end
            target = aimedObject()
        end
        if not valid(target) then return end
        if api.safe(function()
            target:Interacted()
            return true
        end) then
            nearby.usedAt = now
            suspendTracking()
        end
    end

    local function updateExploration(menu, dialogue)
        local search, controller, camera, origin = exploration(menu)
        if not search or (field(dialogue, "bDialogueVisible") == true and call(dialogue, "IsWaitingForNext") == true) then
            if closingTutorial() then return end
            suspendTracking()
            if not inPhase("BCS_SearchModeSubsystem") then nearby = { seen = {} } end
            return
        end
        prepareSearchControls()
        motionEnabled = true

        local now = os.clock()
        if not nearby.scanAt or now >= nearby.scanAt then
            nearby.options = nearbyOptions(search, origin)
            nearby.scanAt = now + 0.55
            local seen, new = {}, {}
            for _, option in ipairs(nearby.options) do
                seen[option.address] = true
                if not nearby.seen[option.address] then new[#new + 1] = option.name end
            end
            local announced = #new == 0
            if not announced then
                local names = table.concat(new, ", ", 1, math.min(#new, 4))
                if #new > 4 then names = names .. phrase(" e mais %d", " and %d more"):format(#new - 4) end
                local message = phrase("Objetos no radar. ", "Objects on the radar. ") .. names .. "."
                if not api.detailed() then message = phrase("Radar. ", "Radar. ") .. names .. "." end
                announced = api.send("dialogue", message)
            end
            if announced then nearby.seen = seen end
        end
        local chosen = selectedOption(nearby.options)
        if not chosen or not availableObject(chosen.actor) then
            if nearby.nextBeep then api.send("earcon-stop", "") end
            nearby.target, nearby.nextBeep = nil, nil
            return
        end
        updateTargetPosition(chosen, origin)
        local label, direction = targetText(chosen, camera, origin)
        if not nearby.nextBeep or now >= nearby.nextBeep then
            api.send("earcon", cuePacket("proximity", direction))
            local fraction = math.max(0, math.min(1, (chosen.distance - 65) / (NEARBY_RANGE - 65)))
            nearby.nextBeep = now + 0.24 + 0.93 * fraction
        end
        if navigationRoute then return label end
        if withinReach(chosen, controller, origin) then return label, chosen end
        return label
    end

    local function registeredAction(selection)
        local registry = field(selection, "RegisteredActors")
        if not registry or #registry == 0 or call(selection, "IsSelectionEnabled") ~= true then return end
        local actor = field(selection, "SelectedActor")
        if not valid(actor) then actor = field(selection, "DefaultActor") end
        if not valid(actor) then return end
        if not api.safe(function() return registry:Contains(actor) end) then return end
        local label
        if isClass(actor, "BCS_SkillItem") then label = cardLabel(actor) end
        if isClass(actor, "BCS_InteractObject") then
            label = text(field(actor, "FocusingText"))
            if label == "" then label = text(call(actor, "GetInteractActionText")) end
        end
        if label and label ~= "" then
            return actor, label
        end
    end

    function game.repeatAction(menu)
        if valid(menu) then return game.menuPrompt(menu) end
        return activeAction or ""
    end

    function game.actionHelp(menu, control)
        if isClass(menu, "BCS_HandChoiceWidget") then
            if inPhase("BCS_SearchModeSubsystem") then
                return phrase(" Use as setas esquerda e direita. Pressione Enter para confirmar.", " Use left or right. Press Enter to confirm."):match("^%s*(.-)%s*$")
            end
            return phrase("Use as setas para escolher e Enter para confirmar. B lê as bebidas. C lê as moedas.",
                "Use the arrows to choose and Enter to confirm. B reads the drinks. C reads your coins.")
        end
        local card = game.describeHandCard(control, menu)
        if card then return card .. ". " .. phrase("Use as setas para navegar pela mão.", "Use the arrows to review the hand.") end
        if activeGlassHelp then return activeGlassHelp end
        local _, _, camera, origin = exploration(menu)
        if origin then
            local help = phrase("U e I alternam entre os objetos. P inicia a autonavegação. F5 mira no alvo. E interage quando o alvo está ao alcance.",
                "U and I cycle through objects. P starts auto-navigation. F5 faces the target. E interacts in reach.")
            local target = selectedOption(nearby.options)
            if target then
                updateTargetPosition(target, origin)
                help = targetText(target, camera, origin, true) .. " " .. help
            end
            return help
        end
    end

    function game.update(menu, dialogue)
        activeGlassHelp = nil
        local tutorial = isClass(menu, "BCS_TutorialDialogWidget")
        if tutorialOpen and not tutorial then tutorialUntil = os.clock() + 2.5 end
        tutorialOpen = tutorial
        updateDrinkPreview(menu, false)
        local main = inPhase("BCS_MainGameSubsystem")
        announceMeterChanges(main)

        local selection = find("BCS_ActorSelectionSubsystem")
        local selecting = call(selection, "IsSelectionEnabled") == true
        local trick = field(main, "TrickCancelSkillItem")
        if not selecting or not valid(trick) then announcedTarget = nil end
        local explorationAction, readyTarget = updateExploration(menu, dialogue)

        if valid(menu) or call(find("BCS_InputLockSubsystem"), "IsInputLocked") == true then
            stateKey, previousGlass, activeAction = nil, nil, nil
            return
        end

        local key, message, kind, firstGlassPrompt, firstTargetPrompt
        local options = valid(main) and selecting and glassOptions(main, selection) or {}
        if #options > 0 then
            local actor = field(selection, "SelectedActor")
            local address = call(actor, "GetAddress")
            local selected
            for i, option in ipairs(options) do
                if address == call(option.object, "GetAddress") then selected = i; break end
            end
            if valid(trick) then
                local name = text(field(trick, "ItemName"))
                local prompt = phrase("Escolha um copo como alvo da carta.", "Choose a glass as the card's target.")
                if name ~= "" then prompt = name .. ". " .. prompt end
                local count = #options == 1 and phrase(" Um alvo válido.", " One valid target.")
                    or phrase(" %d alvos válidos.", " %d valid targets."):format(#options)
                prompt = prompt .. count
                activeGlassHelp = prompt .. phrase(" Use esquerda ou direita. Confirme com Enter.",
                    " Use left or right. Press Enter to confirm.")
                local detail = selected and describeGlass(options[selected], selected, #options) or ""
                activeAction = detail ~= "" and (prompt .. " " .. detail) or prompt
                local actionKey = "trick-target:" .. tostring(call(trick, "GetAddress"))
                key = actionKey .. "|" .. detail .. "|" .. #options
                if announcedTarget ~= actionKey then firstTargetPrompt = actionKey end
                message, kind = firstTargetPrompt and activeAction or detail, "focus"
                previousGlass = nil
            else
                local prompt = phrase("Escolha um copo.", "Choose a glass.")
                local extra = ""
                if api.detailed() then
                    extra = #options == 1 and phrase(" Um copo disponível.", " One glass available.")
                        or phrase(" %d copos disponíveis.", " %d glasses available."):format(#options)
                end
                local status, button = statusButton()
                local statusFocused = call(button, "HasAnyUserFocus") == true
                if not selected and valid(status) then
                    statusFocused = statusFocused or (previousGlass and field(selection, "CurrentInputMode") == 1)
                end
                activeGlassHelp = prompt .. phrase(" Use esquerda ou direita. Confirme com Enter. B lê as bebidas. C lê as moedas. M abre Ver status quando disponível.",
                    " Use left or right. Press Enter to confirm. B reads the drinks. C reads your coins. M opens View status when available.")
                local detail = selected and describeGlass(options[selected])
                    or (statusFocused and phrase("Ver status.", "View status.") or "")
                activeAction = prompt .. extra .. (detail ~= "" and " " .. detail or "")
                local actionKey = "glass:" .. tostring(field(main, "CurrentTurn")) .. ":"
                    .. tostring(field(main, "CurrentPhase"))
                key = actionKey .. "|" .. detail
                if announcedGlassPrompt ~= actionKey then firstGlassPrompt = actionKey end
                message = firstGlassPrompt and activeAction or detail
                kind = firstGlassPrompt and "dialogue" or "focus"
                if selected then previousGlass = address end
            end
        else
            announcedTarget = nil
            previousGlass = nil
            local actor, label = aimedObject()
            local target, targetLabel = registeredAction(selection)
            if readyTarget then
                local instruction = phrase("Pressione E para interagir com o alvo.", "Press E to interact with the target.")
                if not valid(actor) or call(actor, "GetAddress") == readyTarget.address then
                    instruction = phrase("Pressione E ou Enter para interagir.", "Press E or Enter to interact.")
                end
                key = "tracked-interact:" .. tostring(readyTarget.address) .. ":" .. instruction
                message = readyTarget.name .. phrase(". Ao alcance.", ". In reach.")
                if api.detailed() then explorationAction = explorationAction .. " " .. instruction end
                kind = "dialogue"
            elseif valid(actor) and not navigationRoute then
                key = "interact:" .. tostring(call(actor, "GetAddress")) .. ":" .. label
                message = label
                kind = "focus"
            elseif valid(target) then
                key = "target:" .. tostring(call(target, "GetAddress")) .. ":" .. targetLabel
                message, kind = targetLabel, "focus"
            elseif field(dialogue, "bDialogueVisible") == true and call(dialogue, "IsWaitingForNext") == true then
                key = "continue:" .. tostring(field(dialogue, "DialogueRequestId"))
                message, kind = phrase("Aperte Enter para continuar.", "Press Enter to continue."), "dialogue"
            end
            activeAction = readyTarget and explorationAction or message or explorationAction
        end
        if stateKey ~= key and (not message or message == "" or api.send(kind, message)) then
            stateKey = key
            if firstGlassPrompt then announcedGlassPrompt = firstGlassPrompt end
            if firstTargetPrompt then announcedTarget, announcedGlassPrompt = firstTargetPrompt, nil end
        end
    end

    function game.reset()
        objects = {}
        stateKey, announcedGlassPrompt, announcedTarget, previousGlass, activeAction, previousMeters = nil, nil, nil, nil, nil, nil
        activeGlassHelp = nil
        cachedStatus, statusCheckedAt = nil, nil
        nearby = { seen = {} }
        navigationRoute, motionTick, motionEnabled = nil, nil, false
        tutorialOpen, tutorialUntil, queuedRadarStep, queuedNavigation = nil, nil, nil, nil
        drinkTurn, drinkPreview, previewCheckedAt = nil, nil, nil
    end
    return game
end
