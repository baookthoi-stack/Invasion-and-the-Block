--!nonstrict
local WorldBuilder = {}

local GROUND_Y = 1.25

local function makePart(parent, name, size, pos, color, mat, transparency, noShadow)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.Position = pos
    p.Anchored = true
    p.TopSurface = Enum.SurfaceType.Studs
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Color = color
    p.Material = mat or Enum.Material.SmoothPlastic
    p.Transparency = transparency or 0
    if noShadow then p.CastShadow = false end
    p.Parent = parent
    return p
end

local function makeBoxCF(parent, name, size, cf, color, mat, noCollide, noShadow)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = cf
    p.Anchored = true
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Color = color
    p.Material = mat or Enum.Material.SmoothPlastic
    if noCollide then p.CanCollide = false end
    if noShadow then p.CastShadow = false end
    p.Parent = parent
    return p
end

local function makeLabel(parent, text, color, offsetY, maxDist)
    local g = Instance.new("BillboardGui")
    g.Size = UDim2.fromScale(7.8, 1.8)
    g.StudsOffset = Vector3.new(0, offsetY or 4.5, 0)
    g.MaxDistance = maxDist or 68
    g.AlwaysOnTop = false
    g.Parent = parent
    local l = Instance.new("TextLabel")
    l.Name = "Text"
    l.Size = UDim2.fromScale(1, 1)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.Code
    l.TextScaled = true
    l.TextColor3 = color or Color3.fromRGB(255, 255, 255)
    l.TextStrokeTransparency = 0.15
    l.Text = text
    l.Parent = g
    return l
end

local function makeLanternPost(parent, pos)
    local wood = Color3.fromRGB(92, 60, 32)
    makePart(parent, "TrailPost", Vector3.new(0.8, 6.2, 0.8), pos + Vector3.new(0, 3.1, 0), wood, Enum.Material.Plastic, 0, true)
    makePart(parent, "TrailArm", Vector3.new(0.6, 0.6, 1.8), pos + Vector3.new(0, 5.9, 0.6), wood, Enum.Material.Plastic, 0, true).CanCollide = false
    local bulb = makePart(parent, "TrailLamp", Vector3.new(0.95, 0.95, 0.95), pos + Vector3.new(0, 5.1, 1.2), Color3.fromRGB(255, 206, 108), Enum.Material.Neon, 0, true)
    bulb.CanCollide = false
    local l = Instance.new("PointLight")
    l.Color = Color3.fromRGB(255, 198, 118)
    l.Brightness = 0.75
    l.Range = 22
    l.Parent = bulb
end

local function makeChest(parent, chestPrompts, pos, id, tierLabel, tier)
    local chest = makePart(parent, "LootChest_" .. id, Vector3.new(4.2, 3.0, 3.0), pos, tier == "Rare" and Color3.fromRGB(118, 72, 36) or Color3.fromRGB(154, 102, 42), Enum.Material.Plastic)
    chest:SetAttribute("IAB_ChestId", id)
    chest:SetAttribute("IAB_ChestTier", tier or "Normal")
    local trimCol = (tier == "Rare") and Color3.fromRGB(96, 214, 245) or Color3.fromRGB(228, 188, 62)
    makePart(chest, "Trim", Vector3.new(4.35, 0.55, 3.15), pos + Vector3.new(0, 0.65, 0), trimCol, Enum.Material.Metal, 0, true).CanCollide = false
    makePart(chest, "Latch", Vector3.new(0.7, 0.9, 0.3), pos + Vector3.new(0, 0.55, -1.6), Color3.fromRGB(240, 242, 245), Enum.Material.Metal, 0, true).CanCollide = false
    makeLabel(chest, tierLabel, tier == "Rare" and Color3.fromRGB(145, 238, 255) or Color3.fromRGB(255, 232, 145), 3.4, 52)
    local pr = Instance.new("ProximityPrompt")
    pr.ActionText = (tier == "Rare") and "Mở rương hiếm" or "Mở rương"
    pr.ObjectText = (tier == "Rare") and "Kho báu sinh tồn" or "Vật phẩm sinh tồn"
    pr.HoldDuration = 0.2
    pr.MaxActivationDistance = 12
    pr.RequiresLineOfSight = false
    pr.Parent = chest
    table.insert(chestPrompts, pr)
end

local function avoidTrailAngle(ang)
    local cx = math.abs(math.cos(ang))
    local cz = math.abs(math.sin(ang))
    if cx < 0.20 or cz < 0.20 then
        return ang + 0.24
    end
    return ang
end

