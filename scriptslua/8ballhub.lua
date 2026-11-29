if _G.INF_LINE_CONN then
    pcall(function() _G.INF_LINE_CONN:Disconnect() end)
    _G.INF_LINE_CONN = nil
end
if _G.INF_LINE_CLEANUP then
    pcall(_G.INF_LINE_CLEANUP)
    _G.INF_LINE_CLEANUP = nil
end
pcall(function() UI.RemoveTab("Linha Infinita") end)
pcall(function() UI.RemoveTab("8ball hub") end)

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer and LocalPlayer:GetMouse()
local CFG_FILE = "8ball_hub_cfg.json"

local DEFAULT_HALF_L = 8.0
local DEFAULT_HALF_W = 4.0
local PHYS_BALL_R = 0.18
local CORNER_POCKET_R = 0.34
local SIDE_POCKET_R = 0.37
local MAX_RAY_DIST = 40.0
local STUDS_PER_INCH = 0.16
local ROLL_COEFF = 0.0560

local POWER_ANCHORS = {
    { 0.04, 15 },
    { 0.10, 27 },
    { 0.30, 60 },
    { 0.50, 100 },
    { 0.75, 180 },
    { 1.00, 440 },
}

local function speedToPowerPct(speed)
    if speed <= POWER_ANCHORS[1][2] then
        return math.floor(POWER_ANCHORS[1][1] * 100 + 0.5)
    end
    for i = 2, #POWER_ANCHORS do
        local a0, a1 = POWER_ANCHORS[i - 1], POWER_ANCHORS[i]
        if speed <= a1[2] then
            local ratio = math.log(speed / a0[2]) / math.log(a1[2] / a0[2])
            local p = a0[1] + ratio * (a1[1] - a0[1])
            return math.clamp(math.floor(p * 100 + 0.5), 4, 100)
        end
    end
    return 100
end

