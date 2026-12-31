--!nonstrict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local WorldBuilder = require(script.Parent:WaitForChild("World"):WaitForChild("WorldBuilder"))

local worldFolder = Workspace:WaitForChild("World")
local world = WorldBuilder.Build(worldFolder)
local GROUND_Y = world.groundY or 1.25

-- Constants for balanced survival
local ATTACK_COOLDOWN = 0.45
local GATHER_COOLDOWN = 0.38
local PLAYER_CHASE_RANGE = 38
local MAX_ACTIVE_ENEMIES = 16
local VERTICAL_HIT_TOLERANCE = 6.5

-- Remotes
local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local function ensureRemote(name)
    local r = remotes:FindFirstChild(name)
    if not r then
        r = Instance.new("RemoteEvent")
        r.Name = name
        r.Parent = remotes
    end
    return r
end

local rGather = ensureRemote("RequestGather")
local rAttack = ensureRemote("RequestAttack")
local rFuel = ensureRemote("RequestFuel")
local rEat = ensureRemote("RequestEat")
local rWall = ensureRemote("RequestPlaceWall")
local rCraft = ensureRemote("RequestCraft")
local rSync = ensureRemote("SyncState")
local rNotify = ensureRemote("Notify")

-- Initial daytime forest fog
Lighting.FogStart = 85
Lighting.FogEnd = 285
Lighting.FogColor = Color3.fromRGB(168, 202, 188)

-- Game State
local currentDay = 1
local isNight = false
local phaseTimer = 0
local campfireFuel = GameConfig.CAMPFIRE_START
local resettingMatch = false
local profiles = {}
local openedChests = {}
local activeEnemies = {}
local lastAttackTime = {}
local lastGatherTime = {}

local function newProfile()
    return {
        Wood = 4,
        Stone = 0,
        Iron = 0,
        Food = 2,
        Kills = 0,
        Damage = 14,
        GatherPower = 1,
        ToolKind = "Axe",
        ToolColor = "Wood",
        BestSwordDmg = 0,
        BestSwordTier = "Stone",
        BestAxePower = 1,
        BestAxeTier = "Wood",
    }
end

local function notify(player, msg, isErr)
    if player then
        rNotify:FireClient(player, msg, isErr == true)
    else
        rNotify:FireAllClients(msg, isErr == true)
    end
end

local function syncPlayer(player)
    local p = profiles[player.UserId]
    if not p then return end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    rSync:FireClient(player, {
        Day = currentDay,
        MaxDays = GameConfig.MAX_DAYS,
        IsNight = isNight,
        Campfire = math.floor(campfireFuel),
        HP = hum and math.floor(hum.Health) or 100,
        MaxHP = hum and math.floor(hum.MaxHealth) or 100,
        Wood = p.Wood,
        Stone = p.Stone,
        Iron = p.Iron,
        Food = p.Food,
        Kills = p.Kills,
        Damage = p.Damage,
        ToolKind = p.ToolKind,
        ToolColor = p.ToolColor,
        EnemiesLeft = #activeEnemies,
    })
end

local function syncAll()
    for _, pl in ipairs(Players:GetPlayers()) do
        syncPlayer(pl)
    end
end

local function clearEnemies()
    for i = #activeEnemies, 1, -1 do
        local e = activeEnemies[i]
        if e.model and e.model.Parent then
            e.model:Destroy()
        end
        activeEnemies[i] = nil
    end
end

local function clearWalls()
    for _, w in ipairs(world.wallsFolder:GetChildren()) do
        w:Destroy()
    end
end

