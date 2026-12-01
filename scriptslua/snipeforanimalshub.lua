-- C:/Users/Termux/SnipeForAnimalsHub_Matcha.lua

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local HttpService       = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

local TAB_NAME    = "Snipe For Animals Hub"
local CONFIG_FILE = "snipe_for_animals_hub.json"
local VK_F6       = 0x75
local VK_F7       = 0x76
local VK_F8       = 0x77

if _G.SFA_HUB_STOP then
    pcall(_G.SFA_HUB_STOP, true)
end

local BOOT_ID = tick()
_G.SFA_HUB_BOOT = BOOT_ID

local function isAlive()
    return _G.SFA_HUB_BOOT == BOOT_ID
end

local RARITIES = {
    "Common", "Uncommon", "Rare", "Epic", "Legendary",
    "Mythic", "Humanoid", "Secret", "Mystery"
}

local RARITY_META = {
    Common    = { rank = 1, mult = 1.0,  color = Color3.fromRGB(165, 235, 165) },
    Uncommon  = { rank = 2, mult = 1.5,  color = Color3.fromRGB(90, 245, 140) },
    Rare      = { rank = 3, mult = 2.5,  color = Color3.fromRGB(65, 185, 255) },
    Epic      = { rank = 4, mult = 4.0,  color = Color3.fromRGB(190, 100, 255) },
    Legendary = { rank = 5, mult = 6.0,  color = Color3.fromRGB(255, 200, 65) },
    Mythic    = { rank = 6, mult = 10.0, color = Color3.fromRGB(255, 80, 145) },
    Humanoid  = { rank = 7, mult = 12.0, color = Color3.fromRGB(255, 145, 65) },
    Secret    = { rank = 8, mult = 15.0, color = Color3.fromRGB(100, 255, 245) },
    Mystery   = { rank = 9, mult = 75.0, color = Color3.fromRGB(225, 110, 255) },
}

local STAGE_CASH = {
    1, 6.4, 41, 260, 1700, 11000, 69000, 440000, 2800000,
    18000000, 120000000, 740000000, 4800000000, 30000000000,
    190000000000, 1200000000000, 8000000000000, 51000000000000
}

local FARM_PRICES = {
    [2] = 20000,
    [3] = 40000000,
    [4] = 50000000000,
    [5] = 30000000000000,
    [6] = 1e16,
}

local GUN_CATALOG = {
    { id = 1,  price = 0 },
    { id = 2,  price = 30 },
    { id = 3,  price = 2000 },
    { id = 4,  price = 25000 },
    { id = 5,  price = 300000 },
    { id = 6,  price = 1500000 },
    { id = 7,  price = 20000000 },
    { id = 8,  price = 300000000 },
    { id = 9,  price = 3000000000 },
    { id = 10, price = 40000000000 },
    { id = 11, price = 500000000000 },
    { id = 12, price = 6000000000000 },
    { id = 13, price = 75000000000000 },
    { id = 14, price = 750000000000000 },
    { id = 15, price = 6000000000000000 },
    { id = 16, price = 4e16 },
    { id = 17, price = 3e17 },
    { id = 18, price = 1.5e18 },
    { id = 19, price = 6e18 },
    { id = 20, price = 2e19 },
}

local CREATURE_TIER = {
    Chick = "Common", Bunny = "Common", Pig = "Common", Sheep = "Uncommon",
    Horse = "Uncommon", Cow = "Uncommon", Scarecrow = "Rare", Bull = "Rare",
    MushroomMan = "Common", Fox = "Common", Owl = "Uncommon", Deer = "Uncommon",
    Boar = "Uncommon", Bear = "Rare", Moose = "Rare", Meerkat = "Common",
    Zebra = "Uncommon", Hyena = "Uncommon", Giraffe = "Rare", Rhino = "Uncommon",
    RhinoGuard = "Rare", Sloth = "Uncommon", Monkey = "Uncommon", Tapir = "Uncommon",
    Jaguar = "Rare", Crocodile = "Epic", Lion = "Epic", Gorilla = "Epic",
    Mammoth = "Epic", Cobra = "Rare", Fennec = "Uncommon", Mummy = "Rare",
    MummyCroc = "Epic", Anaconda = "Rare", Sandworm = "Epic", Vulture = "Uncommon",
    Snowman = "Rare", Walrus = "Uncommon", PolarBear = "Rare", Yeti = "Mythic",
    GlacierBear = "Legendary", Troll = "Rare", PlagueDoctor = "Epic", Raptor = "Epic",
    Triceratops = "Legendary", Stegosaurus = "Legendary", TRex = "Secret", Pterodactyl = "Secret",
    Pufferfish = "Epic", Dolphin = "Rare", Shark = "Legendary", Anglerfish = "Epic",
    Orca = "Epic", Whale = "Epic", Kraken = "Secret", Leviathan = "Secret",
    CoralWhale = "Legendary", SeaSerpent = "Legendary", SeaKing = "Mythic", WorldSerpent = "Secret",
    VoidAngler = "Mythic", SwampThing = "Legendary", Elephant = "Epic", TikiMan = "Rare",
    Sabertooth = "Epic", DrillMole = "Secret", Anubis = "Legendary", ScorpionKing = "Legendary",
    Werewolf = "Mythic", StarJelly = "Mythic", Samurai = "Secret", StrongmanGorilla = "Secret",
    FireDemon = "Secret", BoneChief = "Mythic", Narwhal = "Legendary", GhostPirate = "Mythic",
    Wendigo = "Legendary", StegoFortress = "Mythic", BoneCentipede = "Mythic", SpiderQueen = "Secret",
    Basilisk = "Mythic", UfoCow = "Secret", SkeletonKing = "Mythic", PaperTiger = "Secret",
    MountainRam = "Mythic", VolcanoTurtle = "Mythic", FeatheredSerpent = "Legendary", WarBoar = "Secret",
    ForestStag = "Epic", HeadlessHorseman = "Secret", SkeletonHorse = "Legendary", PeacockEmperor = "Epic",
    ClownLion = "Secret", BoxerKangaroo = "Mythic", CircusSeal = "Legendary", JackInTheBox = "Legendary",
    JesterMonkey = "Mythic", LavaTitan = "Secret", LavaBull = "Mythic",
    SixWingAngel = "Mystery", Phoenix = "Mystery", Witch = "Mystery", WizardOwl = "Mystery",
    PumpkinPig = "Mystery", ZombieCow = "Mystery", BeehiveBear = "Mystery", OstrichRider = "Mystery",
    Shaman = "Mystery", Flytrap = "Mystery", SkeletonExplorer = "Mystery", Genie = "Mystery",
    Sphinx = "Mystery", IceGolem = "Mystery", Viking = "Mystery", FrogPrince = "Mystery",
    PirateCrab = "Mystery", Mermaid = "Mystery", DiverSquid = "Mystery", SkeletonShark = "Mystery",
    Caveman = "Mystery", FossilRex = "Mystery", JellyDragon = "Mystery", GumballMachine = "Mystery",
    CannonElephant = "Mystery", FortuneTeller = "Mystery", Reaper = "Mystery", Vampire = "Mystery",
    ObsidianGolem = "Mystery", Oni = "Mystery", Ninja = "Mystery", Gargoyle = "Mystery",
    Wizard = "Mystery", Atlas = "Mystery", Medusa = "Mystery", HologramDragon = "Mystery",
    SpiderTank = "Mystery", CrystalGiant = "Mystery", Mimic = "Mystery", TimeKeeper = "Mystery",
    GalaxyDragon = "Mystery", CometDragon = "Mystery",
}

