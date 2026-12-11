-- Snipe For Animals Hub v4.4 (Matcha LuaVM)
-- https://raw.githubusercontent.com/termuxcay/termuxtestes/main/scriptslua/snipeforanimalshub.lua

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local HttpService       = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

local TAB_NAME    = "Snipe For Animals Hub"
local HUB_VERSION = "v4.4"
local CONFIG_FILE = "snipe_for_animals_hub_v3.json"
local CONFIG_VER  = 4
local VK_F6 = 0x75
local VK_F7 = 0x76
local VK_F8 = 0x77

if _G.SFA_HUB_STOP then pcall(_G.SFA_HUB_STOP, true) end
local BOOT_ID = tick()
_G.SFA_HUB_BOOT = BOOT_ID
local function isAlive() return _G.SFA_HUB_BOOT == BOOT_ID end

-- ============================================================
-- CONSTANTS
-- ============================================================

-- Tier names come from the game's own creature index (getgc "tier"). Mults past Secret are estimates.
local RARITIES = {
    "Common","Uncommon","Rare","Epic","Legendary","Mythic","Humanoid","Secret",
    "Ancient","Divine","Ethereal","Cosmic","Eternal","Infinite","Mystery",
}

local RARITY_META = {
    Common    = { rank=1,  mult=1.0,   color=Color3.fromRGB(165,235,165) },
    Uncommon  = { rank=2,  mult=1.5,   color=Color3.fromRGB(90,245,140)  },
    Rare      = { rank=3,  mult=2.5,   color=Color3.fromRGB(65,185,255)  },
    Epic      = { rank=4,  mult=4.0,   color=Color3.fromRGB(190,100,255) },
    Legendary = { rank=5,  mult=6.0,   color=Color3.fromRGB(255,200,65)  },
    Mythic    = { rank=6,  mult=10.0,  color=Color3.fromRGB(255,80,145)  },
    Humanoid  = { rank=7,  mult=12.0,  color=Color3.fromRGB(255,145,65)  },
    Secret    = { rank=8,  mult=15.0,  color=Color3.fromRGB(100,255,245) },
    Ancient   = { rank=9,  mult=22.0,  color=Color3.fromRGB(205,160,95)  },
    Divine    = { rank=10, mult=32.0,  color=Color3.fromRGB(255,245,150) },
    Ethereal  = { rank=11, mult=45.0,  color=Color3.fromRGB(170,215,255) },
    Cosmic    = { rank=12, mult=60.0,  color=Color3.fromRGB(120,90,255)  },
    Eternal   = { rank=13, mult=85.0,  color=Color3.fromRGB(255,120,60)  },
    Infinite  = { rank=14, mult=120.0, color=Color3.fromRGB(255,255,255) },
    Mystery   = { rank=15, mult=75.0,  color=Color3.fromRGB(225,110,255) },
}
local HIGH_TIER_RANK = 9
local MIN_STAGES     = 21

local STAGE_CASH = {
    1,6.4,41,260,1700,11000,69000,440000,2800000,
    18000000,120000000,740000000,4800000000,30000000000,
    190000000000,1200000000000,8000000000000,51000000000000
}


local GUN_CATALOG = {
    {id=1,price=0},{id=2,price=30},{id=3,price=2000},{id=4,price=25000},
    {id=5,price=300000},{id=6,price=1500000},{id=7,price=20000000},{id=8,price=300000000},
    {id=9,price=3000000000},{id=10,price=40000000000},{id=11,price=500000000000},
    {id=12,price=6000000000000},{id=13,price=75000000000000},{id=14,price=750000000000000},
    {id=15,price=6000000000000000},{id=16,price=4e16},{id=17,price=3e17},
    {id=18,price=1.5e18},{id=19,price=6e18},{id=20,price=2e19},
}

local CREATURE_TIER = {
    AcidRex="Cosmic",AlienHound="Divine",AlienOverlord="Divine",AlienQueen="Ethereal",
    Anaconda="Rare",Anglerfish="Epic",AntennaElk="Eternal",Anubis="Legendary",Atlas="Mystery",
    BalloonHydra="Ancient",Basilisk="Mythic",Bear="Rare",BeehiveBear="Mystery",BizarreMan="Mythic",
    BlackHoleBeast="Legendary",BlackHoleSnake="Ethereal",BlizzardDragon="Eternal",Boar="Uncommon",
    BoneCentipede="Mythic",BoneChief="Mythic",BoneDragon="Ancient",BoxerKangaroo="Mythic",
    Brachiosaurus="Ancient",BrainSquid="Ethereal",Bull="Rare",Bunny="Common",CakeHippo="Secret",
    CandyKing="Secret",CannonElephant="Mystery",CarouselBeast="Ancient",Caveman="Mystery",
    Centaur="Ancient",Cerberus="Divine",Chick="Common",ChickEmperor="Ethereal",
    CircusSeal="Legendary",ClockworkDragon="Mystery",ClockworkOwl="Ethereal",CloudDragon="Ethereal",
    ClownLion="Secret",Cobra="Rare",CometDragon="Mystery",ConstellationBeast="Uncommon",
    CoralWhale="Legendary",Cow="Uncommon",CreationStag="Secret",Crocodile="Epic",
    CrystalGiant="Mystery",CrystalScorpion="Eternal",Deer="Uncommon",DemonBull="Ancient",
    DemonKing="Divine",DiverSquid="Mystery",Dolphin="Rare",DonutSnake="Mythic",Dragon="Divine",
    DragonEmperor="Secret",DragonKnight="Ethereal",DrillMole="Secret",EclipseLord="Eternal",
    ElderDragon="Legendary",Elephant="Epic",EyePlanet="Cosmic",FeatheredSerpent="Legendary",
    Fennec="Uncommon",Fenrir="Ancient",FireDemon="Secret",FloatBeast="Ancient",Flytrap="Mystery",
    ForestStag="Epic",FortuneTeller="Mystery",FossilRex="Mystery",Fox="Common",FrogPrince="Mystery",
    FrostBat="Divine",FrostDragon="Secret",FrostGiantKing="Mystery",FrostStallion="Cosmic",
    FrostWolf="Cosmic",GalaxyDragon="Mystery",Gargoyle="Mystery",Genie="Mystery",
    GhostPirate="Mythic",GingerbreadHorse="Legendary",Giraffe="Rare",GlacierBear="Legendary",
    GlacierBehemoth="Cosmic",GlacierRhino="Ethereal",Gorilla="Epic",Griffin="Ancient",
    GumballMachine="Mystery",GummyBear="Legendary",HammerRaptor="Divine",HeadlessHorseman="Secret",
    Hellhound="Ancient",HoardDragon="Ancient",HologramDragon="Mystery",Horse="Uncommon",
    Hydra="Ethereal",Hyena="Uncommon",IceCreamYak="Mythic",IceGolem="Mystery",IceShark="Infinite",
    IceWyrm="Infinite",IcebergCrab="Ethereal",InfinitySerpent="Eternal",JackInTheBox="Legendary",
    Jaguar="Rare",JellyDragon="Mystery",JesterMonkey="Mythic",Kirin="Divine",Kitsune="Divine",
    Kraken="Secret",LaserShark="Ethereal",LavaBull="Mythic",LavaTitan="Secret",Leviathan="Secret",
    Lion="Epic",LuckyCat="Ancient",MagmaDragon="Divine",Mammoth="Epic",Manticore="Rare",
    MechaGorilla="Divine",MechaRex="Divine",Medusa="Mystery",Meerkat="Common",Mermaid="Mystery",
    Mimic="Mystery",Minotaur="Divine",MirrorBeast="Eternal",Monkey="Uncommon",MoonBreaker="Rare",
    MoonMoth="Divine",MoonRabbit="Uncommon",MoonWolf="Common",Moose="Rare",MountainRam="Mythic",
    Mummy="Rare",MummyCroc="Epic",MushroomMan="Common",Narwhal="Legendary",NebulaRay="Ethereal",
    Nightmare="Divine",Ninja="Mystery",ObsidianGolem="Mystery",Oni="Mystery",Orca="Epic",
    OstrichRider="Mystery",Owl="Uncommon",Owlbear="Ethereal",PaperTiger="Secret",
    PatchworkBear="Divine",PeacockEmperor="Epic",Pegasus="Ethereal",PenguinKnight="Divine",
    Phoenix="Mystery",Pig="Common",PirateCrab="Mystery",PlagueDoctor="Epic",PlasmaDragon="Cosmic",
    PolarBear="Rare",Pterodactyl="Secret",Pufferfish="Epic",PumpkinPig="Mystery",
    PuppetMaster="Ancient",Raptor="Epic",Reaper="Mystery",Rhino="Uncommon",RhinoGuard="Rare",
    RocketRhino="Ancient",Sabertooth="Epic",Samurai="Secret",Sandworm="Epic",SawMantis="Ancient",
    Scarecrow="Rare",ScorpionKing="Legendary",SeaKing="Mythic",SeaSerpent="Legendary",
    ShadowDragon="Cosmic",ShadowRaven="Ancient",Shaman="Mystery",Shark="Legendary",Sheep="Uncommon",
    SixArmApe="Ethereal",SixWingAngel="Mystery",SkeletonExplorer="Mystery",
    SkeletonHorse="Legendary",SkeletonKing="Mythic",SkeletonShark="Mystery",Sleipnir="Legendary",
    Sloth="Epic",Snowman="Rare",SpaceWhale="Ethereal",Sphinx="Mystery",SpiderQueen="Secret",
    SpiderTank="Mystery",StarJelly="Mythic",StarKraken="Cosmic",StegoFortress="Mythic",
    Stegosaurus="Legendary",StormDragon="Epic",StrongmanGorilla="Secret",SunDragon="Cosmic",
    SunLion="Common",SwampThing="Legendary",TRex="Secret",Tapir="Legendary",
    ThreeHeadedDragon="Cosmic",ThunderDragon="Cosmic",ThunderGod="Epic",TikiMan="Rare",
    TimeKeeper="Mystery",TornadoTitan="Mythic",Triceratops="Legendary",TripodWalker="Ancient",
    Troll="Rare",UfoCow="Secret",Unicorn="Ancient",UniverseHolder="Secret",Vampire="Mystery",
    Viking="Mystery",VoidAngler="Mythic",VoidDragon="Epic",VoidLeviathan="Cosmic",
    VolcanoTurtle="Mythic",Vulture="Uncommon",Walrus="Uncommon",WarBoar="Secret",WarHorse="Secret",
    WarMech="Legendary",Wendigo="Legendary",Werewolf="Mythic",Whale="Epic",WingedBull="Legendary",
    Witch="Legendary",Wizard="Mystery",WizardOwl="Mystery",WorldSerpent="Secret",Wyvern="Divine",
    Yeti="Mythic",Zebra="Uncommon",ZombieCow="Mystery",
}