local function resetMatch(reasonMsg, isWin)
    if resettingMatch then return end
    resettingMatch = true
    clearEnemies()
    clearWalls()
    notify(nil, reasonMsg, not isWin)
    task.wait(isWin and 5.0 or 4.0)
    currentDay = 1
    isNight = false
    phaseTimer = 0
    campfireFuel = GameConfig.CAMPFIRE_START
    openedChests = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        profiles[pl.UserId] = newProfile()
        local char = pl.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            hum.Health = hum.MaxHealth
            local root = char:FindFirstChild("HumanoidRootPart")
            if root then root.CFrame = CFrame.new(0, 4.5, -14) end
        else
            pl:LoadCharacter()
        end
    end
    for _, node in ipairs(world.resourcesFolder:GetChildren()) do
        if node:IsA("BasePart") and node:GetAttribute("IAB_Resource") then
            node:SetAttribute("IAB_HP", node:GetAttribute("IAB_MaxHP") or 3)
            node:SetAttribute("IAB_Depleted", false)
            node.Transparency = 0
            node.CanCollide = true
            for _, ch in ipairs(node:GetChildren()) do
                if ch:IsA("BasePart") then ch.Transparency = 0 end
            end
        end
    end
    Lighting.ClockTime = 13.5
    Lighting.Brightness = 2.2
    Lighting.Ambient = Color3.fromRGB(122, 130, 142)
    Lighting.FogStart = 85
    Lighting.FogEnd = 285
    Lighting.FogColor = Color3.fromRGB(168, 202, 188)
    world.campfireLabel.Text = string.format("LỬA TRẠI: %d%%", math.floor(campfireFuel))
    resettingMatch = false
    notify(nil, "Ván mới bắt đầu! Ngày 1/99 — Bảo vệ lửa trại!", false)
    syncAll()
end

local function initPlayer(player)
    if not profiles[player.UserId] then
        profiles[player.UserId] = newProfile()
    end
    task.defer(function() syncPlayer(player) end)
    player.CharacterAdded:Connect(function()
        task.wait(0.35)
        syncPlayer(player)
    end)
end

-- Handle both future players and anyone already inside server at boot
Players.PlayerAdded:Connect(initPlayer)
for _, pl in ipairs(Players:GetPlayers()) do
    initPlayer(pl)
end
Players.PlayerRemoving:Connect(function(player)
    profiles[player.UserId] = nil
    lastAttackTime[player.UserId] = nil
    lastGatherTime[player.UserId] = nil
end)

-- Gather resource handler (with server cooldown + dead-player guard + leaves support)
local function handleGather(player, targetPart)
    if resettingMatch or not targetPart or not targetPart:IsA("BasePart") then return end
    local rType = targetPart:GetAttribute("IAB_Resource")
    if type(rType) ~= "string" and targetPart.Parent and targetPart.Parent:IsA("BasePart") then
        targetPart = targetPart.Parent
        rType = targetPart:GetAttribute("IAB_Resource")
    end
    if type(rType) ~= "string" then return end
    if targetPart:GetAttribute("IAB_Depleted") == true then return end

    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health <= 0 then return end

    local now = os.clock()
    if lastGatherTime[player.UserId] and (now - lastGatherTime[player.UserId]) < GATHER_COOLDOWN then
        return
    end
    lastGatherTime[player.UserId] = now

    if (root.Position - targetPart.Position).Magnitude > 26 then
        notify(player, "Lại gần cây/đá hơn để chặt/đào!", true)
        return
    end
    local p = profiles[player.UserId]
    if not p then return end

    -- Auto-switch visual viewmodel to best owned Axe while gathering
    p.ToolKind = "Axe"
    p.ToolColor = p.BestAxeTier

    local hp = (targetPart:GetAttribute("IAB_HP") or 1) - p.GatherPower
    if hp <= 0 then
        targetPart:SetAttribute("IAB_Depleted", true)
        targetPart.Transparency = 0.85
        targetPart.CanCollide = false
        for _, ch in ipairs(targetPart:GetChildren()) do
            if ch:IsA("BasePart") then ch.Transparency = 0.9 end
        end
        local gain = (rType == "Wood") and 3 or 2
        p[rType] = (p[rType] or 0) + gain
        local vnName = rType == "Wood" and "Gỗ" or (rType == "Iron" and "Sắt" or "Đá")
        notify(player, string.format("+%d %s", gain, vnName), false)
        local maxHP = targetPart:GetAttribute("IAB_MaxHP") or 3
        task.delay(18, function()
            if targetPart and targetPart.Parent then
                targetPart:SetAttribute("IAB_HP", maxHP)
                targetPart:SetAttribute("IAB_Depleted", false)
                targetPart.Transparency = 0
                targetPart.CanCollide = true
                for _, ch in ipairs(targetPart:GetChildren()) do
                    if ch:IsA("BasePart") then ch.Transparency = 0 end
                end
            end
        end)
    else
        targetPart:SetAttribute("IAB_HP", hp)
    end
    syncPlayer(player)
end