local SHOT_MODES   = { "Legit Aim + Click", "Silent Remote + Fx" }
local SHOT_PRIOS   = { "Cash Value", "Rarity", "Max Stage", "Nearest", "Crosshair" }
local FILTER_MODES = { "All", "Selected Only", "Min & Above" }

local POS_SCOPELINE  = Vector3.new(0, 4, 24)
local POS_SCOPE_EXIT = Vector3.new(0, 4, -8)
local POS_GUNSHOP    = Vector3.new(-64.48, 4, 8.99)
local POS_SELLPAD    = Vector3.new(57.48, 4, 8.99)

local WIDGET_IDS = {
    "afk_tap_on", "afk_tap_only_afk", "afk_tap_smart", "afk_tap_delay",
    "autoshot_on", "autoshot_mode", "autoshot_prio", "autoshot_filter",
    "autoshot_rarity", "autoshot_smooth", "autoshot_lead", "autoshot_delay",
    "autoshot_auto_tp", "autoshot_exit_off", "autoshot_auto_scope", "autoshot_hud",
    "auto_equip_best", "auto_farm_upgrade", "auto_freechest",
    "auto_offline", "auto_bounty", "auto_sell_all",
    "esp_on", "esp_filter", "esp_rarity", "esp_in_range",
    "esp_box", "esp_name", "esp_dist", "esp_value", "esp_tracers", "esp_max_dist",
}

local State = {
    mappedCount   = 0,
    clickCount    = 0,
    shotCount     = 0,
    initialCaught = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0,
    initialMoney  = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Money")) or 0,
    lastCaught    = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0,
    status        = "Idle",
    herd          = {},
    posHistory    = {},
    recentlyShot  = {},
    activeTarget  = nil,
    preScopePos   = nil,
    wasAutoShot   = false,
    didMaxScope   = false,
    wasAutoTp     = false,
    lastClickAt   = 0,
    lastEquipAt   = 0,
    lastSellAt    = 0,
    f8Held        = false,
    unloading     = false,
}

local Remotes = ReplicatedStorage:FindFirstChild("Remotes")

local function getRemote(name)
    if not (Remotes and Remotes.Parent) then
        Remotes = ReplicatedStorage:FindFirstChild("Remotes")
    end
    return Remotes and Remotes:FindFirstChild(name)
end

local function fireRemote(name, ...)
    local rem = getRemote(name)
    if not rem then return false end
    local args = { ... }
    return pcall(function()
        rem:FireServer(table.unpack(args))
    end)
end