local function buildHouse(parent, pos, name, yaw)
    local wood = Color3.fromRGB(162, 130, 78)
    local log = Color3.fromRGB(96, 70, 44)
    local roof = Color3.fromRGB(108, 76, 44)
    local stone = Color3.fromRGB(122, 126, 132)
    local glass = Color3.fromRGB(168, 214, 240)
    local baseCF = CFrame.new(pos) * CFrame.Angles(0, yaw or 0, 0)

    local m = Instance.new("Model"); m.Name = name; m.Parent = parent
    makeBoxCF(m, "Base", Vector3.new(16, 1.2, 14), baseCF * CFrame.new(0, 0.6, 0), stone, Enum.Material.Plastic)
    for _, sx in ipairs({ -7.5, 7.5 }) do
        for _, sz in ipairs({ -6.5, 6.5 }) do
            makeBoxCF(m, "Pillar", Vector3.new(1.6, 10.6, 1.6), baseCF * CFrame.new(sx, 6.2, sz), log, Enum.Material.Plastic)
        end
    end
    makeBoxCF(m, "WallBack", Vector3.new(15, 10, 1.2), baseCF * CFrame.new(0, 6.2, 6.4), wood, Enum.Material.Plastic)
    makeBoxCF(m, "WallL", Vector3.new(1.2, 10, 13), baseCF * CFrame.new(-7.4, 6.2, 0), wood, Enum.Material.Plastic)
    makeBoxCF(m, "WallR", Vector3.new(1.2, 10, 13), baseCF * CFrame.new(7.4, 6.2, 0), wood, Enum.Material.Plastic)
    makeBoxCF(m, "WallFL", Vector3.new(5.2, 10, 1.2), baseCF * CFrame.new(-5.2, 6.2, -6.4), wood, Enum.Material.Plastic)
    makeBoxCF(m, "WallFR", Vector3.new(5.2, 10, 1.2), baseCF * CFrame.new(5.2, 6.2, -6.4), wood, Enum.Material.Plastic)
    makeBoxCF(m, "WallTopDoor", Vector3.new(5.4, 3.2, 1.2), baseCF * CFrame.new(0, 9.6, -6.4), wood, Enum.Material.Plastic)
    makeBoxCF(m, "WinL", Vector3.new(0.4, 2.8, 3.2), baseCF * CFrame.new(-8.0, 6.6, 0), glass, Enum.Material.SmoothPlastic, true, true)
    makeBoxCF(m, "WinR", Vector3.new(0.4, 2.8, 3.2), baseCF * CFrame.new(8.0, 6.6, 0), glass, Enum.Material.SmoothPlastic, true, true)
    makeBoxCF(m, "Roof1", Vector3.new(18.6, 2.0, 16.6), baseCF * CFrame.new(0, 12.2, 0), roof, Enum.Material.Plastic)
    makeBoxCF(m, "Roof2", Vector3.new(14.6, 2.0, 12.6), baseCF * CFrame.new(0, 14.2, 0), log, Enum.Material.Plastic)
    makeBoxCF(m, "Roof3", Vector3.new(10.0, 1.6, 8.2), baseCF * CFrame.new(0, 16.0, 0), roof, Enum.Material.Plastic)
    makeBoxCF(m, "TorchStick", Vector3.new(0.4, 1.6, 0.4), baseCF * CFrame.new(3.4, 5.6, -7.2), log, Enum.Material.Plastic, true, true)
    local torch = makeBoxCF(m, "TorchFlame", Vector3.new(0.7, 0.7, 0.7), baseCF * CFrame.new(3.4, 6.6, -7.2), Color3.fromRGB(255, 200, 88), Enum.Material.Neon, true, true)
    local tl = Instance.new("PointLight"); tl.Color = Color3.fromRGB(255, 196, 110); tl.Brightness = 0.85; tl.Range = 18; tl.Parent = torch
end

