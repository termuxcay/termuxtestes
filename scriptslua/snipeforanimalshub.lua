-- C:/Users/Termux/SnipeForAnimalsHub_Matcha.lua
--[[
    ===================================================================
    SNIPE FOR ANIMALS HUB — MATCHA NATIVE LUAVM (V4.0 ULTIMATE)
    ===================================================================
    Game: Snipe For Animals (PlaceId: 134649509355224)
    Runtime: Matcha External LuaVM (Luau)

    Features:
    1. Pro Auto Shot (F7):
       - Mode 0: Legit Aim + Click (Velocity Lead Prediction, Target
         Stickiness, Cutscene Guard, Full 3D Off-Screen Tracking).
       - Mode 1: Silent Remote + ShotFx (Fast background farm with
         4s per-HerdId cooldown).
       - 5 Target Priorities (Highest Cash Value, Highest Rarity,
         Furthest In-Range Stage, Nearest, Closest to Crosshair).
       - Live On-Screen Auto Shot HUD (+Caught & +$Money gained).
    2. Pro AFK & Tap (F6):
       - Hybrid Auto Click Tap x2 (AfkBoost) with Smart Refresh (<5s).
    3. Zero-Spam Smart Auto Farm & Economy:
       - Auto Equip Best Pets (on catch + periodic)
       - Smart Auto Upgrade Farm (checks exact FarmLevel cost first)
       - Auto Claim Free Chest, Offline Cash, Bounties & Auto SellAll
       - One-Click TP, Buy & Equip Best Gun (returns to prior pos)
       - Quick Teleports (ScopeLine, GunShop, SellPad, My Farm)
    4. Pro Rarity & Value ESP (50-slot Drawing Pool, Two-Loop Pattern):
       - Exact in-game rarities (159 pre-mapped + live AnimalIndex sync)
       - Stage 1..18 + Cash Value calculation + [TARGET] highlight
    ===================================================================
]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local HttpService       = game:GetService("HttpService")
local LocalPlayer       = Players.LocalPlayer
local Camera            = workspace.CurrentCamera

local CONFIG_FILE = "snipe_for_animals_hub.json"
local TAB_NAME    = "Snipe For Animals Hub"

if _G.SFA_HUB_STOP then
    pcall(_G.SFA_HUB_STOP, true)
end
local SCRIPT_ID = tick()
_G.SFA_HUB_BOOT = SCRIPT_ID

local function isAlive()
    return _G.SFA_HUB_BOOT == SCRIPT_ID
end

-----------------------------------------------------------------------
-- CONSTANTS: RARITIES, STAGE CASH, FARM PRICES, GUN CATALOG
-----------------------------------------------------------------------
local RARITY_LIST = {
    "Common", "Uncommon", "Rare", "Epic", "Legendary",
    "Mythic", "Humanoid", "Secret", "Mystery"
}

local RARITY_RANK = {
    Common    = 1,
    Uncommon  = 2,
    Rare      = 3,
    Epic      = 4,
    Legendary = 5,
    Mythic    = 6,
    Humanoid  = 7,
    Secret    = 8,
    Mystery   = 9,
}

local RARITY_MULT = {
    Common    = 1.0,
    Uncommon  = 1.5,
    Rare      = 2.5,
    Epic      = 4.0,
    Legendary = 6.0,
    Mythic    = 10.0,
    Humanoid  = 12.0,
    Secret    = 15.0,
    Mystery   = 75.0,
}

local RARITY_COLORS = {
    Common    = Color3.fromRGB(165, 235, 165),
    Uncommon  = Color3.fromRGB(90, 245, 140),
    Rare      = Color3.fromRGB(65, 185, 255),
    Epic      = Color3.fromRGB(190, 100, 255),
    Legendary = Color3.fromRGB(255, 200, 65),
    Mythic    = Color3.fromRGB(255, 80, 145),
    Humanoid  = Color3.fromRGB(255, 145, 65),
    Secret    = Color3.fromRGB(100, 255, 245),
    Mystery   = Color3.fromRGB(225, 110, 255),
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

-- 159 pre-mapped creatures (exact in-game AnimalIndex rarities + Mystery fallbacks)
local CREATURE_TIER = {
    ["Chick"]="Common",["Bunny"]="Common",["Pig"]="Common",["Sheep"]="Uncommon",
    ["Horse"]="Uncommon",["Cow"]="Uncommon",["Scarecrow"]="Rare",["Bull"]="Rare",
    ["MushroomMan"]="Common",["Fox"]="Common",["Owl"]="Uncommon",["Deer"]="Uncommon",
    ["Boar"]="Uncommon",["Bear"]="Rare",["Moose"]="Rare",["Meerkat"]="Common",
    ["Zebra"]="Uncommon",["Hyena"]="Uncommon",["Giraffe"]="Rare",["Rhino"]="Uncommon",
    ["RhinoGuard"]="Rare",["Sloth"]="Uncommon",["Monkey"]="Uncommon",["Tapir"]="Uncommon",
    ["Jaguar"]="Rare",["Crocodile"]="Epic",["Lion"]="Epic",["Gorilla"]="Epic",
    ["Mammoth"]="Epic",["Cobra"]="Rare",["Fennec"]="Uncommon",["Mummy"]="Rare",
    ["MummyCroc"]="Epic",["Anaconda"]="Rare",["Sandworm"]="Epic",["Vulture"]="Uncommon",
    ["Snowman"]="Rare",["Walrus"]="Uncommon",["PolarBear"]="Rare",["Yeti"]="Mythic",
    ["GlacierBear"]="Legendary",["Troll"]="Rare",["PlagueDoctor"]="Epic",["Raptor"]="Epic",
    ["Triceratops"]="Legendary",["Stegosaurus"]="Legendary",["TRex"]="Secret",["Pterodactyl"]="Secret",
    ["Pufferfish"]="Epic",["Dolphin"]="Rare",["Shark"]="Legendary",["Anglerfish"]="Epic",
    ["Orca"]="Epic",["Whale"]="Epic",["Kraken"]="Secret",["Leviathan"]="Secret",
    ["CoralWhale"]="Legendary",["SeaSerpent"]="Legendary",["SeaKing"]="Mythic",["WorldSerpent"]="Secret",
    ["VoidAngler"]="Mythic",["SwampThing"]="Legendary",["Elephant"]="Epic",["TikiMan"]="Rare",
    ["Sabertooth"]="Epic",["DrillMole"]="Secret",["Anubis"]="Legendary",["ScorpionKing"]="Legendary",
    ["Werewolf"]="Mythic",["StarJelly"]="Mythic",["Samurai"]="Secret",["StrongmanGorilla"]="Secret",
    ["FireDemon"]="Secret",["BoneChief"]="Mythic",["Narwhal"]="Legendary",["GhostPirate"]="Mythic",
    ["Wendigo"]="Legendary",["StegoFortress"]="Mythic",["BoneCentipede"]="Mythic",["SpiderQueen"]="Secret",
    ["Basilisk"]="Mythic",["UfoCow"]="Secret",["SkeletonKing"]="Mythic",["PaperTiger"]="Secret",
    ["MountainRam"]="Mythic",["VolcanoTurtle"]="Mythic",["FeatheredSerpent"]="Legendary",["WarBoar"]="Secret",
    ["ForestStag"]="Epic",["HeadlessHorseman"]="Secret",["SkeletonHorse"]="Legendary",["PeacockEmperor"]="Epic",
    ["ClownLion"]="Secret",["BoxerKangaroo"]="Mythic",["CircusSeal"]="Legendary",["JackInTheBox"]="Legendary",
    ["JesterMonkey"]="Mythic",["LavaTitan"]="Secret",["LavaBull"]="Mythic",
    ["SixWingAngel"]="Mystery",["Phoenix"]="Mystery",["Witch"]="Mystery",["WizardOwl"]="Mystery",
    ["PumpkinPig"]="Mystery",["ZombieCow"]="Mystery",["BeehiveBear"]="Mystery",["OstrichRider"]="Mystery",
    ["Shaman"]="Mystery",["Flytrap"]="Mystery",["SkeletonExplorer"]="Mystery",["Genie"]="Mystery",
    ["Sphinx"]="Mystery",["IceGolem"]="Mystery",["Viking"]="Mystery",["FrogPrince"]="Mystery",
    ["PirateCrab"]="Mystery",["Mermaid"]="Mystery",["DiverSquid"]="Mystery",["SkeletonShark"]="Mystery",
    ["Caveman"]="Mystery",["FossilRex"]="Mystery",["JellyDragon"]="Mystery",["GumballMachine"]="Mystery",
    ["CannonElephant"]="Mystery",["FortuneTeller"]="Mystery",["Reaper"]="Mystery",["Vampire"]="Mystery",
    ["ObsidianGolem"]="Mystery",["Oni"]="Mystery",["Ninja"]="Mystery",["Gargoyle"]="Mystery",
    ["Wizard"]="Mystery",["Atlas"]="Mystery",["Medusa"]="Mystery",["HologramDragon"]="Mystery",
    ["SpiderTank"]="Mystery",["CrystalGiant"]="Mystery",["Mimic"]="Mystery",["TimeKeeper"]="Mystery",
    ["GalaxyDragon"]="Mystery",["CometDragon"]="Mystery",
}

local function loadLiveRaritiesFromIndex()
    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
    local ai = pg and pg:FindFirstChild("AnimalIndex")
    if not ai then return 0 end

    local count = 0
    for _, d in ipairs(ai:GetDescendants()) do
        if d.ClassName == "TextLabel" then
            local txt = d.Text
            if txt and RARITY_RANK[txt] then
                local p = d.Parent
                if p and p.Name and p.Name ~= "" and p.Name ~= "Detail" and p.Name ~= "Stage" then
                    CREATURE_TIER[p.Name] = txt
                    count = count + 1
                end
            end
        end
    end
    return count
end

local mappedCount = loadLiveRaritiesFromIndex()

-- Cache Stage Z bounds once at startup (zero per-frame lookup)
local STAGE_BOUNDS = {}
do
    local stFolder = workspace:FindFirstChild("Stages")
    if stFolder then
        for _, st in ipairs(stFolder:GetChildren()) do
            local num = tonumber(string.match(st.Name, "^Stage(%d+)$"))
            local sz = st:GetAttribute("StartZ")
            local ez = st:GetAttribute("EndZ")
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

local function getStageCash(stageNum)
    if STAGE_CASH[stageNum] then return STAGE_CASH[stageNum] end
    return STAGE_CASH[#STAGE_CASH] * (6.4 ^ math.max(0, stageNum - #STAGE_CASH))
end

local SHOT_MODES        = { "Legit Aim + Click (Shows Catch)", "Silent Remote + ShotFx (Fast)" }
local SHOT_PRIOS        = {
    "Highest Cash Value (Stage x Rarity)",
    "Highest Rarity",
    "Furthest In-Range (Max Stage)",
    "Nearest (Min Z)",
    "Closest to Crosshair"
}
local FILTER_MODES      = { "All Rarities", "Selected Rarity Only", "Min Rarity & Above" }

local POS_SCOPELINE = Vector3.new(0, 4, 24)
local POS_GUNSHOP   = Vector3.new(-64.48, 4, 8.99)
local POS_SELLPAD   = Vector3.new(57.48, 4, 8.99)

-----------------------------------------------------------------------
-- HELPERS
-----------------------------------------------------------------------
local RemotesFolder = ReplicatedStorage:FindFirstChild("Remotes")

local function getRemote(name)
    if not (RemotesFolder and RemotesFolder.Parent) then
        RemotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
    end
    return RemotesFolder and RemotesFolder:FindFirstChild(name)
end

local function fireSafe(remoteName, ...)
    local rem = getRemote(remoteName)
    if not rem then return false end
    local args = {...}
    local ok = pcall(function()
        rem:FireServer(table.unpack(args))
    end)
    return ok
end

local function shortFormat(n)
    n = tonumber(n) or 0
    if n >= 1e18 then return string.format("%.2fQi", n / 1e18)
    elseif n >= 1e15 then return string.format("%.2fQa", n / 1e15)
    elseif n >= 1e12 then return string.format("%.2fT", n / 1e12)
    elseif n >= 1e9 then return string.format("%.2fB", n / 1e9)
    elseif n >= 1e6 then return string.format("%.2fM", n / 1e6)
    elseif n >= 1e3 then return string.format("%.1fK", n / 1e3)
    end
    return tostring(math.floor(n))
end

local function getHRP()
    local char = LocalPlayer and LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function teleportToPos(vec3)
    local hrp = getHRP()
    if not hrp then return false end
    local ok = pcall(function()
        hrp.CFrame = CFrame.new(vec3)
        hrp.AssemblyLinearVelocity = Vector3.zero
    end)
    return ok
end

local function getMyFarmPos()
    local farms = workspace:FindFirstChild("Farms")
    if not (farms and LocalPlayer) then return nil end
    for _, f in ipairs(farms:GetChildren()) do
        if f:GetAttribute("Owner") == LocalPlayer.UserId or f:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
            local area = f:GetAttribute("Area")
            local size = f:GetAttribute("AreaSize")
            if typeof(area) == "CFrame" and typeof(size) == "Vector3" then
                return (area * CFrame.new(0, 4, -size.Z / 2 - 7)).Position
            end
        end
    end
    return nil
end

local function getMaxRangeZ()
    local rw = workspace:FindFirstChild("ReachWall")
    if rw then
        local ok, pos = pcall(function() return rw.Position end)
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

local function matchesFilter(tier, filterModeIdx, selectedIdx)
    if filterModeIdx == 0 then return true end
    local targetTier = RARITY_LIST[(selectedIdx or 0) + 1] or "Common"
    if filterModeIdx == 1 then return tier == targetTier end
    local targetRank = RARITY_RANK[targetTier] or 1
    local tierRank   = RARITY_RANK[tier] or 1
    return tierRank >= targetRank
end

-----------------------------------------------------------------------
-- RUNTIME STATE & CONFIG
-----------------------------------------------------------------------
local clickCount    = 0
local shotCount     = 0
local initialCaught = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0
local initialMoney  = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Money")) or 0
local lastKnownCaught = initialCaught
local lastStatus    = "Idle"
local herdTargets   = {}
local posHistory    = {} -- [herdId] = { pos = Vector3, t = number, vel = Vector3 }
local recentlyShot  = {} -- [herdId] = timestamp
local activeTarget  = nil

local WIDGET_IDS = {
    "afk_tap_on", "afk_tap_only_afk", "afk_tap_smart", "afk_tap_delay",
    "autoshot_on", "autoshot_mode", "autoshot_prio", "autoshot_filter",
    "autoshot_rarity", "autoshot_smooth", "autoshot_lead", "autoshot_delay",
    "autoshot_auto_tp", "autoshot_auto_scope", "autoshot_hud",
    "auto_equip_best", "auto_farm_upgrade", "auto_freechest",
    "auto_offline", "auto_bounty", "auto_sell_all",
    "esp_on", "esp_filter", "esp_rarity", "esp_in_range",
    "esp_box", "esp_name", "esp_dist", "esp_value", "esp_tracers", "esp_max_dist",
}

local function saveConfig()
    local dump = {}
    for _, id in ipairs(WIDGET_IDS) do
        dump[id] = UI.GetValue(id)
    end
    writefile(CONFIG_FILE, HttpService:JSONEncode(dump))
    pcall(function() notify(TAB_NAME, "Config saved!", 3) end)
end

local function loadConfig()
    if not isfile(CONFIG_FILE) then
        warn("[SnipeForAnimalsHub] Config file not found.")
        return
    end
    local ok, dump = pcall(function()
        return HttpService:JSONDecode(readfile(CONFIG_FILE))
    end)
    if ok and type(dump) == "table" then
        for _, id in ipairs(WIDGET_IDS) do
            if dump[id] ~= nil then
                UI.SetValue(id, dump[id])
            end
        end
        pcall(function() notify(TAB_NAME, "Config loaded!", 3) end)
    end
end

-----------------------------------------------------------------------
-- COLLECTOR LOOP (0.15s — VELOCITY, STAGE & CASH VALUE)
-----------------------------------------------------------------------
task.spawn(function()
    while isAlive() do
        if mappedCount == 0 then
            mappedCount = loadLiveRaritiesFromIndex()
        end

        local out = {}
        local seenIds = {}
        local hv = workspace:FindFirstChild("HerdView")
        local maxZ = getMaxRangeZ()
        local now = tick()

        for hid, ts in pairs(recentlyShot) do
            if (now - ts) > 4.5 then
                recentlyShot[hid] = nil
            end
        end

        if hv then
            for _, model in ipairs(hv:GetChildren()) do
                local hid = model:GetAttribute("HerdId")
                if hid then
                    local part = getAnimalPart(model)
                    if part then
                        local ok, pos = pcall(function() return part.Position end)
                        if ok and pos then
                            seenIds[hid] = true
                            local prev = posHistory[hid]
                            local vel = Vector3.zero
                            if prev then
                                local dt = now - prev.t
                                if dt > 0.02 and dt < 1.0 then
                                    local rawVel = (pos - prev.pos) / dt
                                    if rawVel.Magnitude <= 60 then
                                        vel = rawVel
                                    end
                                end
                            end
                            posHistory[hid] = { pos = pos, t = now, vel = vel }

                            local tier  = CREATURE_TIER[model.Name] or "Common"
                            local rank  = RARITY_RANK[tier] or 1
                            local stage = getStageAtZ(pos.Z)
                            local val   = getStageCash(stage) * (RARITY_MULT[tier] or 1)

                            out[#out + 1] = {
                                herdId  = hid,
                                name    = model.Name,
                                tier    = tier,
                                rank    = rank,
                                stage   = stage,
                                value   = val,
                                color   = RARITY_COLORS[tier] or Color3.fromRGB(220, 220, 220),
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
        end

        for hid in pairs(posHistory) do
            if not seenIds[hid] then
                posHistory[hid] = nil
            end
        end

        herdTargets = out
        task.wait(0.15)
    end
end)

-----------------------------------------------------------------------
-- WORKER 1: AUTO CLICK TAP x2 (HYBRID)
-----------------------------------------------------------------------
task.spawn(function()
    while isAlive() do
        local enabled  = UI.GetValue("afk_tap_on")
        local interval = tonumber(UI.GetValue("afk_tap_delay")) or 0.8
        if interval < 0.2 then interval = 0.2 end

        if enabled and LocalPlayer then
            local onlyAfk    = UI.GetValue("afk_tap_only_afk")
            local isTraining = (LocalPlayer:GetAttribute("AfkTraining") == true)

            if onlyAfk and not isTraining then
                task.wait(0.4)
            else
                local smart      = UI.GetValue("afk_tap_smart")
                local boostUntil = tonumber(LocalPlayer:GetAttribute("AfkBoostUntil")) or 0
                local remaining  = boostUntil - os.time()

                if (not smart) or (remaining < 5) then
                    if fireSafe("AfkBoost") then
                        clickCount = clickCount + 1
                        lastStatus = "Fired AfkBoost (x2)"
                    end
                else
                    lastStatus = string.format("x2 Active (%ds)", math.max(0, math.floor(remaining)))
                end
                task.wait(interval)
            end
        else
            task.wait(0.4)
        end
    end
end)

-----------------------------------------------------------------------
-- TARGET SELECTOR WITH STICKINESS & 5 PRIORITY MODES
-----------------------------------------------------------------------
local function isTargetStillValid(t, fMode, rIdx)
    if not (t and t.part and t.part.Parent) then return false end
    local cd = recentlyShot[t.herdId]
    if cd and (tick() - cd) <= 4.5 then return false end
    if not matchesFilter(t.tier, fMode, rIdx) then return false end
    local ok, pos = pcall(function() return t.part.Position end)
    if not (ok and pos and pos.Z < getMaxRangeZ()) then return false end
    return true
end

local function pickBestTarget(keepSticky)
    local fMode = UI.GetValue("autoshot_filter") or 0
    local rIdx  = UI.GetValue("autoshot_rarity") or 0
    local prio  = UI.GetValue("autoshot_prio") or 0
    local now   = tick()

    if keepSticky and activeTarget and isTargetStillValid(activeTarget, fMode, rIdx) then
        -- Refresh dynamic fields from latest collector snapshot
        for i = 1, #herdTargets do
            local e = herdTargets[i]
            if e.herdId == activeTarget.herdId then
                return e
            end
        end
    end

    local camPos = Camera and Camera.CFrame.Position or POS_SCOPELINE
    local camLook = Camera and Camera.CFrame.LookVector or Vector3.new(0, 0, 1)

    local best = nil
    local bestScore = -math.huge
    local list = table.clone(herdTargets)

    for _, entry in ipairs(list) do
        if entry.inRange and entry.part and entry.part.Parent then
            local cd = recentlyShot[entry.herdId]
            if (not cd or (now - cd) > 4.5) and matchesFilter(entry.tier, fMode, rIdx) then
                local score
                if prio == 0 then
                    score = entry.value
                elseif prio == 1 then
                    score = entry.rank * 1e15 + entry.value
                elseif prio == 2 then
                    score = entry.z
                elseif prio == 3 then
                    score = -entry.z
                else
                    local dir = (entry.pos - camPos)
                    local mag = dir.Magnitude
                    score = (mag > 0.01) and camLook:Dot(dir / mag) or 0
                end

                if score > bestScore then
                    bestScore = score
                    best = entry
                end
            end
        end
    end
    return best
end

-----------------------------------------------------------------------
-- WORKER 2: AUTO SHOT MANAGER
-----------------------------------------------------------------------
local lastClickAt = 0
local didMaxScopeThisLine = false

task.spawn(function()
    while isAlive() do
        if UI.GetValue("autoshot_on") and LocalPlayer then
            local onLine = (LocalPlayer:GetAttribute("OnScopeLine") == true)
            local inAfk  = (LocalPlayer:GetAttribute("AfkTraining") == true)

            if not onLine then
                didMaxScopeThisLine = false
                if UI.GetValue("autoshot_auto_tp") then
                    if inAfk then
                        fireSafe("AfkLeave")
                        task.wait(0.5)
                    end
                    if teleportToPos(POS_SCOPELINE) then
                        lastStatus = "TP -> ScopeLine"
                        task.wait(0.8)
                    end
                    onLine = (LocalPlayer:GetAttribute("OnScopeLine") == true)
                end
            end

            if onLine then
                if UI.GetValue("autoshot_auto_scope") and not didMaxScopeThisLine then
                    didMaxScopeThisLine = true
                    fireSafe("ScopeUse", 1)
                end

                local mode  = UI.GetValue("autoshot_mode") or 0
                local delay = tonumber(UI.GetValue("autoshot_delay")) or 0.75
                if delay < 0.35 then delay = 0.35 end

                local target = pickBestTarget(mode == 0)
                activeTarget = target

                if target then
                    if mode == 1 then
                        local ok, pos = pcall(function() return target.part.Position end)
                        if ok and pos then
                            fireSafe("ShotFx", pos)
                            if fireSafe("HerdShoot", target.herdId) then
                                recentlyShot[target.herdId] = tick()
                                shotCount = shotCount + 1
                                lastStatus = string.format("Shot [%s S%d] %s", target.tier, target.stage, target.name)
                            end
                        end
                        task.wait(delay)
                    else
                        task.wait(0.10)
                    end
                else
                    lastStatus = "No Matching In-Range Target"
                    task.wait(0.25)
                end
            else
                activeTarget = nil
                lastStatus = "Stand on ScopeLine (or enable Auto TP)"
                task.wait(0.4)
            end
        else
            activeTarget = nil
            task.wait(0.3)
        end
    end
end)

-----------------------------------------------------------------------
-- WORKER 3: ZERO-SPAM SMART ECONOMY & FARM
-----------------------------------------------------------------------
local lastEquipAt = 0
local lastSellAt  = 0

local function tpBuyBestGunsAndReturn()
    if not LocalPlayer then return end
    local hrp = getHRP()
    if not hrp then return end
    local oldPos = hrp.Position

    local money = tonumber(LocalPlayer:GetAttribute("Money")) or 0
    local ownedRaw = LocalPlayer:GetAttribute("OwnedGuns")
    local currentGun = tonumber(LocalPlayer:GetAttribute("GunId")) or 1

    local ownedSet = {}
    if type(ownedRaw) == "string" and ownedRaw ~= "" then
        local ok, arr = pcall(function() return HttpService:JSONDecode(ownedRaw) end)
        if ok and type(arr) == "table" then
            for _, gid in ipairs(arr) do
                ownedSet[tonumber(gid) or 0] = true
            end
        end
    end

    local targetBuy = nil
    for _, g in ipairs(GUN_CATALOG) do
        if not ownedSet[g.id] and money >= g.price and g.price > 0 then
            targetBuy = g.id
        end
    end

    if targetBuy or currentGun < 20 then
        teleportToPos(POS_GUNSHOP)
        task.wait(0.35)
        for _, g in ipairs(GUN_CATALOG) do
            if not ownedSet[g.id] and money >= g.price and g.price > 0 then
                fireSafe("GunShopBuy", g.id)
                money = money - g.price
                ownedSet[g.id] = true
                task.wait(0.12)
            end
        end
        local bestId = currentGun
        for _, g in ipairs(GUN_CATALOG) do
            if ownedSet[g.id] and g.id > bestId then bestId = g.id end
        end
        if bestId > currentGun then
            fireSafe("GunShopEquip", bestId)
            task.wait(0.15)
        end
        teleportToPos(oldPos + Vector3.new(0, 1.5, 0))
        pcall(function() notify(TAB_NAME, "Best gun synced!", 3) end)
    end
end

task.spawn(function()
    while isAlive() do
        local now = tick()
        local curCaught = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0
        local gotNewCatch = (curCaught > lastKnownCaught)
        lastKnownCaught = curCaught

        if UI.GetValue("auto_equip_best") and (gotNewCatch or (now - lastEquipAt) >= 10) then
            lastEquipAt = now
            fireSafe("EggAction", "EquipBest")
        end

        if UI.GetValue("auto_farm_upgrade") and LocalPlayer then
            local farmLvl = tonumber(LocalPlayer:GetAttribute("FarmLevel")) or 1
            local money   = tonumber(LocalPlayer:GetAttribute("Money")) or 0
            local nextCost = FARM_PRICES[farmLvl + 1]
            if nextCost and money >= nextCost then
                fireSafe("FarmUpgrade")
            end
        end

        if UI.GetValue("auto_freechest") then
            fireSafe("FreeChestClaim")
        end

        if UI.GetValue("auto_offline") then
            fireSafe("OfflineEarnings", "claim")
        end

        if UI.GetValue("auto_bounty") then
            for i = 1, 3 do
                fireSafe("Bounty", "Reward", i)
            end
        end

        if UI.GetValue("auto_sell_all") and (now - lastSellAt) >= 15 then
            lastSellAt = now
            fireSafe("EggAction", "SellAll")
        end

        task.wait(2.5)
    end
end)

-----------------------------------------------------------------------
-- DRAWING POOL, AUTO SHOT HUD & RENDERER
-----------------------------------------------------------------------
local MAX_HERD_POOL = 50
local herdPool = {}

for i = 1, MAX_HERD_POOL do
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

    herdPool[i] = { box = box, nameTag = nameTag, subTag = subTag, tracer = tracer }
end

local autoShotHud = Drawing.new("Text")
autoShotHud.Size = 14
autoShotHud.Center = false
autoShotHud.Outline = true
autoShotHud.Font = 2
autoShotHud.Color = Color3.fromRGB(115, 255, 210)
autoShotHud.Position = Vector2.new(18, 120)
autoShotHud.Visible = false

local function hideSlot(s)
    s.box.Visible = false
    s.nameTag.Visible = false
    s.subTag.Visible = false
    s.tracer.Visible = false
end

local espConn = RunService.RenderStepped:Connect(function()
    local vp = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
    local cx, cy = vp.X * 0.5, vp.Y * 0.5
    local screenBottom = Vector2.new(cx, vp.Y)

    -- 1. LEGIT AIM + CLICK (Mode 0 with Lead Prediction + Cutscene Guard)
    local autoShotOn = UI.GetValue("autoshot_on")
    local shotMode   = UI.GetValue("autoshot_mode") or 0

    if autoShotOn and shotMode == 0 then
        local t = activeTarget
        if t and t.part and t.part.Parent and isrbxactive() and Camera then
            local onLine = LocalPlayer and (LocalPlayer:GetAttribute("OnScopeLine") == true)
            local camCF  = Camera.CFrame
            local notCutscene = (camCF.Position.Z < 38)

            if onLine and notCutscene then
                local leadSec = tonumber(UI.GetValue("autoshot_lead")) or 0.055
                local aimPos  = t.part.Position + (t.vel or Vector3.zero) * leadSec
                local sPos, onScreen = WorldToScreen(aimPos)
                local delay  = tonumber(UI.GetValue("autoshot_delay")) or 0.75
                if delay < 0.45 then delay = 0.45 end
                local smooth = tonumber(UI.GetValue("autoshot_smooth")) or 0.70

                if onScreen then
                    local dx = sPos.X - cx
                    local dy = sPos.Y - cy
                    local distPx = math.sqrt(dx * dx + dy * dy)
                    if distPx <= 20 then
                        if (tick() - lastClickAt) >= delay then
                            lastClickAt = tick()
                            recentlyShot[t.herdId] = tick()
                            shotCount = shotCount + 1
                            lastStatus = string.format("Aim Shot [%s S%d] %s", t.tier, t.stage, t.name)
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
                    local localDir = camCF:PointToObjectSpace(aimPos)
                    local yawErr   = math.atan2(localDir.X, -localDir.Z)
                    local horiz    = math.sqrt(localDir.X * localDir.X + localDir.Z * localDir.Z)
                    local pitchErr = math.atan2(localDir.Y, math.max(horiz, 0.001))

                    local mx = math.clamp(yawErr * 950 * smooth, -130, 130)
                    local my = math.clamp(-pitchErr * 950 * smooth, -130, 130)
                    if math.abs(mx) >= 1 or math.abs(my) >= 1 then
                        mousemoverel(mx, my)
                    end
                end
            end
        end
    end

    -- 2. AUTO SHOT LIVE HUD
    if autoShotOn and UI.GetValue("autoshot_hud") then
        local curCaught = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0
        local curMoney  = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Money")) or 0
        local cGain = math.max(0, math.floor(curCaught - initialCaught))
        local mGain = math.max(0, curMoney - initialMoney)
        local tStr  = activeTarget and string.format("[%s S%d] %s", activeTarget.tier, activeTarget.stage, activeTarget.name) or "Scanning..."
        local mStr  = (shotMode == 0) and "Legit Aim" or "Silent"
        autoShotHud.Text = string.format(
            "AUTO SHOT (%s) | Target: %s | Shots: %d | Caught: +%d | +$%s",
            mStr, tStr, shotCount, cGain, shortFormat(mGain)
        )
        autoShotHud.Visible = true
    else
        autoShotHud.Visible = false
    end

    -- 3. RARITY & VALUE ESP RENDERING
    local espOn = UI.GetValue("esp_on")
    if not espOn then
        for i = 1, MAX_HERD_POOL do hideSlot(herdPool[i]) end
        return
    end

    local fMode     = UI.GetValue("esp_filter") or 0
    local rIdx      = UI.GetValue("esp_rarity") or 0
    local inRangeOn = UI.GetValue("esp_in_range")
    local drawBox   = UI.GetValue("esp_box")
    local drawName  = UI.GetValue("esp_name")
    local drawDist  = UI.GetValue("esp_dist")
    local drawVal   = UI.GetValue("esp_value")
    local drawTrace = UI.GetValue("esp_tracers")
    local maxDist   = UI.GetValue("esp_max_dist") or 1800

    local hrp = getHRP()
    local myPos = hrp and hrp.Position
    local lockedId = activeTarget and activeTarget.herdId

    local count = 0
    local list = herdTargets
    for i = 1, #list do
        if count >= MAX_HERD_POOL then break end
        local e = list[i]
        if e.part and e.part.Parent then
            if (not inRangeOn or e.inRange) and matchesFilter(e.tier, fMode, rIdx) then
                local pos = e.part.Position
                local dist = myPos and (myPos - pos).Magnitude or pos.Z
                if dist <= maxDist then
                    local sPos, onScreen = WorldToScreen(pos)
                    if onScreen then
                        count = count + 1
                        local slot = herdPool[count]
                        local isLocked = (lockedId ~= nil and e.herdId == lockedId)
                        local col = isLocked and Color3.fromRGB(255, 255, 0) or e.color
                        local h = math.clamp(950 / (dist + 1), 16, 110)
                        local w = h * 0.85
                        local topX = sPos.X - w * 0.5
                        local topY = sPos.Y - h * 0.5

                        if drawBox then
                            slot.box.Position = Vector2.new(topX, topY)
                            slot.box.Size = Vector2.new(w, h)
                            slot.box.Color = col
                            slot.box.Visible = true
                        else
                            slot.box.Visible = false
                        end

                        if drawName then
                            local prefix = isLocked and "[TARGET] " or ""
                            slot.nameTag.Text = string.format("%s[S%d | %s] %s", prefix, e.stage, e.tier, e.name)
                            slot.nameTag.Position = Vector2.new(sPos.X, topY - 15)
                            slot.nameTag.Color = col
                            slot.nameTag.Visible = true
                        else
                            slot.nameTag.Visible = false
                        end

                        if drawDist or drawVal then
                            local parts = {}
                            if drawDist then parts[#parts + 1] = string.format("%dm", math.floor(dist)) end
                            if drawVal then parts[#parts + 1] = "$" .. shortFormat(e.value) .. "/s" end
                            parts[#parts + 1] = e.inRange and "IN" or "OUT"
                            slot.subTag.Text = table.concat(parts, " | ")
                            slot.subTag.Position = Vector2.new(sPos.X, topY + h + 2)
                            slot.subTag.Color = e.inRange and Color3.fromRGB(120, 255, 130) or Color3.fromRGB(255, 110, 110)
                            slot.subTag.Visible = true
                        else
                            slot.subTag.Visible = false
                        end

                        if drawTrace then
                            slot.tracer.From = screenBottom
                            slot.tracer.To = Vector2.new(sPos.X, sPos.Y)
                            slot.tracer.Color = col
                            slot.tracer.Visible = true
                        else
                            slot.tracer.Visible = false
                        end
                    end
                end
            end
        end
    end

    for i = count + 1, MAX_HERD_POOL do
        hideSlot(herdPool[i])
    end
end)

-----------------------------------------------------------------------
-- CLEANUP HANDLER
-----------------------------------------------------------------------
local isUnloading = false
local function destroyHub(isReload)
    if isUnloading then return end
    isUnloading = true

    if _G.SFA_HUB_BOOT == SCRIPT_ID then
        _G.SFA_HUB_BOOT = nil
    end

    pcall(function() espConn:Disconnect() end)
    pcall(function() autoShotHud:Remove() end)
    for i = 1, MAX_HERD_POOL do
        pcall(function()
            herdPool[i].box:Remove()
            herdPool[i].nameTag:Remove()
            herdPool[i].subTag:Remove()
            herdPool[i].tracer:Remove()
        end)
    end

    if not isReload then
        task.spawn(function()
            task.wait(0.08)
            pcall(function() UI.RemoveTab(TAB_NAME) end)
            pcall(function() notify(TAB_NAME, "Hub unloaded.", 3) end)
            print("[SnipeForAnimalsHub] Unloaded.")
        end)
    end
end
_G.SFA_HUB_STOP = destroyHub

-----------------------------------------------------------------------
-- NATIVE MATCHA MENU
-----------------------------------------------------------------------
UI.AddTab(TAB_NAME, function(tab)
    local leftSec = tab:Section("Automation", "Left", {"AFK & Tap", "Auto Shot", "Farm & TP"}, 440)

    if leftSec.page == 0 then
        leftSec:Text("--- Auto Click Tap x2 (Hybrid) ---")
        leftSec:Toggle("afk_tap_on", "Auto Click Tap x2", false)
        local kb = leftSec:Keybind("afk_tap_kb", 0x75, "toggle") -- F6
        kb:AddToHotkey("Auto Tap x2", "afk_tap_on")
        leftSec:Tip("Dispara AfkBoost (x2 Range) automaticamente")

        leftSec:Toggle("afk_tap_only_afk", "Only While AFK Training", true)
        leftSec:Toggle("afk_tap_smart", "Smart Refresh (<5s)", false)
        leftSec:SliderFloat("afk_tap_delay", "Interval (s)", 0.2, 5.0, 0.8, "%.1f")

        leftSec:Spacing()
        leftSec:Button("Trigger Tap x2 Once", function()
            task.spawn(function()
                if fireSafe("AfkBoost") then
                    clickCount = clickCount + 1
                    lastStatus = "Manual AfkBoost Fired"
                end
            end)
        end)
        leftSec:Button("Upgrade AFK Dummy Once", function()
            task.spawn(function() fireSafe("AfkUpgrade") end)
        end)
        leftSec:Button("Max Scope Power (100%)", function()
            task.spawn(function() fireSafe("ScopeUse", 1) end)
        end)

    elseif leftSec.page == 1 then
        leftSec:Text("--- Pro Auto Shot ---")
        leftSec:Toggle("autoshot_on", "Auto Shot Animals", false)
        local skb = leftSec:Keybind("autoshot_kb", 0x76, "toggle") -- F7
        skb:AddToHotkey("Auto Shot", "autoshot_on")
        leftSec:Tip("Legit Aim+Click toca cutscene/coleta; Silent Remote atira direto")

        leftSec:Combo("autoshot_mode", "Shot Mode", SHOT_MODES, 0)
        leftSec:Combo("autoshot_prio", "Target Priority", SHOT_PRIOS, 0)
        leftSec:Combo("autoshot_filter", "Rarity Filter", FILTER_MODES, 0)
        leftSec:Combo("autoshot_rarity", "Target Rarity", RARITY_LIST, 2)
        leftSec:Toggle("autoshot_auto_tp", "Auto TP to ScopeLine", false)
        leftSec:Toggle("autoshot_auto_scope", "Auto Max Scope Power", true)
        leftSec:Toggle("autoshot_hud", "Show Live Auto Shot HUD", true)
        leftSec:SliderFloat("autoshot_smooth", "Aim Smoothness", 0.20, 1.00, 0.70, "%.2f")
        leftSec:SliderFloat("autoshot_lead", "Velocity Lead (s)", 0.00, 0.15, 0.055, "%.3f")
        leftSec:SliderFloat("autoshot_delay", "Shot Cooldown (s)", 0.35, 3.0, 0.75, "%.2f")

    elseif leftSec.page == 2 then
        leftSec:Text("--- Smart Auto Farm (Zero Spam) ---")
        leftSec:Toggle("auto_equip_best", "Auto Equip Best Pets", true)
        leftSec:Tip("Equipa seus melhores animais automaticamente apos cada captura")
        leftSec:Toggle("auto_farm_upgrade", "Auto Upgrade Farm (Smart Price)", false)
        leftSec:Tip("So faz upgrade do Farm quando voce tiver o dinheiro exato")
        leftSec:Toggle("auto_freechest", "Auto Claim Free Chest", false)
        leftSec:Toggle("auto_offline", "Auto Claim Offline Cash", false)
        leftSec:Toggle("auto_bounty", "Auto Claim Bounties", false)
        leftSec:Toggle("auto_sell_all", "Auto Sell Unequipped (15s)", false)

        leftSec:Spacing()
        leftSec:Text("--- Shop & Teleports ---")
        leftSec:Button("TP, Buy & Equip Best Gun", function()
            task.spawn(tpBuyBestGunsAndReturn)
        end)
        leftSec:Button("Sell All Unequipped Now", function()
            task.spawn(function()
                fireSafe("EggAction", "SellAll")
                pcall(function() notify(TAB_NAME, "SellAll enviado!", 3) end)
            end)
        end)
        leftSec:Button("TP -> ScopeLine (Hunt)", function()
            task.spawn(function()
                if LocalPlayer and LocalPlayer:GetAttribute("AfkTraining") == true then
                    fireSafe("AfkLeave")
                    task.wait(0.5)
                end
                teleportToPos(POS_SCOPELINE)
            end)
        end)
        leftSec:Button("TP -> My Farm", function()
            task.spawn(function()
                local f = getMyFarmPos()
                if f then teleportToPos(f) end
            end)
        end)
        leftSec:Button("TP -> GunShop", function()
            task.spawn(function() teleportToPos(POS_GUNSHOP) end)
        end)
        leftSec:Button("TP -> SellPad", function()
            task.spawn(function() teleportToPos(POS_SELLPAD) end)
        end)
    end

    -- ================= RIGHT COLUMN: RARITY ESP & STATUS =================
    local espSec = tab:Section("Rarity & Value ESP", "Right")
    espSec:Toggle("esp_on", "Enable Rarity ESP", true)
    espSec:Combo("esp_filter", "ESP Filter", FILTER_MODES, 0)
    espSec:Combo("esp_rarity", "ESP Rarity", RARITY_LIST, 0)
    espSec:Toggle("esp_in_range", "In-Range Only (Shootable)", false)
    espSec:Toggle("esp_box", "2D Boxes", true)
    espSec:Toggle("esp_name", "Stage, Rarity & Name", true)
    espSec:Toggle("esp_dist", "Distance & Range", true)
    espSec:Toggle("esp_value", "Est. Cash/s Value", true)
    espSec:Toggle("esp_tracers", "Tracers", false)
    espSec:SliderInt("esp_max_dist", "Max ESP Distance", 100, 2500, 1800)

    local statSec = tab:Section("Status & Config", "Right")
    local isTraining = LocalPlayer and (LocalPlayer:GetAttribute("AfkTraining") == true)
    local onLine     = LocalPlayer and (LocalPlayer:GetAttribute("OnScopeLine") == true)
    local boostUntil = LocalPlayer and tonumber(LocalPlayer:GetAttribute("AfkBoostUntil")) or 0
    local boostRem   = math.floor(boostUntil - os.time())
    local scopePts   = LocalPlayer and tonumber(LocalPlayer:GetAttribute("ScopePoints")) or 0
    local money      = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Money")) or 0
    local caught     = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0
    local farmLvl    = LocalPlayer and tonumber(LocalPlayer:GetAttribute("FarmLevel")) or 1
    local nextFarm   = FARM_PRICES[farmLvl + 1]

    statSec:Text("State: " .. (isTraining and "AFK" or (onLine and "ScopeLine" or "Roaming")))
    statSec:Text(boostRem > 0 and string.format("x2 Boost: ACTIVE (%ds)", boostRem) or "x2 Boost: OFF")
    statSec:Text(string.format("Money: $%s | Range: %s (MaxZ %d)", shortFormat(money), shortFormat(scopePts), math.floor(getMaxRangeZ())))
    statSec:Text(string.format("Farm Lv.%d (Next: %s) | Caught: %d", farmLvl, nextFarm and ("$" .. shortFormat(nextFarm)) or "MAX", math.floor(caught)))
    statSec:Text("Status: " .. lastStatus)

    statSec:Button("Save Config", function() saveConfig() end)
    statSec:Button("Load Config", function() loadConfig() end)
    statSec:Button("Unload Hub", function() destroyHub(false) end)
end)

pcall(function() notify(TAB_NAME, "V4.0 Ultimate! Index: " .. tostring(mappedCount), 4) end)
print("[SnipeForAnimalsHub V4.0] Loaded! Mapped rarities: " .. tostring(mappedCount) .. " | Stages: " .. tostring(#STAGE_BOUNDS))