local function shortNumber(n)
    n = tonumber(n) or 0
    local suffixes = {
        { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" },
        { 1e9,  "B" },  { 1e6,  "M" },  { 1e3,  "K" },
    }
    for i = 1, #suffixes do
        if n >= suffixes[i][1] then
            local fmt = suffixes[i][1] >= 1e6 and "%.2f%s" or "%.1f%s"
            return string.format(fmt, n / suffixes[i][1], suffixes[i][2])
        end
    end
    return tostring(math.floor(n))
end

local function getHRP()
    local char = LocalPlayer and LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function teleportTo(pos)
    local hrp = getHRP()
    if not hrp then return false end
    return pcall(function()
        hrp.CFrame = CFrame.new(pos)
        hrp.AssemblyLinearVelocity = Vector3.zero
    end)
end

-- Scope.lua unbinds and unlocks the cursor once root moves past Scope.Leash from ScopeZone.
local function exitScopeLine()
    State.activeTarget = nil
    State.didMaxScope = false

    local onLine = LocalPlayer and (LocalPlayer:GetAttribute("OnScopeLine") == true)
    local inScopeCam = Camera and Camera.CFrame.Position.Z > 15
    if not onLine and not inScopeCam then
        return false
    end

    local dest = POS_SCOPE_EXIT
    if State.preScopePos and (State.preScopePos - POS_SCOPELINE).Magnitude > 22 then
        dest = State.preScopePos + Vector3.new(0, 1.5, 0)
    end
    State.preScopePos = nil

    if teleportTo(dest) then
        State.status = "Exited ScopeLine"
        return true
    end
    return false
end

local function enterScopeLine()
    if not LocalPlayer then return false end
    local hrp = getHRP()
    if hrp then
        local ok, p = pcall(function() return hrp.Position end)
        if ok and p and (p - POS_SCOPELINE).Magnitude > 20 then
            State.preScopePos = p
        end
    end

    if LocalPlayer:GetAttribute("AfkTraining") == true then
        fireRemote("AfkLeave")
        task.wait(0.25)
    end

    -- Retry briefly so a delayed server AfkLeave teleport cannot pull the character back.
    for _ = 1, 6 do
        if not isAlive() then return false end
        if LocalPlayer:GetAttribute("OnScopeLine") == true then
            return true
        end
        teleportTo(POS_SCOPELINE)
        task.wait(0.35)
    end

    return (LocalPlayer:GetAttribute("OnScopeLine") == true)
end

local function getMyFarmPos()
    local farms = workspace:FindFirstChild("Farms")
    if not (farms and LocalPlayer) then return nil end
    for _, farm in ipairs(farms:GetChildren()) do
        if farm:GetAttribute("Owner") == LocalPlayer.UserId or farm:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
            local area = farm:GetAttribute("Area")
            local size = farm:GetAttribute("AreaSize")
            if typeof(area) == "CFrame" and typeof(size) == "Vector3" then
                return (area * CFrame.new(0, 4, -size.Z / 2 - 7)).Position
            end
        end
    end
    return nil
end

local function getMaxRangeZ()
    local wall = workspace:FindFirstChild("ReachWall")
    if wall then
        local ok, pos = pcall(function() return wall.Position end)
        if ok and pos and pos.Z > 24 then
            return pos.Z
        end
    end
    local zoom = LocalPlayer and tonumber(LocalPlayer:GetAttribute("ScopeZoom")) or 1
    return 124 + math.max(zoom - 1, 0) * 20
end

local function getAnimalPart(model)
    return model:FindFirstChild("Hitbox")
        or model:FindFirstChild("Body")
        or model:FindFirstChild("Head")
        or model:FindFirstChildOfClass("MeshPart")
        or model:FindFirstChildOfClass("Part")
end

local function matchesFilter(tier, modeIdx, selIdx)
    if modeIdx == 0 then return true end
    local targetTier = RARITIES[(selIdx or 0) + 1] or "Common"
    if modeIdx == 1 then return tier == targetTier end
    local tMeta = RARITY_META[tier]
    local sMeta = RARITY_META[targetTier]
    return (tMeta and tMeta.rank or 1) >= (sMeta and sMeta.rank or 1)
end

local function syncRaritiesFromIndex()
    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
    local ai = pg and pg:FindFirstChild("AnimalIndex")
    if not ai then return 0 end

    local count = 0
    for _, d in ipairs(ai:GetDescendants()) do
        if d.ClassName == "TextLabel" then
            local txt = d.Text
            if txt and RARITY_META[txt] then
                local p = d.Parent
                if p and p.Name ~= "" and p.Name ~= "Detail" and p.Name ~= "Stage" then
                    CREATURE_TIER[p.Name] = txt
                    count = count + 1
                end
            end
        end
    end
    return count
end

local STAGE_BOUNDS = {}
do
    local stages = workspace:FindFirstChild("Stages")
    if stages then
        for _, st in ipairs(stages:GetChildren()) do
            local num = tonumber(string.match(st.Name, "^Stage(%d+)$"))
            local sz  = st:GetAttribute("StartZ")
            local ez  = st:GetAttribute("EndZ")
            if num and type(sz) == "number" and type(ez) == "number" then
                STAGE_BOUNDS[#STAGE_BOUNDS + 1] = {
                    stage = num,
                    minZ  = math.min(sz, ez),
                    maxZ  = math.max(sz, ez),
                }
            end
        end
    end
end

local function getStageAtZ(z)
    for i = 1, #STAGE_BOUNDS do
        local b = STAGE_BOUNDS[i]
        if z >= b.minZ and z <= b.maxZ then
            return b.stage
        end
    end
    if z < 28 then return 1 end
    return math.clamp(math.floor((z - 28) / 96) + 1, 1, 18)
end

local function getStageCash(stage)
    if STAGE_CASH[stage] then return STAGE_CASH[stage] end
    return STAGE_CASH[#STAGE_CASH] * (6.4 ^ math.max(0, stage - #STAGE_CASH))
end

State.mappedCount = syncRaritiesFromIndex()

local function saveConfig()
    local data = {}
    for _, id in ipairs(WIDGET_IDS) do
        data[id] = UI.GetValue(id)
    end
    writefile(CONFIG_FILE, HttpService:JSONEncode(data))
    pcall(function() notify(TAB_NAME, "Config saved.", 2.5) end)
end

local function loadConfig()
    if not isfile(CONFIG_FILE) then return end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(CONFIG_FILE))
    end)
    if not (ok and type(data) == "table") then return end
    for _, id in ipairs(WIDGET_IDS) do
        if data[id] ~= nil then
            UI.SetValue(id, data[id])
        end
    end
    pcall(function() notify(TAB_NAME, "Config loaded.", 2.5) end)
