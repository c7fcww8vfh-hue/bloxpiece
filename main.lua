--[[
    ========================================================
    🛠️ NGPHU HUB V13 - BOX VỪA + DISTANCE REAL + PVP STATUS
    ========================================================
    - Box vừa nhân vật (scale 1.0, không min size)
    - Box thu nhỏ theo khoảng cách thật (đảo xa = nhỏ)
    - Xóa Aim 360°, chỉ còn SilentAim khi ấn chiêu
    - Nút hotkey chỉ kích hoạt khi ấn (không nhận vuốt/kéo)
    - Check PvP kỹ, ghi [PvP]/[NoPvP] lên box
    ========================================================
]]

local Players          = game:GetService("Players")
local Workspace        = game:GetService("Workspace")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage= game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera
local MenuGui

local VERSION = "V13"
local CFG_FILE = "NGPHU_HUB_V13.cfg"

-- ========================================================
-- CONFIG
-- ========================================================
local Config = {
    ESPEnabled      = true,
    BoxEnabled      = true,
    SkeletonEnabled = true,
    LineEnabled     = true,
    ShowLevel       = true,
    ShowIsland      = true,
    ShowFOVCircle   = true,

    ESP_MaxDistance = math.huge,

    LevelFilter     = false,
    MinLevel        = 1,
    MaxLevel        = 9999,

    SilentAimEnabled = true,
    AimbotFOV        = 360,
    AimbotRange      = 2500,

    CameraLockEnabled = true,
    CameraLockMinLvl  = 650,
    CameraLockMaxLvl  = 750,
    CameraLockRange   = 5000,

    RequirePvP       = true,
    AimLockDuration  = 0.35,

    -- 🔥 ESP box VỪA nhân vật (scale 1.0 = khớp thân)
    ESP_BoxScale   = 1.0,
    -- 🔥 Lift 1.5x (đã giảm từ 2.25 về 1.5 theo yêu cầu trước)
    ESP_LiftScale  = 1.5,
    -- 🔥 Thu nhỏ box theo khoảng cách thật (min 0.15 = thu nhỏ 85% khi ở xa)
    ESP_DistanceShrink = true,
    ESP_DistanceRef    = 300,    -- studs

    -- 🔥 Camera aim 0.7x chiều cao box
    Camera_AimHeightRatio = 0.7,

    NoCooldownEnabled = false,

    ColorBox      = Color3.fromRGB(255, 60, 60),
    ColorAlly     = Color3.fromRGB(70, 255, 160),
    ColorSkeleton = Color3.fromRGB(255, 255, 255),
    ColorLine     = Color3.fromRGB(255, 255, 0),
    ColorText     = Color3.fromRGB(255, 255, 255),
    ColorFOV      = Color3.fromRGB(255, 60, 60),
    ColorPvP      = Color3.fromRGB(255, 180, 0),
    ColorNoPvP    = Color3.fromRGB(120, 120, 120),

    IslandsFolder = "Islands",
}

-- ========================================================
-- SAVE / LOAD
-- ========================================================
local function saveConfig()
    local data = {}
    for k, v in pairs(Config) do
        if (type(v) == "boolean" or type(v) == "number")
        and v ~= math.huge and v ~= -math.huge then
            table.insert(data, k .. "=" .. tostring(v))
        end
    end
    pcall(function()
        if writefile then writefile(CFG_FILE, table.concat(data, "\n")) end
    end)
end

local function loadConfig()
    local content
    pcall(function()
        if isfile and isfile(CFG_FILE) and readfile then
            content = readfile(CFG_FILE)
        end
    end)
    if not content then return end
    for line in content:gmatch("[^\n]+") do
        local k, v = line:match("^([^=]+)=(.+)$")
        if k and v then
            if v == "true" then Config[k] = true
            elseif v == "false" then Config[k] = false
            else
                local n = tonumber(v)
                if n then Config[k] = n end
            end
        end
    end
end
loadConfig()

-- ========================================================
-- ISLAND DATA
-- ========================================================
local Sea1Islands = {
    ["Pirate Starter Island"] = CFrame.new(979.8, 16.5, 1429.0),
    ["Marine Starter Island"] = CFrame.new(-2566.4, 6.9, 2045.3),
    ["Jungle"]                = CFrame.new(-1612.8, 36.9, 149.1),
    ["Pirate Village"]        = CFrame.new(-1181.3, 4.8, 3803.5),
    ["Desert"]                = CFrame.new(-1404.4, 45.5, 4775.5),
    ["Frozen Village"]        = CFrame.new(1154.7, 76.2, -1319.9),
    ["Marine Fortress"]       = CFrame.new(-5041.9, 47.2, -8076.6),
    ["Skylands"]              = CFrame.new(-4619.5, 199.1, -1941.2),
    ["Prison"]                = CFrame.new(4899.2, 22.7, 2610.5),
    ["Colosseum"]             = CFrame.new(-1417.4, 212.4, -2885.3),
    ["Magma Village"]         = CFrame.new(-5215.6, 33.2, -4473.8),
    ["Underwater City"]       = CFrame.new(6098.2, -1439.5, -1682.5),
    ["Upper Skylands"]        = CFrame.new(-4619.5, 400.0, -1941.2),
    ["Fountain City"]         = CFrame.new(5242.0, 35.2, 4045.3),
    ["Middle Town"]           = CFrame.new(-690.3, 15.1, 1582.2),
}

local Sea2Islands = {
    ["Kingdom of Rose"]= CFrame.new(-2035.8, 51.2, -6329.1),
    ["Green Zone"]     = CFrame.new(-2441.3, 63.4, -7073.2),
    ["Graveyard"]      = CFrame.new(-3187.0, 24.9, -10062.0),
    ["Snow Mountain"]  = CFrame.new(2247.7, 62.5, -7370.4),
    ["Hot and Cold"]   = CFrame.new(2800.0, 40.0, -5900.0),
    ["Cursed Ship"]    = CFrame.new(922.5, 125.3, -14191.0),
    ["Ice Castle"]     = CFrame.new(2814.2, 80.7, -9632.7),
    ["Forgotten Island"]=CFrame.new(-3086.2, 0.5, -6800.0),
}

local Sea3Islands = {
    ["Port Town"]      = CFrame.new(-275.5, 17.3, 3403.5),
    ["Hydra Island"]   = CFrame.new(5822.0, 20.0, 3708.0),
    ["Great Tree"]     = CFrame.new(2370.0, 40.0, 2810.0),
    ["Floating Turtle"]= CFrame.new(-7998.0, 50.0, 4700.0),
    ["Castle on Sea"]  = CFrame.new(6098.0, 20.0, -2225.0),
    ["Haunted Castle"] = CFrame.new(-9512.0, 60.0, 6100.0),
    ["Sea of Treats"]  = CFrame.new(-1300.0, 20.0, -12000.0),
    ["Tiki Outpost"]   = CFrame.new(1500.0, 20.0, -12000.0),
}

local AllIslands = {}
for name, cf in pairs(Sea1Islands) do AllIslands[name] = cf end
for name, cf in pairs(Sea2Islands) do AllIslands[name] = cf end
for name, cf in pairs(Sea3Islands) do AllIslands[name] = cf end

local SeaRemotes = {
    ["🚢 Đi Sea 1 (Main)"]      = "TravelMain",
    ["🚢 Đi Sea 2 (Dressrosa)"] = "TravelDressrosa",
    ["🚢 Đi Sea 3 (Zou)"]       = "TravelZou",
}

-- ========================================================
-- OVERLAY ESP
-- ========================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NGPHUHUB_Overlay"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local ESPContainer = Instance.new("Frame")
ESPContainer.Size = UDim2.new(1, 0, 1, 0)
ESPContainer.BackgroundTransparency = 1
ESPContainer.Parent = ScreenGui

local fovCircle = Instance.new("Frame")
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
fovCircle.BackgroundTransparency = 1
fovCircle.ZIndex = 1
fovCircle.Parent = ESPContainer
Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(0.5, 0)
local fovStroke = Instance.new("UIStroke", fovCircle)
fovStroke.Color = Config.ColorFOV
fovStroke.Thickness = 2
fovStroke.Transparency = 0.25