local function buildVillager(parent, pos, name, robeColor, yaw, labelText)
    local m = Instance.new("Model"); m.Name = name; m.Parent = parent
    local cf = CFrame.new(pos) * CFrame.Angles(0, yaw or 0, 0)
    local isSmith = (labelText == "Thợ rèn")
    local skin = Color3.fromRGB(196, 146, 108)
    local skinDark = Color3.fromRGB(168, 118, 82)
    local boot = Color3.fromRGB(58, 42, 30)
    local brow = Color3.fromRGB(72, 48, 30)
    local apron = Color3.fromRGB(54, 44, 38)
    local eyeGreen = Color3.fromRGB(48, 156, 62)

    -- Blocky Minecraft boots/legs
    makeBoxCF(m, "LegL", Vector3.new(0.92, 1.5, 1.0), cf * CFrame.new(-0.52, 0.75, 0), boot, Enum.Material.SmoothPlastic)
    makeBoxCF(m, "LegR", Vector3.new(0.92, 1.5, 1.0), cf * CFrame.new(0.52, 0.75, 0), boot, Enum.Material.SmoothPlastic)
    -- Classic Minecraft long villager robe + hem
    makeBoxCF(m, "RobeHem", Vector3.new(2.26, 1.35, 1.52), cf * CFrame.new(0, 1.75, 0), robeColor, Enum.Material.SmoothPlastic)
    local body = makeBoxCF(m, "Body", Vector3.new(2.2, 2.35, 1.46), cf * CFrame.new(0, 3.25, 0), robeColor, Enum.Material.SmoothPlastic)
    -- Collar trim / Blacksmith leather apron
    makeBoxCF(m, "Collar", Vector3.new(2.28, 0.36, 1.54), cf * CFrame.new(0, 4.28, 0), Color3.fromRGB(186, 162, 128), Enum.Material.SmoothPlastic, true, true)
    if isSmith then
        makeBoxCF(m, "Apron", Vector3.new(1.75, 2.45, 0.16), cf * CFrame.new(0, 2.65, -0.78), apron, Enum.Material.SmoothPlastic, true, true)
        makeBoxCF(m, "ApronStrap", Vector3.new(1.75, 0.28, 0.18), cf * CFrame.new(0, 3.85, -0.78), Color3.fromRGB(128, 92, 54), Enum.Material.SmoothPlastic, true, true)
    end
    makeBoxCF(m, "Belt", Vector3.new(2.32, 0.36, 1.56), cf * CFrame.new(0, 2.48, 0), Color3.fromRGB(76, 52, 32), Enum.Material.SmoothPlastic, true, true)
    makeBoxCF(m, "Buckle", Vector3.new(0.46, 0.40, 0.14), cf * CFrame.new(0, 2.48, -0.80), Color3.fromRGB(224, 186, 72), Enum.Material.Metal, true, true)
    -- Iconic crossed Minecraft Villager sleeves
    makeBoxCF(m, "ArmL", Vector3.new(0.76, 1.35, 0.82), cf * CFrame.new(-1.46, 3.62, -0.22) * CFrame.Angles(math.rad(-35), 0, 0), robeColor, Enum.Material.SmoothPlastic, true)
    makeBoxCF(m, "ArmR", Vector3.new(0.76, 1.35, 0.82), cf * CFrame.new(1.46, 3.62, -0.22) * CFrame.Angles(math.rad(-35), 0, 0), robeColor, Enum.Material.SmoothPlastic, true)
    makeBoxCF(m, "ArmCross", Vector3.new(2.96, 0.78, 0.82), cf * CFrame.new(0, 2.95, -0.82), robeColor, Enum.Material.SmoothPlastic, true)
    -- Chunky square Minecraft head + unibrow + emerald eyes + protruding nose
    local head = makeBoxCF(m, "Head", Vector3.new(2.0, 2.25, 2.0), cf * CFrame.new(0, 5.55, 0), skin, Enum.Material.SmoothPlastic)
    makeBoxCF(m, "Hair", Vector3.new(2.08, 0.38, 2.08), cf * CFrame.new(0, 6.58, 0), brow, Enum.Material.SmoothPlastic, true, true)
    makeBoxCF(m, "Unibrow", Vector3.new(1.56, 0.24, 0.14), cf * CFrame.new(0, 5.92, -1.02), brow, Enum.Material.SmoothPlastic, true, true)
    for _, sx in ipairs({ -0.48, 0.48 }) do
        makeBoxCF(m, "EyeW", Vector3.new(0.48, 0.30, 0.12), cf * CFrame.new(sx, 5.64, -1.01), Color3.fromRGB(248, 248, 248), Enum.Material.SmoothPlastic, true, true)
        makeBoxCF(m, "EyeP", Vector3.new(0.24, 0.30, 0.14), cf * CFrame.new(sx, 5.64, -1.04), eyeGreen, Enum.Material.SmoothPlastic, true, true)
    end
    makeBoxCF(m, "Nose", Vector3.new(0.58, 1.02, 0.70), cf * CFrame.new(0, 5.14, -1.28), skinDark, Enum.Material.SmoothPlastic, true, true)
    makeBoxCF(m, "Mouth", Vector3.new(0.62, 0.14, 0.12), cf * CFrame.new(0, 4.78, -1.01), brow, Enum.Material.SmoothPlastic, true, true)
    makeLabel(head, labelText or "Dân làng", isSmith and Color3.fromRGB(255, 218, 138) or Color3.fromRGB(165, 255, 175), 2.3, 48)
    return body
end

local function buildPineTree(parent, pos, scale, leafColor)
    local h = 16 * scale
    makePart(parent, "PineTrunk", Vector3.new(2.4 * scale, h, 2.4 * scale), pos + Vector3.new(0, h * 0.5, 0), Color3.fromRGB(76, 48, 28), Enum.Material.Plastic, 0, true)
    local tiers = {
        { y = 0.45, w = 13.0, th = 5.5 },
        { y = 0.68, w = 10.2, th = 5.2 },
        { y = 0.88, w = 7.4, th = 4.6 },
        { y = 1.04, w = 4.2, th = 3.8 },
    }
    for _, t in ipairs(tiers) do
        local lf = makePart(parent, "PineLeaves", Vector3.new(t.w * scale, t.th * scale, t.w * scale), pos + Vector3.new(0, h * t.y, 0), leafColor, Enum.Material.Plastic, 0, true)
        lf.CanCollide = false
    end
end