end

local function buyBestGunsAndReturn()
    local hrp = getHRP()
    if not (LocalPlayer and hrp) then return end

    local oldPos     = hrp.Position
    local money      = tonumber(LocalPlayer:GetAttribute("Money")) or 0
    local ownedRaw   = LocalPlayer:GetAttribute("OwnedGuns")
    local currentGun = tonumber(LocalPlayer:GetAttribute("GunId")) or 1

    local owned = {}
    if type(ownedRaw) == "string" and ownedRaw ~= "" then
        local ok, arr = pcall(function() return HttpService:JSONDecode(ownedRaw) end)
        if ok and type(arr) == "table" then
            for _, gid in ipairs(arr) do
                owned[tonumber(gid) or 0] = true
            end
        end
    end

    local hasWork = currentGun < 20
    if not hasWork then return end

    teleportTo(POS_GUNSHOP)
    task.wait(0.35)

    for _, g in ipairs(GUN_CATALOG) do
        if not owned[g.id] and money >= g.price and g.price > 0 then
            fireRemote("GunShopBuy", g.id)
            money = money - g.price
            owned[g.id] = true
            task.wait(0.12)
        end
    end

    local bestId = currentGun
    for _, g in ipairs(GUN_CATALOG) do
        if owned[g.id] and g.id > bestId then
            bestId = g.id
        end
    end
    if bestId > currentGun then
        fireRemote("GunShopEquip", bestId)
        task.wait(0.15)
    end

    teleportTo(oldPos + Vector3.new(0, 1.5, 0))
    pcall(function() notify(TAB_NAME, "Best gun synced.", 2.5) end)
end

local function isTargetValid(t, fMode, rIdx)
    if not (t and t.part and t.part.Parent) then return false end
    local cd = State.recentlyShot[t.herdId]
    if cd and (tick() - cd) <= 4.5 then return false end
    if not matchesFilter(t.tier, fMode, rIdx) then return false end
    local ok, pos = pcall(function() return t.part.Position end)
    return ok and pos and pos.Z < getMaxRangeZ()
end

local function pickTarget(sticky)
    local fMode = UI.GetValue("autoshot_filter") or 0
    local rIdx  = UI.GetValue("autoshot_rarity") or 0
    local prio  = UI.GetValue("autoshot_prio") or 0
    local now   = tick()

    if sticky and isTargetValid(State.activeTarget, fMode, rIdx) then
        local id = State.activeTarget.herdId
        for i = 1, #State.herd do
            if State.herd[i].herdId == id then
                return State.herd[i]
            end
        end
    end

    local camPos  = Camera and Camera.CFrame.Position or POS_SCOPELINE
    local camLook = Camera and Camera.CFrame.LookVector or Vector3.new(0, 0, 1)

    local best, bestScore = nil, -math.huge
    local list = table.clone(State.herd)
    for _, e in ipairs(list) do
        local cd = State.recentlyShot[e.herdId]
        if e.inRange and e.part and e.part.Parent and (not cd or (now - cd) > 4.5) and matchesFilter(e.tier, fMode, rIdx) then
            local score
            if prio == 0 then
                score = e.value
            elseif prio == 1 then
                score = e.rank * 1e15 + e.value
            elseif prio == 2 then
                score = e.z
            elseif prio == 3 then
                score = -e.z
            else
                local d = e.pos - camPos
                local m = d.Magnitude
                score = (m > 0.01) and camLook:Dot(d / m) or 0
            end
            if score > bestScore then
                bestScore = score
                best = e
            end
        end
    end
    return best
end

-- Collector: samples HerdView at ~6 Hz for ESP and target prediction.
task.spawn(function()
    while isAlive() do
        if State.mappedCount == 0 then
            State.mappedCount = syncRaritiesFromIndex()
        end

        local out, seen = {}, {}
        local hv   = workspace:FindFirstChild("HerdView")
        local maxZ = getMaxRangeZ()
        local now  = tick()

        for hid, ts in pairs(State.recentlyShot) do
            if (now - ts) > 4.5 then
                State.recentlyShot[hid] = nil
            end
        end

        if hv then
            for _, model in ipairs(hv:GetChildren()) do
                local hid = model:GetAttribute("HerdId")
                local part = hid and getAnimalPart(model)
                if part then
                    local ok, pos = pcall(function() return part.Position end)
                    if ok and pos then
                        seen[hid] = true
                        local prev = State.posHistory[hid]
                        local vel  = Vector3.zero
                        if prev then
                            local dt = now - prev.t
                            if dt > 0.02 and dt < 1.0 then
                                local rv = (pos - prev.pos) / dt
                                if rv.Magnitude <= 60 then vel = rv end
                            end
                        end
                        State.posHistory[hid] = { pos = pos, t = now, vel = vel }

                        local tier  = CREATURE_TIER[model.Name] or "Common"
                        local meta  = RARITY_META[tier] or RARITY_META.Common
                        local stage = getStageAtZ(pos.Z)
                        out[#out + 1] = {
                            herdId  = hid,
                            name    = model.Name,
                            tier    = tier,
                            rank    = meta.rank,
                            stage   = stage,
                            value   = getStageCash(stage) * meta.mult,
                            color   = meta.color,
                            part    = part,
                            pos     = pos,
                            vel     = vel,
                            z       = pos.Z,
                            inRange = (pos.Z < maxZ),
                        }
                    end
                end
            end
        end

        for hid in pairs(State.posHistory) do
            if not seen[hid] then
                State.posHistory[hid] = nil
            end
        end

        State.herd = out
        task.wait(0.15)
    end
end)

