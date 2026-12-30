--!nonstrict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local WorldBuilder = require(script.Parent:WaitForChild("World"):WaitForChild("WorldBuilder"))

local worldFolder = Workspace:WaitForChild("World")
local world = WorldBuilder.Build(worldFolder)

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

-- Game State
local currentDay = 1
local isNight = false
local campfireFuel = GameConfig.CAMPFIRE_START
local profiles = {}
local openedChests = {}
local activeEnemies = {}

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
        Owned = {},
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

-- Gather resource handler
local function handleGather(player, targetPart)
    if not targetPart or not targetPart:IsA("BasePart") then return end
    local rType = targetPart:GetAttribute("IAB_Resource")
    if type(rType) ~= "string" then return end
    if targetPart:GetAttribute("IAB_Depleted") == true then return end
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root or (root.Position - targetPart.Position).Magnitude > 26 then
        notify(player, "Lại gần cây/đá hơn để chặt/đào!", true)
        return
    end
    local p = profiles[player.UserId]
    if not p then return end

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
        p.Wood += 5; p.Stone += 4; p.Iron += 3; p.Food += 2
        notify(player, "Mở rương: +5 Gỗ, +4 Đá, +3 Sắt, +2 Bánh mì!", false)
        syncPlayer(player)
    end)
end

-- Eat food
rEat.OnServerEvent:Connect(function(player)
    local p = profiles[player.UserId]
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not p or not hum or p.Food < 1 then
        notify(player, "Hết thức ăn rồi!", true)
        return
    end
    p.Food -= 1
    hum.Health = math.min(hum.MaxHealth, hum.Health + GameConfig.FOOD_HEAL)
    notify(player, "+" .. tostring(GameConfig.FOOD_HEAL) .. " HP!", false)
    syncPlayer(player)
end)

-- Place defensive wooden wall
rWall.OnServerEvent:Connect(function(player)
    local p = profiles[player.UserId]
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not p or not root then return end
    if p.Wood < GameConfig.WALL_COST_WOOD then
        notify(player, "Cần " .. tostring(GameConfig.WALL_COST_WOOD) .. " Gỗ để đặt tường!", true)
        return
    end
    p.Wood -= GameConfig.WALL_COST_WOOD
    local wall = Instance.new("Part")
    wall.Name = "WoodWall"
    wall.Size = Vector3.new(8, 5, 1.4)
    wall.CFrame = root.CFrame * CFrame.new(0, 0.5, -7)
    wall.Anchored = true
    wall.Color = Color3.fromRGB(138, 94, 48)
    wall.Material = Enum.Material.WoodPlanks
    wall:SetAttribute("IAB_WallHP", 60)
    wall.Parent = world.wallsFolder
    notify(player, "Đã đặt tường gỗ bảo vệ!", false)
    syncPlayer(player)
end)

-- Crafting
rCraft.OnServerEvent:Connect(function(player, recipeId)
    local p = profiles[player.UserId]
    if not p or type(recipeId) ~= "string" then return end
    local recipe = nil
    for _, r in ipairs(GameConfig.Recipes) do
        if r.Id == recipeId then recipe = r; break end
    end
    if not recipe then return end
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
        if recipe.Damage > p.Damage then p.Damage = recipe.Damage end
        p.ToolKind = "Sword"
        p.ToolColor = (recipe.Id == "iron_sword") and "Iron" or "Stone"
    elseif recipe.Kind == "Axe" then
        p.GatherPower = math.max(p.GatherPower, recipe.GatherBonus or 2)
        p.ToolKind = "Axe"
        p.ToolColor = "Iron"
    end
    notify(player, "Chế tạo xong: " .. recipe.Name .. "!", false)
    syncPlayer(player)
end)

-- Spawn Pillager Raider (blocky Minecraft enemy!)
local function spawnPillager(isBrute)
    local ang = math.random() * math.pi * 2
    local pos = Vector3.new(math.cos(ang) * 86, 4, math.sin(ang) * 86)
    local scale = isBrute and 1.35 or 1.0

    local model = Instance.new("Model")
    model.Name = isBrute and "PillagerBrute" or "Pillager"
    model.Parent = world.enemiesFolder

    local torso = Instance.new("Part")
    torso.Name = "Torso"
    torso.Size = Vector3.new(2.4 * scale, 3.2 * scale, 1.6 * scale)
    torso.Position = pos
    torso.Anchored = true
    torso.Color = isBrute and Color3.fromRGB(72, 28, 34) or Color3.fromRGB(68, 72, 82)
    torso.Material = Enum.Material.SmoothPlastic
    torso.Parent = model

    local head = Instance.new("Part")
    head.Name = "Head"
    head.Size = Vector3.new(2.1 * scale, 2.2 * scale, 2.1 * scale)
    head.Position = pos + Vector3.new(0, 2.7 * scale, 0)
    head.Anchored = true
    head.Color = Color3.fromRGB(142, 148, 144)
    head.Material = Enum.Material.SmoothPlastic
    head.Parent = model

    local eye = Instance.new("Part")
    eye.Name = "Eyes"
    eye.Size = Vector3.new(1.5 * scale, 0.35 * scale, 0.2)
    eye.Position = head.Position + Vector3.new(0, 0.2, -1.08 * scale)
    eye.Anchored = true
    eye.CanCollide = false
    eye.Color = Color3.fromRGB(255, 58, 58)
    eye.Material = Enum.Material.Neon
    eye.Parent = model

    local maxHP = isBrute and (95 + currentDay * 12) or (45 + currentDay * 6)
    local g = Instance.new("BillboardGui")
    g.Size = UDim2.fromScale(6, 1.4)
    g.StudsOffset = Vector3.new(0, 2.5 * scale, 0)
    g.MaxDistance = 55
    g.AlwaysOnTop = false
    g.Parent = head
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.Code
    lbl.TextScaled = true
    lbl.TextColor3 = Color3.fromRGB(255, 110, 110)
    lbl.TextStrokeTransparency = 0.2
    lbl.Text = string.format("%s %d/%d", isBrute and "Brute" or "Cướp", maxHP, maxHP)
    lbl.Parent = g

    local enemy = {
        model = model,
        torso = torso,
        head = head,
        eye = eye,
        label = lbl,
        hp = maxHP,
        maxHP = maxHP,
        speed = isBrute and 6.2 or 8.2,
        dmg = isBrute and 14 or 8,
        cooldown = 0,
        isBrute = isBrute,
    }
    table.insert(activeEnemies, enemy)
