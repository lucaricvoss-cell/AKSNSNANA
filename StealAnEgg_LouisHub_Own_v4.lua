--[[
    Louis Hub - Steal An Egg (script sendiri v4)
    Bahan dari dump Chilli:
    - Remote: ReplicatedStorage.Packages.Networking, anak bernama
      literal "RE/..." (RemoteEvent) dan "RF/..." (RemoteFunction)
    - Modul game: Client.EggState, Data.Assets, Shared.Save,
      Shared.Modules.Mutations, Shared.Util.AreaEggCycle,
      Client.PlotState, Data.Bases, Data.Treadmills, Data.Trails,
      Data.Areas, Shared.Util.EggRecords
    - Telur field: EggState.ReadFieldEggs().Records
    - Telur sendiri: EggState.ReadOwnerEggs(UserId) + Save.EggInventory
    - Ambil telur: EggState.CarryFieldEgg(uid, "AreaId:NestId")
    - Place: RF/EggWorld/AskPlaceEgg {Uid=, LocalCFrame=}
    - Hatch: RF/EggWorld/AskHatch lalu AskFinishHatch
    - Sell: RE/PetSatchel/SellSelection {Eggs={...}, Assets={...}}
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local environment = (type(getgenv) == "function" and getgenv()) or _G

if type(environment.LouisHubSAECleanup) == "function" then
    pcall(environment.LouisHubSAECleanup)
end

local CONFIG_PATH = "LouisHubSAE_Config.json"
local LOG_PATH = "LouisHubSAE.log"
local DUMP_PATH = "LouisHubSAE_Dump.txt"

local State = {
    alive = true,
    status = "Loading...",
    carrying = false,
    carryUid = nil,
    stealing = false,
    placing = false,
    stolen = 0,
    placed = 0,
    hatched = 0,
    sold = 0,
    connections = {},
    skip = {},
    badPlace = {},
}

local function connect(signal, fn)
    local conn = signal:Connect(fn)
    table.insert(State.connections, conn)
    return conn
end

local logLines = {}
local function logLine(text)
    local line = os.date("%H:%M:%S") .. " " .. tostring(text)
    table.insert(logLines, line)
    if #logLines > 200 then table.remove(logLines, 1) end
    if type(writefile) == "function" then
        pcall(writefile, LOG_PATH, table.concat(logLines, "\n"))
    end
end

local function setStatus(text)
    if State.status ~= text then
        State.status = text
        logLine(text)
    end
end

-- ============================================================
-- Config
-- ============================================================
local CFG = {
    steal = false, minSteal = 0, minRarity = "Any", areas = {},
    order = "Best Value", moveMode = "Smooth", tweenSpeed = 45,
    stealIndex = false,
    place = false, placeOrder = "Highest Value",
    minPlace = 0, maxPlace = 0,
    hatch = false, minHatch = 0, maxHatch = 0, equipBest = false,
    sellEggs = false, maxSellEgg = 0,
    sellPets = false, maxSellPet = 0, keepMutated = true,
    claimMoney = false, claimIndex = false,
    upBase = false, upTread = false, buyTrail = false,
    treadmill = false, adminTread = false,
    speedOn = false, speed = 16, jumpOn = false, jump = 50,
    fly = false, flySpeed = 50, noclip = false, antiAfk = false,
    eggEsp = false, espMin = 0, playerEsp = false, guardEsp = false,
    stealRarities = {}, specificEggs = "", minScale = 1,
    skipGuarded = false, guardDist = 35, antiGuard = false,
    dropSafe = false, stealHeld = false, instantSteal = false,
    placeRule = "Always", placeRarities = {},
    hatchMinRarity = "Any",
    sellEggRarities = {}, sellPetRarities = {},
    keepMutatedEggs = true, blacklistSell = "", keepBestPets = 0,
    fav = false, favRule = "Match All", favMinRarity = "Off",
    favMinValue = 0, favMutated = false, favSpecies = "",
    favEquipped = false, unfavEquipped = false,
    fuse = false, fusePriority = "Lowest Rarity First",
    fuseMaxRarity = "Mythic", fuseSpecies = "",
    fuseSkipMutated = true, fuseEject = true,
    fuseUseHighest = false,
    mutate = false, mutateList = {}, mutateMinRarity = "Any",
    mutateMinValue = 0, mutateSpecies = "",
    claimAdvent = false, claimChristmas = false,
    blackMarket = false, bmMaxHours = 0, bmReroll = false,
    bmQty = 5, tradePearls = false,
    star = false, capture = false, capTake = true,
    capHeight = 45, minigame = false, banjo = false,
    butterflyTrade = false, butterflyCraft = false,
    boostOn = false, boost = 350, infJump = false,
    antiRag = false, antiTrap = false, instantPrompts = false,
    hitMode = "Off", hitAura = false, chaseSpeed = 120,
    espOwn = false, espOther = false, espMinRarity = "Any",
    espDistance = 1200, espShowValue = true,
    espShowRarity = true, espShowMutation = true,
    webhookUrl = "", webhookPing = false, webhookMin = 0,
    hopMode = "Least Players", autoHop = false, hopDelay = 20,
    autoRejoin = false,
    optimizer = false, hideGameUi = false, disable3d = false,
    showFps = true, joinJobId = "", lang = "Indonesia",
    fpsCap = 0, espFixed = false, capKeep = 60,
    predSort = "Value", webhookMinRarity = "Any",
    placeSpecific = "", hatchSpecific = "",
    mutatePriority = "Highest Value",
    autoLoad = false, scriptUrl = "",
    butterflyCatch = false, catchMode = "Nearest",
    wispQuest = false, lab = false,
}

do
    local ok, decoded = pcall(function()
        if type(isfile) == "function" and type(readfile) == "function"
            and isfile(CONFIG_PATH) then
            return HttpService:JSONDecode(readfile(CONFIG_PATH))
        end
        return nil
    end)
    if ok and type(decoded) == "table" then
        for key, value in pairs(decoded) do
            if CFG[key] ~= nil and type(value) == type(CFG[key]) then
                CFG[key] = value
            end
        end
    end
end
CFG.claimAdvent, CFG.claimChristmas = false, false

local saveQueued = false
local function saveConfig()
    if saveQueued then return end
    saveQueued = true
    task.delay(1, function()
        saveQueued = false
        if type(writefile) == "function" then
            local ok, encoded = pcall(function()
                return HttpService:JSONEncode(CFG)
            end)
            if ok then pcall(writefile, CONFIG_PATH, encoded) end
        end
    end)
end

-- ============================================================
-- Remote + modul game
-- ============================================================
local Networking = nil
do
    local deadline = os.clock() + 30
    while os.clock() < deadline and not Networking do
        local packages = ReplicatedStorage:FindFirstChild("Packages")
        Networking = packages and packages:FindFirstChild("Networking")
        if not Networking then task.wait(0.25) end
    end
end

local function remoteCount()
    if not Networking then return 0 end
    return #Networking:GetChildren()
end

local function fireRemote(path, ...)
    if not Networking then return false end
    local remote = Networking:FindFirstChild(path)
    if not remote then return false end
    local args = { ... }
    return pcall(function()
        remote:FireServer(table.unpack(args))
    end)
end

local function invokeRemote(path, ...)
    if not Networking then return false, "no networking" end
    local remote = Networking:FindFirstChild(path)
    if not remote then return false, "remote missing: " .. path end
    local args = table.pack(...)
    local result = nil
    local thread = coroutine.running()
    local yielded = false
    local function finish(packed)
        if result then return end
        result = packed
        if yielded then
            yielded = false
            task.spawn(thread)
        end
    end
    task.spawn(function()
        finish(table.pack(pcall(function()
            return remote:InvokeServer(table.unpack(args, 1, args.n))
        end)))
    end)
    task.delay(12, function()
        finish({ false, "timeout", n = 2 })
    end)
    if not result then
        yielded = true
        coroutine.yield()
    end
    return table.unpack(result, 1, result.n or #result)
end

local MODULE_PATHS = {
    Egg = "Client.EggState",
    Assets = "Data.Assets",
    Mut = "Shared.Modules.Mutations",
    Save = "Shared.Save",
    Cycle = "Shared.Util.AreaEggCycle",
    Wall = "Client.AreaEggResetWall",
    Plot = "Client.PlotState",
    Rec = "Shared.Util.EggRecords",
    Bases = "Data.Bases",
    Tread = "Data.Treadmills",
    Trails = "Data.Trails",
    Areas = "Data.Areas",
    Items = "Data.Items",
    Ragdoll = "Shared.Modules.Ragdoll",
    BlackMarketData = "Data.BlackMarket",
}

local moduleCache = {}
local function gameModule(name)
    if moduleCache[name] ~= nil then
        return moduleCache[name] or nil
    end
    local path = MODULE_PATHS[name]
    local node = ReplicatedStorage
    if path then
        for part in path:gmatch("[^%.]+") do
            node = node and node:FindFirstChild(part)
        end
    end
    local loaded = nil
    if node then
        local ok, result = pcall(require, node)
        if ok and type(result) == "table" then loaded = result end
    end
    moduleCache[name] = loaded or false
    return loaded
end

local function moduleCall(name, fnName, ...)
    local mod = gameModule(name)
    if not mod or type(mod[fnName]) ~= "function" then return nil end
    local ok, a, b = pcall(mod[fnName], ...)
    if ok then return a, b end
    return nil
end

-- ============================================================
-- Helper nilai / rarity / mutation
-- ============================================================
local RARITIES = {
    "Common", "Uncommon", "Rare", "Epic", "Legendary",
    "Mythic", "Cosmic", "Secret", "Eternal", "Divine",
}
local RARITY_INDEX = {}
for i, name in ipairs(RARITIES) do RARITY_INDEX[name] = i end

local AREAS = {
    "Forest", "Desert", "Snow", "Lake", "Jungle", "Volcano",
    "Prehistoric", "Stormlands", "Cosmic", "Abyss Ocean",
    "Cherry Blossom", "Light Dark", "Titan Temple",
    "Enchanted Forest", "Alien", "Tundra",
}

local function fmtValue(value)
    value = tonumber(value) or 0
    local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp" }
    local tier = 1
    while math.abs(value) >= 1000 and tier < #suffixes do
        value = value / 1000
        tier = tier + 1
    end
    if tier == 1 then
        return tostring(math.floor(value))
    end
    local text = value < 10 and string.format("%.2f", value)
        or value < 100 and string.format("%.1f", value)
        or string.format("%.0f", value)
    return text .. suffixes[tier]
end

local function parseValue(text)
    if type(text) == "number" then return text end
    text = tostring(text or ""):lower():gsub("[%s,]", "")
    local number, suffix = text:match("^([%d%.]+)(%a*)$")
    number = tonumber(number)
    if not number then return 0 end
    local mult = {
        [""] = 1, k = 1e3, m = 1e6, b = 1e9, t = 1e12,
        qa = 1e15, qi = 1e18, sx = 1e21, sp = 1e24,
    }
    return number * (mult[suffix] or 0)
end

local function assetInfo(category)
    local assets = gameModule("Assets")
    if assets and type(assets.Directory) == "table" then
        return assets.Directory[category]
    end
    return nil
end

local function rarityName(category)
    local info = assetInfo(category)
    local rarity = info and info.Rarity
    if type(rarity) == "table" then
        return tostring(rarity.DisplayName or rarity._id or "Common")
    end
    return "Common"
end

local function rarityColor(category)
    local info = assetInfo(category)
    local rarity = info and info.Rarity
    if type(rarity) == "table" and typeof(rarity.Color) == "Color3" then
        return rarity.Color
    end
    return Color3.fromRGB(220, 220, 220)
end

local function mutationList(record)
    local list, seen = {}, {}
    local function add(value)
        if type(value) == "string" and value ~= ""
            and value ~= "Normal" and value ~= "None"
            and not seen[value] then
            seen[value] = true
            table.insert(list, value)
        end
    end
    add(record.BaseMutation)
    if type(record.Mutations) == "table" then
        for key, value in pairs(record.Mutations) do
            if type(key) == "string" and value == true then
                add(key)
            else
                add(value)
            end
        end
    end
    return list
end

-- Rumus value dari dump: EarningRate * scaleFactor * mutationMult
local function valueOf(category, scale, mutations)
    local info = assetInfo(category)
    if not info then return 0 end
    scale = tonumber(scale) or 1
    local factor
    if scale > 5 then
        factor = (scale / 5) ^ 1.2 * 19.637875755794113
    else
        factor = scale ^ 1.85
    end
    local mult = 1
    local mut = gameModule("Mut")
    if mut and type(mut.EarningsFor) == "function" then
        local ok, result = pcall(mut.EarningsFor, mutations or {})
        if ok and tonumber(result) then mult = tonumber(result) end
    end
    return (tonumber(info.EarningRate) or 0) * factor * mult
end

local function normalize(record, uid)
    if type(record) ~= "table" then return nil end
    local category = record.AssetCategory or record.Category
    if not category then return nil end
    local mutations = mutationList(record)
    local scale = tonumber(record.AssetScale or record.Scale) or 1
    local info = assetInfo(category)
    local slot = nil
    if type(record.AreaId) == "string" and type(record.NestId) == "string" then
        slot = record.AreaId .. ":" .. record.NestId
    elseif type(uid) == "string" then
        slot = uid:match("_([%w ]+:Slot_%d+)$")
    end
    return {
        uid = uid or record.Uid,
        cat = category,
        name = (info and info.DisplayName) or tostring(category),
        rarity = rarityName(category),
        rarityIdx = RARITY_INDEX[rarityName(category)] or 0,
        value = valueOf(category, scale, mutations),
        scale = scale,
        mutations = mutations,
        weight = tonumber(moduleCall(
            "Rec", "WeightKgForScale", category, scale)) or 0,
        area = record.AreaId,
        state = record.State,
        slot = slot,
        pos = typeof(record.BottomCFrame) == "CFrame"
            and record.BottomCFrame.Position or nil,
        record = record,
    }
end


-- ============================================================
-- Data game (cache pendek, loop tidak per-frame)
-- ============================================================
local saveCache, saveCacheAt = nil, 0
local function saveData()
    if os.clock() - saveCacheAt < 1 and saveCache then
        return saveCache
    end
    local save = gameModule("Save")
    local data = nil
    if save and type(save.Peek) == "function" then
        local ok, result = pcall(save.Peek)
        if ok and type(result) == "table" then data = result end
    end
    saveCache, saveCacheAt = data, os.clock()
    return data
end

local fieldCache, fieldCacheAt = {}, 0
local function fieldRecords(force)
    if not force and os.clock() - fieldCacheAt < 0.8 then
        return fieldCache
    end
    local records = {}
    local egg = gameModule("Egg")
    if egg and type(egg.ReadFieldEggs) == "function" then
        local ok, result = pcall(egg.ReadFieldEggs)
        if ok and type(result) == "table"
            and type(result.Records) == "table" then
            records = result.Records
        end
    end
    if next(records) == nil then
        local ok, result = invokeRemote("RF/EggWorld/AskFieldEggSnapshot")
        if ok and type(result) == "table" then
            if type(result.Records) == "table" then
                records = result.Records
            elseif result.Uid or next(result) ~= nil then
                records = result
            end
        end
    end
    fieldCache, fieldCacheAt = records, os.clock()
    return records
end

local function ownerEggs()
    local eggs = {}
    local egg = gameModule("Egg")
    if egg and type(egg.ReadOwnerEggs) == "function" then
        local ok, result = pcall(egg.ReadOwnerEggs, player.UserId)
        if ok and type(result) == "table" then eggs = result end
    end
    local save = saveData()
    if save and type(save.EggInventory) == "table" then
        local merged = nil
        for uid, record in pairs(save.EggInventory) do
            if eggs[uid] == nil and type(record) == "table" then
                merged = merged or table.clone(eggs)
                merged[uid] = record
            end
        end
        if merged then eggs = merged end
    end
    return eggs
end

local function characterParts()
    local character = player.Character
    if not character then return nil, nil, nil end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    return character, humanoid, root
end

local function isRagdoll()
    local ends = tonumber(player:GetAttribute("RagdollEndTime")) or 0
    return ends > os.time()
end

local function isNight()
    local result = moduleCall("Cycle", "IsNightPhase", os.time())
    if result == true then return true end
    local sealed = moduleCall("Wall", "IsSealed")
    return sealed == true
end

local function resetIn()
    local nextReset = moduleCall("Cycle", "NextResetTime", os.time())
    if tonumber(nextReset) then
        return math.max(0, tonumber(nextReset) - os.time())
    end
    return nil
end

local function worldPath(...)
    local node = workspace:FindFirstChild("World")
        or workspace:FindFirstChild("__OBJECTS")
    for _, name in ipairs({ ... }) do
        node = node and node:FindFirstChild(name)
    end
    return node
end

local function separationPos()
    local line = worldPath("Areas", "SeparationLine")
    if line and line:IsA("BasePart") then return line.Position end
    return Vector3.new(552.2, 67.67, 0)
end

local function basePoint()
    local portal = worldPath(
        "Machines", "RiftMachine", "Rift", "Meshes/VoidPortal_Cube.003")
    if portal and portal:IsA("BasePart") then
        return portal.CFrame:PointToWorldSpace(
            Vector3.new(-26.776, 1.75, 18.665))
    end
    return Vector3.new(528.7, 70.57, -364.11)
end

local function plotInfo()
    local plot = moduleCall("Plot", "ResolvePlot")
    if type(plot) == "table" and plot.PlotFolder then return plot end
    return nil
end

local function penPoint()
    local renders = workspace:FindFirstChild("PlacedEggRenders")
    local sum, count = Vector3.zero, 0
    if renders then
        for _, model in ipairs(renders:GetChildren()) do
            if model:IsA("Model")
                and model.Name:sub(1, #tostring(player.UserId) + 1)
                    == player.UserId .. "_" then
                sum = sum + model:GetPivot().Position
                count = count + 1
            end
        end
    end
    if count > 0 then return sum / count end
    local plot = plotInfo()
    if plot and plot.PetArea and plot.PetArea:IsA("BasePart") then
        return plot.PetArea.Position
    end
    if plot and plot.CenterPoint and plot.CenterPoint:IsA("BasePart") then
        return plot.CenterPoint.Position
    end
    return basePoint()
end


local MUTATION_NAMES = {
    "Boss", "Scrambled", "Nitro", "Enchanted", "Spectral",
    "Abducted", "Dark Matter", "Thunderous", "Blacklisted",
    "Copper", "Great Bloom", "Maple", "Arctic", "Frostbite",
    "Aurora", "Wanted", "Candy Crystal", "Jolly",
}

local function parseNameSet(text)
    local set = {}
    for part in tostring(text or ""):gmatch("[^,]+") do
        local name = part:match("^%s*(.-)%s*$"):lower()
        if name ~= "" then set[name] = true end
    end
    return set
end

local function nameMatches(set, egg)
    if not next(set) then return true end
    return set[tostring(egg.name):lower()] == true
        or set[tostring(egg.cat):lower()] == true
end

local function raritySet(list)
    if type(list) ~= "table" or #list == 0 then return nil end
    local set = {}
    for _, name in ipairs(list) do set[name] = true end
    return set
end

local guardCache, guardCacheAt = {}, 0
local function guardPositions()
    if os.clock() - guardCacheAt < 2 then return guardCache end
    local list = {}
    local guardAreas = worldPath("Areas", "GuardAreas")
    if guardAreas then
        for _, area in ipairs(guardAreas:GetChildren()) do
            local guard = area:FindFirstChild("Guard")
            if guard then
                local ok, pivot = pcall(function()
                    return guard:GetPivot()
                end)
                if ok and pivot then
                    table.insert(list, pivot.Position)
                end
            end
        end
    end
    guardCache, guardCacheAt = list, os.clock()
    return list
end

local function nearestGuardDist(pos)
    local best = math.huge
    for _, guardPos in ipairs(guardPositions()) do
        local dist = (guardPos - pos).Magnitude
        if dist < best then best = dist end
    end
    return best
end

local function dropCarried()
    local egg = gameModule("Egg")
    if egg and type(egg.DropFieldEgg) == "function" then
        pcall(egg.DropFieldEgg, "PlayerRequest")
    end
end

local function findTool(keywords)
    local containers = { player.Character,
        player:FindFirstChildOfClass("Backpack") }
    for _, container in ipairs(containers) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") then
                    local name = tool.Name:lower()
                    for _, keyword in ipairs(keywords) do
                        if name:find(keyword:lower(), 1, true) then
                            return tool
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function equipTool(tool)
    local character, humanoid = characterParts()
    if not humanoid or not tool then return false end
    if tool.Parent == character then return true end
    local ok = pcall(function() humanoid:EquipTool(tool) end)
    task.wait(0.25)
    return ok and tool.Parent == character
end

-- Carry state dari signal modul EggState
task.spawn(function()
    local deadline = os.clock() + 20
    while os.clock() < deadline and State.alive do
        local egg = gameModule("Egg")
        if egg and egg.CarryChanged then
            connect(egg.CarryChanged, function(info)
                if type(info) == "table" then
                    State.carrying = info.IsCarrying == true
                    State.carryUid = info.Uid
                end
            end)
            break
        end
        task.wait(0.5)
    end
end)

if Networking then
    local verdict = Networking:FindFirstChild(
        "RE/EggWorld/FieldEggRedeemVerdict")
    if verdict then
        connect(verdict.OnClientEvent, function(info)
            State.stolen = State.stolen + 1
            local name = "Egg"
            if type(info) == "table" then
                local cat = info.AssetCategory or info.Category
                local asset = cat and assetInfo(cat)
                name = info.DisplayName
                    or (asset and asset.DisplayName) or name
            end
            setStatus("Stolen: " .. tostring(name)
                .. " (total " .. State.stolen .. ")")
            if State.webhook then
                task.spawn(State.webhook, name, info)
            end
        end)
    end
end

-- ============================================================
-- Mover: Walk (MoveTo) / Tween (CFrame)
-- ============================================================
local function setNoclip(enabled)
    local character = player.Character
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide ~= not enabled then
            part.CanCollide = not enabled
        end
    end
end

local function moveWalk(target, aliveFn)
    local character, humanoid, root = characterParts()
    if not humanoid or not root then return false end
    local baseSpeed = CFG.speedOn and CFG.speed
        or math.max(humanoid.WalkSpeed, 16)
    local lastMoveTo, stuckSince, bestDist = 0, os.clock(), math.huge
    local arrived = false
    while State.alive and aliveFn() do
        character, humanoid, root = characterParts()
        if not humanoid or not root or humanoid.Health <= 0 then
            break
        end
        local flat = Vector3.new(
            target.X - root.Position.X, 0, target.Z - root.Position.Z)
        local dist = flat.Magnitude
        if dist <= 2.5 and root.Position.Y - target.Y < 5 then
            arrived = true
            break
        end
        if dist < bestDist - 2 then
            bestDist = dist
            stuckSince = os.clock()
        elseif os.clock() - stuckSince > 2.5 then
            humanoid.Jump = true
            stuckSince = os.clock()
        end
        local speed = math.max(
            math.min(baseSpeed * 1.14, dist / 0.1), 16)
        if CFG.antiGuard and State.carrying
            and nearestGuardDist(root.Position) < CFG.guardDist then
            speed = math.max(speed, 60)
            humanoid.Jump = true
        end
        humanoid.WalkSpeed = speed
        if os.clock() - lastMoveTo > 0.25 then
            lastMoveTo = os.clock()
            humanoid:MoveTo(Vector3.new(
                target.X, root.Position.Y, target.Z))
        end
        if dist > 0.1 then
            root.AssemblyLinearVelocity = flat.Unit * speed
                + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
        end
        RunService.Heartbeat:Wait()
    end
    local _, hum, rt = characterParts()
    if hum then
        hum.WalkSpeed = CFG.speedOn and CFG.speed or baseSpeed
        if rt then hum:MoveTo(rt.Position) end
    end
    if rt and arrived then
        rt.AssemblyLinearVelocity = Vector3.new(
            0, rt.AssemblyLinearVelocity.Y, 0)
    end
    return arrived
end

-- Smooth: gerak pakai velocity fisika, bukan CFrame.
-- Server lihat gerakan konsisten (posisi + velocity nyambung),
-- jadi jauh lebih jarang di-rubber-band / ditolak "trusted".
local function moveSmooth(target, aliveFn)
    local _, humanoid, root = characterParts()
    if not humanoid or not root then return false end
    local legit = State.legitSpeed or humanoid.WalkSpeed or 16
    local cap = math.clamp(
        math.max(CFG.tweenSpeed, legit), 20, 75)
    if State.carrying then
        cap = math.min(cap, math.max(45, math.min(legit, 65)))
    end
    local ping = 0.08
    pcall(function() ping = player:GetNetworkPing() end)
    if ping > 0.3 then
        cap = cap * 0.7
    elseif ping > 0.18 then
        cap = cap * 0.85
    end
    local baseSpeed = CFG.speedOn and CFG.speed or legit
    local startDist = (target - root.Position).Magnitude
    local deadline = os.clock()
        + math.min(30, startDist / math.max(cap, 1) + 8)
    local bestDist, stuckSince = math.huge, os.clock()
    local arrived = false
    humanoid.AutoRotate = true
    while State.alive and aliveFn() and os.clock() < deadline do
        _, humanoid, root = characterParts()
        if not humanoid or not root or humanoid.Health <= 0 then
            break
        end
        local flat = Vector3.new(
            target.X - root.Position.X, 0,
            target.Z - root.Position.Z)
        local dist = flat.Magnitude
        local yDiff = target.Y - root.Position.Y
        if dist <= 3 and math.abs(yDiff) < 7 then
            arrived = true
            break
        end
        if dist < bestDist - 1.5 then
            bestDist = dist
            stuckSince = os.clock()
        elseif os.clock() - stuckSince > 3.5 then
            break -- nyangkut, abort biar nggak loop selamanya
        elseif os.clock() - stuckSince > 1.2 then
            humanoid.Jump = true
        end
        -- ease-out dekat target, ramp halus jauh
        local want = math.min(cap, math.max(16, dist * 1.4))
        if CFG.antiGuard and State.carrying
            and nearestGuardDist(root.Position) < CFG.guardDist then
            want = math.max(want, 55)
            humanoid.Jump = true
        end
        local dt = math.min(RunService.Heartbeat:Wait(), 0.05)
        local dir = dist > 0.1 and flat.Unit or Vector3.zero
        local vel = root.AssemblyLinearVelocity
        local flatVel = Vector3.new(vel.X, 0, vel.Z)
        -- akselerasi halus, bukan velocity diganti mendadak
        local alpha = 1 - math.exp(-7 * dt)
        local newFlat = flatVel:Lerp(dir * want, alpha)
        local vy = vel.Y
        if yDiff > 4 and dist < 14 and vy < 18 then
            vy = 26 -- naik ke nest/platform
            humanoid.Jump = true
        end
        humanoid.WalkSpeed = want
        humanoid:Move(dir, false)
        root.AssemblyLinearVelocity = Vector3.new(
            newFlat.X, vy, newFlat.Z)
    end
    local _, hum, rt = characterParts()
    if hum then
        hum.WalkSpeed = baseSpeed
        hum:Move(Vector3.zero, false)
    end
    if rt and arrived then
        local vel = rt.AssemblyLinearVelocity
        rt.AssemblyLinearVelocity = Vector3.new(0, vel.Y, 0)
    end
    return arrived
end

-- Tween lama diperbaiki: velocity ikut arah gerak (dulu di-nol-kan,
-- itu yang bikin server curiga), step dibatasi, ada watchdog
-- rubber-band + timeout, jadi nggak muter di tempat selamanya.
local function moveTween(target, aliveFn)
    local _, humanoid, root = characterParts()
    if not humanoid or not root then return false end
    local cap = math.clamp(CFG.tweenSpeed, 20, 70)
    local startDist = (target - root.Position).Magnitude
    local deadline = os.clock()
        + math.min(30, startDist / math.max(cap, 1) + 8)
    local bestDist, snaps, started = math.huge, 0, os.clock()
    local arrived = false
    while State.alive and aliveFn() and os.clock() < deadline do
        _, humanoid, root = characterParts()
        if not humanoid or not root or humanoid.Health <= 0 then
            break
        end
        setNoclip(true)
        local delta = target - root.Position
        local dist = delta.Magnitude
        if dist <= 3.5 then
            arrived = true
            break
        end
        if dist < bestDist then
            bestDist = dist
        elseif dist > bestDist + 14 then
            -- ke-snap balik server (rubber-band)
            snaps = snaps + 1
            bestDist = dist
            if snaps >= 2 then break end
        end
        local dt = math.min(RunService.Heartbeat:Wait(), 1 / 20)
        local ramp = math.min(1, (os.clock() - started) / 0.4)
        local ease = math.clamp(dist / 14, 0.35, 1)
        local speed = cap * math.max(ramp, 0.3) * ease
        local step = math.min(dist, speed * dt, 2.2)
        local dir = delta.Unit
        local look = Vector3.new(dir.X, 0, dir.Z)
        local rot = root.CFrame - root.Position
        if look.Magnitude > 0.1 then
            rot = CFrame.lookAt(Vector3.zero, look)
        end
        root.CFrame = CFrame.new(root.Position + dir * step) * rot
        root.AssemblyLinearVelocity = dir * speed
        root.AssemblyAngularVelocity = Vector3.zero
    end
    if not CFG.noclip then setNoclip(false) end
    if arrived then
        -- pastikan nggak ke-snap balik sebelum pickup
        task.wait(0.15)
        local _, _, rt = characterParts()
        if rt and (target - rt.Position).Magnitude > 9 then
            return false
        end
        if rt then
            rt.AssemblyLinearVelocity = Vector3.new(
                0, rt.AssemblyLinearVelocity.Y, 0)
        end
        return true
    end
    if snaps >= 2 and aliveFn() then
        setStatus("Tween di-rubber-band server, fallback Smooth")
        return moveSmooth(target, aliveFn)
    end
    return false
end

local function moveTo(target, aliveFn)
    aliveFn = aliveFn or function() return true end
    if CFG.moveMode == "Tween" then
        return moveTween(target, aliveFn)
    elseif CFG.moveMode == "Smooth" then
        return moveSmooth(target, aliveFn)
    end
    return moveWalk(target, aliveFn)
end

-- ============================================================
-- Auto Steal
-- ============================================================
local indexMissingCache, indexMissingAt = {}, 0
local function indexMissing()
    if os.clock() - indexMissingAt < 30 then
        return indexMissingCache
    end
    local missing = {}
    local save = saveData()
    local index = save and type(save.Index) == "table" and save.Index or {}
    local owned = {}
    if save then
        for _, key in ipairs({ "Inventory", "EggInventory" }) do
            if type(save[key]) == "table" then
                for _, record in pairs(save[key]) do
                    if type(record) == "table" then
                        local cat = record.Category or record.AssetCategory
                        if cat then owned[cat] = true end
                    end
                end
            end
        end
    end
    local areas = gameModule("Areas")
    local directory = areas and type(areas.Directory) == "table"
        and areas.Directory or {}
    for _, area in pairs(directory) do
        if type(area) == "table" and type(area.DropTable) == "table" then
            for _, entry in ipairs(area.DropTable) do
                local cat = type(entry) == "table"
                    and (entry[1] or entry.Category) or nil
                if cat and index[cat] ~= true and not owned[cat] then
                    local info = assetInfo(cat)
                    if info and not info.DontRoll then
                        missing[cat] = true
                    end
                end
            end
        end
    end
    indexMissingCache, indexMissingAt = missing, os.clock()
    return missing
end

local function stealCandidates()
    local records = fieldRecords()
    local areaFilter = nil
    if type(CFG.areas) == "table" and #CFG.areas > 0 then
        areaFilter = {}
        for _, area in ipairs(CFG.areas) do areaFilter[area] = true end
    end
    local minRarityIdx = RARITY_INDEX[CFG.minRarity] or 0
    local missing = CFG.stealIndex and indexMissing() or {}
    local rarities = raritySet(CFG.stealRarities)
    local specific = parseNameSet(CFG.specificEggs)
    local _, _, root = characterParts()
    local list = {}
    for uid, record in pairs(records) do
        local heldByOther = type(record) == "table"
            and record.State == "Carried"
            and tonumber(record.CarrierUserId) ~= player.UserId
        if type(record) == "table"
            and (record.State == "Slot" or record.State == "Dropped"
                or record.State == nil
                or (heldByOther and CFG.stealHeld))
            and not State.skip[uid] then
            local realUid = record.Uid or uid
            local firstArea = type(realUid) == "string"
                and realUid:sub(1, 13) == "FirstAreaEgg_"
            local ownFirst = firstArea and realUid:sub(
                1, 13 + #tostring(player.UserId) + 1)
                == "FirstAreaEgg_" .. player.UserId .. "_"
            if not firstArea or ownFirst then
                local egg = normalize(record, realUid)
                if egg and egg.pos then
                    local pass = egg.value >= CFG.minSteal
                        and egg.rarityIdx >= minRarityIdx
                        and egg.scale >= (CFG.minScale or 1)
                        and (not rarities or rarities[egg.rarity])
                        and nameMatches(specific, egg)
                        and (not areaFilter
                            or areaFilter[egg.area] == true)
                        and (not CFG.skipGuarded
                            or nearestGuardDist(egg.pos)
                                > CFG.guardDist)
                    if CFG.stealIndex and missing[egg.cat] then
                        pass = true
                    end
                    if CFG.minigame and (tostring(egg.area)
                        :lower():find("minigame")
                        or tostring(egg.uid):lower()
                            :find("minigame")) then
                        pass = true
                        egg.minigame = true
                    end
                    egg.held = heldByOther
                    egg.carrier = record.CarrierUserId
                    if pass then
                        egg.dist = root and (egg.pos - root.Position).Magnitude
                            or 0
                        table.insert(list, egg)
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.minigame ~= b.minigame then
            return a.minigame == true
        end
        if CFG.order == "Lowest Value" then
            return a.value < b.value
        elseif CFG.order == "Best Mutation" then
            if #a.mutations ~= #b.mutations then
                return #a.mutations > #b.mutations
            end
            return a.value > b.value
        elseif CFG.order == "Nearest" then
            return a.dist < b.dist
        elseif CFG.order == "Biggest" then
            return a.scale > b.scale
        elseif CFG.order == "Best Rarity" then
            if a.rarityIdx ~= b.rarityIdx then
                return a.rarityIdx > b.rarityIdx
            end
            return a.value > b.value
        end
        return a.value > b.value
    end)
    return list
end

local function deliverEgg(aliveFn)
    if CFG.dropSafe then
        setStatus("Dropping egg at safe zone...")
        local line = separationPos()
        moveTo(Vector3.new(line.X - 8, line.Y + 3, line.Z),
            function() return aliveFn() and State.carrying end)
        dropCarried()
        task.wait(0.6)
        return not State.carrying
    end
    setStatus("Delivering egg to base...")
    local target = basePoint() + Vector3.new(0, 3, 0)
    moveTo(target, function()
        return aliveFn() and State.carrying
    end)
    local deadline = os.clock() + 3
    while State.carrying and os.clock() < deadline and aliveFn() do
        task.wait(0.1)
    end
    if State.carrying and aliveFn() then
        moveTo(penPoint() + Vector3.new(0, 3, 0), function()
            return aliveFn() and State.carrying
        end)
        deadline = os.clock() + 3
        while State.carrying and os.clock() < deadline and aliveFn() do
            task.wait(0.1)
        end
    end
    if State.carrying then task.wait(1.5) end
    return not State.carrying
end

local function runSteal(egg)
    State.stealing = true
    local aliveFn = function() return CFG.steal end
    setStatus("Going to " .. egg.name .. " ($" .. fmtValue(egg.value)
        .. "/s, " .. egg.rarity .. ")")
    if CFG.instantSteal then
        local _, _, root = characterParts()
        if root then
            root.CFrame = CFrame.new(egg.pos + Vector3.new(0, 3, 0))
            task.wait(0.35)
        end
    end
    local targetPos = egg.pos
    if egg.held and egg.carrier then
        local carrier = Players:GetPlayerByUserId(
            tonumber(egg.carrier) or 0)
        local carrierRoot = carrier and carrier.Character
            and carrier.Character:FindFirstChild("HumanoidRootPart")
        if carrierRoot then targetPos = carrierRoot.Position end
    end
    local arrived = moveTo(targetPos + Vector3.new(0, 2, 0), aliveFn)
    if arrived and CFG.moveMode ~= "Walk" then
        -- settle: biar posisi trusted server nyusul sebelum pickup
        local ping = 0.08
        pcall(function() ping = player:GetNetworkPing() end)
        task.wait(math.clamp(ping * 1.5, 0.2, 0.8))
    end
    if not arrived or not CFG.steal then
        State.stealing = false
        return
    end
    local eggModule = gameModule("Egg")
    local deadline = os.clock() + 4
    local closerTries = 0
    while CFG.steal and not State.carrying and os.clock() < deadline do
        local record = fieldRecords()[egg.uid]
        if type(record) == "table" and record.State == "Carried"
            and tonumber(record.CarrierUserId) == player.UserId then
            State.carrying = true
            State.carryUid = egg.uid
            break
        end
        if isRagdoll() then
            setStatus("Ragdoll, waiting...")
            task.wait(0.3)
        else
            local ok, result
            if eggModule and type(eggModule.CarryFieldEgg) == "function" then
                ok, result = pcall(
                    eggModule.CarryFieldEgg, egg.uid, egg.slot)
            end
            if ok and result == true then
                State.carrying = true
                State.carryUid = egg.uid
                break
            end
            local message = tostring(result or ""):lower()
            if message:find("full") then
                setStatus("Bag full, place or sell eggs first")
                State.skip[egg.uid] = true
                task.wait(3)
                break
            elseif message:find("closer") then
                closerTries = closerTries + 1
                if closerTries > 2 then break end
                local records = fieldRecords(true)
                local record = records[egg.uid]
                local pos = record
                    and typeof(record.BottomCFrame) == "CFrame"
                    and record.BottomCFrame.Position or egg.pos
                moveTo(pos + Vector3.new(0, 2, 0), aliveFn)
            elseif message:find("trusted")
                or message:find("gameplay area") then
                setStatus("Server rejected carry (" .. message
                    .. "), try Walk mode")
                task.wait(1)
                break
            else
                task.wait(0.25)
            end
        end
    end
    if State.carrying then
        if CFG.instantSteal and not CFG.dropSafe then
            local _, _, root = characterParts()
            if root then
                root.CFrame = CFrame.new(
                    basePoint() + Vector3.new(0, 3, 0))
                task.wait(0.5)
            end
        end
        if State.carrying then deliverEgg(aliveFn) end
    else
        State.skip[egg.uid] = true
        task.delay(20, function() State.skip[egg.uid] = nil end)
    end
    State.stealing = false
end


-- ============================================================
-- Auto Place / Hatch / Sell
-- ============================================================
local function placedAndBag()
    local eggs = ownerEggs()
    local placed, bag = 0, {}
    for uid, record in pairs(eggs) do
        if type(record) == "table" then
            if record.Placement then
                placed = placed + 1
            else
                local egg = normalize(record, uid)
                if egg then table.insert(bag, egg) end
            end
        end
    end
    return placed, bag, eggs
end

local function wearEgg(uid)
    local egg = gameModule("Egg")
    if egg and type(egg.WearEggTool) == "function" then
        local ok, result = pcall(egg.WearEggTool, uid)
        if ok and result == false then
            invokeRemote("RF/EggWorld/AskWearTool", uid)
        end
    else
        invokeRemote("RF/EggWorld/AskWearTool", uid)
    end
    local deadline = os.clock() + 2
    while os.clock() < deadline do
        local character = player.Character
        if character then
            for _, tool in ipairs(character:GetChildren()) do
                if tool:IsA("Tool")
                    and tool:GetAttribute("UID") == uid then
                    return true
                end
            end
        end
        task.wait(0.1)
    end
    return false
end

local function placeSlots(eggs)
    local occupied, baseY = {}, 0
    for _, record in pairs(eggs) do
        if type(record) == "table" and type(record.Placement) == "table"
            and typeof(record.Placement.LocalCFrame) == "CFrame" then
            local pos = record.Placement.LocalCFrame.Position
            table.insert(occupied, pos)
            baseY = pos.Y
        end
    end
    local slots = {}
    for x = -30, 30, 7.5 do
        for z = -30, 30, 7.5 do
            local pos = Vector3.new(x, baseY, z)
            local free = true
            for _, other in ipairs(occupied) do
                if (Vector3.new(pos.X, 0, pos.Z)
                    - Vector3.new(other.X, 0, other.Z)).Magnitude < 4 then
                    free = false
                    break
                end
            end
            if free then table.insert(slots, pos) end
        end
    end
    table.sort(slots, function(a, b)
        return a.Magnitude < b.Magnitude
    end)
    return slots
end

local function runPlace()
    local placed, bag, eggs = placedAndBag()
    local room = 30 - placed
    if room <= 0 then
        setStatus("Pen full (" .. placed .. "/30)")
        return
    end
    if CFG.placeRule == "Night Only" and not isNight() then
        return
    end
    if CFG.placeRule == "Steal Idle" and CFG.steal
        and not isNight() and #stealCandidates() > 0 then
        return
    end
    local placeRarities = raritySet(CFG.placeRarities)
    local placeSpecific = parseNameSet(CFG.placeSpecific)
    local list = {}
    for _, egg in ipairs(bag) do
        if nameMatches(placeSpecific, egg)
            and (not placeRarities or placeRarities[egg.rarity])
            and egg.value >= CFG.minPlace
            and (CFG.maxPlace <= 0 or egg.value <= CFG.maxPlace)
            and (State.badPlace[egg.uid] or 0) < os.clock() then
            table.insert(list, egg)
        end
    end
    if #list == 0 then return end
    table.sort(list, function(a, b)
        if CFG.placeOrder == "Biggest" then return a.scale > b.scale end
        if CFG.placeOrder == "Smallest" then return a.scale < b.scale end
        if CFG.placeOrder == "Lowest Value" then
            return a.value < b.value
        end
        return a.value > b.value
    end)
    State.placing = true
    setStatus("Walking to pen to place eggs...")
    moveTo(penPoint() + Vector3.new(0, 3, 0), function()
        return CFG.place and not State.carrying
    end)
    local slots = placeSlots(eggs)
    local slotIndex, done = 1, 0
    for i = 1, math.min(room, #list) do
        if not CFG.place or State.carrying then break end
        local egg = list[i]
        if wearEgg(egg.uid) then
            local placedOk = false
            for _ = 1, 12 do
                local slot = slots[slotIndex]
                slotIndex = slotIndex + 1
                if not slot then break end
                local ok, result = invokeRemote(
                    "RF/EggWorld/AskPlaceEgg",
                    { Uid = egg.uid, LocalCFrame = CFrame.new(slot) })
                if ok and result ~= false then
                    placedOk = true
                    break
                end
            end
            if placedOk then
                done = done + 1
                State.placed = State.placed + 1
            else
                State.badPlace[egg.uid] = os.clock() + 60
            end
        else
            State.badPlace[egg.uid] = os.clock() + 20
        end
        task.wait(0.25)
    end
    local eggModule = gameModule("Egg")
    if eggModule and type(eggModule.DoffEggTool) == "function" then
        pcall(eggModule.DoffEggTool)
    end
    if done > 0 then
        setStatus("Placed " .. done .. " egg(s)")
    end
    State.placing = false
end

local function runHatch()
    local eggs = ownerEggs()
    local ready = {}
    for uid, record in pairs(eggs) do
        if type(record) == "table" and record.Placement then
            local isReady = moduleCall("Egg", "IsReadyToHatch", uid)
            if isReady == true then
                local egg = normalize(record, uid)
                if egg and nameMatches(
                        parseNameSet(CFG.hatchSpecific), egg)
                    and egg.rarityIdx
                    >= (RARITY_INDEX[CFG.hatchMinRarity] or 0)
                    and egg.value >= CFG.minHatch
                    and (CFG.maxHatch <= 0 or egg.value <= CFG.maxHatch) then
                    table.insert(ready, egg)
                end
            end
        end
    end
    for _, egg in ipairs(ready) do
        if not CFG.hatch then break end
        setStatus("Hatching " .. egg.name .. "...")
        local ok, result = invokeRemote("RF/EggWorld/AskHatch", egg.uid)
        if ok and result ~= false then
            task.wait(0.35)
            invokeRemote("RF/EggWorld/AskFinishHatch", egg.uid)
            State.hatched = State.hatched + 1
            setStatus("Hatched " .. egg.name
                .. " (total " .. State.hatched .. ")")
        end
        task.wait(0.3)
    end
    if #ready > 0 and CFG.equipBest then
        task.spawn(function() equipBest() end)
    end
end

local function sellSelection(eggUids, petUids)
    local total = 0
    local maxCount = math.max(#eggUids, #petUids)
    for start = 1, maxCount, 50 do
        local eggs, pets = {}, {}
        for i = start, math.min(start + 49, #eggUids) do
            table.insert(eggs, eggUids[i])
        end
        for i = start, math.min(start + 49, #petUids) do
            table.insert(pets, petUids[i])
        end
        if #eggs > 0 or #pets > 0 then
            if fireRemote("RE/PetSatchel/SellSelection",
                { Eggs = eggs, Assets = pets }) then
                total = total + #eggs + #pets
            end
            task.wait(0.3)
        end
    end
    State.sold = State.sold + total
    return total
end

local function sellEggsNow()
    if CFG.maxSellEgg <= 0 then
        setStatus("Set Max Egg Value first (0 = off)")
        return 0
    end
    local _, bag = placedAndBag()
    local uids = {}
    local rarities = raritySet(CFG.sellEggRarities)
    local blacklist = parseNameSet(CFG.blacklistSell)
    for _, egg in ipairs(bag) do
        local blacklisted = next(blacklist)
            and nameMatches(blacklist, egg)
        if egg.value <= CFG.maxSellEgg
            and (not rarities or rarities[egg.rarity])
            and not blacklisted
            and egg.uid ~= State.carryUid
            and not (CFG.keepMutatedEggs
                and #egg.mutations > 0) then
            table.insert(uids, egg.uid)
        end
    end
    local total = sellSelection(uids, {})
    setStatus("Sold " .. total .. " egg(s)")
    return total
end

local function sellPetsNow()
    if CFG.maxSellPet <= 0 then
        setStatus("Set Max Pet Value first (0 = off)")
        return 0
    end
    local save = saveData()
    if not save or type(save.Inventory) ~= "table" then return 0 end
    local equipped = type(save.EquippedAssets) == "table"
        and save.EquippedAssets or {}
    local uids = {}
    local rarities = raritySet(CFG.sellPetRarities)
    local blacklist = parseNameSet(CFG.blacklistSell)
    local pets = {}
    for uid, record in pairs(save.Inventory) do
        if type(record) == "table" then
            local pet = normalize(record, uid)
            if pet then
                pet.record = record
                table.insert(pets, pet)
            end
        end
    end
    table.sort(pets, function(a, b)
        if CFG.mutatePriority == "Lowest Value" then
            return a.value < b.value
        elseif CFG.mutatePriority == "Highest Rarity" then
            return a.rarityIdx > b.rarityIdx
        end
        return a.value > b.value
    end)
    local keepSet = {}
    for i = 1, math.min(CFG.keepBestPets or 0, #pets) do
        keepSet[pets[i].uid] = true
    end
    for _, pet in ipairs(pets) do
        local record = pet.record
        local blacklisted = next(blacklist)
            and nameMatches(blacklist, pet)
        if not record.IsFavorite and not record.InFuse
            and not equipped[pet.uid] and not keepSet[pet.uid]
            and not blacklisted
            and (not rarities or rarities[pet.rarity])
            and pet.value <= CFG.maxSellPet
            and not (CFG.keepMutated and #pet.mutations > 0) then
            table.insert(uids, pet.uid)
        end
    end
    local total = sellSelection({}, uids)
    setStatus("Sold " .. total .. " pet(s)")
    return total
end

-- ============================================================
-- Progress: claim / upgrade / trail / equip / treadmill
-- ============================================================
function equipBest()
    for _ = 1, 5 do
        local ok, status = invokeRemote("RF/Haul/FetchWearBestStatus")
        if not ok or not status then break end
        invokeRemote("RF/Haul/WearBest")
        task.wait(1)
    end
end

local function runProgress()
    local save = saveData()
    if not save then return end
    local money = tonumber(save.Money) or 0

    if CFG.claimMoney then
        local ok, summary = invokeRemote(
            "RF/AwayEarnings/FetchSummary")
        if ok and type(summary) == "table"
            and (tonumber(summary.ClaimableAmount) or 0) > 0 then
            invokeRemote("RF/AwayEarnings/AskCollect",
                { Kind = "Claim" })
            setStatus("Claimed money $"
                .. fmtValue(summary.ClaimableAmount))
        end
    end

    if CFG.claimIndex then
        local index = type(save.Index) == "table" and save.Index or {}
        local claimed = type(save.IndexClaimedCategories) == "table"
            and save.IndexClaimedCategories or {}
        for cat, owned in pairs(index) do
            if owned == true and claimed[cat] ~= true then
                invokeRemote("RF/Codex/AskRedeemAll")
                setStatus("Redeemed index rewards")
                break
            end
        end
    end

    if CFG.upBase then
        local bases = gameModule("Bases")
        local level = tonumber(save.BaseUpgradeLevel) or 1
        local nextBase = bases and type(bases.BASES) == "table"
            and bases.BASES[level + 1] or nil
        local maxLevel = moduleCall("Bases", "GetMaxBaseLevel")
        if nextBase and money >= (tonumber(nextBase.Cost) or math.huge)
            and (not maxLevel or level < maxLevel) then
            fireRemote("RE/Homestead/AskBaseTierRaise")
            setStatus("Upgrading base to level " .. (level + 1))
            return
        end
    end

    if CFG.upTread then
        local level = tonumber(save.TreadmillUpgradeLevel) or 0
        local nextTier = moduleCall(
            "Tread", "GetByUpgradeLevel", level + 1)
        if type(nextTier) == "table" and nextTier._id
            and money >= (tonumber(nextTier.Price) or math.huge) then
            invokeRemote("RF/Treadmill/AskTierRaise", nextTier._id)
            setStatus("Upgrading treadmill")
            return
        end
    end

    if CFG.buyTrail then
        local trails = gameModule("Trails")
        local directory = trails and type(trails.Directory) == "table"
            and trails.Directory or {}
        local owned = type(save.TrailInventory) == "table"
            and save.TrailInventory or {}
        local bestId, bestPrice = nil, math.huge
        for key, trail in pairs(directory) do
            if type(trail) == "table" then
                local id = trail._id or key
                local price = tonumber(trail.Price)
                if price and price < bestPrice and price <= money
                    and owned[id] ~= true then
                    bestId, bestPrice = id, price
                end
            end
        end
        if bestId then
            local ok, result = invokeRemote(
                "RF/Trailwear/AskPurchase", bestId)
            if ok and result ~= false then
                setStatus("Bought trail for $" .. fmtValue(bestPrice))
            end
        end
    end

    if CFG.equipBest then
        equipBest()
    end
end

local function treadmillPoint()
    if CFG.adminTread then
        local admin = workspace:FindFirstChild("AdminTreadmill")
        local pad = admin and (admin:FindFirstChild("Pad")
            or admin:FindFirstChildWhichIsA("BasePart", true))
        if pad then return pad.Position + Vector3.new(0, 3, 0) end
        return Vector3.new(540.05, 71.6, -369.7)
    end
    local plot = plotInfo()
    local bottom = plot and plot.PlotFolder
        and plot.PlotFolder:FindFirstChild("TreadmillBottom")
    if bottom and bottom:IsA("BasePart") then
        return Vector3.new(bottom.Position.X, 72, bottom.Position.Z)
    end
    return nil
end


-- ============================================================
-- ESP
-- ============================================================
local espFolder = nil
local eggEspPool = {}
local playerEspPool = {}
local guardHighlights = {}

local function getEspFolder()
    if espFolder and espFolder.Parent then return espFolder end
    espFolder = Instance.new("Folder")
    espFolder.Name = "LouisHubESP"
    espFolder.Parent = workspace
    return espFolder
end

local function makeBillboard(name)
    local gui = Instance.new("BillboardGui")
    gui.Name = name
    gui.Size = CFG.espFixed and UDim2.fromScale(0.12, 0.05)
        or UDim2.fromOffset(180, 44)
    gui.StudsOffset = Vector3.new(0, 3, 0)
    gui.AlwaysOnTop = true
    gui.MaxDistance = CFG.espDistance or 1200
    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0.2
    label.Parent = gui
    gui.Parent = player:WaitForChild("PlayerGui")
    return gui, label
end

local function clearEggEsp()
    for _, item in ipairs(eggEspPool) do
        if item.part then item.part:Destroy() end
        if item.gui then item.gui:Destroy() end
    end
    eggEspPool = {}
end

local function updateEggEsp()
    if not CFG.eggEsp then
        if #eggEspPool > 0 then clearEggEsp() end
        return
    end
    local records = fieldRecords()
    local eggs = {}
    for uid, record in pairs(records) do
        if type(record) == "table"
            and (record.State == "Slot" or record.State == "Dropped") then
            local egg = normalize(record, record.Uid or uid)
            if egg and egg.pos and egg.value >= CFG.espMin
                and egg.rarityIdx
                    >= (RARITY_INDEX[CFG.espMinRarity] or 0) then
                table.insert(eggs, egg)
            end
        end
    end
    table.sort(eggs, function(a, b) return a.value > b.value end)
    local folder = getEspFolder()
    for i = 1, math.max(#eggEspPool, math.min(#eggs, 80)) do
        local egg = eggs[i]
        local item = eggEspPool[i]
        if egg then
            if not item then
                local part = Instance.new("Part")
                part.Name = "EggESP"
                part.Size = Vector3.new(1, 1, 1)
                part.Anchored = true
                part.CanCollide = false
                part.CanQuery = false
                part.Transparency = 1
                part.Parent = folder
                local gui, label = makeBillboard("EggESP")
                gui.Adornee = part
                item = { part = part, gui = gui, label = label }
                eggEspPool[i] = item
            end
            item.part.Position = egg.pos
            item.gui.Enabled = true
            local mutText = #egg.mutations > 0
                and (" [" .. table.concat(egg.mutations, ", ") .. "]")
                or ""
            item.label.Text = egg.name
                .. (CFG.espShowMutation and mutText or "")
                .. (CFG.espShowValue
                    and ("\n$" .. fmtValue(egg.value) .. "/s")
                    or "")
                .. (CFG.espShowRarity
                    and ("  " .. egg.rarity) or "")
                .. "\nx" .. string.format("%.2f", egg.scale)
                .. (egg.weight > 0
                    and ("  " .. string.format("%.1f", egg.weight)
                        .. "kg") or "")
            item.label.TextColor3 = rarityColor(egg.cat)
        elseif item then
            item.gui.Enabled = false
        end
    end
end

local function updatePlayerEsp()
    if not CFG.playerEsp then
        for _, item in pairs(playerEspPool) do
            if item.gui then item.gui:Destroy() end
            if item.highlight then item.highlight:Destroy() end
        end
        playerEspPool = {}
        return
    end
    local _, _, root = characterParts()
    local seen = {}
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player and other.Character then
            local otherRoot = other.Character:FindFirstChild(
                "HumanoidRootPart")
            if otherRoot then
                seen[other] = true
                local item = playerEspPool[other]
                if not item then
                    local gui, label = makeBillboard("PlayerESP")
                    local highlight = Instance.new("Highlight")
                    highlight.FillColor = Color3.fromRGB(255, 80, 80)
                    highlight.FillTransparency = 0.6
                    highlight.OutlineTransparency = 0.2
                    item = { gui = gui, label = label,
                        highlight = highlight }
                    playerEspPool[other] = item
                end
                item.gui.Adornee = otherRoot
                item.gui.Enabled = true
                item.highlight.Parent = other.Character
                local dist = root
                    and math.floor((otherRoot.Position
                        - root.Position).Magnitude) or 0
                item.label.Text = other.DisplayName
                    .. "\n" .. dist .. "m"
            end
        end
    end
    for other, item in pairs(playerEspPool) do
        if not seen[other] then
            if item.gui then item.gui:Destroy() end
            if item.highlight then item.highlight:Destroy() end
            playerEspPool[other] = nil
        end
    end
end

local function updateGuardEsp()
    if not CFG.guardEsp then
        for _, highlight in ipairs(guardHighlights) do
            highlight:Destroy()
        end
        guardHighlights = {}
        return
    end
    if #guardHighlights > 0 then return end
    local guardAreas = worldPath("Areas", "GuardAreas")
    if not guardAreas then return end
    for _, area in ipairs(guardAreas:GetChildren()) do
        local guard = area:FindFirstChild("Guard")
        if guard then
            local highlight = Instance.new("Highlight")
            highlight.FillColor = Color3.fromRGB(255, 170, 0)
            highlight.FillTransparency = 0.5
            highlight.Parent = guard
            table.insert(guardHighlights, highlight)
        end
    end
end


local baseEspPool = {}
local function updateBaseEsp()
    if not CFG.espOwn and not CFG.espOther then
        for _, item in ipairs(baseEspPool) do
            if item.gui then item.gui:Destroy() end
            if item.part then item.part:Destroy() end
        end
        baseEspPool = {}
        return
    end
    local renders = workspace:FindFirstChild("PlacedEggRenders")
    local models = {}
    if renders then
        for _, model in ipairs(renders:GetChildren()) do
            if model:IsA("Model") then
                local ownerId = tonumber(
                    model.Name:match("^(%d+)_"))
                local mine = ownerId == player.UserId
                if (mine and CFG.espOwn)
                    or (not mine and CFG.espOther) then
                    table.insert(models, model)
                end
            end
        end
    end
    local folder = getEspFolder()
    for i = 1, math.max(#baseEspPool, math.min(#models, 60)) do
        local model = models[i]
        local item = baseEspPool[i]
        if model then
            if not item then
                local part = Instance.new("Part")
                part.Size = Vector3.new(1, 1, 1)
                part.Anchored = true
                part.CanCollide = false
                part.CanQuery = false
                part.Transparency = 1
                part.Parent = folder
                local gui, label = makeBillboard("BaseEggESP")
                gui.Adornee = part
                item = { part = part, gui = gui, label = label }
                baseEspPool[i] = item
            end
            item.part.Position = model:GetPivot().Position
            item.gui.Enabled = true
            item.label.Text = model.Name:gsub("^%d+_", "")
            item.label.TextColor3 = Color3.fromRGB(170, 255, 170)
        elseif item then
            item.gui.Enabled = false
        end
    end
end

-- ============================================================
-- Player mods
-- ============================================================
local flyParts = nil
local function stopFly()
    if flyParts then
        for _, part in ipairs(flyParts) do part:Destroy() end
        flyParts = nil
    end
    local _, humanoid = characterParts()
    if humanoid then humanoid.PlatformStand = false end
end

local function updateFly()
    local _, humanoid, root = characterParts()
    if not CFG.fly or not humanoid or not root then
        if flyParts then stopFly() end
        return
    end
    if not flyParts then
        local velocity = Instance.new("BodyVelocity")
        velocity.MaxForce = Vector3.new(1e5, 1e5, 1e5)
        velocity.Parent = root
        local gyro = Instance.new("BodyGyro")
        gyro.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
        gyro.P = 1e4
        gyro.Parent = root
        flyParts = { velocity, gyro }
        humanoid.PlatformStand = true
    end
    local camera = workspace.CurrentCamera
    local direction = humanoid.MoveDirection
    local vertical = 0
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
        vertical = vertical + 1
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        vertical = vertical - 1
    end
    flyParts[1].Velocity = direction * CFG.flySpeed
        + Vector3.new(0, vertical * CFG.flySpeed, 0)
    if camera then
        flyParts[2].CFrame = CFrame.new(
            root.Position, root.Position + camera.CFrame.LookVector)
    end
end

connect(RunService.Stepped, function()
    if not State.alive then return end
    if CFG.noclip or CFG.fly then setNoclip(true) end
end)

connect(RunService.Heartbeat, function()
    if not State.alive then return end
    updateFly()
end)

connect(player.Idled, function()
    if CFG.antiAfk then
        local virtualUser = game:GetService("VirtualUser")
        pcall(function()
            virtualUser:CaptureController()
            virtualUser:ClickButton2(Vector2.new(0, 0))
        end)
    end
end)

-- ============================================================
-- Dump bahan (buat verifikasi / fitur berikutnya)
-- ============================================================
local function describeTable(tbl, maxKeys)
    local keys = {}
    for key, value in pairs(tbl) do
        table.insert(keys, tostring(key) .. ":" .. type(value))
        if #keys >= (maxKeys or 60) then break end
    end
    table.sort(keys)
    return table.concat(keys, ", ")
end

local function dumpBahan()
    local lines = {}
    local function add(text) table.insert(lines, tostring(text)) end
    add("Louis Hub SAE dump " .. os.date("%Y-%m-%d %H:%M:%S"))
    add("PlaceId=" .. game.PlaceId .. " JobId=" .. game.JobId)
    add("")
    add("== Networking children (" .. remoteCount() .. ") ==")
    if Networking then
        local names = {}
        for _, child in ipairs(Networking:GetChildren()) do
            table.insert(names, child.ClassName .. " " .. child.Name)
        end
        table.sort(names)
        for _, name in ipairs(names) do add(name) end
    else
        add("Networking tidak ketemu")
    end
    add("")
    add("== Modul game ==")
    for name, path in pairs(MODULE_PATHS) do
        local mod = gameModule(name)
        add(name .. " (" .. path .. ") = "
            .. (mod and describeTable(mod) or "GAGAL LOAD"))
    end
    add("")
    add("== Contoh record telur field ==")
    local records = fieldRecords(true)
    local count = 0
    for uid, record in pairs(records) do
        count = count + 1
        if count <= 3 and type(record) == "table" then
            add(tostring(uid) .. " => " .. describeTable(record))
            for key, value in pairs(record) do
                add("  " .. tostring(key) .. " = "
                    .. tostring(value):sub(1, 120))
            end
        end
    end
    add("total field records = " .. count)
    add("")
    add("== Contoh telur sendiri ==")
    local eggs = ownerEggs()
    count = 0
    for uid, record in pairs(eggs) do
        count = count + 1
        if count <= 3 and type(record) == "table" then
            add(tostring(uid) .. " => " .. describeTable(record))
        end
    end
    add("total owner eggs = " .. count)
    add("")
    add("== Save keys ==")
    local save = saveData()
    add(save and describeTable(save, 100) or "save gagal")
    if save then
        add("Money=" .. tostring(save.Money)
            .. " BaseLevel=" .. tostring(save.BaseUpgradeLevel)
            .. " TreadLevel=" .. tostring(save.TreadmillUpgradeLevel))
    end
    add("")
    add("== Plot ==")
    local plot = plotInfo()
    add(plot and describeTable(plot) or "plot gagal")
    if plot then
        for key, value in pairs(plot) do
            add("  " .. tostring(key) .. " = " .. tostring(value))
        end
    end
    add("")
    add("basePoint=" .. tostring(basePoint()))
    add("separation=" .. tostring(separationPos()))
    add("isNight=" .. tostring(isNight())
        .. " resetIn=" .. tostring(resetIn()))
    local _, _, root = characterParts()
    add("rootPos=" .. tostring(root and root.Position or nil))

    local text = table.concat(lines, "\n")
    if type(writefile) == "function" then
        pcall(writefile, DUMP_PATH, text)
    end
    if type(setclipboard) == "function" then
        pcall(setclipboard, text)
    end
    setStatus("Dump bahan ditulis ke " .. DUMP_PATH
        .. " (" .. #lines .. " baris)")
    return #lines
end


-- ============================================================
-- Automation tambahan: favorite / fuse / mutate / event
-- ============================================================
local function runFavorite(mode)
    local save = saveData()
    if not save or type(save.Inventory) ~= "table" then return 0 end
    local equipped = type(save.EquippedAssets) == "table"
        and save.EquippedAssets or {}
    local species = parseNameSet(CFG.favSpecies)
    local changed = 0
    for uid, record in pairs(save.Inventory) do
        if type(record) == "table" then
            local pet = normalize(record, uid)
            local want = nil
            if mode == "equipped" then
                if equipped[uid] then want = true end
            elseif mode == "unequipped" then
                if equipped[uid] then want = false end
            elseif pet then
                if next(species) and nameMatches(species, pet) then
                    want = true
                else
                    local checks, passed = 0, 0
                    if CFG.favMinRarity ~= "Off" then
                        checks = checks + 1
                        if pet.rarityIdx >= (RARITY_INDEX[
                            CFG.favMinRarity] or 99) then
                            passed = passed + 1
                        end
                    end
                    if CFG.favMinValue > 0 then
                        checks = checks + 1
                        if pet.value >= CFG.favMinValue then
                            passed = passed + 1
                        end
                    end
                    if CFG.favMutated then
                        checks = checks + 1
                        if #pet.mutations > 0 then
                            passed = passed + 1
                        end
                    end
                    if checks > 0 then
                        want = CFG.favRule == "Match Any"
                            and passed > 0 or passed == checks
                    end
                end
                if CFG.favEquipped and equipped[uid] then
                    want = true
                end
                if CFG.unfavEquipped and equipped[uid] then
                    want = false
                end
            end
            if want ~= nil and record.IsFavorite ~= want then
                if fireRemote("RE/PetSatchel/WriteFavourite",
                    uid, want) then
                    changed = changed + 1
                    task.wait(0.12)
                end
            end
            if changed >= 40 then break end
        end
    end
    if changed > 0 then
        setStatus("Favorite updated: " .. changed .. " pet(s)")
    end
    return changed
end

local function fuseGroups()
    local save = saveData()
    if not save or type(save.Inventory) ~= "table" then
        return {}, save
    end
    local equipped = type(save.EquippedAssets) == "table"
        and save.EquippedAssets or {}
    local species = parseNameSet(CFG.fuseSpecies)
    local maxIdx = RARITY_INDEX[CFG.fuseMaxRarity] or 99
    local groups = {}
    for uid, record in pairs(save.Inventory) do
        if type(record) == "table" and not record.IsFavorite
            and not record.InFuse and not equipped[uid] then
            local pet = normalize(record, uid)
            if pet and pet.rarityIdx <= maxIdx
                and nameMatches(species, pet)
                and not (CFG.fuseSkipMutated
                    and #pet.mutations > 0) then
                groups[pet.cat] = groups[pet.cat] or {}
                table.insert(groups[pet.cat], pet)
            end
        end
    end
    local ready = {}
    for cat, pets in pairs(groups) do
        if #pets >= 3 then
            table.sort(pets, function(a, b)
                if CFG.fuseUseHighest then
                    return a.value > b.value
                end
                return a.value < b.value
            end)
            table.insert(ready, {
                cat = cat, name = pets[1].name,
                rarityIdx = pets[1].rarityIdx,
                count = #pets, pets = pets,
                value = pets[1].value,
            })
        end
    end
    table.sort(ready, function(a, b)
        if CFG.fusePriority == "Highest Rarity First" then
            return a.rarityIdx > b.rarityIdx
        elseif CFG.fusePriority == "Most Copies First" then
            return a.count > b.count
        elseif CFG.fusePriority == "Lowest Value First" then
            return a.value < b.value
        end
        return a.rarityIdx < b.rarityIdx
    end)
    return ready, save
end

local function runFuse()
    local ready, save = fuseGroups()
    if save and type(save.FusionEggReward) == "table" then
        invokeRemote("RF/Fusery/FinishReveal")
        task.wait(0.4)
        return
    end
    if #ready == 0 or not save then return end
    local group = ready[1]
    local chosen = {}
    for i = 1, 3 do chosen[group.pets[i].uid] = true end
    if CFG.fuseEject and type(save.FusionSlots) == "table" then
        for _, uid in pairs(save.FusionSlots) do
            if uid and not chosen[uid] then
                invokeRemote("RF/Fusery/EjectPet", uid)
                task.wait(0.3)
            end
        end
    end
    if save.FusionInfoAcknowledged == false then
        invokeRemote("RF/Fusery/ConfirmBriefing")
        task.wait(0.3)
    end
    local loaded = type(save.FusionSlots) == "table"
        and save.FusionSlots or {}
    local loadedSet = {}
    for _, uid in pairs(loaded) do loadedSet[uid] = true end
    for i = 1, 3 do
        local uid = group.pets[i].uid
        if not loadedSet[uid] then
            invokeRemote("RF/Fusery/LoadPet", uid)
            task.wait(0.35)
        end
    end
    setStatus("Fusing 3x " .. group.name)
    invokeRemote("RF/Fusery/BeginFuse")
    task.wait(1)
    invokeRemote("RF/Fusery/FinishReveal")
end

local mutateBad = {}
local function runMutate()
    local save = saveData()
    if not save or type(save.Inventory) ~= "table" then return end
    local wanted = raritySet(CFG.mutateList)
    if not wanted then return end
    local species = parseNameSet(CFG.mutateSpecies)
    local minIdx = RARITY_INDEX[CFG.mutateMinRarity] or 0
    local pets = {}
    for uid, record in pairs(save.Inventory) do
        if type(record) == "table" then
            local pet = normalize(record, uid)
            if pet and pet.rarityIdx >= minIdx
                and pet.value >= CFG.mutateMinValue
                and nameMatches(species, pet) then
                table.insert(pets, pet)
            end
        end
    end
    table.sort(pets, function(a, b)
        if CFG.mutatePriority == "Lowest Value" then
            return a.value < b.value
        elseif CFG.mutatePriority == "Highest Rarity" then
            return a.rarityIdx > b.rarityIdx
        end
        return a.value > b.value
    end)
    for _, mutation in ipairs(CFG.mutateList) do
        local tool = findTool({ mutation,
            mutation:gsub(" ", "") })
        if tool then
            for _, pet in ipairs(pets) do
                local already = false
                for _, owned in ipairs(pet.mutations) do
                    if owned:lower() == mutation:lower() then
                        already = true
                    end
                end
                local badKey = pet.uid .. mutation
                if not already
                    and (mutateBad[badKey] or 0) < os.clock() then
                    if equipTool(tool) then
                        setStatus("Mutating " .. pet.name
                            .. " with " .. mutation)
                        local ok, result = invokeRemote(
                            "RF/BossMastery/AskUseMutationConsumable",
                            pet.uid)
                        if ok and type(result) == "table"
                            and result.Success then
                            setStatus(result.Mutated
                                and (pet.name .. " got " .. mutation)
                                or (mutation .. " roll missed on "
                                    .. pet.name))
                        else
                            mutateBad[badKey] = os.clock() + 300
                            setStatus(mutation .. " refused on "
                                .. pet.name)
                        end
                        task.wait(0.6)
                        return
                    end
                end
            end
        end
    end
end

local christmasAt = 0
local function runChristmas()
    if os.clock() - christmasAt < 20 then return end
    christmasAt = os.clock()
    local save = saveData()
    if CFG.claimAdvent then
        local day = tonumber(
            player:GetAttribute("AdventCalendarDay")) or 0
        local advent = save and type(save.AdventCalendar) == "table"
            and save.AdventCalendar or {}
        local claimed = type(advent.Claimed) == "table"
            and advent.Claimed or {}
        if day > 0 and claimed[tostring(day)] ~= true then
            invokeRemote("RF/AdventCalendar/AskClaim")
            setStatus("Claimed advent calendar day " .. day)
        end
    end
    if CFG.claimChristmas and save then
        local christmas = type(save.Christmas) == "table"
            and save.Christmas or save
        if (tonumber(christmas.BellsEarned) or 0) >= 500000
            and christmas.SovereignClaimed ~= true then
            fireRemote("RE/ChristmasEvents/Act", "ClaimSovereign")
        end
        if (tonumber(christmas.CursedBells) or 0) >= 1500 then
            fireRemote("RE/ChristmasEvents/Act", "BuyChristmasEgg")
        end
        local spirit = type(save.Spirit) == "table"
            and save.Spirit or {}
        local points = tonumber(spirit.Points) or 0
        local claimed = type(spirit.Claimed) == "table"
            and spirit.Claimed or {}
        local milestones = { 100, 500, 1500, 3000, 5000 }
        for i, need in ipairs(milestones) do
            if points >= need and claimed[tostring(i)] ~= true then
                fireRemote("RE/ChristmasEvents/Act", "Claim", i)
            end
        end
    end
end

local bmBought = {}
local function runBlackMarket()
    local save = saveData()
    if not save then return end
    local ok, opened = invokeRemote("RF/BlackMarket/AskOpen")
    if not ok or not opened then
        setStatus("Black Market closed")
        task.wait(10)
        return
    end
    save = saveData()
    local market = save and type(save.BlackMarket) == "table"
        and save.BlackMarket or {}
    local data = gameModule("BlackMarketData")
    local priceHours = {}
    if data and type(data.Items) == "table" then
        for _, item in ipairs(data.Items) do
            if type(item) == "table" and item.Id then
                priceHours[item.Id] = tonumber(item.PriceHours)
            end
        end
    end
    local boughtAny = false
    for _, offer in ipairs(market.Offer or {}) do
        if type(offer) == "table" and offer.Id
            and (tonumber(offer.Stock) or 0) > 0
            and (bmBought[offer.Id] or 0) < CFG.bmQty
            and (CFG.bmMaxHours <= 0
                or (priceHours[offer.Id] or 0) <= CFG.bmMaxHours)
            and (tonumber(save.Money) or 0)
                >= (tonumber(offer.Price) or math.huge) then
            local buyOk, result = invokeRemote(
                "RF/BlackMarket/AskBuy", offer.Id)
            if buyOk and result ~= false then
                bmBought[offer.Id] = (bmBought[offer.Id] or 0) + 1
                boughtAny = true
                setStatus("Bought black market: "
                    .. tostring(offer.Id))
            end
            task.wait(0.4)
        end
    end
    if CFG.bmReroll and not boughtAny
        and (tonumber(market.RerollCredits) or 0) > 0 then
        invokeRemote("RF/BlackMarket/AskReroll")
        setStatus("Rerolled black market")
    end
end

local function runAlien()
    local save = saveData()
    if not save then return end
    if CFG.tradePearls then
        local lagoon = type(save.AlienLagoon) == "table"
            and save.AlienLagoon or {}
        if (tonumber(lagoon.VoidPearls) or 0) >= 1750 then
            local ok, result = invokeRemote("RF/AlienLagoon/Trade")
            setStatus(ok and result ~= false
                and "Traded pearls for Dark Matter"
                or "Pearl trade refused")
            task.wait(2)
        end
    end
end

local function socketRelic()
    local tool = findTool({ "relic" })
    if not tool then
        setStatus("No relic tool found")
        return
    end
    if equipTool(tool) then
        local ok, result, count = invokeRemote(
            "RF/AlienGate/Socket")
        setStatus(ok and result == true
            and ("Relic placed (" .. tostring(count) .. ")")
            or "Relic was not accepted")
    end
end

local function runButterfly()
    local save = saveData()
    local butterflies = save
        and type(save.Butterflies) == "table"
        and save.Butterflies or {}
    local counts = type(butterflies.Counts) == "table"
        and butterflies.Counts or {}
    if CFG.butterflyTrade then
        for _, tier in ipairs({ "Green", "Blue", "Purple" }) do
            if (tonumber(counts[tier]) or 0) >= 10 then
                local ok, result = invokeRemote(
                    "RF/Butterflies/AskTradeUp",
                    "ButterflyMachine", tier)
                setStatus(ok and result ~= false
                    and ("Traded up " .. tier .. " butterflies")
                    or "Butterfly trade refused (closer?)")
                task.wait(0.4)
                return
            end
        end
    end
    if CFG.butterflyCraft then
        local total = 0
        for _, count in pairs(counts) do
            total = total + (tonumber(count) or 0)
        end
        if total >= 20 then
            local ok, result = invokeRemote(
                "RF/Butterflies/AskCraftEssence", "MutationShrine")
            setStatus(ok and result ~= false
                and "Crafted essence"
                or "Essence craft refused (closer?)")
            task.wait(0.4)
        end
    end
end

local function runShootingStar()
    local ok, state = invokeRemote("RF/ShootingStar/AskState")
    if not ok or type(state) ~= "table" or not state.Id then
        return
    end
    local target = nil
    if typeof(state.Position) == "Vector3" then
        target = state.Position
    else
        for _, descendant in ipairs(workspace:GetDescendants()) do
            if descendant.Name == "CatchPrompt"
                and descendant.Parent
                and descendant.Parent:IsA("BasePart") then
                target = descendant.Parent.Position
                break
            end
        end
    end
    if target then
        moveTo(target + Vector3.new(0, 2, 0), function()
            return CFG.star
        end)
    end
    fireRemote("RE/ShootingStar/Hold", state.Id, true)
    setStatus("Holding shooting star...")
    task.wait(tonumber(state.HoldSeconds) or 1.6)
    fireRemote("RE/ShootingStar/Catch", state.Id)
    setStatus("Catching shooting star")
    task.wait(2)
end

local function runCapture()
    local uid = workspace:GetAttribute("Event_CaptureTheEggUid")
    if type(uid) ~= "string" or uid == "" then return end
    if State.carrying and State.carryUid == uid then
        local _, _, root = characterParts()
        if root then
            local nearest, nearestDist = nil, math.huge
            for _, other in ipairs(Players:GetPlayers()) do
                if other ~= player and other.Character then
                    local otherRoot = other.Character
                        :FindFirstChild("HumanoidRootPart")
                    if otherRoot then
                        local dist = (otherRoot.Position
                            - root.Position).Magnitude
                        if dist < nearestDist then
                            nearest, nearestDist = otherRoot, dist
                        end
                    end
                end
            end
            local away = Vector3.new(0, 0, 0)
            if nearest and nearestDist < (CFG.capKeep or 60) then
                local flat = root.Position - nearest.Position
                away = Vector3.new(flat.X, 0, flat.Z)
                if away.Magnitude > 0.1 then
                    away = away.Unit * (CFG.capKeep or 60) / 2
                end
            end
            local line = separationPos()
            root.CFrame = CFrame.new(Vector3.new(
                root.Position.X + away.X, line.Y + CFG.capHeight,
                root.Position.Z + away.Z))
            root.AssemblyLinearVelocity = Vector3.zero
        end
        setStatus("Holding capture egg")
        task.wait(0.5)
        return
    end
    if State.carrying then return end
    local record = fieldRecords()[uid]
    if type(record) ~= "table" then return end
    local carrier = tonumber(record.CarrierUserId)
    if carrier and carrier ~= player.UserId
        and not CFG.capTake then
        return
    end
    local egg = normalize(record, uid)
    if not egg or not egg.pos then return end
    local target = egg.pos
    if carrier and carrier ~= player.UserId then
        local holder = Players:GetPlayerByUserId(carrier)
        local holderRoot = holder and holder.Character
            and holder.Character:FindFirstChild("HumanoidRootPart")
        if holderRoot then target = holderRoot.Position end
    end
    setStatus("Chasing capture egg...")
    moveTo(target + Vector3.new(0, 2, 0), function()
        return CFG.capture and not State.carrying
    end)
    local eggModule = gameModule("Egg")
    if eggModule and type(eggModule.CarryFieldEgg) == "function" then
        pcall(eggModule.CarryFieldEgg, uid, egg.slot)
    end
    task.wait(0.5)
end

local hitCounter = 0
local function swingAt(targetRoot)
    local tool = findTool({ "bat", "slap" })
    if tool and not equipTool(tool) then return end
    hitCounter = hitCounter + 1
    fireRemote("RE/BatSwing/Trigger", targetRoot,
        string.format("%d:%d:%d", player.UserId, hitCounter,
            math.floor(os.time() * 1000)))
    if tool then pcall(function() tool:Activate() end) end
end

local function runHit()
    if CFG.hitMode == "Off" and not CFG.hitAura then return end
    local _, _, root = characterParts()
    if not root then return end
    local records = fieldRecords()
    local holders = {}
    for _, record in pairs(records) do
        if type(record) == "table" and record.State == "Carried"
            and tonumber(record.CarrierUserId) then
            holders[tonumber(record.CarrierUserId)] = true
        end
    end
    local best, bestRoot, bestDist = nil, nil, math.huge
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player and other.Character then
            local otherRoot = other.Character
                :FindFirstChild("HumanoidRootPart")
            local humanoid = other.Character
                :FindFirstChildOfClass("Humanoid")
            if otherRoot and humanoid and humanoid.Health > 0
                and (CFG.hitMode ~= "Egg Holders"
                    or holders[other.UserId]) then
                local dist = (otherRoot.Position
                    - root.Position).Magnitude
                if dist < bestDist then
                    best, bestRoot, bestDist =
                        other, otherRoot, dist
                end
            end
        end
    end
    if not bestRoot then return end
    if CFG.hitAura then
        if bestDist <= 19 then
            swingAt(bestRoot)
            task.wait(0.35)
        end
        return
    end
    setStatus("Chasing " .. best.DisplayName)
    local deadline = os.clock() + 6
    while CFG.hitMode ~= "Off" and os.clock() < deadline
        and bestRoot.Parent do
        local _, humanoid, myRoot = characterParts()
        if not myRoot or not humanoid then break end
        local dist = (bestRoot.Position - myRoot.Position).Magnitude
        if dist <= 12 then
            swingAt(bestRoot)
            task.wait(0.35)
            break
        end
        humanoid.PlatformStand = true
        local direction = (bestRoot.Position - myRoot.Position)
        myRoot.AssemblyLinearVelocity =
            direction.Unit * math.min(CFG.chaseSpeed, dist * 4)
        task.wait(0.05)
    end
    local _, humanoid = characterParts()
    if humanoid then humanoid.PlatformStand = false end
end

local function predictorText()
    local lines = {}
    local records = fieldRecords()
    local eggs = {}
    for uid, record in pairs(records) do
        if type(record) == "table"
            and (record.State == "Slot"
                or record.State == "Dropped") then
            local egg = normalize(record, record.Uid or uid)
            if egg then table.insert(eggs, egg) end
        end
    end
    table.sort(eggs, function(a, b)
        if CFG.predSort == "Rarity" then
            return a.rarityIdx > b.rarityIdx
        elseif CFG.predSort == "Scale" then
            return a.scale > b.scale
        end
        return a.value > b.value
    end)
    table.insert(lines, "Top field eggs:")
    for i = 1, math.min(5, #eggs) do
        local egg = eggs[i]
        table.insert(lines, i .. ". " .. egg.name .. " $"
            .. fmtValue(egg.value) .. "/s " .. egg.rarity
            .. " x" .. string.format("%.2f", egg.scale)
            .. (#egg.mutations > 0
                and (" [" .. table.concat(egg.mutations, ", ")
                    .. "]") or ""))
    end
    local ready = fuseGroups()
    table.insert(lines, "Fuse ready: " .. #ready .. " group(s)")
    for i = 1, math.min(3, #ready) do
        table.insert(lines, "- 3x " .. ready[i].name
            .. " (" .. ready[i].count .. " copies)")
    end
    local save = saveData()
    local petValue, eggValue = 0, 0
    if save and type(save.Inventory) == "table" then
        for uid, record in pairs(save.Inventory) do
            local pet = normalize(record, uid)
            if pet then petValue = petValue + pet.value end
        end
    end
    local _, bag = placedAndBag()
    for _, egg in ipairs(bag) do eggValue = eggValue + egg.value end
    table.insert(lines, "Inventory: pets $" .. fmtValue(petValue)
        .. "/s | bag eggs $" .. fmtValue(eggValue) .. "/s")
    return table.concat(lines, "\n")
end

State.webhook = function(name, info)
    local url = tostring(CFG.webhookUrl or "")
    if url:sub(1, 8) ~= "https://" then return end
    local value = 0
    if type(info) == "table" then
        local cat = info.AssetCategory or info.Category
        if cat then
            value = valueOf(cat,
                tonumber(info.AssetScale or info.Scale) or 1,
                mutationList(info))
        end
    end
    if value < CFG.webhookMin then return end
    if type(info) == "table" then
        local cat2 = info.AssetCategory or info.Category
        if cat2 and (RARITY_INDEX[rarityName(cat2)] or 0)
            < (RARITY_INDEX[CFG.webhookMinRarity] or 0) then
            return
        end
    end
    local requestFn = (syn and syn.request) or http_request
        or request
    if type(requestFn) ~= "function" then return end
    local content = (CFG.webhookPing and "@everyone " or "")
        .. "Stolen: " .. tostring(name) .. " $"
        .. fmtValue(value) .. "/s"
    pcall(requestFn, {
        Url = url,
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode({ content = content }),
    })
end

local optimizerSaved = {}
local function applyOptimizer(enabled)
    local lighting = game:GetService("Lighting")
    if enabled then
        for _, effect in ipairs(lighting:GetChildren()) do
            if effect:IsA("PostEffect") then
                optimizerSaved[effect] = effect.Enabled
                effect.Enabled = false
            end
        end
        pcall(function()
            settings().Rendering.QualityLevel =
                Enum.QualityLevel.Level01
        end)
        local terrain = workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            terrain.WaterWaveSize = 0
            terrain.WaterWaveSpeed = 0
            terrain.WaterReflectance = 0
            terrain.WaterTransparency = 1
        end
    else
        for effect, wasEnabled in pairs(optimizerSaved) do
            if effect.Parent then effect.Enabled = wasEnabled end
        end
        optimizerSaved = {}
    end
end

local hiddenGuis = {}
local function applyHideGameUi(enabled)
    local gui = player:FindFirstChildOfClass("PlayerGui")
    if not gui then return end
    if enabled then
        for _, child in ipairs(gui:GetChildren()) do
            if child:IsA("ScreenGui") and child.Enabled
                and not child.Name:lower():find("louis") then
                hiddenGuis[child] = true
                child.Enabled = false
            end
        end
    else
        for child in pairs(hiddenGuis) do
            if child.Parent then child.Enabled = true end
        end
        hiddenGuis = {}
    end
end

local promptSaved = {}
local function applyInstantPrompts(enabled)
    if enabled then
        for _, descendant in ipairs(workspace:GetDescendants()) do
            if descendant:IsA("ProximityPrompt")
                and descendant.HoldDuration > 0 then
                promptSaved[descendant] = descendant.HoldDuration
                descendant.HoldDuration = 0
            end
        end
    else
        for prompt, duration in pairs(promptSaved) do
            if prompt.Parent then prompt.HoldDuration = duration end
        end
        promptSaved = {}
    end
end

local trapSaved = {}
local function applyAntiTrap(enabled)
    local collection = game:GetService("CollectionService")
    if enabled then
        for _, trap in ipairs(collection:GetTagged("PlacedTrap")) do
            if trap:GetAttribute("Owner") ~= player.Name then
                for _, part in ipairs(
                    { trap, table.unpack(trap:GetDescendants()) }) do
                    if part:IsA("BasePart") and part.CanTouch then
                        trapSaved[part] = true
                        part.CanTouch = false
                    end
                end
            end
        end
    else
        for part in pairs(trapSaved) do
            if part.Parent then part.CanTouch = true end
        end
        trapSaved = {}
    end
end

connect(UserInputService.JumpRequest, function()
    if CFG.infJump and State.alive then
        local _, humanoid = characterParts()
        if humanoid then
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

connect(RunService.Heartbeat, function()
    if not State.alive or not CFG.boostOn then return end
    if State.stealing or State.placing then return end
    local _, humanoid, root = characterParts()
    if not humanoid or not root or humanoid.Sit
        or humanoid.PlatformStand or isRagdoll() then
        return
    end
    local direction = humanoid.MoveDirection
    if direction.Magnitude > 0.1 then
        local flat = Vector3.new(direction.X, 0, direction.Z)
        root.AssemblyLinearVelocity = flat.Unit * CFG.boost
            + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
    end
end)

-- ============================================================
-- Loop utama
-- ============================================================
local function loopSafe(name, fn)
    task.spawn(function()
        while State.alive do
            local ok, err = pcall(fn)
            if not ok then
                setStatus(name .. " error: " .. tostring(err):sub(1, 120))
                logLine(name .. " error: " .. tostring(err))
                task.wait(2)
            end
        end
    end)
end


State.serverHop = function()
    setStatus("Looking for server...")
    local url = "https://games.roblox.com/v1/games/"
        .. game.PlaceId
        .. "/servers/Public?sortOrder=Asc&limit=100"
    local ok, body = pcall(function()
        return game:HttpGet(url)
    end)
    if not ok then
        setStatus("Server hop gagal: HttpGet error")
        return
    end
    local decoded = HttpService:JSONDecode(body)
    local choices = {}
    for _, server in ipairs(decoded.data or {}) do
        if server.id ~= game.JobId
            and server.playing < server.maxPlayers then
            table.insert(choices, server)
        end
    end
    if #choices == 0 then
        setStatus("Tidak ada server lain")
        return
    end
    table.sort(choices, function(a, b)
        if CFG.hopMode == "Most Players" then
            return a.playing > b.playing
        end
        return a.playing < b.playing
    end)
    local pick = CFG.hopMode == "Random"
        and choices[math.random(#choices)] or choices[1]
    TeleportService:TeleportToPlaceInstance(
        game.PlaceId, pick.id, player)
end

loopSafe("Steal", function()
    if State.carrying and not State.stealing then
        deliverEgg(function() return true end)
        task.wait(0.5)
        return
    end
    if not CFG.steal then
        task.wait(0.5)
        return
    end
    if State.placing then
        task.wait(0.5)
        return
    end
    if isNight() then
        local _, _, root = characterParts()
        if root and root.Position.X > separationPos().X then
            setStatus("Night, balik ke base...")
            moveTo(basePoint() + Vector3.new(0, 3, 0), function()
                return CFG.steal
            end)
        else
            local remain = resetIn()
            setStatus("Night, field reset"
                .. (remain and (" in " .. remain .. "s") or ""))
        end
        task.wait(1)
        return
    end
    local candidates = stealCandidates()
    if #candidates == 0 then
        setStatus("No egg matches filter (min $"
            .. fmtValue(CFG.minSteal) .. "/s)")
        task.wait(1)
        return
    end
    runSteal(candidates[1])
end)

loopSafe("Farm", function()
    task.wait(2)
    if State.carrying or State.stealing then return end
    if CFG.hatch then runHatch() end
    if CFG.place and not State.carrying and not State.stealing then
        runPlace()
    end
    if CFG.sellEggs and CFG.maxSellEgg > 0 then sellEggsNow() end
    if CFG.sellPets and CFG.maxSellPet > 0 then sellPetsNow() end
end)

loopSafe("Progress", function()
    task.wait(5)
    if CFG.claimMoney or CFG.claimIndex or CFG.upBase
        or CFG.upTread or CFG.buyTrail or CFG.equipBest then
        runProgress()
    end
end)

loopSafe("Treadmill", function()
    task.wait(1)
    if not CFG.treadmill or CFG.steal or State.carrying
        or (State.rotAllows and not State.rotAllows("Treadmill")) then
        return
    end
    local target = treadmillPoint()
    if not target then
        setStatus("Treadmill tidak ketemu")
        task.wait(3)
        return
    end
    local _, _, root = characterParts()
    if root and (root.Position - target).Magnitude > 6 then
        setStatus("Going to treadmill...")
        moveTo(target, function()
            return CFG.treadmill and not CFG.steal
        end)
    end
    invokeRemote("RF/Treadmill/AskWearStill")
    setStatus("Training on treadmill")
    task.wait(3)
end)

loopSafe("ESP", function()
    task.wait(1)
    updateEggEsp()
    updateBaseEsp()
    updatePlayerEsp()
    updateGuardEsp()
end)

loopSafe("PlayerMods", function()
    task.wait(0.2)
    local _, humanoid = characterParts()
    if humanoid and humanoid.Health > 0 then
        if CFG.speedOn and not State.stealing and not State.placing then
            humanoid.WalkSpeed = CFG.speed
        elseif not State.stealing and not State.placing
            and humanoid.WalkSpeed >= 16
            and humanoid.WalkSpeed <= 150 then
            -- speed legit dari upgrade game, jangan ditimpa
            State.legitSpeed = humanoid.WalkSpeed
        end
        if CFG.jumpOn then
            humanoid.UseJumpPower = true
            humanoid.JumpPower = CFG.jump
        end
        if CFG.antiRag and isRagdoll() then
            local ragdoll = gameModule("Ragdoll")
            if ragdoll then
                pcall(function()
                    if ragdoll.ClearClientRagdoll then
                        ragdoll.ClearClientRagdoll()
                    end
                    if ragdoll.Unragdoll then
                        local character = player.Character
                        if character then
                            ragdoll.Unragdoll(character)
                        end
                    end
                end)
            end
            local state = humanoid:GetState()
            if state == Enum.HumanoidStateType.Physics
                or state == Enum.HumanoidStateType.Ragdoll
                or state == Enum.HumanoidStateType.FallingDown then
                humanoid:ChangeState(
                    Enum.HumanoidStateType.GettingUp)
            end
            humanoid.PlatformStand = false
        end
    end
end)



loopSafe("Automation", function()
    task.wait(3)
    if State.carrying then return end
    if CFG.fav or CFG.favEquipped or CFG.unfavEquipped then
        runFavorite("rules")
    end
    if CFG.fuse then runFuse() end
    if CFG.mutate and not State.stealing then runMutate() end
    runChristmas()
    if CFG.tradePearls then runAlien() end
    if CFG.butterflyTrade or CFG.butterflyCraft then
        runButterfly()
    end
    if CFG.blackMarket and not State.stealing then
        runBlackMarket()
    end
end)

loopSafe("Events", function()
    task.wait(1)
    if CFG.capture then
        runCapture()
        return
    end
    if CFG.star and not State.carrying then
        runShootingStar()
    end
    if CFG.banjo then
        local ok, result = invokeRemote("RF/BanjoCricket/AskClaim")
        if ok and result == true then
            setStatus("Claimed Cricket's Banjo")
        end
        task.wait(30)
    end
end)

loopSafe("Combat", function()
    task.wait(0.4)
    if not State.stealing then runHit() end
end)

local hopNoMatchSince = nil
loopSafe("AutoHop", function()
    task.wait(2)
    if not CFG.autoHop or CFG.finder or not CFG.steal
        or State.carrying
        or State.stealing or isNight() then
        hopNoMatchSince = nil
        return
    end
    if #stealCandidates() > 0 then
        hopNoMatchSince = nil
        return
    end
    hopNoMatchSince = hopNoMatchSince or os.clock()
    if os.clock() - hopNoMatchSince >= CFG.hopDelay then
        setStatus("Auto Hop: no matching egg, hopping...")
        hopNoMatchSince = nil
        if State.serverHop then State.serverHop() end
        task.wait(10)
    else
        setStatus("Auto Hop: no match, hop in "
            .. math.ceil(CFG.hopDelay
                - (os.clock() - hopNoMatchSince)) .. "s")
    end
end)

-- ============================================================
-- UI LouisHub
-- ============================================================
local LOUIS_URLS = {
    "https://raw.githubusercontent.com/louis10333-cloud/LouisHubUI/main/LouisHubUI.lua",
    "https://raw.githubusercontent.com/louis10333-cloud/LouisHubUI/refs/heads/main/LouisHubUI.lua",
    "https://raw.githubusercontent.com/lucaricvoss-cell/UI-LIBRARY/refs/heads/main/UI%20Library.lua",
}

local Library, libraryError = nil, nil
for _, url in ipairs(LOUIS_URLS) do
    local ok, result = pcall(function()
        local body = game:HttpGet(url)
        assert(type(body) == "string"
            and body:find("CreateWindow", 1, true),
            "unexpected LouisHub response")
        local chunk, compileError = loadstring(body)
        assert(chunk, compileError or "compile failed")
        local loaded = chunk()
        assert(type(loaded) == "table"
            and type(loaded.CreateWindow) == "function",
            "LouisHub did not return a library")
        return loaded
    end)
    if ok then
        Library = result
        break
    end
    libraryError = result
end

if not Library then
    warn("[Louis Hub] UI gagal load: " .. tostring(libraryError))
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "Louis Hub",
            Text = "UI gagal load, cek console",
            Duration = 6,
        })
    end)
    return
end

local function notify(title, content)
    pcall(function()
        Library:Notify({
            Title = title,
            Content = tostring(content or ""),
            Duration = 4,
        })
    end)
end

local configFolder = "LouisHubSAE" .. tostring(player.UserId)
local Window = Library:CreateWindow({
    Name = "Louis Hub",
    Subtitle = "Steal An Egg",
    Theme = "Mac Dark",
    Material = "Glass",
    Columns = 2,
    AnimationStyle = "Flow",
    GradientPalette = "Accent",
    ConfigFolder = configFolder,
    AutoSave = false,
    ToggleKey = Enum.KeyCode.RightShift,
    ExampleTabs = false,
    BuiltInTabs = {
        Dashboard = false, Playground = false, Community = false,
        Server = false, Universal = false,
        Language = true, Settings = true,
    },
})

if type(Library._pendingConfig) == "table" then
    for flag in pairs(Library._pendingConfig) do
        if type(flag) ~= "string" or flag:sub(1, 2) ~= "__" then
            Library._pendingConfig[flag] = nil
        end
    end
end

local MainGroup = nil
do
    local ok, group = pcall(function()
        return Window:TabGroup("Steal An Egg", { NameID = "Steal An Egg" })
    end)
    if ok and group then MainGroup = group end
end

local dummyController = {
    SetContent = function() end, Set = function() end,
}
local dummySection = setmetatable({}, {
    __index = function()
        return function() return dummyController end
    end,
})
local function makeTab(title, icon)
    if title == "Christmas" or title == "Krampus" then
        return { CreateSection = function()
            return dummySection
        end }
    end
    if MainGroup then
        local ok, tab = pcall(function()
            return MainGroup:Tab(title, icon, { NameID = title })
        end)
        if ok and tab then return tab end
    end
    local ok, tab = pcall(function()
        return Window:CreateTab(title, icon, { NameID = title })
    end)
    if ok and tab then return tab end
    error("gagal buat tab " .. title)
end

local function makeSection(tab, title, column)
    return tab:CreateSection({
        Name = title,
        NameID = title,
        Column = column,
    })
end

State.langEn = {
    ["Auto Steal"] = "Steal field eggs matching filters, deliver to base",
    ["Min Steal Value"] = "Skip eggs below this value ($/s)",
    ["Min Rarity"] = "Minimum rarity to steal",
    ["Target Areas"] = "Empty = all areas",
    ["Steal Order"] = "Egg priority",
    ["Steal Missing Index"] = "Always take eggs missing from index",
    ["Move Mode"] = "Smooth is safest+smoothest, Walk is chill, Tween is fast but rubber-bands",
    ["Tween Speed"] = "Smooth/Tween move speed (studs/s, safe 35-55)",
    ["Steal Rarities"] = "Empty = all rarities",
    ["Target Specific Eggs"] = "Egg names separated by comma, empty = all",
    ["Min Scale"] = "Skip eggs smaller than this scale",
    ["Skip Guarded Eggs"] = "Skip eggs near a guard",
    ["Guard Distance"] = "Guard distance considered dangerous",
    ["Anti Guard"] = "Run + jump when guard is near while carrying",
    ["Drop At Safe Zone"] = "Drop egg in front of safe zone, not inside base",
    ["Steal From Players"] = "Take eggs carried by other players",
    ["Instant Steal"] = "Teleport to egg + base, may be rejected",
    ["Auto Steal Minigame Egg"] = "Prioritize minigame eggs when they spawn",
    ["Drop Carried Egg"] = "Drop the egg you are carrying",
    ["Return Home"] = "Go back to base now",
    ["Auto Place Egg"] = "Place bag eggs into pen (max 30)",
    ["Place Order"] = "Order of eggs to place",
    ["Min Place Value"] = "Skip eggs below this value",
    ["Max Place Value"] = "0 = no limit, keep expensive eggs",
    ["Auto Hatch"] = "Hatch ready pen eggs",
    ["Min Hatch Value"] = "Skip hatching below this value",
    ["Max Hatch Value"] = "0 = no limit",
    ["Auto Equip Best"] = "Auto equip best pets",
    ["Place Rule"] = "When auto place runs",
    ["Place Rarities"] = "Empty = all rarities",
    ["Hatch Min Rarity"] = "Minimum rarity to hatch",
    ["Equip Best Now"] = "Equip best pets now",
    ["Auto Sell Egg"] = "Sell bag eggs below Max Egg Value",
    ["Max Egg Value"] = "0 = off, careful good eggs may sell",
    ["Sell Eggs Now"] = "Sell matching bag eggs now",
    ["Auto Sell Pet"] = "Sell pets below Max Pet Value",
    ["Max Pet Value"] = "0 = off, favorite/equipped are kept",
    ["Keep Mutated Pets"] = "Never sell mutated pets",
    ["Sell Egg Rarities"] = "Empty = all rarities",
    ["Keep Mutated Eggs"] = "Never sell mutated eggs",
    ["Sell Pet Rarities"] = "Empty = all rarities",
    ["Keep Best Pets"] = "Keep this many best pets",
    ["Blacklist Sell"] = "Egg/pet names by comma, never sold",
    ["Sell Pets Now"] = "Sell matching pets now",
    ["Auto Claim Money"] = "Auto claim away earnings",
    ["Auto Claim Index"] = "Auto redeem index rewards",
    ["Auto Upgrade Base"] = "Upgrade base when you can afford it",
    ["Auto Upgrade Treadmill"] = "Upgrade treadmill when you can afford it",
    ["Auto Buy Trail"] = "Buy cheapest trail you do not own",
    ["Auto Claim Advent"] = "Claim daily advent calendar",
    ["Auto Claim Christmas"] = "Claim sovereign/milestones, buy christmas eggs",
    ["Auto Buy Black Market"] = "Buy Slick Rick offers within hour limit",
    ["Black Market Max Hours"] = "0 = all, price limit in income hours",
    ["Black Market Qty"] = "Max buy per item",
    ["Black Market Reroll"] = "Reroll when nothing was bought",
    ["Auto Trade Pearls"] = "Trade 1750 void pearls for Dark Matter",
    ["Socket Relic Now"] = "Socket held relic into alien gate",
    ["Claim Money Now"] = "Claim away earnings now",
    ["Redeem Index Now"] = "Redeem all index rewards",
    ["Auto Treadmill"] = "Train on treadmill (off while Auto Steal runs)",
    ["Use Admin Treadmill"] = "Use admin treadmill",
    ["WalkSpeed"] = "Use speed slider below",
    ["Speed"] = "WalkSpeed",
    ["JumpPower"] = "Use jump slider below",
    ["Jump"] = "JumpPower",
    ["Fly"] = "Fly, Space/Ctrl up down",
    ["Fly Speed"] = "Fly speed",
    ["Noclip"] = "Walk through walls",
    ["Anti AFK"] = "Avoid AFK kick",
    ["Speed Boost"] = "Velocity boost while walking",
    ["Boost Speed"] = "Boost speed",
    ["Infinite Jump"] = "Jump forever in the air",
    ["Anti Ragdoll"] = "Get up fast after hit/guard",
    ["Anti Trap"] = "Other players' traps cannot catch you",
    ["Instant Prompts"] = "Proximity prompts without hold",
    ["Auto Hit"] = "Chase + hit players",
    ["Hit Aura"] = "Hit nearby players automatically",
    ["Chase Speed"] = "Target chase speed",
    ["TP to Base"] = "Teleport to base",
    ["TP to Pen"] = "Teleport to your pen",
    ["TP to Field"] = "Teleport to field line",
    ["Reset Character"] = "Reset character",
    ["Egg ESP"] = "Field egg name + value (top 80)",
    ["ESP Min Value"] = "Only eggs above this value",
    ["Player ESP"] = "Highlight + name + distance",
    ["Guard ESP"] = "Highlight guards in each area",
    ["ESP Own Base Eggs"] = "Label your pen eggs",
    ["ESP Other Base Eggs"] = "Label other players' pen eggs",
    ["ESP Min Rarity"] = "Minimum rarity in ESP",
    ["ESP Distance"] = "Max ESP label distance",
    ["ESP Show Value"] = "Show value in label",
    ["ESP Show Rarity"] = "Show rarity in label",
    ["ESP Show Mutation"] = "Show mutation in label",
    ["Server Hop"] = "Move to another public server",
    ["Rejoin"] = "Rejoin this server",
    ["Hop Mode"] = "Hop target server",
    ["Auto Hop Finder"] = "Hop when no egg matches steal filters",
    ["Hop Delay"] = "Seconds without match before hop",
    ["Auto Rejoin Disconnect"] = "Auto rejoin on disconnect",
    ["Join Job ID"] = "Paste JobId then press Join",
    ["Join Job ID Now"] = "Teleport to JobId above",
    ["Copy JobId"] = "Copy JobId to clipboard",
    ["Auto Favorite Pet"] = "Favorite pets matching rules below",
    ["Favorite Rule"] = "Match any / all rules",
    ["Favorite Min Rarity"] = "Off = skip rarity rule",
    ["Min Favorite Value"] = "0 = skip value rule",
    ["Favorite Mutated"] = "Rule: pet has a mutation",
    ["Always Favorite Species"] = "Pet names separated by comma",
    ["Auto Favorite Equipped"] = "Equipped pets always favorite",
    ["Auto Unfavorite Equipped"] = "Equipped pets always unfavorite",
    ["Favorite Pets Now"] = "Run favorite rules once",
    ["Favorite Equipped Now"] = "Favorite all equipped pets",
    ["Unfavorite Equipped Now"] = "Unfavorite all equipped pets",
    ["Auto Fuse Machine"] = "Fuse 3 same pets into egg, nonstop",
    ["Fuse Priority"] = "Which group first",
    ["Max Rarity To Fuse"] = "Rarity above this is not fused",
    ["Specific Species To Fuse"] = "Empty = all species",
    ["Skip Mutated Pets"] = "Mutated pets are not fused",
    ["Eject Incomplete Slots"] = "Eject pets stuck in machine",
    ["Use Highest Value Pets"] = "Off = use lowest value pets first",
    ["Fuse Now"] = "Fuse one group now",
    ["Auto Mutate"] = "Use mutation items on best pet",
    ["Mutations To Use"] = "Mutation items allowed",
    ["Mutate Min Rarity"] = "Minimum target pet rarity",
    ["Mutate Min Value"] = "Minimum target pet value",
    ["Mutate Target Species"] = "Empty = all species",
    ["Mutate Now"] = "Mutate one pet now",
    ["Auto Catch Shooting Star"] = "Chase + hold + catch shooting star",
    ["Auto Capture Event Egg"] = "Take capture egg, fly away with it",
    ["Take It From Holder"] = "Take capture egg from holder",
    ["Hold Height"] = "Capture egg carry height",
    ["Auto Banjo Cricket"] = "Claim banjo cricket periodically",
    ["Claim Banjo Now"] = "Claim banjo now",
    ["Auto Trade Up"] = "Trade up butterflies at 10+",
    ["Auto Craft Essence"] = "Craft essence at 20+ butterflies",
    ["Trade Up Now"] = "Trade up once",
    ["Craft Essence Now"] = "Craft essence once",
    ["Claim Net Now"] = "Claim butterfly net",
    ["Refresh Predictor"] = "Update top eggs + fuse + inventory",
    ["Webhook URL"] = "Your Discord webhook URL",
    ["Ping Everyone"] = "Ping @everyone in webhook",
    ["Webhook Min Value"] = "Only post eggs above this value",
    ["Test Webhook"] = "Send test message",
    ["Optimizer"] = "Disable effects + lower render quality",
    ["Hide Game UI"] = "Hide game UI",
    ["Disable 3D Render"] = "Disable 3D render, save FPS/battery",
    ["Show FPS And Ping"] = "Show FPS/ping/session in status",
    ["Stop All Automation"] = "Turn off all farm/event toggles",
    ["Dump Bahan"] = "Write remotes/modules/records to dump file",
    ["Export Config"] = "Copy config JSON to clipboard",
    ["Reset Config"] = "Delete config, back to default on re-execute",
    ["Unload"] = "Stop script + close UI",
    ["Auto Fish"] = "Auto cast + reel (needs rod)",
    ["Fishing Spot"] = "Auto = lagoon after 20 catches",
    ["Prefer Alien Lagoon"] = "Enter lagoon when unlocked",
    ["Auto Get Alien Rod"] = "Get rod from Ferryman if you have none",
    ["Auto Claim Mastery"] = "Claim Fishing Mastery rewards",
    ["Leave Lagoon"] = "Leave Alien Lagoon",
    ["Auto Mine Quest"] = "Flint > Pepper > 20 Gummy Worms > bomb > pickaxe",
    ["Auto Gummy Worms"] = "Keep hunting worms (after quest opens)",
    ["Auto Trade Gummy Worms"] = "Trade 3+ worms for Candy Canes at Pepper",
    ["Auto Mine"] = "Enter mine + break rocks (quest first if needed)",
    ["Auto Ride Elevator Down"] = "Power elevator 750 canes + go down + ladder",
    ["Rocks To Mine"] = "Empty = all rocks",
    ["Crates And Presents First"] = "Prioritize crates/barrels/presents",
    ["Auto Get Spirit Weapon"] = "If Krampus's Vault spawns (rare)",
    ["Auto Exchange Candycane Mutation"] = "Trade canes for Candycane Mutation at Flint",
    ["Leave Mine"] = "Surface out of the mine",
    ["Auto Farm Christmas Monsters"] = "Roam biomes + hit monsters",
    ["Monsters To Farm"] = "Empty = all monsters",
    ["Auto Collect Santa's Presents"] = "Collect presents + golden + kill thieves",
    ["Auto Kill Crashed Sleigh Monsters"] = "Kill monsters at crash site",
    ["Auto Craft Toys"] = "Deposit materials into toys",
    ["Auto Claim Workshop Rewards"] = "Claim toy milestones",
    ["Leave Christmas World"] = "Leave through exit portal",
    ["Auto Krampus Boss"] = "Go to castle door + fight in arena",
    ["Auto Join Krampus Boss"] = "Only join when door opens",
    ["Auto Claim Krampus Pass"] = "Claim Krampus battlepass rewards",
    ["Auto Play Cursed Island Wars"] = "Chase enemies + swing bat, shoot base with launcher",
    ["Task Rotation"] = "Rotate tasks every few minutes",
    ["Minutes Per Task"] = "Duration per task before switching",
    ["Tasks To Rotate"] = "Pick tasks to rotate",
    ["Invisibility"] = "Invisible to other players (one respawn)",
    ["Egg Finder"] = "Hop servers until an egg matches steal filters",
    ["Finder Mode"] = "When to hop",
    ["Rarity To Wait For"] = "Rare egg rarity for After A Rare Spawns",
    ["First Hop Delay"] = "Seconds before first hop in a server",
    ["Language / Bahasa"] = "UI description language, re-execute to apply",
}

State.trDesc = function(title, desc)
    if CFG.lang == "English" then
        return State.langEn[title] or desc
    end
    return desc
end

local function addToggle(section, title, desc, key, callback)
    return section:CreateToggle({
        Name = title,
        NameID = title,
        Description = State.trDesc(title, desc),
        DescriptionID = desc,
        Default = CFG[key] == true,
        Callback = function(value)
            CFG[key] = value == true
            saveConfig()
            if callback then pcall(callback, CFG[key]) end
        end,
    })
end

local function addSlider(section, title, desc, key, min, max, step)
    return section:CreateSlider({
        Name = title,
        NameID = title,
        Description = State.trDesc(title, desc),
        DescriptionID = desc,
        Min = min,
        Max = max,
        Increment = step or 1,
        Default = CFG[key],
        Callback = function(value)
            CFG[key] = tonumber(value) or CFG[key]
            saveConfig()
        end,
    })
end

local function addDropdown(section, title, desc, key, options)
    return section:CreateDropdown({
        Name = title,
        NameID = title,
        Description = State.trDesc(title, desc),
        DescriptionID = desc,
        Options = options,
        Default = CFG[key],
        Callback = function(value)
            CFG[key] = tostring(value)
            saveConfig()
        end,
    })
end

local function addMulti(section, title, desc, key, options)
    return section:CreateMultiDropdown({
        Name = title,
        NameID = title,
        Description = State.trDesc(title, desc),
        DescriptionID = desc,
        Options = options,
        Default = CFG[key],
        Callback = function(value)
            CFG[key] = type(value) == "table" and value or {}
            saveConfig()
        end,
    })
end

local function addValueInput(section, title, desc, key)
    return section:CreateInput({
        Name = title,
        NameID = title,
        Description = State.trDesc(title, desc),
        DescriptionID = desc,
        Placeholder = "0 / 250k / 50m / 1.5b",
        Default = fmtValue(CFG[key]),
        Callback = function(value)
            CFG[key] = parseValue(value)
            saveConfig()
            setStatus(title .. " = $" .. fmtValue(CFG[key]))
        end,
    })
end

local function addTextInput(section, title, desc, key, placeholder)
    return section:CreateInput({
        Name = title,
        NameID = title,
        Description = State.trDesc(title, desc),
        DescriptionID = desc,
        Placeholder = placeholder or "",
        Default = tostring(CFG[key] or ""),
        Callback = function(value)
            CFG[key] = tostring(value or "")
            saveConfig()
        end,
    })
end

local function addButton(section, title, desc, callback)
    return section:CreateButton({
        Name = title,
        NameID = title,
        Description = State.trDesc(title, desc),
        DescriptionID = desc,
        Callback = function()
            task.spawn(function()
                local ok, err = pcall(callback)
                if not ok then
                    setStatus(title .. " error: "
                        .. tostring(err):sub(1, 100))
                end
            end)
        end,
    })
end

local function addParagraph(section, title, content)
    return section:CreateParagraph({
        Name = title,
        NameID = title,
        Content = content,
        ContentID = content,
        Height = 72,
    })
end

local function setParagraph(controller, text)
    if not controller then return end
    local ok = pcall(function() controller:SetContent(text) end)
    if not ok then
        pcall(function() controller:Set(text) end)
    end
end

-- Farm tab
local farmTab = makeTab("Farm", "game")
local statusSection = makeSection(farmTab, "Status", "Left")
local statusParagraph = addParagraph(
    statusSection, "Status", "Loading...")

local stealSection = makeSection(farmTab, "Auto Steal", "Left")
addToggle(stealSection, "Auto Steal",
    "Ambil telur field sesuai filter, antar ke base", "steal")
addValueInput(stealSection, "Min Steal Value",
    "Skip telur di bawah value ini ($/s)", "minSteal")
local rarityOptions = { "Any" }
for _, name in ipairs(RARITIES) do
    table.insert(rarityOptions, name)
end
addDropdown(stealSection, "Min Rarity",
    "Rarity minimum telur yang diambil", "minRarity", rarityOptions)
addMulti(stealSection, "Target Areas",
    "Kosong = semua area", "areas", AREAS)
addDropdown(stealSection, "Steal Order",
    "Prioritas telur", "order",
    { "Best Value", "Nearest", "Biggest", "Best Rarity", "Best Mutation", "Lowest Value" })
addToggle(stealSection, "Steal Missing Index",
    "Telur index yang belum punya tetap diambil", "stealIndex")
addDropdown(stealSection, "Move Mode",
    "Smooth paling aman+mulus, Walk santai, Tween cepat tapi rawan rubber-band", "moveMode",
    { "Smooth", "Walk", "Tween" })
addSlider(stealSection, "Tween Speed",
    "Kecepatan gerak Smooth/Tween (studs/s, aman 35-55)", "tweenSpeed", 20, 120, 5)
addMulti(stealSection, "Steal Rarities",
    "Kosong = semua rarity", "stealRarities", RARITIES)
addTextInput(stealSection, "Target Specific Eggs",
    "Nama telur pisah koma, kosong = semua", "specificEggs",
    "cth: Dragon, Phoenix")
addSlider(stealSection, "Min Scale",
    "Skip telur lebih kecil dari scale ini", "minScale", 1, 5, 0.1)
addToggle(stealSection, "Skip Guarded Eggs",
    "Skip telur dekat guard", "skipGuarded")
addSlider(stealSection, "Guard Distance",
    "Jarak guard dianggap bahaya", "guardDist", 10, 100, 5)
addToggle(stealSection, "Anti Guard",
    "Lari + lompat kalau guard dekat pas bawa telur", "antiGuard")
addToggle(stealSection, "Drop At Safe Zone",
    "Drop telur di depan safe zone, bukan masuk base", "dropSafe")
addToggle(stealSection, "Steal From Players",
    "Rebut telur yang lagi dibawa player lain", "stealHeld")
addToggle(stealSection, "Instant Steal",
    "Teleport ke telur + base, rawan ditolak server", "instantSteal")
addToggle(stealSection, "Auto Steal Minigame Egg",
    "Prioritaskan telur minigame kalau muncul", "minigame")
addButton(stealSection, "Drop Carried Egg",
    "Drop telur yang lagi dibawa", function()
        dropCarried()
        setStatus("Dropped carried egg")
    end)
addButton(stealSection, "Return Home",
    "Balik ke base sekarang", function()
        moveTo(basePoint() + Vector3.new(0, 3, 0), function()
            return true
        end)
    end)

local placeSection = makeSection(farmTab, "Place & Hatch", "Right")
addToggle(placeSection, "Auto Place Egg",
    "Taruh telur bag ke pen (maks 30)", "place")
addDropdown(placeSection, "Place Order",
    "Urutan telur yang ditaruh", "placeOrder",
    { "Highest Value", "Lowest Value", "Biggest", "Smallest" })
addValueInput(placeSection, "Min Place Value",
    "Skip telur di bawah value ini", "minPlace")
addValueInput(placeSection, "Max Place Value",
    "0 = tanpa batas, telur mahal disimpan", "maxPlace")
addToggle(placeSection, "Auto Hatch",
    "Hatch telur pen yang sudah ready", "hatch")
addValueInput(placeSection, "Min Hatch Value",
    "Skip hatch di bawah value ini", "minHatch")
addValueInput(placeSection, "Max Hatch Value",
    "0 = tanpa batas", "maxHatch")
addToggle(placeSection, "Auto Equip Best",
    "Equip pet terbaik otomatis", "equipBest")
addDropdown(placeSection, "Place Rule",
    "Kapan auto place jalan", "placeRule",
    { "Always", "Steal Idle", "Night Only" })
addMulti(placeSection, "Place Rarities",
    "Kosong = semua rarity", "placeRarities", RARITIES)
addDropdown(placeSection, "Hatch Min Rarity",
    "Rarity minimum yang di-hatch", "hatchMinRarity", rarityOptions)
addButton(placeSection, "Equip Best Now",
    "Equip pet terbaik sekarang", function()
        equipBest()
        setStatus("Equip best done")
    end)

local sellSection = makeSection(farmTab, "Auto Sell", "Right")
addToggle(sellSection, "Auto Sell Egg",
    "Jual telur bag di bawah Max Egg Value", "sellEggs")
addValueInput(sellSection, "Max Egg Value",
    "0 = mati, hati-hati telur bagus ikut kejual", "maxSellEgg")
addButton(sellSection, "Sell Eggs Now",
    "Jual telur bag yang match sekarang", function()
        notify("Louis Hub", "Sold " .. sellEggsNow() .. " egg(s)")
    end)
addToggle(sellSection, "Auto Sell Pet",
    "Jual pet di bawah Max Pet Value", "sellPets")
addValueInput(sellSection, "Max Pet Value",
    "0 = mati, favorite/equipped tidak dijual", "maxSellPet")
addToggle(sellSection, "Keep Mutated Pets",
    "Pet mutation tidak pernah dijual", "keepMutated")
addMulti(sellSection, "Sell Egg Rarities",
    "Kosong = semua rarity", "sellEggRarities", RARITIES)
addToggle(sellSection, "Keep Mutated Eggs",
    "Telur mutation tidak dijual", "keepMutatedEggs")
addMulti(sellSection, "Sell Pet Rarities",
    "Kosong = semua rarity", "sellPetRarities", RARITIES)
addSlider(sellSection, "Keep Best Pets",
    "Pet terbaik sejumlah ini tidak dijual", "keepBestPets", 0, 50, 1)
addTextInput(sellSection, "Blacklist Sell",
    "Nama telur/pet pisah koma, tidak pernah dijual",
    "blacklistSell", "cth: Dragon, Phoenix")
addButton(sellSection, "Sell Pets Now",
    "Jual pet yang match sekarang", function()
        notify("Louis Hub", "Sold " .. sellPetsNow() .. " pet(s)")
    end)

-- Progress tab
local progressTab = makeTab("Progress", "bolt")
local progressSection = makeSection(progressTab, "Auto Progress", "Left")
addToggle(progressSection, "Auto Claim Money",
    "Claim away earnings otomatis", "claimMoney")
addToggle(progressSection, "Auto Claim Index",
    "Redeem index reward otomatis", "claimIndex")
addToggle(progressSection, "Auto Upgrade Base",
    "Upgrade base kalau uang cukup", "upBase")
addToggle(progressSection, "Auto Upgrade Treadmill",
    "Upgrade treadmill kalau uang cukup", "upTread")
addToggle(progressSection, "Auto Buy Trail",
    "Beli trail termurah yang belum punya", "buyTrail")
addToggle(progressSection, "Auto Buy Black Market",
    "Beli offer Slick Rick sesuai batas jam", "blackMarket")
addSlider(progressSection, "Black Market Max Hours",
    "0 = semua, batas harga dalam jam income", "bmMaxHours",
    0, 48, 1)
addSlider(progressSection, "Black Market Qty",
    "Maks beli per item", "bmQty", 1, 20, 1)
addToggle(progressSection, "Black Market Reroll",
    "Reroll kalau tidak ada yang dibeli", "bmReroll")
addToggle(progressSection, "Auto Trade Pearls",
    "Tukar 1750 void pearls jadi Dark Matter", "tradePearls")
addButton(progressSection, "Socket Relic Now",
    "Pasang relic yang lagi dipegang ke alien gate", function()
        socketRelic()
    end)
addButton(progressSection, "Claim Money Now",
    "Claim away earnings sekarang", function()
        local ok, summary = invokeRemote(
            "RF/AwayEarnings/FetchSummary")
        if ok and type(summary) == "table" then
            invokeRemote("RF/AwayEarnings/AskCollect",
                { Kind = "Claim" })
            notify("Louis Hub", "Claimed $"
                .. fmtValue(summary.ClaimableAmount or 0))
        end
    end)
addButton(progressSection, "Redeem Index Now",
    "Redeem semua index reward", function()
        invokeRemote("RF/Codex/AskRedeemAll")
        notify("Louis Hub", "Index redeemed")
    end)

local treadSection = makeSection(progressTab, "Treadmill", "Right")
addToggle(treadSection, "Auto Treadmill",
    "Latihan di treadmill (mati kalau Auto Steal nyala)",
    "treadmill")
addToggle(treadSection, "Use Admin Treadmill",
    "Pakai admin treadmill", "adminTread")

-- Player tab
local playerTab = makeTab("Player", "player")
local moveSection = makeSection(playerTab, "Movement", "Left")
addToggle(moveSection, "WalkSpeed",
    "Pakai speed slider di bawah", "speedOn")
addSlider(moveSection, "Speed", "WalkSpeed", "speed", 16, 200, 1)
addToggle(moveSection, "JumpPower",
    "Pakai jump slider di bawah", "jumpOn")
addSlider(moveSection, "Jump", "JumpPower", "jump", 50, 300, 5)
addToggle(moveSection, "Fly", "Terbang, Space/Ctrl naik turun",
    "fly", function(enabled)
        if not enabled then stopFly() end
    end)
addSlider(moveSection, "Fly Speed", "Kecepatan fly",
    "flySpeed", 20, 200, 5)
addToggle(moveSection, "Noclip", "Tembus tembok", "noclip",
    function(enabled)
        if not enabled then setNoclip(false) end
    end)
addToggle(moveSection, "Anti AFK", "Tidak kena kick AFK", "antiAfk")
addToggle(moveSection, "Speed Boost",
    "Velocity boost pas jalan", "boostOn")
addSlider(moveSection, "Boost Speed", "Kecepatan boost",
    "boost", 20, 1000, 5)
addToggle(moveSection, "Infinite Jump",
    "Lompat terus di udara", "infJump")
addToggle(moveSection, "Anti Ragdoll",
    "Bangun cepat habis kena hit/guard", "antiRag")
addToggle(moveSection, "Anti Trap",
    "Trap player lain tidak bisa nangkap", "antiTrap",
    function(enabled) applyAntiTrap(enabled) end)
addToggle(moveSection, "Instant Prompts",
    "Proximity prompt tanpa hold", "instantPrompts",
    function(enabled) applyInstantPrompts(enabled) end)
local combatSection = makeSection(playerTab, "Combat", "Right")
addDropdown(combatSection, "Auto Hit",
    "Kejar + pukul player", "hitMode",
    { "Off", "Nearest Player", "Egg Holders" })
addToggle(combatSection, "Hit Aura",
    "Pukul player yang dekat otomatis", "hitAura")
addSlider(combatSection, "Chase Speed",
    "Kecepatan kejar target", "chaseSpeed", 30, 300, 5)

local teleportSection = makeSection(playerTab, "Teleport", "Right")
addButton(teleportSection, "TP to Base", "Teleport ke base",
    function()
        local _, _, root = characterParts()
        if root then
            root.CFrame = CFrame.new(
                basePoint() + Vector3.new(0, 3, 0))
        end
    end)
addButton(teleportSection, "TP to Pen", "Teleport ke pen sendiri",
    function()
        local _, _, root = characterParts()
        if root then
            root.CFrame = CFrame.new(
                penPoint() + Vector3.new(0, 3, 0))
        end
    end)
addButton(teleportSection, "TP to Field",
    "Teleport ke garis field", function()
        local _, _, root = characterParts()
        if root then
            local line = separationPos()
            root.CFrame = CFrame.new(
                line + Vector3.new(15, 3, 0))
        end
    end)
addButton(teleportSection, "Reset Character",
    "Reset karakter", function()
        local _, humanoid = characterParts()
        if humanoid then humanoid.Health = 0 end
    end)

-- ESP tab
local espTab = makeTab("ESP", "eye")
local espSection = makeSection(espTab, "ESP", "Left")
addToggle(espSection, "Egg ESP",
    "Nama + value telur field (80 terbaik)", "eggEsp",
    function(enabled)
        if not enabled then clearEggEsp() end
    end)
addValueInput(espSection, "ESP Min Value",
    "Hanya telur di atas value ini", "espMin")
addToggle(espSection, "Player ESP",
    "Highlight + nama + jarak player", "playerEsp")
addToggle(espSection, "Guard ESP",
    "Highlight guard tiap area", "guardEsp")
addToggle(espSection, "ESP Own Base Eggs",
    "Label telur pen sendiri", "espOwn")
addToggle(espSection, "ESP Other Base Eggs",
    "Label telur pen player lain", "espOther")
addDropdown(espSection, "ESP Min Rarity",
    "Rarity minimum di ESP", "espMinRarity", rarityOptions)
addSlider(espSection, "ESP Distance",
    "Jarak maksimum label ESP", "espDistance", 100, 3000, 50)
addToggle(espSection, "ESP Show Value",
    "Tampilkan value di label", "espShowValue")
addToggle(espSection, "ESP Show Rarity",
    "Tampilkan rarity di label", "espShowRarity")
addToggle(espSection, "ESP Show Mutation",
    "Tampilkan mutation di label", "espShowMutation")

-- Server tab
local serverTab = makeTab("Server", "server")
local serverSection = makeSection(serverTab, "Server", "Left")
local serverParagraph = addParagraph(serverSection, "Server Info",
    "Players: " .. #Players:GetPlayers()
    .. "\nJobId: " .. tostring(game.JobId):sub(1, 18) .. "...")
addButton(serverSection, "Server Hop",
    "Pindah server publik lain", function()
        State.serverHop()
    end)
addButton(serverSection, "Rejoin", "Rejoin server ini", function()
    TeleportService:TeleportToPlaceInstance(
        game.PlaceId, game.JobId, player)
end)
addDropdown(serverSection, "Hop Mode",
    "Server tujuan hop", "hopMode",
    { "Least Players", "Most Players", "Random" })
addToggle(serverSection, "Auto Hop Finder",
    "Hop kalau tidak ada telur match filter steal", "autoHop")
addSlider(serverSection, "Hop Delay",
    "Detik tanpa telur match sebelum hop", "hopDelay", 5, 120, 5)
addToggle(serverSection, "Auto Rejoin Disconnect",
    "Rejoin otomatis kalau disconnect", "autoRejoin",
    function(enabled)
        if enabled then
            local guiService = game:GetService("GuiService")
            connect(guiService.ErrorMessageChanged, function()
                if CFG.autoRejoin and State.alive then
                    task.wait(2)
                    pcall(function()
                        TeleportService:TeleportToPlaceInstance(
                            game.PlaceId, game.JobId, player)
                    end)
                end
            end)
        end
    end)
addTextInput(serverSection, "Join Job ID",
    "Paste JobId lalu tekan Join", "joinJobId", "JobId...")
addButton(serverSection, "Join Job ID Now",
    "Teleport ke JobId di atas", function()
        local jobId = tostring(CFG.joinJobId or "")
        if jobId ~= "" then
            TeleportService:TeleportToPlaceInstance(
                game.PlaceId, jobId, player)
        end
    end)
addButton(serverSection, "Copy JobId", "Copy JobId ke clipboard",
    function()
        if type(setclipboard) == "function" then
            setclipboard(game.JobId)
            notify("Louis Hub", "JobId copied")
        end
    end)


-- Automation tab
local automationTab = makeTab("Automation", "gear")
local favSection = makeSection(automationTab, "Auto Favorite", "Left")
addToggle(favSection, "Auto Favorite Pet",
    "Favorite pet sesuai rule di bawah", "fav")
addDropdown(favSection, "Favorite Rule",
    "Match any / all rule", "favRule",
    { "Match Any", "Match All" })
addDropdown(favSection, "Favorite Min Rarity",
    "Off = skip rule rarity", "favMinRarity",
    { "Off", table.unpack(RARITIES) })
addValueInput(favSection, "Min Favorite Value",
    "0 = skip rule value", "favMinValue")
addToggle(favSection, "Favorite Mutated",
    "Rule: pet punya mutation", "favMutated")
addTextInput(favSection, "Always Favorite Species",
    "Nama pet pisah koma", "favSpecies", "cth: Dragon")
addToggle(favSection, "Auto Favorite Equipped",
    "Pet equipped selalu favorite", "favEquipped")
addToggle(favSection, "Auto Unfavorite Equipped",
    "Pet equipped selalu unfavorite", "unfavEquipped")
addButton(favSection, "Favorite Pets Now",
    "Jalankan rule favorite sekali", function()
        notify("Louis Hub", "Updated " .. runFavorite("rules")
            .. " pet(s)")
    end)
addButton(favSection, "Favorite Equipped Now",
    "Favorite semua pet equipped", function()
        runFavorite("equipped")
    end)
addButton(favSection, "Unfavorite Equipped Now",
    "Unfavorite semua pet equipped", function()
        runFavorite("unequipped")
    end)

local fuseSection = makeSection(automationTab, "Auto Fuse", "Right")
addToggle(fuseSection, "Auto Fuse Machine",
    "Fuse 3 pet sama jadi telur, nonstop", "fuse")
addDropdown(fuseSection, "Fuse Priority",
    "Grup mana duluan", "fusePriority",
    { "Lowest Rarity First", "Highest Rarity First",
        "Most Copies First", "Lowest Value First" })
addDropdown(fuseSection, "Max Rarity To Fuse",
    "Rarity di atas ini tidak di-fuse", "fuseMaxRarity", RARITIES)
addTextInput(fuseSection, "Specific Species To Fuse",
    "Kosong = semua species", "fuseSpecies", "cth: Cat, Dog")
addToggle(fuseSection, "Skip Mutated Pets",
    "Pet mutation tidak di-fuse", "fuseSkipMutated")
addToggle(fuseSection, "Eject Incomplete Slots",
    "Keluarkan pet nyangkut di mesin", "fuseEject")
addToggle(fuseSection, "Use Highest Value Pets",
    "Mati = pakai pet value terendah dulu", "fuseUseHighest")
addButton(fuseSection, "Fuse Now",
    "Fuse satu grup sekarang", function() runFuse() end)

local mutateSection = makeSection(automationTab, "Auto Mutate", "Right")
addToggle(mutateSection, "Auto Mutate",
    "Pakai item mutation ke pet terbaik", "mutate")
addMulti(mutateSection, "Mutations To Use",
    "Item mutation yang boleh dipakai", "mutateList",
    MUTATION_NAMES)
addDropdown(mutateSection, "Mutate Min Rarity",
    "Rarity minimum pet target", "mutateMinRarity", rarityOptions)
addValueInput(mutateSection, "Mutate Min Value",
    "Value minimum pet target", "mutateMinValue")
addTextInput(mutateSection, "Mutate Target Species",
    "Kosong = semua species", "mutateSpecies", "cth: Dragon")
addButton(mutateSection, "Mutate Now",
    "Mutate satu pet sekarang", function() runMutate() end)

-- Events tab
local eventsTab = makeTab("Events", "star")
local eventSection = makeSection(eventsTab, "Admin Abuse", "Left")
addToggle(eventSection, "Auto Catch Shooting Star",
    "Kejar + hold + catch shooting star", "star")
addToggle(eventSection, "Auto Capture Event Egg",
    "Ambil telur capture, terbang bawa kabur", "capture")
addToggle(eventSection, "Take It From Holder",
    "Rebut capture egg dari yang bawa", "capTake")
addSlider(eventSection, "Hold Height",
    "Ketinggian bawa capture egg", "capHeight", 20, 120, 5)
addToggle(eventSection, "Auto Banjo Cricket",
    "Claim banjo cricket berkala", "banjo")
addButton(eventSection, "Claim Banjo Now",
    "Claim banjo sekarang", function()
        local ok, result = invokeRemote(
            "RF/BanjoCricket/AskClaim")
        notify("Louis Hub", ok and result == true
            and "Banjo claimed" or "Banjo belum bisa claim")
    end)

local butterflySection = makeSection(
    eventsTab, "Butterfly Bloom", "Right")
addToggle(butterflySection, "Auto Trade Up",
    "Trade up butterfly kalau 10+", "butterflyTrade")
addToggle(butterflySection, "Auto Craft Essence",
    "Craft essence kalau butterfly 20+", "butterflyCraft")
addButton(butterflySection, "Trade Up Now",
    "Trade up sekali", function()
        local was = CFG.butterflyTrade
        CFG.butterflyTrade = true
        runButterfly()
        CFG.butterflyTrade = was
    end)
addButton(butterflySection, "Craft Essence Now",
    "Craft essence sekali", function()
        local was = CFG.butterflyCraft
        CFG.butterflyCraft = true
        runButterfly()
        CFG.butterflyCraft = was
    end)
addButton(butterflySection, "Claim Net Now",
    "Claim butterfly net", function()
        local ok, result = invokeRemote(
            "RF/Butterflies/AskClaimNet")
        notify("Louis Hub", ok and result == true
            and "Net claimed" or "Net gagal claim")
    end)

-- Predictor tab
local predictorTab = makeTab("Predictor", "chart")
local predictorSection = makeSection(
    predictorTab, "Egg Predictor", "Left")
local predictorParagraph = addParagraph(
    predictorSection, "Predictor", "Loading...")
addButton(predictorSection, "Refresh Predictor",
    "Update top eggs + fuse + inventory", function()
        setParagraph(predictorParagraph, predictorText())
    end)
local webhookSection = makeSection(
    predictorTab, "Discord Webhook", "Right")
addTextInput(webhookSection, "Webhook URL",
    "URL webhook Discord kamu", "webhookUrl",
    "https://discord.com/api/webhooks/...")
addToggle(webhookSection, "Ping Everyone",
    "Ping @everyone di webhook", "webhookPing")
addValueInput(webhookSection, "Webhook Min Value",
    "Hanya post telur di atas value ini", "webhookMin")
addButton(webhookSection, "Test Webhook",
    "Kirim pesan test", function()
        State.webhook("Test Egg", nil)
        notify("Louis Hub", "Webhook test sent")
    end)

-- Misc tab
local miscTab = makeTab("Misc", "wrench")
local miscSection = makeSection(miscTab, "Performance", "Left")
addToggle(miscSection, "Optimizer",
    "Matikan efek + turunkan kualitas render", "optimizer",
    function(enabled) applyOptimizer(enabled) end)
addToggle(miscSection, "Hide Game UI",
    "Sembunyikan UI game", "hideGameUi",
    function(enabled) applyHideGameUi(enabled) end)
addToggle(miscSection, "Disable 3D Render",
    "Matikan render 3D, hemat FPS/baterai", "disable3d",
    function(enabled)
        pcall(function()
            RunService:Set3dRenderingEnabled(not enabled)
        end)
    end)
addToggle(miscSection, "Show FPS And Ping",
    "Tampilkan FPS/ping/session di status", "showFps")
addButton(miscSection, "Stop All Automation",
    "Matikan semua toggle farm/event", function()
        for key, value in pairs(CFG) do
            if type(value) == "boolean" then CFG[key] = false end
        end
        CFG.keepMutated = true
        CFG.keepMutatedEggs = true
        CFG.fuseSkipMutated = true
        CFG.fuseEject = true
        CFG.capTake = true
        CFG.espShowValue = true
        CFG.espShowRarity = true
        CFG.espShowMutation = true
        saveConfig()
        setStatus("All automation stopped, re-execute "
            .. "buat refresh toggle UI")
        notify("Louis Hub", "All automation stopped")
    end)

-- Info tab
local infoTab = makeTab("Info", "info")
local infoSection = makeSection(infoTab, "Louis Hub", "Left")
addParagraph(infoSection, "Version",
    "Steal An Egg own script v2\nRemote ketemu: "
    .. remoteCount() .. "\nConfig: " .. CONFIG_PATH)
addButton(infoSection, "Dump Bahan",
    "Tulis remote/modul/record ke " .. DUMP_PATH
    .. " + copy clipboard", function()
        local lines = dumpBahan()
        notify("Louis Hub", "Dump selesai: " .. lines
            .. " baris di " .. DUMP_PATH)
    end)
addButton(infoSection, "Export Config",
    "Copy config JSON ke clipboard", function()
        if type(setclipboard) == "function" then
            setclipboard(HttpService:JSONEncode(CFG))
            notify("Louis Hub", "Config copied")
        end
    end)
addButton(infoSection, "Reset Config",
    "Hapus config, balik default pas re-execute", function()
        if type(delfile) == "function" then
            pcall(delfile, CONFIG_PATH)
        end
        notify("Louis Hub", "Config reset, re-execute script")
    end)
addButton(infoSection, "Unload", "Matikan script + tutup UI",
    function()
        if type(environment.LouisHubSAECleanup) == "function" then
            environment.LouisHubSAECleanup()
        end
    end)

-- Status updater
loopSafe("Status", function()
    task.wait(1)
    local save = saveData()
    local money = save and tonumber(save.Money) or 0
    local placed, bag = placedAndBag()
    local records = fieldRecords()
    local fieldCount, best = 0, nil
    for uid, record in pairs(records) do
        if type(record) == "table"
            and (record.State == "Slot" or record.State == "Dropped") then
            fieldCount = fieldCount + 1
            local egg = normalize(record, record.Uid or uid)
            if egg and (not best or egg.value > best.value) then
                best = egg
            end
        end
    end
    local remain = resetIn()
    local text = State.status
        .. "\nStolen " .. State.stolen
        .. " | Placed " .. State.placed
        .. " | Hatched " .. State.hatched
        .. " | Sold " .. State.sold
        .. "\nCash $" .. fmtValue(money)
        .. " | Pen " .. placed .. "/30"
        .. " | Bag " .. #bag .. " egg(s)"
        .. "\nField " .. fieldCount .. " egg(s)"
        .. (best and (" | Best " .. best.name .. " $"
            .. fmtValue(best.value) .. "/s") or "")
        .. "\n" .. (isNight() and "Night" or "Day")
        .. (remain and (" | Reset in " .. remain .. "s") or "")
        .. (State.carrying and " | Carrying egg" or "")
        .. (CFG.showFps and ("\nFPS "
            .. math.floor(1 / math.max(
                RunService.RenderStepped:Wait(), 0.001))
            .. " | Ping " .. math.floor(
                player:GetNetworkPing() * 1000) .. "ms"
            .. " | Session " .. math.floor(
                (os.clock() - State.startedAt) / 60) .. "m")
            or "")
    setParagraph(statusParagraph, text)
    State.predictorTick = (State.predictorTick or 0) + 1
    if predictorParagraph and State.predictorTick % 5 == 1 then
        setParagraph(predictorParagraph, predictorText())
    end
    setParagraph(serverParagraph,
        "Players: " .. #Players:GetPlayers()
        .. "\nJobId: " .. tostring(game.JobId):sub(1, 18) .. "...")
end)

-- Cleanup / unload
environment.LouisHubSAECleanup = function()
    State.alive = false
    for _, conn in ipairs(State.connections) do
        pcall(function() conn:Disconnect() end)
    end
    clearEggEsp()
    CFG.playerEsp = false
    updatePlayerEsp()
    CFG.espOwn = false
    CFG.espOther = false
    updateBaseEsp()
    CFG.guardEsp = false
    updateGuardEsp()
    stopFly()
    setNoclip(false)
    applyOptimizer(false)
    applyHideGameUi(false)
    applyInstantPrompts(false)
    applyAntiTrap(false)
    pcall(function()
        RunService:Set3dRenderingEnabled(true)
    end)
    if espFolder then espFolder:Destroy() end
    local _, humanoid = characterParts()
    if humanoid then humanoid.WalkSpeed = 16 end
    pcall(function() Window:Destroy() end)
    environment.LouisHubSAECleanup = nil
end

if CFG.optimizer then applyOptimizer(true) end
if CFG.hideGameUi then applyHideGameUi(true) end
if CFG.instantPrompts then applyInstantPrompts(true) end
if CFG.antiTrap then applyAntiTrap(true) end
setStatus("Loaded, " .. remoteCount() .. " remote ketemu")
notify("Louis Hub", "Steal An Egg v2 loaded, "
    .. remoteCount() .. " remote")
logLine("loaded remote=" .. remoteCount())
;(function()

-- ============================================================
-- v3: Fishing/Alien Lagoon, Christmas Mine/Quest/Monsters,
-- Krampus, Santa Workshop, Island Wars, Invisibility, Rotation
-- Bahan remote/module dari dump Chilli (lihat header).
-- ============================================================

local CollectionService = game:GetService("CollectionService")

local V3_DEFAULTS = {
    fish = false, fishLagoon = true, fishRod = true,
    fishMastery = true, fishSpot = "Auto",
    xmQuest = false, xmWorms = false, xmWTrade = true,
    xmMine = false, xmDeep = false, xmBox = true,
    xmExch = false, xmMon = false, xmSpirit = true,
    xmRocks = {}, xmMons = {},
    kb = false, kbJoin = false, kbPass = true,
    ws = false, wsMon = true, wsCraft = true, wsMile = true,
    ciw = false, invis = false,
    rot = false, rotMin = 10, rotSet = {},
}
for key, value in pairs(V3_DEFAULTS) do
    if CFG[key] == nil then CFG[key] = value end
end
do
    local ok, decoded = pcall(function()
        if type(isfile) == "function" and type(readfile) == "function"
            and isfile(CONFIG_PATH) then
            return HttpService:JSONDecode(readfile(CONFIG_PATH))
        end
    end)
    if ok and type(decoded) == "table" then
        for key in pairs(V3_DEFAULTS) do
            local value = decoded[key]
            if value ~= nil and type(value) == type(CFG[key]) then
                CFG[key] = value
            end
        end
    end
end

local function reqPath(path)
    local node = ReplicatedStorage
    for part in path:gmatch("[^%.]+") do
        node = node and node:FindFirstChild(part)
    end
    if not node then return nil end
    local ok, result = pcall(require, node)
    if ok and type(result) == "table" then return result end
    return nil
end

local function rootPos()
    local _, _, root = characterParts()
    return root and root.Position or nil
end

local function tpTo(pos, lookAt)
    local _, _, root = characterParts()
    if not root then return end
    if lookAt then
        root.CFrame = CFrame.lookAt(pos,
            Vector3.new(lookAt.X, pos.Y, lookAt.Z))
    else
        root.CFrame = CFrame.new(pos) * (root.CFrame - root.Position)
    end
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
end

-- gerak lurus noclip, speed stud/detik
local function flyTo2(target, speed, timeout, aliveFn)
    speed = speed or 220
    timeout = timeout or 30
    aliveFn = aliveFn or function() return true end
    local deadline = os.clock() + timeout
    setNoclip(true)
    local arrived = false
    while State.alive and aliveFn() and os.clock() < deadline do
        local _, humanoid, root = characterParts()
        if not root or not humanoid or humanoid.Health <= 0 then break end
        local delta = target - root.Position
        if delta.Magnitude <= 3 then arrived = true break end
        local dt = RunService.Heartbeat:Wait()
        local step = math.min(delta.Magnitude, speed * dt)
        tpTo(root.Position + delta.Unit * step, target)
    end
    if not CFG.noclip then setNoclip(false) end
    return arrived
end

local function waitAlive(seconds, aliveFn)
    local deadline = os.clock() + seconds
    while os.clock() < deadline do
        if not State.alive or (aliveFn and not aliveFn()) then
            return false
        end
        task.wait(0.1)
    end
    return State.alive
end

local function triggerPrompt(prompt)
    if not prompt then return false end
    if type(fireproximityprompt) == "function" then
        local ok = pcall(fireproximityprompt, prompt)
        if ok then return true end
    end
    pcall(function()
        prompt:InputHoldBegin()
        task.wait(prompt.HoldDuration + 0.1)
        prompt:InputHoldEnd()
    end)
    return true
end

local function findPrompt(root, name)
    if not root then return nil end
    for _, node in ipairs(root:GetDescendants()) do
        if node:IsA("ProximityPrompt")
            and (not name or node.Name == name) then
            return node
        end
    end
    if root:IsA("ProximityPrompt") then return root end
    return nil
end

local function allTools()
    local out = {}
    local containers = { player.Character,
        player:FindFirstChildOfClass("Backpack") }
    for _, container in ipairs(containers) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") then table.insert(out, tool) end
            end
        end
    end
    return out
end

local function toolById(id)
    for _, tool in ipairs(allTools()) do
        if tool:GetAttribute("ItemId") == id
            or tool:GetAttribute("GearName") == id then
            return tool
        end
    end
    return nil
end

-- ayun senjata apa saja (bukan rod/pickaxe/shovel/relic/egg)
local lastSwing = 0
local function swingWeapon()
    if os.clock() - lastSwing < 0.35 then return end
    lastSwing = os.clock()
    local skip = { "rod", "pickaxe", "shovel", "relic", "egg" }
    for _, tool in ipairs(allTools()) do
        local name = (tool:GetAttribute("GearName") or tool.Name):lower()
        local bad = false
        for _, word in ipairs(skip) do
            if name:find(word, 1, true) then bad = true break end
        end
        if not bad then
            if equipTool(tool) then
                pcall(function() tool:Activate() end)
            end
            return
        end
    end
end

-- ============================================================
-- Rotation: gantian task tiap rotMin menit
-- ============================================================
local ROT_TASKS = { "Fishing", "Treadmill" }
local function rotAllows(name)
    if not CFG.rot then return true end
    local active = {}
    for _, taskName in ipairs(ROT_TASKS) do
        if table.find(CFG.rotSet, taskName) then
            table.insert(active, taskName)
        end
    end
    if #active == 0 then return true end
    local slot = math.floor(os.clock()
        / math.max(CFG.rotMin, 1) / 60) % #active + 1
    return active[slot] == name
end
State.rotAllows = rotAllows

-- ============================================================
-- Christmas world helpers
-- ============================================================
local function inXmas()
    local pos = rootPos()
    if not pos then return false end
    if pos.Y > 1000 then return State.wasXmas == true end
    local inside = pos.Z > 12000 and pos.Z < 17000
        and pos.X > -1000 and pos.X < 5500
        and workspace:FindFirstChild("ChristmasWorld") ~= nil
    State.wasXmas = inside
    return inside
end

local function inMine()
    return player:GetAttribute("MiningFloor") ~= nil
end

local function crossPortal(hitbox, doneFn, aliveFn)
    if not hitbox then return false end
    flyTo2(hitbox.Position + Vector3.new(0, 3, 0), 300, 25, aliveFn)
    local axis = hitbox.Size.X > hitbox.Size.Z
        and hitbox.CFrame.LookVector or hitbox.CFrame.RightVector
    local reach = math.max(hitbox.Size.X, hitbox.Size.Z) / 2 + 6
    for _, sign in ipairs({ 1, -1, 1, -1 }) do
        if doneFn() then return true end
        local target = hitbox.Position
            + Vector3.new(axis.X, 0, axis.Z) * reach * sign
            + Vector3.new(0, 3, 0)
        flyTo2(target, 160, 6, aliveFn)
        if waitAlive(1.2, aliveFn) and doneFn() then return true end
    end
    return doneFn()
end

local function enterXmas(aliveFn)
    if inXmas() then return true end
    local portal = nil
    for _, node in ipairs(workspace:GetDescendants()) do
        if node.Name == "WinterBiomePortal" then
            portal = node:FindFirstChild("Hitbox", true)
            break
        end
    end
    if not portal or not portal:IsA("BasePart") then
        setStatus("Christmas portal tidak ketemu")
        return false
    end
    setStatus("Going into Christmas World")
    return crossPortal(portal, inXmas, aliveFn)
end

local function leaveXmas(aliveFn)
    if not inXmas() then return true end
    local world = workspace:FindFirstChild("ChristmasWorld")
    local start = world and world:FindFirstChild("StartingArea")
    local exit = start and start:FindFirstChild("ExitHitbox", true)
    if not exit or not exit:IsA("BasePart") then return false end
    setStatus("Leaving Christmas World")
    return crossPortal(exit,
        function() return not inXmas() end, aliveFn)
end

-- spot quest: MiningBiome<name> attribute di ReplicatedStorage
local function biomePos(name)
    local cf = ReplicatedStorage:GetAttribute("MiningBiome" .. name)
    if typeof(cf) == "CFrame" then return cf.Position end
    return nil
end

local function miningAsk(action)
    local ok, result = invokeRemote("RF/Mining/AskState",
        action)
    if ok and type(result) == "table" then return result end
    return { Ok = false }
end

local function miningState()
    local save = saveData()
    local mining = save and type(save.Mining) == "table"
        and save.Mining or {}
    return mining
end

-- ============================================================
-- Christmas Mine quest + Gummy Worms
-- ============================================================
local wormState = { list = {}, syncAt = 0, skip = {} }
task.spawn(function()
    local net = ReplicatedStorage:WaitForChild("Packages", 30)
    net = net and net:WaitForChild("Networking", 30)
    local floor = net and net:WaitForChild("RE/Mining/Floor", 30)
    if floor then
        connect(floor.OnClientEvent, function(kind, data)
            if type(kind) ~= "string" then return end
            if kind == "WormsClear" then
                table.clear(wormState.list)
            elseif kind == "WormGone" or kind == "WormPicked" then
                if type(data) == "table" and data.Id then
                    wormState.list[data.Id] = nil
                end
            elseif kind:sub(1, 4) == "Worm" and type(data) == "table"
                and data.Id then
                wormState.list[data.Id] = data
            end
        end)
    end
end)

local function wormCount()
    return tonumber(miningState().Worms)
        or tonumber(player:GetAttribute("MiningWorms")) or 0
end

local function wormSync()
    local result = miningAsk({ Action = "Resync" })
    if type(result.Worms) == "table" then
        table.clear(wormState.list)
        for _, worm in pairs(result.Worms) do
            if type(worm) == "table" and worm.Id then
                wormState.list[worm.Id] = worm
            end
        end
    end
    wormState.syncAt = os.clock()
end

local function wormPos(worm)
    if typeof(worm.Position) == "Vector3" then
        return worm.Position
    end
    return nil
end

local function nearestWorm()
    local pos = rootPos()
    if not pos then return nil end
    local best, bestDist = nil, math.huge
    for id, worm in pairs(wormState.list) do
        local at = wormPos(worm)
        if at and os.clock() > (wormState.skip[id] or 0) then
            local dist = (at - pos).Magnitude
            if dist < bestDist then best, bestDist = worm, dist end
        end
    end
    return best
end

local function huntWorms(aliveFn)
    local shovel = findTool({ "bountyshove", "shovel" })
    if not shovel then
        setStatus("Christmas: no Bounty Shovel, talk to Pepper first")
        return false
    end
    local deadline = os.clock() + 25
    while aliveFn() and os.clock() < deadline do
        local worm = nearestWorm()
        if not worm then return true end
        equipTool(shovel)
        local at = wormPos(worm)
        if at then tpTo(at + Vector3.new(3, 3, 0), at) end
        if worm.State == "Burrow" then
            miningAsk({ Action = "Dig", Id = worm.Id, At = at })
        elseif worm.State == "BellyUp" or worm.State == "Flip" then
            miningAsk({ Action = "Hit", Id = worm.Id })
        elseif worm.State == "Defeated" then
            local result = miningAsk(
                { Action = "Pickup", Id = worm.Id })
            if result.Ok then
                wormState.list[worm.Id] = nil
                setStatus("Christmas: caught a Gummy Worm ("
                    .. wormCount() .. ")")
            end
        end
        task.wait(0.42)
        wormSync()
    end
    local worm = nearestWorm()
    if worm then wormState.skip[worm.Id] = os.clock() + 90 end
    return true
end

local function questStage()
    local mining = miningState()
    if mining.Pickaxe
        or player:GetAttribute("MiningHasPickaxe") == true then
        return nil
    end
    if mining.Opened then return "Enter" end
    if mining.Shown then return "Blast" end
    if mining.Bomb then return "Show" end
    if not mining.Started then return "Flint" end
    if not mining.Shovel then return "Pippa" end
    return wormCount() >= 20 and "Trade" or "Hunt"
end

local function goSpot(name, aliveFn)
    local at = biomePos(name)
    if not at then
        setStatus("Christmas spot " .. name .. " tidak ketemu")
        return false
    end
    return flyTo2(at + Vector3.new(0, 4, 0), 260, 30, aliveFn)
end

local function talkSpot(spot, action, aliveFn)
    if not goSpot(spot, aliveFn) then return { Ok = false } end
    waitAlive(0.4, aliveFn)
    return miningAsk(action)
end

local function enterMine(aliveFn)
    if inMine() then return true end
    if not enterXmas(aliveFn) then return false end
    local at = biomePos("MineEntrance")
    if at then flyTo2(at + Vector3.new(0, 3, 0), 300, 30, aliveFn) end
    local result = miningAsk({ Action = "EnterMine" })
    if not result.Ok and not inMine() then
        setStatus("Christmas: mine did not open ("
            .. tostring(result.Message) .. ")")
        return false
    end
    return waitAlive(1, aliveFn)
end

local function leaveMine(aliveFn)
    if not inMine() then return true end
    setStatus("Leaving the mine")
    for _ = 1, 3 do
        local key = player:GetAttribute("MiningFloor")
        if key then
            local result = miningAsk(
                { Action = "Surface", Key = key, Lift = false })
            if not result.Ok then
                miningAsk({ Action = "Surface", Key = key,
                    Lift = true })
            end
        end
        if waitAlive(2, aliveFn) and not inMine() then
            return true
        end
    end
    return not inMine()
end

local function runXmQuest(aliveFn)
    local stage = questStage()
    if not stage then return end
    if not enterXmas(aliveFn) then return end
    if stage == "Flint" then
        setStatus("Christmas quest: talking to Flint")
        talkSpot("FlintVillage", { Action = "TalkVillage" }, aliveFn)
        miningAsk({ Action = "StartQuest" })
    elseif stage == "Pippa" or stage == "Trade" then
        setStatus("Christmas quest: Pepper")
        talkSpot("PippaSpot", { Action = "TalkPippa" }, aliveFn)
        if stage == "Trade" then miningAsk({ Action = "Trade" }) end
    elseif stage == "Hunt" then
        if not nearestWorm() then
            goSpot("PippaSpot", aliveFn)
            wormSync()
        end
        setStatus("Christmas quest: Gummy Worms "
            .. wormCount() .. "/20")
        huntWorms(aliveFn)
    elseif stage == "Show" then
        setStatus("Christmas quest: showing Flint the bomb")
        talkSpot("FlintVillage", { Action = "TalkVillage" }, aliveFn)
        miningAsk({ Action = "ShowBomb" })
    elseif stage == "Blast" then
        setStatus("Christmas quest: blowing the seal")
        if goSpot("MineEntrance", aliveFn) then
            waitAlive(0.4, aliveFn)
            miningAsk({ Action = "Blast" })
            waitAlive(4, aliveFn)
        end
    elseif stage == "Enter" then
        if enterMine(aliveFn) then
            setStatus("Christmas quest: Flint's pickaxe")
            waitAlive(1, aliveFn)
            miningAsk({ Action = "TalkFloor" })
            miningAsk({ Action = "Pickaxe" })
        end
    end
end

-- ============================================================
-- Christmas Mine (auto mine + elevator + exchange)
-- ============================================================
local ROCK_KINDS = { "Stone", "Coal", "Copper", "Iron",
    "FrostCrystal", "CandyOre", "Gold", "Gem", "StarlightOre",
    "Relic", "ChristmasCore", "Crate", "Barrel", "Present" }
local BOX_KINDS = { Crate = true, Barrel = true, Present = true }

local function mineFloorModel()
    local key = player:GetAttribute("MiningFloor")
    local world = workspace:FindFirstChild("MiningWorld")
    if not key or not world then return nil end
    for _, child in ipairs(world:GetChildren()) do
        if child:GetAttribute("MiningFloorKey") == key then
            return child
        end
    end
    return nil
end

local function rockWanted(kind)
    if #CFG.xmRocks == 0 then return true end
    return table.find(CFG.xmRocks, kind) ~= nil
end

local rockSkip = {}
local function nearestRock()
    local floor = mineFloorModel()
    local pos = rootPos()
    if not floor or not pos then return nil end
    local best, bestScore = nil, math.huge
    for _, node in ipairs(floor:GetDescendants()) do
        local kind = node:GetAttribute("RockType")
        if kind and node:GetAttribute("MiningBroken") ~= true
            and rockWanted(kind)
            and os.clock() > (rockSkip[node] or 0) then
            local at = node:IsA("BasePart") and node.Position
                or node:IsA("Model") and node:GetPivot().Position
            if at then
                local dist = (at - pos).Magnitude
                local score = dist
                if CFG.xmBox and BOX_KINDS[kind] then
                    score = dist - 500
                end
                if score < bestScore then
                    best, bestScore = node, score
                end
            end
        end
    end
    return best
end

local swingRemote = nil
local function mineSwing(rockId)
    if not swingRemote then
        local net = ReplicatedStorage:FindFirstChild("Packages")
        net = net and net:FindFirstChild("Networking")
        swingRemote = net and net:FindFirstChild("RE/Mining/Swing")
    end
    if swingRemote then
        pcall(function() swingRemote:FireServer("Rock", rockId) end)
    end
end

local function breakRock(rock, aliveFn)
    local at = rock:IsA("BasePart") and rock.Position
        or rock:GetPivot().Position
    local size = rock:IsA("BasePart")
        and math.max(rock.Size.X, rock.Size.Z) / 2 or 3
    local pos = rootPos()
    local dir = pos and (pos - at) or Vector3.new(1, 0, 0)
    dir = Vector3.new(dir.X, 0, dir.Z)
    if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
    local stand = at + dir.Unit * (size + 3)
    stand = Vector3.new(stand.X, at.Y + 2, stand.Z)
    if not flyTo2(stand, 200, 15, aliveFn) then
        rockSkip[rock] = os.clock() + 30
        return
    end
    setStatus("Mine: breaking "
        .. tostring(rock:GetAttribute("RockType") or "rock"))
    local pickaxe = toolById("MiningPickaxe")
        or findTool({ "pickaxe" })
    if pickaxe then equipTool(pickaxe) end
    local lastHealth = rock:GetAttribute("MiningHealth")
    local lastChange = os.clock()
    local deadline = os.clock() + 20
    while aliveFn() and rock.Parent
        and rock:GetAttribute("MiningBroken") ~= true
        and os.clock() < deadline do
        tpTo(stand, at)
        local rockId = rock:GetAttribute("MiningRockId")
        if type(rockId) == "number" then mineSwing(rockId) end
        if pickaxe then
            pcall(function() pickaxe:Activate() end)
        end
        local health = rock:GetAttribute("MiningHealth")
        if health ~= lastHealth then
            lastHealth, lastChange = health, os.clock()
        elseif os.clock() - lastChange > 3 then
            rockSkip[rock] = os.clock() + 60
            break
        end
        task.wait(0.32)
    end
end

local function flintTalk(aliveFn)
    local floor = mineFloorModel()
    local cf = floor and floor:GetAttribute("FlintAt")
    if typeof(cf) == "CFrame" then
        flyTo2(cf.Position + Vector3.new(0, 3, 0), 200, 15, aliveFn)
    end
    waitAlive(0.4, aliveFn)
    miningAsk({ Action = "TalkFloor" })
end

local function runXmMine(aliveFn)
    if not rotAllows("Christmas Mine") then
        if inMine() then leaveMine(aliveFn) end
        return
    end
    if questStage() then
        runXmQuest(aliveFn)
        return
    end
    if not enterMine(aliveFn) then return end
    local depth = tonumber(player:GetAttribute("MiningDepth")) or 0
    local bag = tonumber(player:GetAttribute("MiningBag")) or 0
    local bagFull = player:GetAttribute("MiningBagFull") == true
        or bag >= 50
    local elevatorOpen = ReplicatedStorage:GetAttribute(
        "MiningElevatorOpen") == true
    local unlocked = player:GetAttribute("MiningUnlocked") == true

    -- exchange candycane mutation di Flint (depth 0)
    if CFG.xmExch and depth == 0 then
        flintTalk(aliveFn)
        if bag > 0 then miningAsk({ Action = "CashIn" }) end
        local key = player:GetAttribute("MiningFloor")
        local shop = key and miningAsk(
            { Action = "FlintShop", Key = key })
        if shop and shop.Ok then
            local cost = tonumber(ReplicatedStorage:GetAttribute(
                "PeppermintExchangeCost")) or 0
            for _ = 1, 20 do
                if not aliveFn() then break end
                local bought = miningAsk({ Action = "FlintBuy",
                    Key = key, Item = "CandyCrystalMutation",
                    Cost = cost })
                if not bought.Ok then
                    setStatus("Mine: exchange "
                        .. tostring(bought.Message or "refused"))
                    break
                end
                setStatus("Mine: +1 Candycane Mutation")
                task.wait(0.3)
            end
        end
        return
    end

    -- jual bag kalau penuh / mau turun elevator
    if depth == 0 and (bagFull
        or (CFG.xmDeep and unlocked and elevatorOpen and bag > 0)) then
        setStatus("Mine: selling the bag to Flint")
        flintTalk(aliveFn)
        miningAsk({ Action = "CashIn" })
        return
    end
    if bagFull and depth > 0 then
        leaveMine(aliveFn)
        return
    end

    -- elevator
    if CFG.xmDeep and depth == 0 then
        if not unlocked then
            local canes = tonumber(miningState().Currency) or 0
            if canes >= 750 then
                flintTalk(aliveFn)
                miningAsk({ Action = "PowerElevator" })
                setStatus("Mine: elevator powered")
            else
                setStatus("Mine: elevator needs 750 Candy Canes ("
                    .. canes .. ")")
            end
            return
        end
        if elevatorOpen and bag == 0 then
            local floor = mineFloorModel()
            local lift = floor and floor:FindFirstChild("Elevator")
            local prompt = findPrompt(lift, "MiningRidePrompt")
                or findPrompt(lift)
            if prompt then
                local parent = prompt.Parent
                local at = parent:IsA("BasePart") and parent.Position
                    or parent:IsA("Attachment")
                    and parent.WorldPosition
                if at then flyTo2(at + Vector3.new(0, 3, 0),
                    200, 15, aliveFn) end
                setStatus("Mine: riding the elevator down")
                triggerPrompt(prompt)
                waitAlive(4, aliveFn)
                return
            end
        end
    end

    -- spirit weapon dari Krampus vault
    if depth > 0 and CFG.xmSpirit
        and player:GetAttribute("SpiritWeaponOwned") ~= true then
        for _, anchor in ipairs(
            CollectionService:GetTagged("SpiritWeaponAnchor")) do
            if anchor:IsA("BasePart")
                and anchor:GetAttribute("MiningFloorKey")
                == player:GetAttribute("MiningFloor") then
                local prompt = findPrompt(anchor,
                    "SpiritWeaponPrompt") or findPrompt(anchor)
                if prompt then
                    setStatus("Mine: Krampus's Vault, "
                        .. "taking the Spirit Weapon")
                    flyTo2(anchor.Position + Vector3.new(0, 3, 0),
                        200, 15, aliveFn)
                    triggerPrompt(prompt)
                    waitAlive(2, aliveFn)
                    return
                end
            end
        end
    end

    -- turun ladder kalau deep
    if CFG.xmDeep and depth > 0 then
        local floor = mineFloorModel()
        local hole = floor and floor:FindFirstChild("LadderHole", true)
        local prompt = findPrompt(hole)
        if prompt then
            local parent = prompt.Parent
            local at = parent:IsA("BasePart") and parent.Position
                or parent:IsA("Attachment") and parent.WorldPosition
            if at then
                flyTo2(at + Vector3.new(0, 3, 0), 200, 15, aliveFn)
            end
            setStatus("Mine: down the ladder")
            triggerPrompt(prompt)
            waitAlive(3.5, aliveFn)
            return
        end
    end

    local rock = nearestRock()
    if rock then
        breakRock(rock, aliveFn)
    else
        setStatus("Mine: no rock here (depth " .. depth
            .. ", bag " .. bag .. ")")
        task.wait(2)
    end
end

-- ============================================================
-- Christmas Monsters
-- ============================================================
local MON_KINDS = { "Gift Trap", "Wicked Tinsel", "Tree Spirit",
    "Gingerman", "Pudding Grudge", "Candlelight Lantern",
    "Dreadcracker", "Mr. Snowball", "Crumbstar", "Bauble Tinker",
    "Coalbelly", "Yule Troll" }
local monHp = {}
task.spawn(function()
    local net = ReplicatedStorage:WaitForChild("Packages", 30)
    net = net and net:WaitForChild("Networking", 30)
    local remote = net
        and net:WaitForChild("URE/ChristmasEvents/Monsters", 30)
    if remote then
        connect(remote.OnClientEvent, function(data)
            if typeof(data) ~= "buffer" then return end
            for i = 0, buffer.len(data) // 22 - 1 do
                local id = buffer.readu16(data, i * 22)
                monHp[id] = buffer.readu16(data, i * 22 + 18)
            end
        end)
    end
end)

local monSkip = {}
local function monAlive(id, model)
    local hp = monHp[id]
    if hp then return hp > 0 end
    return model:GetPivot().Position.Y > -1000
end

local function nearestMonster(nearPos)
    local pos = rootPos()
    if not pos then return nil end
    local runtime = workspace:FindFirstChild(
        "ChristmasEventsRuntime")
    if not runtime then return nil end
    local best, bestDist = nil, math.huge
    for _, model in ipairs(runtime:GetChildren()) do
        local id = model:GetAttribute("MonsterId")
        local name = model:GetAttribute("DisplayName")
        if id and model:IsA("Model") and monAlive(id, model)
            and (#CFG.xmMons == 0
                or table.find(CFG.xmMons, name))
            and os.clock() > (monSkip[id] or 0) then
            local at = model:GetPivot().Position
            if not nearPos or (at - nearPos).Magnitude < 300 then
                local dist = (at - pos).Magnitude
                if dist < bestDist then
                    best, bestDist = model, dist
                end
            end
        end
    end
    return best
end

local BIOMES = { "CandycaneForest", "ChristmasVillage",
    "NutcrackerKingdom", "KrampusCastle" }
local function runXmMonsters(aliveFn)
    if not rotAllows("Christmas Monsters") then return end
    if not enterXmas(aliveFn) then return end
    if inMine() then leaveMine(aliveFn) end
    local monster = nearestMonster()
    if not monster then
        -- keliling biome
        for _, biome in ipairs(BIOMES) do
            if not aliveFn() then return end
            local at = biomePos(biome)
            if at then
                setStatus("Christmas monsters: looking in " .. biome)
                flyTo2(at + Vector3.new(0, 6, 0), 320, 25,
                    function()
                        return aliveFn()
                            and nearestMonster(at) == nil
                    end)
                monster = nearestMonster(at)
                if monster then break end
            end
        end
    end
    if not monster then
        setStatus("Christmas monsters: none up")
        task.wait(3)
        return
    end
    local id = monster:GetAttribute("MonsterId")
    setStatus("Christmas monsters: fighting "
        .. tostring(monster:GetAttribute("DisplayName")
            or "a monster"))
    local deadline = os.clock() + 12
    setNoclip(true)
    while aliveFn() and os.clock() < deadline
        and monster.Parent and monAlive(id, monster) do
        local at = monster:GetPivot().Position
        tpTo(at + Vector3.new(4, 3, 0), at)
        swingWeapon()
        task.wait(0.15)
    end
    if not CFG.noclip then setNoclip(false) end
    if monster.Parent and monAlive(id, monster) then
        monSkip[id] = os.clock() + 30
    end
end

-- ============================================================
-- Krampus Boss
-- ============================================================
local kbState = nil
task.spawn(function()
    local net = ReplicatedStorage:WaitForChild("Packages", 30)
    net = net and net:WaitForChild("Networking", 30)
    local state = net
        and net:WaitForChild("RE/KrampusBoss/State", 60)
    if state then
        connect(state.OnClientEvent, function(data)
            kbState = type(data) == "table" and data or nil
        end)
    end
    local ok, result = invokeRemote("RF/KrampusBoss/AskState")
    if ok and type(result) == "table" and not kbState then
        kbState = result
    end
end)

local function kbInArena()
    local mod = reqPath("Shared.Util.KrampusBoss")
    local pos = rootPos()
    if mod and type(mod.InArena) == "function" and pos then
        local ok, inside = pcall(mod.InArena, pos)
        if ok then return inside == true end
    end
    return kbState ~= nil
        and (kbState.Stage == "Fight"
            or kbState.Stage == "Transition")
        and inXmas()
end

local function runKrampus(aliveFn)
    if CFG.kbPass then
        local save = saveData()
        local pass = save and type(save.Battlepasses) == "table"
            and save.Battlepasses.KrampusPass
        local mod = reqPath("Data.Battlepasses")
            or reqPath("Shared.Util.Battlepass")
        if type(pass) == "table" and mod then
            local ok, def = pcall(mod.Get, "KrampusPass")
            if ok and def then
                local paid = false
                pcall(function()
                    paid = mod.PlayerOwnsPaid(def, player) == true
                end)
                local ok2, claimable = pcall(mod.Claimable,
                    def, pass, paid)
                if ok2 and type(claimable) == "table" then
                    for _, entry in ipairs(claimable) do
                        invokeRemote("RF/Battlepass/AskClaim",
                            def.Id, entry.Level, entry.Track)
                    end
                end
            end
        end
    end
    if not CFG.kb and not CFG.kbJoin then return end
    local stage = kbState and kbState.Stage
    if kbInArena() then
        -- fight: nempel ke boss / tengah arena, ayun terus
        setStatus("Fighting Krampus, phase "
            .. tostring(kbState and kbState.Phase or 1))
        local deadline = os.clock() + 20
        setNoclip(true)
        while aliveFn() and os.clock() < deadline
            and kbInArena() do
            local mod = reqPath("Shared.Util.KrampusBoss")
            local target = nil
            if mod and kbState and kbState.Motion
                and type(mod.PoseAt) == "function" then
                local ok, pose = pcall(mod.PoseAt, kbState.Motion,
                    workspace:GetServerTimeNow())
                if ok and typeof(pose) == "CFrame" then
                    target = pose.Position
                elseif ok and typeof(pose) == "Vector3" then
                    target = pose
                end
            end
            if target then
                tpTo(target + Vector3.new(4, 3, 0), target)
            end
            swingWeapon()
            task.wait(0.15)
        end
        if not CFG.noclip then setNoclip(false) end
        return
    end
    if stage == "Open" or CFG.kb then
        if not enterXmas(aliveFn) then return end
        local mod = reqPath("Shared.Util.KrampusBoss")
        local door = mod and mod.Doorway and mod.Doorway.Center
        if typeof(door) == "Vector3" then
            setStatus("Going to the Krampus Castle door")
            flyTo2(Vector3.new(door.X - 14, door.Y - 22, door.Z),
                320, 30, aliveFn)
            waitAlive(3, aliveFn)
        else
            setStatus("Krampus: door position unknown, "
                .. "stage " .. tostring(stage))
            task.wait(3)
        end
    end
end

-- ============================================================
-- Santa's Workshop
-- ============================================================
local wsState = { got = {}, no = {}, thief = {}, extra = {},
    gold = nil, snap = nil, start = nil, list = {}, key = nil }
local function wsModule()
    return reqPath("Shared.Util.SantasWorkshop")
end
task.spawn(function()
    local net = ReplicatedStorage:WaitForChild("Packages", 30)
    net = net and net:WaitForChild("Networking", 30)
    local state = net
        and net:WaitForChild("RE/SantasWorkshop/State", 60)
    local fx = net and net:WaitForChild("RE/SantasWorkshop/Fx", 60)
    if state then
        connect(state.OnClientEvent, function(data)
            if type(data) == "table" then wsState.snap = data end
        end)
    end
    if fx then
        connect(fx.OnClientEvent, function(kind, data)
            data = type(data) == "table" and data or {}
            if kind == "PickedUp" and data.DropIndex then
                wsState.got[data.DropIndex] = true
                wsState.thief[data.DropIndex] = nil
            elseif kind == "PickupDenied" and data.DropIndex then
                if data.Claimed then
                    wsState.got[data.DropIndex] = true
                end
            elseif kind == "GiftTaken" and data.DropIndex then
                wsState.thief[data.DropIndex] = data.MonsterId
            elseif kind == "GoldenPresent" then
                wsState.gold = data
            elseif kind == "GoldenClear" then
                wsState.gold = nil
            elseif kind == "GoldenGifts" then
                wsState.extra = data
            end
        end)
    end
end)

local function wsFetch()
    local ok, result = invokeRemote("RF/SantasWorkshop/Fetch")
    if not ok or type(result) ~= "table" then return end
    if type(result.Snapshot) == "table" then
        wsState.snap = result.Snapshot
    end
    if type(result.Flight) == "table"
        and result.Flight.StartedAt == wsState.start then
        for index in pairs(result.ClaimedDrops or {}) do
            wsState.got[index] = true
        end
    end
    if type(result.Golden) == "table" then
        wsState.gold = result.Golden
        if type(result.Golden.Gifts) == "table" then
            wsState.extra = result.Golden.Gifts
        end
    end
end

local function wsCraft(aliveFn)
    local mod = wsModule()
    local snap = wsState.snap
    if not mod or not snap then return false end
    local ok, held = pcall(mod.PointsHeld, snap)
    local ok2, config = pcall(mod.Config, snap.Segment)
    if not ok or not ok2 or type(config) ~= "table" then
        return false
    end
    if (tonumber(held) or 0) < (tonumber(config.CraftCost) or 30) then
        return false
    end
    -- pilih material: poin terbesar dulu, pas-pasan
    local need = (tonumber(config.CraftCost) or 30)
        - (tonumber(snap.Progress) or 0)
    local mats = {}
    local ok3, list = pcall(mod.MaterialsFor, snap.Segment)
    if not ok3 or type(list) ~= "table" then return false end
    for _, mat in ipairs(list) do
        local have = tonumber((snap.Materials or {})[mat.Id]) or 0
        if have > 0 and (tonumber(mat.Points) or 0) > 0 then
            table.insert(mats, { id = mat.Id, n = have,
                p = mat.Points })
        end
    end
    table.sort(mats, function(a, b) return a.p > b.p end)
    local deposit = {}
    for _, mat in ipairs(mats) do
        local use = math.min(mat.n, need // mat.p)
        if use > 0 then
            need = need - use * mat.p
            deposit[mat.id] = use
            mat.n = mat.n - use
        end
    end
    if need > 0 then
        for i = #mats, 1, -1 do
            local mat = mats[i]
            if mat.n > 0 and mat.p >= need then
                deposit[mat.id] = (deposit[mat.id] or 0) + 1
                need = 0
                break
            end
        end
    end
    if need > 0 then return false end
    if typeof(mod.WorkshopCFrame) == "CFrame" then
        flyTo2(mod.WorkshopCFrame.Position
            + Vector3.new(0, 4, 14), 300, 25, aliveFn)
    end
    setStatus("Santa's Workshop: crafting toys")
    local ok4, result = invokeRemote(
        "RF/SantasWorkshop/Deposit", deposit)
    if ok4 and type(result) == "table" and result.Ok then
        if type(result.Snapshot) == "table" then
            wsState.snap = result.Snapshot
        end
        setStatus("Santa's Workshop: crafted a toy")
        return true
    end
    setStatus("Santa's Workshop: deposit refused")
    task.wait(5)
    return true
end

local function runWorkshop(aliveFn)
    local mod = wsModule()
    if not mod then return end
    wsFetch()
    if CFG.wsMile and wsState.snap then
        local ok, config = pcall(mod.Config, wsState.snap.Segment)
        if ok and type(config) == "table" then
            for _, milestone in ipairs(config.Milestones or {}) do
                local crafts = tonumber(milestone.Crafts)
                if crafts and crafts
                    <= (tonumber(wsState.snap.TotalCrafts) or 0)
                    and not (wsState.snap.ClaimedMilestones
                        or {})[tostring(crafts)] then
                    local ok2, result = invokeRemote(
                        "RF/SantasWorkshop/ClaimMilestone", crafts)
                    if ok2 and type(result) == "table"
                        and result.Ok then
                        wsState.snap = result.Snapshot
                            or wsState.snap
                        setStatus("Santa's Workshop: claimed "
                            .. crafts .. " toys reward")
                    end
                    task.wait(0.5)
                end
            end
        end
    end
    if not CFG.ws then return end
    if not enterXmas(aliveFn) then return end
    if CFG.wsCraft and wsCraft(aliveFn) then return end
    local ok, flight = pcall(mod.FlightStateAt)
    if not ok or type(flight) ~= "table" then return end
    if flight.StartedAt ~= wsState.start then
        wsState.start = flight.StartedAt
        table.clear(wsState.got)
        table.clear(wsState.no)
        table.clear(wsState.thief)
        wsState.extra = {}
        wsState.gold = nil
    end
    local key = tostring(flight.DropsVersion)
        .. "/" .. tostring(flight.StartedAt)
    if wsState.key ~= key then
        local ok2, drops = pcall(mod.DropsFor, flight)
        wsState.list = ok2 and type(drops) == "table" and drops or {}
        wsState.key = key
    end
    if not flight.Active and not flight.Closing then
        if flight.Crash and flight.Crash.Phase == "Wreck"
            and CFG.wsMon then
            local monster = nearestMonster(
                typeof(mod.CrashSite) == "Vector3"
                and mod.CrashSite or nil)
            if monster then
                local id = monster:GetAttribute("MonsterId")
                local deadline = os.clock() + 10
                setNoclip(true)
                while aliveFn() and os.clock() < deadline
                    and monster.Parent and monAlive(id, monster) do
                    local at = monster:GetPivot().Position
                    tpTo(at + Vector3.new(4, 3, 0), at)
                    swingWeapon()
                    task.wait(0.15)
                end
                if not CFG.noclip then setNoclip(false) end
                return
            end
        end
        setStatus("Santa's Workshop: waiting for sleigh")
        task.wait(3)
        return
    end
    -- golden present dulu
    local gold = wsState.gold
    if gold and typeof(gold.Position) == "Vector3" and not gold.Won then
        setStatus("Santa's Workshop: holding the golden present")
        flyTo2(gold.Position + Vector3.new(0, 3, 0), 320, 15, aliveFn)
        task.wait(0.5)
        return
    end
    local pos = rootPos()
    local now = 0
    pcall(function() now = mod.Now() end)
    if now == 0 then now = workspace:GetServerTimeNow() end
    local best, bestDist, soonest = nil, math.huge, nil
    for _, group in ipairs({ wsState.list, wsState.extra }) do
        for _, drop in ipairs(group) do
            if not wsState.got[drop.Index]
                and not wsState.thief[drop.Index]
                and os.clock() > (wsState.no[drop.Index] or 0)
                and now < (tonumber(drop.ExpireAt) or 0) - 0.3 then
                if now >= (tonumber(drop.LandAt) or 0) - 0.3 then
                    local dist = pos and typeof(drop.LandPos)
                        == "Vector3"
                        and (drop.LandPos - pos).Magnitude
                        or math.huge
                    if dist < bestDist then
                        best, bestDist = drop, dist
                    end
                elseif not soonest
                    or drop.LandAt < soonest.LandAt then
                    soonest = drop
                end
            end
        end
    end
    local target = best or soonest
    if target and typeof(target.LandPos) == "Vector3" then
        setStatus("Santa's Workshop: collecting presents")
        flyTo2(target.LandPos + Vector3.new(0, 3, 0), 340, 12,
            aliveFn)
        if best then
            for _ = 1, 6 do
                if wsState.got[best.Index] then break end
                fireRemote("RE/SantasWorkshop/PickupDrop",
                    best.Index)
                task.wait(0.35)
            end
            if not wsState.got[best.Index] then
                wsState.no[best.Index] = os.clock() + 10
            end
        end
        return
    end
    -- monster pencuri present
    if CFG.wsMon then
        for index, monsterId in pairs(wsState.thief) do
            local runtime = workspace:FindFirstChild(
                "ChristmasEventsRuntime")
            if runtime then
                for _, model in ipairs(runtime:GetChildren()) do
                    if model:GetAttribute("MonsterId") == monsterId
                        and monAlive(monsterId, model) then
                        setStatus("Santa's Workshop: beating "
                            .. "the monster with the present")
                        local deadline = os.clock() + 10
                        setNoclip(true)
                        while aliveFn()
                            and os.clock() < deadline
                            and model.Parent
                            and monAlive(monsterId, model) do
                            local at = model:GetPivot().Position
                            tpTo(at + Vector3.new(4, 3, 0), at)
                            swingWeapon()
                            task.wait(0.15)
                        end
                        if not CFG.noclip then setNoclip(false) end
                        return
                    end
                end
            end
            wsState.thief[index] = nil
        end
    end
    task.wait(1)
end

-- ============================================================
-- Cursed Island Wars
-- ============================================================
local iwState = { snap = nil, cd = {}, shot = 0 }
task.spawn(function()
    local net = ReplicatedStorage:WaitForChild("Packages", 30)
    net = net and net:WaitForChild("Networking", 30)
    local state = net and net:WaitForChild("RE/IslandWars/State", 60)
    local moment = net
        and net:WaitForChild("RE/IslandWars/Moment", 60)
    if state then
        connect(state.OnClientEvent, function(data)
            iwState.snap = type(data) == "table" and data or nil
        end)
    end
    if moment then
        connect(moment.OnClientEvent, function(kind, a, b)
            if kind == "Cooldown" and type(a) == "string" then
                iwState.cd[a] = tonumber(b) or 0
            end
        end)
    end
    local ok, result = invokeRemote("RF/IslandWars/Fetch")
    if ok and type(result) == "table" then iwState.snap = result end
end)

local function runIslandWars(aliveFn)
    local snap = iwState.snap
    if not snap then
        local ok, result = invokeRemote("RF/IslandWars/Fetch")
        if ok and type(result) == "table" then
            iwState.snap = result
            snap = result
        end
    end
    if not snap or type(snap.Entries) ~= "table" then
        task.wait(3)
        return
    end
    local me = nil
    for _, entry in ipairs(snap.Entries) do
        if type(entry) == "table"
            and (entry.UserId == player.UserId
                or entry.Player == player
                or entry.Name == player.Name) then
            me = entry
            break
        end
    end
    if not me or me.State ~= "Alive" then
        setStatus("Island Wars: "
            .. tostring(snap.Phase or "?")
            .. (me and " | " .. tostring(me.State)
                or " | not on a team"))
        task.wait(2)
        return
    end
    local enemyTeam = me.Team == "Red" and "Blue" or "Red"
    local pos = rootPos()
    if not pos then return end
    local enemy, enemyDist = nil, math.huge
    for _, entry in ipairs(snap.Entries) do
        if type(entry) == "table" and entry.Team == enemyTeam
            and entry.State == "Alive"
            and typeof(entry.Model) == "Instance" then
            local root = entry.Model:FindFirstChild(
                "HumanoidRootPart")
            if root then
                local dist = (root.Position - pos).Magnitude
                if dist < enemyDist then
                    enemy, enemyDist = root, dist
                end
            end
        end
    end
    setStatus("Island Wars: " .. tostring(snap.Phase)
        .. " | Team " .. tostring(me.Team))
    local deadline = os.clock() + 15
    setNoclip(true)
    while aliveFn() and os.clock() < deadline do
        local now = os.clock()
        if enemy and enemy.Parent then
            local dist = (enemy.Position
                - (rootPos() or enemy.Position)).Magnitude
            if dist > 8 then
                flyTo2(enemy.Position + Vector3.new(0, 3, 0),
                    300, 4, aliveFn)
            else
                tpTo(enemy.Position + Vector3.new(3, 2, 0),
                    enemy.Position)
            end
            if snap.Phase ~= "Prep"
                and now >= (iwState.cd.Bat or 0) then
                local bat = findTool({ "bat" })
                if bat then equipTool(bat) end
                fireRemote("RE/IslandWars/Use", "Swing", enemy)
                iwState.cd.Bat = now + 0.75
            end
        else
            -- tembak barrier/crystal musuh
            local target = nil
            local barriers = type(snap.Barriers) == "table"
                and snap.Barriers[enemyTeam]
            local crystals = type(snap.Crystals) == "table"
                and snap.Crystals[enemyTeam]
            for _, part in ipairs({ barriers, crystals }) do
                if type(part) == "table"
                    and (tonumber(part.Health) or 0) > 0
                    and typeof(part.Model) == "Instance" then
                    local hitbox = part.Model:FindFirstChild(
                        "Hitbox", true)
                        or part.Model:FindFirstChild("Pivot", true)
                    target = hitbox and hitbox:IsA("BasePart")
                        and hitbox.Position
                        or part.Model:GetPivot().Position
                    break
                end
            end
            if target then
                flyTo2(target + Vector3.new(0, 6, 0), 300, 6,
                    aliveFn)
                if now >= (iwState.cd.PumpkinLauncher or 0) then
                    local launcher = findTool({ "pumpkin" })
                    if launcher then equipTool(launcher) end
                    local from = (rootPos() or target)
                        + Vector3.new(0, 1.5, 0)
                    iwState.shot = iwState.shot + 1
                    fireRemote("RE/IslandWars/Use", "Launch",
                        iwState.shot, from, (target - from).Unit)
                    iwState.cd.PumpkinLauncher = now + 1.25
                end
            else
                break
            end
        end
        task.wait(0.2)
        -- refresh enemy tiap loop
        local fresh = iwState.snap
        if fresh ~= snap then break end
    end
    if not CFG.noclip then setNoclip(false) end
end

-- ============================================================
-- Fishing + Alien Lagoon
-- ============================================================
local function inLagoon()
    return player:GetAttribute("InAlienLagoon") == true
end

local function bestRod()
    local fishing = reqPath("Shared.Util.Fishing")
    local rods = reqPath("Shared.Util.AlienRods")
    local best, bestTier = nil, -1
    for _, tool in ipairs(allTools()) do
        local isRod = false
        if fishing and type(fishing.IsRod) == "function" then
            local ok, result = pcall(fishing.IsRod, tool)
            isRod = ok and result == true
        end
        if not isRod then
            local name = (tool:GetAttribute("GearName")
                or tool.Name):lower()
            isRod = name:find("rod", 1, true) ~= nil
        end
        if isRod then
            local tier = 0
            if rods and type(rods.TierOf) == "function" then
                local ok, result = pcall(rods.TierOf,
                    tool:GetAttribute("GearName"))
                tier = ok and tonumber(result) or 0
            end
            if tier > bestTier then best, bestTier = tool, tier end
        end
    end
    return best
end

local function fishAim(at)
    local fishing = reqPath("Shared.Util.Fishing")
    if fishing then
        for _, name in ipairs({ "AimAt", "AimFor", "WaterAim",
            "FindAim", "Aim" }) do
            if type(fishing[name]) == "function" then
                local ok, result = pcall(fishing[name], at)
                if ok and typeof(result) == "Vector3" then
                    return result
                end
            end
        end
    end
    local _, _, root = characterParts()
    local look = root and root.CFrame.LookVector
        or Vector3.new(0, 0, -1)
    return at + Vector3.new(look.X, 0, look.Z) * 30
        + Vector3.new(0, -2, 0)
end

local function fishSpot()
    -- di lagoon: dock + water
    if inLagoon() then
        local lagoon = workspace:FindFirstChild("AlienLagoon")
        local dock = lagoon and lagoon:FindFirstChild("Dock", true)
        local water = lagoon and lagoon:FindFirstChild("Water", true)
        if dock and dock:IsA("BasePart") then
            local at = Vector3.new(dock.Position.X,
                dock.Position.Y + dock.Size.Y / 2 + 3,
                dock.Position.Z)
            local aim = water and water:IsA("BasePart")
                and water.Position or fishAim(at)
            return at, aim
        end
        local pos = rootPos()
        if pos then return pos, fishAim(pos) end
        return nil
    end
    -- dock biasa: cari part Dock terdekat
    local pos = rootPos()
    if not pos then return nil end
    local best, bestDist = nil, math.huge
    for _, node in ipairs(workspace:GetDescendants()) do
        if node.Name == "Dock" and node:IsA("BasePart") then
            local dist = (node.Position - pos).Magnitude
            if dist < bestDist then best, bestDist = node, dist end
        end
    end
    if best and bestDist < 3000 then
        local at = Vector3.new(best.Position.X,
            best.Position.Y + best.Size.Y / 2 + 3,
            best.Position.Z)
        return at, fishAim(at)
    end
    -- fallback: posisi sekarang (berdiri di spot dulu)
    return pos, fishAim(pos)
end

local lagoonTrip = nil
task.spawn(function()
    local net = ReplicatedStorage:WaitForChild("Packages", 30)
    net = net and net:WaitForChild("Networking", 30)
    local travel = net
        and net:WaitForChild("RE/AlienLagoon/Travel", 60)
    if travel then
        connect(travel.OnClientEvent, function(kind, token)
            if kind == "Cancel" then
                lagoonTrip = nil
            elseif type(token) == "number" then
                if kind == "Exit" then
                    task.spawn(function()
                        invokeRemote("RF/AlienLagoon/Leave", token)
                    end)
                elseif kind == "Enter" then
                    task.spawn(function()
                        for _ = 1, 24 do
                            local ok, result = invokeRemote(
                                "RF/AlienLagoon/Arrive", token)
                            if (ok and result == true)
                                or inLagoon() then
                                return
                            end
                            task.wait(0.25)
                        end
                    end)
                end
            end
        end)
    end
end)

local function lagoonEnter(aliveFn)
    if inLagoon() then return true end
    local zone = workspace:FindFirstChild("World")
    zone = zone and zone:FindFirstChild("Build")
    zone = zone and zone:FindFirstChild("AlienBiomeZone")
    local ferry = zone and zone:FindFirstChild("LagoonFerry")
    local landing = ferry and ferry:FindFirstChild("Landing")
    if landing and landing:IsA("BasePart") then
        flyTo2(landing.Position + Vector3.new(0, 3, 0),
            300, 30, aliveFn)
    end
    for _ = 1, 10 do
        if inLagoon() then return true end
        if not aliveFn() then return false end
        local ok, result, message = invokeRemote(
            "RF/AlienLagoon/Request")
        if ok and result == "Enter" then
            lagoonTrip = os.clock()
            waitAlive(6, aliveFn)
            if inLagoon() then return true end
        elseif ok and result ~= "TooFar" and result ~= "Busy"
            and not tostring(message):lower():find("recover") then
            setStatus("Lagoon: " .. tostring(message or result))
            return false
        end
        task.wait(1)
    end
    return inLagoon()
end

local function lagoonLeave(aliveFn)
    if not inLagoon() then return true end
    local guide = workspace:FindFirstChild("AlienLagoonGuide")
    local root = guide and (guide.PrimaryPart
        or guide:FindFirstChild("RootPart"))
    if root then
        flyTo2(root.Position + Vector3.new(0, 3, 0),
            300, 25, aliveFn)
    end
    for _ = 1, 10 do
        if not inLagoon() then return true end
        local ok, result = invokeRemote("RF/AlienLagoon/Request")
        if ok and result == "Exit" then
            waitAlive(6, aliveFn)
            if not inLagoon() then return true end
        end
        task.wait(1)
    end
    return not inLagoon()
end

local function runFishing(aliveFn)
    if not rotAllows("Fishing") then return end
    -- mastery claim
    if CFG.fishMastery then
        local save = saveData()
        local mastery = save
            and type(save.FishingMastery) == "table"
            and save.FishingMastery or {}
        local mod = reqPath("Data.FishingMastery")
        if mod and type(mod.Milestones) == "table" then
            for _, milestone in ipairs(mod.Milestones) do
                if (tonumber(mastery.Caught) or 0)
                    >= (tonumber(milestone.Fish) or math.huge)
                    and not (mastery.ClaimedMilestoneIds
                        or {})[milestone.Id] then
                    local ok, result = invokeRemote(
                        "RF/Fishing/AskClaimMastery", milestone.Id)
                    if ok and result then
                        setStatus("Mastery reward "
                            .. tostring(milestone.Id))
                    end
                    break
                end
            end
        end
    end
    local rod = bestRod()
    if not rod then
        if CFG.fishRod then
            local lagoon = reqPath("Shared.Util.AlienLagoon")
            local ferryman = lagoon
                and type(lagoon.Ferryman) == "function"
                and lagoon.Ferryman()
            if ferryman then
                setStatus("Fishing: getting Alien Rod "
                    .. "from Ferryman")
                flyTo2(ferryman:GetPivot().Position
                    + Vector3.new(0, 3, 0), 300, 30, aliveFn)
                fireRemote("RE/AlienLagoon/MetFerryman")
                waitAlive(2, aliveFn)
                rod = bestRod()
            end
        end
        if not rod then
            setStatus("Fishing: no rod")
            task.wait(5)
            return
        end
    end
    -- lagoon kalau diminta + sudah catch 20
    local save = saveData()
    local caught = save
        and type(save.FishingMastery) == "table"
        and tonumber(save.FishingMastery.Caught) or 0
    local wantLagoon = CFG.fishSpot == "Lagoon"
        or (CFG.fishSpot == "Auto" and CFG.fishLagoon
            and caught >= 20)
    if wantLagoon and not inLagoon() then
        if lagoonEnter(aliveFn) then
            setStatus("Fishing: in Alien Lagoon")
        else
            setStatus("Fishing: lagoon enter failed, "
                .. "fishing at dock")
        end
    elseif not wantLagoon and inLagoon()
        and CFG.fishSpot == "Dock" then
        lagoonLeave(aliveFn)
    end
    local at, aim = fishSpot()
    if not at then
        setStatus("Fishing: no spot")
        task.wait(3)
        return
    end
    equipTool(rod)
    tpTo(at, aim)
    task.wait(0.3)
    local hold = 1.05
    fireRemote("RE/Fishing/Hold")
    if not waitAlive(hold, aliveFn) then
        fireRemote("RE/Fishing/Cancel")
        return
    end
    local ok, cast, message = invokeRemote(
        "RF/Fishing/Cast", hold, aim)
    if not ok or type(cast) ~= "table" then
        setStatus("Fishing: " .. tostring(message or "no answer"))
        task.wait(2)
        return
    end
    if not waitAlive(tonumber(cast.Wait) or 4, aliveFn) then
        fireRemote("RE/Fishing/Cancel", cast.Id)
        return
    end
    if cast.Mode == "Nothing" or cast.Mode == "Hint"
        or cast.Mode == "Quest" or cast.Mode == "GhostFish" then
        fireRemote("RE/Fishing/Cancel", cast.Id)
        setStatus("Fishing: nothing bit")
        task.wait(1)
        return
    end
    local reelTime = 0.9 + math.random() * 0.4
    if not waitAlive(reelTime, aliveFn) then
        fireRemote("RE/Fishing/Cancel", cast.Id)
        return
    end
    local ok2, _, result = invokeRemote("RF/Fishing/Reel",
        cast.Id, "Caught",
        math.ceil((0.7 + 0.3 * reelTime) / 0.075) + 2)
    if ok2 and type(result) == "table" then
        setStatus("Caught " .. tostring(result.DisplayName)
            .. " x" .. tostring(result.Amount or 1))
    else
        setStatus("Fishing: the fish got away")
    end
    task.wait(1)
end

-- ============================================================
-- Invisibility (respawn + rig wipe, cara Chilli)
-- ============================================================
local function isInvisible()
    local character = player.Character
    return character ~= nil
        and character:GetAttribute("InvisApplied") == true
end

local function setInvisible(want)
    if isInvisible() == want then return true end
    if want and not CFG.invis then return false end
    local character, humanoid = characterParts()
    if not character or not humanoid then return false end
    setStatus(want and "Turning invisible" or "Turning visible")
    pcall(function() humanoid:UnequipTools() end)
    local backpack = player:FindFirstChildOfClass("Backpack")
    for _, tool in ipairs(character:GetChildren()) do
        if tool:IsA("Tool") and backpack then
            tool.Parent = backpack
        end
    end
    task.wait(0.2)
    invokeRemote("RF/Treadmill/AskDoff")
    pcall(function()
        humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
        humanoid.BreakJointsOnDeath = true
        humanoid.RequiresNeck = true
        humanoid.Health = 0
        humanoid:ChangeState(Enum.HumanoidStateType.Dead)
        character:BreakJoints()
    end)
    local deadline = os.clock() + 15
    while os.clock() < deadline and State.alive do
        if player.Character ~= character then break end
        fireRemote("RE/RigSync/AskRigWipe", character)
        task.wait(0.3)
    end
    waitAlive(2, function() return true end)
    return isInvisible() == want
end

-- ============================================================
-- Loops v3
-- ============================================================
loopSafe("Fishing", function()
    task.wait(1)
    if CFG.fish then
        runFishing(function() return CFG.fish end)
    end
end)

loopSafe("Christmas", function()
    task.wait(1)
    local alive = function()
        return CFG.xmQuest or CFG.xmWorms or CFG.xmMine
            or CFG.xmDeep or CFG.xmExch
    end
    if CFG.xmMine or CFG.xmDeep or CFG.xmExch then
        runXmMine(alive)
    elseif CFG.xmQuest then
        if questStage() then
            runXmQuest(alive)
        else
            task.wait(3)
        end
    elseif CFG.xmWorms then
        if not enterXmas(alive) then return end
        if CFG.xmWTrade and wormCount() >= 3 then
            talkSpot("PippaSpot", { Action = "TalkPippa" }, alive)
            local result = miningAsk({ Action = "Trade" })
            if result.Ok then
                setStatus("Christmas: traded Gummy Worms for "
                    .. tostring(result.Canes or "?")
                    .. " Candy Canes")
            end
        end
        if not nearestWorm() then wormSync() end
        huntWorms(alive)
    end
end)

loopSafe("XmMonsters", function()
    task.wait(1)
    if CFG.xmMon then
        runXmMonsters(function() return CFG.xmMon end)
    end
end)

loopSafe("Krampus", function()
    task.wait(2)
    if CFG.kb or CFG.kbJoin or CFG.kbPass then
        runKrampus(function()
            return CFG.kb or CFG.kbJoin or CFG.kbPass
        end)
    end
end)

loopSafe("Workshop", function()
    task.wait(1)
    if CFG.ws or CFG.wsMile then
        runWorkshop(function() return CFG.ws or CFG.wsMile end)
    end
end)

loopSafe("IslandWars", function()
    task.wait(1)
    if CFG.ciw then
        runIslandWars(function() return CFG.ciw end)
    end
end)

loopSafe("Invis", function()
    task.wait(2)
    if CFG.invis and not isInvisible() then
        setInvisible(true)
    end
end)

-- ============================================================
-- UI v3
-- ============================================================
local fishTab = makeTab("Fishing", "star")
local fishSection = makeSection(fishTab, "Alien Fishing", "Left")
addToggle(fishSection, "Auto Fish",
    "Cast + reel otomatis (perlu rod)", "fish")
addDropdown(fishSection, "Fishing Spot",
    "Auto = lagoon kalau sudah catch 20", "fishSpot",
    { "Auto", "Dock", "Lagoon" })
addToggle(fishSection, "Prefer Alien Lagoon",
    "Masuk lagoon kalau sudah kebuka", "fishLagoon")
addToggle(fishSection, "Auto Get Alien Rod",
    "Ambil rod dari Ferryman kalau belum punya", "fishRod")
addToggle(fishSection, "Auto Claim Mastery",
    "Claim reward Fishing Mastery", "fishMastery")
addButton(fishSection, "Leave Lagoon", "Keluar Alien Lagoon",
    function()
        task.spawn(function()
            lagoonLeave(function() return true end)
        end)
    end)

local xmTab = makeTab("Christmas", "star")
local xmQuestSection = makeSection(xmTab, "Mine Quest", "Left")
addToggle(xmQuestSection, "Auto Mine Quest",
    "Flint > Pepper > 20 Gummy Worms > bomb > pickaxe",
    "xmQuest")
addToggle(xmQuestSection, "Auto Gummy Worms",
    "Hunt worm terus (setelah quest kebuka)", "xmWorms")
addToggle(xmQuestSection, "Auto Trade Gummy Worms",
    "Tukar 3+ worm ke Candy Canes di Pepper", "xmWTrade")
local xmMineSection = makeSection(xmTab, "Christmas Mine", "Left")
addToggle(xmMineSection, "Auto Mine",
    "Masuk mine + break rock (quest jalan dulu kalau belum)",
    "xmMine")
addToggle(xmMineSection, "Auto Ride Elevator Down",
    "Power elevator 750 canes + turun + ladder", "xmDeep")
addMulti(xmMineSection, "Rocks To Mine",
    "Kosong = semua rock", "xmRocks", ROCK_KINDS)
addToggle(xmMineSection, "Crates And Presents First",
    "Prioritaskan crate/barrel/present", "xmBox")
addToggle(xmMineSection, "Auto Get Spirit Weapon",
    "Kalau Krampus's Vault spawn (rare)", "xmSpirit")
addToggle(xmMineSection, "Auto Exchange Candycane Mutation",
    "Tukar canes jadi Candycane Mutation di Flint", "xmExch")
addButton(xmMineSection, "Leave Mine", "Surface keluar mine",
    function()
        task.spawn(function()
            leaveMine(function() return true end)
        end)
    end)
local xmMonSection = makeSection(xmTab, "Christmas Monsters",
    "Right")
addToggle(xmMonSection, "Auto Farm Christmas Monsters",
    "Keliling biome + pukul monster", "xmMon")
addMulti(xmMonSection, "Monsters To Farm",
    "Kosong = semua monster", "xmMons", MON_KINDS)
local xmWsSection = makeSection(xmTab, "Santa's Workshop", "Right")
addToggle(xmWsSection, "Auto Collect Santa's Presents",
    "Ambil present + golden + bunuh pencuri", "ws")
addToggle(xmWsSection, "Auto Kill Crashed Sleigh Monsters",
    "Bunuh monster di crash site", "wsMon")
addToggle(xmWsSection, "Auto Craft Toys",
    "Deposit material jadi toy", "wsCraft")
addToggle(xmWsSection, "Auto Claim Workshop Rewards",
    "Claim milestone toys", "wsMile")
addButton(xmWsSection, "Leave Christmas World",
    "Keluar lewat exit portal", function()
        task.spawn(function()
            leaveXmas(function() return true end)
        end)
    end)

local kbTab = makeTab("Krampus", "eye")
local kbSection = makeSection(kbTab, "Krampus Boss", "Left")
addToggle(kbSection, "Auto Krampus Boss",
    "Ke pintu castle + fight di arena", "kb")
addToggle(kbSection, "Auto Join Krampus Boss",
    "Cuma join pas pintu kebuka", "kbJoin")
addToggle(kbSection, "Auto Claim Krampus Pass",
    "Claim reward battlepass Krampus", "kbPass")

local iwTab = makeTab("Island Wars", "bolt")
local iwSection = makeSection(iwTab, "Cursed Island Wars", "Left")
addToggle(iwSection, "Auto Play Cursed Island Wars",
    "Kejar musuh + swing bat, tembak base pakai launcher",
    "ciw")

local rotTab = makeTab("Rotation", "gear")
local rotSection = makeSection(rotTab, "Task Rotation", "Left")
addToggle(rotSection, "Task Rotation",
    "Gantian task tiap beberapa menit", "rot")
addSlider(rotSection, "Minutes Per Task",
    "Durasi tiap task sebelum ganti", "rotMin", 1, 60, 1)
addMulti(rotSection, "Tasks To Rotate",
    "Pilih task yang digilir", "rotSet", ROT_TASKS)
local invisSection = makeSection(rotTab, "Character", "Right")
addToggle(invisSection, "Invisibility",
    "Invisible ke player lain (respawn sekali)", "invis",
    function(value)
        if not value then
            task.spawn(function() setInvisible(false) end)
        end
    end)

setStatus("v4 loaded")
notify("Louis Hub", "v3 loaded")
logLine("v3 loaded")

end)()

-- ============================================================
-- v3.1: Egg Finder tab + Language ID/EN
-- ============================================================
;(function()
local FINDER_DEFAULTS = {
    finder = false,
    finderMode = "Until An Egg Matches",
    finderRarity = "Mythic",
    finderDelay = 10,
}
for key, value in pairs(FINDER_DEFAULTS) do
    if CFG[key] == nil then CFG[key] = value end
end
do
    local ok, decoded = pcall(function()
        if type(isfile) == "function" and type(readfile) == "function"
            and isfile(CONFIG_PATH) then
            return HttpService:JSONDecode(readfile(CONFIG_PATH))
        end
    end)
    if ok and type(decoded) == "table" then
        for key in pairs(FINDER_DEFAULTS) do
            local value = decoded[key]
            if value ~= nil and type(value) == type(CFG[key]) then
                CFG[key] = value
            end
        end
    end
end

local finderStatus = "Idle"
local finderSince = os.clock()
local finderStolenAt = State.stolen

local function rareEggHere()
    local need = RARITY_INDEX[CFG.finderRarity] or 6
    local best = nil
    for uid, record in pairs(fieldRecords()) do
        if type(record) == "table"
            and (record.State == "Slot"
                or record.State == "Dropped") then
            local egg = normalize(record, record.Uid or uid)
            if egg and (RARITY_INDEX[egg.rarity] or 0) >= need then
                if not best or egg.value > best.value then
                    best = egg
                end
            end
        end
    end
    return best
end

loopSafe("EggFinder", function()
    task.wait(2)
    if not CFG.finder then
        finderStatus = "Idle"
        finderSince = os.clock()
        finderStolenAt = State.stolen
        return
    end
    if isNight() then
        finderStatus = "Night, waiting for day"
        finderSince = os.clock()
        return
    end
    if State.carrying or State.stealing then
        finderStatus = "Auto Steal busy"
        finderSince = os.clock()
        return
    end
    local mode = CFG.finderMode
    if mode == "After A Rare Spawns" then
        local rare = rareEggHere()
        if rare then
            finderStatus = "Rare here: " .. rare.name
                .. " (" .. rare.rarity .. ") $"
                .. fmtValue(rare.value) .. "/s"
            finderSince = os.clock()
            return
        end
        finderStatus = "Scanning for " .. CFG.finderRarity
            .. "+ egg..."
    elseif mode == "Steal Then Hop" then
        if State.stolen > finderStolenAt then
            finderStatus = "Stole a match, hopping"
            finderStolenAt = State.stolen
            State.serverHop()
            task.wait(10)
            return
        end
        local matches = stealCandidates()
        finderStatus = #matches > 0
            and ("Filter egg here: " .. matches[1].name
                .. " $" .. fmtValue(matches[1].value) .. "/s")
            or "No egg matches, waiting to steal one"
        -- mode ini tidak hop sebelum dapat telur
        finderSince = os.clock()
        return
    else
        local matches = stealCandidates()
        if #matches > 0 then
            finderStatus = "Filter egg here: " .. matches[1].name
                .. " (" .. tostring(matches[1].rarity) .. ") $"
                .. fmtValue(matches[1].value) .. "/s"
            finderSince = os.clock()
            return
        end
        finderStatus = "Scanning, no egg matches here"
    end
    if os.clock() - finderSince >= CFG.finderDelay then
        finderStatus = "Hopping server..."
        setStatus("Egg Finder: hopping, no match here")
        State.serverHop()
        task.wait(10)
        finderSince = os.clock()
    end
end)

local finderTab = makeTab("Egg Finder", "eye")
local finderSection = makeSection(finderTab, "Egg Finder", "Left")
local finderParagraph = addParagraph(finderSection, "Finder Status",
    "Idle")
addToggle(finderSection, "Egg Finder",
    "Hop server sampai ada telur match filter steal", "finder")
addDropdown(finderSection, "Finder Mode", "Kapan hop",
    "finderMode",
    { "Until An Egg Matches", "Steal Then Hop",
        "After A Rare Spawns" })
addDropdown(finderSection, "Rarity To Wait For",
    "Rarity telur rare buat After A Rare Spawns",
    "finderRarity", RARITIES)
addSlider(finderSection, "First Hop Delay",
    "Detik sebelum hop pertama di server", "finderDelay",
    3, 60, 1)
addParagraph(finderSection, "Filters",
    "Filter ikut tab Farm > Auto Steal: Min Steal Value, "
    .. "Min Rarity, Target Areas, Steal Rarities, "
    .. "Target Specific Eggs, Steal Missing Index.\n"
    .. "Nyalakan Auto Steal juga biar telur match langsung "
    .. "diambil. Auto-execute harus on biar finder lanjut "
    .. "habis hop.")

loopSafe("FinderStatus", function()
    task.wait(1)
    setParagraph(finderParagraph, finderStatus
        .. "\nMode: " .. tostring(CFG.finderMode)
        .. (CFG.finder and "" or " (off)"))
end)

-- Language dropdown di Info tab
local langSection = makeSection(infoTab, "Language / Bahasa",
    "Right")
addDropdown(langSection, "Language / Bahasa",
    "Bahasa deskripsi UI, re-execute buat apply", "lang",
    { "Indonesia", "English" })
addButton(langSection, "Apply Language",
    "Simpan + ingatkan re-execute", function()
        saveConfig()
        notify("Louis Hub", CFG.lang == "English"
            and "Language saved, re-execute the script"
            or "Bahasa disimpan, re-execute scriptnya")
    end)

setStatus("v3.1 loaded: Egg Finder + Language "
    .. tostring(CFG.lang))
logLine("v3.1 loaded lang=" .. tostring(CFG.lang))
end)()
;(function()
-- v4 Extra: fitur detail + Butterfly/Lab generik + dump visual
local extraTab = makeTab("Extra", "gear")
local exSection = makeSection(extraTab, "Extra Features", "Left")
addToggle(exSection, "Catch Butterflies",
    "Kejar model butterfly + trigger prompt (generik, butuh cek visual)",
    "butterflyCatch")
addDropdown(exSection, "Catch Mode",
    "Urutan target butterfly", "catchMode",
    { "Nearest", "Farthest" })
addToggle(exSection, "Auto Wisp Quest",
    "Deteksi telur wisp di field (quest penuh butuh dump)",
    "wispQuest")
addToggle(exSection, "Auto Abandoned Lab",
    "Trigger prompt terdekat di Abandoned Lab (generik)",
    "lab")
addSlider(exSection, "FPS Cap",
    "0 = tidak diubah, butuh setfpscap executor", "fpsCap",
    0, 240, 5)
addToggle(exSection, "ESP Fixed Size",
    "Ukuran ESP tetap, re-toggle ESP buat apply", "espFixed")
addSlider(exSection, "Keep Away Distance",
    "Jarak aman capture egg dari player lain", "capKeep",
    20, 150, 5)
addDropdown(exSection, "Predictor Sort By",
    "Urutan predictor", "predSort",
    { "Value", "Rarity", "Scale" })
addDropdown(exSection, "Webhook Min Rarity",
    "Webhook cuma rarity ini ke atas", "webhookMinRarity",
    rarityOptions)
addTextInput(exSection, "Place Specific Eggs",
    "Nama telur pisah koma, kosong = semua", "placeSpecific",
    "cth: Dragon, Phoenix")
addTextInput(exSection, "Hatch Specific Eggs",
    "Nama telur pisah koma, kosong = semua", "hatchSpecific",
    "cth: Dragon, Phoenix")
addDropdown(exSection, "Mutate Priority",
    "Urutan pet yang dimutate", "mutatePriority",
    { "Highest Value", "Lowest Value", "Highest Rarity" })
addToggle(exSection, "Auto Load Script",
    "Queue script URL pas teleport/hop", "autoLoad")
addTextInput(exSection, "Script URL",
    "URL raw script buat Auto Load", "scriptUrl",
    "https://raw.githubusercontent.com/...")
addButton(exSection, "Dump Visual Assets",
    "Tulis field asset egg/pet + model ke dump file",
    function()
        local lines = { "== Assets.Directory sample ==" }
        local assets = gameModule("Assets")
        local count = 0
        if assets and type(assets.Directory) == "table" then
            for cat, info in pairs(assets.Directory) do
                count = count + 1
                if count <= 8 and type(info) == "table" then
                    local keys = {}
                    for k, v in pairs(info) do
                        table.insert(keys,
                            tostring(k) .. "=" .. typeof(v)
                            .. ":" .. tostring(v):sub(1, 60))
                    end
                    table.insert(lines, tostring(cat)
                        .. " | " .. table.concat(keys, ", "))
                end
            end
        end
        table.insert(lines, "total categories=" .. count)
        table.insert(lines, "== Models Egg/Pet di RS/Workspace ==")
        local found = 0
        for _, root in ipairs({ game:GetService(
            "ReplicatedStorage"), workspace }) do
            for _, node in ipairs(root:GetDescendants()) do
                if found < 80 and node:IsA("Model")
                    and (node.Name:lower():find("egg")
                        or node.Name:lower():find("pet")
                        or node.Name:lower():find("butterfly")) then
                    found = found + 1
                    table.insert(lines, node:GetFullName())
                end
            end
        end
        if type(writefile) == "function" then
            pcall(writefile, DUMP_PATH,
                table.concat(lines, "\n"))
        end
        setStatus("Visual dump ditulis: " .. DUMP_PATH)
        notify("Louis Hub", "Visual dump selesai")
    end)

local function triggerPrompt2(prompt)
    if not prompt then return false end
    if type(fireproximityprompt) == "function" then
        local ok = pcall(fireproximityprompt, prompt)
        if ok then return true end
    end
    pcall(function()
        prompt:InputHoldBegin()
        task.wait((prompt.HoldDuration or 0) + 0.1)
        prompt:InputHoldEnd()
    end)
    return true
end

local function nearestPromptIn(root, keyword)
    local _, _, myRoot = characterParts()
    if not root or not myRoot then return nil, nil end
    local best, bestDist, bestPos = nil, math.huge, nil
    for _, node in ipairs(root:GetDescendants()) do
        if node:IsA("ProximityPrompt") then
            local part = node.Parent
            local pos = part and part:IsA("BasePart")
                and part.Position or nil
            local nameOk = not keyword
                or node:GetFullName():lower()
                    :find(keyword, 1, true)
            if pos and nameOk then
                local dist = (pos - myRoot.Position).Magnitude
                local score = CFG.catchMode == "Farthest"
                    and -dist or dist
                if score < bestDist then
                    best, bestDist, bestPos = node, score, pos
                end
            end
        end
    end
    return best, bestPos
end

loopSafe("Extra", function()
    task.wait(1)
    if CFG.fpsCap and CFG.fpsCap > 0
        and type(setfpscap) == "function" then
        pcall(setfpscap, CFG.fpsCap)
    end
    if CFG.autoLoad and type(CFG.scriptUrl) == "string"
        and CFG.scriptUrl:sub(1, 8) == "https://"
        and not State.autoLoadQueued then
        local queue = queue_on_teleport
            or (syn and syn.queue_on_teleport)
        if type(queue) == "function" then
            State.autoLoadQueued = true
            pcall(queue, "loadstring(game:HttpGet('"
                .. CFG.scriptUrl .. "'))()")
            setStatus("Auto Load queued")
        end
    end
    if CFG.butterflyCatch and not State.carrying then
        local prompt, pos = nearestPromptIn(
            workspace, "butterfly")
        if prompt and pos then
            local net = findTool({ "net" })
            if net then equipTool(net) end
            setStatus("Catching butterfly...")
            moveTo(pos + Vector3.new(0, 2, 0), function()
                return CFG.butterflyCatch
            end)
            triggerPrompt2(prompt)
            task.wait(0.5)
            return
        end
    end
    if CFG.lab and not State.carrying then
        local build = workspace:FindFirstChild("Build")
        local labRoot = build
            and build:FindFirstChild("AbandonedLaboratory")
            or workspace:FindFirstChild("AbandonedLaboratory")
        if labRoot then
            local prompt, pos = nearestPromptIn(labRoot, nil)
            if prompt and pos then
                setStatus("Abandoned Lab prompt...")
                moveTo(pos + Vector3.new(0, 2, 0), function()
                    return CFG.lab
                end)
                triggerPrompt2(prompt)
                task.wait(0.5)
                return
            end
        end
    end
    if CFG.wispQuest then
        for uid, record in pairs(fieldRecords()) do
            if type(record) == "table" then
                local egg = normalize(record, record.Uid or uid)
                if egg and egg.name:lower():find("wisp") then
                    setStatus("Wisp egg di field: " .. egg.name)
                    break
                end
            end
        end
    end
end)
setStatus("v4 loaded: no Christmas, Extra tab")
notify("Louis Hub", "v4 loaded")
end)()