-- AFK Tap Boost worker
task.spawn(function()
    while isAlive() do
        local on = UI.GetValue("afk_tap_on")
        local interval = math.max(0.2, tonumber(UI.GetValue("afk_tap_delay")) or 0.8)

        if on and LocalPlayer then
            local onlyAfk    = UI.GetValue("afk_tap_only_afk")
            local isTraining = (LocalPlayer:GetAttribute("AfkTraining") == true)
            if onlyAfk and not isTraining then
                task.wait(0.4)
            else
                local smart = UI.GetValue("afk_tap_smart")
                local rem   = (tonumber(LocalPlayer:GetAttribute("AfkBoostUntil")) or 0) - os.time()
                if (not smart) or rem < 5 then
                    if fireRemote("AfkBoost") then
                        State.clickCount = State.clickCount + 1
                        State.status = "AfkBoost Fired"
                    end
                else
                    State.status = string.format("x2 Active (%ds)", math.max(0, math.floor(rem)))
                end
                task.wait(interval)
            end
        else
            task.wait(0.4)
        end
    end
end)

-- Auto Shot manager + F8 scope exit bind
task.spawn(function()
    while isAlive() do
        local f8Down = isrbxactive() and iskeypressed(VK_F8)
        if f8Down and not State.f8Held then
            State.f8Held = true
            if UI.GetValue("autoshot_on") then
                UI.SetValue("autoshot_on", false)
            end
            exitScopeLine()
        elseif not f8Down then
            State.f8Held = false
        end

        local autoTp = UI.GetValue("autoshot_auto_tp")
        if autoTp and not State.wasAutoTp and LocalPlayer and LocalPlayer:GetAttribute("OnScopeLine") ~= true then
            enterScopeLine()
        end
        State.wasAutoTp = autoTp

        local autoOn = UI.GetValue("autoshot_on")
        if State.wasAutoShot and not autoOn then
            State.activeTarget = nil
            State.didMaxScope = false
            if UI.GetValue("autoshot_exit_off") then
                exitScopeLine()
            else
                State.status = "Auto Shot Off"
            end
        end
        State.wasAutoShot = autoOn

        if autoOn and LocalPlayer then
            local onLine = (LocalPlayer:GetAttribute("OnScopeLine") == true)
            if not onLine then
                State.didMaxScope = false
                if UI.GetValue("autoshot_auto_tp") then
                    if enterScopeLine() then
                        State.status = "TP -> ScopeLine"
                        task.wait(0.8)
                    end
                    onLine = (LocalPlayer:GetAttribute("OnScopeLine") == true)
                end
            end

            if onLine then
                if UI.GetValue("autoshot_auto_scope") and not State.didMaxScope then
                    State.didMaxScope = true
                    fireRemote("ScopeUse", 1)
                end

                local mode   = UI.GetValue("autoshot_mode") or 0
                local delay  = math.max(0.35, tonumber(UI.GetValue("autoshot_delay")) or 0.75)
                local target = pickTarget(mode == 0)
                State.activeTarget = target

                if target then
                    if mode == 1 then
                        local ok, pos = pcall(function() return target.part.Position end)
                        if ok and pos then
                            fireRemote("ShotFx", pos)
                            if fireRemote("HerdShoot", target.herdId) then
                                State.recentlyShot[target.herdId] = tick()
                                State.shotCount = State.shotCount + 1
                                State.status = string.format("Shot [%s S%d] %s", target.tier, target.stage, target.name)
                            end
                        end
                        task.wait(delay)
                    else
                        task.wait(0.10)
                    end
                else
                    State.status = "No In-Range Target"
                    task.wait(0.25)
                end
            else
                State.activeTarget = nil
                State.status = "Waiting for ScopeLine"
                task.wait(0.35)
            end
        else
            State.activeTarget = nil
            task.wait(0.15)
        end
    end
end)

-- Economy & farm automation
task.spawn(function()
    while isAlive() do
        local now = tick()
        local curCaught = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0
        local caughtNew = curCaught > State.lastCaught
        State.lastCaught = curCaught

        if UI.GetValue("auto_equip_best") and (caughtNew or (now - State.lastEquipAt) >= 10) then
            State.lastEquipAt = now
            fireRemote("EggAction", "EquipBest")
        end

        if UI.GetValue("auto_farm_upgrade") and LocalPlayer then
            local lvl  = tonumber(LocalPlayer:GetAttribute("FarmLevel")) or 1
            local cost = FARM_PRICES[lvl + 1]
            local cash = tonumber(LocalPlayer:GetAttribute("Money")) or 0
            if cost and cash >= cost then
                fireRemote("FarmUpgrade")
            end
        end

        if UI.GetValue("auto_freechest") then fireRemote("FreeChestClaim") end
        if UI.GetValue("auto_offline") then fireRemote("OfflineEarnings", "claim") end
        if UI.GetValue("auto_bounty") then
            for i = 1, 3 do fireRemote("Bounty", "Reward", i) end
        end

        if UI.GetValue("auto_sell_all") and (now - State.lastSellAt) >= 15 then
            State.lastSellAt = now
            fireRemote("EggAction", "SellAll")
        end

        task.wait(2.5)
    end
end)

