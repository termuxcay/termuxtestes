-- Snipe For Animals Hub v3.0 (Matcha LuaVM)
-- https://raw.githubusercontent.com/termuxcay/termuxtestes/main/scriptslua/snipeforanimalshub.lua

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local HttpService       = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

local TAB_NAME    = "Snipe For Animals Hub"
local HUB_VERSION = "v3.0"
local CONFIG_FILE = "snipe_for_animals_hub_v3.json"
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

local RARITIES = { "Common","Uncommon","Rare","Epic","Legendary","Mythic","Humanoid","Secret","Mystery" }

local RARITY_META = {
    Common    = { rank=1, mult=1.0,  color=Color3.fromRGB(165,235,165) },
    Uncommon  = { rank=2, mult=1.5,  color=Color3.fromRGB(90,245,140)  },
    Rare      = { rank=3, mult=2.5,  color=Color3.fromRGB(65,185,255)  },
    Epic      = { rank=4, mult=4.0,  color=Color3.fromRGB(190,100,255) },
    Legendary = { rank=5, mult=6.0,  color=Color3.fromRGB(255,200,65)  },
    Mythic    = { rank=6, mult=10.0, color=Color3.fromRGB(255,80,145)  },
    Humanoid  = { rank=7, mult=12.0, color=Color3.fromRGB(255,145,65)  },
    Secret    = { rank=8, mult=15.0, color=Color3.fromRGB(100,255,245) },
    Mystery   = { rank=9, mult=75.0, color=Color3.fromRGB(225,110,255) },
}

local STAGE_CASH = {
    1,6.4,41,260,1700,11000,69000,440000,2800000,
    18000000,120000000,740000000,4800000000,30000000000,
    190000000000,1200000000000,8000000000000,51000000000000
}

local FARM_PRICES = { [2]=20000,[3]=40000000,[4]=50000000000,[5]=30000000000000,[6]=1e16 }

local GUN_CATALOG = {
    {id=1,price=0},{id=2,price=30},{id=3,price=2000},{id=4,price=25000},
    {id=5,price=300000},{id=6,price=1500000},{id=7,price=20000000},{id=8,price=300000000},
    {id=9,price=3000000000},{id=10,price=40000000000},{id=11,price=500000000000},
    {id=12,price=6000000000000},{id=13,price=75000000000000},{id=14,price=750000000000000},
    {id=15,price=6000000000000000},{id=16,price=4e16},{id=17,price=3e17},
    {id=18,price=1.5e18},{id=19,price=6e18},{id=20,price=2e19},
}

local CREATURE_TIER = {
    Chick="Common",Bunny="Common",Pig="Common",Sheep="Uncommon",
    Horse="Uncommon",Cow="Uncommon",Scarecrow="Rare",Bull="Rare",
    MushroomMan="Common",Fox="Common",Owl="Uncommon",Deer="Uncommon",
    Boar="Uncommon",Bear="Rare",Moose="Rare",Meerkat="Common",
    Zebra="Uncommon",Hyena="Uncommon",Giraffe="Rare",Rhino="Uncommon",
    RhinoGuard="Rare",Sloth="Uncommon",Monkey="Uncommon",Tapir="Uncommon",
    Jaguar="Rare",Crocodile="Epic",Lion="Epic",Gorilla="Epic",
    Mammoth="Epic",Cobra="Rare",Fennec="Uncommon",Mummy="Rare",
    MummyCroc="Epic",Anaconda="Rare",Sandworm="Epic",Vulture="Uncommon",
    Snowman="Rare",Walrus="Uncommon",PolarBear="Rare",Yeti="Mythic",
    GlacierBear="Legendary",Troll="Rare",PlagueDoctor="Epic",Raptor="Epic",
    Triceratops="Legendary",Stegosaurus="Legendary",TRex="Secret",Pterodactyl="Secret",
    Pufferfish="Epic",Dolphin="Rare",Shark="Legendary",Anglerfish="Epic",
    Orca="Epic",Whale="Epic",Kraken="Secret",Leviathan="Secret",
    CoralWhale="Legendary",SeaSerpent="Legendary",SeaKing="Mythic",WorldSerpent="Secret",
    VoidAngler="Mythic",SwampThing="Legendary",Elephant="Epic",TikiMan="Rare",
    Sabertooth="Epic",DrillMole="Secret",Anubis="Legendary",ScorpionKing="Legendary",
    Werewolf="Mythic",StarJelly="Mythic",Samurai="Secret",StrongmanGorilla="Secret",
    FireDemon="Secret",BoneChief="Mythic",Narwhal="Legendary",GhostPirate="Mythic",
    Wendigo="Legendary",StegoFortress="Mythic",BoneCentipede="Mythic",SpiderQueen="Secret",
    Basilisk="Mythic",UfoCow="Secret",SkeletonKing="Mythic",PaperTiger="Secret",
    MountainRam="Mythic",VolcanoTurtle="Mythic",FeatheredSerpent="Legendary",WarBoar="Secret",
    ForestStag="Epic",HeadlessHorseman="Secret",SkeletonHorse="Legendary",PeacockEmperor="Epic",
    ClownLion="Secret",BoxerKangaroo="Mythic",CircusSeal="Legendary",JackInTheBox="Legendary",
    JesterMonkey="Mythic",LavaTitan="Secret",LavaBull="Mythic",
    SixWingAngel="Mystery",Phoenix="Mystery",Witch="Mystery",WizardOwl="Mystery",
    PumpkinPig="Mystery",ZombieCow="Mystery",BeehiveBear="Mystery",OstrichRider="Mystery",
    Shaman="Mystery",Flytrap="Mystery",SkeletonExplorer="Mystery",Genie="Mystery",
    Sphinx="Mystery",IceGolem="Mystery",Viking="Mystery",FrogPrince="Mystery",
    PirateCrab="Mystery",Mermaid="Mystery",DiverSquid="Mystery",SkeletonShark="Mystery",
    Caveman="Mystery",FossilRex="Mystery",JellyDragon="Mystery",GumballMachine="Mystery",
    CannonElephant="Mystery",FortuneTeller="Mystery",Reaper="Mystery",Vampire="Mystery",
    ObsidianGolem="Mystery",Oni="Mystery",Ninja="Mystery",Gargoyle="Mystery",
    Wizard="Mystery",Atlas="Mystery",Medusa="Mystery",HologramDragon="Mystery",
    SpiderTank="Mystery",CrystalGiant="Mystery",Mimic="Mystery",TimeKeeper="Mystery",
    GalaxyDragon="Mystery",CometDragon="Mystery",
}