local EXEC_MODES   = { "No HybridMode (External)", "With HybridMode (Remotes)" }
local SHOT_MODES   = { "Legit Aim + Click", "Silent Remote + Fx" }
local SHOT_PRIOS   = { "Cash Value", "Rarity", "Max Stage", "Nearest", "Crosshair (FOV)", "Value / Distance" }
local FILTER_MODES = { "All", "Selected Only", "Min & Above", "Custom List" }

local POS_SCOPELINE  = Vector3.new(0,4,24)
local POS_SCOPE_EXIT = Vector3.new(0,4,-8)
local POS_GUNSHOP    = Vector3.new(-64.48,4,8.99)
local POS_FREECHEST  = Vector3.new(-44.19,4,17.19)

local DEFAULTS = {
    exec_mode           = 0,

    -- Range Farm (persists across servers via config + autoexec)
    range_farm_on       = false,
    range_farm_antiafk  = true,
    autosave_cfg        = true,

    -- Auto Shot
    autoshot_on         = false,
    autoshot_mode       = 0,
    autoshot_prio       = 0,
    autoshot_filter     = 0,
    autoshot_rarity     = 2,
    autoshot_fov        = 450,
    autoshot_fov_circle = true,
    autoshot_hit_px     = 32,
    autoshot_smooth     = 0.70,
    autoshot_lead       = 0.055,
    autoshot_delay      = 0.75,
    autoshot_auto_tp    = true,
    autoshot_exit_off   = true,
    autoshot_auto_scope = true,
    autoshot_hud        = true,
    autoshot_aim_dot    = true,

    -- AFK
    afk_tap_on          = false,
    afk_tap_only_afk    = false,
    afk_tap_delay       = 0.8,
    anti_afk_on         = false,
    skip_fade_anim      = false,
    skip_egg_anim       = false,

    -- Farm (Hybrid only)
    auto_farm_upgrade   = false,
    auto_buy_gun        = false,
    auto_freechest      = false,
    auto_offline        = false,
    auto_bounty         = false,
    auto_lucky_snipe    = false,

    -- Pets (Hybrid only: EggAction remote)
    auto_equip_best     = false,
    auto_sell_pets      = false,
    pet_cycle_min       = 5,
    auto_afk_upgrade    = false,

    -- Area filter
    area_filter_on      = false,
    area_min_stage      = 1,
    area_max_stage      = MIN_STAGES,

    -- Teleports
    tp_stage_num        = 1,

    -- ESP
    esp_on              = true,
    esp_filter          = 0,
    esp_rarity          = 0,
    esp_in_range        = false,
    esp_area_filter     = false,
    esp_box             = true,
    esp_name            = true,
    esp_dist            = true,
    esp_value           = true,
    esp_tracers         = false,
    esp_target_line     = true,
    esp_max_dist        = 1800,
}

-- Custom List checklist: one toggle per rarity, shared by Auto Shot and ESP.
for i, r in ipairs(RARITIES) do
    DEFAULTS["pick_"..r] = RARITY_META[r].rank >= HIGH_TIER_RANK
end

local WIDGET_IDS = {}
for k in pairs(DEFAULTS) do WIDGET_IDS[#WIDGET_IDS+1] = k end
table.sort(WIDGET_IDS)

-- Widgets on pages that were never drawn return nil from UI.GetValue and ignore UI.SetValue,
-- so loaded config lives here as a fallback and seeds the widget defaults.
local Loaded = {}

local function getVal(id)
    local v = UI.GetValue(id)
    if v == nil then v = Loaded[id] end
    if v == nil then v = DEFAULTS[id] end
    return v
end

local function setVal(id, v)
    Loaded[id] = v
    pcall(UI.SetValue, id, v)
end

local function isHybridMode()
    return (getVal("exec_mode") or 0) == 1
end

-- ============================================================
-- STATE
-- ============================================================

local State = {
    mappedCount     = 0,
    lastIndexSync   = 0,
    clickCount      = 0,
    shotCount       = 0,
    sessionStart    = tick(),
    baseSnipe       = nil,
    lastSnipe       = 0,
    status          = "Idle",
    herd            = {},
    posHistory      = {},
    recentlyShot    = {},
    activeTarget    = nil,
    preScopePos     = nil,
    maxRangeZ       = 124,
    wasAutoShot     = false,
    didMaxScope     = false,
    scopeSettleAt   = 0,
    lastClickAt     = 0,
    lastFarmUpAt    = 0,
    lastGunCheckAt  = 0,
    lastAntiAfkAt   = 0,
    lastAfkBoostAt  = 0,
    lastCutsceneAt  = 0,
    lastScopeForce  = 0,
    savedFadeBlack  = nil,
    savedFadeParent = nil,
    f8Held          = false,
    unloading       = false,
    kbAfk           = nil,
    kbShot          = nil,
    shotTimes       = {},
    hadHrp          = false,
    busy            = false,
    lastPetCycleAt  = 0,
    charSeenAt      = tick(),
    jobId           = nil,
    cfgReady        = false,
    lastCfgSnap     = nil,
    uiStatText = {
        stateLine = "State: Roaming",
        boostLine = "x2 Tap: OFF",
        moneyLine = "Earning: ?",
        farmLine  = "Snipes: 0",
        modeLine  = "Mode: No HybridMode (External)",
    },
}

-- ============================================================
-- REMOTES
-- ============================================================

local Remotes = ReplicatedStorage:FindFirstChild("Remotes")

local function getRemote(name)
    if not (Remotes and Remotes.Parent) then
        Remotes = ReplicatedStorage:FindFirstChild("Remotes")
    end
    return Remotes and Remotes:FindFirstChild(name)
end

local function fireRemote(name, ...)
    if not isHybridMode() then return false end
    local rem = getRemote(name)
    if not rem then return false end
    local args = {...}
    return pcall(function() rem:FireServer(table.unpack(args)) end)
end

-- ============================================================
-- HELPERS
-- ============================================================

local function shortNumber(n)
    n = tonumber(n) or 0
    local s = { {1e18,"Qi"},{1e15,"Qa"},{1e12,"T"},{1e9,"B"},{1e6,"M"},{1e3,"K"} }
    for _,v in ipairs(s) do
        if n >= v[1] then
            return string.format(v[1] >= 1e6 and "%.2f%s" or "%.1f%s", n/v[1], v[2])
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
        hrp.CFrame = CFrame.new(pos.X, pos.Y, pos.Z)
        hrp.AssemblyLinearVelocity = Vector3.zero
    end)
end

-- Player attributes are unreadable in Matcha (always nil): derive state from leaderstats/position.
local function getLeader(name)
    local ls = LocalPlayer and LocalPlayer:FindFirstChild("leaderstats")
    local v = ls and ls:FindFirstChild(name)
    return v and v.Value
end

local function isOnScopeLine()
    local hrp = getHRP()
    if not hrp then return false end
    local ok, p = pcall(function() return hrp.Position end)
    return ok and p ~= nil and (p - POS_SCOPELINE).Magnitude <= 8
end

local function exitScopeLine()
    State.activeTarget  = nil
    State.didMaxScope   = false
    local onLine = isOnScopeLine()
    local inScopeCam = Camera and Camera.CFrame.Position.Z > 15
    if not onLine and not inScopeCam then return false end
    local dest = POS_SCOPE_EXIT
    if State.preScopePos and (State.preScopePos - POS_SCOPELINE).Magnitude > 22 then
        dest = State.preScopePos + Vector3.new(0,1.5,0)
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
    for _ = 1, 6 do
        if not isAlive() then return false end
        if isOnScopeLine() then return true end
        teleportTo(POS_SCOPELINE)
        task.wait(0.35)
    end
    return isOnScopeLine()