-- Preallocated Drawing pool for ESP + live HUD
local MAX_ESP_SLOTS = 50
local espPool = {}

for i = 1, MAX_ESP_SLOTS do
    local box = Drawing.new("Square")
    box.Thickness = 1.5
    box.Filled = false
    box.Visible = false

    local nameTag = Drawing.new("Text")
    nameTag.Size = 13
    nameTag.Center = true
    nameTag.Outline = true
    nameTag.Font = 1
    nameTag.Visible = false

    local subTag = Drawing.new("Text")
    subTag.Size = 11
    subTag.Center = true
    subTag.Outline = true
    subTag.Font = 1
    subTag.Visible = false

    local tracer = Drawing.new("Line")
    tracer.Thickness = 1
    tracer.Visible = false

    espPool[i] = { box = box, nameTag = nameTag, subTag = subTag, tracer = tracer }
end

local hudText = Drawing.new("Text")
hudText.Size = 14
hudText.Center = false
hudText.Outline = true
hudText.Font = 2
hudText.Color = Color3.fromRGB(115, 255, 210)
hudText.Position = Vector2.new(18, 120)
hudText.Visible = false

local function hideSlot(slot)
    slot.box.Visible = false
    slot.nameTag.Visible = false
    slot.subTag.Visible = false
    slot.tracer.Visible = false
end