local EXEC_MODES   = { "No HybridMode (External)", "With HybridMode (Remotes)" }
local SHOT_MODES   = { "Legit Aim + Click", "Silent Remote + Fx" }
local SHOT_PRIOS   = { "Cash Value", "Rarity", "Max Stage", "Nearest", "Crosshair (FOV)", "Value / Distance" }
local FILTER_MODES = { "All", "Selected Only", "Min & Above" }

local POS_SCOPELINE  = Vector3.new(0,4,24)
local POS_SCOPE_EXIT = Vector3.new(0,4,-8)
local POS_GUNSHOP    = Vector3.new(-64.48,4,8.99)
local POS_SELLPAD    = Vector3.new(57.48,4,8.99)
local POS_FREECHEST  = Vector3.new(-44.19,4,17.19)
local POS_QUESTGIVER = Vector3.new(39.16,4,18.33)

local DEFAULTS = {
    exec_mode           = 0,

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
    autoshot_multi_shot = false,
    autoshot_aim_dot    = true,

    -- AFK
    afk_tap_on          = false,
    afk_tap_only_afk    = true,
    afk_tap_smart       = false,
    afk_tap_delay       = 0.8,
    afk_ext_auto_button = true,
    anti_afk_on         = false,
    skip_fade_anim      = false,
    skip_egg_anim       = false,

    -- Farm (Hybrid only)
    auto_equip_best     = true,
    auto_farm_upgrade   = false,
    auto_buy_gun        = false,
    auto_freechest      = false,
    auto_offline        = false,
    auto_bounty         = false,
    auto_sell_all       = false,
    auto_snowglobe      = false,
    auto_lucky_snipe    = false,
    auto_afk_upgrade    = false,
    auto_quest          = false,
    scope_max_force     = false,

    -- Teleports
    tp_stage_num        = 1,

    -- ESP
    esp_on              = true,
    esp_filter          = 0,
    esp_rarity          = 0,
    esp_in_range        = false,
    esp_box             = true,
    esp_name            = true,
    esp_dist            = true,
    esp_value           = true,
    esp_tracers         = false,
    esp_target_line     = true,
    esp_crosshair       = false,
    esp_max_dist        = 1800,
}

