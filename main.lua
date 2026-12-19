--[[
    MENU: ngphu
    Thiết bị: Mobile (Delta Executor)
    Tính năng:
    - Aimbot 360 độ + vòng tròn FOV
    - ESP Box + Skeleton + Tên + Level + Đảo + Khoảng cách (Level 700-750)
    - Teleport tới đảo / người chơi
    - Auto Farm: Melee / Sword / Fruit
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local lp = Players.LocalPlayer

-- ==================== CẤU HÌNH ====================
local CONFIG = {
    -- Aimbot
    AimbotEnabled = true,
    AimbotFOV = 360,              -- Vòng aim 360 độ
    AimbotSmoothness = 0.2,
    AimbotTargetLevelMin = 750,
    AimbotTargetLevelMax = 750,

    -- ESP
    ESPEnabled = true,
    ESPLevelMin = 700,
    ESPLevelMax = 750,
    ESPBoxColor = Color3.fromRGB(255, 50, 50),
    ESPSkeletonColor = Color3.fromRGB(255, 0, 255),
    ESPNameColor = Color3.fromRGB(255, 255, 0),

    -- Auto Farm
    AutoFarmEnabled = false,
    AutoFarmMode = "Melee",       -- Melee / Sword / Fruit
    AutoFarmRange = 30,
    AutoFarmDelay = 0.7,
}

-- ==================== HÀM HỖ TRỢ ====================
local function getPlayerLevel(player)
    local ls = player:FindFirstChild("leaderstats")
    if not ls then return 0 end
    local lvl = ls:FindFirstChild("Level") or ls:FindFirstChild("Lvl") or ls:FindFirstChild("Nivel")
    return lvl and lvl.Value or 0
end

local function getPlayerIsland(player)
    local char = player.Character
    if not char then return "Không rõ" end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return "Không rõ" end
    local pos = hrp.Position
    local closest, closestDist = "Không rõ", math.huge
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then
            local n = obj.Name:lower()
            if n:find("island") or n:find("đảo") or n:find("sea") or n:find("village") or n:find("town") then
                local p
                if obj:IsA("Model") then
                    local r = obj:FindFirstChild("HumanoidRootPart")
                    p = r and r.Position or obj:GetPivot().Position
                else
                    p = obj.Position
                end
                local d = (p - pos).Magnitude
                if d < closestDist then
                    closestDist = d
                    closest = obj.Name
                end
            end
        end
    end
    return closest
end

local function getAlivePlayers()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                table.insert(list, p)
            end
        end
    end
    return list
end

local function getLevelFilteredPlayers(minLvl, maxLvl)
    local list = {}
    for _, p in ipairs(getAlivePlayers()) do
        local lvl = getPlayerLevel(p)
        if lvl >= minLvl and lvl <= maxLvl then
            table.insert(list, p)
        end
    end
    return list
end

-- ==================== AIMBOT 360 ĐỘ ====================
local aimbotTarget = nil
local function getClosestAimbotTarget()
    local char = lp.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local cam = Workspace.CurrentCamera
    local camPos = cam.CFrame.Position

    local best, bestDist = nil, math.huge
    for _, p in ipairs(getLevelFilteredPlayers(CONFIG.AimbotTargetLevelMin, CONFIG.AimbotTargetLevelMax)) do
        local target = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
        if target then
            local dist = (target.Position - camPos).Magnitude
            if dist < bestDist then
                bestDist = dist
                best = target
            end
        end
    end
    return best
end

RunService.RenderStepped:Connect(function()
    if not CONFIG.AimbotEnabled then return end
    local target = getClosestAimbotTarget()
    if not target then return end
    aimbotTarget = target
    local cam = Workspace.CurrentCamera
    local camPos = cam.CFrame.Position
    local dir = (target.Position - camPos).Unit
    local newCF = CFrame.new(camPos, camPos + dir)
    cam.CFrame = cam.CFrame:Lerp(newCF, CONFIG.AimbotSmoothness)
end)

-- ==================== ESP ====================
local espObjects = {}
local function createESP(player)
    if espObjects[player] then return end
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not head or not hum then return end

    local esp = {}

    -- Box
    local box = Instance.new("BoxHandleAdornment")
    box.Name = "ESP_Box"
    box.Size = hrp.Size + Vector3.new(1, 1, 1)
    box.Adornee = hrp
    box.AlwaysOnTop = true
    box.ZIndex = 10
    box.Color3 = CONFIG.ESPBoxColor
    box.Transparency = 0.4
    box.Parent = hrp
    esp.box = box

    -- Skeleton
    local lines = {}
    local function makeLine(a, b)
        local line = Instance.new("LineHandleAdornment")
        line.Name = "ESP_Line"
        line.Adornee = a
        line.AlwaysOnTop = true
        line.ZIndex = 9
        line.Color3 = CONFIG.ESPSkeletonColor
        line.Thickness = 2
        line.Length = (a.Position - b.Position).Magnitude
        line.CFrame = CFrame.new(a.Position, b.Position) * CFrame.new(0, 0, -line.Length/2)
        line.Parent = a
        return line
    end

    local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    local armL = char:FindFirstChild("LeftUpperArm") or char:FindFirstChild("Left Arm")
    local armR = char:FindFirstChild("RightUpperArm") or char:FindFirstChild("Right Arm")
    local legL = char:FindFirstChild("LeftUpperLeg") or char:FindFirstChild("Left Leg")
    local legR = char:FindFirstChild("RightUpperLeg") or char:FindFirstChild("Right Leg")

    if head and torso then table.insert(lines, makeLine(head, torso)) end
    if torso then
        if armL then table.insert(lines, makeLine(torso, armL)) end
        if armR then table.insert(lines, makeLine(torso, armR)) end
        if legL then table.insert(lines, makeLine(torso, legL)) end
        if legR then table.insert(lines, makeLine(torso, legR)) end
    end
    esp.lines = lines

    -- Billboard
    local bg = Instance.new("BillboardGui")
    bg.Name = "ESP_Billboard"
    bg.Size = UDim2.new(0, 220, 0, 85)
    bg.StudsOffset = Vector3.new(0, 3, 0)
    bg.AlwaysOnTop = true
    bg.Parent = head

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0, 22)
    nameLabel.BackgroundTransparency = 1
    nameLabel.TextColor3 = CONFIG.ESPNameColor
    nameLabel.TextStrokeTransparency = 0
    nameLabel.TextScaled = true
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Parent = bg

    local infoLabel = Instance.new("TextLabel")
    infoLabel.Size = UDim2.new(1, 0, 0, 18)
    infoLabel.Position = UDim2.new(0, 0, 0, 22)
    infoLabel.BackgroundTransparency = 1
    infoLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    infoLabel.TextStrokeTransparency = 0
    infoLabel.TextScaled = true
    infoLabel.Parent = bg

    local distLabel = Instance.new("TextLabel")
    distLabel.Size = UDim2.new(1, 0, 0, 18)
    distLabel.Position = UDim2.new(0, 0, 0, 40)
    distLabel.BackgroundTransparency = 1
    distLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    distLabel.TextStrokeTransparency = 0
    distLabel.TextScaled = true
    distLabel.Parent = bg

    local healthBar = Instance.new("Frame")
    healthBar.Size = UDim2.new(1, 0, 0, 8)
    healthBar.Position = UDim2.new(0, 0, 0, 58)
    healthBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    healthBar.BorderSizePixel = 0
    healthBar.Parent = bg

    local healthFill = Instance.new("Frame")
    healthFill.Size = UDim2.new(1, 0, 1, 0)
    healthFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    healthFill.BorderSizePixel = 0
    healthFill.Parent = healthBar

    esp.bg = bg
    esp.nameLabel = nameLabel
    esp.infoLabel = infoLabel
    esp.distLabel = distLabel
    esp.healthFill = healthFill
    esp.player = player
    espObjects[player] = esp
end

local function updateESP(player)
    local esp = espObjects[player]
    if not esp then return end
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp then return end
    local lvl = getPlayerLevel(player)
    local island = getPlayerIsland(player)
    local myHRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    local dist = myHRP and (hrp.Position - myHRP.Position).Magnitude or 0
    esp.nameLabel.Text = player.Name
    esp.infoLabel.Text = string.format("Lv %d | %s", lvl, island)
    esp.distLabel.Text = string.format("%d studs", math.floor(dist))
    esp.healthFill.Size = UDim2.new(hum.Health / hum.MaxHealth, 0, 1, 0)
end

local function removeESP(player)
    local esp = espObjects[player]
    if not esp then return end
    if esp.box then esp.box:Destroy() end
    if esp.lines then
        for _, line in ipairs(esp.lines) do
            if line then line:Destroy() end
        end
    end
    if esp.bg then esp.bg:Destroy() end
    espObjects[player] = nil
end

RunService.RenderStepped:Connect(function()
    if not CONFIG.ESPEnabled then
        for player, _ in pairs(espObjects) do
            removeESP(player)
        end
        return
    end
    for player, _ in pairs(espObjects) do
        local lvl = getPlayerLevel(player)
        if lvl < CONFIG.ESPLevelMin or lvl > CONFIG.ESPLevelMax or not player.Character then
            removeESP(player)
        end
    end
    for _, p in ipairs(getLevelFilteredPlayers(CONFIG.ESPLevelMin, CONFIG.ESPLevelMax)) do
        if not espObjects[p] then
            createESP(p)
        end
        updateESP(p)
    end
end)

Players.PlayerAdded:Connect(function(p)
    p.CharacterAdded:Connect(function()
        task.wait(0.5)
        if CONFIG.ESPEnabled then
            local lvl = getPlayerLevel(p)
            if lvl >= CONFIG.ESPLevelMin and lvl <= CONFIG.ESPLevelMax then
                createESP(p)
            end
        end
    end)
end)
Players.PlayerRemoving:Connect(function(p)
    removeESP(p)
end)

-- ==================== TELEPORT ====================
local function teleportTo(pos)
    local char = lp.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, 5, 0))
