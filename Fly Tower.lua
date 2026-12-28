-- TowerFly_Stealth.lua
-- Vertical-only fly via VectorForce (Y axis only). Horizontal stays humanoid.
-- Key: 67

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local Rayfield = loadstring(game:HttpGet("https://raw.githubusercontent.com/shlexware/Rayfield/main/source"))()

local KEY = "67"
local LocalPlayer = Players.LocalPlayer

local Settings = {
    Enabled = false,
    VSpeed = 18,
    Smooth = 0.18,
}

-- ── Key gate ────────────────────────────────────────────────────────────────
local function keyPrompt()
    local ok, done = false, false
    local gui = Instance.new("ScreenGui")
    gui.Name = "TowerFlyKeyGate"
    gui.ResetOnSpawn = false
    gui.Parent = CoreGui
    local box = Instance.new("TextBox")
    box.Size = UDim2.fromOffset(220, 44)
    box.Position = UDim2.new(0.5, -110, 0.5, -22)
    box.PlaceholderText = "Enter key"
    box.Text = ""
    box.ClearTextOnFocus = false
    box.Parent = gui
    box.FocusLost:Connect(function()
        if box.Text == KEY then ok = true end
        done = true
        gui:Destroy()
    end)
    task.delay(30, function()
        if not done then done = true; gui:Destroy() end
    end)
    repeat task.wait() until done
    return ok
end
if not keyPrompt() then return end

-- ── Fly state ───────────────────────────────────────────────────────────────
local flying = false
local force = nil
local attachment = nil
local flyConn = nil
local currentY = 0

local function getRoot()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end

local function destroyPhysics()
    if force then force:Destroy() force = nil end
    if attachment then attachment:Destroy() attachment = nil end
end

local function buildPhysics(root)
    destroyPhysics()
    attachment = Instance.new("Attachment")
    attachment.Name = "_TowerFlyAtt"
    attachment.Parent = root

    force = Instance.new("VectorForce")
    force.Name = "_TowerFlyForce"
    force.Attachment0 = attachment
    force.RelativeTo = Enum.ActuatorRelativeTo.World
    force.ApplyAtCenterOfMass = true
    force.Force = Vector3.zero
    force.Parent = root
end

local stopFly

local function startFly()
    if flying then return end
    local root = getRoot()
    if not root then return end
    flying = true
    currentY = 0
    buildPhysics(root)

    if flyConn then flyConn:Disconnect() end
    flyConn = RunService.RenderStepped:Connect(function()
        if not flying then return end

        local r = getRoot()
        if not r or not r.Parent then
            stopFly()
            return
        end
        if force and force.Parent ~= r then
            buildPhysics(r)
        end

        local vertDir = 0
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertDir = 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vertDir = -1 end

        local targetY = vertDir * Settings.VSpeed
        currentY = currentY + (targetY - currentY) * Settings.Smooth

        local mass = r.AssemblyMass
        local gravity = workspace.Gravity
        local holdWeight = mass * gravity

        if force and force.Parent then
            force.Force = Vector3.new(0, holdWeight + currentY * mass, 0)
        end
    end)
end

stopFly = function()
    flying = false
    if flyConn then
        flyConn:Disconnect()
        flyConn = nil
    end
    destroyPhysics()
    local root = getRoot()
    if root then
        root.AssemblyLinearVelocity = Vector3.zero
    end
end

LocalPlayer.CharacterAdded:Connect(function()
    stopFly()
end)

-- ── Rayfield UI ─────────────────────────────────────────────────────────────
local Window = Rayfield:CreateWindow({
    Name = "Tower Fly",
    LoadingTitle = "Tower Fly",
    LoadingSubtitle = "key 67",
    ConfigurationSaving = { Enabled = false },
    KeySystem = false,
})

local Tab = Window:CreateTab("Fly", nil)

Tab:CreateToggle({
    Name = "Enabled (Space = up, Ctrl = down)",
    CurrentValue = false,
    Flag = "Enabled",
    Callback = function(v)
        Settings.Enabled = v
        if v then startFly() else stopFly() end
    end,
})

Tab:CreateSlider({
    Name = "Vertical Speed",
    Range = {8, 60},
    Increment = 2,
    CurrentValue = 18,
    Flag = "VSpeed",
    Callback = function(v) Settings.VSpeed = v end,
})

Tab:CreateSlider({
    Name = "Smoothness",
    Range = {0, 100},
    Increment = 5,
    Suffix = "%",
    CurrentValue = 18,
    Flag = "Smooth",
    Callback = function(v) Settings.Smooth = v / 100 end,
})
