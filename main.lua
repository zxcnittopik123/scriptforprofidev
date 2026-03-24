--[[
    Jailbreak Auto Farm Script for Xeno Executor
    Features: Auto Rob, Auto Arrest, Auto Farm Cash, Auto Buy Vehicles
    Controls: RightShift = Toggle GUI | R = Toggle Auto Farm
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local UserInputService = game:GetService("UserInputService")
local VirtualInput = game:GetService("VirtualInputManager")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local Settings = {
    AutoFarm = false,
    AutoRob = true,
    AutoArrest = false,
    AutoBuyVehicles = false,
    AutoEscape = true,
    FarmRadius = 500,
    TargetVehicle = "Bugatti",
    UseTeleports = true,
    AntiAFK = true
}

local PlayerState = {
    IsCriminal = false,
    IsPolice = false,
    CurrentVehicle = nil,
    CurrentMoney = 0,
    WantedLevel = 0
}

local GUI = nil
local farmLoop = nil
local lastActivity = 0

local function IsInJailbreak()
    return Workspace:FindFirstChild("Jailbreak") or game:GetService("ReplicatedStorage"):FindFirstChild("Jailbreak")
end

local function UpdatePlayerState()
    local character = LocalPlayer.Character
    if not character then return end
    
    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoid then return end
    
    local team = LocalPlayer.Team
    if team then
        local teamName = team.Name:lower()
        PlayerState.IsPolice = teamName:find("police") or teamName:find("cop")
        PlayerState.IsCriminal = teamName:find("criminal") or teamName:find("prisoner")
    end
    
    if character:FindFirstChild("VehicleSeat") then
        PlayerState.CurrentVehicle = character.VehicleSeat.Parent
    else
        PlayerState.CurrentVehicle = nil
    end
end

local function FindNearestJewelry()
    local jewelryStore = Workspace:FindFirstChild("JewelryStore") or Workspace:FindFirstChild("Jewelry")
    if jewelryStore then
        return jewelryStore
    end
    
    for _, obj in pairs(Workspace:GetDescendants()) do
        if obj.Name:find("Jewelry") or obj.Name:find("Jewel") then
            return obj
        end
    end
    return nil
end

local function FindNearestBank()
    local bank = Workspace:FindFirstChild("Bank") or Workspace:FindFirstChild("BankVault")
    if bank then
        return bank
    end
    
    for _, obj in pairs(Workspace:GetDescendants()) do
        if obj.Name:find("Bank") or obj.Name:find("Vault") then
            return obj
        end
    end
    return nil
end

local function FindNearestPolice()
    local closest = nil
    local closestDist = math.huge
    local character = LocalPlayer.Character
    if not character then return nil end
    
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local isPolice = false
            if player.Team then
                isPolice = player.Team.Name:lower():find("police") or player.Team.Name:lower():find("cop")
            end
            
            if isPolice and PlayerState.IsCriminal then
                local targetHrp = player.Character:FindFirstChild("HumanoidRootPart")
                if targetHrp then
                    local dist = (hrp.Position - targetHrp.Position).Magnitude
                    if dist < closestDist then
                        closestDist = dist
                        closest = player
                    end
                end
            end
        end
    end
    return closest
end

local function MoveToPosition(position)
    local character = LocalPlayer.Character
    if not character then return false end
    
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    
    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoid then return false end
    
    local distance = (hrp.Position - position).Magnitude
    if distance < 5 then
        return true
    end
    
    local moveDirection = (position - hrp.Position).Unit
    humanoid:MoveTo(position)
    
    return false
end

local function InteractWithObject(obj)
    if not obj then return false end
    
    local character = LocalPlayer.Character
    if not character then return false end
    
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    
    local distance = (hrp.Position - obj.Position).Magnitude
    if distance > 10 then
        MoveToPosition(obj.Position)
        return false
    end
    
    local proximityPrompt = obj:FindFirstChildOfClass("ProximityPrompt")
    if proximityPrompt then
        proximityPrompt:InputHoldBegin()
        task.wait(0.1)
        proximityPrompt:InputHoldEnd()
        return true
    end
    
    local clickDetector = obj:FindFirstChildOfClass("ClickDetector")
    if clickDetector then
        clickDetector:Click()
        return true
    end
    
    VirtualInput:SendMouseButtonEvent(Enum.UserInputType.MouseButton1, 0, false, game)
    task.wait(0.05)
    VirtualInput:SendMouseButtonEvent(Enum.UserInputType.MouseButton1, 0, true, game)
    
    return true
end

local function RobJewelryStore()
    local jewelry = FindNearestJewelry()
    if not jewelry then return false end
    
    return InteractWithObject(jewelry)
end

local function RobBank()
    local bank = FindNearestBank()
    if not bank then return false end
    
    return InteractWithObject(bank)
end

local function EscapeFromPolice()
    local police = FindNearestPolice()
    if not police then return true end
    
    local character = LocalPlayer.Character
    if not character then return false end
    
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    
    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoid then return false end
    
    local direction = (hrp.Position - police.Character.HumanoidRootPart.Position).Unit
    local escapePos = hrp.Position + direction * 100
    
    humanoid:MoveTo(escapePos)
    return false
end

local function BuyVehicle()
    local spawner = Workspace:FindFirstChild("VehicleSpawner")
    if not spawner then
        for _, obj in pairs(Workspace:GetDescendants()) do
            if obj.Name:find("Spawner") and obj:FindFirstChildOfClass("ProximityPrompt") then
                spawner = obj
                break
            end
        end
    end
    
    if not spawner then return false end
    
    local success = InteractWithObject(spawner)
    if success then
        task.wait(0.5)
        local vehicle = Workspace:FindFirstChild(Settings.TargetVehicle)
        if vehicle and vehicle:FindFirstChild("VehicleSeat") then
            local seat = vehicle.VehicleSeat
            local character = LocalPlayer.Character
            if character and character:FindFirstChild("HumanoidRootPart") then
                character.HumanoidRootPart.CFrame = seat.CFrame
                task.wait(0.2)
                seat:InputHoldBegin()
                task.wait(0.1)
                seat:InputHoldEnd()
            end
        end
    end
    
    return success
end

local function AntiAFK()
    if not Settings.AntiAFK then return end
    
    local now = tick()
    if now - lastActivity > 30 then
        local mousePos = UserInputService:GetMouseLocation()
        VirtualInput:SendMouseButtonEvent(Enum.UserInputType.MouseMovement, mousePos.X, mousePos.Y, false)
        VirtualInput:SendKeyEvent(Enum.KeyCode.W, false, game)
        VirtualInput:SendKeyEvent(Enum.KeyCode.W, true, game)
        lastActivity = now
    end
end

local function FarmLoop()
    while Settings.AutoFarm and task.wait(0.5) do
        UpdatePlayerState()
        
        if PlayerState.IsCriminal then
            if Settings.AutoRob then
                local robbed = false
                
                if Settings.UseTeleports then
                    local success = RobJewelryStore()
                    if success then
                        robbed = true
                    end
                end
                
                if not robbed then
                    RobBank()
                end
            end
            
            if Settings.AutoEscape then
                EscapeFromPolice()
            end
        elseif PlayerState.IsPolice and Settings.AutoArrest then
            local criminal = FindNearestPolice()
            if criminal then
                InteractWithObject(criminal.Character)
            end
        end
        
        if Settings.AutoBuyVehicles then
            BuyVehicle()
        end
        
        AntiAFK()
    end
end

local function CreateGUI()
    if GUI then
        GUI:Destroy()
    end
    
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "JailbreakFarmGUI"
    screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    screenGui.ResetOnSpawn = false
    
    local mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.new(0, 320, 0, 380)
    mainFrame.Position = UDim2.new(0.5, -160, 0.5, -190)
    mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
    mainFrame.BackgroundTransparency = 0.15
    mainFrame.BorderSizePixel = 0
    mainFrame.Parent = screenGui
    
    local uiCorner = Instance.new("UICorner")
    uiCorner.CornerRadius = UDim.new(0, 12)
    uiCorner.Parent = mainFrame
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 40)
    title.Position = UDim2.new(0, 0, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "Jailbreak Auto Farm | Xeno"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextScaled = true
    title.Font = Enum.Font.GothamBold
    title.Parent = mainFrame
    
    local function createButton(text, yPos, callback)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 280, 0, 40)
        btn.Position = UDim2.new(0.5, -140, 0, yPos)
        btn.Text = text
        btn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Font = Enum.Font.Gotham
        btn.TextScaled = true
        btn.Parent = mainFrame
        
        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 8)
        btnCorner.Parent = btn
        
        btn.MouseButton1Click:Connect(callback)
        return btn
    end
    
    local function createToggle(text, yPos, getter, setter)
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(0, 280, 0, 40)
        frame.Position = UDim2.new(0.5, -140, 0, yPos)
        frame.BackgroundTransparency = 1
        frame.Parent = mainFrame
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0, 220, 1, 0)
        label.Position = UDim2.new(0, 0, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Font = Enum.Font.Gotham
        label.TextScaled = true
        label.Parent = frame
        
        local toggleBtn = Instance.new("TextButton")
        toggleBtn.Size = UDim2.new(0, 50, 1, 0)
        toggleBtn.Position = UDim2.new(1, -50, 0, 0)
        toggleBtn.Text = getter() and "ON" or "OFF"
        toggleBtn.BackgroundColor3 = getter() and Color3.fromRGB(0, 200, 0) or Color3.fromRGB(200, 0, 0)
        toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        toggleBtn.Font = Enum.Font.Gotham
        toggleBtn.TextScaled = true
        toggleBtn.Parent = frame
        
        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 6)
        btnCorner.Parent = toggleBtn
        
        toggleBtn.MouseButton1Click:Connect(function()
            setter(not getter())
            toggleBtn.Text = getter() and "ON" or "OFF"
            toggleBtn.BackgroundColor3 = getter() and Color3.fromRGB(0, 200, 0) or Color3.fromRGB(200, 0, 0)
        end)
    end
    
    createButton("Start Auto Farm", 50, function()
        Settings.AutoFarm = not Settings.AutoFarm
        if Settings.AutoFarm then
            task.spawn(FarmLoop)
        end
    end)
    
    createToggle("Auto Rob", 100, function() return Settings.AutoRob end, function(v) Settings.AutoRob = v end)
    createToggle("Auto Arrest", 150, function() return Settings.AutoArrest end, function(v) Settings.AutoArrest = v end)
    createToggle("Auto Buy Vehicles", 200, function() return Settings.AutoBuyVehicles end, function(v) Settings.AutoBuyVehicles = v end)
    createToggle("Auto Escape", 250, function() return Settings.AutoEscape end, function(v) Settings.AutoEscape = v end)
    createToggle("Anti AFK", 300, function() return Settings.AntiAFK end, function(v) Settings.AntiAFK = v end)
    
    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, 0, 0, 30)
    status.Position = UDim2.new(0, 0, 1, -35)
    status.BackgroundTransparency = 1
    status.Text = "Status: Ready"
    status.TextColor3 = Color3.fromRGB(150, 150, 150)
    status.TextScaled = true
    status.Font = Enum.Font.Gotham
    status.Parent = mainFrame
    
    GUI = screenGui
    
    return status
end

local function SetupHotkeys()
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        
        if input.KeyCode == Enum.KeyCode.RightShift then
            if GUI then
                GUI:Destroy()
                GUI = nil
            else
                CreateGUI()
            end
        end
        
        if input.KeyCode == Enum.KeyCode.R then
            Settings.AutoFarm = not Settings.AutoFarm
            if Settings.AutoFarm then
                task.spawn(FarmLoop)
            end
        end
    end)
end

local function Initialize()
    if not IsInJailbreak() then
        warn("Not in Jailbreak game! Please join Jailbreak first.")
        return
    end
    
    SetupHotkeys()
    CreateGUI()
    
    print("Jailbreak Auto Farm Script Loaded!")
    print("Controls: RightShift = Toggle GUI | R = Toggle Auto Farm")
    print("Features: Auto Rob, Auto Arrest, Auto Buy, Auto Escape, Anti-AFK")
end

Initialize()
