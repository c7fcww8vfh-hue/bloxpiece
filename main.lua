--[[
    ==========================================================
    NPHU ALL-IN-ONE | Projeto Remasterizado / Blox Fruits
    Mobile Delta Executor
    ==========================================================
    - Aimbot Camera 360° + Silent Aim 100% (Lv 750)
    - ESP Box + Skeleton + Name + Level + Island (Lv 700-750)
    - Teleport Island List
    - Auto Farm: Melee / Sword / Fruit
    - Auto Collect Fruit / Chest / Quest
    - Speed / Jump / Anti AFK
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local lp = Players.LocalPlayer
local cam = Workspace.CurrentCamera

-- ==================== CONFIG ====================
local CONFIG = {
    AimbotCamera = false,
    SilentAim = false,
    AimFOV = 360,
    AimSmooth = 0.2,
    AimPart = "Head",
    AimMin = 750,
    AimMax = 750,

    ESP = false,
    ESPBox = true,
    ESPSkel = true,
    ESPMin = 700,
    ESPMax = 750,

    AutoFarm = false,
    FarmMode = "Melee",
    FarmRange = 30,
    FarmDelay = 0.5,

    AutoFruit = false,
    AutoChest = false,
    AutoQuest = false,

    SpeedMul = 1,
    JumpBoost = false,
    AntiAFK = true,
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

-- Cache đảo (tránh lag)
local islandCache = {}
local function refreshIslandCache()
    local temp, seen = {}, {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then
            local n = obj.Name
            local ln = n:lower()
            if ln:find("island") or ln:find("sea") or ln:find("village") or ln:find("town") or ln:find("port") or ln:find("đảo") then
                if not seen[n] then
                    seen[n] = true
                    local pos
                    if obj:IsA("Model") then
                        local r = obj:FindFirstChild("HumanoidRootPart")
                        pos = r and r.Position or obj:GetPivot().Position
                    else
                        pos = obj.Position
                    end
                    table.insert(temp, {name = n, pos = pos})
                end
            end
        end
    end
    islandCache = temp
end

task.spawn(function()
    while true do
        refreshIslandCache()
        task.wait(5)
    end
end)

local function getNearestIslandName()
    local char = lp.Character
    if not char then return "?" end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return "?" end
    local pos = hrp.Position
    local best, bestD = "?", math.huge
    for _, isl in ipairs(islandCache) do
        local d = (isl.pos - pos).Magnitude
        if d < bestD then bestD = d; best = isl.name end
    end
    return best
end

local function teleportToPos(pos)
    local char = lp.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, 5, 0))
end

-- ==================== REMOTES ====================
local attackRemote, fruitRemote, swordRemote, questRemote, chestRemote
task.spawn(function()
    for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
        if v:IsA("RemoteEvent") then
            local n = v.Name:lower()
            if not attackRemote and (n:find("attack") or n:find("hit") or n:find("damage") or n:find("combat")) then
                attackRemote = v
            elseif not fruitRemote and (n:find("fruit") or n:find("skill") or n:find("ability")) then
                fruitRemote = v
            elseif not swordRemote and (n:find("sword") or n:find("melee") or n:find("slash")) then
                swordRemote = v
            elseif not questRemote and (n:find("quest") or n:find("mission")) then
                questRemote = v
            elseif not chestRemote and (n:find("chest") or n:find("box") or n:find("treasure")) then
                chestRemote = v
            end
        end
    end
end)

-- ==================== AIMBOT & SILENT AIM ====================
local function getAimTarget()
    local best, bestD = nil, math.huge
    local camPos = cam.CFrame.Position
    for _, p in ipairs(getFiltered(CONFIG.AimMin, CONFIG.AimMax)) do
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

RunService.RenderStepped:Connect(function()
    if not CONFIG.AimbotCamera then return end
    local target = getAimTarget()
    if not target then return end
    local camPos = cam.CFrame.Position
    local dir = (target.Position - camPos).Unit
    cam.CFrame = cam.CFrame:Lerp(CFrame.new(camPos, camPos + dir), CONFIG.AimSmooth)
end)

-- Silent Aim 100% qua hookmetamethod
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

-- ==================== FOV CIRCLE ====================
local function createFOV()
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
createFOV()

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
    line.CFrame = CFrame.new(a.Position, b.Position) * CFrame.new(0, 0, -line.Length / 2)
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

    esp.bg = bg
    esp.nameL = nameL
    esp.infoL = infoL
    esp.distL = distL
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
    local island = getNearestIslandName()
    local myHRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    local dist = myHRP and (hrp.Position - myHRP.Position).Magnitude or 0
    esp.nameL.Text = p.Name
    esp.infoL.Text = string.format("Lv %d | %s", lvl, island)
    esp.distL.Text = string.format("%d studs", math.floor(dist))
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
                if d <= CONFIG.FarmRange and d < bestD then bestD = d; best = obj end
            end
        end
    end
    return best
end

task.spawn(function()
    while true do
        task.wait(CONFIG.FarmDelay)
        if not CONFIG.AutoFarm then continue end
        local target = findFarmTarget()
        if not target then continue end
        local root = target:FindFirstChild("HumanoidRootPart")
        if not root then continue end
        local char = lp.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            local hrp = char.HumanoidRootPart
            if (root.Position - hrp.Position).Magnitude > CONFIG.FarmRange * 0.7 then
                hrp.CFrame = CFrame.new(root.Position + Vector3.new(0, 5, 0))
            end
        end
        if CONFIG.FarmMode == "Melee" then
            if attackRemote then pcall(function() attackRemote:FireServer() end) end
        elseif CONFIG.FarmMode == "Sword" then
            if swordRemote then pcall(function() swordRemote:FireServer() end) end
            if attackRemote then pcall(function() attackRemote:FireServer() end) end
        elseif CONFIG.FarmMode == "Fruit" then
            if fruitRemote then pcall(function() fruitRemote:FireServer() end) end
            if attackRemote then pcall(function() attackRemote:FireServer() end) end
        end
    end
end)

-- ==================== AUTO COLLECT ====================
task.spawn(function()
    while true do
        task.wait(2)
        if CONFIG.AutoFruit then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("BasePart") and (obj.Name:lower():find("fruit") or obj.Name:lower():find("trái")) then
                    teleportToPos(obj.Position)
                    print("Thu thập fruit:", obj.Name)
                    task.wait(0.3)
                end
            end
        end
        if CONFIG.AutoChest then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("Model") and (obj.Name:lower():find("chest") or obj.Name:lower():find("box")) then
                    local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Handle")
                    if root then
                        teleportToPos(root.Position)
                        if chestRemote then pcall(function() chestRemote:FireServer() end) end
                        task.wait(0.5)
                    end
                end
            end
        end
        if CONFIG.AutoQuest then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("Model") and (obj.Name:lower():find("quest") or obj.Name:lower():find("npc")) then
                    local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head")
                    if root then
                        teleportToPos(root.Position)
                        if questRemote then pcall(function() questRemote:FireServer() end) end
                        task.wait(1)
                    end
                end
            end
        end
    end
end)

-- ==================== SPEED / JUMP / ANTI AFK ====================
task.spawn(function()
    while true do
        task.wait(1)
        local char = lp.Character
        if not char then continue end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = 16 * CONFIG.SpeedMul
            if CONFIG.JumpBoost then hum.JumpPower = 100 end
        end
        if CONFIG.AntiAFK then
            local vu = game:GetService("VirtualUser")
            pcall(function() vu:CaptureController() ; vu:ClickButton2(Vector2.new()) end)
        end
    end
end)

-- ==================== GUI ====================
local function bindTap(btn, callback)
    btn.Activated:Connect(callback)
end

local function createGUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "ngphu_Main"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = lp:WaitForChild("PlayerGui")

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
    title.Text = "ngphu | Projeto Remaster"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextScaled = true
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.ZIndex = 12
    title.Parent = topbar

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

    -- Toggle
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
        for n, p in pairs(pages) do p.Visible = (n == name) end
    end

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
            for _, x in ipairs(sideButtons) do x.BackgroundColor3 = Color3.fromRGB(35, 35, 45) end
            b.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
            showPage(name)
        end)
        table.insert(sideButtons, b)
        return b
    end

    -- Page Combat
    local combat = createPage("Combat")
    addSideItem("Combat")
    makeToggle(combat, "Aimbot Camera 360°", "Khóa camera vào mục tiêu 750", false, function(s) CONFIG.AimbotCamera = s end)
    makeToggle(combat, "Silent Aim (100%)", "Tự động aim khi đánh, không xoay camera", false, function(s) CONFIG.SilentAim = s end)
    makeToggle(combat, "Target Head", "Aim vào đầu", true, function(s) CONFIG.AimPart = s and "Head" or "HumanoidRootPart" end)

    -- Page ESP
    local espPage = createPage("ESP")
    addSideItem("ESP")
    makeToggle(espPage, "ESP", "Bật ESP (Lv 700-750)", false, function(s) CONFIG.ESP = s end)
    makeToggle(espPage, "Box", "Vẽ hộp", true, function(s) CONFIG.ESPBox = s end)
    makeToggle(espPage, "Skeleton", "Vẽ xương", true, function(s) CONFIG.ESPSkel = s end)

    -- Page Teleport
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
        for _, isl in ipairs(islandCache) do
            makeButton(isScroll, isl.name, function()
                teleportToPos(isl.pos)
                print("Teleport tới:", isl.name)
            end)
        end
    end

    makeButton(tpPage, "Làm mới danh sách đảo", refreshIslands)
    refreshIslands()

    -- Page Auto Farm
    local farmPage = createPage("Auto Farm")
    addSideItem("Auto Farm")
    makeToggle(farmPage, "Auto Farm", "Tự động đánh quái", false, function(s) CONFIG.AutoFarm = s end)
    local modeBtn = makeButton(farmPage, "Mode: " .. CONFIG.FarmMode, function()
        local modes = {"Melee", "Sword", "Fruit"}
        local idx = 1
        for i, m in ipairs(modes) do if m == CONFIG.FarmMode then idx = i break end end
        CONFIG.FarmMode = modes[idx % #modes + 1]
        modeBtn.Text = "Mode: " .. CONFIG.FarmMode
    end)
    makeToggle(farmPage, "Auto Fruit", "Tự thu thập trái", false, function(s) CONFIG.AutoFruit = s end)
    makeToggle(farmPage, "Auto Chest", "Tự mở rương", false, function(s) CONFIG.AutoChest = s end)
    makeToggle(farmPage, "Auto Quest", "Tự nhận nhiệm vụ", false, function(s) CONFIG.AutoQuest = s end)

    -- Page General
    local general = createPage("General")
    addSideItem("General")
    makeToggle(general, "Super Jump", "Nhảy cao", false, function(s)
        CONFIG.JumpBoost = s
        local char = lp.Character
        if char then
            local h = char:FindFirstChildOfClass("Humanoid")
            if h then h.JumpPower = s and 100 or 50 end
        end
    end)
    makeToggle(general, "Anti AFK", "Chống bị kick AFK", true, function(s) CONFIG.AntiAFK = s end)

    -- Page Info
    local infoPage = createPage("Info")
    addSideItem("Info")
    local infoLbl = Instance.new("TextLabel")
    infoLbl.Size = UDim2.new(1, 0, 0, 100)
    infoLbl.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    infoLbl.Text = "Attack: " .. (attackRemote and attackRemote.Name or "nil") ..
        "\nFruit: " .. (fruitRemote and fruitRemote.Name or "nil") ..
        "\nSword: " .. (swordRemote and swordRemote.Name or "nil") ..
        "\nQuest: " .. (questRemote and questRemote.Name or "nil") ..
        "\nChest: " .. (chestRemote and chestRemote.Name or "nil")
    infoLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
    infoLbl.TextScaled = true
    infoLbl.Font = Enum.Font.Gotham
    infoLbl.Parent = infoPage

    bindTap(openBtn, function()
        main.Visible = not main.Visible
    end)

    showPage("Combat")
end

createGUI()

print("=== NPHU ALL-IN-ONE LOADED ===")
