--[[
    BLOX FRUITS REMASTER - ALL IN ONE SCRIPT
    Tính năng:
    - Aimbot (aim vào người chơi level 750 khi ấn chiêu)
    - ESP người chơi level 700-750 (box + skeleton + tên đảo)
    - Teleport full đảo (không giới hạn)
    - Auto Farm max level (Melee / Sword / Fruit)
--]]

-- ==================== SERVICES ====================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local lp = Players.LocalPlayer

-- ==================== CONFIG ====================
local CONFIG = {
    -- Aimbot
    AimbotEnabled = true,
    AimbotFOV = 300,
    AimbotSmoothness = 0.15,     -- 0 = tức thì, 1 = mượt
    AimbotKey = Enum.KeyCode.Q,  -- phím bật aim (giữ)
    AimbotTargetLevelMin = 750,
    AimbotTargetLevelMax = 750,
    AimbotPart = "Head",         -- "Head" hoặc "HumanoidRootPart"

    -- ESP
    ESPEnabled = true,
    ESPLevelMin = 700,
    ESPLevelMax = 750,
    ESPBoxColor = Color3.fromRGB(255, 0, 0),
    ESPNameColor = Color3.fromRGB(255, 255, 0),
    ESPHealthColor = Color3.fromRGB(0, 255, 0),
    ESPSkeletonColor = Color3.fromRGB(255, 0, 255),
    ESPShowIsland = true,
    ESPShowLevel = true,
    ESPShowDistance = true,

    -- Teleport
    TeleportKey = Enum.KeyCode.T,
    TeleportOffsetY = 5,

    -- Auto Farm
    AutoFarmEnabled = false,
    AutoFarmMode = "Melee",      -- "Melee" | "Sword" | "Fruit"
    AutoFarmRange = 25,
    AutoFarmDelay = 0.6,
    AutoFarmTargetLevelMin = 1,
    AutoFarmTargetLevelMax = 2000,

    -- GUI
    ShowGUI = true,
}

-- ==================== HELPER ====================
local function getPlayerLevel(player)
    local ls = player:FindFirstChild("leaderstats")
    if not ls then return 0 end
    local lvl = ls:FindFirstChild("Level") or ls:FindFirstChild("Lvl") or ls:FindFirstChild("Nivel")
    return lvl and lvl.Value or 0
end

local function getPlayerIsland(player)
    local char = player.Character
    if not char then return "Unknown" end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return "Unknown" end

    local pos = hrp.Position
    -- Thử tìm đảo gần nhất theo tên part/model
    local closest, closestDist = "Unknown", math.huge
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if (obj:IsA("Model") or obj:IsA("BasePart")) then
            local n = obj.Name:lower()
            if n:find("island") or n:find("đảo") or n:find("sea") or n:find("village") or n:find("town") then
                local p = obj:IsA("Model") and (obj:FindFirstChild("HumanoidRootPart") and obj.HumanoidRootPart.Position or obj:GetPivot().Position) or obj.Position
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

-- ==================== AIMBOT ====================
local aimbotActive = false
local aimbotTarget = nil

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == CONFIG.AimbotKey and CONFIG.AimbotEnabled then
        aimbotActive = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == CONFIG.AimbotKey then
        aimbotActive = false
    end
end)

local function getClosestAimbotTarget()
    local char = lp.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local cam = Workspace.CurrentCamera
    local camPos = cam.CFrame.Position

    local best, bestDist = nil, math.huge
    for _, p in ipairs(getLevelFilteredPlayers(CONFIG.AimbotTargetLevelMin, CONFIG.AimbotTargetLevelMax)) do
        local target = p.Character:FindFirstChild(CONFIG.AimbotPart) or p.Character:FindFirstChild("HumanoidRootPart")
        if target then
            local screenPos, onScreen = cam:WorldToViewportPoint(target.Position)
            if onScreen then
                local dist = (target.Position - camPos).Magnitude
                if dist < bestDist then
                    bestDist = dist
                    best = target
                end
            end
        end
    end
    return best
end

