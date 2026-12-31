--[[
    LouisHub - Chop Egg
    Game: Chop a Tree and Grow an Egg

    Based on LouisHubUI_Example with the same window settings
    (Mac Dark, Glass, 2 columns, Flow, Accent),
    running the Chop Egg v1.1.23 core.
    UI: LouisHubUI v381.10.
    Tracker, Steal Instant and Travel Instant are unlocked.
    Lag optimized: tracker, ESP and streaming only work when needed.

    Auto Hop To Best hops to the best tracker target, takes it, then moves on.
    Max Zone 1-29 for Auto Hop, teleport failures cool down instead of chaining.
    Server Limit picks how many tracker servers to scan: 100 to 1000 or All.
    Toggle UI: RightControl, changeable in Misc > Menu key.
    Config is saved in the LouisHubChopEgg folder.
    Old Sphinx config is not carried over, set it up once again.
    Rejoin / priority / codes state still uses the old files.

    Built-in example tabs (Dashboard, Playground, Community,
    Server, Universal) are off via ExampleTabs = false.
    Language and Settings stay in the UI Library group at the bottom.
]]

-- LouisHubUI library
local _libOk, Library = pcall(function()
    return loadstring(game:HttpGet("https://raw.githubusercontent.com/lucaricvoss-cell/UI-LIBRARY/refs/heads/main/UI%20Library.lua"))()
end)
if not _libOk or type(Library) ~= "table" then
    warn("[LouisHub] LouisHubUI failed to load")
    return
end

-- Core code uses Lucide icon names, LouisHubUI has a smaller icon set,
-- so names are mapped to the icons the library provides.
local IconMap = {
    info = "about", axe = "combat", dumbbell = "movement",
    apple = "star", egg = "game", ["shopping-cart"] = "folder",
    ["sliders-horizontal"] = "settings", webhook = "community script",
    radar = "search", swords = "combat", candy = "star",
    ["flask-conical"] = "playground", activity = "bolt",
    map = "universal", cherry = "star", sprout = "sparkles",
    coins = "star", box = "folder", filter = "search",
    list = "folder", gift = "star", snowflake = "sparkles",
    zap = "bolt", ["paw-print"] = "player", gauge = "settings",
    user = "player", server = "universal", lock = "settings",
    ["refresh-cw"] = "history", ["map-pin"] = "universal",
    layers = "folder", ["triangle-alert"] = "about",
    clock = "history", route = "movement", shield = "settings",
    training = "movement", shop = "folder", pets = "player",
    home = "home", bot = "community script",
}
local function Icon(name)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    return IconMap[name] or name
end


-- Dynamic text is written in English; uiTextID builds the Indonesian pair
-- so notifications and status labels follow the UI language setting.
UiTextIDReplacements = {
    {"Finding best target", "Finding best target"},
    {"Resume, finding best target", "Resume, finding best target"},
    {"Target above Max Zone", "Target di atas Max Zone"},
    {"finding another target", "cari target lain"},
    {"Destination server already closed", "Destination server already closed"},
    {"Destination server is full", "Destination server is full"},
    {"Too many teleport requests", "Too many teleport requests"},
    {"Previous teleport still in progress", "Previous teleport still in progress"},
    {"Teleport not allowed", "Teleport not allowed"},
    {"Teleport timed out", "Teleport timed out"},
    {"Teleport failed", "Teleport failed"},
    {"Teleport cooldown", "Cooldown teleport"},
    {"wait before hopping again", "tunggu sebelum hop lagi"},
    {"wait a moment", "tunggu dulu"},
    {"TreeChop remote not found", "TreeChop remote not found"},
    {"Axe not found", "Axe not found"},
    {"World not ready yet", "World not ready yet"},
    {"Target already gone", "Target sudah hilang"},
    {"finding the next one", "cari berikutnya"},
    {"Executor does not support queue_on_teleport", "Executor does not support queue_on_teleport"},
    {"auto execute failed", "auto execute gagal"},
    {"Executor has no request function", "Executor tidak punya request"},
    {"JobId is empty", "JobId kosong"},
    {"Share failed", "Share failed"},
    {"Empty slot", "Slot kosong"},
    {"Already in this server", "Udah di server ini"},
    {"No target at Zone <=", "Belum ada target Zone <="},
    {"No target yet", "Belum ada target"},
    {"waiting for tracker", "tunggu tracker"},
    {"turned off, Auto Hop is on", "dimatiin, Auto Hop nyala"},
    {"Returning to base with ", "Balik base bawa "},
    {"Going to tree ", "Ke pohon "},
    {"Taking fruit ", "Ambil buah "},
    {"Taking ", "Ambil "},
    {"Hopping to ", "Hop ke "},
    {"Got ", "Dapat "},
    {"best first", "terbaik dulu"},
    {"Live off", "Live mati"},
    {"Loading", "Memuat"},
    {"updated", "update"},
    {"servers", "server"},
    {"items", "item"},
    {"trees", "pohon"},
    {"fruits", "buah"},
    {"seconds", "detik"},
    {"second", "detik"},
    {"ago", "lalu"},
    {"Next:", "Berikutnya:"},
}
function uiTextID(text)
    text = tostring(text or "")
    if text == "Tracker" then
        return "Pelacak"
    end
    local out = text
    for _, pair in ipairs(UiTextIDReplacements) do
        out = string.gsub(out, string.gsub(pair[1], "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"), pair[2])
    end
    return out
end

UiTextENReplacements = {
    {"cuma buat Premium", "is Premium only"},
    {"khusus Premium", "Premium only"},
    {"Urutan pilihan = prioritas", "Selection order = priority"},
    {"URL tidak valid", "URL is not valid"},
    {"tidak punya request", "has no request function"},
    {"JobId kosong", "JobId is empty"},
    {"Slot kosong", "Empty slot"},
    {"Udah di server ini", "Already in this server"},
    {"Share gagal", "Share failed"},
    {"Webhook gagal", "Webhook failed"},
}
function uiTextEN(text)
    local out = tostring(text or "")
    for _, pair in ipairs(UiTextENReplacements) do
        out = string.gsub(out, string.gsub(pair[1], "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"), pair[2])
    end
    return out
end

local HoverSpeed = {Value = 150}
local ResetTeleport = {Active = false, Until = 0}
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local LocalPlayer = Players.LocalPlayer
local MiscState = {HideDecoration = true, WalkSpeed = nil, JumpPower = nil}
local ServerState = {RejoinAfter = false, TimeRejoin = "30", Deadline = nil, Teleporting = false}
local AutoSellState = {Enabled = false, List = {}, Pending = {}, Started = false}
local TrainUpgradeState = {Enabled = false, Started = false, Remote = nil}
local function startTrainUpgradeLoop()
    if TrainUpgradeState.Started then
        return
    end
    TrainUpgradeState.Started = true
    task.spawn(
        function ()
            while true do
                if TrainUpgradeState.Enabled then
                    if not (TrainUpgradeState.Remote and TrainUpgradeState.Remote.Parent) then
                        local eggGame = game:GetService("ReplicatedStorage"):FindFirstChild("EggGame")
                        local remotes = eggGame and eggGame:FindFirstChild("Remotes")
                        TrainUpgradeState.Remote = remotes and remotes:FindFirstChild("TrainUpgrade")
                    end
                    if TrainUpgradeState.Remote then
                        pcall(function ()
                            TrainUpgradeState.Remote:FireServer()
                        end)
                    end
                end
                task.wait(1)
            end
        end
    )
end
local SwingState = {Apply = false, Cooldown = 0.35, Rapid = 1}
local function swingDelay(normal)
    if SwingState.Apply then
        local cooldown = math.clamp(tonumber(SwingState.Cooldown) or 0.35, 0.01, 0.35)
        local rapid = math.clamp(math.floor(tonumber(SwingState.Rapid) or 1), 1, 5)
        return cooldown / rapid
    end
    return normal
end
local function autoSellMatches(tool)
    local list = AutoSellState.List
    if not next(list) then
        return false
    end
    if tool:GetAttribute("Fruit") == nil then
        return false
    end
    local mut = tostring(tool:GetAttribute("Mutation") or "Normal")
    local parts = {}
    for part in string.gmatch(mut, "[^%+]+") do
        if part ~= "Normal" and part ~= "" then
            parts[#parts + 1] = part
        end
    end
    if #parts == 0 and list["Normal"] then
        return true
    end
    if #parts > 0 and list["Any mutation"] then
        return true
    end
    for _, part in ipairs(parts) do
        if list[part] then
            return true
        end
    end
    local giant = tonumber(tool:GetAttribute("Giant")) or 0
    if giant > 0 and list["Giant"] then
        return true
    end
    return false
end
local function startAutoSellLoop()
    if AutoSellState.Started then
        return
    end
    AutoSellState.Started = true
    task.spawn(
        function ()
            while true do
                if AutoSellState.Enabled and next(AutoSellState.List) then
                    local rs = game:GetService("ReplicatedStorage")
                    local eggGame = rs:FindFirstChild("EggGame")
                    local remotes = eggGame and eggGame:FindFirstChild("Remotes")
                    local remote = remotes and remotes:FindFirstChild("Inventory")
                    local backpack = LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
                    if remote and backpack then
                        for _,
                        tool in ipairs(backpack:GetChildren()) do
                            if not AutoSellState.Enabled then
                                break
                            end
                            if tool:IsA("Tool") and autoSellMatches(tool) then
                                local last = AutoSellState.Pending[tool]
                                if not last or os.clock() - last >= 5 then
                                    AutoSellState.Pending[tool] = os.clock()
                                    pcall(function ()
                                        remote:FireServer("delete", 1, {fruits = {tool}, pets = {}, eggs = {}}, true)
                                    end)
                                    task.wait(0.15)
                                end
                            end
                        end
                    end
                    for tool,
                    last in pairs(AutoSellState.Pending) do
                        if not tool.Parent or os.clock() - last >= 10 then
                            AutoSellState.Pending[tool] = nil
                        end
                    end
                end
                task.wait(1)
            end
        end
    )
end
local function parseRejoinTime(value)
    local text = string.lower(tostring(value or ""))
    local n = tonumber(string.match(text, "[%d%.]+"))
    if not n or n <= 0 then
        return nil
    end
    if string.find(text, "h", 1, true) then
        return n * 3600
    end
    if string.find(text, "s", 1, true) then
        return n
    end
    return n * 60
end
local MiscLoopStarted = false
local function deleteDecoration()
    local scenery = workspace:FindFirstChild("Scenery")
    local mountains = scenery and scenery:FindFirstChild("Mountains")
    if mountains then
        mountains:Destroy()
    end
    local decorNames = {
        "Decoration",
        "Decorations",
        "Decor",
        "Dressing",
        "Scenery",
        "Props",
        "Environment",
        "Foliage"
    }
    local function cleanZone(zone)
        if not zone then
            return
        end
        for _, name in ipairs(decorNames) do
            local obj = zone:FindFirstChild(name)
            if obj then
                obj:Destroy()
            end
        end
    end
    local lobby = workspace:FindFirstChild("Lobby")
    local treeZones = lobby and lobby:FindFirstChild("TreeZones")
    if treeZones then
        for _, zone in ipairs(treeZones:GetChildren()) do
            cleanZone(zone)
        end
    end
    local gameWorld = workspace:FindFirstChild("GameWorld")
    local zones = gameWorld and gameWorld:FindFirstChild("Zones")
    if zones then
        for _, zone in ipairs(zones:GetChildren()) do
            cleanZone(zone)
        end
    end
end
local WebhookState = {
    Enabled = false,
    Url = "",
    Username = "Louis Hub User",
    Mutation = {},
    PingMode = "None",
    PingId = "",
    Color = "Purple",
    MinGiant = 0,
    Cooldown = 2,
    SessionEvery = 30,
    NotifyFruit = true,
    NotifyNormalFruit = false,
    NotifyTree = true,
    NotifyHatch = true,
    NotifyFeed = false,
    NotifySell = false,
    NotifySession = false,
    IncludeStats = true,
    IncludePlayer = true,
    LastSent = 0,
    Sending = false,
    Watcher = false
}
local function webhookColor()
    local colors = {
        Purple = 0xA78BFA,
        Black = 0x0B0B0F,
        White = 0xFFFFFF,
        Green = 0x57F287,
        Gold = 0xFEE75C,
        Red = 0xED4245
    }
    return colors[WebhookState.Color] or colors.Purple
end
local function webhookStatsFields(state)
    return {
        {name = "Fruits", value = tostring(state.fruits or 0), inline = true},
        {name = "Fed", value = tostring(state.fed or 0), inline = true},
        {name = "Hatched", value = tostring(state.hatched or 0), inline = true},
        {name = "Taken", value = tostring(state.taken or 0), inline = true},
        {name = "Sold", value = tostring(state.sold or 0), inline = true},
    }
end
local function webhookFields(state, extra)
    local fields = {}
    if WebhookState.IncludePlayer then
        local playerText = LocalPlayer and (tostring(LocalPlayer.DisplayName) .. " (@" .. tostring(LocalPlayer.Name) .. ")") or "-"
        fields[#fields + 1] = {name = "Player", value = playerText, inline = true}
    end
    if extra then
        for _, field in ipairs(extra) do
            fields[#fields + 1] = field
        end
    end
    if WebhookState.IncludeStats then
        for _, field in ipairs(webhookStatsFields(state)) do
            fields[#fields + 1] = field
        end
    end
    return fields
end
local function sendWebhook(title, description, fields, force)
    local url = string.gsub(tostring(WebhookState.Url or ""), "%s", "")
    if url == "" or not (string.find(url, "discord.com/api/webhooks", 1, true) or string.find(url, "discordapp.com/api/webhooks", 1, true)) then
        if force then
            warn("[LouisHub] Webhook URL is not valid")
        end
        return false
    end
    if not force and not WebhookState.Enabled then
        return false
    end
    task.spawn(
        function ()
            while WebhookState.Sending do
                task.wait(0.2)
            end
            WebhookState.Sending = true
            local waitFor = (tonumber(WebhookState.Cooldown) or 0) - (os.clock() - WebhookState.LastSent)
            if waitFor > 0 then
                task.wait(waitFor)
            end
            local pingId = string.gsub(tostring(WebhookState.PingId or ""), "%D", "")
            local content = nil
            if WebhookState.PingMode == "Everyone" then
                content = "@everyone"
            elseif WebhookState.PingMode == "User" and pingId ~= "" then
                content = "<@" .. pingId .. ">"
            elseif WebhookState.PingMode == "Role" and pingId ~= "" then
                content = "<@&" .. pingId .. ">"
            end
            local payload = {
                username = (WebhookState.Username ~= "" and WebhookState.Username or "Louis Hub User"),
                content = content,
                allowed_mentions = {parse = {"users", "roles", "everyone"}},
                embeds = {
                    {
                        title = title,
                        description = description,
                        color = webhookColor(),
                        fields = fields,
                        timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
                        footer = {text = "Louis Hub - BornToLead"}
                    }
                }
            }
            local req = (syn and syn.request) or request or http_request or (http and http.request)
            if type(req) == "function" then
                local ok,
                res = pcall(
                    function ()
                        return req({
                            Url = url,
                            Method = "POST",
                            Headers = {["Content-Type"] = "application/json"},
                            Body = game:GetService("HttpService"):JSONEncode(payload)
                        })
                    end
                )
                if not ok then
                    warn("[LouisHub] Webhook failed: " .. tostring(res))
                elseif type(res) == "table" and tonumber(res.StatusCode) and tonumber(res.StatusCode) >= 400 then
                    warn("[LouisHub] Webhook HTTP " .. tostring(res.StatusCode))
                end
            else
                warn("[LouisHub] Executor has no request function")
            end
            WebhookState.LastSent = os.clock()
            WebhookState.Sending = false
        end
    )
    return true
end
local function webhookMutationMatch(status, mutationNames)
    local giant = tonumber(string.match(status, "Giant (%d+)%%")) or 0
    if WebhookState.MinGiant > 0 and giant < WebhookState.MinGiant then
        return false, nil, giant
    end
    local found = nil
    for _, name in ipairs(mutationNames) do
        if string.find(status, name, 1, true) then
            found = name
            break
        end
    end
    local selected = WebhookState.Mutation or {}
    if #selected == 0 then
        return found ~= nil or giant > 0, found, giant
    end
    for _, sel in ipairs(selected) do
        if sel == "Any mutation" and found then
            return true, found, giant
        end
        if sel == "Giant" and giant > 0 then
            return true, found, giant
        end
        if sel == found then
            return true, found, giant
        end
    end
    return false, found, giant
end
local function startWebhookWatcher(state, mutationNames)
    if WebhookState.Watcher then
        return
    end
    WebhookState.Watcher = true
    local names = {}
    for _, name in ipairs(mutationNames or {}) do
        names[#names + 1] = tostring(name)
    end
    table.sort(names, function (a, b)
        return #a > #b
    end)
    task.spawn(
        function ()
            local lastStatus = ""
            local lastTarget = ""
            local lastTreeSent,
            lastTreeAt = "",
            0
            local lastFruits,
            lastFed,
            lastHatched,
            lastSold = state.fruits or 0,
            state.fed or 0,
            state.hatched or 0,
            state.sold or 0
            local lastSession = os.clock()
            while true do
                local status = tostring(state.status or "")
                if status ~= lastStatus then
                    if string.sub(status, 1, 8) == "Grabbing" or string.sub(status, 1, 8) == "Chopping" then
                        lastTarget = status
                    end
                    if WebhookState.NotifyTree and string.sub(status, 1, 8) == "Chopping" then
                        local match,
                        mutation,
                        giant = webhookMutationMatch(status, names)
                        if match and not (status == lastTreeSent and os.clock() - lastTreeAt < 60) then
                            lastTreeSent,
                            lastTreeAt = status,
                            os.clock()
                            sendWebhook("Mutated Tree", status, webhookFields(state, {
                                {name = "Mutation", value = tostring(mutation or "-"), inline = true},
                                {name = "Giant", value = tostring(giant) .. "%", inline = true}
                            }))
                        end
                    end
                    lastStatus = status
                end
                local fruits,
                fed,
                hatched,
                sold = state.fruits or 0,
                state.fed or 0,
                state.hatched or 0,
                state.sold or 0
                if fruits > lastFruits then
                    local match,
                    mutation,
                    giant = webhookMutationMatch(lastTarget, names)
                    if WebhookState.NotifyFruit and (match or WebhookState.NotifyNormalFruit) then
                        sendWebhook("Fruit Obtained", lastTarget ~= "" and lastTarget or "Fruit obtained", webhookFields(state, {
                            {name = "Mutation", value = tostring(mutation or "Normal"), inline = true},
                            {name = "Giant", value = tostring(giant) .. "%", inline = true},
                            {name = "Amount", value = tostring(fruits - lastFruits), inline = true}
                        }))
                    end
                end
                if hatched > lastHatched and WebhookState.NotifyHatch then
                    sendWebhook("Egg Hatched", "Hatched " .. tostring(hatched - lastHatched) .. " egg(s)", webhookFields(state))
                end
                if fed > lastFed and WebhookState.NotifyFeed then
                    sendWebhook("Fruit Fed", "Fed " .. tostring(fed - lastFed) .. " fruit(s)", webhookFields(state))
                end
                if sold > lastSold and WebhookState.NotifySell then
                    sendWebhook("Pet Sold", "Sold " .. tostring(sold - lastSold) .. " pet(s)", webhookFields(state))
                end lastFruits,
                lastFed,
                lastHatched,
                lastSold = fruits,
                fed,
                hatched,
                sold
                if WebhookState.NotifySession and WebhookState.SessionEvery > 0 then
                    if os.clock() - lastSession >= WebhookState.SessionEvery * 60 then
                        lastSession = os.clock()
                        sendWebhook("Louis Hub Session", "Session update", webhookFields(state))
                    end
                else
                    lastSession = os.clock()
                end
                task.wait(0.5)
            end
        end
    )
end
local function buildWebhookTab(tab, mutationNames, state)
    tab:CreateSection("Webhook")
    tab:CreateToggle(
        {
            Name = "Enabled",
            Desc = "Send Discord webhook notifications",
            Default = false,
            Flag = "CT2WebhookEnabled",
            Callback = function (v)
                WebhookState.Enabled = v == true
            end
        }
    )
    tab:CreateInput(
        {
            Name = "Webhook URL",
            Desc = "Discord webhook URL, saved in your LouisHub config",
            Default = "",
            Flag = "CT2WebhookUrl",
            Callback = function (v)
                WebhookState.Url = tostring(v or "")
            end
        }
    )
    tab:CreateInput(
        {
            Name = "Webhook Username",
            Desc = "Name shown on Discord messages. Empty = Louis Hub User",
            Default = "Louis Hub User",
            Flag = "CT2WebhookUsername",
            Callback = function (v)
                local _n = string.gsub(tostring(v or ""), "^%s*(.-)%s*$", "%1")
                WebhookState.Username = string.sub(_n, 1, 80)
            end
        }
    )
    tab:CreateButton(
        {
            Name = "Test Webhook",
            Desc = "Send a test embed now, even if Enabled is off",
            Icon = "send",
            Callback = function ()
                local sel = WebhookState.Mutation or {}
                sendWebhook("Louis Hub Webhook Test", "Webhook connected.", webhookFields(state, {
                    {
                        name = "Mutation",
                        value = #sel > 0 and table.concat(sel, ", ") or "Any mutation / Giant",
                        inline = false
                    }
                }), true)
            end
        }
    )
    local mutationOptions = {"Any mutation", "Giant"}
    for _, name in ipairs(mutationNames or {}) do
        mutationOptions[#mutationOptions + 1] = tostring(name)
    end
    tab:CreateDropdown(
        {
            Name = "Mutation",
            Desc = "Only notify for these mutations. Empty = any mutation or Giant",
            Options = mutationOptions,
            Default = {},
            Multi = true,
            Flag = "CT2WebhookMutation",
            Callback = function (v)
                WebhookState.Mutation = type(v) == "table" and v or {}
            end
        }
    )
    tab:CreateInput(
        {
            Name = "Min Giant",
            Desc = "Minimum Giant % to notify, 0 = no minimum",
            Default = "0",
            Numeric = true,
            Flag = "CT2WebhookMinGiant",
            Callback = function (v)
                WebhookState.MinGiant = math.clamp(tonumber(v) or 0, 0, 100000)
            end
        }
    )
    tab:CreateToggle(
        {
            Name = "Notify Fruit",
            Desc = "Fruit obtained matching the Mutation filter",
            Default = true,
            Flag = "CT2WebhookFruit",
            Callback = function (v)
                WebhookState.NotifyFruit = v == true
            end
        }
    )
    tab:CreateToggle(
        {
            Name = "Notify Normal Fruit",
            Desc = "Also notify normal fruits with no mutation",
            Default = false,
            Flag = "CT2WebhookNormalFruit",
            Callback = function (v)
                WebhookState.NotifyNormalFruit = v == true
            end
        }
    )
    tab:CreateToggle(
        {
            Name = "Notify Tree",
            Desc = "Mutated tree started chopping, matching the Mutation filter",
            Default = true,
            Flag = "CT2WebhookTree",
            Callback = function (v)
                WebhookState.NotifyTree = v == true
            end
        }
    )
    tab:CreateToggle({
        Name = "Notify Hatch",
        Desc = "Egg hatched",
        Default = true,
        Flag = "CT2WebhookHatch",
        Callback = function (v)
            WebhookState.NotifyHatch = v == true
        end
    })
    tab:CreateToggle(
        {
            Name = "Notify Feed",
            Desc = "Fruit fed to an egg",
            Default = false,
            Flag = "CT2WebhookFeed",
            Callback = function (v)
                WebhookState.NotifyFeed = v == true
            end
        }
    )
    tab:CreateToggle({
        Name = "Notify Sell",
        Desc = "Pet sold",
        Default = false,
        Flag = "CT2WebhookSell",
        Callback = function (v)
            WebhookState.NotifySell = v == true
        end
    })
    tab:CreateToggle(
        {
            Name = "Notify Session",
            Desc = "Periodic session stats",
            Default = false,
            Flag = "CT2WebhookSession",
            Callback = function (v)
                WebhookState.NotifySession = v == true
            end
        }
    )
    tab:CreateInput(
        {
            Name = "Session Every",
            Desc = "Minutes between session notifications",
            Default = "30",
            Numeric = true,
            Flag = "CT2WebhookSessionEvery",
            Callback = function (v)
                WebhookState.SessionEvery = math.clamp(tonumber(v) or 30, 1, 1440)
            end
        }
    )
    tab:CreateButton(
        {
            Name = "Send Session Now",
            Desc = "Send current session stats now",
            Icon = "activity",
            Callback = function ()
                sendWebhook("Louis Hub Session", "Current session stats.", webhookFields(state, webhookStatsFields(state)), true)
            end
        }
    )
    tab:CreateDropdown(
        {
            Name = "Ping Mode",
            Desc = "Who gets pinged on every notification",
            Options = {"None", "User", "Role", "Everyone"},
            Default = "None",
            Flag = "CT2WebhookPingMode",
            Callback = function (v)
                WebhookState.PingMode = tostring(v or "None")
            end
        }
    )
    tab:CreateInput(
        {
            Name = "Ping ID",
            Desc = "Discord user ID or role ID for Ping Mode",
            Default = "",
            Numeric = true,
            Flag = "CT2WebhookPingId",
            Callback = function (v)
                WebhookState.PingId = string.gsub(tostring(v or ""), "%D", "")
            end
        }
    )
    tab:CreateDropdown(
        {
            Name = "Embed Color",
            Desc = "Color bar on the Discord embed",
            Options = {"Purple", "Black", "White", "Green", "Gold", "Red"},
            Default = "Purple",
            Flag = "CT2WebhookColor",
            Callback = function (v)
                WebhookState.Color = tostring(v or "Purple")
            end
        }
    )
    tab:CreateToggle(
        {
            Name = "Include Player",
            Desc = "Add your Roblox name to every embed",
            Default = true,
            Flag = "CT2WebhookPlayer",
            Callback = function (v)
                WebhookState.IncludePlayer = v == true
            end
        }
    )
    tab:CreateToggle(
        {
            Name = "Include Stats",
            Desc = "Add session counters to every embed",
            Default = true,
            Flag = "CT2WebhookStats",
            Callback = function (v)
                WebhookState.IncludeStats = v == true
            end
        }
    )
    tab:CreateInput(
        {
            Name = "Cooldown",
            Desc = "Minimum seconds between webhook sends",
            Default = "2",
            Numeric = true,
            Flag = "CT2WebhookCooldown",
            Callback = function (v)
                WebhookState.Cooldown = math.clamp(tonumber(v) or 2, 0, 60)
            end
        }
    )
    startWebhookWatcher(state, mutationNames)
end
local function startMiscLoop()
    if MiscLoopStarted then
        return
    end
    MiscLoopStarted = true
    task.spawn(
        function ()
            local lastDecor = 0
            while true do
                if MiscState.HideDecoration and os.clock() - lastDecor >= 2 then
                    lastDecor = os.clock()
                    pcall(deleteDecoration)
                end
                if MiscState.WalkSpeed or MiscState.JumpPower then
                    local character = LocalPlayer and LocalPlayer.Character
                    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                    if humanoid then
                        if MiscState.WalkSpeed then
                            pcall(function ()
                                humanoid.WalkSpeed = MiscState.WalkSpeed
                            end)
                        end
                        if MiscState.JumpPower then
                            pcall(function ()
                                humanoid.UseJumpPower = true
                                humanoid.JumpPower = MiscState.JumpPower
                            end)
                        end
                    end
                end
                task.wait(0.1)
            end
        end
    )
end
MiscState.HideDecoration = true
startMiscLoop()
pcall(deleteDecoration)
local function ForceHideDecoration()
    MiscState.HideDecoration = true
    startMiscLoop()
    pcall(deleteDecoration)
    task.spawn(function ()
        task.wait(2)
        MiscState.HideDecoration = true
        pcall(deleteDecoration)
    end)
end
local function distXZ(a, b)
    local dx = a.X - b.X
    local dz = a.Z - b.Z
    return math.sqrt(dx * dx + dz * dz)
end
local function characterParts()
    local character = LocalPlayer and LocalPlayer.Character
    if not character then
        return nil, nil, nil
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    return character, humanoid, root
end
local function hideHealth(character)
    pcall(function ()
        StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
    end)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        pcall(function ()
            humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
        end)
    end
end
pcall(
    function ()
        local env = getgenv and getgenv() or _G
        if env and not env.SphinxHideHealth then
            LocalPlayer.CharacterAdded:Connect(function (character)
                task.wait(0.1)
                hideHealth(character)
            end)
            env.SphinxHideHealth = true
        end
    end
)
hideHealth(LocalPlayer and LocalPlayer.Character)
local SupportPlatformEnv = (getgenv and getgenv()) or _G
local SupportPlatformState = SupportPlatformEnv.SphinxSupportPlatformState
if type(SupportPlatformState) ~= "table" then
    SupportPlatformState = {}
    SupportPlatformEnv.SphinxSupportPlatformState = SupportPlatformState
end
local _, _, supportInitialRoot = characterParts()
local supportInitialRootY = supportInitialRoot and supportInitialRoot.Position.Y or nil
if SupportPlatformState.Connection then
    pcall(function ()
        SupportPlatformState.Connection:Disconnect()
    end)
    SupportPlatformState.Connection = nil
end
if SupportPlatformState.Part then
    pcall(function ()
        SupportPlatformState.Part:Destroy()
    end)
    SupportPlatformState.Part = nil
end
local function startSupportPlatform(capturedRootY)
    local root = nil
    if not capturedRootY then
        local character = LocalPlayer and (LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait())
        root = character and character:WaitForChild("HumanoidRootPart", 10)
        if not root then
            return
        end
        capturedRootY = root.Position.Y
    end
    local platformY = capturedRootY - 3.5
    SupportPlatformState.Y = platformY
    SupportPlatformState.CapturedRootY = capturedRootY
    local part = Instance.new("Part")
    part.Name = "SphinxSupportPlatform"
    part.Size = Vector3.new(12, 1, 12)
    part.Anchored = true
    part.CanCollide = true
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Transparency = 0.65
    part.Material = Enum.Material.SmoothPlastic
    part.Color = Color3.fromRGB(11, 11, 15)
    local _, _, currentRoot = characterParts()
    local startRoot = currentRoot or root
    part.CFrame = CFrame.new(startRoot and startRoot.Position.X or 0, platformY, startRoot and startRoot.Position.Z or 0)
    part.Parent = workspace
    SupportPlatformState.Part = part
    SupportPlatformState.Connection = game:GetService("RunService").Stepped:Connect(
        function ()
            if not part.Parent then
                part.Parent = workspace
            end
            local _,
            _,
            followRoot = characterParts()
            if followRoot then
                part.CFrame = CFrame.new(followRoot.Position.X, platformY, followRoot.Position.Z)
            end
        end
    )
end
if supportInitialRootY then
    startSupportPlatform(supportInitialRootY)
else
    task.spawn(startSupportPlatform, nil)
end
local SphinxStateRef = nil
local function ResetTeleportTo(target)
    local function closeEnough(limit)
        local _, _, root = characterParts()
        return root ~= nil and distXZ(root.Position, target) <= (limit or 8)
    end
    if closeEnough(8) then
        return true
    end
    if ResetTeleport.Active then
        local waitUntil = os.clock() + 10
        while ResetTeleport.Active and os.clock() < waitUntil do
            task.wait(0.05)
        end
        if closeEnough(12) then
            return true
        end
    end
    ResetTeleport.Active = true
    local function finish(ok)
        ResetTeleport.Until = os.clock() + 2
        ResetTeleport.Active = false
        return ok
    end
    task.wait(1.5)
    if closeEnough(8) then
        return finish(true)
    end
    for attempt = 1, 3 do
        if SphinxStateRef and attempt > 1 then
            SphinxStateRef.status = "Teleport retry " .. attempt .. "/3"
        end
        local character, humanoid, root = characterParts()
        if root and distXZ(root.Position, target) <= 8 then
            return finish(true)
        end
        if character and humanoid then
            local oldCharacter = character
            local wasAlive = humanoid.Health > 0
            pcall(function ()
                humanoid.Health = 0
            end)
            task.wait(0.1)
            if humanoid.Parent and humanoid.Health > 0 then
                pcall(function ()
                    character:BreakJoints()
                end)
            end
            task.wait(0.2)
            local _, h2 = characterParts()
            if h2 and h2.Health > 0 and LocalPlayer.Character == oldCharacter then
                pcall(function ()
                    h2:ChangeState(Enum.HumanoidStateType.Dead)
                end)
            end
            local killAt = os.clock()
            local deadline = killAt + 8
            local sawDead = not wasAlive
            local newCharacter, newRoot = nil, nil
            while os.clock() < deadline do
                task.wait(0.03)
                local current = LocalPlayer.Character
                if current then
                    local cr = current:FindFirstChild("HumanoidRootPart")
                    local ch = current:FindFirstChildOfClass("Humanoid")
                    if ch and ch.Health <= 0 then
                        sawDead = true
                    end
                    if cr and ch and ch.Health > 0 and (current ~= oldCharacter or sawDead) then
                        newCharacter, newRoot = current, cr
                        break
                    end
                    if os.clock() - killAt > 2 and not sawDead and current == oldCharacter and ch and ch.Health > 0 then
                        break
                    end
                end
            end
            if newRoot then
                hideHealth(newCharacter)
                for _ = 1, 2 do
                    local pinUntil = os.clock() + 1.2
                    while os.clock() < pinUntil do
                        if newRoot.Parent then
                            newRoot.CFrame = CFrame.new(target)
                            newRoot.AssemblyLinearVelocity = Vector3.zero
                            newRoot.AssemblyAngularVelocity = Vector3.zero
                        end
                        task.wait(0.03)
                    end
                    task.wait(0.25)
                    if closeEnough(12) then
                        return finish(true)
                    end
                    local _, _, r3 = characterParts()
                    if r3 then
                        newRoot = r3
                    end
                end
            end
        else
            task.wait(1)
        end
    end
    local _, humanoid, root = characterParts()
    if humanoid and root and humanoid.Health > 0 then
        if SphinxStateRef then
            SphinxStateRef.status = "Teleport failed, walking"
        end
        local speed = math.max(humanoid.WalkSpeed, 16)
        local deadline = os.clock() + math.min(30, distXZ(root.Position, target) / speed + 8)
        local lastPos, lastMove = root.Position, os.clock()
        while os.clock() < deadline do
            local _, h, r = characterParts()
            if not h or not r or h.Health <= 0 then
                break
            end
            if distXZ(r.Position, target) <= 8 then
                return finish(true)
            end
            h:MoveTo(Vector3.new(target.X, r.Position.Y, target.Z))
            task.wait(1)
            local _, _, r2 = characterParts()
            if r2 then
                if distXZ(r2.Position, lastPos) > 2 then
                    lastPos, lastMove = r2.Position, os.clock()
                elseif os.clock() - lastMove > 4 then
                    break
                end
            end
        end
    end
    return finish(closeEnough(12))
end
local TravelEnv = (getgenv and getgenv()) or _G
local TravelState = TravelEnv.SphinxTravelFarState
if type(TravelState) ~= "table" then
    TravelState = {Enabled = false, Busy = false, Hooked = false}
    TravelEnv.SphinxTravelFarState = TravelState
end
TravelState.Method = "Reset"
TravelState.Enabled = false
TravelState.Target = nil
TravelState.Busy = false do
    local playerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local oldGui = playerGui and playerGui:FindFirstChild("SphinxTravelFarGui")
    if oldGui then
        oldGui:Destroy()
    end
end
local function travelRemote()
    if TravelState.Remote and TravelState.Remote.Parent then
        return TravelState.Remote
    end
    local replicatedStorage = game:GetService("ReplicatedStorage")
    local eggGame = replicatedStorage:FindFirstChild("EggGame")
    local remotes = eggGame and eggGame:FindFirstChild("Remotes")
    local remote = remotes and remotes:FindFirstChild("Travel")
    TravelState.Remote = remote
    return remote
end
local function instantClose(target, limit)
    local _, _, root = characterParts()
    return root ~= nil and distXZ(root.Position, target) <= (limit or 8)
end
local function GoTarget(target, before, immediate, targetFn)
    target = (targetFn and targetFn()) or target or TravelState.Target
    if not target or TravelState.Busy then
        return false
    end
    TravelState.Busy = true
    local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local hrp = character and character:WaitForChild("HumanoidRootPart", 5)
    before = before or (hrp and hrp.Position)
    if before then
        local start = os.clock()
        while os.clock() - start < 3 do
            task.wait(immediate and 0.01 or 0.05)
            local current = LocalPlayer.Character
            local root = current and current:FindFirstChild("HumanoidRootPart")
            if root and (root.Position - before).Magnitude > 20 then
                break
            end
        end
    end
    if not immediate then
        task.wait(0.25)
    end
    for _ = 1, immediate and 5 or 3 do
        if targetFn then
            target = targetFn() or target
        end
        local current = LocalPlayer.Character
        local root = current and current:FindFirstChild("HumanoidRootPart")
        if root then
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = CFrame.new(target)
        end
        task.wait(immediate and 0.05 or 0.15)
    end
    TravelState.Busy = false
    if TravelState.TargetFn == targetFn then
        TravelState.Target = nil
        TravelState.TargetFn = nil
    end
    if targetFn then
        target = targetFn() or target
    end
    return instantClose(target, 12)
end
TravelState.GoFar = function ()
    return GoTarget(TravelState.Target, nil, true, TravelState.TargetFn)
end
local function installTravelHook()
    local remote = travelRemote()
    if not remote then
        return false
    end
    TravelState.Remote = remote
    if TravelState.Hooked then
        return true
    end
    if not (hookmetamethod and getnamecallmethod) then
        return false
    end
    TravelState.Hooked = true
    local ok = pcall(
        function ()
            local old
            old = hookmetamethod(
                game,
                "__namecall",
                function (self, ...)
                    local method = getnamecallmethod()
                    local args = {...}
                    if self == TravelState.Remote and method == "FireServer" and args[1] == "Trees" and TravelState.Enabled and TravelState.Target then
                        task.spawn(TravelState.GoFar)
                    end
                    return old(self, ...)
                end
            )
        end
    )
    if not ok then
        TravelState.Hooked = false
        return false
    end
    return true
end
local function SetTravelMethod(value)
    local method = (value == "Walk" or value == "Instant") and value or "Reset"
    TravelState.Method = method
    TravelState.Enabled = false
    return method
end
local function WalkPlanRoute(viaPoints, agentRadius)
    local character, _, root = characterParts()
    if not root then
        return nil, 0, false
    end
    local PathfindingService = game:GetService("PathfindingService")
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = character and {character} or {}
    rayParams.RespectCanCollide = true
    rayParams.IgnoreWater = true
    local function segmentClear(a, b)
        local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
        local dist = flat.Magnitude
        if dist < 2 then
            return true
        end
        local dir = flat.Unit
        local perp = Vector3.new(-dir.Z, 0, dir.X)
        for _, off in ipairs({0, 1.2, -1.2}) do
            local origin = Vector3.new(a.X + perp.X * off, a.Y + 2, a.Z + perp.Z * off)
            local hit = workspace:Raycast(origin, Vector3.new(dir.X * (dist - 1), b.Y - a.Y, dir.Z * (dist - 1)), rayParams)
            if hit then
                return false
            end
        end
        local steps = math.clamp(math.floor(dist / 14), 1, 8)
        for i = 1, steps do
            local t = i / (steps + 1)
            local px, pz = a.X + (b.X - a.X) * t, a.Z + (b.Z - a.Z) * t
            local py = a.Y + (b.Y - a.Y) * t
            if not workspace:Raycast(Vector3.new(px, py + 4, pz), Vector3.new(0, -9, 0), rayParams) then
                return false
            end
        end
        return true
    end
    local function smoothPoints(raw)
        if #raw <= 2 then
            return raw
        end
        local out = {raw[1]}
        local anchor = 1
        while anchor < #raw do
            local limit = math.min(#raw, anchor + 12)
            for k = anchor + 1, limit do
                if raw[k].Jump or math.abs(raw[k].Pos.Y - raw[k - 1].Pos.Y) > 3 then
                    limit = k
                    break
                end
            end
            local chosen = anchor + 1
            for j = limit, anchor + 2, -1 do
                if segmentClear(raw[anchor].Pos, raw[j].Pos) then
                    chosen = j
                    break
                end
            end
            out[#out + 1] = raw[chosen]
            anchor = chosen
        end
        return out
    end
    local function planLeg(fromPos, toPoint)
        local radii = agentRadius < 2.5 and {agentRadius, 2.5} or {agentRadius}
        for _, radius in ipairs(radii) do
            local path
            local ok = pcall(
                function ()
                    path = PathfindingService:CreatePath({AgentRadius = radius, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 16})
                    path:ComputeAsync(fromPos + Vector3.new(0, 2, 0), toPoint)
                end
            )
            if ok and path and path.Status == Enum.PathStatus.Success then
                local pts = path:GetWaypoints()
                local raw = {{Pos = fromPos, Jump = false}}
                for i = 2, #pts do
                    raw[#raw + 1] = {
                        Pos = pts[i].Position,
                        Jump = pts[i].Action == Enum.PathWaypointAction.Jump
                    }
                end
                if #raw == 1 then
                    raw[#raw + 1] = {Pos = toPoint, Jump = false}
                end
                raw[#raw].Pos = Vector3.new(toPoint.X, raw[#raw].Pos.Y, toPoint.Z)
                return smoothPoints(raw), true
            end
        end
        return {{Pos = fromPos, Jump = false}, {Pos = toPoint, Jump = false}}, false
    end
    local startPos = Vector3.new(root.Position.X, root.Position.Y - 3, root.Position.Z)
    local route = {{Pos = startPos, Jump = false}}
    local cursor, allPathOk = startPos, true
    for _, via in ipairs(viaPoints) do
        local leg, pathOk = planLeg(cursor, via)
        if not pathOk then
            allPathOk = false
        end
        for i = 2, #leg do
            route[#route + 1] = leg[i]
        end
        cursor = route[#route].Pos
    end
    local length = 0
    for i = 2, #route do
        length = length + distXZ(route[i - 1].Pos, route[i].Pos)
    end
    return route, length, allPathOk
end
local function WalkRoute(viaPoints, token, tokenValid, speedOverride, arriveRadius, useLaneCandidate)
    local target = viaPoints[#viaPoints]
    arriveRadius = arriveRadius or 4
    if instantClose(target, arriveRadius) then
        return true
    end
    if TravelState.Busy then
        local waitUntil = os.clock() + 10
        while TravelState.Busy and os.clock() < waitUntil do
            task.wait(0.05)
        end
        if instantClose(target, arriveRadius + 2) then
            return true
        end
        if TravelState.Busy then
            return false
        end
    end
    local _, humanoid0, root0 = characterParts()
    if not root0 or not humanoid0 or humanoid0.Health <= 0 then
        return false
    end
    local originalSpeed = humanoid0.WalkSpeed
    local speed = speedOverride or math.max(tonumber(originalSpeed) or 16, 8)
    TravelState.Busy = true
    if useLaneCandidate and SphinxStateRef then
        SphinxStateRef.status = "Walk: planning fastest route"
    end
    local route, routeLength, pathOk
    if useLaneCandidate and #viaPoints > 1 then
        local directRoute, directLength, directOk = WalkPlanRoute({target}, 1.5)
        if tokenValid and not tokenValid(token) then
            TravelState.Busy = false
            return false
        end
        local laneRoute, laneLength, laneOk = WalkPlanRoute(viaPoints, 1.5)
        if directOk and (not laneOk or directLength <= laneLength) then
            route, routeLength, pathOk = directRoute, directLength, directOk
        else
            route, routeLength, pathOk = laneRoute, laneLength, laneOk
        end
    else
        route, routeLength, pathOk = WalkPlanRoute(viaPoints, 1.5)
    end
    if not route or #route < 2 then
        TravelState.Busy = false
        return false
    end
    if tokenValid and not tokenValid(token) then
        TravelState.Busy = false
        return false
    end
    if useLaneCandidate and SphinxStateRef then
        SphinxStateRef.status = "Walk: route " .. math.floor(routeLength) .. " studs"
    end
    if speedOverride then
        humanoid0.WalkSpeed = speed
    end
    local cum = {0}
    local function buildCum()
        cum = {0}
        for i = 2, #route do
            cum[i] = cum[i - 1] + distXZ(route[i - 1].Pos, route[i].Pos)
        end
        routeLength = cum[#route]
    end
    buildCum()
    local function pointAt(d)
        if d >= routeLength then
            return route[#route].Pos
        end
        for i = 2, #route do
            if d <= cum[i] then
                local segLen = math.max(cum[i] - cum[i - 1], 0.001)
                local t = (d - cum[i - 1]) / segLen
                return route[i - 1].Pos:Lerp(route[i].Pos, t)
            end
        end
        return route[#route].Pos
    end
    local lookahead = math.clamp(speed * 0.3, 9, 22)
    local cornerReach = math.clamp(speed * 0.08, 3, 6)
    local segIndex, progress, bestProgress, lastProgressAt = 1, 0, 0, os.clock()
    local replans, offRouteSince, jumpCooldownUntil = 0, nil, 0
    local lastCarrot, lastIssue, lastRayAt = nil, 0, 0
    local walkRayParams = RaycastParams.new()
    walkRayParams.FilterType = Enum.RaycastFilterType.Exclude
    walkRayParams.RespectCanCollide = true
    walkRayParams.IgnoreWater = true
    local function jumpReach(humanoid)
        local gravity = math.max(workspace.Gravity, 1)
        local apexTime, jumpHeight
        if humanoid.UseJumpPower then
            apexTime = humanoid.JumpPower / gravity
            jumpHeight = humanoid.JumpPower * humanoid.JumpPower / (2 * gravity)
        else
            jumpHeight = humanoid.JumpHeight
            apexTime = math.sqrt(2 * math.max(jumpHeight, 0) / gravity)
        end
        return math.clamp(speed * apexTime, 4, 22), jumpHeight
    end
    local function tryJump(humanoid)
        if os.clock() < jumpCooldownUntil then
            return false
        end
        if humanoid.FloorMaterial == Enum.Material.Air then
            return false
        end
        local state = humanoid:GetState()
        if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
            return false
        end
        humanoid.Jump = true
        jumpCooldownUntil = os.clock() + 0.35
        return true
    end
    local deadline = os.clock() + math.clamp(routeLength / speed + 20, 25, 300)
    local arrived = false
    while os.clock() < deadline do
        if tokenValid and not tokenValid(token) then
            break
        end
        local character, humanoid, root = characterParts()
        if not root or not humanoid or humanoid.Health <= 0 then
            break
        end
        if speedOverride and humanoid.WalkSpeed ~= speed then
            humanoid.WalkSpeed = speed
        end
        if distXZ(root.Position, target) <= arriveRadius then
            arrived = true
            break
        end
        while segIndex < #route - 1 do
            local a, b = route[segIndex].Pos, route[segIndex + 1].Pos
            local abx, abz = b.X - a.X, b.Z - a.Z
            local lenSq = abx * abx + abz * abz
            local t = lenSq > 0 and ((root.Position.X - a.X) * abx + (root.Position.Z - a.Z) * abz) / lenSq or 1
            if t >= 0.98 or distXZ(root.Position, b) <= cornerReach then
                segIndex = segIndex + 1
            else
                break
            end
        end
        local a, b = route[segIndex].Pos, route[segIndex + 1].Pos
        local abx, abz = b.X - a.X, b.Z - a.Z
        local lenSq = math.max(abx * abx + abz * abz, 0.001)
        local t = math.clamp(((root.Position.X - a.X) * abx + (root.Position.Z - a.Z) * abz) / lenSq, 0, 1)
        progress = cum[segIndex] + t * (cum[segIndex + 1] - cum[segIndex])
        local offRoute = distXZ(root.Position, Vector3.new(a.X + abx * t, root.Position.Y, a.Z + abz * t))
        if progress > bestProgress + 3 then
            bestProgress, lastProgressAt = progress, os.clock()
        end
        if offRoute > 20 then
            offRouteSince = offRouteSince or os.clock()
        else
            offRouteSince = nil
        end
        local stuck = os.clock() - lastProgressAt > 2.2 and routeLength - progress > arriveRadius + 4
        local lost = offRouteSince and os.clock() - offRouteSince > 0.8
        if (stuck or lost) and replans < 2 then
            replans = replans + 1
            local wider = replans == 1 and 2.5 or 3.5
            local newRoute, newLength, newOk = WalkPlanRoute({target}, wider)
            if not newOk and useLaneCandidate and #viaPoints > 1 then
                local laneRoute, laneLength, laneOk = WalkPlanRoute(viaPoints, wider)
                if laneOk then
                    newRoute, newLength, newOk = laneRoute, laneLength, laneOk
                end
            end
            if newRoute and #newRoute >= 2 then
                route, routeLength, pathOk = newRoute, newLength, newOk
                buildCum() segIndex, progress, bestProgress, lastProgressAt = 1, 0, 0, os.clock() offRouteSince, lastCarrot = nil, nil
                deadline = os.clock() + math.clamp(routeLength / speed + 20, 25, 300)
                tryJump(humanoid)
            else
                lastProgressAt = os.clock()
            end
        else
            local carrot = pointAt(math.min(progress + lookahead, routeLength))
            local reachDist, jumpHeight = jumpReach(humanoid)
            local nextPoint = route[segIndex + 1]
            if nextPoint.Jump and distXZ(root.Position, nextPoint.Pos) <= reachDist then
                tryJump(humanoid)
            end
            local flat = Vector3.new(carrot.X - root.Position.X, 0, carrot.Z - root.Position.Z)
            if flat.Magnitude > 1 and os.clock() - lastRayAt >= 0.05 then
                lastRayAt = os.clock()
                walkRayParams.FilterDescendantsInstances = character and {character} or {}
                local feetY = root.Position.Y - (humanoid.HipHeight + root.Size.Y / 2)
                local origin = Vector3.new(root.Position.X, feetY + 1.2, root.Position.Z)
                local hit = workspace:Raycast(origin, flat.Unit * reachDist, walkRayParams)
                if hit and hit.Instance:IsA("BasePart") then
                    local top = -math.huge
                    local cf, sz = hit.Instance.CFrame, hit.Instance.Size
                    for _, x in ipairs({-0.5, 0.5}) do
                        for _, y in ipairs({-0.5, 0.5}) do
                            for _, z in ipairs({-0.5, 0.5}) do
                                top = math.max(top, (cf * Vector3.new(sz.X * x, sz.Y * y, sz.Z * z)).Y)
                            end
                        end
                    end
                    local obstacleHeight = top - feetY
                    if obstacleHeight > 1.1 and obstacleHeight < jumpHeight * 0.85 then
                        tryJump(humanoid)
                    end
                end
            end
            if not lastCarrot or distXZ(lastCarrot, carrot) > 0.5 or os.clock() - lastIssue >= 0.1 then
                lastCarrot, lastIssue = carrot, os.clock()
                humanoid:MoveTo(carrot)
            end
        end
        task.wait()
    end
    local _, humanoid, root = characterParts()
    if humanoid and root then
        humanoid:MoveTo(root.Position)
    end
    if speedOverride and humanoid == humanoid0 then
        humanoid.WalkSpeed = originalSpeed
    end
    TravelState.Busy = false
    return arrived or instantClose(target, arriveRadius + 2)
end
local function WalkToTarget(target, token, tokenValid, speedOverride, arriveRadius)
    return WalkRoute({target}, token, tokenValid, speedOverride, arriveRadius, false)
end
local function HoverStaging()
    local target = Vector3.new(25, 8, 0)
    local character, humanoid, root = characterParts()
    if not character or not humanoid or not root or humanoid.Health <= 0 then
        return false
    end
    if distXZ(root.Position, target) <= 3 and math.abs(root.Position.Y - 8) <= 2 then
        return true
    end
    TravelState.Busy = true
    local saved = {}
    local hoverCharacter = nil
    local oldSpeed = humanoid.WalkSpeed
    local deadline = os.clock() + math.clamp(distXZ(root.Position, target) / 60 + 8, 8, 30)
    local lastMoveTo = 0
    while os.clock() < deadline do
        character, humanoid, root = characterParts()
        if not character or not humanoid or not root or humanoid.Health <= 0 then
            break
        end
        local offset = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
        if offset.Magnitude <= 3 then
            break
        end
        if character ~= hoverCharacter then
            hoverCharacter = character
            for _, obj in ipairs(character:GetDescendants()) do
                if obj:IsA("BasePart") then
                    if saved[obj] == nil then
                        saved[obj] = obj.CanCollide
                    end
                    obj.CanCollide = false
                end
            end
        end
        humanoid.WalkSpeed = 75
        if os.clock() - lastMoveTo >= 0.1 then
            lastMoveTo = os.clock()
            humanoid:MoveTo(target)
        end
        local direction = offset.Unit
        local speed = math.clamp(offset.Magnitude * 2.5, 25, 75)
        root.AssemblyLinearVelocity = Vector3.new(direction.X * speed, math.clamp((8 - root.Position.Y) * 4, -25, 25), direction.Z * speed)
        task.wait()
    end character, humanoid, root = characterParts()
    if humanoid then
        humanoid.WalkSpeed = oldSpeed
        if root then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            humanoid:MoveTo(root.Position)
        end
    end
    for obj, canCollide in pairs(saved) do
        if obj.Parent then
            obj.CanCollide = canCollide
        end
    end
    TravelState.Busy = false
    return root ~= nil and distXZ(root.Position, target) <= 5
end
local function HoverGlideTo(target, heightY, validFn, speedValue, arriveRadius)
    arriveRadius = arriveRadius or 4
    local character, humanoid, root = characterParts()
    if not character or not humanoid or not root or humanoid.Health <= 0 then
        return false
    end
    if distXZ(root.Position, target) <= arriveRadius then
        return true
    end
    if TravelState.Busy then
        local waitUntil = os.clock() + 10
        while TravelState.Busy and os.clock() < waitUntil do
            task.wait(0.05)
        end
        if distXZ(root.Position, target) <= arriveRadius + 2 then
            return true
        end
        if TravelState.Busy then
            return false
        end
    end
    TravelState.Busy = true
    local saved, glideCharacter = {}, nil
    local oldSpeed = humanoid.WalkSpeed
    local speed = math.clamp(tonumber(speedValue) or math.max(oldSpeed, 75), 25, 200)
    local deadline = os.clock() + math.clamp(distXZ(root.Position, target) / speed + 15, 20, 180)
    local lastMoveTo, arrived = 0, false
    while os.clock() < deadline do
        if validFn and not validFn() then
            break
        end character, humanoid, root = characterParts()
        if not character or not humanoid or not root or humanoid.Health <= 0 then
            break
        end
        local offset = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
        if offset.Magnitude <= arriveRadius then
            arrived = true
            break
        end
        if character ~= glideCharacter then
            glideCharacter = character
            for _, obj in ipairs(character:GetDescendants()) do
                if obj:IsA("BasePart") then
                    if saved[obj] == nil then
                        saved[obj] = obj.CanCollide
                    end
                    obj.CanCollide = false
                end
            end
        end
        humanoid.WalkSpeed = speed
        if os.clock() - lastMoveTo >= 0.1 then
            lastMoveTo = os.clock()
            humanoid:MoveTo(Vector3.new(target.X, heightY, target.Z))
        end
        local direction = offset.Unit
        local moveSpeed = math.clamp(offset.Magnitude * 2.5, 25, speed)
        local vel = root.AssemblyLinearVelocity
        local targetVy = math.clamp((heightY - root.Position.Y) * 4, -25, 25)
        root.AssemblyLinearVelocity = Vector3.new(direction.X * moveSpeed, vel.Y + (targetVy - vel.Y) * 0.35, direction.Z * moveSpeed)
        task.wait()
    end character, humanoid, root = characterParts()
    if humanoid then
        humanoid.WalkSpeed = oldSpeed
        if root then
            root.AssemblyLinearVelocity = Vector3.new(0, math.clamp((target.Y - root.Position.Y) * 3, -15, 15), 0)
            root.AssemblyAngularVelocity = Vector3.zero
            humanoid:MoveTo(Vector3.new(target.X, target.Y, target.Z))
        end
    end
    for obj, canCollide in pairs(saved) do
        if obj.Parent then
            obj.CanCollide = canCollide
        end
    end
    TravelState.Busy = false
    return arrived or (root ~= nil and distXZ(root.Position, target) <= arriveRadius + 2)
end
local function InstantTravelTo(target, targetFn)
    if targetFn then
        target = targetFn() or target
    end
    if instantClose(target, 8) then
        return true
    end
    if TravelState.Busy then
        local waitUntil = os.clock() + 10
        while TravelState.Busy and os.clock() < waitUntil do
            task.wait(0.05)
        end
        if targetFn then
            target = targetFn() or target
        end
        if instantClose(target, 12) then
            return true
        end
    end
    local remote = travelRemote()
    if not remote then
        return ResetTeleportTo(target)
    end
    TravelState.Target = nil
    TravelState.TargetFn = nil
    if SphinxStateRef then
        SphinxStateRef.status = "Instant: Hover 25, 8, 0"
    end
    HoverStaging()
    if SphinxStateRef then
        SphinxStateRef.status = "Instant: Travel farm"
    end
    if targetFn then
        target = targetFn() or target
    end
    TravelState.Target = target
    TravelState.TargetFn = targetFn
    TravelState.Enabled = true
    local _, _, root = characterParts()
    local before = root and root.Position
    local hooked = installTravelHook()
    if not hooked then
        task.spawn(function ()
            GoTarget(target, before, true, targetFn)
        end)
    end
    remote:FireServer("Trees")
    local start = os.clock()
    while not TravelState.Busy and os.clock() - start < 1 do
        task.wait(0.03)
    end
    while TravelState.Busy and os.clock() - start < 7 do
        task.wait(0.05)
    end
    if targetFn then
        target = targetFn() or target
    end
    if instantClose(target, 12) and TravelState.Target == nil then
        return true
    end
    if not TravelState.Busy then
        return GoTarget(target, before, true, targetFn)
    end
    return instantClose(target, 12)
end
local function WalkTravelTo(target)
    if instantClose(target, 4) then
        return true
    end
    local startState = SphinxStateRef
    local startToken = startState and startState.token
    local function valid()
        local state = SphinxStateRef
        if not state then
            return true
        end
        if state.stop then
            return false
        end
        if startToken ~= nil and state.token ~= startToken then
            return false
        end
        return state.chop or state.choc or state.gift or state.snowball or state.stealFruit or state.autoHop
    end
    local _, humanoid, root = characterParts()
    if not root or not humanoid then
        return false
    end
    local speed = math.clamp(math.max(humanoid.WalkSpeed, 75), 75, 150)
    local viaPoints = {}
    if math.abs(root.Position.Z) > 8 and math.abs(target.X - root.Position.X) > 30 then
        viaPoints[#viaPoints + 1] = Vector3.new(root.Position.X, 3, 0)
    end
    if math.abs(target.Z) > 8 and math.abs(target.X - root.Position.X) > 30 then
        viaPoints[#viaPoints + 1] = Vector3.new(target.X, 3, 0)
    end
    viaPoints[#viaPoints + 1] = target
    for i, point in ipairs(viaPoints) do
        if startState then
            startState.status = i < #viaPoints and "Walk: lane Z0" or "Walk: hover Y5"
        end
        if not HoverGlideTo(point, 5, valid, speed, i < #viaPoints and 6 or 4) then
            return false
        end
    end
    return true
end
local function ChopTravelTo(target)
    if TravelState.Method == "Walk" then
        return WalkTravelTo(target)
    end
    if TravelState.Method == "Instant" then
        return InstantTravelTo(target)
    end
    return ResetTeleportTo(target)
end
local function SphinxMoveOrReset(moveFn, token, target, reach, interruptFn)
    local _, _, root = characterParts()
    if root and distXZ(root.Position, target) > 200 then
        return ChopTravelTo(Vector3.new(target.X - 3, 3, target.Z))
    end
    return moveFn(token, target, reach, interruptFn)
end
local function CarryLaneZ()
    return 0
end
local ExtraState = {
    Core = nil,
    Started = false,
    Cooldown = {},
    Claimed = 0,
    Offline = false,
    Json = {},
    Config = nil,
    Trees = nil,
    Shared = nil,
    Mounts = nil,
    Snowman = nil,
    Codes = {},
    CodesLoaded = false
}
local PetSellState = {
    MaxRarity = "Common",
    KeepMutated = true,
    KeepGiant = true,
    KeepBest = 5,
    SellAt = 10,
    Sold = 0,
    Once = false,
    Started = false,
    NextAt = 0
}
local EspState = {
    Trees = false,
    Fruits = false,
    Players = false,
    Hatch = false,
    TargetLine = false,
    Show = {Name = true, XP = true, Distance = true},
    MinMutation = "Normal",
    Limit = 15,
    Alert = false,
    AlertMutation = "Rainbow",
    Pool = {},
    Folder = nil,
    Line = nil,
    Alerted = {}
}
local WorldState = {Saved = nil, Effects = {}, Conn = nil, Capped = false}
local ClaimState = {Enabled = false, Kinds = {}, Codes = false}
local EquipState = {Axe = false, Trail = false, Mount = false, BuyAxe = false, BuyGarden = false}
local GoState = {Place = "Base", Token = 0}
local HopState = {Pick = "Random", Busy = false}
local function extraReady(key)
    return os.clock() >= (ExtraState.Cooldown[key] or 0)
end
local function extraMark(key, seconds)
    ExtraState.Cooldown[key] = os.clock() + seconds
end
local function extraNotify(title, text)
    pcall(function ()
        Library:Notify({
            Title = uiTextEN(title),
            TitleID = uiTextID(uiTextEN(title)),
            Content = uiTextEN(text),
            ContentID = uiTextID(uiTextEN(text)),
            Duration = 4,
        })
    end)
end
local function eggGame()
    local rs = game:GetService("ReplicatedStorage")
    return rs:FindFirstChild("EggGame")
end
local function eggRemotes()
    local eg = eggGame()
    return eg and eg:FindFirstChild("Remotes")
end
local function eggConfig()
    if ExtraState.Config then
        return ExtraState.Config
    end
    local eg = eggGame()
    local mod = eg and eg:FindFirstChild("Config")
    if mod then
        local ok, res = pcall(require, mod)
        if ok and type(res) == "table" then
            ExtraState.Config = res
        end
    end
    return ExtraState.Config
end
local function treesConfig()
    if ExtraState.Trees then
        return ExtraState.Trees
    end
    local eg = eggGame()
    local mod = eg and eg:FindFirstChild("Trees")
    if mod then
        local ok, res = pcall(require, mod)
        if ok and type(res) == "table" then
            ExtraState.Trees = res
        end
    end
    return ExtraState.Trees
end
local function sharedConfig()
    if ExtraState.Shared then
        return ExtraState.Shared
    end
    local rs = game:GetService("ReplicatedStorage")
    local shared = rs:FindFirstChild("Shared")
    local mod = shared and shared:FindFirstChild("Config")
    if mod then
        local ok, res = pcall(require, mod)
        if ok and type(res) == "table" then
            ExtraState.Shared = res
        end
    end
    return ExtraState.Shared
end
local function formatNum(n)
    n = tonumber(n) or 0
    local suffix = {"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"}
    if math.abs(n) < 1000 then
        return tostring(math.floor(n + 0.5))
    end
    local idx = math.min(math.floor(math.log10(math.abs(n)) / 3), #suffix - 1)
    local v = n / (1000 ^ idx)
    local text = string.format(math.abs(v) >= 100 and "%.0f" or math.abs(v) >= 10 and "%.1f" or "%.2f", v)
    text = string.gsub(text, "%.?0+$", "")
    return text .. suffix[idx + 1]
end
local function attrJson(name)
    local text = LocalPlayer and LocalPlayer:GetAttribute(name)
    if type(text) ~= "string" or text == "" then
        return {}
    end
    local cached = ExtraState.Json[name]
    if cached and cached.text == text then
        return cached.value
    end
    local ok, res = pcall(function ()
        return game:GetService("HttpService"):JSONDecode(text)
    end)
    local value = ok and type(res) == "table" and res or {}
    ExtraState.Json[name] = {text = text, value = value}
    return value
end
local function ownedHas(attr, key)
    for _, v in pairs(attrJson(attr)) do
        if v == key then
            return true
        end
    end
    local text = LocalPlayer and LocalPlayer:GetAttribute(attr)
    if type(text) == "string" then
        for part in string.gmatch(text, "[^,]+") do
            if part == key then
                return true
            end
        end
    end
    return false
end
local function mutationData()
    if ExtraState.MutRank then
        return ExtraState.MutRank, ExtraState.MutColor
    end
    local rank, color, list = {Normal = 1}, {}, {}
    local cfg = eggConfig()
    if cfg and type(cfg.Mutations) == "table" then
        for _, m in pairs(cfg.Mutations) do
            if type(m) == "table" and m.Name then
                list[#list + 1] = m
                color[m.Name] = m.Color
            end
        end
    end
    table.sort(
        list,
        function (a, b)
            if (a.Name == "Normal") ~= (b.Name == "Normal") then
                return a.Name == "Normal"
            end
            return (a.IncomeMultiplier or 1) < (b.IncomeMultiplier or 1)
        end
    )
    for i, m in ipairs(list) do
        rank[m.Name] = i
    end
    ExtraState.MutRank, ExtraState.MutColor = rank, color
    return rank, color
end
local function mutationParts(mut)
    local rank = mutationData()
    local out = {}
    for part in string.gmatch(tostring(mut or "Normal"), "[^+]+") do
        if part ~= "Normal" and part ~= "" and (rank[part] or not next(rank)) then
            out[#out + 1] = part
        end
    end
    return out
end
local function mutationScore(mut)
    local rank = mutationData()
    local best = 1
    for _, part in ipairs(mutationParts(mut)) do
        best = math.max(best, rank[part] or 2)
    end
    return best
end
local function minMutationOk(mut, minName)
    local rank = mutationData()
    return mutationScore(mut) >= (rank[minName] or 1)
end
local function tierOptions()
    local cfg = eggConfig()
    if cfg and type(cfg.Tiers) == "table" and #cfg.Tiers > 0 then
        local out = {}
        for _, v in ipairs(cfg.Tiers) do
            out[#out + 1] = tostring(v)
        end
        return out
    end
    return {
        "Common",
        "Uncommon",
        "Rare",
        "Epic",
        "Legendary",
        "Mythic",
        "Secret",
        "Supreme",
        "Celestial",
        "Cosmic"
    }
end
local function tierRank(name)
    for i, v in ipairs(tierOptions()) do
        if v == name then
            return i
        end
    end
    return 99
end
local function petIncomeOf(tier, mut, giant, species)
    local cfg = eggConfig()
    if cfg and type(cfg.petIncome) == "function" then
        local ok, res = pcall(cfg.petIncome, tier, mut or "Normal", giant or 0, species)
        if ok and tonumber(res) then
            return tonumber(res)
        end
    end
    return tierRank(tier) * 1000
end
local function petTools()
    local out = {}
    for _, holder in ipairs({
        LocalPlayer and LocalPlayer.Character,
        LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
    }) do
        if holder then
            for _, obj in ipairs(holder:GetChildren()) do
                if obj:IsA("Tool") and obj:GetAttribute("PetId") ~= nil then
                    out[#out + 1] = obj
                end
            end
        end
    end
    return out
end
local function petSellList()
    local pets, seen = {}, {}
    for _, tool in ipairs(petTools()) do
        local id, species, tier = tool:GetAttribute("PetId"), tool:GetAttribute("PetSpecies"), tool:GetAttribute("PetTier")
        if type(id) == "string" and type(species) == "string" and type(tier) == "string" and not seen[id] then
            seen[id] = true
            local mut, giant = tool:GetAttribute("PetMutation"), tonumber(tool:GetAttribute("PetGiant")) or 0
            pets[#pets + 1] = {
                id = id,
                tier = tier,
                mutation = mut,
                giant = giant,
                locked = tool:GetAttribute("Locked") == true,
                income = petIncomeOf(tier, mut, giant, species)
            }
        end
    end
    table.sort(pets, function (a, b)
        return a.income > b.income
    end)
    local ids, total = {}, 0
    local cfg = eggConfig()
    local seconds = cfg and tonumber(cfg.SellSeconds) or 0
    for i, pet in ipairs(pets) do
        if i > PetSellState.KeepBest and not pet.locked and pet.income > 0 and tierRank(pet.tier) <= tierRank(PetSellState.MaxRarity) and not (PetSellState.KeepMutated and #mutationParts(pet.mutation) > 0) and not (PetSellState.KeepGiant and pet.giant > 0) then
            ids[#ids + 1] = pet.id
            total = total + pet.income * seconds
        end
    end
    return ids, total
end
local function petSellSpot()
    local lobby = workspace:FindFirstChild("Lobby")
    local shop = lobby and lobby:FindFirstChild("SellShop")
    local pad = shop and shop:GetAttribute("Pad")
    return typeof(pad) == "Vector3" and pad or nil
end
local function doPetSell(once)
    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") ~= nil then
        return
    end
    if not once and os.clock() < PetSellState.NextAt then
        return
    end
    local ids, total = petSellList()
    if #ids < (once and 1 or math.max(PetSellState.SellAt, 1)) then
        if once then
            extraNotify("Sell", "Nothing to sell")
        end
        PetSellState.NextAt = os.clock() + 5
        return
    end
    local pad = petSellSpot()
    local _, _, root = characterParts()
    if pad and root and distXZ(root.Position, pad) > 6 then
        if not once and ExtraState.Core and ExtraState.Core.chop and distXZ(root.Position, pad) > 250 then
            PetSellState.NextAt = os.clock() + 10
            return
        end
        if not WalkToTarget(pad) then
            PetSellState.NextAt = os.clock() + 30
            return
        end
    end
    local remotes = eggRemotes()
    local remote = remotes and remotes:FindFirstChild("SellPets")
    if not remote then
        PetSellState.NextAt = os.clock() + 30
        return
    end
    local before = #petTools()
    pcall(function ()
        remote:FireServer(ids)
    end)
    local deadline = os.clock() + 4
    while os.clock() < deadline and #petTools() > before - #ids do
        task.wait(0.1)
    end
    local sold = math.max(before - #petTools(), 0)
    PetSellState.Sold = PetSellState.Sold + sold
    if ExtraState.Core then
        ExtraState.Core.sold = (tonumber(ExtraState.Core.sold) or 0) + sold
    end
    if sold > 0 then
        extraNotify("Sell", sold .. " sold for $" .. formatNum(total * sold / math.max(#ids, 1)))
    end
    PetSellState.NextAt = os.clock() + (sold > 0 and 10 or 60)
end
local function startPetSellLoop(core)
    ExtraState.Core = core or ExtraState.Core
    if PetSellState.Started then
        return
    end
    PetSellState.Started = true
    task.spawn(
        function ()
            while true do
                if ExtraState.Core then
                    ExtraState.Core.sellTiers = {}
                end
                if PetSellState.Once then
                    PetSellState.Once = false
                    pcall(doPetSell, true)
                elseif ExtraState.Core and ExtraState.Core.sell then
                    pcall(doPetSell, false)
                end
                task.wait(1)
            end
        end
    )
end
local function plotInst()
    local plots = workspace:FindFirstChild("Plots")
    local id = LocalPlayer and LocalPlayer:GetAttribute("PlotId")
    return plots and id and plots:FindFirstChild("Plot" .. tostring(id)) or nil
end
local function fruitXp(name)
    local cfg = eggConfig()
    if cfg and type(cfg.Fruits) == "table" then
        for _, f in pairs(cfg.Fruits) do
            if type(f) == "table" and f.Name == name then
                return tonumber(f.XP) or 0
            end
        end
    end
    return 0
end
local function espFolder()
    if EspState.Folder and EspState.Folder.Parent then
        return EspState.Folder
    end
    local parent = nil
    pcall(function ()
        parent = gethui and gethui() or game:GetService("CoreGui")
    end)
    if not parent then
        parent = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    end
    if not parent then
        return nil
    end
    local folder = Instance.new("Folder")
    folder.Name = "SphinxESP"
    folder.Parent = parent
    EspState.Folder = folder
    return folder
end
local function espLabel(index)
    if EspState.Pool[index] then
        return EspState.Pool[index]
    end
    local folder = espFolder()
    if not folder then
        return nil
    end
    local gui = Instance.new("BillboardGui")
    gui.Name = "ESP" .. index
    gui.AlwaysOnTop = true
    gui.Size = UDim2.new(0, 200, 0, 40)
    gui.StudsOffset = Vector3.new(0, 3, 0)
    gui.Enabled = false
    gui.Parent = folder
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0.4
    label.Text = ""
    label.Parent = gui
    EspState.Pool[index] = gui
    return gui
end
local function espCandidates()
    local out = {}
    local _, _, root = characterParts()
    if not root then
        return out
    end
    local treesCfg = treesConfig()
    local function add(inst, pos, name, xp, mut)
        if not inst or not pos then
            return
        end
        local parts = {}
        if EspState.Show.Name then
            parts[#parts + 1] = name
        end
        if EspState.Show.XP and xp and xp ~= "" then
            parts[#parts + 1] = xp
        end
        local dist = math.floor(distXZ(root.Position, pos))
        if EspState.Show.Distance then
            parts[#parts + 1] = dist .. "m"
        end
        local _, colors = mutationData()
        local color = mut and colors[mutationParts(mut)[1] or ""] or nil
        out[#out + 1] = {
            inst = inst,
            pos = pos,
            text = table.concat(parts, " | "),
            dist = dist,
            color = typeof(color) == "Color3" and color or Color3.new(1, 1, 1)
        }
    end
    if EspState.Trees then
        local lobby = workspace:FindFirstChild("Lobby")
        local zones = lobby and lobby:FindFirstChild("TreeZones")
        if zones then
            for _, zoneInst in ipairs(zones:GetChildren()) do
                local zi = tonumber(string.match(zoneInst.Name, "%d+"))
                local trees = zoneInst:FindFirstChild("Trees")
                if trees then
                    for _, tree in ipairs(trees:GetChildren()) do
                        local mut = tree:GetAttribute("Mutation")
                        if tree:GetAttribute("State") == "Standing" and (tonumber(tree:GetAttribute("Health")) or 0) > 0 and minMutationOk(mut, EspState.MinMutation) then
                            local fruitName = treesCfg and treesCfg.Zones and zi and treesCfg.Zones[zi] and treesCfg.Zones[zi].Fruit or tree.Name
                            local label = tostring(fruitName)
                            if mut and mut ~= "Normal" then
                                label = label .. " " .. tostring(mut)
                            end
                            local giant = tonumber(tree:GetAttribute("Giant")) or 0
                            if giant > 0 then
                                label = label .. " " .. giant .. "%"
                            end
                            local ok, pos = pcall(function ()
                                return tree:GetPivot().Position
                            end)
                            if ok then
                                add(tree, pos, label, fruitXp(fruitName) > 0 and formatNum(fruitXp(fruitName)) .. " XP" or "", mut)
                            end
                        end
                    end
                end
            end
        end
    end
    if EspState.Fruits then
        local ground = workspace:FindFirstChild("GroundFruits")
        if ground then
            for _, fruit in ipairs(ground:GetChildren()) do
                local mut = fruit:GetAttribute("Mutation")
                local name = fruit:GetAttribute("Fruit")
                if name and minMutationOk(mut, EspState.MinMutation) then
                    local label = tostring(name)
                    if mut and mut ~= "Normal" then
                        label = label .. " " .. tostring(mut)
                    end
                    local giant = tonumber(fruit:GetAttribute("Giant")) or 0
                    if giant > 0 then
                        label = label .. " " .. giant .. "%"
                    end
                    local ok, pos = pcall(function ()
                        return fruit:GetPivot().Position
                    end)
                    if ok then
                        add(fruit, pos, label, fruitXp(name) > 0 and formatNum(fruitXp(name)) .. " XP" or "", mut)
                    end
                end
            end
        end
    end
    if EspState.Players then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local hrp = player.Character:FindFirstChild("HumanoidRootPart")
                local hum = player.Character:FindFirstChildOfClass("Humanoid")
                if hrp then
                    add(hrp, hrp.Position, player.DisplayName or player.Name, hum and math.floor(hum.Health) .. " HP" or "", nil)
                end
            end
        end
    end
    if EspState.Hatch then
        local plot = plotInst()
        local incubators = plot and plot:FindFirstChild("Incubators")
        local cfg = eggConfig()
        if incubators then
            for _, model in ipairs(incubators:GetChildren()) do
                local tier = model:GetAttribute("EggTier")
                if type(tier) == "string" then
                    local need = cfg and cfg.TierXP and tonumber(cfg.TierXP[tier])
                    local xp = tonumber(model:GetAttribute("EggXP")) or 0
                    local mut = model:GetAttribute("EggMutation")
                    local label = tostring(tier) .. " Egg"
                    if mut and mut ~= "Normal" then
                        label = label .. " " .. tostring(mut)
                    end
                    local ok, pos = pcall(function ()
                        return model:GetPivot().Position
                    end)
                    if ok then
                        add(model, pos, label, need and need > 0 and math.floor(math.clamp(xp / need * 100, 0, 100)) .. "%" or "", mut)
                    end
                end
            end
        end
    end
    table.sort(out, function (a, b)
        return a.dist < b.dist
    end)
    return out
end
local function updateEsp()
    local anyEsp = EspState.Trees or EspState.Fruits or EspState.Players or EspState.Hatch
    if not anyEsp and not EspState.TargetLine and not EspState.Alert then
        if not EspState._espWasOn then
            return
        end
        EspState._espWasOn = false
    else
        EspState._espWasOn = true
    end
    local candidates = anyEsp and espCandidates() or {}
    for i = 1, math.max(EspState.Limit, #EspState.Pool) do
        local gui = espLabel(i)
        if gui then
            local cand = candidates[i]
            if cand and i <= EspState.Limit then
                gui.Adornee = cand.inst
                gui.Enabled = true
                local label = gui:FindFirstChildOfClass("TextLabel")
                if label then
                    label.Text = cand.text
                    label.TextColor3 = cand.color
                end
            else
                gui.Enabled = false
                gui.Adornee = nil
            end
        end
    end
    if EspState.TargetLine then
        local _, _, root = characterParts()
        local targetPos = nil
        local coreTarget = ExtraState.Core and ExtraState.Core.target
        if typeof(coreTarget) == "Instance" then
            local ok, pos = pcall(function ()
                return coreTarget:GetPivot().Position
            end)
            if ok then
                targetPos = pos
            end
        end
        if not targetPos and candidates[1] then
            targetPos = candidates[1].pos
        end
        if root and targetPos then
            if not EspState.Line or not EspState.Line.Parent then
                local part = Instance.new("Part")
                part.Name = "SphinxTargetLine"
                part.Anchored = true
                part.CanCollide = false
                part.CanQuery = false
                part.CanTouch = false
                part.Material = Enum.Material.Neon
                part.Color = Color3.fromRGB(167, 139, 250)
                part.Transparency = 0.35
                part.Parent = workspace
                EspState.Line = part
            end
            local from, to = root.Position, targetPos
            local mid = (from + to) / 2
            EspState.Line.Size = Vector3.new(0.15, 0.15, (to - from).Magnitude)
            EspState.Line.CFrame = CFrame.lookAt(mid, to)
            EspState.Line.Transparency = 0.35
        elseif EspState.Line then
            EspState.Line.Transparency = 1
        end
    elseif EspState.Line then
        EspState.Line.Transparency = 1
    end
    if EspState.Alert then
        local ground = workspace:FindFirstChild("GroundFruits")
        if ground then
            for _, fruit in ipairs(ground:GetChildren()) do
                local mut = fruit:GetAttribute("Mutation")
                if minMutationOk(mut, EspState.AlertMutation) and mutationScore(mut) > 1 and os.clock() >= (EspState.Alerted[fruit] or 0) then
                    EspState.Alerted[fruit] = os.clock() + 120
                    extraNotify("Rare Fruit", tostring(fruit:GetAttribute("Fruit") or "Fruit") .. " " .. tostring(mut))
                end
            end
        end
    end
end
local function setFullBright(on)
    local lighting = game:GetService("Lighting")
    if on and not WorldState.Saved then
        WorldState.Saved = {}
        for key, value in pairs({Brightness = 2, ClockTime = 14, FogEnd = 1000000, GlobalShadows = false}) do
            WorldState.Saved[key] = lighting[key]
            lighting[key] = value
        end
    elseif not on and WorldState.Saved then
        for key, value in pairs(WorldState.Saved) do
            lighting[key] = value
        end
        WorldState.Saved = nil
    end
end
local function setNoEffects(on)
    local classes = {
        ParticleEmitter = true,
        Trail = true,
        Beam = true,
        Smoke = true,
        Fire = true,
        Sparkles = true
    }
    local function kill(obj)
        if classes[obj.ClassName] and obj.Enabled then
            WorldState.Effects[obj] = true
            obj.Enabled = false
        end
    end
    if WorldState.Conn then
        WorldState.Conn:Disconnect()
        WorldState.Conn = nil
    end
    if on then
        WorldState.Conn = workspace.DescendantAdded:Connect(function (obj)
            pcall(kill, obj)
        end)
        task.spawn(function ()
            for i, obj in ipairs(workspace:GetDescendants()) do
                pcall(kill, obj)
                if i % 4000 == 0 then
                    task.wait()
                end
            end
        end)
    else
        for obj in pairs(WorldState.Effects) do
            if obj.Parent then
                pcall(function ()
                    obj.Enabled = true
                end)
            end
        end
        table.clear(WorldState.Effects)
    end
end
local function settingValue(key, inverted)
    return (LocalPlayer and LocalPlayer:GetAttribute("Setting" .. key) == true) ~= (inverted == true)
end
local function setGameSetting(key, inverted, value)
    if value == settingValue(key, inverted) then
        return
    end
    local remotes = eggRemotes()
    local remote = remotes and remotes:FindFirstChild("Settings")
    if remote then
        pcall(function ()
            remote:FireServer(key, value ~= (inverted == true))
        end)
    end
end
local function claimKindOn(name)
    return ClaimState.Enabled and ClaimState.Kinds[name] == true and LocalPlayer and LocalPlayer:GetAttribute("TutorialStep") == nil
end
local function claimDone(name, count)
    if count and count > 0 then
        ExtraState.Claimed = ExtraState.Claimed + count
        extraNotify(name, count == 1 and "Claimed" or count .. " claimed")
    end
end
local function runClaims()
    local remotes = eggRemotes()
    if not remotes then
        return
    end
    local cfg = eggConfig()
    if claimKindOn("Quests") then
        local count = 0
        for _, quest in pairs(attrJson("Quests")) do
            if type(quest) == "table" and quest.done == true and type(quest.id) == "string" and extraReady("quest " .. quest.id) then
                extraMark("quest " .. quest.id, 60)
                local remote = remotes:FindFirstChild("ClaimQuest")
                if remote then
                    pcall(function ()
                        remote:FireServer(quest.id)
                    end)
                    count = count + 1
                    task.wait(0.6)
                end
            end
        end
        claimDone("Quests", count)
    end
    if claimKindOn("Index") and cfg and type(cfg.PetPools) == "table" then
        local found, claimed, count = attrJson("IndexFound"), attrJson("IndexClaimed"), 0
        for pool, species in pairs(cfg.PetPools) do
            local ready = type(species) == "table" and #species > 0 and extraReady("index " .. tostring(pool))
            for _, v in pairs(claimed) do
                if v == pool then
                    ready = false
                end
            end
            if ready then
                for _, name in ipairs(species) do
                    local has = false
                    for _, v in pairs(found) do
                        if v == name then
                            has = true
                        end
                    end
                    if not has then
                        ready = false
                    end
                end
            end
            if ready then
                extraMark("index " .. tostring(pool), 600)
                local remote = remotes:FindFirstChild("ClaimIndex")
                if remote then
                    pcall(function ()
                        remote:FireServer(pool)
                    end)
                    count = count + 1
                    task.wait(1.1)
                end
            end
        end
        claimDone("Index", count)
    end
    if claimKindOn("Daily Gift") then
        local nextAt = LocalPlayer:GetAttribute("DailyNext")
        if type(nextAt) == "number" and nextAt <= workspace:GetServerTimeNow() and extraReady("daily") then
            extraMark("daily", 300)
            local remote = remotes:FindFirstChild("Daily")
            local ok, res = false, nil
            if remote then
                ok, res = pcall(function ()
                    return remote:InvokeServer("claim")
                end)
            end
            claimDone("Daily Gift", ok and res == "Done" and 1 or 0)
        end
    end
    if claimKindOn("Free Gift") and LocalPlayer:GetAttribute("FreeGiftClaimed") == false and extraReady("free gift") then
        extraMark("free gift", 3600)
        local remote = remotes:FindFirstChild("FreeGift")
        if remote then
            pcall(function ()
                remote:FireServer("claim")
            end)
            task.wait(2)
            claimDone("Free Gift", LocalPlayer:GetAttribute("FreeGiftClaimed") == true and 1 or 0)
        end
    end
    if claimKindOn("Offline Cash") and not ExtraState.Offline then
        ExtraState.Offline = true
        local remote = remotes:FindFirstChild("OfflineEarnings")
        if remote then
            pcall(function ()
                remote:FireServer("claim")
            end)
        end
    end
    if claimKindOn("Holiday Gifts") then
        local plot, count = plotInst(), 0
        local _, _, root = characterParts()
        if plot and root then
            for _, gift in ipairs(game:GetService("CollectionService"):GetTagged("PenGift")) do
                local id, readyAt = gift:GetAttribute("GiftId"), tonumber(gift:GetAttribute("ReadyAt")) or 0
                local ok, pos = pcall(function ()
                    return gift:GetPivot().Position
                end)
                if gift:IsDescendantOf(plot) and type(id) == "string" and readyAt <= workspace:GetServerTimeNow() and gift:GetAttribute("OpenedAt") == nil and ok and distXZ(root.Position, pos) < 55 and extraReady("gift " .. id) then
                    extraMark("gift " .. id, 60)
                    local remote = remotes:FindFirstChild("HolidayGifts")
                    if remote then
                        pcall(function ()
                            remote:FireServer("Open", id)
                        end)
                        count = count + 1
                        task.wait(1.5)
                    end
                end
            end
        end
        claimDone("Holiday Gifts", count)
    end
    if claimKindOn("Holiday Wheel") then
        local spins = tonumber(LocalPlayer:GetAttribute("HolidaySpins")) or 0
        if spins > 0 and extraReady("wheel") then
            extraMark("wheel", 15)
            local remote = remotes:FindFirstChild("HolidaySpin")
            if remote then
                pcall(function ()
                    remote:InvokeServer("spin", 1)
                end)
                task.wait(1)
                claimDone("Holiday Wheel", (tonumber(LocalPlayer:GetAttribute("HolidaySpins")) or 0) < spins and 1 or 0)
            end
        end
    end
    local chopOn = ExtraState.Core and ExtraState.Core.chop
    local carried = LocalPlayer:GetAttribute("CarriedFruit") ~= nil
    if claimKindOn("Garden Fruit") and not chopOn and not carried and extraReady("garden") then
        local plot = plotInst()
        local base = plot and plot:FindFirstChild("Base")
        local garden = base and base:FindFirstChild("Garden")
        local prompt = garden and garden:FindFirstChild("GardenPrompt", true)
        if prompt and prompt:IsA("ProximityPrompt") and prompt:GetAttribute("Usable") == true and (LocalPlayer:GetAttribute("GardenFruit") or "") ~= "" then
            extraMark("garden", 30)
            local ok, pos = pcall(function ()
                return prompt.Parent:GetPivot().Position
            end)
            if ok and WalkToTarget(pos) then
                if fireproximityprompt then
                    pcall(fireproximityprompt, prompt)
                else
                    pcall(function ()
                        prompt:InputHoldBegin()
                        task.wait((prompt.HoldDuration or 0) + 0.3)
                        prompt:InputHoldEnd()
                    end)
                end
                claimDone("Garden Fruit", 1)
            end
        end
    end
    if claimKindOn("Moon Egg") and not chopOn and not carried and extraReady("moon") then
        local plot = plotInst()
        if plot then
            for _, egg in ipairs(game:GetService("CollectionService"):GetTagged("MoonEgg")) do
                local ends = egg:GetAttribute("Ends")
                if egg:IsDescendantOf(plot) and type(ends) == "number" and ends <= workspace:GetServerTimeNow() and egg:GetAttribute("Opening") ~= true then
                    extraMark("moon", 60)
                    local ok, pos = pcall(function ()
                        return egg:GetPivot().Position
                    end)
                    if ok and WalkToTarget(pos) then
                        local remote = remotes:FindFirstChild("MoonEgg")
                        if remote then
                            pcall(function ()
                                remote:FireServer("open")
                            end)
                            task.wait(2)
                            claimDone("Moon Egg", 1)
                        end
                    end
                    break
                end
            end
        end
    end
    if claimKindOn("Snowman") and not chopOn and not carried and extraReady("snowman") then
        if not ExtraState.Snowman then
            local rs = game:GetService("ReplicatedStorage")
            local shared = rs:FindFirstChild("Shared")
            local mod = shared and shared:FindFirstChild("Snowman")
            if mod then
                local ok, res = pcall(require, mod)
                if ok and type(res) == "table" then
                    ExtraState.Snowman = res
                end
            end
        end
        local snow = ExtraState.Snowman
        local part = snow and snow.Parts and snow.Parts[(tonumber(LocalPlayer:GetAttribute("SnowParts")) or 0) + 1]
        if snow and part and workspace:GetServerTimeNow() < (snow.Ends or 0) and (tonumber(LocalPlayer:GetAttribute("Snow")) or 0) >= (part.Snow or math.huge) then
            extraMark("snowman", 60)
            local before = tonumber(LocalPlayer:GetAttribute("SnowParts")) or 0
            if snow.At and WalkToTarget(snow.At.Position) then
                local remote = remotes:FindFirstChild("Snowman")
                if remote then
                    if LocalPlayer:GetAttribute("SnowMet") ~= true then
                        pcall(function ()
                            remote:FireServer("Met")
                        end)
                        task.wait(1)
                    end
                    pcall(function ()
                        remote:FireServer("Rebuild")
                    end)
                    task.wait(3)
                    claimDone("Snowman", (tonumber(LocalPlayer:GetAttribute("SnowParts")) or 0) > before and 1 or 0)
                end
            end
        end
    end
end
local function runCodes()
    if not ClaimState.Codes or not LocalPlayer or LocalPlayer:GetAttribute("TutorialStep") ~= nil then
        return
    end
    if not ExtraState.CodesLoaded then
        ExtraState.CodesLoaded = true
        pcall(
            function ()
                local file = "SphinxChopEgg_Codes_" .. LocalPlayer.UserId .. ".json"
                if isfile and isfile(file) then
                    ExtraState.Codes = game:GetService("HttpService"):JSONDecode(readfile(file)) or {}
                end
            end
        )
    end
    local remotes = eggRemotes()
    local remote = remotes and remotes:FindFirstChild("Code")
    if not remote then
        return
    end
    for _, code in ipairs({"CHRISTMAS", "BOB", "SANTA", "METEOR", "200FRUITS", "CHOCOTRADE"}) do
        if ClaimState.Codes and not ExtraState.Codes[code] and extraReady("code " .. code) then
            local ok, res = pcall(function ()
                return remote:InvokeServer(code)
            end)
            local text = ok and (res == true and "Done" or type(res) == "string" and res) or "No answer"
            if text == "Done" or text == "Used" then
                ExtraState.Codes[code] = true
                pcall(function ()
                    writefile("SphinxChopEgg_Codes_" .. LocalPlayer.UserId .. ".json", game:GetService("HttpService"):JSONEncode(ExtraState.Codes))
                end)
            else
                extraMark("code " .. code, text == "Wrong" and 3600 or 120)
            end
            if text == "Done" then
                extraNotify(code, "Redeemed")
            end
            task.wait(1.5)
        end
    end
end
local function bestTrailKey()
    local shared, cfg = sharedConfig(), eggConfig()
    if not shared or type(shared.Trails) ~= "table" then
        return nil
    end
    local best, bestForce = nil, 0
    for _, trail in pairs(shared.Trails) do
        if type(trail) == "table" and trail.Key and ownedHas("Trails", trail.Key) then
            local force = cfg and cfg.Training and cfg.Training.TrailForce and tonumber(cfg.Training.TrailForce[trail.Key]) or 1
            if force > bestForce then
                best, bestForce = trail.Key, force
            end
        end
    end
    return best
end
local function bestMount()
    if not ExtraState.Mounts then
        local eg = eggGame()
        local mod = eg and eg:FindFirstChild("Mounts")
        if mod then
            local ok, res = pcall(require, mod)
            if ok and type(res) == "table" then
                ExtraState.Mounts = res
            end
        end
    end
    local mounts = ExtraState.Mounts
    if not mounts or type(mounts.List) ~= "table" then
        return nil
    end
    local best = nil
    for _, mount in pairs(mounts.List) do
        if type(mount) == "table" and mount.Key and ownedHas("MountsOwned", mount.Key) and (not best or (mount.Bonus or 1) > (best.Bonus or 1)) then
            best = mount
        end
    end
    return best
end
local function runEquipBuy()
    local remotes = eggRemotes()
    if not remotes or not LocalPlayer then
        return
    end
    local cfg = eggConfig()
    if EquipState.Axe then
        local level = tonumber(LocalPlayer:GetAttribute("AxeLevel")) or 0
        if level > 0 and (tonumber(LocalPlayer:GetAttribute("AxeSkin")) or 0) ~= level and extraReady("equip axe") then
            extraMark("equip axe", 60)
            local remote = remotes:FindFirstChild("AxeShop")
            if remote then
                pcall(function ()
                    remote:InvokeServer("Equip", level)
                end)
            end
        end
    end
    if EquipState.Trail and extraReady("equip trail") then
        local key = bestTrailKey()
        if key and LocalPlayer:GetAttribute("TrailLook") ~= key then
            extraMark("equip trail", 60)
            local remote = remotes:FindFirstChild("Trail")
            if remote then
                pcall(function ()
                    remote:FireServer("wear", key)
                end)
            end
        end
    end
    if EquipState.Mount and extraReady("equip mount") then
        local mount = bestMount()
        if mount and LocalPlayer:GetAttribute("EquippedMount") ~= mount.Key then
            extraMark("equip mount", 60)
            local remote = remotes:FindFirstChild("MountShop")
            if remote then
                pcall(function ()
                    remote:InvokeServer("Equip", mount.Key)
                end)
            end
        end
    end
    if EquipState.BuyAxe and cfg and cfg.Axes and type(cfg.Axes.List) == "table" and extraReady("buy axe") then
        local nextLevel = (tonumber(LocalPlayer:GetAttribute("AxeLevel")) or 0) + 1
        local axe = cfg.Axes.List[nextLevel]
        if axe and (tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0) >= (tonumber(axe.Price) or math.huge) then
            extraMark("buy axe", 60)
            local remote = remotes:FindFirstChild("AxeShop")
            if remote then
                pcall(function ()
                    remote:InvokeServer("Buy", nextLevel)
                end)
                extraNotify("Axe", tostring(axe.Name or "Bought"))
            end
        end
    end
    if EquipState.BuyGarden and extraReady("buy garden") then
        local eg = eggGame()
        if eg and eg:GetAttribute("GardenOn") == true then
            local best, bestPrice = nil, nil
            for _, sign in ipairs(game:GetService("CollectionService"):GetTagged("GardenSign")) do
                local price = sign:GetAttribute("Price")
                if sign:GetAttribute("OwnerUserId") == LocalPlayer.UserId and sign:GetAttribute("Locked") ~= true and type(price) == "number" and price >= 0 and (not bestPrice or price < bestPrice) then
                    best, bestPrice = sign, price
                end
            end
            if best and (tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0) >= bestPrice then
                extraMark("buy garden", 60)
                local remote = remotes:FindFirstChild("Garden")
                if remote then
                    pcall(
                        function ()
                            remote:InvokeServer(best:GetAttribute("Unlock") == true and "Unlock" or "Upgrade", best:GetAttribute("Kind"), (tonumber(best:GetAttribute("Level")) or 0) + 1)
                        end
                    )
                    extraNotify("Garden", "Upgraded")
                end
            end
        end
    end
end
local function zoneNames()
    local trees = treesConfig()
    local out = {}
    if trees and type(trees.Zones) == "table" then
        for i, zone in ipairs(trees.Zones) do
            out[#out + 1] = tostring(zone.Name or ("Zone " .. i))
        end
    end
    if #out == 0 then
        for i = 1, 12 do
            out[#out + 1] = "Zone " .. i
        end
    end
    return out
end
local function zoneSpot(index)
    local lobby = workspace:FindFirstChild("Lobby")
    local zones = lobby and lobby:FindFirstChild("TreeZones")
    local zone = zones and zones:FindFirstChild("Zone" .. index)
    local ground = zone and zone:FindFirstChild("Ground")
    if ground and ground:IsA("BasePart") then
        return Vector3.new(ground.Position.X - ground.Size.X / 2 + 2, 3, 0)
    end
    return Vector3.new(index == 1 and 97 or 189 + 56 * (index - 2) - 26, 3, 0)
end
local function placeSpot(name)
    if name == "Sell Shop" then
        return petSellSpot()
    end
    if name == "Farm" then
        return zoneSpot(1)
    end
    local plot = plotInst()
    local frame = plot and plot:GetAttribute("Frame")
    local shared = sharedConfig()
    local scale = shared and shared.Layout and tonumber(shared.Layout.Scale) or 1
    if name == "Training" then
        local base = plot and plot:FindFirstChild("Base")
        local training = base and base:FindFirstChild("Training")
        local spot = training and training:FindFirstChild("TrainingSpot")
        if spot and spot:IsA("BasePart") then
            return spot.Position
        end
        if typeof(frame) == "CFrame" and shared and shared.Layout and shared.Layout.Training then
            return (frame * Vector3.new(shared.Layout.Training.X * scale, 0, -shared.Layout.Training.Depth * scale))
        end
        return nil
    end
    if name == "Base" then
        if typeof(frame) == "CFrame" then
            return (frame * Vector3.new(0, 0, -14 * scale))
        end
        return nil
    end
    for i, zoneName in ipairs(zoneNames()) do
        if zoneName == name then
            return zoneSpot(i)
        end
    end
    local index = tonumber(string.match(tostring(name), "%d+"))
    return index and zoneSpot(index) or nil
end
local function goToPlace()
    GoState.Token = GoState.Token + 1
    local token = GoState.Token
    local spot = placeSpot(GoState.Place)
    if not spot then
        extraNotify("Go To", "Place not found")
        return
    end
    task.spawn(function ()
        WalkToTarget(spot, token, function (t)
            return GoState.Token == t
        end)
    end)
end
local function hopNow()
    if HopState.Busy then
        return
    end
    HopState.Busy = true
    task.spawn(
        function ()
            local ok,
            data = pcall(
                function ()
                    return game:GetService("HttpService"):JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100")).data
                end
            )
            local servers = {}
            if ok and type(data) == "table" then
                for _,
                server in ipairs(data) do
                    if server.id ~= game.JobId and (server.playing or 0) > 0 and (server.playing or 0) < (server.maxPlayers or 0) - 1 then
                        servers[#servers + 1] = server
                    end
                end
            end
            table.sort(servers, function (a, b)
                return (a.playing or 0) < (b.playing or 0)
            end)
            if #servers == 0 then
                extraNotify("Server", "No other server found")
                HopState.Busy = false
                return
            end
            for _ = 1,
            math.min(3, #servers) do
                local server = table.remove(servers, HopState.Pick == "Smallest" and 1 or math.random(#servers))
                local failed,
                started = false,
                os.clock()
                local conn = LocalPlayer.OnTeleport:Connect(function (state)
                    if state == Enum.TeleportState.Failed then
                        failed = true
                    end
                end)
                pcall(function ()
                    game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
                end)
                while not failed and os.clock() - started < 25 do
                    task.wait(0.2)
                end
                conn:Disconnect()
            end
            HopState.Busy = false
        end
    )
end
local function extraCashText()
    local wallet = LocalPlayer and LocalPlayer:FindFirstChild("Wallet")
    local cash = wallet and wallet:FindFirstChild("Cash")
    return "$" .. formatNum(cash and cash.Value or 0) .. " | " .. formatNum(LocalPlayer and LocalPlayer:GetAttribute("Force") or 0) .. " Force | " .. formatNum(LocalPlayer and LocalPlayer:GetAttribute("TimePoints") or 0) .. " TP"
end
local function extraPenText()
    local pets = {}
    for _, pet in pairs(attrJson("PenPets")) do
        if type(pet) == "table" and type(pet.Species) == "string" then
            pets[#pets + 1] = {
                name = tostring(pet.Species),
                income = petIncomeOf(pet.Tier, pet.Mutation, pet.Giant, pet.Species)
            }
        end
    end
    table.sort(pets, function (a, b)
        return a.income > b.income
    end)
    if #pets == 0 then
        return "No pets"
    end
    return pets[1].name .. " $" .. formatNum(pets[1].income) .. "/s (" .. #pets .. " in pen)"
end
local function extraNextUpgradeText()
    local cfg = eggConfig()
    local parts = {}
    if cfg and cfg.Axes and type(cfg.Axes.List) == "table" and LocalPlayer then
        local axe = cfg.Axes.List[(tonumber(LocalPlayer:GetAttribute("AxeLevel")) or 0) + 1]
        if axe then
            parts[#parts + 1] = tostring(axe.Name or "Axe") .. " " .. formatNum(axe.Price) .. " TP"
        end
    end
    local bestPrice = nil
    if LocalPlayer then
        for _, sign in ipairs(game:GetService("CollectionService"):GetTagged("GardenSign")) do
            local price = sign:GetAttribute("Price")
            if sign:GetAttribute("OwnerUserId") == LocalPlayer.UserId and sign:GetAttribute("Locked") ~= true and type(price) == "number" and (not bestPrice or price < bestPrice) then
                bestPrice = price
            end
        end
    end
    if bestPrice then
        parts[#parts + 1] = "Garden " .. formatNum(bestPrice) .. " TP"
    end
    return #parts > 0 and table.concat(parts, " | ") or "-"
end
local trackerSend
local function startExtraLoop(core)
    ExtraState.Core = core or ExtraState.Core
    if ExtraState.Started then
        return
    end
    ExtraState.Started = true
    task.spawn(function ()
        while true do
            pcall(updateEsp)
            task.wait(0.5)
        end
    end)
    task.spawn(function ()
        while true do
            if ClaimState.Enabled then
                pcall(runClaims)
            end
            task.wait(3)
        end
    end)
    task.spawn(function ()
        while true do
            pcall(runCodes)
            task.wait(5)
        end
    end)
    task.spawn(function ()
        while true do
            pcall(runEquipBuy)
            task.wait(5)
        end
    end)
    task.spawn(function ()
        while true do
            pcall(trackerSend)
            task.wait(10)
        end
    end)
end
local TrackerState = {
    Share = true,
    Live = false,
    Url = "https://chatting-soru-hub-default-rtdb.asia-southeast1.firebasedatabase.app",
    LastSignature = nil,
    LastSentAt = 0,
    LastStatus = "Idle",
    SendError = nil,
    Items = {},
    Servers = 0,
    UpdatedAt = 0,
    Error = nil,
    Zone = "All",
    Type = "All",
    Mutation = {},
    MinGiant = 0,
    Polling = false,
    PollStarted = false,
    Version = 0,
    FilteredCache = nil,
    FilteredKey = nil,
    AutoHop = false,
    AutoHopStatus = "Off",
    AutoHopTarget = nil,
    AutoHopBlacklist = {},
    AutoHopToken = 0,
    AutoHopHops = 0,
    AutoHopRunning = false,
    AutoHopTeleportFailed = false,
    AutoHopQueueWarned = false,
    AutoHopConflictGuard = false,
    AutoHopConflictWarnedAt = 0,
    AutoHopLib = nil,
    AutoHopMaxZone = 29,
    ServerLimit = "100",
    AutoHopTeleportFailReason = nil,
    AutoHopTeleportFailMessage = nil,
    AutoHopTeleportFailStreak = 0,
    AutoHopTeleportCooldownUntil = 0,
    AutoHopSaveFn = nil
}
local autoHopSetEnabled, autoHopStatusText, autoHopQueueBootstrap
local function trackerRequest(method, url, body)
    local req = (syn and syn.request) or request or http_request or (http and http.request)
    if type(req) ~= "function" then
        return nil, "Executor has no request function"
    end
    local ok, res = pcall(function ()
        return req({
            Url = url,
            Method = method,
            Headers = {["Content-Type"] = "application/json"},
            Body = body
        })
    end)
    if not ok then
        return nil, tostring(res)
    end
    local code = type(res) == "table" and tonumber(res.StatusCode or res.Status) or nil
    if code and code >= 400 then
        return nil, "HTTP " .. tostring(code)
    end
    return res, nil
end
local function trackerNowMs()
    return math.floor(workspace:GetServerTimeNow() * 1000)
end
local function trackerScan()
    local items, seen = {}, {}
    local treesCfg = treesConfig()
    local function add(kind, fruit, mut, giant, zone, pos)
        mut = tostring(mut or "Normal")
        giant = math.floor(tonumber(giant) or 0)
        zone = math.floor(tonumber(zone) or 0)
        if not fruit or fruit == "" or not pos then
            return
        end
        if (mut == "Normal" or mut == "") and giant <= 0 then
            return
        end
        local x, y, z = math.floor(pos.X + 0.5), math.floor(pos.Y + 0.5), math.floor(pos.Z + 0.5)
        local key = table.concat({kind, tostring(fruit), mut, giant, zone, x, z}, "|")
        if seen[key] then
            return
        end
        seen[key] = true
        items[#items + 1] = {
            t = kind,
            f = tostring(fruit),
            m = mut,
            g = giant,
            z = zone,
            x = x,
            y = y,
            zz = z,
            s = mutationScore(mut)
        }
    end
    local lobby = workspace:FindFirstChild("Lobby")
    local zones = lobby and lobby:FindFirstChild("TreeZones")
    if zones then
        for _, zoneInst in ipairs(zones:GetChildren()) do
            local zi = tonumber(string.match(zoneInst.Name, "%d+"))
            local trees = zoneInst:FindFirstChild("Trees")
            if trees and zi then
                for _, tree in ipairs(trees:GetChildren()) do
                    if tree:GetAttribute("State") == "Standing" and (tonumber(tree:GetAttribute("Health")) or 0) > 0 then
                        local fruitName = treesCfg and treesCfg.Zones and treesCfg.Zones[zi] and treesCfg.Zones[zi].Fruit or tree.Name
                        local ok, pos = pcall(function ()
                            return tree:GetPivot().Position
                        end)
                        if ok then
                            add("Tree", fruitName, tree:GetAttribute("Mutation"), tree:GetAttribute("Giant"), zi, pos)
                        end
                    end
                end
            end
        end
    end
    local ground = workspace:FindFirstChild("GroundFruits")
    if ground then
        for _, fruit in ipairs(ground:GetChildren()) do
            local ok, pos = pcall(function ()
                return fruit:GetPivot().Position
            end)
            if ok and pos then
                local zone = 0
                for i = 1, #zoneNames() do
                    if pos.X >= zoneSpot(i).X - 10 then
                        zone = i
                    end
                end
                add("Fruit", fruit:GetAttribute("Fruit"), fruit:GetAttribute("Mutation"), fruit:GetAttribute("Giant"), zone, pos)
            end
        end
    end
    table.sort(
        items,
        function (a, b)
            if a.s ~= b.s then
                return a.s > b.s
            end
            if a.g ~= b.g then
                return a.g > b.g
            end
            if a.z ~= b.z then
                return a.z > b.z
            end
            if a.t ~= b.t then
                return a.t == "Fruit"
            end
            return a.f < b.f
        end
    )
    while #items > 40 do
        table.remove(items)
    end
    local parts = {}
    for _, item in ipairs(items) do
        parts[#parts + 1] = table.concat({item.t, item.f, item.m, item.g, item.z, item.x, item.zz}, "|")
    end
    return items, table.concat(parts, ";")
end
local function trackerPut(items)
    if not game.JobId or game.JobId == "" then
        return false, "JobId is empty"
    end
    local http = game:GetService("HttpService")
    local payload = http:JSONEncode({
        placeId = game.PlaceId,
        updatedAt = trackerNowMs(),
        items = http:JSONEncode(items)
    })
    local _, err = trackerRequest("PUT", TrackerState.Url .. "/sphinxTracker/" .. game.JobId .. ".json", payload)
    return err == nil, err
end
trackerSend = function ()
    if not TrackerState.Share then
        return
    end
    local items, signature = trackerScan()
    local now = os.clock()
    if signature == TrackerState.LastSignature and now - TrackerState.LastSentAt < 30 then
        return
    end
    if #items == 0 and TrackerState.LastSignature == "" then
        TrackerState.LastSentAt = now
        return
    end
    local ok, err = trackerPut(items)
    if ok then
        TrackerState.LastSignature, TrackerState.LastSentAt, TrackerState.LastStatus, TrackerState.SendError = signature, now, "Shared " .. #items .. " items", nil
    else
        TrackerState.LastStatus, TrackerState.SendError = "Share failed", err
    end
end
local function trackerClear()
    if TrackerState.LastSignature and TrackerState.LastSignature ~= "" then
        trackerPut({})
    end
    TrackerState.LastSignature = ""
end
local function trackerFiltered()
    local cacheKey = table.concat({
        TrackerState.Version,
        TrackerState.Type,
        TrackerState.Zone,
        TrackerState.MinGiant,
        table.concat(TrackerState.Mutation or {}, ",")
    }, "|")
    if TrackerState.FilteredCache and TrackerState.FilteredKey == cacheKey then
        return TrackerState.FilteredCache
    end
    local out = {}
    local selected = TrackerState.Mutation or {}
    for _, item in ipairs(TrackerState.Items) do
        local ok = true
        if TrackerState.Type ~= "All" and item.t ~= TrackerState.Type then
            ok = false
        end
        if TrackerState.Zone ~= "All" and item.z ~= tonumber(TrackerState.Zone) then
            ok = false
        end
        if (tonumber(item.g) or 0) < TrackerState.MinGiant then
            ok = false
        end
        if ok and #selected > 0 then
            local match = false
            for _, sel in ipairs(selected) do
                if sel == "Giant" and (tonumber(item.g) or 0) > 0 then
                    match = true
                end
                if sel == "Any mutation" and item.m ~= "Normal" and item.m ~= "" then
                    match = true
                end
                for _, part in ipairs(mutationParts(item.m)) do
                    if sel == part then
                        match = true
                    end
                end
            end
            ok = match
        end
        if ok then
            out[#out + 1] = item
        end
    end
    table.sort(
        out,
        function (a, b)
            if a.s ~= b.s then
                return a.s > b.s
            end
            if a.g ~= b.g then
                return a.g > b.g
            end
            if a.z ~= b.z then
                return a.z > b.z
            end
            if a.t ~= b.t then
                return a.t == "Fruit"
            end
            return a.age < b.age
        end
    )
    TrackerState.FilteredCache, TrackerState.FilteredKey = out, cacheKey
    return out
end
function trackerServerLimit()
    if tostring(TrackerState.ServerLimit) == "All" then
        return nil
    end
    local n = tonumber(TrackerState.ServerLimit) or 100
    if n == 100 or n == 200 or n == 300 or n == 500 or n == 1000 then
        return n
    end
    return 100
end
function trackerItemLimit()
    return trackerServerLimit() or 2000
end
local function trackerPoll()
    if TrackerState.Polling then
        return
    end
    TrackerState.Polling = true
    local nowMs = trackerNowMs()
    local serverLimit = trackerServerLimit()
    local url = TrackerState.Url .. "/sphinxTracker.json?orderBy=%22updatedAt%22&startAt=" .. tostring(nowMs - 60000)
    if serverLimit then
        url = url .. "&limitToLast=" .. tostring(serverLimit)
    end
    local res, err = trackerRequest("GET", url, nil)
    if err then
        local fallback = TrackerState.Url .. "/sphinxTracker.json?orderBy=%22updatedAt%22"
        if serverLimit then
            fallback = fallback .. "&limitToLast=" .. tostring(serverLimit)
        end
        res, err = trackerRequest("GET", fallback, nil)
    end
    if err then
        TrackerState.Error, TrackerState.Polling = err, false
        return
    end
    local body = type(res) == "table" and (res.Body or res.body) or nil
    local ok, data = pcall(function ()
        return game:GetService("HttpService"):JSONDecode(body)
    end)
    if not ok or type(data) ~= "table" then
        TrackerState.Version = TrackerState.Version + 1
        TrackerState.Items, TrackerState.Servers, TrackerState.UpdatedAt, TrackerState.Error, TrackerState.Polling = {}, 0, os.clock(), nil, false
        return
    end
    local entries = {}
    for jobId, entry in pairs(data) do
        if type(entry) == "table" and tonumber(entry.placeId) == game.PlaceId and tonumber(entry.updatedAt) and nowMs - tonumber(entry.updatedAt) <= 60000 and tonumber(entry.updatedAt) <= nowMs + 60000 then
            entries[#entries + 1] = {jobId = jobId, entry = entry, updatedAt = tonumber(entry.updatedAt)}
        end
    end
    table.sort(entries, function (a, b)
        return a.updatedAt > b.updatedAt
    end)
    local items, servers = {}, 0
    local maxEntries = serverLimit or #entries
    for entryIndex = 1, math.min(#entries, maxEntries) do
        local jobId, entry = entries[entryIndex].jobId, entries[entryIndex].entry
        do
            local decoded = entry.items
            if type(decoded) == "string" then
                local ok2, res2 = pcall(function ()
                    return game:GetService("HttpService"):JSONDecode(decoded)
                end)
                decoded = ok2 and res2 or {}
            end
            if type(decoded) == "table" and #decoded > 0 then
                servers = servers + 1
                for itemIndex = 1, math.min(#decoded, 40) do
                    local item = decoded[itemIndex]
                    if type(item) == "table" and type(item.f) == "string" and (item.t == "Fruit" or item.t == "Tree") then
                        items[#items + 1] = {
                            jobId = tostring(jobId),
                            t = item.t,
                            f = item.f,
                            m = tostring(item.m or "Normal"),
                            g = tonumber(item.g) or 0,
                            z = tonumber(item.z) or 0,
                            s = tonumber(item.s) or mutationScore(item.m),
                            x = tonumber(item.x),
                            y = tonumber(item.y),
                            zz = tonumber(item.zz),
                            age = math.max(0, math.floor((nowMs - tonumber(entry.updatedAt)) / 1000))
                        }
                    end
                end
            end
        end
    end
    table.sort(
        items,
        function (a, b)
            if a.s ~= b.s then
                return a.s > b.s
            end
            if a.g ~= b.g then
                return a.g > b.g
            end
            if a.z ~= b.z then
                return a.z > b.z
            end
            if a.t ~= b.t then
                return a.t == "Fruit"
            end
            return a.age < b.age
        end
    )
    while #items > trackerItemLimit() do
        table.remove(items)
    end
    TrackerState.Version = TrackerState.Version + 1
    TrackerState.Items, TrackerState.Servers, TrackerState.UpdatedAt, TrackerState.Error, TrackerState.Polling = items, servers, os.clock(), nil, false
end
local function trackerStatusText()
    if TrackerState.Error then
        return "Error: " .. tostring(TrackerState.Error)
    end
    if TrackerState.SendError then
        return "Error: " .. tostring(TrackerState.SendError)
    end
    if TrackerState.UpdatedAt == 0 then
        return TrackerState.Live and "Loading" or "Live off"
    end
    return #trackerFiltered() .. " items | " .. TrackerState.Servers .. " servers | limit " .. tostring(TrackerState.ServerLimit) .. " | " .. math.floor(os.clock() - TrackerState.UpdatedAt) .. "s ago"
end
local function trackerHeaderText()
    if TrackerState.Error then
        return "Error: " .. tostring(TrackerState.Error)
    end
    if TrackerState.SendError then
        return "Error: " .. tostring(TrackerState.SendError)
    end
    if TrackerState.UpdatedAt == 0 then
        return TrackerState.Live and "Loading" or "Live off"
    end
    local kind = TrackerState.Type == "Tree" and "trees" or TrackerState.Type == "Fruit" and "fruits" or "items"
    return #trackerFiltered() .. " of " .. #TrackerState.Items .. " " .. kind .. " in " .. TrackerState.Servers .. " servers, limit " .. tostring(TrackerState.ServerLimit) .. ", best first - updated " .. math.floor(os.clock() - TrackerState.UpdatedAt) .. "s ago"
end
local TrackerFruitIcon = {
    strawberry = "strawberry",
    pear = "pear",
    mango = "mango",
    banana = "banana",
    blackberry = "blackberry",
    blueberry = "blueberry",
    raspberry = "raspberry",
    apple = "apple",
    ["golden apple"] = "apple",
    orange = "citrus",
    lemon = "citrus",
    lime = "citrus",
    grape = "grape",
    cherry = "cherry",
    peach = "peach",
    pineapple = "pineapple",
    watermelon = "watermelon",
    melon = "melon",
    kiwi = "kiwi",
    coconut = "coconut",
    plum = "plum",
    ["dragon fruit"] = "cherry"
}

TrackerFruitEmoji = {
    strawberry = "🍓", pear = "🍐", mango = "🥭", banana = "🍌",
    blackberry = "🫐", blueberry = "🫐", raspberry = "🍓", apple = "🍎",
    ["golden apple"] = "🍏", orange = "🍊", lemon = "🍋", lime = "🍋‍🟩",
    grape = "🍇", cherry = "🍒", peach = "🍑", pineapple = "🍍",
    watermelon = "🍉", melon = "🍈", kiwi = "🥝", coconut = "🥥",
    plum = "🫐", ["dragon fruit"] = "🐉", avocado = "🥑", papaya = "🍈",
    guava = "🍐", ["passion fruit"] = "🟣", pomegranate = "🍎", fig = "🟣",
    apricot = "🍑", nectarine = "🍑", tangerine = "🍊", grapefruit = "🍊",
    starfruit = "⭐", lychee = "⚪", rambutan = "🔴", mangosteen = "🟣",
    durian = "🍈", jackfruit = "🍈", persimmon = "🍊", cranberry = "🔴",
    currant = "🍇", olive = "🫒", date = "🟤", cacao = "🍫",
}
local TrackerFruitImageCache = {}
local TrackerFruitImageRetryAt = 0
function trackerFruitNorm(text)
    return string.gsub(string.lower(tostring(text or "")), "[^%a%d]", "")
end
function trackerAssetFrom(value)
    if type(value) == "number" and value >= 100000 then
        return "rbxassetid://" .. tostring(math.floor(value))
    end
    if type(value) == "string" then
        local id = string.match(value, "rbxassetid://(%d+)") or string.match(value, "^%s*(%d+)%s*$")
        if id and tonumber(id) and tonumber(id) >= 100000 then
            return "rbxassetid://" .. id
        end
    end
    return nil
end
local function trackerFruitImage(name)
    local key = string.lower(tostring(name or ""))
    if TrackerFruitImageCache[key] then
        return TrackerFruitImageCache[key]
    end
    if os.clock() < TrackerFruitImageRetryAt then
        return nil
    end
    TrackerFruitImageRetryAt = os.clock() + 15
    local known, knownSeen = {}, {}
    local function addKnown(fruitName)
        if type(fruitName) ~= "string" or fruitName == "" then
            return
        end
        local lower = string.lower(fruitName)
        local norm = trackerFruitNorm(lower)
        if norm ~= "" and not knownSeen[norm] then
            knownSeen[norm] = true
            known[#known + 1] = {name = lower, norm = norm}
        end
    end
    for fruitName in pairs(TrackerFruitIcon) do
        addKnown(fruitName)
    end
    for fruitName in pairs(TrackerFruitEmoji) do
        addKnown(fruitName)
    end
    local cfg = eggConfig()
    if cfg and type(cfg.Fruits) == "table" then
        for fruitKey, fruit in pairs(cfg.Fruits) do
            addKnown(type(fruitKey) == "string" and fruitKey or nil)
            if type(fruit) == "table" then
                addKnown(fruit.Name)
            end
        end
    end
    table.sort(known, function (a, b)
        return #a.norm > #b.norm
    end)
    local function matchFruit(text)
        local norm = trackerFruitNorm(text)
        if norm == "" then
            return nil
        end
        for _, fruit in ipairs(known) do
            if norm == fruit.norm or string.find(norm, fruit.norm, 1, true) then
                return fruit.name
            end
        end
        return nil
    end
    local function addAsset(fruitName, asset)
        if fruitName and asset and not TrackerFruitImageCache[fruitName] then
            TrackerFruitImageCache[fruitName] = asset
        end
    end
    -- 1) Game config tables, walked recursively: any rbxassetid stored
    -- under a fruit entry counts, not only fields named icon/image.
    local function walkTable(tbl, depth, contextFruit, seen)
        if type(tbl) ~= "table" or depth > 5 or seen[tbl] then
            return
        end
        seen[tbl] = true
        for field, value in pairs(tbl) do
            local fruit = matchFruit(field) or contextFruit
            if type(value) == "table" then
                if type(value.Name) == "string" then
                    fruit = matchFruit(value.Name) or fruit
                end
                walkTable(value, depth + 1, fruit, seen)
            elseif type(value) == "string" then
                local asset = trackerAssetFrom(value)
                if asset and fruit then
                    addAsset(fruit, asset)
                end
            elseif type(value) == "number" and value >= 100000 and fruit then
                local fieldName = string.lower(tostring(field))
                if string.find(fieldName, "icon", 1, true)
                    or string.find(fieldName, "image", 1, true)
                    or string.find(fieldName, "texture", 1, true)
                    or string.find(fieldName, "asset", 1, true)
                    or string.find(fieldName, "picture", 1, true)
                    or string.find(fieldName, "sprite", 1, true)
                    or string.find(fieldName, "thumb", 1, true) then
                    addAsset(fruit, trackerAssetFrom(value))
                end
            end
        end
    end
    pcall(function ()
        walkTable(eggConfig(), 0, nil, {})
    end)
    pcall(function ()
        walkTable(treesConfig(), 0, nil, {})
    end)
    pcall(function ()
        walkTable(sharedConfig(), 0, nil, {})
    end)
    if TrackerFruitImageCache[key] then
        return TrackerFruitImageCache[key]
    end
    -- 2) Instances: inventory GUI icons, decals/textures on fruit models,
    -- and tool textures. Matched by object/ancestor name or Fruit attribute.
    local roots = {}
    local function addRoot(inst)
        if typeof(inst) == "Instance" then
            roots[#roots + 1] = inst
        end
    end
    pcall(function ()
        addRoot(game:GetService("ReplicatedStorage"):FindFirstChild("EggGame"))
    end)
    pcall(function ()
        addRoot(game:GetService("StarterGui"))
    end)
    pcall(function ()
        addRoot(LocalPlayer:FindFirstChild("PlayerGui"))
        addRoot(LocalPlayer:FindFirstChild("Backpack"))
        addRoot(LocalPlayer.Character)
    end)
    pcall(function ()
        addRoot(workspace:FindFirstChild("GroundFruits"))
    end)
    local budget = 12000
    for _, root in ipairs(roots) do
        if budget <= 0 then
            break
        end
        local okDesc, descendants = pcall(function ()
            return root:GetDescendants()
        end)
        if okDesc and type(descendants) == "table" then
            for _, obj in ipairs(descendants) do
                budget = budget - 1
                if budget <= 0 then
                    break
                end
                pcall(function ()
                    local asset = nil
                    if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
                        asset = trackerAssetFrom(obj.Image)
                    elseif obj:IsA("Decal") or obj:IsA("Texture") then
                        asset = trackerAssetFrom(obj.Texture)
                    elseif obj:IsA("Tool") then
                        asset = trackerAssetFrom(obj.TextureId)
                    end
                    if not asset then
                        return
                    end
                    local texts = {}
                    local node, depth = obj, 0
                    while node and depth < 4 do
                        texts[#texts + 1] = node.Name
                        local okAttr, attr = pcall(function ()
                            return node:GetAttribute("Fruit")
                        end)
                        if okAttr and attr then
                            texts[#texts + 1] = tostring(attr)
                        end
                        node, depth = node.Parent, depth + 1
                    end
                    if (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) and obj.Parent then
                        local siblings = obj.Parent:GetChildren()
                        if #siblings <= 14 then
                            for _, sibling in ipairs(siblings) do
                                if sibling:IsA("TextLabel") or sibling:IsA("TextButton") then
                                    texts[#texts + 1] = sibling.Text
                                end
                            end
                        end
                    end
                    for _, text in ipairs(texts) do
                        local fruit = matchFruit(text)
                        if fruit then
                            addAsset(fruit, asset)
                            break
                        end
                    end
                end)
            end
        end
    end
    return TrackerFruitImageCache[key]
end


local function trackerRowData(slot, filtered)
    local item = (filtered or trackerFiltered())[slot]
    if not item then
        return nil
    end
    local tags = {}
    if item.m ~= "Normal" and item.m ~= "" then
        tags[#tags + 1] = item.m
    end
    if item.g > 0 then
        tags[#tags + 1] = "Giant " .. item.g .. "%"
    end
    tags[#tags + 1] = item.z > 0 and "Zone " .. item.z or "Zone ?"
    tags[#tags + 1] = item.t
    tags[#tags + 1] = item.age < 60 and item.age .. "s ago" or math.floor(item.age / 60) .. "m ago"
    local emoji = TrackerFruitEmoji[string.lower(item.f)]
    local title = emoji and (emoji .. " " .. item.f) or item.f
    return title, table.concat(tags, "  -  "), trackerFruitImage(item.f) or TrackerFruitIcon[string.lower(item.f)] or "cherry"
end
local function trackerSetRow(el, title, desc, iconName)
    if not el then
        return
    end
    pcall(
        function ()
            local icon = Icon(iconName)
            local descID = string.gsub(string.gsub(string.gsub(desc, "s ago", "dtk lalu"), "m ago", "mnt lalu"), "Tree", "Pohon")
            descID = string.gsub(descID, "Fruit", "Buah")
            local done = false
            if type(el.SetTitle) == "function" then
                el:SetTitle(title, title)
                done = true
            end
            if type(el.SetDesc) == "function" then
                el:SetDesc(desc, descID)
                done = true
            end
            if type(el.SetIcon) == "function" then
                el:SetIcon(icon)
                done = true
            end
            if not done and type(el.Set) == "function" then
                el:Set(title, desc, icon)
            end
            el.Title,
            el.Desc,
            el.Icon = title,
            desc,
            icon
        end
    )
end
local function trackerJoin(slot)
    local item = trackerFiltered()[slot]
    if not item then
        extraNotify("Tracker", "Empty slot")
        return
    end
    if item.jobId == game.JobId then
        extraNotify("Tracker", "Already in this server")
        return
    end
    if TrackerState.AutoHop then
        local maxZone = math.clamp(tonumber(TrackerState.AutoHopMaxZone) or 29, 1, 29)
        local itemZone = tonumber(item.z) or 0
        if maxZone < 29 and (itemZone <= 0 or itemZone > maxZone) then
            extraNotify("Auto Hop", "Target above Max Zone " .. maxZone)
            return
        end
        local cooldownLeft = math.ceil((TrackerState.AutoHopTeleportCooldownUntil or 0) - os.clock())
        if cooldownLeft > 0 then
            extraNotify("Auto Hop", "Cooldown teleport " .. cooldownLeft .. " seconds, wait a moment")
            return
        end
    end
    extraNotify("Tracker", "Join " .. item.f .. " " .. item.t)
    if TrackerState.AutoHop then
        TrackerState.AutoHopTarget = item
        if autoHopQueueBootstrap then
            pcall(autoHopQueueBootstrap)
        end
    end
    pcall(function ()
        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, item.jobId, LocalPlayer)
    end)
end
local function trackerSetVisible(el, visible)
    if not el then
        return
    end
    visible = visible == true
    if el._lhVisible == visible then
        return
    end
    el._lhVisible = visible
    pcall(
        function ()
            if type(el.SetVisible) == "function" then
                el:SetVisible(visible)
                return
            end
            local fn = el[visible and "Show" or "Hide"]
            if type(fn) == "function" then
                fn(el)
                return
            end
            for _,
            k in ipairs({"Frame", "Root", "Holder", "Gui", "Instance", "Object"}) do
                local obj = el[k]
                if typeof(obj) == "Instance" then
                    obj.Visible = visible
                    return
                end
            end
            if typeof(el) == "Instance" then
                el.Visible = visible
            end
        end
    )
end
local function buildTrackerTab(tab, mutationNames)
    tab:CreateSection("Tracker")
    tab:CreateToggle(
        {
            Name = "Live",
            Desc = "Live tracker updates",
            Default = true,
            Flag = "CT2TrackerLive2",
            Callback = function (v)
                TrackerState.Live = v == true
                if TrackerState.Live then
                    task.spawn(trackerPoll)
                end
            end
        }
    )
    tab:CreateDropdown(
        {
            Name = "Server Limit",
            Desc = "How many tracker servers to scan. Higher finds more targets but is heavier",
            Options = {"100", "200", "300", "500", "1000", "All"},
            Default = tostring(TrackerState.ServerLimit or "100"),
            Flag = "CT2TrackerServerLimit",
            Callback = function (v)
                local value = tostring(v or "100")
                if value ~= "100" and value ~= "200" and value ~= "300" and value ~= "500" and value ~= "1000" and value ~= "All" then
                    value = "100"
                end
                if TrackerState.ServerLimit ~= value then
                    TrackerState.ServerLimit = value
                    TrackerState.Version = TrackerState.Version + 1
                    if TrackerState.AutoHopSaveFn then
                        pcall(TrackerState.AutoHopSaveFn)
                    end
                    task.spawn(trackerPoll)
                end
            end
        }
    )
    tab:CreateToggle(
        {
            Name = "Auto Hop To Best",
            Desc = "Hop to the best target, take it automatically, then move to the next target. AutoChop, Auto Steal and Event turn off automatically",
            Default = TrackerState.AutoHop,
            Callback = function (v)
                if autoHopSetEnabled then
                    autoHopSetEnabled(v == true)
                else
                    TrackerState.AutoHop = v == true
                end
            end
        }
    )
    tab:CreateLabel({Name = "Auto Hop", Update = function ()
        return autoHopStatusText and autoHopStatusText() or TrackerState.AutoHopStatus
    end, UpdateRate = 1})
    local maxZoneOptions = {}
    for zone = 1, 29 do
        maxZoneOptions[#maxZoneOptions + 1] = "Zone " .. zone
    end
    tab:CreateDropdown(
        {
            Name = "Max Zone",
            Desc = "Auto Hop only takes targets up to this zone",
            Options = maxZoneOptions,
            Default = "Zone " .. tostring(TrackerState.AutoHopMaxZone or 29),
            Flag = "CT2AutoHopMaxZone",
            Callback = function (v)
                local zone = math.clamp(tonumber(string.match(tostring(v), "%d+")) or 29, 1, 29)
                TrackerState.AutoHopMaxZone = zone
                if TrackerState.AutoHopTarget and zone < 29 then
                    local targetZone = tonumber(TrackerState.AutoHopTarget.z) or 0
                    if targetZone <= 0 or targetZone > zone then
                        TrackerState.AutoHopTarget = nil
                    end
                end
                if TrackerState.AutoHopSaveFn then
                    pcall(TrackerState.AutoHopSaveFn)
                end
            end
        }
    )
    tab:CreateButton({
        Name = "Refresh Now",
        Desc = "Pull tracker data once",
        Icon = "refresh-cw",
        Callback = function ()
            task.spawn(trackerPoll)
        end
    })
    tab:CreateSection("Filter")
    tab:CreateDropdown(
        {
            Name = "Type",
            Options = {"All", "Fruit", "Tree"},
            Default = "All",
            Flag = "CT2TrackerType",
            Callback = function (v)
                TrackerState.Type = tostring(v or "All")
            end
        }
    )
    local zoneOptions = {"All"}
    for _, name in ipairs(zoneNames()) do
        zoneOptions[#zoneOptions + 1] = name
    end
    tab:CreateDropdown(
        {
            Name = "Zone",
            Options = zoneOptions,
            Default = "All",
            Flag = "CT2TrackerZone",
            Callback = function (v)
                TrackerState.Zone = tostring(v or "All") == "All" and "All" or tostring(tonumber(string.match(tostring(v), "%d+")) or "All")
            end
        }
    )
    local mutationOptions = {"Any mutation", "Giant"}
    for _, name in ipairs(mutationNames or {}) do
        mutationOptions[#mutationOptions + 1] = tostring(name)
    end
    tab:CreateDropdown(
        {
            Name = "Mutation",
            Desc = "Empty = all",
            Options = mutationOptions,
            Default = {},
            Multi = true,
            Flag = "CT2TrackerMutation",
            Callback = function (v)
                TrackerState.Mutation = type(v) == "table" and v or {}
            end
        }
    )
    tab:CreateInput(
        {
            Name = "Min Giant",
            Desc = "Minimum Giant %",
            Default = "0",
            Numeric = true,
            Flag = "CT2TrackerMinGiant",
            Callback = function (v)
                TrackerState.MinGiant = math.clamp(tonumber(v) or 0, 0, 100000)
            end
        }
    )
    tab:CreateSection("List")
    local header = tab:CreateLabel({Name = "Best first", Update = trackerHeaderText, UpdateRate = 1})
    trackerSetVisible(header, false)
    local slots = {}
    for slot = 1, 20 do
        local current = slot
        local row = tab:CreateTrackerRow({
            Name = "Tracker",
            Desc = "",
            IconName = "cherry",
            Callback = function ()
                trackerJoin(current)
            end
        })
        slots[current] = {row = row, sig = nil}
        trackerSetVisible(row, false)
    end
    task.spawn(
        function ()
            while true do
                local filtered = trackerFiltered()
                local count = #filtered
                trackerSetVisible(header, count > 0 or TrackerState.Error ~= nil or TrackerState.SendError ~= nil or TrackerState.UpdatedAt == 0)
                for i = 1,
                20 do
                    local title,
                    desc,
                    iconName = trackerRowData(i, filtered)
                    local sig = title and title .. "|" .. desc .. "|" .. iconName or nil
                    if sig ~= slots[i].sig then
                        slots[i].sig = sig
                        if title then
                            trackerSetRow(slots[i].row, title, desc, iconName)
                        end
                    end
                    trackerSetVisible(slots[i].row, i <= count)
                end
                task.wait(1)
            end
        end
    )
    if not TrackerState.PollStarted then
        TrackerState.PollStarted = true
        task.spawn(function ()
            while true do
                if TrackerState.Live then
                    pcall(trackerPoll)
                    task.wait(6)
                else
                    task.wait(1)
                end
            end
        end)
    end
end
local function SphinxFruitDesc(fruit)
    if not fruit then
        return nil
    end
    local name = fruit:GetAttribute("Fruit")
    local mut = fruit:GetAttribute("Mutation")
    local giant = tonumber(fruit:GetAttribute("Giant"))
    local text = "Grabbing " .. tostring(name or "fallen fruit")
    if mut and mut ~= "Normal" and mut ~= "" then
        text = text .. " (" .. tostring(mut) .. ")"
    end
    if giant and giant > 0 then
        text = text .. " Giant " .. tostring(giant) .. "%"
    end
    return text
end
local function SphinxTreeDesc(tree, zone, gameCfg)
    if not tree then
        return nil
    end
    local fruit = gameCfg and gameCfg.Zones and gameCfg.Zones[zone] and gameCfg.Zones[zone].Fruit
    local mut = tree:GetAttribute("Mutation")
    local giant = tonumber(tree:GetAttribute("Giant"))
    local text = "Chopping zone " .. tostring(zone or "?")
    if fruit then
        text = text .. " (" .. tostring(fruit) .. ")"
    end
    if mut and mut ~= "Normal" and mut ~= "" then
        text = text .. " " .. tostring(mut)
    end
    if giant and giant > 0 then
        text = text .. " Giant " .. tostring(giant) .. "%"
    end
    return text
end
local EventState = {LastScan = 0, Target = nil, Zone = nil, Blacklist = {}}
local SnowballState = {LastScan = 0, Target = nil, Zone = nil, Blacklist = {}, Priority = "Glow"}
local function isChocolateTree(tree)
    local mut = string.lower(tostring(tree:GetAttribute("Mutation") or ""))
    if string.find(mut, "chocolate", 1, true) then
        return true
    end
    return string.find(string.lower(tree.Name), "chocolate", 1, true) ~= nil
end
local function isGlowSnowy(tree)
    return string.find(string.lower(tostring(tree:GetAttribute("Snowy") or "")), "glow", 1, true) ~= nil
end
local function isSnowSnowy(tree)
    return string.find(string.lower(tostring(tree:GetAttribute("Snowy") or "")), "snow", 1, true) ~= nil
end
local function hasSnowyAttr(tree)
    local snowy = tree:GetAttribute("Snowy")
    if snowy == nil or snowy == false or snowy == "" then
        return false
    end
    local amount = tonumber(snowy)
    if amount then
        return amount > 0
    end
    return true
end
local function snowyTier(tree)
    local mode = SnowballState.Priority or "Glow"
    local glow, snow = isGlowSnowy(tree), isSnowSnowy(tree)
    if mode == "Glow > Snow" then
        if glow then
            return 1
        end
        return snow and 2 or nil
    elseif mode == "Snow" then
        return snow and 1 or nil
    elseif mode == "Snow > Glow" then
        if snow then
            return 1
        end
        return glow and 2 or nil
    elseif mode == "All Snowy" then
        return hasSnowyAttr(tree) and 1 or nil
    end
    return glow and 1 or nil
end
local function isSnowyTarget(tree)
    return snowyTier(tree) ~= nil
end
local function chocBestZone(ctx)
    local zones = ctx.game and ctx.game.Zones
    local total = type(zones) == "table" and #zones or 1
    local best = total
    if ctx.maxZone then
        local ok, v = pcall(ctx.maxZone)
        if ok and tonumber(v) then
            best = math.floor(tonumber(v))
        end
    end
    if best < 1 then
        best = 1
    end
    if best > total then
        best = total
    end
    return best
end
local function equipPickaxe(ctx)
    local tool = nil
    if ctx.findWeapon then
        local ok, v = pcall(ctx.findWeapon)
        if ok then
            tool = v
        end
    end
    if not tool then
        for _, holder in ipairs({
            LocalPlayer and LocalPlayer.Character,
            LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
        }) do
            if holder then
                for _, obj in ipairs(holder:GetChildren()) do
                    local n = string.lower(obj.Name)
                    if obj:IsA("Tool") and (string.find(n, "pickaxe", 1, true) or string.find(n, "axe", 1, true)) then
                        tool = obj
                        break
                    end
                end
            end
            if tool then
                break
            end
        end
    end
    if tool and ctx.equipWeapon then
        pcall(ctx.equipWeapon, tool)
    end
    return tool
end
local function scanChocolate(ctx, exclude)
    local eventState = ctx.eventState or EventState
    local zones = ctx.game and ctx.game.Zones
    if type(zones) ~= "table" then
        return nil, nil
    end
    local lobby = workspace:FindFirstChild("Lobby")
    local treeZones = lobby and lobby:FindFirstChild("TreeZones")
    if not treeZones then
        return nil, nil
    end
    local _, _, root = ctx.parts()
    local prioBest, prioZone, prioDist = nil, nil, nil
    local normalBest, normalZone = nil, nil
    for zi = 1, chocBestZone(ctx) do
        local zoneInst = treeZones:FindFirstChild("Zone" .. zi)
        local trees = zoneInst and zoneInst:FindFirstChild("Trees")
        if trees then
            local best, bestDist = nil, nil
            for _, tree in ipairs(trees:GetChildren()) do
                local treeId = tostring(tree:GetAttribute("TreeId") or tree.Name)
                if tree ~= exclude and tree:GetAttribute("State") == "Standing" and (tonumber(tree:GetAttribute("Health")) or 0) > 0 and (ctx.allTrees and isSnowyTarget(tree) or not ctx.allTrees and isChocolateTree(tree)) and not (eventState.Blacklist[treeId] and os.clock() < eventState.Blacklist[treeId]) then
                    local ok, pos = pcall(function ()
                        return tree:GetPivot().Position
                    end)
                    if ok and pos and not (pos.X > ctx.cfg.corridorX and ctx.curtain and not ctx.curtain(pos.X)) then
                        local d = root and distXZ(pos, root.Position) or 0
                        if ctx.allTrees and snowyTier(tree) == 1 then
                            if not prioBest or d < prioDist then
                                prioBest, prioZone, prioDist = tree, zi, d
                            end
                        elseif not best or d < bestDist then
                            best, bestDist = tree, d
                        end
                    end
                end
            end
            if best and not normalBest then
                normalBest, normalZone = best, zi
            end
            if not ctx.allTrees and best then
                return best, zi
            end
        end
    end
    if prioBest then
        return prioBest, prioZone
    end
    return normalBest, normalZone
end
local SphinxHangingFruit
local function SphinxChocTick(token, ctx)
    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
        return false
    end
    local eventState = ctx.eventState or EventState
    local eventLabel = ctx.allTrees and "Snowy" or "Chocolate"
    local tree, zone = eventState.Target, eventState.Zone
    if tree and (not tree.Parent or tree:GetAttribute("State") ~= "Standing" or (tonumber(tree:GetAttribute("Health")) or 0) <= 0 or not (ctx.allTrees and isSnowyTarget(tree) or not ctx.allTrees and isChocolateTree(tree)) or (eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)] and os.clock() < eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)]) or (tonumber(zone) or 1) > chocBestZone(ctx)) then
        tree, zone = nil, nil
        eventState.Target, eventState.Zone = nil, nil
    end
    if not tree then
        if os.clock() - eventState.LastScan < 1 then
            return false
        end
        eventState.LastScan = os.clock() tree, zone = scanChocolate(ctx, nil)
        eventState.Target, eventState.Zone = tree, zone
        if not tree then
            ctx.state.status = "Scanning " .. eventLabel .. " (zone 1-" .. tostring(chocBestZone(ctx)) .. ")"
            ctx.state.nextText = nil
            return false
        end
    end
    local ok, pos = pcall(function ()
        return tree:GetPivot().Position
    end)
    if not ok or not pos then
        eventState.Target = nil
        return false
    end
    if ctx.allTrees and isGlowSnowy(tree) then
        eventLabel = "Snowy Glow"
    end
    local _, _, root = ctx.parts()
    if not root then
        return false
    end
    if distXZ(pos, root.Position) > ctx.cfg.chopReach then
        local side = root.Position.X < pos.X and -1 or 1
        local radius = (tonumber(tree:GetAttribute("TrunkRadius")) or 2.4) + 4
        local stand = Vector3.new(pos.X + side * radius, 3, pos.Z)
        if ctx.allTrees then
            ctx.state.status = "Walk to zone " .. tostring(zone) .. " (" .. eventLabel .. ")"
            equipPickaxe(ctx)
            if not WalkToTarget(stand, token, ctx.tokenValid) then
                eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)] = os.clock() + 15
                eventState.Target, eventState.Zone, ctx.state.currentTree = nil, nil, nil
                return false
            end
        else
            ctx.state.status = (TravelState.Method == "Walk" and "Walk zone " or "Spawn zone ") .. tostring(zone) .. " (" .. eventLabel .. ")"
            if not ChopTravelTo(stand) then
                if not ctx.move(token, stand, 4) then
                    eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)] = os.clock() + 15
                    eventState.Target, eventState.Zone, ctx.state.currentTree = nil, nil, nil
                    return false
                end
            end
        end
        if not ctx.tokenValid(token) then
            return false
        end
        local _, _, root2 = ctx.parts()
        if not root2 or distXZ(pos, root2.Position) > ctx.cfg.chopReach + 6 then
            eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)] = os.clock() + 15
            eventState.Target, eventState.Zone, ctx.state.currentTree = nil, nil, nil
            return false
        end
    end
    ctx.state.status = SphinxTreeDesc(tree, zone, ctx.game) or ("Chopping " .. eventLabel .. " zone " .. tostring(zone))
    ctx.state.currentTree = tree
    local nextTree, nextZone = scanChocolate(ctx, tree)
    ctx.state.nextText = nextTree and SphinxTreeDesc(nextTree, nextZone, ctx.game) or ("Scanning " .. eventLabel)
    local remote = ctx.remotes and ctx.remotes.TreeChop
    if not remote then
        return false
    end
    local weapon = equipPickaxe(ctx)
    if not weapon then
        ctx.state.status = "Pickaxe not found"
        return false
    end
    local lastHealth, lastDamage, chopStarted = tonumber(tree:GetAttribute("Health")) or 0, os.clock(), os.clock()
    local cooldown = (tonumber(ctx.game and ctx.game.HitCooldown) or 0.35) + 0.05
    while ctx.tokenValid(token) and tree.Parent and tree:GetAttribute("State") == "Standing" and (not ctx.allTrees or isSnowyTarget(tree)) do
        local health = tonumber(tree:GetAttribute("Health")) or 0
        if health <= 0 then
            break
        end
        if health < lastHealth then
            lastHealth, lastDamage = health, os.clock()
        elseif health > lastHealth then
            lastHealth = health
        end
        if os.clock() - lastDamage > ctx.cfg.chopNoDamage or os.clock() - chopStarted > (tonumber(ctx.cfg.chopMax) or 90) then
            eventState.Blacklist[tostring(tree:GetAttribute("TreeId") or tree.Name)] = os.clock() + 60
            break
        end
        if not weapon or weapon.Parent ~= (LocalPlayer and LocalPlayer.Character) then
            weapon = equipPickaxe(ctx)
        end
        pcall(function ()
            remote:FireServer(tree)
        end)
        if ctx.allTrees then
            local waitUntil = os.clock() + swingDelay(cooldown)
            while os.clock() < waitUntil do
                if not tree.Parent or tree:GetAttribute("State") ~= "Standing" or (tonumber(tree:GetAttribute("Health")) or 0) <= 0 or not isSnowyTarget(tree) then
                    break
                end
                task.wait(math.min(0.03, waitUntil - os.clock()))
            end
        else
            task.wait(swingDelay(cooldown))
        end
    end
    if ctx.allTrees then
        if nextTree and nextTree.Parent and nextTree:GetAttribute("State") == "Standing" and (tonumber(nextTree:GetAttribute("Health")) or 0) > 0 and isSnowyTarget(nextTree) then
            eventState.Target, eventState.Zone = nextTree, nextZone
        else
            eventState.Target, eventState.Zone = nil, nil
        end
        ctx.state.currentTree = nil
        return true
    end
    if not (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit")) and SphinxHangingFruit then
        pcall(SphinxHangingFruit, tree, token, ctx.state, ctx.cfg, ctx.tokenValid, ctx.attr)
    end
    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") and ctx.carry then
        pcall(ctx.carry, token)
    end
    eventState.Target, eventState.Zone, ctx.state.currentTree = nil, nil, nil
    return true
end
local function SphinxSafeAttr(obj, name)
    if not obj then
        return nil
    end
    local ok, value = pcall(function ()
        return obj:GetAttribute(name)
    end)
    if ok then
        return value
    end
    return nil
end
local function SphinxToolCount()
    local count = 0
    for _, holder in ipairs({
        LocalPlayer and LocalPlayer.Character,
        LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
    }) do
        if holder then
            for _, obj in ipairs(holder:GetChildren()) do
                if obj:IsA("Tool") then
                    count = count + 1
                end
            end
        end
    end
    return count
end
local function SphinxObjectPos(obj)
    if not obj then
        return nil
    end
    local okPart, isPart = pcall(function ()
        return obj:IsA("BasePart")
    end)
    if okPart and isPart then
        return obj.Position
    end
    local ok, pos = pcall(function ()
        return obj:GetPivot().Position
    end)
    if ok and pos then
        return pos
    end
    local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt and prompt.Parent and prompt.Parent:IsA("BasePart") then
        return prompt.Parent.Position
    end
    for _, descendant in ipairs(obj:GetDescendants()) do
        if descendant:IsA("BasePart") then
            return descendant.Position
        end
    end
    return nil
end
local function SphinxFindPrompt(obj)
    if not obj then
        return nil
    end
    local ok, isPrompt = pcall(function ()
        return obj:IsA("ProximityPrompt")
    end)
    if ok and isPrompt then
        return obj
    end
    for _, name in ipairs({
        "Interact",
        "Steal",
        "StealPrompt",
        "GiftPrompt",
        "Claim",
        "Collect",
        "BuyPrompt",
        "Prompt"
    }) do
        local prompt = obj:FindFirstChild(name, true)
        if prompt and prompt:IsA("ProximityPrompt") then
            return prompt
        end
    end
    return obj:FindFirstChildWhichIsA("ProximityPrompt", true)
end
local function SphinxInteractObject(obj, successFn)
    local function success()
        if not successFn then
            return false
        end
        local ok, value = pcall(successFn)
        return ok and value == true
    end
    if success() then
        return true
    end
    if not obj then
        return false
    end
    local prompt = SphinxFindPrompt(obj)
    if prompt then
        pcall(function ()
            prompt:InputHoldBegin()
        end)
        local ok, hold = pcall(function ()
            return prompt.HoldDuration
        end)
        task.wait((ok and tonumber(hold) or 0) + 0.3)
        pcall(function ()
            prompt:InputHoldEnd()
        end)
        task.wait(0.4)
        if success() then
            return true
        end
        if type(fireproximityprompt) == "function" then
            pcall(fireproximityprompt, prompt)
            task.wait(0.5)
            if success() then
                return true
            end
        end
    end
    local click = obj:FindFirstChildWhichIsA("ClickDetector", true)
    if click and type(fireclickdetector) == "function" then
        pcall(fireclickdetector, click)
        task.wait(0.5)
        if success() then
            return true
        end
    end
    if not prompt and not click and type(firetouchinterest) == "function" then
        local _, _, root = characterParts()
        local part = nil
        if obj:IsA("BasePart") then
            part = obj
        else
            for _, descendant in ipairs(obj:GetDescendants()) do
                if descendant:IsA("BasePart") then
                    part = descendant
                    break
                end
            end
        end
        if root and part then
            pcall(firetouchinterest, root, part, 0)
            task.wait(0.2)
            pcall(firetouchinterest, root, part, 1)
            task.wait(0.5)
        end
    end
    return success()
end
SphinxHangingFruit = function (tree, token, state, cfg, tokenValid, attrFn)
    if not tree or not tokenValid(token) then
        return false
    end
    if attrFn and attrFn("CarriedFruit") then
        return false
    end
    local health = tonumber(SphinxSafeAttr(tree, "Health"))
    local treeState = SphinxSafeAttr(tree, "State")
    if tree.Parent and treeState == "Standing" and (health == nil or health > 0) then
        return false
    end
    local hanging = nil
    local deadline = os.clock() + 2
    while os.clock() < deadline and tokenValid(token) do
        hanging = tree:FindFirstChild("HangingFruit") or tree:FindFirstChild("HangingFruit", true)
        if hanging then
            break
        end
        task.wait(0.1)
    end
    if not hanging then
        return false
    end
    state.currentTree = tree
    local fruitName = SphinxSafeAttr(hanging, "Fruit") or SphinxSafeAttr(tree, "Fruit")
    state.status = "Grabbing " .. tostring(fruitName or "Hanging Fruit")
    local startTools = SphinxToolCount()
    local function success()
        if attrFn and attrFn("CarriedFruit") then
            return true
        end
        return SphinxToolCount() > startTools
    end
    local reach = (cfg and cfg.promptReach) or 6
    local walkDeadline = os.clock() + 8
    local lastMoveTo, lastPos, lastProgress = 0, nil, os.clock()
    while os.clock() < walkDeadline and tokenValid(token) do
        if success() then
            return true
        end
        if not hanging.Parent then
            break
        end
        local pos = SphinxObjectPos(hanging)
        local _, humanoid, root = characterParts()
        if not pos or not humanoid or not root then
            break
        end
        if distXZ(root.Position, pos) <= reach then
            break
        end
        if os.clock() - lastMoveTo >= 0.5 then
            lastMoveTo = os.clock()
            humanoid:MoveTo(Vector3.new(pos.X, root.Position.Y, pos.Z))
        end
        if not lastPos or distXZ(root.Position, lastPos) > 2 then
            lastPos, lastProgress = root.Position, os.clock()
        elseif os.clock() - lastProgress > 2 then
            humanoid.Jump = true
            lastProgress = os.clock()
        end
        task.wait(0.1)
    end
    for attempt = 1, 3 do
        if not tokenValid(token) or success() then
            break
        end
        if not hanging.Parent then
            break
        end
        state.status = "Grabbing " .. tostring(fruitName or "Hanging Fruit") .. " (" .. attempt .. "/3)"
        if SphinxInteractObject(hanging, success) then
            return true
        end
        local pos = SphinxObjectPos(hanging)
        local _, humanoid, root = characterParts()
        if pos and humanoid and root and distXZ(root.Position, pos) > reach then
            humanoid:MoveTo(Vector3.new(pos.X, root.Position.Y, pos.Z))
            task.wait(0.5)
        end
    end
    return success()
end
local GiftState = {LastScan = 0, Target = nil, Blacklist = {}, Count = 0}
local function giftValid(gift)
    if not gift or not gift.Parent then
        return false
    end
    if GiftState.Blacklist[gift] and os.clock() < GiftState.Blacklist[gift] then
        return false
    end
    local stateAttr = string.lower(tostring(SphinxSafeAttr(gift, "State") or SphinxSafeAttr(gift, "Status") or ""))
    if stateAttr == "claimed" or stateAttr == "opened" or stateAttr == "collected" or stateAttr == "stolen" or stateAttr == "taken" then
        return false
    end
    if SphinxSafeAttr(gift, "Claimed") == true or SphinxSafeAttr(gift, "Opened") == true or SphinxSafeAttr(gift, "Collected") == true or SphinxSafeAttr(gift, "Stolen") == true then
        return false
    end
    if SphinxSafeAttr(gift, "CanSteal") == false or SphinxSafeAttr(gift, "Stealable") == false then
        return false
    end
    return SphinxObjectPos(gift) ~= nil
end
local function scanGift(ctx)
    local folder = workspace:FindFirstChild("MyHolidayGifts")
    if not folder then
        return nil
    end
    local candidates = {}
    local function add(obj, depth)
        if obj:IsA("Folder") and depth < 2 then
            for _, child in ipairs(obj:GetChildren()) do
                add(child, depth + 1)
            end
            return
        end
        if giftValid(obj) and (SphinxFindPrompt(obj) or obj:IsA("BasePart") or obj:IsA("Model")) then
            candidates[#candidates + 1] = obj
            return
        end
        if depth < 2 then
            for _, child in ipairs(obj:GetChildren()) do
                add(child, depth + 1)
            end
        end
    end
    for _, child in ipairs(folder:GetChildren()) do
        add(child, 0)
    end
    local _, _, root = ctx.parts()
    local best, bestDist = nil, nil
    for _, gift in ipairs(candidates) do
        local pos = SphinxObjectPos(gift)
        local distance = root and pos and ctx.dist(pos, root.Position) or 0
        if not best or distance < bestDist then
            best, bestDist = gift, distance
        end
    end
    return best
end
local function giftReturnBase(token, ctx)
    ctx.state.status = "Returning to base"
    ctx.state.nextText = nil
    local base = (ctx.cfg and ctx.cfg.outside) or Vector3.new(60, 3, 0)
    local character, humanoid, root = characterParts()
    if not character or not humanoid or not root then
        return false
    end
    if distXZ(root.Position, base) <= 4 then
        return true
    end
    local saved = {}
    for _, obj in ipairs(character:GetDescendants()) do
        if obj:IsA("BasePart") then
            saved[obj] = obj.CanCollide
            obj.CanCollide = false
        end
    end
    local oldSpeed = humanoid.WalkSpeed
    local core = ExtraState.Core
    local returnSpeed = core and core.fruitSpeedMode == "Normal" and oldSpeed or HoverSpeed.Value
    if core and core.hover == false then
        return WalkToTarget(base, token, ctx.tokenValid, returnSpeed, 4)
    end
    humanoid.WalkSpeed = returnSpeed
    local flyY = 15
    local deadline = os.clock() + 30
    while os.clock() < deadline and ctx.tokenValid(token) do
        character, humanoid, root = characterParts()
        if not character or not humanoid or not root or humanoid.Health <= 0 then
            break
        end
        local offset = Vector3.new(base.X - root.Position.X, 0, base.Z - root.Position.Z)
        if offset.Magnitude <= 4 then
            break
        end
        for _, obj in ipairs(character:GetDescendants()) do
            if obj:IsA("BasePart") and obj.CanCollide then
                if saved[obj] == nil then
                    saved[obj] = true
                end
                obj.CanCollide = false
            end
        end
        local direction = offset.Unit
        local speed = math.clamp(offset.Magnitude * 2, math.min(30, returnSpeed), returnSpeed)
        humanoid:MoveTo(Vector3.new(base.X, flyY, base.Z))
        local vel = root.AssemblyLinearVelocity
        local targetVy = math.clamp((flyY - root.Position.Y) * 3, -20, 25)
        root.AssemblyLinearVelocity = Vector3.new(direction.X * speed, vel.Y + (targetVy - vel.Y) * 0.35, direction.Z * speed)
        task.wait()
    end character, humanoid, root = characterParts()
    if humanoid then
        humanoid.WalkSpeed = oldSpeed
        if root then
            humanoid:MoveTo(root.Position)
        end
    end
    for obj, canCollide in pairs(saved) do
        if obj.Parent then
            obj.CanCollide = canCollide
        end
    end
    if root and distXZ(root.Position, base) <= 6 then
        root.CFrame = CFrame.new(base.X, base.Y, base.Z)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        return true
    end
    return false
end

-- [[ Auto Hop To Best ]]
do
-- Loop: poll tracker -> target terbaik -> queue bootstrap -> hop -> auto ambil -> target berikutnya.
local AUTO_HOP_URL = "https://raw.githubusercontent.com/lucaricvoss-cell/AKSNSNANA/refs/heads/main/LouisHub_ChopEgg.lua"
local AUTO_HOP_FILE = "LouisHub_AutoHop.json"
local autoHopEnv = (getgenv and getgenv()) or _G
autoHopEnv.LouisHubAutoHopGen = (tonumber(autoHopEnv.LouisHubAutoHopGen) or 0) + 1
local AUTO_HOP_GEN = autoHopEnv.LouisHubAutoHopGen

local function autoHopValid(token)
    return TrackerState.AutoHop == true and token == TrackerState.AutoHopToken and autoHopEnv.LouisHubAutoHopGen == AUTO_HOP_GEN
end

local function autoHopSetStatus(text)
    TrackerState.AutoHopStatus = tostring(text or "")
    if SphinxStateRef then
        SphinxStateRef.autoHop = TrackerState.AutoHop == true
        if TrackerState.AutoHop then
            SphinxStateRef.status = "Auto Hop: " .. TrackerState.AutoHopStatus
        end
    end
end

autoHopStatusText = function ()
    if not TrackerState.AutoHop then
        return "Off"
    end
    return TrackerState.AutoHopStatus .. " | max Z" .. tostring(TrackerState.AutoHopMaxZone or 29) .. " | hop " .. tostring(TrackerState.AutoHopHops or 0)
end


local AUTO_HOP_CONFLICTS = {
    {field = "chop", flag = "CT2Chop", label = "AutoChop"},
    {field = "stealFruit", flag = "CT2StealFruit", label = "Auto Steal"},
    {field = "choc", flag = "CT2Choc", label = "Auto Chop Chocolate"},
    {field = "gift", flag = "CT2Gift", label = "Auto Steal Gift"},
    {field = "snowball", flag = "CT2SnowballChopAll", label = "Chop Snowy Tree"}
}

local function autoHopForceConflictsOff(notify)
    if not TrackerState.AutoHop then
        return {}
    end
    local turnedOff = {}
    local state = SphinxStateRef
    local flags = TrackerState.AutoHopLib and TrackerState.AutoHopLib.Flags
    for _, item in ipairs(AUTO_HOP_CONFLICTS) do
        local flag = flags and flags[item.flag]
        local flagOn = flag ~= nil and flag.Value == true
        local stateOn = state ~= nil and state[item.field] == true
        if flagOn or stateOn then
            turnedOff[#turnedOff + 1] = item.label
            if flag and type(flag.Set) == "function" then
                pcall(flag.Set, flag, false)
            end
            if state then
                state[item.field] = false
            end
        end
    end
    if #turnedOff > 0 then
        if state then
            state.token = (tonumber(state.token) or 0) + 1
            state.currentTree = nil
            state.currentGift = nil
            state.nextText = nil
        end
        EventState.Target, EventState.Zone = nil, nil
        SnowballState.Target, SnowballState.Zone = nil, nil
        GiftState.Target = nil
        local now = os.clock()
        if notify and now - (TrackerState.AutoHopConflictWarnedAt or 0) >= 5 then
            TrackerState.AutoHopConflictWarnedAt = now
            extraNotify("Auto Hop", table.concat(turnedOff, ", ") .. " turned off, Auto Hop is on")
        end
    end
    return turnedOff
end

local function autoHopStartConflictGuard()
    if TrackerState.AutoHopConflictGuard then
        return
    end
    TrackerState.AutoHopConflictGuard = true
    task.spawn(function ()
        while TrackerState.AutoHop and autoHopEnv.LouisHubAutoHopGen == AUTO_HOP_GEN do
            pcall(autoHopForceConflictsOff, true)
            task.wait(0.25)
        end
        TrackerState.AutoHopConflictGuard = false
    end)
end

local function autoHopLabel(target)
    if not target then
        return "target"
    end
    local text = tostring(target.f or "Fruit")
    if target.m and target.m ~= "Normal" and target.m ~= "" then
        text = text .. " " .. tostring(target.m)
    end
    if (tonumber(target.g) or 0) > 0 then
        text = text .. " Giant " .. tostring(target.g) .. "%"
    end
    text = text .. " " .. tostring(target.t or "")
    if (tonumber(target.z) or 0) > 0 then
        text = text .. " Zone " .. tostring(target.z)
    end
    return text
end

local function autoHopKey(target)
    if not target then
        return ""
    end
    return table.concat({
        tostring(target.jobId or ""),
        tostring(target.t or ""),
        tostring(target.f or ""),
        tostring(target.m or "Normal"),
        tostring(tonumber(target.g) or 0),
        tostring(tonumber(target.z) or 0),
        tostring(tonumber(target.x) or ""),
        tostring(tonumber(target.zz) or "")
    }, "|")
end

local function autoHopBlacklist(key, seconds)
    if key and key ~= "" then
        TrackerState.AutoHopBlacklist[key] = os.time() + (tonumber(seconds) or 60)
    end
end

local function autoHopBlocked(target)
    local now = os.time()
    local exact = TrackerState.AutoHopBlacklist[autoHopKey(target)]
    if exact and exact > now then
        return true
    end
    local job = TrackerState.AutoHopBlacklist["job:" .. tostring(target and target.jobId or "")]
    return job ~= nil and job > now
end

local function autoHopMaxZone()
    return math.clamp(math.floor(tonumber(TrackerState.AutoHopMaxZone) or 29), 1, 29)
end

local function autoHopZoneAllowed(target)
    local maxZone = autoHopMaxZone()
    if maxZone >= 29 then
        return true
    end
    local zone = tonumber(target and target.z) or 0
    return zone > 0 and zone <= maxZone
end

local function autoHopPlainTarget(target)
    if type(target) ~= "table" then
        return nil
    end
    return {
        jobId = tostring(target.jobId or ""),
        t = tostring(target.t or ""),
        f = tostring(target.f or ""),
        m = tostring(target.m or "Normal"),
        g = tonumber(target.g) or 0,
        z = tonumber(target.z) or 0,
        s = tonumber(target.s) or 0,
        x = tonumber(target.x),
        y = tonumber(target.y),
        zz = tonumber(target.zz),
        age = tonumber(target.age) or 0
    }
end

local function autoHopStateData()
    local blacklist = {}
    local now = os.time()
    for key, untilTime in pairs(TrackerState.AutoHopBlacklist or {}) do
        if tonumber(untilTime) and tonumber(untilTime) > now then
            blacklist[#blacklist + 1] = {key = key, untilTime = tonumber(untilTime)}
        end
    end
    return {
        t = now,
        enabled = TrackerState.AutoHop == true,
        target = autoHopPlainTarget(TrackerState.AutoHopTarget),
        blacklist = blacklist,
        hops = TrackerState.AutoHopHops or 0,
        maxZone = TrackerState.AutoHopMaxZone or 29,
        serverLimit = tostring(TrackerState.ServerLimit or "100"),
        filters = {
            type = TrackerState.Type,
            zone = TrackerState.Zone,
            mutation = TrackerState.Mutation or {},
            minGiant = TrackerState.MinGiant or 0
        }
    }
end

local function autoHopSave()
    if writefile then
        local ok, encoded = pcall(function ()
            return game:GetService("HttpService"):JSONEncode(autoHopStateData())
        end)
        if ok and encoded then
            pcall(writefile, AUTO_HOP_FILE, encoded)
        end
    end
end

TrackerState.AutoHopSaveFn = autoHopSave

autoHopQueueBootstrap = function ()
    local http = game:GetService("HttpService")
    local okJson, json = pcall(function ()
        return http:JSONEncode(autoHopStateData())
    end)
    if not okJson or not json then
        return false
    end
    local url = AUTO_HOP_URL .. "?cache=" .. tostring(os.time())
    local code = "local g = (getgenv and getgenv()) or _G\n"
        .. "g.LouisHubAutoHopBootstrap = game:GetService(\"HttpService\"):JSONDecode(" .. string.format("%q", json) .. ")\n"
        .. "loadstring(game:HttpGet(" .. string.format("%q", url) .. "))()"
    local queueFn = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if type(queueFn) ~= "function" then
        return false
    end
    local ok = pcall(queueFn, code)
    return ok == true
end

local function autoHopLoad()
    local data = autoHopEnv.LouisHubAutoHopBootstrap
    autoHopEnv.LouisHubAutoHopBootstrap = nil
    if type(data) ~= "table" and readfile then
        local ok, raw = pcall(readfile, AUTO_HOP_FILE)
        if ok and type(raw) == "string" and #raw > 2 then
            local okDecode, decoded = pcall(function ()
                return game:GetService("HttpService"):JSONDecode(raw)
            end)
            if okDecode and type(decoded) == "table" then
                data = decoded
            end
        end
    end
    if type(data) ~= "table" or data.enabled ~= true then
        return false
    end
    if os.time() - (tonumber(data.t) or 0) > 600 then
        return false
    end
    TrackerState.AutoHop = true
    TrackerState.Live = true
    TrackerState.AutoHopTarget = autoHopPlainTarget(data.target)
    TrackerState.AutoHopHops = tonumber(data.hops) or 0
    TrackerState.AutoHopMaxZone = math.clamp(math.floor(tonumber(data.maxZone or (type(data.filters) == "table" and data.filters.maxZone) or 29) or 29), 1, 29)
    local savedLimit = tostring(data.serverLimit or (type(data.filters) == "table" and data.filters.serverLimit) or "100")
    if savedLimit == "100" or savedLimit == "200" or savedLimit == "300" or savedLimit == "500" or savedLimit == "1000" or savedLimit == "All" then
        TrackerState.ServerLimit = savedLimit
    end
    TrackerState.AutoHopBlacklist = {}
    for _, entry in ipairs(data.blacklist or {}) do
        if type(entry) == "table" and entry.key and tonumber(entry.untilTime) and tonumber(entry.untilTime) > os.time() then
            TrackerState.AutoHopBlacklist[tostring(entry.key)] = tonumber(entry.untilTime)
        end
    end
    if type(data.filters) == "table" then
        TrackerState.Type = tostring(data.filters.type or "All")
        TrackerState.Zone = tostring(data.filters.zone or "All")
        TrackerState.Mutation = type(data.filters.mutation) == "table" and data.filters.mutation or {}
        TrackerState.MinGiant = tonumber(data.filters.minGiant) or 0
    end
    autoHopSetStatus(TrackerState.AutoHopTarget and ("Resume " .. autoHopLabel(TrackerState.AutoHopTarget)) or "Resume, finding best target")
    return true
end


local function autoHopHandleTeleportFailure(target, reason, message)
    reason = tostring(reason or TrackerState.AutoHopTeleportFailReason or "Failure")
    local jobId = target and tostring(target.jobId or "") or ""
    local jobBlacklist, exactBlacklist, cooldown, label = 90, 0, 8, "Teleport failed"
    if reason == "GameEnded" or reason == "GameNotFound" then
        jobBlacklist, cooldown, label = 300, 5, "Destination server already closed"
    elseif reason == "GameFull" then
        jobBlacklist, cooldown, label = 180, 5, "Destination server is full"
    elseif reason == "Flooded" then
        jobBlacklist, exactBlacklist, cooldown, label = 0, 45, 20, "Too many teleport requests"
    elseif reason == "IsTeleporting" then
        jobBlacklist, exactBlacklist, cooldown, label = 0, 45, 12, "Previous teleport still in progress"
    elseif reason == "Unauthorized" then
        jobBlacklist, cooldown, label = 300, 10, "Teleport not allowed"
    elseif reason == "Timeout" then
        jobBlacklist, cooldown, label = 60, 15, "Teleport timed out"
    end
    TrackerState.AutoHopTeleportFailStreak = (TrackerState.AutoHopTeleportFailStreak or 0) + 1
    cooldown = math.min(30, cooldown + math.max(0, TrackerState.AutoHopTeleportFailStreak - 1) * 4)
    if jobId ~= "" and jobBlacklist > 0 then
        autoHopBlacklist("job:" .. jobId, jobBlacklist)
    end
    if target and exactBlacklist > 0 then
        autoHopBlacklist(autoHopKey(target), exactBlacklist)
    end
    TrackerState.AutoHopTarget = nil
    TrackerState.AutoHopTeleportFailed = false
    TrackerState.AutoHopTeleportFailReason = nil
    TrackerState.AutoHopTeleportFailMessage = nil
    TrackerState.AutoHopTeleportCooldownUntil = os.clock() + cooldown
    autoHopSave()
    autoHopSetStatus(label .. ", cooldown " .. cooldown .. "s, finding another target")
    extraNotify("Auto Hop", label .. ", wait " .. cooldown .. " seconds before hopping again")
    return cooldown
end

local function autoHopWaitTeleportCooldown(token)
    while autoHopValid(token) and (TrackerState.AutoHopTeleportCooldownUntil or 0) > os.clock() do
        local left = math.ceil(TrackerState.AutoHopTeleportCooldownUntil - os.clock())
        autoHopSetStatus("Teleport cooldown " .. left .. "s, wait before hopping again")
        task.wait(0.5)
    end
    return autoHopValid(token)
end

local function autoHopWaitWorld(token, seconds)
    local deadline = os.clock() + (seconds or 30)
    while autoHopValid(token) and os.clock() < deadline do
        local lobby = workspace:FindFirstChild("Lobby")
        local zones = lobby and lobby:FindFirstChild("TreeZones")
        local ground = workspace:FindFirstChild("GroundFruits")
        local _, humanoid, root = characterParts()
        if zones and ground and humanoid and root and humanoid.Health > 0 then
            return true
        end
        task.wait(0.25)
    end
    return false
end

local function autoHopFindLocal(target)
    if not target then
        return nil, nil
    end
    local wantX, wantZ = tonumber(target.x), tonumber(target.zz)
    local best, bestPos, bestDist = nil, nil, nil
    local function consider(inst, pos)
        if not inst or not pos then
            return
        end
        local dist = 0
        if wantX and wantZ then
            dist = distXZ(pos, Vector3.new(wantX, pos.Y, wantZ))
            if dist > 10 then
                return
            end
        end
        if not best or dist < bestDist then
            best, bestPos, bestDist = inst, pos, dist
        end
    end
    if target.t == "Fruit" then
        local ground = workspace:FindFirstChild("GroundFruits")
        if ground then
            for _, fruit in ipairs(ground:GetChildren()) do
                if tostring(fruit:GetAttribute("Fruit") or "") == tostring(target.f)
                    and tostring(fruit:GetAttribute("Mutation") or "Normal") == tostring(target.m or "Normal")
                    and math.floor(tonumber(fruit:GetAttribute("Giant")) or 0) == math.floor(tonumber(target.g) or 0) then
                    local ok, pos = pcall(function ()
                        return fruit:GetPivot().Position
                    end)
                    if ok then
                        consider(fruit, pos)
                    end
                end
            end
        end
    elseif target.t == "Tree" then
        local lobby = workspace:FindFirstChild("Lobby")
        local zones = lobby and lobby:FindFirstChild("TreeZones")
        local treesCfg = treesConfig()
        if zones then
            local zoneList = {}
            if (tonumber(target.z) or 0) > 0 then
                zoneList[1] = tonumber(target.z)
            else
                for _, zoneInst in ipairs(zones:GetChildren()) do
                    local zi = tonumber(string.match(zoneInst.Name, "%d+"))
                    if zi then
                        zoneList[#zoneList + 1] = zi
                    end
                end
            end
            for _, zi in ipairs(zoneList) do
                local zoneInst = zones:FindFirstChild("Zone" .. zi)
                local trees = zoneInst and zoneInst:FindFirstChild("Trees")
                if trees then
                    for _, tree in ipairs(trees:GetChildren()) do
                        local fruitName = treesCfg and treesCfg.Zones and treesCfg.Zones[zi] and treesCfg.Zones[zi].Fruit or tree.Name
                        if tree:GetAttribute("State") == "Standing"
                            and (tonumber(tree:GetAttribute("Health")) or 0) > 0
                            and tostring(fruitName) == tostring(target.f)
                            and tostring(tree:GetAttribute("Mutation") or "Normal") == tostring(target.m or "Normal")
                            and math.floor(tonumber(tree:GetAttribute("Giant")) or 0) == math.floor(tonumber(target.g) or 0) then
                            local ok, pos = pcall(function ()
                                return tree:GetPivot().Position
                            end)
                            if ok then
                                consider(tree, pos)
                            end
                        end
                    end
                end
            end
        end
    end
    return best, bestPos
end

local function autoHopTravel(stand, token)
    if not stand or not autoHopValid(token) then
        return false
    end
    local _, _, root = characterParts()
    if root and distXZ(root.Position, stand) <= 6 then
        return true
    end
    ChopTravelTo(stand)
    if not autoHopValid(token) then
        return false
    end
    local _, _, root2 = characterParts()
    if root2 and distXZ(root2.Position, stand) > 10 then
        root2.CFrame = CFrame.new(stand)
        root2.AssemblyLinearVelocity = Vector3.zero
        root2.AssemblyAngularVelocity = Vector3.zero
        task.wait(0.25)
    end
    local _, _, root3 = characterParts()
    return root3 ~= nil and distXZ(root3.Position, stand) <= 14
end

local function autoHopEquipAxe()
    local tool = equipPickaxe({})
    if tool and LocalPlayer and LocalPlayer.Character and tool.Parent ~= LocalPlayer.Character then
        local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            pcall(function ()
                humanoid:EquipTool(tool)
            end)
        end
    end
    return tool
end

local function autoHopGrabFruit(fruit, target, token, startTools)
    if not fruit or not autoHopValid(token) then
        return false
    end
    startTools = startTools or SphinxToolCount()
    local function success()
        return (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") ~= nil) or SphinxToolCount() > startTools
    end
    if success() then
        return true
    end
    for attempt = 1, 3 do
        if not autoHopValid(token) or success() then
            break
        end
        if not fruit.Parent then
            break
        end
        local pos = SphinxObjectPos(fruit)
        if pos then
            autoHopSetStatus("Taking " .. autoHopLabel(target) .. " (" .. attempt .. "/3)")
            autoHopTravel(Vector3.new(pos.X, 3, pos.Z), token)
        end
        if SphinxInteractObject(fruit, success) then
            return true
        end
        task.wait(0.3)
    end
    return success()
end

local function autoHopTakeTree(tree, target, token)
    local startTools = SphinxToolCount()
    local okPos, pos = pcall(function ()
        return tree:GetPivot().Position
    end)
    if not okPos or not pos then
        return false
    end
    local _, _, root = characterParts()
    local side = root and root.Position.X < pos.X and -1 or 1
    local radius = (tonumber(tree:GetAttribute("TrunkRadius")) or 2.4) + 4
    local stand = Vector3.new(pos.X + side * radius, 3, pos.Z)
    autoHopSetStatus("Going to tree " .. autoHopLabel(target))
    if not autoHopTravel(stand, token) then
        return false
    end
    local remotes = eggRemotes()
    local remote = remotes and remotes:FindFirstChild("TreeChop")
    if not remote then
        autoHopSetStatus("TreeChop remote not found")
        return false
    end
    local weapon = autoHopEquipAxe()
    if not weapon then
        autoHopSetStatus("Axe not found")
        extraNotify("Auto Hop", "Axe not found")
        return false
    end
    autoHopSetStatus("Chop " .. autoHopLabel(target))
    local lastHealth = tonumber(tree:GetAttribute("Health")) or 0
    local lastDamage, started = os.clock(), os.clock()
    while autoHopValid(token) and tree.Parent and tree:GetAttribute("State") == "Standing" do
        local health = tonumber(tree:GetAttribute("Health")) or 0
        if health <= 0 then
            break
        end
        if health < lastHealth then
            lastHealth, lastDamage = health, os.clock()
        elseif health > lastHealth then
            lastHealth = health
        end
        if os.clock() - lastDamage > 25 or os.clock() - started > 150 then
            autoHopSetStatus("Chop timeout " .. autoHopLabel(target))
            return false
        end
        if not weapon.Parent or weapon.Parent ~= (LocalPlayer and LocalPlayer.Character) then
            weapon = autoHopEquipAxe()
            if not weapon then
                return false
            end
        end
        pcall(function ()
            remote:FireServer(tree)
        end)
        task.wait(swingDelay(0.4))
    end
    if not autoHopValid(token) then
        return false
    end
    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
        return true
    end
    autoHopSetStatus("Taking fruit " .. autoHopLabel(target))
    if SphinxHangingFruit then
        local okHang, grabbed = pcall(SphinxHangingFruit, tree, token, {status = ""}, {promptReach = 6}, function (t)
            return autoHopValid(t)
        end, function (name)
            return LocalPlayer and LocalPlayer:GetAttribute(name)
        end)
        if okHang and grabbed then
            return true
        end
    end
    if (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit")) or SphinxToolCount() > startTools then
        return true
    end
    local deadline = os.clock() + 5
    while autoHopValid(token) and os.clock() < deadline do
        local ground = workspace:FindFirstChild("GroundFruits")
        if ground then
            for _, fruit in ipairs(ground:GetChildren()) do
                if tostring(fruit:GetAttribute("Fruit") or "") == tostring(target.f)
                    and tostring(fruit:GetAttribute("Mutation") or "Normal") == tostring(target.m or "Normal")
                    and math.floor(tonumber(fruit:GetAttribute("Giant")) or 0) == math.floor(tonumber(target.g) or 0) then
                    local fruitPos = SphinxObjectPos(fruit)
                    if fruitPos and distXZ(fruitPos, pos) <= 60 then
                        return autoHopGrabFruit(fruit, target, token, startTools)
                    end
                end
            end
        end
        task.wait(0.25)
    end
    return (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") ~= nil) or SphinxToolCount() > startTools
end

local function autoHopReturnBase(token)
    if not (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit")) then
        return true
    end
    autoHopSetStatus("Returning to base with " .. tostring(LocalPlayer:GetAttribute("CarriedFruit")))
    giftReturnBase(token, {
        state = {status = ""},
        cfg = {outside = Vector3.new(60, 3, 0)},
        tokenValid = function (t)
            return autoHopValid(t)
        end
    })
    local deadline = os.clock() + 30
    while autoHopValid(token) and LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") and os.clock() < deadline do
        task.wait(0.25)
    end
    return not (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit"))
end

local function autoHopTakeTarget(target, token, arrival)
    if not autoHopWaitWorld(token, arrival and 30 or 10) then
        autoHopSetStatus("World not ready yet")
        return false
    end
    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
        autoHopReturnBase(token)
    end
    local inst = nil
    local deadline = os.clock() + (arrival and 10 or 3)
    while autoHopValid(token) and os.clock() < deadline do
        inst = autoHopFindLocal(target)
        if inst then
            break
        end
        task.wait(0.4)
    end
    if not inst then
        autoHopSetStatus("Target already gone: " .. autoHopLabel(target))
        extraNotify("Auto Hop", "Target already gone, finding the next one")
        return false
    end
    local taken = false
    if target.t == "Tree" then
        taken = autoHopTakeTree(inst, target, token)
    else
        taken = autoHopGrabFruit(inst, target, token)
    end
    if taken then
        autoHopSetStatus("Got " .. autoHopLabel(target))
        extraNotify("Auto Hop", "Got " .. autoHopLabel(target))
        if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
            autoHopReturnBase(token)
        end
    end
    return taken
end

local function autoHopPickBest()
    local filtered = trackerFiltered()
    for _, item in ipairs(filtered) do
        if (tonumber(item.age) or 0) <= 45 and autoHopZoneAllowed(item) and not autoHopBlocked(item) then
            return autoHopPlainTarget(item)
        end
    end
    return nil
end

local function autoHopHopTo(target, token)
    if not autoHopWaitTeleportCooldown(token) then
        return false
    end
    autoHopSetStatus("Hopping to " .. autoHopLabel(target))
    extraNotify("Auto Hop", "Hopping to " .. autoHopLabel(target))
    TrackerState.AutoHopTarget = target
    TrackerState.AutoHopTeleportFailed = false
    TrackerState.AutoHopTeleportFailReason = nil
    TrackerState.AutoHopTeleportFailMessage = nil
    autoHopSave()
    if not autoHopQueueBootstrap() then
        autoHopSetStatus("Executor does not support queue_on_teleport")
        if not TrackerState.AutoHopQueueWarned then
            TrackerState.AutoHopQueueWarned = true
            extraNotify("Auto Hop", "Executor does not support queue_on_teleport, auto execute failed")
        end
        task.wait(15)
        return false
    end
    TrackerState.AutoHopHops = (TrackerState.AutoHopHops or 0) + 1
    autoHopSave()
    local ok, err = pcall(function ()
        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, target.jobId, LocalPlayer)
    end)
    if not ok then
        autoHopHandleTeleportFailure(target, TrackerState.AutoHopTeleportFailReason or "Failure", err)
        return false
    end
    local deadline = os.clock() + 25
    while autoHopValid(token) and os.clock() < deadline do
        if TrackerState.AutoHopTeleportFailed then
            autoHopHandleTeleportFailure(target, TrackerState.AutoHopTeleportFailReason, TrackerState.AutoHopTeleportFailMessage)
            return false
        end
        task.wait(0.25)
    end
    if autoHopValid(token) then
        autoHopHandleTeleportFailure(target, "Timeout")
    end
    return false
end

local function autoHopLoop(token)
    if TrackerState.AutoHopRunning then
        task.spawn(function ()
            while TrackerState.AutoHopRunning and autoHopValid(token) do
                task.wait(0.25)
            end
            if autoHopValid(token) then
                autoHopLoop(token)
            end
        end)
        return
    end
    TrackerState.AutoHopRunning = true
    task.spawn(function ()
        task.wait(2)
        while autoHopValid(token) do
            if SphinxStateRef then
                SphinxStateRef.autoHop = true
            end
            if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
                autoHopReturnBase(token)
                task.wait(0.5)
            else
                local target = TrackerState.AutoHopTarget
                if TrackerState.AutoHopTeleportFailed and (not target or tostring(target.jobId) ~= tostring(game.JobId)) then
                    autoHopHandleTeleportFailure(target, TrackerState.AutoHopTeleportFailReason, TrackerState.AutoHopTeleportFailMessage)
                    task.wait(0.5)
                elseif target and not autoHopZoneAllowed(target) then
                    autoHopSetStatus("Target above Max Zone " .. autoHopMaxZone() .. ", finding another target")
                    TrackerState.AutoHopTarget = nil
                    autoHopSave()
                    task.wait(0.5)
                elseif target and tostring(target.jobId) == tostring(game.JobId) then
                    autoHopTakeTarget(target, token, true)
                    autoHopBlacklist(autoHopKey(target), 180)
                    TrackerState.AutoHopTarget = nil
                    autoHopSave()
                    task.wait(0.5)
                elseif (TrackerState.AutoHopTeleportCooldownUntil or 0) > os.clock() then
                    autoHopSetStatus("Teleport cooldown " .. math.ceil(TrackerState.AutoHopTeleportCooldownUntil - os.clock()) .. "s, wait before hopping again")
                    task.wait(1)
                elseif target and tostring(target.jobId) ~= "" and not autoHopBlocked(target) then
                    autoHopHopTo(target, token)
                    task.wait(0.5)
                else
                    TrackerState.AutoHopTarget = nil
                    TrackerState.Live = true
                    autoHopSetStatus("Finding best target")
                    pcall(trackerPoll)
                    if not autoHopValid(token) then
                        break
                    end
                    local best = autoHopPickBest()
                    if not best then
                        autoHopSetStatus(autoHopMaxZone() < 29 and ("No target at Zone <= " .. autoHopMaxZone() .. " yet, waiting for tracker") or "No target yet, waiting for tracker")
                        task.wait(6)
                    elseif tostring(best.jobId) == tostring(game.JobId) then
                        TrackerState.AutoHopTarget = best
                        autoHopSave()
                        autoHopTakeTarget(best, token, false)
                        autoHopBlacklist(autoHopKey(best), 180)
                        TrackerState.AutoHopTarget = nil
                        autoHopSave()
                        task.wait(0.5)
                    else
                        autoHopHopTo(best, token)
                        task.wait(0.5)
                    end
                end
            end
        end
        TrackerState.AutoHopRunning = false
        if SphinxStateRef and not TrackerState.AutoHop then
            SphinxStateRef.autoHop = false
        end
    end)
end

autoHopSetEnabled = function (enabled)
    enabled = enabled == true
    if TrackerState.AutoHop == enabled and enabled and TrackerState.AutoHopRunning then
        return
    end
    TrackerState.AutoHop = enabled
    TrackerState.AutoHopToken = (TrackerState.AutoHopToken or 0) + 1
    local token = TrackerState.AutoHopToken
    if enabled then
        TrackerState.Live = true
        TrackerState.AutoHopQueueWarned = false
        autoHopForceConflictsOff(true)
        autoHopStartConflictGuard()
        autoHopSetStatus("Finding best target")
        autoHopSave()
        extraNotify("Auto Hop", "Auto Hop To Best ON")
        task.delay(0.2, function ()
            if autoHopValid(token) then
                autoHopLoop(token)
            end
        end)
    else
        TrackerState.AutoHopTarget = nil
        autoHopSetStatus("Off")
        autoHopSave()
        extraNotify("Auto Hop", "Auto Hop To Best OFF")
    end
end

pcall(function ()
    game:GetService("TeleportService").TeleportInitFailed:Connect(function (player, result, message)
        if player == LocalPlayer and autoHopEnv.LouisHubAutoHopGen == AUTO_HOP_GEN and TrackerState.AutoHop then
            TrackerState.AutoHopTeleportFailed = true
            TrackerState.AutoHopTeleportFailReason = (typeof(result) == "EnumItem" and result.Name) or tostring(result or "Failure")
            TrackerState.AutoHopTeleportFailMessage = message and tostring(message) or nil
        end
    end)
end)

if autoHopLoad() then
    TrackerState.AutoHopToken = (TrackerState.AutoHopToken or 0) + 1
    local resumeToken = TrackerState.AutoHopToken
    autoHopStartConflictGuard()
    task.delay(5, function ()
        if autoHopValid(resumeToken) then
            autoHopLoop(resumeToken)
        end
    end)
end

end

local StealState = {
    Enabled = false,
    Mode = "Walk",
    Rarity = {},
    Priority = {},
    MinGiant = 0,
    Blacklist = {},
    LastScan = 0
}
local function stealFruitZone(name)
    local cfg = treesConfig()
    if cfg and type(cfg.Zones) == "table" then
        for i, zone in ipairs(cfg.Zones) do
            if zone.Fruit == name then
                return i
            end
        end
    end
    return 0
end
local function stealFruitRarity(name)
    local cfg = eggConfig()
    if cfg and type(cfg.Fruits) == "table" then
        for _, f in pairs(cfg.Fruits) do
            if type(f) == "table" and f.Name == name then
                return f.Rarity or f.Tier
            end
        end
    end
    return nil
end
local function stealRarityOptions()
    local out, seen = {}, {}
    local cfg = eggConfig()
    if cfg and type(cfg.Fruits) == "table" then
        for _, f in pairs(cfg.Fruits) do
            local r = type(f) == "table" and (f.Rarity or f.Tier) or nil
            if r and not seen[r] then
                seen[r] = true
                out[#out + 1] = tostring(r)
            end
        end
    end
    if #out > 0 then
        table.sort(out, function (a, b)
            return tierRank(a) < tierRank(b)
        end)
        return out
    end
    local trees = treesConfig()
    if trees and type(trees.Zones) == "table" then
        for _, zone in ipairs(trees.Zones) do
            if zone.Fruit and not seen[zone.Fruit] then
                seen[zone.Fruit] = true
                out[#out + 1] = tostring(zone.Fruit)
            end
        end
    end
    if #out == 0 then
        out = {"All"}
    end
    return out
end
local function stealRarityMatch(fruit)
    local selected = StealState.Rarity or {}
    if #selected == 0 then
        return true
    end
    local rarity, zone = stealFruitRarity(fruit), stealFruitZone(fruit)
    for _, sel in ipairs(selected) do
        if sel == "All" or sel == fruit or sel == rarity or sel == "Zone " .. zone then
            return true
        end
    end
    return false
end
local function stealPriorityMatch(mut, giant)
    local selected = StealState.Priority or {}
    if #selected == 0 then
        return true, 999
    end
    local parts = mutationParts(mut)
    for i, sel in ipairs(selected) do
        if sel == "Normal" and #parts == 0 then
            return true, i
        end
        if sel == "Any mutation" and #parts > 0 then
            return true, i
        end
        if sel == "Giant" and giant > 0 then
            return true, i
        end
        for _, part in ipairs(parts) do
            if sel == part then
                return true, i
            end
        end
    end
    return false, 999
end
local function scanStealTarget()
    local _, _, myRoot = characterParts()
    local best, bestKey = nil, nil
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and not (StealState.Blacklist[player] and os.clock() < StealState.Blacklist[player]) then
            local fruit = player:GetAttribute("CarriedFruit")
            local giant = tonumber(player:GetAttribute("CarriedGiant")) or 0
            local mut = tostring(player:GetAttribute("CarriedMutation") or "Normal")
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if fruit and root and humanoid and humanoid.Health > 0 and giant >= StealState.MinGiant and stealRarityMatch(fruit) then
                local ok, prioIndex = stealPriorityMatch(mut, giant)
                if ok then
                    local dist = myRoot and distXZ(myRoot.Position, root.Position) or 0
                    local key = {-prioIndex, mutationScore(mut), giant, stealFruitZone(fruit), -dist}
                    local better = best == nil
                    if best then
                        for i = 1, #key do
                            if key[i] ~= bestKey[i] then
                                better = key[i] > bestKey[i]
                                break
                            end
                        end
                    end
                    if better then
                        best, bestKey = {player = player, fruit = fruit, mut = mut, giant = giant}, key
                    end
                end
            end
        end
    end
    return best
end
local function equipBat()
    local character, humanoid = characterParts()
    if not character or not humanoid then
        return nil
    end
    for _, obj in ipairs(character:GetChildren()) do
        if obj:IsA("Tool") and string.find(string.lower(obj.Name), "bat", 1, true) then
            return obj
        end
    end
    local backpack = LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, obj in ipairs(backpack:GetChildren()) do
            if obj:IsA("Tool") and string.find(string.lower(obj.Name), "bat", 1, true) then
                pcall(function ()
                    humanoid:EquipTool(obj)
                end)
                return obj
            end
        end
    end
    return nil
end
local function batSwingRemote()
    local rs = game:GetService("ReplicatedStorage")
    local eggGame = rs:FindFirstChild("EggGame")
    local remotes = eggGame and eggGame:FindFirstChild("Remotes")
    return remotes and remotes:FindFirstChild("BatSwing") or nil
end
local function groundFruitSnapshot()
    local set = {}
    local ground = workspace:FindFirstChild("GroundFruits")
    if ground then
        for _, fruit in ipairs(ground:GetChildren()) do
            set[fruit] = true
            local uid = fruit:GetAttribute("FruitUid")
            if uid ~= nil then
                set["uid:" .. tostring(uid)] = true
            end
        end
    end
    return set
end
local function findDroppedFruit(snapshot, fruit, mut, giant, nearPos)
    local ground = workspace:FindFirstChild("GroundFruits")
    if not ground then
        return nil
    end
    local best, bestDist = nil, 60
    for _, obj in ipairs(ground:GetChildren()) do
        local uid = obj:GetAttribute("FruitUid")
        local isNew = not snapshot[obj] and not (uid ~= nil and snapshot["uid:" .. tostring(uid)])
        if isNew and obj:GetAttribute("Fruit") == fruit and tostring(obj:GetAttribute("Mutation") or "Normal") == mut and (tonumber(obj:GetAttribute("Giant")) or 0) == giant then
            local pos = SphinxObjectPos(obj)
            local dist = pos and nearPos and distXZ(pos, nearPos) or 0
            if dist < bestDist then
                best, bestDist = obj, dist
            end
        end
    end
    return best
end
local function stealReturnBase(token, ctx)
    if not (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit")) then
        return
    end
    ctx.state.status = "Steal: bringing fruit to base"
    if ctx.carry then
        pcall(ctx.carry, token)
    end
    local _, _, root = characterParts()
    local base = (ctx.cfg and ctx.cfg.outside) or Vector3.new(60, 3, 0)
    if LocalPlayer:GetAttribute("CarriedFruit") and root and distXZ(root.Position, base) > 6 then
        giftReturnBase(token, ctx)
    end
end
local function SphinxStealTick(token, ctx)
    if not StealState.Enabled then
        return false
    end
    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
        stealReturnBase(token, ctx)
        return true
    end
    if os.clock() - StealState.LastScan < 0.5 then
        return false
    end
    StealState.LastScan = os.clock()
    local target = scanStealTarget()
    if not target then
        ctx.state.status = "Scanning Steal"
        ctx.state.nextText = nil
        return false
    end
    local player, fruit, mut, giant = target.player, target.fruit, target.mut, target.giant
    local snapshot = groundFruitSnapshot()
    local label = tostring(fruit) .. (mut ~= "Normal" and " (" .. mut .. ")" or "") .. (giant > 0 and " Giant " .. giant .. "%" or "")
    ctx.state.status = "Steal: " .. label .. " - " .. player.Name
    ctx.state.nextText = "BatSwing, grab drop, return base"
    local _, humanoid0 = characterParts()
    local oldSpeed = humanoid0 and humanoid0.WalkSpeed or 16
    local saved, hoverCharacter = {}, nil
    local chaseSpeed = math.clamp(math.max(oldSpeed, 75), 75, 350)
    local deadline, lastSwing, lastMoveTo, resetDone, dropped, lastTargetPos, instantAttempts, nextInstantAt = os.clock() + 45, 0, 0, false, false, nil, 0, 0
    while ctx.tokenValid(token) and StealState.Enabled and os.clock() < deadline do
        if LocalPlayer:GetAttribute("CarriedFruit") then
            break
        end
        local character = player.Parent and player.Character
        local targetRoot = character and character:FindFirstChild("HumanoidRootPart")
        local targetHumanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not targetRoot or not targetHumanoid or targetHumanoid.Health <= 0 then
            dropped = player:GetAttribute("CarriedFruit") ~= fruit
            break
        end
        if player:GetAttribute("CarriedFruit") ~= fruit or tostring(player:GetAttribute("CarriedMutation") or "Normal") ~= mut or (tonumber(player:GetAttribute("CarriedGiant")) or 0) ~= giant then
            dropped = true
            break
        end
        lastTargetPos = targetRoot.Position
        local myCharacter, humanoid, root = characterParts()
        if not myCharacter or not humanoid or not root or humanoid.Health <= 0 then
            break
        end
        equipBat()
        local dist = distXZ(root.Position, targetRoot.Position)
        if StealState.Mode == "Reset" and not resetDone and dist > 30 then
            resetDone = true
            humanoid:MoveTo(root.Position)
            task.wait(1.5)
            local freshCharacter = player.Parent and player.Character
            local freshRoot = freshCharacter and freshCharacter:FindFirstChild("HumanoidRootPart")
            if freshRoot and ctx.tokenValid(token) and StealState.Enabled and player:GetAttribute("CarriedFruit") == fruit then
                ResetTeleportTo(Vector3.new(freshRoot.Position.X - 3, 3, freshRoot.Position.Z))
            end
        end myCharacter, humanoid, root = characterParts()
        if not humanoid or not root then
            break
        end
        dist = distXZ(root.Position, targetRoot.Position)
        if StealState.Mode == "Instant" and dist > (instantAttempts == 0 and 30 or 80) and instantAttempts < 3 and os.clock() >= nextInstantAt then
            instantAttempts = instantAttempts + 1
            local flat = Vector3.new(root.Position.X - targetRoot.Position.X, 0, root.Position.Z - targetRoot.Position.Z)
            local back = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(-1, 0, 0)
            local function standPos()
                local ch = player.Parent and player.Character
                local tr = ch and ch:FindFirstChild("HumanoidRootPart")
                return tr and (tr.Position + back * 2.5) or nil
            end
            InstantTravelTo(standPos(), standPos)
            TravelState.Enabled = TravelState.Method == "Instant"
            ctx.state.status = "Steal: " .. label .. " - " .. player.Name
            nextInstantAt = os.clock() + 2.5
            deadline = math.max(deadline, os.clock() + 20)
            if not ctx.tokenValid(token) or not StealState.Enabled then
                break
            end
            if player:GetAttribute("CarriedFruit") ~= fruit then
                dropped = true
                break
            end myCharacter, humanoid, root = characterParts()
            if not myCharacter or not humanoid or not root then
                break
            end
            local freshCharacter = player.Parent and player.Character
            local freshRoot = freshCharacter and freshCharacter:FindFirstChild("HumanoidRootPart")
            if freshRoot then
                targetRoot = freshRoot
                lastTargetPos = freshRoot.Position
            end
            dist = distXZ(root.Position, targetRoot.Position)
        end
        local targetSpeed = targetHumanoid.WalkSpeed or 16
        chaseSpeed = math.clamp(math.max(oldSpeed, 75, targetSpeed + 30, targetSpeed * 1.35), 75, 350)
        local targetVel = targetRoot.AssemblyLinearVelocity
        local lead = math.clamp(dist / math.max(chaseSpeed, 1), 0, 0.35)
        local aimPos = targetRoot.Position + Vector3.new(targetVel.X, 0, targetVel.Z) * lead
        if StealState.Mode == "Hover" then
            if myCharacter ~= hoverCharacter then
                hoverCharacter = myCharacter
                for _, obj in ipairs(myCharacter:GetDescendants()) do
                    if obj:IsA("BasePart") then
                        if saved[obj] == nil then
                            saved[obj] = obj.CanCollide
                        end
                        obj.CanCollide = false
                    end
                end
            end
            humanoid.WalkSpeed = chaseSpeed
            if os.clock() - lastMoveTo >= 0.1 then
                lastMoveTo = os.clock()
                humanoid:MoveTo(Vector3.new(aimPos.X, 5, aimPos.Z))
            end
            local offset = Vector3.new(aimPos.X - root.Position.X, 0, aimPos.Z - root.Position.Z)
            local direction = offset.Magnitude > 0.1 and offset.Unit or Vector3.zero
            local speed = math.clamp(offset.Magnitude * 3 + targetSpeed, 0, chaseSpeed)
            local vel = root.AssemblyLinearVelocity
            local targetVy = math.clamp((5 - root.Position.Y) * 4, -25, 25)
            root.AssemblyLinearVelocity = Vector3.new(direction.X * speed, vel.Y + (targetVy - vel.Y) * 0.35, direction.Z * speed)
        else
            humanoid.WalkSpeed = chaseSpeed
            if os.clock() - lastMoveTo >= 0.1 then
                lastMoveTo = os.clock()
                humanoid:MoveTo(aimPos)
            end
        end
        if dist <= 7 and os.clock() - lastSwing >= 0.1 then
            lastSwing = os.clock()
            local remote = batSwingRemote()
            if remote then
                pcall(function ()
                    remote:FireServer()
                end)
            end
        end
        task.wait(0.05)
    end
    for obj, canCollide in pairs(saved) do
        if obj.Parent then
            obj.CanCollide = canCollide
        end
    end
    local _, humanoid, root = characterParts()
    if humanoid then
        humanoid.WalkSpeed = oldSpeed
        if root then
            humanoid:MoveTo(root.Position)
        end
    end
    if LocalPlayer:GetAttribute("CarriedFruit") then
        stealReturnBase(token, ctx)
        return true
    end
    if dropped and ctx.tokenValid(token) and StealState.Enabled then
        ctx.state.status = "Steal: grabbing " .. label
        local dropDeadline, droppedFruit = os.clock() + 3, nil
        while os.clock() < dropDeadline and not droppedFruit do
            droppedFruit = findDroppedFruit(snapshot, fruit, mut, giant, lastTargetPos)
            if not droppedFruit then
                task.wait(0.1)
            end
        end
        if droppedFruit then
            local pos = SphinxObjectPos(droppedFruit)
            if pos then
                if StealState.Mode == "Hover" then
                    HoverGlideTo(pos, 5, function ()
                        return ctx.tokenValid(token) and StealState.Enabled
                    end, chaseSpeed, 3)
                elseif StealState.Mode == "Instant" then
                    local grabDeadline = os.clock() + math.clamp(distXZ((select(3, characterParts()) or {Position = pos}).Position, pos) / math.max(chaseSpeed, 1) + 3, 3, 10)
                    while ctx.tokenValid(token) and StealState.Enabled and os.clock() < grabDeadline and droppedFruit.Parent do
                        local freshPos = SphinxObjectPos(droppedFruit)
                        local _, grabHumanoid, grabRoot = characterParts()
                        if not freshPos or not grabHumanoid or not grabRoot or grabHumanoid.Health <= 0 then
                            break
                        end
                        if distXZ(grabRoot.Position, freshPos) <= 3 then
                            break
                        end
                        grabHumanoid.WalkSpeed = chaseSpeed
                        grabHumanoid:MoveTo(freshPos)
                        task.wait(0.05)
                    end
                    local _, stopHumanoid, stopRoot = characterParts()
                    if stopHumanoid then
                        stopHumanoid.WalkSpeed = oldSpeed
                        if stopRoot then
                            stopHumanoid:MoveTo(stopRoot.Position)
                        end
                    end
                else
                    WalkToTarget(pos, token, ctx.tokenValid, 100, 3)
                end
            end
            SphinxInteractObject(droppedFruit, function ()
                return LocalPlayer:GetAttribute("CarriedFruit") ~= nil
            end)
            if LocalPlayer:GetAttribute("CarriedFruit") then
                stealReturnBase(token, ctx)
                return true
            end
        end
    end
    StealState.Blacklist[player] = os.clock() + 15
    return true
end
local function buildStealTab(tab, mutationNames, core, startLoop)
    tab:CreateSection("Auto Steal Fruit")
    tab:CreateToggle(
        {
            Name = "Auto Steal Fruit",
            Desc = "Scan carried fruit, chase player, BatSwing, grab drop, return base",
            Default = false,
            Flag = "CT2StealFruit",
            Callback = function (v)
                StealState.Enabled = v == true
                if core then
                    core.stealFruit = StealState.Enabled
                    if not StealState.Enabled then
                        core.token = (core.token or 0) + 1
                    end
                end
                if startLoop then
                    startLoop()
                end
            end
        }
    )
    local modeElement
    modeElement = tab:CreateDropdown(
        {
            Name = "Mode",
            Desc = "Walk: WalkTo player. Hover: hover Y5. Reset: reset-spawn near player. Instant: teleport to player",
            Options = {"Walk", "Hover", "Reset", "Instant"},
            Default = "Walk",
            Flag = "CT2StealMode",
            Callback = function (v)
                local mode = tostring(v or "Walk")
                StealState.Mode = mode
            end
        }
    )
    tab:CreateSection("Filter")
    tab:CreateDropdown(
        {
            Name = "Rarity",
            Desc = "Empty = all",
            Options = stealRarityOptions(),
            Default = {},
            Multi = true,
            Flag = "CT2StealRarity",
            Callback = function (v)
                StealState.Rarity = type(v) == "table" and v or {}
            end
        }
    )
    local priorityOptions = {"Normal", "Any mutation", "Giant"}
    for _, name in ipairs(mutationNames or {}) do
        priorityOptions[#priorityOptions + 1] = tostring(name)
    end
    tab:CreateDropdown(
        {
            Name = "Priority",
            Desc = "Empty = all. Selection order = priority",
            Options = priorityOptions,
            Default = {},
            Multi = true,
            Flag = "CT2StealPriority",
            Callback = function (v)
                StealState.Priority = type(v) == "table" and v or {}
            end
        }
    )
    tab:CreateInput(
        {
            Name = "Min Giant",
            Desc = "Minimum CarriedGiant %",
            Default = "0",
            Numeric = true,
            Flag = "CT2StealMinGiant",
            Callback = function (v)
                StealState.MinGiant = math.clamp(tonumber(v) or 0, 0, 100000)
            end
        }
    )
end
local function SphinxGiftTick(token, ctx)
    local gift = GiftState.Target
    if gift and not giftValid(gift) then
        gift, GiftState.Target = nil, nil
    end
    if not gift then
        if os.clock() - GiftState.LastScan < 1 then
            return false
        end
        GiftState.LastScan = os.clock()
        gift = scanGift(ctx)
        GiftState.Target = gift
        if not gift then
            ctx.state.status = "Scanning Gift"
            ctx.state.nextText = nil
            return false
        end
    end
    local pos = SphinxObjectPos(gift)
    if not pos then
        GiftState.Target = nil
        return false
    end
    ctx.state.currentGift = gift
    local _, _, root = ctx.parts()
    if not root then
        return false
    end
    local side = root.Position.X < pos.X and -1 or 1
    local stand = Vector3.new(pos.X + side * 4, 3, pos.Z)
    ctx.state.status = "Stealing Gift"
    ctx.state.nextText = "Returning to base"
    if distXZ(root.Position, pos) > ((ctx.cfg and ctx.cfg.promptReach) or 6) then
        ChopTravelTo(stand)
        if not ctx.tokenValid(token) then
            return true
        end
        local _, _, root2 = characterParts()
        if root2 and distXZ(root2.Position, pos) > ((ctx.cfg and ctx.cfg.promptReach) or 6) then
            root2.CFrame = CFrame.new(stand)
            root2.AssemblyLinearVelocity = Vector3.zero
            root2.AssemblyAngularVelocity = Vector3.zero
        end
    end
    ctx.state.status = "Interacting Gift"
    ctx.state.nextText = "Returning to base"
    local startTools = SphinxToolCount()
    local function success()
        return not gift.Parent or (LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit")) or SphinxToolCount() > startTools
    end
    SphinxInteractObject(gift, success)
    if success() then
        GiftState.Count = GiftState.Count + 1
        ctx.state.gifts = GiftState.Count
    else
        GiftState.Blacklist[gift] = os.clock() + 30
    end
    GiftState.Target = nil
    giftReturnBase(token, ctx)
    ctx.state.currentGift = nil
    return true
end
task.spawn(
    function ()
        while true do
            task.wait(0.5)
            local state = SphinxStateRef
            if state and not state.stop and LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
                local anyOn = state.chop or state.choc or state.gift or state.stealFruit or state.train or state.hatch or state.place or state.feed or state.take or state.sell or state.equipBest or state.plant or state.upPen or state.trail or state.buyMount or state.autoMount
                local _,
                _,
                root = characterParts()
                if not anyOn and root and distXZ(root.Position, Vector3.new(60, 3, 0)) > 6 then
                    local tok = state.token
                    giftReturnBase(
                        tok,
                        {
                            state = state,
                            cfg = {outside = Vector3.new(60, 3, 0)},
                            tokenValid = function (t)
                                return SphinxStateRef and SphinxStateRef.token == t and not SphinxStateRef.stop
                            end
                        }
                    )
                end
            end
        end
    end
)
local WatchdogState = {Timeout = 15, Cooldown = {}}
local function watchdogId(obj)
    if not obj then
        return "nil"
    end
    local ok, id = pcall(function ()
        return obj:GetDebugId()
    end)
    if ok and id then
        return tostring(id)
    end
    return tostring(obj)
end
local function watchdogSignature(state, key)
    local parts = {
        tostring(state.status),
        tostring(state.nextText),
        tostring(state.fruits),
        tostring(state.fed),
        tostring(state.taken),
        tostring(state.hatched),
        tostring(state.sold),
        tostring(state.pops),
        tostring(state.gifts)
    }
    local character, humanoid, root = characterParts()
    parts[#parts + 1] = watchdogId(character)
    if root then
        parts[#parts + 1] = math.floor(root.Position.X / 2) .. "," .. math.floor(root.Position.Y / 2) .. "," .. math.floor(root.Position.Z / 2)
    end
    if humanoid then
        parts[#parts + 1] = tostring(math.floor(humanoid.Health))
    end
    parts[#parts + 1] = tostring(LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit"))
    parts[#parts + 1] = tostring(SphinxToolCount())
    if key == "chop" or key == "choc" or key == "snowball" then
        local tree = state.currentTree or EventState.Target or SnowballState.Target
        if tree then
            parts[#parts + 1] = watchdogId(tree) .. ":" .. tostring(tree.Parent ~= nil) .. ":" .. tostring(SphinxSafeAttr(tree, "State")) .. ":" .. tostring(SphinxSafeAttr(tree, "Health"))
        end
    end
    if key == "gift" then
        local gift = state.currentGift or GiftState.Target
        if gift then
            parts[#parts + 1] = watchdogId(gift) .. ":" .. tostring(gift.Parent ~= nil)
        end
    end
    return table.concat(parts, "|")
end
local function SphinxWrapWatchdog(features, state)
    for _, feature in ipairs(features) do
        if type(feature.tick) == "function" and not feature.watchdog then
            feature.watchdog = true
            local original = feature.tick
            local key = tostring(feature.key or feature.field or "feature")
            feature.tick = function (token)
                if WatchdogState.Cooldown[key] and os.clock() < WatchdogState.Cooldown[key] then
                    return false
                end
                local done, result, err = false, nil, nil
                task.spawn(function ()
                    local ok, res = pcall(original, token)
                    if ok then
                        result = res
                    else
                        err = res
                    end
                    done = true
                end)
                local lastSignature = watchdogSignature(state, key)
                local lastProgress, lastCheck, travelSince = os.clock(), os.clock(), nil
                while not done do
                    task.wait(0.1)
                    if done then
                        break
                    end
                    local now = os.clock()
                    if now - lastCheck >= 0.25 then
                        lastCheck = now
                        local signature = watchdogSignature(state, key)
                        if signature ~= lastSignature then
                            lastSignature, lastProgress = signature, now
                        end
                    end
                    if ResetTeleport.Active or TravelState.Busy then
                        if not travelSince then
                            travelSince = now
                        end
                        if now - travelSince < 25 then
                            lastProgress = now
                        end
                    else
                        travelSince = nil
                    end
                    if now - lastProgress >= WatchdogState.Timeout then
                        state.status = "Timeout 15s: " .. key .. " restarting"
                        if state.token == token then
                            state.token = state.token + 1
                        end
                        local waitUntil = now + 3
                        while not done and os.clock() < waitUntil do
                            task.wait(0.1)
                        end
                        if not done then
                            WatchdogState.Cooldown[key] = os.clock() + 5
                        end
                        return true
                    end
                end
                if err then
                    error(err, 0)
                end
                return result
            end
        end
    end
end

-- ============================================================
-- Adapter: kode inti ngomong pakai API lama (Lib / Window / Tab
-- dengan CreateToggle, CreateDropdown, dst), di sini diterjemahkan
-- ke LouisHubUI (TabGroup > Tab > Section > element).
-- ============================================================
local function MakeLouisShim()
    local Lib = {Flags = {}, Destroyed = false}
    TrackerState.AutoHopLib = Lib
    local Window = nil
    local Group = nil
    local WindowShim = {}

    local TabInfo = {
        ["Info"] = {Title = "Info", TitleID = "Info", Icon = "info", Acc = "Status", AccID = "Status"},
        ["Chop and Fruits"] = {Title = "Chop", TitleID = "Tebang", Icon = "axe", Acc = "AutoChop", AccID = "AutoChop"},
        ["Training"] = {Title = "Training", TitleID = "Latihan", Icon = "dumbbell", Acc = "AutoTrain", AccID = "AutoTrain"},
        ["Feeding"] = {Title = "Feeding", TitleID = "Kasih Makan", Icon = "apple", Acc = "AutoFeed", AccID = "AutoFeed"},
        ["Eggs"] = {Title = "Eggs", TitleID = "Telur", Icon = "egg", Acc = "AutoTake", AccID = "AutoTake"},
        ["Shop"] = {Title = "Shop", TitleID = "Toko", Icon = "shopping-cart", Acc = "Trail", AccID = "Trail"},
        ["Settings"] = {Title = "Misc", TitleID = "Lainnya", Icon = "sliders-horizontal", Acc = "Safety", AccID = "Keamanan"},
        ["Webhook"] = {Title = "Webhook", TitleID = "Webhook", Icon = "webhook", Acc = "Webhook", AccID = "Webhook"},
        ["Tracker"] = {Title = "Tracker", TitleID = "Pelacak", Icon = "radar", Acc = "Tracker", AccID = "Pelacak"},
        ["Steal"] = {Title = "Steal", TitleID = "Curi", Icon = "swords", Acc = "Auto Steal Fruit", AccID = "Curi Buah Otomatis"},
        ["Event"] = {Title = "Event", TitleID = "Event", Icon = "candy", Acc = "Auto Chop Chocolate", AccID = "Tebang Cokelat Otomatis"},
        ["Experiment"] = {Title = "Experiment", TitleID = "Eksperimen", Icon = "flask-conical", Acc = "Fast Swing", AccID = "Ayunan Cepat"},
        ["Extra"] = {Title = "Extra", TitleID = "Ekstra", Icon = "sparkles", Acc = "ESP", AccID = "ESP"},
    }
    local SectionInfo = {
        ["Zones (live)"] = {"Zones", "Zona"},
        ["Mutations to hunt"] = {"Mutations", "Mutasi"},
        ["Fallen fruits"] = {"Fallen Fruits", "Buah Jatuh"},
        ["Plant a Fruit"] = {"Plant", "Tanam"},
        ["Auto Sell"] = {"Auto Sell", "Jual Otomatis"},
        ["Info Eggs"] = {"Info Eggs", "Info Telur"},
        ["Pen"] = {"Pen", "Kandang"},
        ["Webhook"] = {"Webhook", "Webhook"},
        ["Tracker"] = {"Tracker", "Pelacak"},
        ["Filter"] = {"Filter", "Filter"},
        ["Auto Steal Fruit"] = {"Auto Steal Fruit", "Curi Buah Otomatis"},
        ["List"] = {"List", "Daftar"},
        ["Auto Chop Chocolate"] = {"Auto Chop Chocolate", "Tebang Cokelat Otomatis"},
        ["Auto Gift"] = {"Auto Gift", "Hadiah Otomatis"},
        ["Snowball"] = {"Snowball", "Bola Salju"},
        ["Training"] = {"Training", "Latihan"},
        ["Fast Swing"] = {"Fast Swing", "Ayunan Cepat"},
        ["ESP"] = {"ESP", "ESP"},
        ["Alerts"] = {"Alerts", "Peringatan"},
        ["World"] = {"World", "Dunia"},
        ["Rewards"] = {"Rewards", "Hadiah"},
        ["Equip"] = {"Equip", "Perlengkapan"},
        ["Go To"] = {"Go To", "Pergi Ke"},
        ["Server"] = {"Server", "Server"},
        ["Info"] = {"Info", "Info"},
        ["Performance"] = {"Performance", "Performa"},
        ["Player"] = {"Player", "Pemain"},
        ["Safety"] = {"Safety", "Keamanan"},
        ["Trail"] = {"Trail", "Trail"},
        ["Mount"] = {"Mount", "Tunggangan"},
    }
    local TriggerInfo = {["AutoBuy Mount"] = {"Mount", "Tunggangan"}}

    local function safeIndex(obj, key)
        if obj == nil then
            return nil
        end
        local ok, res = pcall(function()
            return obj[key]
        end)
        if ok then
            return res
        end
        return nil
    end
    local function keyCode(name)
        if type(name) ~= "string" then
            return nil
        end
        local ok, res = pcall(function()
            return Enum.KeyCode[name]
        end)
        if ok then
            return res
        end
        return nil
    end
    local function unwrap(v)
        if type(v) == "table" then
            if v[1] ~= nil then
                return v[1]
            end
            if v.Value ~= nil then
                return v.Value
            end
            if v.value ~= nil then
                return v.value
            end
            if v.Name ~= nil then
                return v.Name
            end
            if v.name ~= nil then
                return v.name
            end
            if v.Title ~= nil then
                return v.Title
            end
            if v.title ~= nil then
                return v.title
            end
        end
        return v
    end
    local function notify(title, content, kind, duration)
        pcall(function()
            local titleEN = uiTextEN(title or "Louis Hub")
            local contentEN = uiTextEN(content or "")
            local titleID, contentID = uiTextID(titleEN), uiTextID(contentEN)
            Library:Notify({
                Title = titleEN,
                TitleID = titleID,
                Content = contentEN,
                ContentID = contentID,
                Duration = duration or 3,
                Type = kind == "error" and "Error" or kind == "warning" and "Warning" or kind == "success" and "Success" or "Info",
            })
        end)
    end
    local function setMenuKey(key)
        local name = unwrap(key)
        if typeof(name) == "EnumItem" then
            name = name.Name
        end
        name = tostring(name or "RightControl")
        local kc = keyCode(name)
        if not kc then
            return
        end
        Lib.MenuKey = name
        if Window then
            Window.ToggleKey = kc
        end
    end
    function Lib.SetTheme()
    end
    function Lib.MainCredit()
    end
    function Lib.SetScriptName()
    end
    function Lib.Fleet()
    end
    function Lib.Notify(_, opts)
        if type(opts) == "table" then
            notify(opts.Title or "Louis Hub", opts.Content or opts.Desc or "", opts.Type, opts.Duration or 3)
        end
    end
    function Lib.SetKeybind(_, key)
        setMenuKey(key)
    end
    function WindowShim.SetKeybind(_, key)
        setMenuKey(key)
    end
    function WindowShim.Destroy()
        Lib.Destroyed = true
        pcall(function()
            Library:Destroy()
        end)
    end

    local function ensureSection(tab, title, titleID)
        if tab._section and tab._sectionTitle == title then
            return tab._section
        end
        local section = tab._tab:CreateSection({
            Name = title,
            NameID = titleID or title,
        })
        tab._section = section
        tab._sectionTitle = title
        return section
    end
    local function currentSection(tab, elementName)
        local trig = elementName and TriggerInfo[elementName]
        if trig then
            return ensureSection(tab, trig[1], trig[2])
        end
        if tab._section then
            return tab._section
        end
        local info = TabInfo[tab._name]
        if info then
            return ensureSection(tab, info.Acc, info.AccID)
        end
        return ensureSection(tab, tab._name or "Main")
    end
    -- English is canonical; every element gets its Indonesian pair here,
    -- and known Indonesian text from the core is flipped back to English.
    local TextID = {
        ["0 = off"] = "0 = mati",
        ["Add Priority"] = "Tambah Priority",
        ["Add another priority dropdown below"] = "Tambah dropdown priority lain di bawah",
        ["Add session counters to every embed"] = "Tambah counter sesi ke semua embed",
        ["Add your Roblox name to every embed"] = "Tambah nama Roblox kamu ke semua embed",
        ["Alert Min Mutation"] = "Min Mutasi Peringatan",
        ["Also notify normal fruits with no mutation"] = "Juga notifikasi buah normal tanpa mutasi",
        ["Apply"] = "Terapkan",
        ["Auto Axe"] = "Axe Otomatis",
        ["Auto Claim"] = "Claim Otomatis",
        ["Auto Codes"] = "Codes Otomatis",
        ["Auto Garden"] = "Garden Otomatis",
        ["Auto Hop"] = "Auto Hop",
        ["Auto Hop To Best"] = "Auto Hop ke Terbaik",
        ["Auto Sell Fruit"] = "Jual Buah Otomatis",
        ["Auto Steal Fruit"] = "Curi Buah Otomatis",
        ["Auto Upgrade Training"] = "Upgrade Training Otomatis",
        ["Auto steal carried fruit"] = "Curi buah yang dibawa otomatis",
        ["Backpack fruits with these mutations are sold. Empty = nothing is sold"] = "Buah backpack dengan mutasi ini dijual. Kosong = tidak ada yang dijual",
        ["Best Axe"] = "Axe Terbaik",
        ["Best Mount"] = "Mount Terbaik",
        ["Best Trail"] = "Trail Terbaik",
        ["Best first"] = "Terbaik dulu",
        ["Best pets by income are never sold"] = "Pet terbaik berdasarkan income tidak pernah dijual",
        ["Black Screen"] = "Layar Hitam",
        ["Buy next axe with Time Points"] = "Beli axe berikutnya pakai Time Points",
        ["Carry speed while hovering back to base"] = "Carry speed pas hover balik base",
        ["Chop"] = "Tebang",
        ["Claimed"] = "Terclaim",
        ["Color bar on the Discord embed"] = "Bar warna di embed Discord",
        ["Cooldown"] = "Cooldown",
        ["Copy Job ID"] = "Salin Job ID",
        ["Discord user ID or role ID for Ping Mode"] = "ID user atau role Discord buat Ping Mode",
        ["Discord webhook URL, saved in your LouisHub config"] = "URL webhook Discord, tersimpan di config LouisHub kamu",
        ["Discord webhook notifications"] = "Notifikasi webhook Discord",
        ["Doing"] = "Sedang Dilakukan",
        ["ESP, claim, world, server"] = "ESP, claim, dunia, server",
        ["Egg hatched"] = "Telur menetas",
        ["Eggs"] = "Telur",
        ["Embed Color"] = "Warna Embed",
        ["Empty = all"] = "Kosong = semua",
        ["Empty = all. Selection order = priority"] = "Kosong = semua. Urutan pilihan = prioritas",
        ["Enabled"] = "Aktif",
        ["Equip Now"] = "Equip Sekarang",
        ["Event"] = "Event",
        ["Event farming"] = "Farming event",
        ["Experiment"] = "Eksperimen",
        ["Experimental features"] = "Fitur eksperimen",
        ["Extra"] = "Ekstra",
        ["FPS Limit"] = "Batas FPS",
        ["Feeding"] = "Kasih Makan",
        ["Fire TrainUpgrade every 1s"] = "Fire TrainUpgrade tiap 1 detik",
        ["Fires per cooldown window"] = "Fire per window cooldown",
        ["Flying: return like now"] = "Flying: balik seperti sekarang",
        ["Fruit ESP"] = "ESP Buah",
        ["Fruit fed to an egg"] = "Buah dikasih ke telur",
        ["Fruit obtained matching the Mutation filter"] = "Buah didapat sesuai filter Mutasi",
        ["Full Bright"] = "Full Bright",
        ["Garden, Moon and Snowman only run while AutoChop is off"] = "Garden, Moon dan Snowman cuma jalan pas AutoChop mati",
        ["Get Fruit If Have Mutation"] = "Ambil Buah Kalau Ada Mutasi",
        ["Giant only counts as wanted or priority at this size or above. 0 = any Giant"] = "Giant cuma dihitung wanted atau priority di ukuran ini ke atas. 0 = Giant berapa pun",
        ["Glow: Glow only. Glow > Snow: Glow first. Snow: Snow only. Snow > Glow: Snow first. All Snowy: any Snowy attribute"] = "Glow: Glow saja. Glow > Snow: Glow dulu. Snow: Snow saja. Snow > Glow: Snow dulu. All Snowy: atribut Snowy apa pun",
        ["Go"] = "Pergi",
        ["Hatch Timers"] = "Timer Menetas",
        ["Hide Decoration"] = "Sembunyikan Dekorasi",
        ["Hide decorations for better performance"] = "Sembunyiin dekorasi biar ringan",
        ["Hide Mutation Effects"] = "Sembunyikan Efek Mutasi",
        ["Hide Other Pets"] = "Sembunyikan Pet Lain",
        ["Hop If No Wanted Fruit"] = "Hop Kalau Tidak Ada Buah Wanted",
        ["Hop Now"] = "Hop Sekarang",
        ["Hop Pick"] = "Pilih Hop",
        ["Hop Timeout"] = "Timeout Hop",
        ["Hop to the best target, take it automatically, then move to the next target. AutoChop, Auto Steal and Event turn off automatically"] = "Hop ke target terbaik, auto ambil, lanjut target berikutnya. AutoChop, Auto Steal, Event otomatis mati",
        ["Hover carry speed"] = "Carry speed hover",
        ["How many tracker servers to scan. Higher finds more targets but is heavier"] = "Berapa server tracker yang di-scan. Makin tinggi makin banyak target tapi makin berat",
        ["In Pen"] = "Di Kandang",
        ["Include Player"] = "Sertakan Pemain",
        ["Include Stats"] = "Sertakan Statistik",
        ["Info"] = "Info",
        ["Jumppower"] = "Jumppower",
        ["Keep Best"] = "Simpan Terbaik",
        ["Keep Giant"] = "Simpan Giant",
        ["Keep Mutated"] = "Simpan Mutasi",
        ["Premium only"] = "Khusus Premium",
        ["Premium only 🔒"] = "Khusus Premium 🔒",
        ["Limit"] = "Batas",
        ["List Mutation"] = "Daftar Mutasi",
        ["Live"] = "Live",
        ["Live tracker updates"] = "Update tracker live",
        ["Low Graphics"] = "Grafik Rendah",
        ["Max Rarity"] = "Rarity Maks",
        ["Max Zone"] = "Zone Maks",
        ["Max Zoom"] = "Zoom Maks",
        ["Menu key"] = "Tombol Menu",
        ["Min Giant"] = "Giant Min",
        ["Min Giant %"] = "Giant Min %",
        ["Min Mutation"] = "Mutasi Min",
        ["Minimum CarriedGiant %"] = "Minimum CarriedGiant %",
        ["Minimum Giant %"] = "Minimum Giant %",
        ["Minimum Giant % to notify, 0 = no minimum"] = "Minimum Giant % buat notifikasi, 0 = tanpa minimum",
        ["Minimum seconds between webhook sends"] = "Minimum detik antar kirim webhook",
        ["Minutes between session notifications"] = "Menit antar notifikasi sesi",
        ["Minutes. 90s = seconds, 2h = hours"] = "Menit. 90s = detik, 2h = jam",
        ["Misc"] = "Lainnya",
        ["Mode"] = "Mode",
        ["Modify: fruit return speed follows the Speed input below (150). Normal: fruit return speed follows your WalkSpeed"] = "Modify: speed balik buah ikut input Speed di bawah (150). Normal: speed balik buah ikut WalkSpeed kamu",
        ["Mutated tree started chopping, matching the Mutation filter"] = "Pohon mutasi mulai ditebang, sesuai filter Mutasi",
        ["Mutation"] = "Mutasi",
        ["Mutation Only"] = "Mutasi Saja",
        ["Name shown on Discord messages. Empty = Louis Hub User"] = "Nama yang tampil di pesan Discord. Kosong = Louis Hub User",
        ["Next Upgrades"] = "Upgrade Berikutnya",
        ["No Effects"] = "Tanpa Efek",
        ["Notify Feed"] = "Notifikasi Kasih Makan",
        ["Notify Fruit"] = "Notifikasi Buah",
        ["Notify Hatch"] = "Notifikasi Menetas",
        ["Notify Normal Fruit"] = "Notifikasi Buah Normal",
        ["Notify Sell"] = "Notifikasi Jual",
        ["Notify Session"] = "Notifikasi Sesi",
        ["Notify Tree"] = "Notifikasi Pohon",
        ["On: only trees and fallen fruits matching Wanted mutations or the Priority list are chopped or taken, up to your max zone. Other trees are left standing"] = "On: cuma pohon dan buah jatuh sesuai mutasi Wanted atau daftar Priority yang ditebang atau diambil, sampai zone maks kamu. Pohon lain dibiarkan",
        ["On: sells backpack fruits matching List Mutation"] = "On: jual buah backpack sesuai Daftar Mutasi",
        ["On: small fallen fruits are only taken if they have a mutation. Off: only fruits pure from your zone are taken"] = "On: buah jatuh kecil cuma diambil kalau ada mutasi. Off: cuma buah murni dari zone kamu yang diambil",
        ["On: waits until every Zone and Trees folder is rendered, checks wanted trees up to your max zone and wanted fallen fruits, hops server if none. Needs AutoChop on"] = "On: tunggu semua Zone dan folder Trees render, cek pohon wanted sampai zone maks dan buah jatuh wanted, hop server kalau tidak ada. Butuh AutoChop nyala",
        ["Only notify for these mutations. Empty = any mutation or Giant"] = "Cuma notifikasi mutasi ini. Kosong = mutasi apa pun atau Giant",
        ["Periodic session stats"] = "Statistik sesi berkala",
        ["Pet sold"] = "Pet terjual",
        ["Ping ID"] = "ID Ping",
        ["Ping Mode"] = "Mode Ping",
        ["Place"] = "Tempat",
        ["Player ESP"] = "ESP Pemain",
        ["Player Info"] = "Info Pemain",
        ["Priority"] = "Priority",
        ["Priority Snowy"] = "Priority Snowy",
        ["Pull tracker data once"] = "Ambil data tracker sekali",
        ["Rapid Swing"] = "Ayunan Cepat",
        ["Rare Fruit Alert"] = "Peringatan Buah Langka",
        ["Rarity"] = "Rarity",
        ["Refresh Now"] = "Refresh Sekarang",
        ["Rejoin After"] = "Rejoin Setelah",
        ["Rejoins the same server after Time Rejoin"] = "Rejoin server yang sama setelah Time Rejoin",
        ["Reset: reset-spawn at target. Walk: lane Z0 then hover Y5. Instant: Premium only"] = "Reset: reset-spawn di target. Walk: lane Z0 lalu hover Y5. Instant khusus Premium",
        ["Reset: reset-spawn at target. Walk: lane Z0 then hover Y5. Instant: teleport to player"] = "Reset: reset-spawn di target. Walk: lane Z0 lalu hover Y5. Instant: teleport ke pemain",
        ["Rewards"] = "Hadiah",
        ["Scan carried fruit, chase player, BatSwing, grab drop, return base"] = "Scan buah yang dibawa, kejar pemain, BatSwing, ambil drop, balik base",
        ["Seconds waiting all zones render before checking anyway. 0 = wait forever"] = "Detik menunggu semua zone render sebelum tetap cek. 0 = tunggu selamanya",
        ["Sell At"] = "Jual Saat",
        ["Sell Now"] = "Jual Sekarang",
        ["Sell bag pets up to this rarity. Auto Sell toggle is in Eggs tab"] = "Jual pet bag sampai rarity ini. Toggle Auto Sell ada di tab Telur",
        ["Sell when this many pets are ready"] = "Jual saat pet siap sebanyak ini",
        ["Send Discord webhook notifications"] = "Kirim notifikasi webhook Discord",
        ["Send Session Now"] = "Kirim Sesi Sekarang",
        ["Send a test embed now, even if Enabled is off"] = "Kirim embed tes sekarang, walau Aktif mati",
        ["Send current session stats now"] = "Kirim statistik sesi sekarang",
        ["Server Info"] = "Info Server",
        ["Server Limit"] = "Batas Server",
        ["Session Every"] = "Sesi Tiap",
        ["Shop"] = "Toko",
        ["Show"] = "Tampilkan",
        ["Small Pets"] = "Pet Kecil",
        ["Sold"] = "Terjual",
        ["Speed"] = "Speed",
        ["Steal"] = "Curi",
        ["Steal Mode"] = "Mode Curi",
        ["Stop Go"] = "Berhenti Pergi",
        ["Swing cooldown"] = "Cooldown ayunan",
        ["Tags"] = "Tags",
        ["Taken before lower priorities, other wanted mutations and normal targets. None = off"] = "Diambil sebelum priority lebih rendah, mutasi wanted lain dan target normal. None = mati",
        ["Target Line"] = "Garis Target",
        ["Test Webhook"] = "Tes Webhook",
        ["Time Rejoin"] = "Waktu Rejoin",
        ["To Sell"] = "Untuk Dijual",
        ["Tracker"] = "Pelacak",
        ["Tracker is Premium only"] = "Tracker cuma buat Premium",
        ["Training"] = "Latihan",
        ["Travel Method"] = "Metode Travel",
        ["Tree ESP"] = "ESP Pohon",
        ["Type"] = "Tipe",
        ["Type here..."] = "Ketik di sini...",
        ["Unlock or upgrade garden with Time Points"] = "Buka atau upgrade garden pakai Time Points",
        ["Walk: WalkTo player. Hover: hover Y5. Reset: reset-spawn near player. Instant: Premium only"] = "Walk: WalkTo pemain. Hover: hover Y5. Reset: reset-spawn dekat pemain. Instant khusus Premium",
        ["Walk: WalkTo player. Hover: hover Y5. Reset: reset-spawn near player. Instant: teleport to player"] = "Walk: WalkTo pemain. Hover: hover Y5. Reset: reset-spawn dekat pemain. Instant: teleport ke pemain",
        ["WalkSpeed while bringing the fruit back to base"] = "WalkSpeed pas bawa buah balik ke base",
        ["Walkspeed"] = "Walkspeed",
        ["Warning"] = "Peringatan",
        ["Webhook"] = "Webhook",
        ["Webhook URL"] = "URL Webhook",
        ["Webhook Username"] = "Username Webhook",
        ["Who gets pinged on every notification"] = "Siapa yang di-ping di semua notifikasi",
        ["Zone"] = "Zona",
        ["Auto Hop only takes targets up to this zone"] = "Auto Hop cuma ambil target sampai zone ini",
        ["Status"] = "Status",
        ["Next"] = "Berikutnya",
    }
    local TextEN = {
        ["Tracker cuma buat Premium"] = "Tracker is Premium only",
        ["Empty = all. Urutan pilihan = prioritas"] = "Empty = all. Selection order = priority",
        ["Reset: reset-spawn at target. Walk: lane Z0 then hover Y5. Instant khusus Premium"] = "Reset: reset-spawn at target. Walk: lane Z0 then hover Y5. Instant: Premium only",
        ["Walk: WalkTo player. Hover: hover Y5. Reset: reset-spawn near player. Instant khusus Premium"] = "Walk: WalkTo player. Hover: hover Y5. Reset: reset-spawn near player. Instant: Premium only",
        ["Carry speed pas hover balik base"] = "Carry speed while hovering back to base",
        ["Sembunyiin dekorasi biar ringan"] = "Hide decorations for better performance",
    }
    for english, indonesian in pairs(TextID) do
        if TextEN[indonesian] == nil then
            TextEN[indonesian] = english
        end
    end
    local function localizePairText(text)
        text = tostring(text or "")
        if TextEN[text] then
            return TextEN[text], text
        end
        if TextID[text] then
            return text, TextID[text]
        end
        local english = string.gsub(text, "khusus Premium", "Premium only")
        english = string.gsub(english, "Urutan pilihan = prioritas", "Selection order = priority")
        if english ~= text then
            return english, text
        end
        return text, uiTextID(text)
    end
    local function localizeOpts(opts)
        if type(opts) ~= "table" then
            return opts
        end
        for _, field in ipairs({"Name", "Title", "Description", "Content", "Caption", "Tooltip", "Placeholder"}) do
            if type(opts[field]) == "string" and opts[field] ~= "" then
                local english, indonesian = localizePairText(opts[field])
                opts[field] = english
                if opts[field .. "ID"] == nil then
                    opts[field .. "ID"] = indonesian
                end
            end
        end
        return opts
    end
    local function createElement(tab, elementName, method, opts)
        opts = localizeOpts(opts or {})
        local section = currentSection(tab, elementName)
        local fn = safeIndex(section, method)
        if type(fn) ~= "function" then
            return nil
        end
        local ok, res = pcall(fn, section, opts)
        if ok then
            return res
        end
        warn("[LouisHub] element failed: " .. tostring(method) .. " " .. tostring(opts and opts.Name))
        return nil
    end
    local function wrapCallback(orig, normalize)
        local state = {count = 0, value = nil}
        local function fire(v)
            local nv = normalize(v)
            state.count = state.count + 1
            state.value = nv
            if orig then
                local ok, err = pcall(orig, nv)
                if not ok then
                    warn("[LouisHub] " .. tostring(err))
                end
            end
        end
        return fire, state
    end
    local function registerFlag(flag, element, fire, state, defaultValue)
        if not flag then
            return
        end
        local wrapper = {Value = defaultValue, Element = element}
        function wrapper.Set(self, value)
            local before = state and state.count or 0
            if element then
                local fn = safeIndex(element, "Set")
                if type(fn) == "function" then
                    pcall(fn, element, value)
                end
                pcall(function()
                    if element.Value ~= nil then
                        element.Value = value
                    end
                end)
            end
            self.Value = value
            if fire and state and state.count == before then
                fire(value)
            end
        end
        function wrapper.Get(self)
            return self.Value
        end
        Lib.Flags[flag] = wrapper
    end
    local function normalizeToggle(v)
        return unwrap(v) == true
    end
    local function normalizeSingle(v)
        return unwrap(v)
    end
    local function normalizeMulti(v)
        if type(v) ~= "table" then
            if v == nil then
                return {}
            end
            return {v}
        end
        if #v > 0 then
            return v
        end
        local out = {}
        for k, val in pairs(v) do
            if val == true and type(k) == "string" then
                out[#out + 1] = k
            elseif type(val) == "string" then
                out[#out + 1] = val
            end
        end
        return out
    end
    local function normalizeSlider(v)
        local n = tonumber(unwrap(v))
        if n == nil then
            return unwrap(v)
        end
        return n
    end
    local function normalizeInput(v)
        local u = unwrap(v)
        if u == nil then
            return ""
        end
        return tostring(u)
    end
    local function normalizeKeybind(v)
        local u = unwrap(v)
        if typeof(u) == "EnumItem" then
            return u.Name
        end
        if u == nil then
            return "RightControl"
        end
        return tostring(u)
    end

    local TabMethods = {}
    function TabMethods.CreateSection(tab, name)
        local info = SectionInfo[name]
        if info then
            ensureSection(tab, info[1], info[2])
        else
            ensureSection(tab, tostring(name or "Section"))
        end
    end
    function TabMethods.CreateLabel(tab, opts)
        opts = opts or {}
        local title = tostring(opts.Name or opts.Title or "Info")
        local update = opts.Update
        local function readText()
            if type(update) == "function" then
                local ok, res = pcall(update)
                if ok and res ~= nil then
                    return tostring(res)
                end
            end
            if opts.Desc ~= nil then
                return tostring(opts.Desc)
            end
            if opts.Default ~= nil then
                return tostring(opts.Default)
            end
            return ""
        end
        local function content()
            local text = readText()
            if title == "Doing" and SphinxStateRef and SphinxStateRef.nextText and SphinxStateRef.nextText ~= "" then
                text = text .. "\nNext: " .. tostring(SphinxStateRef.nextText)
            end
            return text
        end
        local titleEN, titleID = localizePairText(title)
        local contentEN = uiTextEN(content())
        local element = createElement(tab, title, "CreateParagraph", {
            Title = titleEN,
            TitleID = titleID,
            Content = contentEN,
            ContentID = uiTextID(contentEN),
            Height = title == "Doing" and 72 or 64,
        })
        if element and type(update) == "function" then
            local rate = tonumber(opts.UpdateRate) or 1
            task.spawn(function()
                local last = nil
                while not Lib.Destroyed do
                    local now = uiTextEN(content())
                    if now ~= last then
                        last = now
                        pcall(function()
                            element:SetContent(now, uiTextID(now))
                        end)
                    end
                    task.wait(rate)
                end
            end)
        end
        return element
    end
    function TabMethods.CreateButton(tab, opts)
        opts = opts or {}
        local fire = wrapCallback(opts.Callback, function(v)
            return v
        end)
        return createElement(tab, opts.Name, "CreateButton", {
            Name = tostring(opts.Name or opts.Title or "Button"),
            Description = opts.Desc,
            Icon = Icon(opts.Icon),
            Callback = function()
                fire(true)
            end,
        })
    end
    function TabMethods.CreateTrackerRow(tab, opts)
        opts = opts or {}
        local fire = wrapCallback(opts.Callback, function(v)
            return v
        end)
        local element = createElement(tab, opts.Name, "CreateButton", {
            Name = tostring(opts.Name or "Tracker"),
            Description = opts.Desc or "",
            Icon = Icon(opts.IconName or "cherry"),
            Callback = function()
                fire(true)
            end,
        })
        if element then
            -- trackerSetRow manggil SetDesc, LouisHubUI namanya SetDescription
            element.SetDesc = function(self, text, textID)
                return self:SetDescription(text, textID)
            end
        end
        return element
    end
    function TabMethods.CreateToggle(tab, opts)
        opts = opts or {}
        local fire, state = wrapCallback(opts.Callback, normalizeToggle)
        local element
        local function guardedFire(v)
            local cur = element and safeIndex(element, "Get")
            if type(cur) == "function" then
                local ok, val = pcall(cur, element)
                if ok and val ~= nil and (val == true) ~= (v == true) then
                    return
                end
            end
            fire(v)
        end
        element = createElement(tab, opts.Name, "CreateToggle", {
            Name = tostring(opts.Name or opts.Title or "Toggle"),
            Description = opts.Desc,
            Default = opts.Default == true,
            Flag = opts.Flag,
            Callback = guardedFire,
        })
        registerFlag(opts.Flag, element, fire, state, opts.Default == true)
        if state.count == 0 then
            fire(opts.Default == true)
        end
        return element
    end
    function TabMethods.CreateSlider(tab, opts)
        opts = opts or {}
        local fire, state = wrapCallback(opts.Callback, normalizeSlider)
        local default = tonumber(opts.Default) or tonumber(opts.Min) or 0
        local element = createElement(tab, opts.Name, "CreateSlider", {
            Name = tostring(opts.Name or opts.Title or "Slider"),
            Description = opts.Desc,
            Tooltip = opts.Desc,
            Min = tonumber(opts.Min) or 0,
            Max = tonumber(opts.Max) or 100,
            Increment = tonumber(opts.Step) or 1,
            Default = default,
            Suffix = opts.Suffix,
            Flag = opts.Flag,
            Callback = fire,
        })
        registerFlag(opts.Flag, element, fire, state, default)
        if state.count == 0 then
            fire(default)
        end
        return element
    end
    function TabMethods.CreateDropdown(tab, opts)
        opts = opts or {}
        local options = {}
        if type(opts.Options) == "table" then
            for _, v in ipairs(opts.Options) do
                if v ~= nil then
                    options[#options + 1] = tostring(v)
                end
            end
        end
        local multi = opts.Multi == true
        local fire, state = wrapCallback(opts.Callback, multi and normalizeMulti or normalizeSingle)
        local default = opts.Default
        if multi then
            if type(default) ~= "table" then
                default = default ~= nil and {tostring(default)} or {}
            end
        elseif default == nil then
            default = options[1]
        end
        local element = createElement(tab, opts.Name, multi and "CreateMultiDropdown" or "CreateDropdown", {
            Name = tostring(opts.Name or opts.Title or "Dropdown"),
            Description = opts.Desc,
            Tooltip = opts.Desc,
            Options = options,
            Default = default,
            Flag = opts.Flag,
            Callback = fire,
        })
        registerFlag(opts.Flag, element, fire, state, default)
        if state.count == 0 then
            fire(default)
        end
        return element
    end
    function TabMethods.CreateInput(tab, opts)
        opts = opts or {}
        local fire, state = wrapCallback(opts.Callback, normalizeInput)
        local default = opts.Default ~= nil and tostring(opts.Default) or ""
        local element = createElement(tab, opts.Name, "CreateInput", {
            Name = tostring(opts.Name or opts.Title or "Input"),
            Description = opts.Desc,
            Placeholder = opts.Placeholder or (default ~= "" and default or "Type here..."),
            Default = default,
            Flag = opts.Flag,
            Numeric = opts.Numeric == true,
            Live = opts.Live == true,
            Callback = fire,
        })
        registerFlag(opts.Flag, element, fire, state, default)
        if state.count == 0 then
            fire(default)
        end
        if opts.Name == "Hover carry speed" then
            local speedFire, speedState = wrapCallback(function(value)
                local speed = tonumber(value)
                if speed then
                    HoverSpeed.Value = math.clamp(speed, 10, 500)
                end
            end, normalizeInput)
            local speedElement = createElement(tab, nil, "CreateInput", {
                Name = "Hover carry speed",
                Description = "Carry speed while hovering back to base",
                Placeholder = "150",
                Default = "150",
                Flag = "CT2HoverCarrySpeed",
                Numeric = true,
                Live = true,
                Callback = speedFire,
            })
            registerFlag("CT2HoverCarrySpeed", speedElement, speedFire, speedState, "150")
            if speedState.count == 0 then
                speedFire("150")
            end
        end
        return element
    end
    TabMethods.CreateTextbox = TabMethods.CreateInput
    function TabMethods.CreateKeybind(tab, opts)
        opts = opts or {}
        local fire, state = wrapCallback(opts.OnChanged or opts.Callback, normalizeKeybind)
        local default = tostring(opts.Default or "RightControl")
        local element = createElement(tab, opts.Name, "CreateKeybind", {
            Name = tostring(opts.Name or "Menu key"),
            Description = opts.Desc,
            Default = keyCode(default) or Enum.KeyCode.RightControl,
            Flag = opts.Flag,
            Callback = function(v)
                -- LouisHubUI juga manggil callback ini pakai boolean
                -- pas tombolnya ditekan, itu bukan rebind, abaikan.
                if typeof(v) == "EnumItem" then
                    fire(v.Name)
                end
            end,
        })
        registerFlag(opts.Flag, element, fire, state, default)
        if state.count == 0 then
            fire(default)
        end
        return element
    end
    function TabMethods.CreateConfigManager(tab, opts)
        -- Config manager bawaan LouisHubUI ada di tab Settings,
        -- di sini isinya setting Misc yang dulu nempel di situ.
        ensureSection(tab, "Performance", "Performa")
        local hideFire, hideState = wrapCallback(function(value)
            MiscState.HideDecoration = value == true
            if MiscState.HideDecoration then
                task.spawn(ForceHideDecoration)
            end
        end, normalizeToggle)
        local hideElement = createElement(tab, nil, "CreateToggle", {
            Name = "Hide Decoration",
            Description = "Hide decorations for better performance",
            Default = true,
            Flag = "CT2HideDecoration",
            Callback = hideFire,
        })
        registerFlag("CT2HideDecoration", hideElement, hideFire, hideState, true)
        if hideState.count == 0 then
            hideFire(true)
        end
        ensureSection(tab, "Player", "Pemain")
        local walkFire, walkState = wrapCallback(function(value)
            local speed = tonumber(value)
            MiscState.WalkSpeed = speed and speed > 0 and math.clamp(speed, 1, 1000) or nil
            if MiscState.WalkSpeed then
                startMiscLoop()
            end
        end, normalizeInput)
        local walkElement = createElement(tab, nil, "CreateInput", {
            Name = "Walkspeed",
            Flag = "CT2WalkSpeed",
            Placeholder = "16",
            Default = "",
            Numeric = true,
            Live = true,
            Callback = walkFire,
        })
        registerFlag("CT2WalkSpeed", walkElement, walkFire, walkState, "")
        if walkState.count == 0 then
            walkFire("")
        end
        local jumpFire, jumpState = wrapCallback(function(value)
            local power = tonumber(value)
            MiscState.JumpPower = power and power > 0 and math.clamp(power, 1, 1000) or nil
            if MiscState.JumpPower then
                startMiscLoop()
            end
        end, normalizeInput)
        local jumpElement = createElement(tab, nil, "CreateInput", {
            Name = "Jumppower",
            Flag = "CT2JumpPower",
            Placeholder = "50",
            Default = "",
            Numeric = true,
            Live = true,
            Callback = jumpFire,
        })
        registerFlag("CT2JumpPower", jumpElement, jumpFire, jumpState, "")
        if jumpState.count == 0 then
            jumpFire("")
        end
        ensureSection(tab, "Server", "Server")
        local rejoinFire, rejoinState = wrapCallback(function(value)
            ServerState.RejoinAfter = value == true
            if ServerState.RejoinAfter then
                local seconds = parseRejoinTime(ServerState.TimeRejoin)
                ServerState.Deadline = seconds and os.clock() + seconds or nil
            else
                ServerState.Deadline = nil
            end
        end, normalizeToggle)
        local rejoinElement = createElement(tab, nil, "CreateToggle", {
            Name = "Rejoin After",
            Description = "Rejoins the same server after Time Rejoin",
            Flag = "CT2RejoinAfter",
            Default = false,
            Callback = rejoinFire,
        })
        registerFlag("CT2RejoinAfter", rejoinElement, rejoinFire, rejoinState, false)
        if rejoinState.count == 0 then
            rejoinFire(false)
        end
        local timeFire, timeState = wrapCallback(function(value)
            ServerState.TimeRejoin = tostring(value or "")
            if ServerState.RejoinAfter then
                local seconds = parseRejoinTime(ServerState.TimeRejoin)
                ServerState.Deadline = seconds and os.clock() + seconds or nil
            end
        end, normalizeInput)
        local timeElement = createElement(tab, nil, "CreateInput", {
            Name = "Time Rejoin",
            Description = "Minutes. 90s = seconds, 2h = hours",
            Flag = "CT2TimeRejoin",
            Placeholder = "30",
            Default = "30",
            Live = true,
            Callback = timeFire,
        })
        registerFlag("CT2TimeRejoin", timeElement, timeFire, timeState, "30")
        if timeState.count == 0 then
            timeFire("30")
        end
    end

local ChopEggChangelog = {
        {
            Version = "v1.1.23",
            Date = "29 Dec 2026",
            Entries = {
                {Type = "added", Text = "Tracker: Server Limit 100, 200, 300, 500, 1000 or All servers"},
                {Type = "fixed", Text = "Language: English text is complete, Indonesian pairs on every element"},
                {Type = "changed", Text = "Tracker rows show the fruit image or emoji, not just a generic icon"},
                {Type = "added", Text = "Tracker: Auto Hop To Best takes the target automatically, then moves to the next one"},
                {Type = "changed", Text = "Auto Hop on: AutoChop, Auto Steal and Event turn off automatically"},
                {Type = "added", Text = "Auto Hop: Max Zone 1-29, hops only up to the selected zone"},
                {Type = "fixed", Text = "Teleport failures: cooldown and blacklist per reason, no failure chains"},
                {Type = "changed", Text = "Tracker: fruit images from game config, GUI and models when available, emoji fallback"},
                {Type = "added", Text = "Tab Steal: Auto Steal Fruit Mode Walk, Hover, Reset"},
                {Type = "changed", Text = "Tracker unlocked for everyone"},
                {Type = "changed", Text = "Steal Mode Instant unlocked"},
                {Type = "changed", Text = "Travel Method Instant unlocked"},
                {Type = "fixed", Text = "Lag optimized: tracker, ESP, streaming and UI gradient"},
            }
        },
        {
            Version = "v1.1.11",
            Entries = {
                {
                    Type = "changed",
                    Text = "Custom Priority: Add Priority button, dropdowns can be added freely"
                },
            }
        },
        {
            Version = "v1.1.10",
            Entries = {{Type = "added", Text = "Custom Priority: Priority 4+ can be added freely"},}
        },
        {
            Version = "v1.1.6",
            Entries = {
                {Type = "fixed", Text = "Jump timing uses the apex, no late jumps at high speed"},
                {Type = "added", Text = "Low obstacles ahead trigger an auto jump"},
                {Type = "fixed", Text = "Failed airborne jumps retry once grounded"},
            }
        },
        {
            Version = "v1.1.5",
            Entries = {
                {Type = "changed", Text = "WalkTo: fastest route computed up front, long segments"},
                {Type = "changed", Text = "Walk: direct vs lane compared, shorter one wins"},
                {Type = "fixed", Text = "Walking follows the route with lookahead, no edge hugging"},
            }
        },
        {
            Version = "v1.1.4",
            Entries = {
                {Type = "changed", Text = "WalkTo: pathfinding waypoints, stuck recomputes the path"},
                {Type = "fixed", Text = "WalkTo does not force one straight direction, failed paths sidestep first"},
            }
        },
        {
            Version = "v1.1.3",
            Entries = {{Type = "changed", Text = "Travel Method: travel routes stabilized"},}
        },
        {
            Version = "v1.1.2",
            Entries = {
                {Type = "changed", Text = "Changelog versions from v1.0.0 to v1.1.2"},
                {Type = "changed", Text = "StatusCard Info uses Badge + Kind, no longer plain"},
                {Type = "added", Text = "Window subtitle: Chop Egg v1.1.2"},
            }
        },
        {
            Version = "v1.1.1",
            Entries = {
                {Type = "added", Text = "Travel Method: Walk, WalkTo to trees through the middle lane"},
                {Type = "changed", Text = "Spawn zone status becomes Walk zone in Walk mode"},
                {Type = "fixed", Text = "Walk stops if AutoChop is turned off mid-route"},
            }
        },
        {
            Version = "v1.1.0",
            Entries = {
                {
                    Type = "added",
                    Text = "Extra tab: tree, fruit and player ESP, hatch timer, target line"
                },
                {Type = "added", Text = "Rare Fruit Alert + Min Mutation"},
                {Type = "added", Text = "Auto Claim rewards + Auto Codes"},
                {Type = "added", Text = "Auto Sell pets by income, Keep Mutated / Giant / Best"},
                {Type = "added", Text = "Equip Best Axe / Trail / Mount, Auto Axe, Auto Garden"},
                {Type = "added", Text = "Go To place, Server Hop, Copy Job ID"},
                {
                    Type = "added",
                    Text = "World: Low Graphics, Full Bright, No Effects, Black Screen, FPS Limit"
                },
            }
        },
        {
            Version = "v1.0.9",
            Entries = {
                {Type = "added", Text = "Priority Snowy: All Snowy / Glow > Snow / Snow > Glow"},
                {Type = "fixed", Text = "Snowy Glow detection is more accurate"},
            }
        },
        {
            Version = "v1.0.8",
            Entries = {
                {Type = "changed", Text = "Chop All Tree became Chop Snowy Tree"},
                {Type = "added", Text = "Snowy Glow label in status"},
            }
        },
        {
            Version = "v1.0.7",
            Entries = {
                {Type = "changed", Text = "Snowy travel is full WalkTo, no step teleport"},
                {Type = "fixed", Text = "Walk to Snowy zones no longer sticks on gates"},
            }
        },
        {
            Version = "v1.0.6",
            Entries = {
                {Type = "added", Text = "Snowball event, chop Snowy trees"},
                {Type = "added", Text = "Auto Upgrade Training"},
                {Type = "changed", Text = "Chocolate / Snowy scan labels merged"},
            }
        },
        {
            Version = "v1.0.5",
            Entries = {
                {Type = "fixed", Text = "Safety DETECTED, disconnect countdown"},
                {Type = "changed", Text = "Time Rejoin returns to the same server, state is saved"},
                {Type = "added", Text = "Support platform prevents falling through the floor"},
            }
        },
        {
            Version = "v1.0.4",
            Entries = {
                {Type = "added", Text = "Auto Steal Gift: take the gift, interact, return to base"},
                {Type = "added", Text = "Watchdog: features stuck for 15 seconds auto restart"},
                {Type = "fixed", Text = "Gift CanSteal / Stealable validation"},
            }
        },
        {
            Version = "v1.0.3",
            Entries = {
                {Type = "added", Text = "Travel Method: Reset / Walk"},
                {Type = "changed", Text = "Far zone tree scan + streaming is more stable"},
            }
        },
        {
            Version = "v1.0.2",
            Entries = {{Type = "added", Text = "Tab Experiment: Fast Swing + Rapid Swing"},}
        },
        {
            Version = "v1.0.1",
            Entries = {
                {Type = "added", Text = "Event Auto Chop Chocolate"},
                {Type = "added", Text = "Auto Sell Fruit by mutation"},
                {Type = "added", Text = "Hop If No Wanted Fruit + Hop Timeout"},
                {Type = "added", Text = "Hide Decoration for performance"},
            }
        },
        {
            Version = "v1.0.0",
            Entries = {
                {Type = "added", Text = "AutoChop, AutoTrain, AutoFeed, AutoTake, Auto Hatch / Place"},
                {Type = "added", Text = "Auto Sell, AutoPlant, Equip Best Pets, Upgrade Pen"},
                {Type = "added", Text = "AutoBuy Trail / Mount, Steal Mode"},
                {
                    Type = "added",
                    Text = "Webhook notification fruit, tree, hatch, feed, sell, session"
                },
            }
        },
    }
    local function convertChangelog()
        local out = {}
        for _, entry in ipairs(ChopEggChangelog) do
            local lines = {}
            for _, item in ipairs(entry.Entries or {}) do
                lines[#lines + 1] = "[" .. tostring(item.Type) .. "] " .. tostring(item.Text)
            end
            out[#out + 1] = {
                Version = entry.Version,
                Title = entry.Date or "Chop Egg",
                Summary = lines[1] or "",
                Content = table.concat(lines, "\n"),
            }
        end
        return out
    end

    function Lib.CreateWindow(_, opts)
        opts = opts or {}
        Window = Library:CreateWindow({
            Name = "Louis Hub",
            Subtitle = "Chop Egg v1.1.23",
            Theme = "Mac Dark",
            Material = "Glass",
            Display = "Auto",
            Language = "Indonesia",
            Columns = 2,
            AnimationStyle = "Flow",
            GradientPalette = "Accent",
            ConfigFolder = "LouisHubChopEgg",
            AutoSave = true,
            ToggleKey = keyCode(opts.ToggleUIKeybind or "RightControl") or Enum.KeyCode.RightControl,
            ExampleTabs = false,
            Changelog = convertChangelog(),
            WelcomeTitle = "Louis Hub - Chop Egg",
            WelcomeTitleID = "Louis Hub - Chop Egg",
            WelcomeContent = "AutoChop, AutoTrain, AutoFeed, steal, event and extra, now in LouisHubUI.",
            LoadingText = "Preparing Chop Egg...",
            LoadingTextID = "Nyiapin Chop Egg...",
        })
        Group = Window:TabGroup({
            Name = "Chop Egg",
            NameID = "Chop Egg",
        })
        return WindowShim
    end
    function WindowShim.CreateTab(_, opts)
        opts = opts or {}
        local name = tostring(opts.Name or opts.Title or "Main")
        local info = TabInfo[name]
        local title = info and info.Title or name
        local titleID = info and info.TitleID or title
        if opts.Locked then
            title = title .. " 🔒"
            titleID = titleID .. " 🔒"
        end
        local uiTab = Group:Tab({
            Name = title,
            NameID = titleID,
            Icon = Icon(info and info.Icon or opts.Icon or "box"),
        })
        local tab = {
            _tab = uiTab,
            _name = name,
            _section = nil,
            _sectionTitle = nil,
            _locked = opts.Locked == true,
        }
        return setmetatable(tab, {__index = TabMethods})
    end
    return Lib
end

local P = {}
P[0] = function (up, ...)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c13, c14, c15, c16, c17, c18, c19, c20, c21, c22
    local c23, c24, c25, c26, c27, c28, c29, c30, c31, c32, c33, c34, c35, c36, c37, c38, c39, c40, c41, c42
    local c43, c44, c45, c46, c47, c48, c49, c50, c51, c52, c53, c54, c56, c57, c58, c59, c60, c61, c62, c63
    local c64, c65, c66, c67, c68, c69, c70, c71, c72, c73, c74, c75, c76, c77, c78, c79, c81, c83, c84, c85
    local c88, c90, c94, c96, c99, c102, c103, c104, c105, c106, c107, c108, c109, c110, c118, c120, c121, c124, c125, c130
    local c131, c132, c133, c134, c135, c136
    c2 = {v = nil}
    c3 = {v = nil}
    c4 = {v = nil}
    c5 = {v = nil}
    c6 = {v = nil}
    c7 = {v = nil}
    c8 = {v = nil}
    c9 = {v = nil}
    c10 = {v = nil}
    c11 = {v = nil}
    c13 = {v = nil}
    c14 = {v = nil}
    c15 = {v = nil}
    c16 = {v = nil}
    c17 = {v = nil}
    c18 = {v = nil}
    c19 = {v = nil}
    c20 = {v = nil}
    c21 = {v = nil}
    c22 = {v = nil}
    c23 = {v = nil}
    c24 = {v = nil}
    c25 = {v = nil}
    c26 = {v = nil}
    c27 = {v = nil}
    c28 = {v = nil}
    c29 = {v = nil}
    c30 = {v = nil}
    c31 = {v = nil}
    c32 = {v = nil}
    c33 = {v = nil}
    c34 = {v = nil}
    c35 = {v = nil}
    c36 = {v = nil}
    c37 = {v = nil}
    c38 = {v = nil}
    c39 = {v = nil}
    c40 = {v = nil}
    c41 = {v = nil}
    c42 = {v = nil}
    c43 = {v = nil}
    c44 = {v = nil}
    c45 = {v = nil}
    c46 = {v = nil}
    c47 = {v = nil}
    c48 = {v = nil}
    c49 = {v = nil}
    c50 = {v = nil}
    c51 = {v = nil}
    c52 = {v = nil}
    c53 = {v = nil}
    c54 = {v = nil}
    c56 = {v = nil}
    c57 = {v = nil}
    c58 = {v = nil}
    c59 = {v = nil}
    c60 = {v = nil}
    c61 = {v = nil}
    c62 = {v = nil}
    c63 = {v = nil}
    c64 = {v = nil}
    c65 = {v = nil}
    c66 = {v = nil}
    c67 = {v = nil}
    c68 = {v = nil}
    c69 = {v = nil}
    c70 = {v = nil}
    c71 = {v = nil}
    c72 = {v = nil}
    c73 = {v = nil}
    c74 = {v = nil}
    c75 = {v = nil}
    c76 = {v = nil}
    c77 = {v = nil}
    c78 = {v = nil}
    c79 = {v = nil}
    c81 = {v = nil}
    c83 = {v = nil}
    c84 = {v = nil}
    c85 = {v = nil}
    c88 = {v = nil}
    c90 = {v = nil}
    c94 = {v = nil}
    c96 = {v = nil}
    c99 = {v = nil}
    c102 = {v = nil}
    c103 = {v = nil}
    c104 = {v = nil}
    c105 = {v = nil}
    c106 = {v = nil}
    c107 = {v = nil}
    c108 = {v = nil}
    c109 = {v = nil}
    c110 = {v = nil}
    c118 = {v = nil}
    c120 = {v = nil}
    c121 = {v = nil}
    c124 = {v = nil}
    c125 = {v = nil}
    c130 = {v = nil}
    c131 = {v = nil}
    c132 = {v = nil}
    c133 = {v = nil}
    c134 = {v = nil}
    c135 = {v = nil}
    c136 = {v = nil}
    local function getReg(i)
        if i == 2 then
            return c2.v
        elseif i == 3 then
            return c3.v
        elseif i == 4 then
            return c4.v
        elseif i == 5 then
            return c5.v
        elseif i == 6 then
            return c6.v
        elseif i == 7 then
            return c7.v
        elseif i == 8 then
            return c8.v
        elseif i == 9 then
            return c9.v
        elseif i == 10 then
            return c10.v
        elseif i == 11 then
            return c11.v
        elseif i == 13 then
            return c13.v
        elseif i == 14 then
            return c14.v
        elseif i == 15 then
            return c15.v
        elseif i == 16 then
            return c16.v
        elseif i == 17 then
            return c17.v
        elseif i == 18 then
            return c18.v
        elseif i == 19 then
            return c19.v
        elseif i == 20 then
            return c20.v
        elseif i == 21 then
            return c21.v
        elseif i == 22 then
            return c22.v
        elseif i == 23 then
            return c23.v
        elseif i == 24 then
            return c24.v
        elseif i == 25 then
            return c25.v
        elseif i == 26 then
            return c26.v
        elseif i == 27 then
            return c27.v
        elseif i == 28 then
            return c28.v
        elseif i == 29 then
            return c29.v
        elseif i == 30 then
            return c30.v
        elseif i == 31 then
            return c31.v
        elseif i == 32 then
            return c32.v
        elseif i == 33 then
            return c33.v
        elseif i == 34 then
            return c34.v
        elseif i == 35 then
            return c35.v
        elseif i == 36 then
            return c36.v
        elseif i == 37 then
            return c37.v
        elseif i == 38 then
            return c38.v
        elseif i == 39 then
            return c39.v
        elseif i == 40 then
            return c40.v
        elseif i == 41 then
            return c41.v
        elseif i == 42 then
            return c42.v
        elseif i == 43 then
            return c43.v
        elseif i == 44 then
            return c44.v
        elseif i == 45 then
            return c45.v
        elseif i == 46 then
            return c46.v
        elseif i == 47 then
            return c47.v
        elseif i == 48 then
            return c48.v
        elseif i == 49 then
            return c49.v
        elseif i == 50 then
            return c50.v
        elseif i == 51 then
            return c51.v
        elseif i == 52 then
            return c52.v
        elseif i == 53 then
            return c53.v
        elseif i == 54 then
            return c54.v
        elseif i == 56 then
            return c56.v
        elseif i == 57 then
            return c57.v
        elseif i == 58 then
            return c58.v
        elseif i == 59 then
            return c59.v
        elseif i == 60 then
            return c60.v
        elseif i == 61 then
            return c61.v
        elseif i == 62 then
            return c62.v
        elseif i == 63 then
            return c63.v
        elseif i == 64 then
            return c64.v
        elseif i == 65 then
            return c65.v
        elseif i == 66 then
            return c66.v
        elseif i == 67 then
            return c67.v
        elseif i == 68 then
            return c68.v
        elseif i == 69 then
            return c69.v
        elseif i == 70 then
            return c70.v
        elseif i == 71 then
            return c71.v
        elseif i == 72 then
            return c72.v
        elseif i == 73 then
            return c73.v
        elseif i == 74 then
            return c74.v
        elseif i == 75 then
            return c75.v
        elseif i == 76 then
            return c76.v
        elseif i == 77 then
            return c77.v
        elseif i == 78 then
            return c78.v
        elseif i == 79 then
            return c79.v
        elseif i == 81 then
            return c81.v
        elseif i == 83 then
            return c83.v
        elseif i == 84 then
            return c84.v
        elseif i == 85 then
            return c85.v
        elseif i == 88 then
            return c88.v
        elseif i == 90 then
            return c90.v
        elseif i == 94 then
            return c94.v
        elseif i == 96 then
            return c96.v
        elseif i == 99 then
            return c99.v
        elseif i == 102 then
            return c102.v
        elseif i == 103 then
            return c103.v
        elseif i == 104 then
            return c104.v
        elseif i == 105 then
            return c105.v
        elseif i == 106 then
            return c106.v
        elseif i == 107 then
            return c107.v
        elseif i == 108 then
            return c108.v
        elseif i == 109 then
            return c109.v
        elseif i == 110 then
            return c110.v
        elseif i == 118 then
            return c118.v
        elseif i == 120 then
            return c120.v
        elseif i == 121 then
            return c121.v
        elseif i == 124 then
            return c124.v
        elseif i == 125 then
            return c125.v
        elseif i == 130 then
            return c130.v
        elseif i == 131 then
            return c131.v
        elseif i == 132 then
            return c132.v
        elseif i == 133 then
            return c133.v
        elseif i == 134 then
            return c134.v
        elseif i == 135 then
            return c135.v
        elseif i == 136 then
            return c136.v
        else
            return R[i]
        end
    end
    local function setReg(i, v)
        if i == 2 then
            c2.v = v
        elseif i == 3 then
            c3.v = v
        elseif i == 4 then
            c4.v = v
        elseif i == 5 then
            c5.v = v
        elseif i == 6 then
            c6.v = v
        elseif i == 7 then
            c7.v = v
        elseif i == 8 then
            c8.v = v
        elseif i == 9 then
            c9.v = v
        elseif i == 10 then
            c10.v = v
        elseif i == 11 then
            c11.v = v
        elseif i == 13 then
            c13.v = v
        elseif i == 14 then
            c14.v = v
        elseif i == 15 then
            c15.v = v
        elseif i == 16 then
            c16.v = v
        elseif i == 17 then
            c17.v = v
        elseif i == 18 then
            c18.v = v
        elseif i == 19 then
            c19.v = v
        elseif i == 20 then
            c20.v = v
        elseif i == 21 then
            c21.v = v
        elseif i == 22 then
            c22.v = v
        elseif i == 23 then
            c23.v = v
        elseif i == 24 then
            c24.v = v
        elseif i == 25 then
            c25.v = v
        elseif i == 26 then
            c26.v = v
        elseif i == 27 then
            c27.v = v
        elseif i == 28 then
            c28.v = v
        elseif i == 29 then
            c29.v = v
        elseif i == 30 then
            c30.v = v
        elseif i == 31 then
            c31.v = v
        elseif i == 32 then
            c32.v = v
        elseif i == 33 then
            c33.v = v
        elseif i == 34 then
            c34.v = v
        elseif i == 35 then
            c35.v = v
        elseif i == 36 then
            c36.v = v
        elseif i == 37 then
            c37.v = v
        elseif i == 38 then
            c38.v = v
        elseif i == 39 then
            c39.v = v
        elseif i == 40 then
            c40.v = v
        elseif i == 41 then
            c41.v = v
        elseif i == 42 then
            c42.v = v
        elseif i == 43 then
            c43.v = v
        elseif i == 44 then
            c44.v = v
        elseif i == 45 then
            c45.v = v
        elseif i == 46 then
            c46.v = v
        elseif i == 47 then
            c47.v = v
        elseif i == 48 then
            c48.v = v
        elseif i == 49 then
            c49.v = v
        elseif i == 50 then
            c50.v = v
        elseif i == 51 then
            c51.v = v
        elseif i == 52 then
            c52.v = v
        elseif i == 53 then
            c53.v = v
        elseif i == 54 then
            c54.v = v
        elseif i == 56 then
            c56.v = v
        elseif i == 57 then
            c57.v = v
        elseif i == 58 then
            c58.v = v
        elseif i == 59 then
            c59.v = v
        elseif i == 60 then
            c60.v = v
        elseif i == 61 then
            c61.v = v
        elseif i == 62 then
            c62.v = v
        elseif i == 63 then
            c63.v = v
        elseif i == 64 then
            c64.v = v
        elseif i == 65 then
            c65.v = v
        elseif i == 66 then
            c66.v = v
        elseif i == 67 then
            c67.v = v
        elseif i == 68 then
            c68.v = v
        elseif i == 69 then
            c69.v = v
        elseif i == 70 then
            c70.v = v
        elseif i == 71 then
            c71.v = v
        elseif i == 72 then
            c72.v = v
        elseif i == 73 then
            c73.v = v
        elseif i == 74 then
            c74.v = v
        elseif i == 75 then
            c75.v = v
        elseif i == 76 then
            c76.v = v
        elseif i == 77 then
            c77.v = v
        elseif i == 78 then
            c78.v = v
        elseif i == 79 then
            c79.v = v
        elseif i == 81 then
            c81.v = v
        elseif i == 83 then
            c83.v = v
        elseif i == 84 then
            c84.v = v
        elseif i == 85 then
            c85.v = v
        elseif i == 88 then
            c88.v = v
        elseif i == 90 then
            c90.v = v
        elseif i == 94 then
            c94.v = v
        elseif i == 96 then
            c96.v = v
        elseif i == 99 then
            c99.v = v
        elseif i == 102 then
            c102.v = v
        elseif i == 103 then
            c103.v = v
        elseif i == 104 then
            c104.v = v
        elseif i == 105 then
            c105.v = v
        elseif i == 106 then
            c106.v = v
        elseif i == 107 then
            c107.v = v
        elseif i == 108 then
            c108.v = v
        elseif i == 109 then
            c109.v = v
        elseif i == 110 then
            c110.v = v
        elseif i == 118 then
            c118.v = v
        elseif i == 120 then
            c120.v = v
        elseif i == 121 then
            c121.v = v
        elseif i == 124 then
            c124.v = v
        elseif i == 125 then
            c125.v = v
        elseif i == 130 then
            c130.v = v
        elseif i == 131 then
            c131.v = v
        elseif i == 132 then
            c132.v = v
        elseif i == 133 then
            c133.v = v
        elseif i == 134 then
            c134.v = v
        elseif i == 135 then
            c135.v = v
        elseif i == 136 then
            c136.v = v
        else
            R[i] = v
        end
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = game
            c2.v = R[1];
            R[1] = R[1].IsLoaded
            R[1] = R[1](c2.v)
            R[0] = not R[1]
            if not R[0] then
                pc = 10
            else
                pc = 6
            end
        elseif pc == 6 then
            R[1] = game
            R[0] = R[1].Loaded
            R[1] = R[0];
            R[0] = R[0].Wait
            R[0](R[1])
            pc = 10
        elseif pc == 10 then
            R[0] = game
            R[1] = R[0];
            R[0] = R[0].GetService
            c2.v = "Players"
            R[0] = R[0](R[1], c2.v)
            R[1] = game
            c2.v = R[1];
            R[1] = R[1].GetService
            c3.v = "ReplicatedStorage"
            R[1] = R[1](c2.v, c3.v)
            c2.v = game
            c3.v = c2.v;
            c2.v = c2.v.GetService
            c4.v = "RunService"
            c2.v = c2.v(c3.v, c4.v)
            c3.v = game
            c4.v = c3.v;
            c3.v = c3.v.GetService
            c5.v = "HttpService"
            c3.v = c3.v(c4.v, c5.v)
            c4.v = game
            c5.v = c4.v;
            c4.v = c4.v.GetService
            c6.v = "CollectionService"
            c4.v = c4.v(c5.v, c6.v)
            c5.v = game
            c6.v = c5.v;
            c5.v = c5.v.GetService
            c7.v = "PathfindingService"
            c5.v = c5.v(c6.v, c7.v)
            c6.v = game
            c7.v = c6.v;
            c6.v = c6.v.GetService
            c8.v = "VirtualInputManager"
            c6.v = c6.v(c7.v, c8.v)
            c7.v = game
            c8.v = c7.v;
            c7.v = c7.v.GetService
            c9.v = "VirtualUser"
            c7.v = c7.v(c8.v, c9.v)
            c9.v = R[0]
            c8.v = c9.v.LocalPlayer
            pc = 57
        elseif pc == 57 then
            c10.v = c8.v
            c9.v = not c10.v
            if not c9.v then
                pc = 69
            else
                pc = 61
            end
        elseif pc == 61 then
            c10.v = task
            c9.v = c10.v.wait
            c9.v()
            c10.v = R[0]
            c9.v = c10.v.LocalPlayer
            c8.v = c9.v
            pc = 57
        elseif pc == 69 then
            c9.v = getgenv
            if not c9.v then
                pc = 75
            else
                pc = 72
            end
        elseif pc == 72 then
            c10.v = getgenv
            c10.v = c10.v()
            c9.v = c10.v
            pc = 75
        elseif pc == 75 then
            if c9.v then
                pc = 78
            else
                pc = 77
            end
        elseif pc == 77 then
            c9.v = _G
            pc = 78
        elseif pc == 78 then
            c11.v = c9.v
            c10.v = c11.v.Sphinx_ChopEgg
            if not c10.v then
                pc = 88
            else
                pc = 82
            end
        elseif pc == 82 then
            c10.v = pcall
            c13.v = c9.v
            R[12] = c13.v.Sphinx_ChopEgg
            c11.v = R[12].unload
            c10.v(c11.v)
            pc = 88
        elseif pc == 88 then
            c10.v = R[1]
            c11.v = c10.v;
            c10.v = c10.v.WaitForChild
            R[12] = "EggGame"
            c10.v = c10.v(c11.v, R[12])
            c11.v = c10.v
            R[12] = c11.v;
            c11.v = c11.v.WaitForChild
            c13.v = "Remotes"
            c11.v = c11.v(R[12], c13.v)
            R[12] = function (...)
                return P[1](nil, ...)
            end
            c13.v = R[12]
            c14.v = c10.v
            c15.v = c14.v;
            c14.v = c14.v.WaitForChild
            c16.v = "Config"
            _res = table.pack(c14.v(c15.v, c16.v))
            top = 14 + _res.n - 1
            for _i = 1, _res.n do
                setReg(14 + _i - 1, _res[_i])
            end
            _n = top - 14 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(14 + _i - 1)
            end
            c13.v = c13.v(table.unpack(_args, 1, _n))
            c14.v = R[12]
            c15.v = c10.v
            c16.v = c15.v;
            c15.v = c15.v.WaitForChild
            c17.v = "Trees"
            _res = table.pack(c15.v(c16.v, c17.v))
            top = 15 + _res.n - 1
            for _i = 1, _res.n do
                setReg(15 + _i - 1, _res[_i])
            end
            _n = top - 15 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(15 + _i - 1)
            end
            c14.v = c14.v(table.unpack(_args, 1, _n))
            c15.v = R[12]
            c16.v = c10.v
            c17.v = c16.v;
            c16.v = c16.v.WaitForChild
            c18.v = "Mounts"
            _res = table.pack(c16.v(c17.v, c18.v))
            top = 16 + _res.n - 1
            for _i = 1, _res.n do
                setReg(16 + _i - 1, _res[_i])
            end
            _n = top - 16 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(16 + _i - 1)
            end
            c15.v = c15.v(table.unpack(_args, 1, _n))
            c16.v = R[12]
            c17.v = R[1]
            c18.v = c17.v;
            c17.v = c17.v.WaitForChild
            c19.v = "Shared"
            c17.v = c17.v(c18.v, c19.v)
            c18.v = c17.v;
            c17.v = c17.v.WaitForChild
            c19.v = "Config"
            _res = table.pack(c17.v(c18.v, c19.v))
            top = 17 + _res.n - 1
            for _i = 1, _res.n do
                setReg(17 + _i - 1, _res[_i])
            end
            _n = top - 17 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(17 + _i - 1)
            end
            c16.v = c16.v(table.unpack(_args, 1, _n))
            c18.v = c13.v
            if not c18.v then
                pc = 135
            else
                pc = 134
            end
        elseif pc == 134 then
            c18.v = c14.v
            pc = 135
        elseif pc == 135 then
            if not c18.v then
                pc = 137
            else
                pc = 136
            end
        elseif pc == 136 then
            c18.v = c15.v
            pc = 137
        elseif pc == 137 then
            c17.v = not c18.v
            if not c17.v then
                pc = 143
            else
                pc = 139
            end
        elseif pc == 139 then
            c17.v = warn
            c18.v = "[Sphinx] game config could not be loaded, script stopped"
            c17.v(c18.v)
            return
        elseif pc == 143 then
            c17.v = {}
            c19.v = Vector3
            c18.v = c19.v.new
            c19.v = 80
            c20.v = 3
            c21.v = 0
            c18.v = c18.v(c19.v, c20.v, c21.v)
            c17.v.gate = c18.v
            c19.v = Vector3
            c18.v = c19.v.new
            c19.v = 60
            c20.v = 3
            c21.v = 0
            c18.v = c18.v(c19.v, c20.v, c21.v)
            c17.v.outside = c18.v
            c18.v = 95
            c17.v.corridorX = c18.v
            c19.v = Vector3
            c18.v = c19.v.new
            c20.v = 66
            c19.v = -c20.v
            c20.v = 3
            c22.v = 18
            c21.v = -c22.v
            c18.v = c18.v(c19.v, c20.v, c21.v)
            c17.v.sellSpot = c18.v
            c19.v = Vector3
            c18.v = c19.v.new
            c20.v = 60
            c19.v = -c20.v
            c20.v = 3
            c21.v = 18
            c18.v = c18.v(c19.v, c20.v, c21.v)
            c17.v.trailSpot = c18.v
            c19.v = Vector3
            c18.v = c19.v.new
            c19.v = 33.5
            c20.v = 3
            c21.v = 22
            c18.v = c18.v(c19.v, c20.v, c21.v)
            c17.v.mountSpot = c18.v
            c18.v = 6
            c17.v.promptReach = c18.v
            c18.v = 15
            c17.v.sellReach = c18.v
            c18.v = 60
            c17.v.travelFrom = c18.v
            c18.v = 8
            c17.v.walkSpeedFloor = c18.v
            c18.v = 20
            c17.v.lowBag = c18.v
            c18.v = 5
            c17.v.sellFrom = c18.v
            c18.v = 15
            c17.v.eggMaxMutations = c18.v
            c18.v = 60
            c17.v.dropRadius = c18.v
            c18.v = 6
            c17.v.dropWait = c18.v
            c18.v = 10
            c17.v.feedBatch = c18.v
            c18.v = 6.5
            c17.v.trainReach = c18.v
            c18.v = 5
            c17.v.trainSlice = c18.v
            c18.v = {}
            c19.v = 0.35
            c20.v = 0.9
            c18.v[1] = c19.v;
            c18.v[2] = c20.v
            c17.v.popDelay = c18.v
            c18.v = 18
            c17.v.chopReach = c18.v
            c18.v = 90
            c17.v.chopMax = c18.v
            c18.v = 8
            c17.v.chopNoDamage = c18.v
            c18.v = 1
            c17.v.scanEvery = c18.v
            c18.v = {}
            c19.v = 25
            c18.v.height = c19.v
            c19.v = 1
            c18.v.deadband = c19.v
            c19.v = 150
            c18.v.speed = c19.v
            c19.v = 10
            c18.v.stop = c19.v
            c19.v = 5
            c18.v.arrive = c19.v
            c19.v = 25
            c18.v.timeout = c19.v
            c20.v = Vector3
            c19.v = c20.v.new
            c20.v = 81.41
            c21.v = 3.22
            c22.v = 0.03
            c19.v = c19.v(c20.v, c21.v, c22.v)
            c18.v.target = c19.v
            c17.v.hover = c18.v
            c18.v = {}
            c19.v = 30
            c18.v.chopFail = c19.v
            c19.v = 60
            c18.v.chopStuck = c19.v
            c19.v = 60
            c18.v.lying = c19.v
            c19.v = 30
            c18.v.hatch = c19.v
            c19.v = 30
            c18.v.sellOk = c19.v
            c19.v = 180
            c18.v.sellFail = c19.v
            c19.v = 120
            c18.v.trail = c19.v
            c19.v = 20
            c18.v.mount = c19.v
            c19.v = 15
            c18.v.equipMount = c19.v
            c19.v = 5
            c18.v.upgrade = c19.v
            c19.v = 300
            c18.v.signFail = c19.v
            c17.v.cd = c18.v
            c18.v = {}
            c19.v = false
            c18.v.stop = c19.v
            c19.v = 0
            c18.v.token = c19.v
            c19.v = "Idle"
            c18.v.status = c19.v
            c19.v = false
            c18.v.chop = c19.v
            c19.v = "Auto"
            c18.v.zone = c19.v
            c19.v = nil
            c18.v.zoneIndex = c19.v
            c19.v = 15
            c18.v.maxChop = c19.v
            c19.v = false
            c18.v.underZone = c19.v
            c19.v = {}
            c18.v.chopMut = c19.v
            c19.v = false
            c18.v.takeAbove = c19.v
            c19.v = true
            c18.v.hover = c19.v
            c19.v = false
            c18.v.feed = c19.v
            c19.v = {}
            c18.v.feedPens = c19.v
            c20.v = c17.v
            c19.v = c20.v.eggMaxMutations
            c18.v.maxMut = c19.v
            c19.v = false
            c18.v.upPen = c19.v
            c20.v = c17.v
            c19.v = c20.v.feedBatch
            c18.v.feedBatch = c19.v
            c19.v = false
            c18.v.preferAbove = c19.v
            c18.v.getFruitMutation = false
            c18.v.mutationOnly = false
            c18.v.takingWanted = false
            c18.v.hopNoWanted = false
            c18.v.hopTimeout = 20
            c18.v.stealMode = "Flying"
            c18.v.fruitSpeedMode = "Modify"
            c18.v.travelMethod = "Reset"
            c18.v.minGiantPct = 0
            c18.v.priority1 = ""
            c18.v.priority2 = ""
            c18.v.priority3 = ""
            c18.v.priorityExtra = {}
            c18.v.priorityExtraRaw = ""
            c19.v = false
            c18.v.train = c19.v
            c19.v = "When nothing to chop"
            c18.v.trainMode = c19.v
            c19.v = true
            c18.v.leaveTrain = c19.v
            c19.v = false
            c18.v.trainPops = c19.v
            c19.v = 0
            c18.v.pops = c19.v
            c19.v = false
            c18.v.noclip = c19.v
            c19.v = false
            c18.v.plant = c19.v
            c19.v = {}
            c18.v.plantMut = c19.v
            c19.v = 100
            c18.v.giantPct = c19.v
            c19.v = 1
            c18.v.plantCount = c19.v
            c19.v = false
            c18.v.take = c19.v
            c19.v = 0
            c18.v.takeMut = c19.v
            c19.v = 0
            c18.v.takeLevel = c19.v
            c19.v = false
            c18.v.place = c19.v
            c19.v = false
            c18.v.hatch = c19.v
            c19.v = false
            c18.v.equipBest = c19.v
            c19.v = false
            c18.v.sell = c19.v
            c19.v = {}
            c20.v = true
            c19.v.Common = c20.v
            c18.v.sellTiers = c19.v
            c19.v = false
            c18.v.buyTrail = c19.v
            c19.v = false
            c18.v.buyMount = c19.v
            c19.v = {}
            c18.v.mountPick = c19.v
            c19.v = {}
            c18.v.mountRarity = c19.v
            c19.v = false
            c18.v.autoMount = c19.v
            c19.v = true
            c18.v.safety = c19.v
            c19.v = true
            c18.v.useTravel = c19.v
            c19.v = 0
            c18.v.fruits = c19.v
            c19.v = 0
            c18.v.fed = c19.v
            c19.v = 0
            c18.v.taken = c19.v
            c19.v = 0
            c18.v.hatched = c19.v
            c19.v = 0
            c18.v.sold = c19.v
            c19.v = "-"
            c18.v.equipVia = c19.v do
                local Env = (getgenv and getgenv()) or _G
                if Env.SphinxStreamPatrolCleanup then
                    pcall(Env.SphinxStreamPatrolCleanup)
                    Env.SphinxStreamPatrolCleanup = nil
                end
                if Env.SphinxStreamAllCleanup then
                    pcall(Env.SphinxStreamAllCleanup)
                    Env.SphinxStreamAllCleanup = nil
                end
                local ReplicatedStorage = game:GetService("ReplicatedStorage")
                local player = LocalPlayer
                Env.SphinxRenderSource = "StreamAll 4/8/12/16/20/24/28"
                Env.SphinxRenderDiag = "Diag: setfflag+FarCull2000+StreamAt"
                Env.SphinxRenderCache = nil
                local Running = false
                local Generation = 0
                local function StopStreamAll()
                    Running = false
                    Generation = Generation + 1
                    Env.SphinxStreamToken = (tonumber(Env.SphinxStreamToken) or 0) + 1
                    local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
                    if playerGui then
                        for _, name in ipairs({"SphinxStreamAll", "SphinxTreeCheck", "SphinxStreamTarget", "SphinxAllZoneScan"}) do
                            local old = playerGui:FindFirstChild(name)
                            if old then
                                old:Destroy()
                            end
                        end
                    end
                end
                local function StartStreamAll()
                    if Running or not player then
                        return
                    end
                    Running = true
                    Generation = Generation + 1
                    local Gen = Generation
                    task.spawn(
                        function ()
                            local token = (tonumber(Env.SphinxStreamToken) or 0) + 1
                            Env.SphinxStreamToken = token
                            local function Alive()
                                return Running and Gen == Generation and Env.SphinxStreamToken == token
                            end
                            local treeZones = workspace:WaitForChild("Lobby"):WaitForChild("TreeZones")
                            if not Alive() then
                                return
                            end
                            local byNum = {}
                            local function RefreshZones()
                                local lobby = workspace:FindFirstChild("Lobby")
                                local fresh = lobby and lobby:FindFirstChild("TreeZones")
                                if fresh then
                                    treeZones = fresh
                                end
                                if not treeZones then
                                    return
                                end
                                for _,
                                zone in ipairs(treeZones:GetChildren()) do
                                    local num = tonumber(zone:GetAttribute("Zone")) or tonumber(string.match(zone.Name, "^Zone(%d+)$"))
                                    if num then
                                        byNum[num] = zone
                                    end
                                end
                            end
                            RefreshZones()
                            local function BBoxCenter(zone)
                                local minX,
                                maxX,
                                sumY,
                                parts = math.huge,
                                -math.huge,
                                0,
                                0
                                for _,
                                v in ipairs(zone:GetDescendants()) do
                                    if v:IsA("BasePart") then
                                        parts = parts + 1
                                        minX = math.min(minX, v.Position.X)
                                        maxX = math.max(maxX, v.Position.X)
                                        sumY = sumY + v.Position.Y
                                    end
                                end
                                if parts == 0 then
                                    return nil
                                end
                                return Vector3.new((minX + maxX) / 2, sumY / parts, 0)
                            end
                            local base = (byNum[1] and BBoxCenter(byNum[1])) or Vector3.new(131.5, 3.87, 0)
                            local c5 = byNum[5] and BBoxCenter(byNum[5])
                            local delta = 56.4064
                            if c5 then
                                delta = (c5.X - base.X) / 4
                            end
                            local function SpotCenter(num)
                                local zone = byNum[num]
                                local spots = zone and zone:FindFirstChild("TreeSpots")
                                if spots then
                                    local sum,
                                    count = Vector3.zero,
                                    0
                                    for _,
                                    v in ipairs(spots:GetChildren()) do
                                        if v:IsA("BasePart") then
                                            sum = sum + v.Position
                                            count = count + 1
                                        end
                                    end
                                    if count > 0 then
                                        local avg = sum / count
                                        return Vector3.new(avg.X, base.Y, avg.Z)
                                    end
                                end
                                return nil
                            end
                            local function UpdateGeometry()
                                RefreshZones()
                                local firstNum,
                                lastNum,
                                firstPos,
                                lastPos = nil,
                                nil,
                                nil,
                                nil
                                for num = 1,
                                28 do
                                    local pos = SpotCenter(num)
                                    if pos then
                                        if not firstNum then
                                            firstNum,
                                            firstPos = num,
                                            pos
                                        end lastNum,
                                        lastPos = num,
                                        pos
                                    end
                                end
                                if firstNum and lastNum and lastNum > firstNum then
                                    delta = (lastPos.X - firstPos.X) / (lastNum - firstNum)
                                    base = Vector3.new(firstPos.X - (firstNum - 1) * delta, base.Y, 0)
                                elseif firstNum then
                                    base = Vector3.new(firstPos.X - (firstNum - 1) * delta, base.Y, 0)
                                end
                            end
                            local function Predicted(num)
                                return Vector3.new(base.X + (num - 1) * delta, base.Y, 0)
                            end
                            local function AnchorPos(num)
                                return SpotCenter(num) or Predicted(num)
                            end
                            local function ZoneLoaded(num)
                                local zone = byNum[num]
                                local trees = zone and zone:FindFirstChild("Trees")
                                return trees ~= nil and #trees:GetChildren() > 0
                            end
                            local busy = {}
                            local function StreamAt(num, timeout)
                                if not Alive() then
                                    return
                                end
                                local started = busy[num]
                                if started and os.clock() - started < timeout + 1 then
                                    return
                                end
                                local pos = AnchorPos(num)
                                local stamp = os.clock()
                                busy[num] = stamp
                                task.spawn(function ()
                                    pcall(function ()
                                        player:RequestStreamAroundAsync(pos, timeout)
                                    end)
                                    if busy[num] == stamp then
                                        busy[num] = nil
                                    end
                                end)
                            end
                            local function ApplyFlags()
                                if not setfflag then
                                    return
                                end
                                local flags = {
                                    {"DFIntStreamingTargetRadius", "4096"},
                                    {"DFIntStreamingMinRadius", "2048"},
                                    {"DFIntStreamingMaxRadius", "4096"},
                                }
                                for _,
                                entry in ipairs(flags) do
                                    pcall(setfflag, entry[1], entry[2])
                                end
                            end
                            local function ApplyFarCull()
                                pcall(
                                    function ()
                                        local shared = ReplicatedStorage:FindFirstChild("Shared")
                                        local mod = shared and shared:FindFirstChild("FarCull")
                                        if not mod then
                                            return
                                        end
                                        local farCull = require(mod)
                                        if type(farCull) ~= "table" then
                                            return
                                        end
                                        farCull.DISTANCE = 2000
                                        farCull.PC = true
                                        if type(farCull.PODIUM) == "table" then
                                            farCull.PODIUM.Distance = 2000
                                        end
                                        if getupvalues then
                                            for _,
                                            fn in pairs(farCull) do
                                                if type(fn) == "function" then
                                                    local ok,
                                                    ups = pcall(getupvalues, fn)
                                                    if ok and type(ups) == "table" then
                                                        for _,
                                                        up in pairs(ups) do
                                                            if type(up) == "table" then
                                                                if up.Distance ~= nil then
                                                                    up.Distance = 2000
                                                                end
                                                                if up.PcDistance ~= nil then
                                                                    up.PcDistance = 2000
                                                                end
                                                                if up.DrawDistance ~= nil then
                                                                    up.DrawDistance = 2000
                                                                end
                                                                if up.LowDrawDistance ~= nil then
                                                                    up.LowDrawDistance = 2000
                                                                end
                                                                if up.FadeSeconds ~= nil then
                                                                    up.FadeSeconds = 0
                                                                end
                                                                if up.DropSeconds ~= nil then
                                                                    up.DropSeconds = 9999
                                                                end
                                                                if up.RiseSeconds ~= nil then
                                                                    up.RiseSeconds = 0
                                                                end
                                                                if up.LowFps ~= nil then
                                                                    up.LowFps = 0
                                                                end
                                                                if up.Margin ~= nil then
                                                                    up.Margin = 500
                                                                end
                                                            end
                                                        end
                                                    end
                                                end
                                            end
                                        end
                                    end
                                )
                            end
                            ApplyFlags()
                            ApplyFarCull()
                            UpdateGeometry()
                            if not Alive() then
                                return
                            end
                            local anchors = {4, 8, 12, 16, 20, 24, 28}
                            for _,
                            num in ipairs(anchors) do
                                if not Alive() then
                                    return
                                end
                                StreamAt(num, 4)
                                task.wait(0.2)
                            end
                            local cycle = 0
                            while Alive() do
                                cycle = cycle + 1
                                if cycle % 10 == 1 then
                                    ApplyFarCull()
                                    ApplyFlags()
                                    UpdateGeometry()
                                end
                                for _,
                                num in ipairs(anchors) do
                                    StreamAt(num, 1)
                                end
                                for num = 1,
                                28 do
                                    if not ZoneLoaded(num) then
                                        StreamAt(num, 3)
                                    end
                                end
                                task.wait(1.5)
                            end
                        end
                    )
                end
                Env.SphinxStreamAllCleanup = function ()
                    StopStreamAll()
                end
                StartStreamAll()
                task.spawn(function ()
                    while not c18.v.stop do
                        task.wait(0.25)
                    end
                    StopStreamAll()
                end)
            end
            c19.v = {}
            c20.v = 0
            c21.v = function (...)
                return P[3]({[0] = c19}, ...)
            end
            c22.v = function (...)
                return P[4]({[0] = c19}, ...)
            end
            c23.v = function (...)
                return P[5](nil, ...)
            end
            c24.v = function (...)
                return P[6]({[0] = c8}, ...)
            end
            c25.v = function (...)
                return P[7]({[0] = c8}, ...)
            end
            c26.v = function (...)
                return P[8]({[0] = c3, [1] = c24}, ...)
            end
            c27.v = function (...)
                return P[9]({[0] = c8}, ...)
            end
            c28.v = function (...)
                return P[10](nil, ...)
            end
            c29.v = function (...)
                return P[11]({[0] = c24}, ...)
            end
            c30.v = function (...)
                return P[12]({[0] = c29}, ...)
            end
            c31.v = function (...)
                return P[13]({[0] = c30}, ...)
            end
            c32.v = function (...)
                return P[14]({[0] = c30}, ...)
            end
            c33.v = function (...)
                return P[15]({[0] = c18}, ...)
            end
            c34.v = nil
            c35.v = function (...)
                return P[16]({[0] = c27, [1] = c28, [2] = c33, [3] = c34, [4] = c5}, ...)
            end
            c36.v = function (...)
                return P[17]({
                    [0] = c27,
                    [1] = c18,
                    [2] = c21,
                    [3] = c11,
                    [4] = c22,
                    [5] = c20,
                    [6] = c33
                }, ...)
            end
            c37.v = function (...)
                return P[18]({[0] = c30}, ...)
            end
            c38.v = function (...)
                return P[19]({
                    [0] = c27,
                    [1] = c30,
                    [2] = c31,
                    [3] = c17,
                    [4] = c28,
                    [5] = c36,
                    [6] = c32,
                    [7] = c35
                }, ...)
            end
            c39.v = nil
            c40.v = {}
            c41.v = function (...)
                return P[22]({[0] = c39, [1] = c2, [2] = c8, [3] = c40}, ...)
            end
            c42.v = function (...)
                return P[24]({[0] = c34, [1] = c18, [2] = c41, [3] = c38}, ...)
            end
            c43.v = function (...)
                return P[25]({[0] = c27, [1] = c17, [2] = c33, [3] = c24, [4] = c20}, ...)
            end
            c44.v = {}
            c45.v = function (...)
                return P[26]({[0] = c44, [1] = c42}, ...)
            end
            c46.v = function (...)
                return P[27]({[0] = c8}, ...)
            end
            c47.v = function (...)
                return P[28]({[0] = c46}, ...)
            end
            c48.v = function ()
                return math.huge
            end
            c49.v = function (...)
                return P[30]({[0] = c46, [1] = c4}, ...)
            end
            c50.v = function (...)
                return P[31]({[0] = c27}, ...)
            end
            c51.v = function (...)
                return P[32]({[0] = c27}, ...)
            end
            c52.v = function (...)
                return P[33](nil, ...)
            end
            c53.v = function (...)
                return P[34](nil, ...)
            end
            c54.v = {}
            R[55] = {}
            c56.v = ipairs
            c58.v = c13.v
            c57.v = c58.v.Mutations
            c56.v, c57.v, c58.v = c56.v(c57.v)
            pc = 522
        elseif pc == 497 then
            c61.v = c60.v
            c62.v = c54.v
            c64.v = c60.v
            c63.v = c64.v.Name
            c62.v[c63.v] = c61.v
            c63.v = c60.v
            c62.v = c63.v.Name
            c63.v = "Normal"
            c61.v = c62.v ~= c63.v
            if not c61.v then
                pc = 522
            else
                pc = 510
            end
        elseif pc == 510 then
            c62.v = c60.v
            c61.v = c62.v.Name
            c62.v = R[55]
            c65.v = R[55]
            c64.v = #c65.v
            c65.v = 1
            c63.v = c64.v + c65.v
            c62.v[c63.v] = c61.v
            pc = 522
        elseif pc == 522 then
            c59.v, c60.v = c56.v(c57.v, c58.v)
            if c59.v ~= nil then
                c58.v = c59.v;
                pc = 497
            else
                pc = 524
            end
        elseif pc == 524 then
            c56.v = function (...)
                return P[35](nil, ...)
            end
            c57.v = function (...)
                return P[36]({[0] = c56, [1] = c54}, ...)
            end
            c58.v = function (...)
                return P[37]({[0] = c56, [1] = c18}, ...)
            end
            c59.v = function (...)
                return P[38]({[0] = c29, [1] = c13}, ...)
            end
            c60.v = function (...)
                return P[40]({[0] = c4, [1] = c8}, ...)
            end
            c61.v = function (...)
                return P[41]({[0] = c30, [1] = c60}, ...)
            end
            c62.v = function (...)
                return P[42]({[0] = c61, [1] = c42, [2] = c50}, ...)
            end
            c63.v = {}
            c64.v = ipairs
            c66.v = c14.v
            c65.v = c66.v.Zones
            c64.v, c65.v, c66.v = c64.v(c65.v)
            pc = 544
        elseif pc == 538 then
            c69.v = c67.v
            c70.v = c63.v
            c72.v = c68.v
            c71.v = c72.v.Fruit
            c70.v[c71.v] = c69.v
            pc = 544
        elseif pc == 544 then
            c67.v, c68.v = c64.v(c65.v, c66.v)
            if c67.v ~= nil then
                c66.v = c67.v;
                pc = 538
            else
                pc = 546
            end
        elseif pc == 546 then
            c64.v = function (...)
                return P[43]({[0] = c24}, ...)
            end
            c65.v = function (...)
                return P[44]({[0] = c64, [1] = c14}, ...)
            end
            c66.v = function (...)
                return P[45]({[0] = c14, [1] = c65, [2] = c18}, ...)
            end
            c67.v = function (...)
                return P[46]({[0] = c18, [1] = c66}, ...)
            end
            c68.v = function (...)
                return P[47]({[0] = c18, [1] = c58, [2] = c56}, ...)
            end
            c69.v = function (...)
                return P[48]({[0] = c57, [1] = c68, [2] = c18, [3] = c56}, ...)
            end
            c70.v = function (...)
                return P[49]({[0] = c18, [1] = c58, [2] = c68}, ...)
            end
            c71.v = function (...)
                return P[50]({[0] = c10, [1] = c27, [2] = c17, [3] = c18, [4] = c23}, ...)
            end
            c72.v = function (...)
                return P[51]({[0] = c8}, ...)
            end
            c73.v = function (...)
                return P[52]({[0] = c13, [1] = c69, [2] = c65, [3] = c28, [4] = c17}, ...)
            end
            c74.v = function (...)
                return P[53]({[0] = c27, [1] = c21, [2] = c18, [3] = c70, [4] = c73, [5] = c68}, ...)
            end
            c75.v = function (...)
                return P[54]({
                    [0] = c27,
                    [1] = c72,
                    [2] = c63,
                    [3] = c18,
                    [4] = c21,
                    [5] = c17,
                    [6] = c71,
                    [7] = c70,
                    [8] = c69,
                    [9] = c28,
                    [10] = c68
                }, ...)
            end
            c76.v = {}
            c77.v = {}
            c76.v.zones = c77.v
            c77.v = 0
            c76.v.lying = c77.v
            c77.v = 0
            c76.v.lyingHunted = c77.v
            c77.v = 0
            c76.v.treesHunted = c77.v
            c77.v = 0
            c76.v.updated = c77.v
            c77.v = function (...)
                return P[55]({
                    [0] = c67,
                    [1] = c14,
                    [2] = c58,
                    [3] = c70,
                    [4] = c18,
                    [5] = c72,
                    [6] = c63,
                    [7] = c76
                }, ...)
            end
            c78.v = function (...)
                return P[56]({[0] = c27, [1] = c18, [2] = c17, [3] = c24, [4] = c43, [5] = c42}, ...)
            end
            c79.v = function (...)
                return P[57]({
                    [0] = c72,
                    [1] = c42,
                    [2] = c53,
                    [3] = c17,
                    [4] = c51,
                    [5] = c52,
                    [6] = c24
                }, ...)
            end
            R[80] = function (...)
                return P[59]({
                    [0] = c21,
                    [1] = c48,
                    [2] = c18,
                    [3] = c22,
                    [4] = c24,
                    [5] = c78,
                    [6] = c67,
                    [7] = c74,
                    [8] = c75,
                    [9] = c79,
                    [10] = c17,
                    [11] = c71,
                    [12] = c27,
                    [13] = c42,
                    [14] = c50,
                    [15] = c49,
                    [16] = c28,
                    [17] = c65,
                    [18] = c33,
                    [19] = c11,
                    [20] = c14,
                    [21] = c72,
                    [22] = c68,
                    [23] = c66
                }, ...)
            end do
                local HttpService = game:GetService("HttpService")
                local TeleportService = game:GetService("TeleportService")
                local function saveHopState()
                    if not writefile then
                        return
                    end
                    local wanted = {}
                    for name, on in pairs(c18.v.chopMut or {}) do
                        if on then
                            table.insert(wanted, name)
                        end
                    end
                    local autoSellMutations = {}
                    for name, on in pairs(AutoSellState.List or {}) do
                        if on then
                            table.insert(autoSellMutations, name)
                        end
                    end
                    local data = {
                        t = os.time(),
                        chop = c18.v.chop == true,
                        choc = c18.v.choc == true,
                        gift = c18.v.gift == true,
                        train = c18.v.train == true,
                        zone = c18.v.zone,
                        maxChop = c18.v.maxChop,
                        underZone = c18.v.underZone == true,
                        takeAbove = c18.v.takeAbove == true,
                        preferAbove = c18.v.preferAbove == true,
                        getFruitMutation = c18.v.getFruitMutation == true,
                        mutationOnly = c18.v.mutationOnly == true,
                        hopNoWanted = c18.v.hopNoWanted == true,
                        hopTimeout = c18.v.hopTimeout,
                        autoSellFruit = AutoSellState.Enabled == true,
                        autoSellMutations = autoSellMutations,
                        wanted = wanted,
                        priority1 = c18.v.priority1,
                        priority2 = c18.v.priority2,
                        priority3 = c18.v.priority3,
                        priorityExtra = c18.v.priorityExtra or {},
                        minGiantPct = c18.v.minGiantPct,
                        hover = c18.v.hover == true,
                        rejoinAfter = ServerState.RejoinAfter == true,
                        timeRejoin = ServerState.TimeRejoin,
                    }
                    pcall(writefile, "SphinxChopEgg_State.json", HttpService:JSONEncode(data))
                end
                local function doTeleport(kind)
                    if ServerState.Teleporting then
                        return
                    end
                    ServerState.Teleporting = true
                    c18.v.status = kind == "hop" and "Server hop" or "Rejoin"
                    saveHopState()
                    if TrackerState.AutoHop and autoHopQueueBootstrap then
                        pcall(autoHopQueueBootstrap)
                    end
                    task.delay(20, function ()
                        ServerState.Teleporting = false
                    end)
                    if kind == "rejoin" and game.JobId ~= "" then
                        local ok = pcall(function ()
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
                        end)
                        if ok then
                            return
                        end
                    end
                    if kind == "hop" then
                        local target = nil
                        pcall(
                            function ()
                                local raw = game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
                                local data = HttpService:JSONDecode(raw)
                                for _,
                                server in ipairs(data.data or {}) do
                                    if server.id ~= game.JobId and (server.playing or 0) > 0 and (server.playing or 0) < (server.maxPlayers or 0) then
                                        target = server.id
                                        break
                                    end
                                end
                            end
                        )
                        if target then
                            local ok = pcall(function ()
                                TeleportService:TeleportToPlaceInstance(game.PlaceId, target, LocalPlayer)
                            end)
                            if ok then
                                return
                            end
                        end
                    end
                    pcall(function ()
                        TeleportService:Teleport(game.PlaceId, LocalPlayer)
                    end)
                end
                local function zonesReady()
                    local total = 0
                    pcall(function ()
                        total = #c14.v.Zones
                    end)
                    if total <= 0 then
                        return false, 0, 0
                    end
                    local lobby = workspace:FindFirstChild("Lobby")
                    local treeZones = lobby and lobby:FindFirstChild("TreeZones")
                    if not treeZones then
                        return false, 0, total
                    end
                    local loaded = 0
                    for i = 1, total do
                        local zone = treeZones:FindFirstChild("Zone" .. i)
                        local trees = zone and zone:FindFirstChild("Trees")
                        if trees and #trees:GetChildren() > 0 then
                            loaded = loaded + 1
                        end
                    end
                    local ground = workspace:FindFirstChild("GroundFruits")
                    return loaded == total and ground ~= nil, loaded, total
                end
                local function hasWanted()
                    local check = c18.v.mutationOnly and c68.v or c70.v
                    local maxZone = 1
                    pcall(function ()
                        maxZone = c66.v() or 1
                    end)
                    local ground = workspace:FindFirstChild("GroundFruits")
                    if ground then
                        for _, fruit in ipairs(ground:GetChildren()) do
                            local prompt = nil
                            pcall(function ()
                                prompt = c72.v(fruit)
                            end)
                            if prompt then
                                local fruitZone = c63.v[fruit:GetAttribute("Fruit") or ""] or 0
                                if fruitZone <= maxZone or c18.v.takeAbove then
                                    if check(fruit:GetAttribute("Mutation") or "Normal", fruit:GetAttribute("Giant") or 0) then
                                        return true
                                    end
                                end
                            end
                        end
                    end
                    local lobby = workspace:FindFirstChild("Lobby")
                    local treeZones = lobby and lobby:FindFirstChild("TreeZones")
                    if not treeZones then
                        return true
                    end
                    for i = 1, maxZone do
                        local zone = treeZones:FindFirstChild("Zone" .. i)
                        local trees = zone and zone:FindFirstChild("Trees")
                        if trees then
                            if trees:GetAttribute("CurtainClosed") == true then
                                return true
                            end
                            for _, tree in ipairs(trees:GetChildren()) do
                                if tree:GetAttribute("State") == "Standing" and check(tree:GetAttribute("Mutation") or "Normal", tree:GetAttribute("Giant") or 0) then
                                    return true
                                end
                            end
                        end
                    end
                    return false
                end
                task.spawn(
                    function ()
                        local emptySince = nil
                        local waitingSince = nil
                        while not c18.v.stop do
                            task.wait(1)
                            local carried = LocalPlayer:GetAttribute("CarriedFruit")
                            local carrying = carried ~= nil and carried ~= "" and carried ~= false
                            local taking = c18.v.takingWanted == true
                            if ServerState.RejoinAfter and ServerState.Deadline and os.clock() >= ServerState.Deadline and not carrying and not taking then
                                ServerState.Deadline = nil
                                doTeleport("rejoin")
                            elseif c18.v.hopNoWanted and c18.v.chop and not carrying then
                                local ready,
                                loaded,
                                total = zonesReady()
                                local timeout = tonumber(c18.v.hopTimeout) or 20
                                if ready then
                                    waitingSince = nil
                                elseif not waitingSince then
                                    waitingSince = os.clock()
                                end
                                local timedOut = not ready and timeout > 0 and waitingSince and os.clock() - waitingSince >= timeout
                                if taking then
                                    emptySince = nil
                                    if waitingSince then
                                        waitingSince = waitingSince + 1
                                    end
                                elseif not ready and not timedOut then
                                    emptySince = nil
                                    if timeout > 0 then
                                        local left = math.max(0, math.ceil(timeout - (os.clock() - waitingSince)))
                                        c18.v.status = "Waiting render zones " .. loaded .. "/" .. total .. " (" .. left .. "s)"
                                    else
                                        c18.v.status = "Waiting render zones " .. loaded .. "/" .. total
                                    end
                                elseif hasWanted() then
                                    emptySince = nil
                                elseif not emptySince then
                                    emptySince = os.clock()
                                elseif os.clock() - emptySince >= 5 then
                                    emptySince = nil
                                    waitingSince = nil
                                    doTeleport("hop")
                                end
                            else
                                emptySince = nil
                                waitingSince = nil
                            end
                        end
                    end
                )
            end
            c81.v = function (...)
                return P[62]({[0] = c29}, ...)
            end
            R[82] = function (...)
                return P[63]({
                    [0] = c81,
                    [1] = c27,
                    [2] = c18,
                    [3] = c28,
                    [4] = c17,
                    [5] = c42,
                    [6] = c37,
                    [7] = c33,
                    [8] = c76,
                    [9] = c21,
                    [10] = c74,
                    [11] = c67,
                    [12] = c75
                }, ...)
            end do
                local trainTick = R[82]
                local lastTrainReset = 0
                local lastRespawnForce = 0
                local function trainAlive()
                    local character, humanoid, root = characterParts()
                    if character and humanoid and root and humanoid.Health > 0 then
                        if SupportPlatformState.Part then
                            SupportPlatformState.Part.CanCollide = true
                        end
                        return true
                    end
                    c18.v.status = "Respawning"
                    if os.clock() - lastRespawnForce >= 5 then
                        lastRespawnForce = os.clock()
                        if SupportPlatformState.Part then
                            SupportPlatformState.Part.CanCollide = false
                        end
                        if character and humanoid then
                            pcall(function ()
                                humanoid.Health = 0
                            end)
                            pcall(function ()
                                character:BreakJoints()
                            end)
                        end
                        if root then
                            pcall(function ()
                                root.Anchored = false
                            end)
                        end
                    end
                    return false
                end
                local function trainInterrupt()
                    if LocalPlayer and LocalPlayer:GetAttribute("CarriedFruit") then
                        return false
                    end
                    if c18.v.gift then
                        local gift = scanGift({parts = c27.v, dist = c28.v})
                        if gift then
                            GiftState.Target = gift
                            return true
                        end
                    end
                    if c18.v.choc then
                        local tree, zone = scanChocolate({
                            state = c18.v,
                            game = c14.v,
                            parts = c27.v,
                            cfg = c17.v,
                            curtain = c71.v,
                            maxZone = c66.v
                        }, nil)
                        if tree then
                            EventState.Target, EventState.Zone = tree, zone
                            return true
                        end
                    end
                    return false
                end
                local function runTrainTick(token)
                    local done, result, err = false, nil, nil
                    task.spawn(function ()
                        local ok, res = pcall(trainTick, token)
                        if ok then
                            result = res
                        else
                            err = res
                        end
                        done = true
                    end)
                    local started = os.clock()
                    while not done do
                        task.wait(0.25)
                        if done then
                            break
                        end
                        local elapsed = os.clock() - started
                        if not trainAlive() or elapsed >= 10 or (elapsed >= 2 and trainInterrupt()) then
                            if c18.v.token == token then
                                c18.v.token = token + 1
                            end
                            local waitUntil = os.clock() + 3
                            while not done and os.clock() < waitUntil do
                                task.wait(0.1)
                            end
                            return true
                        end
                    end
                    if err then
                        error(err, 0)
                    end
                    return result
                end
                local function trainLogPos()
                    local log = c81.v()
                    if not log then
                        return nil
                    end
                    local ok, pos = pcall(function ()
                        return log:GetPivot().Position
                    end)
                    if ok then
                        return pos
                    end
                    return nil
                end
                local function trainRootPos()
                    local _, _, root = c27.v()
                    if root then
                        return root.Position
                    end
                    return nil
                end
                local function nearTraining(pos)
                    local rootPos = trainRootPos()
                    return rootPos ~= nil and distXZ(rootPos, pos) <= c17.v.trainReach + 1.5
                end
                local function walkTraining(token, pos)
                    c18.v.status = "Walking to training"
                    local stand = c37.v(pos, c17.v.trainReach)
                    return c35.v(token, stand, 1.5, 30)
                end
                local function resetForTraining(token)
                    if os.clock() - lastTrainReset < 15 then
                        return false
                    end
                    lastTrainReset = os.clock()
                    c18.v.status = "Travel failed, resetting"
                    local character, humanoid = characterParts()
                    if not character or not humanoid then
                        return false
                    end
                    local oldCharacter = character
                    local wasAlive = humanoid.Health > 0
                    pcall(function ()
                        humanoid.Health = 0
                    end)
                    task.wait(0.1)
                    if humanoid.Parent and humanoid.Health > 0 then
                        pcall(function ()
                            character:BreakJoints()
                        end)
                    end
                    task.wait(0.2)
                    local _, h2 = characterParts()
                    if h2 and h2.Health > 0 and LocalPlayer.Character == oldCharacter then
                        pcall(function ()
                            h2:ChangeState(Enum.HumanoidStateType.Dead)
                        end)
                    end
                    local deadline = os.clock() + 10
                    local sawDead = not wasAlive
                    while os.clock() < deadline do
                        if not c33.v(token) then
                            return false
                        end
                        task.wait(0.05)
                        local current = LocalPlayer.Character
                        if current then
                            local ch = current:FindFirstChildOfClass("Humanoid")
                            local cr = current:FindFirstChild("HumanoidRootPart")
                            if ch and ch.Health <= 0 then
                                sawDead = true
                            end
                            if cr and ch and ch.Health > 0 and (current ~= oldCharacter or sawDead) then
                                hideHealth(current)
                                task.wait(0.3)
                                return true
                            end
                        end
                    end
                    return false
                end
                R[82] = function (token)
                    if not trainAlive() then
                        task.wait(0.5)
                        return true
                    end
                    if trainInterrupt() then
                        return true
                    end
                    local pos = trainLogPos()
                    local rootPos = trainRootPos()
                    if not pos or not rootPos or nearTraining(pos) then
                        return runTrainTick(token)
                    end
                    if c31.v(rootPos) then
                        if walkTraining(token, pos) or nearTraining(pos) then
                            return runTrainTick(token)
                        end
                        return true
                    end
                    local origin = c30.v()
                    if not c18.v.useTravel then
                        return runTrainTick(token)
                    end
                    if not c21.v("travel") then
                        return true
                    end
                    c18.v.status = "Travel to base"
                    local travelled = c36.v(token, "Base")
                    if not c33.v(token) then
                        return true
                    end
                    pos = trainLogPos() or pos
                    if travelled then
                        if walkTraining(token, pos) or nearTraining(pos) then
                            return runTrainTick(token)
                        end
                        return true
                    end
                    if trainInterrupt() then
                        return true
                    end
                    if not resetForTraining(token) then
                        return true
                    end
                    if not c33.v(token) then
                        return true
                    end
                    if trainInterrupt() then
                        return true
                    end
                    local deadline = os.clock() + 2
                    while not c21.v("travel") and os.clock() < deadline and c33.v(token) do
                        task.wait(0.1)
                    end
                    c18.v.status = "Travel to base"
                    c36.v(token, "Base")
                    if not c33.v(token) then
                        return true
                    end
                    pos = trainLogPos() or pos
                    if walkTraining(token, pos) or nearTraining(pos) then
                        return runTrainTick(token)
                    end
                    return true
                end
            end
            c83.v = function (...)
                return P[64]({[0] = c59, [1] = c18}, ...)
            end
            c84.v = function (...)
                return P[65]({[0] = c56, [1] = c48, [2] = c17, [3] = c83, [4] = c18}, ...)
            end
            c85.v = function (...)
                return P[66]({
                    [0] = c18,
                    [1] = c48,
                    [2] = c17,
                    [3] = c84,
                    [4] = c74,
                    [5] = c67,
                    [6] = c75
                }, ...)
            end
            R[86] = function (...)
                return P[67]({
                    [0] = c21,
                    [1] = c47,
                    [2] = c85,
                    [3] = c56,
                    [4] = c33,
                    [5] = c84,
                    [6] = c18,
                    [7] = c53,
                    [8] = c42,
                    [9] = c37,
                    [10] = c50,
                    [11] = c52,
                    [12] = c22
                }, ...)
            end
            R[87] = function (...)
                return P[69]({
                    [0] = c21,
                    [1] = c60,
                    [2] = c25,
                    [3] = c18,
                    [4] = c45,
                    [5] = c11,
                    [6] = c37,
                    [7] = c22,
                    [8] = c17
                }, ...)
            end
            c88.v = function (...)
                return P[72]({[0] = c18, [1] = c56}, ...)
            end
            R[89] = function (...)
                return P[73]({
                    [0] = c21,
                    [1] = c10,
                    [2] = c24,
                    [3] = c29,
                    [4] = c47,
                    [5] = c58,
                    [6] = c3,
                    [7] = c88,
                    [8] = c22,
                    [9] = c18,
                    [10] = c42,
                    [11] = c37,
                    [12] = c53,
                    [13] = c50,
                    [14] = c51,
                    [15] = c52
                }, ...)
            end
            c90.v = function (...)
                return P[74]({[0] = c18, [1] = c56}, ...)
            end
            R[91] = function (...)
                return P[75]({
                    [0] = c21,
                    [1] = c47,
                    [2] = c26,
                    [3] = c13,
                    [4] = c59,
                    [5] = c90,
                    [6] = c18,
                    [7] = c42,
                    [8] = c37,
                    [9] = c53,
                    [10] = c51,
                    [11] = c52,
                    [12] = c62,
                    [13] = c22
                }, ...)
            end
            R[92] = function (...)
                return P[77]({
                    [0] = c47,
                    [1] = c26,
                    [2] = c13,
                    [3] = c21,
                    [4] = c18,
                    [5] = c62,
                    [6] = c22
                }, ...)
            end
            R[93] = function (...)
                return P[78]({
                    [0] = c48,
                    [1] = c23,
                    [2] = c26,
                    [3] = c21,
                    [4] = c22,
                    [5] = c17,
                    [6] = c18,
                    [7] = c29,
                    [8] = c50,
                    [9] = c49,
                    [10] = c45,
                    [11] = c11
                }, ...)
            end
            c94.v = function (...)
                return P[81]({[0] = c47}, ...)
            end
            R[95] = function (...)
                return P[83]({
                    [0] = c21,
                    [1] = c94,
                    [2] = c26,
                    [3] = c24,
                    [4] = c13,
                    [5] = c11,
                    [6] = c22,
                    [7] = c18,
                    [8] = c62
                }, ...)
            end
            c96.v = function (...)
                return P[84]({[0] = c94, [1] = c18, [2] = c56}, ...)
            end
            R[97] = function (...)
                return P[85]({
                    [0] = c21,
                    [1] = c96,
                    [2] = c17,
                    [3] = c18,
                    [4] = c42,
                    [5] = c51,
                    [6] = c94,
                    [7] = c11,
                    [8] = c22
                }, ...)
            end
            R[98] = function (...)
                return P[86]({
                    [0] = c21,
                    [1] = c16,
                    [2] = c26,
                    [3] = c25,
                    [4] = c22,
                    [5] = c17,
                    [6] = c18,
                    [7] = c24,
                    [8] = c45,
                    [9] = c11
                }, ...)
            end
            c99.v = function (...)
                return P[89]({[0] = c24}, ...)
            end
            R[100] = function (...)
                return P[90]({
                    [0] = c21,
                    [1] = c22,
                    [2] = c17,
                    [3] = c99,
                    [4] = c24,
                    [5] = c18,
                    [6] = c15,
                    [7] = c23,
                    [8] = c25,
                    [9] = c11,
                    [10] = c45
                }, ...)
            end
            R[101] = function (...)
                return P[93]({
                    [0] = c21,
                    [1] = c22,
                    [2] = c17,
                    [3] = c99,
                    [4] = c15,
                    [5] = c24,
                    [6] = c18,
                    [7] = c11,
                    [8] = c45
                }, ...)
            end
            c102.v = {}
            c103.v = {}
            c104.v = "hatch"
            c103.v.key = c104.v
            c104.v = "hatch"
            c103.v.field = c104.v
            c104.v = "CT2Hatch"
            c103.v.flag = c104.v
            c104.v = "written"
            c103.v.status = c104.v
            c104.v = R[93]
            c103.v.tick = c104.v
            c104.v = {}
            c105.v = "place"
            c104.v.key = c105.v
            c105.v = "place"
            c104.v.field = c105.v
            c105.v = "CT2Place"
            c104.v.flag = c105.v
            c105.v = "written"
            c104.v.status = c105.v
            c105.v = R[92]
            c104.v.tick = c105.v
            c105.v = {}
            c106.v = "equipBest"
            c105.v.key = c106.v
            c106.v = "equipBest"
            c105.v.field = c106.v
            c106.v = "CT2EquipBest"
            c105.v.flag = c106.v
            c106.v = "verified"
            c105.v.status = c106.v
            c106.v = R[95]
            c105.v.tick = c106.v
            c106.v = {}
            c107.v = "plant"
            c106.v.key = c107.v
            c107.v = "plant"
            c106.v.field = c107.v
            c107.v = "CT2Plant"
            c106.v.flag = c107.v
            c107.v = "written"
            c106.v.status = c107.v
            c107.v = R[89]
            c106.v.tick = c107.v
            c107.v = {}
            c108.v = "feed"
            c107.v.key = c108.v
            c108.v = "feed"
            c107.v.field = c108.v
            c108.v = "CT2Feed"
            c107.v.flag = c108.v
            c108.v = "verified"
            c107.v.status = c108.v
            c108.v = R[86]
            c107.v.tick = c108.v
            c108.v = {}
            c109.v = "take"
            c108.v.key = c109.v
            c109.v = "take"
            c108.v.field = c109.v
            c109.v = "CT2Take"
            c108.v.flag = c109.v
            c109.v = "written"
            c108.v.status = c109.v
            c109.v = R[91]
            c108.v.tick = c109.v
            c109.v = {}
            c110.v = "upPen"
            c109.v.key = c110.v
            c110.v = "upPen"
            c109.v.field = c110.v
            c110.v = "CT2UpPen"
            c109.v.flag = c110.v
            c110.v = "verified"
            c109.v.status = c110.v
            c110.v = R[87]
            c109.v.tick = c110.v
            c110.v = {}
            R[111] = "trail"
            c110.v.key = R[111]
            R[111] = "buyTrail"
            c110.v.field = R[111]
            R[111] = "CT2Trail"
            c110.v.flag = R[111]
            R[111] = "verified"
            c110.v.status = R[111]
            R[111] = R[98]
            c110.v.tick = R[111]
            R[111] = {}
            R[112] = "buyMount"
            R[111].key = R[112]
            R[112] = "buyMount"
            R[111].field = R[112]
            R[112] = "CT2BuyMount"
            R[111].flag = R[112]
            R[112] = "written"
            R[111].status = R[112]
            R[112] = R[100]
            R[111].tick = R[112]
            R[112] = {}
            R[113] = "autoMount"
            R[112].key = R[113]
            R[113] = "autoMount"
            R[112].field = R[113]
            R[113] = "CT2AutoMount"
            R[112].flag = R[113]
            R[113] = "written"
            R[112].status = R[113]
            R[113] = R[101]
            R[112].tick = R[113]
            R[113] = {}
            R[114] = "sell"
            R[113].key = R[114]
            R[114] = "sell"
            R[113].field = R[114]
            R[114] = "CT2Sell"
            R[113].flag = R[114]
            R[114] = "verified"
            R[113].status = R[114]
            R[114] = R[97]
            R[113].tick = R[114]
            R[114] = {}
            R[115] = "chop"
            R[114].key = R[115]
            R[115] = "chop"
            R[114].field = R[115]
            R[115] = "CT2Chop"
            R[114].flag = R[115]
            R[115] = "verified"
            R[114].status = R[115]
            R[115] = R[80]
            R[114].tick = R[115]
            R[115] = {}
            R[116] = "train"
            R[115].key = R[116]
            R[116] = "train"
            R[115].field = R[116]
            R[116] = "CT2Train"
            R[115].flag = R[116]
            R[116] = "written"
            R[115].status = R[116]
            R[116] = R[82]
            R[115].tick = R[116]
            c102.v[1] = c103.v;
            c102.v[2] = c104.v;
            c102.v[3] = c105.v;
            c102.v[4] = c106.v;
            c102.v[5] = c107.v;
            c102.v[6] = c108.v;
            c102.v[7] = c109.v;
            c102.v[8] = c110.v;
            c102.v[9] = R[111];
            c102.v[10] = R[112];
            c102.v[11] = R[113];
            c102.v[12] = R[114];
            c102.v[13] = R[115] do
                c18.v.choc = false
                c18.v.gift = false
                c18.v.snowball = false
                c18.v.stealFruit = false
                c18.v.gifts = 0
                c18.v.nextText = nil
                SphinxStateRef = c18.v
                table.insert(
                    c102.v,
                    12,
                    {
                        key = "steal",
                        field = "stealFruit",
                        flag = "CT2StealFruit",
                        status = "verified",
                        tick = function (token)
                            return SphinxStealTick(token, {state = c18.v, cfg = c17.v, tokenValid = c33.v, carry = c78.v})
                        end
                    }
                )
                table.insert(
                    c102.v,
                    13,
                    {
                        key = "gift",
                        field = "gift",
                        flag = "CT2Gift",
                        status = "verified",
                        tick = function (token)
                            return SphinxGiftTick(token, {
                                state = c18.v,
                                parts = c27.v,
                                dist = c28.v,
                                move = c42.v,
                                cfg = c17.v,
                                tokenValid = c33.v
                            })
                        end
                    }
                )
                table.insert(
                    c102.v,
                    14,
                    {
                        key = "choc",
                        field = "choc",
                        flag = "CT2Choc",
                        status = "verified",
                        tick = function (token)
                            return SphinxChocTick(token, {
                                state = c18.v,
                                game = c14.v,
                                remotes = c11.v,
                                parts = c27.v,
                                dist = c28.v,
                                move = c42.v,
                                cfg = c17.v,
                                tokenValid = c33.v,
                                curtain = c71.v,
                                maxZone = c66.v,
                                findWeapon = c49.v,
                                equipWeapon = c50.v,
                                carry = c78.v,
                                attr = c24.v
                            })
                        end
                    }
                )
                table.insert(
                    c102.v,
                    15,
                    {
                        key = "snowball",
                        field = "snowball",
                        flag = "CT2SnowballChopAll",
                        status = "verified",
                        tick = function (token)
                            return SphinxChocTick(token, {
                                state = c18.v,
                                game = c14.v,
                                remotes = c11.v,
                                parts = c27.v,
                                dist = c28.v,
                                move = c42.v,
                                cfg = c17.v,
                                tokenValid = c33.v,
                                curtain = c71.v,
                                maxZone = c66.v,
                                findWeapon = c49.v,
                                equipWeapon = c50.v,
                                carry = c78.v,
                                attr = c24.v,
                                allTrees = true,
                                eventState = SnowballState
                            })
                        end
                    }
                )
                SphinxWrapWatchdog(c102.v, c18.v)
            end
            c103.v = function (...)
                return P[96]({[0] = c102}, ...)
            end
            c104.v = function (...)
                return P[97]({[0] = c102, [1] = c18}, ...)
            end
            c105.v = function (...)
                return P[98]({[0] = c27, [1] = c24, [2] = c78, [3] = c102, [4] = c18}, ...)
            end
            c106.v = function (...)
                return P[99]({[0] = c27}, ...)
            end
            c108.v = task
            c107.v = c108.v.spawn
            c108.v = function (...)
                return P[100]({[0] = c18, [1] = c77, [2] = c17}, ...)
            end
            c107.v(c108.v)
            c107.v = false
            c108.v = function (...)
                return P[101]({[0] = c104, [1] = c107, [2] = c18, [3] = c105, [4] = c106}, ...)
            end
            c109.v = MakeLouisShim()
            R[111] = type
            R[113] = c109.v
            R[112] = R[113].SetTheme
            R[111] = R[111](R[112])
            R[112] = "function"
            c110.v = R[111] == R[112]
            if not c110.v then
                pc = 836
            else
                pc = 831
            end
        elseif pc == 831 then
            c110.v = c109.v
            R[111] = c110.v;
            c110.v = c110.v.SetTheme
            R[112] = "Midnight"
            c110.v(R[111], R[112])
            pc = 836
        elseif pc == 836 then
            R[111] = type
            R[113] = c109.v
            R[112] = R[113].MainCredit
            R[111] = R[111](R[112])
            R[112] = "function"
            c110.v = R[111] == R[112]
            if not c110.v then
                pc = 854
            else
                pc = 846
            end
        elseif pc == 846 then
            c110.v = c109.v
            R[111] = c110.v;
            c110.v = c110.v.MainCredit
            c110.v(R[111])
            c110.v = c109.v
            R[111] = c110.v;
            c110.v = c110.v.SetScriptName
            R[112] = "Chop a Tree and Grow an Egg"
            c110.v(R[111], R[112])
            pc = 854
        elseif pc == 854 then
            c110.v = pcall
            R[112] = c109.v
            R[111] = R[112].Fleet
            R[112] = c109.v
            c110.v(R[111], R[112])
            c110.v = c109.v
            R[111] = c110.v;
            c110.v = c110.v.CreateWindow
            R[112] = {}
            R[113] = "Chop a Tree and Grow an Egg"
            R[112].Name = R[113]
            R[113] = "Sphinx"
            R[112].Subtitle = R[113]
            R[113] = "egg"
            R[112].Icon = R[113]
            R[113] = "RightControl"
            R[112].ToggleUIKeybind = R[113]
            R[114] = UDim2
            R[113] = R[114].fromOffset
            R[114] = 640
            R[115] = 440
            R[113] = R[113](R[114], R[115])
            R[112].Size = R[113]
            R[114] = Vector2
            R[113] = R[114].new
            R[114] = 520
            R[115] = 340
            R[113] = R[113](R[114], R[115])
            R[112].MinSize = R[113]
            R[113] = true
            R[112].KeepOnScreen = R[113]
            R[113] = {}
            R[114] = true
            R[113].Enabled = R[114]
            R[114] = "Sphinx"
            R[113].FolderName = R[114]
            R[114] = "Chop-a-Tree-and-Grow-an-Egg-v2"
            R[113].FileName = R[114]
            R[114] = true
            R[113].AutoLoad = R[114]
            R[112].ConfigurationSaving = R[113]
            R[113] = {}
            R[114] = "Chop Egg"
            R[113].Title = R[114]
            R[114] = "egg"
            R[113].Icon = R[114]
            R[112].OpenButton = R[113]
            c110.v = c110.v(R[111], R[112])
            R[111] = c110.v
            R[112] = R[111];
            R[111] = R[111].CreateTab
            R[113] = {}
            R[114] = "Info"
            R[113].Name = R[114]
            R[114] = "What the script is doing"
            R[113].Desc = R[114]
            R[114] = "info"
            R[113].Icon = R[114]
            R[111] = R[111](R[112], R[113])
            R[112] = c110.v
            R[113] = R[112];
            R[112] = R[112].CreateTab
            R[114] = {}
            R[115] = "Chop and Fruits"
            R[114].Name = R[115]
            R[115] = "Trees, zones, fallen fruits"
            R[114].Desc = R[115]
            R[115] = "axe"
            R[114].Icon = R[115]
            R[112] = R[112](R[113], R[114])
            R[113] = c110.v
            R[114] = R[113];
            R[113] = R[113].CreateTab
            R[115] = {}
            R[116] = "Training"
            R[115].Name = R[116]
            R[116] = "Train and leave for mutations"
            R[115].Desc = R[116]
            R[116] = "dumbbell"
            R[115].Icon = R[116]
            R[113] = R[113](R[114], R[115])
            R[114] = c110.v
            R[115] = R[114];
            R[114] = R[114].CreateTab
            R[116] = {}
            R[117] = "Feeding"
            R[116].Name = R[117]
            R[117] = "Feed the eggs, plant a fruit"
            R[116].Desc = R[117]
            R[117] = "apple"
            R[116].Icon = R[117]
            R[114] = R[114](R[115], R[116])
            R[115] = c110.v
            R[116] = R[115];
            R[115] = R[115].CreateTab
            R[117] = {}
            c118.v = "Eggs"
            R[117].Name = c118.v
            c118.v = "Take, place, hatch, pets"
            R[117].Desc = c118.v
            c118.v = "egg"
            R[117].Icon = c118.v
            R[115] = R[115](R[116], R[117])
            R[116] = c110.v
            R[117] = R[116];
            R[116] = R[116].CreateTab
            c118.v = {}
            R[119] = "Shop"
            c118.v.Name = R[119]
            R[119] = "Trail and mounts"
            c118.v.Desc = R[119]
            R[119] = "shopping-cart"
            c118.v.Icon = R[119]
            R[116] = R[116](R[117], c118.v)
            R[117] = c110.v
            c118.v = R[117];
            R[117] = R[117].CreateTab
            R[119] = {}
            c120.v = "Settings"
            R[119].Name = c120.v
            c120.v = "Safety, movement, configs"
            R[119].Desc = c120.v
            c120.v = "settings"
            R[119].Icon = c120.v
            R[117] = R[117](c118.v, R[119]) do
                local _wt = c110.v:CreateTab({Name = "Webhook", Desc = "Discord webhook notifications", Icon = "webhook"})
                buildWebhookTab(_wt, R[55], c18.v)
            end do
                local _tt = c110.v:CreateTab({Name = "Tracker", Desc = "Live fruit and tree tracker", Icon = "radar"})
                buildTrackerTab(_tt)
            end do
                local _st = c110.v:CreateTab({Name = "Steal", Desc = "Auto steal carried fruit", Icon = "swords"})
                buildStealTab(_st, R[55], c18.v, c108.v)
            end
            c118.v = {}
            R[119] = function (...)
                return P[103]({[0] = c103, [1] = c118, [2] = c18, [3] = c108}, ...)
            end do
                local _et = c110.v:CreateTab({Name = "Event", Desc = "Event farming", Icon = "candy"})
                _et:CreateSection("Auto Chop Chocolate")
                R[119](_et, "choc", "Auto Chop Chocolate", "Scan zone 1 to best zone, chop only, equip pickaxe")
                _et:CreateSection("Auto Gift")
                R[119](_et, "gift", "Auto Steal Gift", "Pick one gift, interact, return to base")
                _et:CreateSection("Snowball")
                R[119](_et, "snowball", "Chop Snowy Tree", "WalkTo Snowy tree by Priority Snowy, zone 1 to best zone, no reset, no teleport, equip pickaxe, spam chop. Works with Fast Swing")
                _et:CreateDropdown(
                    {
                        Name = "Priority Snowy",
                        Desc = "Glow: Glow only. Glow > Snow: Glow first. Snow: Snow only. Snow > Glow: Snow first. All Snowy: any Snowy attribute",
                        Options = {"Glow", "Glow > Snow", "Snow", "Snow > Glow", "All Snowy"},
                        Default = "Glow",
                        Flag = "CT2SnowyPriority",
                        Callback = function (v)
                            local valid = {
                                ["Glow"] = true,
                                ["Glow > Snow"] = true,
                                ["Snow"] = true,
                                ["Snow > Glow"] = true,
                                ["All Snowy"] = true
                            }
                            SnowballState.Priority = valid[v] and v or "Glow"
                            SnowballState.Target,
                            SnowballState.Zone = nil,
                            nil
                        end
                    }
                )
                ForceHideDecoration()
            end do
                local _xt = c110.v:CreateTab({Name = "Experiment", Desc = "Experimental features", Icon = "flask-conical"})
                _xt:CreateSection("Fast Swing")
                _xt:CreateLabel({
                    Name = "Warning",
                    Update = function ()
                        return "Faster cooldown increases detect risk."
                    end
                })
                _xt:CreateSlider(
                    {
                        Name = "Swing cooldown",
                        Min = 0.01,
                        Max = 0.35,
                        Step = 0.01,
                        Default = 0.35,
                        Suffix = "s",
                        Flag = "CT2SwingCooldown",
                        Callback = function (v)
                            SwingState.Cooldown = math.clamp(tonumber(v) or 0.35, 0.01, 0.35)
                        end
                    }
                )
                _xt:CreateSlider(
                    {
                        Name = "Rapid Swing",
                        Desc = "Fires per cooldown window",
                        Min = 1,
                        Max = 5,
                        Step = 1,
                        Default = 1,
                        Flag = "CT2RapidSwing",
                        Callback = function (v)
                            SwingState.Rapid = math.clamp(math.floor(tonumber(v) or 1), 1, 5)
                        end
                    }
                )
                _xt:CreateToggle({
                    Name = "Apply",
                    Default = false,
                    Flag = "CT2FastSwingApply",
                    Callback = function (v)
                        SwingState.Apply = v == true
                    end
                })
            end
            c120.v = function (...)
                return P[105](nil, ...)
            end
            c121.v = function (...)
                return P[106](nil, ...)
            end
            R[122] = function (...)
                return P[107]({[0] = c121, [1] = c18}, ...)
            end
            R[123] = function (...)
                return P[109](nil, ...)
            end
            c124.v = function (...)
                return P[110]({[0] = c29, [1] = c13, [2] = c56}, ...)
            end
            c125.v = function (...)
                return P[111]({[0] = c26}, ...)
            end
            R[126] = R[111]
            R[127] = R[126];
            R[126] = R[126].CreateLabel
            R[128] = {}
            R[129] = "Doing"
            R[128].Name = R[129]
            R[129] = function (...)
                return P[112]({[0] = c18, [1] = c48}, ...)
            end
            R[128].Update = R[129]
            R[129] = 1
            R[128].UpdateRate = R[129]
            R[126](R[127], R[128])
            R[126] = R[111]
            R[127] = R[126];
            R[126] = R[126].CreateLabel
            R[128] = {}
            R[129] = "Player"
            R[128].Name = R[129]
            R[129] = function (...)
                return P[113]({[0] = c24, [1] = c66, [2] = c125, [3] = c13}, ...)
            end
            R[128].Update = R[129]
            R[129] = 2
            R[128].UpdateRate = R[129]
            R[126](R[127], R[128])
            R[126] = R[111]
            R[127] = R[126];
            R[126] = R[126].CreateLabel
            R[128] = {}
            R[129] = "Session"
            R[128].Name = R[129]
            R[129] = function (...)
                return P[114]({[0] = c18}, ...)
            end
            R[128].Update = R[129]
            R[129] = 2
            R[128].UpdateRate = R[129]
            R[126](R[127], R[128])
            R[126] = R[111]
            R[127] = R[126];
            R[126] = R[126].CreateSection
            R[128] = "Zones (live)"
            R[126](R[127], R[128])
            R[126] = R[111]
            R[127] = R[126];
            R[126] = R[126].CreateLabel
            R[128] = {}
            R[129] = "Your zone"
            R[128].Name = R[129]
            R[129] = function (...)
                return P[115]({[0] = c67, [1] = c76, [2] = c14}, ...)
            end
            R[128].Update = R[129]
            R[129] = 1
            R[128].UpdateRate = R[129]
            R[126](R[127], R[128])
            R[126] = R[111]
            R[127] = R[126];
            R[126] = R[126].CreateLabel
            R[128] = {}
            R[129] = "Lower zones"
            R[128].Name = R[129]
            R[129] = function (...)
                return P[116]({[0] = c67, [1] = c76}, ...)
            end
            R[128].Update = R[129]
            R[129] = 1
            R[128].UpdateRate = R[129]
            R[126](R[127], R[128])
            R[126] = R[111]
            R[127] = R[126];
            R[126] = R[126].CreateLabel
            R[128] = {}
            R[129] = "Ground"
            R[128].Name = R[129]
            R[129] = function (...)
                return P[117]({[0] = c76}, ...)
            end
            R[128].Update = R[129]
            R[129] = 1
            R[128].UpdateRate = R[129]
            R[126](R[127], R[128])
            R[126] = R[119]
            R[127] = R[112]
            R[128] = "chop"
            R[129] = "AutoChop"
            c130.v = "Travels to the zone, picks the best tree for your settings and chops it. Fallen fruits are taken when worth more than the next tree"
            R[126](R[127], R[128], R[129], c130.v) do
                local _d = {}
                local _el
                _d.Name = "Travel Method"
                _d.Desc = "Reset: reset-spawn at target. Walk: lane Z0 then hover Y5. Instant: teleport"
                _d.Options = {"Reset", "Walk", "Instant"}
                _d.Default = "Reset"
                _d.Flag = "CT2TravelMethod"
                _d.Callback = function (v)
                    c18.v.travelMethod = SetTravelMethod(v)
                end
                _el = R[112]:CreateDropdown(_d)
            end
            R[126] = {}
            R[127] = "Auto"
            R[126][1] = R[127]
            R[127] = ipairs
            R[129] = c14.v
            R[128] = R[129].Zones
            R[127], R[128], R[129] = R[127](R[128])
            pc = 1142
        elseif pc == 1126 then
            c133.v = c130.v
            c135.v = " "
            R[137] = c131.v
            c136.v = R[137].Fruit
            c134.v = c135.v .. c136.v
            c132.v = c133.v .. c134.v
            c133.v = R[126]
            c136.v = R[126]
            c135.v = #c136.v
            c136.v = 1
            c134.v = c135.v + c136.v
            c133.v[c134.v] = c132.v
            pc = 1142
        elseif pc == 1142 then
            c130.v, c131.v = R[127](R[128], R[129])
            if c130.v ~= nil then
                R[129] = c130.v;
                pc = 1126
            else
                pc = 1144
            end
        elseif pc == 1144 then
            R[127] = R[112]
            R[128] = R[127];
            R[127] = R[127].CreateDropdown
            R[129] = {}
            c130.v = "Zone"
            R[129].Name = c130.v
            c130.v = "The highest zone the player goes to. Auto = the best zone you can chop in the seconds below"
            R[129].Desc = c130.v
            c130.v = R[126]
            R[129].Options = c130.v
            c130.v = "Auto"
            R[129].Default = c130.v
            c130.v = "CT2Zone"
            R[129].Flag = c130.v
            c130.v = function (...)
                return P[118]({[0] = c120, [1] = c18}, ...)
            end
            R[129].Callback = c130.v
            R[127](R[128], R[129])
            R[127] = R[112]
            R[128] = R[127];
            R[127] = R[127].CreateSlider
            R[129] = {}
            c130.v = "Max seconds per tree"
            R[129].Name = c130.v
            c130.v = "Used by Auto zone only"
            R[129].Desc = c130.v
            c130.v = 3
            R[129].Min = c130.v
            c130.v = 60
            R[129].Max = c130.v
            c130.v = 1
            R[129].Step = c130.v
            c130.v = 15
            R[129].Default = c130.v
            c130.v = "s"
            R[129].Suffix = c130.v
            c130.v = "CT2MaxChop"
            R[129].Flag = c130.v
            c130.v = function (...)
                return P[119]({[0] = c18}, ...)
            end
            R[129].Callback = c130.v
            R[127](R[128], R[129])
            R[127] = R[112]
            R[128] = R[127];
            R[127] = R[127].CreateSection
            R[129] = "Mutations to hunt"
            R[127](R[128], R[129])
            R[127] = {}
            R[128] = "Any mutation"
            R[129] = "Giant"
            R[127][1] = R[128];
            R[127][2] = R[129]
            R[128] = ipairs
            R[129] = R[55]
            R[128], R[129], c130.v = R[128](R[129])
            pc = 1221
        elseif pc == 1212 then
            c133.v = c132.v
            c134.v = R[127]
            R[137] = R[127]
            c136.v = #R[137]
            R[137] = 1
            c135.v = c136.v + R[137]
            c134.v[c135.v] = c133.v
            pc = 1221
        elseif pc == 1221 then
            c131.v, c132.v = R[128](R[129], c130.v)
            if c131.v ~= nil then
                c130.v = c131.v;
                pc = 1212
            else
                pc = 1223
            end
        elseif pc == 1223 then
            R[128] = R[122]
            R[129] = R[112]
            c130.v = "Wanted mutations"
            c131.v = "Wanted trees and fallen fruits go before normal ones. Priority list below ranks wanted mutations against each other. Empty = any mutated or giant fruit counts as wanted"
            c132.v = "CT2ChopMut"
            c133.v = "chopMut"
            c134.v = R[127]
            R[128](R[129], c130.v, c131.v, c132.v, c133.v, c134.v) do
                local _i = {}
                _i.Name = "Min Giant %"
                _i.Desc = "Giant only counts as wanted or priority at this size or above. 0 = any Giant"
                _i.Default = "0"
                _i.Numeric = true
                _i.Flag = "CT2MinGiantPct"
                _i.Callback = function (v)
                    c18.v.minGiantPct = math.clamp(tonumber(v) or 0, 0, 100000)
                end
                R[112]:CreateInput(_i)
            end do
                local _tab = R[112]
                local _acc, _accTitle = _tab._acc, _tab._accTitle
                local _opts = {"None"}
                for _, _v in ipairs(R[127]) do
                    _opts[#_opts + 1] = _v
                end
                local _count = 3
                local function _save()
                    pcall(
                        function ()
                            writefile("SphinxChopEgg_Priority.json", game:GetService("HttpService"):JSONEncode({count = _count, extra = c18.v.priorityExtra or {}}))
                        end
                    )
                end
                local function _make(_slot, _default)
                    local _d = {}
                    _d.Name = "Priority " .. _slot
                    _d.Desc = "Taken before lower priorities, other wanted mutations and normal targets. None = off"
                    _d.Options = _opts
                    _d.Default = _default or "None"
                    _d.Flag = "CT2Priority" .. _slot
                    _d.Callback = function (v)
                        local _val = (v == nil or v == "None") and "" or tostring(v)
                        if _slot <= 3 then
                            c18.v["priority" .. _slot] = _val
                        else
                            c18.v.priorityExtra[_slot - 3] = _val
                        end
                        _save()
                    end
                    local _prevAcc, _prevTitle = _tab._acc, _tab._accTitle
                    if _acc then
                        _tab._acc, _tab._accTitle = _acc, _accTitle
                    end
                    _tab:CreateDropdown(_d)
                    _tab._acc, _tab._accTitle = _prevAcc, _prevTitle
                end
                for _n = 1, 3 do
                    _make(_n)
                end
                local _savedCount, _savedExtra = 3, {}
                if readfile then
                    local _ok, _raw = pcall(readfile, "SphinxChopEgg_Priority.json")
                    if _ok and type(_raw) == "string" and #_raw > 2 then
                        local _ok2, _data = pcall(function ()
                            return game:GetService("HttpService"):JSONDecode(_raw)
                        end)
                        if _ok2 and type(_data) == "table" then
                            _savedCount = math.clamp(tonumber(_data.count) or 3, 3, 23)
                            if type(_data.extra) == "table" then
                                _savedExtra = _data.extra
                            end
                        end
                    end
                end
                for _n = 4, _savedCount do
                    _count = _n
                    c18.v.priorityExtra[_n - 3] = tostring(_savedExtra[_n - 3] or "")
                    _make(_n, c18.v.priorityExtra[_n - 3] ~= "" and c18.v.priorityExtra[_n - 3] or "None")
                end
                local _b = {}
                _b.Name = "Add Priority"
                _b.Desc = "Add another priority dropdown below"
                _b.Callback = function ()
                    if _count >= 23 then
                        return
                    end
                    _count = _count + 1
                    c18.v.priorityExtra[_count - 3] = ""
                    _make(_count, "None")
                    _save()
                end
                _tab:CreateButton(_b)
            end
            R[128] = R[112]
            R[129] = R[128];
            R[128] = R[128].CreateToggle
            c130.v = {}
            c131.v = "Also chop lower zones for them"
            c130.v.Name = c131.v
            c131.v = "Normally only the Zone above is chopped. On: a tree of a LOWER zone is chopped too, but only if it has a wanted mutation"
            c130.v.Desc = c131.v
            c131.v = false
            c130.v.Default = c131.v
            c131.v = "CT2UnderZone"
            c130.v.Flag = c131.v
            c131.v = function (...)
                return P[120]({[0] = c18}, ...)
            end
            c130.v.Callback = c131.v
            R[128](R[129], c130.v)
            R[128] = R[112]
            R[129] = R[128];
            R[128] = R[128].CreateSection
            c130.v = "Fallen fruits"
            R[128](R[129], c130.v)
            R[128] = R[112]
            R[129] = R[128];
            R[128] = R[128].CreateToggle
            c130.v = {}
            c131.v = "Take fruits from higher zones"
            c130.v.Name = c131.v
            c131.v = "A fruit that fell in a zone above yours is still picked up, even if that zone is too hard to chop"
            c130.v.Desc = c131.v
            c131.v = false
            c130.v.Default = c131.v
            c131.v = "CT2TakeAbove"
            c130.v.Flag = c131.v
            c131.v = function (...)
                return P[121]({[0] = c18}, ...)
            end
            c130.v.Callback = c131.v
            R[128](R[129], c130.v)
            R[128] = R[112]
            R[129] = R[128];
            R[128] = R[128].CreateToggle
            c130.v = {}
            c131.v = "Prefer fruits from higher zones"
            c130.v.Name = c131.v
            c131.v = "A fruit lying in a zone ABOVE yours is always taken before chopping a tree (the higher zone, the more XP). Only when the curtain leaves time for the round trip"
            c130.v.Desc = c131.v
            c131.v = false
            c130.v.Default = c131.v
            c131.v = "CT2PreferAbove"
            c130.v.Flag = c131.v
            c131.v = function (...)
                return P[122]({[0] = c18}, ...)
            end
            c130.v.Callback = c131.v
            R[128](R[129], c130.v) do
                local _t = {}
                _t.Name = "Get Fruit If Have Mutation"
                _t.Desc = "On: small fallen fruits are only taken if they have a mutation. Off: only fruits pure from your zone are taken"
                _t.Default = false
                _t.Flag = "CT2GetFruitMutation"
                _t.Callback = function (v)
                    c18.v.getFruitMutation = v
                end
                R[112]:CreateToggle(_t)
            end do
                local _t = {}
                _t.Name = "Mutation Only"
                _t.Desc = "On: only trees and fallen fruits matching Wanted mutations or the Priority list are chopped or taken, up to your max zone. Other trees are left standing"
                _t.Default = false
                _t.Flag = "CT2MutationOnly"
                _t.Callback = function (v)
                    c18.v.mutationOnly = v
                end
                R[112]:CreateToggle(_t)
            end do
                local _t = {}
                _t.Name = "Hop If No Wanted Fruit"
                _t.Desc = "On: waits until every Zone and Trees folder is rendered, checks wanted trees up to your max zone and wanted fallen fruits, hops server if none. Needs AutoChop on"
                _t.Default = false
                _t.Flag = "CT2HopNoWanted"
                _t.Callback = function (v)
                    c18.v.hopNoWanted = v
                end
                R[112]:CreateToggle(_t)
            end do
                local _i = {}
                _i.Name = "Hop Timeout"
                _i.Desc = "Seconds waiting all zones render before checking anyway. 0 = wait forever"
                _i.Default = "20"
                _i.Numeric = true
                _i.Flag = "CT2HopTimeout"
                _i.Callback = function (v)
                    c18.v.hopTimeout = math.clamp(tonumber(v) or 20, 0, 600)
                end
                R[112]:CreateInput(_i)
            end do
                local _d = {}
                _d.Name = "Steal Mode"
                _d.Desc = "Flying: return like now"
                _d.Options = {"Flying"}
                _d.Default = "Flying"
                _d.Flag = "CT2StealModeFlying"
                _d.Callback = function (v)
                    c18.v.stealMode = "Flying"
                end
                R[112]:CreateDropdown(_d)
            end do
                local _s = {}
                _s.Name = "Speed"
                _s.Desc = "Modify: fruit return speed follows the Speed input below (150). Normal: fruit return speed follows your WalkSpeed"
                _s.Options = {"Modify", "Normal"}
                _s.Default = "Modify"
                _s.Flag = "CT2FruitSpeed"
                _s.Callback = function (v)
                    local _m = v == "Normal" and "Normal" or "Modify"
                    c18.v.fruitSpeedMode = _m
                    c17.v.fruitSpeedMode = _m
                end
                R[112]:CreateDropdown(_s)
            end
            R[128] = R[112]
            R[129] = R[128];
            R[128] = R[128].CreateToggle
            c130.v = {}
            c131.v = "Hover carry"
            c130.v.Name = c131.v
            c131.v = "While a fruit is carried: floats 25 studs up at Speed back to the gate, like your [TP] script. Off = walks back"
            c130.v.Desc = c131.v
            c131.v = true
            c130.v.Default = c131.v
            c131.v = "CT2Hover"
            c130.v.Flag = c131.v
            c131.v = function (...)
                return P[123]({[0] = c18}, ...)
            end
            c130.v.Callback = c131.v
            R[128](R[129], c130.v)
            R[128] = R[112]
            R[129] = R[128];
            R[128] = R[128].CreateToggle
            c130.v = {}
            c131.v = "No collision while walking"
            c130.v.Name = c131.v
            c131.v = "Your character walks through trees, walls and players while the script moves it (only on your screen; put back when the walk ends). Not verified in game"
            c130.v.Desc = c131.v
            c131.v = false
            c130.v.Default = c131.v
            c131.v = "CT2Noclip"
            c130.v.Flag = c131.v
            c131.v = function (...)
                return P[124]({[0] = c18, [1] = c41}, ...)
            end
            c130.v.Callback = c131.v
            R[128](R[129], c130.v) do
                local _opts = {"Normal", "Any mutation", "Giant"}
                for _, _v in ipairs(R[55]) do
                    _opts[#_opts + 1] = _v
                end
                R[112]:CreateSection("Auto Sell")
                startPetSellLoop(c18.v)
                startExtraLoop(c18.v)
                R[112]:CreateDropdown(
                    {
                        Name = "Max Rarity",
                        Desc = "Sell bag pets up to this rarity. Auto Sell toggle is in Eggs tab",
                        Options = tierOptions(),
                        Default = "Common",
                        Flag = "CT2SellMaxRarity",
                        Callback = function (v)
                            PetSellState.MaxRarity = tostring(v or "Common")
                        end
                    }
                )
                R[112]:CreateToggle({
                    Name = "Keep Mutated",
                    Default = true,
                    Flag = "CT2SellKeepMutated",
                    Callback = function (v)
                        PetSellState.KeepMutated = v == true
                    end
                })
                R[112]:CreateToggle({
                    Name = "Keep Giant",
                    Default = true,
                    Flag = "CT2SellKeepGiant",
                    Callback = function (v)
                        PetSellState.KeepGiant = v == true
                    end
                })
                R[112]:CreateSlider(
                    {
                        Name = "Keep Best",
                        Desc = "Best pets by income are never sold",
                        Min = 0,
                        Max = 50,
                        Step = 1,
                        Default = 5,
                        Flag = "CT2SellKeepBest",
                        Callback = function (v)
                            PetSellState.KeepBest = math.clamp(math.floor(tonumber(v) or 5), 0, 50)
                        end
                    }
                )
                R[112]:CreateSlider(
                    {
                        Name = "Sell At",
                        Desc = "Sell when this many pets are ready",
                        Min = 1,
                        Max = 100,
                        Step = 1,
                        Default = 10,
                        Suffix = " pets",
                        Flag = "CT2SellAt",
                        Callback = function (v)
                            PetSellState.SellAt = math.clamp(math.floor(tonumber(v) or 10), 1, 100)
                        end
                    }
                )
                R[112]:CreateButton({
                    Name = "Sell Now",
                    Callback = function ()
                        PetSellState.Once = true
                    end
                })
                R[112]:CreateLabel(
                    {
                        Name = "To Sell",
                        UpdateRate = 2,
                        Update = function ()
                            local ids,
                            total = petSellList()
                            return #ids > 0 and #ids .. " ($" .. formatNum(total) .. ")" or "0"
                        end
                    }
                )
                R[112]:CreateLabel({
                    Name = "Sold",
                    UpdateRate = 2,
                    Update = function ()
                        return tostring(PetSellState.Sold)
                    end
                })
                local _d = {}
                _d.Name = "List Mutation"
                _d.Desc = "Backpack fruits with these mutations are sold. Empty = nothing is sold"
                _d.Options = _opts
                _d.Default = {}
                _d.Multi = true
                _d.Flag = "CT2AutoSellMutation"
                _d.Callback = function (v)
                    local _set = {}
                    if type(v) == "table" then
                        for _k, _val in pairs(v) do
                            if type(_k) == "string" and _val == true then
                                _set[_k] = true
                            elseif type(_val) == "string" then
                                _set[_val] = true
                            end
                        end
                    end
                    AutoSellState.List = _set
                end
                R[112]:CreateDropdown(_d)
                local _t = {}
                _t.Name = "Auto Sell Fruit"
                _t.Desc = "On: sells backpack fruits matching List Mutation"
                _t.Default = false
                _t.Flag = "CT2AutoSellFruit"
                _t.Callback = function (v)
                    AutoSellState.Enabled = v == true
                    if AutoSellState.Enabled then
                        startAutoSellLoop()
                    end
                end
                R[112]:CreateToggle(_t)
                local _xt2 = R[112]
                local _okTab, _tabRes = pcall(function ()
                    return c110.v:CreateTab({Name = "Extra", Desc = "ESP, claim, world, server", Icon = "sparkles"})
                end)
                if _okTab and _tabRes then
                    _xt2 = _tabRes
                end
                local _mutOpts = {}
                for _, _v in ipairs(R[55]) do
                    _mutOpts[#_mutOpts + 1] = _v
                end
                if #_mutOpts == 0 then
                    _mutOpts = {"Normal"}
                end
                local _alertDefault = _mutOpts[#_mutOpts]
                for _, _v in ipairs(_mutOpts) do
                    if _v == "Rainbow" then
                        _alertDefault = "Rainbow"
                    end
                end
                EspState.AlertMutation = _alertDefault
                _xt2:CreateSection("ESP")
                _xt2:CreateToggle({
                    Name = "Tree ESP",
                    Default = false,
                    Flag = "CT2EspTrees",
                    Callback = function (v)
                        EspState.Trees = v == true
                    end
                })
                _xt2:CreateToggle({
                    Name = "Fruit ESP",
                    Default = false,
                    Flag = "CT2EspFruits",
                    Callback = function (v)
                        EspState.Fruits = v == true
                    end
                })
                _xt2:CreateDropdown(
                    {
                        Name = "Show",
                        Options = {"Name", "XP", "Distance"},
                        Default = {"Name", "XP", "Distance"},
                        Multi = true,
                        Flag = "CT2EspShow",
                        Callback = function (v)
                            local set = {}
                            if type(v) == "table" then
                                for k,
                                val in pairs(v) do
                                    if type(k) == "string" and val == true then
                                        set[k] = true
                                    elseif type(val) == "string" then
                                        set[val] = true
                                    end
                                end
                            end
                            EspState.Show = set
                        end
                    }
                )
                _xt2:CreateDropdown(
                    {
                        Name = "Min Mutation",
                        Options = _mutOpts,
                        Default = "Normal",
                        Flag = "CT2EspMutation",
                        Callback = function (v)
                            EspState.MinMutation = tostring(v or "Normal")
                        end
                    }
                )
                _xt2:CreateSlider(
                    {
                        Name = "Limit",
                        Min = 5,
                        Max = 40,
                        Step = 1,
                        Default = 15,
                        Flag = "CT2EspLimit",
                        Callback = function (v)
                            EspState.Limit = math.clamp(math.floor(tonumber(v) or 15), 5, 40)
                        end
                    }
                )
                _xt2:CreateToggle({
                    Name = "Hatch Timers",
                    Default = false,
                    Flag = "CT2EspHatch",
                    Callback = function (v)
                        EspState.Hatch = v == true
                    end
                })
                _xt2:CreateToggle({
                    Name = "Player ESP",
                    Default = false,
                    Flag = "CT2EspPlayers",
                    Callback = function (v)
                        EspState.Players = v == true
                    end
                })
                _xt2:CreateToggle({
                    Name = "Target Line",
                    Default = false,
                    Flag = "CT2EspTargetLine",
                    Callback = function (v)
                        EspState.TargetLine = v == true
                    end
                })
                _xt2:CreateSection("Alerts")
                _xt2:CreateToggle({
                    Name = "Rare Fruit Alert",
                    Default = false,
                    Flag = "CT2AlertFruit",
                    Callback = function (v)
                        EspState.Alert = v == true
                    end
                })
                _xt2:CreateDropdown(
                    {
                        Name = "Alert Min Mutation",
                        Options = _mutOpts,
                        Default = _alertDefault,
                        Flag = "CT2AlertMutation",
                        Callback = function (v)
                            EspState.AlertMutation = tostring(v or _alertDefault)
                        end
                    }
                )
                _xt2:CreateSection("World")
                _xt2:CreateToggle(
                    {
                        Name = "Low Graphics",
                        Default = settingValue("LowGraphics", false),
                        Flag = "CT2LowGraphics",
                        Callback = function (v)
                            setGameSetting("LowGraphics", false, v == true)
                        end
                    }
                )
                _xt2:CreateToggle(
                    {
                        Name = "Hide Other Pets",
                        Default = settingValue("HideOthersPets", false),
                        Flag = "CT2HidePets",
                        Callback = function (v)
                            setGameSetting("HideOthersPets", false, v == true)
                        end
                    }
                )
                _xt2:CreateToggle(
                    {
                        Name = "Small Pets",
                        Default = settingValue("SmallPets", false),
                        Flag = "CT2SmallPets",
                        Callback = function (v)
                            setGameSetting("SmallPets", false, v == true)
                        end
                    }
                )
                _xt2:CreateToggle(
                    {
                        Name = "Hide Mutation Effects",
                        Default = settingValue("MutationEffects", true),
                        Flag = "CT2HideMutations",
                        Callback = function (v)
                            setGameSetting("MutationEffects", true, v == true)
                        end
                    }
                )
                _xt2:CreateToggle({
                    Name = "Full Bright",
                    Default = false,
                    Flag = "CT2FullBright",
                    Callback = function (v)
                        pcall(setFullBright, v == true)
                    end
                })
                _xt2:CreateToggle({
                    Name = "No Effects",
                    Default = false,
                    Flag = "CT2NoEffects",
                    Callback = function (v)
                        pcall(setNoEffects, v == true)
                    end
                })
                _xt2:CreateSlider(
                    {
                        Name = "Max Zoom",
                        Min = 50,
                        Max = 1000,
                        Step = 10,
                        Default = math.clamp(LocalPlayer and LocalPlayer.CameraMaxZoomDistance or 128, 50, 1000),
                        Flag = "CT2MaxZoom",
                        Callback = function (v)
                            if LocalPlayer then
                                LocalPlayer.CameraMaxZoomDistance = math.clamp(tonumber(v) or 128, 50, 1000)
                            end
                        end
                    }
                )
                _xt2:CreateToggle(
                    {
                        Name = "Black Screen",
                        Default = false,
                        Flag = "CT2BlackScreen",
                        Callback = function (v)
                            pcall(function ()
                                game:GetService("RunService"):Set3dRenderingEnabled(v ~= true)
                            end)
                        end
                    }
                )
                _xt2:CreateSlider(
                    {
                        Name = "FPS Limit",
                        Desc = "0 = off",
                        Min = 0,
                        Max = 240,
                        Step = 5,
                        Default = 0,
                        Flag = "CT2FpsLimit",
                        Callback = function (v)
                            local n = math.floor(tonumber(v) or 0)
                            if setfpscap and (n > 0 or WorldState.Capped) then
                                WorldState.Capped = n > 0
                                pcall(setfpscap, n > 0 and math.max(n, 10) or 240)
                            end
                        end
                    }
                )
                _xt2:CreateSection("Rewards")
                local _rewardOpts = {
                    "Quests",
                    "Index",
                    "Daily Gift",
                    "Free Gift",
                    "Offline Cash",
                    "Garden Fruit",
                    "Moon Egg",
                    "Holiday Gifts",
                    "Holiday Wheel",
                    "Snowman"
                }
                for _, _v in ipairs(_rewardOpts) do
                    ClaimState.Kinds[_v] = true
                end
                _xt2:CreateToggle(
                    {
                        Name = "Auto Claim",
                        Desc = "Garden, Moon and Snowman only run while AutoChop is off",
                        Default = false,
                        Flag = "CT2AutoClaim",
                        Callback = function (v)
                            ClaimState.Enabled = v == true
                        end
                    }
                )
                _xt2:CreateDropdown(
                    {
                        Name = "Rewards",
                        Options = _rewardOpts,
                        Default = _rewardOpts,
                        Multi = true,
                        Flag = "CT2ClaimKinds",
                        Callback = function (v)
                            local set = {}
                            if type(v) == "table" then
                                for k,
                                val in pairs(v) do
                                    if type(k) == "string" and val == true then
                                        set[k] = true
                                    elseif type(val) == "string" then
                                        set[val] = true
                                    end
                                end
                            end
                            ClaimState.Kinds = set
                        end
                    }
                )
                _xt2:CreateLabel(
                    {
                        Name = "Claimed",
                        UpdateRate = 2,
                        Update = function ()
                            local ready = 0
                            for _,
                            q in pairs(attrJson("Quests")) do
                                if type(q) == "table" and q.done == true then
                                    ready = ready + 1
                                end
                            end
                            return ExtraState.Claimed .. " claimed | " .. ready .. " quests ready | " .. formatNum(LocalPlayer and LocalPlayer:GetAttribute("HolidaySpins") or 0) .. " spins"
                        end
                    }
                )
                _xt2:CreateToggle({
                    Name = "Auto Codes",
                    Default = false,
                    Flag = "CT2AutoCodes",
                    Callback = function (v)
                        ClaimState.Codes = v == true
                    end
                })
                _xt2:CreateSection("Equip")
                _xt2:CreateButton(
                    {
                        Name = "Equip Now",
                        Callback = function ()
                            local remotes = eggRemotes()
                            local remote = remotes and remotes:FindFirstChild("EquipBestPets")
                            if remote then
                                pcall(function ()
                                    remote:FireServer()
                                end)
                            end
                        end
                    }
                )
                _xt2:CreateToggle({
                    Name = "Best Axe",
                    Default = false,
                    Flag = "CT2WearAxe",
                    Callback = function (v)
                        EquipState.Axe = v == true
                    end
                })
                _xt2:CreateToggle({
                    Name = "Best Trail",
                    Default = false,
                    Flag = "CT2WearTrail",
                    Callback = function (v)
                        EquipState.Trail = v == true
                    end
                })
                _xt2:CreateToggle({
                    Name = "Best Mount",
                    Default = false,
                    Flag = "CT2WearMount",
                    Callback = function (v)
                        EquipState.Mount = v == true
                    end
                })
                _xt2:CreateToggle({
                    Name = "Auto Axe",
                    Desc = "Buy next axe with Time Points",
                    Default = false,
                    Flag = "CT2BuyAxe",
                    Callback = function (v)
                        EquipState.BuyAxe = v == true
                    end
                })
                _xt2:CreateToggle(
                    {
                        Name = "Auto Garden",
                        Desc = "Unlock or upgrade garden with Time Points",
                        Default = false,
                        Flag = "CT2BuyGarden",
                        Callback = function (v)
                            EquipState.BuyGarden = v == true
                        end
                    }
                )
                _xt2:CreateSection("Go To")
                local _placeOpts = {"Base", "Farm", "Sell Shop", "Training"}
                for _, _v in ipairs(zoneNames()) do
                    _placeOpts[#_placeOpts + 1] = _v
                end
                _xt2:CreateDropdown({
                    Name = "Place",
                    Options = _placeOpts,
                    Default = "Base",
                    Flag = "CT2GoPlace",
                    Callback = function (v)
                        GoState.Place = tostring(v or "Base")
                    end
                })
                _xt2:CreateButton({
                    Name = "Go",
                    Callback = function ()
                        goToPlace()
                    end
                })
                _xt2:CreateButton({
                    Name = "Stop Go",
                    Callback = function ()
                        GoState.Token = GoState.Token + 1
                    end
                })
                _xt2:CreateSection("Server")
                _xt2:CreateDropdown(
                    {
                        Name = "Hop Pick",
                        Options = {"Random", "Smallest"},
                        Default = "Random",
                        Flag = "CT2HopPick",
                        Callback = function (v)
                            HopState.Pick = tostring(v or "Random")
                        end
                    }
                )
                _xt2:CreateButton({
                    Name = "Hop Now",
                    Callback = function ()
                        hopNow()
                    end
                })
                _xt2:CreateButton({
                    Name = "Copy Job ID",
                    Callback = function ()
                        if setclipboard then
                            pcall(setclipboard, game.JobId)
                            extraNotify("Server", "Job ID copied")
                        end
                    end
                })
                _xt2:CreateLabel(
                    {
                        Name = "Server Info",
                        UpdateRate = 2,
                        Update = function ()
                            return #Players:GetPlayers() .. " players | " .. string.sub(tostring(game.JobId), 1, 8)
                        end
                    }
                )
                _xt2:CreateSection("Info")
                _xt2:CreateLabel({
                    Name = "Player Info",
                    UpdateRate = 2,
                    Update = function ()
                        return extraCashText()
                    end
                })
                _xt2:CreateLabel({
                    Name = "In Pen",
                    UpdateRate = 2,
                    Update = function ()
                        return extraPenText()
                    end
                })
                _xt2:CreateLabel({
                    Name = "Next Upgrades",
                    UpdateRate = 2,
                    Update = function ()
                        return extraNextUpgradeText()
                    end
                })
            end
            R[128] = R[119]
            R[129] = R[113]
            c130.v = "train"
            c131.v = "AutoTrain"
            c132.v = "Stands at your training log on the plot"
            R[128](R[129], c130.v, c131.v, c132.v)
            R[128] = R[113]
            R[129] = R[128];
            R[128] = R[128].CreateDropdown
            c130.v = {}
            c131.v = "Train mode"
            c130.v.Name = c131.v
            c131.v = "When nothing to chop = trains between trips. Always = stays at the log and only leaves (with AutoChop on) for a wanted mutation"
            c130.v.Desc = c131.v
            c131.v = {}
            c132.v = "When nothing to chop"
            c133.v = "Always"
            c131.v[1] = c132.v;
            c131.v[2] = c133.v
            c130.v.Options = c131.v
            c131.v = "When nothing to chop"
            c130.v.Default = c131.v
            c131.v = "CT2TrainMode"
            c130.v.Flag = c131.v
            c131.v = function (...)
                return P[125]({[0] = c120, [1] = c18}, ...)
            end
            c130.v.Callback = c131.v
            R[128](R[129], c130.v)
            R[128] = R[113]
            R[129] = R[128];
            R[128] = R[128].CreateToggle
            c130.v = {}
            c131.v = "Stop training for mutations"
            c130.v.Name = c131.v
            c131.v = "Leaves the log as soon as a wanted mutated tree stands or a wanted fruit lies on the ground (Wanted mutations list, or any mutation)"
            c130.v.Desc = c131.v
            c131.v = true
            c130.v.Default = c131.v
            c131.v = "CT2LeaveTrain"
            c130.v.Flag = c131.v
            c131.v = function (...)
                return P[126]({[0] = c18}, ...)
            end
            c130.v.Callback = c131.v
            R[128](R[129], c130.v)
            R[128] = R[113]
            R[129] = R[128];
            R[128] = R[128].CreateToggle
            c130.v = {}
            c131.v = "Auto tap training boosts"
            c130.v.Name = c131.v
            c131.v = "Taps the free boost buttons that pop up while training (x2, red x5...). Paid Robux pops are never touched"
            c130.v.Desc = c131.v
            c131.v = false
            c130.v.Default = c131.v
            c131.v = "CT2TrainPops"
            c130.v.Flag = c131.v
            c131.v = function (...)
                return P[127]({[0] = c18}, ...)
            end
            c130.v.Callback = c131.v
            R[128](R[129], c130.v)
            R[128] = R[119]
            R[129] = R[114]
            c130.v = "feed"
            c131.v = "AutoFeed Eggs"
            c132.v = "Mutated fruits go to an egg that lacks the mutation (never twice), plain fruits to the highest egg. A mutated fruit with no taker waits in the bag"
            R[128](R[129], c130.v, c131.v, c132.v)
            R[128] = R[114]
            R[129] = R[128];
            R[128] = R[128].CreateSlider
            c130.v = {}
            c131.v = "Feed every"
            c130.v.Name = c131.v
            c131.v = "With AutoChop on, goes home to feed once this many fruits are in the bag (a mutation an egg lacks is fed at once)"
            c130.v.Desc = c131.v
            c131.v = 1
            c130.v.Min = c131.v
            c131.v = 50
            c130.v.Max = c131.v
            c131.v = 1
            c130.v.Step = c131.v
            c132.v = c17.v
            c131.v = c132.v.feedBatch
            c130.v.Default = c131.v
            c131.v = "fruits"
            c130.v.Suffix = c131.v
            c131.v = "CT2FeedBatch"
            c130.v.Flag = c131.v
            c131.v = function (...)
                return P[128]({[0] = c17, [1] = c18}, ...)
            end
            c130.v.Callback = c131.v
            R[128](R[129], c130.v)
            R[128] = {}
            R[129] = 1
            c131.v = math
            c130.v = c131.v.max
            c131.v = 4
            c133.v = c13.v
            c132.v = c133.v.IncubatorPrices
            if not c132.v then
                pc = 1461
            else
                pc = 1457
            end
        elseif pc == 1457 then
            c134.v = c13.v
            c133.v = c134.v.IncubatorPrices
            c132.v = #c133.v
            pc = 1461
        elseif pc == 1461 then
            if c132.v then
                pc = 1463
            else
                pc = 1462
            end
        elseif pc == 1462 then
            c132.v = 4
            pc = 1463
        elseif pc == 1463 then
            c130.v = c130.v(c131.v, c132.v)
            c131.v = 1
            R[129] = R[129] - c131.v
            pc = 1475
        elseif pc == 1466 then
            c134.v = "Pen "
            c135.v = c132.v
            c133.v = c134.v .. c135.v
            c134.v = R[128]
            R[137] = R[128]
            c136.v = #R[137]
            R[137] = 1
            c135.v = c136.v + R[137]
            c134.v[c135.v] = c133.v
            pc = 1475
        elseif pc == 1475 then
            R[129] = R[129] + c131.v
            if (c131.v >= 0 and R[129] <= c130.v) or (c131.v < 0 and R[129] >= c130.v) then
                c132.v = R[129];
                pc = 1466
            else
                pc = 1476
            end
        elseif pc == 1476 then
            R[129] = R[122]
            c130.v = R[114]
            c131.v = "Egg to feed"
            c132.v = "Which pens get fed. Empty = all of them"
            c133.v = "CT2FeedPens"
            c134.v = "feedPens"
            c135.v = R[128]
            c136.v = function (...)
                return P[129](nil, ...)
            end
            R[129](c130.v, c131.v, c132.v, c133.v, c134.v, c135.v, c136.v)
            R[129] = R[114]
            c130.v = R[129];
            R[129] = R[129].CreateDropdown
            c131.v = {}
            c132.v = "Max mutation per egg"
            c131.v.Name = c132.v
            c132.v = "An egg with this many mutations gets no more mutated fruit (the game allows 15)"
            c131.v.Desc = c132.v
            c132.v = R[123]
            c133.v = 1
            c135.v = c17.v
            c134.v = c135.v.eggMaxMutations
            c132.v = c132.v(c133.v, c134.v)
            c131.v.Options = c132.v
            c132.v = tostring
            c134.v = c17.v
            c133.v = c134.v.eggMaxMutations
            c132.v = c132.v(c133.v)
            c131.v.Default = c132.v
            c132.v = "CT2MaxMut"
            c131.v.Flag = c132.v
            c132.v = function (...)
                return P[130]({[0] = c120, [1] = c17, [2] = c18}, ...)
            end
            c131.v.Callback = c132.v
            R[129](c130.v, c131.v)
            R[129] = R[119]
            c130.v = R[114]
            c131.v = "upPen"
            c132.v = "AutoUpgrade pen"
            c133.v = "Buys the next pen upgrade when you can pay (works from anywhere)"
            R[129](c130.v, c131.v, c132.v, c133.v)
            R[129] = R[114]
            c130.v = R[129];
            R[129] = R[129].CreateSection
            c131.v = "Plant a Fruit"
            R[129](c130.v, c131.v)
            R[129] = R[119]
            c130.v = R[114]
            c131.v = "plant"
            c132.v = "AutoPlant a Fruit"
            c133.v = "Plants your best plain fruit in the garden pot. Every 5 minutes the pot can ADD a mutation (they pile up, never twice the same). The fruit is taken back by the rules below"
            R[129](c130.v, c131.v, c132.v, c133.v)
            R[129] = R[114]
            c130.v = R[129];
            R[129] = R[129].CreateDropdown
            c131.v = {}
            c132.v = "Take at X mutations"
            c131.v.Name = c132.v
            c132.v = "The fruit stays in the pot until it has this many mutations (1 = take at the first one)"
            c131.v.Desc = c132.v
            c132.v = R[123]
            c133.v = 1
            c135.v = c17.v
            c134.v = c135.v.eggMaxMutations
            c132.v = c132.v(c133.v, c134.v)
            c131.v.Options = c132.v
            c132.v = "1"
            c131.v.Default = c132.v
            c132.v = "CT2PlantCount"
            c131.v.Flag = c132.v
            c132.v = function (...)
                return P[131]({[0] = c120, [1] = c18}, ...)
            end
            c131.v.Callback = c132.v
            R[129](c130.v, c131.v)
            R[129] = R[122]
            c130.v = R[114]
            c131.v = "Or take early on"
            c132.v = "Optional: also take the fruit as soon as it gets one of these, even before X. Giant uses the % below"
            c133.v = "CT2PlantMut"
            c134.v = "plantMut"
            c135.v = R[127]
            R[129](c130.v, c131.v, c132.v, c133.v, c134.v, c135.v)
            R[129] = R[114]
            c130.v = R[129];
            R[129] = R[129].CreateInput
            c131.v = {}
            c132.v = "Giant %"
            c131.v.Name = c132.v
            c132.v = "Minimum size to take back when Giant is picked (100 to 1000)"
            c131.v.Desc = c132.v
            c132.v = "100"
            c131.v.Default = c132.v
            c132.v = true
            c131.v.Numeric = c132.v
            c132.v = "CT2GiantPct"
            c131.v.Flag = c132.v
            c132.v = function (...)
                return P[132]({[0] = c18}, ...)
            end
            c131.v.Callback = c132.v
            R[129](c130.v, c131.v)
            R[129] = R[119]
            c130.v = R[115]
            c131.v = "take"
            c132.v = "AutoTake eggs"
            c133.v = "Takes an incubator egg to the pen. The rules below add up: any one of them is enough, and a finished egg is always taken"
            R[129](c130.v, c131.v, c132.v, c133.v)
            R[129] = R[115]
            c130.v = R[129];
            R[129] = R[129].CreateDropdown
            c131.v = {}
            c132.v = "If there is X mutation"
            c131.v.Name = c132.v
            c132.v = "Takes the egg once it has at least this many mutations"
            c131.v.Desc = c132.v
            c132.v = R[123]
            c133.v = 1
            c135.v = c17.v
            c134.v = c135.v.eggMaxMutations
            c135.v = "Off"
            c132.v = c132.v(c133.v, c134.v, c135.v)
            c131.v.Options = c132.v
            c132.v = "Off"
            c131.v.Default = c132.v
            c132.v = "CT2TakeMut"
            c131.v.Flag = c132.v
            c132.v = function (...)
                return P[133]({[0] = c120, [1] = c18}, ...)
            end
            c131.v.Callback = c132.v
            R[129](c130.v, c131.v)
            R[129] = R[115]
            c130.v = R[129];
            R[129] = R[129].CreateInput
            c131.v = {}
            c132.v = "Level to take"
            c131.v.Name = c132.v
            c133.v = "Takes the egg once it reaches this level (1 to "
            R[137] = c13.v
            c136.v = R[137].Eggs
            c135.v = #c136.v
            c136.v = "). 0 = off"
            c134.v = c135.v .. c136.v
            c132.v = c133.v .. c134.v
            c131.v.Desc = c132.v
            c132.v = "0"
            c131.v.Default = c132.v
            c132.v = true
            c131.v.Numeric = c132.v
            c132.v = "CT2TakeLevel"
            c131.v.Flag = c132.v
            c132.v = function (...)
                return P[134]({[0] = c18}, ...)
            end
            c131.v.Callback = c132.v
            R[129](c130.v, c131.v)
            R[129] = R[115]
            c130.v = R[129];
            R[129] = R[129].CreateSection
            c131.v = "Info Eggs"
            R[129](c130.v, c131.v)
            R[129] = 1
            c131.v = R[128]
            c130.v = #c131.v
            c131.v = 1
            R[129] = R[129] - c131.v
            pc = 1685
        elseif pc == 1668 then
            c133.v = R[115]
            c134.v = c133.v;
            c133.v = c133.v.CreateLabel
            c135.v = {}
            R[137] = "Pen "
            R[138] = c132.v
            c136.v = R[137] .. R[138]
            c135.v.Name = c136.v
            c136.v = function (...)
                return P[135]({[0] = c124, [1] = c132}, ...)
            end
            c135.v.Update = c136.v
            c136.v = 2
            c135.v.UpdateRate = c136.v
            c133.v(c134.v, c135.v)
            c132 = {v = c132.v}
            c133 = {v = c133.v}
            c134 = {v = c134.v}
            c135 = {v = c135.v}
            c136 = {v = c136.v}
            pc = 1685
        elseif pc == 1685 then
            R[129] = R[129] + c131.v
            if (c131.v >= 0 and R[129] <= c130.v) or (c131.v < 0 and R[129] >= c130.v) then
                c132.v = R[129];
                pc = 1668
            else
                pc = 1686
            end
        elseif pc == 1686 then
            R[129] = R[115]
            c130.v = R[129];
            R[129] = R[129].CreateSection
            c131.v = "Pen"
            R[129](c130.v, c131.v)
            R[129] = R[119]
            c130.v = R[115]
            c131.v = "place"
            c132.v = "Auto Place Eggs"
            c133.v = "Puts the eggs from your bag in the pen"
            R[129](c130.v, c131.v, c132.v, c133.v)
            R[129] = R[119]
            c130.v = R[115]
            c131.v = "hatch"
            c132.v = "Auto Hatch"
            c133.v = "Hatches pen eggs when their timer ends"
            R[129](c130.v, c131.v, c132.v, c133.v)
            R[129] = R[119]
            c130.v = R[115]
            c131.v = "equipBest"
            c132.v = "Equip Best Pets"
            c133.v = "Fills the pen with your best pets"
            R[129](c130.v, c131.v, c132.v, c133.v)
            R[129] = R[119]
            c130.v = R[115]
            c131.v = "sell"
            c132.v = "Auto Sell"
            c133.v = "Sells bag pets up to Max Rarity in Auto Sell section, Keep Mutated / Giant / Best"
            R[129](c130.v, c131.v, c132.v, c133.v)
            R[129] = R[122]
            c130.v = R[115]
            c131.v = "Rarities to sell (old, unused)"
            c132.v = nil
            c133.v = "CT2SellTiers"
            c134.v = "sellTiers"
            c136.v = table
            c135.v = c136.v.clone
            R[137] = c13.v
            c136.v = R[137].Tiers
            _res = table.pack(c135.v(c136.v))
            top = 135 + _res.n - 1
            for _i = 1, _res.n do
                setReg(135 + _i - 1, _res[_i])
            end
            _n = top - 130 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(130 + _i - 1)
            end
            R[129](table.unpack(_args, 1, _n))
            R[129] = R[119]
            c130.v = R[116]
            c131.v = "trail"
            c132.v = "AutoBuy best trail"
            c133.v = "Buys the best trail you can pay and wears it (works from anywhere)"
            R[129](c130.v, c131.v, c132.v, c133.v)
            R[129] = R[119]
            c130.v = R[116]
            c131.v = "buyMount"
            c132.v = "AutoBuy Mount"
            c133.v = "Checks the shop (3 mounts, new set every 5 minutes) and buys what the two lists allow. Both empty = only a mount better than yours"
            R[129](c130.v, c131.v, c132.v, c133.v)
            R[129] = {}
            c130.v = ipairs
            c132.v = c15.v
            c131.v = c132.v.List
            c130.v, c131.v, c132.v = c130.v(c131.v)
            pc = 1777
        elseif pc == 1764 then
            c136.v = c134.v
            c135.v = c136.v.Price
            if not c135.v then
                pc = 1777
            else
                pc = 1767
            end
        elseif pc == 1767 then
            c136.v = c134.v
            c135.v = c136.v.Key
            c136.v = R[129]
            R[139] = R[129]
            R[138] = #R[139]
            R[139] = 1
            R[137] = R[138] + R[139]
            c136.v[R[137]] = c135.v
            pc = 1777
        elseif pc == 1777 then
            c133.v, c134.v = c130.v(c131.v, c132.v)
            if c133.v ~= nil then
                c132.v = c133.v;
                pc = 1764
            else
                pc = 1779
            end
        elseif pc == 1779 then
            c130.v = R[122]
            c131.v = R[116]
            c132.v = "Mount to buy"
            c133.v = "Buys these as soon as they are in the shop"
            c134.v = "CT2MountPick"
            c135.v = "mountPick"
            c136.v = R[129]
            c130.v(c131.v, c132.v, c133.v, c134.v, c135.v, c136.v)
            c130.v = R[122]
            c131.v = R[116]
            c132.v = "Rarity to buy"
            c133.v = "Buys any mount of these rarities when it shows up"
            c134.v = "CT2MountRarity"
            c135.v = "mountRarity"
            c136.v = {}
            R[137] = "Common"
            R[138] = "Uncommon"
            R[139] = "Rare"
            R[140] = "Epic"
            R[141] = "Legendary"
            R[142] = "Mythic"
            R[143] = "Secret"
            R[144] = "Supreme"
            R[145] = "Celestial"
            c136.v[1] = R[137];
            c136.v[2] = R[138];
            c136.v[3] = R[139];
            c136.v[4] = R[140];
            c136.v[5] = R[141];
            c136.v[6] = R[142];
            c136.v[7] = R[143];
            c136.v[8] = R[144];
            c136.v[9] = R[145]
            c130.v(c131.v, c132.v, c133.v, c134.v, c135.v, c136.v)
            c130.v = R[119]
            c131.v = R[116]
            c132.v = "autoMount"
            c133.v = "AutoMount"
            c134.v = "Equips your best mount each time you get a better one"
            c130.v(c131.v, c132.v, c133.v, c134.v) do
                R[116]:CreateSection("Training")
                R[116]:CreateToggle(
                    {
                        Name = "Auto Upgrade Training",
                        Desc = "Fire TrainUpgrade every 1s",
                        Default = false,
                        Flag = "CT2AutoUpgradeTraining",
                        Callback = function (v)
                            TrainUpgradeState.Enabled = v == true
                            if TrainUpgradeState.Enabled then
                                startTrainUpgradeLoop()
                            end
                        end
                    }
                )
            end
            c130.v = function (...)
                return P[136]({[0] = c118, [1] = c18, [2] = c109, [3] = c106}, ...)
            end
            c131.v = R[117]
            c132.v = c131.v;
            c131.v = c131.v.CreateToggle
            c133.v = {}
            c134.v = "Stop on rollback"
            c133.v.Name = c134.v
            c134.v = "Turns everything off if the server snaps you back"
            c133.v.Desc = c134.v
            c134.v = true
            c133.v.Default = c134.v
            c134.v = "CT2Safety"
            c133.v.Flag = c134.v
            c134.v = function (...)
                return P[138]({[0] = c18}, ...)
            end
            c133.v.Callback = c134.v
            c131.v(c132.v, c133.v)
            c131.v = R[117]
            c132.v = c131.v;
            c131.v = c131.v.CreateToggle
            c133.v = {}
            c134.v = "Use travel buttons"
            c133.v.Name = c134.v
            c134.v = "Takes the game's own Trees / Base travel instead of walking the long way"
            c133.v.Desc = c134.v
            c134.v = true
            c133.v.Default = c134.v
            c134.v = "CT2Travel"
            c133.v.Flag = c134.v
            c134.v = function (...)
                return P[139]({[0] = c18}, ...)
            end
            c133.v.Callback = c134.v
            c131.v(c132.v, c133.v)
            c131.v = false
            c132.v = 0
            c133.v = R[117]
            c134.v = c133.v;
            c133.v = c133.v.CreateToggle
            c135.v = {}
            c136.v = "Anti-AFK"
            c135.v.Name = c136.v
            c136.v = true
            c135.v.Default = c136.v
            c136.v = "CT2AntiAfk"
            c135.v.Flag = c136.v
            c136.v = function (...)
                return P[140]({[0] = c131, [1] = c132, [2] = c18, [3] = c6}, ...)
            end
            c135.v.Callback = c136.v
            c133.v(c134.v, c135.v)
            c133.v = R[117]
            c134.v = c133.v;
            c133.v = c133.v.CreateButton
            c135.v = {}
            c136.v = "Stop everything"
            c135.v.Name = c136.v
            c136.v = "octagon-x"
            c135.v.Icon = c136.v
            c136.v = c130.v
            c135.v.Callback = c136.v
            c133.v(c134.v, c135.v)
            c133.v = R[117]
            c134.v = c133.v;
            c133.v = c133.v.CreateKeybind
            c135.v = {}
            c136.v = "Menu key"
            c135.v.Name = c136.v
            c136.v = "RightControl"
            c135.v.Default = c136.v
            c136.v = "CT2MenuKey"
            c135.v.Flag = c136.v
            c136.v = function (...)
                return P[143]({[0] = c110}, ...)
            end
            c135.v.OnChanged = c136.v
            c133.v(c134.v, c135.v)
            c133.v = R[117]
            c134.v = c133.v;
            c133.v = c133.v.CreateConfigManager
            c135.v = {}
            c136.v = "Configs"
            c135.v.Name = c136.v
            c133.v(c134.v, c135.v)
            c133.v = {}
            c135.v = c8.v
            c134.v = c135.v.Idled
            c135.v = c134.v;
            c134.v = c134.v.Connect
            c136.v = function (...)
                return P[145]({[0] = c131, [1] = c7}, ...)
            end
            c134.v = c134.v(c135.v, c136.v)
            c135.v = c133.v
            c136.v = 1
            c135.v[c136.v] = c134.v
            c134.v = nil
            c135.v = nil
            c136.v = 0
            R[138] = c2.v
            R[137] = R[138].Heartbeat
            R[138] = R[137];
            R[137] = R[137].Connect
            R[139] = function (...)
                return P[147]({
                    [0] = c27,
                    [1] = c134,
                    [2] = c135,
                    [3] = c136,
                    [4] = c18,
                    [5] = c104,
                    [6] = c20,
                    [7] = c28,
                    [8] = c130,
                    [9] = c109
                }, ...)
            end
            R[137] = R[137](R[138], R[139])
            R[138] = c133.v
            R[139] = 2
            R[138][R[139]] = R[137]
            R[137] = c11.v
            R[138] = R[137];
            R[137] = R[137].FindFirstChild
            R[139] = "TrainPop"
            R[137] = R[137](R[138], R[139])
            if not R[137] then
                pc = 1960
            else
                pc = 1950
            end
        elseif pc == 1950 then
            R[139] = c11.v
            R[138] = R[139].TrainPop
            R[137] = R[138].OnClientEvent
            R[138] = R[137];
            R[137] = R[137].Connect
            R[139] = function (...)
                return P[149]({[0] = c18, [1] = c17, [2] = c11}, ...)
            end
            R[137] = R[137](R[138], R[139])
            R[138] = c133.v
            R[139] = 4
            R[138][R[139]] = R[137]
            pc = 1960
        elseif pc == 1960 then
            do
                local raw = nil
                if readfile then
                    local ok, result = pcall(readfile, "SphinxChopEgg_State.json")
                    if ok then
                        raw = result
                    end
                end
                if type(raw) == "string" and #raw > 2 then
                    local ok, data = pcall(function ()
                        return game:GetService("HttpService"):JSONDecode(raw)
                    end)
                    if ok and type(data) == "table" and os.time() - (tonumber(data.t) or 0) < 600 then
                        if writefile then
                            pcall(writefile, "SphinxChopEgg_State.json", "")
                        end
                        local flags = c109.v and c109.v.Flags
                        local function setFlag(name, value)
                            local flag = flags and flags[name]
                            if flag and flag.Set then
                                pcall(flag.Set, flag, value)
                            end
                        end
                        if data.zone then
                            setFlag("CT2Zone", data.zone)
                        end
                        if data.maxChop then
                            setFlag("CT2MaxChop", data.maxChop)
                        end
                        setFlag("CT2ChopMut", data.wanted or {})
                        local wantedSet = {}
                        for _, name in ipairs(data.wanted or {}) do
                            wantedSet[name] = true
                        end
                        c18.v.chopMut = wantedSet
                        setFlag("CT2Priority1", (data.priority1 and data.priority1 ~= "") and data.priority1 or "None")
                        setFlag("CT2Priority2", (data.priority2 and data.priority2 ~= "") and data.priority2 or "None")
                        setFlag("CT2Priority3", (data.priority3 and data.priority3 ~= "") and data.priority3 or "None")
                        c18.v.priority1 = data.priority1 or ""
                        c18.v.priority2 = data.priority2 or ""
                        c18.v.priority3 = data.priority3 or ""
                        c18.v.priorityExtra = type(data.priorityExtra) == "table" and data.priorityExtra or {}
                        for _pi, _pv in ipairs(c18.v.priorityExtra) do
                            setFlag("CT2Priority" .. (_pi + 3), _pv ~= "" and _pv or "None")
                        end
                        setFlag("CT2MinGiantPct", tostring(data.minGiantPct or 0))
                        c18.v.minGiantPct = tonumber(data.minGiantPct) or 0
                        setFlag("CT2UnderZone", data.underZone == true)
                        setFlag("CT2TakeAbove", data.takeAbove == true)
                        setFlag("CT2PreferAbove", data.preferAbove == true)
                        setFlag("CT2GetFruitMutation", data.getFruitMutation == true)
                        setFlag("CT2MutationOnly", data.mutationOnly == true)
                        c18.v.mutationOnly = data.mutationOnly == true
                        setFlag("CT2HopNoWanted", data.hopNoWanted == true)
                        c18.v.hopNoWanted = data.hopNoWanted == true
                        setFlag("CT2HopTimeout", tostring(data.hopTimeout or 20))
                        c18.v.hopTimeout = math.clamp(tonumber(data.hopTimeout) or 20, 0, 600)
                        setFlag("CT2AutoSellMutation", data.autoSellMutations or {})
                        local autoSellSet = {}
                        for _, name in ipairs(data.autoSellMutations or {}) do
                            autoSellSet[name] = true
                        end
                        AutoSellState.List = autoSellSet
                        setFlag("CT2AutoSellFruit", data.autoSellFruit == true)
                        AutoSellState.Enabled = data.autoSellFruit == true
                        if AutoSellState.Enabled then
                            startAutoSellLoop()
                        end
                        setFlag("CT2Hover", data.hover ~= false)
                        if data.timeRejoin then
                            setFlag("CT2TimeRejoin", tostring(data.timeRejoin))
                        end
                        ServerState.TimeRejoin = tostring(data.timeRejoin or ServerState.TimeRejoin)
                        setFlag("CT2RejoinAfter", data.rejoinAfter == true)
                        ServerState.RejoinAfter = data.rejoinAfter == true
                        if ServerState.RejoinAfter then
                            local seconds = parseRejoinTime(ServerState.TimeRejoin)
                            ServerState.Deadline = seconds and os.clock() + seconds or nil
                        end
                        if data.chop then
                            setFlag("CT2Chop", true)
                            if not c18.v.chop then
                                c18.v.chop = true
                                pcall(c108.v)
                            end
                        end
                        if data.choc then
                            setFlag("CT2Choc", true)
                            if not c18.v.choc then
                                c18.v.choc = true
                                pcall(c108.v)
                            end
                        end
                        if data.gift then
                            setFlag("CT2Gift", true)
                            if not c18.v.gift then
                                c18.v.gift = true
                                pcall(c108.v)
                            end
                        end
                        if data.train then
                            setFlag("CT2Train", true)
                            if not c18.v.train then
                                c18.v.train = true
                                pcall(c108.v)
                            end
                        end
                    end
                end
            end
            R[138] = c8.v
            R[137] = R[138].CharacterAdded
            R[138] = R[137];
            R[137] = R[137].Connect
            R[139] = function (...)
                return P[151]({[0] = c18, [1] = c134}, ...)
            end
            R[137] = R[137](R[138], R[139])
            R[138] = c133.v
            R[139] = 3
            R[138][R[139]] = R[137]
            R[137] = {}
            R[138] = c18.v
            R[137].state = R[138]
            R[139] = c109.v
            R[138] = R[139].Flags
            R[137].flags = R[138]
            R[138] = function (...)
                return P[152]({
                    [0] = c130,
                    [1] = c18,
                    [2] = c131,
                    [3] = c133,
                    [4] = c41,
                    [5] = c110,
                    [6] = c9
                }, ...)
            end
            R[137].unload = R[138]
            R[138] = c9.v
            R[138].Sphinx_ChopEgg = R[137]
            R[137] = c108.v
            R[137]()
            c2 = {v = c2.v}
            c3 = {v = c3.v}
            c4 = {v = c4.v}
            c5 = {v = c5.v}
            c6 = {v = c6.v}
            c7 = {v = c7.v}
            c8 = {v = c8.v}
            c9 = {v = c9.v}
            c10 = {v = c10.v}
            c11 = {v = c11.v}
            c13 = {v = c13.v}
            c14 = {v = c14.v}
            c15 = {v = c15.v}
            c16 = {v = c16.v}
            c17 = {v = c17.v}
            c18 = {v = c18.v}
            c19 = {v = c19.v}
            c20 = {v = c20.v}
            c21 = {v = c21.v}
            c22 = {v = c22.v}
            c23 = {v = c23.v}
            c24 = {v = c24.v}
            c25 = {v = c25.v}
            c26 = {v = c26.v}
            c27 = {v = c27.v}
            c28 = {v = c28.v}
            c29 = {v = c29.v}
            c30 = {v = c30.v}
            c31 = {v = c31.v}
            c32 = {v = c32.v}
            c33 = {v = c33.v}
            c34 = {v = c34.v}
            c35 = {v = c35.v}
            c36 = {v = c36.v}
            c37 = {v = c37.v}
            c38 = {v = c38.v}
            c39 = {v = c39.v}
            c40 = {v = c40.v}
            c41 = {v = c41.v}
            c42 = {v = c42.v}
            c43 = {v = c43.v}
            c44 = {v = c44.v}
            c45 = {v = c45.v}
            c46 = {v = c46.v}
            c47 = {v = c47.v}
            c48 = {v = c48.v}
            c49 = {v = c49.v}
            c50 = {v = c50.v}
            c51 = {v = c51.v}
            c52 = {v = c52.v}
            c53 = {v = c53.v}
            c54 = {v = c54.v}
            c56 = {v = c56.v}
            c57 = {v = c57.v}
            c58 = {v = c58.v}
            c59 = {v = c59.v}
            c60 = {v = c60.v}
            c61 = {v = c61.v}
            c62 = {v = c62.v}
            c63 = {v = c63.v}
            c64 = {v = c64.v}
            c65 = {v = c65.v}
            c66 = {v = c66.v}
            c67 = {v = c67.v}
            c68 = {v = c68.v}
            c69 = {v = c69.v}
            c70 = {v = c70.v}
            c71 = {v = c71.v}
            c72 = {v = c72.v}
            c73 = {v = c73.v}
            c74 = {v = c74.v}
            c75 = {v = c75.v}
            c76 = {v = c76.v}
            c77 = {v = c77.v}
            c78 = {v = c78.v}
            c79 = {v = c79.v}
            c81 = {v = c81.v}
            c83 = {v = c83.v}
            c84 = {v = c84.v}
            c85 = {v = c85.v}
            c88 = {v = c88.v}
            c90 = {v = c90.v}
            c94 = {v = c94.v}
            c96 = {v = c96.v}
            c99 = {v = c99.v}
            c102 = {v = c102.v}
            c103 = {v = c103.v}
            c104 = {v = c104.v}
            c105 = {v = c105.v}
            c106 = {v = c106.v}
            c107 = {v = c107.v}
            c108 = {v = c108.v}
            c109 = {v = c109.v}
            c110 = {v = c110.v}
            c118 = {v = c118.v}
            c120 = {v = c120.v}
            c121 = {v = c121.v}
            c124 = {v = c124.v}
            c125 = {v = c125.v}
            c130 = {v = c130.v}
            c131 = {v = c131.v}
            c132 = {v = c132.v}
            c133 = {v = c133.v}
            c134 = {v = c134.v}
            c135 = {v = c135.v}
            c136 = {v = c136.v}
            return
        else
            break
        end
    end
end
P[1] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c0, c1, c2
    c0 = {v = a0}
    c1 = {v = nil}
    c2 = {v = nil}
    local pc = 0
    while true do
        if pc == 0 then
            c1.v, c2.v = nil
            R[4] = task
            R[3] = R[4].spawn
            R[4] = function (...)
                return P[2]({[0] = c0, [1] = c1, [2] = c2}, ...)
            end
            R[3](R[4])
            R[4] = os
            R[3] = R[4].clock
            R[3] = R[3]()
            pc = 12
        elseif pc == 12 then
            R[5] = c2.v
            R[4] = not R[5]
            if not R[4] then
                pc = 24
            else
                pc = 16
            end
        elseif pc == 16 then
            R[7] = os
            R[6] = R[7].clock
            R[6] = R[6]()
            R[7] = R[3]
            R[5] = R[6] - R[7]
            R[6] = 10
            R[4] = R[5] < R[6]
            pc = 24
        elseif pc == 24 then
            if not R[4] then
                pc = 29
            else
                pc = 25
            end
        elseif pc == 25 then
            R[5] = task
            R[4] = R[5].wait
            R[4]()
            pc = 12
        elseif pc == 29 then
            R[4] = c1.v
            return R[4]
        elseif pc == 31 then
            return
        else
            break
        end
    end
end
P[2] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 1
    while true do
        if pc == 1 then
            R[0] = setthreadidentity
            if not R[0] then
                pc = 9
            else
                pc = 4
            end
        elseif pc == 4 then
            R[0] = pcall
            R[1] = setthreadidentity
            R[2] = 2
            R[0](R[1], R[2])
            pc = 9
        elseif pc == 9 then
            R[0] = pcall
            R[1] = require
            R[2] = up[0].v
            R[0], R[1] = R[0](R[1], R[2])
            R[2] = R[0]
            if not R[2] then
                pc = 16
            else
                pc = 15
            end
        elseif pc == 15 then
            R[2] = R[1]
            pc = 16
        elseif pc == 16 then
            if R[2] then
                pc = 18
            else
                pc = 17
            end
        elseif pc == 17 then
            R[2] = nil
            pc = 18
        elseif pc == 18 then
            R[3] = true
            up[1].v = R[2]
            up[2].v = R[3]
            return
        else
            break
        end
    end
end
P[3] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[3] = os
            R[2] = R[3].clock
            R[2] = R[2]()
            R[4] = up[0].v
            R[5] = R[0]
            R[3] = R[4][R[5]]
            if R[3] then
                pc = 9
            else
                pc = 8
            end
        elseif pc == 8 then
            R[3] = 0
            pc = 9
        elseif pc == 9 then
            R[1] = R[3] <= R[2]
            return R[1]
        elseif pc == 11 then
            return
        else
            break
        end
    end
end
P[4] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local pc = 1
    R[4] = os
    R[3] = R[4].clock
    R[3] = R[3]()
    R[4] = R[1]
    R[2] = R[3] + R[4]
    R[3] = up[0].v
    R[4] = R[0]
    R[3][R[4]] = R[2]
    return
end
P[5] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 1
    while true do
        if pc == 1 then
            R[0] = workspace
            R[1] = R[0];
            R[0] = R[0].GetServerTimeNow
            _res = table.pack(R[0](R[1]))
            top = 0 + _res.n - 1
            for _i = 1, _res.n do
                setReg(0 + _i - 1, _res[_i])
            end
            _n = top - 0 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(0 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 6 then
            return
        else
            break
        end
    end
end
P[6] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[2] = R[1];
            R[1] = R[1].GetAttribute
            R[3] = R[0]
            _res = table.pack(R[1](R[2], R[3]))
            top = 1 + _res.n - 1
            for _i = 1, _res.n do
                setReg(1 + _i - 1, _res[_i])
            end
            _n = top - 1 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(1 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 5 then
            return
        else
            break
        end
    end
end
P[7] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            R[1] = R[0];
            R[0] = R[0].FindFirstChild
            R[2] = "Wallet"
            R[0] = R[0](R[1], R[2])
            R[1] = R[0]
            if not R[1] then
                pc = 13
            else
                pc = 7
            end
        elseif pc == 7 then
            R[2] = R[0]
            R[3] = R[2];
            R[2] = R[2].FindFirstChild
            R[4] = "Cash"
            R[2] = R[2](R[3], R[4])
            R[1] = R[2]
            pc = 13
        elseif pc == 13 then
            R[2] = R[1]
            if not R[2] then
                pc = 18
            else
                pc = 15
            end
        elseif pc == 15 then
            R[3] = R[1]
            R[2] = R[3].Value
            pc = 18
        elseif pc == 18 then
            if R[2] then
                pc = 20
            else
                pc = 19
            end
        elseif pc == 19 then
            R[2] = 0
            pc = 20
        elseif pc == 20 then
            return R[2]
        elseif pc == 21 then
            return
        else
            break
        end
    end
end
P[8] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 1
    while true do
        if pc == 1 then
            R[1] = pcall
            R[3] = up[0].v
            R[2] = R[3].JSONDecode
            R[3] = up[0].v
            R[5] = up[1].v
            R[6] = R[0]
            R[5] = R[5](R[6])
            R[4] = R[5]
            if R[4] then
                pc = 11
            else
                pc = 10
            end
        elseif pc == 10 then
            R[4] = "[]"
            pc = 11
        elseif pc == 11 then
            R[1], R[2] = R[1](R[2], R[3], R[4])
            R[3] = R[1]
            if not R[3] then
                pc = 19
            else
                pc = 14
            end
        elseif pc == 14 then
            R[4] = type
            R[5] = R[2]
            R[4] = R[4](R[5])
            R[5] = "table"
            R[3] = R[4] == R[5]
            pc = 19
        elseif pc == 19 then
            if not R[3] then
                pc = 21
            else
                pc = 20
            end
        elseif pc == 20 then
            R[3] = R[2]
            pc = 21
        elseif pc == 21 then
            if R[3] then
                pc = 23
            else
                pc = 22
            end
        elseif pc == 22 then
            R[3] = {}
            pc = 23
        elseif pc == 23 then
            return R[3]
        elseif pc == 24 then
            return
        else
            break
        end
    end
end
P[9] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[0] = R[1].Character
            R[1] = R[0]
            if not R[1] then
                pc = 10
            else
                pc = 5
            end
        elseif pc == 5 then
            R[2] = R[0]
            R[3] = R[2];
            R[2] = R[2].FindFirstChildOfClass
            R[4] = "Humanoid"
            R[2] = R[2](R[3], R[4])
            R[1] = R[2]
            pc = 10
        elseif pc == 10 then
            R[2] = R[0]
            if not R[2] then
                pc = 17
            else
                pc = 12
            end
        elseif pc == 12 then
            R[3] = R[0]
            R[4] = R[3];
            R[3] = R[3].FindFirstChild
            R[5] = "HumanoidRootPart"
            R[3] = R[3](R[4], R[5])
            R[2] = R[3]
            pc = 17
        elseif pc == 17 then
            R[3] = R[1]
            if not R[3] then
                pc = 20
            else
                pc = 19
            end
        elseif pc == 19 then
            R[3] = R[2]
            pc = 20
        elseif pc == 20 then
            if not R[3] then
                pc = 27
            else
                pc = 21
            end
        elseif pc == 21 then
            R[5] = R[1]
            R[4] = R[5].Health
            R[5] = 0
            R[3] = R[5] < R[4]
            pc = 27
        elseif pc == 27 then
            if not R[3] then
                pc = 32
            else
                pc = 28
            end
        elseif pc == 28 then
            R[3] = R[0]
            R[4] = R[1]
            R[5] = R[2]
            return R[3], R[4], R[5]
        elseif pc == 32 then
            return
        else
            break
        end
    end
end
P[10] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[4] = R[0]
            R[3] = R[4].X
            R[5] = R[1]
            R[4] = R[5].X
            R[2] = R[3] - R[4]
            R[5] = R[0]
            R[4] = R[5].Z
            R[6] = R[1]
            R[5] = R[6].Z
            R[3] = R[4] - R[5]
            R[5] = math
            R[4] = R[5].sqrt
            R[7] = R[2]
            R[8] = R[2]
            R[6] = R[7] * R[8]
            R[8] = R[3]
            R[9] = R[3]
            R[7] = R[8] * R[9]
            R[5] = R[6] + R[7]
            _res = table.pack(R[4](R[5]))
            top = 4 + _res.n - 1
            for _i = 1, _res.n do
                setReg(4 + _i - 1, _res[_i])
            end
            _n = top - 4 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(4 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 29 then
            return
        else
            break
        end
    end
end
P[11] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 1
    while true do
        if pc == 1 then
            R[0] = workspace
            R[1] = R[0];
            R[0] = R[0].FindFirstChild
            R[2] = "Plots"
            R[0] = R[0](R[1], R[2])
            R[1] = up[0].v
            R[2] = "PlotId"
            R[1] = R[1](R[2])
            R[2] = R[0]
            if not R[2] then
                pc = 12
            else
                pc = 11
            end
        elseif pc == 11 then
            R[2] = R[1]
            pc = 12
        elseif pc == 12 then
            if not R[2] then
                pc = 21
            else
                pc = 13
            end
        elseif pc == 13 then
            R[3] = R[0]
            R[4] = R[3];
            R[3] = R[3].FindFirstChild
            R[6] = "Plot"
            R[7] = R[1]
            R[5] = R[6] .. R[7]
            R[3] = R[3](R[4], R[5])
            R[2] = R[3]
            pc = 21
        elseif pc == 21 then
            return R[2]
        elseif pc == 22 then
            return
        else
            break
        end
    end
end
P[12] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            R[0] = R[0]()
            R[1] = R[0]
            if not R[1] then
                pc = 10
            else
                pc = 4
            end
        elseif pc == 4 then
            R[2] = R[0]
            R[3] = R[2];
            R[2] = R[2].FindFirstChild
            R[4] = "Plate"
            R[2] = R[2](R[3], R[4])
            R[1] = R[2]
            pc = 10
        elseif pc == 10 then
            R[3] = R[1]
            R[2] = not R[3]
            if not R[2] then
                pc = 15
            else
                pc = 14
            end
        elseif pc == 14 then
            return
        elseif pc == 15 then
            R[3] = Vector3
            R[2] = R[3].new
            R[5] = R[1]
            R[4] = R[5].Position
            R[3] = R[4].X
            R[4] = 3
            R[7] = R[1]
            R[6] = R[7].Position
            R[5] = R[6].Z
            R[2] = R[2](R[3], R[4], R[5])
            R[5] = R[2]
            R[4] = R[5].Z
            R[5] = 0
            R[3] = R[4] < R[5]
            if not R[3] then
                pc = 45
            else
                pc = 34
            end
        elseif pc == 34 then
            R[5] = Vector3
            R[4] = R[5].new
            R[5] = 0
            R[6] = 0
            R[8] = 1
            R[7] = -R[8]
            R[4] = R[4](R[5], R[6], R[7])
            R[3] = R[4]
            pc = 45
        elseif pc == 45 then
            if R[3] then
                pc = 56
            else
                pc = 47
            end
        elseif pc == 47 then
            R[5] = Vector3
            R[4] = R[5].new
            R[5] = 0
            R[6] = 0
            R[7] = 1
            R[4] = R[4](R[5], R[6], R[7])
            R[3] = R[4]
            pc = 56
        elseif pc == 56 then
            R[5] = R[2]
            R[7] = R[3]
            R[11] = R[1]
            R[10] = R[11].Size
            R[9] = R[10].Z
            R[10] = 2
            R[8] = R[9] / R[10]
            R[6] = R[7] * R[8]
            R[4] = R[5] - R[6]
            R[5] = R[4]
            R[6] = R[3]
            R[7] = R[1]
            return R[5], R[6], R[7]
        elseif pc == 73 then
            return
        else
            break
        end
    end
end
P[13] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[1], R[2], R[3] = R[1]()
            R[5] = R[3]
            R[4] = not R[5]
            if not R[4] then
                pc = 7
            else
                pc = 5
            end
        elseif pc == 5 then
            R[4] = false
            return R[4]
        elseif pc == 7 then
            R[5] = R[3]
            R[4] = R[5].CFrame
            R[5] = R[4];
            R[4] = R[4].PointToObjectSpace
            R[6] = R[0]
            R[4] = R[4](R[5], R[6])
            R[7] = math
            R[6] = R[7].abs
            R[8] = R[4]
            R[7] = R[8].X
            R[6] = R[6](R[7])
            R[10] = R[3]
            R[9] = R[10].Size
            R[8] = R[9].X
            R[9] = 2
            R[7] = R[8] / R[9]
            R[5] = R[6] <= R[7]
            if not R[5] then
                pc = 44
            else
                pc = 28
            end
        elseif pc == 28 then
            R[7] = math
            R[6] = R[7].abs
            R[8] = R[4]
            R[7] = R[8].Z
            R[6] = R[6](R[7])
            R[10] = R[3]
            R[9] = R[10].Size
            R[8] = R[9].Z
            R[9] = 2
            R[7] = R[8] / R[9]
            R[5] = R[6] <= R[7]
            pc = 44
        elseif pc == 44 then
            return R[5]
        elseif pc == 45 then
            return
        else
            break
        end
    end
end
P[14] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[1], R[2], R[3] = R[1]()
            R[5] = R[3]
            R[4] = not R[5]
            if not R[4] then
                pc = 7
            else
                pc = 5
            end
        elseif pc == 5 then
            R[4] = false
            return R[4]
        elseif pc == 7 then
            R[5] = R[3]
            R[4] = R[5].CFrame
            R[5] = R[4];
            R[4] = R[4].PointToObjectSpace
            R[6] = R[0]
            R[4] = R[4](R[5], R[6])
            R[7] = math
            R[6] = R[7].abs
            R[8] = R[4]
            R[7] = R[8].X
            R[6] = R[6](R[7])
            R[11] = R[3]
            R[10] = R[11].Size
            R[9] = R[10].X
            R[10] = 2
            R[8] = R[9] / R[10]
            R[9] = 40
            R[7] = R[8] + R[9]
            R[5] = R[6] <= R[7]
            if not R[5] then
                pc = 47
            else
                pc = 28
            end
        elseif pc == 28 then
            R[7] = math
            R[6] = R[7].abs
            R[8] = R[4]
            R[7] = R[8].Z
            R[6] = R[6](R[7])
            R[11] = R[3]
            R[10] = R[11].Size
            R[9] = R[10].Z
            R[10] = 2
            R[8] = R[9] / R[10]
            R[9] = 40
            R[7] = R[8] + R[9]
            R[5] = R[6] <= R[7]
            pc = 47
        elseif pc == 47 then
            return R[5]
        elseif pc == 48 then
            return
        else
            break
        end
    end
end
P[15] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[3] = up[0].v
            R[2] = R[3].stop
            R[1] = not R[2]
            if not R[1] then
                pc = 10
            else
                pc = 4
            end
        elseif pc == 4 then
            R[2] = R[0]
            R[4] = up[0].v
            R[3] = R[4].token
            R[1] = R[2] == R[3]
            pc = 10
        elseif pc == 10 then
            return R[1]
        elseif pc == 11 then
            return
        else
            break
        end
    end
end
P[16] = function (up, a0, a1, a2, a3)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    R[2] = a2
    R[3] = a3
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[4] = up[0].v
            R[4], R[5], R[6] = R[4]()
            R[8] = R[5]
            R[7] = not R[8]
            if not R[7] then
                pc = 8
            else
                pc = 6
            end
        elseif pc == 6 then
            R[7] = false
            return R[7]
        elseif pc == 8 then
            R[8] = os
            R[7] = R[8].clock
            R[7] = R[7]()
            R[9] = R[6]
            R[8] = R[9].Position
            R[10] = os
            R[9] = R[10].clock
            R[9] = R[9]()
            R[10] = 0
            R[11] = R[5]
            R[12] = R[11];
            R[11] = R[11].MoveTo
            R[13] = R[1]
            R[11](R[12], R[13])
            pc = 24
        elseif pc == 24 then
            R[12] = up[1].v
            R[14] = R[6]
            R[13] = R[14].Position
            R[14] = R[1]
            R[12] = R[12](R[13], R[14])
            R[13] = R[2]
            R[11] = R[13] < R[12]
            if not R[11] then
                pc = 242
            else
                pc = 35
            end
        elseif pc == 35 then
            R[12] = task
            R[11] = R[12].wait
            R[12] = 0.05
            R[11](R[12])
            R[12] = up[2].v
            R[13] = R[0]
            R[12] = R[12](R[13])
            R[11] = not R[12]
            if R[11] then
                pc = 52
            else
                pc = 47
            end
        elseif pc == 47 then
            R[13] = R[6]
            R[12] = R[13].Parent
            R[11] = not R[12]
            pc = 52
        elseif pc == 52 then
            if R[11] then
                pc = 57
            else
                pc = 53
            end
        elseif pc == 53 then
            R[13] = R[5]
            R[12] = R[13].Health
            R[13] = 0
            R[11] = R[12] <= R[13]
            pc = 57
        elseif pc == 57 then
            if R[11] then
                pc = 67
            else
                pc = 58
            end
        elseif pc == 58 then
            R[14] = os
            R[13] = R[14].clock
            R[13] = R[13]()
            R[14] = R[7]
            R[12] = R[13] - R[14]
            R[13] = R[3]
            R[11] = R[13] < R[12]
            pc = 67
        elseif pc == 67 then
            if not R[11] then
                pc = 70
            else
                pc = 68
            end
        elseif pc == 68 then
            R[11] = false
            return R[11]
        elseif pc == 70 then
            R[11] = up[3].v
            if not R[11] then
                pc = 75
            else
                pc = 72
            end
        elseif pc == 72 then
            R[12] = up[3].v
            R[12] = R[12]()
            R[11] = R[12]
            pc = 75
        elseif pc == 75 then
            if not R[11] then
                pc = 78
            else
                pc = 76
            end
        elseif pc == 76 then
            R[11] = false
            return R[11]
        elseif pc == 78 then
            R[14] = os
            R[13] = R[14].clock
            R[13] = R[13]()
            R[14] = R[9]
            R[12] = R[13] - R[14]
            R[13] = 0.6
            R[11] = R[13] < R[12]
            if not R[11] then
                pc = 241
            else
                pc = 90
            end
        elseif pc == 90 then
            R[12] = up[1].v
            R[14] = R[6]
            R[13] = R[14].Position
            R[14] = R[8]
            R[12] = R[12](R[13], R[14])
            R[13] = 2
            R[11] = R[12] < R[13]
            if not R[11] then
                pc = 228
            else
                pc = 100
            end
        elseif pc == 100 then
            R[12] = R[10]
            R[13] = 1
            R[11] = R[12] + R[13]
            R[10] = R[11]
            R[11] = true
            R[12] = R[5]
            R[12].Jump = R[11]
            R[12] = R[10]
            R[13] = 2
            R[11] = R[13] <= R[12]
            if not R[11] then
                pc = 228
            else
                pc = 113
            end
        elseif pc == 113 then
            R[11] = up[4].v
            R[12] = R[11];
            R[11] = R[11].CreatePath
            R[13] = {}
            R[14] = 2.5
            R[13].AgentRadius = R[14]
            R[14] = 5
            R[13].AgentHeight = R[14]
            R[14] = true
            R[13].AgentCanJump = R[14]
            R[11] = R[11](R[12], R[13])
            R[12] = pcall
            R[14] = R[11]
            R[13] = R[14].ComputeAsync
            R[14] = R[11]
            R[16] = R[6]
            R[15] = R[16].Position
            R[16] = R[1]
            R[12] = R[12](R[13], R[14], R[15], R[16])
            R[13] = R[12]
            if not R[13] then
                pc = 147
            else
                pc = 139
            end
        elseif pc == 139 then
            R[15] = R[11]
            R[14] = R[15].Status
            R[17] = Enum
            R[16] = R[17].PathStatus
            R[15] = R[16].Success
            R[13] = R[14] == R[15]
            pc = 147
        elseif pc == 147 then
            if not R[13] then
                pc = 226
            else
                pc = 149
            end
        elseif pc == 149 then
            R[13] = ipairs
            R[14] = R[11]
            R[15] = R[14];
            R[14] = R[14].GetWaypoints
            _res = table.pack(R[14](R[15]))
            top = 14 + _res.n - 1
            for _i = 1, _res.n do
                setReg(14 + _i - 1, _res[_i])
            end
            _n = top - 14 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(14 + _i - 1)
            end
            R[13], R[14], R[15] = R[13](table.unpack(_args, 1, _n))
            pc = 224
        elseif pc == 156 then
            R[19] = up[2].v
            R[20] = R[0]
            R[19] = R[19](R[20])
            R[18] = not R[19]
            if R[18] then
                pc = 170
            else
                pc = 162
            end
        elseif pc == 162 then
            R[21] = os
            R[20] = R[21].clock
            R[20] = R[20]()
            R[21] = R[7]
            R[19] = R[20] - R[21]
            R[20] = R[3]
            R[18] = R[20] < R[19]
            pc = 170
        elseif pc == 170 then
            if not R[18] then
                pc = 173
            else
                pc = 171
            end
        elseif pc == 171 then
            R[18] = false
            return R[18]
        elseif pc == 173 then
            R[20] = R[17]
            R[19] = R[20].Action
            R[22] = Enum
            R[21] = R[22].PathWaypointAction
            R[20] = R[21].Jump
            R[18] = R[19] == R[20]
            if not R[18] then
                pc = 186
            else
                pc = 182
            end
        elseif pc == 182 then
            R[18] = true
            R[19] = R[5]
            R[19].Jump = R[18]
            pc = 186
        elseif pc == 186 then
            R[18] = R[5]
            R[19] = R[18];
            R[18] = R[18].MoveTo
            R[21] = R[17]
            R[20] = R[21].Position
            R[18](R[19], R[20])
            R[19] = os
            R[18] = R[19].clock
            R[18] = R[18]()
            pc = 197
        elseif pc == 197 then
            R[20] = up[1].v
            R[22] = R[6]
            R[21] = R[22].Position
            R[23] = R[17]
            R[22] = R[23].Position
            R[20] = R[20](R[21], R[22])
            R[21] = 3
            R[19] = R[21] < R[20]
            if not R[19] then
                pc = 217
            else
                pc = 209
            end
        elseif pc == 209 then
            R[22] = os
            R[21] = R[22].clock
            R[21] = R[21]()
            R[22] = R[18]
            R[20] = R[21] - R[22]
            R[21] = 1.5
            R[19] = R[20] < R[21]
            pc = 217
        elseif pc == 217 then
            if not R[19] then
                pc = 224
            else
                pc = 218
            end
        elseif pc == 218 then
            R[20] = task
            R[19] = R[20].wait
            R[20] = 0.05
            R[19](R[20])
            pc = 197
        elseif pc == 224 then
            R[16], R[17] = R[13](R[14], R[15])
            if R[16] ~= nil then
                R[15] = R[16];
                pc = 156
            else
                pc = 226
            end
        elseif pc == 226 then
            R[13] = 0
            R[10] = R[13]
            pc = 228
        elseif pc == 228 then
            R[12] = R[6]
            R[11] = R[12].Position
            R[13] = os
            R[12] = R[13].clock
            R[12] = R[12]()
            R[8] = R[11]
            R[9] = R[12]
            R[11] = R[5]
            R[12] = R[11];
            R[11] = R[11].MoveTo
            R[13] = R[1]
            R[11](R[12], R[13])
            pc = 241
        elseif pc == 241 then
            pc = 24
        elseif pc == 242 then
            R[11] = true
            return R[11]
        elseif pc == 244 then
            return
        else
            break
        end
    end
end
P[17] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[2], R[3], R[4] = R[2]()
            R[7] = up[1].v
            R[6] = R[7].useTravel
            if not R[6] then
                pc = 7
            else
                pc = 6
            end
        elseif pc == 6 then
            R[6] = R[4]
            pc = 7
        elseif pc == 7 then
            if not R[6] then
                pc = 12
            else
                pc = 8
            end
        elseif pc == 8 then
            R[7] = up[2].v
            R[8] = "travel"
            R[7] = R[7](R[8])
            R[6] = R[7]
            pc = 12
        elseif pc == 12 then
            if not R[6] then
                pc = 20
            else
                pc = 13
            end
        elseif pc == 13 then
            R[7] = up[3].v
            R[8] = R[7];
            R[7] = R[7].FindFirstChild
            R[9] = "Travel"
            R[7] = R[7](R[8], R[9])
            R[6] = R[7]
            pc = 20
        elseif pc == 20 then
            R[5] = not R[6]
            if not R[5] then
                pc = 24
            else
                pc = 22
            end
        elseif pc == 22 then
            R[5] = false
            return R[5]
        elseif pc == 24 then
            R[5] = up[4].v
            R[6] = "travel"
            R[7] = 1
            R[5](R[6], R[7])
            R[7] = os
            R[6] = R[7].clock
            R[6] = R[6]()
            R[7] = 4
            R[5] = R[6] + R[7]
            up[5].v = R[5]
            R[6] = R[4]
            R[5] = R[6].Position
            R[7] = up[3].v
            R[6] = R[7].Travel
            R[7] = R[6];
            R[6] = R[6].FireServer
            R[8] = R[1]
            R[6](R[7], R[8])
            R[7] = os
            R[6] = R[7].clock
            R[6] = R[6]()
            pc = 52
        elseif pc == 52 then
            R[8] = up[6].v
            R[9] = R[0]
            R[8] = R[8](R[9])
            R[7] = R[8]
            if not R[7] then
                pc = 67
            else
                pc = 58
            end
        elseif pc == 58 then
            R[10] = os
            R[9] = R[10].clock
            R[9] = R[9]()
            R[10] = R[6]
            R[8] = R[9] - R[10]
            R[9] = 3
            R[7] = R[8] < R[9]
            pc = 67
        elseif pc == 67 then
            if not R[7] then
                pc = 98
            else
                pc = 69
            end
        elseif pc == 69 then
            R[8] = task
            R[7] = R[8].wait
            R[8] = 0.1
            R[7](R[8])
            R[7] = up[0].v
            R[7], R[8], R[9] = R[7]()
            R[10] = R[9]
            if not R[10] then
                pc = 89
            else
                pc = 79
            end
        elseif pc == 79 then
            R[14] = R[9]
            R[13] = R[14].Position
            R[14] = R[5]
            R[12] = R[13] - R[14]
            R[11] = R[12].Magnitude
            R[12] = 15
            R[10] = R[12] < R[11]
            pc = 89
        elseif pc == 89 then
            if not R[10] then
                pc = 97
            else
                pc = 91
            end
        elseif pc == 91 then
            R[11] = task
            R[10] = R[11].wait
            R[11] = 0.4
            R[10](R[11])
            R[10] = true
            return R[10]
        elseif pc == 97 then
            pc = 52
        elseif pc == 98 then
            R[7] = false
            return R[7]
        elseif pc == 100 then
            return
        else
            break
        end
    end
end
P[18] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[2], R[3], R[4] = R[2]()
            R[5] = R[4]
            if not R[5] then
                pc = 12
            else
                pc = 4
            end
        elseif pc == 4 then
            R[8] = R[4]
            R[7] = R[8].Position
            R[6] = R[7].X
            R[8] = R[0]
            R[7] = R[8].X
            R[5] = R[6] < R[7]
            pc = 12
        elseif pc == 12 then
            if not R[5] then
                pc = 15
            else
                pc = 13
            end
        elseif pc == 13 then
            R[6] = 1
            R[5] = -R[6]
            pc = 15
        elseif pc == 15 then
            if R[5] then
                pc = 18
            else
                pc = 17
            end
        elseif pc == 17 then
            R[5] = 1
            pc = 18
        elseif pc == 18 then
            R[7] = Vector3
            R[6] = R[7].new
            R[9] = R[0]
            R[8] = R[9].X
            R[10] = R[5]
            R[11] = R[1]
            R[9] = R[10] * R[11]
            R[7] = R[8] + R[9]
            R[8] = 3
            R[10] = R[0]
            R[9] = R[10].Z
            _res = table.pack(R[6](R[7], R[8], R[9]))
            top = 6 + _res.n - 1
            for _i = 1, _res.n do
                setReg(6 + _i - 1, _res[_i])
            end
            _n = top - 6 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(6 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 34 then
            return
        else
            break
        end
    end
end
P[19] = function (up, a0, a1, a2)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c5, c6, c7, c9, c11
    c5 = {v = nil}
    c6 = {v = nil}
    c7 = {v = nil}
    c9 = {v = nil}
    c11 = {v = nil}
    R[0] = a0
    R[1] = a1
    R[2] = a2
    local function getReg(i)
        if i == 5 then
            return c5.v
        elseif i == 6 then
            return c6.v
        elseif i == 7 then
            return c7.v
        elseif i == 9 then
            return c9.v
        elseif i == 11 then
            return c11.v
        else
            return R[i]
        end
    end
    local function setReg(i, v)
        if i == 5 then
            c5.v = v
        elseif i == 6 then
            c6.v = v
        elseif i == 7 then
            c7.v = v
        elseif i == 9 then
            c9.v = v
        elseif i == 11 then
            c11.v = v
        else
            R[i] = v
        end
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[3] = up[0].v
            R[3], R[4], c5.v = R[3]()
            c7.v = c5.v
            c6.v = not c7.v
            if not c6.v then
                pc = 7
            else
                pc = 5
            end
        elseif pc == 5 then
            c6.v = false
            return c6.v
        elseif pc == 7 then
            c6.v = R[2]
            if c6.v then
                pc = 11
            else
                pc = 10
            end
        elseif pc == 10 then
            c6.v = 3
            pc = 11
        elseif pc == 11 then
            R[2] = c6.v
            c6.v = up[1].v
            c6.v, c7.v = c6.v()
            c9.v = c6.v
            R[8] = not c9.v
            if not R[8] then
                pc = 19
            else
                pc = 17
            end
        elseif pc == 17 then
            R[8] = false
            return R[8]
        elseif pc == 19 then
            R[8] = function (...)
                return P[20]({[0] = c6, [1] = c7}, ...)
            end
            c9.v = up[2].v
            c11.v = c5.v
            R[10] = c11.v.Position
            c9.v = c9.v(R[10])
            R[10] = up[2].v
            c11.v = R[1]
            R[10] = R[10](c11.v)
            R[14] = c5.v
            R[13] = R[14].Position
            R[12] = R[13].X
            R[14] = up[3].v
            R[13] = R[14].corridorX
            c11.v = R[13] < R[12]
            R[14] = R[1]
            R[13] = R[14].X
            R[15] = up[3].v
            R[14] = R[15].corridorX
            R[12] = R[14] < R[13]
            R[13] = function (...)
                return P[21]({
                    [0] = up[0],
                    [1] = c5,
                    [2] = up[2],
                    [3] = up[3],
                    [4] = c9,
                    [5] = c11
                }, ...)
            end
            R[14] = R[12]
            if not R[14] then
                pc = 48
            else
                pc = 46
            end
        elseif pc == 46 then
            R[15] = c11.v
            R[14] = not R[15]
            pc = 48
        elseif pc == 48 then
            if not R[14] then
                pc = 58
            else
                pc = 49
            end
        elseif pc == 49 then
            R[15] = up[4].v
            R[17] = c5.v
            R[16] = R[17].Position
            R[18] = up[3].v
            R[17] = R[18].gate
            R[15] = R[15](R[16], R[17])
            R[17] = up[3].v
            R[16] = R[17].travelFrom
            R[14] = R[16] < R[15]
            pc = 58
        elseif pc == 58 then
            if not R[14] then
                pc = 65
            else
                pc = 59
            end
        elseif pc == 59 then
            R[15] = up[5].v
            R[16] = R[0]
            R[17] = "Trees"
            R[15] = R[15](R[16], R[17])
            R[14] = R[15]
            pc = 65
        elseif pc == 65 then
            if not R[14] then
                pc = 74
            else
                pc = 66
            end
        elseif pc == 66 then
            R[15] = R[13]
            R[15] = R[15]()
            R[14] = not R[15]
            if not R[14] then
                pc = 73
            else
                pc = 71
            end
        elseif pc == 71 then
            R[14] = false
            return R[14]
        elseif pc == 73 then
            pc = 108
        elseif pc == 74 then
            R[15] = up[6].v
            R[16] = R[1]
            R[15] = R[15](R[16])
            R[14] = R[15]
            if not R[14] then
                pc = 86
            else
                pc = 79
            end
        elseif pc == 79 then
            R[15] = up[6].v
            R[17] = c5.v
            R[16] = R[17].Position
            R[15] = R[15](R[16])
            R[14] = not R[15]
            pc = 86
        elseif pc == 86 then
            if not R[14] then
                pc = 95
            else
                pc = 87
            end
        elseif pc == 87 then
            R[15] = up[4].v
            R[17] = c5.v
            R[16] = R[17].Position
            R[17] = c6.v
            R[15] = R[15](R[16], R[17])
            R[17] = up[3].v
            R[16] = R[17].travelFrom
            R[14] = R[16] < R[15]
            pc = 95
        elseif pc == 95 then
            if not R[14] then
                pc = 101
            else
                pc = 96
            end
        elseif pc == 96 then
            R[15] = up[5].v
            R[16] = R[0]
            R[17] = "Base"
            R[15] = R[15](R[16], R[17])
            R[14] = R[15]
            pc = 101
        elseif pc == 101 then
            if not R[14] then
                pc = 108
            else
                pc = 102
            end
        elseif pc == 102 then
            R[15] = R[13]
            R[15] = R[15]()
            R[14] = not R[15]
            if not R[14] then
                pc = 108
            else
                pc = 106
            end
        elseif pc == 106 then
            R[14] = false
            return R[14]
        elseif pc == 108 then
            R[14] = c11.v
            if not R[14] then
                pc = 112
            else
                pc = 110
            end
        elseif pc == 110 then
            R[15] = R[12]
            R[14] = not R[15]
            pc = 112
        elseif pc == 112 then
            if not R[14] then
                pc = 145
            else
                pc = 113
            end
        elseif pc == 113 then
            R[14] = up[7].v
            R[15] = R[0]
            R[17] = Vector3
            R[16] = R[17].new
            R[19] = c5.v
            R[18] = R[19].Position
            R[17] = R[18].X
            R[18] = 3
            R[19] = CarryLaneZ()
            R[16] = R[16](R[17], R[18], R[19])
            R[17] = 5
            R[18] = 20
            R[14](R[15], R[16], R[17], R[18])
            R[15] = up[7].v
            R[16] = R[0]
            R[18] = up[3].v
            R[17] = R[18].gate
            R[18] = 4
            R[19] = 60
            R[15] = R[15](R[16], R[17], R[18], R[19])
            R[14] = not R[15]
            if not R[14] then
                pc = 145
            else
                pc = 143
            end
        elseif pc == 143 then
            R[14] = false
            return R[14]
        elseif pc == 145 then
            R[14] = c9.v
            if not R[14] then
                pc = 150
            else
                pc = 147
            end
        elseif pc == 147 then
            R[15] = R[10]
            R[14] = not R[15]
            pc = 150
        elseif pc == 150 then
            if not R[14] then
                pc = 177
            else
                pc = 151
            end
        elseif pc == 151 then
            R[14] = up[7].v
            R[15] = R[0]
            R[16] = R[8]
            R[18] = c5.v
            R[17] = R[18].Position
            R[16] = R[16](R[17])
            R[17] = 4
            R[18] = 20
            R[14](R[15], R[16], R[17], R[18])
            R[15] = up[7].v
            R[16] = R[0]
            R[18] = c6.v
            R[20] = c7.v
            R[21] = 8
            R[19] = R[20] * R[21]
            R[17] = R[18] - R[19]
            R[18] = 4
            R[19] = 40
            R[15] = R[15](R[16], R[17], R[18], R[19])
            R[14] = not R[15]
            if not R[14] then
                pc = 177
            else
                pc = 175
            end
        elseif pc == 175 then
            R[14] = false
            return R[14]
        elseif pc == 177 then
            R[14] = R[10]
            if not R[14] then
                pc = 241
            else
                pc = 179
            end
        elseif pc == 179 then
            R[15] = c9.v
            R[14] = not R[15]
            if not R[14] then
                pc = 199
            else
                pc = 182
            end
        elseif pc == 182 then
            R[15] = up[7].v
            R[16] = R[0]
            R[18] = c6.v
            R[20] = c7.v
            R[21] = 8
            R[19] = R[20] * R[21]
            R[17] = R[18] - R[19]
            R[18] = 4
            R[19] = 40
            R[15] = R[15](R[16], R[17], R[18], R[19])
            R[14] = not R[15]
            if not R[14] then
                pc = 199
            else
                pc = 197
            end
        elseif pc == 197 then
            R[14] = false
            return R[14]
        elseif pc == 199 then
            R[16] = math
            R[15] = R[16].abs
            R[17] = R[1]
            R[19] = c5.v
            R[18] = R[19].Position
            R[16] = R[17] - R[18]
            R[17] = R[16];
            R[16] = R[16].Dot
            R[18] = c7.v
            _res = table.pack(R[16](R[17], R[18]))
            top = 16 + _res.n - 1
            for _i = 1, _res.n do
                setReg(16 + _i - 1, _res[_i])
            end
            _n = top - 16 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(16 + _i - 1)
            end
            R[15] = R[15](table.unpack(_args, 1, _n))
            R[16] = 10
            R[14] = R[16] < R[15]
            if not R[14] then
                pc = 241
            else
                pc = 216
            end
        elseif pc == 216 then
            R[14] = up[7].v
            R[15] = R[0]
            R[16] = R[8]
            R[18] = c5.v
            R[17] = R[18].Position
            R[16] = R[16](R[17])
            R[17] = 4
            R[18] = 20
            R[14](R[15], R[16], R[17], R[18])
            R[15] = up[7].v
            R[16] = R[0]
            R[17] = R[8]
            R[18] = R[1]
            R[17] = R[17](R[18])
            R[18] = 4
            R[19] = 40
            R[15] = R[15](R[16], R[17], R[18], R[19])
            R[14] = not R[15]
            if not R[14] then
                pc = 241
            else
                pc = 239
            end
        elseif pc == 239 then
            R[14] = false
            return R[14]
        elseif pc == 241 then
            R[14] = R[12]
            if not R[14] then
                pc = 310
            else
                pc = 243
            end
        elseif pc == 243 then
            R[15] = c11.v
            R[14] = not R[15]
            if not R[14] then
                pc = 260
            else
                pc = 247
            end
        elseif pc == 247 then
            R[15] = up[7].v
            R[16] = R[0]
            R[18] = up[3].v
            R[17] = R[18].gate
            R[18] = 4
            R[19] = 60
            R[15] = R[15](R[16], R[17], R[18], R[19])
            R[14] = not R[15]
            if not R[14] then
                pc = 260
            else
                pc = 258
            end
        elseif pc == 258 then
            R[14] = false
            return R[14]
        elseif pc == 260 then
            R[16] = math
            R[15] = R[16].abs
            R[18] = R[1]
            R[17] = R[18].X
            R[20] = c5.v
            R[19] = R[20].Position
            R[18] = R[19].X
            R[16] = R[17] - R[18]
            R[15] = R[15](R[16])
            R[16] = 25
            R[14] = R[16] < R[15]
            if not R[14] then
                pc = 310
            else
                pc = 275
            end
        elseif pc == 275 then
            R[14] = up[7].v
            R[15] = R[0]
            R[17] = Vector3
            R[16] = R[17].new
            R[19] = c5.v
            R[18] = R[19].Position
            R[17] = R[18].X
            R[18] = 3
            R[19] = CarryLaneZ()
            R[16] = R[16](R[17], R[18], R[19])
            R[17] = 5
            R[18] = 15
            R[14](R[15], R[16], R[17], R[18])
            R[15] = up[7].v
            R[16] = R[0]
            R[18] = Vector3
            R[17] = R[18].new
            R[19] = R[1]
            R[18] = R[19].X
            R[19] = 3
            R[20] = CarryLaneZ()
            R[17] = R[17](R[18], R[19], R[20])
            R[18] = 6
            R[19] = 60
            R[15] = R[15](R[16], R[17], R[18], R[19])
            R[14] = not R[15]
            if not R[14] then
                pc = 310
            else
                pc = 308
            end
        elseif pc == 308 then
            R[14] = false
            return R[14]
        elseif pc == 310 then
            R[14] = up[7].v
            R[15] = R[0]
            R[16] = R[1]
            R[17] = R[2]
            R[18] = 30
            _res = table.pack(R[14](R[15], R[16], R[17], R[18]))
            top = 14 + _res.n - 1
            for _i = 1, _res.n do
                setReg(14 + _i - 1, _res[_i])
            end
            _n = top - 14 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(14 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 318 then
            return
        else
            break
        end
    end
end
P[20] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[4] = up[1].v
            R[6] = R[0]
            R[7] = up[0].v
            R[5] = R[6] - R[7]
            R[6] = R[5];
            R[5] = R[5].Dot
            R[7] = up[1].v
            R[5] = R[5](R[6], R[7])
            R[3] = R[4] * R[5]
            R[1] = R[2] + R[3]
            return R[1]
        elseif pc == 14 then
            return
        else
            break
        end
    end
end
P[21] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            R[0], R[1], R[2] = R[0]()
            R[4] = R[2]
            R[3] = not R[4]
            if not R[3] then
                pc = 8
            else
                pc = 6
            end
        elseif pc == 6 then
            R[3] = false
            return R[3]
        elseif pc == 8 then
            R[3] = R[2]
            up[1].v = R[3]
            R[3] = up[2].v
            R[5] = up[1].v
            R[4] = R[5].Position
            R[3] = R[3](R[4])
            R[7] = up[1].v
            R[6] = R[7].Position
            R[5] = R[6].X
            R[7] = up[3].v
            R[6] = R[7].corridorX
            R[4] = R[6] < R[5]
            up[4].v = R[3]
            up[5].v = R[4]
            R[3] = true
            return R[3]
        elseif pc == 28 then
            return
        else
            break
        end
    end
end
P[22] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = R[0]
            if not R[1] then
                pc = 5
            else
                pc = 2
            end
        elseif pc == 2 then
            R[2] = up[0].v
            R[1] = not R[2]
            pc = 5
        elseif pc == 5 then
            if not R[1] then
                pc = 14
            else
                pc = 6
            end
        elseif pc == 6 then
            R[2] = up[1].v
            R[1] = R[2].Stepped
            R[2] = R[1];
            R[1] = R[1].Connect
            R[3] = function (...)
                return P[23]({[0] = up[2], [1] = up[3]}, ...)
            end
            R[1] = R[1](R[2], R[3])
            up[0].v = R[1]
            pc = 40
        elseif pc == 14 then
            R[2] = R[0]
            R[1] = not R[2]
            if not R[1] then
                pc = 18
            else
                pc = 17
            end
        elseif pc == 17 then
            R[1] = up[0].v
            pc = 18
        elseif pc == 18 then
            if not R[1] then
                pc = 40
            else
                pc = 19
            end
        elseif pc == 19 then
            R[1] = up[0].v
            R[2] = R[1];
            R[1] = R[1].Disconnect
            R[1](R[2])
            R[1] = nil
            up[0].v = R[1]
            R[1] = pairs
            R[2] = up[3].v
            R[1], R[2], R[3] = R[1](R[2])
            pc = 36
        elseif pc == 29 then
            R[6] = R[4]
            R[5] = R[6].Parent
            if not R[5] then
                pc = 36
            else
                pc = 32
            end
        elseif pc == 32 then
            R[5] = true
            R[6] = R[4]
            R[6].CanCollide = R[5]
            pc = 36
        elseif pc == 36 then
            R[4] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 29
            else
                pc = 38
            end
        elseif pc == 38 then
            R[1] = {}
            up[3].v = R[1]
            pc = 40
        elseif pc == 40 then
            return
        else
            break
        end
    end
end
P[23] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[0] = R[1].Character
            R[2] = R[0]
            R[1] = not R[2]
            if not R[1] then
                pc = 7
            else
                pc = 6
            end
        elseif pc == 6 then
            return
        elseif pc == 7 then
            R[1] = ipairs
            R[2] = R[0]
            R[3] = R[2];
            R[2] = R[2].GetDescendants
            _res = table.pack(R[2](R[3]))
            top = 2 + _res.n - 1
            for _i = 1, _res.n do
                setReg(2 + _i - 1, _res[_i])
            end
            _n = top - 2 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(2 + _i - 1)
            end
            R[1], R[2], R[3] = R[1](table.unpack(_args, 1, _n))
            pc = 40
        elseif pc == 14 then
            R[7] = R[5]
            R[8] = R[7];
            R[7] = R[7].IsA
            R[9] = "BasePart"
            R[7] = R[7](R[8], R[9])
            R[6] = R[7]
            if not R[6] then
                pc = 25
            else
                pc = 22
            end
        elseif pc == 22 then
            R[7] = R[5]
            R[6] = R[7].CanCollide
            pc = 25
        elseif pc == 25 then
            if not R[6] then
                pc = 40
            else
                pc = 26
            end
        elseif pc == 26 then
            R[8] = up[1].v
            R[9] = R[5]
            R[7] = R[8][R[9]]
            R[8] = nil
            R[6] = R[7] == R[8]
            if not R[6] then
                pc = 37
            else
                pc = 33
            end
        elseif pc == 33 then
            R[6] = true
            R[7] = up[1].v
            R[8] = R[5]
            R[7][R[8]] = R[6]
            pc = 37
        elseif pc == 37 then
            R[6] = false
            R[7] = R[5]
            R[7].CanCollide = R[6]
            pc = 40
        elseif pc == 40 then
            R[4], R[5] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 14
            else
                pc = 42
            end
        elseif pc == 42 then
            return
        else
            break
        end
    end
end
P[24] = function (up, a0, a1, a2, a3)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    R[2] = a2
    R[3] = a3
    local pc = 0
    while true do
        if pc == 0 then
            R[4] = R[3]
            up[0].v = R[4]
            R[5] = up[1].v
            R[4] = R[5].noclip
            if not R[4] then
                pc = 8
            else
                pc = 5
            end
        elseif pc == 5 then
            R[4] = up[2].v
            R[5] = true
            R[4](R[5])
            pc = 8
        elseif pc == 8 then
            R[4] = up[3].v
            R[5] = R[0]
            R[6] = R[1]
            R[7] = R[2]
            R[4] = R[4](R[5], R[6], R[7])
            R[5] = up[2].v
            R[6] = false
            R[5](R[6])
            R[5] = nil
            up[0].v = R[5]
            R[5] = R[4]
            return R[5]
        elseif pc == 20 then
            return
        else
            break
        end
    end
end
P[25] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[1], R[2], R[3] = R[1]()
            R[5] = R[2]
            R[4] = not R[5]
            if not R[4] then
                pc = 6
            else
                pc = 5
            end
        elseif pc == 5 then
            return
        elseif pc == 6 then
            R[5] = up[1].v
            R[4] = R[5].hover
            R[6] = R[2]
            R[5] = R[6].WalkSpeed
            R[7] = R[2]
            R[6] = R[7].JumpPower
            R[8] = R[2]
            R[7] = R[8].UseJumpPower
            R[8] = true
            R[9] = R[2]
            R[9].UseJumpPower = R[8]
            R[9] = R[4]
            R[8] = up[1].v.fruitSpeedMode == "Normal" and R[5] or HoverSpeed.Value
            R[9] = R[2]
            R[9].WalkSpeed = R[8]
            R[2]:MoveTo(R[4].target)
            R[9] = os
            R[8] = R[9].clock
            R[8] = R[8]()
            R[9] = 0
            pc = 29
        elseif pc == 29 then
            R[11] = up[2].v
            R[12] = R[0]
            R[11] = R[11](R[12])
            R[10] = R[11]
            if not R[10] then
                pc = 36
            else
                pc = 34
            end
        elseif pc == 34 then
            R[11] = R[3]
            R[10] = R[11].Parent
            pc = 36
        elseif pc == 36 then
            if not R[10] then
                pc = 44
            else
                pc = 37
            end
        elseif pc == 37 then
            R[12] = R[2]
            R[11] = R[12].Health
            R[12] = 0
            R[10] = R[12] < R[11]
            pc = 44
        elseif pc == 44 then
            if not R[10] then
                pc = 50
            else
                pc = 45
            end
        elseif pc == 45 then
            R[11] = up[3].v
            R[12] = "CarriedFruit"
            R[11] = R[11](R[12])
            R[10] = R[11]
            pc = 50
        elseif pc == 50 then
            if not R[10] then
                pc = 62
            else
                pc = 51
            end
        elseif pc == 51 then
            R[13] = os
            R[12] = R[13].clock
            R[12] = R[12]()
            R[13] = R[8]
            R[11] = R[12] - R[13]
            R[13] = R[4]
            R[12] = R[13].timeout
            R[10] = R[11] < R[12]
            pc = 62
        elseif pc == 62 then
            if not R[10] then
                pc = 157
            else
                pc = 63
            end
        elseif pc == 63 then
            R[11] = task
            R[10] = R[11].wait
            R[11] = 0.03
            R[10](R[11])
            R[12] = os
            R[11] = R[12].clock
            R[11] = R[11]()
            R[12] = 2
            R[10] = R[11] + R[12]
            up[4].v = R[10]
            R[14] = R[3]
            R[13] = R[14].Position
            R[15] = R[4]
            R[14] = R[15].target
            R[12] = R[13] - R[14]
            R[11] = R[12].Magnitude
            R[13] = R[4]
            R[12] = R[13].stop
            R[10] = R[11] <= R[12]
            if not R[10] then
                pc = 91
            else
                pc = 89
            end
        elseif pc == 89 then
            pc = 157
        elseif pc == 91 then
            R[12] = R[3]
            R[11] = R[12].Position
            R[10] = R[11].Y
            R[12] = R[10]
            R[15] = R[4]
            R[14] = R[15].height
            R[16] = R[4]
            R[15] = R[16].deadband
            R[13] = R[14] - R[15]
            R[11] = R[12] < R[13]
            if not R[11] then
                pc = 104
            else
                pc = 105
            end
        elseif pc == 104 then
            local _vel = R[3].AssemblyLinearVelocity
            if _vel.Y > 25 then
                R[3].AssemblyLinearVelocity = Vector3.new(_vel.X, 25, _vel.Z)
            end
            pc = 134
        elseif pc == 105 then
            R[2].JumpPower = math.clamp(math.sqrt(2 * 441.45 * (R[4].height - R[10])), 55, 300)
            R[2]:ChangeState(Enum.HumanoidStateType.Jumping)
            local _vy = math.clamp((R[4].height - R[3].Position.Y) * 10, 55, 180)
            local _vel = R[3].AssemblyLinearVelocity
            if _vel.Y < _vy then
                R[3].AssemblyLinearVelocity = Vector3.new(_vel.X, _vy, _vel.Z)
            end
            pc = 134
        elseif pc == 134 then
            R[14] = os
            R[13] = R[14].clock
            R[13] = R[13]()
            R[14] = R[9]
            R[12] = R[13] - R[14]
            R[13] = 0.1
            R[11] = R[13] < R[12]
            if not R[11] then
                pc = 156
            else
                pc = 145
            end
        elseif pc == 145 then
            R[12] = os
            R[11] = R[12].clock
            R[11] = R[11]()
            R[9] = R[11]
            R[2].WalkSpeed = up[1].v.fruitSpeedMode == "Normal" and R[5] or HoverSpeed.Value
            R[11] = R[2]
            R[12] = R[11];
            R[11] = R[11].MoveTo
            R[14] = R[4]
            R[13] = R[14].target
            R[11](R[12], R[13])
            pc = 156
        elseif pc == 156 then
            pc = 29
        elseif pc == 157 then
            R[11] = up[2].v
            R[12] = R[0]
            R[11] = R[11](R[12])
            R[10] = R[11]
            if not R[10] then
                pc = 165
            else
                pc = 162
            end
        elseif pc == 162 then
            R[11] = R[3]
            R[10] = R[11].Parent
            pc = 165
        elseif pc == 165 then
            if not R[10] then
                pc = 170
            else
                pc = 166
            end
        elseif pc == 166 then
            R[11] = up[3].v
            R[12] = "CarriedFruit"
            R[11] = R[11](R[12])
            R[10] = R[11]
            pc = 170
        elseif pc == 170 then
            if not R[10] then
                pc = 183
            else
                pc = 171
            end
        elseif pc == 171 then
            R[14] = R[3]
            R[13] = R[14].Position
            R[15] = R[4]
            R[14] = R[15].target
            R[12] = R[13] - R[14]
            R[11] = R[12].Magnitude
            R[13] = R[4]
            R[12] = R[13].arrive
            R[10] = R[12] < R[11]
            pc = 183
        elseif pc == 183 then
            if not R[10] then
                pc = 195
            else
                pc = 184
            end
        elseif pc == 184 then
            R[13] = os
            R[12] = R[13].clock
            R[12] = R[12]()
            R[13] = R[8]
            R[11] = R[12] - R[13]
            R[13] = R[4]
            R[12] = R[13].timeout
            R[10] = R[11] < R[12]
            pc = 195
        elseif pc == 195 then
            if not R[10] then
                pc = 210
            else
                pc = 196
            end
        elseif pc == 196 then
            R[10] = R[2]
            R[11] = R[10];
            R[10] = R[10].MoveTo
            R[13] = R[4]
            R[12] = R[13].target
            R[10](R[11], R[12])
            R[11] = task
            R[10] = R[11].wait
            R[11] = 0.1
            R[10](R[11])
            pc = 157
        elseif pc == 210 then
            R[11] = R[2]
            R[10] = R[11].Parent
            if not R[10] then
                pc = 223
            else
                pc = 213
            end
        elseif pc == 213 then
            R[10] = R[2]
            R[11] = R[2]
            R[12] = R[2]
            R[13] = R[5]
            R[14] = R[6]
            R[15] = R[7]
            R[10].WalkSpeed = R[13]
            R[11].JumpPower = R[14]
            R[12].UseJumpPower = R[15]
            pc = 223
        elseif pc == 223 then
            return
        else
            break
        end
    end
end
P[26] = function (up, a0, a1, a2, a3, a4, a5, a6)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    R[2] = a2
    R[3] = a3
    R[4] = a4
    R[5] = a5
    R[6] = a6
    local pc = 0
    while true do
        if pc == 0 then
            R[7] = R[6]
            if R[7] then
                pc = 4
            else
                pc = 3
            end
        elseif pc == 3 then
            R[7] = 2.5
            pc = 4
        elseif pc == 4 then
            R[6] = R[7]
            R[9] = up[0].v
            R[10] = R[1]
            R[8] = R[9][R[10]]
            R[9] = false
            R[7] = R[8] ~= R[9]
            if not R[7] then
                pc = 50
            else
                pc = 12
            end
        elseif pc == 12 then
            R[7] = R[2]
            R[7]()
            R[8] = os
            R[7] = R[8].clock
            R[7] = R[7]()
            pc = 18
        elseif pc == 18 then
            R[11] = os
            R[10] = R[11].clock
            R[10] = R[10]()
            R[11] = R[7]
            R[9] = R[10] - R[11]
            R[10] = R[6]
            R[8] = R[9] < R[10]
            if not R[8] then
                pc = 42
            else
                pc = 28
            end
        elseif pc == 28 then
            R[8] = R[3]
            R[8] = R[8]()
            if not R[8] then
                pc = 37
            else
                pc = 31
            end
        elseif pc == 31 then
            R[8] = true
            R[9] = up[0].v
            R[10] = R[1]
            R[9][R[10]] = R[8]
            R[8] = true
            return R[8]
        elseif pc == 37 then
            R[9] = task
            R[8] = R[9].wait
            R[9] = 0.2
            R[8](R[9])
            pc = 18
        elseif pc == 42 then
            R[10] = up[0].v
            R[11] = R[1]
            R[9] = R[10][R[11]]
            R[10] = true
            R[8] = R[9] == R[10]
            if not R[8] then
                pc = 50
            else
                pc = 48
            end
        elseif pc == 48 then
            R[8] = false
            return R[8]
        elseif pc == 50 then
            R[8] = up[1].v
            R[9] = R[0]
            R[10] = R[4]
            R[11] = R[5]
            R[8] = R[8](R[9], R[10], R[11])
            R[7] = not R[8]
            if not R[7] then
                pc = 60
            else
                pc = 58
            end
        elseif pc == 58 then
            R[7] = false
            return R[7]
        elseif pc == 60 then
            R[7] = R[2]
            R[7]()
            R[8] = os
            R[7] = R[8].clock
            R[7] = R[7]()
            pc = 65
        elseif pc == 65 then
            R[11] = os
            R[10] = R[11].clock
            R[10] = R[10]()
            R[11] = R[7]
            R[9] = R[10] - R[11]
            R[11] = R[6]
            R[12] = 0.5
            R[10] = R[11] + R[12]
            R[8] = R[9] < R[10]
            if not R[8] then
                pc = 100
            else
                pc = 79
            end
        elseif pc == 79 then
            R[8] = R[3]
            R[8] = R[8]()
            if not R[8] then
                pc = 95
            else
                pc = 82
            end
        elseif pc == 82 then
            R[10] = up[0].v
            R[11] = R[1]
            R[9] = R[10][R[11]]
            R[10] = nil
            R[8] = R[9] == R[10]
            if not R[8] then
                pc = 93
            else
                pc = 89
            end
        elseif pc == 89 then
            R[8] = false
            R[9] = up[0].v
            R[10] = R[1]
            R[9][R[10]] = R[8]
            pc = 93
        elseif pc == 93 then
            R[8] = true
            return R[8]
        elseif pc == 95 then
            R[9] = task
            R[8] = R[9].wait
            R[9] = 0.2
            R[8](R[9])
            pc = 65
        elseif pc == 100 then
            R[8] = false
            return R[8]
        elseif pc == 102 then
            return
        else
            break
        end
    end
end
P[27] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = {}
            R[2] = up[0].v
            R[1] = R[2].Character
            R[2] = ipairs
            R[3] = {}
            R[4] = R[1]
            R[5] = up[0].v
            R[6] = R[5];
            R[5] = R[5].FindFirstChildOfClass
            R[7] = "Backpack"
            _res = table.pack(R[5](R[6], R[7]))
            top = 5 + _res.n - 1
            for _i = 1, _res.n do
                setReg(5 + _i - 1, _res[_i])
            end
            for _i = 4, top do
                R[3][1 + _i - 4] = getReg(_i)
            end
            R[2], R[3], R[4] = R[2](R[3])
            pc = 44
        elseif pc == 17 then
            R[7] = R[6]
            if not R[7] then
                pc = 44
            else
                pc = 20
            end
        elseif pc == 20 then
            R[7] = ipairs
            R[8] = R[6]
            R[9] = R[8];
            R[8] = R[8].GetChildren
            _res = table.pack(R[8](R[9]))
            top = 8 + _res.n - 1
            for _i = 1, _res.n do
                setReg(8 + _i - 1, _res[_i])
            end
            _n = top - 8 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(8 + _i - 1)
            end
            R[7], R[8], R[9] = R[7](table.unpack(_args, 1, _n))
            pc = 42
        elseif pc == 26 then
            R[12] = R[11]
            R[13] = R[12];
            R[12] = R[12].IsA
            R[14] = "Tool"
            R[12] = R[12](R[13], R[14])
            if not R[12] then
                pc = 42
            else
                pc = 32
            end
        elseif pc == 32 then
            R[12] = R[11]
            R[13] = R[0]
            R[16] = R[0]
            R[15] = #R[16]
            R[16] = 1
            R[14] = R[15] + R[16]
            R[13][R[14]] = R[12]
            pc = 42
        elseif pc == 42 then
            R[10], R[11] = R[7](R[8], R[9])
            if R[10] ~= nil then
                R[9] = R[10];
                pc = 26
            else
                pc = 44
            end
        elseif pc == 44 then
            R[5], R[6] = R[2](R[3], R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 17
            else
                pc = 46
            end
        elseif pc == 46 then
            R[2] = R[0]
            return R[2]
        elseif pc == 48 then
            return
        else
            break
        end
    end
end
P[28] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = {}
            R[2] = ipairs
            R[3] = up[0].v
            _res = table.pack(R[3]())
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2], R[3], R[4] = R[2](table.unpack(_args, 1, _n))
            pc = 23
        elseif pc == 7 then
            R[8] = R[6]
            R[9] = R[8];
            R[8] = R[8].GetAttribute
            R[10] = R[0]
            R[8] = R[8](R[9], R[10])
            R[9] = nil
            R[7] = R[8] ~= R[9]
            if not R[7] then
                pc = 23
            else
                pc = 14
            end
        elseif pc == 14 then
            R[7] = R[6]
            R[8] = R[1]
            R[11] = R[1]
            R[10] = #R[11]
            R[11] = 1
            R[9] = R[10] + R[11]
            R[8][R[9]] = R[7]
            pc = 23
        elseif pc == 23 then
            R[5], R[6] = R[2](R[3], R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 7
            else
                pc = 25
            end
        elseif pc == 25 then
            R[2] = R[1]
            return R[2]
        elseif pc == 27 then
            return
        else
            break
        end
    end
end
P[29] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[1] = R[2].InventoryMax
            if not R[1] then
                pc = 7
            else
                pc = 3
            end
        elseif pc == 3 then
            R[3] = up[0].v
            R[2] = R[3].InventoryMax
            R[3] = R[0]
            R[1] = R[2][R[3]]
            pc = 7
        elseif pc == 7 then
            R[3] = R[1]
            R[2] = not R[3]
            if not R[2] then
                pc = 14
            else
                pc = 10
            end
        elseif pc == 10 then
            R[3] = math
            R[2] = R[3].huge
            return R[2]
        elseif pc == 14 then
            R[2] = 0
            R[3] = ipairs
            R[4] = up[1].v
            _res = table.pack(R[4]())
            top = 4 + _res.n - 1
            for _i = 1, _res.n do
                setReg(4 + _i - 1, _res[_i])
            end
            _n = top - 4 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(4 + _i - 1)
            end
            R[3], R[4], R[5] = R[3](table.unpack(_args, 1, _n))
            pc = 62
        elseif pc == 20 then
            R[9] = R[7]
            R[10] = R[9];
            R[9] = R[9].GetAttribute
            R[11] = "PetSpecies"
            R[9] = R[9](R[10], R[11])
            R[10] = nil
            R[8] = R[9] ~= R[10]
            if not R[8] then
                pc = 29
            else
                pc = 28
            end
        elseif pc == 28 then
            R[8] = "Pets"
            pc = 29
        elseif pc == 29 then
            if R[8] then
                pc = 38
            else
                pc = 30
            end
        elseif pc == 30 then
            R[9] = R[7]
            R[10] = R[9];
            R[9] = R[9].GetAttribute
            R[11] = "EggTier"
            R[9] = R[9](R[10], R[11])
            R[10] = nil
            R[8] = R[9] ~= R[10]
            if not R[8] then
                pc = 38
            else
                pc = 37
            end
        elseif pc == 37 then
            R[8] = "Eggs"
            pc = 38
        elseif pc == 38 then
            if R[8] then
                pc = 48
            else
                pc = 39
            end
        elseif pc == 39 then
            R[9] = R[7]
            R[10] = R[9];
            R[9] = R[9].GetAttribute
            R[11] = "Fruit"
            R[9] = R[9](R[10], R[11])
            R[10] = nil
            R[8] = R[9] ~= R[10]
            if not R[8] then
                pc = 48
            else
                pc = 47
            end
        elseif pc == 47 then
            R[8] = "Fruits"
            pc = 48
        elseif pc == 48 then
            if R[8] then
                pc = 51
            else
                pc = 50
            end
        elseif pc == 50 then
            R[8] = "Equipment"
            pc = 51
        elseif pc == 51 then
            R[10] = R[8]
            R[11] = R[0]
            R[9] = R[10] == R[11]
            if not R[9] then
                pc = 62
            else
                pc = 56
            end
        elseif pc == 56 then
            R[10] = R[2]
            R[11] = 1
            R[9] = R[10] + R[11]
            R[2] = R[9]
            pc = 62
        elseif pc == 62 then
            R[6], R[7] = R[3](R[4], R[5])
            if R[6] ~= nil then
                R[5] = R[6];
                pc = 20
            else
                pc = 64
            end
        elseif pc == 64 then
            R[4] = math
            R[3] = R[4].max
            R[4] = 0
            R[6] = R[1]
            R[7] = R[2]
            R[5] = R[6] - R[7]
            _res = table.pack(R[3](R[4], R[5]))
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 73 then
            return
        else
            break
        end
    end
end
P[30] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = ipairs
            R[1] = up[0].v
            _res = table.pack(R[1]())
            top = 1 + _res.n - 1
            for _i = 1, _res.n do
                setReg(1 + _i - 1, _res[_i])
            end
            _n = top - 1 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(1 + _i - 1)
            end
            R[0], R[1], R[2] = R[0](table.unpack(_args, 1, _n))
            pc = 14
        elseif pc == 5 then
            R[5] = up[1].v
            R[6] = R[5];
            R[5] = R[5].HasTag
            R[7] = R[4]
            R[8] = "EggGameAxe"
            R[5] = R[5](R[6], R[7], R[8])
            if not R[5] then
                pc = 14
            else
                pc = 12
            end
        elseif pc == 12 then
            R[5] = R[4]
            return R[5]
        elseif pc == 14 then
            R[3], R[4] = R[0](R[1], R[2])
            if R[3] ~= nil then
                R[2] = R[3];
                pc = 5
            else
                pc = 16
            end
        elseif pc == 16 then
            return
        else
            break
        end
    end
end
P[31] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[1], R[2] = R[1]()
            R[4] = R[2]
            R[3] = not R[4]
            if R[3] then
                pc = 8
            else
                pc = 6
            end
        elseif pc == 6 then
            R[4] = R[0]
            R[3] = not R[4]
            pc = 8
        elseif pc == 8 then
            if not R[3] then
                pc = 11
            else
                pc = 9
            end
        elseif pc == 9 then
            R[3] = false
            return R[3]
        elseif pc == 11 then
            R[5] = R[0]
            R[4] = R[5].Parent
            R[5] = R[1]
            R[3] = R[4] ~= R[5]
            if not R[3] then
                pc = 26
            else
                pc = 17
            end
        elseif pc == 17 then
            R[3] = R[2]
            R[4] = R[3];
            R[3] = R[3].EquipTool
            R[5] = R[0]
            R[3](R[4], R[5])
            R[4] = task
            R[3] = R[4].wait
            R[4] = 0.35
            R[3](R[4])
            pc = 26
        elseif pc == 26 then
            R[5] = R[0]
            R[4] = R[5].Parent
            R[5] = R[1]
            R[3] = R[4] == R[5]
            return R[3]
        elseif pc == 32 then
            return
        else
            break
        end
    end
end
P[32] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            R[0], R[1] = R[0]()
            R[2] = R[1]
            if not R[2] then
                pc = 12
            else
                pc = 4
            end
        elseif pc == 4 then
            R[2] = R[1]
            R[3] = R[2];
            R[2] = R[2].UnequipTools
            R[2](R[3])
            R[3] = task
            R[2] = R[3].wait
            R[3] = 0.25
            R[2](R[3])
            pc = 12
        elseif pc == 12 then
            return
        else
            break
        end
    end
end
P[33] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = R[0]
            R[1] = not R[2]
            if R[1] then
                pc = 7
            else
                pc = 3
            end
        elseif pc == 3 then
            R[3] = R[0]
            R[2] = R[3].Enabled
            R[1] = not R[2]
            pc = 7
        elseif pc == 7 then
            if not R[1] then
                pc = 10
            else
                pc = 8
            end
        elseif pc == 8 then
            R[1] = false
            return R[1]
        elseif pc == 10 then
            R[1] = R[0]
            R[2] = R[1];
            R[1] = R[1].InputHoldBegin
            R[1](R[2])
            R[2] = task
            R[1] = R[2].wait
            R[4] = R[0]
            R[3] = R[4].HoldDuration
            R[4] = 0.3
            R[2] = R[3] + R[4]
            R[1](R[2])
            R[1] = R[0]
            R[2] = R[1];
            R[1] = R[1].InputHoldEnd
            R[1](R[2])
            R[1] = true
            return R[1]
        elseif pc == 28 then
            return
        else
            break
        end
    end
end
P[34] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = R[0]
            R[3] = R[2];
            R[2] = R[2].IsA
            R[4] = "Attachment"
            R[2] = R[2](R[3], R[4])
            R[1] = R[2]
            if not R[1] then
                pc = 10
            else
                pc = 7
            end
        elseif pc == 7 then
            R[2] = R[0]
            R[1] = R[2].WorldPosition
            pc = 10
        elseif pc == 10 then
            if R[1] then
                pc = 13
            else
                pc = 11
            end
        elseif pc == 11 then
            R[2] = R[0]
            R[1] = R[2].Position
            pc = 13
        elseif pc == 13 then
            return R[1]
        elseif pc == 14 then
            return
        else
            break
        end
    end
end
P[35] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = {}
            R[3] = string
            R[2] = R[3].gmatch
            R[3] = R[0]
            if R[3] then
                pc = 7
            else
                pc = 6
            end
        elseif pc == 6 then
            R[3] = ""
            pc = 7
        elseif pc == 7 then
            R[4] = "[^%+]+"
            R[2], R[3], R[4] = R[2](R[3], R[4])
            pc = 25
        elseif pc == 10 then
            R[7] = R[5]
            R[8] = "Normal"
            R[6] = R[7] ~= R[8]
            if not R[6] then
                pc = 25
            else
                pc = 16
            end
        elseif pc == 16 then
            R[6] = R[5]
            R[7] = R[1]
            R[10] = R[1]
            R[9] = #R[10]
            R[10] = 1
            R[8] = R[9] + R[10]
            R[7][R[8]] = R[6]
            pc = 25
        elseif pc == 25 then
            R[5] = R[2](R[3], R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 10
            else
                pc = 27
            end
        elseif pc == 27 then
            R[2] = R[1]
            return R[2]
        elseif pc == 29 then
            return
        else
            break
        end
    end
end
P[36] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 1
    while true do
        if pc == 1 then
            R[1] = 1
            R[2] = ipairs
            R[3] = up[0].v
            R[4] = R[0]
            _res = table.pack(R[3](R[4]))
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2], R[3], R[4] = R[2](table.unpack(_args, 1, _n))
            pc = 24
        elseif pc == 8 then
            R[8] = R[1]
            R[12] = up[1].v
            R[13] = R[6]
            R[11] = R[12][R[13]]
            if R[11] then
                pc = 14
            else
                pc = 13
            end
        elseif pc == 13 then
            R[11] = {}
            pc = 14
        elseif pc == 14 then
            R[10] = R[11].XPMultiplier
            if R[10] then
                pc = 18
            else
                pc = 17
            end
        elseif pc == 17 then
            R[10] = 1
            pc = 18
        elseif pc == 18 then
            R[11] = 1
            R[9] = R[10] - R[11]
            R[7] = R[8] + R[9]
            R[1] = R[7]
            pc = 24
        elseif pc == 24 then
            R[5], R[6] = R[2](R[3], R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 8
            else
                pc = 26
            end
        elseif pc == 26 then
            R[2] = R[1]
            return R[2]
        elseif pc == 28 then
            return
        else
            break
        end
    end
end
P[37] = function (up, a0, a1)
    local split = up[0].v
    local state = up[1] and up[1].v or nil
    if #split(a0) > 0 then
        return true
    end
    local giant = tonumber(a1) or 0
    local minGiant = state and tonumber(state.minGiantPct) or 0
    return giant > 0 and giant >= (minGiant or 0)
end
P[38] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = {}
            R[1] = up[0].v
            R[1] = R[1]()
            R[2] = R[1]
            if not R[2] then
                pc = 10
            else
                pc = 5
            end
        elseif pc == 5 then
            R[3] = R[1]
            R[4] = R[3];
            R[3] = R[3].FindFirstChild
            R[5] = "Incubators"
            R[3] = R[3](R[4], R[5])
            R[2] = R[3]
            pc = 10
        elseif pc == 10 then
            R[4] = R[2]
            R[3] = not R[4]
            if not R[3] then
                pc = 16
            else
                pc = 14
            end
        elseif pc == 14 then
            R[3] = R[0]
            return R[3]
        elseif pc == 16 then
            R[3] = ipairs
            R[4] = R[2]
            R[5] = R[4];
            R[4] = R[4].GetChildren
            _res = table.pack(R[4](R[5]))
            top = 4 + _res.n - 1
            for _i = 1, _res.n do
                setReg(4 + _i - 1, _res[_i])
            end
            _n = top - 4 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(4 + _i - 1)
            end
            R[3], R[4], R[5] = R[3](table.unpack(_args, 1, _n))
            pc = 127
        elseif pc == 23 then
            R[8] = R[7]
            R[9] = R[8];
            R[8] = R[8].GetAttribute
            R[10] = "Slot"
            R[8] = R[8](R[9], R[10])
            R[9] = R[7]
            R[10] = R[9];
            R[9] = R[9].FindFirstChild
            R[11] = "ControlPanel"
            R[9] = R[9](R[10], R[11])
            R[10] = R[8]
            if not R[10] then
                pc = 37
            else
                pc = 36
            end
        elseif pc == 36 then
            R[10] = R[9]
            pc = 37
        elseif pc == 37 then
            if not R[10] then
                pc = 46
            else
                pc = 38
            end
        elseif pc == 38 then
            R[11] = R[7]
            R[12] = R[11];
            R[11] = R[11].GetAttribute
            R[13] = "Locked"
            R[11] = R[11](R[12], R[13])
            R[10] = not R[11]
            pc = 46
        elseif pc == 46 then
            if not R[10] then
                pc = 53
            else
                pc = 47
            end
        elseif pc == 47 then
            R[11] = R[7]
            R[12] = R[11];
            R[11] = R[11].GetAttribute
            R[13] = "EggInside"
            R[11] = R[11](R[12], R[13])
            R[10] = R[11]
            pc = 53
        elseif pc == 53 then
            if not R[10] then
                pc = 127
            else
                pc = 54
            end
        elseif pc == 54 then
            R[10] = R[7]
            R[11] = R[10];
            R[10] = R[10].GetAttribute
            R[12] = "EggTier"
            R[10] = R[10](R[11], R[12])
            R[13] = up[1].v
            R[12] = R[13].EggByKey
            R[13] = R[10]
            R[11] = R[12][R[13]]
            R[12] = {}
            R[13] = R[8]
            R[12].slot = R[13]
            R[13] = R[10]
            R[12].key = R[13]
            R[13] = R[11]
            if not R[13] then
                pc = 74
            else
                pc = 72
            end
        elseif pc == 72 then
            R[14] = R[11]
            R[13] = R[14].Index
            pc = 74
        elseif pc == 74 then
            if R[13] then
                pc = 76
            else
                pc = 75
            end
        elseif pc == 75 then
            R[13] = 0
            pc = 76
        elseif pc == 76 then
            R[12].index = R[13]
            R[13] = R[11]
            if not R[13] then
                pc = 82
            else
                pc = 79
            end
        elseif pc == 79 then
            R[14] = R[11]
            R[13] = R[14].XP
            pc = 82
        elseif pc == 82 then
            R[12].need = R[13]
            R[14] = R[7]
            R[15] = R[14];
            R[14] = R[14].GetAttribute
            R[16] = "EggXP"
            R[14] = R[14](R[15], R[16])
            R[13] = R[14]
            if R[13] then
                pc = 91
            else
                pc = 90
            end
        elseif pc == 90 then
            R[13] = 0
            pc = 91
        elseif pc == 91 then
            R[12].xp = R[13]
            R[14] = R[7]
            R[15] = R[14];
            R[14] = R[14].GetAttribute
            R[16] = "EggMutation"
            R[14] = R[14](R[15], R[16])
            R[13] = R[14]
            if R[13] then
                pc = 100
            else
                pc = 99
            end
        elseif pc == 99 then
            R[13] = "Normal"
            pc = 100
        elseif pc == 100 then
            R[12].mutation = R[13]
            R[14] = R[7]
            R[15] = R[14];
            R[14] = R[14].GetAttribute
            R[16] = "EggGiant"
            R[14] = R[14](R[15], R[16])
            R[13] = R[14]
            if R[13] then
                pc = 110
            else
                pc = 109
            end
        elseif pc == 109 then
            R[13] = 0
            pc = 110
        elseif pc == 110 then
            R[12].giant = R[13]
            R[13] = R[9]
            R[14] = R[13];
            R[13] = R[13].FindFirstChild
            R[15] = "EggPrompt"
            R[16] = true
            R[13] = R[13](R[14], R[15], R[16])
            R[12].prompt = R[13]
            R[13] = R[0]
            R[16] = R[0]
            R[15] = #R[16]
            R[16] = 1
            R[14] = R[15] + R[16]
            R[13][R[14]] = R[12]
            pc = 127
        elseif pc == 127 then
            R[6], R[7] = R[3](R[4], R[5])
            if R[6] ~= nil then
                R[5] = R[6];
                pc = 23
            else
                pc = 130
            end
        elseif pc == 130 then
            R[4] = table
            R[3] = R[4].sort
            R[4] = R[0]
            R[5] = function (...)
                return P[39](nil, ...)
            end
            R[3](R[4], R[5])
            R[3] = R[0]
            return R[3]
        elseif pc == 137 then
            return
        else
            break
        end
    end
end
P[39] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local pc = 0
    while true do
        if pc == 0 then
            R[4] = R[0]
            R[3] = R[4].slot
            R[5] = R[1]
            R[4] = R[5].slot
            R[2] = R[3] < R[4]
            return R[2]
        elseif pc == 6 then
            return
        else
            break
        end
    end
end
P[40] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = {}
            R[1] = ipairs
            R[2] = up[0].v
            R[3] = R[2];
            R[2] = R[2].GetTagged
            R[4] = "IncubatorSign"
            _res = table.pack(R[2](R[3], R[4]))
            top = 2 + _res.n - 1
            for _i = 1, _res.n do
                setReg(2 + _i - 1, _res[_i])
            end
            _n = top - 2 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(2 + _i - 1)
            end
            R[1], R[2], R[3] = R[1](table.unpack(_args, 1, _n))
            pc = 35
        elseif pc == 9 then
            R[7] = R[5]
            R[8] = R[7];
            R[7] = R[7].GetAttribute
            R[9] = "OwnerUserId"
            R[7] = R[7](R[8], R[9])
            R[9] = up[1].v
            R[8] = R[9].UserId
            R[6] = R[7] == R[8]
            if not R[6] then
                pc = 24
            else
                pc = 18
            end
        elseif pc == 18 then
            R[7] = R[5]
            R[8] = R[7];
            R[7] = R[7].IsDescendantOf
            R[9] = workspace
            R[7] = R[7](R[8], R[9])
            R[6] = R[7]
            pc = 24
        elseif pc == 24 then
            if not R[6] then
                pc = 35
            else
                pc = 25
            end
        elseif pc == 25 then
            R[6] = R[5]
            R[7] = R[0]
            R[10] = R[0]
            R[9] = #R[10]
            R[10] = 1
            R[8] = R[9] + R[10]
            R[7][R[8]] = R[6]
            pc = 35
        elseif pc == 35 then
            R[4], R[5] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 9
            else
                pc = 37
            end
        elseif pc == 37 then
            R[1] = R[0]
            return R[1]
        elseif pc == 39 then
            return
        else
            break
        end
    end
end
P[41] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[1], R[2], R[3] = R[1]()
            R[5] = R[1]
            R[4] = not R[5]
            if not R[4] then
                pc = 7
            else
                pc = 6
            end
        elseif pc == 6 then
            return
        elseif pc == 7 then
            R[4] = nil
            R[5] = ipairs
            R[6] = up[1].v
            _res = table.pack(R[6]())
            top = 6 + _res.n - 1
            for _i = 1, _res.n do
                setReg(6 + _i - 1, _res[_i])
            end
            _n = top - 6 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(6 + _i - 1)
            end
            R[5], R[6], R[7] = R[5](table.unpack(_args, 1, _n))
            pc = 25
        elseif pc == 14 then
            R[11] = R[9]
            R[12] = R[11];
            R[11] = R[11].GetAttribute
            R[13] = "Kind"
            R[11] = R[11](R[12], R[13])
            R[12] = "Pen"
            R[10] = R[11] == R[12]
            if not R[10] then
                pc = 25
            else
                pc = 23
            end
        elseif pc == 23 then
            R[10] = R[9]
            R[4] = R[10]
            pc = 25
        elseif pc == 25 then
            R[8], R[9] = R[5](R[6], R[7])
            if R[8] ~= nil then
                R[7] = R[8];
                pc = 14
            else
                pc = 27
            end
        elseif pc == 27 then
            R[5] = R[4]
            if not R[5] then
                pc = 43
            else
                pc = 29
            end
        elseif pc == 29 then
            R[8] = R[4]
            R[9] = R[8];
            R[8] = R[8].GetPivot
            R[8] = R[8](R[9])
            R[7] = R[8].Position
            R[8] = R[1]
            R[6] = R[7] - R[8]
            R[7] = R[6];
            R[6] = R[6].Dot
            R[8] = R[2]
            R[6] = R[6](R[7], R[8])
            R[7] = 17
            R[5] = R[6] + R[7]
            pc = 43
        elseif pc == 43 then
            if R[5] then
                pc = 51
            else
                pc = 44
            end
        elseif pc == 44 then
            R[8] = R[3]
            R[7] = R[8].Size
            R[6] = R[7].Z
            R[7] = 2
            R[5] = R[6] / R[7]
            pc = 51
        elseif pc == 51 then
            R[8] = R[1]
            R[10] = R[2]
            R[11] = R[5]
            R[9] = R[10] * R[11]
            R[7] = R[8] + R[9]
            R[9] = Vector3
            R[8] = R[9].new
            R[9] = R[0]
            if R[9] then
                pc = 64
            else
                pc = 63
            end
        elseif pc == 63 then
            R[9] = 0
            pc = 64
        elseif pc == 64 then
            R[10] = 0
            R[11] = 0
            R[8] = R[8](R[9], R[10], R[11])
            R[6] = R[7] + R[8]
            return R[6]
        elseif pc == 70 then
            return
        else
            break
        end
    end
end
P[42] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[4] = math
            R[3] = R[4].random
            R[5] = 14
            R[4] = -R[5]
            R[5] = 14
            _res = table.pack(R[3](R[4], R[5]))
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2] = R[2](table.unpack(_args, 1, _n))
            R[4] = R[2]
            R[3] = not R[4]
            if R[3] then
                pc = 21
            else
                pc = 14
            end
        elseif pc == 14 then
            R[4] = up[1].v
            R[5] = R[0]
            R[6] = R[2]
            R[7] = 3
            R[4] = R[4](R[5], R[6], R[7])
            R[3] = not R[4]
            pc = 21
        elseif pc == 21 then
            if not R[3] then
                pc = 24
            else
                pc = 22
            end
        elseif pc == 22 then
            R[3] = false
            return R[3]
        elseif pc == 24 then
            R[4] = up[2].v
            R[5] = R[1]
            R[4] = R[4](R[5])
            R[3] = not R[4]
            if not R[3] then
                pc = 31
            else
                pc = 29
            end
        elseif pc == 29 then
            R[3] = false
            return R[3]
        elseif pc == 31 then
            R[3] = R[1]
            R[4] = R[3];
            R[3] = R[3].Activate
            R[3](R[4])
            R[4] = os
            R[3] = R[4].clock
            R[3] = R[3]()
            pc = 39
        elseif pc == 39 then
            R[5] = R[1]
            R[4] = R[5].Parent
            if not R[4] then
                pc = 52
            else
                pc = 44
            end
        elseif pc == 44 then
            R[7] = os
            R[6] = R[7].clock
            R[6] = R[6]()
            R[7] = R[3]
            R[5] = R[6] - R[7]
            R[6] = 2.5
            R[4] = R[5] < R[6]
            pc = 52
        elseif pc == 52 then
            if not R[4] then
                pc = 61
            else
                pc = 54
            end
        elseif pc == 54 then
            R[5] = task
            R[4] = R[5].wait
            R[5] = 0.1
            R[4](R[5])
            pc = 39
        elseif pc == 61 then
            R[6] = R[1]
            R[5] = R[6].Parent
            R[6] = nil
            R[4] = R[5] == R[6]
            return R[4]
        elseif pc == 68 then
            return
        else
            break
        end
    end
end
P[43] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[3] = "Force"
            R[2] = R[2](R[3])
            R[1] = R[2]
            if R[1] then
                pc = 6
            else
                pc = 5
            end
        elseif pc == 5 then
            R[1] = 1
            pc = 6
        elseif pc == 6 then
            R[3] = math
            R[2] = R[3].max
            R[4] = up[0].v
            R[5] = "AxeBonus"
            R[4] = R[4](R[5])
            R[3] = R[4]
            if R[3] then
                pc = 17
            else
                pc = 16
            end
        elseif pc == 16 then
            R[3] = 1
            pc = 17
        elseif pc == 17 then
            R[4] = 1
            R[2] = R[2](R[3], R[4])
            R[0] = R[1] * R[2]
            return R[0]
        elseif pc == 21 then
            return
        else
            break
        end
    end
end
P[44] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[2] = R[2]()
            R[4] = 1
            R[7] = up[1].v
            R[6] = R[7].CritChance
            R[9] = up[1].v
            R[8] = R[9].CritMultiplier
            R[9] = 1
            R[7] = R[8] - R[9]
            R[5] = R[6] * R[7]
            R[3] = R[4] + R[5]
            R[1] = R[2] * R[3]
            R[4] = math
            R[3] = R[4].max
            R[4] = 1
            R[6] = math
            R[5] = R[6].ceil
            R[7] = R[0]
            R[9] = math
            R[8] = R[9].max
            R[9] = R[1]
            R[10] = 1
            R[8] = R[8](R[9], R[10])
            R[6] = R[7] / R[8]
            _res = table.pack(R[5](R[6]))
            top = 5 + _res.n - 1
            for _i = 1, _res.n do
                setReg(5 + _i - 1, _res[_i])
            end
            _n = top - 4 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(4 + _i - 1)
            end
            R[3] = R[3](table.unpack(_args, 1, _n))
            R[4] = 0.4
            R[2] = R[3] * R[4]
            return R[2]
        elseif pc == 35 then
            return
        else
            break
        end
    end
end
P[45] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 1
    while true do
        if pc == 1 then
            R[0] = 1
            R[1] = ipairs
            R[3] = up[0].v
            R[2] = R[3].Zones
            R[1], R[2], R[3] = R[1](R[2])
            pc = 21
        elseif pc == 9 then
            R[7] = up[1].v
            R[9] = R[5]
            R[8] = R[9].Health
            R[7] = R[7](R[8])
            R[9] = up[2].v
            R[8] = R[9].maxChop
            R[6] = R[7] <= R[8]
            if not R[6] then
                pc = 21
            else
                pc = 19
            end
        elseif pc == 19 then
            R[6] = R[4]
            R[0] = R[6]
            pc = 21
        elseif pc == 21 then
            R[4], R[5] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 9
            else
                pc = 23
            end
        elseif pc == 23 then
            R[1] = R[0]
            return R[1]
        elseif pc == 25 then
            return
        else
            break
        end
    end
end
P[46] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[0] = R[1].zoneIndex
            if R[0] then
                pc = 6
            else
                pc = 3
            end
        elseif pc == 3 then
            R[1] = up[1].v
            R[1] = R[1]()
            R[0] = R[1]
            pc = 6
        elseif pc == 6 then
            return R[0]
        elseif pc == 7 then
            return
        else
            break
        end
    end
end
P[47] = function (up, a0, a1)
    local state = up[0].v
    local anyMutated = up[1].v
    local split = up[2].v
    local giant = tonumber(a1) or 0
    local minGiant = tonumber(state.minGiantPct) or 0
    local function slotMatches(slot)
        if slot == nil or slot == "" or slot == "None" then
            return false
        end
        if slot == "Any mutation" then
            return anyMutated(a0, giant)
        end
        if slot == "Giant" then
            return giant > 0 and giant >= minGiant
        end
        for _, name in ipairs(split(a0)) do
            if name == slot then
                return true
            end
        end
        return false
    end
    local priorityList = {state.priority1, state.priority2, state.priority3}
    for _, slot in ipairs(state.priorityExtra or {}) do
        priorityList[#priorityList + 1] = slot
    end
    for _, slot in ipairs(priorityList) do
        if slotMatches(slot) then
            return true
        end
    end
    local wanted = state.chopMut or {}
    if next(wanted) == nil then
        return false
    end
    if wanted["Any mutation"] and anyMutated(a0, giant) then
        return true
    end
    if wanted.Giant and giant > 0 and giant >= minGiant then
        return true
    end
    for _, name in ipairs(split(a0)) do
        if wanted[name] then
            return true
        end
    end
    return false
end
P[48] = function (up, a0, a1, a2)
    local mutMultiplier = up[0].v
    local isWanted = up[1].v
    local state = up[2] and up[2].v or {}
    local split = up[3] and up[3].v or function ()
        return {}
    end
    local giant = tonumber(a2) or 0
    local minGiant = tonumber(state.minGiantPct) or 0
    local function slotMatches(slot)
        if slot == nil or slot == "" or slot == "None" then
            return false
        end
        if slot == "Any mutation" then
            return #split(a1) > 0 or (giant > 0 and giant >= minGiant)
        end
        if slot == "Giant" then
            return giant > 0 and giant >= minGiant
        end
        for _, name in ipairs(split(a1)) do
            if name == slot then
                return true
            end
        end
        return false
    end
    local priorityList = {}
    for _, slot in ipairs({state.priority1, state.priority2, state.priority3}) do
        if slot and slot ~= "" and slot ~= "None" then
            priorityList[#priorityList + 1] = slot
        end
    end
    for _, slot in ipairs(state.priorityExtra or {}) do
        if slot and slot ~= "" and slot ~= "None" then
            priorityList[#priorityList + 1] = slot
        end
    end
    local rank = 0
    for i, slot in ipairs(priorityList) do
        if slotMatches(slot) then
            rank = #priorityList - i + 2
            break
        end
    end
    if rank == 0 and isWanted(a1, giant) then
        rank = 1
    end
    local score = (tonumber(a0) or 0) * mutMultiplier(a1) * (1 + giant / 100)
    return score * (1000000000 ^ rank)
end
P[49] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[3] = next
            R[5] = up[0].v
            R[4] = R[5].chopMut
            R[3] = R[3](R[4])
            R[4] = nil
            R[2] = R[3] == R[4]
            if not R[2] then
                pc = 13
            else
                pc = 8
            end
        elseif pc == 8 then
            R[2] = up[1].v
            R[3] = R[0]
            R[4] = R[1]
            _res = table.pack(R[2](R[3], R[4]))
            top = 2 + _res.n - 1
            for _i = 1, _res.n do
                setReg(2 + _i - 1, _res[_i])
            end
            _n = top - 2 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(2 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 13 then
            R[2] = up[2].v
            R[3] = R[0]
            R[4] = R[1]
            _res = table.pack(R[2](R[3], R[4]))
            top = 2 + _res.n - 1
            for _i = 1, _res.n do
                setReg(2 + _i - 1, _res[_i])
            end
            _n = top - 2 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(2 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 18 then
            return
        else
            break
        end
    end
end
P[50] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[2] = R[1];
            R[1] = R[1].FindFirstChild
            R[3] = "Trees"
            R[1] = R[1](R[2], R[3])
            R[3] = R[1]
            R[2] = not R[3]
            if not R[2] then
                pc = 11
            else
                pc = 9
            end
        elseif pc == 9 then
            R[2] = true
            return R[2]
        elseif pc == 11 then
            R[3] = R[1]
            R[4] = R[3];
            R[3] = R[3].GetAttribute
            R[5] = "CurtainClosed"
            R[3] = R[3](R[4], R[5])
            R[4] = true
            R[2] = R[3] == R[4]
            if not R[2] then
                pc = 22
            else
                pc = 20
            end
        elseif pc == 20 then
            R[2] = false
            return R[2]
        elseif pc == 22 then
            R[2] = R[1]
            R[3] = R[2];
            R[2] = R[2].GetAttribute
            R[4] = "CurtainNextClose"
            R[2] = R[2](R[3], R[4])
            R[3] = up[1].v
            R[3], R[4], R[5] = R[3]()
            R[7] = type
            R[8] = R[2]
            R[7] = R[7](R[8])
            R[8] = "number"
            R[6] = R[7] ~= R[8]
            if R[6] then
                pc = 37
            else
                pc = 35
            end
        elseif pc == 35 then
            R[7] = R[4]
            R[6] = not R[7]
            pc = 37
        elseif pc == 37 then
            if not R[6] then
                pc = 40
            else
                pc = 38
            end
        elseif pc == 38 then
            R[6] = true
            return R[6]
        elseif pc == 40 then
            R[7] = math
            R[6] = R[7].max
            R[8] = R[4]
            R[7] = R[8].WalkSpeed
            R[9] = up[2].v
            R[8] = R[9].walkSpeedFloor
            R[6] = R[6](R[7], R[8])
            R[9] = math
            R[8] = R[9].abs
            R[10] = R[0]
            R[13] = up[2].v
            R[12] = R[13].gate
            R[11] = R[12].X
            R[9] = R[10] - R[11]
            R[8] = R[8](R[9])
            R[10] = up[3].v
            R[9] = R[10].hover
            if not R[9] then
                pc = 67
            else
                pc = 64
            end
        elseif pc == 64 then
            R[11] = up[2].v
            R[10] = R[11].hover
            R[9] = up[3].v.fruitSpeedMode == "Normal" and R[6] or HoverSpeed.Value
            pc = 67
        elseif pc == 67 then
            if R[9] then
                pc = 69
            else
                pc = 68
            end
        elseif pc == 68 then
            R[9] = R[6]
            pc = 69
        elseif pc == 69 then
            R[7] = R[8] / R[9]
            R[12] = math
            R[11] = R[12].abs
            R[13] = R[0]
            R[15] = math
            R[14] = R[15].min
            R[17] = R[5]
            R[16] = R[17].Position
            R[15] = R[16].X
            R[18] = up[2].v
            R[17] = R[18].gate
            R[16] = R[17].X
            R[14] = R[14](R[15], R[16])
            R[12] = R[13] - R[14]
            R[11] = R[11](R[12])
            R[12] = 40
            R[10] = R[11] + R[12]
            R[11] = R[6]
            R[9] = R[10] / R[11]
            R[10] = R[7]
            R[8] = R[9] + R[10]
            R[11] = R[2]
            R[12] = up[4].v
            R[12] = R[12]()
            R[10] = R[11] - R[12]
            R[13] = R[8]
            R[15] = up[3].v
            R[14] = R[15].maxChop
            R[12] = R[13] + R[14]
            R[13] = 8
            R[11] = R[12] + R[13]
            R[9] = R[11] < R[10]
            return R[9]
        elseif pc == 112 then
            return
        else
            break
        end
    end
end
P[51] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = R[0]
            R[2] = R[1];
            R[1] = R[1].FindFirstChild
            R[3] = "BuyPrompt"
            R[4] = true
            R[1] = R[1](R[2], R[3], R[4])
            R[2] = R[1]
            if not R[2] then
                pc = 11
            else
                pc = 8
            end
        elseif pc == 8 then
            R[3] = R[1]
            R[2] = R[3].Enabled
            pc = 11
        elseif pc == 11 then
            if not R[2] then
                pc = 28
            else
                pc = 12
            end
        elseif pc == 12 then
            R[2] = R[0]
            R[3] = R[2];
            R[2] = R[2].GetAttribute
            R[4] = "OnlyFor"
            R[2] = R[2](R[3], R[4])
            R[4] = R[2]
            R[5] = nil
            R[3] = R[4] == R[5]
            if R[3] then
                pc = 25
            else
                pc = 21
            end
        elseif pc == 21 then
            R[4] = R[2]
            R[6] = up[0].v
            R[5] = R[6].UserId
            R[3] = R[4] == R[5]
            pc = 25
        elseif pc == 25 then
            if not R[3] then
                pc = 28
            else
                pc = 26
            end
        elseif pc == 26 then
            R[3] = R[1]
            return R[3]
        elseif pc == 28 then
            return
        else
            break
        end
    end
end
P[52] = function (up, a0, a1, a2)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    R[2] = a2
    local pc = 0
    while true do
        if pc == 0 then
            R[5] = up[0].v
            R[4] = R[5].Fruits
            R[5] = R[1]
            R[3] = R[4][R[5]]
            R[4] = up[1].v
            R[5] = R[3]
            if not R[5] then
                pc = 10
            else
                pc = 7
            end
        elseif pc == 7 then
            R[6] = R[3]
            R[5] = R[6].XP
            pc = 10
        elseif pc == 10 then
            if R[5] then
                pc = 13
            else
                pc = 12
            end
        elseif pc == 12 then
            R[5] = 1
            pc = 13
        elseif pc == 13 then
            R[7] = R[0]
            R[8] = R[7];
            R[7] = R[7].GetAttribute
            R[9] = "Mutation"
            R[7] = R[7](R[8], R[9])
            R[6] = R[7]
            if R[6] then
                pc = 23
            else
                pc = 22
            end
        elseif pc == 22 then
            R[6] = "Normal"
            pc = 23
        elseif pc == 23 then
            R[8] = R[0]
            R[9] = R[8];
            R[8] = R[8].GetAttribute
            R[10] = "Giant"
            R[8] = R[8](R[9], R[10])
            R[7] = R[8]
            if R[7] then
                pc = 32
            else
                pc = 31
            end
        elseif pc == 31 then
            R[7] = 0
            pc = 32
        elseif pc == 32 then
            R[4] = R[4](R[5], R[6], R[7])
            R[6] = R[0]
            R[7] = R[6];
            R[6] = R[6].GetPivot
            R[6] = R[6](R[7])
            R[5] = R[6].Position
            R[8] = up[2].v
            R[10] = R[0]
            R[11] = R[10];
            R[10] = R[10].GetAttribute
            R[12] = "MaxHealth"
            R[10] = R[10](R[11], R[12])
            R[9] = R[10]
            if R[9] then
                pc = 48
            else
                pc = 47
            end
        elseif pc == 47 then
            R[9] = 1
            pc = 48
        elseif pc == 48 then
            R[8] = R[8](R[9])
            R[11] = up[3].v
            R[12] = R[2]
            R[13] = R[5]
            R[11] = R[11](R[12], R[13])
            R[13] = math
            R[12] = R[13].max
            R[15] = R[5]
            R[14] = R[15].X
            R[17] = up[4].v
            R[16] = R[17].gate
            R[15] = R[16].X
            R[13] = R[14] - R[15]
            R[14] = 0
            R[12] = R[12](R[13], R[14])
            R[10] = R[11] + R[12]
            R[11] = 24
            R[9] = R[10] / R[11]
            R[7] = R[8] + R[9]
            R[8] = 8
            R[6] = R[7] + R[8]
            R[8] = R[4]
            R[9] = R[6]
            R[7] = R[8] / R[9]
            return R[7]
        elseif pc == 81 then
            return
        else
            break
        end
    end
end
P[53] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[2], R[3], R[4] = R[2]()
            R[5] = workspace
            R[6] = R[5];
            R[5] = R[5].FindFirstChild
            R[7] = "Lobby"
            R[5] = R[5](R[6], R[7])
            R[6] = R[5]
            if not R[6] then
                pc = 16
            else
                pc = 10
            end
        elseif pc == 10 then
            R[7] = R[5]
            R[8] = R[7];
            R[7] = R[7].FindFirstChild
            R[9] = "TreeZones"
            R[7] = R[7](R[8], R[9])
            R[6] = R[7]
            pc = 16
        elseif pc == 16 then
            R[8] = R[4]
            if not R[8] then
                pc = 19
            else
                pc = 18
            end
        elseif pc == 18 then
            R[8] = R[6]
            pc = 19
        elseif pc == 19 then
            R[7] = not R[8]
            if not R[7] then
                pc = 22
            else
                pc = 21
            end
        elseif pc == 21 then
            return
        elseif pc == 22 then
            R[7], R[8], R[9] = nil
            R[10] = 1
            R[11] = R[0]
            R[12] = 1
            R[10] = R[10] - R[12]
            pc = 146
        elseif pc == 29 then
            R[14] = R[6]
            R[15] = R[14];
            R[14] = R[14].FindFirstChild
            R[17] = "Zone"
            R[18] = R[13]
            R[16] = R[17] .. R[18]
            R[14] = R[14](R[15], R[16])
            R[15] = R[14]
            if not R[15] then
                pc = 45
            else
                pc = 38
            end
        elseif pc == 38 then
            R[16] = R[14]
            R[17] = R[16];
            R[16] = R[16].FindFirstChild
            R[18] = "Trees"
            R[16] = R[16](R[17], R[18])
            R[15] = R[16]
            pc = 45
        elseif pc == 45 then
            R[16] = ipairs
            R[17] = R[15]
            if not R[17] then
                pc = 53
            else
                pc = 48
            end
        elseif pc == 48 then
            R[18] = R[15]
            R[19] = R[18];
            R[18] = R[18].GetChildren
            R[18] = R[18](R[19])
            R[17] = R[18]
            pc = 53
        elseif pc == 53 then
            if R[17] then
                pc = 55
            else
                pc = 54
            end
        elseif pc == 54 then
            R[17] = {}
            pc = 55
        elseif pc == 55 then
            R[16], R[17], R[18] = R[16](R[17])
            pc = 144
        elseif pc == 57 then
            R[22] = R[20]
            R[23] = R[22];
            R[22] = R[22].GetAttribute
            R[24] = "State"
            R[22] = R[22](R[23], R[24])
            R[23] = "Standing"
            R[21] = R[22] == R[23]
            if not R[21] then
                pc = 80
            else
                pc = 67
            end
        elseif pc == 67 then
            R[22] = up[1].v
            R[24] = "tree"
            R[25] = tostring
            R[26] = R[20]
            R[27] = R[26];
            R[26] = R[26].GetAttribute
            R[28] = "TreeId"
            _res = table.pack(R[26](R[27], R[28]))
            top = 26 + _res.n - 1
            for _i = 1, _res.n do
                setReg(26 + _i - 1, _res[_i])
            end
            _n = top - 26 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(26 + _i - 1)
            end
            R[25] = R[25](table.unpack(_args, 1, _n))
            R[23] = R[24] .. R[25]
            R[22] = R[22](R[23])
            R[21] = R[22]
            pc = 80
        elseif pc == 80 then
            if not R[21] then
                pc = 104
            else
                pc = 81
            end
        elseif pc == 81 then
            R[22] = R[13]
            R[23] = R[0]
            R[21] = R[22] == R[23]
            if R[21] then
                pc = 104
            else
                pc = 86
            end
        elseif pc == 86 then
            R[22] = up[2].v
            R[21] = R[22].underZone or R[22].mutationOnly
            if not R[21] then
                pc = 104
            else
                pc = 90
            end
        elseif pc == 90 then
            R[22] = up[3].v
            R[23] = R[20]
            R[24] = R[23];
            R[23] = R[23].GetAttribute
            R[25] = "Mutation"
            R[23] = R[23](R[24], R[25])
            R[24] = R[20]
            R[25] = R[24];
            R[24] = R[24].GetAttribute
            R[26] = "Giant"
            _res = table.pack(R[24](R[25], R[26]))
            top = 24 + _res.n - 1
            for _i = 1, _res.n do
                setReg(24 + _i - 1, _res[_i])
            end
            _n = top - 23 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(23 + _i - 1)
            end
            R[22] = R[22](table.unpack(_args, 1, _n))
            R[21] = R[22]
            pc = 104
        elseif pc == 104 then
            if not R[21] then
                pc = 122
            else
                pc = 105
            end
        elseif pc == 105 then
            R[22] = R[1]
            R[21] = not R[22]
            if R[21] then
                pc = 122
            else
                pc = 109
            end
        elseif pc == 109 then
            R[22] = up[3].v
            R[23] = R[20]
            R[24] = R[23];
            R[23] = R[23].GetAttribute
            R[25] = "Mutation"
            R[23] = R[23](R[24], R[25])
            R[24] = R[20]
            R[25] = R[24];
            R[24] = R[24].GetAttribute
            R[26] = "Giant"
            _res = table.pack(R[24](R[25], R[26]))
            top = 24 + _res.n - 1
            for _i = 1, _res.n do
                setReg(24 + _i - 1, _res[_i])
            end
            _n = top - 23 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(23 + _i - 1)
            end
            R[22] = R[22](table.unpack(_args, 1, _n))
            R[21] = R[22]
            pc = 122
        elseif pc == 122 then
            do
                if R[21] and up[2].v.mutationOnly and up[5] then
                    R[21] = up[5].v(R[20]:GetAttribute("Mutation"), tonumber(R[20]:GetAttribute("Giant")) or 0) == true
                end
            end
            if not R[21] then
                pc = 144
            else
                pc = 123
            end
        elseif pc == 123 then
            R[21] = up[4].v
            R[22] = R[20]
            R[23] = R[13]
            R[25] = R[4]
            R[24] = R[25].Position
            R[21] = R[21](R[22], R[23], R[24])
            R[23] = R[8]
            R[22] = not R[23]
            if R[22] then
                pc = 137
            else
                pc = 133
            end
        elseif pc == 133 then
            R[23] = R[21]
            R[24] = R[8]
            R[22] = R[24] < R[23]
            pc = 137
        elseif pc == 137 then
            if not R[22] then
                pc = 144
            else
                pc = 138
            end
        elseif pc == 138 then
            R[22] = R[20]
            R[23] = R[21]
            R[24] = R[13]
            R[7] = R[22]
            R[8] = R[23]
            R[9] = R[24]
            pc = 144
        elseif pc == 144 then
            R[19], R[20] = R[16](R[17], R[18])
            if R[19] ~= nil then
                R[18] = R[19];
                pc = 57
            else
                pc = 146
            end
        elseif pc == 146 then
            R[10] = R[10] + R[12]
            if (R[12] >= 0 and R[10] <= R[11]) or (R[12] < 0 and R[10] >= R[11]) then
                R[13] = R[10];
                pc = 29
            else
                pc = 147
            end
        elseif pc == 147 then
            R[10] = R[7]
            R[11] = R[9]
            R[12] = R[8]
            return R[10], R[11], R[12]
        elseif pc == 151 then
            return
        else
            break
        end
    end
end
P[54] = function (up, a0, a1, a2)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    R[2] = a2
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[3] = up[0].v
            R[3], R[4], R[5] = R[3]()
            R[6] = workspace
            R[7] = R[6];
            R[6] = R[6].FindFirstChild
            R[8] = "GroundFruits"
            R[6] = R[6](R[7], R[8])
            R[8] = R[5]
            if not R[8] then
                pc = 12
            else
                pc = 11
            end
        elseif pc == 11 then
            R[8] = R[6]
            pc = 12
        elseif pc == 12 then
            R[7] = not R[8]
            if not R[7] then
                pc = 15
            else
                pc = 14
            end
        elseif pc == 14 then
            return
        elseif pc == 15 then
            R[7], R[8] = nil
            R[9] = ipairs
            R[10] = R[6]
            R[11] = R[10];
            R[10] = R[10].GetChildren
            _res = table.pack(R[10](R[11]))
            top = 10 + _res.n - 1
            for _i = 1, _res.n do
                setReg(10 + _i - 1, _res[_i])
            end
            _n = top - 10 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(10 + _i - 1)
            end
            R[9], R[10], R[11] = R[9](table.unpack(_args, 1, _n))
            pc = 177
        elseif pc == 22 then
            R[14] = up[1].v
            R[15] = R[13]
            R[14] = R[14](R[15])
            R[16] = up[2].v
            R[18] = R[13]
            R[19] = R[18];
            R[18] = R[18].GetAttribute
            R[20] = "Fruit"
            R[18] = R[18](R[19], R[20])
            R[17] = R[18]
            if R[17] then
                pc = 35
            else
                pc = 34
            end
        elseif pc == 34 then
            R[17] = ""
            pc = 35
        elseif pc == 35 then
            R[15] = R[16][R[17]]
            if R[15] then
                pc = 38
            else
                pc = 37
            end
        elseif pc == 37 then
            R[15] = 0
            pc = 38
        elseif pc == 38 then
            R[16] = R[2]
            if not R[16] then
                pc = 43
            else
                pc = 40
            end
        elseif pc == 40 then
            R[17] = R[15]
            R[18] = R[0]
            R[16] = R[18] < R[17]
            pc = 43
        elseif pc == 43 then
            if R[16] then
                pc = 56
            else
                pc = 44
            end
        elseif pc == 44 then
            R[17] = R[2]
            R[16] = not R[17]
            if not R[16] then
                pc = 56
            else
                pc = 48
            end
        elseif pc == 48 then
            R[17] = R[15]
            R[18] = R[0]
            R[16] = R[17] <= R[18]
            if R[16] then
                pc = 56
            else
                pc = 53
            end
        elseif pc == 53 then
            R[17] = up[3].v
            R[16] = R[17].takeAbove
            pc = 56
        elseif pc == 56 then
            R[17] = R[14]
            if not R[17] then
                pc = 70
            else
                pc = 58
            end
        elseif pc == 58 then
            R[18] = up[4].v
            R[20] = "lying"
            R[21] = tostring
            R[22] = R[13]
            R[23] = R[22];
            R[22] = R[22].GetAttribute
            R[24] = "FruitUid"
            _res = table.pack(R[22](R[23], R[24]))
            top = 22 + _res.n - 1
            for _i = 1, _res.n do
                setReg(22 + _i - 1, _res[_i])
            end
            _n = top - 22 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(22 + _i - 1)
            end
            R[21] = R[21](table.unpack(_args, 1, _n))
            R[19] = R[20] .. R[21]
            R[18] = R[18](R[19])
            R[17] = R[18]
            pc = 70
        elseif pc == 70 then
            if not R[17] then
                pc = 72
            else
                pc = 71
            end
        elseif pc == 71 then
            R[17] = R[16]
            pc = 72
        elseif pc == 72 then
            if not R[17] then
                pc = 177
            else
                pc = 73
            end
        elseif pc == 73 then
            R[18] = R[13]
            R[19] = R[18];
            R[18] = R[18].GetAttribute
            R[20] = "Mutation"
            R[18] = R[18](R[19], R[20])
            R[17] = R[18]
            if R[17] then
                pc = 82
            else
                pc = 81
            end
        elseif pc == 81 then
            R[17] = "Normal"
            pc = 82
        elseif pc == 82 then
            R[19] = R[13]
            R[20] = R[19];
            R[19] = R[19].GetAttribute
            R[21] = "Giant"
            R[19] = R[19](R[20], R[21])
            R[18] = R[19]
            if R[18] then
                pc = 90
            else
                pc = 89
            end
        elseif pc == 89 then
            R[18] = 0
            pc = 90
        elseif pc == 90 then
            R[20] = R[13]
            R[21] = R[20];
            R[20] = R[20].GetPivot
            R[20] = R[20](R[21])
            R[19] = R[20].Position
            R[22] = R[19]
            R[21] = R[22].X
            R[23] = up[5].v
            R[22] = R[23].corridorX
            R[20] = R[21] <= R[22]
            if R[20] then
                pc = 109
            else
                pc = 103
            end
        elseif pc == 103 then
            R[21] = up[6].v
            R[23] = R[19]
            R[22] = R[23].X
            R[21] = R[21](R[22])
            R[20] = R[21]
            pc = 109
        elseif pc == 109 then
            if not R[20] then
                pc = 119
            else
                pc = 110
            end
        elseif pc == 110 then
            R[21] = R[1]
            R[20] = not R[21]
            if R[20] then
                pc = 119
            else
                pc = 114
            end
        elseif pc == 114 then
            R[21] = up[7].v
            R[22] = R[17]
            R[23] = R[18]
            R[21] = R[21](R[22], R[23])
            R[20] = R[21]
            pc = 119
        elseif pc == 119 then
            do
                local _mut = R[17]
                local _hasMut = _mut ~= nil and _mut ~= "" and _mut ~= "Normal"
                if up[3].v.mutationOnly then
                    if not (up[10] and up[10].v(R[17], R[18])) then
                        R[20] = false
                    end
                elseif not (R[15] == R[0] or (up[3].v.getFruitMutation and _hasMut) or (up[10] and up[10].v(R[17], R[18]))) then
                    R[20] = false
                end
            end
            if not R[20] then
                pc = 177
            else
                pc = 120
            end
        elseif pc == 120 then
            R[20] = up[8].v
            R[22] = R[13]
            R[23] = R[22];
            R[22] = R[22].GetAttribute
            R[24] = "XP"
            R[22] = R[22](R[23], R[24])
            R[21] = R[22]
            if R[21] then
                pc = 130
            else
                pc = 129
            end
        elseif pc == 129 then
            R[21] = 1
            pc = 130
        elseif pc == 130 then
            R[22] = R[17]
            R[23] = R[18]
            R[20] = R[20](R[21], R[22], R[23])
            R[24] = up[9].v
            R[26] = R[5]
            R[25] = R[26].Position
            R[26] = R[19]
            R[24] = R[24](R[25], R[26])
            R[26] = math
            R[25] = R[26].max
            R[28] = R[19]
            R[27] = R[28].X
            R[30] = up[5].v
            R[29] = R[30].gate
            R[28] = R[29].X
            R[26] = R[27] - R[28]
            R[27] = 0
            R[25] = R[25](R[26], R[27])
            R[23] = R[24] + R[25]
            R[24] = 24
            R[22] = R[23] / R[24]
            R[23] = 6
            R[21] = R[22] + R[23]
            R[23] = R[20]
            R[24] = R[21]
            R[22] = R[23] / R[24]
            R[24] = R[8]
            R[23] = not R[24]
            if R[23] then
                pc = 172
            else
                pc = 168
            end
        elseif pc == 168 then
            R[24] = R[22]
            R[25] = R[8]
            R[23] = R[25] < R[24]
            pc = 172
        elseif pc == 172 then
            if not R[23] then
                pc = 177
            else
                pc = 173
            end
        elseif pc == 173 then
            R[23] = R[13]
            R[24] = R[22]
            R[7] = R[23]
            R[8] = R[24]
            pc = 177
        elseif pc == 177 then
            R[12], R[13] = R[9](R[10], R[11])
            if R[12] ~= nil then
                R[11] = R[12];
                pc = 22
            else
                pc = 179
            end
        elseif pc == 179 then
            R[9] = R[7]
            R[10] = R[8]
            return R[9], R[10]
        elseif pc == 182 then
            return
        else
            break
        end
    end
end
P[55] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 1
    while true do
        if pc == 1 then
            R[0] = workspace
            R[1] = R[0];
            R[0] = R[0].FindFirstChild
            R[2] = "Lobby"
            R[0] = R[0](R[1], R[2])
            R[1] = R[0]
            if not R[1] then
                pc = 15
            else
                pc = 8
            end
        elseif pc == 8 then
            R[2] = R[0]
            R[3] = R[2];
            R[2] = R[2].FindFirstChild
            R[4] = "TreeZones"
            R[2] = R[2](R[3], R[4])
            R[1] = R[2]
            pc = 15
        elseif pc == 15 then
            R[2] = up[0].v
            R[2] = R[2]()
            R[3] = {}
            R[4] = 0
            R[5] = 1
            R[8] = up[1].v
            R[7] = R[8].Zones
            R[6] = #R[7]
            R[7] = 1
            R[5] = R[5] - R[7]
            pc = 169
        elseif pc == 27 then
            R[9] = R[1]
            if not R[9] then
                pc = 37
            else
                pc = 29
            end
        elseif pc == 29 then
            R[10] = R[1]
            R[11] = R[10];
            R[10] = R[10].FindFirstChild
            R[13] = "Zone"
            R[14] = R[8]
            R[12] = R[13] .. R[14]
            R[10] = R[10](R[11], R[12])
            R[9] = R[10]
            pc = 37
        elseif pc == 37 then
            R[10] = R[9]
            if not R[10] then
                pc = 44
            else
                pc = 39
            end
        elseif pc == 39 then
            R[11] = R[9]
            R[12] = R[11];
            R[11] = R[11].FindFirstChild
            R[13] = "Trees"
            R[11] = R[11](R[12], R[13])
            R[10] = R[11]
            pc = 44
        elseif pc == 44 then
            R[9] = R[10]
            R[10] = {}
            R[12] = R[9]
            R[13] = nil
            R[11] = R[12] ~= R[13]
            if not R[11] then
                pc = 57
            else
                pc = 50
            end
        elseif pc == 50 then
            R[13] = R[9]
            R[14] = R[13];
            R[13] = R[13].GetChildren
            R[13] = R[13](R[14])
            R[12] = #R[13]
            R[13] = 0
            R[11] = R[13] < R[12]
            pc = 57
        elseif pc == 57 then
            R[10].loaded = R[11]
            R[11] = 0
            R[10].standing = R[11]
            R[11] = {}
            R[10].mutated = R[11]
            R[11] = ipairs
            R[12] = R[9]
            if not R[12] then
                pc = 71
            else
                pc = 67
            end
        elseif pc == 67 then
            R[13] = R[9]
            R[14] = R[13];
            R[13] = R[13].GetChildren
            R[13] = R[13](R[14])
            R[12] = R[13]
            pc = 71
        elseif pc == 71 then
            if R[12] then
                pc = 73
            else
                pc = 72
            end
        elseif pc == 72 then
            R[12] = {}
            pc = 73
        elseif pc == 73 then
            R[11], R[12], R[13] = R[11](R[12])
            pc = 163
        elseif pc == 75 then
            R[17] = R[15]
            R[18] = R[17];
            R[17] = R[17].GetAttribute
            R[19] = "State"
            R[17] = R[17](R[18], R[19])
            R[18] = "Standing"
            R[16] = R[17] == R[18]
            if not R[16] then
                pc = 163
            else
                pc = 84
            end
        elseif pc == 84 then
            R[16] = R[10]
            R[17] = R[16].standing
            R[18] = 1
            R[17] = R[17] + R[18]
            R[16].standing = R[17]
            R[17] = R[15]
            R[18] = R[17];
            R[17] = R[17].GetAttribute
            R[19] = "Mutation"
            R[17] = R[17](R[18], R[19])
            R[16] = R[17]
            if R[16] then
                pc = 99
            else
                pc = 98
            end
        elseif pc == 98 then
            R[16] = "Normal"
            pc = 99
        elseif pc == 99 then
            R[18] = R[15]
            R[19] = R[18];
            R[18] = R[18].GetAttribute
            R[20] = "Giant"
            R[18] = R[18](R[19], R[20])
            R[17] = R[18]
            if R[17] then
                pc = 107
            else
                pc = 106
            end
        elseif pc == 106 then
            R[17] = 0
            pc = 107
        elseif pc == 107 then
            R[18] = up[2].v
            R[19] = R[16]
            R[20] = R[17]
            R[18] = R[18](R[19], R[20])
            if not R[18] then
                pc = 163
            else
                pc = 112
            end
        elseif pc == 112 then
            R[19] = R[17]
            R[20] = 0
            R[18] = R[20] < R[19]
            if not R[18] then
                pc = 120
            else
                pc = 117
            end
        elseif pc == 117 then
            R[19] = R[16]
            R[20] = "Normal"
            R[18] = R[19] == R[20]
            pc = 120
        elseif pc == 120 then
            if not R[18] then
                pc = 128
            else
                pc = 122
            end
        elseif pc == 122 then
            R[19] = "Giant "
            R[21] = R[17]
            R[22] = "%"
            R[20] = R[21] .. R[22]
            R[18] = R[19] .. R[20]
            pc = 128
        elseif pc == 128 then
            if R[18] then
                pc = 130
            else
                pc = 129
            end
        elseif pc == 129 then
            R[18] = R[16]
            pc = 130
        elseif pc == 130 then
            R[20] = R[10]
            R[19] = R[20].mutated
            R[23] = R[10]
            R[22] = R[23].mutated
            R[21] = #R[22]
            R[22] = 1
            R[20] = R[21] + R[22]
            R[19][R[20]] = R[18]
            R[19] = up[3].v
            R[20] = R[16]
            R[21] = R[17]
            R[19] = R[19](R[20], R[21])
            R[18] = R[19]
            if not R[18] then
                pc = 157
            else
                pc = 145
            end
        elseif pc == 145 then
            R[19] = R[8]
            R[20] = R[2]
            R[18] = R[19] == R[20]
            if R[18] then
                pc = 157
            else
                pc = 150
            end
        elseif pc == 150 then
            R[19] = R[8]
            R[20] = R[2]
            R[18] = R[19] < R[20]
            if not R[18] then
                pc = 157
            else
                pc = 155
            end
        elseif pc == 155 then
            R[19] = up[4].v
            R[18] = R[19].underZone
            pc = 157
        elseif pc == 157 then
            if not R[18] then
                pc = 163
            else
                pc = 158
            end
        elseif pc == 158 then
            R[19] = R[4]
            R[20] = 1
            R[18] = R[19] + R[20]
            R[4] = R[18]
            pc = 163
        elseif pc == 163 then
            R[14], R[15] = R[11](R[12], R[13])
            if R[14] ~= nil then
                R[13] = R[14];
                pc = 75
            else
                pc = 165
            end
        elseif pc == 165 then
            R[11] = R[10]
            R[12] = R[3]
            R[13] = R[8]
            R[12][R[13]] = R[11]
            pc = 169
        elseif pc == 169 then
            R[5] = R[5] + R[7]
            if (R[7] >= 0 and R[5] <= R[6]) or (R[7] < 0 and R[5] >= R[6]) then
                R[8] = R[5];
                pc = 27
            else
                pc = 171
            end
        elseif pc == 171 then
            R[5] = 0
            R[6] = 0
            R[7] = workspace
            R[8] = R[7];
            R[7] = R[7].FindFirstChild
            R[9] = "GroundFruits"
            R[7] = R[7](R[8], R[9])
            R[8] = ipairs
            R[9] = R[7]
            if not R[9] then
                pc = 186
            else
                pc = 182
            end
        elseif pc == 182 then
            R[10] = R[7]
            R[11] = R[10];
            R[10] = R[10].GetChildren
            R[10] = R[10](R[11])
            R[9] = R[10]
            pc = 186
        elseif pc == 186 then
            if R[9] then
                pc = 188
            else
                pc = 187
            end
        elseif pc == 187 then
            R[9] = {}
            pc = 188
        elseif pc == 188 then
            R[8], R[9], R[10] = R[8](R[9])
            pc = 240
        elseif pc == 190 then
            R[13] = up[5].v
            R[14] = R[12]
            R[13] = R[13](R[14])
            if not R[13] then
                pc = 240
            else
                pc = 194
            end
        elseif pc == 194 then
            R[14] = R[5]
            R[15] = 1
            R[13] = R[14] + R[15]
            R[5] = R[13]
            R[14] = up[6].v
            R[16] = R[12]
            R[17] = R[16];
            R[16] = R[16].GetAttribute
            R[18] = "Fruit"
            R[16] = R[16](R[17], R[18])
            R[15] = R[16]
            if R[15] then
                pc = 208
            else
                pc = 207
            end
        elseif pc == 207 then
            R[15] = ""
            pc = 208
        elseif pc == 208 then
            R[13] = R[14][R[15]]
            if R[13] then
                pc = 211
            else
                pc = 210
            end
        elseif pc == 210 then
            R[13] = 0
            pc = 211
        elseif pc == 211 then
            R[15] = up[3].v
            R[16] = R[12]
            R[17] = R[16];
            R[16] = R[16].GetAttribute
            R[18] = "Mutation"
            R[16] = R[16](R[17], R[18])
            R[17] = R[12]
            R[18] = R[17];
            R[17] = R[17].GetAttribute
            R[19] = "Giant"
            _res = table.pack(R[17](R[18], R[19]))
            top = 17 + _res.n - 1
            for _i = 1, _res.n do
                setReg(17 + _i - 1, _res[_i])
            end
            _n = top - 16 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(16 + _i - 1)
            end
            R[15] = R[15](table.unpack(_args, 1, _n))
            R[14] = R[15]
            if not R[14] then
                pc = 234
            else
                pc = 227
            end
        elseif pc == 227 then
            R[15] = R[13]
            R[16] = R[2]
            R[14] = R[15] <= R[16]
            if R[14] then
                pc = 234
            else
                pc = 231
            end
        elseif pc == 231 then
            R[15] = up[4].v
            R[14] = R[15].takeAbove
            pc = 234
        elseif pc == 234 then
            if not R[14] then
                pc = 240
            else
                pc = 235
            end
        elseif pc == 235 then
            R[15] = R[6]
            R[16] = 1
            R[14] = R[15] + R[16]
            R[6] = R[14]
            pc = 240
        elseif pc == 240 then
            R[11], R[12] = R[8](R[9], R[10])
            if R[11] ~= nil then
                R[10] = R[11];
                pc = 190
            else
                pc = 242
            end
        elseif pc == 242 then
            R[8] = up[7].v
            R[9] = up[7].v
            R[10] = up[7].v
            R[11] = up[7].v
            R[12] = up[7].v
            R[13] = R[3]
            R[14] = R[5]
            R[15] = R[6]
            R[16] = R[4]
            R[18] = os
            R[17] = R[18].clock
            R[17] = R[17]()
            R[8].zones = R[13]
            R[9].lying = R[14]
            R[10].lyingHunted = R[15]
            R[11].treesHunted = R[16]
            R[12].updated = R[17]
            return
        else
            break
        end
    end
end
P[56] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[1], R[2], R[3] = R[1]()
            R[5] = R[3]
            R[4] = not R[5]
            if not R[4] then
                pc = 7
            else
                pc = 6
            end
        elseif pc == 6 then
            return
        elseif pc == 7 then
            R[4] = "Bringing the fruit out"
            R[5] = up[1].v
            R[5].status = R[4]
            R[7] = R[3]
            R[6] = R[7].Position
            R[5] = R[6].X
            R[8] = up[2].v
            R[7] = R[8].corridorX
            R[8] = 10
            R[6] = R[7] - R[8]
            R[4] = R[6] < R[5]
            if not R[4] then
                pc = 47
            else
                pc = 24
            end
        elseif pc == 24 then
            R[5] = up[1].v
            R[4] = R[5].hover
            if not R[4] then
                pc = 32
            else
                pc = 27
            end
        elseif pc == 27 then
            R[5] = up[3].v
            R[6] = "CarriedFruit"
            R[5] = R[5](R[6])
            R[4] = R[5]
            pc = 32
        elseif pc == 32 then
            if not R[4] then
                pc = 36
            else
                pc = 33
            end
        elseif pc == 33 then
            R[4] = up[4].v
            R[5] = R[0]
            R[4](R[5])
            pc = 36
        elseif pc == 36 then
            R[4] = up[3].v
            R[5] = "CarriedFruit"
            R[4] = R[4](R[5])
            if not R[4] then
                pc = 47
            else
                pc = 40
            end
        elseif pc == 40 then
            do
                local _, _h = characterParts()
                local _old = _h and _h.WalkSpeed
                if _h and up[1].v.fruitSpeedMode ~= "Normal" then
                    _h.WalkSpeed = HoverSpeed.Value
                end
                up[5].v(R[0], up[2].v.outside, 4)
                local _, _h2 = characterParts()
                if _h2 and _old then
                    _h2.WalkSpeed = _old
                end
            end
            pc = 47
        elseif pc == 47 then
            do
                local _cf = up[3].v("CarriedFruit")
                if _cf then
                    local _, _, _root = characterParts()
                    local _base = (up[2].v and up[2].v.outside) or Vector3.new(60, 3, 0)
                    if _root and distXZ(_root.Position, _base) > 6 then
                        local _tok = up[1].v.token
                        giftReturnBase(_tok, {
                            state = up[1].v,
                            cfg = up[2].v,
                            tokenValid = function (t)
                                return up[1].v.token == t and not up[1].v.stop
                            end
                        })
                    end
                end
            end
            R[5] = os
            R[4] = R[5].clock
            R[4] = R[4]()
            pc = 51
        elseif pc == 51 then
            R[6] = up[3].v
            R[7] = "CarriedFruit"
            R[6] = R[6](R[7])
            R[5] = R[6]
            if not R[5] then
                pc = 65
            else
                pc = 58
            end
        elseif pc == 58 then
            R[8] = os
            R[7] = R[8].clock
            R[7] = R[7]()
            R[8] = R[4]
            R[6] = R[7] - R[8]
            R[7] = 1.2
            R[5] = R[6] < R[7]
            pc = 65
        elseif pc == 65 then
            if not R[5] then
                pc = 73
            else
                pc = 67
            end
        elseif pc == 67 then
            R[6] = task
            R[5] = R[6].wait
            R[6] = 0.1
            R[5](R[6])
            pc = 51
        elseif pc == 73 then
            return
        else
            break
        end
    end
end
P[57] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c1
    c1 = {v = a1}
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[3] = c1.v
            R[2] = R[2](R[3])
            R[4] = R[2]
            R[3] = not R[4]
            if not R[3] then
                pc = 9
            else
                pc = 7
            end
        elseif pc == 7 then
            R[3] = false
            return R[3]
        elseif pc == 9 then
            R[3] = function (...)
                return P[58]({[0] = c1, [1] = up[0]}, ...)
            end
            R[5] = up[1].v
            R[6] = R[0]
            R[7] = up[2].v
            R[9] = R[2]
            R[8] = R[9].Parent
            R[7] = R[7](R[8])
            R[9] = up[3].v
            R[8] = R[9].promptReach
            R[9] = R[3]
            R[5] = SphinxMoveOrReset(up[1].v, R[6], R[7], R[8], R[9])
            R[4] = not R[5]
            if not R[4] then
                pc = 25
            else
                pc = 23
            end
        elseif pc == 23 then
            R[4] = false
            return R[4]
        elseif pc == 25 then
            R[4] = up[4].v
            R[4]()
            R[4] = up[5].v
            R[5] = R[2]
            R[4](R[5])
            R[5] = task
            R[4] = R[5].wait
            R[5] = 0.5
            R[4](R[5])
            R[5] = up[6].v
            R[6] = "CarriedFruit"
            R[5] = R[5](R[6])
            R[6] = nil
            R[4] = R[5] ~= R[6]
            return R[4]
        elseif pc == 42 then
            return
        else
            break
        end
    end
end
P[58] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[1] = R[2].Parent
            R[0] = not R[1]
            if R[0] then
                pc = 9
            else
                pc = 5
            end
        elseif pc == 5 then
            R[1] = up[1].v
            R[2] = up[0].v
            R[1] = R[1](R[2])
            R[0] = not R[1]
            pc = 9
        elseif pc == 9 then
            return R[0]
        elseif pc == 10 then
            return
        else
            break
        end
    end
end
P[59] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c3, c9, c17
    c3 = {v = nil}
    c9 = {v = nil}
    c17 = {v = nil}
    R[0] = a0
    R[1] = a1
    local function getReg(i)
        if i == 3 then
            return c3.v
        elseif i == 9 then
            return c9.v
        elseif i == 17 then
            return c17.v
        else
            return R[i]
        end
    end
    local function setReg(i, v)
        if i == 3 then
            c3.v = v
        elseif i == 9 then
            c9.v = v
        elseif i == 17 then
            c17.v = v
        else
            R[i] = v
        end
    end
    local pc = 0
    while true do
        if pc == 0 then
            up[2].v.takingWanted = false
            c3.v = up[0].v
            R[4] = "chop"
            c3.v = c3.v(R[4])
            R[2] = not c3.v
            if not R[2] then
                pc = 8
            else
                pc = 6
            end
        elseif pc == 6 then
            R[2] = false
            return R[2]
        elseif pc == 8 then
            c3.v = up[1].v
            R[4] = "Fruits"
            c3.v = c3.v(R[4])
            R[4] = 1
            R[2] = c3.v < R[4]
            if not R[2] then
                pc = 28
            else
                pc = 16
            end
        elseif pc == 16 then
            R[2] = "Fruit bag full"
            c3.v = up[2].v
            c3.v.status = R[2]
            R[2] = up[3].v
            c3.v = "chop"
            R[4] = 3
            R[2](c3.v, R[4])
            R[2] = false
            return R[2]
        elseif pc == 28 then
            R[2] = up[4].v
            c3.v = "CarriedFruit"
            R[2] = R[2](c3.v)
            if not R[2] then
                pc = 38
            else
                pc = 33
            end
        elseif pc == 33 then
            R[2] = up[5].v
            c3.v = R[0]
            R[2](c3.v)
            R[2] = true
            return R[2]
        elseif pc == 38 then
            R[2] = R[1]
            if R[2] then
                pc = 49
            else
                pc = 40
            end
        elseif pc == 40 then
            c3.v = up[2].v
            R[2] = c3.v.train
            if not R[2] then
                pc = 49
            else
                pc = 43
            end
        elseif pc == 43 then
            R[4] = up[2].v
            c3.v = R[4].trainMode
            R[4] = "Always"
            R[2] = c3.v == R[4]
            pc = 49
        elseif pc == 49 then
            R[1] = R[2] do
                if up[2].v.mutationOnly then
                    R[1] = true
                end
            end
            R[2] = up[6].v
            R[2] = R[2]() do
                if up[2].v.mutationOnly and up[23] then
                    local _mz = up[23].v()
                    if _mz then
                        R[2] = _mz
                    end
                end
            end
            c3.v = up[7].v
            R[4] = R[2]
            R[5] = R[1]
            c3.v, R[4], R[5] = c3.v(R[4], R[5])
            R[6] = up[8].v
            R[7] = R[2]
            R[8] = R[1]
            R[6], R[7] = R[6](R[7], R[8])
            c9.v = up[2].v
            R[8] = c9.v.preferAbove
            if not R[8] then
                pc = 70
            else
                pc = 64
            end
        elseif pc == 64 then
            c9.v = up[8].v
            R[10] = R[2]
            R[11] = R[1]
            R[12] = true
            c9.v = c9.v(R[10], R[11], R[12])
            R[8] = c9.v
            pc = 70
        elseif pc == 70 then
            c9.v = R[8]
            if not c9.v then
                pc = 78
            else
                pc = 72
            end
        elseif pc == 72 then
            c9.v = R[8]
            local _fruitWanted = up[22] and up[22].v(c9.v:GetAttribute("Mutation"), tonumber(c9.v:GetAttribute("Giant")) or 0)
            local _treeWanted = c3.v and up[22] and up[22].v(c3.v:GetAttribute("Mutation"), tonumber(c3.v:GetAttribute("Giant")) or 0)
            if not _fruitWanted and not _treeWanted then
                R[6] = c9.v
                R[7] = math.huge
            end
            pc = 78
        elseif pc == 78 then
            c9.v = R[6]
            if not c9.v then
                pc = 88
            else
                pc = 80
            end
        elseif pc == 80 then
            R[10] = c3.v
            c9.v = not R[10]
            if c9.v then
                pc = 88
            else
                pc = 83
            end
        elseif pc == 83 then
            R[10] = R[7]
            R[11] = R[5]
            if R[11] then
                pc = 87
            else
                pc = 86
            end
        elseif pc == 86 then
            R[11] = 0
            pc = 87
        elseif pc == 87 then
            c9.v = R[11] <= R[10]
            pc = 88
        elseif pc == 88 then
            do
                if R[6] and not c9.v and not R[1] then
                    local _c, _h, _r = up[12].v()
                    if _r then
                        local _ok, _p = pcall(function ()
                            return R[6]:GetPivot().Position
                        end)
                        if _ok and _p and up[16].v(_p, _r.Position) < 30 then
                            c9.v = true
                        end
                    end
                end
            end
            if not c9.v then
                pc = 129
            else
                pc = 90
            end
        elseif pc == 90 then
            do
                up[2].v.takingWanted = up[22] ~= nil and up[22].v(R[6]:GetAttribute("Mutation"), tonumber(R[6]:GetAttribute("Giant")) or 0) == true
            end do
                up[2].v.nextText = c3.v and SphinxTreeDesc(c3.v, R[4], up[20].v) or "Scanning trees"
            end
            c9.v = "Grabbing a fallen fruit"
            R[10] = up[2].v
            R[10].status = c9.v do
                local _f = R[6]:GetAttribute("Fruit")
                local _m = R[6]:GetAttribute("Mutation")
                local _g = tonumber(R[6]:GetAttribute("Giant"))
                local _t = "Grabbing " .. tostring(_f or "fallen fruit")
                if _m and _m ~= "Normal" and _m ~= "" then
                    _t = _t .. " (" .. tostring(_m) .. ")"
                end
                if _g and _g > 0 then
                    _t = _t .. " Giant " .. tostring(_g) .. "%"
                end
                R[10].status = _t
            end
            c9.v = up[9].v
            R[10] = R[0]
            R[11] = R[6]
            c9.v = c9.v(R[10], R[11])
            if not c9.v then
                pc = 109
            else
                pc = 98
            end
        elseif pc == 98 then
            c9.v = up[2].v
            R[10] = c9.v.fruits
            R[11] = 1
            R[10] = R[10] + R[11]
            c9.v.fruits = R[10]
            c9.v = up[5].v
            R[10] = R[0]
            c9.v(R[10])
            pc = 127
        elseif pc == 109 then
            c9.v = up[3].v
            R[11] = "lying"
            R[12] = tostring
            R[13] = R[6]
            R[14] = R[13];
            R[13] = R[13].GetAttribute
            R[15] = "FruitUid"
            _res = table.pack(R[13](R[14], R[15]))
            top = 13 + _res.n - 1
            for _i = 1, _res.n do
                setReg(13 + _i - 1, _res[_i])
            end
            _n = top - 13 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(13 + _i - 1)
            end
            R[12] = R[12](table.unpack(_args, 1, _n))
            R[10] = R[11] .. R[12]
            R[13] = up[10].v
            R[12] = R[13].cd
            R[11] = R[12].lying
            c9.v(R[10], R[11])
            pc = 127
        elseif pc == 127 then
            c9.v = true
            return c9.v
        elseif pc == 129 then
            R[10] = c3.v
            c9.v = not R[10]
            if not c9.v then
                pc = 147
            else
                pc = 132
            end
        elseif pc == 132 then
            c9.v = R[1]
            if not c9.v then
                pc = 135
            else
                pc = 134
            end
        elseif pc == 134 then
            c9.v = "No hunted fruit right now"
            pc = 135
        elseif pc == 135 then
            if c9.v then
                pc = 139
            else
                pc = 136
            end
        elseif pc == 136 then
            R[10] = "No tree left in zone "
            R[11] = R[2]
            c9.v = R[10] .. R[11]
            pc = 139
        elseif pc == 139 then
            R[10] = up[2].v
            R[10].status = c9.v
            c9.v = up[3].v
            R[10] = "chop"
            R[11] = 2
            c9.v(R[10], R[11])
            c9.v = false
            return c9.v
        elseif pc == 147 then
            do
                up[2].v.takingWanted = up[22] ~= nil and up[22].v(c3.v:GetAttribute("Mutation"), tonumber(c3.v:GetAttribute("Giant")) or 0) == true
            end do
                up[2].v.nextText = R[6] and SphinxFruitDesc(R[6]) or nil
            end
            R[10] = c3.v
            R[11] = R[10];
            R[10] = R[10].GetPivot
            R[10] = R[10](R[11])
            c9.v = R[10].Position
            R[12] = c9.v
            R[11] = R[12].X
            R[13] = up[10].v
            R[12] = R[13].corridorX
            R[10] = R[12] < R[11]
            if not R[10] then
                pc = 166
            else
                pc = 160
            end
        elseif pc == 160 then
            R[11] = up[11].v
            R[13] = c9.v
            R[12] = R[13].X
            R[11] = R[11](R[12])
            R[10] = not R[11]
            pc = 166
        elseif pc == 166 then
            if not R[10] then
                pc = 173
            else
                pc = 168
            end
        elseif pc == 168 then
            R[10] = "Waiting for the curtain"
            R[11] = up[2].v
            R[11].status = R[10]
            R[10] = false
            return R[10]
        elseif pc == 173 then
            R[11] = "tree"
            R[12] = tostring
            R[13] = c3.v
            R[14] = R[13];
            R[13] = R[13].GetAttribute
            R[15] = "TreeId"
            _res = table.pack(R[13](R[14], R[15]))
            top = 13 + _res.n - 1
            for _i = 1, _res.n do
                setReg(13 + _i - 1, _res[_i])
            end
            _n = top - 13 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(13 + _i - 1)
            end
            R[12] = R[12](table.unpack(_args, 1, _n))
            R[10] = R[11] .. R[12]
            R[11] = up[12].v
            R[11], R[12], R[13] = R[11]()
            R[15] = R[13]
            R[14] = not R[15]
            if not R[14] then
                pc = 190
            else
                pc = 188
            end
        elseif pc == 188 then
            R[14] = false
            return R[14]
        elseif pc == 190 then
            R[15] = "Spawn zone "
            R[16] = R[4]
            R[14] = R[15] .. R[16]
            R[15] = up[2].v
            R[15].status = R[14] do
                local _z = up[20].v and up[20].v.Zones and up[20].v.Zones[R[4]]
                local _f = _z and _z.Fruit
                local _m = c3.v:GetAttribute("Mutation")
                local _g = tonumber(c3.v:GetAttribute("Giant"))
                local _t = TravelState.Method == "Walk" and "Walk zone " .. tostring(R[4]) or R[14]
                if _f then
                    _t = _t .. " (" .. tostring(_f) .. ")"
                end
                if _m and _m ~= "Normal" and _m ~= "" then
                    _t = _t .. " " .. tostring(_m)
                end
                if _g and _g > 0 then
                    _t = _t .. " Giant " .. tostring(_g) .. "%"
                end
                R[15].status = _t
            end
            c17.v = R[13]
            R[16] = c17.v.Position
            R[15] = R[16].X
            c17.v = c9.v
            R[16] = c17.v.X
            R[14] = R[15] < R[16]
            if not R[14] then
                pc = 208
            else
                pc = 206
            end
        elseif pc == 206 then
            R[15] = 1
            R[14] = -R[15]
            pc = 208
        elseif pc == 208 then
            if R[14] then
                pc = 211
            else
                pc = 210
            end
        elseif pc == 210 then
            R[14] = 1
            pc = 211
        elseif pc == 211 then
            R[16] = Vector3
            R[15] = R[16].new
            R[18] = c9.v
            c17.v = R[18].X
            R[19] = R[14]
            R[22] = c3.v
            R[23] = R[22];
            R[22] = R[22].GetAttribute
            R[24] = "TrunkRadius"
            R[22] = R[22](R[23], R[24])
            R[21] = R[22]
            if R[21] then
                pc = 224
            else
                pc = 223
            end
        elseif pc == 223 then
            R[21] = 2.4
            pc = 224
        elseif pc == 224 then
            R[22] = 4
            R[20] = R[21] + R[22]
            R[18] = R[19] * R[20]
            R[16] = c17.v + R[18]
            c17.v = 3
            R[19] = c9.v
            R[18] = R[19].Z
            R[15] = R[15](R[16], c17.v, R[18])
            R[16] = function (...)
                return P[60]({[0] = c3}, ...)
            end
            R[18] = ChopTravelTo(R[15])
            c17.v = not R[18]
            if not c17.v then
                pc = 258
            else
                pc = 245
            end
        elseif pc == 245 then
            R[18] = R[16]
            R[18] = R[18]()
            c17.v = not R[18]
            if not c17.v then
                pc = 256
            else
                pc = 249
            end
        elseif pc == 249 then
            c17.v = up[3].v
            R[18] = R[10]
            R[21] = up[10].v
            R[20] = R[21].cd
            R[19] = R[20].chopFail
            c17.v(R[18], R[19])
            pc = 256
        elseif pc == 256 then
            c17.v = true
            return c17.v
        elseif pc == 258 then
            R[18] = R[16]
            R[18] = R[18]()
            c17.v = R[18]
            if c17.v then
                pc = 268
            else
                pc = 262
            end
        elseif pc == 262 then
            R[18] = up[14].v
            R[19] = up[15].v
            _res = table.pack(R[19]())
            top = 19 + _res.n - 1
            for _i = 1, _res.n do
                setReg(19 + _i - 1, _res[_i])
            end
            _n = top - 19 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(19 + _i - 1)
            end
            R[18] = R[18](table.unpack(_args, 1, _n))
            c17.v = not R[18]
            pc = 268
        elseif pc == 268 then
            if not c17.v then
                pc = 271
            else
                pc = 269
            end
        elseif pc == 269 then
            c17.v = true
            return c17.v
        elseif pc == 271 then
            c17.v = nil
            R[18] = workspace
            R[19] = R[18];
            R[18] = R[18].FindFirstChild
            R[20] = "GroundFruits"
            R[18] = R[18](R[19], R[20])
            R[19] = R[18]
            if not R[19] then
                pc = 288
            else
                pc = 280
            end
        elseif pc == 280 then
            R[21] = R[18]
            R[20] = R[21].ChildAdded
            R[21] = R[20];
            R[20] = R[20].Connect
            R[22] = function (...)
                return P[61]({[0] = c17, [1] = up[16], [2] = c9, [3] = up[10]}, ...)
            end
            R[20] = R[20](R[21], R[22])
            R[19] = R[20]
            pc = 288
        elseif pc == 288 then
            do
                local _hp = tonumber(c3.v:GetAttribute("Health"))
                local _max = tonumber(c3.v:GetAttribute("MaxHealth"))
                R[33] = (_hp ~= nil and _max ~= nil and _hp == _max) and (os.clock() + 5) or 0
                R[34] = nil
            end
            R[21] = "Chopping zone "
            R[22] = R[4]
            R[20] = R[21] .. R[22]
            R[21] = up[2].v
            R[21].status = R[20] do
                local _z = up[20].v and up[20].v.Zones and up[20].v.Zones[R[4]]
                local _f = _z and _z.Fruit
                local _m = c3.v:GetAttribute("Mutation")
                local _g = tonumber(c3.v:GetAttribute("Giant"))
                local _t = R[20]
                if _f then
                    _t = _t .. " (" .. tostring(_f) .. ")"
                end
                if _m and _m ~= "Normal" and _m ~= "" then
                    _t = _t .. " " .. tostring(_m)
                end
                if _g and _g > 0 then
                    _t = _t .. " Giant " .. tostring(_g) .. "%"
                end
                R[21].status = _t
                up[2].v.currentTree = c3.v
            end
            R[21] = os
            R[20] = R[21].clock
            R[20] = R[20]()
            R[22] = math
            R[21] = R[22].min
            R[25] = math
            R[24] = R[25].max
            R[26] = up[2].v
            R[25] = R[26].maxChop
            R[26] = up[17].v
            R[28] = c3.v
            R[29] = R[28];
            R[28] = R[28].GetAttribute
            R[30] = "MaxHealth"
            R[28] = R[28](R[29], R[30])
            R[27] = R[28]
            if R[27] then
                pc = 318
            else
                pc = 317
            end
        elseif pc == 317 then
            R[27] = 1
            pc = 318
        elseif pc == 318 then
            _res = table.pack(R[26](R[27]))
            top = 26 + _res.n - 1
            for _i = 1, _res.n do
                setReg(26 + _i - 1, _res[_i])
            end
            _n = top - 25 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(25 + _i - 1)
            end
            R[24] = R[24](table.unpack(_args, 1, _n))
            R[25] = 3
            R[23] = R[24] * R[25]
            R[24] = 6
            R[22] = R[23] + R[24]
            R[24] = up[10].v
            R[23] = R[24].chopMax
            R[21] = R[21](R[22], R[23])
            R[22] = c3.v
            R[23] = R[22];
            R[22] = R[22].GetAttribute
            R[24] = "Health"
            R[22] = R[22](R[23], R[24])
            R[24] = os
            R[23] = R[24].clock
            R[23] = R[23]()
            pc = 337
        elseif pc == 337 then
            R[25] = up[18].v
            R[26] = R[0]
            R[25] = R[25](R[26])
            R[24] = R[25]
            if not R[24] then
                pc = 345
            else
                pc = 342
            end
        elseif pc == 342 then
            R[25] = up[2].v
            R[24] = R[25].chop
            pc = 345
        elseif pc == 345 then
            if not R[24] then
                pc = 348
            else
                pc = 346
            end
        elseif pc == 346 then
            R[25] = c3.v
            R[24] = R[25].Parent
            pc = 348
        elseif pc == 348 then
            if not R[24] then
                pc = 353
            else
                pc = 349
            end
        elseif pc == 349 then
            R[25] = R[16]
            R[25] = R[25]()
            R[24] = not R[25]
            pc = 353
        elseif pc == 353 then
            if not R[24] then
                pc = 440
            else
                pc = 354
            end
        elseif pc == 354 then
            R[24] = up[12].v
            R[24], R[25], R[26] = R[24]()
            R[28] = R[26]
            R[27] = not R[28]
            if R[27] then
                pc = 371
            else
                pc = 360
            end
        elseif pc == 360 then
            R[28] = up[16].v
            R[30] = R[26]
            R[29] = R[30].Position
            R[30] = c9.v
            R[28] = R[28](R[29], R[30])
            R[30] = up[10].v
            R[29] = R[30].chopReach
            R[27] = R[29] < R[28]
            pc = 371
        elseif pc == 371 then
            if R[27] then
                pc = 376
            else
                pc = 372
            end
        elseif pc == 372 then
            R[28] = up[4].v
            R[29] = "CarriedFruit"
            R[28] = R[28](R[29])
            R[27] = R[28]
            pc = 376
        elseif pc == 376 then
            if not R[27] then
                pc = 379
            else
                pc = 377
            end
        elseif pc == 377 then
            pc = 440
        elseif pc == 379 then
            R[27] = c3.v
            R[28] = R[27];
            R[27] = R[27].GetAttribute
            R[29] = "Health"
            R[27] = R[27](R[28], R[29])
            R[29] = R[27]
            R[30] = R[22]
            R[28] = R[29] ~= R[30]
            if not R[28] then
                pc = 396
            else
                pc = 388
            end
        elseif pc == 388 then
            R[28] = R[27]
            R[30] = os
            R[29] = R[30].clock
            R[29] = R[29]()
            R[22] = R[28]
            R[23] = R[29]
            pc = 396
        elseif pc == 396 then
            R[31] = os
            R[30] = R[31].clock
            R[30] = R[30]()
            R[31] = R[20]
            R[29] = R[30] - R[31]
            R[30] = R[21]
            R[28] = R[30] < R[29]
            if R[28] then
                pc = 414
            else
                pc = 405
            end
        elseif pc == 405 then
            R[31] = os
            R[30] = R[31].clock
            R[30] = R[30]()
            R[31] = R[23]
            R[29] = R[30] - R[31]
            R[31] = up[10].v
            R[30] = R[31].chopNoDamage
            R[28] = R[30] < R[29]
            pc = 414
        elseif pc == 414 then
            if not R[28] then
                pc = 424
            else
                pc = 415
            end
        elseif pc == 415 then
            R[28] = up[3].v
            R[29] = R[10]
            R[32] = up[10].v
            R[31] = R[32].cd
            R[30] = R[31].chopStuck
            R[28](R[29], R[30])
            pc = 440
        elseif pc == 424 then
            R[29] = up[19].v
            R[28] = R[29].TreeChop
            R[29] = R[28];
            R[28] = R[28].FireServer
            R[30] = c3.v
            R[28](R[29], R[30])
            R[29] = task
            R[28] = R[29].wait
            R[29] = swingDelay((tonumber(up[20].v and up[20].v.HitCooldown) or 0.35) + 0.05)
            R[28](R[29]) do
                if os.clock() < (R[33] or 0) then
                    local function _allow(_f)
                        local _name = _f:GetAttribute("Fruit")
                        local _mut = _f:GetAttribute("Mutation")
                        local _hasMut = _mut ~= nil and _mut ~= "" and _mut ~= "Normal"
                        local _z = up[20].v and up[20].v.Zones and up[20].v.Zones[R[4]]
                        local _pure = _z ~= nil and _name == _z.Fruit
                        if up[2].v.mutationOnly then
                            return up[22] ~= nil and up[22].v(_mut or "Normal", tonumber(_f:GetAttribute("Giant")) or 0) == true
                        end
                        return _pure or (up[2].v.getFruitMutation and _hasMut)
                    end
                    local _gf = workspace:FindFirstChild("GroundFruits")
                    local _c, _h, _r = up[12].v()
                    local _best, _bd = nil, 30
                    if _gf then
                        for _, _f in ipairs(_gf:GetChildren()) do
                            local _uid = _f:GetAttribute("FruitUid")
                            if (_uid == nil or up[0].v("lying" .. tostring(_uid))) and _allow(_f) then
                                local _ok, _p = pcall(function ()
                                    return _f:GetPivot().Position
                                end)
                                if _ok and _p then
                                    local _d = up[16].v(_p, c9.v)
                                    if _r then
                                        local _d2 = up[16].v(_p, _r.Position)
                                        if _d2 < _d then
                                            _d = _d2
                                        end
                                    end
                                    if _d < 30 and _d < _bd then
                                        _best, _bd = _f, _d
                                    end
                                end
                            end
                        end
                    end
                    if _best then
                        c17.v = _best
                        R[34] = true
                    end
                end
            end
            if R[34] then
                pc = 440
            else
                pc = 337
            end
        elseif pc == 440 then
            R[24] = R[16]
            R[24] = R[24]()
            pc = 479
        elseif pc == 444 then
            R[25] = os
            R[24] = R[25].clock
            R[24] = R[24]()
            R[20] = R[24]
            pc = 448
        elseif pc == 448 then
            R[25] = up[18].v
            R[26] = R[0]
            R[25] = R[25](R[26])
            R[24] = R[25]
            if not R[24] then
                pc = 460
            else
                pc = 453
            end
        elseif pc == 453 then
            R[25] = c17.v
            if not R[25] then
                pc = 459
            else
                pc = 455
            end
        elseif pc == 455 then
            R[26] = up[21].v
            R[27] = c17.v
            R[26] = R[26](R[27])
            R[25] = R[26]
            pc = 459
        elseif pc == 459 then
            R[24] = not R[25]
            pc = 460
        elseif pc == 460 then
            if not R[24] then
                pc = 471
            else
                pc = 462
            end
        elseif pc == 462 then
            R[27] = os
            R[26] = R[27].clock
            R[26] = R[26]()
            R[27] = R[20]
            R[25] = R[26] - R[27]
            R[27] = up[10].v
            R[26] = R[27].dropWait
            R[24] = R[25] < R[26]
            pc = 471
        elseif pc == 471 then
            if not R[24] then
                pc = 479
            else
                pc = 473
            end
        elseif pc == 473 then
            R[25] = task
            R[24] = R[25].wait
            R[25] = 0.1
            R[24](R[25])
            pc = 448
        elseif pc == 479 then
            do
                local _hang = SphinxHangingFruit(c3.v, R[0], up[2].v, up[10].v, up[18].v, up[4].v)
                if _hang then
                    if R[19] then
                        R[19]:Disconnect()
                        R[19] = nil
                    end
                    if up[4].v("CarriedFruit") then
                        up[2].v.fruits = up[2].v.fruits + 1
                        up[5].v(R[0])
                    end
                    return true
                end
            end do
                R[34] = nil
                if R[16]() or c17.v then
                    local _deadline = os.clock() + 5
                    local _last = nil
                    local _walkAt = 0
                    local function _allow(_f)
                        local _name = _f:GetAttribute("Fruit")
                        local _mut = _f:GetAttribute("Mutation")
                        local _hasMut = _mut ~= nil and _mut ~= "" and _mut ~= "Normal"
                        local _z = up[20].v and up[20].v.Zones and up[20].v.Zones[R[4]]
                        local _pure = _z ~= nil and _name == _z.Fruit
                        if up[2].v.mutationOnly then
                            return up[22] ~= nil and up[22].v(_mut or "Normal", tonumber(_f:GetAttribute("Giant")) or 0) == true
                        end
                        return _pure or (up[2].v.getFruitMutation and _hasMut)
                    end
                    while os.clock() < _deadline do
                        if not up[18].v(R[0]) then
                            break
                        end
                        if up[4].v("CarriedFruit") then
                            break
                        end
                        local _cand = c17.v
                        if not _cand then
                            local _gf = workspace:FindFirstChild("GroundFruits")
                            local _c, _h, _r = up[12].v()
                            local _best, _bd = nil, 30
                            if _gf then
                                for _, _f in ipairs(_gf:GetChildren()) do
                                    local _uid = _f:GetAttribute("FruitUid")
                                    if (_uid == nil or up[0].v("lying" .. tostring(_uid))) and _allow(_f) then
                                        local _ok, _p = pcall(function ()
                                            return _f:GetPivot().Position
                                        end)
                                        if _ok and _p then
                                            local _d = up[16].v(_p, c9.v)
                                            if _r then
                                                local _d2 = up[16].v(_p, _r.Position)
                                                if _d2 < _d then
                                                    _d = _d2
                                                end
                                            end
                                            if _d < 30 and _d < _bd then
                                                _best, _bd = _f, _d
                                            end
                                        end
                                    end
                                end
                            end
                            _cand = _best
                            if _cand then
                                c17.v = _cand
                            end
                        end
                        if _cand and not _cand.Parent then
                            c17.v = nil
                            _cand = nil
                        end
                        if _cand then
                            _last = _cand
                            up[2].v.takingWanted = up[22] ~= nil and up[22].v(_cand:GetAttribute("Mutation"), tonumber(_cand:GetAttribute("Giant")) or 0) == true
                            local _fn = _cand:GetAttribute("Fruit")
                            local _fm = _cand:GetAttribute("Mutation")
                            local _fg = tonumber(_cand:GetAttribute("Giant"))
                            local _ft = "Grabbing " .. tostring(_fn or "fallen fruit")
                            if _fm and _fm ~= "Normal" and _fm ~= "" then
                                _ft = _ft .. " (" .. tostring(_fm) .. ")"
                            end
                            if _fg and _fg > 0 then
                                _ft = _ft .. " Giant " .. tostring(_fg) .. "%"
                            end
                            up[2].v.status = _ft
                            if up[2].v.nextFor ~= _cand then
                                up[2].v.nextFor = _cand
                                local _nt, _nz = up[7].v(up[6].v(), R[1])
                                up[2].v.nextText = _nt and SphinxTreeDesc(_nt, _nz, up[20].v) or "Scanning trees"
                            end
                            local _c, _h, _r = up[12].v()
                            local _ok, _p = pcall(function ()
                                return _cand:GetPivot().Position
                            end)
                            local _d = (_r and _ok and _p) and up[16].v(_p, _r.Position) or 999
                            if _h and _r and _ok and _p and _d > up[10].v.promptReach and os.clock() < _deadline - 1 then
                                if os.clock() - _walkAt > 0.8 then
                                    _walkAt = os.clock()
                                    _h:MoveTo(Vector3.new(_p.X, _r.Position.Y, _p.Z))
                                end
                                task.wait(0.2)
                            else
                                local _prompt = _cand:FindFirstChild("BuyPrompt", true) or _cand:FindFirstChild("Interact", true) or _cand:FindFirstChildWhichIsA("ProximityPrompt", true)
                                if _prompt then
                                    pcall(function ()
                                        _prompt:InputHoldBegin()
                                    end)
                                    task.wait((tonumber(_prompt.HoldDuration) or 0) + 0.3)
                                    pcall(function ()
                                        _prompt:InputHoldEnd()
                                    end)
                                    task.wait(0.5)
                                    if not up[4].v("CarriedFruit") and type(fireproximityprompt) == "function" then
                                        pcall(fireproximityprompt, _prompt)
                                        task.wait(0.5)
                                    end
                                else
                                    up[9].v(R[0], _cand)
                                end
                                if up[4].v("CarriedFruit") then
                                    if R[19] then
                                        R[19]:Disconnect()
                                        R[19] = nil
                                    end
                                    up[2].v.fruits = up[2].v.fruits + 1
                                    up[5].v(R[0])
                                    return true
                                end
                                task.wait(0.3)
                            end
                        else
                            up[2].v.status = "Scanning nearby fruit"
                            task.wait(0.2)
                        end
                    end
                    if _last and not up[4].v("CarriedFruit") then
                        local _uid = _last:GetAttribute("FruitUid")
                        if _uid ~= nil then
                            up[3].v("lying" .. tostring(_uid), up[10].v.cd.lying)
                        end
                    end
                end
            end
            R[24] = R[19]
            if not R[24] then
                pc = 485
            else
                pc = 481
            end
        elseif pc == 481 then
            R[24] = R[19]
            R[25] = R[24];
            R[24] = R[24].Disconnect
            R[24](R[25])
            pc = 485
        elseif pc == 485 then
            R[25] = up[18].v
            R[26] = R[0]
            R[25] = R[25](R[26])
            R[24] = not R[25]
            if not R[24] then
                pc = 492
            else
                pc = 490
            end
        elseif pc == 490 then
            R[24] = true
            return R[24]
        elseif pc == 492 then
            R[24] = up[4].v
            R[25] = "CarriedFruit"
            R[24] = R[24](R[25])
            if not R[24] then
                pc = 500
            else
                pc = 496
            end
        elseif pc == 496 then
            R[24] = up[5].v
            R[25] = R[0]
            R[24](R[25])
            pc = 518
        elseif pc == 500 then
            R[24] = c17.v
            if not R[24] then
                pc = 507
            else
                pc = 502
            end
        elseif pc == 502 then
            R[25] = up[9].v
            R[26] = R[0]
            R[27] = c17.v
            R[25] = R[25](R[26], R[27])
            R[24] = R[25]
            pc = 507
        elseif pc == 507 then
            if not R[24] then
                pc = 518
            else
                pc = 508
            end
        elseif pc == 508 then
            R[24] = up[2].v
            R[25] = R[24].fruits
            R[26] = 1
            R[25] = R[25] + R[26]
            R[24].fruits = R[25]
            R[24] = up[5].v
            R[25] = R[0]
            R[24](R[25])
            pc = 518
        elseif pc == 518 then
            R[24] = true
            return R[24]
        elseif pc == 520 then
            return
        else
            break
        end
    end
end
P[60] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[2] = R[1];
            R[1] = R[1].GetAttribute
            R[3] = "State"
            R[1] = R[1](R[2], R[3])
            R[2] = "Standing"
            R[0] = R[1] ~= R[2]
            return R[0]
        elseif pc == 8 then
            return
        else
            break
        end
    end
end
P[61] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 1
    while true do
        if pc == 1 then
            R[2] = task
            R[1] = R[2].wait
            R[2] = 0.1
            R[1](R[2])
            R[1] = R[0]
            R[2] = R[1];
            R[1] = R[1].GetAttribute
            R[3] = "DropFrom"
            R[1] = R[1](R[2], R[3])
            R[3] = up[0].v
            R[2] = not R[3]
            if not R[2] then
                pc = 14
            else
                pc = 13
            end
        elseif pc == 13 then
            R[2] = R[1]
            pc = 14
        elseif pc == 14 then
            if not R[2] then
                pc = 24
            else
                pc = 15
            end
        elseif pc == 15 then
            R[3] = up[1].v
            R[4] = R[1]
            R[5] = up[2].v
            R[3] = R[3](R[4], R[5])
            R[5] = up[3].v
            R[4] = R[5].dropRadius
            R[2] = R[3] < R[4]
            pc = 24
        elseif pc == 24 then
            if not R[2] then
                pc = 27
            else
                pc = 25
            end
        elseif pc == 25 then
            R[2] = R[0]
            up[0].v = R[2]
            pc = 27
        elseif pc == 27 then
            return
        else
            break
        end
    end
end
P[62] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            R[0] = R[0]()
            R[1] = R[0]
            if not R[1] then
                pc = 10
            else
                pc = 4
            end
        elseif pc == 4 then
            R[2] = R[0]
            R[3] = R[2];
            R[2] = R[2].FindFirstChild
            R[4] = "Base"
            R[2] = R[2](R[3], R[4])
            R[1] = R[2]
            pc = 10
        elseif pc == 10 then
            R[2] = R[1]
            if not R[2] then
                pc = 17
            else
                pc = 12
            end
        elseif pc == 12 then
            R[3] = R[1]
            R[4] = R[3];
            R[3] = R[3].FindFirstChild
            R[5] = "Training"
            R[3] = R[3](R[4], R[5])
            R[2] = R[3]
            pc = 17
        elseif pc == 17 then
            R[3] = R[2]
            if not R[3] then
                pc = 24
            else
                pc = 19
            end
        elseif pc == 19 then
            R[4] = R[2]
            R[5] = R[4];
            R[4] = R[4].FindFirstChild
            R[6] = "TrainingLog"
            R[4] = R[4](R[5], R[6])
            R[3] = R[4]
            pc = 24
        elseif pc == 24 then
            return R[3]
        elseif pc == 25 then
            return
        else
            break
        end
    end
end
P[63] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[1] = R[1]()
            R[2] = up[1].v
            R[2], R[3], R[4] = R[2]()
            R[6] = R[1]
            if not R[6] then
                pc = 7
            else
                pc = 6
            end
        elseif pc == 6 then
            R[6] = R[4]
            pc = 7
        elseif pc == 7 then
            R[5] = not R[6]
            if not R[5] then
                pc = 11
            else
                pc = 9
            end
        elseif pc == 9 then
            R[5] = false
            return R[5]
        elseif pc == 11 then
            R[6] = R[1]
            R[7] = R[6];
            R[6] = R[6].GetPivot
            R[6] = R[6](R[7])
            R[5] = R[6].Position
            R[6] = "Training"
            R[7] = up[2].v
            R[7].status = R[6]
            R[7] = up[3].v
            R[9] = R[4]
            R[8] = R[9].Position
            R[9] = R[5]
            R[7] = R[7](R[8], R[9])
            R[10] = up[4].v
            R[9] = R[10].trainReach
            R[10] = 1.5
            R[8] = R[9] + R[10]
            R[6] = R[8] < R[7]
            if not R[6] then
                pc = 45
            else
                pc = 32
            end
        elseif pc == 32 then
            R[7] = up[5].v
            R[8] = R[0]
            R[9] = up[6].v
            R[10] = R[5]
            R[12] = up[4].v
            R[11] = R[12].trainReach
            R[9] = R[9](R[10], R[11])
            R[10] = 1.5
            R[7] = R[7](R[8], R[9], R[10])
            R[6] = not R[7]
            if not R[6] then
                pc = 45
            else
                pc = 43
            end
        elseif pc == 43 then
            R[6] = true
            return R[6]
        elseif pc == 45 then
            R[8] = up[2].v
            R[7] = R[8].trainMode
            R[8] = "Always"
            R[6] = R[7] == R[8]
            R[8] = os
            R[7] = R[8].clock
            R[7] = R[7]()
            pc = 54
        elseif pc == 54 then
            R[9] = up[7].v
            R[10] = R[0]
            R[9] = R[9](R[10])
            R[8] = R[9]
            if not R[8] then
                pc = 62
            else
                pc = 59
            end
        elseif pc == 59 then
            R[9] = up[2].v
            R[8] = R[9].train
            pc = 62
        elseif pc == 62 then
            if not R[8] then
                pc = 74
            else
                pc = 63
            end
        elseif pc == 63 then
            R[11] = os
            R[10] = R[11].clock
            R[10] = R[10]()
            R[11] = R[7]
            R[9] = R[10] - R[11]
            R[11] = up[4].v
            R[10] = R[11].trainSlice
            R[8] = R[9] < R[10]
            pc = 74
        elseif pc == 74 then
            if not R[8] then
                pc = 135
            else
                pc = 75
            end
        elseif pc == 75 then
            R[9] = task
            R[8] = R[9].wait
            R[9] = 0.25
            R[8](R[9])
            R[9] = up[2].v
            R[8] = R[9].chop
            if not R[8] then
                pc = 86
            else
                pc = 84
            end
        elseif pc == 84 then
            R[9] = up[2].v
            R[8] = R[9].leaveTrain
            pc = 86
        elseif pc == 86 then
            if not R[8] then
                pc = 99
            else
                pc = 87
            end
        elseif pc == 87 then
            R[10] = up[8].v
            R[9] = R[10].lyingHunted
            R[10] = 0
            R[8] = R[10] < R[9]
            if R[8] then
                pc = 99
            else
                pc = 94
            end
        elseif pc == 94 then
            R[10] = up[8].v
            R[9] = R[10].treesHunted
            R[10] = 0
            R[8] = R[10] < R[9]
            pc = 99
        elseif pc == 99 then
            if not R[8] then
                pc = 106
            else
                pc = 101
            end
        elseif pc == 101 then
            R[8] = "Leaving training for a mutation"
            R[9] = up[2].v
            R[9].status = R[8]
            R[8] = true
            return R[8]
        elseif pc == 106 then
            R[9] = up[2].v
            R[8] = R[9].chop
            if not R[8] then
                pc = 112
            else
                pc = 110
            end
        elseif pc == 110 then
            R[9] = R[6]
            R[8] = not R[9]
            pc = 112
        elseif pc == 112 then
            if not R[8] then
                pc = 117
            else
                pc = 113
            end
        elseif pc == 113 then
            R[9] = up[9].v
            R[10] = "chop"
            R[9] = R[9](R[10])
            R[8] = R[9]
            pc = 117
        elseif pc == 117 then
            if not R[8] then
                pc = 134
            else
                pc = 118
            end
        elseif pc == 118 then
            R[8] = up[10].v
            R[9] = up[11].v
            R[9] = R[9]()
            R[10] = false
            R[8] = R[8](R[9], R[10])
            R[9] = up[12].v
            R[10] = up[11].v
            R[10] = R[10]()
            R[11] = false
            R[9] = R[9](R[10], R[11])
            R[10] = R[8]
            if R[10] then
                pc = 131
            else
                pc = 130
            end
        elseif pc == 130 then
            R[10] = R[9]
            pc = 131
        elseif pc == 131 then
            if not R[10] then
                pc = 134
            else
                pc = 132
            end
        elseif pc == 132 then
            R[10] = true
            return R[10]
        elseif pc == 134 then
            pc = 54
        elseif pc == 135 then
            R[8] = true
            return R[8]
        elseif pc == 137 then
            return
        else
            break
        end
    end
end
P[64] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = {}
            R[1] = ipairs
            R[2] = up[0].v
            _res = table.pack(R[2]())
            top = 2 + _res.n - 1
            for _i = 1, _res.n do
                setReg(2 + _i - 1, _res[_i])
            end
            _n = top - 2 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(2 + _i - 1)
            end
            R[1], R[2], R[3] = R[1](table.unpack(_args, 1, _n))
            pc = 29
        elseif pc == 7 then
            R[7] = next
            R[9] = up[1].v
            R[8] = R[9].feedPens
            R[7] = R[7](R[8])
            R[8] = nil
            R[6] = R[7] == R[8]
            if R[6] then
                pc = 19
            else
                pc = 14
            end
        elseif pc == 14 then
            R[8] = up[1].v
            R[7] = R[8].feedPens
            R[9] = R[5]
            R[8] = R[9].slot
            R[6] = R[7][R[8]]
            pc = 19
        elseif pc == 19 then
            if not R[6] then
                pc = 29
            else
                pc = 20
            end
        elseif pc == 20 then
            R[6] = R[5]
            R[7] = R[0]
            R[10] = R[0]
            R[9] = #R[10]
            R[10] = 1
            R[8] = R[9] + R[10]
            R[7][R[8]] = R[6]
            pc = 29
        elseif pc == 29 then
            R[4], R[5] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 7
            else
                pc = 31
            end
        elseif pc == 31 then
            R[1] = R[0]
            return R[1]
        elseif pc == 33 then
            return
        else
            break
        end
    end
end
P[65] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[2] = R[0]
            R[3] = R[2];
            R[2] = R[2].GetAttribute
            R[4] = "Mutation"
            _res = table.pack(R[2](R[3], R[4]))
            top = 2 + _res.n - 1
            for _i = 1, _res.n do
                setReg(2 + _i - 1, _res[_i])
            end
            _n = top - 2 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(2 + _i - 1)
            end
            R[1] = R[1](table.unpack(_args, 1, _n))
            R[3] = up[1].v
            R[4] = "Fruits"
            R[3] = R[3](R[4])
            R[5] = up[2].v
            R[4] = R[5].lowBag
            R[2] = R[3] <= R[4]
            R[3], R[4], R[5] = nil
            R[6] = ipairs
            R[7] = up[3].v
            _res = table.pack(R[7]())
            top = 7 + _res.n - 1
            for _i = 1, _res.n do
                setReg(7 + _i - 1, _res[_i])
            end
            _n = top - 7 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(7 + _i - 1)
            end
            R[6], R[7], R[8] = R[6](table.unpack(_args, 1, _n))
            pc = 106
        elseif pc == 21 then
            R[11] = {}
            R[12] = 0
            R[13] = ipairs
            R[14] = up[0].v
            R[16] = R[10]
            R[15] = R[16].mutation
            _res = table.pack(R[14](R[15]))
            top = 14 + _res.n - 1
            for _i = 1, _res.n do
                setReg(14 + _i - 1, _res[_i])
            end
            _n = top - 14 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(14 + _i - 1)
            end
            R[13], R[14], R[15] = R[13](table.unpack(_args, 1, _n))
            pc = 40
        elseif pc == 31 then
            R[18] = true
            R[19] = R[11]
            R[20] = R[17]
            R[19][R[20]] = R[18]
            R[19] = R[12]
            R[20] = 1
            R[18] = R[19] + R[20]
            R[12] = R[18]
            pc = 40
        elseif pc == 40 then
            R[16], R[17] = R[13](R[14], R[15])
            if R[16] ~= nil then
                R[15] = R[16];
                pc = 31
            else
                pc = 42
            end
        elseif pc == 42 then
            R[13] = 0
            R[14] = ipairs
            R[15] = R[1]
            R[14], R[15], R[16] = R[14](R[15])
            pc = 57
        elseif pc == 48 then
            R[21] = R[11]
            R[22] = R[18]
            R[20] = R[21][R[22]]
            R[19] = not R[20]
            if not R[19] then
                pc = 57
            else
                pc = 53
            end
        elseif pc == 53 then
            R[20] = R[13]
            R[21] = 1
            R[19] = R[20] + R[21]
            R[13] = R[19]
            pc = 57
        elseif pc == 57 then
            R[17], R[18] = R[14](R[15], R[16])
            if R[17] ~= nil then
                R[16] = R[17];
                pc = 48
            else
                pc = 59
            end
        elseif pc == 59 then
            R[16] = R[1]
            R[15] = #R[16]
            R[16] = 0
            R[14] = R[15] == R[16]
            if R[14] then
                pc = 80
            else
                pc = 66
            end
        elseif pc == 66 then
            R[16] = R[12]
            R[17] = R[13]
            R[15] = R[16] + R[17]
            R[17] = up[4].v
            R[16] = R[17].maxMut
            R[14] = R[15] <= R[16]
            if not R[14] then
                pc = 80
            else
                pc = 73
            end
        elseif pc == 73 then
            R[15] = R[13]
            R[16] = 0
            R[14] = R[16] < R[15]
            if R[14] then
                pc = 80
            else
                pc = 79
            end
        elseif pc == 79 then
            R[14] = R[2]
            pc = 80
        elseif pc == 80 then
            R[15] = R[14]
            if not R[15] then
                pc = 106
            else
                pc = 82
            end
        elseif pc == 82 then
            R[17] = R[13]
            R[18] = 1000
            R[16] = R[17] * R[18]
            R[18] = R[10]
            R[17] = R[18].index
            R[15] = R[16] + R[17]
            R[17] = R[4]
            R[16] = not R[17]
            if R[16] then
                pc = 99
            else
                pc = 95
            end
        elseif pc == 95 then
            R[17] = R[15]
            R[18] = R[4]
            R[16] = R[18] < R[17]
            pc = 99
        elseif pc == 99 then
            if not R[16] then
                pc = 106
            else
                pc = 100
            end
        elseif pc == 100 then
            R[16] = R[10]
            R[17] = R[15]
            R[18] = R[13]
            R[3] = R[16]
            R[4] = R[17]
            R[5] = R[18]
            pc = 106
        elseif pc == 106 then
            R[9], R[10] = R[6](R[7], R[8])
            if R[9] ~= nil then
                R[8] = R[9];
                pc = 21
            else
                pc = 108
            end
        elseif pc == 108 then
            R[6] = R[3]
            R[7] = R[5]
            if R[7] then
                pc = 112
            else
                pc = 111
            end
        elseif pc == 111 then
            R[7] = 0
            pc = 112
        elseif pc == 112 then
            return R[6], R[7]
        elseif pc == 113 then
            return
        else
            break
        end
    end
end
P[66] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[3] = R[0]
            R[2] = #R[3]
            R[4] = up[0].v
            R[3] = R[4].feedBatch
            R[1] = R[3] <= R[2]
            if R[1] then
                pc = 17
            else
                pc = 9
            end
        elseif pc == 9 then
            R[2] = up[1].v
            R[3] = "Fruits"
            R[2] = R[2](R[3])
            R[4] = up[2].v
            R[3] = R[4].lowBag
            R[1] = R[2] <= R[3]
            pc = 17
        elseif pc == 17 then
            if R[1] then
                pc = 23
            else
                pc = 18
            end
        elseif pc == 18 then
            R[3] = up[0].v
            R[2] = R[3].chop
            R[1] = not R[2]
            pc = 23
        elseif pc == 23 then
            if not R[1] then
                pc = 26
            else
                pc = 24
            end
        elseif pc == 24 then
            R[1] = true
            return R[1]
        elseif pc == 26 then
            R[1] = ipairs
            R[2] = R[0]
            R[1], R[2], R[3] = R[1](R[2])
            pc = 42
        elseif pc == 30 then
            R[6] = up[3].v
            R[7] = R[5]
            R[6], R[7] = R[6](R[7])
            R[8] = R[6]
            if not R[8] then
                pc = 39
            else
                pc = 35
            end
        elseif pc == 35 then
            R[9] = R[7]
            R[10] = 0
            R[8] = R[10] < R[9]
            pc = 39
        elseif pc == 39 then
            if not R[8] then
                pc = 42
            else
                pc = 40
            end
        elseif pc == 40 then
            R[8] = true
            return R[8]
        elseif pc == 42 then
            R[4], R[5] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 30
            else
                pc = 44
            end
        elseif pc == 44 then
            R[3] = up[4].v
            R[4] = up[5].v
            R[4] = R[4]()
            R[5] = false
            R[3] = R[3](R[4], R[5])
            R[2] = R[3]
            if R[2] then
                pc = 57
            else
                pc = 51
            end
        elseif pc == 51 then
            R[3] = up[6].v
            R[4] = up[5].v
            R[4] = R[4]()
            R[5] = false
            R[3] = R[3](R[4], R[5])
            R[2] = R[3]
            pc = 57
        elseif pc == 57 then
            R[1] = not R[2]
            return R[1]
        elseif pc == 59 then
            return
        else
            break
        end
    end
end
P[67] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[3] = "feed"
            R[2] = R[2](R[3])
            R[1] = not R[2]
            if not R[1] then
                pc = 8
            else
                pc = 6
            end
        elseif pc == 6 then
            R[1] = false
            return R[1]
        elseif pc == 8 then
            R[1] = up[1].v
            R[2] = "Fruit"
            R[1] = R[1](R[2]) do
                local _keep = {}
                for _, _f in ipairs(R[1]) do
                    if not ((tonumber(_f:GetAttribute("Giant")) or 0) > 0) then
                        _keep[#_keep + 1] = _f
                    end
                end
                R[1] = _keep
            end
            R[4] = R[1]
            R[3] = #R[4]
            R[4] = 0
            R[2] = R[3] == R[4]
            if R[2] then
                pc = 24
            else
                pc = 19
            end
        elseif pc == 19 then
            R[3] = up[2].v
            R[4] = R[1]
            R[3] = R[3](R[4])
            R[2] = not R[3]
            pc = 24
        elseif pc == 24 then
            if not R[2] then
                pc = 27
            else
                pc = 25
            end
        elseif pc == 25 then
            R[2] = false
            return R[2]
        elseif pc == 27 then
            R[3] = table
            R[2] = R[3].sort
            R[3] = R[1]
            R[4] = function (...)
                return P[68]({[0] = up[3]}, ...)
            end
            R[2](R[3], R[4])
            R[2] = false
            R[3] = ipairs
            R[4] = R[1]
            R[3], R[4], R[5] = R[3](R[4])
            pc = 146
        elseif pc == 37 then
            R[9] = up[4].v
            R[10] = R[0]
            R[9] = R[9](R[10])
            R[8] = not R[9]
            if not R[8] then
                pc = 44
            else
                pc = 42
            end
        elseif pc == 42 then
            pc = 148
        elseif pc == 44 then
            R[8] = up[5].v
            R[9] = R[7]
            R[8] = R[8](R[9])
            R[9] = R[8]
            if not R[9] then
                pc = 52
            else
                pc = 49
            end
        elseif pc == 49 then
            R[10] = R[8]
            R[9] = R[10].prompt
            pc = 52
        elseif pc == 52 then
            if not R[9] then
                pc = 146
            else
                pc = 53
            end
        elseif pc == 53 then
            R[10] = "Feeding egg "
            R[12] = R[8]
            R[11] = R[12].slot
            R[9] = R[10] .. R[11]
            R[10] = up[6].v
            R[10].status = R[9]
            R[9] = up[7].v
            R[12] = R[8]
            R[11] = R[12].prompt
            R[10] = R[11].Parent
            R[9] = R[9](R[10])
            R[11] = up[8].v
            R[12] = R[0]
            R[13] = up[9].v
            R[14] = R[9]
            R[15] = 4
            R[13] = R[13](R[14], R[15])
            R[14] = 2.5
            R[11] = R[11](R[12], R[13], R[14])
            R[10] = R[11]
            if not R[10] then
                pc = 78
            else
                pc = 74
            end
        elseif pc == 74 then
            R[11] = up[10].v
            R[12] = R[7]
            R[11] = R[11](R[12])
            R[10] = R[11]
            pc = 78
        elseif pc == 78 then
            if not R[10] then
                pc = 139
            else
                pc = 80
            end
        elseif pc == 80 then
            R[11] = task
            R[10] = R[11].wait
            R[11] = 0.2
            R[10](R[11])
            R[10] = up[11].v
            R[12] = R[8]
            R[11] = R[12].prompt
            R[10](R[11])
            R[11] = os
            R[10] = R[11].clock
            R[10] = R[10]()
            pc = 93
        elseif pc == 93 then
            R[12] = R[7]
            R[11] = R[12].Parent
            if not R[11] then
                pc = 107
            else
                pc = 97
            end
        elseif pc == 97 then
            R[14] = os
            R[13] = R[14].clock
            R[13] = R[13]()
            R[14] = R[10]
            R[12] = R[13] - R[14]
            R[13] = 3
            R[11] = R[12] < R[13]
            pc = 107
        elseif pc == 107 then
            if not R[11] then
                pc = 115
            else
                pc = 108
            end
        elseif pc == 108 then
            R[12] = task
            R[11] = R[12].wait
            R[12] = 0.1
            R[11](R[12])
            pc = 93
        elseif pc == 115 then
            R[12] = R[7]
            R[11] = R[12].Parent
            if not R[11] then
                pc = 124
            else
                pc = 118
            end
        elseif pc == 118 then
            R[11] = up[12].v
            R[12] = "feed"
            R[13] = 20
            R[11](R[12], R[13])
            pc = 148
        elseif pc == 124 then
            R[11] = up[6].v
            R[12] = R[11].fed
            R[13] = 1
            R[12] = R[12] + R[13]
            R[11].fed = R[12]
            R[11] = true
            R[2] = R[11]
            R[12] = task
            R[11] = R[12].wait
            R[12] = 0.6
            R[11](R[12])
            pc = 146
        elseif pc == 139 then
            R[10] = up[12].v
            R[11] = "feed"
            R[12] = 10
            R[10](R[11], R[12])
            pc = 148
        elseif pc == 146 then
            R[6], R[7] = R[3](R[4], R[5])
            if R[6] ~= nil then
                R[5] = R[6];
                pc = 37
            else
                pc = 148
            end
        elseif pc == 148 then
            R[3] = R[2]
            return R[3]
        elseif pc == 150 then
            return
        else
            break
        end
    end
end
P[68] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[4] = up[0].v
            R[5] = R[0]
            R[6] = R[5];
            R[5] = R[5].GetAttribute
            R[7] = "Mutation"
            _res = table.pack(R[5](R[6], R[7]))
            top = 5 + _res.n - 1
            for _i = 1, _res.n do
                setReg(5 + _i - 1, _res[_i])
            end
            _n = top - 5 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(5 + _i - 1)
            end
            R[4] = R[4](table.unpack(_args, 1, _n))
            R[3] = #R[4]
            R[5] = up[0].v
            R[6] = R[1]
            R[7] = R[6];
            R[6] = R[6].GetAttribute
            R[8] = "Mutation"
            _res = table.pack(R[6](R[7], R[8]))
            top = 6 + _res.n - 1
            for _i = 1, _res.n do
                setReg(6 + _i - 1, _res[_i])
            end
            _n = top - 6 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(6 + _i - 1)
            end
            R[5] = R[5](table.unpack(_args, 1, _n))
            R[4] = #R[5]
            R[2] = R[4] < R[3]
            return R[2]
        elseif pc == 21 then
            return
        else
            break
        end
    end
end
P[69] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c1, c2
    c1 = {v = nil}
    c2 = {v = nil}
    R[0] = a0
    local function getReg(i)
        if i == 1 then
            return c1.v
        elseif i == 2 then
            return c2.v
        else
            return R[i]
        end
    end
    local function setReg(i, v)
        if i == 1 then
            c1.v = v
        elseif i == 2 then
            c2.v = v
        else
            R[i] = v
        end
    end
    local pc = 0
    while true do
        if pc == 0 then
            c2.v = up[0].v
            R[3] = "upgradePen"
            c2.v = c2.v(R[3])
            c1.v = not c2.v
            if not c1.v then
                pc = 8
            else
                pc = 6
            end
        elseif pc == 6 then
            c1.v = false
            return c1.v
        elseif pc == 8 then
            c1.v = nil
            c2.v = ipairs
            R[3] = up[1].v
            _res = table.pack(R[3]())
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            c2.v, R[3], R[4] = c2.v(table.unpack(_args, 1, _n))
            pc = 57
        elseif pc == 15 then
            R[7] = R[6]
            R[8] = R[7];
            R[7] = R[7].GetAttribute
            R[9] = "Price"
            R[7] = R[7](R[8], R[9])
            R[9] = R[6]
            R[10] = R[9];
            R[9] = R[9].GetAttribute
            R[11] = "Kind"
            R[9] = R[9](R[10], R[11])
            R[10] = "Pen"
            R[8] = R[9] == R[10]
            if not R[8] then
                pc = 35
            else
                pc = 30
            end
        elseif pc == 30 then
            R[9] = type
            R[10] = R[7]
            R[9] = R[9](R[10])
            R[10] = "number"
            R[8] = R[9] == R[10]
            pc = 35
        elseif pc == 35 then
            if not R[8] then
                pc = 39
            else
                pc = 36
            end
        elseif pc == 36 then
            R[9] = R[7]
            R[10] = 0
            R[8] = R[10] <= R[9]
            pc = 39
        elseif pc == 39 then
            if not R[8] then
                pc = 44
            else
                pc = 40
            end
        elseif pc == 40 then
            R[9] = R[7]
            R[10] = up[2].v
            R[10] = R[10]()
            R[8] = R[9] <= R[10]
            pc = 44
        elseif pc == 44 then
            if not R[8] then
                pc = 54
            else
                pc = 45
            end
        elseif pc == 45 then
            R[9] = up[0].v
            R[11] = "sign"
            R[12] = R[6]
            R[13] = R[12];
            R[12] = R[12].GetFullName
            R[12] = R[12](R[13])
            R[10] = R[11] .. R[12]
            R[9] = R[9](R[10])
            R[8] = R[9]
            pc = 54
        elseif pc == 54 then
            if not R[8] then
                pc = 57
            else
                pc = 55
            end
        elseif pc == 55 then
            R[8] = R[6]
            c1.v = R[8]
            pc = 57
        elseif pc == 57 then
            R[5], R[6] = c2.v(R[3], R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 15
            else
                pc = 59
            end
        elseif pc == 59 then
            R[3] = c1.v
            c2.v = not R[3]
            if not c2.v then
                pc = 64
            else
                pc = 62
            end
        elseif pc == 62 then
            c2.v = false
            return c2.v
        elseif pc == 64 then
            c2.v = c1.v
            R[3] = c2.v;
            c2.v = c2.v.GetAttribute
            R[4] = "Price"
            c2.v = c2.v(R[3], R[4])
            R[3] = "Upgrading the pen"
            R[4] = up[3].v
            R[4].status = R[3]
            R[3] = function (...)
                return P[70]({[0] = c1, [1] = c2}, ...)
            end
            R[5] = up[4].v
            R[6] = R[0]
            R[7] = "upgradePen"
            R[8] = function (...)
                return P[71]({[0] = up[5]}, ...)
            end
            R[9] = R[3]
            R[10] = up[6].v
            R[12] = c1.v
            R[13] = R[12];
            R[12] = R[12].GetPivot
            R[12] = R[12](R[13])
            R[11] = R[12].Position
            R[12] = 4
            R[10] = R[10](R[11], R[12])
            R[11] = 3
            R[5] = R[5](R[6], R[7], R[8], R[9], R[10], R[11])
            R[4] = not R[5]
            if not R[4] then
                pc = 105
            else
                pc = 94
            end
        elseif pc == 94 then
            R[4] = up[7].v
            R[6] = "sign"
            R[7] = c1.v
            R[8] = R[7];
            R[7] = R[7].GetFullName
            R[7] = R[7](R[8])
            R[5] = R[6] .. R[7]
            R[8] = up[8].v
            R[7] = R[8].cd
            R[6] = R[7].signFail
            R[4](R[5], R[6])
            pc = 105
        elseif pc == 105 then
            R[4] = up[7].v
            R[5] = "upgradePen"
            R[8] = up[8].v
            R[7] = R[8].cd
            R[6] = R[7].upgrade
            R[4](R[5], R[6])
            R[4] = true
            return R[4]
        elseif pc == 115 then
            return
        else
            break
        end
    end
end
P[70] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[1] = R[2].Parent
            R[0] = not R[1]
            if R[0] then
                pc = 13
            else
                pc = 5
            end
        elseif pc == 5 then
            R[1] = up[0].v
            R[2] = R[1];
            R[1] = R[1].GetAttribute
            R[3] = "Price"
            R[1] = R[1](R[2], R[3])
            R[2] = up[1].v
            R[0] = R[1] ~= R[2]
            pc = 13
        elseif pc == 13 then
            return R[0]
        elseif pc == 14 then
            return
        else
            break
        end
    end
end
P[71] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    R[1] = up[0].v
    R[0] = R[1].UpgradePen
    R[1] = R[0];
    R[0] = R[0].FireServer
    R[0](R[1])
    return
end
P[72] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[1] = R[2].plantMut
            R[2] = up[1].v
            R[4] = R[0]
            R[3] = R[4].Mutation
            R[2] = R[2](R[3])
            R[5] = R[2]
            R[4] = #R[5]
            R[6] = up[0].v
            R[5] = R[6].plantCount
            R[3] = R[5] <= R[4]
            if not R[3] then
                pc = 17
            else
                pc = 15
            end
        elseif pc == 15 then
            R[3] = true
            return R[3]
        elseif pc == 17 then
            R[3] = ipairs
            R[4] = R[2]
            R[3], R[4], R[5] = R[3](R[4])
            pc = 27
        elseif pc == 21 then
            R[9] = R[1]
            R[10] = R[7]
            R[8] = R[9][R[10]]
            if not R[8] then
                pc = 27
            else
                pc = 25
            end
        elseif pc == 25 then
            R[8] = true
            return R[8]
        elseif pc == 27 then
            R[6], R[7] = R[3](R[4], R[5])
            if R[6] ~= nil then
                R[5] = R[6];
                pc = 21
            else
                pc = 29
            end
        elseif pc == 29 then
            R[5] = R[1]
            R[4] = R[5].Giant
            R[5] = true
            R[3] = R[4] == R[5]
            if not R[3] then
                pc = 44
            else
                pc = 36
            end
        elseif pc == 36 then
            R[5] = R[0]
            R[4] = R[5].Giant
            if R[4] then
                pc = 40
            else
                pc = 39
            end
        elseif pc == 39 then
            R[4] = 0
            pc = 40
        elseif pc == 40 then
            R[6] = up[0].v
            R[5] = R[6].giantPct
            R[3] = R[5] <= R[4]
            pc = 44
        elseif pc == 44 then
            return R[3]
        elseif pc == 45 then
            return
        else
            break
        end
    end
end
P[73] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[3] = "plant"
            R[2] = R[2](R[3])
            R[1] = not R[2]
            if R[1] then
                pc = 14
            else
                pc = 6
            end
        elseif pc == 6 then
            R[2] = up[1].v
            R[3] = R[2];
            R[2] = R[2].GetAttribute
            R[4] = "GardenOn"
            R[2] = R[2](R[3], R[4])
            R[3] = true
            R[1] = R[2] ~= R[3]
            pc = 14
        elseif pc == 14 then
            if R[1] then
                pc = 19
            else
                pc = 15
            end
        elseif pc == 15 then
            R[2] = up[2].v
            R[3] = "GardenUnlocked"
            R[2] = R[2](R[3])
            R[1] = not R[2]
            pc = 19
        elseif pc == 19 then
            if not R[1] then
                pc = 22
            else
                pc = 20
            end
        elseif pc == 20 then
            R[1] = false
            return R[1]
        elseif pc == 22 then
            R[1] = up[3].v
            R[1] = R[1]()
            R[2] = R[1]
            if not R[2] then
                pc = 32
            else
                pc = 26
            end
        elseif pc == 26 then
            R[3] = R[1]
            R[4] = R[3];
            R[3] = R[3].FindFirstChild
            R[5] = "Base"
            R[3] = R[3](R[4], R[5])
            R[2] = R[3]
            pc = 32
        elseif pc == 32 then
            if not R[2] then
                pc = 41
            else
                pc = 33
            end
        elseif pc == 33 then
            R[4] = R[1]
            R[3] = R[4].Base
            R[4] = R[3];
            R[3] = R[3].FindFirstChild
            R[5] = "Garden"
            R[3] = R[3](R[4], R[5])
            R[2] = R[3]
            pc = 41
        elseif pc == 41 then
            R[3] = R[2]
            if not R[3] then
                pc = 50
            else
                pc = 43
            end
        elseif pc == 43 then
            R[4] = R[2]
            R[5] = R[4];
            R[4] = R[4].FindFirstChild
            R[6] = "GardenPrompt"
            R[7] = true
            R[4] = R[4](R[5], R[6], R[7])
            R[3] = R[4]
            pc = 50
        elseif pc == 50 then
            R[5] = R[3]
            R[4] = not R[5]
            if R[4] then
                pc = 59
            else
                pc = 54
            end
        elseif pc == 54 then
            R[6] = R[3]
            R[5] = R[6].Enabled
            R[4] = not R[5]
            pc = 59
        elseif pc == 59 then
            if not R[4] then
                pc = 62
            else
                pc = 60
            end
        elseif pc == 60 then
            R[4] = false
            return R[4]
        elseif pc == 62 then
            R[4] = nil
            R[6] = string
            R[5] = R[6].find
            R[7] = string
            R[6] = R[7].lower
            R[8] = R[3]
            R[7] = R[8].ActionText
            R[6] = R[6](R[7])
            R[7] = "plant"
            R[8] = 1
            R[9] = true
            R[5] = R[5](R[6], R[7], R[8], R[9])
            if not R[5] then
                pc = 130
            else
                pc = 79
            end
        elseif pc == 79 then
            R[5] = ipairs
            R[6] = up[4].v
            R[7] = "Fruit"
            _res = table.pack(R[6](R[7]))
            top = 6 + _res.n - 1
            for _i = 1, _res.n do
                setReg(6 + _i - 1, _res[_i])
            end
            _n = top - 6 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(6 + _i - 1)
            end
            R[5], R[6], R[7] = R[5](table.unpack(_args, 1, _n))
            pc = 122
        elseif pc == 85 then
            R[11] = up[5].v
            R[12] = R[9]
            R[13] = R[12];
            R[12] = R[12].GetAttribute
            R[14] = "Mutation"
            R[12] = R[12](R[13], R[14])
            R[13] = R[9]
            R[14] = R[13];
            R[13] = R[13].GetAttribute
            R[15] = "Giant"
            _res = table.pack(R[13](R[14], R[15]))
            top = 13 + _res.n - 1
            for _i = 1, _res.n do
                setReg(13 + _i - 1, _res[_i])
            end
            _n = top - 12 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(12 + _i - 1)
            end
            R[11] = R[11](table.unpack(_args, 1, _n))
            R[10] = not R[11]
            if not R[10] then
                pc = 119
            else
                pc = 98
            end
        elseif pc == 98 then
            R[11] = R[4]
            R[10] = not R[11]
            if R[10] then
                pc = 119
            else
                pc = 101
            end
        elseif pc == 101 then
            R[12] = R[9]
            R[13] = R[12];
            R[12] = R[12].GetAttribute
            R[14] = "XP"
            R[12] = R[12](R[13], R[14])
            R[11] = R[12]
            if R[11] then
                pc = 109
            else
                pc = 108
            end
        elseif pc == 108 then
            R[11] = 0
            pc = 109
        elseif pc == 109 then
            R[13] = R[4]
            R[14] = R[13];
            R[13] = R[13].GetAttribute
            R[15] = "XP"
            R[13] = R[13](R[14], R[15])
            R[12] = R[13]
            if R[12] then
                pc = 118
            else
                pc = 117
            end
        elseif pc == 117 then
            R[12] = 0
            pc = 118
        elseif pc == 118 then
            R[10] = R[12] < R[11]
            pc = 119
        elseif pc == 119 then
            if not R[10] then
                pc = 122
            else
                pc = 120
            end
        elseif pc == 120 then
            R[10] = R[9]
            R[4] = R[10]
            pc = 122
        elseif pc == 122 then
            R[8], R[9] = R[5](R[6], R[7])
            if R[8] ~= nil then
                R[7] = R[8];
                pc = 85
            else
                pc = 124
            end
        elseif pc == 124 then
            R[6] = R[4]
            R[5] = not R[6]
            if not R[5] then
                pc = 129
            else
                pc = 127
            end
        elseif pc == 127 then
            R[5] = false
            return R[5]
        elseif pc == 129 then
            pc = 160
        elseif pc == 130 then
            R[5] = pcall
            R[7] = up[6].v
            R[6] = R[7].JSONDecode
            R[7] = up[6].v
            R[9] = up[2].v
            R[10] = "GardenFruit"
            R[9] = R[9](R[10])
            R[8] = R[9]
            if R[8] then
                pc = 141
            else
                pc = 140
            end
        elseif pc == 140 then
            R[8] = ""
            pc = 141
        elseif pc == 141 then
            R[5], R[6] = R[5](R[6], R[7], R[8])
            R[8] = R[5]
            if not R[8] then
                pc = 151
            else
                pc = 145
            end
        elseif pc == 145 then
            R[9] = type
            R[10] = R[6]
            R[9] = R[9](R[10])
            R[10] = "table"
            R[8] = R[9] == R[10]
            pc = 151
        elseif pc == 151 then
            if not R[8] then
                pc = 156
            else
                pc = 152
            end
        elseif pc == 152 then
            R[9] = up[7].v
            R[10] = R[6]
            R[9] = R[9](R[10])
            R[8] = R[9]
            pc = 156
        elseif pc == 156 then
            R[7] = not R[8]
            if not R[7] then
                pc = 160
            else
                pc = 158
            end
        elseif pc == 158 then
            R[7] = false
            return R[7]
        elseif pc == 160 then
            R[5] = up[8].v
            R[6] = "plant"
            R[7] = 60
            R[5](R[6], R[7])
            R[5] = "Garden pot"
            R[6] = up[9].v
            R[6].status = R[5]
            R[5] = up[10].v
            R[6] = R[0]
            R[7] = up[11].v
            R[8] = up[12].v
            R[10] = R[3]
            R[9] = R[10].Parent
            R[8] = R[8](R[9])
            R[9] = 4
            R[7] = R[7](R[8], R[9])
            R[8] = 3
            R[5] = R[5](R[6], R[7], R[8])
            if not R[5] then
                pc = 199
            else
                pc = 184
            end
        elseif pc == 184 then
            R[5] = R[4]
            if not R[5] then
                pc = 190
            else
                pc = 186
            end
        elseif pc == 186 then
            R[5] = up[13].v
            R[6] = R[4]
            R[5](R[6])
            pc = 192
        elseif pc == 190 then
            R[5] = up[14].v
            R[5]()
            pc = 192
        elseif pc == 192 then
            R[5] = up[15].v
            R[6] = R[3]
            R[5](R[6])
            R[6] = task
            R[5] = R[6].wait
            R[6] = 1
            R[5](R[6])
            pc = 199
        elseif pc == 199 then
            R[5] = true
            return R[5]
        elseif pc == 201 then
            return
        else
            break
        end
    end
end
P[74] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[3] = R[0]
            R[2] = R[3].need
            R[1] = not R[2]
            if not R[1] then
                pc = 6
            else
                pc = 4
            end
        elseif pc == 4 then
            R[1] = true
            return R[1]
        elseif pc == 6 then
            R[3] = up[0].v
            R[2] = R[3].takeMut
            R[3] = 0
            R[1] = R[3] < R[2]
            if not R[1] then
                pc = 23
            else
                pc = 13
            end
        elseif pc == 13 then
            R[3] = up[1].v
            R[5] = R[0]
            R[4] = R[5].mutation
            R[3] = R[3](R[4])
            R[2] = #R[3]
            R[4] = up[0].v
            R[3] = R[4].takeMut
            R[1] = R[3] <= R[2]
            pc = 23
        elseif pc == 23 then
            if not R[1] then
                pc = 26
            else
                pc = 24
            end
        elseif pc == 24 then
            R[1] = true
            return R[1]
        elseif pc == 26 then
            R[3] = up[0].v
            R[2] = R[3].takeLevel
            R[3] = 0
            R[1] = R[3] < R[2]
            if not R[1] then
                pc = 36
            else
                pc = 31
            end
        elseif pc == 31 then
            R[3] = R[0]
            R[2] = R[3].index
            R[4] = up[0].v
            R[3] = R[4].takeLevel
            R[1] = R[3] <= R[2]
            pc = 36
        elseif pc == 36 then
            if not R[1] then
                pc = 39
            else
                pc = 37
            end
        elseif pc == 37 then
            R[1] = true
            return R[1]
        elseif pc == 39 then
            R[1] = false
            return R[1]
        elseif pc == 41 then
            return
        else
            break
        end
    end
end
P[75] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[3] = "take"
            R[2] = R[2](R[3])
            R[1] = not R[2]
            if R[1] then
                pc = 15
            else
                pc = 6
            end
        elseif pc == 6 then
            R[3] = up[1].v
            R[4] = "EggTier"
            R[3] = R[3](R[4])
            R[2] = #R[3]
            R[3] = 0
            R[1] = R[3] < R[2]
            pc = 15
        elseif pc == 15 then
            if R[1] then
                pc = 24
            else
                pc = 16
            end
        elseif pc == 16 then
            R[3] = up[2].v
            R[4] = "PenEggs"
            R[3] = R[3](R[4])
            R[2] = #R[3]
            R[4] = up[3].v
            R[3] = R[4].PenEggsMax
            R[1] = R[3] <= R[2]
            pc = 24
        elseif pc == 24 then
            if not R[1] then
                pc = 27
            else
                pc = 25
            end
        elseif pc == 25 then
            R[1] = false
            return R[1]
        elseif pc == 27 then
            R[1] = up[4].v
            R[1] = R[1]()
            R[3] = table
            R[2] = R[3].sort
            R[3] = R[1]
            R[4] = function (...)
                return P[76](nil, ...)
            end
            R[2](R[3], R[4])
            R[2] = ipairs
            R[3] = R[1]
            R[2], R[3], R[4] = R[2](R[3])
            pc = 120
        elseif pc == 40 then
            R[8] = R[6]
            R[7] = R[8].prompt
            if not R[7] then
                pc = 48
            else
                pc = 44
            end
        elseif pc == 44 then
            R[8] = up[5].v
            R[9] = R[6]
            R[8] = R[8](R[9])
            R[7] = R[8]
            pc = 48
        elseif pc == 48 then
            if not R[7] then
                pc = 120
            else
                pc = 49
            end
        elseif pc == 49 then
            R[8] = "Taking egg "
            R[10] = R[6]
            R[9] = R[10].slot
            R[7] = R[8] .. R[9]
            R[8] = up[6].v
            R[8].status = R[7]
            R[7] = up[7].v
            R[8] = R[0]
            R[9] = up[8].v
            R[10] = up[9].v
            R[13] = R[6]
            R[12] = R[13].prompt
            R[11] = R[12].Parent
            R[10] = R[10](R[11])
            R[11] = 4
            R[9] = R[9](R[10], R[11])
            R[10] = 2.5
            R[7] = R[7](R[8], R[9], R[10])
            if not R[7] then
                pc = 85
            else
                pc = 73
            end
        elseif pc == 73 then
            R[7] = up[10].v
            R[7]()
            R[7] = up[11].v
            R[9] = R[6]
            R[8] = R[9].prompt
            R[7](R[8])
            R[8] = task
            R[7] = R[8].wait
            R[8] = 1.5
            R[7](R[8])
            pc = 85
        elseif pc == 85 then
            R[7] = up[1].v
            R[8] = "EggTier"
            R[7] = R[7](R[8])
            R[9] = R[7]
            R[10] = 1
            R[8] = R[9][R[10]]
            if not R[8] then
                pc = 106
            else
                pc = 93
            end
        elseif pc == 93 then
            R[8] = up[6].v
            R[9] = R[8].taken
            R[10] = 1
            R[9] = R[9] + R[10]
            R[8].taken = R[9]
            R[8] = up[12].v
            R[9] = R[0]
            R[11] = R[7]
            R[12] = 1
            R[10] = R[11][R[12]]
            R[8](R[9], R[10])
            pc = 106
        elseif pc == 106 then
            R[8] = up[13].v
            R[9] = "take"
            R[11] = R[7]
            R[12] = 1
            R[10] = R[11][R[12]]
            if not R[10] then
                pc = 114
            else
                pc = 113
            end
        elseif pc == 113 then
            R[10] = 5
            pc = 114
        elseif pc == 114 then
            if R[10] then
                pc = 117
            else
                pc = 116
            end
        elseif pc == 116 then
            R[10] = 30
            pc = 117
        elseif pc == 117 then
            R[8](R[9], R[10])
            R[8] = true
            return R[8]
        elseif pc == 120 then
            R[5], R[6] = R[2](R[3], R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 40
            else
                pc = 122
            end
        elseif pc == 122 then
            R[2] = false
            return R[2]
        elseif pc == 124 then
            return
        else
            break
        end
    end
end
P[76] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local pc = 0
    while true do
        if pc == 0 then
            R[4] = R[0]
            R[3] = R[4].index
            R[5] = R[1]
            R[4] = R[5].index
            R[2] = R[4] < R[3]
            return R[2]
        elseif pc == 9 then
            return
        else
            break
        end
    end
end
P[77] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[2] = "EggTier"
            R[1] = R[1](R[2])
            R[4] = R[1]
            R[3] = #R[4]
            R[4] = 0
            R[2] = R[3] == R[4]
            if R[2] then
                pc = 20
            else
                pc = 10
            end
        elseif pc == 10 then
            R[4] = up[1].v
            R[5] = "PenEggs"
            R[4] = R[4](R[5])
            R[3] = #R[4]
            R[5] = up[2].v
            R[4] = R[5].PenEggsMax
            R[2] = R[4] <= R[3]
            pc = 20
        elseif pc == 20 then
            if R[2] then
                pc = 27
            else
                pc = 21
            end
        elseif pc == 21 then
            R[3] = up[3].v
            R[4] = "placeEgg"
            R[3] = R[3](R[4])
            R[2] = not R[3]
            pc = 27
        elseif pc == 27 then
            if not R[2] then
                pc = 30
            else
                pc = 28
            end
        elseif pc == 28 then
            R[2] = false
            return R[2]
        elseif pc == 30 then
            R[2] = "Placing egg"
            R[3] = up[4].v
            R[3].status = R[2]
            R[3] = up[5].v
            R[4] = R[0]
            R[6] = R[1]
            R[7] = 1
            R[5] = R[6][R[7]]
            R[3] = R[3](R[4], R[5])
            R[2] = not R[3]
            if not R[2] then
                pc = 48
            else
                pc = 43
            end
        elseif pc == 43 then
            R[2] = up[6].v
            R[3] = "placeEgg"
            R[4] = 20
            R[2](R[3], R[4])
            pc = 48
        elseif pc == 48 then
            R[2] = true
            return R[2]
        elseif pc == 50 then
            return
        else
            break
        end
    end
end
P[78] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c6, c7
    c6 = {v = nil}
    c7 = {v = nil}
    R[0] = a0
    local function getReg(i)
        if i == 6 then
            return c6.v
        elseif i == 7 then
            return c7.v
        else
            return R[i]
        end
    end
    local function setReg(i, v)
        if i == 6 then
            c6.v = v
        elseif i == 7 then
            c7.v = v
        else
            R[i] = v
        end
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[3] = "Pets"
            R[2] = R[2](R[3])
            R[3] = 1
            R[1] = R[2] < R[3]
            if not R[1] then
                pc = 9
            else
                pc = 7
            end
        elseif pc == 7 then
            R[1] = false
            return R[1]
        elseif pc == 9 then
            R[1] = up[1].v
            R[1] = R[1]()
            R[2] = ipairs
            R[3] = up[2].v
            R[4] = "PenEggs"
            _res = table.pack(R[3](R[4]))
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2], R[3], R[4] = R[2](table.unpack(_args, 1, _n))
            pc = 140
        elseif pc == 18 then
            R[9] = c6.v
            R[8] = R[9].ReadyAt
            if R[8] then
                pc = 24
            else
                pc = 22
            end
        elseif pc == 22 then
            R[9] = math
            R[8] = R[9].huge
            pc = 24
        elseif pc == 24 then
            R[9] = R[1]
            c7.v = R[8] <= R[9]
            if not c7.v then
                pc = 36
            else
                pc = 28
            end
        elseif pc == 28 then
            R[8] = up[3].v
            R[10] = "hatch"
            R[12] = c6.v
            R[11] = R[12].Id
            R[9] = R[10] .. R[11]
            R[8] = R[8](R[9])
            c7.v = R[8]
            pc = 36
        elseif pc == 36 then
            if not c7.v then
                pc = 139
            else
                pc = 37
            end
        elseif pc == 37 then
            c7.v = up[4].v
            R[9] = "hatch"
            R[11] = c6.v
            R[10] = R[11].Id
            R[8] = R[9] .. R[10]
            R[11] = up[5].v
            R[10] = R[11].cd
            R[9] = R[10].hatch
            c7.v(R[8], R[9])
            c7.v = "Hatching"
            R[8] = up[6].v
            R[8].status = c7.v
            c7.v = nil
            R[8] = up[7].v
            R[8] = R[8]()
            R[9] = ipairs
            R[10] = R[8]
            if not R[10] then
                pc = 67
            else
                pc = 60
            end
        elseif pc == 60 then
            R[11] = R[8]
            R[12] = R[11];
            R[11] = R[11].FindFirstChild
            R[13] = "Eggs"
            R[11] = R[11](R[12], R[13])
            R[10] = R[11]
            pc = 67
        elseif pc == 67 then
            if not R[10] then
                pc = 73
            else
                pc = 68
            end
        elseif pc == 68 then
            R[12] = R[8]
            R[11] = R[12].Eggs
            R[12] = R[11];
            R[11] = R[11].GetChildren
            R[11] = R[11](R[12])
            R[10] = R[11]
            pc = 73
        elseif pc == 73 then
            if R[10] then
                pc = 75
            else
                pc = 74
            end
        elseif pc == 74 then
            R[10] = {}
            pc = 75
        elseif pc == 75 then
            R[9], R[10], R[11] = R[9](R[10])
            pc = 89
        elseif pc == 77 then
            R[15] = R[13]
            R[16] = R[15];
            R[15] = R[15].GetAttribute
            R[17] = "EggId"
            R[15] = R[15](R[16], R[17])
            R[17] = c6.v
            R[16] = R[17].Id
            R[14] = R[15] == R[16]
            if not R[14] then
                pc = 89
            else
                pc = 87
            end
        elseif pc == 87 then
            R[14] = R[13]
            c7.v = R[14]
            pc = 89
        elseif pc == 89 then
            R[12], R[13] = R[9](R[10], R[11])
            if R[12] ~= nil then
                R[11] = R[12];
                pc = 77
            else
                pc = 91
            end
        elseif pc == 91 then
            R[10] = c7.v
            R[9] = not R[10]
            if not R[9] then
                pc = 96
            else
                pc = 94
            end
        elseif pc == 94 then
            R[9] = true
            return R[9]
        elseif pc == 96 then
            R[10] = c7.v
            R[11] = R[10];
            R[10] = R[10].GetPivot
            R[10] = R[10](R[11])
            R[9] = R[10].Position
            R[10] = up[8].v
            R[11] = up[9].v
            _res = table.pack(R[11]())
            top = 11 + _res.n - 1
            for _i = 1, _res.n do
                setReg(11 + _i - 1, _res[_i])
            end
            _n = top - 11 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(11 + _i - 1)
            end
            R[10] = R[10](table.unpack(_args, 1, _n))
            if not R[10] then
                pc = 136
            else
                pc = 105
            end
        elseif pc == 105 then
            R[10] = up[10].v
            R[11] = R[0]
            R[12] = "hatch"
            R[13] = function (...)
                return P[79]({[0] = up[11], [1] = c6}, ...)
            end
            R[14] = function (...)
                return P[80]({[0] = c7}, ...)
            end
            R[16] = Vector3
            R[15] = R[16].new
            R[17] = R[9]
            R[16] = R[17].X
            R[17] = 3
            R[20] = R[9]
            R[19] = R[20].Z
            R[20] = 6
            R[18] = R[19] + R[20]
            R[15] = R[15](R[16], R[17], R[18])
            R[16] = 3
            R[17] = 10
            R[10] = R[10](R[11], R[12], R[13], R[14], R[15], R[16], R[17])
            R[11] = R[10]
            if not R[11] then
                pc = 136
            else
                pc = 129
            end
        elseif pc == 129 then
            R[11] = up[6].v
            R[12] = R[11].hatched
            R[13] = 1
            R[12] = R[12] + R[13]
            R[11].hatched = R[12]
            pc = 136
        elseif pc == 136 then
            R[10] = true
            return R[10]
        elseif pc == 138 then
            c7 = {v = c7.v}
            pc = 139
        elseif pc == 139 then
            c6 = {v = c6.v}
            c7 = {v = c7.v}
            pc = 140
        elseif pc == 140 then
            R[5], c6.v = R[2](R[3], R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 18
            else
                pc = 142
            end
        elseif pc == 142 then
            R[2] = false
            return R[2]
        elseif pc == 144 then
            return
        else
            break
        end
    end
end
P[79] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    R[1] = up[0].v
    R[0] = R[1].HatchEgg
    R[1] = R[0];
    R[0] = R[0].FireServer
    R[3] = up[1].v
    R[2] = R[3].Id
    R[0](R[1], R[2])
    return
end
P[80] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[1] = R[2].Parent
            R[0] = not R[1]
            return R[0]
        elseif pc == 4 then
            return
        else
            break
        end
    end
end
P[81] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = {}
            R[1] = ipairs
            R[2] = up[0].v
            R[3] = "PetSpecies"
            _res = table.pack(R[2](R[3]))
            top = 2 + _res.n - 1
            for _i = 1, _res.n do
                setReg(2 + _i - 1, _res[_i])
            end
            _n = top - 2 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(2 + _i - 1)
            end
            R[1], R[2], R[3] = R[1](table.unpack(_args, 1, _n))
            pc = 62
        elseif pc == 9 then
            R[6] = {}
            R[7] = R[5]
            R[6].tool = R[7]
            R[7] = R[5]
            R[8] = R[7];
            R[7] = R[7].GetAttribute
            R[9] = "PetId"
            R[7] = R[7](R[8], R[9])
            R[6].id = R[7]
            R[7] = R[5]
            R[8] = R[7];
            R[7] = R[7].GetAttribute
            R[9] = "PetTier"
            R[7] = R[7](R[8], R[9])
            R[6].tier = R[7]
            R[8] = R[5]
            R[9] = R[8];
            R[8] = R[8].GetAttribute
            R[10] = "PetMutation"
            R[8] = R[8](R[9], R[10])
            R[7] = R[8]
            if R[7] then
                pc = 36
            else
                pc = 35
            end
        elseif pc == 35 then
            R[7] = "Normal"
            pc = 36
        elseif pc == 36 then
            R[6].mutation = R[7]
            R[8] = R[5]
            R[9] = R[8];
            R[8] = R[8].GetAttribute
            R[10] = "PetGiant"
            R[8] = R[8](R[9], R[10])
            R[7] = R[8]
            if R[7] then
                pc = 46
            else
                pc = 45
            end
        elseif pc == 45 then
            R[7] = 0
            pc = 46
        elseif pc == 46 then
            R[6].giant = R[7]
            R[8] = R[5]
            R[9] = R[8];
            R[8] = R[8].GetAttribute
            R[10] = "PetIncome"
            R[8] = R[8](R[9], R[10])
            R[7] = R[8]
            if R[7] then
                pc = 55
            else
                pc = 54
            end
        elseif pc == 54 then
            R[7] = 0
            pc = 55
        elseif pc == 55 then
            R[6].income = R[7]
            R[7] = R[0]
            R[10] = R[0]
            R[9] = #R[10]
            R[10] = 1
            R[8] = R[9] + R[10]
            R[7][R[8]] = R[6]
            pc = 62
        elseif pc == 62 then
            R[4], R[5] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 9
            else
                pc = 64
            end
        elseif pc == 64 then
            R[2] = table
            R[1] = R[2].sort
            R[2] = R[0]
            R[3] = function (...)
                return P[82](nil, ...)
            end
            R[1](R[2], R[3])
            R[1] = R[0]
            return R[1]
        elseif pc == 71 then
            return
        else
            break
        end
    end
end
P[82] = function (up, a0, a1)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    local pc = 0
    while true do
        if pc == 0 then
            R[4] = R[0]
            R[3] = R[4].income
            R[5] = R[1]
            R[4] = R[5].income
            R[2] = R[4] < R[3]
            return R[2]
        elseif pc == 9 then
            return
        else
            break
        end
    end
end
P[83] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[3] = "equip"
            R[2] = R[2](R[3])
            R[1] = not R[2]
            if not R[1] then
                pc = 9
            else
                pc = 7
            end
        elseif pc == 7 then
            R[1] = false
            return R[1]
        elseif pc == 9 then
            R[2] = up[1].v
            R[2] = R[2]()
            R[3] = 1
            R[1] = R[2][R[3]]
            R[3] = R[1]
            R[2] = not R[3]
            if not R[2] then
                pc = 18
            else
                pc = 16
            end
        elseif pc == 16 then
            R[2] = false
            return R[2]
        elseif pc == 18 then
            R[2] = up[2].v
            R[3] = "PenPets"
            R[2] = R[2](R[3])
            R[3] = nil
            R[4] = ipairs
            R[5] = R[2]
            R[4], R[5], R[6] = R[4](R[5])
            pc = 40
        elseif pc == 28 then
            R[10] = R[3]
            R[9] = not R[10]
            if R[9] then
                pc = 37
            else
                pc = 31
            end
        elseif pc == 31 then
            R[11] = R[8]
            R[10] = R[11].Income
            R[12] = R[3]
            R[11] = R[12].Income
            R[9] = R[10] < R[11]
            pc = 37
        elseif pc == 37 then
            if not R[9] then
                pc = 40
            else
                pc = 38
            end
        elseif pc == 38 then
            R[9] = R[8]
            R[3] = R[9]
            pc = 40
        elseif pc == 40 then
            R[7], R[8] = R[4](R[5], R[6])
            if R[7] ~= nil then
                R[6] = R[7];
                pc = 28
            else
                pc = 42
            end
        elseif pc == 42 then
            R[6] = R[2]
            R[5] = #R[6]
            R[7] = up[3].v
            R[8] = "PenLimit"
            R[7] = R[7](R[8])
            R[6] = R[7]
            if R[6] then
                pc = 52
            else
                pc = 50
            end
        elseif pc == 50 then
            R[7] = up[4].v
            R[6] = R[7].PenPetLimit
            pc = 52
        elseif pc == 52 then
            R[4] = R[5] < R[6]
            R[6] = R[4]
            R[5] = not R[6]
            if not R[5] then
                pc = 66
            else
                pc = 56
            end
        elseif pc == 56 then
            R[6] = R[3]
            if not R[6] then
                pc = 65
            else
                pc = 58
            end
        elseif pc == 58 then
            R[8] = R[1]
            R[7] = R[8].income
            R[9] = R[3]
            R[8] = R[9].Income
            R[6] = R[8] < R[7]
            pc = 65
        elseif pc == 65 then
            R[5] = not R[6]
            pc = 66
        elseif pc == 66 then
            if not R[5] then
                pc = 69
            else
                pc = 67
            end
        elseif pc == 67 then
            R[5] = false
            return R[5]
        elseif pc == 69 then
            R[6] = up[0].v
            R[7] = "equipRemote"
            R[6] = R[6](R[7])
            R[5] = R[6]
            if not R[5] then
                pc = 81
            else
                pc = 74
            end
        elseif pc == 74 then
            R[6] = up[5].v
            R[7] = R[6];
            R[6] = R[6].FindFirstChild
            R[8] = "EquipBestPets"
            R[6] = R[6](R[7], R[8])
            R[5] = R[6]
            pc = 81
        elseif pc == 81 then
            if not R[5] then
                pc = 154
            else
                pc = 82
            end
        elseif pc == 82 then
            R[5] = up[6].v
            R[6] = "equipRemote"
            R[7] = 600
            R[5](R[6], R[7])
            R[5] = "Equipping best pets"
            R[6] = up[7].v
            R[6].status = R[5]
            R[5] = up[3].v
            R[6] = "PenPets"
            R[5] = R[5](R[6])
            R[7] = up[5].v
            R[6] = R[7].EquipBestPets
            R[7] = R[6];
            R[6] = R[6].FireServer
            R[6](R[7])
            R[7] = os
            R[6] = R[7].clock
            R[6] = R[6]()
            pc = 104
        elseif pc == 104 then
            R[8] = up[3].v
            R[9] = "PenPets"
            R[8] = R[8](R[9])
            R[9] = R[5]
            R[7] = R[8] == R[9]
            if not R[7] then
                pc = 122
            else
                pc = 113
            end
        elseif pc == 113 then
            R[10] = os
            R[9] = R[10].clock
            R[9] = R[9]()
            R[10] = R[6]
            R[8] = R[9] - R[10]
            R[9] = 3
            R[7] = R[8] < R[9]
            pc = 122
        elseif pc == 122 then
            if not R[7] then
                pc = 131
            else
                pc = 124
            end
        elseif pc == 124 then
            R[8] = task
            R[7] = R[8].wait
            R[8] = 0.2
            R[7](R[8])
            pc = 104
        elseif pc == 131 then
            R[8] = up[3].v
            R[9] = "PenPets"
            R[8] = R[8](R[9])
            R[9] = R[5]
            R[7] = R[8] ~= R[9]
            if not R[7] then
                pc = 154
            else
                pc = 137
            end
        elseif pc == 137 then
            R[7] = up[6].v
            R[8] = "equipRemote"
            R[9] = 0
            R[7](R[8], R[9])
            R[7] = up[6].v
            R[8] = "equip"
            R[9] = 3
            R[7](R[8], R[9])
            R[7] = "remote"
            R[8] = up[7].v
            R[8].equipVia = R[7]
            R[7] = true
            return R[7]
        elseif pc == 154 then
            R[5] = R[4]
            if not R[5] then
                pc = 178
            else
                pc = 157
            end
        elseif pc == 157 then
            R[5] = "Placing pet"
            R[6] = up[7].v
            R[6].status = R[5]
            R[5] = "walk"
            R[6] = up[7].v
            R[6].equipVia = R[5]
            R[6] = up[8].v
            R[7] = R[0]
            R[9] = R[1]
            R[8] = R[9].tool
            R[6] = R[6](R[7], R[8])
            R[5] = not R[6]
            if not R[5] then
                pc = 176
            else
                pc = 171
            end
        elseif pc == 171 then
            R[5] = up[6].v
            R[6] = "equip"
            R[7] = 30
            R[5](R[6], R[7])
            pc = 176
        elseif pc == 176 then
            R[5] = true
            return R[5]
        elseif pc == 178 then
            R[5] = up[6].v
            R[6] = "equip"
            R[7] = 60
            R[5](R[6], R[7])
            R[5] = false
            return R[5]
        elseif pc == 184 then
            return
        else
            break
        end
    end
end
P[84] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = {}
            R[1] = ipairs
            R[2] = up[0].v
            _res = table.pack(R[2]())
            top = 2 + _res.n - 1
            for _i = 1, _res.n do
                setReg(2 + _i - 1, _res[_i])
            end
            _n = top - 2 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(2 + _i - 1)
            end
            R[1], R[2], R[3] = R[1](table.unpack(_args, 1, _n))
            pc = 45
        elseif pc == 6 then
            R[8] = up[1].v
            R[7] = R[8].sellTiers
            R[9] = R[5]
            R[8] = R[9].tier
            R[6] = R[7][R[8]]
            if not R[6] then
                pc = 22
            else
                pc = 13
            end
        elseif pc == 13 then
            R[8] = up[2].v
            R[10] = R[5]
            R[9] = R[10].mutation
            R[8] = R[8](R[9])
            R[7] = #R[8]
            R[8] = 0
            R[6] = R[7] == R[8]
            pc = 22
        elseif pc == 22 then
            if not R[6] then
                pc = 29
            else
                pc = 23
            end
        elseif pc == 23 then
            R[8] = R[5]
            R[7] = R[8].giant
            R[8] = 0
            R[6] = R[7] == R[8]
            pc = 29
        elseif pc == 29 then
            if not R[6] then
                pc = 33
            else
                pc = 30
            end
        elseif pc == 30 then
            R[7] = R[5]
            R[6] = R[7].id
            pc = 33
        elseif pc == 33 then
            if not R[6] then
                pc = 45
            else
                pc = 34
            end
        elseif pc == 34 then
            R[7] = R[5]
            R[6] = R[7].id
            R[7] = R[0]
            R[10] = R[0]
            R[9] = #R[10]
            R[10] = 1
            R[8] = R[9] + R[10]
            R[7][R[8]] = R[6]
            pc = 45
        elseif pc == 45 then
            R[4], R[5] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 6
            else
                pc = 47
            end
        elseif pc == 47 then
            R[1] = R[0]
            return R[1]
        elseif pc == 49 then
            return
        else
            break
        end
    end
end
P[85] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[3] = "sell"
            R[2] = R[2](R[3])
            R[1] = not R[2]
            if not R[1] then
                pc = 8
            else
                pc = 6
            end
        elseif pc == 6 then
            R[1] = false
            return R[1]
        elseif pc == 8 then
            R[3] = up[1].v
            R[3] = R[3]()
            R[2] = #R[3]
            R[4] = up[2].v
            R[3] = R[4].sellFrom
            R[1] = R[2] < R[3]
            if not R[1] then
                pc = 20
            else
                pc = 18
            end
        elseif pc == 18 then
            R[1] = false
            return R[1]
        elseif pc == 20 then
            R[1] = "Selling pets"
            R[2] = up[3].v
            R[2].status = R[1]
            R[1] = up[4].v
            R[2] = R[0]
            R[4] = up[2].v
            R[3] = R[4].sellSpot
            R[5] = up[2].v
            R[4] = R[5].sellReach
            R[1] = R[1](R[2], R[3], R[4])
            if not R[1] then
                pc = 87
            else
                pc = 31
            end
        elseif pc == 31 then
            R[1] = up[5].v
            R[1]()
            R[2] = up[6].v
            R[2] = R[2]()
            R[1] = #R[2]
            R[3] = up[7].v
            R[2] = R[3].SellPets
            R[3] = R[2];
            R[2] = R[2].FireServer
            R[4] = up[1].v
            _res = table.pack(R[4]())
            top = 4 + _res.n - 1
            for _i = 1, _res.n do
                setReg(4 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2](table.unpack(_args, 1, _n))
            R[3] = task
            R[2] = R[3].wait
            R[3] = 2
            R[2](R[3])
            R[3] = R[1]
            R[5] = up[6].v
            R[5] = R[5]()
            R[4] = #R[5]
            R[2] = R[3] - R[4]
            R[3] = up[3].v
            R[4] = R[3].sold
            R[6] = math
            R[5] = R[6].max
            R[6] = R[2]
            R[7] = 0
            R[5] = R[5](R[6], R[7])
            R[4] = R[4] + R[5]
            R[3].sold = R[4]
            R[3] = up[8].v
            R[4] = "sell"
            R[6] = R[2]
            R[7] = 0
            R[5] = R[7] < R[6]
            if not R[5] then
                pc = 79
            else
                pc = 75
            end
        elseif pc == 75 then
            R[7] = up[2].v
            R[6] = R[7].cd
            R[5] = R[6].sellOk
            pc = 79
        elseif pc == 79 then
            if R[5] then
                pc = 85
            else
                pc = 80
            end
        elseif pc == 80 then
            R[7] = up[2].v
            R[6] = R[7].cd
            R[5] = R[6].sellFail
            pc = 85
        elseif pc == 85 then
            R[3](R[4], R[5])
            pc = 92
        elseif pc == 87 then
            R[1] = up[8].v
            R[2] = "sell"
            R[3] = 60
            R[1](R[2], R[3])
            pc = 92
        elseif pc == 92 then
            R[1] = true
            return R[1]
        elseif pc == 94 then
            return
        else
            break
        end
    end
end
P[86] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c3
    c3 = {v = nil}
    R[0] = a0
    local function getReg(i)
        if i == 3 then
            return c3.v
        else
            return R[i]
        end
    end
    local function setReg(i, v)
        if i == 3 then
            c3.v = v
        else
            R[i] = v
        end
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            c3.v = "trail"
            R[2] = R[2](c3.v)
            R[1] = not R[2]
            if R[1] then
                pc = 13
            else
                pc = 7
            end
        elseif pc == 7 then
            R[2] = up[1].v
            if not R[2] then
                pc = 12
            else
                pc = 9
            end
        elseif pc == 9 then
            c3.v = up[1].v
            R[2] = c3.v.Trails
            pc = 12
        elseif pc == 12 then
            R[1] = not R[2]
            pc = 13
        elseif pc == 13 then
            if not R[1] then
                pc = 16
            else
                pc = 14
            end
        elseif pc == 14 then
            R[1] = false
            return R[1]
        elseif pc == 16 then
            R[1] = {}
            R[2] = pairs
            c3.v = up[2].v
            R[4] = "Trails"
            _res = table.pack(c3.v(R[4]))
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2], c3.v, R[4] = R[2](table.unpack(_args, 1, _n))
            pc = 38
        elseif pc == 25 then
            R[7] = true
            R[8] = R[1]
            R[10] = type
            R[11] = R[6]
            R[10] = R[10](R[11])
            R[11] = "string"
            R[9] = R[10] == R[11]
            if not R[9] then
                pc = 35
            else
                pc = 34
            end
        elseif pc == 34 then
            R[9] = R[6]
            pc = 35
        elseif pc == 35 then
            if R[9] then
                pc = 37
            else
                pc = 36
            end
        elseif pc == 36 then
            R[9] = R[5]
            pc = 37
        elseif pc == 37 then
            R[8][R[9]] = R[7]
            pc = 38
        elseif pc == 38 then
            R[5], R[6] = R[2](c3.v, R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 25
            else
                pc = 41
            end
        elseif pc == 41 then
            R[2] = 0
            c3.v = ipairs
            R[5] = up[1].v
            R[4] = R[5].Trails
            c3.v, R[4], R[5] = c3.v(R[4])
            pc = 61
        elseif pc == 48 then
            R[9] = R[1]
            R[11] = R[7]
            R[10] = R[11].Key
            R[8] = R[9][R[10]]
            if not R[8] then
                pc = 61
            else
                pc = 54
            end
        elseif pc == 54 then
            R[9] = math
            R[8] = R[9].max
            R[9] = R[2]
            R[11] = R[7]
            R[10] = R[11].Boost
            R[8] = R[8](R[9], R[10])
            R[2] = R[8]
            pc = 61
        elseif pc == 61 then
            R[6], R[7] = c3.v(R[4], R[5])
            if R[6] ~= nil then
                R[5] = R[6];
                pc = 48
            else
                pc = 63
            end
        elseif pc == 63 then
            c3.v = nil
            R[4] = ipairs
            R[6] = up[1].v
            R[5] = R[6].Trails
            R[4], R[5], R[6] = R[4](R[5])
            pc = 99
        elseif pc == 70 then
            R[10] = R[8]
            R[9] = R[10].Price
            if not R[9] then
                pc = 80
            else
                pc = 74
            end
        elseif pc == 74 then
            R[11] = R[8]
            R[10] = R[11].Price
            R[11] = up[3].v
            R[11] = R[11]()
            R[9] = R[10] <= R[11]
            pc = 80
        elseif pc == 80 then
            if not R[9] then
                pc = 85
            else
                pc = 81
            end
        elseif pc == 81 then
            R[11] = R[8]
            R[10] = R[11].Boost
            R[11] = R[2]
            R[9] = R[11] < R[10]
            pc = 85
        elseif pc == 85 then
            if not R[9] then
                pc = 96
            else
                pc = 86
            end
        elseif pc == 86 then
            R[10] = c3.v
            R[9] = not R[10]
            if R[9] then
                pc = 96
            else
                pc = 90
            end
        elseif pc == 90 then
            R[11] = R[8]
            R[10] = R[11].Boost
            R[12] = c3.v
            R[11] = R[12].Boost
            R[9] = R[11] < R[10]
            pc = 96
        elseif pc == 96 then
            if not R[9] then
                pc = 99
            else
                pc = 97
            end
        elseif pc == 97 then
            R[9] = R[8]
            c3.v = R[9]
            pc = 99
        elseif pc == 99 then
            R[7], R[8] = R[4](R[5], R[6])
            if R[7] ~= nil then
                R[6] = R[7];
                pc = 70
            else
                pc = 101
            end
        elseif pc == 101 then
            R[4] = up[4].v
            R[5] = "trail"
            R[8] = up[5].v
            R[7] = R[8].cd
            R[6] = R[7].trail
            R[4](R[5], R[6])
            R[5] = c3.v
            R[4] = not R[5]
            if not R[4] then
                pc = 116
            else
                pc = 114
            end
        elseif pc == 114 then
            R[4] = false
            return R[4]
        elseif pc == 116 then
            R[5] = "Buying trail "
            R[7] = c3.v
            R[6] = R[7].Key
            R[4] = R[5] .. R[6]
            R[5] = up[6].v
            R[5].status = R[4]
            R[4] = function (...)
                return P[87]({[0] = up[7], [1] = c3}, ...)
            end
            R[5] = up[8].v
            R[6] = R[0]
            R[7] = "trail"
            R[8] = function (...)
                return P[88]({[0] = up[9], [1] = c3}, ...)
            end
            R[9] = R[4]
            R[11] = up[5].v
            R[10] = R[11].trailSpot
            R[11] = 5
            R[5] = R[5](R[6], R[7], R[8], R[9], R[10], R[11])
            if not R[5] then
                pc = 145
            else
                pc = 135
            end
        elseif pc == 135 then
            R[6] = up[9].v
            R[5] = R[6].Trail
            R[6] = R[5];
            R[5] = R[5].FireServer
            R[7] = "wear"
            R[9] = c3.v
            R[8] = R[9].Key
            R[5](R[6], R[7], R[8])
            pc = 145
        elseif pc == 145 then
            R[5] = true
            return R[5]
        elseif pc == 147 then
            return
        else
            break
        end
    end
end
P[87] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 1
    while true do
        if pc == 1 then
            R[2] = string
            R[1] = R[2].find
            R[3] = up[0].v
            R[4] = "Trails"
            R[3] = R[3](R[4])
            R[2] = R[3]
            if R[2] then
                pc = 10
            else
                pc = 9
            end
        elseif pc == 9 then
            R[2] = ""
            pc = 10
        elseif pc == 10 then
            R[4] = up[1].v
            R[3] = R[4].Key
            R[4] = 1
            R[5] = true
            R[1] = R[1](R[2], R[3], R[4], R[5])
            R[2] = nil
            R[0] = R[1] ~= R[2]
            return R[0]
        elseif pc == 19 then
            return
        else
            break
        end
    end
end
P[88] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    R[1] = up[0].v
    R[0] = R[1].Trail
    R[1] = R[0];
    R[0] = R[0].FireServer
    R[2] = "buy"
    R[4] = up[1].v
    R[3] = R[4].Key
    R[0](R[1], R[2], R[3])
    return
end
P[89] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = {}
            R[2] = string
            R[1] = R[2].gmatch
            R[3] = up[0].v
            R[4] = "MountsOwned"
            R[3] = R[3](R[4])
            R[2] = R[3]
            if R[2] then
                pc = 12
            else
                pc = 11
            end
        elseif pc == 11 then
            R[2] = ""
            pc = 12
        elseif pc == 12 then
            R[3] = "[^,]+"
            R[1], R[2], R[3] = R[1](R[2], R[3])
            pc = 19
        elseif pc == 15 then
            R[5] = true
            R[6] = R[0]
            R[7] = R[4]
            R[6][R[7]] = R[5]
            pc = 19
        elseif pc == 19 then
            R[4] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 15
            else
                pc = 21
            end
        elseif pc == 21 then
            R[1] = R[0]
            return R[1]
        elseif pc == 23 then
            return
        else
            break
        end
    end
end
P[90] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c4
    c4 = {v = nil}
    R[0] = a0
    local function getReg(i)
        if i == 4 then
            return c4.v
        else
            return R[i]
        end
    end
    local function setReg(i, v)
        if i == 4 then
            c4.v = v
        else
            R[i] = v
        end
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[3] = "mountBuy"
            R[2] = R[2](R[3])
            R[1] = not R[2]
            if not R[1] then
                pc = 7
            else
                pc = 5
            end
        elseif pc == 5 then
            R[1] = false
            return R[1]
        elseif pc == 7 then
            R[1] = up[1].v
            R[2] = "mountBuy"
            R[5] = up[2].v
            c4.v = R[5].cd
            R[3] = c4.v.mount
            R[1](R[2], R[3])
            R[1] = up[3].v
            R[1] = R[1]()
            R[3] = up[4].v
            c4.v = "MountBonus"
            R[3] = R[3](c4.v)
            R[2] = R[3]
            if R[2] then
                pc = 23
            else
                pc = 22
            end
        elseif pc == 22 then
            R[2] = 1
            pc = 23
        elseif pc == 23 then
            c4.v = next
            R[6] = up[5].v
            R[5] = R[6].mountPick
            c4.v = c4.v(R[5])
            R[5] = nil
            R[3] = c4.v == R[5]
            if not R[3] then
                pc = 40
            else
                pc = 32
            end
        elseif pc == 32 then
            c4.v = next
            R[6] = up[5].v
            R[5] = R[6].mountRarity
            c4.v = c4.v(R[5])
            R[5] = nil
            R[3] = c4.v == R[5]
            pc = 40
        elseif pc == 40 then
            c4.v = nil
            R[5] = ipairs
            R[7] = up[6].v
            R[6] = R[7].currentShopSet
            R[7] = up[7].v
            _res = table.pack(R[7]())
            top = 7 + _res.n - 1
            for _i = 1, _res.n do
                setReg(7 + _i - 1, _res[_i])
            end
            _n = top - 7 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(7 + _i - 1)
            end
            _res = table.pack(R[6](table.unpack(_args, 1, _n)))
            top = 6 + _res.n - 1
            for _i = 1, _res.n do
                setReg(6 + _i - 1, _res[_i])
            end
            _n = top - 6 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(6 + _i - 1)
            end
            R[5], R[6], R[7] = R[5](table.unpack(_args, 1, _n))
            pc = 111
        elseif pc == 51 then
            R[12] = up[6].v
            R[11] = R[12].byKey
            R[12] = R[9]
            R[10] = R[11][R[12]]
            R[11] = R[10]
            if not R[11] then
                pc = 60
            else
                pc = 58
            end
        elseif pc == 58 then
            R[12] = R[10]
            R[11] = R[12].Price
            pc = 60
        elseif pc == 60 then
            if not R[11] then
                pc = 68
            else
                pc = 61
            end
        elseif pc == 61 then
            R[13] = R[10]
            R[12] = R[13].Price
            R[13] = up[8].v
            R[13] = R[13]()
            R[11] = R[12] <= R[13]
            pc = 68
        elseif pc == 68 then
            if not R[11] then
                pc = 74
            else
                pc = 69
            end
        elseif pc == 69 then
            R[13] = R[1]
            R[14] = R[9]
            R[12] = R[13][R[14]]
            R[11] = not R[12]
            pc = 74
        elseif pc == 74 then
            if not R[11] then
                pc = 111
            else
                pc = 75
            end
        elseif pc == 75 then
            R[11] = nil
            R[12] = R[3]
            if not R[12] then
                pc = 84
            else
                pc = 78
            end
        elseif pc == 78 then
            R[14] = R[10]
            R[13] = R[14].Bonus
            R[14] = R[2]
            R[12] = R[14] < R[13]
            R[11] = R[12]
            pc = 96
        elseif pc == 84 then
            R[14] = up[5].v
            R[13] = R[14].mountPick
            R[14] = R[9]
            R[12] = R[13][R[14]]
            if R[12] then
                pc = 95
            else
                pc = 89
            end
        elseif pc == 89 then
            R[14] = up[5].v
            R[13] = R[14].mountRarity
            R[15] = R[10]
            R[14] = R[15].Tier
            R[12] = R[13][R[14]]
            pc = 95
        elseif pc == 95 then
            R[11] = R[12]
            pc = 96
        elseif pc == 96 then
            R[12] = R[11]
            if not R[12] then
                pc = 108
            else
                pc = 98
            end
        elseif pc == 98 then
            R[13] = c4.v
            R[12] = not R[13]
            if R[12] then
                pc = 108
            else
                pc = 101
            end
        elseif pc == 101 then
            R[14] = R[10]
            R[13] = R[14].Bonus
            R[15] = c4.v
            R[14] = R[15].Bonus
            R[12] = R[14] < R[13]
            pc = 108
        elseif pc == 108 then
            if not R[12] then
                pc = 111
            else
                pc = 109
            end
        elseif pc == 109 then
            R[12] = R[10]
            c4.v = R[12]
            pc = 111
        elseif pc == 111 then
            R[8], R[9] = R[5](R[6], R[7])
            if R[8] ~= nil then
                R[7] = R[8];
                pc = 51
            else
                pc = 113
            end
        elseif pc == 113 then
            R[6] = c4.v
            R[5] = not R[6]
            if not R[5] then
                pc = 118
            else
                pc = 116
            end
        elseif pc == 116 then
            R[5] = false
            return R[5]
        elseif pc == 118 then
            R[6] = "Buying mount "
            R[8] = c4.v
            R[7] = R[8].Key
            R[5] = R[6] .. R[7]
            R[6] = up[5].v
            R[6].status = R[5]
            R[5] = function (...)
                return P[91]({[0] = up[9], [1] = c4}, ...)
            end
            R[6] = up[10].v
            R[7] = R[0]
            R[8] = "mount"
            R[9] = R[5]
            R[10] = function (...)
                return P[92]({[0] = up[3], [1] = c4}, ...)
            end
            R[12] = up[2].v
            R[11] = R[12].mountSpot
            R[12] = 4
            R[6](R[7], R[8], R[9], R[10], R[11], R[12])
            R[6] = true
            return R[6]
        elseif pc == 138 then
            return
        else
            break
        end
    end
end
P[91] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    R[1] = task
    R[0] = R[1].spawn
    R[1] = pcall
    R[4] = up[0].v
    R[3] = R[4].MountShop
    R[2] = R[3].InvokeServer
    R[4] = up[0].v
    R[3] = R[4].MountShop
    R[4] = "Buy"
    R[6] = up[1].v
    R[5] = R[6].Key
    R[0](R[1], R[2], R[3], R[4], R[5])
    return
end
P[92] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[2] = R[2]()
            R[4] = up[1].v
            R[3] = R[4].Key
            R[1] = R[2][R[3]]
            R[2] = true
            R[0] = R[1] == R[2]
            return R[0]
        elseif pc == 8 then
            return
        else
            break
        end
    end
end
P[93] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c1
    c1 = {v = nil}
    R[0] = a0
    local function getReg(i)
        if i == 1 then
            return c1.v
        else
            return R[i]
        end
    end
    local function setReg(i, v)
        if i == 1 then
            c1.v = v
        else
            R[i] = v
        end
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[3] = "equipMount"
            R[2] = R[2](R[3])
            c1.v = not R[2]
            if not c1.v then
                pc = 8
            else
                pc = 6
            end
        elseif pc == 6 then
            c1.v = false
            return c1.v
        elseif pc == 8 then
            c1.v = up[1].v
            R[2] = "equipMount"
            R[5] = up[2].v
            R[4] = R[5].cd
            R[3] = R[4].equipMount
            c1.v(R[2], R[3])
            c1.v = nil
            R[2] = pairs
            R[3] = up[3].v
            _res = table.pack(R[3]())
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2], R[3], R[4] = R[2](table.unpack(_args, 1, _n))
            pc = 41
        elseif pc == 23 then
            R[8] = up[4].v
            R[7] = R[8].byKey
            R[8] = R[5]
            R[6] = R[7][R[8]]
            R[7] = R[6]
            if not R[7] then
                pc = 38
            else
                pc = 29
            end
        elseif pc == 29 then
            R[8] = c1.v
            R[7] = not R[8]
            if R[7] then
                pc = 38
            else
                pc = 32
            end
        elseif pc == 32 then
            R[9] = R[6]
            R[8] = R[9].Bonus
            R[10] = c1.v
            R[9] = R[10].Bonus
            R[7] = R[9] < R[8]
            pc = 38
        elseif pc == 38 then
            if not R[7] then
                pc = 41
            else
                pc = 39
            end
        elseif pc == 39 then
            R[7] = R[6]
            c1.v = R[7]
            pc = 41
        elseif pc == 41 then
            R[5] = R[2](R[3], R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 23
            else
                pc = 43
            end
        elseif pc == 43 then
            R[3] = c1.v
            R[2] = not R[3]
            if R[2] then
                pc = 53
            else
                pc = 46
            end
        elseif pc == 46 then
            R[3] = up[5].v
            R[4] = "EquippedMount"
            R[3] = R[3](R[4])
            R[5] = c1.v
            R[4] = R[5].Key
            R[2] = R[3] == R[4]
            pc = 53
        elseif pc == 53 then
            if not R[2] then
                pc = 56
            else
                pc = 54
            end
        elseif pc == 54 then
            R[2] = false
            return R[2]
        elseif pc == 56 then
            R[3] = "Equipping "
            R[5] = c1.v
            R[4] = R[5].Key
            R[2] = R[3] .. R[4]
            R[3] = up[6].v
            R[3].status = R[2]
            R[2] = function (...)
                return P[94]({[0] = up[7], [1] = c1}, ...)
            end
            R[3] = up[8].v
            R[4] = R[0]
            R[5] = "mountEquip"
            R[6] = R[2]
            R[7] = function (...)
                return P[95]({[0] = up[5], [1] = c1}, ...)
            end
            R[9] = up[2].v
            R[8] = R[9].mountSpot
            R[9] = 4
            R[3](R[4], R[5], R[6], R[7], R[8], R[9])
            R[3] = true
            return R[3]
        elseif pc == 77 then
            return
        else
            break
        end
    end
end
P[94] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 1
    R[1] = task
    R[0] = R[1].spawn
    R[1] = pcall
    R[4] = up[0].v
    R[3] = R[4].MountShop
    R[2] = R[3].InvokeServer
    R[4] = up[0].v
    R[3] = R[4].MountShop
    R[4] = "Equip"
    R[6] = up[1].v
    R[5] = R[6].Key
    R[0](R[1], R[2], R[3], R[4], R[5])
    return
end
P[95] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[2] = "EquippedMount"
            R[1] = R[1](R[2])
            R[3] = up[1].v
            R[2] = R[3].Key
            R[0] = R[1] == R[2]
            return R[0]
        elseif pc == 10 then
            return
        else
            break
        end
    end
end
P[96] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 1
    while true do
        if pc == 1 then
            R[1] = ipairs
            R[2] = up[0].v
            R[1], R[2], R[3] = R[1](R[2])
            pc = 12
        elseif pc == 5 then
            R[8] = R[5]
            R[7] = R[8].key
            R[8] = R[0]
            R[6] = R[7] == R[8]
            if not R[6] then
                pc = 12
            else
                pc = 10
            end
        elseif pc == 10 then
            R[6] = R[5]
            return R[6]
        elseif pc == 12 then
            R[4], R[5] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 5
            else
                pc = 14
            end
        elseif pc == 14 then
            return
        else
            break
        end
    end
end
P[97] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = ipairs
            R[1] = up[0].v
            R[0], R[1], R[2] = R[0](R[1])
            pc = 12
        elseif pc == 4 then
            R[6] = up[1].v
            R[8] = R[4]
            R[7] = R[8].field
            R[5] = R[6][R[7]]
            if not R[5] then
                pc = 12
            else
                pc = 10
            end
        elseif pc == 10 then
            R[5] = true
            return R[5]
        elseif pc == 12 then
            R[3], R[4] = R[0](R[1], R[2])
            if R[3] ~= nil then
                R[2] = R[3];
                pc = 4
            else
                pc = 14
            end
        elseif pc == 14 then
            R[0] = false
            return R[0]
        elseif pc == 16 then
            return
        else
            break
        end
    end
end
P[98] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[2] = R[2]()
            R[1] = not R[2]
            if R[1] then
                pc = 11
            else
                pc = 5
            end
        elseif pc == 5 then
            R[2] = up[1].v
            R[3] = "InventoryReady"
            R[2] = R[2](R[3])
            R[3] = false
            R[1] = R[2] == R[3]
            pc = 11
        elseif pc == 11 then
            if not R[1] then
                pc = 14
            else
                pc = 12
            end
        elseif pc == 12 then
            R[1] = false
            return R[1]
        elseif pc == 14 then
            R[1] = up[1].v
            R[2] = "CarriedFruit"
            R[1] = R[1](R[2])
            if not R[1] then
                pc = 24
            else
                pc = 19
            end
        elseif pc == 19 then
            R[1] = up[2].v
            R[2] = R[0]
            R[1](R[2])
            R[1] = true
            return R[1]
        elseif pc == 24 then
            R[1] = ipairs
            R[2] = up[3].v
            R[1], R[2], R[3] = R[1](R[2])
            pc = 42
        elseif pc == 28 then
            R[7] = up[4].v
            R[9] = R[5]
            R[8] = R[9].field
            R[6] = R[7][R[8]]
            if not R[6] then
                pc = 39
            else
                pc = 34
            end
        elseif pc == 34 then
            R[8] = R[5]
            R[7] = R[8].tick
            R[8] = R[0]
            R[7] = R[7](R[8])
            R[6] = R[7]
            pc = 39
        elseif pc == 39 then
            if not R[6] then
                pc = 42
            else
                pc = 40
            end
        elseif pc == 40 then
            R[6] = true
            return R[6]
        elseif pc == 42 then
            R[4], R[5] = R[1](R[2], R[3])
            if R[4] ~= nil then
                R[3] = R[4];
                pc = 28
            else
                pc = 44
            end
        elseif pc == 44 then
            R[1] = false
            return R[1]
        elseif pc == 46 then
            return
        else
            break
        end
    end
end
P[99] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            R[0], R[1], R[2] = R[0]()
            R[3] = R[1]
            if not R[3] then
                pc = 9
            else
                pc = 4
            end
        elseif pc == 4 then
            R[3] = R[1]
            R[4] = R[3];
            R[3] = R[3].MoveTo
            R[6] = R[2]
            R[5] = R[6].Position
            R[3](R[4], R[5])
            pc = 9
        elseif pc == 9 then
            return
        else
            break
        end
    end
end
P[100] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[1] = R[2].stop
            R[0] = not R[1]
            if not R[0] then
                pc = 16
            else
                pc = 6
            end
        elseif pc == 6 then
            R[0] = pcall
            R[1] = up[1].v
            R[0](R[1])
            R[1] = task
            R[0] = R[1].wait
            R[2] = up[2].v
            R[1] = R[2].scanEvery
            R[0](R[1])
            pc = 0
        elseif pc == 16 then
            return
        else
            break
        end
    end
end
P[101] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[1] = R[1]()
            R[0] = R[1]
            if not R[0] then
                pc = 7
            else
                pc = 4
            end
        elseif pc == 4 then
            R[1] = up[1].v
            R[0] = not R[1]
            pc = 7
        elseif pc == 7 then
            if not R[0] then
                pc = 11
            else
                pc = 8
            end
        elseif pc == 8 then
            R[2] = up[2].v
            R[1] = R[2].stop
            R[0] = not R[1]
            pc = 11
        elseif pc == 11 then
            if not R[0] then
                pc = 19
            else
                pc = 12
            end
        elseif pc == 12 then
            R[0] = true
            up[1].v = R[0]
            R[1] = task
            R[0] = R[1].spawn
            R[1] = function (...)
                return P[102]({
                    [0] = up[0],
                    [1] = up[2],
                    [2] = up[3],
                    [3] = up[1],
                    [4] = up[4]
                }, ...)
            end
            R[0](R[1])
            pc = 19
        elseif pc == 19 then
            return
        else
            break
        end
    end
end
P[102] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[1] = R[1]()
            R[0] = R[1]
            if not R[0] then
                pc = 8
            else
                pc = 4
            end
        elseif pc == 4 then
            R[2] = up[1].v
            R[1] = R[2].stop
            R[0] = not R[1]
            pc = 8
        elseif pc == 8 then
            if not R[0] then
                pc = 71
            else
                pc = 9
            end
        elseif pc == 9 then
            R[0] = pcall
            R[1] = up[2].v
            R[3] = up[1].v
            R[2] = R[3].token
            R[0], R[1] = R[0](R[1], R[2])
            R[3] = R[0]
            R[2] = not R[3]
            if not R[2] then
                pc = 35
            else
                pc = 19
            end
        elseif pc == 19 then
            R[2] = warn
            R[4] = "[Sphinx] "
            R[5] = tostring
            R[6] = R[1]
            R[5] = R[5](R[6])
            R[3] = R[4] .. R[5]
            R[2](R[3])
            R[3] = task
            R[2] = R[3].wait
            R[3] = 2
            R[2](R[3])
            pc = 70
        elseif pc == 35 then
            R[3] = R[1]
            R[2] = not R[3]
            if not R[2] then
                pc = 66
            else
                pc = 38
            end
        elseif pc == 38 then
            R[4] = up[1].v
            R[3] = R[4].status
            R[4] = "Waiting for the curtain"
            R[2] = R[3] ~= R[4]
            if not R[2] then
                pc = 60
            else
                pc = 45
            end
        elseif pc == 45 then
            R[3] = up[1].v
            R[2] = R[3].chop
            if R[2] then
                pc = 52
            else
                pc = 49
            end
        elseif pc == 49 then
            R[3] = up[1].v
            R[2] = R[3].train
            pc = 52
        elseif pc == 52 then
            if not R[2] then
                pc = 55
            else
                pc = 54
            end
        elseif pc == 54 then
            R[2] = "Waiting (nothing to do right now)"
            pc = 55
        elseif pc == 55 then
            if R[2] then
                pc = 57
            else
                pc = 56
            end
        elseif pc == 56 then
            R[2] = "Waiting: AutoChop and AutoTrain are off, the other options have nothing to do"
            pc = 57
        elseif pc == 57 then
            R[3] = up[1].v
            R[3].status = R[2]
            pc = 60
        elseif pc == 60 then
            R[3] = task
            R[2] = R[3].wait
            R[3] = 0.5
            R[2](R[3])
            pc = 70
        elseif pc == 66 then
            R[3] = task
            R[2] = R[3].wait
            R[3] = 0.1
            R[2](R[3])
            pc = 70
        elseif pc == 70 then
            pc = 0
        elseif pc == 71 then
            R[0] = false
            up[3].v = R[0]
            R[0] = "Idle"
            R[1] = up[1].v
            R[1].status = R[0]
            R[0] = up[4].v
            R[0]()
            return
        else
            break
        end
    end
end
P[103] = function (up, a0, a1, a2, a3)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c4
    c4 = {v = nil}
    R[0] = a0
    R[1] = a1
    R[2] = a2
    R[3] = a3
    local pc = 0
    while true do
        if pc == 0 then
            c4.v = up[0].v
            R[5] = R[1]
            c4.v = c4.v(R[5])
            R[5] = {}
            R[7] = c4.v
            R[6] = R[7].flag
            R[5].flag = R[6]
            R[7] = c4.v
            R[6] = R[7].field
            R[5].field = R[6]
            R[6] = up[1].v
            R[9] = up[1].v
            R[8] = #R[9]
            R[9] = 1
            R[7] = R[8] + R[9]
            R[6][R[7]] = R[5]
            R[7] = c4.v
            R[6] = R[7].status
            R[7] = "verified"
            R[5] = R[6] == R[7]
            if not R[5] then
                pc = 26
            else
                pc = 25
            end
        elseif pc == 25 then
            R[5] = ""
            pc = 26
        elseif pc == 26 then
            if R[5] then
                pc = 29
            else
                pc = 28
            end
        elseif pc == 28 then
            R[5] = " (not verified in game)"
            pc = 29
        elseif pc == 29 then
            R[6] = R[0]
            R[7] = R[6];
            R[6] = R[6].CreateToggle
            R[8] = {}
            R[9] = R[2]
            R[8].Name = R[9]
            R[10] = R[3]
            R[11] = R[5]
            R[9] = R[10] .. R[11]
            R[8].Desc = R[9]
            R[9] = false
            R[8].Default = R[9]
            R[10] = c4.v
            R[9] = R[10].flag
            R[8].Flag = R[9]
            R[9] = function (...)
                return P[104]({[0] = up[2], [1] = c4, [2] = up[3]}, ...)
            end
            R[8].Callback = R[9]
            R[6](R[7], R[8])
            return
        else
            break
        end
    end
end
P[104] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = R[0]
            R[2] = up[0].v
            R[4] = up[1].v
            R[3] = R[4].field
            R[2][R[3]] = R[1]
            R[2] = R[0]
            R[1] = not R[2]
            if not R[1] then
                pc = 17
            else
                pc = 9
            end
        elseif pc == 9 then
            R[1] = up[0].v
            R[2] = R[1].token
            R[3] = 1
            R[2] = R[2] + R[3]
            R[1].token = R[2]
            pc = 17
        elseif pc == 17 then
            R[1] = up[2].v
            R[1]()
            return
        else
            break
        end
    end
end
P[105] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = type
            R[3] = R[0]
            R[2] = R[2](R[3])
            R[3] = "table"
            R[1] = R[2] == R[3]
            if not R[1] then
                pc = 9
            else
                pc = 6
            end
        elseif pc == 6 then
            R[2] = R[0]
            R[3] = 1
            R[1] = R[2][R[3]]
            pc = 9
        elseif pc == 9 then
            if R[1] then
                pc = 11
            else
                pc = 10
            end
        elseif pc == 10 then
            R[1] = R[0]
            pc = 11
        elseif pc == 11 then
            return R[1]
        elseif pc == 12 then
            return
        else
            break
        end
    end
end
P[106] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = {}
            R[2] = ipairs
            R[4] = type
            R[5] = R[0]
            R[4] = R[4](R[5])
            R[5] = "table"
            R[3] = R[4] == R[5]
            if not R[3] then
                pc = 12
            else
                pc = 11
            end
        elseif pc == 11 then
            R[3] = R[0]
            pc = 12
        elseif pc == 12 then
            if R[3] then
                pc = 16
            else
                pc = 13
            end
        elseif pc == 13 then
            R[3] = {}
            R[4] = R[0]
            R[3][1] = R[4]
            pc = 16
        elseif pc == 16 then
            R[2], R[3], R[4] = R[2](R[3])
            pc = 22
        elseif pc == 18 then
            R[7] = true
            R[8] = R[1]
            R[9] = R[6]
            R[8][R[9]] = R[7]
            pc = 22
        elseif pc == 22 then
            R[5], R[6] = R[2](R[3], R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 18
            else
                pc = 24
            end
        elseif pc == 24 then
            R[2] = R[1]
            return R[2]
        elseif pc == 26 then
            return
        else
            break
        end
    end
end
P[107] = function (up, a0, a1, a2, a3, a4, a5, a6)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c4, c6
    c4 = {v = a4}
    c6 = {v = a6}
    R[0] = a0
    R[1] = a1
    R[2] = a2
    R[3] = a3
    R[5] = a5
    local pc = 0
    R[7] = R[0]
    R[8] = R[7];
    R[7] = R[7].CreateDropdown
    R[9] = {}
    R[10] = R[1]
    R[9].Name = R[10]
    R[10] = R[2]
    R[9].Desc = R[10]
    R[10] = R[5]
    R[9].Options = R[10]
    R[10] = {}
    R[9].Default = R[10]
    R[10] = true
    R[9].Multi = R[10]
    R[10] = R[3]
    R[9].Flag = R[10]
    R[10] = function (...)
        return P[108]({[0] = up[0], [1] = c6, [2] = up[1], [3] = c4}, ...)
    end
    R[9].Callback = R[10]
    R[7](R[8], R[9])
    return
end
P[108] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[2] = R[0]
            R[1] = R[1](R[2])
            R[2] = up[1].v
            if not R[2] then
                pc = 9
            else
                pc = 5
            end
        elseif pc == 5 then
            R[3] = up[1].v
            R[4] = R[1]
            R[3] = R[3](R[4])
            R[2] = R[3]
            pc = 9
        elseif pc == 9 then
            if R[2] then
                pc = 11
            else
                pc = 10
            end
        elseif pc == 10 then
            R[2] = R[1]
            pc = 11
        elseif pc == 11 then
            R[3] = up[2].v
            R[4] = up[3].v
            R[3][R[4]] = R[2]
            return
        else
            break
        end
    end
end
P[109] = function (up, a0, a1, a2)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    R[1] = a1
    R[2] = a2
    local pc = 0
    while true do
        if pc == 0 then
            R[3] = R[2]
            if not R[3] then
                pc = 5
            else
                pc = 2
            end
        elseif pc == 2 then
            R[3] = {}
            R[4] = R[2]
            R[3][1] = R[4]
            pc = 5
        elseif pc == 5 then
            if R[3] then
                pc = 7
            else
                pc = 6
            end
        elseif pc == 6 then
            R[3] = {}
            pc = 7
        elseif pc == 7 then
            R[4] = R[0]
            R[5] = R[1]
            R[6] = 1
            R[4] = R[4] - R[6]
            pc = 22
        elseif pc == 12 then
            R[8] = tostring
            R[9] = R[7]
            R[8] = R[8](R[9])
            R[9] = R[3]
            R[12] = R[3]
            R[11] = #R[12]
            R[12] = 1
            R[10] = R[11] + R[12]
            R[9][R[10]] = R[8]
            pc = 22
        elseif pc == 22 then
            R[4] = R[4] + R[6]
            if (R[6] >= 0 and R[4] <= R[5]) or (R[6] < 0 and R[4] >= R[5]) then
                R[7] = R[4];
                pc = 12
            else
                pc = 23
            end
        elseif pc == 23 then
            R[4] = R[3]
            return R[4]
        elseif pc == 25 then
            return
        else
            break
        end
    end
end
P[110] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[1] = R[1]()
            R[2] = R[1]
            if not R[2] then
                pc = 11
            else
                pc = 4
            end
        elseif pc == 4 then
            R[3] = R[1]
            R[4] = R[3];
            R[3] = R[3].FindFirstChild
            R[5] = "Incubators"
            R[3] = R[3](R[4], R[5])
            R[2] = R[3]
            pc = 11
        elseif pc == 11 then
            R[4] = R[2]
            R[3] = not R[4]
            if not R[3] then
                pc = 17
            else
                pc = 15
            end
        elseif pc == 15 then
            R[3] = "-"
            return R[3]
        elseif pc == 17 then
            R[3] = ipairs
            R[4] = R[2]
            R[5] = R[4];
            R[4] = R[4].GetChildren
            _res = table.pack(R[4](R[5]))
            top = 4 + _res.n - 1
            for _i = 1, _res.n do
                setReg(4 + _i - 1, _res[_i])
            end
            _n = top - 4 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(4 + _i - 1)
            end
            R[3], R[4], R[5] = R[3](table.unpack(_args, 1, _n))
            pc = 149
        elseif pc == 24 then
            R[9] = R[7]
            R[10] = R[9];
            R[9] = R[9].GetAttribute
            R[11] = "Slot"
            R[9] = R[9](R[10], R[11])
            R[10] = R[0]
            R[8] = R[9] == R[10]
            if not R[8] then
                pc = 39
            else
                pc = 33
            end
        elseif pc == 33 then
            R[9] = R[7]
            R[10] = R[9];
            R[9] = R[9].FindFirstChild
            R[11] = "ControlPanel"
            R[9] = R[9](R[10], R[11])
            R[8] = R[9]
            pc = 39
        elseif pc == 39 then
            if not R[8] then
                pc = 149
            else
                pc = 40
            end
        elseif pc == 40 then
            R[8] = R[7]
            R[9] = R[8];
            R[8] = R[8].GetAttribute
            R[10] = "Locked"
            R[8] = R[8](R[9], R[10])
            if not R[8] then
                pc = 48
            else
                pc = 46
            end
        elseif pc == 46 then
            R[8] = "Locked"
            return R[8]
        elseif pc == 48 then
            R[9] = R[7]
            R[10] = R[9];
            R[9] = R[9].GetAttribute
            R[11] = "EggInside"
            R[9] = R[9](R[10], R[11])
            R[8] = not R[9]
            if not R[8] then
                pc = 59
            else
                pc = 57
            end
        elseif pc == 57 then
            R[8] = "Empty"
            return R[8]
        elseif pc == 59 then
            R[10] = up[1].v
            R[9] = R[10].EggByKey
            R[10] = R[7]
            R[11] = R[10];
            R[10] = R[10].GetAttribute
            R[12] = "EggTier"
            R[10] = R[10](R[11], R[12])
            R[8] = R[9][R[10]]
            R[9] = R[8]
            if not R[9] then
                pc = 71
            else
                pc = 69
            end
        elseif pc == 69 then
            R[10] = R[8]
            R[9] = R[10].XP
            pc = 71
        elseif pc == 71 then
            R[11] = R[7]
            R[12] = R[11];
            R[11] = R[11].GetAttribute
            R[13] = "EggMutation"
            R[11] = R[11](R[12], R[13])
            R[10] = R[11]
            if R[10] then
                pc = 79
            else
                pc = 78
            end
        elseif pc == 78 then
            R[10] = "Normal"
            pc = 79
        elseif pc == 79 then
            R[11] = "%s (level %d) %d%% | %d mutations"
            R[12] = R[11];
            R[11] = R[11].format
            R[13] = R[8]
            if not R[13] then
                pc = 87
            else
                pc = 84
            end
        elseif pc == 84 then
            R[14] = R[8]
            R[13] = R[14].Name
            pc = 87
        elseif pc == 87 then
            if R[13] then
                pc = 89
            else
                pc = 88
            end
        elseif pc == 88 then
            R[13] = "?"
            pc = 89
        elseif pc == 89 then
            R[14] = R[8]
            if not R[14] then
                pc = 93
            else
                pc = 91
            end
        elseif pc == 91 then
            R[15] = R[8]
            R[14] = R[15].Index
            pc = 93
        elseif pc == 93 then
            if R[14] then
                pc = 95
            else
                pc = 94
            end
        elseif pc == 94 then
            R[14] = 0
            pc = 95
        elseif pc == 95 then
            R[15] = R[9]
            if not R[15] then
                pc = 116
            else
                pc = 98
            end
        elseif pc == 98 then
            R[17] = math
            R[16] = R[17].floor
            R[20] = R[7]
            R[21] = R[20];
            R[20] = R[20].GetAttribute
            R[22] = "EggXP"
            R[20] = R[20](R[21], R[22])
            R[19] = R[20]
            if R[19] then
                pc = 109
            else
                pc = 108
            end
        elseif pc == 108 then
            R[19] = 0
            pc = 109
        elseif pc == 109 then
            R[20] = R[9]
            R[18] = R[19] / R[20]
            R[19] = 100
            R[17] = R[18] * R[19]
            R[16] = R[16](R[17])
            R[15] = R[16]
            pc = 116
        elseif pc == 116 then
            if R[15] then
                pc = 119
            else
                pc = 118
            end
        elseif pc == 118 then
            R[15] = 100
            pc = 119
        elseif pc == 119 then
            R[17] = up[2].v
            R[18] = R[10]
            R[17] = R[17](R[18])
            R[16] = #R[17]
            R[11] = R[11](R[12], R[13], R[14], R[15], R[16])
            R[14] = R[7]
            R[15] = R[14];
            R[14] = R[14].GetAttribute
            R[16] = "EggGiant"
            R[14] = R[14](R[15], R[16])
            R[13] = R[14]
            if R[13] then
                pc = 133
            else
                pc = 132
            end
        elseif pc == 132 then
            R[13] = 0
            pc = 133
        elseif pc == 133 then
            R[14] = 0
            R[12] = R[14] < R[13]
            if not R[12] then
                pc = 147
            else
                pc = 136
            end
        elseif pc == 136 then
            R[13] = R[11]
            R[15] = " | giant "
            R[16] = R[7]
            R[17] = R[16];
            R[16] = R[16].GetAttribute
            R[18] = "EggGiant"
            R[16] = R[16](R[17], R[18])
            R[14] = R[15] .. R[16]
            R[12] = R[13] .. R[14]
            R[11] = R[12]
            pc = 147
        elseif pc == 147 then
            R[12] = R[11]
            return R[12]
        elseif pc == 149 then
            R[6], R[7] = R[3](R[4], R[5])
            if R[6] ~= nil then
                R[5] = R[6];
                pc = 24
            else
                pc = 152
            end
        elseif pc == 152 then
            R[3] = "-"
            return R[3]
        elseif pc == 154 then
            return
        else
            break
        end
    end
end
P[111] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[2] = "PenPets"
            R[1] = R[1](R[2])
            R[0] = #R[1]
            return R[0]
        elseif pc == 6 then
            return
        else
            break
        end
    end
end
P[112] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = up[0].v
            R[1] = R[2].status
            R[3] = up[1].v
            R[4] = "Pets"
            R[3] = R[3](R[4])
            R[4] = 1
            R[2] = R[3] < R[4]
            if not R[2] then
                pc = 11
            else
                pc = 10
            end
        elseif pc == 10 then
            R[2] = " | PET BAG FULL"
            pc = 11
        elseif pc == 11 then
            if R[2] then
                pc = 14
            else
                pc = 13
            end
        elseif pc == 13 then
            R[2] = ""
            pc = 14
        elseif pc == 14 then
            R[0] = R[1] .. R[2]
            return R[0]
        elseif pc == 16 then
            return
        else
            break
        end
    end
end
P[113] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = "Force %s | best zone %d | income %s/s | pen %d/%d | play points %s"
            R[1] = R[0];
            R[0] = R[0].format
            R[2] = tostring
            R[4] = math
            R[3] = R[4].floor
            R[5] = up[0].v
            R[6] = "Force"
            R[5] = R[5](R[6])
            R[4] = R[5]
            if R[4] then
                pc = 13
            else
                pc = 12
            end
        elseif pc == 12 then
            R[4] = 0
            pc = 13
        elseif pc == 13 then
            _res = table.pack(R[3](R[4]))
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2] = R[2](table.unpack(_args, 1, _n))
            R[3] = up[1].v
            R[3] = R[3]()
            R[4] = tostring
            R[6] = math
            R[5] = R[6].floor
            R[7] = up[0].v
            R[8] = "IncomePerSecond"
            R[7] = R[7](R[8])
            R[6] = R[7]
            if R[6] then
                pc = 30
            else
                pc = 29
            end
        elseif pc == 29 then
            R[6] = 0
            pc = 30
        elseif pc == 30 then
            _res = table.pack(R[5](R[6]))
            top = 5 + _res.n - 1
            for _i = 1, _res.n do
                setReg(5 + _i - 1, _res[_i])
            end
            _n = top - 5 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(5 + _i - 1)
            end
            R[4] = R[4](table.unpack(_args, 1, _n))
            R[5] = up[2].v
            R[5] = R[5]()
            R[7] = up[0].v
            R[8] = "PenLimit"
            R[7] = R[7](R[8])
            R[6] = R[7]
            if R[6] then
                pc = 41
            else
                pc = 39
            end
        elseif pc == 39 then
            R[7] = up[3].v
            R[6] = R[7].PenPetLimit
            pc = 41
        elseif pc == 41 then
            R[7] = tostring
            R[9] = up[0].v
            R[10] = "TimePoints"
            R[9] = R[9](R[10])
            R[8] = R[9]
            if R[8] then
                pc = 49
            else
                pc = 48
            end
        elseif pc == 48 then
            R[8] = 0
            pc = 49
        elseif pc == 49 then
            _res = table.pack(R[7](R[8]))
            top = 7 + _res.n - 1
            for _i = 1, _res.n do
                setReg(7 + _i - 1, _res[_i])
            end
            _n = top - 1 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(1 + _i - 1)
            end
            _res = table.pack(R[0](table.unpack(_args, 1, _n)))
            top = 0 + _res.n - 1
            for _i = 1, _res.n do
                setReg(0 + _i - 1, _res[_i])
            end
            _n = top - 0 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(0 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 52 then
            return
        else
            break
        end
    end
end
P[114] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 1
    while true do
        if pc == 1 then
            R[0] = "fruits %d | fed %d | eggs taken %d | hatched %d | sold %d | boosts %d"
            R[1] = R[0];
            R[0] = R[0].format
            R[3] = up[0].v
            R[2] = R[3].fruits
            R[4] = up[0].v
            R[3] = R[4].fed
            R[5] = up[0].v
            R[4] = R[5].taken
            R[6] = up[0].v
            R[5] = R[6].hatched
            R[7] = up[0].v
            R[6] = R[7].sold
            R[8] = up[0].v
            R[7] = R[8].pops
            _res = table.pack(R[0](R[1], R[2], R[3], R[4], R[5], R[6], R[7]))
            top = 0 + _res.n - 1
            for _i = 1, _res.n do
                setReg(0 + _i - 1, _res[_i])
            end
            _n = top - 0 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(0 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 21 then
            return
        else
            break
        end
    end
end
P[115] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            R[0] = R[0]()
            R[3] = up[1].v
            R[2] = R[3].zones
            R[3] = R[0]
            R[1] = R[2][R[3]]
            R[3] = R[1]
            R[2] = not R[3]
            if not R[2] then
                pc = 18
            else
                pc = 11
            end
        elseif pc == 11 then
            R[3] = "zone "
            R[5] = R[0]
            R[6] = ": -"
            R[4] = R[5] .. R[6]
            R[2] = R[3] .. R[4]
            return R[2]
        elseif pc == 18 then
            R[4] = R[1]
            R[3] = R[4].loaded
            R[2] = not R[3]
            if not R[2] then
                pc = 37
            else
                pc = 25
            end
        elseif pc == 25 then
            R[2] = "zone %d (%s): not loaded yet"
            R[3] = R[2];
            R[2] = R[2].format
            R[4] = R[0]
            R[8] = up[2].v
            R[7] = R[8].Zones
            R[8] = R[0]
            R[6] = R[7][R[8]]
            R[5] = R[6].Fruit
            _res = table.pack(R[2](R[3], R[4], R[5]))
            top = 2 + _res.n - 1
            for _i = 1, _res.n do
                setReg(2 + _i - 1, _res[_i])
            end
            _n = top - 2 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(2 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 37 then
            R[2] = "zone %d (%s): %d standing"
            R[3] = R[2];
            R[2] = R[2].format
            R[4] = R[0]
            R[8] = up[2].v
            R[7] = R[8].Zones
            R[8] = R[0]
            R[6] = R[7][R[8]]
            R[5] = R[6].Fruit
            R[7] = R[1]
            R[6] = R[7].standing
            R[2] = R[2](R[3], R[4], R[5], R[6])
            R[6] = R[1]
            R[5] = R[6].mutated
            R[4] = #R[5]
            R[5] = 0
            R[3] = R[5] < R[4]
            if not R[3] then
                pc = 71
            else
                pc = 57
            end
        elseif pc == 57 then
            R[4] = R[2]
            R[6] = " | mutated: "
            R[8] = table
            R[7] = R[8].concat
            R[9] = R[1]
            R[8] = R[9].mutated
            R[9] = ", "
            R[7] = R[7](R[8], R[9])
            R[5] = R[6] .. R[7]
            R[3] = R[4] .. R[5]
            R[2] = R[3]
            pc = 71
        elseif pc == 71 then
            R[3] = R[2]
            return R[3]
        elseif pc == 73 then
            return
        else
            break
        end
    end
end
P[116] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = {}
            R[1] = 1
            R[3] = up[0].v
            R[3] = R[3]()
            R[4] = 1
            R[2] = R[3] - R[4]
            R[3] = 1
            R[1] = R[1] - R[3]
            pc = 43
        elseif pc == 9 then
            R[7] = up[1].v
            R[6] = R[7].zones
            R[7] = R[4]
            R[5] = R[6][R[7]]
            R[6] = R[5]
            if not R[6] then
                pc = 20
            else
                pc = 15
            end
        elseif pc == 15 then
            R[9] = R[5]
            R[8] = R[9].mutated
            R[7] = #R[8]
            R[8] = 0
            R[6] = R[8] < R[7]
            pc = 20
        elseif pc == 20 then
            if not R[6] then
                pc = 43
            else
                pc = 21
            end
        elseif pc == 21 then
            R[7] = R[4]
            R[9] = ": "
            R[11] = table
            R[10] = R[11].concat
            R[12] = R[5]
            R[11] = R[12].mutated
            R[12] = ", "
            R[10] = R[10](R[11], R[12])
            R[8] = R[9] .. R[10]
            R[6] = R[7] .. R[8]
            R[7] = R[0]
            R[10] = R[0]
            R[9] = #R[10]
            R[10] = 1
            R[8] = R[9] + R[10]
            R[7][R[8]] = R[6]
            pc = 43
        elseif pc == 43 then
            R[1] = R[1] + R[3]
            if (R[3] >= 0 and R[1] <= R[2]) or (R[3] < 0 and R[1] >= R[2]) then
                R[4] = R[1];
                pc = 9
            else
                pc = 44
            end
        elseif pc == 44 then
            R[3] = R[0]
            R[2] = #R[3]
            R[3] = 0
            R[1] = R[3] < R[2]
            if not R[1] then
                pc = 57
            else
                pc = 50
            end
        elseif pc == 50 then
            R[3] = table
            R[2] = R[3].concat
            R[3] = R[0]
            R[4] = " | "
            R[2] = R[2](R[3], R[4])
            R[1] = R[2]
            pc = 57
        elseif pc == 57 then
            if R[1] then
                pc = 60
            else
                pc = 59
            end
        elseif pc == 59 then
            R[1] = "no mutated tree"
            pc = 60
        elseif pc == 60 then
            return R[1]
        elseif pc == 61 then
            return
        else
            break
        end
    end
end
P[117] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 1
    while true do
        if pc == 1 then
            R[0] = "%d fallen fruits | %d wanted on the ground | %d wanted trees"
            R[1] = R[0];
            R[0] = R[0].format
            R[3] = up[0].v
            R[2] = R[3].lying
            R[4] = up[0].v
            R[3] = R[4].lyingHunted
            R[5] = up[0].v
            R[4] = R[5].treesHunted
            _res = table.pack(R[0](R[1], R[2], R[3], R[4]))
            top = 0 + _res.n - 1
            for _i = 1, _res.n do
                setReg(0 + _i - 1, _res[_i])
            end
            _n = top - 0 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(0 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 12 then
            return
        else
            break
        end
    end
end
P[118] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    R[1] = up[0].v
    R[2] = R[0]
    R[1] = R[1](R[2])
    R[2] = R[1]
    R[3] = up[1].v
    R[3].zone = R[2]
    R[2] = tonumber
    R[4] = string
    R[3] = R[4].match
    R[4] = tostring
    R[5] = R[1]
    R[4] = R[4](R[5])
    R[5] = "^%d+"
    _res = table.pack(R[3](R[4], R[5]))
    top = 3 + _res.n - 1
    for _i = 1, _res.n do
        setReg(3 + _i - 1, _res[_i])
    end
    _n = top - 3 + 1
    if _n < 0 then
        _n = 0
    end
    _args = {}
    for _i = 1, _n do
        _args[_i] = getReg(3 + _i - 1)
    end
    R[2] = R[2](table.unpack(_args, 1, _n))
    R[3] = up[1].v
    R[3].zoneIndex = R[2]
    return
end
P[119] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 1
    while true do
        if pc == 1 then
            R[2] = tonumber
            R[3] = R[0]
            R[2] = R[2](R[3])
            R[1] = R[2]
            if R[1] then
                pc = 8
            else
                pc = 7
            end
        elseif pc == 7 then
            R[1] = 15
            pc = 8
        elseif pc == 8 then
            R[2] = up[0].v
            R[2].maxChop = R[1]
            return
        else
            break
        end
    end
end
P[120] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    R[1] = R[0]
    R[2] = up[0].v
    R[2].underZone = R[1]
    return
end
P[121] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    R[1] = R[0]
    R[2] = up[0].v
    R[2].takeAbove = R[1]
    return
end
P[122] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    R[1] = R[0]
    R[2] = up[0].v
    R[2].preferAbove = R[1]
    return
end
P[123] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    R[1] = R[0]
    R[2] = up[0].v
    R[2].hover = R[1]
    return
end
P[124] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = R[0]
            R[2] = up[0].v
            R[2].noclip = R[1]
            R[2] = R[0]
            R[1] = not R[2]
            if not R[1] then
                pc = 9
            else
                pc = 6
            end
        elseif pc == 6 then
            R[1] = up[1].v
            R[2] = false
            R[1](R[2])
            pc = 9
        elseif pc == 9 then
            return
        else
            break
        end
    end
end
P[125] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    R[1] = up[0].v
    R[2] = R[0]
    R[1] = R[1](R[2])
    R[2] = up[1].v
    R[2].trainMode = R[1]
    return
end
P[126] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    R[1] = R[0]
    R[2] = up[0].v
    R[2].leaveTrain = R[1]
    return
end
P[127] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    R[1] = R[0]
    R[2] = up[0].v
    R[2].trainPops = R[1]
    return
end
P[128] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 1
    while true do
        if pc == 1 then
            R[2] = tonumber
            R[3] = R[0]
            R[2] = R[2](R[3])
            R[1] = R[2]
            if R[1] then
                pc = 9
            else
                pc = 6
            end
        elseif pc == 6 then
            R[2] = up[0].v
            R[1] = R[2].feedBatch
            pc = 9
        elseif pc == 9 then
            R[2] = up[1].v
            R[2].feedBatch = R[1]
            return
        else
            break
        end
    end
end
P[129] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = {}
            R[2] = pairs
            R[3] = R[0]
            R[2], R[3], R[4] = R[2](R[3])
            pc = 15
        elseif pc == 5 then
            R[6] = true
            R[7] = R[1]
            R[8] = tonumber
            R[10] = string
            R[9] = R[10].match
            R[10] = R[5]
            R[11] = "%d+"
            _res = table.pack(R[9](R[10], R[11]))
            top = 9 + _res.n - 1
            for _i = 1, _res.n do
                setReg(9 + _i - 1, _res[_i])
            end
            _n = top - 9 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(9 + _i - 1)
            end
            R[8] = R[8](table.unpack(_args, 1, _n))
            R[7][R[8]] = R[6]
            pc = 15
        elseif pc == 15 then
            R[5] = R[2](R[3], R[4])
            if R[5] ~= nil then
                R[4] = R[5];
                pc = 5
            else
                pc = 17
            end
        elseif pc == 17 then
            R[2] = R[1]
            return R[2]
        elseif pc == 19 then
            return
        else
            break
        end
    end
end
P[130] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = tonumber
            R[3] = up[0].v
            R[4] = R[0]
            _res = table.pack(R[3](R[4]))
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2] = R[2](table.unpack(_args, 1, _n))
            R[1] = R[2]
            if R[1] then
                pc = 10
            else
                pc = 7
            end
        elseif pc == 7 then
            R[2] = up[1].v
            R[1] = R[2].eggMaxMutations
            pc = 10
        elseif pc == 10 then
            R[2] = up[2].v
            R[2].maxMut = R[1]
            return
        else
            break
        end
    end
end
P[131] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 1
    while true do
        if pc == 1 then
            R[2] = tonumber
            R[3] = up[0].v
            R[4] = R[0]
            _res = table.pack(R[3](R[4]))
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2] = R[2](table.unpack(_args, 1, _n))
            R[1] = R[2]
            if R[1] then
                pc = 10
            else
                pc = 9
            end
        elseif pc == 9 then
            R[1] = 1
            pc = 10
        elseif pc == 10 then
            R[2] = up[1].v
            R[2].plantCount = R[1]
            return
        else
            break
        end
    end
end
P[132] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = tonumber
            R[3] = R[0]
            R[2] = R[2](R[3])
            R[1] = R[2]
            if R[1] then
                pc = 6
            else
                pc = 5
            end
        elseif pc == 5 then
            R[1] = 100
            pc = 6
        elseif pc == 6 then
            R[2] = up[0].v
            R[2].giantPct = R[1]
            return
        else
            break
        end
    end
end
P[133] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 1
    while true do
        if pc == 1 then
            R[2] = tonumber
            R[3] = up[0].v
            R[4] = R[0]
            _res = table.pack(R[3](R[4]))
            top = 3 + _res.n - 1
            for _i = 1, _res.n do
                setReg(3 + _i - 1, _res[_i])
            end
            _n = top - 3 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(3 + _i - 1)
            end
            R[2] = R[2](table.unpack(_args, 1, _n))
            R[1] = R[2]
            if R[1] then
                pc = 9
            else
                pc = 8
            end
        elseif pc == 8 then
            R[1] = 0
            pc = 9
        elseif pc == 9 then
            R[2] = up[1].v
            R[2].takeMut = R[1]
            return
        else
            break
        end
    end
end
P[134] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            R[2] = tonumber
            R[3] = R[0]
            R[2] = R[2](R[3])
            R[1] = R[2]
            if R[1] then
                pc = 6
            else
                pc = 5
            end
        elseif pc == 5 then
            R[1] = 0
            pc = 6
        elseif pc == 6 then
            R[2] = up[0].v
            R[2].takeLevel = R[1]
            return
        else
            break
        end
    end
end
P[135] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            R[1] = up[1].v
            _res = table.pack(R[0](R[1]))
            top = 0 + _res.n - 1
            for _i = 1, _res.n do
                setReg(0 + _i - 1, _res[_i])
            end
            _n = top - 0 + 1
            if _n < 0 then
                _n = 0
            end
            _args = {}
            for _i = 1, _n do
                _args[_i] = getReg(0 + _i - 1)
            end
            return table.unpack(_args, 1, _n)
        elseif pc == 4 then
            return
        else
            break
        end
    end
end
P[136] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c5
    c5 = {v = nil}
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = ipairs
            R[1] = up[0].v
            R[0], R[1], R[2] = R[0](R[1])
            pc = 26
        elseif pc == 4 then
            c5.v = false
            R[6] = up[1].v
            R[8] = R[4]
            R[7] = R[8].field
            R[6][R[7]] = c5.v
            R[6] = up[2].v
            c5.v = R[6].Flags
            if not c5.v then
                pc = 18
            else
                pc = 13
            end
        elseif pc == 13 then
            R[7] = up[2].v
            R[6] = R[7].Flags
            R[8] = R[4]
            R[7] = R[8].flag
            c5.v = R[6][R[7]]
            pc = 18
        elseif pc == 18 then
            R[6] = c5.v
            if not R[6] then
                pc = 24
            else
                pc = 21
            end
        elseif pc == 21 then
            R[6] = pcall
            R[7] = function (...)
                return P[137]({[0] = c5}, ...)
            end
            R[6](R[7])
            pc = 24
        elseif pc == 24 then
            c5 = {v = c5.v}
            c5 = {v = c5.v}
            pc = 26
        elseif pc == 26 then
            R[3], R[4] = R[0](R[1], R[2])
            if R[3] ~= nil then
                R[2] = R[3];
                pc = 4
            else
                pc = 28
            end
        elseif pc == 28 then
            R[0] = up[1].v
            R[1] = R[0].token
            R[2] = 1
            R[1] = R[1] + R[2]
            R[0].token = R[1]
            R[0] = "Idle"
            R[1] = up[1].v
            R[1].status = R[0]
            R[0] = up[3].v
            R[0]()
            return
        else
            break
        end
    end
end
P[137] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    R[0] = up[0].v
    R[1] = R[0];
    R[0] = R[0].Set
    R[2] = false
    R[3] = true
    R[0](R[1], R[2], R[3])
    return
end
P[138] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    R[1] = R[0]
    R[2] = up[0].v
    R[2].safety = R[1]
    return
end
P[139] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    R[0] = a0
    local pc = 0
    R[1] = R[0]
    R[2] = up[0].v
    R[2].useTravel = R[1]
    return
end
P[140] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c1
    c1 = {v = nil}
    R[0] = a0
    local pc = 0
    while true do
        if pc == 0 then
            c1.v = R[0]
            up[0].v = c1.v
            R[2] = up[1].v
            R[3] = 1
            c1.v = R[2] + R[3]
            up[1].v = c1.v
            c1.v = up[1].v
            R[3] = R[0]
            R[2] = not R[3]
            if not R[2] then
                pc = 12
            else
                pc = 11
            end
        elseif pc == 11 then
            return
        elseif pc == 12 then
            R[3] = task
            R[2] = R[3].spawn
            R[3] = function (...)
                return P[141]({
                    [0] = up[0],
                    [1] = c1,
                    [2] = up[1],
                    [3] = up[2],
                    [4] = up[3]
                }, ...)
            end
            R[2](R[3])
            return
        else
            break
        end
    end
end
P[141] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            if not R[0] then
                pc = 5
            else
                pc = 2
            end
        elseif pc == 2 then
            R[1] = up[1].v
            R[2] = up[2].v
            R[0] = R[1] == R[2]
            pc = 5
        elseif pc == 5 then
            if not R[0] then
                pc = 9
            else
                pc = 6
            end
        elseif pc == 6 then
            R[2] = up[3].v
            R[1] = R[2].stop
            R[0] = not R[1]
            pc = 9
        elseif pc == 9 then
            if not R[0] then
                pc = 21
            else
                pc = 10
            end
        elseif pc == 10 then
            R[0] = pcall
            R[1] = function (...)
                return P[142]({[0] = up[4]}, ...)
            end
            R[0](R[1])
            R[1] = task
            R[0] = R[1].wait
            R[1] = 60
            R[0](R[1])
            pc = 0
        elseif pc == 21 then
            return
        else
            break
        end
    end
end
P[142] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    R[0] = up[0].v
    R[1] = R[0];
    R[0] = R[0].SendMouseMoveEvent
    R[3] = math
    R[2] = R[3].random
    R[3] = 10
    R[4] = 300
    R[2] = R[2](R[3], R[4])
    R[4] = math
    R[3] = R[4].random
    R[4] = 10
    R[5] = 300
    R[3] = R[3](R[4], R[5])
    R[4] = game
    R[0](R[1], R[2], R[3], R[4])
    return
end
P[143] = function (up, a0)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c0
    c0 = {v = a0}
    local pc = 1
    R[1] = pcall
    R[2] = function (...)
        return P[144]({[0] = up[0], [1] = c0}, ...)
    end
    R[1](R[2])
    return
end
P[144] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    R[0] = up[0].v
    R[1] = R[0];
    R[0] = R[0].SetKeybind
    R[2] = up[1].v
    R[0](R[1], R[2])
    return
end
P[145] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            if not R[0] then
                pc = 5
            else
                pc = 2
            end
        elseif pc == 2 then
            R[0] = pcall
            R[1] = function (...)
                return P[146]({[0] = up[1]}, ...)
            end
            R[0](R[1])
            pc = 5
        elseif pc == 5 then
            return
        else
            break
        end
    end
end
P[146] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local function getReg(i)
        return R[i]
    end
    local function setReg(i, v)
        R[i] = v
    end
    local pc = 0
    R[0] = up[0].v
    R[1] = R[0];
    R[0] = R[0].CaptureController
    R[0](R[1])
    R[0] = up[0].v
    R[1] = R[0];
    R[0] = R[0].ClickButton2
    R[3] = Vector2
    R[2] = R[3].new
    _res = table.pack(R[2]())
    top = 2 + _res.n - 1
    for _i = 1, _res.n do
        setReg(2 + _i - 1, _res[_i])
    end
    _n = top - 1 + 1
    if _n < 0 then
        _n = 0
    end
    _args = {}
    for _i = 1, _n do
        _args[_i] = getReg(1 + _i - 1)
    end
    R[0](table.unpack(_args, 1, _n))
    return
end
P[147] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            R[0], R[1], R[2] = R[0]()
            R[4] = R[2]
            R[3] = not R[4]
            if not R[3] then
                pc = 9
            else
                pc = 6
            end
        elseif pc == 6 then
            R[3] = nil
            up[1].v = R[3]
            return
        elseif pc == 9 then
            R[3] = R[0]
            R[4] = R[3];
            R[3] = R[3].GetAttribute
            R[5] = "MovedByServer"
            R[3] = R[3](R[4], R[5])
            R[5] = R[3]
            R[6] = up[2].v
            R[4] = R[5] ~= R[6]
            if not R[4] then
                pc = 27
            else
                pc = 19
            end
        elseif pc == 19 then
            R[4] = R[3]
            R[6] = os
            R[5] = R[6].clock
            R[5] = R[5]()
            up[2].v = R[4]
            up[3].v = R[5]
            pc = 27
        elseif pc == 27 then
            R[5] = R[2]
            R[4] = R[5].Position
            R[5] = up[1].v
            if not R[5] then
                pc = 34
            else
                pc = 32
            end
        elseif pc == 32 then
            R[6] = up[4].v
            R[5] = R[6].safety
            pc = 34
        elseif pc == 34 then
            if not R[5] then
                pc = 38
            else
                pc = 35
            end
        elseif pc == 35 then
            R[6] = up[5].v
            R[6] = R[6]()
            R[5] = R[6]
            pc = 38
        elseif pc == 38 then
            if not R[5] then
                pc = 49
            else
                pc = 39
            end
        elseif pc == 39 then
            R[8] = os
            R[7] = R[8].clock
            R[7] = R[7]()
            R[8] = up[3].v
            R[6] = R[7] - R[8]
            R[7] = 1.5
            R[5] = R[7] < R[6]
            pc = 49
        elseif pc == 49 then
            if not R[5] then
                pc = 55
            else
                pc = 50
            end
        elseif pc == 50 then
            R[7] = os
            R[6] = R[7].clock
            R[6] = R[6]()
            R[7] = up[6].v
            R[5] = R[7] < R[6] and not ResetTeleport.Active and ResetTeleport.Until < R[6]
            pc = 55
        elseif pc == 55 then
            if not R[5] then
                pc = 62
            else
                pc = 56
            end
        elseif pc == 56 then
            R[6] = up[7].v
            R[7] = R[4]
            R[8] = up[1].v
            R[6] = R[6](R[7], R[8])
            R[7] = 25
            R[5] = R[7] < R[6]
            pc = 62
        elseif pc == 62 then
            if not R[5] then
                pc = 72
            else
                pc = 63
            end
        elseif pc == 63 then
            R[5] = up[8].v
            R[5]()
            R[5] = warn
            R[6] = "[Sphinx] DETECTED"
            R[5](R[6])
            R[5] = pcall
            R[6] = function (...)
                return P[148]({[0] = up[9]}, ...)
            end
            R[5](R[6])
            pc = 72
        elseif pc == 72 then
            R[5] = R[4]
            up[1].v = R[5]
            return
        else
            break
        end
    end
end
local SphinxDetectedDisconnecting = false
P[148] = function (up)
    if SphinxDetectedDisconnecting then
        return
    end
    SphinxDetectedDisconnecting = true
    local Lib = up[0].v
    task.spawn(
        function ()
            for i = 3,
            1,
            -1 do
                pcall(function ()
                    Lib:Notify({Title = "DETECTED", Content = "Disconnecting in " .. i, Duration = 1})
                end)
                task.wait(1)
            end
            pcall(function ()
                LocalPlayer:Kick("DETECTED")
            end)
        end
    )
    return
end
P[149] = function (up, a0, a1, a2, a3)
    local R = {}
    local top = -1
    local _args, _res, _n
    local c1
    c1 = {v = a1}
    R[0] = a0
    R[2] = a2
    R[3] = a3
    local pc = 0
    while true do
        if pc == 0 then
            R[5] = R[0]
            R[6] = "Show"
            R[4] = R[5] ~= R[6]
            if R[4] then
                pc = 9
            else
                pc = 5
            end
        elseif pc == 5 then
            R[5] = R[3]
            R[6] = nil
            R[4] = R[5] ~= R[6]
            pc = 9
        elseif pc == 9 then
            if R[4] then
                pc = 14
            else
                pc = 10
            end
        elseif pc == 10 then
            R[5] = c1.v
            R[6] = nil
            R[4] = R[5] == R[6]
            pc = 14
        elseif pc == 14 then
            if R[4] then
                pc = 19
            else
                pc = 15
            end
        elseif pc == 15 then
            R[6] = up[0].v
            R[5] = R[6].trainPops
            R[4] = not R[5]
            pc = 19
        elseif pc == 19 then
            if not R[4] then
                pc = 21
            else
                pc = 20
            end
        elseif pc == 20 then
            return
        elseif pc == 21 then
            R[5] = task
            R[4] = R[5].delay
            R[8] = up[1].v
            R[7] = R[8].popDelay
            R[8] = 1
            R[6] = R[7][R[8]]
            R[9] = math
            R[8] = R[9].random
            R[8] = R[8]()
            R[12] = up[1].v
            R[11] = R[12].popDelay
            R[12] = 2
            R[10] = R[11][R[12]]
            R[13] = up[1].v
            R[12] = R[13].popDelay
            R[13] = 1
            R[11] = R[12][R[13]]
            R[9] = R[10] - R[11]
            R[7] = R[8] * R[9]
            R[5] = R[6] + R[7]
            R[6] = function (...)
                return P[150]({[0] = up[0], [1] = up[2], [2] = c1}, ...)
            end
            R[4](R[5], R[6])
            return
        else
            break
        end
    end
end
P[150] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[1] = up[0].v
            R[0] = R[1].stop
            if R[0] then
                pc = 6
            else
                pc = 3
            end
        elseif pc == 3 then
            R[2] = up[0].v
            R[1] = R[2].trainPops
            R[0] = not R[1]
            pc = 6
        elseif pc == 6 then
            if not R[0] then
                pc = 8
            else
                pc = 7
            end
        elseif pc == 7 then
            return
        elseif pc == 8 then
            R[1] = up[1].v
            R[0] = R[1].TrainPop
            R[1] = R[0];
            R[0] = R[0].FireServer
            R[2] = up[2].v
            R[0](R[1], R[2])
            R[0] = up[0].v
            R[1] = R[0].pops
            R[2] = 1
            R[1] = R[1] + R[2]
            R[0].pops = R[1]
            return
        else
            break
        end
    end
end
P[151] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    R[0] = up[0].v
    R[1] = R[0].token
    R[2] = ResetTeleport.Active and 0 or 1
    R[1] = R[1] + R[2]
    R[0].token = R[1]
    R[0] = nil
    up[1].v = R[0]
    return
end
P[152] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    while true do
        if pc == 0 then
            R[0] = up[0].v
            R[0]()
            R[0] = true
            R[1] = up[1].v
            R[1].stop = R[0]
            R[0] = false
            up[2].v = R[0]
            R[0] = pairs
            R[1] = up[3].v
            R[0], R[1], R[2] = R[0](R[1])
            pc = 16
        elseif pc == 13 then
            R[5] = R[4]
            R[6] = R[5];
            R[5] = R[5].Disconnect
            R[5](R[6])
            pc = 16
        elseif pc == 16 then
            R[3], R[4] = R[0](R[1], R[2])
            if R[3] ~= nil then
                R[2] = R[3];
                pc = 13
            else
                pc = 18
            end
        elseif pc == 18 then
            R[0] = up[4].v
            R[1] = false
            R[0](R[1])
            R[0] = pcall
            R[1] = function (...)
                return P[153]({[0] = up[5]}, ...)
            end
            R[0](R[1])
            R[0] = nil
            R[1] = up[6].v
            R[1].Sphinx_ChopEgg = R[0]
            return
        else
            break
        end
    end
end
P[153] = function (up)
    local R = {}
    local top = -1
    local _args, _res, _n
    local pc = 0
    R[0] = up[0].v
    R[1] = R[0];
    R[0] = R[0].Destroy
    R[0](R[1])
    return
end
pcall(function ()
    local g = getgenv()
    local oldKey = "AK" .. "kiwi_ChopEgg"
    if g and g[oldKey] and g[oldKey].unload then
        g[oldKey].unload()
    end
end)
P[0](nil)