local function powerToSpeed(p)
    local pc = math.clamp(p, 0.04, 1.0)
    if pc <= POWER_ANCHORS[1][1] then
        return POWER_ANCHORS[1][2]
    end
    for i = 2, #POWER_ANCHORS do
        local a0, a1 = POWER_ANCHORS[i - 1], POWER_ANCHORS[i]
        if pc <= a1[1] then
            local t = (pc - a0[1]) / (a1[1] - a0[1])
            return a0[2] * (a1[2] / a0[2]) ^ t
        end
    end
    return POWER_ANCHORS[#POWER_ANCHORS][2]
end

local colors = {
    main    = Color3.fromRGB(255, 235, 0),
    ghost   = Color3.fromRGB(255, 255, 255),
    obj     = Color3.fromRGB(255, 65, 50),
    deflect = Color3.fromRGB(210, 90, 255),
    pocket  = Color3.fromRGB(0, 255, 110),
    invalid = Color3.fromRGB(255, 45, 60),
    assist  = Color3.fromRGB(0, 225, 255),
}

local OUTLINE_COLOR = Color3.fromRGB(10, 12, 18)

local function safeColor(c, fallback)
    if typeof(c) == "Color3" then
        return c
    end
    return fallback
end

local MAX_MAIN_SEGS = 16
local MAX_OBJ_SEGS = 12
local MAX_DEFLECT_SEGS = 6

local hudX, hudY = 20, 20
local hudW, hudH = 212, 28
local dragging = false
local dragOffX, dragOffY = 0, 0

local pool = {
    mainOut = {}, main = {},
    objOut = {}, obj = {},
    deflectOut = {}, deflect = {},
    ghostOut = nil, ghostCircle = nil, ghostInner = nil,
    stopOut = nil, stopCircle = nil, stopInner = nil, stopText = nil,
    pocketOut = nil, pocketRing = nil, pocketDot = nil, pocketText = nil,
    assistLineOut = nil, assistLine = nil, assistCueOut = nil, assistCue = nil,
    assistGhost = nil, assistPocket = nil,
    invalidRing = nil, invalidX1 = nil, invalidX2 = nil, invalidText = nil,
    powerText = nil,
    hudBg = nil, hudBorder = nil, hudDot = nil, hudText = nil, hudStatus = nil,
}

local function makeLine(thickness, color)
    local l = Drawing.new("Line")
    l.Visible = false
    l.Thickness = thickness or 2.8
    l.Transparency = 1
    l.Color = color or colors.main
    return l
end

local function makeCircle(radius, filled, thickness, color)
    local c = Drawing.new("Circle")
    c.Visible = false
    c.Radius = radius or 10
    c.Filled = filled or false
    c.Thickness = thickness or 2.2
    c.NumSides = 36
    c.Transparency = 1
    c.Color = color or colors.ghost
    return c
end

for i = 1, MAX_MAIN_SEGS do
    pool.mainOut[i] = makeLine(5.4, OUTLINE_COLOR)
    pool.main[i] = makeLine(2.8, colors.main)
end
for i = 1, MAX_OBJ_SEGS do
    pool.objOut[i] = makeLine(5.4, OUTLINE_COLOR)
    pool.obj[i] = makeLine(2.8, colors.obj)
end
for i = 1, MAX_DEFLECT_SEGS do
    pool.deflectOut[i] = makeLine(4.4, OUTLINE_COLOR)
    pool.deflect[i] = makeLine(2.2, colors.deflect)
end

pool.ghostOut = makeCircle(11, false, 4.5, OUTLINE_COLOR)
pool.ghostCircle = makeCircle(11, false, 2.2, colors.ghost)
pool.ghostInner = makeCircle(3.5, true, 1, colors.ghost)

pool.stopOut = makeCircle(10, false, 4.2, OUTLINE_COLOR)
pool.stopCircle = makeCircle(10, false, 2.2, colors.deflect)
pool.stopInner = makeCircle(3, true, 1, colors.deflect)
pool.stopText = Drawing.new("Text")
pool.stopText.Visible = false
pool.stopText.Size = 12
pool.stopText.Center = true
pool.stopText.Outline = true
pool.stopText.Color = colors.deflect
pool.stopText.Text = "STOP"

pool.pocketOut = makeCircle(16, false, 5.2, OUTLINE_COLOR)
pool.pocketRing = makeCircle(16, false, 3.0, colors.pocket)
pool.pocketDot = makeCircle(4, true, 1, colors.pocket)
pool.pocketText = Drawing.new("Text")
pool.pocketText.Visible = false
pool.pocketText.Size = 13
pool.pocketText.Center = true
pool.pocketText.Outline = true
pool.pocketText.Color = colors.pocket
pool.pocketText.Text = "100%"

pool.assistLineOut = makeLine(4.2, OUTLINE_COLOR)
pool.assistLine = makeLine(2.0, colors.assist)
pool.assistCueOut = makeLine(4.2, OUTLINE_COLOR)
pool.assistCue = makeLine(2.0, colors.assist)
pool.assistGhost = makeCircle(10, false, 2.0, colors.assist)
pool.assistPocket = makeCircle(13, false, 2.2, colors.assist)

pool.invalidRing = makeCircle(13, false, 2.8, colors.invalid)
pool.invalidX1 = makeLine(2.8, colors.invalid)
pool.invalidX2 = makeLine(2.8, colors.invalid)
pool.invalidText = Drawing.new("Text")
pool.invalidText.Visible = false
pool.invalidText.Size = 13
pool.invalidText.Center = true
pool.invalidText.Outline = true
pool.invalidText.Color = colors.invalid
pool.invalidText.Text = "WRONG BALL"

pool.powerText = Drawing.new("Text")
pool.powerText.Visible = false
pool.powerText.Size = 14
pool.powerText.Center = true
pool.powerText.Outline = true
pool.powerText.Color = Color3.fromRGB(0, 255, 160)
pool.powerText.Text = ""

pool.hudBg = Drawing.new("Square")
pool.hudBg.Visible = false
pool.hudBg.Filled = true
pool.hudBg.Color = Color3.fromRGB(14, 16, 22)
pool.hudBg.Transparency = 0.88
pool.hudBg.Size = Vector2.new(hudW, hudH)

pool.hudBorder = Drawing.new("Square")
pool.hudBorder.Visible = false
pool.hudBorder.Filled = false
pool.hudBorder.Thickness = 1
pool.hudBorder.Color = Color3.fromRGB(52, 60, 82)
pool.hudBorder.Transparency = 0.9
pool.hudBorder.Size = Vector2.new(hudW, hudH)

pool.hudDot = Drawing.new("Circle")
pool.hudDot.Visible = false
pool.hudDot.Filled = true
pool.hudDot.Radius = 3.5
pool.hudDot.NumSides = 16
pool.hudDot.Transparency = 1
pool.hudDot.Color = colors.pocket

pool.hudText = Drawing.new("Text")
pool.hudText.Visible = false
pool.hudText.Size = 13
pool.hudText.Center = false
pool.hudText.Outline = true
pool.hudText.Color = Color3.fromRGB(240, 244, 255)
pool.hudText.Text = "8BALL HUB"

pool.hudStatus = Drawing.new("Text")
pool.hudStatus.Visible = false
pool.hudStatus.Size = 12
pool.hudStatus.Center = false
pool.hudStatus.Outline = true
pool.hudStatus.Color = colors.main
pool.hudStatus.Text = "IDLE"

_G.INF_LINE_CLEANUP = function()
    for i = 1, MAX_MAIN_SEGS do
        pcall(function() pool.mainOut[i]:Remove() end)
        pcall(function() pool.main[i]:Remove() end)
    end
    for i = 1, MAX_OBJ_SEGS do
        pcall(function() pool.objOut[i]:Remove() end)
        pcall(function() pool.obj[i]:Remove() end)
    end
    for i = 1, MAX_DEFLECT_SEGS do
        pcall(function() pool.deflectOut[i]:Remove() end)
        pcall(function() pool.deflect[i]:Remove() end)
    end
    pcall(function() pool.ghostOut:Remove() end)
    pcall(function() pool.ghostCircle:Remove() end)
    pcall(function() pool.ghostInner:Remove() end)
    pcall(function() pool.stopOut:Remove() end)
    pcall(function() pool.stopCircle:Remove() end)
    pcall(function() pool.stopInner:Remove() end)
    pcall(function() pool.stopText:Remove() end)
    pcall(function() pool.pocketOut:Remove() end)
    pcall(function() pool.pocketRing:Remove() end)
    pcall(function() pool.pocketDot:Remove() end)
    pcall(function() pool.pocketText:Remove() end)
    pcall(function() pool.assistLineOut:Remove() end)
    pcall(function() pool.assistLine:Remove() end)
    pcall(function() pool.assistCueOut:Remove() end)
    pcall(function() pool.assistCue:Remove() end)
    pcall(function() pool.assistGhost:Remove() end)
    pcall(function() pool.assistPocket:Remove() end)
    pcall(function() pool.invalidRing:Remove() end)
    pcall(function() pool.invalidX1:Remove() end)
    pcall(function() pool.invalidX2:Remove() end)
    pcall(function() pool.invalidText:Remove() end)
    pcall(function() pool.powerText:Remove() end)
    pcall(function() pool.hudBg:Remove() end)
    pcall(function() pool.hudBorder:Remove() end)
    pcall(function() pool.hudDot:Remove() end)
    pcall(function() pool.hudText:Remove() end)
    pcall(function() pool.hudStatus:Remove() end)
end

local function setHudVisible(vis)
    pool.hudBg.Visible = vis
    pool.hudBorder.Visible = vis
    pool.hudDot.Visible = vis
    pool.hudText.Visible = vis
    pool.hudStatus.Visible = vis
end

local function updateHudPill(dotCol, statusText, statusCol)
    if Mouse and isrbxactive() then
        local mx, my = Mouse.X, Mouse.Y
        if iskeypressed(0x01) then
            if not dragging then
                if mx >= hudX and mx <= hudX + hudW and my >= hudY and my <= hudY + hudH then
                    dragging = true
                    dragOffX = mx - hudX
                    dragOffY = my - hudY
                end
            else
                hudX = math.max(0, mx - dragOffX)
                hudY = math.max(0, my - dragOffY)
            end
        else
            dragging = false
        end
    else
        dragging = false
    end

    pool.hudBg.Position = Vector2.new(hudX, hudY)
    pool.hudBorder.Position = Vector2.new(hudX, hudY)
    pool.hudDot.Position = Vector2.new(hudX + 13, hudY + 14)
    pool.hudDot.Color = dotCol
    pool.hudText.Position = Vector2.new(hudX + 24, hudY + 7)
    pool.hudStatus.Position = Vector2.new(hudX + 114, hudY + 8)
    pool.hudStatus.Color = statusCol
    pool.hudStatus.Text = statusText
    setHudVisible(true)
end

local function hideAllDrawings()
    for i = 1, MAX_MAIN_SEGS do
        pool.mainOut[i].Visible = false
        pool.main[i].Visible = false
    end
    for i = 1, MAX_OBJ_SEGS do
        pool.objOut[i].Visible = false
        pool.obj[i].Visible = false
    end
    for i = 1, MAX_DEFLECT_SEGS do
        pool.deflectOut[i].Visible = false
        pool.deflect[i].Visible = false
    end
    pool.ghostOut.Visible = false
    pool.ghostCircle.Visible = false
    pool.ghostInner.Visible = false
    pool.stopOut.Visible = false
    pool.stopCircle.Visible = false
    pool.stopInner.Visible = false
    pool.stopText.Visible = false
    pool.pocketOut.Visible = false
    pool.pocketRing.Visible = false
    pool.pocketDot.Visible = false
    pool.pocketText.Visible = false
    pool.assistLineOut.Visible = false
    pool.assistLine.Visible = false
    pool.assistCueOut.Visible = false
    pool.assistCue.Visible = false
    pool.assistGhost.Visible = false
    pool.assistPocket.Visible = false
    pool.invalidRing.Visible = false
    pool.invalidX1.Visible = false
    pool.invalidX2.Visible = false
    pool.invalidText.Visible = false
    pool.powerText.Visible = false
end

local CONFIG_IDS = {
    "inf_enabled", "inf_ghost", "inf_obj_line", "inf_cue_deflect",
    "inf_cue_stop", "inf_pocket_check", "inf_block_invalid",
    "inf_power_hint", "inf_pocket_finder", "inf_hud", "inf_outline",
    "inf_bounces", "inf_obj_bounces_v2", "inf_thickness", "inf_opacity", "inf_style"
}

local function SaveConfig()
    local cfg = { widgets = {}, colors = {}, hud = { x = hudX, y = hudY } }
    for _, id in ipairs(CONFIG_IDS) do
        cfg.widgets[id] = UI.GetValue(id)
    end
    for k, c in pairs(colors) do
        cfg.colors[k] = { r = c.R, g = c.G, b = c.B }
    end
    writefile(CFG_FILE, HttpService:JSONEncode(cfg))
    print("[8ball hub] Configuration saved.")
end

local function LoadConfig()
    if not isfile(CFG_FILE) then return end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(CFG_FILE))
    end)
    if ok and type(data) == "table" then
        if type(data.widgets) == "table" then
            for _, id in ipairs(CONFIG_IDS) do
                if data.widgets[id] ~= nil then
                    UI.SetValue(id, data.widgets[id])
                end
            end
        end
        if type(data.colors) == "table" then
            for k, v in pairs(data.colors) do
                if type(v) == "table" and v.r then
                    colors[k] = Color3.new(v.r, v.g, v.b)
                end
            end
        end
        if type(data.hud) == "table" and data.hud.x and data.hud.y then
            hudX = data.hud.x
            hudY = data.hud.y
        end
        print("[8ball hub] Configuration loaded.")
    end