end

local function getMyFarmPos()
    local farms = workspace:FindFirstChild("Farms")
    if not (farms and LocalPlayer) then return nil end
    for _, farm in ipairs(farms:GetChildren()) do
        if farm:GetAttribute("Owner") == LocalPlayer.UserId
           or farm:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
            local area = farm:GetAttribute("Area")
            local size = farm:GetAttribute("AreaSize")
            if typeof(area) == "CFrame" and typeof(size) == "Vector3" then
                return (area * CFrame.new(0,4,-size.Z/2 - 7)).Position
            end
        end
    end
    return nil
end

local function computeMaxRangeZ()
    local wall = workspace:FindFirstChild("ReachWall")
    if wall then
        local ok, pos = pcall(function() return wall.Position end)
        if ok and pos and pos.Z > 24 then return pos.Z end
    end
    local zoom = 1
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
    if modeIdx == 3 then return getVal("pick_"..tostring(tier)) == true end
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

-- Rebuilt lazily: on autoexec the map may not be streamed in yet when the hub boots.
local STAGE_BOUNDS = {}
local function rebuildStageBounds()
    local stages = workspace:FindFirstChild("Stages")
    if not stages then return end
    local out = {}
    for _, st in ipairs(stages:GetChildren()) do
        local num = tonumber(string.match(st.Name, "^Stage(%d+)$"))
        local sz  = st:GetAttribute("StartZ")
        local ez  = st:GetAttribute("EndZ")
        if num and type(sz) == "number" and type(ez) == "number" then
            out[#out+1] = { stage=num, minZ=math.min(sz,ez), maxZ=math.max(sz,ez) }
        end
    end
    table.sort(out, function(a,b) return a.stage < b.stage end)
    if #out > 0 then STAGE_BOUNDS = out end
end
rebuildStageBounds()

local function maxStage()
    local last = STAGE_BOUNDS[#STAGE_BOUNDS]
    return math.max(MIN_STAGES, last and last.stage or 0)
end

local function getStageAtZ(z)
    for i = 1, #STAGE_BOUNDS do
        local b = STAGE_BOUNDS[i]
        if z >= b.minZ and z <= b.maxZ then return b.stage end
    end
    if z < 124 then return 1 end
    return math.clamp(math.floor((z-28)/96)+1, 1, maxStage())
end

local function getStageCenterPos(stageNum)
    stageNum = math.clamp(math.floor(tonumber(stageNum) or 1), 1, maxStage())
    for i = 1, #STAGE_BOUNDS do
        local b = STAGE_BOUNDS[i]
        if b.stage == stageNum then
            return Vector3.new(0,6,(b.minZ+b.maxZ)*0.5)
        end
    end
    if stageNum == 1 then return Vector3.new(0,6,76) end
    return Vector3.new(0,6, 28+(stageNum-1)*96 + 48)
end

local function getStageCash(stage)
    if STAGE_CASH[stage] then return STAGE_CASH[stage] end
    return STAGE_CASH[#STAGE_CASH] * (6.4 ^ math.max(0, stage - #STAGE_CASH))
end

local function getReachStage()
    local maxZ, best = State.maxRangeZ or 124, 0
    for _, b in ipairs(STAGE_BOUNDS) do
        if b.minZ < maxZ and b.stage > best then best = b.stage end
    end
    if best == 0 then best = getStageAtZ(maxZ - 0.01) or 0 end
    return best
end

local function passesArea(stage, force)
    if not force and not getVal("area_filter_on") then return true end
    if not stage then return false end
    local a, b = getVal("area_min_stage") or 1, getVal("area_max_stage") or maxStage()
    return stage >= math.min(a,b) and stage <= math.max(a,b)
end

local function fmtNum(n)
    n = tonumber(n) or 0
    local a = math.abs(n)
    if a >= 1e12 then return string.format("%.2fT", n/1e12)
    elseif a >= 1e9 then return string.format("%.2fB", n/1e9)
    elseif a >= 1e6 then return string.format("%.2fM", n/1e6)
    elseif a >= 1e3 then return string.format("%.1fK", n/1e3) end
    return tostring(math.floor(n))
end

local function shotsPerMin()
    local now = tick()
    local t = State.shotTimes
    local i = 1
    while i <= #t do
        if now - t[i] > 60 then table.remove(t, i) else i = i + 1 end
    end
    return #t
end

State.maxRangeZ = computeMaxRangeZ()

-- ============================================================
-- CONFIG
-- ============================================================

local function configSnapshot()
    local parts = {}
    for _, id in ipairs(WIDGET_IDS) do parts[#parts+1] = id.."="..tostring(getVal(id)) end
    return table.concat(parts, ";")
end

local function writeConfig()
    local data = { _ver = CONFIG_VER }
    for _, id in ipairs(WIDGET_IDS) do data[id] = getVal(id) end
    local ok = pcall(function() writefile(CONFIG_FILE, HttpService:JSONEncode(data)) end)
    if ok then State.lastCfgSnap = configSnapshot() end
    return ok
end

local function saveConfig()
    writeConfig()
    pcall(function() notify(TAB_NAME, "Config saved ("..HUB_VERSION..").", 2.5) end)
end

local function loadConfig(silent)
    if not isfile(CONFIG_FILE) then return false end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CONFIG_FILE)) end)
    if not (ok and type(data) == "table") then return false end
    if data._ver ~= CONFIG_VER then
        -- v3 list ended at Mystery (index 8); new tiers were inserted before it.
        for _, k in ipairs({ "autoshot_rarity", "esp_rarity" }) do
            if data[k] == 8 then data[k] = #RARITIES - 1 end
        end
        if data.area_max_stage == 18 then data.area_max_stage = MIN_STAGES end
    end
    for _, id in ipairs(WIDGET_IDS) do
        if data[id] ~= nil and type(data[id]) == type(DEFAULTS[id]) then
            setVal(id, data[id])
        end
    end
    -- Auto Shot only resumes on its own through Range Farm.
    if silent and data.range_farm_on ~= true then setVal("autoshot_on", false) end
    if not silent then pcall(function() notify(TAB_NAME, "Config loaded.", 2.5) end) end
    return true
end

local function resetDefaults()
    for id, val in pairs(DEFAULTS) do setVal(id, val) end
    pcall(function() notify(TAB_NAME, "Defaults restored.", 2.5) end)
end

-- ============================================================
-- GUN SHOP
-- ============================================================

local function buyBestGunsAndReturn(silent)
    if not isHybridMode() then
        if not silent then
            pcall(function() notify(TAB_NAME, "GunShop auto-buy requires HybridMode.", 2.5) end)
        end
        return
    end
    local hrp = getHRP()
    if not (LocalPlayer and hrp) then return end

    -- Money/OwnedGuns/GunId are unreadable here: buy every id blindly (server rejects what we can't afford), then equip low->high so the last accepted equip is the best owned.
    local oldPos = hrp.Position
    teleportTo(POS_GUNSHOP)
    task.wait(0.35)

    local maxId = 1
    for _, g in ipairs(GUN_CATALOG) do
        if g.id > maxId then maxId = g.id end
        if g.price > 0 then
            fireRemote("GunShopBuy", g.id)
            task.wait(0.1)
        end
    end
    for id = 1, maxId do
        fireRemote("GunShopEquip", id)
        task.wait(0.05)
    end

    teleportTo(oldPos + Vector3.new(0,1.5,0))
    State.status = "Gun Shop Synced"
    if not silent then
        pcall(function() notify(TAB_NAME, "Best gun synced.", 2.5) end)
    end
end

-- ============================================================
-- PETS: EQUIP BEST + SELL ALL  (Hybrid, EggAction remote)
-- ============================================================
-- Same calls the game's Inventory module makes. Server-side SellAll only sells pets that are
-- NOT equipped and NOT Limited, and remotes from one client are handled in order, so firing
-- EquipBest first guarantees the best pets are on the plot before the sale.

local function sellPadPos()
    local pad = workspace:FindFirstChild("Spawn")
    pad = pad and pad:FindFirstChild("SellShop")
    pad = pad and pad:FindFirstChild("SellPad")
    local ok, pos = pcall(function() return pad.Position end)
    return ok and pos or nil
end

local function sellAllButton()
    local pg   = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
    local sa   = pg and pg:FindFirstChild("SellAnimals")
    local body = sa and sa:FindFirstChild("Body")
    local c    = body and body:FindFirstChild("Container")
    local ct   = c and c:FindFirstChild("Content")
    local v    = ct and ct:FindFirstChild("Value")
    return v and v:FindFirstChild("SellAll")
end

-- The Sell window only scales in while the client is inside the pad zone, which is also
-- when the server accepts SellAll. Its "SELL ALL (n)" caption is the live sellable count.
local function sellWindowOpen()
    local b = sellAllButton()
    if not b then return false end
    local ok, sz = pcall(function() return b.AbsoluteSize end)
    return ok and sz ~= nil and sz.X > 40
end

local function sellableCount()
    local b = sellAllButton()
    if not b then return nil end
    for _, d in ipairs(b:GetDescendants()) do
        if d.ClassName == "TextLabel" then
            local n = tonumber(string.match(tostring(d.Text or ""), "SELL ALL%s*%((%d+)%)"))
            if n then return n end
        end
    end
    return nil
end

local function runPetCycle(doSell)
    if State.busy or not isHybridMode() then return end
    State.lastPetCycleAt = tick()
    if not fireRemote("EggAction", "EquipBest") then
        State.status = "EquipBest failed (pets kept safe)"
        return
    end
    State.status = "EquipBest fired"
    if not doSell then return end

    State.busy = true
    local ok, err = pcall(function()
        task.wait(1)
        local hrp  = getHRP()
        local back = hrp and hrp.Position
        local pad  = sellPadPos()
        if not pad then State.status = "SellPad not found" return end

        teleportTo(pad + Vector3.new(0, 3, 0))
        for _ = 1, 40 do
            if sellWindowOpen() then break end
            task.wait(0.1)
        end
        -- Give the server time to see us standing on the pad before selling.
        task.wait(1.2)

        local before = sellableCount()
        local sold = false
        if before == 0 then
            State.status = "Nothing to sell (backpack empty)"
            sold = true
        else
            for attempt = 1, 4 do
                fireRemote("EggAction", "SellAll")
                task.wait(1)
                local now = sellableCount()
                if now == 0 or (before and now and now < before) then
                    State.status = string.format("Sold %s pets (equipped kept)", tostring(before or "?"))
                    sold = true
                    break
                end
                if now == nil then
                    State.status = "Sold (could not read count)"
                    sold = true
                    break
                end
                State.status = string.format("SellAll retry %d...", attempt)
                teleportTo(pad + Vector3.new(0, 3, 0))
                task.wait(0.8)
            end
            if not sold then State.status = "SellAll refused by server" end
        end

        if getVal("autoshot_on") then
            teleportTo(POS_SCOPE_EXIT)
        elseif back then
            teleportTo(back + Vector3.new(0, 1.5, 0))
        end
    end)
    if not ok then State.status = "Pet cycle error: "..tostring(err) end
    State.didMaxScope = false
    State.busy = false
end

task.spawn(function()
    while isAlive() do
        local eq, sell = getVal("auto_equip_best"), getVal("auto_sell_pets")
        if (eq or sell) and LocalPlayer and isHybridMode() then
            local every = math.max(1, tonumber(getVal("pet_cycle_min")) or 5) * 60
            if (tick() - State.lastPetCycleAt) >= every and (tick() - State.charSeenAt) > 5 then
                runPetCycle(sell)
            end
        end
        task.wait(1)
    end
end)

-- ============================================================
-- AFK BUTTON FINDER
-- ============================================================

local function findExternalAfkButton()
    local pg  = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
    local gui = pg and pg:FindFirstChild("AfkStation")
    if not gui then return nil end
    for _, d in ipairs(gui:GetDescendants()) do
        if d.ClassName == "TextButton" or d.ClassName == "ImageButton" then
            local pos = d.AbsolutePosition
            local sz  = d.AbsoluteSize
            if pos and sz and sz.X >= 30 and sz.Y >= 30 and sz.X <= 260 and pos.X > 0 and pos.Y > 0 then
                local txt = d.ClassName == "TextButton" and tostring(d.Text or "") or ""
                if string.upper(txt) ~= "LEAVE" then
                    return Vector2.new(pos.X + sz.X*0.5, pos.Y + sz.Y*0.5)
                end
            end
        end
    end
    return nil
end

-- ============================================================
-- TARGET PICKER
-- ============================================================

local function isTargetValid(t, fMode, rIdx)
    if not (t and t.part and t.part.Parent) then return false end
    local cd = State.recentlyShot[t.herdId]
    if cd and (tick()-cd) <= 4.5 then return false end
    if not matchesFilter(t.tier, fMode, rIdx) then return false end
    if not passesArea(t.stage) then return false end
    local ok, pos = pcall(function() return t.part.Position end)
    return ok and pos and pos.Z < State.maxRangeZ
end

local function pickTarget(sticky, ignoreRange)
    local fMode = getVal("autoshot_filter") or 0
    local rIdx  = getVal("autoshot_rarity") or 0
    local prio  = getVal("autoshot_prio") or 0
    local now   = tick()

    if sticky and isTargetValid(State.activeTarget, fMode, rIdx) then
        local id = State.activeTarget.herdId
        for i = 1, #State.herd do
            if State.herd[i].herdId == id then return State.herd[i] end
        end
    end

    local camPos  = Camera and Camera.CFrame.Position or POS_SCOPELINE
    local camLook = Camera and Camera.CFrame.LookVector or Vector3.new(0,0,1)
    local hrp     = getHRP()
    local myPos   = hrp and hrp.Position or camPos

    local best, bestScore = nil, -math.huge
    for i = 1, #State.herd do
        local e = State.herd[i]
        local cd = State.recentlyShot[e.herdId]
        if (ignoreRange or (e.inRange and e.z > (camPos.Z + 6)))
           and e.part and e.part.Parent
           and (not cd or (now-cd) > 4.5)
           and matchesFilter(e.tier, fMode, rIdx) and passesArea(e.stage) then
            local score
            if prio == 0 then
                score = e.value
            elseif prio == 1 then
                score = e.rank * 1e15 + e.value
            elseif prio == 2 then
                score = e.z
            elseif prio == 3 then
                score = -e.z
            elseif prio == 4 then
                local d = e.pos - camPos
                local m = d.Magnitude
                score = (m > 0.01) and camLook:Dot(d/m) or 0
            else
                local dist = math.max((e.pos - myPos).Magnitude, 1)
                score = e.value / dist
            end
            if score > bestScore then bestScore = score; best = e end
        end
    end
    return best
end

-- ============================================================
-- HERD COLLECTOR  (~6.5 Hz)
-- ============================================================

task.spawn(function()
    local firstRun = true
    local lastStageScan = 0
    while isAlive() do
        local now = tick()

        -- Survive server hops / respawns: refresh refs and reset per-server state.
        LocalPlayer = Players.LocalPlayer or LocalPlayer
        Camera      = workspace.CurrentCamera or Camera
        local job = game.JobId
        if job and job ~= "" and job ~= State.jobId then
            if State.jobId ~= nil then
                State.baseSnipe, State.posHistory, State.recentlyShot = nil, {}, {}
                State.activeTarget, State.didMaxScope, State.preScopePos = nil, false, nil
                STAGE_BOUNDS = {}
                firstRun = true
            end
            State.jobId = job
        end
        -- Instance wrappers aren't stable for == in Matcha, so detect spawn as missing -> present.
        local hasHrp = getHRP() ~= nil
        if hasHrp and not State.hadHrp then
            State.charSeenAt  = now
            State.didMaxScope = false
        end
        State.hadHrp = hasHrp
        if (#STAGE_BOUNDS == 0 and (now - lastStageScan) >= 2) or (now - lastStageScan) >= 30 then
            lastStageScan = now
            rebuildStageBounds()
        end

        if firstRun or (now - State.lastIndexSync) >= 60 then
            firstRun = false
            State.lastIndexSync = now
            local c = syncRaritiesFromIndex()
            if c > 0 then State.mappedCount = c end
        end

        State.maxRangeZ = computeMaxRangeZ()

        local out, seen = {}, {}
        local hv   = workspace:FindFirstChild("HerdView")
        local maxZ = State.maxRangeZ

        for hid, ts in pairs(State.recentlyShot) do
            if (now-ts) > 4.5 then State.recentlyShot[hid] = nil end
        end

        if hv then
            for _, model in ipairs(hv:GetChildren()) do
                local hid  = model:GetAttribute("HerdId")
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
                                if rv.Magnitude <= 60 then
                                    vel = prev.vel:Lerp(rv, 0.45)
                                end
                            end
                        end
                        State.posHistory[hid] = { pos=pos, t=now, vel=vel }

                        local tier  = CREATURE_TIER[model.Name] or "Common"
                        local meta  = RARITY_META[tier] or RARITY_META.Common
                        local stage = getStageAtZ(pos.Z)
                        out[#out+1] = {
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
            if not seen[hid] then State.posHistory[hid] = nil end
        end
        -- ESP has a fixed slot pool: rarest first so Ancient+ never get cut off in a crowded herd.
        table.sort(out, function(a, b)
            if a.rank ~= b.rank then return a.rank > b.rank end
            return a.value > b.value
        end)
        State.herd = out

        if LocalPlayer then
            local snipes  = tonumber(getLeader("Snipe")) or 0
            if State.baseSnipe == nil then State.baseSnipe = snipes end
            local tapAgo  = tick() - State.lastAfkBoostAt

            State.uiStatText.modeLine  = "Mode: "..(isHybridMode() and "With HybridMode (Remotes)" or "No HybridMode (External)")
            State.uiStatText.stateLine = "State: "..(isOnScopeLine() and "ScopeLine" or "Roaming")
            State.uiStatText.boostLine = (getVal("afk_tap_on") and tapAgo < 5) and string.format("x2 Tap: ON (%d taps)", State.clickCount) or "x2 Tap: OFF"
            State.uiStatText.moneyLine = string.format("Earning: %s | Reach: Stage %d", tostring(getLeader("Earning") or "?"), getReachStage())
            State.uiStatText.farmLine  = string.format("Snipes: %s (+%d this session)", shortNumber(snipes), math.floor(snipes - State.baseSnipe))
        end

        task.wait(0.15)
    end
end)

-- ============================================================
-- AUTO TAP 2x  |  ANTI-AFK  |  SKIP FADE
-- ============================================================

-- Hybrid fires every tick on purpose: the old 30s "smart" gate made x2 fire only once.
local function tickAfkTap()
    if isHybridMode() then
        if fireRemote("AfkBoost") then
            State.lastAfkBoostAt = tick()
            State.clickCount     = State.clickCount + 1
            State.status         = "AfkBoost Fired"
        end
        return
    end
    local btnPos = findExternalAfkButton()
    if getVal("afk_tap_only_afk") and not btnPos then State.status = "Waiting AFK UI" return end
    if not isrbxactive() then State.status = "Focus Roblox" return end
    if btnPos then mousemoveabs(btnPos.X, btnPos.Y) end
    mouse1click()
    State.lastAfkBoostAt = tick()
    State.clickCount     = State.clickCount + 1
    State.status         = "AFK Tap Click"
end

local function tickAntiFade()
    local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return end

    if getVal("skip_fade_anim") then
        local sf  = pg:FindFirstChild("ScreenFade")
        local blk = sf and sf:FindFirstChild("Black")
        if blk and blk.Parent then
            State.savedFadeBlack  = blk
            State.savedFadeParent = sf
            pcall(function() blk.Parent = nil end)
        end
    elseif State.savedFadeBlack and State.savedFadeParent and State.savedFadeParent.Parent then
        pcall(function() State.savedFadeBlack.Parent = State.savedFadeParent end)
        State.savedFadeBlack  = nil
        State.savedFadeParent = nil
    end

    if getVal("skip_egg_anim") and isrbxactive() and (tick()-State.lastCutsceneAt) >= 0.45 then
        local hatchGui = pg:FindFirstChild("ShopHatch") or pg:FindFirstChild("ShotCutscene")
        if hatchGui then
            State.lastCutsceneAt = tick()
            mouse1click()
        end
    end
end

task.spawn(function()
    while isAlive() do
        if getVal("afk_tap_on") and LocalPlayer and not State.busy then tickAfkTap() end
        task.wait(math.max(0.1, tonumber(getVal("afk_tap_delay")) or 0.8))
    end
end)

task.spawn(function()
    while isAlive() do
        local rangeAfk = getVal("range_farm_on") and getVal("range_farm_antiafk")
        if (getVal("anti_afk_on") or rangeAfk) and (tick()-State.lastAntiAfkAt) >= 45 then
            State.lastAntiAfkAt = tick()
            if isrbxactive() then
                mousemoverel(1,0) task.wait(0.03) mousemoverel(-1,0)
            end
        end

        tickAntiFade()
        task.wait(0.4)
    end
end)

-- ============================================================
-- AUTO SHOT MANAGER  (FIXED bugs from v2)
-- ============================================================

task.spawn(function()
    while isAlive() do
        -- F8: disable shot + exit scope
        local f8Down = isrbxactive() and iskeypressed(VK_F8)
        if f8Down and not State.f8Held then
            State.f8Held = true
            setVal("range_farm_on", false)
            if getVal("autoshot_on") then setVal("autoshot_on", false) end
            exitScopeLine()
        elseif not f8Down then
            State.f8Held = false
        end

        local autoOn    = getVal("autoshot_on")
        local rangeFarm = getVal("range_farm_on")

        -- Range Farm drives Auto Shot. Turning Auto Shot off by hand also turns Range Farm off,
        -- otherwise the next tick would switch it right back on.
        if rangeFarm then
            if State.wasAutoShot and not autoOn then
                setVal("range_farm_on", false)
                rangeFarm = false
            elseif not autoOn then
                setVal("autoshot_on", true)
                autoOn = true
            end
        end

        -- After a server hop/respawn the map streams in late: TPing too early lands in the void.
        local gated = State.busy or (autoOn and rangeFarm and (not getHRP() or (tick() - State.charSeenAt) < 3))
        -- Must always yield here: a non-yielding loop freezes Matcha's whole scheduler.
        if gated then
            if not State.busy then State.status = "Range Farm: waiting for character" end
            task.wait(0.3)
        end

        if State.wasAutoShot and not autoOn then
            State.activeTarget = nil
            State.didMaxScope  = false
            if getVal("autoshot_exit_off") then
                exitScopeLine()
            else
                State.status = "Auto Shot Off"
            end
        end
        State.wasAutoShot = autoOn

        if gated then
            -- nothing: character not ready yet
        elseif autoOn and LocalPlayer then
            local requestedMode = getVal("autoshot_mode") or 0
            local effectiveMode = (requestedMode == 1 and isHybridMode()) and 1 or 0
            local onLine = isOnScopeLine()

            if not onLine then
                State.didMaxScope = false
                if getVal("autoshot_auto_tp") or rangeFarm then
                    if enterScopeLine() then
                        State.status = "TP -> ScopeLine"
                        task.wait(0.6)
                    end
                    onLine = isOnScopeLine()
                end
            end

            if onLine then
                -- Auto max scope (Hybrid)
                if isHybridMode() and getVal("autoshot_auto_scope") and not State.didMaxScope then
                    State.didMaxScope = true
                    fireRemote("ScopeUse", 1)
                    State.scopeSettleAt = tick()
                    task.wait(1.2)
                end

                -- Force scope recharge periodically
                if isHybridMode() and getVal("autoshot_auto_scope") and (tick()-State.lastScopeForce) >= 8 then
                    State.lastScopeForce = tick()
                    fireRemote("ScopeUse", 1)
                end

                local delay  = math.max(0.2, tonumber(getVal("autoshot_delay")) or 0.75)
                local target = pickTarget(effectiveMode == 0, false)
                State.activeTarget = target

                if target then
                    if effectiveMode == 1 then
                        -- Silent mode: lead-adjusted position for ShotFx
                        local ok, pos = pcall(function() return target.part.Position end)
                        if ok and pos then
                            local lead    = tonumber(getVal("autoshot_lead")) or 0.055
                            local aimPos  = pos + (target.vel or Vector3.zero) * lead
                            State.recentlyShot[target.herdId] = tick()
                            fireRemote("ShotFx", aimPos)
                            if fireRemote("HerdShoot", target.herdId, getVal("auto_lucky_snipe") == true) then
                                State.shotCount = State.shotCount + 1
                                State.shotTimes[#State.shotTimes+1] = tick()
                                State.status = string.format("Silent [%s S%d] %s", target.tier, target.stage, target.name)
                            end
                        end
                        task.wait(delay)
                    else
                        -- Legit mode: RenderStepped does aiming+click; just yield
                        task.wait(0.08)
                    end
                else
                    local fMode = getVal("autoshot_filter") or 0
                    local rName = RARITIES[(getVal("autoshot_rarity") or 0)+1] or "Common"
                    local what = (fMode == 0) and "target" or (fMode == 1 and rName or rName.."+")
                    State.status = string.format("No %s within reach (up to Stage %d)", what, tonumber(getReachStage()) or 0)
                    task.wait(0.25)
                end
            else
                State.activeTarget = nil
                State.status = "Waiting for ScopeLine"
                task.wait(0.35)
            end
        else
            if not autoOn then State.activeTarget = nil end
            task.wait(0.15)
        end
    end
end)

-- ============================================================
-- ECONOMY / FARM / EVENT  (Hybrid only, 2.5s tick)
-- ============================================================

task.spawn(function()
    while isAlive() do
        if isHybridMode() then pcall(function()
            local now = tick()
            local snipe = tonumber(getLeader("Snipe"))
            if snipe then
                if not State.baseSnipe then State.baseSnipe = snipe end
                State.lastSnipe = snipe
            end

            -- Money/FarmLevel attributes are unreadable: upgrade blind, server rejects if broke.
            if getVal("auto_farm_upgrade") and (now-State.lastFarmUpAt) >= 6 then
                State.lastFarmUpAt = now
                fireRemote("FarmUpgrade")
            end

            if getVal("auto_buy_gun") and (now-State.lastGunCheckAt) >= 12 then
                State.lastGunCheckAt = now
                buyBestGunsAndReturn(true)
            end

            if getVal("auto_afk_upgrade")  then fireRemote("AfkUpgrade")              end
            if getVal("auto_freechest")    then fireRemote("FreeChestClaim")           end
            if getVal("auto_offline")      then fireRemote("OfflineEarnings","claim")  end

            if getVal("auto_bounty") then
                for i = 1, 3 do fireRemote("Bounty","Reward",i) end
            end

        end) end

        task.wait(2.5)
    end
end)

-- ============================================================
-- DRAWING POOL  (ESP + HUD + FOV + Crosshair + Target Line)
-- ============================================================

local MAX_ESP_SLOTS = 50
local espPool = {}

for i = 1, MAX_ESP_SLOTS do
    local box     = Drawing.new("Square")
    box.Thickness = 1.5
    box.Filled    = false
    box.Visible   = false

    local nameTag    = Drawing.new("Text")
    nameTag.Size     = 13
    nameTag.Center   = true
    nameTag.Outline  = true
    nameTag.Font     = 1
    nameTag.Visible  = false

    local subTag    = Drawing.new("Text")
    subTag.Size     = 11
    subTag.Center   = true
    subTag.Outline  = true
    subTag.Font     = 1
    subTag.Visible  = false

    local tracer    = Drawing.new("Line")
    tracer.Thickness = 1
    tracer.Visible   = false

    espPool[i] = { box=box, nameTag=nameTag, subTag=subTag, tracer=tracer }
end

local fovCircle       = Drawing.new("Circle")
fovCircle.Thickness   = 1.5
fovCircle.NumSides    = 48
fovCircle.Filled      = false
fovCircle.Color       = Color3.fromRGB(115,255,210)
fovCircle.Visible     = false

local crosshairH      = Drawing.new("Line")
crosshairH.Thickness  = 1.5
crosshairH.Color      = Color3.fromRGB(255,255,255)
crosshairH.Visible    = false

local crosshairV      = Drawing.new("Line")
crosshairV.Thickness  = 1.5
crosshairV.Color      = Color3.fromRGB(255,255,255)
crosshairV.Visible    = false

local targetLine      = Drawing.new("Line")
targetLine.Thickness  = 1.5
targetLine.Color      = Color3.fromRGB(255,225,65)
targetLine.Visible    = false

local aimDot          = Drawing.new("Circle")
aimDot.Radius         = 4
aimDot.Filled         = true
aimDot.Color          = Color3.fromRGB(255,80,80)
aimDot.Visible        = false

local hudText         = Drawing.new("Text")
hudText.Size          = 14
hudText.Center        = false
hudText.Outline       = true
hudText.Font          = 2
hudText.Color         = Color3.fromRGB(115,255,210)
hudText.Position      = Vector2.new(18,120)
hudText.Visible       = false

local function hideSlot(slot)
    slot.box.Visible     = false
    slot.nameTag.Visible = false
    slot.subTag.Visible  = false
    slot.tracer.Visible  = false
end

-- ============================================================
-- RENDER (ESP + LEGIT AIM)
-- ============================================================

local renderConn = RunService.RenderStepped:Connect(function(dt)
    local vp     = Camera and Camera.ViewportSize or Vector2.new(1280,720)
    local cx, cy = vp.X*0.5, vp.Y*0.5
    local center = Vector2.new(cx,cy)
    local bottom = Vector2.new(cx, vp.Y)
    local dtScale = math.clamp((dt or 0.016)*60, 0.25, 2.5)

    local autoOn        = getVal("autoshot_on")
    local requestedMode = getVal("autoshot_mode") or 0
    local shotMode      = (requestedMode == 1 and isHybridMode()) and 1 or 0
    local fovRadius     = tonumber(getVal("autoshot_fov")) or 450

    -- Crosshair
    if autoOn and getVal("autoshot_aim_dot") then
        crosshairH.From = Vector2.new(cx-7,cy); crosshairH.To = Vector2.new(cx+7,cy); crosshairH.Visible = true
        crosshairV.From = Vector2.new(cx,cy-7); crosshairV.To = Vector2.new(cx,cy+7); crosshairV.Visible = true
    else
        crosshairH.Visible = false; crosshairV.Visible = false
    end

    -- FOV circle (legit mode only)
    if autoOn and shotMode == 0 and getVal("autoshot_fov_circle") then
        fovCircle.Position = center
        fovCircle.Radius   = fovRadius
        fovCircle.Visible  = true
    else
        fovCircle.Visible = false
    end

    -- Legit aim + click
    if autoOn and shotMode == 0 and not State.busy then
        local t = State.activeTarget
        if t and t.part and t.part.Parent and isrbxactive() and Camera then
            local onLine = isOnScopeLine()
            local delay  = math.max(0.3, tonumber(getVal("autoshot_delay")) or 0.75)

            -- BUG FIX v2: removed hardcoded 0.65 gate that blocked aiming right after script load.
            -- Condition now only checks the user-configured delay.
            if onLine then
                local lead    = tonumber(getVal("autoshot_lead")) or 0.055
                local aimPos  = t.part.Position + (t.vel or Vector3.zero) * lead
                local sPos, onScreen = WorldToScreen(aimPos)
                local smooth  = tonumber(getVal("autoshot_smooth")) or 0.70
                local hitPx   = tonumber(getVal("autoshot_hit_px")) or 32
                local fovScale = math.clamp((Camera.FieldOfView or 70)/70, 0.15, 1.5)

                if onScreen then
                    local dx, dy   = sPos.X - cx, sPos.Y - cy
                    local dist2D   = math.sqrt(dx*dx + dy*dy)

                    -- Aim dot
                    if getVal("autoshot_aim_dot") then
                        aimDot.Position = sPos
                        aimDot.Visible  = true
                    else
                        aimDot.Visible = false
                    end

                    if dist2D <= hitPx then
                        if (tick()-State.lastClickAt) >= delay
                        and (tick() - State.scopeSettleAt) >= 0.3 then
                            -- Blocker: skip if a closer animal is at crosshair center
                            local blocked = false
                            local herd = State.herd
                            local tZ = t.part and t.part.Position.Z or math.huge
                            for _, e in ipairs(herd) do
                                if e and e ~= t and e.part and e.part.Parent then
                                    local ep, onScr = WorldToScreen(e.part.Position)
                                    if onScr then
                                        local ex, ey = ep.X - cx, ep.Y - cy
                                        if math.sqrt(ex*ex+ey*ey) <= hitPx*0.8 and e.part.Position.Z < tZ then
                                            blocked = true; break
                                        end
                                    end
                                end
                            end
                            if not blocked then
                                State.lastClickAt = tick()
                                State.recentlyShot[t.herdId] = tick()
                                State.shotCount = State.shotCount + 1
                                State.shotTimes[#State.shotTimes+1] = tick()
                                State.status = string.format("Aim Shot [%s S%d] %s", t.tier, t.stage, t.name)
                                task.spawn(function()
                                    mouse1press()
                                    task.wait(0.04)
                                    mouse1release()
                                end)
                            end
                        end
                    elseif dist2D <= fovRadius then
                        -- Mickey scaling: Roblox LockCenter ~5-7 px per mickey
                        local legGain = math.clamp(smooth * 0.20 * dtScale * fovScale, 0.02, 0.35)
                        local mx = math.clamp(dx * legGain, -40, 40)
                        local my = math.clamp(dy * legGain, -40, 40)
                        if dist2D <= 5 then
                            mousemoverel(math.clamp(dx, -6, 6), math.clamp(dy, -6, 6))
                        elseif math.abs(mx) >= 1 or math.abs(my) >= 1 then
                            mousemoverel(mx, my)
                        end
                    end
                else
                    aimDot.Visible = false
                end
            end
        else
            aimDot.Visible = false
        end
    else
        aimDot.Visible = false
    end

    -- Auto Shot HUD
    if autoOn and getVal("autoshot_hud") then
        local sGain  = (State.lastSnipe and State.baseSnipe) and math.max(0, State.lastSnipe - State.baseSnipe) or 0
        local earn   = tostring(getLeader("Earning") or "?")
        local t      = State.activeTarget
        local tStr   = t and string.format("%s (%s, Stage %d)", t.name, t.tier, t.stage) or State.status
        local mStr   = (shotMode == 0) and "Legit" or "Silent"
        hudText.Text = string.format(
            "Auto Shot: %s  |  Target: %s  |  Reach: up to Stage %d  |  Shots: %d  |  Snipe gained: +%s  |  Income: %s  |  F8 = stop",
            mStr, tStr, tonumber(getReachStage()) or 0, State.shotCount, fmtNum(sGain), earn
        )
        hudText.Visible = true
    else
        hudText.Visible = false
    end

    -- Target snap line
    local tLineDrawn = false
    if getVal("esp_target_line") and State.activeTarget and State.activeTarget.part and State.activeTarget.part.Parent then
        local ok, tPos = pcall(function() return State.activeTarget.part.Position end)
        if ok and tPos then
            local tsPos, tVis = WorldToScreen(tPos)
            if tVis then
                targetLine.From    = center
                targetLine.To      = Vector2.new(tsPos.X, tsPos.Y)
                targetLine.Visible = true
                tLineDrawn = true
            end
        end
    end
    if not tLineDrawn then targetLine.Visible = false end

    -- ESP
    if not getVal("esp_on") then
        for i = 1, MAX_ESP_SLOTS do hideSlot(espPool[i]) end
        return
    end

    local fMode     = getVal("esp_filter") or 0
    local rIdx      = getVal("esp_rarity") or 0
    local onlyRange = getVal("esp_in_range")
    local onlyArea  = getVal("esp_area_filter")
    local showBox   = getVal("esp_box")
    local showName  = getVal("esp_name")
    local showDist  = getVal("esp_dist")
    local showVal   = getVal("esp_value")
    local showTrace = getVal("esp_tracers")
    local maxDist   = getVal("esp_max_dist") or 1800

    local hrp     = getHRP()
    local myPos   = hrp and hrp.Position
    local lockedId = State.activeTarget and State.activeTarget.herdId

    local n = 0
    local herd = State.herd
    for i = 1, #herd do
        if n >= MAX_ESP_SLOTS then break end
        local e = herd[i]
        if not e then break end
        if e.part and e.part.Parent and (not onlyRange or e.inRange) and matchesFilter(e.tier, fMode, rIdx) and (not onlyArea or passesArea(e.stage, true)) then
            local ok, pos = pcall(function() return e.part.Position end)
            if ok and pos then
                local dist = myPos and (myPos-pos).Magnitude or pos.Z
                if dist <= maxDist then
                    local sPos, visible = WorldToScreen(pos)
                    if visible then
                        n = n + 1
                        local slot   = espPool[n]
                        local locked = (lockedId ~= nil and e.herdId == lockedId)
                        local col    = locked and Color3.fromRGB(255,255,0) or e.color
                        local h      = math.clamp(950/(dist+1), 16, 110)
                        local w      = h * 0.85
                        local topX   = sPos.X - w*0.5
                        local topY   = sPos.Y - h*0.5

                        local high = e.rank >= HIGH_TIER_RANK

                        if showBox then
                            slot.box.Position  = Vector2.new(topX,topY)
                            slot.box.Size      = Vector2.new(w,h)
                            slot.box.Color     = col
                            slot.box.Thickness = (high or locked) and 2.5 or 1.5
                            slot.box.Visible   = true
                        else
                            slot.box.Visible = false
                        end

                        if showName then
                            local tag = locked and "[TARGET] " or (high and "!! " or "")
                            slot.nameTag.Text     = string.format("%s[S%d | %s] %s", tag, e.stage, e.tier, e.name)
                            slot.nameTag.Position = Vector2.new(sPos.X, topY-15)
                            slot.nameTag.Color    = col
                            slot.nameTag.Visible  = true
                        else
                            slot.nameTag.Visible = false
                        end

                        if showDist or showVal then
                            local parts = {}
                            if showDist then parts[#parts+1] = string.format("%dm", math.floor(dist)) end
                            if showVal  then parts[#parts+1] = "$"..shortNumber(e.value).."/s" end
                            parts[#parts+1] = e.inRange and "IN" or "OUT"
                            slot.subTag.Text     = table.concat(parts," | ")
                            slot.subTag.Position = Vector2.new(sPos.X, topY+h+2)
                            slot.subTag.Color    = e.inRange and Color3.fromRGB(120,255,130) or Color3.fromRGB(255,110,110)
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
    end

    for i = n+1, MAX_ESP_SLOTS do hideSlot(espPool[i]) end
end)

-- ============================================================
-- DESTROY
-- ============================================================

local function destroyHub(isReload)
    if State.unloading then return end
    State.unloading = true
    if _G.SFA_HUB_BOOT == BOOT_ID then _G.SFA_HUB_BOOT = nil end

    pcall(function()
        if State.savedFadeBlack and State.savedFadeParent and State.savedFadeParent.Parent then
            State.savedFadeBlack.Parent = State.savedFadeParent
        end
    end)

    pcall(function() if State.kbAfk  then State.kbAfk:RemoveFromHotkey()  end end)
    pcall(function() if State.kbShot then State.kbShot:RemoveFromHotkey() end end)

    pcall(function() renderConn:Disconnect() end)
    for _, d in ipairs({ hudText, fovCircle, crosshairH, crosshairV, targetLine, aimDot }) do
        pcall(function() d:Remove() end)
    end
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

-- ============================================================
-- UI
-- ============================================================

UI.AddTab(TAB_NAME, function(tab)
    local hybrid = isHybridMode()

    -- LEFT: paged automation
    local left = tab:Section("Automation "..HUB_VERSION, "Left",
        { "Auto Shot", "Targeting", "Rarities", "Auto Tap x2", "Farm", "Teleports" }, 465)

    -- PAGE 0: AUTO SHOT
    if left.page == 0 then
        left:Toggle("range_farm_on", "Auto Range Farm (survives server hop)", getVal("range_farm_on"))
        left:Tip("Keeps you on the ScopeLine shooting. Saved to config: with the hub in autoexec it resumes by itself on a new server")
        left:Toggle("range_farm_antiafk", "Anti-AFK while Range Farming", getVal("range_farm_antiafk"))
        left:Spacing()
        left:Toggle("autoshot_on", "Auto Shot Animals", getVal("autoshot_on"))
        local skb = left:Keybind("autoshot_kb", VK_F7, "toggle")
        skb:AddToHotkey("Auto Shot", "autoshot_on")
        State.kbShot = skb
        left:Tip("F7 = toggle | F8 = exit ScopeLine")
        left:Spacing()
        if hybrid then
            left:Combo("autoshot_mode", "Shot Mode", SHOT_MODES, getVal("autoshot_mode"))
            left:Tip("Legit = moves mouse & clicks | Silent = remote shot, no mouse pull. Both auto-TP and only hit within your reach")
            left:Toggle("autoshot_auto_scope", "Auto Max Scope on Enter", getVal("autoshot_auto_scope"))
            left:Tip("Fires ScopeUse when you reach the ScopeLine")
        else
            left:Text("Shot Mode: Legit Aim + Click (External)")
            left:Tip("Silent mode needs 'With HybridMode' (right panel)")
        end
        left:SliderFloat("autoshot_delay", "Shot Cooldown (s)", 0.2, 3.0, getVal("autoshot_delay"), "%.2f")
        left:Tip("Lower = faster. Below ~0.3s the server may drop shots")
        left:Spacing()
        left:Toggle("autoshot_auto_tp", "Auto Go to ScopeLine", getVal("autoshot_auto_tp"))
        left:Toggle("autoshot_exit_off", "Auto Exit Scope When Off", getVal("autoshot_exit_off"))
        left:Toggle("autoshot_aim_dot", "Aim Dot + Crosshair", getVal("autoshot_aim_dot"))
        left:Toggle("autoshot_hud", "Show Auto Shot HUD", getVal("autoshot_hud"))
        if hybrid then
            left:Spacing()
            left:Button("Max Scope Power Now", function()
                task.spawn(function() fireRemote("ScopeUse", 1) end)
            end)
        end

    -- PAGE 1: TARGETING
    elseif left.page == 1 then
        left:Combo("autoshot_filter", "Rarity Filter", FILTER_MODES, getVal("autoshot_filter"))
        left:Tip("All = any | Selected Only = exact | Min & Above = selected+ | Custom List = ticks on the Rarities page")
        left:Combo("autoshot_rarity", "Target Rarity", RARITIES, getVal("autoshot_rarity"))
        left:Combo("autoshot_prio", "Target Priority", SHOT_PRIOS, getVal("autoshot_prio"))
        left:Spacing()
        left:Text("--- Area Filter ---")
        left:Toggle("area_filter_on", "Filter by Area (Stages)", getVal("area_filter_on"))
        left:SliderInt("area_min_stage", "Min Stage", 1, maxStage(), getVal("area_min_stage"))
        left:SliderInt("area_max_stage", "Max Stage", 1, maxStage(), getVal("area_max_stage"))
        local reach = getReachStage()
        left:Text("Your reach: up to Stage "..reach)
        local a1, a2 = getVal("area_min_stage") or 1, getVal("area_max_stage") or maxStage()
        local lo, hi = math.min(a1,a2), math.max(a1,a2)
        if lo > reach then left:Text("WARNING: no stage in this area is in your range (Legit)")
        elseif hi > reach then left:Text(("WARNING: Stage %d-%d out of your range"):format(reach+1, hi)) end
        left:Tip("Both modes only hit animals within your reach")
        left:Spacing()
        left:Text("--- Legit Aim ---")
        left:Toggle("autoshot_fov_circle", "Draw Aim FOV Circle", getVal("autoshot_fov_circle"))
        left:SliderInt("autoshot_fov",    "Aim FOV Radius (px)", 80, 1000, getVal("autoshot_fov"))
        left:SliderInt("autoshot_hit_px", "Trigger Hitbox (px)", 10, 80,   getVal("autoshot_hit_px"))
        left:Tip("Clicks only when the target is this close to the crosshair")
        left:SliderFloat("autoshot_smooth","Aim Smoothness",     0.15, 1.00, getVal("autoshot_smooth"), "%.2f")
        left:SliderFloat("autoshot_lead",  "Velocity Lead (s)",  0.00, 0.20, getVal("autoshot_lead"),   "%.3f")
        left:Tip("Lead also applies to Silent shot position")

    -- PAGE 2: RARITY CHECKLIST
    elseif left.page == 2 then
        left:Text("Custom List: tick the rarities to shoot / show")
        left:Tip("Used when Rarity Filter or ESP Filter = 'Custom List'")
        for _, r in ipairs(RARITIES) do
            left:Toggle("pick_"..r, r, getVal("pick_"..r))
        end
        left:Spacing()
        left:Button("Only Ancient & Above", function()
            for _, r in ipairs(RARITIES) do setVal("pick_"..r, RARITY_META[r].rank >= HIGH_TIER_RANK) end
            setVal("autoshot_filter", 3)
        end)
        left:Button("Select All", function()
            for _, r in ipairs(RARITIES) do setVal("pick_"..r, true) end
        end)
        left:Button("Clear All", function()
            for _, r in ipairs(RARITIES) do setVal("pick_"..r, false) end
        end)

    -- PAGE 3: AUTO TAP x2
    elseif left.page == 3 then
        left:Toggle("afk_tap_on", "Auto Click Tap x2", getVal("afk_tap_on"))
        local kb = left:Keybind("afk_tap_kb", VK_F6, "toggle")
        kb:AddToHotkey("Auto Tap x2", "afk_tap_on")
        State.kbAfk = kb
        left:Tip(hybrid and "F6 = toggle | Hybrid: fires AfkBoost in a loop"
                         or "F6 = toggle | External: clicks the Tap x2 button")
        left:SliderFloat("afk_tap_delay", "Tap Interval (s)", 0.1, 5.0, getVal("afk_tap_delay"), "%.1f")
        left:Toggle("afk_tap_only_afk", "Only While AFK Training", getVal("afk_tap_only_afk"))
        left:Spacing()
        left:Toggle("anti_afk_on", "Anti-AFK Keep-Alive", getVal("anti_afk_on"))
        left:Toggle("skip_fade_anim", "Skip Area Fade Animation", getVal("skip_fade_anim"))
        left:Toggle("skip_egg_anim", "Auto-Skip Egg Cutscene", getVal("skip_egg_anim"))
        if hybrid then
            left:Spacing()
            left:Button("Trigger Tap x2 Once", function()
                task.spawn(function()
                    if fireRemote("AfkBoost") then
                        State.clickCount = State.clickCount + 1
                        State.status = "Manual AfkBoost"
                    end
                end)
            end)
        end

    -- PAGE 4: FARM
    elseif left.page == 4 then
        if hybrid then
            left:Toggle("auto_equip_best", "Auto Equip Best Pets",    getVal("auto_equip_best"))
            left:Toggle("auto_sell_pets",  "Auto Sell Backpack Pets", getVal("auto_sell_pets"))
            left:Tip("Always fires EquipBest first; only unequipped, non-Limited pets get sold. If EquipBest fails, nothing is sold")
            left:SliderInt("pet_cycle_min", "Pets Every (minutes)", 1, 30, getVal("pet_cycle_min"))
            left:Button("Equip Best + Sell Now", function() task.spawn(function() runPetCycle(true) end) end)
            left:Button("Equip Best Now",        function() task.spawn(function() runPetCycle(false) end) end)
            left:Spacing()
            left:Toggle("auto_farm_upgrade", "Auto Upgrade Farm",          getVal("auto_farm_upgrade"))
            left:Toggle("auto_buy_gun",      "Auto Buy & Equip Best Gun",  getVal("auto_buy_gun"))
            left:Toggle("auto_afk_upgrade",  "Auto Upgrade AFK Dummy",     getVal("auto_afk_upgrade"))
            left:Tip("Upgrades fire blind: the server rejects what you can't afford")
            left:Toggle("auto_freechest",    "Auto Claim Free Chest",      getVal("auto_freechest"))
            left:Toggle("auto_offline",      "Auto Claim Offline Cash",    getVal("auto_offline"))
            left:Toggle("auto_bounty",       "Auto Claim Bounties (1-3)",  getVal("auto_bounty"))
            left:Toggle("auto_lucky_snipe",  "Lucky Snipe on Silent Shots",getVal("auto_lucky_snipe"))
            left:Spacing()
            left:Button("TP, Buy & Equip Best Gun", function()
                task.spawn(function() pcall(buyBestGunsAndReturn, false) end)
            end)
            left:Button("Claim All Bounties Now", function()
                task.spawn(function()
                    for i = 1, 3 do fireRemote("Bounty", "Reward", i) end
                end)
            end)
        else
            left:Text("Farm automation needs 'With HybridMode'.")
            left:Tip("Turn ON Hybrid Mode in Matcha, then pick it in the right panel")
            left:Spacing()
            left:Text("Working now in External mode:")
            left:Text("- Auto Shot (Legit Aim + Click)")
            left:Text("- Auto Tap x2 (button click)")
            left:Text("- ESP + Aim Dot, all Teleports")
        end

    -- PAGE 5: TELEPORTS
    elseif left.page == 5 then
        left:Button("TP -> ScopeLine", function() task.spawn(enterScopeLine) end)
        left:Button("Exit ScopeLine [F8]", function()
            task.spawn(function()
                setVal("range_farm_on", false)
            if getVal("autoshot_on") then setVal("autoshot_on", false) end
                exitScopeLine()
            end)
        end)
        left:Button("TP -> My Farm", function()
            task.spawn(function()
                local f = getMyFarmPos()
                if f then teleportTo(f) end
            end)
        end)
        left:Button("TP -> GunShop",   function() task.spawn(function() teleportTo(POS_GUNSHOP)   end) end)
        left:Button("TP -> FreeChest", function() task.spawn(function() teleportTo(POS_FREECHEST) end) end)
        left:Spacing()
        left:SliderInt("tp_stage_num", "Target Stage", 1, maxStage(), getVal("tp_stage_num"))
        if (getVal("tp_stage_num") or 1) > getReachStage() then left:Text(("Stage %d is beyond your reach (max Stage %d)"):format(getVal("tp_stage_num"), getReachStage())) end
        left:Button("TP -> Selected Stage", function()
            task.spawn(function()
                local pos = getStageCenterPos(getVal("tp_stage_num"))
                if pos then teleportTo(pos) end
            end)
        end)
    end

    -- RIGHT: MODE
    local mode = tab:Section("Mode", "Right")
    mode:Combo("exec_mode", "Execution Mode", EXEC_MODES, getVal("exec_mode"))
    mode:Tip("'With HybridMode' only if Hybrid Mode is ON in Matcha")

    -- RIGHT: ESP
    local esp = tab:Section("Rarity & Value ESP", "Right")
    esp:Toggle("esp_on",          "Enable ESP",           getVal("esp_on"))
    esp:Combo("esp_filter",       "Filter",               FILTER_MODES, getVal("esp_filter"))
    esp:Combo("esp_rarity",       "Rarity",               RARITIES,     getVal("esp_rarity"))
    esp:Toggle("esp_in_range",    "In-Range Only",        getVal("esp_in_range"))
    esp:Toggle("esp_area_filter", "Area Filter Only",     getVal("esp_area_filter"))
    esp:Toggle("esp_box",         "2D Boxes",             getVal("esp_box"))
    esp:Toggle("esp_name",        "Stage, Rarity & Name", getVal("esp_name"))
    esp:Toggle("esp_dist",        "Distance & Range",     getVal("esp_dist"))
    esp:Toggle("esp_value",       "Est. Cash/s",          getVal("esp_value"))
    esp:Toggle("esp_tracers",     "Tracers",              getVal("esp_tracers"))
    esp:Toggle("esp_target_line", "Target Snap Line",     getVal("esp_target_line"))
    esp:SliderInt("esp_max_dist", "Max Distance", 100, 2500, getVal("esp_max_dist"))

    -- RIGHT: STATUS & CONFIG
    local stat = tab:Section("Status & Config", "Right")
    stat:Text(State.uiStatText.modeLine)
    stat:Text(State.uiStatText.stateLine)
    stat:Text(State.uiStatText.boostLine)
    stat:Text(State.uiStatText.moneyLine)
    stat:Text(State.uiStatText.farmLine)
    stat:Text("Range Farm: "..(getVal("range_farm_on") and "ON" or "OFF"))
    stat:Text("Status: "..State.status)
    stat:Toggle("autosave_cfg", "Auto-Save Config", getVal("autosave_cfg"))
    stat:Tip("Needed for Range Farm to resume after a server hop")
    stat:Button("Save Config",    saveConfig)
    stat:Button("Load Config",    function() loadConfig(false) end)
    stat:Button("Reset Defaults", resetDefaults)
    stat:Button("Unload Hub",     function() destroyHub(false) end)
end)

loadConfig(true)
State.lastCfgSnap = configSnapshot()
State.cfgReady    = true

-- Autosave starts only after loadConfig so a fresh boot can never overwrite the saved file with defaults.
task.spawn(function()
    local wasOn = getVal("autosave_cfg")
    while isAlive() do
        task.wait(3)
        local on = getVal("autosave_cfg")
        -- One last write when it gets switched off, so the OFF itself is remembered.
        if State.cfgReady and (on or wasOn) then
            local snap = configSnapshot()
            if snap ~= State.lastCfgSnap then writeConfig() end
        end
        wasOn = on
    end
end)

if getVal("range_farm_on") then
    pcall(function() notify(TAB_NAME, "Range Farm resumed (saved config).", 4) end)
end
pcall(function() notify(TAB_NAME, HUB_VERSION.." Loaded! F6=Tap | F7=Shot | F8=Exit", 4) end)
print("[SnipeForAnimalsHub "..HUB_VERSION.."] Loaded | Index: "..tostring(State.mappedCount).." | Stages: "..tostring(#STAGE_BOUNDS))