-- Village Blacksmith Forge + Village Well (adds life inside the village!)
local function buildVillageExtras(village)
    -- Blacksmith Forge Stall (east side of plaza)
    local forgePos = Vector3.new(22, GROUND_Y, -10)
    local m = Instance.new("Model"); m.Name = "BlacksmithForge"; m.Parent = village
    makePart(m, "ForgeBase", Vector3.new(10, 1.0, 8), forgePos + Vector3.new(0, 0.5, 0), Color3.fromRGB(118, 122, 128), Enum.Material.Plastic)
    makePart(m, "Furnace", Vector3.new(3.4, 3.6, 3.4), forgePos + Vector3.new(2.5, 2.8, 1.8), Color3.fromRGB(84, 86, 92), Enum.Material.Plastic)
    local glow = makePart(m, "FurnaceGlow", Vector3.new(1.8, 1.3, 0.4), forgePos + Vector3.new(2.5, 2.2, 0.05), Color3.fromRGB(255, 132, 36), Enum.Material.Neon, 0, true)
    glow.CanCollide = false
    local fl = Instance.new("PointLight"); fl.Color = Color3.fromRGB(255, 168, 78); fl.Brightness = 0.9; fl.Range = 20; fl.Parent = glow
    makePart(m, "AnvilBase", Vector3.new(2.4, 0.8, 1.4), forgePos + Vector3.new(-2.2, 1.4, -0.5), Color3.fromRGB(54, 56, 62), Enum.Material.Metal)
    makePart(m, "AnvilTop", Vector3.new(3.2, 0.9, 1.6), forgePos + Vector3.new(-2.2, 2.25, -0.5), Color3.fromRGB(68, 72, 78), Enum.Material.Metal)
    makePart(m, "ForgeRoof", Vector3.new(11.5, 1.2, 9.5), forgePos + Vector3.new(0, 7.6, 0), Color3.fromRGB(108, 76, 44), Enum.Material.Plastic)
    for _, sx in ipairs({ -4.6, 4.6 }) do
        makePart(m, "ForgePost", Vector3.new(1.0, 6.2, 1.0), forgePos + Vector3.new(sx, 4.0, -3.2), Color3.fromRGB(96, 70, 44), Enum.Material.Plastic)
        makePart(m, "ForgePost", Vector3.new(1.0, 6.2, 1.0), forgePos + Vector3.new(sx, 4.0, 3.2), Color3.fromRGB(96, 70, 44), Enum.Material.Plastic)
    end
    makeLabel(glow, "LÒ RÈN LÀNG", Color3.fromRGB(255, 212, 128), 3.6, 52)
    buildVillager(village, Vector3.new(17, GROUND_Y, -10), "BlacksmithNPC", Color3.fromRGB(78, 78, 86), math.rad(90), "Thợ rèn")

    -- Stone Village Well (west side of plaza)
    local wellPos = Vector3.new(-22, GROUND_Y, -10)
    local wm = Instance.new("Model"); wm.Name = "VillageWell"; wm.Parent = village
    makePart(wm, "WellBase", Vector3.new(6.8, 2.2, 6.8), wellPos + Vector3.new(0, 1.1, 0), Color3.fromRGB(118, 122, 128), Enum.Material.Plastic)
    makePart(wm, "WellWater", Vector3.new(4.8, 1.4, 4.8), wellPos + Vector3.new(0, 1.75, 0), Color3.fromRGB(58, 138, 212), Enum.Material.Glass, 0.25, true).CanCollide = false
    makePart(wm, "WellPost1", Vector3.new(0.8, 5.2, 0.8), wellPos + Vector3.new(-2.8, 4.6, 0), Color3.fromRGB(96, 70, 44), Enum.Material.Plastic)
    makePart(wm, "WellPost2", Vector3.new(0.8, 5.2, 0.8), wellPos + Vector3.new(2.8, 4.6, 0), Color3.fromRGB(96, 70, 44), Enum.Material.Plastic)
    makePart(wm, "WellRoof", Vector3.new(7.4, 1.2, 6.4), wellPos + Vector3.new(0, 7.6, 0), Color3.fromRGB(108, 76, 44), Enum.Material.Plastic)
end

