--!nonstrict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local preferFirst = true
local menuOpen = false
local swingTime = 0
local bobTimer = 0

local function applyCam()
    if preferFirst and not menuOpen then
        player.CameraMode = Enum.CameraMode.LockFirstPerson
        player.CameraMinZoomDistance = 0.5
        player.CameraMaxZoomDistance = 0.5
    else
        player.CameraMode = Enum.CameraMode.Classic
        if not menuOpen and not preferFirst then
            player.CameraMinZoomDistance = 10
            player.CameraMaxZoomDistance = 24
        end
    end
end

_G.IAB_SetMenuOpen = function(open)
    menuOpen = open == true
    applyCam()
end
_G.IAB_ToggleCam = function()
    preferFirst = not preferFirst
    applyCam()
    return preferFirst
end
_G.IAB_Swing = function()
    swingTime = 0.22
end
applyCam()

-- Crosshair
local cg = Instance.new("ScreenGui"); cg.Name = "IAB_Crosshair"; cg.ResetOnSpawn = false; cg.IgnoreGuiInset = true
cg.Parent = player:WaitForChild("PlayerGui")
local hBar = Instance.new("Frame"); hBar.Size = UDim2.new(0, 14, 0, 2); hBar.Position = UDim2.new(0.5, -7, 0.5, -1)
hBar.BackgroundColor3 = Color3.new(1, 1, 1); hBar.BorderSizePixel = 0; hBar.Parent = cg
local vBar = Instance.new("Frame"); vBar.Size = UDim2.new(0, 2, 0, 14); vBar.Position = UDim2.new(0.5, -1, 0.5, -7)
vBar.BackgroundColor3 = Color3.new(1, 1, 1); vBar.BorderSizePixel = 0; vBar.Parent = cg

-- Voxel weapon viewmodel
local vm = Instance.new("Model"); vm.Name = "IAB_Viewmodel"; vm.Parent = Workspace
local parts = {}
local function clearVm()
    for _, e in ipairs(parts) do if e.p then e.p:Destroy() end end
    parts = {}
end
local function addV(size, off, color)
    local p = Instance.new("Part")
    p.Size = size; p.Color = color; p.Material = Enum.Material.SmoothPlastic
    p.Anchored = true; p.CanCollide = false; p.CastShadow = false; p.Parent = vm
    table.insert(parts, { p = p, o = off })
end
local function buildTool(kind, tier)
    clearVm()
    local wood = Color3.fromRGB(132, 88, 46)
    local metal = Color3.fromRGB(198, 206, 214)
    if tier == "Stone" then metal = Color3.fromRGB(148, 152, 158)
    elseif tier == "Wood" then metal = Color3.fromRGB(162, 118, 68)
    end
    if kind == "Sword" then
        addV(Vector3.new(0.16, 0.55, 0.16), CFrame.new(0, -0.35, 0), wood)
        addV(Vector3.new(0.65, 0.14, 0.18), CFrame.new(0, -0.05, 0), Color3.fromRGB(92, 68, 42))
        addV(Vector3.new(0.22, 0.95, 0.12), CFrame.new(0, 0.48, 0), metal)
    else
        addV(Vector3.new(0.15, 1.15, 0.15), CFrame.new(0, 0.1, 0), wood)
        addV(Vector3.new(0.55, 0.38, 0.16), CFrame.new(-0.22, 0.52, 0), metal)
        addV(Vector3.new(0.22, 0.24, 0.16), CFrame.new(-0.42, 0.32, 0), metal)
    end
end
buildTool("Axe", "Wood")

local lastKey = ""
remotes.SyncState.OnClientEvent:Connect(function(st)
    local key = tostring(st.ToolKind) .. ":" .. tostring(st.ToolColor)
    if key ~= lastKey then
        lastKey = key
        buildTool(st.ToolKind, st.ToolColor)
    end
end)

UserInputService.TouchTapInWorld:Connect(function(pos, processed)
    if processed then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vs = cam.ViewportSize
    local ray = preferFirst and cam:ViewportPointToRay(vs.X * 0.5, vs.Y * 0.5) or cam:ViewportPointToRay(pos.X, pos.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = player.Character and { player.Character } or {}
    local res = Workspace:Raycast(ray.Origin, ray.Direction * 28, params)
    if res and res.Instance and res.Instance:GetAttribute("IAB_Resource") then
        _G.IAB_Swing()
        remotes.RequestGather:FireServer(res.Instance)
    end
end)

RunService.RenderStepped:Connect(function(dt)
    local cam = Workspace.CurrentCamera
    local show = preferFirst and not menuOpen and cam ~= nil
    hBar.Visible = show; vBar.Visible = show
    if swingTime > 0 then swingTime = math.max(0, swingTime - dt) end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local moving = hum and hum.MoveDirection.Magnitude > 0.1
    bobTimer += dt * (moving and 9.5 or 2.2)
    local bx = math.cos(bobTimer) * (moving and 0.06 or 0.015)
    local by = math.abs(math.sin(bobTimer)) * (moving and 0.07 or 0.015)
    local sw = swingTime > 0 and math.sin((swingTime / 0.22) * math.pi) or 0
    local baseCF = cam and (cam.CFrame * CFrame.new(1.12 + bx, -0.92 + by, -1.8) * CFrame.Angles(math.rad(-15 - sw * 55), math.rad(18), math.rad(-10 - sw * 24))) or CFrame.new(0, -100, 0)
    for _, e in ipairs(parts) do
        e.p.Transparency = show and 0 or 1
        e.p.CFrame = baseCF * e.o
    end
end)