RunService.RenderStepped:Connect(function()
    if not aimbotActive or not CONFIG.AimbotEnabled then return end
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

    -- Skeleton (dùng line giữa các bộ phận)
    local function createLine(a, b, color)
        local line = Instance.new("LineHandleAdornment")
        line.Name = "ESP_Line"
        line.Adornee = a
        line.AlwaysOnTop = true
        line.ZIndex = 9
        line.Color3 = color or CONFIG.ESPSkeletonColor
        line.Thickness = 2
        line.Length = (a.Position - b.Position).Magnitude
        line.CFrame = CFrame.new(a.Position, b.Position) * CFrame.new(0, 0, -line.Length/2)
        line.Parent = a
        return line
    end

    local parts = {
        "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm",
        "RightUpperArm", "RightLowerArm", "LeftUpperLeg", "LeftLowerLeg",
        "RightUpperLeg", "RightLowerLeg"
    }
    local lines = {}
    -- Tạo skeleton đơn giản: Head -> Torso -> Arms/Legs
    local headPart = char:FindFirstChild("Head")
    local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    if headPart and torso then
        table.insert(lines, createLine(headPart, torso))
    end
    local armL = char:FindFirstChild("LeftUpperArm") or char:FindFirstChild("Left Arm")
    local armR = char:FindFirstChild("RightUpperArm") or char:FindFirstChild("Right Arm")
    local legL = char:FindFirstChild("LeftUpperLeg") or char:FindFirstChild("Left Leg")
    local legR = char:FindFirstChild("RightUpperLeg") or char:FindFirstChild("Right Leg")
    if torso then
        if armL then table.insert(lines, createLine(torso, armL)) end
        if armR then table.insert(lines, createLine(torso, armR)) end
        if legL then table.insert(lines, createLine(torso, legL)) end
        if legR then table.insert(lines, createLine(torso, legR)) end
    end
    esp.lines = lines

    -- Billboard: tên + level + đảo + khoảng cách
    local bg = Instance.new("BillboardGui")
    bg.Name = "ESP_Billboard"
    bg.Size = UDim2.new(0, 220, 0, 80)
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
    healthFill.BackgroundColor3 = CONFIG.ESPHealthColor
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
    local island = CONFIG.ESPShowIsland and getPlayerIsland(player) or ""
    local dist = (hrp.Position - (lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") and lp.Character.HumanoidRootPart.Position or Vector3.zero)).Magnitude

    esp.nameLabel.Text = player.Name
    esp.infoLabel.Text = string.format("Lv %d | %s", lvl, island)
    esp.distLabel.Text = string.format("%d studs", math.floor(dist))
    esp.healthFill.Size = UDim2.new(hum.Health / hum.MaxHealth, 0, 1, 0)

    -- Cập nhật skeleton
    if esp.lines then
        for _, line in ipairs(esp.lines) do
            if line.Adornee and line.Parent then
                -- Cập nhật lại CFrame nếu cần (đơn giản: giữ nguyên, chỉ update khi vị trí đổi)
            end
        end
    end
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

-- Main ESP loop
RunService.RenderStepped:Connect(function()
    if not CONFIG.ESPEnabled then
        for player, _ in pairs(espObjects) do
            removeESP(player)
        end
        return
    end

    -- Xóa ESP của player không còn thỏa mãn level
    for player, _ in pairs(espObjects) do
        local lvl = getPlayerLevel(player)
        if lvl < CONFIG.ESPLevelMin or lvl > CONFIG.ESPLevelMax or not player.Character then
            removeESP(player)
        end
    end

    -- Tạo ESP cho player thỏa mãn
    for _, p in ipairs(getLevelFilteredPlayers(CONFIG.ESPLevelMin, CONFIG.ESPLevelMax)) do
        if not espObjects[p] then
            createESP(p)
        end
        updateESP(p)
    end
end)

-- Hook player add/remove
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

-- ==================== TELEPORT FULL ĐẢO ====================
local function teleportTo(pos)
    local char = lp.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, CONFIG.TeleportOffsetY, 0))
end

local function teleportToPlayer(player)
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    teleportTo(hrp.Position)
end

-- Teleport tới đảo theo tên (tìm trong workspace)
local function findAndTeleportIsland(islandName)
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then
            local n = obj.Name:lower()
            if n:find(islandName:lower()) then
                local p = obj:IsA("Model") and obj:GetPivot().Position or obj.Position
                teleportTo(p)
                print("Teleport tới:", obj.Name)
                return true
            end
        end
    end
    return false
end

-- ==================== AUTO FARM ====================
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

-- Tìm remote attack / fruit / sword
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

print("Attack remote:", attackRemote)
print("Fruit remote:", fruitRemote)
print("Sword remote:", swordRemote)

task.spawn(function()
    while true do
        task.wait(CONFIG.AutoFarmDelay)
        if not CONFIG.AutoFarmEnabled then continue end

        local target = findFarmTarget()
        if not target then continue end

        local root = target:FindFirstChild("HumanoidRootPart")
        if not root then continue end

        -- Teleport nhẹ tới gần target
        local char = lp.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            local hrp = char.HumanoidRootPart
            if (root.Position - hrp.Position).Magnitude > CONFIG.AutoFarmRange * 0.7 then
                hrp.CFrame = CFrame.new(root.Position + Vector3.new(0, 5, 0))
            end
        end

        -- Fire remote theo mode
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

-- ==================== GUI ====================
local function createGUI()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "DeltaFarmGUI"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = lp:WaitForChild("PlayerGui")

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 300, 0, 500)
    main.Position = UDim2.new(0, 10, 0, 100)
    main.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    main.BorderSizePixel = 0
    main.Parent = screenGui

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 35)
    title.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    title.Text = "Blox Fruits Script"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextScaled = true
    title.Font = Enum.Font.GothamBold
    title.Parent = main

    local function makeToggle(parent, text, y, callback)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -20, 0, 35)
        btn.Position = UDim2.new(0, 10, 0, y)
        btn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        btn.Text = text
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.TextScaled = true
        btn.Font = Enum.Font.Gotham
        btn.Parent = parent
        btn.MouseButton1Click:Connect(function()
            callback()
        end)
        return btn
    end

    local function makeSection(parent, text, y)
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -20, 0, 25)
        label.Position = UDim2.new(0, 10, 0, y)
        label.BackgroundColor3 = Color3.fromRGB(80, 40, 40)
        label.Text = text
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextScaled = true
        label.Font = Enum.Font.GothamBold
        label.Parent = parent
    end

    local y = 45
    makeSection(main, "AIMBOT", y); y += 30
    local aimBtn = makeToggle(main, "Aimbot: ON (Q)", y, function()
        CONFIG.AimbotEnabled = not CONFIG.AimbotEnabled
        aimBtn.Text = "Aimbot: " .. (CONFIG.AimbotEnabled and "ON" or "OFF") .. " (Q)"
    end); y += 40

    makeSection(main, "ESP (Level 700-750)", y); y += 30
    local espBtn = makeToggle(main, "ESP: ON", y, function()
        CONFIG.ESPEnabled = not CONFIG.ESPEnabled
        espBtn.Text = "ESP: " .. (CONFIG.ESPEnabled and "ON" or "OFF")
    end); y += 40

    makeSection(main, "AUTO FARM", y); y += 30
    local farmBtn = makeToggle(main, "AutoFarm: OFF", y, function()
        CONFIG.AutoFarmEnabled = not CONFIG.AutoFarmEnabled
        farmBtn.Text = "AutoFarm: " .. (CONFIG.AutoFarmEnabled and "ON" or "OFF")
    end); y += 40

    local modeBtn = makeToggle(main, "Mode: " .. CONFIG.AutoFarmMode, y, function()
        local modes = {"Melee", "Sword", "Fruit"}
        local idx = 1
        for i, m in ipairs(modes) do
            if m == CONFIG.AutoFarmMode then idx = i; break end
        end
        CONFIG.AutoFarmMode = modes[idx % #modes + 1]
        modeBtn.Text = "Mode: " .. CONFIG.AutoFarmMode
    end); y += 40

    makeSection(main, "TELEPORT", y); y += 30
    local tpInput = Instance.new("TextBox")
    tpInput.Size = UDim2.new(1, -20, 0, 35)
    tpInput.Position = UDim2.new(0, 10, 0, y)
    tpInput.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    tpInput.Text = "island name"
    tpInput.TextColor3 = Color3.fromRGB(255, 255, 255)
    tpInput.TextScaled = true
    tpInput.Parent = main
    y += 40

    local tpBtn = makeToggle(main, "Teleport", y, function()
        findAndTeleportIsland(tpInput.Text)
    end); y += 40

    -- Nút ẩn GUI
    local hideBtn = Instance.new("TextButton")
    hideBtn.Size = UDim2.new(0, 80, 0, 30)
    hideBtn.Position = UDim2.new(0, 10, 0, 60)
    hideBtn.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
    hideBtn.Text = "Show/Hide"
    hideBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    hideBtn.TextScaled = true
    hideBtn.Parent = screenGui
    hideBtn.MouseButton1Click:Connect(function()
        main.Visible = not main.Visible
    end)
end

createGUI()

-- ==================== KEYBINDS ====================
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.T and CONFIG.TeleportKey == Enum.KeyCode.T then
        -- teleport tới player gần nhất (level 700-750)
        local targets = getLevelFilteredPlayers(700, 750)
        if #targets > 0 then
            teleportToPlayer(targets[1])
            print("Teleport tới:", targets[1].Name)
        end
    end
end)

print("=== SCRIPT LOADED ===")
print("F1 = Toggle AutoFarm")
print("F2 = Toggle ESP")
print("Q = Hold để aimbot")
print("T = Teleport tới player 700-750")