end

-- Melee attack nearest Pillager
rAttack.OnServerEvent:Connect(function(player)
    local p = profiles[player.UserId]
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not p or not root then return end

    local bestIdx, bestDist = nil, 15
    for i, e in ipairs(activeEnemies) do
        if e.torso and e.torso.Parent then
            local d = (root.Position - e.torso.Position).Magnitude
            if d < bestDist then
                bestIdx = i
                bestDist = d
            end
        end
    end
    if not bestIdx then
        notify(player, "Không có tên cướp nào ở gần!", true)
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
    end
end)

-- Player setup
Players.PlayerAdded:Connect(function(player)
    profiles[player.UserId] = newProfile()
    task.defer(function() syncPlayer(player) end)
    player.CharacterAdded:Connect(function()
        task.wait(0.4)
        syncPlayer(player)
    end)
end)
Players.PlayerRemoving:Connect(function(player)
    profiles[player.UserId] = nil
end)

-- Enemy AI tick
task.spawn(function()
    while true do
        local dt = task.wait(0.15)
        for i = #activeEnemies, 1, -1 do
            local e = activeEnemies[i]
            if not e.torso or not e.torso.Parent then
                table.remove(activeEnemies, i)
            else
                -- Find nearest alive player, else campfire
                local targetPos = Vector3.new(0, 3, 0)
                local targetHum = nil
                local bestD = 999
                for _, pl in ipairs(Players:GetPlayers()) do
                    local c = pl.Character
                    local r = c and c:FindFirstChild("HumanoidRootPart")
                    local h = c and c:FindFirstChildOfClass("Humanoid")
                    if r and h and h.Health > 0 then
                        local d = (r.Position - e.torso.Position).Magnitude
                        if d < bestD then
                            bestD = d
                            targetPos = r.Position
                            targetHum = h
                        end
                    end
                end
                local delta = Vector3.new(targetPos.X - e.torso.Position.X, 0, targetPos.Z - e.torso.Position.Z)
                local dist = delta.Magnitude
                if dist > 4.2 then
                    local dir = delta.Unit
                    local newPos = e.torso.Position + dir * (e.speed * dt)
                    e.torso.CFrame = CFrame.lookAt(newPos, Vector3.new(targetPos.X, newPos.Y, targetPos.Z))
                    e.head.CFrame = e.torso.CFrame * CFrame.new(0, 2.7 * (e.isBrute and 1.35 or 1), 0)
                    e.eye.CFrame = e.head.CFrame * CFrame.new(0, 0.2, -1.08 * (e.isBrute and 1.35 or 1))
                else
                    e.cooldown -= dt
                    if e.cooldown <= 0 then
                        e.cooldown = 1.15
                        if targetHum then
                            targetHum:TakeDamage(e.dmg)
                        else
                            campfireFuel = math.max(0, campfireFuel - 4)
                        end
                    end
                end
            end
        end
    end
end)

-- Day / Night & Raid Cycle (Day 1 -> 99)
task.spawn(function()
    local phaseTimer = 0
    while true do
        local dt = task.wait(0.5)
        phaseTimer += dt
        if isNight then
            Lighting.ClockTime = 0.5
            Lighting.Brightness = 0.9
            Lighting.Ambient = Color3.fromRGB(48, 52, 72)
            campfireFuel = math.max(0, campfireFuel - GameConfig.CAMPFIRE_DRAIN_PER_SEC_NIGHT * dt)
            if phaseTimer >= GameConfig.NIGHT_SECONDS then
                phaseTimer = 0
                isNight = false
                if currentDay < GameConfig.MAX_DAYS then
                    currentDay += 1
                    notify(nil, "Trời sáng! Ngày " .. tostring(currentDay) .. "/99 bắt đầu.", false)
                else
                    notify(nil, "CHIẾN THẮNG! Bạn đã sống sót qua 99 ngày!", false)
                end
            end
        else
            Lighting.ClockTime = 13.5
            Lighting.Brightness = 2.3
            Lighting.Ambient = Color3.fromRGB(122, 128, 142)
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
        world.campfireLight.Range = 18 + campfireFuel * 0.45
        world.campfireLabel.Text = string.format("LỬA TRẠI: %d%%", math.floor(campfireFuel))
        syncAll()
    end
end)

print("[Invasion and the Block] v0.1 initialized.")
