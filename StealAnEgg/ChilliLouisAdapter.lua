--[[
    ChilliLouisAdapter.lua
    Mengimplementasikan API UI Chilli (tabel W) di atas LouisHub UI.

    Pakai:
        local Library = loadstring(game:HttpGet("URL_LOUIS_HUB"))()
        local Adapter = loadstring(game:HttpGet("URL_ADAPTER_INI"))()
        local W = Adapter.new(Library)
        local K = W.Window({ Title = "Chilli Hub", Game = game.GameId, Key = Enum.KeyCode.LeftControl })
        local tab = K:Tab("Farm")
        local sec = tab:Section("Auto Steal", true)
        sec:Toggle("Auto Steal", false, function(v) print(v) end, "note")

    Yang diemulasi penuh: Window/Tab/Section, Toggle, Slider (termasuk
    suffix "log"), Dropdown single+multi (options boleh function),
    Input, Button, Text, Label, opt.Value/Set/ls/When/Visible/Note,
    K.ByPath, K.Opts, K:State, K:Select, K:Goto, W.Notify, W.rd/wr/dec/enc, W.s2v.

    Yang degraded: Surface (canvas custom Chilli) jadi stub teks.
    Status card, Egg/Fuse Predictor, Task Priority, Fishing History,
    dan counter-counter event tidak akan tampil seperti aslinya.
    ConfigTab/Float/Finish/pre/OptStyle jadi noop atau delegasi ke
    fitur bawaan LouisHub.
]]

local HttpService = game:GetService("HttpService")

local Adapter = {}

-- Slider "log" Chilli: posisi 0..1000 -> nilai 10^(3 + 9*pos/1000),
-- dibulatkan 3 angka signifikan. Ini rumus persis dari UI lib Chilli.
local function round3(v)
    if v <= 0 then return 0 end
    local step = 10 ^ (math.floor(math.log10(v)) - 2)
    return math.floor(v / step + 0.5) * step
end

local function s2v(pos)
    pos = math.clamp(tonumber(pos) or 0, 0, 1000)
    if pos <= 0 then return 0 end
    return round3(10 ^ (3 + 9 * pos / 1000))
end

local function v2s(val)
    val = tonumber(val) or 0
    if val <= 0 then return 0 end
    return math.clamp(math.floor((math.log10(val) - 3) / 9 * 1000 * 100 + 0.5) / 100, 0, 1000)
end

Adapter.s2v = s2v
Adapter.v2s = v2s

local function flagOf(path)
    return "Chilli:" .. tostring(path):gsub("[^%w]", "_")
end

