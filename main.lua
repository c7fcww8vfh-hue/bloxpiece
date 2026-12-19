
-- PROJECT X v1.0
-- Projeto Remasterizado
-- UI Framework - Roblox Studio

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local Player = Players.LocalPlayer

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ProjectX"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = Player:WaitForChild("PlayerGui")

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.fromOffset(310, 390)
Main.Position = UDim2.new(0.5, -155, 0.5, -195)
Main.BackgroundColor3 = Color3.fromRGB(19, 20, 32)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 12)
Corner.Parent = Main

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 48)
Title.BackgroundColor3 = Color3.fromRGB(90, 55, 180)
Title.Text = "PROJECT X | REMASTER"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.TextSize = 17
Title.Font = Enum.Font.GothamBold
Title.Parent = Main

local function AddButton(name, y, callback)
    local Button = Instance.new("TextButton")
    Button.Size = UDim2.new(1, -24, 0, 36)
    Button.Position = UDim2.fromOffset(12, y)
    Button.BackgroundColor3 = Color3.fromRGB(39, 40, 58)
    Button.TextColor3 = Color3.new(1, 1, 1)
    Button.Text = name .. " : OFF"
    Button.Font = Enum.Font.GothamBold
    Button.TextSize = 12
    Button.Parent = Main

    Instance.new("UICorner", Button).CornerRadius =
        UDim.new(0, 7)

    local enabled = false

    Button.MouseButton1Click:Connect(function()
        enabled = not enabled
        Button.Text = name .. (enabled and " : ON" or " : OFF")
        callback(enabled)
    end)
end

AddButton("Aim Assist UI", 65, function(state)
    print("Aim Assist UI:", state)
end)

AddButton("Box ESP UI", 108, function(state)
    print("Box ESP UI:", state)
end)

AddButton("Skeleton ESP UI", 151, function(state)
    print("Skeleton ESP UI:", state)
end)

AddButton("Line ESP UI", 194, function(state)
    print("Line ESP UI:", state)
end)

AddButton("Player Info UI", 237, function(state)
    print("Player Info UI:", state)
end)

AddButton("Island Teleport UI", 280, function(state)
    print("Island Teleport UI:", state)
end)

print("PROJECT X LOADED")