local function updateFOVCircle()
    if not Config.ShowFOVCircle then
        fovCircle.Visible = false
        return
    end
    local vp = Camera.ViewportSize
    local minDim = math.min(vp.X, vp.Y)
    local radius = (Config.AimbotFOV / 360) * (minDim * 0.75)
    fovCircle.Size = UDim2.new(0, radius * 2, 0, radius * 2)
    fovCircle.Visible = true
end

-- ========================================================
-- HELPERS
-- ========================================================
local function getRoot(player)
    local char = player.Character
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("UpperTorso")
        or char:FindFirstChild("Torso")
end

local function getAimPoint(player)
    local char = player.Character
    if not char then return nil end
    local parts = { "UpperTorso", "Torso", "HumanoidRootPart", "LowerTorso", "Head" }
    for _, n in ipairs(parts) do
        local p = char:FindFirstChild(n)
        if p and p:IsA("BasePart") then return p.Position end
    end
    return nil
end

local function parseLevelNumber(val)
    if type(val) == "number" then
        if val > 0 then return val end
        return nil
    end
    if type(val) == "string" then
        local digits = val:match("%d+")
        if digits then
            local n = tonumber(digits)
            if n and n > 0 then return n end
        end
    end
    return nil
end

local function isLevelName(name)
    local n = tostring(name):lower()
    return n:find("level") or n:find("lvl") or n:find("nivel")
        or n:find("nível") or n:find("cấp") or n:find("lv")
end

local function getLevel(player)
    for _, child in ipairs(player:GetChildren()) do
        if child:IsA("Folder") then
            for _, v in ipairs(child:GetChildren()) do
                if v:IsA("ValueBase") and isLevelName(v.Name) then
                    local num = parseLevelNumber(v.Value)
                    if num then return num end
                end
            end
        elseif child:IsA("ValueBase") and isLevelName(child.Name) then
            local num = parseLevelNumber(child.Value)
            if num then return num end
        end
    end
    for _, d in ipairs(player:GetDescendants()) do
        if d:IsA("ValueBase") and isLevelName(d.Name) then
            local num = parseLevelNumber(d.Value)
            if num then return num end
        end
    end
    for _, attr in ipairs({"Level","level","Lv","lvl","Nivel","Nível","nivel","NIVEL"}) do
        local num = parseLevelNumber(player:GetAttribute(attr))
        if num then return num end
    end
    local char = player.Character
    if char then
        for _, attr in ipairs({"Level","level","Lv","lvl","Nivel","Nível"}) do
            local num = parseLevelNumber(char:GetAttribute(attr))
            if num then return num end
        end
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("ValueBase") and isLevelName(d.Name) then
                local num = parseLevelNumber(d.Value)
                if num then return num end
            elseif d:IsA("TextLabel") then
                local txt = tostring(d.Text)
                if isLevelName(txt) or txt:lower():find("lv") then
                    local num = parseLevelNumber(txt)
                    if num then return num end
                end
            end
        end
    end
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextLabel") then
                local txt = tostring(d.Text)
                if txt:lower():find("lv") or isLevelName(txt) then
                    local num = parseLevelNumber(txt)
                    if num then return num end
                end
            end
        end
    end
    return 0
end

-- ========================================================
-- 🔥 PVP CHECK KỸ (QUÉT NHIỀU NGUỒN + GHI TRẠNG THÁI)
-- ========================================================
local PVP_ATTR_NAMES = {
    "PvP","pvp","PVP","InPvP","InPvp","PvPEnabled","pvpEnabled","Pvp",
    "PVPEnabled","PvpEnabled","PVP_ON","pvp_on","PvPMode","pvpMode",
    "pvp_status","PvPStatus","CombatPvP","combatPvp"
}

local pvpCache = {}
local pvpStatusText = {}

local function scanPvPValues(root)
    if not root then return nil end
    local ok, result = pcall(function()
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("ValueBase") then
                local n = tostring(d.Name):lower()
                if n:find("pvp") then
                    if d:IsA("BoolValue") then
                        return d.Value
                    elseif d:IsA("StringValue") then
                        local s = tostring(d.Value):lower()
                        if s == "true" or s == "on" or s == "bật"
                        or s == "enabled" or s == "1" then
                            return true
                        end
                        if s == "false" or s == "off" or s == "tắt"
                        or s == "disabled" or s == "0" then
                            return false
                        end
                    elseif d:IsA("NumberValue") or d:IsA("IntValue") then
                        return d.Value > 0
                    end
                end
            elseif d:IsA("TextLabel") then
                local txt = tostring(d.Text):lower()
                if txt:find("pvp") then
                    if txt:find("on") or txt:find("bật") or txt:find("true") then return true end
                    if txt:find("off") or txt:find("tắt") or txt:find("false") then return false end
                end
            elseif d:IsA("StringValue") then
                -- cũng check "combat" có thể là trạng thái PvP
                local n = tostring(d.Name):lower()
                if n == "combat" or n:find("combat") then
                    local s = tostring(d.Value):lower()
                    if s == "true" or s == "on" then return true end
                end
            end
        end
        return nil
    end)
    if ok then return result end
    return nil
end

local function detectPvPDetailed(player)
    if not player then return false, "N/A" end

    -- 1. Attributes player
    for _, attr in ipairs(PVP_ATTR_NAMES) do
        local v = player:GetAttribute(attr)
        if type(v) == "boolean" then
            return v, "attr:" .. attr
        end
    end

    -- 2. Attributes character
    local char = player.Character
    if char then
        for _, attr in ipairs(PVP_ATTR_NAMES) do
            local v = char:GetAttribute(attr)
            if type(v) == "boolean" then
                return v, "charAttr:" .. attr
            end
        end
    end

    -- 3. ValueBase trong player
    local v = scanPvPValues(player)
    if v ~= nil then
        return v, "value:player"
    end

    -- 4. ValueBase trong character
    if char then
        v = scanPvPValues(char)
        if v ~= nil then
            return v, "value:char"
        end
    end

    -- 5. PlayerGui (nút PvP toggle)
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then
        v = scanPvPValues(pg)
        if v ~= nil then
            return v, "value:gui"
        end
    end

    return false, "unknown"
end

local function isPlayerInPvP(player)
    if not Config.RequirePvP then return true end
    if not player then return false end
    local now = os.clock()
    local c = pvpCache[player]
    if c and (now - c.time) < 0.4 then
        return c.value
    end

    local value, source = detectPvPDetailed(player)
    pvpCache[player] = { value = value, time = now, source = source }
    pvpStatusText[player] = source
    return value
end

Players.PlayerRemoving:Connect(function(p)
    pvpCache[p] = nil
    pvpStatusText[p] = nil
end)

-- ========================================================
-- TÊN ĐẢO
-- ========================================================
local ISLAND_FOLDERS = {"Islands", "Map", "World", "Regions", "Locations"}

local function getIslandNameByFolder(pos)
    for _, folderName in ipairs(ISLAND_FOLDERS) do
        local folder = Workspace:FindFirstChild(folderName)
        if folder then
            for _, island in ipairs(folder:GetChildren()) do
                local ok, name = pcall(function()
                    if island:IsA("BasePart") then
                        local lp = island.CFrame:PointToObjectSpace(pos)
                        local half = island.Size / 2
                        if math.abs(lp.X) <= half.X + 30
                        and math.abs(lp.Y) <= half.Y + 40
                        and math.abs(lp.Z) <= half.Z + 30 then
                            return island.Name
                        end
                    elseif island:IsA("Model") then
                        local cf, size = island:GetBoundingBox()
                        local lp = cf:PointToObjectSpace(pos)
                        local half = size / 2
                        if math.abs(lp.X) <= half.X + 30
                        and math.abs(lp.Y) <= half.Y + 40
                        and math.abs(lp.Z) <= half.Z + 30 then
                            return island.Name
                        end
                    end
                end)
                if ok and name then return name end
            end
        end
    end
    return nil
end