for _, inst in ipairs(world.resourcesFolder:GetDescendants()) do
    if inst:IsA("ClickDetector") and inst.Parent then
        local part = inst.Parent
        inst.MouseClick:Connect(function(player)
            handleGather(player, part)
        end)
    end
end
rGather.OnServerEvent:Connect(handleGather)

-- Campfire fuel
local function addFuel(player)
    if resettingMatch then return end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    local p = profiles[player.UserId]
    if not p or p.Wood < 1 then
        notify(player, "Cần ít nhất 1 Gỗ để thêm củi!", true)
        return
    end
    p.Wood -= 1
    campfireFuel = math.min(GameConfig.CAMPFIRE_MAX, campfireFuel + GameConfig.WOOD_FUEL_AMOUNT)
    notify(player, "Đã thêm củi! Lửa trại: " .. tostring(math.floor(campfireFuel)) .. "%", false)
    syncAll()
end
world.fuelPrompt.Triggered:Connect(addFuel)
rFuel.OnServerEvent:Connect(addFuel)

-- Loot chests
for _, pr in ipairs(world.chestPrompts) do
    pr.Triggered:Connect(function(player)
        if resettingMatch then return end
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local chest = pr.Parent
        if not chest then return end
        local cid = chest:GetAttribute("IAB_ChestId")
        openedChests[player.UserId] = openedChests[player.UserId] or {}
        if openedChests[player.UserId][cid] then
            notify(player, "Bạn đã mở rương này rồi!", true)
            return
        end
        local p = profiles[player.UserId]
        if not p then return end
        openedChests[player.UserId][cid] = true
        local isRare = chest:GetAttribute("IAB_ChestTier") == "Rare"
        if isRare then
            p.Wood += 10; p.Stone += 8; p.Iron += 6; p.Food += 4
            notify(player, "Mở Rương Hiếm: +10 Gỗ, +8 Đá, +6 Sắt, +4 Bánh mì!", false)
        else
            p.Wood += 5; p.Stone += 4; p.Iron += 3; p.Food += 2
            notify(player, "Mở rương: +5 Gỗ, +4 Đá, +3 Sắt, +2 Bánh mì!", false)
        end
        syncPlayer(player)
    end)
end

-- Eat food
rEat.OnServerEvent:Connect(function(player)
    if resettingMatch then return end
    local p = profiles[player.UserId]
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not p or not hum or hum.Health <= 0 then return end
    if p.Food < 1 then
        notify(player, "Hết thức ăn rồi!", true)
        return
    end
    p.Food -= 1
    hum.Health = math.min(hum.MaxHealth, hum.Health + GameConfig.FOOD_HEAL)
    notify(player, "+" .. tostring(GameConfig.FOOD_HEAL) .. " HP!", false)
    syncPlayer(player)
end)

-- Place defensive wooden wall grounded cleanly on GROUND_Y
rWall.OnServerEvent:Connect(function(player)
    if resettingMatch then return end
    local p = profiles[player.UserId]
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not p or not root or not hum or hum.Health <= 0 then return end
    if p.Wood < GameConfig.WALL_COST_WOOD then
        notify(player, "Cần " .. tostring(GameConfig.WALL_COST_WOOD) .. " Gỗ để đặt tường!", true)
        return
    end
    p.Wood -= GameConfig.WALL_COST_WOOD

    local look = root.CFrame.LookVector
    local flatLook = Vector3.new(look.X, 0, look.Z)
    if flatLook.Magnitude < 0.05 then flatLook = Vector3.new(0, 0, -1) else flatLook = flatLook.Unit end
    local wallSize = Vector3.new(8, 5.2, 1.5)
    local placePos = Vector3.new(root.Position.X, GROUND_Y + wallSize.Y * 0.5, root.Position.Z) + flatLook * 7.5

    local wall = Instance.new("Part")
    wall.Name = "WoodWall"
    wall.Size = wallSize
    wall.CFrame = CFrame.lookAt(placePos, placePos + flatLook)
    wall.Anchored = true
    wall.Color = Color3.fromRGB(138, 94, 48)
    wall.Material = Enum.Material.WoodPlanks
    wall:SetAttribute("IAB_WallHP", 60)
    wall:SetAttribute("IAB_WallMaxHP", 60)
    wall.Parent = world.wallsFolder

    local wg = Instance.new("BillboardGui")
    wg.Size = UDim2.fromScale(4.5, 0.9); wg.StudsOffset = Vector3.new(0, 3.2, 0); wg.MaxDistance = 30; wg.Parent = wall
    local wl = Instance.new("TextLabel"); wl.Name = "Text"; wl.Size = UDim2.fromScale(1, 1); wl.BackgroundTransparency = 1
    wl.Font = Enum.Font.Code; wl.TextScaled = true; wl.TextColor3 = Color3.fromRGB(255, 224, 150)
    wl.TextStrokeTransparency = 0.2; wl.Text = "Tường 60/60"; wl.Parent = wg

    notify(player, "Đã đặt tường gỗ bảo vệ!", false)
    syncPlayer(player)
end)