end

local kbMain = nil

UI.AddTab("8ball hub", function(tab)
    local left = tab:Section("Guideline", "Left")
    left:Toggle("inf_enabled", "Enable Infinite Line", true)
    kbMain = left:Keybind("inf_key", 0x56, "toggle")
    if kbMain and kbMain.AddToHotkey then
        kbMain:AddToHotkey("8ball hub", "inf_enabled")
    end
    left:Tip("Press V to toggle the infinite guideline.")

    left:Toggle("inf_block_invalid", "Hide On Wrong Ball", true)
    left:Tip("Hides trajectory and marks opponent balls in red.")

    left:Toggle("inf_power_hint", "Recommended Power %", true)
    left:Tip("Shows ideal power % for a clean pocket shot.")

    left:Toggle("inf_cue_stop", "Cue Ball Stop Marker", true)
    left:Tip("Shows where the cue ball stops based on your power.")

    left:Toggle("inf_pocket_finder", "Auto Pocket Guide", true)
    left:Tip("Shows clearest pocket & ghost spot when blocked.")

    left:Toggle("inf_ghost", "Ghost Ball (Impact)", true)
    left:ColorPicker("inf_ghost_color", 1.0, 1.0, 1.0, 1.0, function(c)
        colors.ghost = safeColor(c, colors.ghost)
    end)

    left:Toggle("inf_obj_line", "Object Ball Trajectory", true)
    left:ColorPicker("inf_obj_color", 1.0, 0.25, 0.2, 1.0, function(c)
        colors.obj = safeColor(c, colors.obj)
    end)

    left:Toggle("inf_cue_deflect", "Cue Ball Deflection", true)
    left:ColorPicker("inf_deflect_color", 0.82, 0.35, 1.0, 1.0, function(c)
        colors.deflect = safeColor(c, colors.deflect)
    end)

    left:Toggle("inf_pocket_check", "Pocket Lock (100%)", true)
    left:ColorPicker("inf_pocket_color", 0.0, 1.0, 0.43, 1.0, function(c)
        colors.pocket = safeColor(c, colors.pocket)
    end)

    local leftHud = tab:Section("Visuals", "Left")
    leftHud:Toggle("inf_hud", "Minimal Pill HUD", false)
    leftHud:Toggle("inf_outline", "Dark Outline (Sharpness)", true)
    leftHud:Toggle("inf_main_col_toggle", "Main Line Color", true)
    leftHud:ColorPicker("inf_main_color", 1.0, 0.92, 0.0, 1.0, function(c)
        colors.main = safeColor(c, colors.main)
    end)

    local right = tab:Section("Physics & Precision", "Right")
    right:SliderInt("inf_bounces", "Cue Ball Bounces", 0, 5, 2)
    right:SliderInt("inf_obj_bounces_v2", "Object Ball Bounces", 0, 5, 3)
    right:SliderFloat("inf_thickness", "Line Thickness", 1.5, 6.0, 2.8, "%.1f")
    right:SliderFloat("inf_opacity", "Opacity", 0.3, 1.0, 1.0, "%.2f")
    right:Combo("inf_style", "Line Style", { "Solid", "Dashed" }, 0)

    local rightCfg = tab:Section("Profiles", "Right")
    rightCfg:Button("Save Config", function() SaveConfig() end)
    rightCfg:Button("Load Config", function() LoadConfig() end)
    rightCfg:Spacing()
    rightCfg:Text("8ball hub | Auto-detects table & cue.")
end)