local function getIslandNameByDistance(pos)
    local bestName, bestDist = nil, math.huge
    for name, cf in pairs(AllIslands) do
        local d = (pos - cf.Position).Magnitude
        if d < bestDist and d < 400 then
            bestName, bestDist = name, d
        end
    end
    return bestName
end

local function getIslandName(player)
    if not Config.ShowIsland then return "" end
    local root = getRoot(player)
    if not root then return "" end
    local pos = root.Position
    local name = getIslandNameByFolder(pos)
    if name then return name end
    name = getIslandNameByDistance(pos)
    if name then return name end
    return ""
end

-- ========================================================
-- ESP BOX (VỪA NHÂN VẬT + THU NHỎ THEO KHOẢNG CÁCH THẬT)
-- ========================================================
local function getBodyCorners(char)
    local parts = {}
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") and d.Transparency < 1 then
            local parent = d.Parent
            local inTool = false
            while parent and parent ~= char do
                if parent:IsA("Tool") then inTool = true; break end
                parent = parent.Parent
            end
            if not inTool then
                table.insert(parts, d)
            end
        end
    end

    if #parts == 0 then
        local root = char:FindFirstChild("HumanoidRootPart")
        if root then
            return {
                root.Position + Vector3.new(-1, 3, -1),
                root.Position + Vector3.new( 1, 3, -1),
                root.Position + Vector3.new(-1, 3,  1),
                root.Position + Vector3.new( 1, 3,  1),
                root.Position + Vector3.new(-1,-3, -1),
                root.Position + Vector3.new( 1,-3, -1),
                root.Position + Vector3.new(-1,-3,  1),
                root.Position + Vector3.new( 1,-3,  1),
            }
        end
        return nil
    end

    local minV = Vector3.new(math.huge, math.huge, math.huge)
    local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)

    for _, p in ipairs(parts) do
        local cf, sz = p.CFrame, p.Size
        local h = sz / 2
        for _, sx in ipairs({-1, 1}) do
            for _, sy in ipairs({-1, 1}) do
                for _, sz2 in ipairs({-1, 1}) do
                    local corner = cf * Vector3.new(sx * h.X, sy * h.Y, sz2 * h.Z)
                    minV = Vector3.new(math.min(minV.X, corner.X), math.min(minV.Y, corner.Y), math.min(minV.Z, corner.Z))
                    maxV = Vector3.new(math.max(maxV.X, corner.X), math.max(maxV.Y, corner.Y), math.max(maxV.Z, corner.Z))
                end
            end
        end
    end

    return {
        Vector3.new(minV.X, minV.Y, minV.Z),
        Vector3.new(maxV.X, minV.Y, minV.Z),
        Vector3.new(minV.X, maxV.Y, minV.Z),
        Vector3.new(maxV.X, maxV.Y, minV.Z),
        Vector3.new(minV.X, minV.Y, maxV.Z),
        Vector3.new(maxV.X, minV.Y, maxV.Z),
        Vector3.new(minV.X, maxV.Y, maxV.Z),
        Vector3.new(maxV.X, maxV.Y, maxV.Z),
    }
end

local function projectBodyBox(char)
    local corners = getBodyCorners(char)
    if not corners then return nil end

    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    local anyFront = false

    for _, c in ipairs(corners) do
        local sp, on = Camera:WorldToViewportPoint(c)
        if sp.Z > 0 then
            anyFront = true
            if sp.X < minX then minX = sp.X end
            if sp.Y < minY then minY = sp.Y end
            if sp.X > maxX then maxX = sp.X end
            if sp.Y > maxY then maxY = sp.Y end
        end
    end

    if not anyFront then return nil end

    local rawW = maxX - minX
    local rawH = maxY - minY
    local cx = (minX + maxX) / 2
    local cy = (minY + maxY) / 2

    -- 🔥 Scale 1.0 (vừa nhân vật, không phóng to)
    local newW = rawW * Config.ESP_BoxScale
    local newH = rawH * Config.ESP_BoxScale
    minX = cx - newW / 2
    maxX = cx + newW / 2
    minY = cy - newH / 2
    maxY = cy + newH / 2

    -- Lift lên 1.5x chiều cao (chỉnh theo yêu cầu trước)
    local lift = rawH * Config.ESP_LiftScale
    minY = minY - lift
    maxY = maxY - lift

    if maxX - minX < 2 or maxY - minY < 2 then return nil end
    return minX, minY, maxX, maxY
end

-- Tâm box ESP (cho silent aim)
local function getESPCenter(player)
    local char = player.Character
    if not char then return nil end
    local minX, minY, maxX, maxY = projectBodyBox(char)
    if not minX then return nil end
    local boxCX = (minX + maxX) / 2
    local boxCY = (minY + maxY) / 2
    local ray = Camera:ViewportPointToRay(boxCX, boxCY)
    local basePt = getAimPoint(player)
    if not basePt then return nil end
    local aimDepth = (basePt - Camera.CFrame.Position).Magnitude
    return ray.Origin + ray.Direction * aimDepth
end

-- 🔥 Camera aim hạ 0.7x chiều cao box
local function getESPCameraAimPoint(player)
    local char = player.Character
    if not char then return nil end
    local minX, minY, maxX, maxY = projectBodyBox(char)
    if not minX then return nil end
    local boxCX = (minX + maxX) / 2
    local boxH = maxY - minY
    local boxCY = minY + boxH * Config.Camera_AimHeightRatio
    local ray = Camera:ViewportPointToRay(boxCX, boxCY)
    local basePt = getAimPoint(player)
    if not basePt then return nil end
    local aimDepth = (basePt - Camera.CFrame.Position).Magnitude
    return ray.Origin + ray.Direction * aimDepth
end

-- ========================================================
-- SKELETON
-- ========================================================
local function getSkeletonPairs(char)
    local list = {}
    local function add(a, b)
        local pa = char:FindFirstChild(a)
        local pb = char:FindFirstChild(b)
        if pa and pb and pa:IsA("BasePart") and pb:IsA("BasePart") then
            table.insert(list, { pa, pb })
        end
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.RigType == Enum.HumanoidRigType.R6 then
        add("Head", "Torso")
        add("Torso", "Left Arm"); add("Torso", "Right Arm")
        add("Torso", "Left Leg"); add("Torso", "Right Leg")
        add("Left Arm", "Left Leg"); add("Right Arm", "Right Leg")
    else
        add("Head", "UpperTorso"); add("UpperTorso", "LowerTorso")
        add("UpperTorso", "LeftUpperArm"); add("LeftUpperArm", "LeftLowerArm"); add("LeftLowerArm", "LeftHand")
        add("UpperTorso", "RightUpperArm"); add("RightUpperArm", "RightLowerArm"); add("RightLowerArm", "RightHand")
        add("LowerTorso", "LeftUpperLeg"); add("LeftUpperLeg", "LeftLowerLeg"); add("LeftLowerLeg", "LeftFoot")
        add("LowerTorso", "RightUpperLeg"); add("RightUpperLeg", "RightLowerLeg"); add("RightLowerLeg", "RightFoot")
    end
    return list
end

local function drawLine(parent, p1, p2, color, thickness)
    local dir = p2 - p1
    local len = dir.Magnitude
    if len < 1 then return end
    local angle = math.deg(math.atan2(dir.Y, dir.X))
    local mid = (p1 + p2) / 2
    local line = Instance.new("Frame")
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.Size = UDim2.fromOffset(len, thickness or 1.5)
    line.Position = UDim2.fromOffset(mid.X, mid.Y)
    line.BackgroundColor3 = color
    line.BorderSizePixel = 0
    line.Rotation = angle
    line.ZIndex = 4
    line.Parent = parent
end

local function isInFOV(targetPos)
    if Config.AimbotFOV >= 360 then return true end
    local camCF = Camera.CFrame
    local dir = targetPos - camCF.Position
    if dir.Magnitude < 0.01 then return true end
    dir = dir.Unit
    local dot = math.clamp(camCF.LookVector:Dot(dir), -1, 1)
    local angleDeg = math.deg(math.acos(dot))
    return angleDeg <= Config.AimbotFOV / 2
