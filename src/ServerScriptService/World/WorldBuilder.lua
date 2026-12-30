--!nonstrict
local WorldBuilder = {}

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

local function makeLabel(parent, text, color, offsetY, maxDist)
    local g = Instance.new("BillboardGui")
    g.Size = UDim2.fromScale(7.5, 1.8)
    g.StudsOffset = Vector3.new(0, offsetY or 4.5, 0)
    g.MaxDistance = maxDist or 60
    g.AlwaysOnTop = false
    g.Parent = parent
    local l = Instance.new("TextLabel")
    l.Name = "Text"
    l.Size = UDim2.fromScale(1, 1)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.Code
    l.TextScaled = true
    l.TextColor3 = color or Color3.fromRGB(255, 255, 255)
    l.TextStrokeTransparency = 0.2
    l.Text = text
    l.Parent = g
    return l
end

local function buildHouse(parent, pos, name)
    local wood = Color3.fromRGB(152, 108, 62)
    local darkWood = Color3.fromRGB(98, 66, 36)
    local stone = Color3.fromRGB(128, 130, 136)
    local m = Instance.new("Model"); m.Name = name; m.Parent = parent
    -- Cobblestone base
    makePart(m, "Base", Vector3.new(16, 1.2, 14), pos + Vector3.new(0, 0.6, 0), stone, Enum.Material.Cobblestone)
    -- Walls with open front doorway
    makePart(m, "WallBack", Vector3.new(16, 10, 1.2), pos + Vector3.new(0, 6.2, 6.4), wood, Enum.Material.WoodPlanks)
    makePart(m, "WallL", Vector3.new(1.2, 10, 14), pos + Vector3.new(-7.4, 6.2, 0), wood, Enum.Material.WoodPlanks)
    makePart(m, "WallR", Vector3.new(1.2, 10, 14), pos + Vector3.new(7.4, 6.2, 0), wood, Enum.Material.WoodPlanks)
    makePart(m, "WallFL", Vector3.new(5.4, 10, 1.2), pos + Vector3.new(-5.3, 6.2, -6.4), wood, Enum.Material.WoodPlanks)
    makePart(m, "WallFR", Vector3.new(5.4, 10, 1.2), pos + Vector3.new(5.3, 6.2, -6.4), wood, Enum.Material.WoodPlanks)
    makePart(m, "WallTopDoor", Vector3.new(5.4, 3.2, 1.2), pos + Vector3.new(0, 9.6, -6.4), wood, Enum.Material.WoodPlanks)
    -- Stepped Minecraft roof
    makePart(m, "Roof1", Vector3.new(18.5, 2, 16.5), pos + Vector3.new(0, 12.2, 0), darkWood, Enum.Material.WoodPlanks)
    makePart(m, "Roof2", Vector3.new(14, 2, 12), pos + Vector3.new(0, 14.2, 0), darkWood, Enum.Material.WoodPlanks)
    -- Doorstep torch
    local torch = makePart(m, "Torch", Vector3.new(1.0, 1.2, 1.0), pos + Vector3.new(3.5, 6.2, -7.2), Color3.fromRGB(255, 198, 68), Enum.Material.Neon, 0, true)
    local tl = Instance.new("PointLight"); tl.Color = torch.Color; tl.Brightness = 1.4; tl.Range = 20; tl.Parent = torch
end

