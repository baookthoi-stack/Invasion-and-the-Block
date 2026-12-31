--!nonstrict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local gui = Instance.new("ScreenGui")
gui.Name = "IAB_MainUI"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function border(inst)
    inst.BorderSizePixel = 0
    local s = Instance.new("UIStroke")
    s.Thickness = 2
    s.Color = Color3.fromRGB(230, 236, 245)
    s.Transparency = 0.42
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = inst
end

local function makeBtn(parent, text, size, pos, bg, ts)
    local b = Instance.new("TextButton")
    b.Size = size; b.Position = pos
    b.BackgroundColor3 = bg; b.BackgroundTransparency = 0.42; b.TextColor3 = Color3.new(1, 1, 1); b.TextStrokeTransparency = 0.45
    b.Font = Enum.Font.Code; b.TextSize = ts or 11; b.Text = text
    b.Modal = false
    b.Parent = parent
    border(b)
    return b
end

-- HUD
local hud = Instance.new("Frame")
hud.Size = UDim2.new(0, 290, 0, 68)
hud.Position = UDim2.new(0, 10, 0, 8)
hud.BackgroundColor3 = Color3.fromRGB(55, 55, 58)
hud.BackgroundTransparency = 0.48
hud.Parent = gui
border(hud)

local hudText = Instance.new("TextLabel")
hudText.Size = UDim2.new(1, -12, 1, -8)
hudText.Position = UDim2.new(0, 6, 0, 4)
hudText.BackgroundTransparency = 1
hudText.Font = Enum.Font.Code
hudText.TextSize = 11
hudText.TextXAlignment = Enum.TextXAlignment.Left
hudText.TextColor3 = Color3.fromRGB(255, 232, 155)
hudText.Text = "Invasion & The Block v0.6\nĐang tải..."
hudText.Parent = hud

-- Toast
local toast = Instance.new("TextLabel")
toast.Size = UDim2.new(0, 320, 0, 30)
toast.Position = UDim2.new(0.5, -160, 1, -96)
toast.BackgroundColor3 = Color3.fromRGB(28, 32, 38)
toast.BackgroundTransparency = 0.42
toast.TextColor3 = Color3.fromRGB(150, 255, 175)
toast.Font = Enum.Font.Code; toast.TextSize = 12
toast.Visible = false; toast.Parent = gui
border(toast)

local tSeq = 0
local function showToast(msg, isErr)
    tSeq += 1; local my = tSeq
    toast.Text = tostring(msg)
    toast.TextColor3 = isErr and Color3.fromRGB(255, 125, 125) or Color3.fromRGB(150, 255, 175)
    toast.Visible = true
    task.delay(2.6, function() if tSeq == my then toast.Visible = false end end)
end
remotes.Notify.OnClientEvent:Connect(showToast)

-- Right buttons (Modal = false so PC first-person mouse lock works!)
local craftBtn = makeBtn(gui, "Rèn", UDim2.new(0, 74, 0, 32), UDim2.new(1, -84, 0, 8), Color3.fromRGB(178, 102, 46), 12)
local camBtn = makeBtn(gui, "Góc 1/3", UDim2.new(0, 74, 0, 30), UDim2.new(1, -84, 0, 46), Color3.fromRGB(92, 96, 102), 10)
camBtn.Activated:Connect(function()
    if _G.IAB_ToggleCam then
        local fp = _G.IAB_ToggleCam()
        camBtn.Text = fp and "Góc 1/3" or "Góc 3/1"
    end
end)

-- Craft drawer (only closeBtn sets Modal = true while drawer is open)
local drawer = Instance.new("Frame")
drawer.Size = UDim2.new(0, 300, 0, 210)
drawer.Position = UDim2.new(0.5, -150, 0.5, -105)
drawer.BackgroundColor3 = Color3.fromRGB(28, 32, 38)
drawer.BackgroundTransparency = 0.36
drawer.Visible = false; drawer.Parent = gui
border(drawer)
local dTitle = Instance.new("TextLabel")
dTitle.Size = UDim2.new(1, -44, 0, 28); dTitle.Position = UDim2.new(0, 10, 0, 4)
dTitle.BackgroundTransparency = 1; dTitle.Font = Enum.Font.Code; dTitle.TextSize = 13
dTitle.TextColor3 = Color3.fromRGB(255, 224, 130); dTitle.TextXAlignment = Enum.TextXAlignment.Left
dTitle.Text = "Chế tạo (Rèn)"; dTitle.Parent = drawer
local closeBtn = makeBtn(drawer, "X", UDim2.new(0, 28, 0, 24), UDim2.new(1, -34, 0, 6), Color3.fromRGB(180, 62, 62), 12)