end

local function teleportToPlayer(player)
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    teleportTo(hrp.Position)
end

local function findAndTeleportIsland(islandName)
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then
            local n = obj.Name:lower()
            if n:find(islandName:lower()) then
                local p
                if obj:IsA("Model") then
                    local r = obj:FindFirstChild("HumanoidRootPart")
                    p = r and r.Position or obj:GetPivot().Position
                else
                    p = obj.Position
                end
                teleportTo(p)
                print("Teleport tới:", obj.Name)
                return true
            end
        end
    end
    return false
end

-- ==================== AUTO FARM ====================
local function findRemoteByName(patterns)
    for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
        if v:IsA("RemoteEvent") then
            local n = v.Name:lower()
            for _, pat in ipairs(patterns) do
                if n:find(pat) then
                    return v
                end
            end
        end
    end
    return nil
end

local attackRemote = findRemoteByName({"attack", "hit", "damage", "combat"})
local fruitRemote = findRemoteByName({"fruit", "skill", "ability", "power"})
local swordRemote = findRemoteByName({"sword", "melee", "slash"})

local function findFarmTarget()
    local char = lp.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local best, bestDist = nil, math.huge
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and obj ~= char then
            local hum = obj:FindFirstChildOfClass("Humanoid")
            local root = obj:FindFirstChild("HumanoidRootPart")
            if hum and root and hum.Health > 0 then
                local dist = (root.Position - hrp.Position).Magnitude
                if dist <= CONFIG.AutoFarmRange and dist < bestDist then
                    bestDist = dist
                    best = obj
                end
            end
        end
    end
    return best
