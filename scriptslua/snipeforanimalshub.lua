-- C:/Users/Termux/SnipeForAnimalsHub_Matcha.lua
--[[
    ===================================================================
    SNIPE FOR ANIMALS HUB — MATCHA NATIVE LUAVM (V3.2)
    ===================================================================
    Game: Snipe For Animals (PlaceId: 134649509355224)
    Runtime: Matcha External LuaVM (Luau)

    Fixes in V3.2:
    - Exact In-Game Rarities: Reads live rarities directly from
      PlayerGui.AnimalIndex at startup (fixing Creatures.Data tags
      like Pilot/V2/etc. so Rarity ESP & Auto Shot match 100%).
    - Fixed Legit Aim + Click: Screen-space proportional mousemoverel
      when on-screen + full 3D angle tracking when off-screen (no
      wrong FOV suppression), with 22px click window on Hitbox.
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
-- IN-GAME RARITIES (MATCHING Shared.Eggs.TierOrder + AnimalIndex GUI)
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

-- Fallback map for Mystery/Event creatures; overwritten by live AnimalIndex GUI
local CREATURE_TIER = {
    ["WizardOwl"]="Mystery",["PumpkinPig"]="Mystery",["ZombieCow"]="Mystery",
    ["BeehiveBear"]="Mystery",["OstrichRider"]="Mystery",["Shaman"]="Mystery",
    ["Flytrap"]="Mystery",["SkeletonExplorer"]="Mystery",["Genie"]="Mystery",
    ["Sphinx"]="Mystery",["IceGolem"]="Mystery",["Viking"]="Mystery",
    ["FrogPrince"]="Mystery",["PirateCrab"]="Mystery",["Witch"]="Mystery",
    ["Mermaid"]="Mystery",["DiverSquid"]="Mystery",["SkeletonShark"]="Mystery",
    ["Caveman"]="Mystery",["FossilRex"]="Mystery",["JellyDragon"]="Mystery",
    ["GumballMachine"]="Mystery",["CannonElephant"]="Mystery",["FortuneTeller"]="Mystery",
    ["Reaper"]="Mystery",["Vampire"]="Mystery",["ObsidianGolem"]="Mystery",
    ["VolcanoTurtle"]="Mystery",["Oni"]="Mystery",["Ninja"]="Mystery",
    ["Gargoyle"]="Mystery",["Wizard"]="Mystery",["Atlas"]="Mystery",
    ["Medusa"]="Mystery",["HologramDragon"]="Mystery",["SpiderTank"]="Mystery",
    ["CrystalGiant"]="Mystery",["Mimic"]="Mystery",["TimeKeeper"]="Mystery",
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
                if p and p.Name and p.Name ~= "" then
                    CREATURE_TIER[p.Name] = txt
                    count = count + 1
                end
            end
        end
    end
    return count
end

local mappedCount = loadLiveRaritiesFromIndex()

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
}

local SHOT_MODES        = { "Legit Aim + Click (Shows Catch)", "Silent Remote + ShotFx (Fast)" }
local FILTER_MODES_SHOT = { "Selected Rarity Only", "Min Rarity & Above" }
local FILTER_MODES_ESP  = { "All Rarities", "Selected Rarity Only", "Min Rarity & Above" }

-----------------------------------------------------------------------
-- CACHED REFERENCES & HELPERS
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

local function getHRP()
    local char = LocalPlayer and LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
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

local function matchesFilter(tier, filterModeIdx, selectedIdx, includeAllOption)
    local targetTier = RARITY_LIST[(selectedIdx or 0) + 1] or "Common"
    local targetRank = RARITY_RANK[targetTier] or 1
    local tierRank   = RARITY_RANK[tier] or 1

    if includeAllOption then
        if filterModeIdx == 0 then return true end
        if filterModeIdx == 1 then return tier == targetTier end
        return tierRank >= targetRank
    else
        if filterModeIdx == 0 then return tier == targetTier end
        return tierRank >= targetRank
    end
end

local clickCount    = 0
local shotCount     = 0
local initialCaught = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0
local lastStatus    = "Idle"
local herdTargets   = {}
local recentlyShot  = {} -- [herdId] = timestamp
local activeTarget  = nil

local WIDGET_IDS = {
    "afk_tap_on", "afk_tap_only_afk", "afk_tap_smart", "afk_tap_delay",
    "autoshot_on", "autoshot_mode", "autoshot_filter", "autoshot_rarity",
    "autoshot_prio_high", "autoshot_smooth", "autoshot_delay", "autoshot_auto_tp",
    "autoshot_hud",
    "auto_freechest", "auto_offline", "auto_bounty", "auto_sell_all",
    "esp_on", "esp_filter", "esp_rarity", "esp_in_range",
    "esp_box", "esp_name", "esp_dist", "esp_tracers", "esp_max_dist",
}

-----------------------------------------------------------------------
-- CONFIG MANAGER
-----------------------------------------------------------------------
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
-- COLLECTOR LOOP (0.2s — HERDVIEW ANIMALS)
-----------------------------------------------------------------------
task.spawn(function()
    while isAlive() do
        if mappedCount == 0 then
            mappedCount = loadLiveRaritiesFromIndex()
        end

        local out = {}
        local hv = workspace:FindFirstChild("HerdView")
        local maxZ = getMaxRangeZ()
        local now = tick()

        for hid, ts in pairs(recentlyShot) do
            if (now - ts) > 4.0 then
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
                            local tier = CREATURE_TIER[model.Name] or "Common"
                            local rank = RARITY_RANK[tier] or 1
                            out[#out + 1] = {
                                herdId  = hid,
                                name    = model.Name,
                                tier    = tier,
                                rank    = rank,
                                color   = RARITY_COLORS[tier] or Color3.fromRGB(220, 220, 220),
                                part    = part,
                                z       = pos.Z,
                                inRange = (pos.Z < maxZ),
                            }
                        end
                    end
                end
            end
        end

        herdTargets = out
        task.wait(0.2)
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
-- TARGET SELECTOR FOR AUTO SHOT
-----------------------------------------------------------------------
local function pickBestTarget()
    local fMode    = UI.GetValue("autoshot_filter") or 1
    local rIdx     = UI.GetValue("autoshot_rarity") or 0
    local prioHigh = UI.GetValue("autoshot_prio_high")
    local now      = tick()

    local best = nil
    local list = table.clone(herdTargets)
    for _, entry in ipairs(list) do
        if entry.inRange and entry.part and entry.part.Parent then
            local cd = recentlyShot[entry.herdId]
            if (not cd or (now - cd) > 4.0) and matchesFilter(entry.tier, fMode, rIdx, false) then
                if not best then
                    best = entry
                elseif prioHigh and entry.rank > best.rank then
                    best = entry
                elseif (not prioHigh or entry.rank == best.rank) and entry.z < best.z then
                    best = entry
                end
            end
        end
    end
    return best
end

-----------------------------------------------------------------------
-- WORKER 2: AUTO SHOT MANAGER (TARGET PICKER + REMOTE MODE)
-----------------------------------------------------------------------
local lastClickAt = 0

task.spawn(function()
    while isAlive() do
        if UI.GetValue("autoshot_on") and LocalPlayer then
            local onLine = (LocalPlayer:GetAttribute("OnScopeLine") == true)
            local inAfk  = (LocalPlayer:GetAttribute("AfkTraining") == true)

            if not onLine and UI.GetValue("autoshot_auto_tp") then
                if inAfk then
                    fireSafe("AfkLeave")
                    task.wait(0.5)
                end
                local hrp = getHRP()
                if hrp then
                    pcall(function() hrp.CFrame = CFrame.new(0, 4, 24) end)
                    lastStatus = "TP -> ScopeLine"
                    task.wait(0.8)
                end
                onLine = (LocalPlayer:GetAttribute("OnScopeLine") == true)
            end

            if onLine then
                local mode  = UI.GetValue("autoshot_mode") or 0
                local delay = tonumber(UI.GetValue("autoshot_delay")) or 0.9
                if delay < 0.35 then delay = 0.35 end

                local target = pickBestTarget()
                activeTarget = target

                if target then
                    if mode == 1 then
                        local ok, pos = pcall(function() return target.part.Position end)
                        if ok and pos then
                            fireSafe("ShotFx", pos)
                            if fireSafe("HerdShoot", target.herdId) then
                                recentlyShot[target.herdId] = tick()
                                shotCount = shotCount + 1
                                lastStatus = "Shot [" .. target.tier .. "] " .. target.name
                            end
                        end
                        task.wait(delay)
                    else
                        task.wait(0.12)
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
-- WORKER 3: SAFE AUTO ECONOMY (NO SPAM TOASTS)
-----------------------------------------------------------------------
local lastSellAt = 0

local function buyBestAffordableGunOnce()
    if not LocalPlayer then return end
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

    local bestOwned = currentGun
    for _, g in ipairs(GUN_CATALOG) do
        if ownedSet[g.id] and g.id > bestOwned then
            bestOwned = g.id
        elseif not ownedSet[g.id] and money >= g.price and g.price > 0 then
            fireSafe("GunShopBuy", g.id)
            task.wait(0.15)
            fireSafe("GunShopEquip", g.id)
            return
        end
    end

    if bestOwned > currentGun then
        fireSafe("GunShopEquip", bestOwned)
    end
end

task.spawn(function()
    while isAlive() do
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
        if UI.GetValue("auto_sell_all") and (tick() - lastSellAt) >= 12 then
            lastSellAt = tick()
            fireSafe("EggAction", "SellAll")
        end
        task.wait(4.0)
    end
end)

-----------------------------------------------------------------------
-- DRAWING POOL, AUTO SHOT HUD & RENDERER
-----------------------------------------------------------------------
local MAX_HERD_POOL = 45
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

    -- 1. LEGIT AIM + CLICK (Mode 0)
    local autoShotOn = UI.GetValue("autoshot_on")
    local shotMode   = UI.GetValue("autoshot_mode") or 0

    if autoShotOn and shotMode == 0 then
        local t = activeTarget
        if t and t.part and t.part.Parent and isrbxactive() and Camera then
            local onLine = LocalPlayer and (LocalPlayer:GetAttribute("OnScopeLine") == true)
            if onLine then
                local pos = t.part.Position
                local sPos, onScreen = WorldToScreen(pos)
                local delay = tonumber(UI.GetValue("autoshot_delay")) or 0.9
                if delay < 0.5 then delay = 0.5 end
                local smooth = tonumber(UI.GetValue("autoshot_smooth")) or 0.65

                if onScreen then
                    local dx = sPos.X - cx
                    local dy = sPos.Y - cy
                    local distPx = math.sqrt(dx * dx + dy * dy)
                    if distPx <= 22 then
                        if (tick() - lastClickAt) >= delay then
                            lastClickAt = tick()
                            recentlyShot[t.herdId] = tick()
                            shotCount = shotCount + 1
                            lastStatus = "Aim Shot [" .. t.tier .. "] " .. t.name
                            mouse1click()
                        end
                    else
                        local mx = math.clamp(dx * smooth, -120, 120)
                        local my = math.clamp(dy * smooth, -120, 120)
                        if math.abs(mx) >= 1 or math.abs(my) >= 1 then
                            mousemoverel(mx, my)
                        end
                    end
                else
                    local camCF = Camera.CFrame
                    local localDir = camCF:PointToObjectSpace(pos)
                    local yawErr   = math.atan2(localDir.X, -localDir.Z)
                    local horiz    = math.sqrt(localDir.X * localDir.X + localDir.Z * localDir.Z)
                    local pitchErr = math.atan2(localDir.Y, math.max(horiz, 0.001))

                    local mx = math.clamp(yawErr * 900 * smooth, -120, 120)
                    local my = math.clamp(-pitchErr * 900 * smooth, -120, 120)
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
        local gained = math.max(0, math.floor(curCaught - initialCaught))
        local tStr = activeTarget and ("[" .. activeTarget.tier .. "] " .. activeTarget.name) or "None"
        local mStr = (shotMode == 0) and "Legit Aim" or "Silent Remote"
        autoShotHud.Text = string.format(
            "AUTO SHOT: ON (%s) | Target: %s | Shots: %d | Caught: +%d",
            mStr, tStr, shotCount, gained
        )
        autoShotHud.Visible = true
    else
        autoShotHud.Visible = false
    end

    -- 3. RARITY ESP RENDERING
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
            if (not inRangeOn or e.inRange) and matchesFilter(e.tier, fMode, rIdx, true) then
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
                            slot.nameTag.Text = prefix .. "[" .. e.tier .. "] " .. e.name
                            slot.nameTag.Position = Vector2.new(sPos.X, topY - 15)
                            slot.nameTag.Color = col
                            slot.nameTag.Visible = true
                        else
                            slot.nameTag.Visible = false
                        end

                        if drawDist then
                            local tag = e.inRange and "IN RANGE" or "OUT"
                            slot.subTag.Text = string.format("%dm | %s", math.floor(dist), tag)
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
    local leftSec = tab:Section("Automation", "Left", {"AFK & Tap", "Auto Shot", "Farm & Shop"}, 420)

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
        leftSec:Button("TP to ScopeLine (Hunt)", function()
            task.spawn(function()
                if LocalPlayer and LocalPlayer:GetAttribute("AfkTraining") == true then
                    fireSafe("AfkLeave")
                    task.wait(0.5)
                end
                local hrp = getHRP()
                if hrp then pcall(function() hrp.CFrame = CFrame.new(0, 4, 24) end) end
            end)
        end)
        leftSec:Button("Max Scope Power (100%)", function()
            task.spawn(function() fireSafe("ScopeUse", 1) end)
        end)

    elseif leftSec.page == 1 then
        leftSec:Text("--- Auto Shot ---")
        leftSec:Toggle("autoshot_on", "Auto Shot Animals", false)
        local skb = leftSec:Keybind("autoshot_kb", 0x76, "toggle") -- F7
        skb:AddToHotkey("Auto Shot", "autoshot_on")
        leftSec:Tip("Legit Aim+Click move a mira 3D; Silent Remote atira direto")

        leftSec:Combo("autoshot_mode", "Shot Mode", SHOT_MODES, 0)
        leftSec:Combo("autoshot_filter", "Filter Mode", FILTER_MODES_SHOT, 1)
        leftSec:Combo("autoshot_rarity", "Target Rarity", RARITY_LIST, 0)
        leftSec:Toggle("autoshot_prio_high", "Prioritize Highest Rarity", true)
        leftSec:Toggle("autoshot_auto_tp", "Auto TP to ScopeLine", false)
        leftSec:Toggle("autoshot_hud", "Show Auto Shot HUD", true)
        leftSec:SliderFloat("autoshot_smooth", "Aim Smoothness", 0.20, 1.00, 0.65, "%.2f")
        leftSec:SliderFloat("autoshot_delay", "Shot Cooldown (s)", 0.35, 3.0, 0.90, "%.2f")

    elseif leftSec.page == 2 then
        leftSec:Text("--- Auto Farm & Economy (No Spam) ---")
        leftSec:Toggle("auto_freechest", "Auto Claim Free Chest", false)
        leftSec:Toggle("auto_offline", "Auto Claim Offline Cash", false)
        leftSec:Toggle("auto_bounty", "Auto Claim Bounties", false)
        leftSec:Toggle("auto_sell_all", "Auto Sell Unequipped (12s)", false)
        leftSec:Tip("Vende animais nao equipados/nao favoritados no inventario")

        leftSec:Spacing()
        leftSec:Button("Upgrade Farm Once", function()
            task.spawn(function() fireSafe("FarmUpgrade") end)
        end)
        leftSec:Button("Buy & Equip Best Gun (At Shop)", function()
            task.spawn(buyBestAffordableGunOnce)
        end)
        leftSec:Button("Sell All Unequipped Now", function()
            task.spawn(function()
                fireSafe("EggAction", "SellAll")
                pcall(function() notify(TAB_NAME, "SellAll enviado!", 3) end)
            end)
        end)
        leftSec:Button("Claim Chest, Offline & Bounties", function()
            task.spawn(function()
                fireSafe("FreeChestClaim")
                fireSafe("OfflineEarnings", "claim")
                for i = 1, 3 do fireSafe("Bounty", "Reward", i) end
                pcall(function() notify(TAB_NAME, "Claims enviados!", 3) end)
            end)
        end)
    end

    -- ================= RIGHT COLUMN: RARITY ESP & STATUS =================
    local espSec = tab:Section("Rarity ESP", "Right")
    espSec:Toggle("esp_on", "Enable Rarity ESP", true)
    espSec:Combo("esp_filter", "ESP Filter", FILTER_MODES_ESP, 2)
    espSec:Combo("esp_rarity", "ESP Rarity", RARITY_LIST, 0)
    espSec:Toggle("esp_in_range", "In-Range Only (Shootable)", false)
    espSec:Toggle("esp_box", "2D Boxes", true)
    espSec:Toggle("esp_name", "Name & Rarity", true)
    espSec:Toggle("esp_dist", "Distance & Range Status", true)
    espSec:Toggle("esp_tracers", "Tracers", false)
    espSec:SliderInt("esp_max_dist", "Max ESP Distance", 100, 2500, 1800)

    local statSec = tab:Section("Status & Config", "Right")
    local isTraining = LocalPlayer and (LocalPlayer:GetAttribute("AfkTraining") == true)
    local onLine     = LocalPlayer and (LocalPlayer:GetAttribute("OnScopeLine") == true)
    local boostUntil = LocalPlayer and tonumber(LocalPlayer:GetAttribute("AfkBoostUntil")) or 0
    local boostRem   = math.floor(boostUntil - os.time())
    local scopePts   = LocalPlayer and tonumber(LocalPlayer:GetAttribute("ScopePoints")) or 0
    local caught     = LocalPlayer and tonumber(LocalPlayer:GetAttribute("Caught")) or 0

    statSec:Text("State: " .. (isTraining and "AFK" or (onLine and "ScopeLine" or "Roaming")))
    statSec:Text(boostRem > 0 and string.format("x2 Boost: ACTIVE (%ds)", boostRem) or "x2 Boost: OFF")
    statSec:Text(string.format("Range: %d | MaxZ: %d", math.floor(scopePts), math.floor(getMaxRangeZ())))
    statSec:Text(string.format("Caught: %d | Index: %d | Shots: %d", math.floor(caught), mappedCount, shotCount))
    statSec:Text("Status: " .. lastStatus)

    statSec:Button("Save Config", function() saveConfig() end)
    statSec:Button("Load Config", function() loadConfig() end)
    statSec:Button("Unload Hub", function() destroyHub(false) end)
end)

pcall(function() notify(TAB_NAME, "V3.2 carregado! Index: " .. tostring(mappedCount), 4) end)
print("[SnipeForAnimalsHub V3.2] Loaded! Mapped rarities: " .. tostring(mappedCount))
