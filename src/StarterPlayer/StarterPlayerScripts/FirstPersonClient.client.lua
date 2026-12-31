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

local function setCharacterVisible(visible)
    local char = player.Character
    if not char then return end
    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("BasePart") then
            inst.LocalTransparencyModifier = visible and 0 or 1
        end
    end
end

local function applyCam(snapZoomOut)
    local cam = Workspace.CurrentCamera
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if cam and hum then
        cam.CameraType = Enum.CameraType.Custom
        cam.CameraSubject = hum
    end

    if preferFirst and not menuOpen then
        player.CameraMode = Enum.CameraMode.LockFirstPerson
        player.CameraMinZoomDistance = 0.5
        player.CameraMaxZoomDistance = 0.5
        setCharacterVisible(false)
    else
        player.CameraMode = Enum.CameraMode.Classic
        setCharacterVisible(not preferFirst)
        if not preferFirst and not menuOpen and snapZoomOut then
            -- ALWAYS raise Max BEFORE Min so Roblox doesn't clamp Min to 0.5!
            player.CameraMaxZoomDistance = 13
            player.CameraMinZoomDistance = 13
            task.defer(function()
                task.wait(0.18)
                if not preferFirst and not menuOpen then
                    player.CameraMaxZoomDistance = 28
                    player.CameraMinZoomDistance = 6
                end
            end)
        else
            player.CameraMaxZoomDistance = 28
            player.CameraMinZoomDistance = 6
        end
    end
end

_G.IAB_SetMenuOpen = function(open)
    menuOpen = open == true
    -- Do NOT re-snap zoom when closing the craft drawer
    applyCam(false)
end
_G.IAB_ToggleCam = function()
    preferFirst = not preferFirst
    applyCam(not preferFirst)
    return preferFirst
end
_G.IAB_Swing = function()
    swingTime = 0.22
end

player.CharacterAdded:Connect(function()
    task.wait(0.25)
    applyCam(not preferFirst)
end)
applyCam(false)

-- Crosshair
local cg = Instance.new("ScreenGui"); cg.Name = "IAB_Crosshair"; cg.ResetOnSpawn = false; cg.IgnoreGuiInset = true
cg.Parent = player:WaitForChild("PlayerGui")
local hBar = Instance.new("Frame"); hBar.Size = UDim2.new(0, 14, 0, 2); hBar.Position = UDim2.new(0.5, -7, 0.5, -1)
hBar.BackgroundColor3 = Color3.new(1, 1, 1); hBar.BorderSizePixel = 0; hBar.Parent = cg
local vBar = Instance.new("Frame"); vBar.Size = UDim2.new(0, 2, 0, 14); vBar.Position = UDim2.new(0.5, -1, 0.5, -7)
vBar.BackgroundColor3 = Color3.new(1, 1, 1); vBar.BorderSizePixel = 0; vBar.Parent = cg

-- Detailed multi-part Minecraft voxel tool viewmodel
local vm = Instance.new("Model"); vm.Name = "IAB_Viewmodel"; vm.Parent = Workspace
local parts = {}
local function clearVm()
    for _, e in ipairs(parts) do if e.p then e.p:Destroy() end end
    parts = {}
end
local function addV(size, off, color, mat, refl)
    local p = Instance.new("Part")
    p.Size = size
    p.Color = color
    p.Material = mat or Enum.Material.SmoothPlastic
    p.Reflectance = refl or 0
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Anchored = true
    p.CanCollide = false
    p.CastShadow = false
    p.Parent = vm
    table.insert(parts, { p = p, o = off })
end