end

task.spawn(function()
    while true do
        task.wait(CONFIG.AutoFarmDelay)
        if not CONFIG.AutoFarmEnabled then continue end
        local target = findFarmTarget()
        if not target then continue end
        local root = target:FindFirstChild("HumanoidRootPart")
        if not root then continue end
        local char = lp.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            local hrp = char.HumanoidRootPart
            if (root.Position - hrp.Position).Magnitude > CONFIG.AutoFarmRange * 0.7 then
                hrp.CFrame = CFrame.new(root.Position + Vector3.new(0, 5, 0))
            end
        end
        if CONFIG.AutoFarmMode == "Melee" then
            if attackRemote then pcall(function() attackRemote:FireServer() end) end
        elseif CONFIG.AutoFarmMode == "Sword" then
            if swordRemote then pcall(function() swordRemote:FireServer() end) end
            if attackRemote then pcall(function() attackRemote:FireServer() end) end
        elseif CONFIG.AutoFarmMode == "Fruit" then
            if fruitRemote then pcall(function() fruitRemote:FireServer() end) end
            if attackRemote then pcall(function() attackRemote:FireServer() end) end
        end
    end
end)

-- ==================== MENU NPHU (MOBILE) ====================
local function createGUI()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "ngphu"
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Parent = lp:WaitForChild("PlayerGui")

    -- Nút hiện/ẩn
    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Size = UDim2.new(0, 90, 0, 34)
    toggleBtn.Position = UDim2.new(0, 10, 0, 70)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    toggleBtn.BackgroundTransparency = 0.1
    toggleBtn.Text = "ngphu"
    toggleBtn.TextColor3 = Color3.fromRGB(0, 255, 200)
    toggleBtn.TextScaled = true
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.Active = true
    toggleBtn.ZIndex = 100
    toggleBtn.Parent = screenGui

    -- Frame chính
    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.new(0, 290, 0, 400)
    main.Position = UDim2.new(0, 10, 0, 110)
    main.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    main.BorderSizePixel = 0
    main.Active = true
    main.Draggable = true
    main.ClipsDescendants = true
    main.ZIndex = 20
    main.Parent = screenGui

    -- Tiêu đề
    local titleBar = Instance.new("TextLabel")
    titleBar.Size = UDim2.new(1, 0, 0, 36)
    titleBar.BackgroundColor3 = Color3.fromRGB(45, 45, 60)
    titleBar.Text = "   MENU: ngphu"
    titleBar.TextColor3 = Color3.fromRGB(0, 255, 200)
    titleBar.TextScaled = true
    titleBar.Font = Enum.Font.GothamBold
    titleBar.TextXAlignment = Enum.TextXAlignment.Left
    titleBar.Active = true
    titleBar.ZIndex = 21
    titleBar.Parent = main

    -- Thu nhỏ
    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 36, 0, 36)
    minBtn.Position = UDim2.new(1, -36, 0, 0)
    minBtn.BackgroundColor3 = Color3.fromRGB(120, 40, 40)
    minBtn.Text = "—"
    minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minBtn.TextScaled = true
    minBtn.Active = true
    minBtn.ZIndex = 22
    minBtn.Parent = titleBar

    -- Scroll
    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, -36)
    scroll.Position = UDim2.new(0, 0, 0, 36)
    scroll.BackgroundTransparency = 1
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollBarThickness = 6
    scroll.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 200)
    scroll.Active = true
    scroll.ZIndex = 21
    scroll.Parent = main

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 10)
    pad.Parent = scroll

    -- Hàm tạo mục tiêu đề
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
        return lbl
    end

    -- Hàm tạo nút cảm ứng
    local function button(text, callback)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 40)
        btn.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
        btn.Text = text
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.TextScaled = true
        btn.Font = Enum.Font.Gotham
        btn.Active = true
        btn.AutoButtonColor = true
        btn.Parent = scroll

        local function fire()
            callback()
        end
        btn.MouseButton1Click:Connect(fire)
        btn.TouchTap:Connect(fire)
        return btn
    end

    -- ===== TÍNH NĂNG =====
    section("AIMBOT 360°")
    local aimBtn = button("Aimbot: ON", function()
        CONFIG.AimbotEnabled = not CONFIG.AimbotEnabled
        aimBtn.Text = "Aimbot: " .. (CONFIG.AimbotEnabled and "ON" or "OFF")
    end)

    local fovBtn = button("FOV: 360°", function()
        if CONFIG.AimbotFOV == 360 then
            CONFIG.AimbotFOV = 120
        else
            CONFIG.AimbotFOV = 360
        end
        fovBtn.Text = "FOV: " .. CONFIG.AimbotFOV .. "°"
    end)

    section("ESP (Lv 700-750)")
    local espBtn = button("ESP: ON", function()
        CONFIG.ESPEnabled = not CONFIG.ESPEnabled
        espBtn.Text = "ESP: " .. (CONFIG.ESPEnabled and "ON" or "OFF")
    end)

    section("AUTO FARM")
    local farmBtn = button("AutoFarm: OFF", function()
        CONFIG.AutoFarmEnabled = not CONFIG.AutoFarmEnabled
        farmBtn.Text = "AutoFarm: " .. (CONFIG.AutoFarmEnabled and "ON" or "OFF")
    end)

    local modeBtn = button("Mode: " .. CONFIG.AutoFarmMode, function()
        local modes = {"Melee", "Sword", "Fruit"}
        local idx = 1
        for i, m in ipairs(modes) do
            if m == CONFIG.AutoFarmMode then idx = i break end
        end
        CONFIG.AutoFarmMode = modes[idx % #modes + 1]
        modeBtn.Text = "Mode: " .. CONFIG.AutoFarmMode
    end)

    section("TELEPORT FULL ĐẢO")
    local tpInput = Instance.new("TextBox")
    tpInput.Size = UDim2.new(1, 0, 0, 36)
    tpInput.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
    tpInput.PlaceholderText = "Nhập tên đảo..."
    tpInput.Text = ""
    tpInput.TextColor3 = Color3.fromRGB(255, 255, 255)
    tpInput.TextScaled = true
    tpInput.ClearTextOnFocus = false
    tpInput.Active = true
    tpInput.Parent = scroll

    button("Teleport tới đảo", function()
        if #tpInput.Text > 0 then
            findAndTeleportIsland(tpInput.Text)
        end
    end)

    button("Teleport tới Player 700-750", function()
        local targets = getLevelFilteredPlayers(700, 750)
        if #targets > 0 then
            teleportToPlayer(targets[1])
        end
    end)

    section("THÔNG TIN REMOTE")
    local info = Instance.new("TextLabel")
    info.Size = UDim2.new(1, 0, 0, 26)
    info.BackgroundTransparency = 1
    info.Text = "Attack: " .. (attackRemote and attackRemote.Name or "nil")
    info.TextColor3 = Color3.fromRGB(200, 200, 200)
    info.TextScaled = true
    info.Font = Enum.Font.Gotham
    info.Active = true
    info.Parent = scroll

    -- Ẩn/Hiện
    toggleBtn.MouseButton1Click:Connect(function()
        main.Visible = not main.Visible
    end)
    toggleBtn.TouchTap:Connect(function()
        main.Visible = not main.Visible
    end)

    -- Thu nhỏ
    local minimized = false
    local function toggleMin()
        minimized = not minimized
        if minimized then
            scroll.Visible = false
            main.Size = UDim2.new(0, 290, 0, 36)
            minBtn.Text = "+"
        else
            scroll.Visible = true
            main.Size = UDim2.new(0, 290, 0, 400)
            minBtn.Text = "—"
        end
    end
    minBtn.MouseButton1Click:Connect(toggleMin)
    minBtn.TouchTap:Connect(toggleMin)
end

createGUI()

-- ==================== VÒNG AIM 360° (HIỂN THỊ) ====================
local cam = Workspace.CurrentCamera
local function createFOVCircle()
    local fovCircle = Instance.new("ScreenGui")
    fovCircle.Name = "ngphu_FOV"
    fovCircle.ResetOnSpawn = false
    fovCircle.IgnoreGuiInset = true
    fovCircle.Parent = lp:WaitForChild("PlayerGui")

    local circle = Instance.new("Frame")
    circle.Size = UDim2.new(0, 400, 0, 400)
    circle.Position = UDim2.new(0.5, -200, 0.5, -200)
    circle.BackgroundTransparency = 1
    circle.BorderSizePixel = 2
    circle.BorderColor3 = Color3.fromRGB(0, 255, 200)
    circle.ZIndex = 1
    circle.Parent = fovCircle

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = circle
end

createFOVCircle()

print("=== MENU ngphu LOADED ===")