local function buildVillager(parent, pos, name)
    local m = Instance.new("Model"); m.Name = name; m.Parent = parent
    local body = makePart(m, "Body", Vector3.new(2.2, 3.2, 1.5), pos + Vector3.new(0, 2.2, 0), Color3.fromRGB(118, 76, 48), Enum.Material.SmoothPlastic)
    local head = makePart(m, "Head", Vector3.new(2.0, 2.2, 2.0), pos + Vector3.new(0, 4.9, 0), Color3.fromRGB(205, 158, 122), Enum.Material.SmoothPlastic)
    makePart(m, "Nose", Vector3.new(0.55, 0.9, 0.7), pos + Vector3.new(0, 4.6, -1.2), Color3.fromRGB(185, 138, 104), Enum.Material.SmoothPlastic, 0, true)
    makeLabel(head, "Dân làng", Color3.fromRGB(165, 255, 175), 2.5, 45)
    return body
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

    -- Base terrain (Grass + Dirt)
    makePart(village, "DirtBase", Vector3.new(280, 8, 280), Vector3.new(0, -6, 0), Color3.fromRGB(122, 86, 52), Enum.Material.Ground)
    makePart(village, "GrassBase", Vector3.new(280, 4, 280), Vector3.new(0, -0.8, 0), Color3.fromRGB(88, 162, 68), Enum.Material.Grass)
    makePart(village, "Plaza", Vector3.new(54, 0.6, 54), Vector3.new(0, 1.3, 0), Color3.fromRGB(134, 136, 140), Enum.Material.Cobblestone)

    -- Spawn beside Campfire
    local sp = Instance.new("SpawnLocation")
    sp.Size = Vector3.new(10, 1, 10); sp.Position = Vector3.new(0, 1.5, -14)
    sp.Anchored = true; sp.Neutral = true; sp.Duration = 0
    sp.Color = Color3.fromRGB(165, 168, 172); sp.Material = Enum.Material.Cobblestone
    sp.Parent = village

    -- Central Campfire
    local fireBase = makePart(village, "CampfireBase", Vector3.new(5, 1.4, 5), Vector3.new(0, 1.8, 0), Color3.fromRGB(92, 62, 34), Enum.Material.WoodPlanks)
    local fireCore = makePart(village, "CampfireFlame", Vector3.new(2.8, 3.2, 2.8), Vector3.new(0, 3.6, 0), Color3.fromRGB(255, 145, 38), Enum.Material.Neon, 0.1, true)
    fireCore.CanCollide = false
    local fireLight = Instance.new("PointLight")
    fireLight.Name = "FireLight"
    fireLight.Color = Color3.fromRGB(255, 175, 78)
    fireLight.Brightness = 2.6
    fireLight.Range = 55
    fireLight.Parent = fireCore
    local fireLabel = makeLabel(fireCore, "LỬA TRẠI: 100%", Color3.fromRGB(255, 224, 125), 3.6, 70)

    local fPrompt = Instance.new("ProximityPrompt")
    fPrompt.Name = "FuelPrompt"
    fPrompt.ActionText = "Thêm củi (+1 Gỗ)"
    fPrompt.ObjectText = "Lửa trại"
    fPrompt.HoldDuration = 0.15
    fPrompt.MaxActivationDistance = 12
    fPrompt.RequiresLineOfSight = false
    fPrompt.Parent = fireBase

    -- Two blocky village houses + 2 villagers
    buildHouse(village, Vector3.new(-26, 1.2, 24), "VillageHouse1")
    buildHouse(village, Vector3.new(26, 1.2, 24), "VillageHouse2")
    buildVillager(village, Vector3.new(-10, 1.2, 12), "Villager1")
    buildVillager(village, Vector3.new(10, 1.2, 12), "Villager2")

    -- Decorative clouds
    for _, cp in ipairs({ Vector3.new(-60, 74, -40), Vector3.new(50, 78, 35), Vector3.new(0, 72, 60) }) do
        local c = makePart(village, "Cloud", Vector3.new(30, 4, 18), cp, Color3.fromRGB(246, 248, 255), Enum.Material.SmoothPlastic, 0.1, true)
        c.CanCollide = false
    end

    -- 14 Blocky Trees around the village (Wood resource)
    for i = 1, 14 do
        local ang = (math.pi * 2 * i) / 14
        local dist = 58 + (i % 3) * 18
        local bp = Vector3.new(math.cos(ang) * dist, 1.2, math.sin(ang) * dist)
        local trunk = makePart(resFolder, "Tree_" .. tostring(i), Vector3.new(3.2, 10, 3.2), bp + Vector3.new(0, 5, 0), Color3.fromRGB(108, 74, 42), Enum.Material.Wood)
        trunk:SetAttribute("IAB_Resource", "Wood")
        trunk:SetAttribute("IAB_HP", 3)
        trunk:SetAttribute("IAB_MaxHP", 3)
        trunk:SetAttribute("IAB_Depleted", false)
        local leaf = makePart(trunk, "Leaves", Vector3.new(11, 5.5, 11), bp + Vector3.new(0, 11.5, 0), Color3.fromRGB(62, 148, 54), Enum.Material.Grass, 0, true)
        leaf.CanCollide = false
        local cd = Instance.new("ClickDetector"); cd.MaxActivationDistance = 24; cd.Parent = trunk
    end

    -- 10 Stone / Iron Ore nodes (even indices = Iron, odd = Stone)
    for i = 1, 10 do
        local ang = (math.pi * 2 * i) / 10 + 0.3
        local dist = 48 + (i % 2) * 20
        local bp = Vector3.new(math.cos(ang) * dist, 1.2, math.sin(ang) * dist)
        local isIron = (i % 2 == 0)
        local rock = makePart(resFolder, (isIron and "Iron_" or "Stone_") .. tostring(i), Vector3.new(5, 4.5, 5), bp + Vector3.new(0, 2.25, 0), isIron and Color3.fromRGB(122, 126, 134) or Color3.fromRGB(112, 116, 122), Enum.Material.Cobblestone)
        rock:SetAttribute("IAB_Resource", isIron and "Iron" or "Stone")
        rock:SetAttribute("IAB_HP", isIron and 4 or 3)
        rock:SetAttribute("IAB_MaxHP", isIron and 4 or 3)
        rock:SetAttribute("IAB_Depleted", false)
        if isIron then
            for _, off in ipairs({ Vector3.new(2.3, 0.7, 0), Vector3.new(-2.3, -0.4, 0.8), Vector3.new(0.4, 2.1, -0.8) }) do
                local speck = makePart(rock, "IronVein", Vector3.new(1.2, 1.2, 1.2), rock.Position + off, Color3.fromRGB(228, 198, 165), Enum.Material.Metal, 0, true)
                speck.CanCollide = false
            end
        end
        makeLabel(rock, isIron and "Quặng Sắt" or "Đá", isIron and Color3.fromRGB(255, 224, 175) or Color3.fromRGB(220, 224, 232), 4.0, 42)
        local cd = Instance.new("ClickDetector"); cd.MaxActivationDistance = 24; cd.Parent = rock
    end

    -- 4 Loot Chests around the outskirts
    local chestPrompts = {}
    for i, cp in ipairs({ Vector3.new(-74, 2.8, -58), Vector3.new(74, 2.8, -58), Vector3.new(-78, 2.8, 56), Vector3.new(78, 2.8, 56) }) do
        local chest = makePart(chestsFolder, "LootChest_" .. tostring(i), Vector3.new(4, 3, 3), cp, Color3.fromRGB(168, 112, 46), Enum.Material.WoodPlanks)
        chest:SetAttribute("IAB_ChestId", "chest_" .. tostring(i))
        makePart(chest, "Trim", Vector3.new(4.2, 0.6, 3.2), cp + Vector3.new(0, 0.8, 0), Color3.fromRGB(245, 205, 72), Enum.Material.Metal, 0, true).CanCollide = false
        makeLabel(chest, "RƯƠNG ĐỒ", Color3.fromRGB(255, 232, 145), 3.4, 48)
        local pr = Instance.new("ProximityPrompt")
        pr.ActionText = "Mở rương"
        pr.ObjectText = "Vật phẩm sinh tồn"
        pr.HoldDuration = 0.2
        pr.MaxActivationDistance = 12
        pr.RequiresLineOfSight = false
        pr.Parent = chest
        table.insert(chestPrompts, pr)
    end

    return {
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
