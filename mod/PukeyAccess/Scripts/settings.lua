return function(api)
    local call, field, valid = api.call, api.field, api.valid
    local settings = {}
    local name = "Pukey Access"
    local languages = { "game", "pt", "en" }
    local path = (os.getenv("LOCALAPPDATA") or api.directory) .. "/PukeyAccess.ini"
    local language, subtitles, detailed = 1, true, false
    local page, attempted
    local hiddenCaptions = {}
    local hooks, activate = {}, nil

    local file = io.open(path, "r")
    if file then
        for line in file:lines() do
            local key, value = line:match("^([a-z]+)=([a-z%d]+)%s*$")
            if key == "language" then
                for i, code in ipairs(languages) do
                    if code == value then language = i; break end
                end
            elseif key == "subtitles" and (value == "0" or value == "1") then
                subtitles = value == "1"
            elseif key == "verbosity" and (value == "short" or value == "detailed") then
                detailed = value == "detailed"
            end
        end
        file:close()
    end

    local function phrase(pt, en)
        return api.english() and en or pt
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

    local function displayValues()
        local languageNames = { phrase("Mesmo do jogo", "Same as game"), "Português", "English" }
        setText(field(page.rows[1], "NavText"), phrase("Idioma do mod", "Mod language"))
        setText(field(page.rows[1], "ValueText"), languageNames[language])
        setText(field(page.rows[2], "NavText"), phrase("Legendas", "Subtitles"))
        setText(field(page.rows[2], "ValueText"), subtitles and phrase("Sim", "Yes") or phrase("Não", "No"))
        setText(field(page.rows[3], "NavText"), phrase("Verbosidade", "Verbosity"))
        setText(field(page.rows[3], "ValueText"), detailed and phrase("Detalhado", "Detailed") or phrase("Curto", "Short"))
        setText(field(page.rows[4], "NavText"), phrase("Buscar atualizações", "Check for updates"))
        setText(field(page.rows[4], "ValueText"), "")
        setText(field(page.menu, "DescriptionText"),
            phrase("As opções são salvas ao alterar. Legendas controlam o texto e a leitura das falas.",
                "Changes are saved immediately. Subtitles control dialogue text and screen reader speech."))
    end

    local function bindButton(button, slot)
        if not valid(button) then return false end
        -- The native switcher only registered the three original sections. Its
        -- spare no-argument section callbacks can relay the new native buttons.
        local functionName = "OnSectionButtonPressed" .. (page.index + 1 + slot)
        if not hooks[functionName] then
            local path = "/Script/UINavigation.UINavWidget:" .. functionName
            hooks[functionName] = api.safe(function()
                RegisterHook(path, function() end, function(context)
                    local menu = context:get()
                    if page and call(menu, "GetAddress") == page.address then activate(slot) end
                end)
                return true
            end)
        end
        if not hooks[functionName] then return false end
        return api.safe(function()
            button.OnClicked:Add(page.menu, functionName)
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
        for i = 1, 4 do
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
            rows = rows, index = count, clickBound = {} }
        bindButton(field(tab, "SectionButton"), 0)
        for i, row in ipairs(rows) do
            page.clickBound[i] = bindButton(field(row, "NavButton"), i)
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

    local function change(index, direction)
        local nextLanguage = index == 1 and ((language - 1 + direction) % #languages + 1) or language
        local nextSubtitles, nextDetailed = subtitles, detailed
        if index == 2 then nextSubtitles = not subtitles end
        if index == 3 then nextDetailed = not detailed end
        local config = io.open(path, "w")
        local saved
        if config then
            local written = config:write("language=", languages[nextLanguage], "\nsubtitles=", nextSubtitles and "1" or "0",
                "\nverbosity=", nextDetailed and "detailed" or "short", "\n")
            local closed = config:close()
            saved = written and closed
        end
        if not saved then
            api.send("review", phrase("Não foi possível salvar as preferências do mod.", "Could not save mod preferences."))
            return
        end
        local subtitlesChanged = subtitles ~= nextSubtitles
        language, subtitles, detailed = nextLanguage, nextSubtitles, nextDetailed
        api.languageChanged()
        if subtitlesChanged then api.subtitlesChanged() end
        displayValues()
    end

    local function checkForUpdates()
        local updater = api.directory .. "\\..\\Update.ps1"
        local script = io.open(updater, "rb")
        if not script or updater:find('[%%!"%c]') then
            if script then script:close() end
            api.send("review", phrase("O atualizador está indisponível. Execute o instalador do Pukey Access.",
                "The updater is unavailable. Run the Pukey Access installer."))
            return
        end
        script:close()
        api.send("review", phrase("Buscando atualizações. Se houver uma nova versão, o jogo será reiniciado.",
            "Checking for updates. If a new version is available, the game will restart."))
        local launched = os.execute('start "" /b powershell.exe -NoLogo -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "'
            .. updater .. '" -InGame' .. (api.english() and " -English" or ""))
        if not launched then
            api.send("review", phrase("Não foi possível iniciar o atualizador.", "Could not start the updater."))
        end
    end

    activate = function(slot)
        if slot == 0 then
            switchToMod()
        elseif selected() then
            call(page.rows[slot], "SetFocus")
            if slot == 4 then checkForUpdates() else change(slot, 1) end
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
        local row = focusedRow(menu)
        if row then
            if row ~= 4 then change(row, direction) end
            return true
        end
        return false
    end

    function settings.confirm(menu)
        local row = focusedRow(menu)
        if not row then return false end
        if not page.clickBound[row] then activate(row) end
        return true
    end

    function settings.update(menu)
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
        page, attempted = nil, nil
    end

    return settings
end