end

-- ========================================================
-- ESP OBJECTS
-- ========================================================
local ESPObjects = {}

local function createESP(player)
    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    box.ZIndex = 5
    box.Parent = ESPContainer

    local stroke = Instance.new("UIStroke", box)
    stroke.Color = Config.ColorBox
    stroke.Thickness = 1.8
    stroke.Transparency = 0.1

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.TextColor3 = Config.ColorText
    nameLbl.TextSize = 13
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextStrokeTransparency = 0.3
    nameLbl.TextXAlignment = Enum.TextXAlignment.Center
    nameLbl.ZIndex = 6
    nameLbl.Parent = box

    local infoLbl = Instance.new("TextLabel")
    infoLbl.BackgroundTransparency = 1
    infoLbl.TextColor3 = Color3.fromRGB(255, 220, 120)
    infoLbl.TextSize = 11
    infoLbl.Font = Enum.Font.GothamBold
    infoLbl.TextStrokeTransparency = 0.3
    infoLbl.TextXAlignment = Enum.TextXAlignment.Center
    infoLbl.ZIndex = 6
    infoLbl.Parent = box

    local healthBg = Instance.new("Frame")
    healthBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    healthBg.BorderSizePixel = 0
    healthBg.ZIndex = 5
    healthBg.Parent = box

    local healthBar = Instance.new("Frame")
    healthBar.BackgroundColor3 = Config.ColorAlly
    healthBar.BorderSizePixel = 0
    healthBar.ZIndex = 6
    healthBar.Parent = box

    local skeleton = Instance.new("Frame")
    skeleton.Size = UDim2.new(1, 0, 1, 0)
    skeleton.BackgroundTransparency = 1
    skeleton.ZIndex = 4
    skeleton.Parent = ESPContainer

    local lineC = Instance.new("Frame")
    lineC.Size = UDim2.new(1, 0, 1, 0)
    lineC.BackgroundTransparency = 1
    lineC.ZIndex = 3
    lineC.Parent = ESPContainer

    ESPObjects[player] = {
        box = box, stroke = stroke, nameLbl = nameLbl, infoLbl = infoLbl,
        healthBg = healthBg, healthBar = healthBar,
        skeleton = skeleton, lineC = lineC,
    }
end

local function removeESP(player)
    local o = ESPObjects[player]
    if o then
        o.box:Destroy(); o.skeleton:Destroy(); o.lineC:Destroy()
    end
    ESPObjects[player] = nil
end