local function buildTool(kind, tier)
    clearVm()
    local stick = Color3.fromRGB(92, 60, 32)
    local grip = Color3.fromRGB(64, 42, 24)
    local headMat = Enum.Material.SmoothPlastic
    local headRefl = 0
    local bodyCol, edgeCol, darkCol

    if tier == "Iron" then
        bodyCol = Color3.fromRGB(192, 200, 210)
        edgeCol = Color3.fromRGB(238, 244, 250)
        darkCol = Color3.fromRGB(128, 134, 144)
        headMat = Enum.Material.Metal
        headRefl = 0.12
    elseif tier == "Stone" then
        bodyCol = Color3.fromRGB(132, 136, 144)
        edgeCol = Color3.fromRGB(178, 182, 190)
        darkCol = Color3.fromRGB(88, 92, 98)
    else
        bodyCol = Color3.fromRGB(138, 96, 52)
        edgeCol = Color3.fromRGB(178, 132, 78)
        darkCol = Color3.fromRGB(92, 62, 32)
    end

    if kind == "Sword" then
        addV(Vector3.new(0.18, 0.14, 0.18), CFrame.new(0, -0.58, 0), darkCol, headMat, headRefl)
        addV(Vector3.new(0.13, 0.42, 0.13), CFrame.new(0, -0.32, 0), stick, Enum.Material.Wood)
        addV(Vector3.new(0.15, 0.14, 0.15), CFrame.new(0, -0.26, 0), grip, Enum.Material.Leather)
        addV(Vector3.new(0.66, 0.14, 0.20), CFrame.new(0, -0.06, 0), darkCol, headMat, headRefl)
        addV(Vector3.new(0.50, 0.18, 0.22), CFrame.new(0, -0.02, 0), bodyCol, headMat, headRefl)
        addV(Vector3.new(0.24, 0.86, 0.12), CFrame.new(0, 0.46, 0), bodyCol, headMat, headRefl)
        addV(Vector3.new(0.08, 0.72, 0.14), CFrame.new(0, 0.42, 0), darkCol, headMat, headRefl)
        addV(Vector3.new(0.06, 0.82, 0.08), CFrame.new(-0.13, 0.46, 0), edgeCol, headMat, headRefl)
        addV(Vector3.new(0.06, 0.82, 0.08), CFrame.new(0.13, 0.46, 0), edgeCol, headMat, headRefl)
        addV(Vector3.new(0.18, 0.18, 0.11), CFrame.new(0, 0.94, 0), bodyCol, headMat, headRefl)
        addV(Vector3.new(0.10, 0.14, 0.09), CFrame.new(0, 1.08, 0), edgeCol, headMat, headRefl)
    else
        addV(Vector3.new(0.16, 0.12, 0.16), CFrame.new(0, -0.52, 0), grip, Enum.Material.Wood)
        addV(Vector3.new(0.13, 1.18, 0.13), CFrame.new(0, 0.08, 0), stick, Enum.Material.Wood)
        addV(Vector3.new(0.16, 0.24, 0.16), CFrame.new(0, -0.18, 0), grip, Enum.Material.Leather)
        addV(Vector3.new(0.15, 0.12, 0.15), CFrame.new(0, 0.72, 0), darkCol, headMat, headRefl)
        addV(Vector3.new(0.32, 0.34, 0.18), CFrame.new(-0.12, 0.56, 0), darkCol, headMat, headRefl)
        addV(Vector3.new(0.30, 0.48, 0.16), CFrame.new(-0.30, 0.48, 0), bodyCol, headMat, headRefl)
        addV(Vector3.new(0.22, 0.34, 0.14), CFrame.new(-0.46, 0.36, 0), bodyCol, headMat, headRefl)
        addV(Vector3.new(0.08, 0.44, 0.10), CFrame.new(-0.56, 0.36, 0), edgeCol, headMat, headRefl)
        addV(Vector3.new(0.22, 0.12, 0.13), CFrame.new(-0.28, 0.74, 0), edgeCol, headMat, headRefl)
        addV(Vector3.new(0.18, 0.18, 0.13), CFrame.new(-0.42, 0.16, 0), edgeCol, headMat, headRefl)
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

-- Raycast tap supports both tree trunks and tree leaves!
UserInputService.TouchTapInWorld:Connect(function(pos, processed)
    if processed then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vs = cam.ViewportSize
    local ray = preferFirst and cam:ViewportPointToRay(vs.X * 0.5, vs.Y * 0.5) or cam:ViewportPointToRay(pos.X, pos.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = player.Character and { player.Character, vm } or { vm }
    local res = Workspace:Raycast(ray.Origin, ray.Direction * 28, params)
    if res and res.Instance then
        local target = res.Instance
        if not target:GetAttribute("IAB_Resource") and target.Parent and target.Parent:GetAttribute("IAB_Resource") then
            target = target.Parent
        end
        if target:GetAttribute("IAB_Resource") then
            _G.IAB_Swing()
            remotes.RequestGather:FireServer(target)
        end
    end
end)

-- PC keyboard shortcuts (no need to click tiny locked buttons while in first-person)
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    local kc = input.KeyCode
    if kc == Enum.KeyCode.V then
        local isFP = _G.IAB_ToggleCam()
        if _G.IAB_UpdateCamLabel then _G.IAB_UpdateCamLabel(isFP) end
    elseif kc == Enum.KeyCode.F then
        remotes.RequestFuel:FireServer()
    elseif kc == Enum.KeyCode.Q then
        remotes.RequestEat:FireServer()
    elseif kc == Enum.KeyCode.T or kc == Enum.KeyCode.B then
        remotes.RequestPlaceWall:FireServer()
    elseif kc == Enum.KeyCode.C or kc == Enum.KeyCode.Tab then
        if _G.IAB_ToggleCraft then _G.IAB_ToggleCraft() end
    elseif kc == Enum.KeyCode.E then
        if _G.IAB_DoGather then _G.IAB_DoGather() end
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not menuOpen then
        _G.IAB_Swing()
        remotes.RequestAttack:FireServer()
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
    local bx = math.cos(bobTimer) * (moving and 0.05 or 0.014)
    local by = math.abs(math.sin(bobTimer)) * (moving and 0.06 or 0.014)
    local sw = swingTime > 0 and math.sin((swingTime / 0.22) * math.pi) or 0
    local baseCF = cam and (cam.CFrame * CFrame.new(1.16 + bx, -0.82 + by, -1.78) * CFrame.Angles(math.rad(-14 - sw * 58), math.rad(22), math.rad(-12 - sw * 26))) or CFrame.new(0, -100, 0)
    for _, e in ipairs(parts) do
        e.p.Transparency = show and 0 or 1
        e.p.CFrame = baseCF * e.o
    end
end)