local function getPockets(halfL, halfW)
    return {
        { x = -halfL, z = -halfW, r = CORNER_POCKET_R },
        { x =  halfL, z = -halfW, r = CORNER_POCKET_R },
        { x = -halfL, z =  halfW, r = CORNER_POCKET_R },
        { x =  halfL, z =  halfW, r = CORNER_POCKET_R },
        { x =  0,     z = -halfW, r = SIDE_POCKET_R },
        { x =  0,     z =  halfW, r = SIDE_POCKET_R },
    }
end

local function circleTOI(ox, oz, dx, dz, cx, cz, radiusSum, maxT)
    local fx = ox - cx
    local fz = oz - cz
    local b = fx * dx + fz * dz
    local c = (fx * fx + fz * fz) - (radiusSum * radiusSum)
    if c <= 0 then return 0 end
    if b > 0 then return nil end
    local disc = b * b - c
    if disc < 0 then return nil end
    local t = -b - math.sqrt(disc)
    if t >= 0 and t < maxT then return t end
    return nil
end

local function checkPocketHit(x, z, halfL, halfW)
    for _, p in ipairs(getPockets(halfL, halfW)) do
        local dx = x - p.x
        local dz = z - p.z
        local d2 = dx * dx + dz * dz
        if d2 <= (p.r * p.r) then
            local certainty = d2 <= ((p.r * 0.72) ^ 2)
            return p.x, p.z, certainty
        end
    end
    return nil, nil, false
end

local function raycastTable(ox, oz, dx, dz, balls, ignoreName, ballR, halfL, halfW)
    local minX, maxX = -halfL + ballR, halfL - ballR
    local minZ, maxZ = -halfW + ballR, halfW - ballR
    local bestT = MAX_RAY_DIST
    local hitType, hitBall, nx, nz = "none", nil, 0, 0

    local twoR = ballR * 2
    for _, b in ipairs(balls) do
        if b.name ~= ignoreName then
            local t = circleTOI(ox, oz, dx, dz, b.lx, b.lz, twoR, bestT)
            if t and t < bestT then
                bestT = t; hitType = "ball"; hitBall = b
            end
        end
    end

    if dx > 1e-6 then
        local t = (maxX - ox) / dx
        if t >= 0 and t < bestT then bestT = t; hitType = "rail"; hitBall = nil; nx = -1; nz = 0 end
    elseif dx < -1e-6 then
        local t = (minX - ox) / dx
        if t >= 0 and t < bestT then bestT = t; hitType = "rail"; hitBall = nil; nx = 1; nz = 0 end
    end

    if dz > 1e-6 then
        local t = (maxZ - oz) / dz
        if t >= 0 and t < bestT then bestT = t; hitType = "rail"; hitBall = nil; nx = 0; nz = -1 end
    elseif dz < -1e-6 then
        local t = (minZ - oz) / dz
        if t >= 0 and t < bestT then bestT = t; hitType = "rail"; hitBall = nil; nx = 0; nz = 1 end
    end

    local hx = ox + dx * bestT
    local hz = oz + dz * bestT
    local certain = false

    if hitType == "rail" then
        local px, pz, cert = checkPocketHit(hx, hz, halfL, halfW)
        if px then
            hitType = "pocket"
            hx, hz = px, pz
            certain = cert
        end
    end

    return hitType, hx, hz, nx, nz, hitBall, certain
end

local function getLivePower()
    if not LocalPlayer then return nil end
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local hud = pg and pg:FindFirstChild("PoolHud")
    local pb = hud and hud:FindFirstChild("PowerBar")
    if not pb then return nil end
    local pctLbl = pb:FindFirstChild("Percent")
    if pctLbl and pctLbl:IsA("TextLabel") then
        local num = pctLbl.Text:match("(%d+)%%")
        if num then
            return math.clamp(tonumber(num) / 100, 0.04, 1.0)
        end
    end
    local fill = pb:FindFirstChild("Fill")
    if fill and fill:IsA("GuiObject") and fill.Size.Y.Scale > 0.02 then
        return math.clamp(fill.Size.Y.Scale, 0.04, 1.0)
    end
    return nil