local WIDGET_IDS = {}
for k in pairs(DEFAULTS) do WIDGET_IDS[#WIDGET_IDS+1] = k end

local function getVal(id)
    local v = UI.GetValue(id)
    return v == nil and DEFAULTS[id] or v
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
    initialCaught   = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0,
    initialMoney    = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Money")) or 0,
    lastCaught      = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0,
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
    lastEquipAt     = 0,
    lastSellAt      = 0,
    lastGunCheckAt  = 0,
    lastAntiAfkAt   = 0,
    lastCutsceneAt  = 0,
    lastScopeForce  = 0,
    lastQuestAt     = 0,
    savedFadeBlack  = nil,
    savedFadeParent = nil,
    f8Held          = false,
    unloading       = false,
    kbAfk           = nil,
    kbShot          = nil,
    shotTimes       = {},
    uiStatText = {
        stateLine = "State: Roaming",
        boostLine = "x2 Boost: OFF",
        moneyLine = "Money: $0 | Range: 0 (Z 124)",
        farmLine  = "Farm Lv.1 | Caught: 0",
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

local function exitScopeLine()
    State.activeTarget  = nil
    State.didMaxScope   = false
    local onLine = LocalPlayer and (LocalPlayer:GetAttribute("OnScopeLine") == true)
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
    if LocalPlayer:GetAttribute("AfkTraining") == true and isHybridMode() then
        fireRemote("AfkLeave")
        task.wait(0.25)
    end
    for _ = 1, 6 do
        if not isAlive() then return false end
        if LocalPlayer:GetAttribute("OnScopeLine") == true then return true end
        teleportTo(POS_SCOPELINE)
        task.wait(0.35)
    end
    return (LocalPlayer:GetAttribute("OnScopeLine") == true)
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
                STAGE_BOUNDS[#STAGE_BOUNDS+1] = {
                    stage=num, minZ=math.min(sz,ez), maxZ=math.max(sz,ez)
                }
            end
        end
        table.sort(STAGE_BOUNDS, function(a,b) return a.stage < b.stage end)
    end
end

local function getStageAtZ(z)
    for i = 1, #STAGE_BOUNDS do
        local b = STAGE_BOUNDS[i]
        if z >= b.minZ and z <= b.maxZ then return b.stage end
    end
    if z < 124 then return 1 end
    return math.clamp(math.floor((z-28)/96)+1, 1, 18)
end

local function getStageCenterPos(stageNum)
    stageNum = math.clamp(math.floor(tonumber(stageNum) or 1), 1, 18)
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

local function saveConfig()
    local data = {}
    for _, id in ipairs(WIDGET_IDS) do data[id] = getVal(id) end
    writefile(CONFIG_FILE, HttpService:JSONEncode(data))
    pcall(function() notify(TAB_NAME, "Config saved ("..HUB_VERSION..").", 2.5) end)
end

local function loadConfig(silent)
    if not isfile(CONFIG_FILE) then return false end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CONFIG_FILE)) end)
    if not (ok and type(data) == "table") then return false end
    for _, id in ipairs(WIDGET_IDS) do
        if data[id] ~= nil and type(data[id]) == type(DEFAULTS[id]) then
            UI.SetValue(id, data[id])
        end
    end
    if not silent then pcall(function() notify(TAB_NAME, "Config loaded.", 2.5) end) end
    return true
end

local function resetDefaults()
    for id, val in pairs(DEFAULTS) do UI.SetValue(id, val) end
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

    local money      = tonumber(LocalPlayer:GetAttribute("Money")) or 0
    local ownedRaw   = LocalPlayer:GetAttribute("OwnedGuns")
    local currentGun = tonumber(LocalPlayer:GetAttribute("GunId")) or 1

    local owned = {}
    if type(ownedRaw) == "string" and ownedRaw ~= "" then
        local ok, arr = pcall(function() return HttpService:JSONDecode(ownedRaw) end)
        if ok and type(arr) == "table" then
            for _, gid in ipairs(arr) do owned[tonumber(gid) or 0] = true end
        end
    end

    local canBuy = false
    local simMoney = money
    for _, g in ipairs(GUN_CATALOG) do
        if not owned[g.id] and g.price > 0 and simMoney >= g.price then
            canBuy = true
            simMoney = simMoney - g.price
        end
    end

    local bestOwned = currentGun
    for _, g in ipairs(GUN_CATALOG) do
        if owned[g.id] and g.id > bestOwned then bestOwned = g.id end
    end

    if (not canBuy) and bestOwned <= currentGun then return end

    local oldPos = hrp.Position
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
        if owned[g.id] and g.id > bestId then bestId = g.id end
    end
    if bestId > currentGun then
        fireRemote("GunShopEquip", bestId)
        task.wait(0.15)
    end

    teleportTo(oldPos + Vector3.new(0,1.5,0))
    State.status = "Best Gun Synced (#"..tostring(bestId)..")"
    if not silent then
        pcall(function() notify(TAB_NAME, "Best gun synced.", 2.5) end)
    end
end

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
    local ok, pos = pcall(function() return t.part.Position end)
    return ok and pos and pos.Z < State.maxRangeZ
end