-- 4 Expanded Landmarks along the cardinal trails!
local function buildLandmarks(village, resFolder, chestPrompts)
    -- NORTH (-Z): Old Watchtower (Đồn Canh Cũ)
    local nt = Vector3.new(0, GROUND_Y, -185)
    local nm = Instance.new("Model"); nm.Name = "OldWatchtower"; nm.Parent = village
    makePart(nm, "TowerBase", Vector3.new(18, 2.0, 18), nt + Vector3.new(0, 1.0, 0), Color3.fromRGB(112, 116, 122), Enum.Material.Plastic)
    for _, sx in ipairs({ -6.5, 6.5 }) do
        for _, sz in ipairs({ -6.5, 6.5 }) do
            makePart(nm, "TowerPillar", Vector3.new(2.8, 24, 2.8), nt + Vector3.new(sx, 14, sz), Color3.fromRGB(98, 102, 110), Enum.Material.Plastic)
        end
    end
    makePart(nm, "TowerPlatform", Vector3.new(19, 1.6, 19), nt + Vector3.new(0, 22, 0), Color3.fromRGB(132, 92, 52), Enum.Material.Plastic)
    makePart(nm, "TowerRoof", Vector3.new(22, 2.2, 22), nt + Vector3.new(0, 30, 0), Color3.fromRGB(92, 58, 32), Enum.Material.Plastic)
    local tBeacon = makePart(nm, "TowerBeacon", Vector3.new(2.2, 2.2, 2.2), nt + Vector3.new(0, 25.5, 0), Color3.fromRGB(255, 198, 86), Enum.Material.Neon, 0, true)
    tBeacon.CanCollide = false
    local tbl = Instance.new("PointLight"); tbl.Color = tBeacon.Color; tbl.Brightness = 1.1; tbl.Range = 36; tbl.Parent = tBeacon
    makeLabel(tBeacon, "ĐỒN CANH CŨ", Color3.fromRGB(255, 228, 145), 4.0, 110)
    makeChest(village, chestPrompts, nt + Vector3.new(0, 3.5, 0), "landmark_north", "RƯƠNG HIẾM (ĐỒN CANH)", "Rare")

    -- SOUTH (+Z): Deep Quarry (Khu Mỏ Sâu)
    local sq = Vector3.new(0, GROUND_Y, 185)
    local sm = Instance.new("Model"); sm.Name = "DeepQuarry"; sm.Parent = village
    makePart(sm, "QuarryFloor", Vector3.new(44, 0.5, 44), sq + Vector3.new(0, 0.12, 0), Color3.fromRGB(92, 96, 102), Enum.Material.Plastic)
    makePart(sm, "QuarryWallBack", Vector3.new(46, 14, 6), sq + Vector3.new(0, 7, 22), Color3.fromRGB(78, 82, 88), Enum.Material.Plastic)
    local qLamp = makePart(sm, "QuarryLamp", Vector3.new(1.6, 1.6, 1.6), sq + Vector3.new(0, 8, 18), Color3.fromRGB(122, 218, 255), Enum.Material.Neon, 0, true)
    qLamp.CanCollide = false
    local ql = Instance.new("PointLight"); ql.Color = qLamp.Color; ql.Brightness = 1.0; ql.Range = 38; ql.Parent = qLamp
    makeLabel(qLamp, "KHU MỎ SÂU", Color3.fromRGB(165, 232, 255), 3.6, 110)
    for idx, off in ipairs({ Vector3.new(-12, 0, -4), Vector3.new(12, 0, -4), Vector3.new(-10, 0, 10), Vector3.new(10, 0, 10) }) do
        local rp = sq + off + Vector3.new(0, 2.25, 0)
        local rock = makePart(resFolder, "QuarryIron_" .. tostring(idx), Vector3.new(5.4, 4.5, 5.4), rp, Color3.fromRGB(118, 122, 130), Enum.Material.Plastic)
        rock:SetAttribute("IAB_Resource", "Iron")
        rock:SetAttribute("IAB_HP", 4)
        rock:SetAttribute("IAB_MaxHP", 4)
        rock:SetAttribute("IAB_Depleted", false)
        for _, voff in ipairs({ Vector3.new(2.5, 0.7, 0), Vector3.new(-2.5, -0.4, 0.8) }) do
            makePart(rock, "IronVein", Vector3.new(1.4, 1.2, 1.4), rp + voff, Color3.fromRGB(235, 204, 165), Enum.Material.Metal, 0, true).CanCollide = false
        end
        makeLabel(rock, "Quặng Sắt Giàu", Color3.fromRGB(255, 224, 175), 4.0, 48)
        local cd = Instance.new("ClickDetector"); cd.MaxActivationDistance = 24; cd.Parent = rock
    end
    makeChest(village, chestPrompts, sq + Vector3.new(0, 2.0, 10), "landmark_south", "RƯƠNG MỎ SÂU", "Rare")

    -- EAST (+X): Hunter's Cabin & Golden Wheat Farm (Trang Trại Đông)
    local ef = Vector3.new(185, GROUND_Y, 0)
    local em = Instance.new("Model"); em.Name = "HuntersFarm"; em.Parent = village
    buildHouse(em, ef + Vector3.new(10, 0, 0), "HunterCabin", math.rad(-90))
    makePart(em, "FarmDirt", Vector3.new(24, 0.5, 24), ef + Vector3.new(-16, 0.14, 0), Color3.fromRGB(98, 66, 38), Enum.Material.Plastic)
    for gx = -2, 2 do
        for gz = -2, 2 do
            if (gx + gz) % 2 == 0 then
                makePart(em, "Wheat", Vector3.new(3.2, 1.8, 3.2), ef + Vector3.new(-16 + gx * 4.2, 1.1, gz * 4.2), Color3.fromRGB(224, 188, 68), Enum.Material.Plastic, 0, true).CanCollide = false
            end
        end
    end
    local fSign = makePart(em, "FarmLantern", Vector3.new(1.4, 1.4, 1.4), ef + Vector3.new(-4, 6.2, 0), Color3.fromRGB(255, 212, 108), Enum.Material.Neon, 0, true)
    fSign.CanCollide = false
    makeLabel(fSign, "TRANG TRẠI THỢ SĂN", Color3.fromRGB(255, 232, 145), 3.2, 110)
    makeChest(village, chestPrompts, ef + Vector3.new(-6, 2.0, 10), "landmark_east", "RƯƠNG LƯƠNG THỰC", "Rare")

    -- WEST (-X): Abandoned Raider Camp (Trại Cướp Hoang)
    local wc = Vector3.new(-185, GROUND_Y, 0)
    local wm = Instance.new("Model"); wm.Name = "RaiderCamp"; wm.Parent = village
    makeBoxCF(wm, "TentL", Vector3.new(14, 9, 1.2), CFrame.new(wc + Vector3.new(0, 4.2, -5.5)) * CFrame.Angles(math.rad(28), 0, 0), Color3.fromRGB(82, 34, 36), Enum.Material.SmoothPlastic)
    makeBoxCF(wm, "TentR", Vector3.new(14, 9, 1.2), CFrame.new(wc + Vector3.new(0, 4.2, 5.5)) * CFrame.Angles(math.rad(-28), 0, 0), Color3.fromRGB(64, 66, 74), Enum.Material.SmoothPlastic)
    makePart(wm, "BannerPole", Vector3.new(0.8, 12, 0.8), wc + Vector3.new(10, 6, -8), Color3.fromRGB(68, 48, 32), Enum.Material.Plastic)
    local rBan = makePart(wm, "RedBanner", Vector3.new(0.4, 5.2, 3.0), wc + Vector3.new(10, 9.2, -6.5), Color3.fromRGB(168, 38, 42), Enum.Material.SmoothPlastic, 0, true)
    rBan.CanCollide = false
    local rGlow = makePart(wm, "CampEmber", Vector3.new(2.0, 1.0, 2.0), wc + Vector3.new(10, 0.8, 0), Color3.fromRGB(255, 88, 42), Enum.Material.Neon, 0, true)
    rGlow.CanCollide = false
    makeLabel(rGlow, "TRẠI CƯỚP HOANG", Color3.fromRGB(255, 138, 128), 4.0, 110)
    makeChest(village, chestPrompts, wc + Vector3.new(-2, 2.0, 0), "landmark_west", "RƯƠNG CƯỚP HIẾM", "Rare")
end