end

local function findBestPocketForBall(cbx, cbz, targetBall, balls, ballR, halfL, halfW)
    local pockets = getPockets(halfL, halfW)
    local bestScore = -1e9
    local bestPx, bestPz, bestGx, bestGz = nil, nil, nil, nil

    for _, p in ipairs(pockets) do
        local ox = p.x - targetBall.lx
        local oz = p.z - targetBall.lz
        local oDist = math.sqrt(ox * ox + oz * oz)
        if oDist > 0.2 then
            local odx, odz = ox / oDist, oz / oDist
            local hType, hx, hz = raycastTable(targetBall.lx, targetBall.lz, odx, odz, balls, targetBall.name, ballR, halfL, halfW)
            if hType == "pocket" and math.abs(hx - p.x) < 0.25 and math.abs(hz - p.z) < 0.25 then
                local gx = targetBall.lx - odx * (ballR * 2)
                local gz = targetBall.lz - odz * (ballR * 2)
                if math.abs(gx) < halfL - ballR and math.abs(gz) < halfW - ballR then
                    local cx = gx - cbx
                    local cz = gz - cbz
                    local cDist = math.sqrt(cx * cx + cz * cz)
                    if cDist > 0.1 then
                        local cdx, cdz = cx / cDist, cz / cDist
                        local dot = cdx * odx + cdz * odz
                        if dot > 0.15 then
                            local chType, _, _, _, _, chBall = raycastTable(cbx, cbz, cdx, cdz, balls, "CueBall", ballR, halfL, halfW)
                            if chType == "ball" and chBall and chBall.name == targetBall.name then
                                local score = dot * 10 - (oDist + cDist) * 0.25
                                if score > bestScore then
                                    bestScore = score
                                    bestPx, bestPz = p.x, p.z
                                    bestGx, bestGz = gx, gz
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return bestPx, bestPz, bestGx, bestGz
end

local function isShotInvalid()
    local cv = Workspace:FindFirstChild("ClientVisuals")
    local gl = cv and cv:FindFirstChild("Guideline")
    if not gl then return false end
    local invA = gl:FindFirstChild("InvalidA")
    if invA and invA:IsA("BasePart") and invA.Transparency < 0.99 then
        return true
    end
    return false
end

local function findActiveTableAndBalls()
    local cv = Workspace:FindFirstChild("ClientVisuals")
    local tables = Workspace:FindFirstChild("Tables")
    if not cv or not tables then return nil end

    local ballsFolder = cv:FindFirstChild("Balls")
    local cueStick = cv:FindFirstChild("CueStick")
    if not ballsFolder or not cueStick then return nil end

    local cuePart = cueStick:FindFirstChild("Mesh") or cueStick:FindFirstChild("Band01")
    if not cuePart or not cuePart:IsA("BasePart") then return nil end

    local cuePos = cuePart.Position
    if math.abs(cuePos.X) < 0.5 and math.abs(cuePos.Z) < 5.0 then
        return nil
    end

    local bestTable, bestFolder, bestCueBall, bestDist = nil, nil, nil, 30.0
    for _, folder in ipairs(ballsFolder:GetChildren()) do
        local cb = folder:FindFirstChild("CueBall")
        if cb and cb:IsA("BasePart") then
            local d = (cb.Position - cuePos).Magnitude
            if d < bestDist then
                bestDist = d
                bestFolder = folder
                bestCueBall = cb
            end
        end
    end
    if not bestFolder or not bestCueBall then return nil end

    local suffix = bestFolder.Name:match("Balls_(%d+)")
    if suffix then
        bestTable = tables:FindFirstChild("Table_" .. suffix)
    end
    if not bestTable then return nil end

    local cloth = bestTable:FindFirstChild("Cloth")
    if not cloth or not cloth:IsA("BasePart") then return nil end

    return bestTable, cloth, bestFolder, bestCueBall, cuePart
end

local function drawWorldSegment(outObj, lineObj, p1, p2, color, thickness, opacity, useOutline)
    local s1, v1 = WorldToScreen(p1)
    local s2, v2 = WorldToScreen(p2)
    if v1 and v2 then
        if useOutline and outObj then
            outObj.From = s1
            outObj.To = s2
            outObj.Color = OUTLINE_COLOR
            outObj.Thickness = thickness + 2.6
            outObj.Transparency = opacity
            outObj.Visible = true
        elseif outObj then
            outObj.Visible = false
        end
        lineObj.From = s1
        lineObj.To = s2
        lineObj.Color = color
        lineObj.Thickness = thickness
        lineObj.Transparency = opacity
        lineObj.Visible = true
        return true
    end
    if outObj then outObj.Visible = false end
    lineObj.Visible = false
    return false
end

