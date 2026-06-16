-- =============================================
-- Rivals All-in-One (Delta - Anti Freeze Version)
-- =============================================

if not game:IsLoaded() then game.Loaded:Wait() end
if game.GameId ~= 6035872082 then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = workspace

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

print("Rivals All-in-One Anti-Freeze Version Loading...")

-- ==================== ANTICHEAT DISABLER ====================
pcall(function()
    local KickNames = {"Kick", "kick"}
    for _, name in ipairs(KickNames) do
        local fn = player[name]
        if type(fn) == "function" then
            hookfunction(fn, newcclosure(function(self, ...) 
                if self == player then return end 
                return fn(self, ...) 
            end))
        end
    end

    local LogService = game:GetService("LogService")
    local ScriptContext = game:GetService("ScriptContext")
    for _, conn in pairs(getconnections(LogService.MessageOut)) do
        pcall(function() hookfunction(conn.Function, function() end) end)
    end
    for _, conn in pairs(getconnections(ScriptContext.Error)) do
        pcall(function() conn:Disable() end)
    end
end)

-- ==================== 변수 ====================
local UnlockAllEnabled = false
local RandomTPEnabled = false
local isLocked = false
local currentTarget = nil
local candidates = {}
local lastUpdate = 0
local tpDistance = 4
local MAX_RANGE = 1000

local renderConnection = nil
local cosmeticLibrary = nil
local ownsCosmeticOriginal = nil

-- ==================== UI ====================
local screenGui = Instance.new("ScreenGui")
screenGui.ResetOnSpawn = false
screenGui.Parent = player:WaitForChild("PlayerGui")

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 260, 0, 160)
mainFrame.Position = UDim2.new(0.5, -130, 0.3, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)

local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 35)
titleBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
titleBar.Parent = mainFrame
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 1, 0)
title.BackgroundTransparency = 1
title.Text = "Rivals All-in-One"
title.TextColor3 = Color3.fromRGB(255,255,255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = titleBar

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.new(0,30,0,30)
minimizeBtn.Position = UDim2.new(1,-35,0,2)
minimizeBtn.BackgroundTransparency = 1
minimizeBtn.Text = "−"
minimizeBtn.TextColor3 = Color3.fromRGB(200,200,200)
minimizeBtn.TextSize = 24
minimizeBtn.Parent = titleBar

-- 드래그
local dragging = false
local dragStart, startPos
minimizeBtn.MouseButton1Down:Connect(function()
    dragging = true
    dragStart = game:GetService("UserInputService"):GetMouseLocation()
    startPos = mainFrame.Position
end)

game:GetService("UserInputService").InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

game:GetService("UserInputService").InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)

local function createToggle(text, yPos, toggleFunc)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1,-20,0,45)
    frame.Position = UDim2.new(0,10,0,yPos)
    frame.BackgroundColor3 = Color3.fromRGB(35,35,35)
    frame.Parent = mainFrame
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0,8)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.65,0,1,0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(255,255,255)
    label.Font = Enum.Font.GothamSemibold
    label.TextSize = 15
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = frame

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(0.3,0,1,0)
    status.Position = UDim2.new(0.7,0,0,0)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.GothamBold
    status.TextSize = 16
    status.Parent = frame

    local function updateVisual()
        if toggleFunc() then
            status.Text = "ON"
            status.TextColor3 = Color3.fromRGB(0, 255, 100)
        else
            status.Text = "OFF"
            status.TextColor3 = Color3.fromRGB(255, 80, 80)
        end
    end

    frame.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            toggleFunc(not toggleFunc())
            updateVisual()
        end
    end)

    updateVisual()
end

-- ==================== All Skin ====================
local function toggleUnlockAll(state)
    UnlockAllEnabled = state
    if not cosmeticLibrary then
        pcall(function()
            cosmeticLibrary = require(ReplicatedStorage.Modules:WaitForChild("CosmeticLibrary", 5))
            ownsCosmeticOriginal = cosmeticLibrary.OwnsCosmetic
        end)
    end

    if state and cosmeticLibrary then
        cosmeticLibrary.OwnsCosmetic = function(self, inv, name)
            if name:find("MISSING_") and ownsCosmeticOriginal then return ownsCosmeticOriginal(self, inv, name) end
            local cos = cosmeticLibrary.Cosmetics[name]
            if cos and cos.Type ~= "Finisher" then return true end
            return ownsCosmeticOriginal and ownsCosmeticOriginal(self, inv, name) or false
        end
    elseif ownsCosmeticOriginal and cosmeticLibrary then
        cosmeticLibrary.OwnsCosmetic = ownsCosmeticOriginal
    end
    return UnlockAllEnabled
end

-- ==================== Teleport ====================
local RaycastParams = RaycastParams.new()
RaycastParams.FilterType = Enum.RaycastFilterType.Blacklist
RaycastParams.IgnoreWater = true

local function updateCandidates()
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then candidates = {} return end

    local myPos = root.Position
    local newCand = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local dist = (hrp.Position - myPos).Magnitude
                if dist < MAX_RANGE and dist > 5 then
                    table.insert(newCand, p)
                end
            end
        end
    end
    candidates = newCand
end

local function getSafeBehindPosition(hrp)
    local direction = hrp.CFrame.LookVector * -tpDistance
    RaycastParams.FilterDescendantsInstances = {hrp.Parent, player.Character or {}}

    local result = Workspace:Raycast(hrp.Position, direction, RaycastParams)
    if result then
        return result.Position + (result.Normal * 2)
    end
    return hrp.Position + direction
end

local function toggleRandomTP(state)
    RandomTPEnabled = state
    isLocked = state

    if state then
        currentTarget = nil
        updateCandidates()
        if not renderConnection then
            renderConnection = RunService.RenderStepped:Connect(function()
                if not isLocked then return end
                
                -- 매우 가벼운 체크
                if not currentTarget or not currentTarget.Character then
                    if #candidates > 0 then
                        currentTarget = candidates[math.random(#candidates)]
                    end
                end
                if not currentTarget then return end

                local tChar = currentTarget.Character
                local myChar = player.Character
                if not (tChar and myChar) then return end

                local hrp = tChar:FindFirstChild("HumanoidRootPart")
                local head = tChar:FindFirstChild("Head")
                local myHrp = myChar:FindFirstChild("HumanoidRootPart")

                if hrp and head and myHrp then
                    camera.CFrame = CFrame.new(camera.CFrame.Position, head.Position)
                    local safePos = getSafeBehindPosition(hrp)
                    myHrp.CFrame = CFrame.new(safePos, hrp.Position)
                end
            end)
        end
    else
        isLocked = false
    end
    return RandomTPEnabled
end

createToggle("All Skin", 50, toggleUnlockAll)
createToggle("Teleport", 105, toggleRandomTP)

RunService.Heartbeat:Connect(function()
    if isLocked and tick() - lastUpdate > 0.4 then
        updateCandidates()
        lastUpdate = tick()
    end
end)

print("Anti-Freeze Version 로드 완료")
game:GetService("StarterGui"):SetCore("SendNotification", {
    Title = "Rivals All-in-One",
    Text = "Anti-Freeze 버전 적용됨\nTeleport OFF 상태",
    Duration = 8
})
