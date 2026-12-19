--[[
    NPHU HUB | Dựa trên logic Redz Hub + Arxki Hub
    Dành cho Delta Mobile - Projeto Remasterizado / Blox Fruits
    - Auto Farm (Melee/Sword/Fruit) dùng VirtualUser
    - Silent Aim 100% (hook __namecall)
    - ESP Player (Level 700-750)
    - Teleport đảo (danh sách tọa độ cố định)
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local VirtualUser = game:GetService("VirtualUser")
local lp = Players.LocalPlayer
local cam = Workspace.CurrentCamera

-- ==================== CONFIG ====================
local CONFIG = {
    AutoFarm = false,
    FarmMode = "Melee",          -- Melee / Sword / Fruit
    FarmRange = 25,
    FarmDelay = 0.3,

    SilentAim = false,
    AimPart = "Head",
    AimMinLevel = 750,
    AimMaxLevel = 750,

    ESP = false,
    ESPMin = 700,
    ESPMax = 750,

    Speed = 16,
    JumpPower = 50,
}

-- ==================== HELPERS ====================
local function getLevel(p)
    local ls = p:FindFirstChild("leaderstats")
    if not ls then return 0 end
    local v = ls:FindFirstChild("Level") or ls:FindFirstChild("Lvl") or ls:FindFirstChild("Nivel")
    return v and v.Value or 0
end

local function getAlivePlayers()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and p.Character then
            local h = p.Character:FindFirstChildOfClass("Humanoid")
            if h and h.Health > 0 then table.insert(t, p) end
        end
    end
    return t
end

local function getFiltered(minL, maxL)
    local t = {}
    for _, p in ipairs(getAlivePlayers()) do
        local l = getLevel(p)
        if l >= minL and l <= maxL then table.insert(t, p) end
    end
    return t
end

-- ==================== TELEPORT (tọa độ cố định, giống Redz Hub) ====================
local ISLANDS = {
    ["WindMill"] = CFrame.new(979, 16, 1429),
    ["Marine"] = CFrame.new(-2566, 6, 2045),
    ["Middle Town"] = CFrame.new(-690, 15, 1582),
    ["Jungle"] = CFrame.new(-1249, 11, 341),
    ["Pirate Village"] = CFrame.new(-1140, 4, 1500),
    ["Desert"] = CFrame.new(1050, 10, 1600),
    ["Snow Island"] = CFrame.new(1100, 5, -1200),
    ["Marineford"] = CFrame.new(-2300, 20, -1200),
    ["Sky Island"] = CFrame.new(-4600, 872, -1667),
    ["Kingdom of Rose"] = CFrame.new(-2000, 30, -3000),
    ["Green Zone"] = CFrame.new(-1800, 20, -2800),
    ["Graveyard"] = CFrame.new(-2100, 25, -3200),
}

local function teleportToCF(cf)
    local char = lp.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    hrp.CFrame = cf + Vector3.new(0, 5, 0)
end

-- ==================== SILENT AIM (hook __namecall, giống Arxki Hub) ====================
local function getAimTarget()
    local best, bestD = nil, math.huge
    local camPos = cam.CFrame.Position
    for _, p in ipairs(getFiltered(CONFIG.AimMinLevel, CONFIG.AimMaxLevel)) do
        local part = p.Character:FindFirstChild(CONFIG.AimPart)
            or p.Character:FindFirstChild("Head")
            or p.Character:FindFirstChild("HumanoidRootPart")
        if part then
            local d = (part.Position - camPos).Magnitude
            if d < bestD then bestD = d; best = part end
        end
    end
    return best
end

pcall(function()
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if CONFIG.SilentAim and method == "FireServer" and self:IsA("RemoteEvent") then
            local args = {...}
            local target = getAimTarget()
            if target then
                for i, arg in ipairs(args) do
                    if typeof(arg) == "Vector3" then
                        args[i] = target.Position
                    elseif typeof(arg) == "CFrame" then
                        args[i] = CFrame.new(target.Position)
                    end
                end
                return oldNamecall(self, table.unpack(args))
            end
        end
        return oldNamecall(self, ...)
    end)
end)

-- ==================== AUTO FARM (dùng VirtualUser, giống Redz Hub) ====================
local function findMonster()
    local char = lp.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end

    local best, bestD = nil, math.huge
    -- Tìm trong các folder quái phổ biến của Blox Fruits
    for _, folderName in ipairs({"Monsters", "Enemies", "NPCs"}) do
        local folder = Workspace:FindFirstChild(folderName)
        if folder then
            for _, obj in ipairs(folder:GetChildren()) do
                if obj:IsA("Model") then
                    local hum = obj:FindFirstChildOfClass("Humanoid")
                    local root = obj:FindFirstChild("HumanoidRootPart")
                    if hum and root and hum.Health > 0 then
                        local d = (root.Position - hrp.Position).Magnitude
                        if d <= CONFIG.FarmRange and d < bestD then
                            bestD = d; best = obj
                        end
                    end
                end
            end
        end
    end
    -- Fallback: tìm model có Humanoid gần nhất (nếu không có folder)
    if not best then
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Model") and obj ~= char then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                local root = obj:FindFirstChild("HumanoidRootPart")
                if hum and root and hum.Health > 0 then
                    local d = (root.Position - hrp.Position).Magnitude
                    if d <= CONFIG.FarmRange and d < bestD then
                        bestD = d; best = obj
                    end
                end
            end
        end
    end
    return best
end

task.spawn(function()
    while true do
        task.wait(CONFIG.FarmDelay)
        if not CONFIG.AutoFarm then continue end

        local target = findMonster()
        if not target then continue end

        local root = target:FindFirstChild("HumanoidRootPart")
        if not root then continue end

        local char = lp.Character
        if not char then continue end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then continue end

        -- Teleport nhẹ tới quái (giống Redz Hub: topos)
        if (root.Position - hrp.Position).Magnitude > CONFIG.FarmRange * 0.6 then
            hrp.CFrame = root.CFrame * CFrame.new(0, 5, 0)
        end

        -- Tự đánh bằng VirtualUser (giống Redz Hub)
        VirtualUser:CaptureController()
        VirtualUser:Button1Down(Vector2.new(1280, 672))
        task.wait(0.1)
        VirtualUser:Button1Up(Vector2.new(1280, 672))
    end
end)

-- ==================== ESP (đơn giản, không lag) ====================
local espObjects = {}

local function createESP(p)
    if espObjects[p] then return end
    local char = p.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not head or not hum then return end

    local esp = {}

    local box = Instance.new("BoxHandleAdornment")
    box.Size = hrp.Size + Vector3.new(1, 1, 1)
    box.Adornee = hrp
    box.AlwaysOnTop = true
    box.ZIndex = 10
    box.Color3 = Color3.fromRGB(255, 60, 60)
    box.Transparency = 0.4
    box.Parent = hrp
    esp.box = box

    local bg = Instance.new("BillboardGui")
    bg.Size = UDim2.new(0, 180, 0, 45)
    bg.StudsOffset = Vector3.new(0, 3, 0)
    bg.AlwaysOnTop = true
    bg.Parent = head

    local nameL = Instance.new("TextLabel")
    nameL.Size = UDim2.new(1, 0, 0, 22)
    nameL.BackgroundTransparency = 1
    nameL.TextColor3 = Color3.fromRGB(255, 255, 0)
    nameL.TextStrokeTransparency = 0
    nameL.TextScaled = true
    nameL.Font = Enum.Font.GothamBold
    nameL.Parent = bg

    local infoL = Instance.new("TextLabel")
    infoL.Size = UDim2.new(1, 0, 0, 18)
    infoL.Position = UDim2.new(0, 0, 0, 22)
    infoL.BackgroundTransparency = 1
    infoL.TextColor3 = Color3.fromRGB(255, 255, 255)
    infoL.TextStrokeTransparency = 0
    infoL.TextScaled = true
    infoL.Parent = bg

    esp.bg = bg
    esp.nameL = nameL
    esp.infoL = infoL
    espObjects[p] = esp
end

local function updateESP(p)
    local esp = espObjects[p]
    if not esp then return end
    local char = p.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local lvl = getLevel(p)
    local myHRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    local dist = myHRP and (hrp.Position - myHRP.Position).Magnitude or 0

    esp.nameL.Text = p.Name
    esp.infoL.Text = string.format("Lv %d | %d studs", lvl, math.floor(dist))
end

local function removeESP(p)
    local esp = espObjects[p]
    if not esp then return end
    if esp.box then esp.box:Destroy() end
    if esp.bg then esp.bg:Destroy() end
    espObjects[p] = nil
end

RunService.Heartbeat:Connect(function()
    if not CONFIG.ESP then
        for p, _ in pairs(espObjects) do removeESP(p) end
        return
    end
    for p, _ in pairs(espObjects) do
        local l = getLevel(p)
        if l < CONFIG.ESPMin or l > CONFIG.ESPMax or not p.Character then removeESP(p) end
    end
    for _, p in ipairs(getFiltered(CONFIG.ESPMin, CONFIG.ESPMax)) do
        if not espObjects[p] then createESP(p) end
        updateESP(p)
    end
end)

-- ==================== SPEED / JUMP ====================
task.spawn(function()
    while true do
        task.wait(0.5)
        local char = lp.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum.WalkSpeed = CONFIG.Speed
                hum.JumpPower = CONFIG.JumpPower
            end
        end
    end
end)

-- ==================== GUI (đơn giản, không lag) ====================
local function bindTap(btn, cb)
    btn.Activated:Connect(cb)
end

local function createGUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "ngphu_Main"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = lp:WaitForChild("PlayerGui")

    local openBtn = Instance.new("TextButton")
    openBtn.Size = UDim2.new(0, 50, 0, 50)
    openBtn.Position = UDim2.new(0, 10, 0, 60)
    openBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    openBtn.Text = "ngphu"
    openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    openBtn.TextScaled = true
    openBtn.Font = Enum.Font.GothamBold
    openBtn.Active = true
    openBtn.ZIndex = 100
    openBtn.Parent = gui

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 300, 0, 420)
    main.Position = UDim2.new(0.5, -150, 0.5, -210)
    main.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    main.BorderSizePixel = 0
    main.Active = true
    main.Draggable = true
    main.ZIndex = 10
    main.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = main

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 40)
    title.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    title.Text = "ngphu | Redz-style"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextScaled = true
    title.Font = Enum.Font.GothamBold
    title.Parent = main

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, -40)
    scroll.Position = UDim2.new(0, 0, 0, 40)
    scroll.BackgroundTransparency = 1
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollBarThickness = 5
    scroll.Active = true
    scroll.Parent = main

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.Parent = scroll

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.PaddingTop = UDim.new(0, 10)
    pad.Parent = scroll

    local function section(text)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 0, 26)
        lbl.BackgroundColor3 = Color3.fromRGB(60, 30, 80)
        lbl.Text = text
        lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        lbl.TextScaled = true
        lbl.Font = Enum.Font.GothamBold
        lbl.Active = true
        lbl.Parent = scroll
    end

    local function toggle(text, default, cb)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 38)
        btn.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
        btn.Text = text .. ": " .. (default and "ON" or "OFF")
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.TextScaled = true
        btn.Font = Enum.Font.Gotham
        btn.Active = true
        btn.Parent = scroll

        local state = default
        bindTap(btn, function()
            state = not state
            btn.Text = text .. ": " .. (state and "ON" or "OFF")
            cb(state)
        end)
    end

    local function button(text, cb)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 38)
        btn.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
        btn.Text = text
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.TextScaled = true
        btn.Font = Enum.Font.Gotham
        btn.Active = true
        btn.Parent = scroll
        bindTap(btn, cb)
    end

    section("COMBAT")
    toggle("Silent Aim (100%)", false, function(s) CONFIG.SilentAim = s end)

    section("ESP (Lv 700-750)")
    toggle("ESP", false, function(s) CONFIG.ESP = s end)

    section("AUTO FARM")
    toggle("Auto Farm", false, function(s) CONFIG.AutoFarm = s end)
    button("Mode: " .. CONFIG.FarmMode, function()
        local modes = {"Melee", "Sword", "Fruit"}
        local idx = 1
        for i, m in ipairs(modes) do if m == CONFIG.FarmMode then idx = i break end end
        CONFIG.FarmMode = modes[idx % #modes + 1]
        -- Cập nhật text (đơn giản: tìm lại button)
        for _, c in ipairs(scroll:GetChildren()) do
            if c:IsA("TextButton") and c.Text:find("Mode:") then
                c.Text = "Mode: " .. CONFIG.FarmMode
            end
        end
    end)

    section("TELEPORT ĐẢO")
    for name, cf in pairs(ISLANDS) do
        button("TP " .. name, function()
            teleportToCF(cf)
            print("Teleport tới:", name)
        end)
    end

    section("MOVEMENT")
    button("Speed: " .. CONFIG.Speed, function()
        CONFIG.Speed = CONFIG.Speed == 16 and 50 or (CONFIG.Speed == 50 and 100 or 16)
        for _, c in ipairs(scroll:GetChildren()) do
            if c:IsA("TextButton") and c.Text:find("Speed:") then
                c.Text = "Speed: " .. CONFIG.Speed
            end
        end
    end)

    bindTap(openBtn, function()
        main.Visible = not main.Visible
    end)
end

createGUI()

print("=== NPHU HUB LOADED (Redz-style) ===")