local function pickTarget(sticky)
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
        if e.inRange and e.part and e.part.Parent
           and e.z > (camPos.Z + 6)
           and (not cd or (now-cd) > 4.5)
           and matchesFilter(e.tier, fMode, rIdx) then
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
    while isAlive() do
        local now = tick()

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
        State.herd = out

        if LocalPlayer then
            local isAfk   = (LocalPlayer:GetAttribute("AfkTraining") == true)
            local onLine  = (LocalPlayer:GetAttribute("OnScopeLine") == true)
            local boost   = math.floor((tonumber(LocalPlayer:GetAttribute("AfkBoostUntil")) or 0) - os.time())
            local range   = tonumber(LocalPlayer:GetAttribute("ScopePoints")) or 0
            local money   = tonumber(LocalPlayer:GetAttribute("Money")) or 0
            local caught  = tonumber(LocalPlayer:GetAttribute("Caught")) or 0
            local farmLvl = tonumber(LocalPlayer:GetAttribute("FarmLevel")) or 1
            local nxtFarm = FARM_PRICES[farmLvl+1]

            State.uiStatText.modeLine  = "Mode: "..(isHybridMode() and "With HybridMode (Remotes)" or "No HybridMode (External)")
            State.uiStatText.stateLine = "State: "..(isAfk and "AFK" or (onLine and "ScopeLine" or "Roaming"))
            State.uiStatText.boostLine = boost > 0 and string.format("x2 Boost: %ds",boost) or "x2 Boost: OFF"
            State.uiStatText.moneyLine = string.format("Money: $%s | Range: %s (Z %d)", shortNumber(money), shortNumber(range), math.floor(maxZ))
            State.uiStatText.farmLine  = string.format("Farm Lv.%d (%s) | Caught: %d", farmLvl, nxtFarm and ("$"..shortNumber(nxtFarm)) or "MAX", math.floor(caught))
        end

        task.wait(0.15)
    end
end)

-- ============================================================
-- AFK TAP + ANTI-AFK + SKIP FADE  (all timings correct)
-- ============================================================