for i, r in ipairs(GameConfig.Recipes) do
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -16, 0, 36); row.Position = UDim2.new(0, 8, 0, 36 + (i - 1) * 42)
    row.BackgroundColor3 = Color3.fromRGB(54, 58, 66); row.BackgroundTransparency = 0.45; row.Parent = drawer; border(row)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.7, -8, 1, 0); lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1; lbl.Font = Enum.Font.Code; lbl.TextSize = 10
    lbl.TextColor3 = Color3.new(1, 1, 1); lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = string.format("%s (%d Gỗ, %d Đá, %d Sắt)", r.Name, r.CostWood, r.CostStone, r.CostIron)
    lbl.Parent = row
    local cb = makeBtn(row, "Tạo", UDim2.new(0.24, 0, 0, 26), UDim2.new(0.73, 0, 0.5, -13), Color3.fromRGB(198, 118, 42), 11)
    cb.Activated:Connect(function() remotes.RequestCraft:FireServer(r.Id) end)
end

local function setDrawerOpen(open)
    drawer.Visible = open
    closeBtn.Modal = open
    if _G.IAB_SetMenuOpen then _G.IAB_SetMenuOpen(open) end
end
_G.IAB_ToggleCraft = function() setDrawerOpen(not drawer.Visible) end
_G.IAB_UpdateCamLabel = function(fp) camBtn.Text = fp and "Góc 1/3" or "Góc 3/1" end
craftBtn.Activated:Connect(function() setDrawerOpen(not drawer.Visible) end)
closeBtn.Activated:Connect(function() setDrawerOpen(false) end)

-- Bottom Hotbar
local bar = Instance.new("Frame")
bar.Size = UDim2.new(0, 344, 0, 40)
bar.Position = UDim2.new(0.5, -172, 1, -48)
bar.BackgroundTransparency = 1; bar.Parent = gui
local lay = Instance.new("UIListLayout")
lay.FillDirection = Enum.FillDirection.Horizontal
lay.Padding = UDim.new(0, 5)
lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
lay.Parent = bar

local gatherBtn = makeBtn(bar, "Đào/Chặt", UDim2.new(0, 68, 0, 38), UDim2.new(), Color3.fromRGB(62, 148, 86), 10)
local atkBtn = makeBtn(bar, "Đánh", UDim2.new(0, 54, 0, 38), UDim2.new(), Color3.fromRGB(186, 68, 62), 11)
local fuelBtn = makeBtn(bar, "+Củi", UDim2.new(0, 50, 0, 38), UDim2.new(), Color3.fromRGB(205, 132, 42), 11)
local eatBtn = makeBtn(bar, "Ăn", UDim2.new(0, 44, 0, 38), UDim2.new(), Color3.fromRGB(186, 98, 128), 11)
local wallBtn = makeBtn(bar, "Tường", UDim2.new(0, 54, 0, 38), UDim2.new(), Color3.fromRGB(118, 92, 62), 10)

local function doGather()
    if _G.IAB_Swing then _G.IAB_Swing() end
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local wf = Workspace:FindFirstChild("World")
    local rf = wf and wf:FindFirstChild("Resources")
    if not root or not rf then return end
    local best, bestD = nil, 24
    for _, ch in ipairs(rf:GetChildren()) do
        if ch:IsA("BasePart") and ch:GetAttribute("IAB_Depleted") ~= true then
            local d = (root.Position - ch.Position).Magnitude
            if d < bestD then best = ch; bestD = d end
        end
    end
    if best then remotes.RequestGather:FireServer(best) else showToast("Không có cây/đá ở gần!", true) end
end
_G.IAB_DoGather = doGather
gatherBtn.Activated:Connect(doGather)
atkBtn.Activated:Connect(function()
    if _G.IAB_Swing then _G.IAB_Swing() end
    remotes.RequestAttack:FireServer()
end)
fuelBtn.Activated:Connect(function() remotes.RequestFuel:FireServer() end)
eatBtn.Activated:Connect(function() remotes.RequestEat:FireServer() end)
wallBtn.Activated:Connect(function() remotes.RequestPlaceWall:FireServer() end)

remotes.SyncState.OnClientEvent:Connect(function(st)
    local phase = st.IsNight and string.format("XÂM LƯỢC (%d)", st.EnemiesLeft or 0) or "BAN NGÀY"
    hudText.TextColor3 = st.IsNight and Color3.fromRGB(255, 130, 130) or Color3.fromRGB(255, 232, 155)
    hudText.Text = string.format(
        "Ngày %d/%d | %s\nHP %d/%d | Lửa %d%% | Hạ %d\nGỗ %d | Đá %d | Sắt %d | Ăn %d",
        st.Day, st.MaxDays, phase, st.HP, st.MaxHP, st.Campfire, st.Kills,
        st.Wood, st.Stone, st.Iron, st.Food
    )
end)