-- ========================================================
-- RENDER LOOP ESP
-- ========================================================
RunService.RenderStepped:Connect(function()
    updateFOVCircle()
    local vp = Camera.ViewportSize
    local cx, cy = vp.X / 2, vp.Y / 2
    local myRoot = getRoot(LocalPlayer)
    local myPos = myRoot and myRoot.Position
    local camPos = Camera.CFrame.Position

    for _, player in ipairs(Players:GetPlayers()) do
        local obj = ESPObjects[player]
        if player == LocalPlayer or not Config.ESPEnabled then
            if obj then
                obj.box.Visible = false
                obj.skeleton.Visible = false
                for _, c in ipairs(obj.lineC:GetChildren()) do
                    if c:IsA("Frame") then c:Destroy() end
                end
            end
            continue
        end

        local char = player.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        local lvl  = getLevel(player)
        local inPvP = isPlayerInPvP(player)
        local pvpSrc = pvpStatusText[player] or "?"

        local visible = char ~= nil and hum ~= nil and hum.Health > 0
        if visible and Config.LevelFilter then
            if lvl < Config.MinLevel or lvl > Config.MaxLevel then
                visible = false
            end
        end

        if visible and Config.ESP_MaxDistance < math.huge and myPos then
            local root = getRoot(player)
            if root and (root.Position - myPos).Magnitude > Config.ESP_MaxDistance then
                visible = false
            end
        end

        if not visible then
            if obj then
                obj.box.Visible = false
                obj.skeleton.Visible = false
                for _, c in ipairs(obj.lineC:GetChildren()) do
                    if c:IsA("Frame") then c:Destroy() end
                end
            end
            continue
        end

        if not obj then
            createESP(player)
            obj = ESPObjects[player]
        end

        local minX, minY, maxX, maxY = projectBodyBox(char)
        if minX and Config.BoxEnabled then
            local w, h = maxX - minX, maxY - minY
            local boxCX, boxCY = (minX + maxX) / 2, (minY + maxY) / 2

            -- 🔥 Thu nhỏ box theo khoảng cách thật (đảo xa = nhỏ)
            local finalW, finalH, finalX, finalY = w, h, minX, minY
            if Config.ESP_DistanceShrink then
                local root = getRoot(player)
                if root then
                    local dist = (root.Position - camPos).Magnitude
                    local ratio = Config.ESP_DistanceRef / math.max(dist, 1)
                    ratio = math.clamp(ratio, 0.15, 1.0)
                    finalW = w * ratio
                    finalH = h * ratio
                    finalX = boxCX - finalW / 2
                    finalY = boxCY - finalH / 2
                end
            end

            obj.box.Visible = true
            obj.box.Position = UDim2.fromOffset(finalX, finalY)
            obj.box.Size = UDim2.fromOffset(finalW, finalH)

            obj.nameLbl.Position = UDim2.new(0, -50, 0, -20)
            obj.nameLbl.Size = UDim2.new(0, finalW + 100, 0, 16)
            obj.nameLbl.Text = player.Name

            -- 🔥 Format info: Lv | Đảo | [PvP] / [NoPvP]
            local parts = {}
            if Config.ShowLevel then table.insert(parts, "Lv." .. tostring(lvl)) end
            local islandText = Config.ShowIsland and getIslandName(player) or ""
            if islandText ~= "" then table.insert(parts, islandText) end
            table.insert(parts, inPvP and "[PvP]" or "[NoPvP]")
            local info = table.concat(parts, " | ")

            obj.infoLbl.Position = UDim2.new(0, -60, 0, finalH + 2)
            obj.infoLbl.Size = UDim2.new(0, finalW + 120, 0, 14)
            obj.infoLbl.Text = info
            obj.infoLbl.TextColor3 = inPvP and Config.ColorPvP or Config.ColorNoPvP

            local hp = hum.Health / math.max(hum.MaxHealth, 1)
            obj.healthBg.Visible = true
            obj.healthBg.Position = UDim2.new(0, 0, 1, 2)
            obj.healthBg.Size = UDim2.new(1, 0, 0, 4)
            obj.healthBar.Visible = true
            obj.healthBar.Position = UDim2.new(0, 0, 1, 2)
            obj.healthBar.Size = UDim2.new(hp, 0, 0, 4)
            obj.healthBar.BackgroundColor3 = hp > 0.5 and Config.ColorAlly or Config.ColorBox
            obj.stroke.Color = inPvP and Config.ColorPvP or Config.ColorBox
        else
            obj.box.Visible = false
        end

        for _, c in ipairs(obj.skeleton:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        if Config.SkeletonEnabled then
            obj.skeleton.Visible = true
            for _, pair in ipairs(getSkeletonPairs(char)) do
                local p1, on1 = Camera:WorldToViewportPoint(pair[1].Position)
                local p2, on2 = Camera:WorldToViewportPoint(pair[2].Position)
                if p1.Z > 0 and p2.Z > 0 then
                    drawLine(obj.skeleton, Vector2.new(p1.X, p1.Y), Vector2.new(p2.X, p2.Y),
                        Config.ColorSkeleton, 1.5)
                end
            end
        else
            obj.skeleton.Visible = false
        end

        for _, c in ipairs(obj.lineC:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        if Config.LineEnabled then
            local head = char:FindFirstChild("Head") or getRoot(player)
            if head then
                local sp = Camera:WorldToViewportPoint(head.Position)
                if sp.Z > 0 and isInFOV(head.Position) then
                    drawLine(obj.lineC, Vector2.new(cx, cy), Vector2.new(sp.X, sp.Y),
                        Config.ColorLine, 1.2)
                end
            end
        end
    end
end)

Players.PlayerRemoving:Connect(removeESP)

-- ========================================================
-- AIMBOT (CHỈ SILENT AIM, KHÔNG CÒN 360 AUTO)
-- ========================================================
local aimLockTarget = nil
local aimLockUntil  = 0

local function findBestTarget()
    local best, bestDist = nil, math.huge
    local myRoot = getRoot(LocalPlayer)
    local camPos = Camera.CFrame.Position
    local vp = Camera.ViewportSize

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local aimPt = getESPCenter(p) or getAimPoint(p)
            if hum and hum.Health > 0 and aimPt then
                local passFilter = true
                local lvl = getLevel(p)
                if Config.LevelFilter then
                    passFilter = (lvl >= Config.MinLevel and lvl <= Config.MaxLevel)
                end
                if passFilter and Config.RequirePvP then
                    passFilter = isPlayerInPvP(p)
                end
                if passFilter then
                    local myPos = myRoot and myRoot.Position or camPos
                    local dist = (aimPt - myPos).Magnitude
                    if dist <= Config.AimbotRange and isInFOV(aimPt) then
                        local sp = Camera:WorldToViewportPoint(aimPt)
                        local screenDist = math.sqrt(
                            (sp.X - vp.X/2)^2 + (sp.Y - vp.Y/2)^2
                        )
                        if screenDist < bestDist then
                            best, bestDist = p, screenDist
                        end
                    end
                end
            end
        end
    end
    return best
end

local function snapAimToTarget(target, lock)
    if not target then return nil end
    local myRoot = getRoot(LocalPlayer)
    local aimPt = getESPCenter(target) or getAimPoint(target)
    if not myRoot or not aimPt then return nil end

    local savedCam = Camera.CFrame
    local flatPos = Vector3.new(aimPt.X, myRoot.Position.Y, aimPt.Z)
    myRoot.CFrame = CFrame.lookAt(myRoot.Position, flatPos)
    Camera.CFrame = savedCam

    if lock then
        aimLockTarget = target
        aimLockUntil  = os.clock() + Config.AimLockDuration
    end
    return aimPt
end

local function silentAimFire()
    if not Config.SilentAimEnabled then return end
    local target = findBestTarget()
    if not target then
        print("[NGPHU HUB] Không có target trong FOV/PvP")
        return
    end
    local aimPt = snapAimToTarget(target, true)
    if aimPt then
        print(string.format("[NGPHU HUB ✅ AIM] %s | Lv.%d | %s | %s | %.1f studs",
            target.Name, getLevel(target), getIslandName(target),
            isPlayerInPvP(target) and "PVP" or "NoPvP",
            (aimPt - getRoot(LocalPlayer).Position).Magnitude))
    end
end

-- Aim Lock (giữ hướng 0.35s sau khi bấm chiêu)
RunService.Heartbeat:Connect(function()
    if os.clock() < aimLockUntil and aimLockTarget then
        local char = aimLockTarget.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 and (not Config.RequirePvP or isPlayerInPvP(aimLockTarget)) then
            snapAimToTarget(aimLockTarget, false)
        else
            aimLockTarget = nil
        end
    end
end)

-- ========================================================
-- CAMERA LOCK 650-750
-- ========================================================
local function findClosestTargetForCamera()
    local best, bestDist = nil, math.huge
    local myRoot = getRoot(LocalPlayer)
    if not myRoot then return nil end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local aimPt = getESPCenter(p) or getAimPoint(p)
            if hum and hum.Health > 0 and aimPt then
                local lvl = getLevel(p)
                if lvl >= Config.CameraLockMinLvl and lvl <= Config.CameraLockMaxLvl then
                    if not Config.RequirePvP or isPlayerInPvP(p) then
                        local dist = (aimPt - myRoot.Position).Magnitude
                        if dist <= Config.CameraLockRange and isInFOV(aimPt) and dist < bestDist then
                            best, bestDist = p, dist
                        end
                    end
                end
            end
        end
    end
    return best
end

RunService.RenderStepped:Connect(function()
    if not Config.CameraLockEnabled then return end
    if not LocalPlayer.Character then return end
    local target = findClosestTargetForCamera()
    if not target then return end
    local aimPt = getESPCameraAimPoint(target) or getAimPoint(target)
    if not aimPt then return end
    local camPos = Camera.CFrame.Position
    local lookAt = CFrame.lookAt(camPos, aimPt)
    Camera.CFrame = Camera.CFrame:Lerp(lookAt, 0.25)
end)

-- ========================================================
-- HOOK __namecall
-- ========================================================
pcall(function()
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        if Config.SilentAimEnabled then
            local method = getnamecallmethod()
            if method == "FireServer" or method == "InvokeServer" or method == "Activate" then
                local ok, name = pcall(function() return self.Name end)
                if ok and name then
                    local lower = tostring(name):lower()
                    if method == "Activate"
                    or lower == "comme_"
                    or lower == "commf_"
                    or lower:find("skill")
                    or lower:find("attack")
                    or lower:find("weapon")
                    or lower:find("fruit") then
                        local target = findBestTarget()
                        if target then snapAimToTarget(target, true) end
                    end
                end
            end
        end
        return oldNamecall(self, ...)
    end)
end)

-- ========================================================
-- CLICK BẤT CỨ ĐÂU
-- ========================================================
local function isPointInOurGui(x, y)
    if not MenuGui then return false end
    local ok, objs = pcall(function()
        return UserInputService:GetGuiObjectsAtPosition(x, y)
    end)
    if not ok or not objs then return false end
    for _, obj in ipairs(objs) do
        if obj:IsDescendantOf(MenuGui) then return true end
    end
    return false
end

UserInputService.InputBegan:Connect(function(input, gp)
    local isClick = (input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1)
    if isClick then
        local pos = input.Position
        if not isPointInOurGui(pos.X, pos.Y) then
            if Config.SilentAimEnabled then
                local target = findBestTarget()
                if target then snapAimToTarget(target, true) end
            end
        end
    end
    if input.KeyCode == Enum.KeyCode.E
    or input.KeyCode == Enum.KeyCode.Z
    or input.KeyCode == Enum.KeyCode.X
    or input.KeyCode == Enum.KeyCode.C
    or input.KeyCode == Enum.KeyCode.V
    or input.KeyCode == Enum.KeyCode.F then
        if Config.SilentAimEnabled then silentAimFire() end
    end
end)

local function hookToolAim(tool)
    if not tool:IsA("Tool") then return end
    if not tool:GetAttribute("NGPHU_AimTool") then
        tool:SetAttribute("NGPHU_AimTool", true)
        tool.Activated:Connect(function()
            if Config.SilentAimEnabled then
                local target = findBestTarget()
                if target then snapAimToTarget(target, true) end
            end
        end)
    end
end

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    for _, c in ipairs(char:GetChildren()) do
        if c:IsA("Tool") then hookToolAim(c) end
    end
    char.ChildAdded:Connect(function(c)
        if c:IsA("Tool") then hookToolAim(c) end
    end)
end)

if LocalPlayer.Character then
    for _, c in ipairs(LocalPlayer.Character:GetChildren()) do
        if c:IsA("Tool") then hookToolAim(c) end
    end
    LocalPlayer.Character.ChildAdded:Connect(function(c)
        if c:IsA("Tool") then hookToolAim(c) end
    end)
end

-- ========================================================
-- HOOK GUI BUTTONS (chỉ ấn mới kích hoạt, không nhận vuốt/kéo)
-- ========================================================
local function hookOne(d)
    if d:IsA("GuiButton") and not d:GetAttribute("NGPHU_AimHook") then
        if MenuGui and d:IsDescendantOf(MenuGui) then return end
        d:SetAttribute("NGPHU_AimHook", true)
        d.MouseButton1Down:Connect(function()
            if Config.SilentAimEnabled then
                local target = findBestTarget()
                if target then snapAimToTarget(target, true) end
            end
        end)
        d.Activated:Connect(function()
            if Config.SilentAimEnabled then
                local target = findBestTarget()
                if target then snapAimToTarget(target, true) end
            end
        end)
    end