-- Crafting (prevent downgrading or buying an already-owned weaker/equal tool)
rCraft.OnServerEvent:Connect(function(player, recipeId)
    if resettingMatch then return end
    local p = profiles[player.UserId]
    if not p or type(recipeId) ~= "string" then return end
    local recipe = nil
    for _, r in ipairs(GameConfig.Recipes) do
        if r.Id == recipeId then recipe = r; break end
    end
    if not recipe then return end
    if recipe.Kind == "Sword" and p.BestSwordDmg >= (recipe.Damage or 0) then
        notify(player, "Bạn đã có kiếm ngang hoặc mạnh hơn!", true)
        return
    end
    if recipe.Kind == "Axe" and p.BestAxePower >= (recipe.GatherBonus or 2) then
        notify(player, "Bạn đã có rìu ngang hoặc mạnh hơn!", true)
        return
    end
    if p.Wood < recipe.CostWood or p.Stone < recipe.CostStone or p.Iron < recipe.CostIron then
        notify(player, "Chưa đủ nguyên liệu!", true)
        return
    end
    p.Wood -= recipe.CostWood
    p.Stone -= recipe.CostStone
    p.Iron -= recipe.CostIron
    if recipe.Kind == "Food" then
        p.Food += recipe.Food or 1
    elseif recipe.Kind == "Sword" then
        p.BestSwordDmg = recipe.Damage
        p.BestSwordTier = (recipe.Id == "iron_sword") and "Iron" or "Stone"
        p.Damage = recipe.Damage
        p.ToolKind = "Sword"
        p.ToolColor = p.BestSwordTier
    elseif recipe.Kind == "Axe" then
        p.BestAxePower = recipe.GatherBonus or 2
        p.BestAxeTier = "Iron"
        p.GatherPower = p.BestAxePower
        p.ToolKind = "Axe"
        p.ToolColor = p.BestAxeTier
    end
    notify(player, "Chế tạo xong: " .. recipe.Name .. "!", false)
    syncPlayer(player)
end)

