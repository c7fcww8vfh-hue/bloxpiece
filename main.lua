
--[[
    PROJECT X | REMASTER v3.0
    Mobile UI + Player Visuals
    Client-side Lua
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LP = Players.LocalPlayer

local Settings = {
    MinLevel = 700,
    MaxLevel = 750,
    BoxESP = false,
    LineESP = false,
    InfoESP = false,
}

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

local old = game:GetService("CoreGui"):FindFirstChild("PROJECT_X")
if old then old:Destroy() end

local Gui = Instance.new("ScreenGui")
Gui.Name = "PROJECT_X"
Gui.ResetOnSpawn = false
Gui.Parent = game:GetService("CoreGui")

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(310, 460)
Main.Position = UDim2.new(0.5,-155,0.5,-230)
Main.BackgroundColor3 = Color3.fromRGB(19,20,32)
Main.BorderSizePixel = 0
Main.Active = true
Main.Parent = Gui

Instance.new("UICorner",Main).CornerRadius =
    UDim.new(0,12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1,0,0,50)
Title.BackgroundColor3 = Color3.fromRGB(99,58,190)
Title.Text = "PROJECT X | REMASTER"
Title.TextColor3 = Color3.new(1,1,1)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 16
Title.Parent = Main

local Min = Instance.new("TextButton")
Min.Size = UDim2.fromOffset(38,38)
Min.Position = UDim2.new(1,-43,0,6)
Min.Text = "-"
Min.TextSize = 22
Min.Parent = Title

local Body = Instance.new("Frame")
Body.Size = UDim2.new(1,0,1,-50)
Body.Position = UDim2.fromOffset(0,50)
Body.BackgroundTransparency = 1
Body.Parent = Main

local function makeButton(name,y,callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1,-24,0,42)
    b.Position = UDim2.fromOffset(12,y)
    b.BackgroundColor3 = Color3.fromRGB(43,44,64)
    b.TextColor3 = Color3.new(1,1,1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.Text = name.." : OFF"
    b.Parent = Body

    Instance.new("UICorner",b).CornerRadius =
        UDim.new(0,8)

    local state = false

    b.Activated:Connect(function()
        state = not state
        b.Text = name..(state and " : ON" or " : OFF")
        callback(state)
    end)

    return b
end

makeButton("BOX ESP",12,function(v)
    Settings.BoxESP = v
end)

makeButton("LINE ESP",62,function(v)
    Settings.LineESP = v
end)

makeButton("PLAYER INFO",112,function(v)
    Settings.InfoESP = v
end)

local Search = Instance.new("TextLabel")
Search.Size = UDim2.new(1,-24,0,30)
Search.Position = UDim2.fromOffset(12,166)
Search.BackgroundTransparency = 1
Search.Text = "ISLAND TELEPORT"
Search.TextColor3 = Color3.fromRGB(190,160,255)
Search.Font = Enum.Font.GothamBold
Search.TextSize = 13
Search.Parent = Body

local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1,-24,0,205)
Scroll.Position = UDim2.fromOffset(12,200)
Scroll.BackgroundColor3 = Color3.fromRGB(29,30,45)
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 4
Scroll.CanvasSize = UDim2.fromOffset(0,#Islands*40)
Scroll.Parent = Body

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0,3)
Layout.Parent = Scroll

for _,island in ipairs(Islands) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1,-6,0,37)
    b.BackgroundColor3 = Color3.fromRGB(43,44,64)
    b.TextColor3 = Color3.new(1,1,1)
    b.Text = island
    b.TextSize = 12
    b.Font = Enum.Font.Gotham
    b.Parent = Scroll

    b.Activated:Connect(function()
        Search.Text = "SELECTED: "..island
        -- Connect to an authorized server teleport
        -- implementation in your own game.
    end)
end

local minimized = false

Min.Activated:Connect(function()
    minimized = not minimized
    Body.Visible = not minimized
    Main.Size = minimized
        and UDim2.fromOffset(310,50)
        or UDim2.fromOffset(310,460)
    Min.Text = minimized and "+" or "-"
end)

-- Mobile-friendly dragging
local dragging = false
local dragStart, startPos

Title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = Main.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement
    ) then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

print("PROJECT X v3.0 loaded")