_G.INF_LINE_CONN = RunService.RenderStepped:Connect(function()
    local enabled = UI.GetValue("inf_enabled")
    local showHud = UI.GetValue("inf_hud")
    if not enabled then
        hideAllDrawings()
        setHudVisible(false)
        return
    end

    local tbl, cloth, ballsFolder, cueBall, cuePart = findActiveTableAndBalls()
    if not tbl then
        hideAllDrawings()
        if showHud then
            updateHudPill(Color3.fromRGB(255, 190, 60), "STANDBY", Color3.fromRGB(160, 175, 200))
        else
            setHudVisible(false)
        end
        return
    end

    local thickness = UI.GetValue("inf_thickness") or 2.8
    local opacity = UI.GetValue("inf_opacity") or 1.0
    local useOutline = UI.GetValue("inf_outline")
    local blockInvalid = UI.GetValue("inf_block_invalid")
    local showPower = UI.GetValue("inf_power_hint")
    local showCueStop = UI.GetValue("inf_cue_stop")
    local showFinder = UI.GetValue("inf_pocket_finder")
    local mainColor = colors.main
    local ghostColor = colors.ghost
    local objColor = colors.obj
    local deflectColor = colors.deflect
    local pocketColor = colors.pocket

    local maxBounces = UI.GetValue("inf_bounces") or 2
    local maxObjBounces = UI.GetValue("inf_obj_bounces_v2") or 3
    local showGhost = UI.GetValue("inf_ghost")
    local showObj = UI.GetValue("inf_obj_line")
    local showDeflect = UI.GetValue("inf_cue_deflect")
    local showPocket = UI.GetValue("inf_pocket_check")
    local styleIdx = UI.GetValue("inf_style") or 0

    local clothCF = cloth.CFrame
    local ballR = PHYS_BALL_R
    local ballY = cueBall.Position.Y
    local halfL, halfW = DEFAULT_HALF_L, DEFAULT_HALF_W

    local balls = {}
    for _, b in ipairs(ballsFolder:GetChildren()) do
        if b:IsA("BasePart") and b.Name ~= "CueBall" then
            if math.abs(b.Position.Y - ballY) < 0.25 then
                local lp = clothCF:PointToObjectSpace(b.Position)
                if math.abs(lp.X) <= halfL and math.abs(lp.Z) <= halfW then
                    table.insert(balls, { name = b.Name, lx = lp.X, lz = lp.Z, part = b })
                end
            end
        end
    end

    local aimWorld = Vector3.new(cueBall.Position.X - cuePart.Position.X, 0, cueBall.Position.Z - cuePart.Position.Z)
    if aimWorld.Magnitude < 0.01 then hideAllDrawings() return end
    aimWorld = aimWorld.Unit

    local cbLocal = clothCF:PointToObjectSpace(cueBall.Position)
    local dirLocal = clothCF:VectorToObjectSpace(aimWorld)
    local dx, dz = dirLocal.X, dirLocal.Z
    local dLen = math.sqrt(dx * dx + dz * dz)
    if dLen < 1e-6 then hideAllDrawings() return end
    dx, dz = dx / dLen, dz / dLen

    local function toWorldY(lx, lz)
        local w = clothCF:PointToWorldSpace(Vector3.new(lx, 0, lz))
        return Vector3.new(w.X, ballY, w.Z)
    end

    hideAllDrawings()

    local invalidShot = blockInvalid and isShotInvalid()

    local mainIdx = 0
    local cx, cz = cbLocal.X, cbLocal.Z
    local curDx, curDz = dx, dz
    local cueTravelStuds = 0
    local hitBallInfo, hitGhostX, hitGhostZ = nil, nil, nil
    local pocketed, pocketCertain, pocketWorldPos = false, false, nil

    for bounce = 0, maxBounces do
        local hitType, hx, hz, nx, nz, hBall, cert = raycastTable(cx, cz, curDx, curDz, balls, "CueBall", ballR, halfL, halfW)
        cueTravelStuds = cueTravelStuds + math.sqrt((hx - cx)^2 + (hz - cz)^2)
        if not invalidShot then
            mainIdx = mainIdx + 1
            if mainIdx <= MAX_MAIN_SEGS then
                local segColor = mainColor
                if styleIdx == 1 and (bounce % 2 == 1) then
                    segColor = Color3.new(mainColor.R * 0.75, mainColor.G * 0.75, mainColor.B * 0.75)
                end
                drawWorldSegment(pool.mainOut[mainIdx], pool.main[mainIdx], toWorldY(cx, cz), toWorldY(hx, hz), segColor, thickness, opacity, useOutline)
            end
        end
        if hitType == "ball" and hBall then
            hitBallInfo = hBall; hitGhostX, hitGhostZ = hx, hz; break
        elseif hitType == "pocket" then
            pocketed = true; pocketCertain = cert; pocketWorldPos = toWorldY(hx, hz); break
        elseif hitType == "rail" then
            local dot = curDx * nx + curDz * nz
            curDx = curDx - 2 * dot * nx; curDz = curDz - 2 * dot * nz
            cx = math.clamp(hx + nx * 0.004, -halfL + ballR + 0.001, halfL - ballR - 0.001)
            cz = math.clamp(hz + nz * 0.004, -halfW + ballR + 0.001, halfW - ballR - 0.001)
        else
            break
        end
    end

    if invalidShot then
        local markPos = hitBallInfo and hitBallInfo.part.Position or (hitGhostX and toWorldY(hitGhostX, hitGhostZ) or nil)
        if markPos then
            local bs, bv = WorldToScreen(markPos)
            local edgeS, edgeV = WorldToScreen(markPos + Vector3.new(ballR, 0, 0))
            if bv then
                local dxS = edgeS.X - bs.X
                local dyS = edgeS.Y - bs.Y
                local r = edgeV and math.clamp(math.sqrt(dxS * dxS + dyS * dyS), 8, 28) or 13
                pool.invalidRing.Position = bs
                pool.invalidRing.Radius = r
                pool.invalidRing.Visible = true

                local xOff = r * 0.65
                pool.invalidX1.From = Vector2.new(bs.X - xOff, bs.Y - xOff)
                pool.invalidX1.To = Vector2.new(bs.X + xOff, bs.Y + xOff)
                pool.invalidX1.Visible = true
                pool.invalidX2.From = Vector2.new(bs.X - xOff, bs.Y + xOff)
                pool.invalidX2.To = Vector2.new(bs.X + xOff, bs.Y - xOff)
                pool.invalidX2.Visible = true

                pool.invalidText.Position = Vector2.new(bs.X, bs.Y - r - 18)
                pool.invalidText.Visible = true
            end
        end
        if showHud then
            updateHudPill(colors.invalid, "WRONG BALL", colors.invalid)
        else
            setHudVisible(false)
        end
        return
    end

    local livePwr = getLivePower()

    if hitBallInfo and hitGhostX then
        local ghostWorld = toWorldY(hitGhostX, hitGhostZ)
        if showGhost then
            local gs, gv = WorldToScreen(ghostWorld)
            local edgeS, edgeV = WorldToScreen(ghostWorld + Vector3.new(ballR, 0, 0))
            if gv then
                local dxS = edgeS.X - gs.X
                local dyS = edgeS.Y - gs.Y
                local distS = math.sqrt(dxS * dxS + dyS * dyS)
                local screenR = edgeV and math.clamp(distS, 6, 28) or 11
                if useOutline then
                    pool.ghostOut.Position = gs
                    pool.ghostOut.Radius = screenR
                    pool.ghostOut.Thickness = 4.6
                    pool.ghostOut.Transparency = opacity
                    pool.ghostOut.Visible = true
                end
                pool.ghostCircle.Position = gs; pool.ghostCircle.Radius = screenR
                pool.ghostCircle.Color = ghostColor; pool.ghostCircle.Transparency = opacity
                pool.ghostCircle.Visible = true
                pool.ghostInner.Position = gs; pool.ghostInner.Color = ghostColor
                pool.ghostInner.Transparency = opacity; pool.ghostInner.Visible = true
            end
        end

        local ox, oz = hitBallInfo.lx - hitGhostX, hitBallInfo.lz - hitGhostZ
        local oLen = math.sqrt(ox * ox + oz * oz)
        local objTravelStuds = 0
        local objBounces = 0
        local scratchRisk = false
        if oLen > 1e-6 then
            ox, oz = ox / oLen, oz / oLen
            if showObj then
                local objIdx = 0
                local ocx, ocz, odx, odz = hitBallInfo.lx, hitBallInfo.lz, ox, oz
                for b = 0, maxObjBounces do
                    local hType, ohx, ohz, onx, onz, _, cert = raycastTable(ocx, ocz, odx, odz, balls, hitBallInfo.name, ballR, halfL, halfW)
                    objTravelStuds = objTravelStuds + math.sqrt((ohx - ocx)^2 + (ohz - ocz)^2)
                    objIdx = objIdx + 1
                    if objIdx <= MAX_OBJ_SEGS then
                        drawWorldSegment(pool.objOut[objIdx], pool.obj[objIdx], toWorldY(ocx, ocz), toWorldY(ohx, ohz), objColor, thickness, opacity, useOutline)
                    end
                    if hType == "pocket" then
                        pocketed = true; pocketCertain = cert; pocketWorldPos = toWorldY(ohx, ohz); break
                    elseif hType == "rail" then
                        objBounces = objBounces + 1
                        local dot = odx * onx + odz * onz
                        odx = odx - 2 * dot * onx; odz = odz - 2 * dot * onz
                        ocx = math.clamp(ohx + onx * 0.004, -halfL + ballR + 0.001, halfL - ballR - 0.001)
                        ocz = math.clamp(ohz + onz * 0.004, -halfW + ballR + 0.001, halfW - ballR - 0.001)
                    else
                        break
                    end
                end
            else
                local hType, ohx, ohz, _, _, _, cert = raycastTable(hitBallInfo.lx, hitBallInfo.lz, ox, oz, balls, hitBallInfo.name, ballR, halfL, halfW)
                objTravelStuds = math.sqrt((ohx - hitBallInfo.lx)^2 + (ohz - hitBallInfo.lz)^2)
                if hType == "pocket" then pocketed = true; pocketCertain = cert; pocketWorldPos = toWorldY(ohx, ohz) end
            end

            local cosT = math.clamp(curDx * ox + curDz * oz, 0.18, 1.0)
            local dCueIn = cueTravelStuds / STUDS_PER_INCH
            local dObjIn = objTravelStuds / STUDS_PER_INCH
            local entrySpeed = pocketed and 38.0 or 26.0
            local objNeedIn = dObjIn + (ROLL_COEFF * entrySpeed * entrySpeed) + (objBounces * 28.0)
            local vObjReq = math.sqrt(objNeedIn / ROLL_COEFF)
            local vAfterHit = vObjReq / (cosT * 0.95)
            local vCueReq = math.sqrt(vAfterHit * vAfterHit + (dCueIn / ROLL_COEFF))
            local recPct = speedToPowerPct(vCueReq)

            local activePwr = livePwr or (recPct / 100)
            local vLaunch = powerToSpeed(activePwr)
            local vAtImpactSq = math.max(0, vLaunch * vLaunch - (dCueIn / ROLL_COEFF))
            local sinT = math.sqrt(math.max(0, 1 - cosT * cosT))
            local vDeflect = math.sqrt(vAtImpactSq) * math.max(sinT, 0.12)
            local deflectBudgetStuds = (ROLL_COEFF * vDeflect * vDeflect) * STUDS_PER_INCH

            local dot = curDx * ox + curDz * oz
            local tx, tz = curDx - dot * ox, curDz - dot * oz
            local tLen = math.sqrt(tx * tx + tz * tz)

            if tLen > 0.02 and (showDeflect or showCueStop) then
                tx, tz = tx / tLen, tz / tLen
                local dcx, dcz = hitGhostX, hitGhostZ
                local ddx, ddz = tx, tz
                local rem = deflectBudgetStuds
                local stopX, stopZ = dcx, dcz
                local defIdx = 0

                for db = 0, 3 do
                    local dType, dhx, dhz, dnx, dnz = raycastTable(dcx, dcz, ddx, ddz, balls, hitBallInfo.name, ballR, halfL, halfW)
                    local segLen = math.sqrt((dhx - dcx)^2 + (dhz - dcz)^2)
                    if rem <= segLen then
                        stopX = dcx + ddx * rem
                        stopZ = dcz + ddz * rem
                        if showDeflect and defIdx < MAX_DEFLECT_SEGS then
                            defIdx = defIdx + 1
                            drawWorldSegment(pool.deflectOut[defIdx], pool.deflect[defIdx], toWorldY(dcx, dcz), toWorldY(stopX, stopZ), deflectColor, math.max(1.8, thickness * 0.8), opacity * 0.95, useOutline)
                        end
                        break
                    else
                        if showDeflect and defIdx < MAX_DEFLECT_SEGS then
                            defIdx = defIdx + 1
                            drawWorldSegment(pool.deflectOut[defIdx], pool.deflect[defIdx], toWorldY(dcx, dcz), toWorldY(dhx, dhz), deflectColor, math.max(1.8, thickness * 0.8), opacity * 0.95, useOutline)
                        end
                        rem = rem - segLen
                        stopX, stopZ = dhx, dhz
                        if dType == "pocket" then
                            scratchRisk = true
                            break
                        elseif dType == "rail" then
                            rem = rem * 0.78
                            local rdot = ddx * dnx + ddz * dnz
                            ddx = ddx - 2 * rdot * dnx
                            ddz = ddz - 2 * rdot * dnz
                            dcx, dcz = dhx + dnx * 0.002, dhz + dnz * 0.002
                        else
                            break
                        end
                    end
                end

                if showCueStop then
                    local stopWorld = toWorldY(stopX, stopZ)
                    local ss, sv = WorldToScreen(stopWorld)
                    if sv then
                        local sCol = scratchRisk and colors.invalid or deflectColor
                        if useOutline then
                            pool.stopOut.Position = ss
                            pool.stopOut.Visible = true
                        end
                        pool.stopCircle.Position = ss
                        pool.stopCircle.Color = sCol
                        pool.stopCircle.Visible = true
                        pool.stopInner.Position = ss
                        pool.stopInner.Color = sCol
                        pool.stopInner.Visible = true
                        pool.stopText.Position = Vector2.new(ss.X, ss.Y - 18)
                        pool.stopText.Color = sCol
                        pool.stopText.Text = scratchRisk and "SCRATCH!" or "CUE STOP"
                        pool.stopText.Visible = true
                    end
                end
            end

            if showPower then
                local gs, gv = WorldToScreen(ghostWorld)
                if gv then
                    pool.powerText.Position = Vector2.new(gs.X, gs.Y - 30)
                    if scratchRisk then
                        pool.powerText.Text = string.format("REC %d%% | SCRATCH", recPct)
                        pool.powerText.Color = colors.invalid
                    elseif livePwr then
                        pool.powerText.Text = string.format("PWR %d%% (REC %d%%)", math.floor(livePwr * 100 + 0.5), recPct)
                        pool.powerText.Color = pocketed and colors.pocket or Color3.fromRGB(0, 235, 255)
                    else
                        pool.powerText.Text = string.format("REC %d%%", recPct)
                        pool.powerText.Color = pocketed and colors.pocket or Color3.fromRGB(0, 235, 255)
                    end
                    pool.powerText.Visible = true
                end
            end
        end
    end

    if showFinder and not pocketed then
        local targetB = hitBallInfo
        local px, pz, gx, gz
        if targetB then
            px, pz, gx, gz = findBestPocketForBall(cbLocal.X, cbLocal.Z, targetB, balls, ballR, halfL, halfW)
        else
            for _, b in ipairs(balls) do
                px, pz, gx, gz = findBestPocketForBall(cbLocal.X, cbLocal.Z, b, balls, ballR, halfL, halfW)
                if px then
                    targetB = b
                    break
                end
            end
        end
        if targetB and px and gx then
            local bWorld = toWorldY(targetB.lx, targetB.lz)
            local pWorld = toWorldY(px, pz)
            local gWorld = toWorldY(gx, gz)
            drawWorldSegment(pool.assistLineOut, pool.assistLine, bWorld, pWorld, colors.assist, 1.8, 0.85, useOutline)
            drawWorldSegment(pool.assistCueOut, pool.assistCue, cueBall.Position, gWorld, colors.assist, 1.6, 0.70, useOutline)
            local gs, gv = WorldToScreen(gWorld)
            if gv then
                pool.assistGhost.Position = gs
                pool.assistGhost.Visible = true
            end
            local ps, pv = WorldToScreen(pWorld)
            if pv then
                pool.assistPocket.Position = ps
                pool.assistPocket.Visible = true
            end
        end
    end

    if showPocket and pocketed and pocketWorldPos then
        local ps, pv = WorldToScreen(pocketWorldPos)
        if pv then
            local pCol = pocketCertain and colors.pocket or Color3.fromRGB(255, 210, 50)
            if useOutline then
                pool.pocketOut.Position = ps
                pool.pocketOut.Transparency = 1
                pool.pocketOut.Visible = true
            end
            pool.pocketRing.Position = ps
            pool.pocketRing.Color = pCol
            pool.pocketRing.Transparency = 1
            pool.pocketRing.Visible = true
            pool.pocketDot.Position = ps
            pool.pocketDot.Color = pCol
            pool.pocketDot.Visible = true
            pool.pocketText.Position = Vector2.new(ps.X, ps.Y - 26)
            pool.pocketText.Color = pCol
            pool.pocketText.Text = pocketCertain and "100%" or "TIGHT"
            pool.pocketText.Visible = true
        end
    end

    if showHud then
        if pocketed then
            updateHudPill(pocketColor, pocketCertain and "100% LOCK" or "POCKET", pocketColor)
        elseif hitBallInfo then
            updateHudPill(mainColor, string.upper(hitBallInfo.name), mainColor)
        else
            updateHudPill(mainColor, "AIMING", Color3.fromRGB(200, 210, 230))
        end
    else
        setHudVisible(false)
    end
end)

print("[8ball hub] Loaded.")