-- Detailed Minecraft-style humanoid Pillager / Brute Raider grounded cleanly on GROUND_Y
local function spawnPillager(isBrute)
    if #activeEnemies >= MAX_ACTIVE_ENEMIES then return end
    local s = isBrute and 1.32 or 1.0
    local ang = math.random() * math.pi * 2
    -- Legs bottom is -3.45 * s relative to torso center -> rest flush on GROUND_Y
    local pos = Vector3.new(math.cos(ang) * 96, GROUND_Y + 3.45 * s, math.sin(ang) * 96)

    local model = Instance.new("Model")
    model.Name = isBrute and "PillagerBrute" or "Pillager"
    model.Parent = world.enemiesFolder

    local parts = {}
    local function addP(name, size, offset, color, mat, noShadow)
        local p = Instance.new("Part")
        p.Name = name
        p.Size = size * s
        p.Anchored = true
        p.CanCollide = (name == "Torso")
        p.CastShadow = not noShadow
        p.TopSurface = Enum.SurfaceType.Smooth
        p.BottomSurface = Enum.SurfaceType.Smooth
        p.Color = color
        p.Material = mat or Enum.Material.SmoothPlastic
        p.Parent = model
        table.insert(parts, { part = p, off = offset, name = name })
        return p
    end

    local skin = Color3.fromRGB(148, 156, 150)
    local skinDark = Color3.fromRGB(108, 114, 110)
    local tunic = isBrute and Color3.fromRGB(88, 32, 34) or Color3.fromRGB(64, 68, 78)
    local trim = isBrute and Color3.fromRGB(218, 178, 68) or Color3.fromRGB(98, 102, 112)
    local pants = Color3.fromRGB(48, 52, 60)
    local wood = Color3.fromRGB(102, 66, 36)
    local iron = isBrute and Color3.fromRGB(72, 76, 84) or Color3.fromRGB(186, 194, 204)

    local torso = addP("Torso", Vector3.new(2.2, 2.6, 1.35), CFrame.new(0, 0, 0), tunic, Enum.Material.SmoothPlastic)
    addP("Belt", Vector3.new(2.3, 0.4, 1.45), CFrame.new(0, -0.85, 0), Color3.fromRGB(62, 42, 28), Enum.Material.SmoothPlastic, true)
    addP("ChestStrap", Vector3.new(2.28, 0.45, 1.42), CFrame.new(0, 0.72, 0), trim, Enum.Material.Metal, true)
    if isBrute then
        addP("ShoulderL", Vector3.new(0.95, 0.85, 1.48), CFrame.new(-1.45, 0.95, 0), trim, Enum.Material.Metal, true)
        addP("ShoulderR", Vector3.new(0.95, 0.85, 1.48), CFrame.new(1.45, 0.95, 0), trim, Enum.Material.Metal, true)
    end

    local head = addP("Head", Vector3.new(1.9, 2.15, 1.9), CFrame.new(0, 2.4, 0), skin, Enum.Material.SmoothPlastic)
    addP("Nose", Vector3.new(0.52, 0.92, 0.65), CFrame.new(0, 2.02, -1.16), skinDark, Enum.Material.SmoothPlastic, true)
    addP("BrowL", Vector3.new(0.68, 0.24, 0.16), CFrame.new(-0.44, 2.78, -0.98), Color3.fromRGB(40, 42, 46), Enum.Material.SmoothPlastic, true)
    addP("BrowR", Vector3.new(0.68, 0.24, 0.16), CFrame.new(0.44, 2.78, -0.98), Color3.fromRGB(40, 42, 46), Enum.Material.SmoothPlastic, true)
    addP("CoatTrim", Vector3.new(2.26, 0.32, 1.44), CFrame.new(0, -1.16, 0), trim, Enum.Material.SmoothPlastic, true)
    addP("EyeL", Vector3.new(0.4, 0.26, 0.14), CFrame.new(-0.46, 2.46, -0.97), Color3.fromRGB(255, 58, 58), Enum.Material.Neon, true)
    addP("EyeR", Vector3.new(0.4, 0.26, 0.14), CFrame.new(0.46, 2.46, -0.97), Color3.fromRGB(255, 58, 58), Enum.Material.Neon, true)
    if isBrute then
        addP("Helm", Vector3.new(2.08, 0.62, 2.08), CFrame.new(0, 3.25, 0), Color3.fromRGB(64, 68, 76), Enum.Material.Metal, true)
        addP("HornL", Vector3.new(0.32, 0.85, 0.32), CFrame.new(-1.12, 3.62, 0), Color3.fromRGB(224, 214, 186), Enum.Material.SmoothPlastic, true)
        addP("HornR", Vector3.new(0.32, 0.85, 0.32), CFrame.new(1.12, 3.62, 0), Color3.fromRGB(224, 214, 186), Enum.Material.SmoothPlastic, true)
    else
        addP("Hair", Vector3.new(2.0, 0.42, 2.0), CFrame.new(0, 3.32, 0), Color3.fromRGB(54, 48, 44), Enum.Material.SmoothPlastic, true)
    end

    addP("LegL", Vector3.new(0.95, 2.2, 1.0), CFrame.new(-0.55, -2.35, 0), pants, Enum.Material.SmoothPlastic)
    addP("LegR", Vector3.new(0.95, 2.2, 1.0), CFrame.new(0.55, -2.35, 0), pants, Enum.Material.SmoothPlastic)
    addP("ArmL", Vector3.new(0.85, 2.25, 0.9), CFrame.new(-1.55, 0.15, 0), tunic, Enum.Material.SmoothPlastic)
    addP("ArmR", Vector3.new(0.85, 2.25, 0.9), CFrame.new(1.55, 0.15, -0.35), tunic, Enum.Material.SmoothPlastic)
    addP("AxeHandle", Vector3.new(0.28, 2.4, 0.28), CFrame.new(1.55, 0.35, -1.45), wood, Enum.Material.Wood, true)
    addP("AxeBlade", Vector3.new(0.28, 1.15, 1.25), CFrame.new(1.55, 1.1, -1.95), iron, Enum.Material.Metal, true)

    local maxHP = isBrute and (95 + currentDay * 12) or (45 + currentDay * 6)
    local g = Instance.new("BillboardGui")
    g.Size = UDim2.fromScale(6.2, 1.4)
    g.StudsOffset = Vector3.new(0, 2.6 * s, 0)
    g.MaxDistance = 58
    g.AlwaysOnTop = false
    g.Parent = head
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.Code
    lbl.TextScaled = true
    lbl.TextColor3 = isBrute and Color3.fromRGB(255, 185, 85) or Color3.fromRGB(255, 110, 110)
    lbl.TextStrokeTransparency = 0.15
    lbl.Text = string.format("%s %d/%d", isBrute and "Brute" or "Cướp", maxHP, maxHP)
    lbl.Parent = g

    local rootCF = CFrame.new(pos)
    for _, entry in ipairs(parts) do
        local scaledPos = entry.off.Position * s
        entry.part.CFrame = rootCF * CFrame.new(scaledPos) * (entry.off - entry.off.Position)
    end

    table.insert(activeEnemies, {
        model = model,
        torso = torso,
        parts = parts,
        scale = s,
        label = lbl,
        hp = maxHP,
        maxHP = maxHP,
        speed = isBrute and 6.4 or 8.4,
        dmg = isBrute and 14 or 8,
        cooldown = 0,
        anim = math.random() * 6,
        atkAnim = 0,
        isBrute = isBrute,
    })
