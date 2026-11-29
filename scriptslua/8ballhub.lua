if _G.INF_LINE_CONN then
    pcall(function() _G.INF_LINE_CONN:Disconnect() end)
    _G.INF_LINE_CONN = nil
end
if _G.INF_LINE_CLEANUP then
    pcall(_G.INF_LINE_CLEANUP)
    _G.INF_LINE_CLEANUP = nil
end
_G.INF_LINE_VER = (_G.INF_LINE_VER or 0) + 1
local SCRIPT_VER = _G.INF_LINE_VER
pcall(function() UI.RemoveTab("Linha Infinita") end)
pcall(function() UI.RemoveTab("8ball hub") end)

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer and LocalPlayer:GetMouse()
local CFG_FILE = "8ball_hub_cfg.json"

local STUDS_PER_INCH = 0.16
local BALL_RADIUS_IN = 1.125
local GRAVITY_IN = 386.09
local SLIDE_FRICTION = 0.2
local ROLL_FRICTION = 0.0125
local BALL_RESTITUTION = 0.95
local RAIL_RESTITUTION = 0.85
local MAX_RAY_IN = 320.0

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

local function rollOutInches(v0)
    if v0 <= 0 then return 0 end
    local tSlide = v0 / (3.5 * SLIDE_FRICTION * GRAVITY_IN)
    local vRoll = (5 / 7) * v0
    local dSlide = (v0 + vRoll) * 0.5 * tSlide
    local dRoll = (vRoll * vRoll) / (2 * ROLL_FRICTION * GRAVITY_IN)
    return dSlide + dRoll
end

local function speedAfterInches(v0, distIn)
    if v0 <= 0 or distIn <= 0 then return math.max(v0, 0) end
    local tSlide = v0 / (3.5 * SLIDE_FRICTION * GRAVITY_IN)
    local vRoll = (5 / 7) * v0
    local dSlide = (v0 + vRoll) * 0.5 * tSlide
    if distIn <= dSlide then
        local aSlide = SLIDE_FRICTION * GRAVITY_IN
        local sq = v0 * v0 - 2 * aSlide * distIn
        return sq > 0 and math.sqrt(sq) or 0, true
    end
    local rem = distIn - dSlide
    local sq = vRoll * vRoll - 2 * ROLL_FRICTION * GRAVITY_IN * rem
    return sq > 0 and math.sqrt(sq) or 0, false
end