local renderConn = RunService.RenderStepped:Connect(function()
    local vp = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
    local cx, cy = vp.X * 0.5, vp.Y * 0.5
    local bottom = Vector2.new(cx, vp.Y)

    local autoOn   = UI.GetValue("autoshot_on")
    local shotMode = UI.GetValue("autoshot_mode") or 0

    if autoOn and shotMode == 0 then
        local t = State.activeTarget
        if t and t.part and t.part.Parent and isrbxactive() and Camera then
            local onLine = LocalPlayer and (LocalPlayer:GetAttribute("OnScopeLine") == true)
            local camCF  = Camera.CFrame
            -- Camera leaves Z < 38 during ShotCutscene; skip aiming while bullet flies.
            if onLine and camCF.Position.Z < 38 then
                local lead   = tonumber(UI.GetValue("autoshot_lead")) or 0.055
                local aimPos = t.part.Position + (t.vel or Vector3.zero) * lead
                local sPos, onScreen = WorldToScreen(aimPos)
                local delay  = math.max(0.45, tonumber(UI.GetValue("autoshot_delay")) or 0.75)
                local smooth = tonumber(UI.GetValue("autoshot_smooth")) or 0.70

                if onScreen then
                    local dx, dy = sPos.X - cx, sPos.Y - cy
                    if (dx * dx + dy * dy) <= 400 then
                        if (tick() - State.lastClickAt) >= delay then
                            State.lastClickAt = tick()
                            State.recentlyShot[t.herdId] = tick()
                            State.shotCount = State.shotCount + 1
                            State.status = string.format("Aim Shot [%s S%d] %s", t.tier, t.stage, t.name)
                            mouse1click()
                        end
                    else
                        local mx = math.clamp(dx * smooth, -130, 130)
                        local my = math.clamp(dy * smooth, -130, 130)
                        if math.abs(mx) >= 1 or math.abs(my) >= 1 then
                            mousemoverel(mx, my)
                        end
                    end
                else
                    local rel   = camCF:PointToObjectSpace(aimPos)
                    local yaw   = math.atan2(rel.X, -rel.Z)
                    local horiz = math.sqrt(rel.X * rel.X + rel.Z * rel.Z)
                    local pitch = math.atan2(rel.Y, math.max(horiz, 0.001))
                    local mx    = math.clamp(yaw * 950 * smooth, -130, 130)
                    local my    = math.clamp(-pitch * 950 * smooth, -130, 130)
                    if math.abs(mx) >= 1 or math.abs(my) >= 1 then
                        mousemoverel(mx, my)
                    end
                end
            end
        end
    end

    if autoOn and UI.GetValue("autoshot_hud") then
        local caught = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0
        local money  = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Money")) or 0
        local cGain  = math.max(0, math.floor(caught - State.initialCaught))
        local mGain  = math.max(0, money - State.initialMoney)
        local t = State.activeTarget
        local tStr = t and string.format("[%s S%d] %s", t.tier, t.stage, t.name) or "Scanning..."
        local mStr = (shotMode == 0) and "Legit" or "Silent"
        hudText.Text = string.format(
            "AUTO SHOT (%s) | %s | Shots: %d | Caught: +%d | +$%s | [F8] Exit Scope",
            mStr, tStr, State.shotCount, cGain, shortNumber(mGain)
        )
        hudText.Visible = true
    else
        hudText.Visible = false
    end

    if not UI.GetValue("esp_on") then
        for i = 1, MAX_ESP_SLOTS do hideSlot(espPool[i]) end
        return
    end

    local fMode     = UI.GetValue("esp_filter") or 0
    local rIdx      = UI.GetValue("esp_rarity") or 0
    local onlyRange = UI.GetValue("esp_in_range")
    local showBox   = UI.GetValue("esp_box")
    local showName  = UI.GetValue("esp_name")
    local showDist  = UI.GetValue("esp_dist")
    local showVal   = UI.GetValue("esp_value")
    local showTrace = UI.GetValue("esp_tracers")
    local maxDist   = UI.GetValue("esp_max_dist") or 1800

    local hrp      = getHRP()
    local myPos    = hrp and hrp.Position
    local lockedId = State.activeTarget and State.activeTarget.herdId

    local n    = 0
    local list = State.herd
    for i = 1, #list do
        if n >= MAX_ESP_SLOTS then break end
        local e = list[i]
        if e.part and e.part.Parent and (not onlyRange or e.inRange) and matchesFilter(e.tier, fMode, rIdx) then
            local pos  = e.part.Position
            local dist = myPos and (myPos - pos).Magnitude or pos.Z
            if dist <= maxDist then
                local sPos, visible = WorldToScreen(pos)
                if visible then
                    n = n + 1
                    local slot   = espPool[n]
                    local locked = (lockedId ~= nil and e.herdId == lockedId)
                    local col    = locked and Color3.fromRGB(255, 255, 0) or e.color
                    local h      = math.clamp(950 / (dist + 1), 16, 110)
                    local w      = h * 0.85
                    local topX   = sPos.X - w * 0.5
                    local topY   = sPos.Y - h * 0.5

                    if showBox then
                        slot.box.Position = Vector2.new(topX, topY)
                        slot.box.Size     = Vector2.new(w, h)
                        slot.box.Color    = col
                        slot.box.Visible  = true
                    else
                        slot.box.Visible = false
                    end

                    if showName then
                        local tag = locked and "[TARGET] " or ""
                        slot.nameTag.Text     = string.format("%s[S%d | %s] %s", tag, e.stage, e.tier, e.name)
                        slot.nameTag.Position = Vector2.new(sPos.X, topY - 15)
                        slot.nameTag.Color    = col
                        slot.nameTag.Visible  = true
                    else
                        slot.nameTag.Visible = false
                    end

                    if showDist or showVal then
                        local parts = {}
                        if showDist then parts[#parts + 1] = string.format("%dm", math.floor(dist)) end
                        if showVal  then parts[#parts + 1] = "$" .. shortNumber(e.value) .. "/s" end
                        parts[#parts + 1] = e.inRange and "IN" or "OUT"
                        slot.subTag.Text     = table.concat(parts, " | ")
                        slot.subTag.Position = Vector2.new(sPos.X, topY + h + 2)
                        slot.subTag.Color    = e.inRange and Color3.fromRGB(120, 255, 130) or Color3.fromRGB(255, 110, 110)
                        slot.subTag.Visible  = true
                    else
                        slot.subTag.Visible = false
                    end

                    if showTrace then
                        slot.tracer.From    = bottom
                        slot.tracer.To      = Vector2.new(sPos.X, sPos.Y)
                        slot.tracer.Color   = col
                        slot.tracer.Visible = true
                    else
                        slot.tracer.Visible = false
                    end
                end
            end
        end
    end

    for i = n + 1, MAX_ESP_SLOTS do
        hideSlot(espPool[i])
    end
end)

local function destroyHub(isReload)
    if State.unloading then return end
    State.unloading = true

    if _G.SFA_HUB_BOOT == BOOT_ID then
        _G.SFA_HUB_BOOT = nil
    end

    pcall(function() renderConn:Disconnect() end)
    pcall(function() hudText:Remove() end)
    for i = 1, MAX_ESP_SLOTS do
        pcall(function()
            espPool[i].box:Remove()
            espPool[i].nameTag:Remove()
            espPool[i].subTag:Remove()
            espPool[i].tracer:Remove()
        end)
    end

    if not isReload then
        task.spawn(function()
            task.wait(0.08)
            pcall(function() UI.RemoveTab(TAB_NAME) end)
            pcall(function() notify(TAB_NAME, "Unloaded.", 2.5) end)
        end)
    end
end
_G.SFA_HUB_STOP = destroyHub

UI.AddTab(TAB_NAME, function(tab)
    local left = tab:Section("Automation", "Left", { "AFK & Tap", "Auto Shot", "Farm & TP" }, 440)

    if left.page == 0 then
        left:Toggle("afk_tap_on", "Auto Click Tap x2", false)
        local kb = left:Keybind("afk_tap_kb", VK_F6, "toggle")
        kb:AddToHotkey("Auto Tap x2", "afk_tap_on")
        left:Tip("Fires AfkBoost while at the AFK station")

        left:Toggle("afk_tap_only_afk", "Only While AFK Training", true)
        left:Toggle("afk_tap_smart", "Smart Refresh (<5s)", false)
        left:SliderFloat("afk_tap_delay", "Interval (s)", 0.2, 5.0, 0.8, "%.1f")

        left:Spacing()
        left:Button("Trigger Tap x2 Once", function()
            task.spawn(function()
                if fireRemote("AfkBoost") then
                    State.clickCount = State.clickCount + 1
                    State.status = "Manual AfkBoost"
                end
            end)
        end)
        left:Button("Upgrade AFK Dummy Once", function()
            task.spawn(function() fireRemote("AfkUpgrade") end)
        end)
        left:Button("Max Scope Power (100%)", function()
            task.spawn(function() fireRemote("ScopeUse", 1) end)
        end)

    elseif left.page == 1 then
        left:Toggle("autoshot_on", "Auto Shot Animals", false)
        local skb = left:Keybind("autoshot_kb", VK_F7, "toggle")
        skb:AddToHotkey("Auto Shot", "autoshot_on")
        left:Tip("F7 toggles Auto Shot; F8 exits ScopeLine and unlocks the camera")

        left:Combo("autoshot_mode", "Shot Mode", SHOT_MODES, 0)
        left:Combo("autoshot_prio", "Target Priority", SHOT_PRIOS, 0)
        left:Combo("autoshot_filter", "Rarity Filter", FILTER_MODES, 0)
        left:Combo("autoshot_rarity", "Target Rarity", RARITIES, 2)
        left:Toggle("autoshot_auto_tp", "Auto TP to ScopeLine", false)
        left:Toggle("autoshot_exit_off", "Auto Exit Scope When Off", true)
        left:Toggle("autoshot_auto_scope", "Auto Max Scope Power", true)
        left:Toggle("autoshot_hud", "Show Auto Shot HUD", true)
        left:SliderFloat("autoshot_smooth", "Aim Smoothness", 0.20, 1.00, 0.70, "%.2f")
        left:SliderFloat("autoshot_lead", "Velocity Lead (s)", 0.00, 0.15, 0.055, "%.3f")
        left:SliderFloat("autoshot_delay", "Shot Cooldown (s)", 0.35, 3.0, 0.75, "%.2f")
        left:Button("TP -> ScopeLine Now", function()
            task.spawn(enterScopeLine)
        end)
        left:Button("Exit ScopeLine Now [F8]", function()
            task.spawn(function()
                if UI.GetValue("autoshot_on") then
                    UI.SetValue("autoshot_on", false)
                end
                exitScopeLine()
            end)
        end)

    elseif left.page == 2 then
        left:Toggle("auto_equip_best", "Auto Equip Best Pets", true)
        left:Toggle("auto_farm_upgrade", "Auto Upgrade Farm (Smart)", false)
        left:Toggle("auto_freechest", "Auto Claim Free Chest", false)
        left:Toggle("auto_offline", "Auto Claim Offline Cash", false)
        left:Toggle("auto_bounty", "Auto Claim Bounties", false)
        left:Toggle("auto_sell_all", "Auto Sell Unequipped (15s)", false)

        left:Spacing()
        left:Button("TP, Buy & Equip Best Gun", function()
            task.spawn(buyBestGunsAndReturn)
        end)
        left:Button("Sell All Unequipped Now", function()
            task.spawn(function() fireRemote("EggAction", "SellAll") end)
        end)
        left:Button("TP -> ScopeLine", function()
            task.spawn(enterScopeLine)
        end)
        left:Button("TP -> My Farm", function()
            task.spawn(function()
                local f = getMyFarmPos()
                if f then teleportTo(f) end
            end)
        end)
        left:Button("TP -> GunShop", function()
            task.spawn(function() teleportTo(POS_GUNSHOP) end)
        end)
        left:Button("TP -> SellPad", function()
            task.spawn(function() teleportTo(POS_SELLPAD) end)
        end)
    end

    local esp = tab:Section("Rarity & Value ESP", "Right")
    esp:Toggle("esp_on", "Enable ESP", true)
    esp:Combo("esp_filter", "Filter", FILTER_MODES, 0)
    esp:Combo("esp_rarity", "Rarity", RARITIES, 0)
    esp:Toggle("esp_in_range", "In-Range Only", false)
    esp:Toggle("esp_box", "2D Boxes", true)
    esp:Toggle("esp_name", "Stage, Rarity & Name", true)
    esp:Toggle("esp_dist", "Distance & Range", true)
    esp:Toggle("esp_value", "Est. Cash/s", true)
    esp:Toggle("esp_tracers", "Tracers", false)
    esp:SliderInt("esp_max_dist", "Max Distance", 100, 2500, 1800)

    local stat = tab:Section("Status & Config", "Right")
    local isAfk   = LocalPlayer and (LocalPlayer:GetAttribute("AfkTraining") == true)
    local onLine  = LocalPlayer and (LocalPlayer:GetAttribute("OnScopeLine") == true)
    local boost   = math.floor((LocalPlayer and tonumber(LocalPlayer:GetAttribute("AfkBoostUntil")) or 0) - os.time())
    local range   = LocalPlayer and tonumber(LocalPlayer:GetAttribute("ScopePoints")) or 0
    local money   = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Money")) or 0
    local caught  = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0
    local farmLvl = LocalPlayer and tonumber(LocalPlayer:GetAttribute("FarmLevel")) or 1
    local nxtFarm = FARM_PRICES[farmLvl + 1]

    stat:Text("State: " .. (isAfk and "AFK" or (onLine and "ScopeLine" or "Roaming")))
    stat:Text(boost > 0 and string.format("x2 Boost: %ds", boost) or "x2 Boost: OFF")
    stat:Text(string.format("Money: $%s | Range: %s (Z %d)", shortNumber(money), shortNumber(range), math.floor(getMaxRangeZ())))
    stat:Text(string.format("Farm Lv.%d (%s) | Caught: %d", farmLvl, nxtFarm and ("$" .. shortNumber(nxtFarm)) or "MAX", math.floor(caught)))
    stat:Text("Status: " .. State.status)

    stat:Button("Save Config", saveConfig)
    stat:Button("Load Config", loadConfig)
    stat:Button("Unload Hub", function() destroyHub(false) end)
end)

pcall(function() notify(TAB_NAME, "Loaded! F6=Tap | F7=Shot | F8=Exit Scope", 4) end)
print("[SnipeForAnimalsHub] Loaded | Index: " .. tostring(State.mappedCount) .. " | Stages: " .. tostring(#STAGE_BOUNDS))