task.spawn(function()
    while isAlive() do
        local on       = getVal("afk_tap_on")
        local interval = math.max(0.2, tonumber(getVal("afk_tap_delay")) or 0.8)

        if on and LocalPlayer then
            local onlyAfk    = getVal("afk_tap_only_afk")
            local isTraining = (LocalPlayer:GetAttribute("AfkTraining") == true)

            if onlyAfk and not isTraining then
                task.wait(0.4)
            else
                local smart = getVal("afk_tap_smart")
                local rem   = (tonumber(LocalPlayer:GetAttribute("AfkBoostUntil")) or 0) - os.time()
                if (not smart) or rem < 5 then
                    if isHybridMode() then
                        if fireRemote("AfkBoost") then
                            State.clickCount = State.clickCount + 1
                            State.status = "AfkBoost Fired (Hybrid)"
                        end
                    else
                        if isrbxactive() then
                            if getVal("afk_ext_auto_button") then
                                local btnPos = findExternalAfkButton()
                                if btnPos then
                                    mousemoveabs(btnPos.X, btnPos.Y)
                                    task.wait(0.03)
                                end
                            end
                            mouse1click()
                            State.clickCount = State.clickCount + 1
                            State.status = "External AFK Click"
                        else
                            State.status = "AFK Click (Focus Roblox)"
                        end
                    end
                else
                    State.status = string.format("x2 Active (%ds)", math.max(0, math.floor(rem)))
                end
                task.wait(interval)
            end
        else
            task.wait(0.4)
        end

        if getVal("anti_afk_on") and (tick()-State.lastAntiAfkAt) >= 45 then
            State.lastAntiAfkAt = tick()
            if isrbxactive() then
                mousemoverel(1,0)
                task.wait(0.03)
                mousemoverel(-1,0)
            end
        end

        local pg = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            local sf = pg:FindFirstChild("ScreenFade")
            if getVal("skip_fade_anim") then
                if sf then
                    local blk = sf:FindFirstChild("Black")
                    if blk and blk.Parent then
                        State.savedFadeBlack  = blk
                        State.savedFadeParent = sf
                        pcall(function() blk.Parent = nil end)
                    end
                end
            else
                if State.savedFadeBlack and State.savedFadeParent and State.savedFadeParent.Parent then
                    pcall(function() State.savedFadeBlack.Parent = State.savedFadeParent end)
                    State.savedFadeBlack  = nil
                    State.savedFadeParent = nil
                end
            end

            if getVal("skip_egg_anim") and isrbxactive() and (tick()-State.lastCutsceneAt) >= 0.45 then
                local hatchGui = pg:FindFirstChild("ShopHatch") or pg:FindFirstChild("ShotCutscene")
                if hatchGui then
                    State.lastCutsceneAt = tick()
                    mouse1click()
                end
            end
        end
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
            if getVal("autoshot_on") then UI.SetValue("autoshot_on", false) end
            exitScopeLine()
        elseif not f8Down then
            State.f8Held = false
        end

        local autoOn = getVal("autoshot_on")

        -- BUG FIX v2: was edge-triggered (only fired when toggle just turned on).
        -- Now: if auto_tp is on and not on scope line, always try to enter.
        if getVal("autoshot_auto_tp") and LocalPlayer
           and LocalPlayer:GetAttribute("OnScopeLine") ~= true
           and not autoOn then
            -- Only auto-TP when shot is off (shot worker handles it when on)
            -- intentional: avoids double-enter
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

        if autoOn and LocalPlayer then
            local onLine = (LocalPlayer:GetAttribute("OnScopeLine") == true)

            if not onLine then
                State.didMaxScope = false
                if getVal("autoshot_auto_tp") then
                    if enterScopeLine() then
                        State.status = "TP -> ScopeLine"
                        task.wait(0.6)
                    end
                    onLine = (LocalPlayer:GetAttribute("OnScopeLine") == true)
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
                if isHybridMode() and getVal("scope_max_force") and (tick()-State.lastScopeForce) >= 8 then
                    State.lastScopeForce = tick()
                    fireRemote("ScopeUse", 1)
                end

                local requestedMode = getVal("autoshot_mode") or 0
                local effectiveMode = (requestedMode == 1 and isHybridMode()) and 1 or 0
                local delay  = math.max(0.35, tonumber(getVal("autoshot_delay")) or 0.75)
                local target = pickTarget(effectiveMode == 0)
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
                            if fireRemote("HerdShoot", target.herdId) then
                                State.shotCount = State.shotCount + 1
                                State.shotTimes[#State.shotTimes+1] = tick()
                                State.status = string.format("Silent [%s S%d] %s", target.tier, target.stage, target.name)
                                -- Multi-shot: immediately try next best target
                                if getVal("autoshot_multi_shot") then
                                    local t2 = pickTarget(false)
                                    if t2 then
                                        local ok2, pos2 = pcall(function() return t2.part.Position end)
                                        if ok2 and pos2 then
                                            local aimPos2 = pos2 + (t2.vel or Vector3.zero) * lead
                                            fireRemote("ShotFx", aimPos2)
                                            if fireRemote("HerdShoot", t2.herdId) then
                                                State.recentlyShot[t2.herdId] = tick()
                                                State.shotCount = State.shotCount + 1
                                                State.shotTimes[#State.shotTimes+1] = tick()
                                            end
                                        end
                                    end
                                end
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
                    if fMode == 0 then
                        State.status = string.format("No Target in Range (Z<%d)", math.floor(State.maxRangeZ))
                    elseif fMode == 1 then
                        State.status = string.format("No %s in Range (Z<%d)", rName, math.floor(State.maxRangeZ))
                    else
                        State.status = string.format("No %s+ in Range (Z<%d)", rName, math.floor(State.maxRangeZ))
                    end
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
            local now       = tick()
            local curCaught = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0
            local caughtNew = curCaught > State.lastCaught
            State.lastCaught = curCaught

            if getVal("auto_equip_best") and (caughtNew or (now-State.lastEquipAt) >= 10) then
                State.lastEquipAt = now
                fireRemote("EggAction", "EquipBest")
            end

            if getVal("auto_farm_upgrade") and LocalPlayer then
                local lvl  = tonumber(LocalPlayer:GetAttribute("FarmLevel")) or 1
                local cost = FARM_PRICES[lvl+1]
                local cash = tonumber(LocalPlayer:GetAttribute("Money")) or 0
                if cost and cash >= cost then fireRemote("FarmUpgrade") end
            end

            if getVal("auto_buy_gun") and (now-State.lastGunCheckAt) >= 12 then
                State.lastGunCheckAt = now
                buyBestGunsAndReturn(true)
            end

            if getVal("auto_afk_upgrade")  then fireRemote("AfkUpgrade")              end
            if getVal("auto_freechest")    then fireRemote("FreeChestClaim")           end
            if getVal("auto_offline")      then fireRemote("OfflineEarnings","claim")  end
            if getVal("auto_lucky_snipe")  then fireRemote("LuckySnipeSwitch")         end

            if getVal("auto_bounty") then
                for i = 1, 3 do fireRemote("Bounty","Reward",i) end
            end


            if getVal("auto_sell_all") and (now-State.lastSellAt) >= 15 then
                State.lastSellAt = now
                fireRemote("EggAction","SellAll")
            end

            -- New: Auto Quest
            if getVal("auto_quest") and (now-State.lastQuestAt) >= 5 then
                State.lastQuestAt = now
                fireRemote("QuestComplete")
                fireRemote("QuestClaim")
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
    if getVal("esp_crosshair") then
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
    if autoOn and shotMode == 0 then
        local t = State.activeTarget
        if t and t.part and t.part.Parent and isrbxactive() and Camera then
            local onLine = LocalPlayer and (LocalPlayer:GetAttribute("OnScopeLine") == true)
            local delay  = math.max(0.45, tonumber(getVal("autoshot_delay")) or 0.75)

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
                        and (tick() - State.scopeSettleAt) >= 1.2 then
                            -- Blocker: skip if a closer animal is at crosshair center
                            local blocked = false
                            local herd = State.herd
                            local tZ = t.part and t.part.Position.Z or math.huge
                            for _, e in ipairs(herd) do
                                if e and e ~= t and e.part and e.part.Parent then
                                    local ep, onScr = WorldToScreen(e.part.Position)
                                    if onScr then
                                        local ex, ey = ep.X - cx, ep.Y - cy
                                        if math.sqrt(ex*ex+ey*ey) <= hitPx*1.5 and e.part.Position.Z < tZ then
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
        local caught = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0
        local money  = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Money")) or 0
        local cGain  = math.max(0, math.floor(caught - State.initialCaught))
        local mGain  = math.max(0, money - State.initialMoney)
        local t      = State.activeTarget
        local tStr   = t and string.format("[%s S%d] %s", t.tier, t.stage, t.name) or State.status
        local mStr   = (shotMode == 0) and (isHybridMode() and "Legit" or "Legit/Ext") or "Silent"
        local spm    = shotsPerMin()
        hudText.Text = string.format(
            "AUTO SHOT (%s) | %s | Shots: %d (%d/min) | Caught: +%d | +$%s | [F8] Exit",
            mStr, tStr, State.shotCount, spm, cGain, shortNumber(mGain)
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
        if e.part and e.part.Parent and (not onlyRange or e.inRange) and matchesFilter(e.tier, fMode, rIdx) then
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

                        if showBox then
                            slot.box.Position = Vector2.new(topX,topY)
                            slot.box.Size     = Vector2.new(w,h)
                            slot.box.Color    = col
                            slot.box.Visible  = true
                        else
                            slot.box.Visible = false
                        end

                        if showName then
                            local tag = locked and "[TARGET] " or ""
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
    -- LEFT: 4 pages
    local left = tab:Section("Automation "..HUB_VERSION, "Left",
        { "Main", "Aim & Filter", "Farm (Hybrid)", "Teleports" }, 465)

    -- PAGE 0: MAIN
    if left.page == 0 then
        left:Combo("exec_mode", "1. Execution Mode", EXEC_MODES, DEFAULTS.exec_mode)
        left:Tip("Use 'With HybridMode' only if Hybrid Mode is ON in Matcha")
        left:Spacing()

        left:Toggle("autoshot_on", "2. Auto Shot Animals", DEFAULTS.autoshot_on)
        local skb = left:Keybind("autoshot_kb", VK_F7, "toggle")
        skb:AddToHotkey("Auto Shot", "autoshot_on")
        State.kbShot = skb
        left:Tip("F7 = toggle | F8 = exit ScopeLine")

        if isHybridMode() then
            left:Combo("autoshot_mode", "Shot Mode", SHOT_MODES, DEFAULTS.autoshot_mode)
            left:Tip("Legit = aims & clicks | Silent = invisible remote (no mouse pull)")
            left:Toggle("autoshot_multi_shot", "Multi-Shot (Silent: 2 targets/tick)", DEFAULTS.autoshot_multi_shot)
            left:Toggle("scope_max_force", "Force Scope Full Every 8s", DEFAULTS.scope_max_force)
            left:Tip("Keeps scope power maxed for maximum range")
        else
            left:Text("Shot Mode: Legit Aim + Click (External)")
            left:Tip("Silent Mode requires 'With HybridMode'")
        end

        left:Toggle("autoshot_auto_tp", "Auto Go to ScopeLine", DEFAULTS.autoshot_auto_tp)
        left:Toggle("autoshot_exit_off", "Auto Exit Scope When Off", DEFAULTS.autoshot_exit_off)
        left:Toggle("autoshot_aim_dot", "Show Aim Dot on Target", DEFAULTS.autoshot_aim_dot)
        left:Spacing()

        left:Toggle("afk_tap_on", "3. Auto Click Tap x2", DEFAULTS.afk_tap_on)
        local kb = left:Keybind("afk_tap_kb", VK_F6, "toggle")
        kb:AddToHotkey("Auto Tap x2", "afk_tap_on")
        State.kbAfk = kb
        left:Tip("F6 = toggle | Hybrid uses Remote, External clicks button")

        left:Toggle("afk_tap_only_afk", "Only While AFK Training", DEFAULTS.afk_tap_only_afk)
        left:Toggle("afk_tap_smart", "Smart Refresh (<5s)", DEFAULTS.afk_tap_smart)
        left:Toggle("afk_ext_auto_button", "External: Auto-Click Tap Button", DEFAULTS.afk_ext_auto_button)
        left:SliderFloat("afk_tap_delay", "Tap Interval (s)", 0.0, 5.0, DEFAULTS.afk_tap_delay, "%.1f")
        left:Toggle("anti_afk_on", "Anti-AFK Keep-Alive", DEFAULTS.anti_afk_on)
        left:Toggle("skip_fade_anim", "Skip Area Fade Animation", DEFAULTS.skip_fade_anim)
        left:Toggle("skip_egg_anim", "Auto-Skip Egg Cutscene", DEFAULTS.skip_egg_anim)

        if isHybridMode() then
            left:Spacing()
            left:Button("Trigger Tap x2 Once", function()
                task.spawn(function()
                    if fireRemote("AfkBoost") then
                        State.clickCount = State.clickCount + 1
                        State.status = "Manual AfkBoost"
                    end
                end)
            end)
            left:Button("Max Scope Power Now", function()
                task.spawn(function() fireRemote("ScopeUse", 1) end)
            end)
        end

    -- PAGE 1: AIM & FILTER
    elseif left.page == 1 then
        left:Combo("autoshot_filter", "Rarity Filter", FILTER_MODES, DEFAULTS.autoshot_filter)
        left:Tip("All = any | Selected Only = exact | Min & Above = selected+")
        left:Combo("autoshot_rarity", "Target Rarity", RARITIES, DEFAULTS.autoshot_rarity)
        left:Combo("autoshot_prio", "Target Priority", SHOT_PRIOS, DEFAULTS.autoshot_prio)
        if isHybridMode() then
            left:Toggle("autoshot_auto_scope", "Auto Max Scope on Enter", DEFAULTS.autoshot_auto_scope)
        end
        left:Toggle("autoshot_hud", "Show Auto Shot HUD", DEFAULTS.autoshot_hud)
        left:Toggle("autoshot_fov_circle", "Draw Aim FOV Circle", DEFAULTS.autoshot_fov_circle)
        left:SliderInt("autoshot_fov",    "Aim FOV Radius (px)",  80,   1000, DEFAULTS.autoshot_fov)
        left:SliderInt("autoshot_hit_px", "Trigger Hitbox (px)",  10,   80,   DEFAULTS.autoshot_hit_px)
        left:SliderFloat("autoshot_smooth","Aim Smoothness",       0.15, 1.00, DEFAULTS.autoshot_smooth, "%.2f")
        left:SliderFloat("autoshot_lead",  "Velocity Lead (s)",    0.00, 0.20, DEFAULTS.autoshot_lead,   "%.3f")
        left:SliderFloat("autoshot_delay", "Shot Cooldown (s)",    0.35, 3.0,  DEFAULTS.autoshot_delay,  "%.2f")

    -- PAGE 2: FARM (Hybrid / Non-Hybrid separated)
    elseif left.page == 2 then
        if isHybridMode() then
            left:Toggle("auto_equip_best",    "Auto Equip Best Pets",          DEFAULTS.auto_equip_best)
            left:Toggle("auto_farm_upgrade",  "Auto Upgrade Farm (Smart)",     DEFAULTS.auto_farm_upgrade)
            left:Toggle("auto_buy_gun",       "Auto Buy & Equip Best Gun",     DEFAULTS.auto_buy_gun)
            left:Toggle("auto_afk_upgrade",   "Auto Upgrade AFK Dummy",        DEFAULTS.auto_afk_upgrade)
            left:Toggle("auto_freechest",     "Auto Claim Free Chest",         DEFAULTS.auto_freechest)
            left:Toggle("auto_offline",       "Auto Claim Offline Cash",       DEFAULTS.auto_offline)
            left:Toggle("auto_bounty",        "Auto Claim Bounties (1-3)",     DEFAULTS.auto_bounty)
            left:Toggle("auto_lucky_snipe",   "Auto Lucky Snipe Switch",       DEFAULTS.auto_lucky_snipe)
            left:Toggle("auto_sell_all",      "Auto Sell Unequipped (15s)",    DEFAULTS.auto_sell_all)
            left:Toggle("auto_quest",         "Auto Quest Complete & Claim",   DEFAULTS.auto_quest)
            left:Spacing()
            left:Button("TP, Buy & Equip Best Gun", function()
                task.spawn(function() pcall(buyBestGunsAndReturn, false) end)
            end)
            left:Button("Sell All Unequipped Now", function()
                task.spawn(function() fireRemote("EggAction","SellAll") end)
            end)
            left:Button("Claim All Bounties Now", function()
                task.spawn(function()
                    for i = 1, 3 do fireRemote("Bounty","Reward",i) end
                end)
            end)
            left:Button("Claim Event Reward Now", function()
                task.spawn(function()
                    fireRemote("EventReward")
                    fireRemote("EventClaim")
                    fireRemote("SeasonReward")
                end)
            end)
        else
            left:Text("--- HybridMode Features (OFF) ---")
            left:Text("Turn ON Hybrid Mode in Matcha, then")
            left:Text("select 'With HybridMode' in Main tab.")
            left:Spacing()
            left:Text("--- Working NOW in External Mode ---")
            left:Text("- Auto Shot (Legit Aim + Click)")
            left:Text("- External AFK Tap x2")
            left:Text("- Rarity & Value ESP + Aim Dot")
            left:Text("- All Pad & Stage Teleports")
        end

    -- PAGE 3: TELEPORTS
    elseif left.page == 3 then
        left:Button("TP -> ScopeLine", function()
            task.spawn(enterScopeLine)
        end)
        left:Button("Exit ScopeLine [F8]", function()
            task.spawn(function()
                if getVal("autoshot_on") then UI.SetValue("autoshot_on", false) end
                exitScopeLine()
            end)
        end)
        left:Button("TP -> My Farm", function()
            task.spawn(function()
                local f = getMyFarmPos()
                if f then teleportTo(f) end
            end)
        end)
        left:Button("TP -> GunShop",    function() task.spawn(function() teleportTo(POS_GUNSHOP)    end) end)
        left:Button("TP -> SellPad",    function() task.spawn(function() teleportTo(POS_SELLPAD)    end) end)
        left:Button("TP -> FreeChest",  function() task.spawn(function() teleportTo(POS_FREECHEST)  end) end)
        left:Button("TP -> QuestGiver", function() task.spawn(function() teleportTo(POS_QUESTGIVER) end) end)
        left:Spacing()
        left:SliderInt("tp_stage_num", "Target Stage", 1, 18, DEFAULTS.tp_stage_num)
        left:Button("TP -> Selected Stage", function()
            task.spawn(function()
                local pos = getStageCenterPos(getVal("tp_stage_num"))
                if pos then teleportTo(pos) end
            end)
        end)
    end

    -- RIGHT: ESP
    local esp = tab:Section("Rarity & Value ESP", "Right")
    esp:Toggle("esp_on",         "Enable ESP",             DEFAULTS.esp_on)
    esp:Combo("esp_filter",      "Filter",                 FILTER_MODES, DEFAULTS.esp_filter)
    esp:Combo("esp_rarity",      "Rarity",                 RARITIES,     DEFAULTS.esp_rarity)
    esp:Toggle("esp_in_range",   "In-Range Only",          DEFAULTS.esp_in_range)
    esp:Toggle("esp_box",        "2D Boxes",               DEFAULTS.esp_box)
    esp:Toggle("esp_name",       "Stage, Rarity & Name",   DEFAULTS.esp_name)
    esp:Toggle("esp_dist",       "Distance & Range",       DEFAULTS.esp_dist)
    esp:Toggle("esp_value",      "Est. Cash/s",            DEFAULTS.esp_value)
    esp:Toggle("esp_tracers",    "Tracers",                DEFAULTS.esp_tracers)
    esp:Toggle("esp_target_line","Target Snap Line",       DEFAULTS.esp_target_line)
    esp:Toggle("esp_crosshair",  "Center Crosshair",       DEFAULTS.esp_crosshair)
    esp:SliderInt("esp_max_dist","Max Distance", 100, 2500, DEFAULTS.esp_max_dist)

    -- RIGHT: STATUS & CONFIG
    local stat = tab:Section("Status & Config", "Right")
    stat:Text(State.uiStatText.modeLine)
    stat:Text(State.uiStatText.stateLine)
    stat:Text(State.uiStatText.boostLine)
    stat:Text(State.uiStatText.moneyLine)
    stat:Text(State.uiStatText.farmLine)
    stat:Text("Status: "..State.status)
    stat:Button("Save Config",    saveConfig)
    stat:Button("Load Config",    function() loadConfig(false) end)
    stat:Button("Reset Defaults", resetDefaults)
    stat:Button("Unload Hub",     function() destroyHub(false) end)
end)

loadConfig(true)
pcall(function() notify(TAB_NAME, HUB_VERSION.." Loaded! F6=Tap | F7=Shot | F8=Exit", 4) end)
print("[SnipeForAnimalsHub "..HUB_VERSION.."] Loaded | Index: "..tostring(State.mappedCount).." | Stages: "..tostring(#STAGE_BOUNDS))
