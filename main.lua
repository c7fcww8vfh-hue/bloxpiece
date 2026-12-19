
-- PROJECT X v2.0
-- Mobile Client UI
-- Roblox Lua

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LP = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Islands = {
    "Pirate Starter Island",
    "Marine Starter Island",
    "Jungle",
    "Pirate Village",
    "Desert",
    "Frozen Village",
    "Marine Fortress",
    "Skylands",
    "Prison",
    "Colosseum",
    "Magma Village",
    "Underwater City",
    "Upper Skylands",
    "Fountain City",
    "Middle Town",
    "Jean-Luc Island"
}

local Enabled = {
    BoxESP = false,
    LineESP = false,
    InfoESP = false
}

local Gui = Instance.new("ScreenGui")
Gui.Name = "PROJECT_X"
Gui.ResetOnSpawn = false
Gui.Parent = LP:WaitForChild("PlayerGui")

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(290, 400)
Main.Position = UDim2.new(0.5, -145, 0.5, -200)
Main.BackgroundColor3 = Color3.fromRGB(18, 19, 30)
Main.Parent = Gui
Main.Active = true

Instance.new("UICorner", Main).CornerRadius =
    UDim.new(0, 12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 45)
Title.BackgroundColor3 = Color3.fromRGB(105, 65, 200)
Title.Text = "PROJECT X | REMASTER"
Title.TextColor3 = Color3.new(1,1,1)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 15
Title.Parent = Main

local Mini = Instance.new("TextButton")
Mini.Size = UDim2.fromOffset(38, 35)
Mini.Position = UDim2.new(1, -43, 0, 5)
Mini.Text = "-"
Mini.Parent = Title

local function Button(name, y, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -20, 0, 35)
    b.Position = UDim2.fromOffset(10, y)
    b.BackgroundColor3 = Color3.fromRGB(42, 43, 62)
    b.TextColor3 = Color3.new(1,1,1)
    b.TextSize = 12
    b.Font = Enum.Font.GothamBold
    b.Text = name .. " : OFF"
    b.Parent = Main

    Instance.new("UICorner", b).CornerRadius =
        UDim.new(0, 7)

    local active = false

    b.MouseButton1Click:Connect(function()
        active = not active
        b.Text = name .. (active and " : ON" or " : OFF")
        callback(active)
    end)
end

Button("BOX ESP", 60, function(v)
    Enabled.BoxESP = v
end)

Button("LINE ESP", 102, function(v)
    Enabled.LineESP = v
end)

Button("PLAYER INFO", 144, function(v)
    Enabled.InfoESP = v
end)

local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1, -20, 0, 170)
Scroll.Position = UDim2.fromOffset(10, 190)
Scroll.BackgroundColor3 = Color3.fromRGB(27, 28, 43)
Scroll.ScrollBarThickness = 4
Scroll.CanvasSize = UDim2.fromOffset(0, #Islands * 38)
Scroll.Parent = Main

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 3)
Layout.Parent = Scroll

for _, name in ipairs(Islands) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -8, 0, 34)
    b.BackgroundColor3 = Color3.fromRGB(43, 44, 62)
    b.TextColor3 = Color3.new(1,1,1)
    b.TextSize = 11
    b.Text = name
    b.Parent = Scroll

    b.MouseButton1Click:Connect(function()
        warn("Selected island: " .. name)
        -- Requires authorized island coordinates
        -- and server teleport implementation.
    end)
end

local minimized = false

Mini.MouseButton1Click:Connect(function()
    minimized = not minimized
    Main.Size = minimized
        and UDim2.fromOffset(290, 45)
        or UDim2.fromOffset(290, 400)
end)

print("PROJECT X v2.0 loaded")