function Adapter.new(Library, cfg)
    cfg = cfg or {}
    local W = { s2v = s2v, v2s = v2s }

    function W.Notify(title, content)
        Library:Notify({ Title = tostring(title or ""), Content = tostring(content or ""), Duration = 4 })
    end

    function W.rd(path)
        if not readfile then return nil end
        local ok, res = pcall(readfile, path)
        return ok and res or nil
    end

    function W.wr(path, content)
        if writefile then pcall(writefile, path, content) end
    end

    function W.dec(text)
        if type(text) ~= "string" then return nil end
        local ok, res = pcall(HttpService.JSONDecode, HttpService, text)
        return ok and res or nil
    end

    function W.enc(tbl)
        local ok, res = pcall(HttpService.JSONEncode, HttpService, tbl)
        return ok and res or nil
    end

    -- State persisten sederhana (pengganti K:State Chilli)
    local statePath = cfg.StatePath or "ChilliLibrary/adapter_state.json"
    local stateData = W.dec(W.rd(statePath)) or {}
    local function saveState()
        local encoded = W.enc(stateData)
        if encoded then W.wr(statePath, encoded) end
    end

    function W.Window(opts)
        opts = opts or {}
        local louisWindow = Library:CreateWindow({
            Name = opts.Title or "Chilli Hub",
            ToggleKey = opts.Key or Enum.KeyCode.LeftControl,
            ConfigFolder = cfg.ConfigFolder or "LouisHubUI",
            AutoSave = true,
            ExampleTabs = false,
            Language = cfg.Language or "Indonesia",
        })

        local K = {
            Tabs = {}, Opts = {}, ByPath = {}, St = {},
            open = true, busy = false, Cur = nil,
            LouisWindow = louisWindow,
            dirP = "ChilliLibrary/Games/" .. tostring(opts.Game or 0),
        }
        local groups = {}

        local function groupFor(side)
            local name = side == "Right" and "Right" or "Main"
            if not groups[name] then
                groups[name] = louisWindow:TabGroup({ Name = name })
            end
            return groups[name]
        end

        -- Bungkus controller LouisHub jadi opt ala Chilli
        local function makeOpt(tab, sec, name, typ, controller, default, convert)
            local opt = {
                Name = name, Type = typ,
                Tab = tab.Name, Sec = sec.Name, Section = sec,
                Path = tab.Name .. " > " .. sec.Name .. " > " .. name,
                ls = {}, Quick = true, Skip = false, NoSave = false,
                Value = default, _default = default,
                _controller = controller,
                row = { lb = { Text = name } },
            }
            local function fire()
                for _, fn in ipairs(opt.ls) do
                    pcall(fn, opt.Value)
                end
            end
            opt._fire = fire
            opt._sync = function(raw)
                opt.Value = convert and convert(raw) or raw
                return opt.Value
            end
            function opt:Set(value, silent)
                if controller and controller.Set then
                    -- ignoreCallback=true: callback user + ls kita fire sendiri
                    local raw = value
                    if typ == "slider-log" then raw = v2s(value) end
                    pcall(controller.Set, controller, raw, false, true)
                end
                opt.Value = value
                if not silent then fire() end
                return opt
            end
            function opt:When(parent, cond)
                local function update()
                    local pv = parent and parent.Value
                    local show
                    if cond == nil then
                        show = pv == true
                    elseif type(cond) == "function" then
                        local ok, res = pcall(cond, pv)
                        show = ok and res == true
                    else
                        show = pv == cond
                    end
                    opt:Visible(show)
                end
                if parent and parent.ls then
                    table.insert(parent.ls, update)
                end
                update()
                return opt
            end
            function opt:Visible(state)
                if controller and controller.SetVisible then
                    pcall(controller.SetVisible, controller, state == true)
                end
                return opt
            end
            function opt:Note(text)
                if controller and controller.SetDescription then
                    pcall(controller.SetDescription, controller, tostring(text or ""))
                end
                return opt
            end
            function opt:Title(text)
                opt._title = text
                return opt
            end
            if not sec.noReg then
                K.Opts[#K.Opts + 1] = opt
                K.ByPath[opt.Path] = opt
            end
            return opt
        end

        local function wire(opt, userCallback)
            return function(raw)
                local value = opt._sync(raw)
                if userCallback then pcall(userCallback, value) end
                opt._fire()
            end
        end

        local function makeSection(tab, louisSection, name)
            local sec = { Name = name, t = tab, W = K, noReg = false, rows = {} }

            function sec:Toggle(optName, default, callback, note, _parent)
                local opt
                local controller = louisSection:CreateToggle({
                    Name = optName, Description = note,
                    Default = default == true,
                    Flag = flagOf(tab.Name .. sec.Name .. optName),
                    Callback = function(v) if opt then wire(opt, callback)(v) end end,
                })
                opt = makeOpt(tab, sec, optName, "toggle", controller, default == true)
                opt.Value = controller.Value == true
                return opt
            end

            function sec:Slider(optName, minV, maxV, default, callback, suffix, step, note, _parent)
                local isLog = suffix == "log"
                local opt
                local controller = louisSection:CreateSlider({
                    Name = optName, Description = note,
                    Min = isLog and 0 or (minV or 0),
                    Max = isLog and 1000 or (maxV or 100),
                    Default = default or minV or 0,
                    Increment = isLog and 1 or (step or 1),
                    Suffix = (not isLog and suffix) or "",
                    Flag = flagOf(tab.Name .. sec.Name .. optName),
                    Callback = function(v) if opt then wire(opt, callback)(v) end end,
                })
                if isLog then
                    opt = makeOpt(tab, sec, optName, "slider-log", controller,
                        s2v(default or 0), s2v)
                    opt.Value = s2v(controller.Value)
                else
                    opt = makeOpt(tab, sec, optName, "slider", controller, default or minV or 0)
                    opt.Value = controller.Value
                end
                return opt
            end

            function sec:Dropdown(optName, options, default, callback, multi, note, _parent, _action)
                local list = type(options) == "function" and options() or options
                local opt
                local create = multi and louisSection.CreateMultiDropdown or louisSection.CreateDropdown
                local controller = create(louisSection, {
                    Name = optName, Description = note,
                    Options = list or {},
                    Default = default,
                    Flag = flagOf(tab.Name .. sec.Name .. optName),
                    Callback = function(v) if opt then wire(opt, callback)(v) end end,
                })
                opt = makeOpt(tab, sec, optName, "dropdown", controller, default)
                opt.Value = controller.Value
                function opt:Refresh()
                    if type(options) == "function" and controller.Refresh then
                        pcall(controller.Refresh, controller, options() or {}, true)
                    end
                end
                return opt
            end

            function sec:Input(optName, placeholder, callback)
                local opt
                local controller = louisSection:CreateInput({
                    Name = optName, Placeholder = placeholder,
                    Flag = flagOf(tab.Name .. sec.Name .. optName),
                    Callback = function(v) if opt then wire(opt, callback)(v) end end,
                })
                opt = makeOpt(tab, sec, optName, "input", controller, "")
                opt.Value = controller.Value or ""
                return opt
            end

            function sec:Button(optName, _actionLabel, callback, note, _doneText, _parent)
                local controller = louisSection:CreateButton({
                    Name = optName, Description = note,
                    Callback = function() if callback then pcall(callback) end end,
                })
                return makeOpt(tab, sec, optName, "button", controller, nil)
            end

            function sec:Text(optName, content)
                local controller = louisSection:CreateParagraph({
                    Name = optName, Content = tostring(content or ""),
                })
                local opt = makeOpt(tab, sec, optName, "text", controller, content)
                local baseSet = opt.Set
                function opt:Set(value, silent)
                    opt.Value = value
                    if controller.SetContent then
                        pcall(controller.SetContent, controller, tostring(value or ""))
                    end
                    if not silent then opt._fire() end
                    return opt
                end
                return opt
            end

            function sec:Label(optName, content)
                local controller = louisSection:CreateLabel({
                    Name = optName, Content = tostring(content or content or ""),
                })
                local opt = makeOpt(tab, sec, optName, "label", controller, content)
                function opt:Set(value, silent)
                    opt.Value = value
                    if controller.SetContent then
                        pcall(controller.SetContent, controller, tostring(value or ""))
                    end
                    if not silent then opt._fire() end
                    return opt
                end
                return opt
            end

            -- Surface: stub degraded. Build tetap dipanggil supaya kode
            -- program tidak error, tapi gambarnya cuma jadi paragraf teks.
            function sec:Surface(surfaceOpts)
                surfaceOpts = surfaceOpts or {}
                local controller = louisSection:CreateParagraph({
                    Name = surfaceOpts.Name or "Surface", Content = "",
                })
                local texts = {}
                local function refresh()
                    local parts = {}
                    for _, entry in ipairs(texts) do
                        if entry.text and entry.text ~= "" then
                            parts[#parts + 1] = entry.text
                        end
                    end
                    if controller.SetContent then
                        pcall(controller.SetContent, controller, table.concat(parts, "\n"))
                    end
                end
                local function element(props)
                    props = props or {}
                    local entry = { text = props.Text }
                    texts[#texts + 1] = entry
                    local el = {}
                    function el.Set(_, newProps)
                        if type(newProps) == "table" and newProps.Text ~= nil then
                            entry.text = tostring(newProps.Text):gsub("<[^>]*>", "")
                            refresh()
                        end
                    end
                    function el.Get()
                        return { Text = entry.text or "", Visible = true }
                    end
                    return el
                end
                local canvas = {}
                canvas.Frame = function(_, props) return element(props) end
                canvas.Text = function(_, props) return element(props) end
                canvas.Image = function(_, props) return element(props) end
                canvas.Button = function(_, props) return element(props) end
                canvas.Dock = function() return canvas end
                canvas.SetDock = function() end
                canvas.OnResize = function() end
                canvas.SetContentLines = function() end
                canvas.Root = function() return nil end
                if surfaceOpts.Build then
                    pcall(surfaceOpts.Build, canvas)
                end
                refresh()
                return canvas
            end

            return sec
        end

        function K:Tab(name, side, disp)
            local louisTab = groupFor(side):Tab({ Name = name })
            local tab = {
                Name = name, Disp = disp or name, W = K,
                Sections = {}, page = nil, _louis = louisTab,
            }
            function tab:Section(secName, expanded, _disp)
                local louisSection = louisTab:CreateSection({
                    Name = secName,
                    Collapsed = expanded == false,
                })
                local sec = makeSection(tab, louisSection, secName)
                tab.Sections[#tab.Sections + 1] = sec
                return sec
            end
            K.Tabs[#K.Tabs + 1] = tab
            if not K.Cur then K.Cur = tab end
            return tab
        end

        function K:Select(target)
            local tab = target
            if type(target) == "string" then
                for _, candidate in ipairs(K.Tabs) do
                    if candidate.Name == target then tab = candidate break end
                end
            end
            if type(tab) ~= "table" then return end
            K.Cur = tab
            if louisWindow.SelectTabByName then
                pcall(louisWindow.SelectTabByName, louisWindow, tab.Name)
            end
        end

        function K:Goto(opt)
            if opt and opt.Tab then K:Select(opt.Tab) end
        end

        function K:State(name, default)
            if K.St[name] then return K.St[name] end
            local value = stateData[name]
            if value == nil then value = default end
            local opt = { Name = name, Type = "state", Value = value, ls = {} }
            function opt:Set(newValue, silent)
                opt.Value = newValue
                stateData[name] = newValue
                saveState()
                if not silent then
                    for _, fn in ipairs(opt.ls) do pcall(fn, newValue) end
                end
                return opt
            end
            K.St[name] = opt
            return opt
        end

        function K:Show(state)
            K.open = state ~= false
            if louisWindow.SetVisible then
                pcall(louisWindow.SetVisible, louisWindow, K.open)
            end
        end

        function K:Destroy()
            if Library.Destroy then pcall(Library.Destroy, Library) end
        end

        function K:Default()
            for _, opt in ipairs(K.Opts) do
                if opt._default ~= nil and opt.Type ~= "button" then
                    opt:Set(opt._default)
                end
            end
        end

        -- Noop / delegasi: fitur ini sudah ditangani LouisHub sendiri
        function K:ConfigTab() end
        function K:Float()
            if Library.CreateFloatingButton then
                pcall(Library.CreateFloatingButton, Library, {
                    Name = opts.Title or "Hub", Toggle = true,
                    Callback = function(active) K:Show(active) end,
                })
            end
        end
        function K:Finish() end
        function K:Mgr() end
        function K:Scale() end
        function K:Save() if Library.SaveConfig then pcall(Library.SaveConfig, Library) end end
        function K:Load(name) if Library.LoadConfig then pcall(Library.LoadConfig, Library, name) end end
        K.pre = function() end
        K.OptStyle = function() return nil end

        return K
    end

    return W
end

return Adapter