end

-- Helper to pose all enemy limbs cleanly
local function poseEnemy(e, rootCF, walkSwing, atkSwing)
    local s = e.scale
    for _, entry in ipairs(e.parts) do
        local sp = entry.off.Position * s
        local extra = CFrame.new()
        if entry.name == "LegL" then extra = CFrame.Angles(walkSwing, 0, 0)
        elseif entry.name == "LegR" then extra = CFrame.Angles(-walkSwing, 0, 0)
        elseif entry.name == "ArmL" then extra = CFrame.Angles(-walkSwing * 0.8, 0, 0)
        elseif entry.name == "ArmR" or entry.name == "AxeHandle" or entry.name == "AxeBlade" then
            extra = CFrame.Angles(walkSwing * 0.65 - math.rad(16) - atkSwing, 0, 0)
        end
        entry.part.CFrame = rootCF * CFrame.new(sp) * extra
    end
end

-- Melee attack nearest Pillager (with cooldown, dead-player check, vertical distance check)
rAttack.OnServerEvent:Connect(function(player)
    if resettingMatch then return end
    local p = profiles[player.UserId]
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not p or not root or not hum or hum.Health <= 0 then return end

    local now = os.clock()
    if lastAttackTime[player.UserId] and (now - lastAttackTime[player.UserId]) < ATTACK_COOLDOWN then
        return
    end
    lastAttackTime[player.UserId] = now

    -- Auto-switch visual viewmodel to best owned Sword when attacking
    if p.BestSwordDmg > 0 then
        p.ToolKind = "Sword"
        p.ToolColor = p.BestSwordTier
        p.Damage = p.BestSwordDmg
    end

    local bestIdx, bestDist = nil, 16
    for i, e in ipairs(activeEnemies) do
        if e.torso and e.torso.Parent then
            local dy = math.abs(root.Position.Y - e.torso.Position.Y)
            local d = (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(e.torso.Position.X, 0, e.torso.Position.Z)).Magnitude
            if dy <= VERTICAL_HIT_TOLERANCE and d < bestDist then
                bestIdx = i
                bestDist = d
            end
        end
    end
    if not bestIdx then
        notify(player, "Không có tên cướp nào trong tầm đánh!", true)
        syncPlayer(player)
        return
    end
    local e = activeEnemies[bestIdx]
    e.hp -= p.Damage
    if e.hp <= 0 then
        e.model:Destroy()
        table.remove(activeEnemies, bestIdx)
        p.Kills += 1
        p.Iron += e.isBrute and 2 or 1
        if math.random() < 0.45 then p.Food += 1 end
        notify(player, string.format("Hạ %s! +%d Sắt", e.isBrute and "Brute" or "Cướp", e.isBrute and 2 or 1), false)
        syncAll()
    else
        e.label.Text = string.format("%s %d/%d", e.isBrute and "Brute" or "Cướp", e.hp, e.maxHP)
        notify(player, string.format("-%d HP (%s)", p.Damage, e.isBrute and "Brute" or "Cướp"), false)
        syncPlayer(player)
    end
end)