end

local function hookGuiButtons()
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do hookOne(d) end
        pg.DescendantAdded:Connect(hookOne)
    end
end

-- ========================================================
-- NO COOLDOWN
-- ========================================================
local noCooldownConns = {}
local function clearNoCooldown()
    for _, conn in ipairs(noCooldownConns) do
        pcall(function() conn:Disconnect() end)
    end
    noCooldownConns = {}
end

local function applyNoCooldownToTool(tool)
    if not tool:IsA("Tool") then return end
    pcall(function()
        local cd = tool:FindFirstChild("Cooldown")
        if cd and cd:IsA("NumberValue") then cd.Value = 0 end
    end)
    if not tool:GetAttribute("NGPHU_NoCD") then
        tool:SetAttribute("NGPHU_NoCD", true)
        local conn = tool.Activated:Connect(function()
            if not Config.NoCooldownEnabled then return end
            local char = LocalPlayer.Character
            if not char then return end
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("ValueBase") and (d.Name:lower():find("cooldown") or d.Name:lower():find("cd")) then
                    pcall(function() d.Value = 0 end)
                end
            end
            local cd = tool:FindFirstChild("Cooldown")
            if cd and cd:IsA("NumberValue") then
                pcall(function() cd.Value = 0 end)
            end
        end)
        table.insert(noCooldownConns, conn)
    end
end

local function hookAllTools()
    local char = LocalPlayer.Character
    if char then
        for _, tool in ipairs(char:GetChildren()) do
            applyNoCooldownToTool(tool)
            hookToolAim(tool)
        end
        local conn = char.ChildAdded:Connect(function(child)
            if child:IsA("Tool") then
                applyNoCooldownToTool(child)
                hookToolAim(child)
            end
        end)
        table.insert(noCooldownConns, conn)
    end
end

task.spawn(function()
    while true do
        task.wait(1)
        if Config.NoCooldownEnabled then
            local char = LocalPlayer.Character
            if char then
                for _, tool in ipairs(char:GetChildren()) do
                    if tool:IsA("Tool") then
                        local cd = tool:FindFirstChild("Cooldown")
                        if cd and cd:IsA("NumberValue") then
                            pcall(function() cd.Value = 0 end)
                        end
                    end
                end
                for _, d in ipairs(char:GetDescendants()) do
                    if d:IsA("ValueBase") and (d.Name:lower():find("cooldown") or d.Name:lower():find("cd")) then
                        pcall(function() d.Value = 0 end)
                    end
                end
            end
        end
    end
end)

hookAllTools()

-- ========================================================
-- TELEPORT
-- ========================================================
local function teleportCF(cf)
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum  = char:FindFirstChildOfClass("Humanoid")
    if not root then return end

    local targetCF = CFrame.new(cf.Position + Vector3.new(0, 5, 0))

    pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
    pcall(function() root.Velocity = Vector3.zero end)
    root.CFrame = targetCF
    if hum then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end)
    end

    task.delay(0.1, function()
        local c = LocalPlayer.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r then
            pcall(function() r.AssemblyLinearVelocity = Vector3.zero end)
            pcall(function() r.Velocity = Vector3.zero end)
            r.CFrame = targetCF
        end
    end)
end

local function invokeSea(remoteName)
    pcall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local commF = remotes and remotes:FindFirstChild("CommF_")
        if commF then
            commF:InvokeServer(remoteName)
        else
            ReplicatedStorage.Remotes.CommF_:InvokeServer(remoteName)
        end
    end)
end

-- ========================================================
-- GUI MENU CHÍNH
-- ========================================================
MenuGui = Instance.new("ScreenGui")
MenuGui.Name = "NGPHU_HUB_Menu_" .. VERSION
MenuGui.ResetOnSpawn = false
MenuGui.IgnoreGuiInset = false
MenuGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
MenuGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local OpenBtn = Instance.new("TextButton")
OpenBtn.Size = UDim2.new(0, 52, 0, 52)
OpenBtn.Position = UDim2.new(0, 16, 0, 160)
OpenBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
OpenBtn.Text = "🛠️"
OpenBtn.TextColor3 = Color3.fromRGB(255, 70, 70)
OpenBtn.TextSize = 22
OpenBtn.Font = Enum.Font.GothamBold
OpenBtn.AutoButtonColor = false
OpenBtn.Active = true
OpenBtn.Parent = MenuGui
Instance.new("UICorner", OpenBtn).CornerRadius = UDim.new(1, 0)
local OpenStroke = Instance.new("UIStroke", OpenBtn)
OpenStroke.Color = Color3.fromRGB(255, 50, 50)
OpenStroke.Thickness = 2

local CamLockBtn = Instance.new("TextButton")
CamLockBtn.Size = UDim2.new(0, 62, 0, 62)
CamLockBtn.Position = UDim2.new(0, 80, 0, 160)
CamLockBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 100)
CamLockBtn.Text = "📷\nLOCK"
CamLockBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CamLockBtn.TextSize = 13
CamLockBtn.Font = Enum.Font.GothamBold
CamLockBtn.AutoButtonColor = false
CamLockBtn.Active = true
CamLockBtn.Parent = MenuGui
Instance.new("UICorner", CamLockBtn).CornerRadius = UDim.new(1, 0)
local CamLockStroke = Instance.new("UIStroke", CamLockBtn)
CamLockStroke.Color = Color3.fromRGB(255, 255, 255)
CamLockStroke.Thickness = 2

local function updateCamLockBtn()
    if Config.CameraLockEnabled then
        CamLockBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 100)
        CamLockBtn.Text = "📷\nLOCK"
        CamLockStroke.Color = Color3.fromRGB(255, 255, 255)
    else
        CamLockBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
        CamLockBtn.Text = "📷\nOFF"
        CamLockStroke.Color = Color3.fromRGB(120, 120, 120)
    end
end
updateCamLockBtn()

-- 🔥 Nút hotkey CHỈ kích hoạt khi ẤN (không kích hoạt khi vuốt/kéo)
local function setupTapButton(btn, onTap)
    local downPos = nil
    local movedFar = false

    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            downPos = input.Position
            movedFar = false
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not downPos then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            local d = (input.Position - downPos).Magnitude
            if d > 10 then
                movedFar = true
            end
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if not downPos then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            local wasTap = not movedFar
            downPos = nil
            movedFar = false
            if wasTap then
                onTap()
            end
        end
    end)
end

setupTapButton(CamLockBtn, function()
    Config.CameraLockEnabled = not Config.CameraLockEnabled
    updateCamLockBtn()
    saveConfig()
    print("[NGPHU HUB] CameraLock:", Config.CameraLockEnabled and "BẬT" or "TẮT")
end)

local function makeDrag(handle, target)
    local dragging, startPos, startTarget = false, nil, nil
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; startPos = input.Position; startTarget = target.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - startPos
            target.Position = UDim2.new(
                startTarget.X.Scale, startTarget.X.Offset + d.X,
                startTarget.Y.Scale, startTarget.Y.Offset + d.Y
            )
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
end

-- 🔥 Drag CamLockBtn (cho phép kéo để di chuyển, KHÔNG toggle)
local function setupDragOnly(btn)
    local dragging, startPos, startTarget = false, nil, nil
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; startPos = input.Position; startTarget = btn.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - startPos
            if d.Magnitude > 5 then
                btn.Position = UDim2.new(startTarget.X.Scale, startTarget.X.Offset + d.X,
                    startTarget.Y.Scale, startTarget.Y.Offset + d.Y)
            end
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
end

setupDragOnly(CamLockBtn)

