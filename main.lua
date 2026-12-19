--[[
    ========================================================
    MENU: ngphu | Mobile UI (giống Hernan's Dev)
    Repo: c7fcww8vfh-hue/bloxpiece
    ========================================================
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local lp = Players.LocalPlayer

-- ==================== CONFIG ====================
local CONFIG = {
    AimbotEnabled = false,
    AimbotFOV = 360,
    AimbotSmoothness = 0.25,
    AimbotPart = "Head",
    AimbotTargetMin = 750,
    AimbotTargetMax = 750,

    ESPEnabled = false,
    ESPBox = true,
    ESPSkeleton = true,
    ESPLevelMin = 700,
    ESPLevelMax = 750,

    AutoFarmEnabled = false,
    AutoFarmMode = "Melee",
    AutoFarmRange = 30,
    AutoFarmDelay = 0.7,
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

-- Danh sách đảo mặc định (Blox Fruits / Sea 1-3)
local DEFAULT_ISLANDS = {
    "Kingdom of Rose", "Green Zone", "Graveyard", "Snow Mountain",
    "Marineford", "Colosseum", "Prison", "Sky Island", "Desert",
    "Jungle", "Marine Fortress", "Cursed Ship", "Fountain City",
    "Hydra Island", "Great Tree", "Castle on the Sea", "Haunted Castle",
    "Sea of Treats", "Tiki Outpost", "Port Town", "Cafe", "Baratie",
    "Arlong Park", "Syrup Village", "Shells Town", "Dressrosa",
    "Zou", "Wano", "Egghead"
}

local function getMapIslands()
    local list, seen = {}, {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then
            local n = obj.Name
            local ln = n:lower()
            if ln:find("island") or ln:find("đảo") or ln:find("sea") or ln:find("village") or ln:find("town") or ln:find("port") then
                if not seen[n] then
                    seen[n] = true
                    table.insert(list, n)
                end
            end
        end
    end
    return list
end

local function getCurrentIsland()
    local char = lp.Character
    if not char then return "?" end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return "?" end
    local pos = hrp.Position
    local best, bestD = "?", math.huge
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then
            local ln = obj.Name:lower()
            if ln:find("island") or ln:find("đảo") or ln:find("sea") or ln:find("village") or ln:find("town") then
                local p
                if obj:IsA("Model") then
                    local r = obj:FindFirstChild("HumanoidRootPart")
                    p = r and r.Position or obj:GetPivot().Position
                else
                    p = obj.Position
                end
                local d = (p - pos).Magnitude
                if d < bestD then bestD = d; best = obj.Name end
            end
        end
    end
    return best
end

local function teleportTo(pos)
    local char = lp.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, 5, 0))
end

local function teleportIsland(name)
    local key = name:lower()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then
            if obj.Name:lower():find(key) then
                local p
                if obj:IsA("Model") then
                    local r = obj:FindFirstChild("HumanoidRootPart")
                    p = r and r.Position or obj:GetPivot().Position
                else
                    p = obj.Position
                end
                teleportTo(p)
                return true, obj.Name
            end
        end
    end
    return false, nil
end

-- ==================== REMOTES (Auto Farm) ====================
local function findRemote(patterns)
    for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
        if v:IsA("RemoteEvent") then
            local n = v.Name:lower()
            for _, pat in ipairs(patterns) do
                if n:find(pat) then return v end
            end
        end
    end
    return nil
end

local attackRemote = findRemote({"attack", "hit", "damage", "combat"})
local fruitRemote = findRemote({"fruit", "skill", "ability", "power"})
local swordRemote = findRemote({"sword", "melee", "slash"})

-- ==================== AIMBOT 360 ====================
local aimbotTarget = nil

local function getAimTarget()
    local cam = Workspace.CurrentCamera
    local camPos = cam.CFrame.Position
    local best, bestD = nil, math.huge
    for _, p in ipairs(getFiltered(CONFIG.AimbotTargetMin, CONFIG.AimbotTargetMax)) do
        local target = p.Character:FindFirstChild(CONFIG.AimbotPart) or p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
        if target then
            local d = (target.Position - camPos).Magnitude
            if d < bestD then bestD = d; best = target end
        end
    end
    return best
end

RunService.RenderStepped:Connect(function()
    if not CONFIG.AimbotEnabled then return end
    local target = getAimTarget()
    if not target then return end
    aimbotTarget = target
    local cam = Workspace.CurrentCamera
    local camPos = cam.CFrame.Position
    local dir = (target.Position - camPos).Unit
    cam.CFrame = cam.CFrame:Lerp(CFrame.new(camPos, camPos + dir), CONFIG.AimbotSmoothness)
end)

-- ==================== ESP ====================
local espObjects = {}

local function makeLine(a, b)
    local line = Instance.new("LineHandleAdornment")
    line.Adornee = a
    line.AlwaysOnTop = true
    line.ZIndex = 9
    line.Color3 = Color3.fromRGB(255, 0, 255)
    line.Thickness = 2
    line.Length = (a.Position - b.Position).Magnitude
    line.CFrame = CFrame.new(a.Position, b.Position) * CFrame.new(0, 0, -line.Length/2)
    line.Parent = a
    return line
end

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
    box.Name = "ngphu_Box"
    box.Size = hrp.Size + Vector3.new(1, 1, 1)
    box.Adornee = hrp
    box.AlwaysOnTop = true
    box.ZIndex = 10
    box.Color3 = Color3.fromRGB(255, 60, 60)
    box.Transparency = 0.4
    box.Parent = hrp
    esp.box = box

    local lines = {}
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

    local bg = Instance.new("BillboardGui")
    bg.Name = "ngphu_ESP"
    bg.Size = UDim2.new(0, 220, 0, 85)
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

    local distL = Instance.new("TextLabel")
    distL.Size = UDim2.new(1, 0, 0, 18)
    distL.Position = UDim2.new(0, 0, 0, 40)
    distL.BackgroundTransparency = 1
    distL.TextColor3 = Color3.fromRGB(200, 200, 200)
    distL.TextStrokeTransparency = 0
    distL.TextScaled = true
    distL.Parent = bg

    local hbBar = Instance.new("Frame")
    hbBar.Size = UDim2.new(1, 0, 0, 8)
    hbBar.Position = UDim2.new(0, 0, 0, 58)
    hbBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    hbBar.BorderSizePixel = 0
    hbBar.Parent = bg

    local hbFill = Instance.new("Frame")
    hbFill.Size = UDim2.new(1, 0, 1, 0)
    hbFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    hbFill.BorderSizePixel = 0
    hbFill.Parent = hbBar

    esp.bg = bg
    esp.nameL = nameL
    esp.infoL = infoL
    esp.distL = distL
    esp.hbFill = hbFill
    espObjects[p] = esp
end

local function updateESP(p)
    local esp = espObjects[p]
    if not esp then return end
    local char = p.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp then return end
    local lvl = getLevel(p)
    local island = getCurrentIsland()
    local myHRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    local dist = myHRP and (hrp.Position - myHRP.Position).Magnitude or 0
    esp.nameL.Text = p.Name
    esp.infoL.Text = string.format("Lv %d | %s", lvl, island)
    esp.distL.Text = string.format("%d studs", math.floor(dist))
    esp.hbFill.Size = UDim2.new(hum.Health / hum.MaxHealth, 0, 1, 0)
end

local function removeESP(p)
    local esp = espObjects[p]
    if not esp then return end
    if esp.box then esp.box:Destroy() end
    if esp.lines then for _, l in ipairs(esp.lines) do if l then l:Destroy() end end end
    if esp.bg then esp.bg:Destroy() end
    espObjects[p] = nil
end

RunService.RenderStepped:Connect(function()
    if not CONFIG.ESPEnabled then
        for p, _ in pairs(espObjects) do removeESP(p) end
        return
    end
    for p, _ in pairs(espObjects) do
        local l = getLevel(p)
        if l < CONFIG.ESPLevelMin or l > CONFIG.ESPLevelMax or not p.Character then
            removeESP(p)
        end
    end
    for _, p in ipairs(getFiltered(CONFIG.ESPLevelMin, CONFIG.ESPLevelMax)) do
        if not espObjects[p] then createESP(p) end
        updateESP(p)
    end
end)

Players.PlayerAdded:Connect(function(p)
    p.CharacterAdded:Connect(function()
        task.wait(0.5)
        if CONFIG.ESPEnabled then
            local l = getLevel(p)
            if l >= CONFIG.ESPLevelMin and l <= CONFIG.ESPLevelMax then createESP(p) end
        end
    end)
end)
Players.PlayerRemoving:Connect(function(p) removeESP(p) end)

-- ==================== AUTO FARM ====================
local function findFarmTarget()
    local char = lp.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local best, bestD = nil, math.huge
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and obj ~= char then
            local hum = obj:FindFirstChildOfClass("Humanoid")
            local root = obj:FindFirstChild("HumanoidRootPart")
            if hum and root and hum.Health > 0 then
                local d = (root.Position - hrp.Position).Magnitude
                if d <= CONFIG.AutoFarmRange and d < bestD then
                    bestD = d; best = obj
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

-- ==================== GUI (MOBILE-FIRST) ====================
local function bindTap(btn, callback)
    -- Bấm bằng chuột
    btn.MouseButton1Click:Connect(callback)
    -- Mobile: TouchTap + InputBegan theo tọa độ
    btn.TouchTap:Connect(callback)
    UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            local pos = input.Position
            local ap = btn.AbsolutePosition
            local as = btn.AbsoluteSize
            if pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y then
                callback()
            end
        end
    end)
end

local function createGUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "ngphu_Main"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = lp:WaitForChild("PlayerGui")

    -- Nút mở menu
    local openBtn = Instance.new("TextButton")
    openBtn.Size = UDim2.new(0, 50, 0, 50)
    openBtn.Position = UDim2.new(0, 10, 0, 60)
    openBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    openBtn.BackgroundTransparency = 0.2
    openBtn.Text = "ngphu"
    openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    openBtn.TextScaled = true
    openBtn.Font = Enum.Font.GothamBold
    openBtn.Active = true
    openBtn.ZIndex = 100
    openBtn.Parent = gui

    -- Main frame
    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 620, 0, 400)
    main.Position = UDim2.new(0.5, -310, 0.5, -200)
    main.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    main.BackgroundTransparency = 0.05
    main.BorderSizePixel = 0
    main.Active = true
    main.Draggable = true
    main.ClipsDescendants = true
    main.ZIndex = 10
    main.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = main

    -- Topbar
    local topbar = Instance.new("Frame")
    topbar.Size = UDim2.new(1, 0, 0, 45)
    topbar.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    topbar.BorderSizePixel = 0
    topbar.Active = true
    topbar.ZIndex = 11
    topbar.Parent = main

    local corner2 = Instance.new("UICorner")
    corner2.CornerRadius = UDim.new(0, 12)
    corner2.Parent = topbar

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(0, 240, 1, 0)
    title.Position = UDim2.new(0, 15, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "ngphu | Blox Fruits"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextScaled = true
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.ZIndex = 12
    title.Parent = topbar

    -- Nút đóng, thu nhỏ
    local function topBtn(text, posX, callback)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 35, 0, 35)
        b.Position = UDim2.new(1, posX, 0.5, -17)
        b.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
        b.Text = text
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.TextScaled = true
        b.Font = Enum.Font.GothamBold
        b.Active = true
        b.ZIndex = 13
        b.Parent = topbar
        bindTap(b, callback)
        return b
    end
    local minBtn = topBtn("—", -85, function()
        main.Size = main.Size.Y.Offset > 50 and UDim2.new(0, 620, 0, 45) or UDim2.new(0, 620, 0, 400)
        main.ClipsDescendants = true
    end)
    local closeBtn = topBtn("✕", -45, function()
        main.Visible = false
        openBtn.Visible = true
    end)

    -- Sidebar
    local sidebar = Instance.new("Frame")
    sidebar.Size = UDim2.new(0, 170, 1, -45)
    sidebar.Position = UDim2.new(0, 0, 0, 45)
    sidebar.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    sidebar.BorderSizePixel = 0
    sidebar.Active = true
    sidebar.ZIndex = 11
    sidebar.Parent = main

    local sideLayout = Instance.new("UIListLayout")
    sideLayout.Padding = UDim.new(0, 5)
    sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
    sideLayout.Parent = sidebar

    local sidePad = Instance.new("UIPadding")
    sidePad.PaddingTop = UDim.new(0, 10)
    sidePad.PaddingLeft = UDim.new(0, 10)
    sidePad.PaddingRight = UDim.new(0, 10)
    sidePad.Parent = sidebar

    -- Content scroll
    local content = Instance.new("ScrollingFrame")
    content.Size = UDim2.new(1, -170, 1, -45)
    content.Position = UDim2.new(0, 170, 0, 45)
    content.BackgroundTransparency = 1
    content.CanvasSize = UDim2.new(0, 0, 0, 0)
    content.AutomaticCanvasSize = Enum.AutomaticSize.Y
    content.ScrollBarThickness = 5
    content.ScrollBarImageColor3 = Color3.fromRGB(120, 120, 120)
    content.Active = true
    content.ZIndex = 11
    content.Parent = main

    local contentLayout = Instance.new("UIListLayout")
    contentLayout.Padding = UDim.new(0, 8)
    contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
    contentLayout.Parent = content

    local contentPad = Instance.new("UIPadding")
    contentPad.PaddingLeft = UDim.new(0, 15)
    contentPad.PaddingRight = UDim.new(0, 15)
    contentPad.PaddingTop = UDim.new(0, 10)
    contentPad.PaddingBottom = UDim.new(0, 10)
    contentPad.Parent = content

    -- Toggle switch component
    local function makeToggle(parent, text, desc, default, callback)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 55)
        row.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
        row.BorderSizePixel = 0
        row.Active = true
        row.Parent = parent

        local cornerR = Instance.new("UICorner")
        cornerR.CornerRadius = UDim.new(0, 8)
        cornerR.Parent = row

        local titleL = Instance.new("TextLabel")
        titleL.Size = UDim2.new(1, -70, 0, 25)
        titleL.Position = UDim2.new(0, 10, 0, 5)
        titleL.BackgroundTransparency = 1
        titleL.Text = text
        titleL.TextColor3 = Color3.fromRGB(255, 255, 255)
        titleL.TextScaled = true
        titleL.Font = Enum.Font.GothamBold
        titleL.TextXAlignment = Enum.TextXAlignment.Left
        titleL.Parent = row

        local descL = Instance.new("TextLabel")
        descL.Size = UDim2.new(1, -70, 0, 18)
        descL.Position = UDim2.new(0, 10, 0, 30)
        descL.BackgroundTransparency = 1
        descL.Text = desc or ""
        descL.TextColor3 = Color3.fromRGB(170, 170, 180)
        descL.TextScaled = true
        descL.Font = Enum.Font.Gotham
        descL.TextXAlignment = Enum.TextXAlignment.Left
        descL.Parent = row

        local toggle = Instance.new("TextButton")
        toggle.Size = UDim2.new(0, 50, 0, 28)
        toggle.Position = UDim2.new(1, -60, 0.5, -14)
        toggle.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
        toggle.Text = ""
        toggle.Active = true
        toggle.Parent = row

        local cornerT = Instance.new("UICorner")
        cornerT.CornerRadius = UDim.new(1, 0)
        cornerT.Parent = toggle

        local dot = Instance.new("Frame")
        dot.Size = UDim2.new(0, 22, 0, 22)
        dot.Position = UDim2.new(0, 3, 0.5, -11)
        dot.BackgroundColor3 = Color3.fromRGB(200, 200, 200)
        dot.BorderSizePixel = 0
        dot.Parent = toggle

        local cornerD = Instance.new("UICorner")
        cornerD.CornerRadius = UDim.new(1, 0)
        cornerD.Parent = dot

        local state = default or false
        local function applyState()
            if state then
                TweenService:Create(toggle, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(0, 200, 120)}):Play()
                TweenService:Create(dot, TweenInfo.new(0.2), {Position = UDim2.new(1, -25, 0.5, -11)}):Play()
            else
                TweenService:Create(toggle, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(60, 60, 70)}):Play()
                TweenService:Create(dot, TweenInfo.new(0.2), {Position = UDim2.new(0, 3, 0.5, -11)}):Play()
            end
        end
        applyState()

        bindTap(toggle, function()
            state = not state
            applyState()
            if callback then callback(state) end
        end)

        return row, toggle
    end

    local function makeSlider(parent, text, desc, min, max, default, callback)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 65)
        row.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
        row.BorderSizePixel = 0
        row.Active = true
        row.Parent = parent

        local cornerR = Instance.new("UICorner")
        cornerR.CornerRadius = UDim.new(0, 8)
        cornerR.Parent = row

        local titleL = Instance.new("TextLabel")
        titleL.Size = UDim2.new(1, -70, 0, 22)
        titleL.Position = UDim2.new(0, 10, 0, 5)
        titleL.BackgroundTransparency = 1
        titleL.Text = text
        titleL.TextColor3 = Color3.fromRGB(255, 255, 255)
        titleL.TextScaled = true
        titleL.Font = Enum.Font.GothamBold
        titleL.TextXAlignment = Enum.TextXAlignment.Left
        titleL.Parent = row

        local valL = Instance.new("TextLabel")
        valL.Size = UDim2.new(0, 60, 0, 22)
        valL.Position = UDim2.new(1, -70, 0, 5)
        valL.BackgroundTransparency = 1
        valL.Text = tostring(default)
        valL.TextColor3 = Color3.fromRGB(0, 200, 120)
        valL.TextScaled = true
        valL.Font = Enum.Font.GothamBold
        valL.TextXAlignment = Enum.TextXAlignment.Right
        valL.Parent = row

        local barBg = Instance.new("Frame")
        barBg.Size = UDim2.new(1, -20, 0, 8)
        barBg.Position = UDim2.new(0, 10, 0, 38)
        barBg.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
        barBg.BorderSizePixel = 0
        barBg.Active = true
        barBg.Parent = row

        local cornerB = Instance.new("UICorner")
        cornerB.CornerRadius = UDim.new(1, 0)
        cornerB.Parent = barBg

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(0, 200, 120)
        fill.BorderSizePixel = 0
        fill.Parent = barBg

        local cornerF = Instance.new("UICorner")
        cornerF.CornerRadius = UDim.new(1, 0)
        cornerF.Parent = fill

        local function updateFromX(absX)
            local pos = barBg.AbsolutePosition.X
            local size = barBg.AbsoluteSize.X
            local pct = math.clamp((absX - pos) / size, 0, 1)
            local value = min + (max - min) * pct
            fill.Size = UDim2.new(pct, 0, 1, 0)
            valL.Text = string.format("%.1f", value)
            if callback then callback(value) end
        end

        barBg.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                updateFromX(input.Position.X)
                local moveConn
                moveConn = UserInputService.TouchMoved:Connect(function(t)
                    updateFromX(t.Position.X)
                end)
                UserInputService.InputEnded:Connect(function(endInput)
                    if endInput.UserInputType == Enum.UserInputType.Touch or endInput.UserInputType == Enum.UserInputType.MouseButton1 then
                        if moveConn then moveConn:Disconnect() end
                    end
                end)
            end
        end)

        return row
    end

    local function makeButton(parent, text, callback)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 40)
        btn.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
        btn.Text = text
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.TextScaled = true
        btn.Font = Enum.Font.Gotham
        btn.Active = true
        btn.Parent = parent

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 6)
        corner.Parent = btn

        bindTap(btn, callback)
        return btn
    end

    -- ==================== PAGES ====================
    local pages = {}

    local function createPage(name)
        local page = Instance.new("Frame")
        page.Name = name
        page.Size = UDim2.new(1, 0, 1, 0)
        page.BackgroundTransparency = 1
        page.Visible = false
        page.Parent = content

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 8)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = page

        pages[name] = page
        return page
    end

    local function showPage(name)
        for n, p in pairs(pages) do
            p.Visible = (n == name)
        end
    end

    -- Sidebar items
    local sideButtons = {}
    local function addSideItem(name)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 40)
        b.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
        b.Text = "  " .. name
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.TextScaled = true
        b.Font = Enum.Font.Gotham
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.Active = true
        b.Parent = sidebar
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = b
        bindTap(b, function()
            for _, x in ipairs(sideButtons) do
                x.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
            end
            b.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
            showPage(name)
        end)
        table.insert(sideButtons, b)
        return b
    end

    -- Trang General
    local general = createPage("General")
    addSideItem("General")
    makeSlider(general, "Speed Multiply", "Nhân tốc độ di chuyển", 1, 5, 1, function(v)
        local char = lp.Character
        if char then
            local h = char:FindFirstChildOfClass("Humanoid")
            if h then h.WalkSpeed = 16 * v end
        end
    end)
    makeToggle(general, "Super Jump", "Nhảy cao hơn", false, function(state)
        -- đơn giản: thay đổi JumpPower
        local char = lp.Character
        if char then
            local h = char:FindFirstChildOfClass("Humanoid")
            if h then h.JumpPower = state and 100 or 50 end
        end
    end)

    -- Trang Combat (Aimbot)
    local combat = createPage("Combat")
    addSideItem("Combat")
    makeToggle(combat, "Aimbot 360°", "Tự động khóa mục tiêu cấp 750", CONFIG.AimbotEnabled, function(state)
        CONFIG.AimbotEnabled = state
    end)
    makeSlider(combat, "Smoothness", "Độ mượt của camera", 0.05, 0.5, CONFIG.AimbotSmoothness, function(v)
        CONFIG.AimbotSmoothness = v
    end)
    makeToggle(combat, "Target Head", "Khóa vào đầu", true, function(state)
        CONFIG.AimbotPart = state and "Head" or "HumanoidRootPart"
    end)

    -- Trang ESP
    local espPage = createPage("ESP")
    addSideItem("ESP")
    makeToggle(espPage, "ESP", "Bật ESP (Lv 700-750)", CONFIG.ESPEnabled, function(state)
        CONFIG.ESPEnabled = state
    end)
    makeToggle(espPage, "Box", "Vẽ hộp bao quanh", true, function(state)
        CONFIG.ESPBox = state
    end)
    makeToggle(espPage, "Skeleton", "Vẽ xương", true, function(state)
        CONFIG.ESPSkeleton = state
    end)

    -- Trang Teleport (Danh sách đảo)
    local tpPage = createPage("Teleport")
    addSideItem("Teleport")
    local islandList = Instance.new("Frame")
    islandList.Size = UDim2.new(1, 0, 0, 300)
    islandList.BackgroundTransparency = 1
    islandList.Parent = tpPage

    local isScroll = Instance.new("ScrollingFrame")
    isScroll.Size = UDim2.new(1, 0, 1, 0)
    isScroll.BackgroundTransparency = 1
    isScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    isScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    isScroll.ScrollBarThickness = 5
    isScroll.Parent = islandList

    local isLayout = Instance.new("UIListLayout")
    isLayout.Padding = UDim.new(0, 5)
    isLayout.SortOrder = Enum.SortOrder.LayoutOrder
    isLayout.Parent = isScroll

    local function refreshIslands()
        for _, child in ipairs(isScroll:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end
        local mapIslands = getMapIslands()
        local all = {}
        local seen = {}
        for _, n in ipairs(mapIslands) do
            if not seen[n] then seen[n] = true; table.insert(all, n) end
        end
        for _, n in ipairs(DEFAULT_ISLANDS) do
            if not seen[n] then seen[n] = true; table.insert(all, n) end
        end
        for _, name in ipairs(all) do
            makeButton(isScroll, name, function()
                local ok, real = teleportIsland(name)
                print(ok and ("Đã teleport tới " .. real) or ("Không tìm thấy " .. name))
            end)
        end
    end

    makeButton(tpPage, "Làm mới danh sách đảo", refreshIslands)
    makeButton(tpPage, "Teleport tới đảo hiện tại", function()
        local cur = getCurrentIsland()
        teleportIsland(cur)
    end)
    refreshIslands()

    -- Trang Auto Farm
    local farmPage = createPage("Auto Farm")
    addSideItem("Auto Farm")
    makeToggle(farmPage, "Auto Farm", "Tự động đánh quái", CONFIG.AutoFarmEnabled, function(state)
        CONFIG.AutoFarmEnabled = state
    end)
    makeButton(farmPage, "Mode: " .. CONFIG.AutoFarmMode, function() end)
    local modeBtn = nil
    local function refreshMode()
        if modeBtn then
            local modes = {"Melee", "Sword", "Fruit"}
            local idx = 1
            for i, m in ipairs(modes) do
                if m == CONFIG.AutoFarmMode then idx = i break end
            end
            CONFIG.AutoFarmMode = modes[idx % #modes + 1]
            modeBtn.Text = "Mode: " .. CONFIG.AutoFarmMode
        end
    end
    modeBtn = makeButton(farmPage, "Mode: " .. CONFIG.AutoFarmMode, refreshMode)

    -- Trang Macro / Info
    local macroPage = createPage("Info")
    addSideItem("Info")
    local infoLbl = Instance.new("TextLabel")
    infoLbl.Size = UDim2.new(1, 0, 0, 60)
    infoLbl.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    infoLbl.Text = "Attack Remote: " .. (attackRemote and attackRemote.Name or "nil") ..
        "\nFruit Remote: " .. (fruitRemote and fruitRemote.Name or "nil") ..
        "\nSword Remote: " .. (swordRemote and swordRemote.Name or "nil")
    infoLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
    infoLbl.TextScaled = true
    infoLbl.Font = Enum.Font.Gotham
    infoLbl.Parent = macroPage

    -- Mở/đóng menu
    bindTap(openBtn, function()
        main.Visible = not main.Visible
    end)

    showPage("General")
end

createGUI()

-- ==================== VÒNG FOV ====================
local function createFOVCircle()
    local fovGui = Instance.new("ScreenGui")
    fovGui.Name = "ngphu_FOV"
    fovGui.ResetOnSpawn = false
    fovGui.IgnoreGuiInset = true
    fovGui.Parent = lp:WaitForChild("PlayerGui")

    local circle = Instance.new("Frame")
    circle.Size = UDim2.new(0, 400, 0, 400)
    circle.Position = UDim2.new(0.5, -200, 0.5, -200)
    circle.BackgroundTransparency = 1
    circle.BorderSizePixel = 2
    circle.BorderColor3 = Color3.fromRGB(0, 255, 200)
    circle.ZIndex = 1
    circle.Parent = fovGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = circle
end
createFOVCircle()

print("=== MENU ngphu LOADED (MOBILE) ===")