local function buildForestPerimeter(parent)
    local hillFolder = Instance.new("Folder"); hillFolder.Name = "ForestPerimeter"; hillFolder.Parent = parent
    local rng = Random.new(9905)
    local pineColors = {
        Color3.fromRGB(28, 68, 36),
        Color3.fromRGB(34, 80, 40),
        Color3.fromRGB(24, 58, 34),
        Color3.fromRGB(42, 88, 44),
    }

    -- Outer stepped cliff ring at 315-345 studs (760x760 continuous ground!)
    local segs = 44
    for i = 1, segs do
        local ang = (math.pi * 2 * i) / segs
        local dist = 318 + rng:NextInteger(-14, 18)
        local h = 26 + rng:NextInteger(0, 30)
        local w = 54 + rng:NextInteger(-4, 10)
        local d = 42 + rng:NextInteger(-4, 10)
        local cf = CFrame.new(math.cos(ang) * dist, h * 0.5 - 2, math.sin(ang) * dist) * CFrame.Angles(0, -ang + math.pi * 0.5, 0)
        makeBoxCF(hillFolder, "CliffRock_" .. i, Vector3.new(w, h, d), cf, Color3.fromRGB(72, 74, 78), Enum.Material.Plastic, false, true)
        makeBoxCF(hillFolder, "CliffGrass_" .. i, Vector3.new(w + 1, 4.5, d + 1), cf * CFrame.new(0, h * 0.5 + 1.5, 0), Color3.fromRGB(48, 92, 42), Enum.Material.Plastic, true, true)
    end

    -- Dense dark-pine forest ring (88 tall trees) surrounding the 4 outer landmarks
    local treeCount = 88
    for i = 1, treeCount do
        local ang = avoidTrailAngle((math.pi * 2 * i) / treeCount + rng:NextNumber(-0.03, 0.03))
        local dist = (i % 3 == 0) and rng:NextNumber(228, 258) or rng:NextNumber(260, 298)
        local px, pz = math.cos(ang) * dist, math.sin(ang) * dist
        buildPineTree(hillFolder, Vector3.new(px, GROUND_Y, pz), rng:NextNumber(1.0, 1.55), pineColors[rng:NextInteger(1, #pineColors)])
    end

    -- Scattered mid-forest trees & bushes (avoiding landmarks & trails)
    for i = 1, 28 do
        local ang = avoidTrailAngle((math.pi * 2 * i) / 28 + 0.14)
        local dist = rng:NextNumber(112, 162)
        local bp = Vector3.new(math.cos(ang) * dist, GROUND_Y, math.sin(ang) * dist)
        local bush = makePart(hillFolder, "Bush_" .. i, Vector3.new(rng:NextNumber(4.5, 7.5), rng:NextNumber(2.8, 4.4), rng:NextNumber(4.5, 7.5)), bp + Vector3.new(0, 1.6, 0), Color3.fromRGB(44, 98, 40), Enum.Material.Plastic, 0, true)
        bush.CanCollide = false
    end

    -- Lantern posts guiding players back to village along all 4 trails at night!
    for _, d in ipairs({ 68, 128 }) do
        makeLanternPost(hillFolder, Vector3.new(8, GROUND_Y, -d))
        makeLanternPost(hillFolder, Vector3.new(-8, GROUND_Y, d))
        makeLanternPost(hillFolder, Vector3.new(d, GROUND_Y, 8))
        makeLanternPost(hillFolder, Vector3.new(-d, GROUND_Y, -8))
    end

    -- Rustic wooden boundary fence around inner village clearing
    local fencePosts = 20
    for i = 1, fencePosts do
        local ang = (math.pi * 2 * i) / fencePosts
        local nearCardinal = (math.abs(math.cos(ang)) > 0.94 or math.abs(math.sin(ang)) > 0.94)
        if not nearCardinal then
            local fx, fz = math.cos(ang) * 44, math.sin(ang) * 44
            local fcf = CFrame.new(fx, GROUND_Y, fz) * CFrame.Angles(0, -ang + math.pi * 0.5, 0)
            makeBoxCF(hillFolder, "FencePost", Vector3.new(1.0, 3.6, 1.0), fcf * CFrame.new(-3.2, 1.8, 0), Color3.fromRGB(98, 66, 36), Enum.Material.Plastic, false, true)
            makeBoxCF(hillFolder, "FencePost", Vector3.new(1.0, 3.6, 1.0), fcf * CFrame.new(3.2, 1.8, 0), Color3.fromRGB(98, 66, 36), Enum.Material.Plastic, false, true)
            makeBoxCF(hillFolder, "FenceRail", Vector3.new(7.4, 0.7, 0.6), fcf * CFrame.new(0, 2.7, 0), Color3.fromRGB(128, 88, 48), Enum.Material.Plastic, false, true)
            makeBoxCF(hillFolder, "FenceRail", Vector3.new(7.4, 0.7, 0.6), fcf * CFrame.new(0, 1.4, 0), Color3.fromRGB(128, 88, 48), Enum.Material.Plastic, false, true)
        end
    end
end

function WorldBuilder.Build(worldFolder)
    for _, ch in ipairs(worldFolder:GetChildren()) do
        ch:Destroy()
    end

    local village = Instance.new("Folder"); village.Name = "Village"; village.Parent = worldFolder
    local resFolder = Instance.new("Folder"); resFolder.Name = "Resources"; resFolder.Parent = worldFolder
    local chestsFolder = Instance.new("Folder"); chestsFolder.Name = "Chests"; chestsFolder.Parent = worldFolder
    local enemiesFolder = Instance.new("Folder"); enemiesFolder.Name = "Enemies"; enemiesFolder.Parent = worldFolder
    local wallsFolder = Instance.new("Folder"); wallsFolder.Name = "PlayerWalls"; wallsFolder.Parent = worldFolder

    -- Expanded 760x760 continuous ground (over 2x bigger than v0.4!)
    makePart(village, "DirtBase", Vector3.new(760, 10, 760), Vector3.new(0, -7, 0), Color3.fromRGB(134, 96, 66), Enum.Material.Plastic)
    makePart(village, "ForestFloor", Vector3.new(760, 4, 760), Vector3.new(0, -0.9, 0), Color3.fromRGB(64, 120, 48), Enum.Material.Plastic)
    makePart(village, "VillageGrass", Vector3.new(210, 0.4, 210), Vector3.new(0, 1.05, 0), Color3.fromRGB(98, 174, 60), Enum.Material.Plastic)
    makePart(village, "Plaza", Vector3.new(58, 0.5, 58), Vector3.new(0, 1.25, 0), Color3.fromRGB(132, 132, 132), Enum.Material.Plastic)
    makePart(village, "TrailNS", Vector3.new(10, 0.36, 380), Vector3.new(0, 1.18, 0), Color3.fromRGB(132, 98, 64), Enum.Material.Plastic)
    makePart(village, "TrailEW", Vector3.new(380, 0.36, 10), Vector3.new(0, 1.18, 0), Color3.fromRGB(132, 98, 64), Enum.Material.Plastic)

    buildForestPerimeter(village)

    local sp = Instance.new("SpawnLocation")
    sp.Size = Vector3.new(10, 1, 10); sp.Position = Vector3.new(0, 1.5, -14)
    sp.Anchored = true; sp.Neutral = true; sp.Duration = 0
    sp.Color = Color3.fromRGB(154, 158, 164); sp.Material = Enum.Material.Plastic
    sp.Parent = village

    for k = 0, 7 do
        local a = (math.pi * 2 * k) / 8
        makePart(village, "FireStone", Vector3.new(1.8, 1.1, 1.8), Vector3.new(math.cos(a) * 3.1, 1.75, math.sin(a) * 3.1), Color3.fromRGB(108, 112, 118), Enum.Material.Plastic)
    end
    local fireBase = makeBoxCF(village, "CampfireBase", Vector3.new(5.2, 1.0, 1.2), CFrame.new(0, 1.8, 0) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(88, 56, 30), Enum.Material.Plastic)
    makeBoxCF(village, "CampfireLog2", Vector3.new(5.2, 1.0, 1.2), CFrame.new(0, 1.8, 0) * CFrame.Angles(0, math.rad(-45), 0), Color3.fromRGB(88, 56, 30), Enum.Material.Plastic)
    local fireCore = makePart(village, "CampfireFlame", Vector3.new(2.4, 2.8, 2.4), Vector3.new(0, 3.4, 0), Color3.fromRGB(255, 138, 38), Enum.Material.Neon, 0.12, true)
    fireCore.CanCollide = false
    makePart(village, "CampfireInner", Vector3.new(1.3, 1.9, 1.3), Vector3.new(0, 3.1, 0), Color3.fromRGB(255, 224, 96), Enum.Material.Neon, 0.05, true).CanCollide = false
    local fireLight = Instance.new("PointLight")
    fireLight.Name = "FireLight"
    fireLight.Color = Color3.fromRGB(255, 186, 108)
    fireLight.Brightness = 1.65
    fireLight.Range = 54
    fireLight.Parent = fireCore
    local fireLabel = makeLabel(fireCore, "LỬA TRẠI: 100%", Color3.fromRGB(255, 228, 135), 3.6, 75)

    local fPrompt = Instance.new("ProximityPrompt")
    fPrompt.Name = "FuelPrompt"
    fPrompt.ActionText = "Thêm củi (+1 Gỗ)"
    fPrompt.ObjectText = "Lửa trại"
    fPrompt.HoldDuration = 0.15
    fPrompt.MaxActivationDistance = 12
    fPrompt.RequiresLineOfSight = false
    fPrompt.Parent = fireBase

    buildHouse(village, Vector3.new(-26, GROUND_Y, 24), "VillageHouse1", math.rad(15))
    buildHouse(village, Vector3.new(26, GROUND_Y, 24), "VillageHouse2", math.rad(-15))
    buildVillager(village, Vector3.new(-10, GROUND_Y, 11), "Villager1", Color3.fromRGB(116, 74, 44), math.rad(-25), "Dân làng")
    buildVillager(village, Vector3.new(10, GROUND_Y, 11), "Villager2", Color3.fromRGB(58, 108, 62), math.rad(25), "Dân làng")
    buildVillageExtras(village)

    -- Minecraft blocky pixel flowers & grass checker tiles around clearing
    local dRng = Random.new(606)
    local flowerCols = { Color3.fromRGB(232, 62, 54), Color3.fromRGB(248, 216, 62), Color3.fromRGB(245, 245, 250) }
    for fi = 1, 26 do
        local fang = avoidTrailAngle((math.pi * 2 * fi) / 26 + dRng:NextNumber(-0.08, 0.08))
        local fdist = dRng:NextNumber(34, 96)
        local fx, fz = math.cos(fang) * fdist, math.sin(fang) * fdist
        makePart(village, "VoxelStem", Vector3.new(0.32, 1.1, 0.32), Vector3.new(fx, GROUND_Y + 0.55, fz), Color3.fromRGB(58, 138, 42), Enum.Material.Plastic, 0, true).CanCollide = false
        makePart(village, "VoxelPetal", Vector3.new(0.92, 0.65, 0.92), Vector3.new(fx, GROUND_Y + 1.25, fz), flowerCols[(fi % #flowerCols) + 1], Enum.Material.Plastic, 0, true).CanCollide = false
    end
    for gi = 1, 18 do
        local gang = avoidTrailAngle((math.pi * 2 * gi) / 18 + 0.11)
        local gdist = dRng:NextNumber(36, 118)
        local gx, gz = math.cos(gang) * gdist, math.sin(gang) * gdist
        makePart(village, "VoxelTile", Vector3.new(10, 0.18, 10), Vector3.new(gx, GROUND_Y - 0.08, gz), (gi % 2 == 0) and Color3.fromRGB(88, 162, 52) or Color3.fromRGB(108, 184, 66), Enum.Material.Plastic, 0, true).CanCollide = false
    end

    for _, cp in ipairs({ Vector3.new(-110, 92, -85), Vector3.new(105, 96, 72), Vector3.new(0, 88, 135), Vector3.new(-65, 94, 140), Vector3.new(140, 90, -110) }) do
        local c = makePart(village, "Cloud", Vector3.new(38, 4.2, 22), cp, Color3.fromRGB(238, 242, 250), Enum.Material.SmoothPlastic, 0.18, true)
        c.CanCollide = false
    end

    -- 20 Choppable Trees (inner + mid forest, nudged off dirt trails)
    for i = 1, 20 do
        local ang = avoidTrailAngle((math.pi * 2 * i) / 20)
        local dist = (i <= 14) and (56 + (i % 3) * 16) or (115 + (i % 2) * 24)
        local bp = Vector3.new(math.cos(ang) * dist, GROUND_Y, math.sin(ang) * dist)
        local trunk = makePart(resFolder, "Tree_" .. tostring(i), Vector3.new(3.0, 10.5, 3.0), bp + Vector3.new(0, 5.25, 0), Color3.fromRGB(102, 68, 38), Enum.Material.Plastic)
        trunk:SetAttribute("IAB_Resource", "Wood")
        trunk:SetAttribute("IAB_HP", 3)
        trunk:SetAttribute("IAB_MaxHP", 3)
        trunk:SetAttribute("IAB_Depleted", false)
        local leaf1 = makePart(trunk, "Leaves1", Vector3.new(11.5, 4.2, 11.5), bp + Vector3.new(0, 10.8, 0), Color3.fromRGB(68, 148, 46), Enum.Material.Plastic, 0, true)
        leaf1.CanCollide = false
        local leaf2 = makePart(trunk, "Leaves2", Vector3.new(7.8, 3.8, 7.8), bp + Vector3.new(0, 14.2, 0), Color3.fromRGB(84, 166, 54), Enum.Material.Plastic, 0, true)
        leaf2.CanCollide = false
        local cd = Instance.new("ClickDetector"); cd.MaxActivationDistance = 24; cd.Parent = trunk
    end

    -- 12 Stone / Iron Ore nodes around village (plus 4 rich Iron nodes in the Deep Quarry!)
    for i = 1, 12 do
        local ang = avoidTrailAngle((math.pi * 2 * i) / 12 + 0.3)
        local dist = 50 + (i % 3) * 18
        local bp = Vector3.new(math.cos(ang) * dist, GROUND_Y, math.sin(ang) * dist)
        local isIron = (i % 2 == 0)
        local rock = makePart(resFolder, (isIron and "Iron_" or "Stone_") .. tostring(i), Vector3.new(5.2, 4.5, 5.2), bp + Vector3.new(0, 2.25, 0), isIron and Color3.fromRGB(118, 122, 130) or Color3.fromRGB(108, 112, 118), Enum.Material.Plastic)
        rock:SetAttribute("IAB_Resource", isIron and "Iron" or "Stone")
        rock:SetAttribute("IAB_HP", isIron and 4 or 3)
        rock:SetAttribute("IAB_MaxHP", isIron and 4 or 3)
        rock:SetAttribute("IAB_Depleted", false)
        if isIron then
            for _, off in ipairs({ Vector3.new(2.4, 0.7, 0), Vector3.new(-2.4, -0.4, 0.8), Vector3.new(0.4, 2.1, -0.8) }) do
                local speck = makePart(rock, "IronVein", Vector3.new(1.3, 1.1, 1.3), rock.Position + off, Color3.fromRGB(224, 192, 156), Enum.Material.Metal, 0, true)
                speck.CanCollide = false
            end
        end
        makeLabel(rock, isIron and "Quặng Sắt" or "Đá", isIron and Color3.fromRGB(255, 224, 175) or Color3.fromRGB(220, 224, 232), 4.0, 42)
        local cd = Instance.new("ClickDetector"); cd.MaxActivationDistance = 24; cd.Parent = rock
    end

    local chestPrompts = {}
    -- 4 classic forest edge chests
    for i, cp in ipairs({ Vector3.new(-82, 2.8, -68), Vector3.new(82, 2.8, -68), Vector3.new(-86, 2.8, 68), Vector3.new(86, 2.8, 68) }) do
        makeChest(chestsFolder, chestPrompts, cp, "chest_" .. tostring(i), "RƯƠNG ĐỒ", "Normal")
    end

    -- Build 4 outer landmarks (Watchtower, Deep Quarry, Hunter's Farm, Raider Camp)
    buildLandmarks(village, resFolder, chestPrompts)

    return {
        groundY = GROUND_Y,
        campfireLight = fireLight,
        campfireLabel = fireLabel,
        campfireFlame = fireCore,
        fuelPrompt = fPrompt,
        chestPrompts = chestPrompts,
        enemiesFolder = enemiesFolder,
        wallsFolder = wallsFolder,
        resourcesFolder = resFolder,
    }
end

return WorldBuilder