-- ========================================================
-- Menu chính
-- ========================================================
local Menu = Instance.new("Frame")
Menu.Size = UDim2.new(0, 280, 0, 380)
Menu.Position = UDim2.new(0, 16, 0, 60)
Menu.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
Menu.BorderSizePixel = 0
Menu.Visible = false
Menu.Active = true
Menu.Parent = MenuGui
Instance.new("UICorner", Menu).CornerRadius = UDim.new(0, 12)
local MenuStroke = Instance.new("UIStroke", Menu)
MenuStroke.Color = Color3.fromRGB(255, 45, 45)
MenuStroke.Thickness = 1.5
MenuStroke.Transparency = 0.3

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 40)
Header.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
Header.BorderSizePixel = 0
Header.Parent = Menu
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -50, 1, 0)
Title.Position = UDim2.new(0, 14, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "NGPHU HUB " .. VERSION
Title.TextColor3 = Color3.fromRGB(255, 80, 80)
Title.TextSize = 15
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 28)
MinBtn.Position = UDim2.new(1, -34, 0, 6)
MinBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinBtn.TextSize = 16
MinBtn.Font = Enum.Font.GothamBold
MinBtn.AutoButtonColor = false
MinBtn.Parent = Header
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1, -8, 1, -46)
Scroll.Position = UDim2.new(0, 4, 0, 42)
Scroll.BackgroundTransparency = 1
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 4
Scroll.ScrollBarImageColor3 = Color3.fromRGB(255, 80, 80)
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroll.ScrollingDirection = Enum.ScrollingDirection.Y
Scroll.Parent = Menu

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 6)
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Parent = Scroll

local function addToggle(label, default, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -8, 0, 34)
    btn.BackgroundColor3 = default and Color3.fromRGB(0, 170, 100) or Color3.fromRGB(60, 60, 70)
    btn.Text = label .. (default and ": BẬT" or ": TẮT")
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamBold
    btn.AutoButtonColor = false
    btn.Parent = Scroll
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local state = default
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.Text = label .. (state and ": BẬT" or ": TẮT")
        btn.BackgroundColor3 = state and Color3.fromRGB(0, 170, 100) or Color3.fromRGB(60, 60, 70)
        if callback then callback(state) end
        saveConfig()
    end)
    return btn
end

local function addButton(label, color, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -8, 0, 34)
    btn.BackgroundColor3 = color
    btn.Text = label
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamBold
    btn.AutoButtonColor = false
    btn.Parent = Scroll
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(callback)
    return btn
end

-- ========================================================
-- TPMenu
-- ========================================================
local TPMenu = Instance.new("Frame")
TPMenu.AnchorPoint = Vector2.new(0.5, 0.5)
TPMenu.Position = UDim2.new(0.5, 0, 0.5, 0)
TPMenu.Size = UDim2.new(0, 310, 0, 330)
TPMenu.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
TPMenu.BorderSizePixel = 0
TPMenu.Visible = false
TPMenu.Active = true
TPMenu.ZIndex = 100
TPMenu.Parent = MenuGui
Instance.new("UICorner", TPMenu).CornerRadius = UDim.new(0, 12)
local TPStroke = Instance.new("UIStroke", TPMenu)
TPStroke.Color = Color3.fromRGB(70, 160, 255)
TPStroke.Thickness = 2

local TPHeader = Instance.new("TextLabel")
TPHeader.Size = UDim2.new(1, 0, 0, 36)
TPHeader.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
TPHeader.BorderSizePixel = 0
TPHeader.Text = "🏝️ DANH SÁCH ĐẢO " .. VERSION .. " (KÉO CUỘN)"
TPHeader.TextColor3 = Color3.fromRGB(70, 180, 255)
TPHeader.TextSize = 13
TPHeader.Font = Enum.Font.GothamBold
TPHeader.ZIndex = 101
TPHeader.Parent = TPMenu
Instance.new("UICorner", TPHeader).CornerRadius = UDim.new(0, 12)

local TPCloseBtn = Instance.new("TextButton")
TPCloseBtn.Size = UDim2.new(0, 28, 0, 28)
TPCloseBtn.Position = UDim2.new(1, -32, 0, 4)
TPCloseBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
TPCloseBtn.Text = "×"
TPCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
TPCloseBtn.TextSize = 18
TPCloseBtn.Font = Enum.Font.GothamBold
TPCloseBtn.AutoButtonColor = false
TPCloseBtn.ZIndex = 102
TPCloseBtn.Parent = TPMenu
Instance.new("UICorner", TPCloseBtn).CornerRadius = UDim.new(0, 6)

local TPScroll = Instance.new("ScrollingFrame")
TPScroll.Size = UDim2.new(1, -8, 1, -42)
TPScroll.Position = UDim2.new(0, 4, 0, 38)
TPScroll.BackgroundTransparency = 1
TPScroll.BorderSizePixel = 0
TPScroll.ScrollBarThickness = 6
TPScroll.ScrollBarImageColor3 = Color3.fromRGB(70, 160, 255)
TPScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
TPScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
TPScroll.ScrollingDirection = Enum.ScrollingDirection.Y
TPScroll.ZIndex = 101
TPScroll.Parent = TPMenu

local TPLayout = Instance.new("UIListLayout")
TPLayout.Padding = UDim.new(0, 4)
TPLayout.SortOrder = Enum.SortOrder.LayoutOrder
TPLayout.Parent = TPScroll

local function addTPItem(text, color, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -8, 0, 28)
    btn.BackgroundColor3 = color
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamBold
    btn.AutoButtonColor = false
    btn.ZIndex = 102
    btn.Parent = TPScroll
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(callback)
end

local function addSectionLabel(text, color)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -8, 0, 22)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = color or Color3.fromRGB(255, 200, 80)
    lbl.TextSize = 11
    lbl.Font = Enum.Font.GothamBold
    lbl.ZIndex = 102
    lbl.Parent = TPScroll
end

local function buildTPList()
    for _, c in ipairs(TPScroll:GetChildren()) do
        if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
    end

    addSectionLabel("── ĐI SEA NHANH ──", Color3.fromRGB(120, 255, 180))
    for label, remote in pairs(SeaRemotes) do
        addTPItem(label, Color3.fromRGB(0, 130, 170), function() invokeSea(remote) end)
    end

    addSectionLabel("── SEA 1 (KÉO CHỌN ĐẢO) ──")
    local sea1Order = {
        "Pirate Starter Island","Marine Starter Island","Jungle","Pirate Village",
        "Desert","Frozen Village","Marine Fortress","Skylands","Prison",
        "Colosseum","Magma Village","Underwater City","Upper Skylands",
        "Fountain City","Middle Town",
    }
    for _, name in ipairs(sea1Order) do
        local cf = Sea1Islands[name]
        if cf then
            addTPItem("🏝️ " .. name, Color3.fromRGB(45, 45, 55), function()
                teleportCF(cf)
                print("[NGPHU HUB TP] -> " .. name)
            end)
        end
    end

    addSectionLabel("── SEA 2 (KÉO CHỌN ĐẢO) ──")
    local sea2Names = {}
    for name, _ in pairs(Sea2Islands) do table.insert(sea2Names, name) end
    table.sort(sea2Names)
    for _, name in ipairs(sea2Names) do
        local cf = Sea2Islands[name]
        addTPItem("🏝️ " .. name, Color3.fromRGB(45, 45, 55), function() teleportCF(cf) end)
    end

    addSectionLabel("── SEA 3 (KÉO CHỌN ĐẢO) ──")
    local sea3Names = {}
    for name, _ in pairs(Sea3Islands) do table.insert(sea3Names, name) end
    table.sort(sea3Names)
    for _, name in ipairs(sea3Names) do
        local cf = Sea3Islands[name]
        addTPItem("🏝️ " .. name, Color3.fromRGB(45, 45, 55), function() teleportCF(cf) end)
    end

    local folder = Workspace:FindFirstChild(Config.IslandsFolder)
    if folder and #folder:GetChildren() > 0 then
        addSectionLabel("── WORKSPACE ISLANDS ──", Color3.fromRGB(120, 255, 180))
        for _, island in ipairs(folder:GetChildren()) do
            if island:IsA("BasePart") or island:IsA("Model") then
                addTPItem("🏝️ " .. island.Name, Color3.fromRGB(60, 60, 90), function()
                    local targetPos
                    if island:IsA("BasePart") then
                        targetPos = island.Position + Vector3.new(0, island.Size.Y/2 + 6, 0)
                    else
                        local cf, size = island:GetBoundingBox()
                        targetPos = cf.Position + Vector3.new(0, size.Y/2 + 6, 0)
                    end
                    teleportCF(CFrame.new(targetPos))
                end)
            end
        end
    end