local colors = {
    main    = Color3.fromRGB(255, 235, 0),
    ghost   = Color3.fromRGB(255, 255, 255),
    obj     = Color3.fromRGB(255, 65, 50),
    deflect = Color3.fromRGB(210, 90, 255),
    pocket  = Color3.fromRGB(0, 255, 110),
    invalid = Color3.fromRGB(255, 45, 60),
    assist  = Color3.fromRGB(0, 225, 255),
    combo   = Color3.fromRGB(255, 155, 40),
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
local MAX_DEFLECT_SEGS = 8

local hudX, hudY = 20, 20
local hudW, hudH = 212, 28
local dragging = false
local dragOffX, dragOffY = 0, 0

local pool = {
    mainOut = {}, main = {},
    objOut = {}, obj = {},
    deflectOut = {}, deflect = {},
    comboOut = nil, comboLine = nil,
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

pool.comboOut = makeLine(4.6, OUTLINE_COLOR)
pool.comboLine = makeLine(2.4, colors.combo)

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
    pcall(function() pool.comboOut:Remove() end)
    pcall(function() pool.comboLine:Remove() end)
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
    pool.comboOut.Visible = false
    pool.comboLine.Visible = false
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
    "inf_bounces", "inf_obj_bounces_v2", "inf_thickness", "inf_opacity", "inf_style",
    "inf_auto_play", "inf_auto_join"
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
    left:Tip("Shows ideal power % and warns if current pull is weak.")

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

    local rightAuto = tab:Section("Automation", "Right")
    rightAuto:Toggle("inf_auto_play", "Auto Play", false)
    rightAuto:Tip("Automatically aims at legal balls, sets shot power, and shoots.")
    rightAuto:Toggle("inf_auto_join", "Auto Join (1v1)", false)
    rightAuto:Tip("Joins an open 1v1 pad automatically or waits for an opponent.")

    local rightCfg = tab:Section("Profiles", "Right")
    rightCfg:Button("Save Config", function() SaveConfig() end)
    rightCfg:Button("Load Config", function() LoadConfig() end)
    rightCfg:Spacing()
    rightCfg:Text("8ball hub | Exact cushion & jaw geometry.")
end)

local geometryCache = {}

local function buildTableGeometry(halfLengthIn, halfWidthIn)
    local key = string.format("%.2f_%.2f", halfLengthIn, halfWidthIn)
    if geometryCache[key] then
        return geometryCache[key]
    end

    local d = BALL_RADIUS_IN * 2
    local cornerMouth = 2.0 * d
    local sideMouth = 2.2 * d
    local cornerPocketR = cornerMouth * 0.5
    local sidePocketR = sideMouth * 0.5
    local sideInset = sideMouth * 0.5
    local cornerShelf = (2 / 3) * d
    local jawRadius = 0.3
    local facingLen = 1.6
    local cornerRad = math.rad(38)
    local sideRad = math.rad(13)

    local cMouth = cornerMouth / math.sqrt(2)
    local sHalf = sideMouth * 0.5
    local cShelf = cornerShelf / math.sqrt(2)

    local vx = -cMouth - cShelf
    local vy = -cShelf
    local proj = vx * math.cos(cornerRad) + vy * math.sin(cornerRad)
    local disc = proj * proj - (vx * vx + vy * vy - cornerPocketR * cornerPocketR)
    local cornerFacingLen = -proj - math.sqrt(math.max(0, disc))

    local geom = {
        halfLength = halfLengthIn,
        halfWidth = halfWidthIn,
        segments = {},
        points = {},
        pockets = {},
    }

    local function addFacing(px, py, tx, ty, nx, ny, len, jRad)
        local l = len or facingLen
        local ex = px + tx * l
        local ey = py + ty * l
        table.insert(geom.segments, { ax = px, ay = py, bx = ex, by = ey, nx = nx, ny = ny })
        table.insert(geom.points, { x = px, y = py, radius = 0 })
        table.insert(geom.points, { x = ex, y = ey, radius = jRad or jawRadius })
    end

    for _, sy in ipairs({ 1, -1 }) do
        local ny = -sy
        table.insert(geom.segments, {
            ax = -halfLengthIn + cMouth, ay = sy * halfWidthIn,
            bx = -sHalf, by = sy * halfWidthIn,
            nx = 0, ny = ny
        })
        table.insert(geom.segments, {
            ax = sHalf, ay = sy * halfWidthIn,
            bx = halfLengthIn - cMouth, by = sy * halfWidthIn,
            nx = 0, ny = ny
        })
        addFacing(-sHalf, sy * halfWidthIn, -math.sin(sideRad), sy * math.cos(sideRad), math.cos(sideRad), sy * math.sin(sideRad))
        addFacing(sHalf, sy * halfWidthIn, math.sin(sideRad), sy * math.cos(sideRad), -math.cos(sideRad), sy * math.sin(sideRad))
        for _, sx in ipairs({ 1, -1 }) do
            addFacing(sx * (halfLengthIn - cMouth), sy * halfWidthIn, sx * math.cos(cornerRad), sy * math.sin(cornerRad), sx * math.sin(cornerRad), -sy * math.cos(cornerRad), cornerFacingLen, 0)
        end
    end

    for _, sx in ipairs({ 1, -1 }) do
        local nx = -sx
        table.insert(geom.segments, {
            ax = sx * halfLengthIn, ay = -halfWidthIn + cMouth,
            bx = sx * halfLengthIn, by = halfWidthIn - cMouth,
            nx = nx, ny = 0
        })
        for _, sy in ipairs({ 1, -1 }) do
            addFacing(sx * halfLengthIn, sy * (halfWidthIn - cMouth), sx * math.sin(cornerRad), sy * math.cos(cornerRad), -sx * math.cos(cornerRad), sy * math.sin(cornerRad), cornerFacingLen, 0)
        end
    end

    local cx = halfLengthIn + cShelf
    local cy = halfWidthIn + cShelf
    geom.pockets = {
        { x = -cx, y =  cy, radius = cornerPocketR },
        { x =   0, y =  halfWidthIn + sideInset, radius = sidePocketR },
        { x =  cx, y =  cy, radius = cornerPocketR },
        { x =  cx, y = -cy, radius = cornerPocketR },
        { x =   0, y = -halfWidthIn - sideInset, radius = sidePocketR },
        { x = -cx, y = -cy, radius = cornerPocketR },
    }

    geometryCache[key] = geom
    return geom
end

local function segmentTOI(px, py, dx, dy, rad, seg, maxT)
    local v8 = dx * seg.nx + dy * seg.ny
    if v8 >= 0 then return nil end
    local v9 = (px - seg.ax) * seg.nx + (py - seg.ay) * seg.ny
    if v9 < 0 then return nil end
    local t = v9 <= rad and 0 or (v9 - rad) / -v8
    if t > maxT then return nil end
    local hx = px + dx * t - rad * seg.nx
    local hy = py + dy * t - rad * seg.ny
    local sx = seg.bx - seg.ax
    local sy = seg.by - seg.ay
    local proj = ((hx - seg.ax) * sx + (hy - seg.ay) * sy) / (sx * sx + sy * sy)
    if proj < 0 or proj > 1 then return nil end
    return t
end

local function pointTOI(px, py, dx, dy, rad, qx, qy, qRad, maxT)
    local vx = px - qx
    local vy = py - qy
    local b = (vx * dx + vy * dy) * 2
    if b >= 0 then return nil, 0, 0 end
    local a = dx * dx + dy * dy
    if a <= 0 then return nil, 0, 0 end
    local rSum = rad + qRad
    local c = vx * vx + vy * vy - rSum * rSum
    local t
    if c <= 0 then
        t = 0
    else
        local disc = b * b - a * 4 * c
        if disc < 0 then return nil, 0, 0 end
        t = (-b - math.sqrt(disc)) / (a * 2)
    end
    if t > maxT then return nil, 0, 0 end
    local nx = px + dx * t - qx
    local ny = py + dy * t - qy
    local len = math.sqrt(nx * nx + ny * ny)
    if len < 1e-12 then return nil, 0, 0 end
    return t, nx / len, ny / len
end

local function circleTOI(px, py, dx, dy, cx, cy, rad, maxT)
    local vx = px - cx
    local vy = py - cy
    local b = (vx * dx + vy * dy) * 2
    if b >= 0 then return nil end
    local a = dx * dx + dy * dy
    if a <= 0 then return nil end
    local rSum = rad * 2
    local c = vx * vx + vy * vy - rSum * rSum
    local t
    if c <= 0 then
        t = 0
    else
        local disc = b * b - a * 4 * c
        if disc < 0 then return nil end
        t = (-b - math.sqrt(disc)) / (a * 2)
    end
    if t > maxT then return nil end
    return t
end

local function raycastGeom(geom, ox, oy, dx, dy, balls, ignoreName, checkPockets)
    local bestT = MAX_RAY_IN
    local hitType = "none"
    local hitBall = nil
    local nx, ny = 0, 0
    local pocketCertain = false

    for _, b in ipairs(balls) do
        if b.name ~= ignoreName then
            local t = circleTOI(ox, oy, dx, dy, b.ix, b.iy, BALL_RADIUS_IN, bestT)
            if t and t < bestT then
                bestT = t
                hitType = "ball"
                hitBall = b
            end
        end
    end

    for _, seg in ipairs(geom.segments) do
        local t = segmentTOI(ox, oy, dx, dy, BALL_RADIUS_IN, seg, bestT)
        if t and t < bestT then
            bestT = t
            hitType = "rail"
            hitBall = nil
            nx = seg.nx
            ny = seg.ny
        end
    end

    for _, pt in ipairs(geom.points) do
        local t, pnx, pny = pointTOI(ox, oy, dx, dy, BALL_RADIUS_IN, pt.x, pt.y, pt.radius, bestT)
        if t and t < bestT then
            bestT = t
            hitType = "rail"
            hitBall = nil
            nx = pnx
            ny = pny
        end
    end

    if checkPockets then
        for _, p in ipairs(geom.pockets) do
            local t = pointTOI(ox, oy, dx, dy, 0, p.x, p.y, p.radius, bestT)
            if t and t < bestT then
                bestT = t
                hitType = "pocket"
                hitBall = nil
                local tCenter = pointTOI(ox, oy, dx, dy, 0, p.x, p.y, p.radius * 0.72, MAX_RAY_IN)
                pocketCertain = tCenter ~= nil
            end
        end
    end

    local hx = ox + dx * bestT
    local hy = oy + dy * bestT
    return hitType, hx, hy, nx, ny, hitBall, pocketCertain, bestT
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

local function findBestPocketForBall(geom, cbx, cby, targetBall, balls)
    local bestScore = -1e9
    local bestPx, bestPy, bestGx, bestGy = nil, nil, nil, nil

    for _, p in ipairs(geom.pockets) do
        local ox = p.x - targetBall.ix
        local oy = p.y - targetBall.iy
        local oDist = math.sqrt(ox * ox + oy * oy)
        if oDist > 0.5 then
            local odx, ody = ox / oDist, oy / oDist
            local hType, hx, hy = raycastGeom(geom, targetBall.ix, targetBall.iy, odx, ody, balls, targetBall.name, true)
            if hType == "pocket" and math.abs(hx - p.x) < 2.8 and math.abs(hy - p.y) < 2.8 then
                local gx = targetBall.ix - odx * (BALL_RADIUS_IN * 2)
                local gy = targetBall.iy - ody * (BALL_RADIUS_IN * 2)
                if math.abs(gx) < geom.halfLength - BALL_RADIUS_IN and math.abs(gy) < geom.halfWidth - BALL_RADIUS_IN then
                    local cx = gx - cbx
                    local cy = gy - cby
                    local cDist = math.sqrt(cx * cx + cy * cy)
                    if cDist > 0.5 then
                        local cdx, cdy = cx / cDist, cy / cDist
                        local dot = cdx * odx + cdy * ody
                        if dot > 0.15 then
                            local chType, _, _, _, _, chBall = raycastGeom(geom, cbx, cby, cdx, cdy, balls, "CueBall", true)
                            if chType == "ball" and chBall and chBall.name == targetBall.name then
                                local score = dot * 12 - (oDist + cDist) * 0.04
                                if score > bestScore then
                                    bestScore = score
                                    bestPx, bestPy = p.x, p.y
                                    bestGx, bestGy = gx, gy
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return bestPx, bestPy, bestGx, bestGy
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

local function computeRecommendedPower(cosT, cueTravelIn, cueBounces, objTravelIn, objBounces, pocketed, entrySpeed)
    local aRoll = ROLL_FRICTION * GRAVITY_IN
    local targetEntry = entrySpeed or (pocketed and 24.0 or 14.0)
    local vObjRollReq = math.sqrt(targetEntry * targetEntry + 2 * aRoll * objTravelIn)
    local railLossObj = (0.78 ^ objBounces)
    local railLossCue = (0.78 ^ cueBounces)
    local vObjInitialReq = vObjRollReq / ((5 / 7) * railLossObj)
    local vCueAtHitReq = vObjInitialReq / (0.975 * cosT)
    local vCueStartRollReq = math.sqrt(vCueAtHitReq * vCueAtHitReq + 2 * aRoll * cueTravelIn)
    local vLaunchReq = vCueStartRollReq / ((5 / 7) * railLossCue)
    local recPct = speedToPowerPct(vLaunchReq)
    return recPct, railLossCue, railLossObj
end

local function checkDeflectScratch(geom, balls, hitName, hitGhostX, hitGhostY, curDx, curDy, ox, oy, vAtHit, cosT)
    local sinT = math.sqrt(math.max(0, 1 - cosT * cosT))
    local vDeflect0 = vAtHit * math.max(sinT, 0.08)
    local rem = vAtHit > 1.0 and rollOutInches(vDeflect0) or 0
    if rem <= 0.1 then return false end
    local dot = curDx * ox + curDy * oy
    local tx, ty = curDx - dot * ox, curDy - dot * oy
    local tLen = math.sqrt(tx * tx + ty * ty)
    if tLen <= 0.02 then
        if cosT > 0.96 and vAtHit > 35 then
            local fRem = rollOutInches(vAtHit * 0.25)
            local fType = raycastGeom(geom, hitGhostX, hitGhostY, curDx, curDy, balls, hitName, true)
            if fType == "pocket" and fRem > 4 then
                return true
            end
        end
        return false
    end
    local dcx, dcy = hitGhostX, hitGhostY
    local ddx, ddy = tx / tLen, ty / tLen
    for _ = 0, 4 do
        local dType, dhx, dhy, dnx, dny, _, _, segIn = raycastGeom(geom, dcx, dcy, ddx, ddy, balls, hitName, true)
        if rem <= segIn then
            return false
        end
        rem = rem - segIn
        if dType == "pocket" then
            return true
        elseif dType == "rail" then
            rem = rem * 0.62
            local rdot = ddx * dnx + ddy * dny
            ddx = ddx - 2 * rdot * dnx
            ddy = ddy - 2 * rdot * dny
            dcx = dhx + dnx * 0.02
            dcy = dhy + dny * 0.02
        else
            return false
        end
    end
    return false
end

local function getCueStickInfo()
    local cv = Workspace:FindFirstChild("ClientVisuals")
    local cs = cv and cv:FindFirstChild("CueStick")
    if not cs then return nil, false, false end
    local visible = cs:GetAttribute("Visible") == true
    local inMatch = cs:GetAttribute("InMatch") == true
    return cs, visible, inMatch
end

local function findActiveTableAndBalls()
    local cv = Workspace:FindFirstChild("ClientVisuals")
    local tables = Workspace:FindFirstChild("Tables")
    if not cv or not tables then return nil end

    local ballsFolder = cv:FindFirstChild("Balls")
    local cueStick = cv:FindFirstChild("CueStick")
    if not ballsFolder or not cueStick then return nil end

    local cuePart = cueStick:FindFirstChild("Mesh") or cueStick:FindFirstChild("Band01") or cueStick:FindFirstChildWhichIsA("BasePart")
    if not cuePart or not cuePart:IsA("BasePart") then return nil end

    local cuePos = cuePart.Position
    if cuePos.Y < 1.0 then
        return nil
    end

    local bestTable, bestFolder, bestCueBall, bestDist = nil, nil, nil, 25.0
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

local function collectTableState(cloth, ballsFolder, cueBall, cuePart)
    local clothCF = cloth.CFrame
    local measuredL = (cloth.Size.X - 0.58) / STUDS_PER_INCH
    local measuredW = (cloth.Size.Z - 0.60) / STUDS_PER_INCH
    local halfL = (measuredL > 60 and measuredL < 120) and (measuredL * 0.5) or 50.0
    local halfW = (measuredW > 30 and measuredW < 70) and (measuredW * 0.5) or 25.0
    local geom = buildTableGeometry(halfL, halfW)

    local ballY = cueBall.Position.Y
    local balls = {}
    local maxChildId = 0

    for _, b in ipairs(ballsFolder:GetChildren()) do
        if b:IsA("BasePart") and b.Name ~= "CueBall" and not string.find(b.Name, "Shadow") then
            local bid = tonumber(b.Name:match("^Ball(%d+)$"))
            if bid and bid > maxChildId then
                maxChildId = bid
            end
            if math.abs(b.Position.Y - ballY) < 0.25 then
                local lp = clothCF:PointToObjectSpace(b.Position)
                local ix, iy = lp.X / STUDS_PER_INCH, lp.Z / STUDS_PER_INCH
                if math.abs(ix) <= halfL + 4.5 and math.abs(iy) <= halfW + 4.5 then
                    table.insert(balls, { name = b.Name, id = bid, ix = ix, iy = iy, part = b })
                end
            end
        end
    end

    local isNineBall = maxChildId > 0 and maxChildId <= 9

    local toBallVec = Vector3.new(cueBall.Position.X - cuePart.Position.X, 0, cueBall.Position.Z - cuePart.Position.Z)
    local toBallLen = math.sqrt(toBallVec.X * toBallVec.X + toBallVec.Z * toBallVec.Z)
    if toBallLen < 0.01 then return nil end
    local tbX, tbZ = toBallVec.X / toBallLen, toBallVec.Z / toBallLen

    local look = cuePart.CFrame.LookVector
    local lookLen = math.sqrt(look.X * look.X + look.Z * look.Z)
    local ax, az = tbX, tbZ
    if lookLen > 0.1 then
        local lx, lz = look.X / lookLen, look.Z / lookLen
        local dotFwd = lx * tbX + lz * tbZ
        if -dotFwd > 0.75 then
            ax, az = -lx, -lz
        elseif dotFwd > 0.75 then
            ax, az = lx, lz
        end
    end
    local aimWorld = Vector3.new(ax, 0, az)

    local cbLocal = clothCF:PointToObjectSpace(cueBall.Position)
    local dirLocal = clothCF:VectorToObjectSpace(aimWorld)
    local dx, dy = dirLocal.X, dirLocal.Z
    local dLen = math.sqrt(dx * dx + dy * dy)
    if dLen < 1e-6 then return nil end
    dx, dy = dx / dLen, dy / dLen

    local function toWorldY(ix, iy)
        local w = clothCF:PointToWorldSpace(Vector3.new(ix * STUDS_PER_INCH, 0, iy * STUDS_PER_INCH))
        return Vector3.new(w.X, ballY, w.Z)
    end

    return {
        clothCF = clothCF,
        halfL = halfL,
        halfW = halfW,
        geom = geom,
        ballY = ballY,
        balls = balls,
        isNineBall = isNineBall,
        cx = cbLocal.X / STUDS_PER_INCH,
        cy = cbLocal.Z / STUDS_PER_INCH,
        dx = dx,
        dy = dy,
        toWorldY = toWorldY
    }
end

local function clipAndProject(p1, p2)
    local cam = Workspace.CurrentCamera
    if not cam then
        local s1, v1 = WorldToScreen(p1)
        local s2, v2 = WorldToScreen(p2)
        return s1, s2, v1 and v2
    end
    local cf = cam.CFrame
    local origin = cf.Position
    local look = cf.LookVector
    local d1 = (p1.X - origin.X) * look.X + (p1.Y - origin.Y) * look.Y + (p1.Z - origin.Z) * look.Z
    local d2 = (p2.X - origin.X) * look.X + (p2.Y - origin.Y) * look.Y + (p2.Z - origin.Z) * look.Z
    local near = 0.25
    if d1 < near and d2 < near then
        return nil, nil, false
    end
    local q1, q2 = p1, p2
    if d1 < near then
        local t = (near - d1) / (d2 - d1)
        q1 = Vector3.new(
            p1.X + (p2.X - p1.X) * t,
            p1.Y + (p2.Y - p1.Y) * t,
            p1.Z + (p2.Z - p1.Z) * t
        )
    elseif d2 < near then
        local t = (near - d2) / (d1 - d2)
        q2 = Vector3.new(
            p2.X + (p1.X - p2.X) * t,
            p2.Y + (p1.Y - p2.Y) * t,
            p2.Z + (p1.Z - p2.Z) * t
        )
    end
    local s1, v1 = WorldToScreen(q1)
    local s2, v2 = WorldToScreen(q2)
    return s1, s2, v1 and v2
end

local function drawWorldSegment(outObj, lineObj, p1, p2, color, thickness, opacity, useOutline)
    local s1, s2, ok = clipAndProject(p1, p2)
    if ok then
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

    local st = collectTableState(cloth, ballsFolder, cueBall, cuePart)
    if not st then hideAllDrawings() return end

    local halfL, halfW = st.halfL, st.halfW
    local geom = st.geom
    local balls = st.balls
    local dx, dy = st.dx, st.dy
    local toWorldY = st.toWorldY
    local stCx, stCy = st.cx, st.cy

    hideAllDrawings()

    local invalidShot = blockInvalid and isShotInvalid()
    local livePwr = getLivePower()

    local mainIdx = 0
    local cx, cy = stCx, stCy
    local curDx, curDy = dx, dy
    local cueTravelIn = 0
    local cueBounces = 0
    local hitBallInfo, hitGhostX, hitGhostY = nil, nil, nil
    local pocketed, pocketCertain, pocketWorldPos = false, false, nil

    for bounce = 0, maxBounces do
        local hitType, hx, hy, nx, ny, hBall, cert, segIn = raycastGeom(geom, cx, cy, curDx, curDy, balls, "CueBall", true)
        cueTravelIn = cueTravelIn + segIn
        if not invalidShot then
            mainIdx = mainIdx + 1
            if mainIdx <= MAX_MAIN_SEGS then
                local segColor = mainColor
                if styleIdx == 1 and (bounce % 2 == 1) then
                    segColor = Color3.new(mainColor.R * 0.75, mainColor.G * 0.75, mainColor.B * 0.75)
                end
                drawWorldSegment(pool.mainOut[mainIdx], pool.main[mainIdx], toWorldY(cx, cy), toWorldY(hx, hy), segColor, thickness, opacity, useOutline)
            end
        end
        if hitType == "ball" and hBall then
            hitBallInfo = hBall; hitGhostX, hitGhostY = hx, hy; break
        elseif hitType == "pocket" then
            pocketed = true; pocketCertain = cert; pocketWorldPos = toWorldY(hx, hy); break
        elseif hitType == "rail" then
            cueBounces = cueBounces + 1
            local dot = curDx * nx + curDy * ny
            curDx = curDx - 2 * dot * nx
            curDy = curDy - 2 * dot * ny
            cx = hx + nx * 0.02
            cy = hy + ny * 0.02
        else
            break
        end
    end

    if invalidShot then
        local markPos = hitBallInfo and hitBallInfo.part.Position or (hitGhostX and toWorldY(hitGhostX, hitGhostY) or nil)
        if markPos then
            local bs, bv = WorldToScreen(markPos)
            local edgeS, edgeV = WorldToScreen(markPos + Vector3.new(BALL_RADIUS_IN * STUDS_PER_INCH, 0, 0))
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

    if hitBallInfo and hitGhostX then
        local ghostWorld = toWorldY(hitGhostX, hitGhostY)
        if showGhost then
            local gs, gv = WorldToScreen(ghostWorld)
            local edgeS, edgeV = WorldToScreen(ghostWorld + Vector3.new(BALL_RADIUS_IN * STUDS_PER_INCH, 0, 0))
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

        local ox, oy = hitBallInfo.ix - hitGhostX, hitBallInfo.iy - hitGhostY
        local oLen = math.sqrt(ox * ox + oy * oy)
        local objTravelIn = 0
        local objBounces = 0
        local objBlocked = false
        local scratchRisk = false

        if oLen > 1e-6 then
            ox, oy = ox / oLen, oy / oLen
            local ocx, ocy, odx, ody = hitBallInfo.ix, hitBallInfo.iy, ox, oy
            local objIdx = 0

            for b = 0, maxObjBounces do
                local hType, ohx, ohy, onx, ony, comboBall, cert, segIn = raycastGeom(geom, ocx, ocy, odx, ody, balls, hitBallInfo.name, true)
                objTravelIn = objTravelIn + segIn
                if showObj and objIdx < MAX_OBJ_SEGS then
                    objIdx = objIdx + 1
                    drawWorldSegment(pool.objOut[objIdx], pool.obj[objIdx], toWorldY(ocx, ocy), toWorldY(ohx, ohy), objColor, thickness, opacity, useOutline)
                end
                if hType == "pocket" then
                    pocketed = true; pocketCertain = cert; pocketWorldPos = toWorldY(ohx, ohy); break
                elseif hType == "ball" and comboBall then
                    objBlocked = true
                    if showObj then
                        local cDirX = comboBall.ix - ohx
                        local cDirY = comboBall.iy - ohy
                        local cLen = math.sqrt(cDirX * cDirX + cDirY * cDirY)
                        if cLen > 1e-6 then
                            cDirX, cDirY = cDirX / cLen, cDirY / cLen
                            local chType, chx, chy, _, _, _, cCert = raycastGeom(geom, comboBall.ix, comboBall.iy, cDirX, cDirY, balls, comboBall.name, true)
                            drawWorldSegment(pool.comboOut, pool.comboLine, toWorldY(comboBall.ix, comboBall.iy), toWorldY(chx, chy), colors.combo, thickness, opacity, useOutline)
                            if chType == "pocket" then
                                pocketed = true; pocketCertain = cCert; pocketWorldPos = toWorldY(chx, chy)
                            end
                        end
                    end
                    break
                elseif hType == "rail" then
                    objBounces = objBounces + 1
                    local dot = odx * onx + ody * ony
                    odx = odx - 2 * dot * onx
                    ody = ody - 2 * dot * ony
                    ocx = ohx + onx * 0.02
                    ocy = ohy + ony * 0.02
                else
                    break
                end
            end

            local cosT = math.clamp(curDx * ox + curDy * oy, 0.15, 1.0)
            local recPct, railLossCue, railLossObj = computeRecommendedPower(cosT, cueTravelIn, cueBounces, objTravelIn, objBounces, pocketed)

            local activePwr = livePwr or (recPct / 100)
            local vLaunch = powerToSpeed(activePwr)
            local vAtHit = speedAfterInches(vLaunch * railLossCue, cueTravelIn)
            local cueReachesBall = vAtHit > 1.0
            local sinT = math.sqrt(math.max(0, 1 - cosT * cosT))
            local vDeflect0 = vAtHit * math.max(sinT, 0.08)
            local deflectBudgetIn = cueReachesBall and rollOutInches(vDeflect0) or 0
            local vObj0 = 0.975 * vAtHit * cosT
            local objMaxReachIn = cueReachesBall and (rollOutInches(vObj0) * railLossObj) or 0

            local dot = curDx * ox + curDy * oy
            local tx, ty = curDx - dot * ox, curDy - dot * oy
            local tLen = math.sqrt(tx * tx + ty * ty)

            if not cueReachesBall and showCueStop and livePwr then
                local rem = rollOutInches(vLaunch)
                local scx, scy = stCx, stCy
                local sdx, sdy = dx, dy
                local stopX, stopY = scx, scy
                for _ = 0, maxBounces do
                    local sType, shx, shy, snx, sny, _, _, segIn = raycastGeom(geom, scx, scy, sdx, sdy, balls, "CueBall", true)
                    if rem <= segIn then
                        stopX = scx + sdx * rem
                        stopY = scy + sdy * rem
                        break
                    end
                    rem = rem - segIn
                    stopX, stopY = shx, shy
                    if sType == "rail" then
                        rem = rem * 0.62
                        local rdot = sdx * snx + sdy * sny
                        sdx = sdx - 2 * rdot * snx
                        sdy = sdy - 2 * rdot * sny
                        scx = shx + snx * 0.02
                        scy = shy + sny * 0.02
                    else
                        break
                    end
                end
                local ss, sv = WorldToScreen(toWorldY(stopX, stopY))
                if sv then
                    if useOutline then
                        pool.stopOut.Position = ss
                        pool.stopOut.Visible = true
                    end
                    pool.stopCircle.Position = ss
                    pool.stopCircle.Color = Color3.fromRGB(255, 195, 45)
                    pool.stopCircle.Visible = true
                    pool.stopInner.Position = ss
                    pool.stopInner.Color = Color3.fromRGB(255, 195, 45)
                    pool.stopInner.Visible = true
                    pool.stopText.Position = Vector2.new(ss.X, ss.Y - 18)
                    pool.stopText.Color = Color3.fromRGB(255, 195, 45)
                    pool.stopText.Text = "TOO WEAK"
                    pool.stopText.Visible = true
                end
            elseif tLen > 0.02 and (showDeflect or showCueStop) then
                tx, ty = tx / tLen, ty / tLen
                local dcx, dcy = hitGhostX, hitGhostY
                local ddx, ddy = tx, ty
                local rem = deflectBudgetIn
                local stopX, stopY = dcx, dcy
                local defIdx = 0

                if rem <= 0.1 then
                    stopX, stopY = dcx, dcy
                else
                    for _ = 0, 5 do
                        local dType, dhx, dhy, dnx, dny, _, _, segIn = raycastGeom(geom, dcx, dcy, ddx, ddy, balls, hitBallInfo.name, true)
                        if rem <= segIn then
                            stopX = dcx + ddx * rem
                            stopY = dcy + ddy * rem
                            if showDeflect and defIdx < MAX_DEFLECT_SEGS then
                                defIdx = defIdx + 1
                                drawWorldSegment(pool.deflectOut[defIdx], pool.deflect[defIdx], toWorldY(dcx, dcy), toWorldY(stopX, stopY), deflectColor, math.max(1.8, thickness * 0.8), opacity * 0.95, useOutline)
                            end
                            break
                        else
                            if showDeflect and defIdx < MAX_DEFLECT_SEGS then
                                defIdx = defIdx + 1
                                drawWorldSegment(pool.deflectOut[defIdx], pool.deflect[defIdx], toWorldY(dcx, dcy), toWorldY(dhx, dhy), deflectColor, math.max(1.8, thickness * 0.8), opacity * 0.95, useOutline)
                            end
                            rem = rem - segIn
                            stopX, stopY = dhx, dhy
                            if dType == "pocket" then
                                scratchRisk = true
                                break
                            elseif dType == "rail" then
                                rem = rem * 0.62
                                local rdot = ddx * dnx + ddy * dny
                                ddx = ddx - 2 * rdot * dnx
                                ddy = ddy - 2 * rdot * dny
                                dcx = dhx + dnx * 0.02
                                dcy = dhy + dny * 0.02
                            else
                                break
                            end
                        end
                    end
                end

                if showCueStop then
                    local stopWorld = toWorldY(stopX, stopY)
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
                        local lpPct = math.floor(livePwr * 100 + 0.5)
                        if not cueReachesBall or (pocketed and objMaxReachIn < objTravelIn + 4) then
                            pool.powerText.Text = string.format("PWR %d%% (WEAK - REC %d%%)", lpPct, recPct)
                            pool.powerText.Color = Color3.fromRGB(255, 195, 45)
                        elseif pocketed then
                            pool.powerText.Text = string.format("PWR %d%% (OK)", lpPct)
                            pool.powerText.Color = colors.pocket
                        else
                            pool.powerText.Text = string.format("PWR %d%% (REC %d%%)", lpPct, recPct)
                            pool.powerText.Color = Color3.fromRGB(0, 235, 255)
                        end
                    else
                        pool.powerText.Text = string.format("REC %d%%", recPct)
                        pool.powerText.Color = pocketed and colors.pocket or Color3.fromRGB(0, 235, 255)
                    end
                    pool.powerText.Visible = true
                end
            end
        end
    elseif showCueStop and livePwr then
        local vLaunch = powerToSpeed(livePwr)
        local rem = rollOutInches(vLaunch)
        local dcx, dcy = stCx, stCy
        local ddx, ddy = dx, dy
        local stopX, stopY = dcx, dcy
        local scratch = false
        for _ = 0, maxBounces do
            local dType, dhx, dhy, dnx, dny, _, _, segIn = raycastGeom(geom, dcx, dcy, ddx, ddy, balls, "CueBall", true)
            if rem <= segIn then
                stopX = dcx + ddx * rem
                stopY = dcy + ddy * rem
                break
            else
                rem = rem - segIn
                stopX, stopY = dhx, dhy
                if dType == "pocket" then
                    scratch = true
                    break
                elseif dType == "rail" then
                    rem = rem * 0.62
                    local rdot = ddx * dnx + ddy * dny
                    ddx = ddx - 2 * rdot * dnx
                    ddy = ddy - 2 * rdot * dny
                    dcx = dhx + dnx * 0.02
                    dcy = dhy + dny * 0.02
                else
                    break
                end
            end
        end
        local ss, sv = WorldToScreen(toWorldY(stopX, stopY))
        if sv then
            local sCol = scratch and colors.invalid or mainColor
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
            pool.stopText.Text = scratch and "SCRATCH!" or "CUE STOP"
            pool.stopText.Visible = true
        end
    end

    if showFinder and not pocketed then
        local targetB = hitBallInfo
        local px, py, gx, gy
        if targetB then
            px, py, gx, gy = findBestPocketForBall(geom, stCx, stCy, targetB, balls)
        else
            for _, b in ipairs(balls) do
                px, py, gx, gy = findBestPocketForBall(geom, stCx, stCy, b, balls)
                if px then
                    targetB = b
                    break
                end
            end
        end
        if targetB and px and gx then
            local bWorld = toWorldY(targetB.ix, targetB.iy)
            local pWorld = toWorldY(px, py)
            local gWorld = toWorldY(gx, gy)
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

local function getViewportSize()
    local cam = Workspace.CurrentCamera
    if cam and cam.ViewportSize and cam.ViewportSize.X > 100 then
        return cam.ViewportSize
    end
    return Vector2.new(1920, 1080)
end

local function getClockSeconds()
    if not LocalPlayer then return 0 end
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local hud = pg and pg:FindFirstChild("PoolHud")
    local mh = hud and hud:FindFirstChild("MultiplayerHUD")
    local tb = mh and mh:FindFirstChild("TopBar")
    local clk = tb and tb:FindFirstChild("Clock")
    local tm = clk and clk:FindFirstChild("Timer")
    if tm and tm:IsA("TextLabel") then
        return tonumber(tm.Text) or 0
    end
    return 0
end

local function readLocalTeamGroupHint()
    if not LocalPlayer then return nil end
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local hud = pg and pg:FindFirstChild("PoolHud")
    local mh = hud and hud:FindFirstChild("MultiplayerHUD")
    local tb = mh and mh:FindFirstChild("TopBar")
    local lt = tb and tb:FindFirstChild("LocalTeam")
    if not lt then return nil end
    local ltPos = lt.AbsolutePosition
    if not ltPos then return nil end
    local hasHigh, countSlots = false, 0
    for _, c in ipairs(lt:GetChildren()) do
        if c.Name == "BallSlot" and c.AbsolutePosition and c.AbsolutePosition.X > ltPos.X + 20 then
            local ball = c:FindFirstChild("Ball")
            local disc = ball and ball:FindFirstChild("NumberDisc")
            local num = disc and disc:FindFirstChild("Number")
            if num and num:IsA("TextLabel") then
                local n = tonumber(num.Text)
                if n then
                    countSlots = countSlots + 1
                    if n >= 9 and n <= 15 then
                        hasHigh = true
                    end
                end
            end
        end
    end
    if hasHigh then return "stripes" end
    if countSlots == 7 then return "solids" end
    return nil
end

local function buildCandidateList(st, rejectedIds, rejectedGroup, preferredGroup)
    if st.isNineBall then
        local lowId, lowBall = 1e9, nil
        for _, b in ipairs(st.balls) do
            if b.id and b.id < lowId then
                lowId = b.id
                lowBall = b
            end
        end
        if lowBall and not rejectedIds[lowBall.id] then
            return { lowBall }, nil
        end
        return {}, nil
    end

    local solids, stripes = {}, {}
    local eightBall = nil
    for _, b in ipairs(st.balls) do
        if b.id and not rejectedIds[b.id] then
            if b.id >= 1 and b.id <= 7 then
                table.insert(solids, b)
            elseif b.id >= 9 and b.id <= 15 then
                table.insert(stripes, b)
            elseif b.id == 8 then
                eightBall = b
            end
        end
    end

    local hint = preferredGroup or readLocalTeamGroupHint()
    if rejectedGroup == "solids" then
        hint = "stripes"
    elseif rejectedGroup == "stripes" then
        hint = "solids"
    end

    local eightEligible = (#solids == 0 and #stripes == 0)
        or (hint == "solids" and #solids == 0)
        or (hint == "stripes" and #stripes == 0)

    local list = {}
    if eightEligible and eightBall then
        table.insert(list, eightBall)
    end
    if hint == "solids" then
        for _, b in ipairs(solids) do table.insert(list, b) end
        if rejectedGroup ~= "stripes" then
            for _, b in ipairs(stripes) do table.insert(list, b) end
        end
    elseif hint == "stripes" then
        for _, b in ipairs(stripes) do table.insert(list, b) end
        if rejectedGroup ~= "solids" then
            for _, b in ipairs(solids) do table.insert(list, b) end
        end
    else
        if rejectedGroup ~= "solids" then
            for _, b in ipairs(solids) do table.insert(list, b) end
        end
        if rejectedGroup ~= "stripes" then
            for _, b in ipairs(stripes) do table.insert(list, b) end
        end
    end
    return list, hint
end

local function isInsideTableClear(st, gx, gy)
    return math.abs(gx) < st.halfL - BALL_RADIUS_IN - 0.1
        and math.abs(gy) < st.halfW - BALL_RADIUS_IN - 0.1
end

local function computeDirectCandidate(st, b, p, groupBonus)
    local ox = p.x - b.ix
    local oy = p.y - b.iy
    local oDist = math.sqrt(ox * ox + oy * oy)
    if oDist < 0.6 then return nil end
    local odx, ody = ox / oDist, oy / oDist

    local hType, hx, hy, _, _, _, cert = raycastGeom(st.geom, b.ix, b.iy, odx, ody, st.balls, b.name, true)
    if hType ~= "pocket" or math.abs(hx - p.x) >= 2.8 or math.abs(hy - p.y) >= 2.8 then
        return nil
    end

    local gx = b.ix - odx * (BALL_RADIUS_IN * 2)
    local gy = b.iy - ody * (BALL_RADIUS_IN * 2)
    if not isInsideTableClear(st, gx, gy) then
        return nil
    end

    local cx, cy = gx - st.cx, gy - st.cy
    local cDist = math.sqrt(cx * cx + cy * cy)
    if cDist < 0.35 then return nil end
    local cdx, cdy = cx / cDist, cy / cDist

    local cosT = cdx * odx + cdy * ody
    if cosT < 0.22 then return nil end

    local chType, chx, chy, _, _, chBall = raycastGeom(st.geom, st.cx, st.cy, cdx, cdy, st.balls, "CueBall", true)
    if chType ~= "ball" or not chBall or chBall.name ~= b.name then
        return nil
    end
    local gErrSq = (chx - gx) * (chx - gx) + (chy - gy) * (chy - gy)
    if gErrSq > 0.25 then
        return nil
    end

    local recPct, railLossCue = computeRecommendedPower(cosT, cDist, 0, oDist, 0, true, 26.0)
    local pwr = math.clamp(recPct / 100, 0.16, 0.92)
    local vAtHit = speedAfterInches(powerToSpeed(pwr) * railLossCue, cDist)
    local scratch = checkDeflectScratch(st.geom, st.balls, b.name, gx, gy, cdx, cdy, odx, ody, vAtHit, cosT)

    if scratch then
        local slowPct = computeRecommendedPower(cosT, cDist, 0, oDist, 0, true, 16.0)
        local slowPwr = math.clamp(slowPct / 100, 0.13, 0.84)
        local vAtHitSlow = speedAfterInches(powerToSpeed(slowPwr) * railLossCue, cDist)
        if vAtHitSlow > 5.0 and not checkDeflectScratch(st.geom, st.balls, b.name, gx, gy, cdx, cdy, odx, ody, vAtHitSlow, cosT) then
            pwr = slowPwr
            scratch = false
        end
    end

    local score = cosT * 24 + (cert and 10 or 0) - (cDist + oDist) * 0.08 + groupBonus - (scratch and 600 or 0)
    return {
        dirX = cdx,
        dirY = cdy,
        power = pwr,
        ballId = b.id,
        pocketX = p.x,
        pocketY = p.y,
        scratch = scratch,
        score = score,
        gx = gx,
        gy = gy,
        odx = odx,
        ody = ody
    }
end

local function computeBankCandidate(st, b, p, groupBonus)
    local rx = st.halfL - BALL_RADIUS_IN
    local ry = st.halfW - BALL_RADIUS_IN
    local mirrors = {
        { x = 2 * rx - p.x, y = p.y },
        { x = -2 * rx - p.x, y = p.y },
        { x = p.x, y = 2 * ry - p.y },
        { x = p.x, y = -2 * ry - p.y }
    }
    local best = nil
    for _, mp in ipairs(mirrors) do
        local ox, oy = mp.x - b.ix, mp.y - b.iy
        local oLen = math.sqrt(ox * ox + oy * oy)
        if oLen > 2.0 then
            local odx, ody = ox / oLen, oy / oLen
            local h1, hx1, hy1, nx1, ny1, _, _, seg1 = raycastGeom(st.geom, b.ix, b.iy, odx, ody, st.balls, b.name, true)
            if h1 == "rail" then
                local rdot = odx * nx1 + ody * ny1
                local rdx = odx - 2 * rdot * nx1
                local rdy = ody - 2 * rdot * ny1
                local h2, hx2, hy2, _, _, _, cert2, seg2 = raycastGeom(st.geom, hx1 + nx1 * 0.02, hy1 + ny1 * 0.02, rdx, rdy, st.balls, b.name, true)
                if h2 == "pocket" and math.abs(hx2 - p.x) < 2.8 and math.abs(hy2 - p.y) < 2.8 then
                    local gx = b.ix - odx * (BALL_RADIUS_IN * 2)
                    local gy = b.iy - ody * (BALL_RADIUS_IN * 2)
                    if isInsideTableClear(st, gx, gy) then
                        local cx, cy = gx - st.cx, gy - st.cy
                        local cDist = math.sqrt(cx * cx + cy * cy)
                        if cDist >= 0.35 then
                            local cdx, cdy = cx / cDist, cy / cDist
                            local cosT = cdx * odx + cdy * ody
                            if cosT >= 0.32 then
                                local chType, chx, chy, _, _, chBall = raycastGeom(st.geom, st.cx, st.cy, cdx, cdy, st.balls, "CueBall", true)
                                if chType == "ball" and chBall and chBall.name == b.name and ((chx - gx) ^ 2 + (chy - gy) ^ 2 <= 0.25) then
                                    local objTravel = seg1 + seg2
                                    local recPct, railLossCue = computeRecommendedPower(cosT, cDist, 0, objTravel, 1, true, 24.0)
                                    local pwr = math.clamp(recPct / 100, 0.22, 0.94)
                                    local vAtHit = speedAfterInches(powerToSpeed(pwr) * railLossCue, cDist)
                                    local scratch = checkDeflectScratch(st.geom, st.balls, b.name, gx, gy, cdx, cdy, odx, ody, vAtHit, cosT)
                                    local score = cosT * 14 + (cert2 and 5 or 0) - (cDist + objTravel) * 0.06 + groupBonus - (scratch and 600 or 0)
                                    if not best or score > best.score then
                                        best = {
                                            dirX = cdx,
                                            dirY = cdy,
                                            power = pwr,
                                            ballId = b.id,
                                            pocketX = p.x,
                                            pocketY = p.y,
                                            scratch = scratch,
                                            score = score
                                        }
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

local function pickAutoShot(st, rejectedIds, rejectedGroup, preferredGroup, isBreak)
    local candidates, hint = buildCandidateList(st, rejectedIds, rejectedGroup, preferredGroup)
    if #candidates == 0 then return nil, nil end

    if isBreak then
        local apex = nil
        local bestX = 1e9
        for _, b in ipairs(candidates) do
            if b.id == 1 then
                apex = b
                break
            elseif b.ix > 0 and b.ix < bestX then
                bestX = b.ix
                apex = b
            end
        end
        apex = apex or candidates[1]
        local vx, vy = apex.ix - st.cx, apex.iy - st.cy
        local vLen = math.sqrt(vx * vx + vy * vy)
        if vLen > 0.5 then
            return {
                dirX = vx / vLen,
                dirY = vy / vLen,
                power = 0.96,
                ballId = apex.id,
                scratch = false,
                score = 100
            }, false
        end
    end

    local bestClean, bestScratch = nil, nil
    for _, b in ipairs(candidates) do
        local bonus = 0
        if hint == "solids" and b.id >= 1 and b.id <= 7 then
            bonus = 8
        elseif hint == "stripes" and b.id >= 9 and b.id <= 15 then
            bonus = 8
        end
        for _, p in ipairs(st.geom.pockets) do
            local cand = computeDirectCandidate(st, b, p, bonus)
            if cand then
                if not cand.scratch then
                    if not bestClean or cand.score > bestClean.score then
                        bestClean = cand
                    end
                else
                    if not bestScratch or cand.score > bestScratch.score then
                        bestScratch = cand
                    end
                end
            end
        end
    end
    if bestClean then return bestClean, false end

    local bestBank = nil
    for _, b in ipairs(candidates) do
        local bonus = 0
        if hint == "solids" and b.id >= 1 and b.id <= 7 then
            bonus = 8
        elseif hint == "stripes" and b.id >= 9 and b.id <= 15 then
            bonus = 8
        end
        for _, p in ipairs(st.geom.pockets) do
            local bc = computeBankCandidate(st, b, p, bonus)
            if bc and not bc.scratch then
                if not bestBank or bc.score > bestBank.score then
                    bestBank = bc
                end
            end
        end
    end
    if bestBank then return bestBank, false end

    return bestScratch, true
end

local function pickFallbackShot(st, rejectedIds, rejectedGroup, preferredGroup)
    local candidates = buildCandidateList(st, rejectedIds, rejectedGroup, preferredGroup)
    if #candidates == 0 then return nil end

    local rx = st.halfL - BALL_RADIUS_IN
    local ry = st.halfW - BALL_RADIUS_IN
    for _, b in ipairs(candidates) do
        local mirrors = {
            { x = 2 * rx - st.cx, y = st.cy },
            { x = -2 * rx - st.cx, y = st.cy },
            { x = st.cx, y = 2 * ry - st.cy },
            { x = st.cx, y = -2 * ry - st.cy }
        }
        for _, mc in ipairs(mirrors) do
            local kx, ky = b.ix - mc.x, b.iy - mc.y
            local kLen = math.sqrt(kx * kx + ky * ky)
            if kLen > 1.0 then
                local kdx, kdy = kx / kLen, ky / kLen
                local h1, hx1, hy1, nx1, ny1 = raycastGeom(st.geom, st.cx, st.cy, kdx, kdy, st.balls, "CueBall", true)
                if h1 == "rail" then
                    local rdot = kdx * nx1 + kdy * ny1
                    local rdx = kdx - 2 * rdot * nx1
                    local rdy = kdy - 2 * rdot * ny1
                    local h2, _, _, _, _, hBall2 = raycastGeom(st.geom, hx1 + nx1 * 0.02, hy1 + ny1 * 0.02, rdx, rdy, st.balls, "CueBall", true)
                    if h2 == "ball" and hBall2 and hBall2.name == b.name then
                        return { dirX = kdx, dirY = kdy, power = 0.44, ballId = b.id }
                    end
                end
            end
        end
    end

    local bestDirect, bestDist = nil, 1e9
    for _, b in ipairs(candidates) do
        local vx, vy = b.ix - st.cx, b.iy - st.cy
        local vLen = math.sqrt(vx * vx + vy * vy)
        if vLen > 0.5 then
            local vdx, vdy = vx / vLen, vy / vLen
            local ht, _, _, _, _, hBall = raycastGeom(st.geom, st.cx, st.cy, vdx, vdy, st.balls, "CueBall", true)
            if ht == "ball" and hBall and hBall.name == b.name and vLen < bestDist then
                bestDist = vLen
                bestDirect = { dirX = vdx, dirY = vdy, power = 0.34, ballId = b.id }
            end
        end
    end
    if bestDirect then return bestDirect end

    local b = candidates[1]
    local vx, vy = b.ix - st.cx, b.iy - st.cy
    local vLen = math.sqrt(vx * vx + vy * vy)
    if vLen > 0.1 then
        return { dirX = vx / vLen, dirY = vy / vLen, power = 0.42, ballId = b.id }
    end
    return nil
end

local function tryPlacementMove(st, cueBall, candidates)
    local bestScore, bestPx, bestPy = -1e9, nil, nil
    for _, b in ipairs(candidates) do
        for _, p in ipairs(st.geom.pockets) do
            local ox, oy = p.x - b.ix, p.y - b.iy
            local oDist = math.sqrt(ox * ox + oy * oy)
            if oDist > 0.6 then
                local odx, ody = ox / oDist, oy / oDist
                local hType, hx, hy = raycastGeom(st.geom, b.ix, b.iy, odx, ody, st.balls, b.name, true)
                if hType == "pocket" and math.abs(hx - p.x) < 2.8 and math.abs(hy - p.y) < 2.8 then
                    local gx = b.ix - odx * (BALL_RADIUS_IN * 2)
                    local gy = b.iy - ody * (BALL_RADIUS_IN * 2)
                    if isInsideTableClear(st, gx, gy) then
                        for _, gap in ipairs({ 9.0, 14.0, 20.0 }) do
                            local px = gx - odx * gap
                            local py = gy - ody * gap
                            if math.abs(px) <= st.halfL - 2.3 and math.abs(py) <= st.halfW - 2.3 then
                                local clear = true
                                for _, other in ipairs(st.balls) do
                                    local dxo, dyo = px - other.ix, py - other.iy
                                    if dxo * dxo + dyo * dyo < (BALL_RADIUS_IN * 2.45) ^ 2 then
                                        clear = false
                                        break
                                    end
                                end
                                if clear then
                                    local chType, chx, chy, _, _, chBall = raycastGeom(st.geom, px, py, odx, ody, st.balls, "CueBall", true)
                                    if chType == "ball" and chBall and chBall.name == b.name and ((chx - gx) ^ 2 + (chy - gy) ^ 2 <= 0.25) then
                                        local sc = 20 - oDist * 0.08 - gap * 0.05
                                        if sc > bestScore then
                                            bestScore = sc
                                            bestPx, bestPy = px, py
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    if not bestPx then return false end

    local cbS, cbV = WorldToScreen(cueBall.Position)
    local dstW = st.toWorldY(bestPx, bestPy)
    local dstS, dstV = WorldToScreen(dstW)
    if not cbV or not dstV then return false end

    local oldPos = cueBall.Position
    local dxS, dyS = dstS.X - cbS.X, dstS.Y - cbS.Y
    local sLen = math.sqrt(dxS * dxS + dyS * dyS)
    if sLen < 4 then return false end

    mousemoveabs(cbS.X, cbS.Y)
    task.wait(0.03)
    mouse1press()
    task.wait(0.03)

    local pStep = math.min(24, sLen)
    mousemoverel(math.floor(dxS / sLen * pStep + 0.5), math.floor(dyS / sLen * pStep + 0.5))
    task.wait(0.08)

    local dPos = cueBall.Position - oldPos
    if math.sqrt(dPos.X * dPos.X + dPos.Z * dPos.Z) < 0.035 then
        pcall(mouse1release)
        return false
    end

    for _ = 1, 10 do
        if _G.INF_LINE_VER ~= SCRIPT_VER or UI.GetValue("inf_auto_play") ~= true or not isrbxactive() then
            break
        end
        local curS, curV = WorldToScreen(cueBall.Position)
        local remW = dstW - cueBall.Position
        if math.sqrt(remW.X * remW.X + remW.Z * remW.Z) < 0.22 or not curV then
            break
        end
        local dT = dstS
        local sx, sy = dT.X - curS.X, dT.Y - curS.Y
        local sl = math.sqrt(sx * sx + sy * sy)
        if sl < 4 then break end
        mousemoverel(math.clamp(math.floor(sx * 0.72 + 0.5), -60, 60), math.clamp(math.floor(sy * 0.72 + 0.5), -60, 60))
        task.wait(0.04)
    end

    pcall(mouse1release)
    task.wait(0.14)
    return true
end

local function aimToDirection(cloth, ballsFolder, cueBall, cuePart, targetDx, targetDy)
    local vp = getViewportSize()
    local anchorX = math.floor(vp.X * 0.42)
    local anchorY = math.floor(vp.Y * 0.56)
    local curX = anchorX

    mousemoveabs(anchorX, anchorY)
    task.wait(0.03)
    mouse1press()
    task.wait(0.03)

    local held = true
    local aimSign = -1
    local pxPerRad = 85.0
    local kpScale = 0.72
    local prevErr = nil
    local lastStep = 0
    local converged = false

    for _ = 1, 36 do
        if _G.INF_LINE_VER ~= SCRIPT_VER or UI.GetValue("inf_auto_play") ~= true or not isrbxactive() then
            break
        end
        local _, cueVis = getCueStickInfo()
        if not cueVis then break end

        local st = collectTableState(cloth, ballsFolder, cueBall, cuePart)
        if not st then break end

        local cross = st.dx * targetDy - st.dy * targetDx
        local dot = st.dx * targetDx + st.dy * targetDy
        local err = math.atan2(cross, dot)

        if math.abs(err) <= 0.0024 then
            converged = true
            break
        end

        if prevErr and math.abs(lastStep) >= 3 then
            if math.abs(err) > math.abs(prevErr) + 0.005 and math.abs(prevErr) < 2.6 then
                aimSign = -aimSign
            end
            if err * prevErr < 0 and math.abs(prevErr) < 0.14 then
                kpScale = math.max(0.32, kpScale * 0.65)
            end
            local dErr = err - prevErr
            while dErr > math.pi do dErr = dErr - 2 * math.pi end
            while dErr < -math.pi do dErr = dErr + 2 * math.pi end
            if math.abs(dErr) > 0.0015 and math.abs(err) < math.abs(prevErr) then
                pxPerRad = math.clamp(math.abs(lastStep / dErr), 30.0, 320.0)
            end
        end

        local mag = math.clamp(math.abs(err) * pxPerRad * kpScale, 1.0, 75.0)
        local rawStep = (err >= 0 and 1 or -1) * aimSign * mag
        local stepInt = rawStep >= 0 and math.max(1, math.floor(rawStep + 0.5)) or math.min(-1, math.ceil(rawStep - 0.5))

        if curX + stepInt < 90 or curX + stepInt > vp.X - 210 then
            if held then
                pcall(mouse1release)
                held = false
            end
            task.wait(0.02)
            curX = anchorX
            mousemoveabs(anchorX, anchorY)
            task.wait(0.02)
            mouse1press()
            held = true
            task.wait(0.02)
        end

        prevErr = err
        lastStep = stepInt
        curX = curX + stepInt
        mousemoverel(stepInt, 0)
        task.wait(0.026)
    end

    if held then
        pcall(mouse1release)
    end
    task.wait(0.05)

    local finalSt = collectTableState(cloth, ballsFolder, cueBall, cuePart)
    if finalSt then
        local ferr = math.abs(math.atan2(finalSt.dx * targetDy - finalSt.dy * targetDx, finalSt.dx * targetDx + finalSt.dy * targetDy))
        return ferr <= 0.015 or converged
    end
    return converged
end

local function pullPowerBarAndShoot(targetPower)
    if not LocalPlayer then return false end
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local hud = pg and pg:FindFirstChild("PoolHud")
    local pb = hud and hud:FindFirstChild("PowerBar")
    local pos = pb and pb.AbsolutePosition
    if not pos or pos.X <= 0 then return false end

    local vp = getViewportSize()
    local bx = math.clamp(math.floor(pos.X + 26), 10, vp.X - 10)
    local by = math.clamp(math.floor(pos.Y + 34), 10, vp.Y - 60)
    local tgt = math.clamp(targetPower, 0.08, 1.0)

    mousemoveabs(bx, by)
    task.wait(0.03)
    mouse1press()
    task.wait(0.04)

    local held = true
    local curY = by

    for _ = 1, 100 do
        if _G.INF_LINE_VER ~= SCRIPT_VER or UI.GetValue("inf_auto_play") ~= true or not isrbxactive() then
            break
        end
        local _, cueVis = getCueStickInfo()
        if not cueVis then break end

        local live = getLivePower()
        if live and live >= tgt - 0.014 and live <= tgt + 0.03 then
            task.wait(0.03)
            pcall(mouse1release)
            held = false
            return true
        elseif live and live > tgt + 0.03 then
            if curY > by + 4 then
                curY = curY - 3
                mousemoverel(0, -3)
            else
                task.wait(0.02)
                pcall(mouse1release)
                held = false
                return true
            end
        else
            local diff = tgt - (live or 0)
            local stepY = diff > 0.25 and 16 or (diff > 0.08 and 8 or (diff > 0.025 and 3 or 1))
            if curY + stepY < vp.Y - 10 then
                curY = curY + stepY
                mousemoverel(0, stepY)
            else
                task.wait(0.02)
                pcall(mouse1release)
                held = false
                return true
            end
        end
        task.wait(0.025)
    end

    if held then
        pcall(mouse1release)
    end
    return true
end

task.spawn(function()
    local lastInMatch = false
    local lastCueVis = false
    local lastBallCount = 0
    local preferredGroup = nil
    local rejectedGroup = nil
    local rejectedIds = {}
    local triedPlacement = false
    local lastPocketCallTime = 0

    while _G.INF_LINE_VER == SCRIPT_VER do
        if UI.GetValue("inf_auto_play") ~= true then
            lastCueVis = false
            task.wait(0.25)
        else
            local _, cueVis, inMatch = getCueStickInfo()
            if not inMatch then
                lastInMatch = false
                lastCueVis = false
                preferredGroup = nil
                rejectedGroup = nil
                rejectedIds = {}
                triedPlacement = false
                lastBallCount = 0
                task.wait(0.3)
            elseif not isrbxactive() then
                task.wait(0.25)
            else
                local tbl, cloth, ballsFolder, cueBall, cuePart = findActiveTableAndBalls()
                if cueVis and tbl and cloth and ballsFolder and cueBall and cuePart then
                    local st = collectTableState(cloth, ballsFolder, cueBall, cuePart)
                    if st then
                        local curCount = #st.balls
                        if (not lastInMatch) or curCount > lastBallCount + 2 then
                            preferredGroup = nil
                            rejectedGroup = nil
                            rejectedIds = {}
                        end
                        lastInMatch = true
                        lastBallCount = curCount

                        if not lastCueVis then
                            rejectedIds = {}
                            triedPlacement = false
                        end
                        lastCueVis = true

                        local isBreak = (st.isNineBall and curCount >= 8 and st.cx < -st.halfL * 0.25)
                            or (not st.isNineBall and curCount >= 14 and st.cx < -st.halfL * 0.25)

                        local shot, needFallback = pickAutoShot(st, rejectedIds, rejectedGroup, preferredGroup, isBreak)

                        if needFallback then
                            if not triedPlacement and not isBreak then
                                triedPlacement = true
                                local candidates = buildCandidateList(st, rejectedIds, rejectedGroup, preferredGroup)
                                if tryPlacementMove(st, cueBall, candidates) then
                                    st = collectTableState(cloth, ballsFolder, cueBall, cuePart)
                                    if st then
                                        shot, needFallback = pickAutoShot(st, rejectedIds, rejectedGroup, preferredGroup, false)
                                    end
                                end
                            end
                            if needFallback and st then
                                local fb = pickFallbackShot(st, rejectedIds, rejectedGroup, preferredGroup)
                                if fb then
                                    shot = fb
                                end
                            end
                        end

                        if shot then
                            local aimed = aimToDirection(cloth, ballsFolder, cueBall, cuePart, shot.dirX, shot.dirY)
                            if aimed and UI.GetValue("inf_auto_play") == true then
                                task.wait(0.09)
                                if isShotInvalid() then
                                    if shot.ballId then
                                        rejectedIds[shot.ballId] = true
                                        if not st.isNineBall then
                                            if shot.ballId >= 1 and shot.ballId <= 7 then
                                                rejectedGroup = "solids"
                                                preferredGroup = "stripes"
                                            elseif shot.ballId >= 9 and shot.ballId <= 15 then
                                                rejectedGroup = "stripes"
                                                preferredGroup = "solids"
                                            end
                                        end
                                    end
                                else
                                    if not st.isNineBall and not rejectedGroup and shot.ballId and shot.ballId ~= 8 then
                                        if shot.ballId >= 1 and shot.ballId <= 7 then
                                            preferredGroup = "solids"
                                        elseif shot.ballId >= 9 and shot.ballId <= 15 then
                                            preferredGroup = "stripes"
                                        end
                                    end
                                    local _, stillCueVis = getCueStickInfo()
                                    if stillCueVis and isrbxactive() and UI.GetValue("inf_auto_play") == true then
                                        pullPowerBarAndShoot(shot.power)
                                        local t0 = os.clock()
                                        while _G.INF_LINE_VER == SCRIPT_VER and os.clock() - t0 < 2.5 do
                                            local _, cv2 = getCueStickInfo()
                                            if not cv2 then break end
                                            task.wait(0.1)
                                        end
                                        lastCueVis = false
                                        task.wait(0.4)
                                    end
                                end
                            end
                        else
                            task.wait(0.2)
                        end
                    else
                        task.wait(0.15)
                    end
                else
                    lastCueVis = false
                    if inMatch and not cueVis and tbl and cloth and ballsFolder and cueBall and cuePart then
                        local clk = getClockSeconds()
                        if clk > 0 and os.clock() - lastPocketCallTime > 2.0 then
                            local st = collectTableState(cloth, ballsFolder, cueBall, cuePart)
                            if st and not st.isNineBall then
                                local cands = buildCandidateList(st, rejectedIds, rejectedGroup, preferredGroup)
                                if #cands > 0 and cands[1].id == 8 then
                                    local b8 = cands[1]
                                    local px, py = findBestPocketForBall(st.geom, st.cx, st.cy, b8, st.balls)
                                    if not px then
                                        px, py = st.geom.pockets[1].x, st.geom.pockets[1].y
                                    end
                                    local ps, pv = WorldToScreen(st.toWorldY(px, py))
                                    if pv and isrbxactive() then
                                        lastPocketCallTime = os.clock()
                                        mousemoveabs(math.floor(ps.X), math.floor(ps.Y))
                                        task.wait(0.03)
                                        mouse1click()
                                    end
                                end
                            end
                        end
                    end
                    task.wait(0.12)
                end
            end
        end
    end
end)

task.spawn(function()
    local function tryLeaveResultScreen()
        if not LocalPlayer then return false end
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local hud = pg and pg:FindFirstChild("PoolHud")
        local rs = hud and hud:FindFirstChild("ResultScreen")
        if not rs then return false end
        local children = rs:GetChildren()
        if #children == 0 then return false end
        local btn = nil
        for _, d in ipairs(rs:GetDescendants()) do
            if d:IsA("TextButton") and (d.Name == "Lobby" or d.Name == "Leave") then
                btn = d
                break
            end
        end
        if not btn then return false end
        task.wait(1.8)
        if _G.INF_LINE_VER ~= SCRIPT_VER or UI.GetValue("inf_auto_join") ~= true then
            return true
        end
        local net = ReplicatedStorage:FindFirstChild("Net")
        local reqLeave = net and net:FindFirstChild("RequestLeave")
        if reqLeave then
            pcall(function() reqLeave:FireServer() end)
        end
        task.wait(0.3)
        if btn.AbsolutePosition and btn.AbsolutePosition.X > 10 and isrbxactive() then
            mousemoveabs(math.floor(btn.AbsolutePosition.X + 40), math.floor(btn.AbsolutePosition.Y + 18))
            task.wait(0.03)
            mouse1click()
        end
        task.wait(1.2)
        return true
    end

    while _G.INF_LINE_VER == SCRIPT_VER do
        if UI.GetValue("inf_auto_join") ~= true then
            task.wait(0.4)
        else
            local _, _, inMatch = getCueStickInfo()
            if inMatch then
                if not tryLeaveResultScreen() then
                    task.wait(0.6)
                end
            else
                local char = LocalPlayer and LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local tz = Workspace:FindFirstChild("TableZones")
                if hrp and tz then
                    local hrpPos = hrp.Position
                    local onPad = nil
                    local waitPad = nil
                    local waitDist = 1e9
                    local emptyPad = nil
                    local emptyDist = 1e9

                    for _, pad in ipairs(tz:GetChildren()) do
                        if pad:IsA("BasePart") and string.find(pad.Name, "QueuePad") then
                            local teamSize = pad:GetAttribute("TeamSize")
                            local cap = pad:GetAttribute("Capacity")
                            local cnt = pad:GetAttribute("Count") or 0
                            local full = pad:GetAttribute("Full") == true
                            if teamSize == 1 and cap == 2 and not full then
                                local pp = pad.Position
                                local dx = hrpPos.X - pp.X
                                local dz = hrpPos.Z - pp.Z
                                local dy = math.abs(hrpPos.Y - pp.Y)
                                local dist = math.sqrt(dx * dx + dz * dz)
                                local isStandingHere = math.abs(dx) <= 5.0 and math.abs(dz) <= 10.5 and dy <= 5.5 and cnt >= 1
                                if isStandingHere then
                                    onPad = pad
                                elseif cnt == 1 then
                                    if dist < waitDist then
                                        waitDist = dist
                                        waitPad = pad
                                    end
                                elseif cnt == 0 then
                                    if dist < emptyDist then
                                        emptyDist = dist
                                        emptyPad = pad
                                    end
                                end
                            end
                        end
                    end

                    if waitPad then
                        local wp = waitPad.Position
                        pcall(function() hrp.CFrame = CFrame.new(wp.X, wp.Y + 3.2, wp.Z) end)
                        task.wait(1.2)
                    elseif not onPad and emptyPad then
                        local ep = emptyPad.Position
                        pcall(function() hrp.CFrame = CFrame.new(ep.X, ep.Y + 3.2, ep.Z) end)
                        task.wait(1.2)
                    else
                        task.wait(0.75)
                    end
                else
                    task.wait(0.5)
                end
            end
        end
    end
end)

print("[8ball hub] Loaded.")