-- Smooth Enemy AI tick (12.5 Hz) with crash-safe iteration, wall collision, obstacle steering & high-ground ignore
local wallRayParams = RaycastParams.new()
wallRayParams.FilterType = Enum.RaycastFilterType.Include
local obstacleRayParams = RaycastParams.new()
obstacleRayParams.FilterType = Enum.RaycastFilterType.Include

task.spawn(function()
    while true do
        local dt = task.wait(0.08)
        if resettingMatch then continue end
        wallRayParams.FilterDescendantsInstances = { world.wallsFolder }
        local villageFolder = worldFolder:FindFirstChild("Village")
        obstacleRayParams.FilterDescendantsInstances = villageFolder and { world.resourcesFolder, villageFolder } or { world.resourcesFolder }

        for i = #activeEnemies, 1, -1 do
            if resettingMatch then break end
            local e = activeEnemies[i]
            if not e then break end
            if not e.torso or not e.torso.Parent then
                table.remove(activeEnemies, i)
            else
                if e.atkAnim > 0 then e.atkAnim = math.max(0, e.atkAnim - dt * 5.0) end
                local atkAngle = math.sin(e.atkAnim * math.pi) * math.rad(68)

                -- Target nearest reachable alive player (same height & within PLAYER_CHASE_RANGE); otherwise rush Campfire!
                local targetPos = Vector3.new(0, e.torso.Position.Y, 0)
                local targetHum = nil
                local bestD = PLAYER_CHASE_RANGE
                for _, pl in ipairs(Players:GetPlayers()) do
                    local c = pl.Character
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    local h = c and c:FindFirstChildOfClass("Humanoid")
                    if r and h and h.Health > 0 then
                        local dy = math.abs(r.Position.Y - e.torso.Position.Y)
                        if dy <= VERTICAL_HIT_TOLERANCE then
                            local d = (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(e.torso.Position.X, 0, e.torso.Position.Z)).Magnitude
                            if d < bestD then
                                bestD = d
                                targetPos = r.Position
                                targetHum = h
                            end
                        end
                    end
                end

                local delta = Vector3.new(targetPos.X - e.torso.Position.X, 0, targetPos.Z - e.torso.Position.Z)
                local dist = delta.Magnitude
                if dist > 4.4 then
                    local dir = delta.Unit
                    local hit = Workspace:Raycast(e.torso.Position, dir * 3.6, wallRayParams)
                    if hit and hit.Instance and hit.Instance:GetAttribute("IAB_WallHP") then
                        local wall = hit.Instance
                        local lookCF = CFrame.lookAt(e.torso.Position, e.torso.Position + dir)
                        poseEnemy(e, lookCF, 0, atkAngle)
                        e.cooldown -= dt
                        if e.cooldown <= 0 then
                            e.cooldown = 1.05
                            e.atkAnim = 1.0
                            local whp = (wall:GetAttribute("IAB_WallHP") or 60) - e.dmg
                            if whp <= 0 then
                                wall:Destroy()
                            else
                                wall:SetAttribute("IAB_WallHP", whp)
                                local lbl = wall:FindFirstChildWhichIsA("TextLabel", true)
                                if lbl then
                                    lbl.Text = string.format("Tường %d/%d", whp, wall:GetAttribute("IAB_WallMaxHP") or 60)
                                end
                            end
                        end
                    else
                        -- Steer around solid houses/trees/fences instead of clipping through
                        local obs = Workspace:Raycast(e.torso.Position, dir * 3.8, obstacleRayParams)
                        local moveDir = dir
                        if obs and obs.Instance and obs.Instance.CanCollide and obs.Instance.Name ~= "Plaza" and obs.Instance.Name ~= "VillageGrass" and obs.Instance.Name ~= "ForestFloor" and obs.Instance.Name ~= "TrailNS" and obs.Instance.Name ~= "TrailEW" and obs.Instance.Name ~= "FireStone" and obs.Instance.Name ~= "CampfireBase" and obs.Instance.Name ~= "CampfireLog2" and obs.Instance.Name ~= "SpawnLocation" and obs.Instance.Name ~= "QuarryFloor" and obs.Instance.Name ~= "FarmDirt" then
                            local side = dir:Cross(Vector3.yAxis)
                            if (i % 2 == 0) then side = -side end
                            moveDir = (dir * 0.25 + side * 0.95).Unit
                        end
                        local newPos = e.torso.Position + moveDir * (e.speed * dt)
                        local rootCF = CFrame.lookAt(newPos, newPos + moveDir)
                        e.anim += dt * 9.5
                        poseEnemy(e, rootCF, math.sin(e.anim) * math.rad(28), atkAngle)
                    end
                else
                    local lookCF = CFrame.lookAt(e.torso.Position, Vector3.new(targetPos.X, e.torso.Position.Y, targetPos.Z))
                    poseEnemy(e, lookCF, 0, atkAngle)
                    e.cooldown -= dt
                    if e.cooldown <= 0 then
                        e.cooldown = 1.15
                        e.atkAnim = 1.0
                        if targetHum then
                            targetHum:TakeDamage(e.dmg)
                        else
                            campfireFuel = math.max(0, campfireFuel - 4)
                            if campfireFuel <= 0 then
                                task.spawn(function()
                                    resetMatch("LỬA TRẠI ĐÃ TẮT! THUA CUỘC — Chơi lại từ Ngày 1...", false)
                                end)
                                break
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- Day / Night & Raid Cycle (pauses when server empty, clears raiders at dawn, real win/lose reset)
task.spawn(function()
    while true do
        local dt = task.wait(0.5)
        if resettingMatch then continue end
        if #Players:GetPlayers() == 0 then continue end

        phaseTimer += dt
        if isNight then
            Lighting.ClockTime = 0.5
            Lighting.Brightness = 1.05
            Lighting.Ambient = Color3.fromRGB(58, 64, 86)
            Lighting.FogStart = 34
            Lighting.FogEnd = 152
            Lighting.FogColor = Color3.fromRGB(16, 20, 34)
            campfireFuel = math.max(0, campfireFuel - GameConfig.CAMPFIRE_DRAIN_PER_SEC_NIGHT * dt)
            if campfireFuel <= 0 then
                task.spawn(function()
                    resetMatch("LỬA TRẠI ĐÃ TẮT! THUA CUỘC — Chơi lại từ Ngày 1...", false)
                end)
                continue
            end
            if phaseTimer >= GameConfig.NIGHT_SECONDS then
                phaseTimer = 0
                isNight = false
                clearEnemies()
                if currentDay >= GameConfig.MAX_DAYS then
                    task.spawn(function()
                        resetMatch("CHIẾN THẮNG! Bạn đã sống sót qua 99 ngày! Chơi lại từ Ngày 1...", true)
                    end)
                else
                    currentDay += 1
                    notify(nil, "Bình minh! Bọn cướp rút lui — Ngày " .. tostring(currentDay) .. "/99 bắt đầu.", false)
                end
            end
        else
            Lighting.ClockTime = 13.5
            Lighting.Brightness = 2.2
            Lighting.Ambient = Color3.fromRGB(122, 130, 142)
            Lighting.FogStart = 85
            Lighting.FogEnd = 285
            Lighting.FogColor = Color3.fromRGB(168, 202, 188)
            if phaseTimer >= GameConfig.DAY_SECONDS then
                phaseTimer = 0
                isNight = true
                local count = math.min(12, 2 + math.floor(currentDay * 0.7))
                for k = 1, count do
                    spawnPillager(currentDay >= 3 and k == count)
                end
                notify(nil, string.format("XÂM LƯỢC ĐÊM %d! %d tên Cướp Dân Làng đang kéo tới!", currentDay, count), true)
            end
        end
        world.campfireLight.Range = 20 + campfireFuel * 0.42
        world.campfireLabel.Text = string.format("LỬA TRẠI: %d%%", math.floor(campfireFuel))
        syncAll()
    end
end)

print("[Invasion and the Block] v0.6 initialized.")
