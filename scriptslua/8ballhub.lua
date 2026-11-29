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
local DEFAULT_BALL_R = 0.1944
local CORNER_POCKET_R = 0.42
local SIDE_POCKET_R = 0.44
local MAX_RAY_DIST = 40.0

local colors = {
    main    = Color3.fromRGB(255, 235, 0),
    ghost   = Color3.fromRGB(255, 255, 255),
    obj     = Color3.fromRGB(255, 65, 50),
    deflect = Color3.fromRGB(210, 90, 255),
    pocket  = Color3.fromRGB(0, 255, 110),
}

local OUTLINE_COLOR = Color3.fromRGB(10, 12, 18)

local function safeColor(c, fallback)
    if typeof(c) == "Color3" then
        return c
    end
    return fallback
end

local MAX_MAIN_SEGS = 16
local MAX_OBJ_SEGS = 8
local MAX_DEFLECT_SEGS = 4

local hudX, hudY = 24, 24
local hudW, hudH = 248, 74
local dragging = false
local dragOffX, dragOffY = 0, 0

local pool = {
    mainOut = {}, main = {},
    objOut = {}, obj = {},
    deflectOut = {}, deflect = {},
    ghostOut = nil, ghostCircle = nil, ghostInner = nil,
    pocketOut = nil, pocketRing = nil,
    hudBg = nil, hudHeader = nil, hudBorder = nil, hudAccent = nil,
    hudDivider = nil, hudDot = nil, hudTitle = nil, hudBadge = nil,
    hudRow1 = nil, hudRow2 = nil,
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

pool.pocketOut = makeCircle(15, false, 5.0, OUTLINE_COLOR)
pool.pocketRing = makeCircle(15, false, 2.8, colors.pocket)

pool.hudBg = Drawing.new("Square")
pool.hudBg.Visible = false
pool.hudBg.Filled = true
pool.hudBg.Color = Color3.fromRGB(13, 15, 22)
pool.hudBg.Transparency = 0.90
pool.hudBg.Size = Vector2.new(hudW, hudH)

pool.hudHeader = Drawing.new("Square")
pool.hudHeader.Visible = false
pool.hudHeader.Filled = true
pool.hudHeader.Color = Color3.fromRGB(20, 24, 36)
pool.hudHeader.Transparency = 0.95
pool.hudHeader.Size = Vector2.new(hudW, 26)

pool.hudBorder = Drawing.new("Square")
pool.hudBorder.Visible = false
pool.hudBorder.Filled = false
pool.hudBorder.Thickness = 1.2
pool.hudBorder.Color = Color3.fromRGB(48, 56, 76)
pool.hudBorder.Transparency = 0.95
pool.hudBorder.Size = Vector2.new(hudW, hudH)

pool.hudAccent = Drawing.new("Square")
pool.hudAccent.Visible = false
pool.hudAccent.Filled = true
pool.hudAccent.Color = colors.main
pool.hudAccent.Transparency = 1
pool.hudAccent.Size = Vector2.new(3, hudH)

pool.hudDivider = Drawing.new("Line")
pool.hudDivider.Visible = false
pool.hudDivider.Thickness = 1
pool.hudDivider.Color = Color3.fromRGB(40, 46, 64)
pool.hudDivider.Transparency = 0.9

pool.hudDot = Drawing.new("Circle")
pool.hudDot.Visible = false
pool.hudDot.Filled = true
pool.hudDot.Radius = 3.5
pool.hudDot.NumSides = 16
pool.hudDot.Transparency = 1
pool.hudDot.Color = colors.pocket

pool.hudTitle = Drawing.new("Text")
pool.hudTitle.Visible = false
pool.hudTitle.Size = 14
pool.hudTitle.Center = false
pool.hudTitle.Outline = true
pool.hudTitle.Color = Color3.fromRGB(245, 248, 255)
pool.hudTitle.Text = "8BALL HUB"

pool.hudBadge = Drawing.new("Text")
pool.hudBadge.Visible = false
pool.hudBadge.Size = 12
pool.hudBadge.Center = false
pool.hudBadge.Outline = true
pool.hudBadge.Color = colors.main
pool.hudBadge.Text = "IDLE"

pool.hudRow1 = Drawing.new("Text")
pool.hudRow1.Visible = false
pool.hudRow1.Size = 13
pool.hudRow1.Center = false
pool.hudRow1.Outline = true
pool.hudRow1.Color = Color3.fromRGB(220, 228, 242)
pool.hudRow1.Text = "Waiting for your turn..."

pool.hudRow2 = Drawing.new("Text")
pool.hudRow2.Visible = false
pool.hudRow2.Size = 12
pool.hudRow2.Center = false
pool.hudRow2.Outline = true
pool.hudRow2.Color = Color3.fromRGB(145, 160, 185)
pool.hudRow2.Text = "Drag HUD to reposition"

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
    pcall(function() pool.pocketOut:Remove() end)
    pcall(function() pool.pocketRing:Remove() end)
    pcall(function() pool.hudBg:Remove() end)
    pcall(function() pool.hudHeader:Remove() end)
    pcall(function() pool.hudBorder:Remove() end)
    pcall(function() pool.hudAccent:Remove() end)
    pcall(function() pool.hudDivider:Remove() end)
    pcall(function() pool.hudDot:Remove() end)
    pcall(function() pool.hudTitle:Remove() end)
    pcall(function() pool.hudBadge:Remove() end)
    pcall(function() pool.hudRow1:Remove() end)
    pcall(function() pool.hudRow2:Remove() end)
end

local function setHudVisible(vis)
    pool.hudBg.Visible = vis
    pool.hudHeader.Visible = vis
    pool.hudBorder.Visible = vis
    pool.hudAccent.Visible = vis
    pool.hudDivider.Visible = vis
    pool.hudDot.Visible = vis
    pool.hudTitle.Visible = vis
    pool.hudBadge.Visible = vis
    pool.hudRow1.Visible = vis
    pool.hudRow2.Visible = vis
end

local function updateHudLayout(accentCol, dotCol, badgeText, row1Text, row2Text, row2Col)
    if Mouse and isrbxactive() then
        local mx, my = Mouse.X, Mouse.Y
        local lmb = iskeypressed(0x01)
        if lmb then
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
    pool.hudHeader.Position = Vector2.new(hudX, hudY)
    pool.hudBorder.Position = Vector2.new(hudX, hudY)
    pool.hudAccent.Position = Vector2.new(hudX, hudY)
    pool.hudAccent.Color = accentCol

    pool.hudDivider.From = Vector2.new(hudX + 3, hudY + 26)
    pool.hudDivider.To = Vector2.new(hudX + hudW, hudY + 26)

    pool.hudDot.Position = Vector2.new(hudX + 14, hudY + 13)
    pool.hudDot.Color = dotCol

    pool.hudTitle.Position = Vector2.new(hudX + 24, hudY + 6)
    pool.hudBadge.Position = Vector2.new(hudX + hudW - 64, hudY + 7)
    pool.hudBadge.Color = accentCol
    pool.hudBadge.Text = badgeText

    pool.hudRow1.Position = Vector2.new(hudX + 12, hudY + 33)
    pool.hudRow1.Text = row1Text

    pool.hudRow2.Position = Vector2.new(hudX + 12, hudY + 51)
    pool.hudRow2.Color = row2Col or Color3.fromRGB(145, 160, 185)
    pool.hudRow2.Text = row2Text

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
    pool.pocketOut.Visible = false
    pool.pocketRing.Visible = false
end

local CONFIG_IDS = {
    "inf_enabled", "inf_ghost", "inf_obj_line", "inf_cue_deflect",
    "inf_pocket_check", "inf_hud", "inf_outline", "inf_bounces",
    "inf_obj_bounces", "inf_thickness", "inf_opacity", "inf_style"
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

    left:Toggle("inf_pocket_check", "Pocket Highlight", true)
    left:ColorPicker("inf_pocket_color", 0.0, 1.0, 0.43, 1.0, function(c)
        colors.pocket = safeColor(c, colors.pocket)
    end)

    local leftHud = tab:Section("Visuals & HUD", "Left")
    leftHud:Toggle("inf_hud", "Draggable Mini HUD", true)
    leftHud:Toggle("inf_outline", "Dark Outline (Sharpness)", true)
    leftHud:Toggle("inf_main_col_toggle", "Main Line Color", true)
    leftHud:ColorPicker("inf_main_color", 1.0, 0.92, 0.0, 1.0, function(c)
        colors.main = safeColor(c, colors.main)
    end)

    local right = tab:Section("Physics & Precision", "Right")
    right:SliderInt("inf_bounces", "Cue Ball Bounces", 0, 5, 2)
    right:SliderInt("inf_obj_bounces", "Object Ball Bounces", 0, 3, 1)
    right:SliderFloat("inf_thickness", "Line Thickness", 1.5, 6.0, 2.8, "%.1f")
    right:SliderFloat("inf_opacity", "Opacity", 0.3, 1.0, 1.0, "%.2f")
    right:Combo("inf_style", "Line Style", { "Solid", "Dashed" }, 0)

    local rightCfg = tab:Section("Profiles", "Right")
    rightCfg:Button("Save Config", function() SaveConfig() end)
    rightCfg:Button("Load Config", function() LoadConfig() end)
    rightCfg:Spacing()
    rightCfg:Text("8ball hub | Auto-detects table & cue.")
end)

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
    local pockets = {
        { x = -halfL, z = -halfW, r = CORNER_POCKET_R },
        { x =  halfL, z = -halfW, r = CORNER_POCKET_R },
        { x = -halfL, z =  halfW, r = CORNER_POCKET_R },
        { x =  halfL, z =  halfW, r = CORNER_POCKET_R },
        { x =  0,     z = -halfW, r = SIDE_POCKET_R },
        { x =  0,     z =  halfW, r = SIDE_POCKET_R },
    }
    for _, p in ipairs(pockets) do
        local dx = x - p.x
        local dz = z - p.z
        if (dx * dx + dz * dz) <= (p.r * p.r) then
            return p.x, p.z
        end
    end
    return nil, nil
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

    if hitType == "rail" then
        local px, pz = checkPocketHit(hx, hz, halfL, halfW)
        if px then hitType = "pocket"; hx, hz = px, pz end
    end

    return hitType, hx, hz, nx, nz, hitBall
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
            updateHudLayout(
                colors.main,
                Color3.fromRGB(255, 190, 60),
                "IDLE",
                "Waiting for your turn...",
                "Drag HUD to reposition",
                Color3.fromRGB(145, 160, 185)
            )
        else
            setHudVisible(false)
        end
        return
    end

    local thickness = UI.GetValue("inf_thickness") or 2.8
    local opacity = UI.GetValue("inf_opacity") or 1.0
    local useOutline = UI.GetValue("inf_outline")
    local mainColor = colors.main
    local ghostColor = colors.ghost
    local objColor = colors.obj
    local deflectColor = colors.deflect
    local pocketColor = colors.pocket

    local maxBounces = UI.GetValue("inf_bounces") or 2
    local maxObjBounces = UI.GetValue("inf_obj_bounces") or 1
    local showGhost = UI.GetValue("inf_ghost")
    local showObj = UI.GetValue("inf_obj_line")
    local showDeflect = UI.GetValue("inf_cue_deflect")
    local showPocket = UI.GetValue("inf_pocket_check")
    local styleIdx = UI.GetValue("inf_style") or 0

    local clothCF = cloth.CFrame
    local ballR = cueBall.Size.X * 0.5
    if ballR < 0.05 then ballR = DEFAULT_BALL_R end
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

    local mainIdx = 0
    local cx, cz = cbLocal.X, cbLocal.Z
    local curDx, curDz = dx, dz
    local hitBallInfo, hitGhostX, hitGhostZ = nil, nil, nil
    local pocketed, pocketWorldPos = false, nil

    for bounce = 0, maxBounces do
        local hitType, hx, hz, nx, nz, hBall = raycastTable(cx, cz, curDx, curDz, balls, "CueBall", ballR, halfL, halfW)
        mainIdx = mainIdx + 1
        if mainIdx <= MAX_MAIN_SEGS then
            local segColor = mainColor
            if styleIdx == 1 and (bounce % 2 == 1) then
                segColor = Color3.new(mainColor.R * 0.75, mainColor.G * 0.75, mainColor.B * 0.75)
            end
            drawWorldSegment(pool.mainOut[mainIdx], pool.main[mainIdx], toWorldY(cx, cz), toWorldY(hx, hz), segColor, thickness, opacity, useOutline)
        end
        if hitType == "ball" and hBall then
            hitBallInfo = hBall; hitGhostX, hitGhostZ = hx, hz; break
        elseif hitType == "pocket" then
            pocketed = true; pocketWorldPos = toWorldY(hx, hz); break
        elseif hitType == "rail" then
            local dot = curDx * nx + curDz * nz
            curDx = curDx - 2 * dot * nx; curDz = curDz - 2 * dot * nz
            cx, cz = hx + nx * 0.002, hz + nz * 0.002
        else
            break
        end
    end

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
        if oLen > 1e-6 then
            ox, oz = ox / oLen, oz / oLen
            if showObj then
                local objIdx = 0
                local ocx, ocz, odx, odz = hitBallInfo.lx, hitBallInfo.lz, ox, oz
                for b = 0, maxObjBounces do
                    local hType, ohx, ohz, onx, onz = raycastTable(ocx, ocz, odx, odz, balls, hitBallInfo.name, ballR, halfL, halfW)
                    objIdx = objIdx + 1
                    if objIdx <= MAX_OBJ_SEGS then
                        drawWorldSegment(pool.objOut[objIdx], pool.obj[objIdx], toWorldY(ocx, ocz), toWorldY(ohx, ohz), objColor, thickness, opacity, useOutline)
                    end
                    if hType == "pocket" then
                        pocketed = true; pocketWorldPos = toWorldY(ohx, ohz); break
                    elseif hType == "rail" then
                        local dot = odx * onx + odz * onz
                        odx = odx - 2 * dot * onx; odz = odz - 2 * dot * onz
                        ocx, ocz = ohx + onx * 0.002, ohz + onz * 0.002
                    else
                        break
                    end
                end
            end

            if showDeflect then
                local dot = curDx * ox + curDz * oz
                local tx, tz = curDx - dot * ox, curDz - dot * oz
                local tLen = math.sqrt(tx * tx + tz * tz)
                if tLen > 0.02 then
                    tx, tz = tx / tLen, tz / tLen
                    local _, dhx, dhz = raycastTable(hitGhostX, hitGhostZ, tx, tz, balls, hitBallInfo.name, ballR, halfL, halfW)
                    drawWorldSegment(pool.deflectOut[1], pool.deflect[1], ghostWorld, toWorldY(dhx, dhz), deflectColor, math.max(1.8, thickness * 0.8), opacity * 0.95, useOutline)
                end
            end
        end
    end

    if showPocket and pocketed and pocketWorldPos then
        local ps, pv = WorldToScreen(pocketWorldPos)
        if pv then
            if useOutline then
                pool.pocketOut.Position = ps
                pool.pocketOut.Transparency = 1
                pool.pocketOut.Visible = true
            end
            pool.pocketRing.Position = ps; pool.pocketRing.Color = pocketColor
            pool.pocketRing.Transparency = 1; pool.pocketRing.Visible = true
        end
    end

    if showHud then
        local accentCol = pocketed and pocketColor or mainColor
        local badge = string.upper(tbl.Name:gsub("_", " "))
        local row1, row2, row2Col
        if hitBallInfo then
            row1 = "Target: " .. hitBallInfo.name
            if pocketed then
                row2 = "Status: POCKET READY"
                row2Col = pocketColor
            else
                row2 = "Bounces: " .. tostring(maxBounces) .. "x  |  Drag to move"
                row2Col = Color3.fromRGB(145, 160, 185)
            end
        elseif pocketed then
            row1 = "Target: Direct Pocket"
            row2 = "Status: POCKET READY"
            row2Col = pocketColor
        else
            row1 = "Target: Rail Bounce"
            row2 = "Bounces: " .. tostring(maxBounces) .. "x  |  Drag to move"
            row2Col = Color3.fromRGB(145, 160, 185)
        end
        updateHudLayout(accentCol, colors.pocket, badge, row1, row2, row2Col)
    else
        setHudVisible(false)
    end
end)

print("[8ball hub] Loaded successfully.")