end

TPCloseBtn.MouseButton1Click:Connect(function() TPMenu.Visible = false end)
buildTPList()

-- ========================================================
-- TOGGLES
-- ========================================================
addToggle("📦 ESP",             Config.ESPEnabled,      function(v) Config.ESPEnabled = v end)
addToggle("🧊 Box ESP (VỪA)",   Config.BoxEnabled,      function(v) Config.BoxEnabled = v end)
addToggle("🦴 Skeleton",        Config.SkeletonEnabled, function(v) Config.SkeletonEnabled = v end)
addToggle("📏 Snapline",        Config.LineEnabled,     function(v) Config.LineEnabled = v end)
addToggle("🏷️ Level + Tên Đảo", Config.ShowLevel,       function(v) Config.ShowLevel = v end)
addToggle("🏝️ Hiện Tên Đảo",    Config.ShowIsland,      function(v) Config.ShowIsland = v end)
addToggle("🔢 Lọc theo Level",   Config.LevelFilter,     function(v) Config.LevelFilter = v end)
addToggle("⭕ FOV Circle",       Config.ShowFOVCircle,   function(v) Config.ShowFOVCircle = v end)
addToggle("🎯 Silent Aim (Click/Phím)", Config.SilentAimEnabled, function(v) Config.SilentAimEnabled = v end)
addToggle("🛡️ YÊU CẦU PVP (chỉ aim người bật PvP)", Config.RequirePvP, function(v)
    Config.RequirePvP = v
    pvpCache = {}
    print("[NGPHU HUB] RequirePvP:", v and "BẬT" or "TẮT")
end)
addToggle("📷 CAMERA LOCK (650-750)", Config.CameraLockEnabled, function(v)
    Config.CameraLockEnabled = v
    updateCamLockBtn()
    print("[NGPHU HUB] CameraLock 650-750:", v and "BẬT" or "TẮT")
end)
addToggle("⚡ KHÔNG HỒI CHIÊU (VŨ KHÍ + TRÁI)", Config.NoCooldownEnabled, function(v)
    Config.NoCooldownEnabled = v
    if v then hookAllTools() else clearNoCooldown() end
end)
addToggle("📏 Mô phỏng khoảng cách", Config.ESP_DistanceShrink, function(v) Config.ESP_DistanceShrink = v end)

addButton("🏝️ TELEPORT FULL ĐẢO (MỞ LIST)", Color3.fromRGB(70, 120, 200), function()
    buildTPList()
    TPMenu.Visible = true
    print("[NGPHU HUB] Mở menu Teleport")
end)

local FOVLabel = Instance.new("TextLabel")
FOVLabel.Size = UDim2.new(1, -8, 0, 22)
FOVLabel.BackgroundTransparency = 1
FOVLabel.Text = "FOV AIM: " .. Config.AimbotFOV .. "°"
FOVLabel.TextColor3 = Color3.fromRGB(255, 200, 80)
FOVLabel.TextSize = 12
FOVLabel.Font = Enum.Font.GothamBold
FOVLabel.Parent = Scroll

local function updateFOVLabel()
    FOVLabel.Text = "FOV AIM: " .. Config.AimbotFOV .. "°"
end

local FOVRow = Instance.new("Frame")
FOVRow.Size = UDim2.new(1, -8, 0, 32)
FOVRow.BackgroundTransparency = 1
FOVRow.Parent = Scroll

local FOVMinus = Instance.new("TextButton")
FOVMinus.Size = UDim2.new(0.5, -4, 1, 0)
FOVMinus.Position = UDim2.new(0, 0, 0, 0)
FOVMinus.BackgroundColor3 = Color3.fromRGB(180, 60, 60)
FOVMinus.Text = "−30°"
FOVMinus.TextColor3 = Color3.fromRGB(255, 255, 255)
FOVMinus.TextSize = 13
FOVMinus.Font = Enum.Font.GothamBold
FOVMinus.AutoButtonColor = false
FOVMinus.Parent = FOVRow
Instance.new("UICorner", FOVMinus).CornerRadius = UDim.new(0, 8)

local FOVPlus = Instance.new("TextButton")
FOVPlus.Size = UDim2.new(0.5, -4, 1, 0)
FOVPlus.Position = UDim2.new(0.5, 4, 0, 0)
FOVPlus.BackgroundColor3 = Color3.fromRGB(0, 170, 100)
FOVPlus.Text = "+30°"
FOVPlus.TextColor3 = Color3.fromRGB(255, 255, 255)
FOVPlus.TextSize = 13
FOVPlus.Font = Enum.Font.GothamBold
FOVPlus.AutoButtonColor = false
FOVPlus.Parent = FOVRow
Instance.new("UICorner", FOVPlus).CornerRadius = UDim.new(0, 8)

FOVMinus.MouseButton1Click:Connect(function()
    Config.AimbotFOV = math.clamp(Config.AimbotFOV - 30, 10, 360)
    updateFOVLabel()
    saveConfig()
end)
FOVPlus.MouseButton1Click:Connect(function()
    Config.AimbotFOV = math.clamp(Config.AimbotFOV + 30, 10, 360)
    updateFOVLabel()
    saveConfig()
end)

local HintLbl = Instance.new("TextLabel")
HintLbl.Size = UDim2.new(1, -8, 0, 100)
HintLbl.BackgroundTransparency = 1
HintLbl.Text = "💡 Box vừa nhân vật + thu nhỏ theo khoảng cách thật.\n🛡️ PvP: [PvP] = vàng (aim được) | [NoPvP] = xám (bỏ qua).\n🎯 Click bất cứ đâu (kể cả nút chiêu) → aim ngay.\n📷 Nút LOCK: ấn = bật/tắt, vuốt = di chuyển (không toggle)."
HintLbl.TextColor3 = Color3.fromRGB(150, 150, 170)
HintLbl.TextSize = 11
HintLbl.Font = Enum.Font.Gotham
HintLbl.TextWrapped = true
HintLbl.TextXAlignment = Enum.TextXAlignment.Left
HintLbl.Parent = Scroll

-- ========================================================
-- DRAG
-- ========================================================
makeDrag(Header, Menu)
makeDrag(TPHeader, TPMenu)

local dragBtn, startPosB, startTargetB = false, nil, nil
OpenBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragBtn = true; startPosB = input.Position; startTargetB = OpenBtn.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragBtn and (input.UserInputType == Enum.UserInputType.MouseMovement
    or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - startPosB
        OpenBtn.Position = UDim2.new(startTargetB.X.Scale, startTargetB.X.Offset + d.X,
            startTargetB.Y.Scale, startTargetB.Y.Offset + d.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then dragBtn = false end
end)

local openStart = nil
OpenBtn.MouseButton1Down:Connect(function() openStart = OpenBtn.Position end)
OpenBtn.MouseButton1Click:Connect(function()
    if openStart then
        local moved = math.abs(OpenBtn.Position.X.Offset - openStart.X.Offset) > 10
            or math.abs(OpenBtn.Position.Y.Offset - openStart.Y.Offset) > 10
        if not moved then
            Menu.Visible = not Menu.Visible
            if Menu.Visible then
                Menu.Position = UDim2.new(0, math.clamp(OpenBtn.Position.X.Offset + 65, 16, Camera.ViewportSize.X - 300), 0, 60)
            end
        end
        openStart = nil
    end
end)

MinBtn.MouseButton1Click:Connect(function() Menu.Visible = false end)

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.N then
        Config.NoCooldownEnabled = not Config.NoCooldownEnabled
        saveConfig()
        if Config.NoCooldownEnabled then hookAllTools() else clearNoCooldown() end
    end
end)

-- Hook mọi GuiButton sau khi MenuGui đã tồn tại
hookGuiButtons()

print("✅ NGPHU HUB " .. VERSION .. " đã load! Box vừa + Distance + PvP status + Tap-only")
