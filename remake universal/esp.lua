local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Esp = {}

Esp.Table = {
    Enabled = true,
    TeamCheck = true,
    MaxDistance = 1000,
    LimitFPS = 0,
    Bots = {
        Enabled = false,
        Name = "bot"
    },
    Boxes = {
        Enabled = true,
        ["Bounding Box"] = {
            Enabled = false,
            IncludeAccessories = false,
            BoxX = 0,
            BoxY = 2
        },
        ["Box Glow"] = {
            Enabled = true,
            Top = Color3.fromRGB(255, 255, 255),
            Bot = Color3.fromRGB(255, 255, 255),
            Transparency = {0.85, 0.85}
        },
        Gradients = {
            Top = Color3.fromRGB(255, 255, 255),
            Bot = Color3.fromRGB(255, 255, 255)
        },
        Filled = {
            Enabled = false,
            Top = Color3.fromRGB(255, 255, 255),
            Bot = Color3.fromRGB(255, 255, 255),
            Transparency = {0.85, 0.85}
        }
    },
    Bars = {
        ["Health Bar"] = {
            Enabled = true,
            Color = Color3.fromRGB(0, 255, 120),
            ShowNumber = false,
            DynamicColor = true
        },
        ["Armor Bar"] = {
            Enabled = false,
            Color = Color3.fromRGB(0, 160, 255)
        }
    },
    Texts = {
        Name = {
            Enabled = true,
            Color = Color3.fromRGB(255, 255, 255),
            UseDisplayName = true
        },
        Distance = {
            Enabled = true,
            Color = Color3.fromRGB(200, 200, 200)
        },
        Weapon = {
            Enabled = true,
            Color = Color3.fromRGB(255, 255, 255)
        },
        WeaponIcon = {
            Enabled = false,
            Size = 24,
            Color = Color3.fromRGB(255, 255, 255)
        },
        State = {
            Enabled = false,
            Color = Color3.fromRGB(255, 255, 255)
        },
        Flags = {
            Enabled = true,
            Color = Color3.fromRGB(255, 255, 255)
        }
    },
    Tracers = {
        Enabled = false,
        Color = Color3.fromRGB(255, 255, 255),
        Origin = "Bottom",
        Thickness = 1
    },
    Skeleton = {
        Enabled = false,
        Color = Color3.fromRGB(255, 255, 255),
        Thickness = 1
    },
    HeadDot = {
        Enabled = false,
        Color = Color3.fromRGB(255, 255, 255),
        Radius = 4,
        Filled = true
    },
    LookDirection = {
        Enabled = false,
        Color = Color3.fromRGB(255, 255, 255),
        Length = 5,
        Thickness = 1
    },
    Offscreen = {
        Enabled = false,
        Color = Color3.fromRGB(255, 255, 255),
        Radius = 250,
        Size = 14
    },
    Chams = {
        Enabled = false,
        FillColor = Color3.fromRGB(255, 0, 0),
        OutlineColor = Color3.fromRGB(255, 255, 255),
        FillTransparency = 0.5,
        OutlineTransparency = 0,
        VisibleOnly = false
    }
}

local function resolveFont()
    local font
    pcall(function()
        if writefile and readfile and isfile and getcustomasset then
            local ttf = "smallest_pixel-7.ttf"
            local json = "smallest_pixel-7.font"
            if not isfile(ttf) or (#readfile(ttf) == 0) then
                local s, data = pcall(function()
                    return game:HttpGet("https://raw.githubusercontent.com/i77lhm/storage/main/fonts/smallest_pixel-7.ttf")
                end)
                if s and data and #data > 0 then
                    writefile(ttf, data)
                end
            end
            if isfile(ttf) then
                local cfg = HttpService:JSONEncode({
                    name = "SmallestPixel",
                    faces = {
                        {
                            name = "Regular",
                            weight = 400,
                            style = "normal",
                            assetId = getcustomasset(ttf)
                        }
                    }
                })
                writefile(json, cfg)
                font = Font.new(getcustomasset(json))
            end
        end
    end)
    if not font then
        pcall(function()
            font = Font.fromId(12187377099)
        end)
    end
    return font
end

local PixelFont = resolveFont()

local function getContainer()
    local ok, res = pcall(function()
        return gethui()
    end)
    if ok and res then return res end
    ok, res = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok and res then return res end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local ScreenGui
local Cache = {}
local Connections = {}
local lastFrameTime = 0

local function ensureGui()
    if not ScreenGui or not ScreenGui.Parent then
        ScreenGui = Instance.new("ScreenGui")
        ScreenGui.Name = "SyrnikiEsp"
        ScreenGui.ResetOnSpawn = false
        ScreenGui.DisplayOrder = 999999
        ScreenGui.Parent = getContainer()
    end
    return ScreenGui
end

local R15_JOINTS = {
    {"Head", "UpperTorso"},
    {"UpperTorso", "LowerTorso"},
    {"UpperTorso", "LeftUpperArm"},
    {"LeftUpperArm", "LeftLowerArm"},
    {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"},
    {"RightUpperArm", "RightLowerArm"},
    {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"},
    {"LeftUpperLeg", "LeftLowerLeg"},
    {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"},
    {"RightUpperLeg", "RightLowerLeg"},
    {"RightLowerLeg", "RightFoot"}
}

local R6_JOINTS = {
    {"Head", "Torso"},
    {"Torso", "Left Arm"},
    {"Torso", "Right Arm"},
    {"Torso", "Left Leg"},
    {"Torso", "Right Leg"}
}

local WEAPON_ICONS = {
    ["rifle"] = "rbxassetid://11634562085",
    ["pistol"] = "rbxassetid://11634562547",
    ["shotgun"] = "rbxassetid://11634563001",
    ["sniper"] = "rbxassetid://11634563456",
    ["smg"] = "rbxassetid://11634563892",
    ["knife"] = "rbxassetid://11634564291",
    ["sword"] = "rbxassetid://11634564291",
    ["grenade"] = "rbxassetid://11634564755"
}

local function applyLabelStyle(label)
    if PixelFont then
        label.FontFace = PixelFont
    else
        label.Font = Enum.Font.Code
    end
    label.TextSize = 10
    label.TextStrokeTransparency = 0
    label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.TextYAlignment = Enum.TextYAlignment.Center
end

local function drawLine(frame, p1, p2, color, thickness)
    local diff = p2 - p1
    local len = diff.Magnitude
    local angle = math.atan2(diff.Y, diff.X)
    local mid = (p1 + p2) * 0.5

    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.new(0, math.floor(mid.X), 0, math.floor(mid.Y))
    frame.Size = UDim2.new(0, math.floor(len), 0, thickness)
    frame.Rotation = math.deg(angle)
    frame.BackgroundColor3 = color
    frame.Visible = true
end

local function getBoundingCorners(char, includeAcc)
    local minX, minY, minZ = math.huge, math.huge, math.huge
    local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
    local found = false

    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") then
            if not includeAcc and (part.Name == "Handle" or part.Parent:IsA("Accessory")) then
                continue
            end
            if part.Name == "HumanoidRootPart" and not includeAcc then
                continue
            end

            local cframe = part.CFrame
            local size = part.Size * 0.5
            local corners = {
                cframe * Vector3.new(-size.X, -size.Y, -size.Z),
                cframe * Vector3.new(-size.X, -size.Y, size.Z),
                cframe * Vector3.new(-size.X, size.Y, -size.Z),
                cframe * Vector3.new(-size.X, size.Y, size.Z),
                cframe * Vector3.new(size.X, -size.Y, -size.Z),
                cframe * Vector3.new(size.X, -size.Y, size.Z),
                cframe * Vector3.new(size.X, size.Y, -size.Z),
                cframe * Vector3.new(size.X, size.Y, size.Z)
            }

            for i = 1, 8 do
                local v = corners[i]
                if v.X < minX then minX = v.X end
                if v.Y < minY then minY = v.Y end
                if v.Z < minZ then minZ = v.Z end
                if v.X > maxX then maxX = v.X end
                if v.Y > maxY then maxY = v.Y end
                if v.Z > maxZ then maxZ = v.Z end
                found = true
            end
        end
    end

    if not found then return nil end

    return {
        Vector3.new(minX, minY, minZ),
        Vector3.new(minX, minY, maxZ),
        Vector3.new(minX, maxY, minZ),
        Vector3.new(minX, maxY, maxZ),
        Vector3.new(maxX, minY, minZ),
        Vector3.new(maxX, minY, maxZ),
        Vector3.new(maxX, maxY, minZ),
        Vector3.new(maxX, maxY, maxZ)
    }
end

local function createPlayerEsp(player)
    local gui = ensureGui()

    local holder = Instance.new("Frame")
    holder.Name = player.Name
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.Visible = false
    holder.Parent = gui

    local glow = Instance.new("ImageLabel")
    glow.Name = "Glow"
    glow.BackgroundTransparency = 1
    glow.BorderSizePixel = 0
    glow.Image = "rbxassetid://110204605000367"
    glow.ScaleType = Enum.ScaleType.Slice
    glow.SliceCenter = Rect.new(20, 20, 108, 108)
    glow.AnchorPoint = Vector2.new(0.5, 0.5)
    glow.Position = UDim2.new(0.5, 0, 0.5, 0)
    glow.ZIndex = 0
    glow.Parent = holder

    local glowGrad = Instance.new("UIGradient")
    glowGrad.Rotation = 90
    glowGrad.Parent = glow

    local filled = Instance.new("Frame")
    filled.Name = "Filled"
    filled.BorderSizePixel = 0
    filled.Position = UDim2.new(0, 0, 0, 0)
    filled.Size = UDim2.new(1, 0, 1, 0)
    filled.ZIndex = 1
    filled.Parent = holder

    local filledGrad = Instance.new("UIGradient")
    filledGrad.Rotation = 90
    filledGrad.Parent = filled

    local boxOutline = Instance.new("Frame")
    boxOutline.Name = "BoxOutline"
    boxOutline.BackgroundTransparency = 1
    boxOutline.Position = UDim2.new(0, -1, 0, -1)
    boxOutline.Size = UDim2.new(1, 2, 1, 2)
    boxOutline.ZIndex = 2
    boxOutline.Parent = holder

    local outlineStroke = Instance.new("UIStroke")
    outlineStroke.Thickness = 1
    outlineStroke.Color = Color3.fromRGB(0, 0, 0)
    outlineStroke.LineJoinMode = Enum.LineJoinMode.Miter
    outlineStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    outlineStroke.Parent = boxOutline

    local box = Instance.new("Frame")
    box.Name = "Box"
    box.BackgroundTransparency = 1
    box.Position = UDim2.new(0, 0, 0, 0)
    box.Size = UDim2.new(1, 0, 1, 0)
    box.ZIndex = 3
    box.Parent = holder

    local boxStroke = Instance.new("UIStroke")
    boxStroke.Thickness = 1
    boxStroke.Color = Color3.fromRGB(255, 255, 255)
    boxStroke.LineJoinMode = Enum.LineJoinMode.Miter
    boxStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    boxStroke.Parent = box

    local boxGrad = Instance.new("UIGradient")
    boxGrad.Rotation = 90
    boxGrad.Parent = boxStroke

    local boxInner = Instance.new("Frame")
    boxInner.Name = "BoxInner"
    boxInner.BackgroundTransparency = 1
    boxInner.Position = UDim2.new(0, 1, 0, 1)
    boxInner.Size = UDim2.new(1, -2, 1, -2)
    boxInner.ZIndex = 4
    boxInner.Parent = holder

    local innerStroke = Instance.new("UIStroke")
    innerStroke.Thickness = 1
    innerStroke.Color = Color3.fromRGB(0, 0, 0)
    innerStroke.LineJoinMode = Enum.LineJoinMode.Miter
    innerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    innerStroke.Parent = boxInner

    local healthOutline = Instance.new("Frame")
    healthOutline.Name = "HealthOutline"
    healthOutline.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    healthOutline.BorderSizePixel = 0
    healthOutline.Position = UDim2.new(0, -6, 0, -1)
    healthOutline.Size = UDim2.new(0, 4, 1, 2)
    healthOutline.ZIndex = 3
    healthOutline.Parent = holder

    local healthBg = Instance.new("Frame")
    healthBg.Name = "HealthBg"
    healthBg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    healthBg.BorderSizePixel = 0
    healthBg.Position = UDim2.new(0, 1, 0, 1)
    healthBg.Size = UDim2.new(1, -2, 1, -2)
    healthBg.Parent = healthOutline

    local healthBar = Instance.new("Frame")
    healthBar.Name = "HealthBar"
    healthBar.BorderSizePixel = 0
    healthBar.AnchorPoint = Vector2.new(0, 1)
    healthBar.Position = UDim2.new(0, 0, 1, 0)
    healthBar.Size = UDim2.new(1, 0, 1, 0)
    healthBar.Parent = healthBg

    local healthText = Instance.new("TextLabel")
    healthText.Name = "HealthText"
    healthText.AnchorPoint = Vector2.new(1, 0.5)
    healthText.Position = UDim2.new(0, -2, 0, 0)
    healthText.Size = UDim2.new(0, 30, 0, 10)
    healthText.ZIndex = 5
    applyLabelStyle(healthText)
    healthText.TextXAlignment = Enum.TextXAlignment.Right
    healthText.Parent = healthBar

    local armorOutline = Instance.new("Frame")
    armorOutline.Name = "ArmorOutline"
    armorOutline.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    armorOutline.BorderSizePixel = 0
    armorOutline.Position = UDim2.new(0, -11, 0, -1)
    armorOutline.Size = UDim2.new(0, 4, 1, 2)
    armorOutline.ZIndex = 3
    armorOutline.Visible = false
    armorOutline.Parent = holder

    local armorBg = Instance.new("Frame")
    armorBg.Name = "ArmorBg"
    armorBg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    armorBg.BorderSizePixel = 0
    armorBg.Position = UDim2.new(0, 1, 0, 1)
    armorBg.Size = UDim2.new(1, -2, 1, -2)
    armorBg.Parent = armorOutline

    local armorBar = Instance.new("Frame")
    armorBar.Name = "ArmorBar"
    armorBar.BorderSizePixel = 0
    armorBar.AnchorPoint = Vector2.new(0, 1)
    armorBar.Position = UDim2.new(0, 0, 1, 0)
    armorBar.Size = UDim2.new(1, 0, 1, 0)
    armorBar.Parent = armorBg

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "NameLabel"
    nameLabel.AnchorPoint = Vector2.new(0.5, 1)
    nameLabel.Position = UDim2.new(0.5, 0, 0, -3)
    nameLabel.Size = UDim2.new(0, 250, 0, 10)
    nameLabel.ZIndex = 5
    applyLabelStyle(nameLabel)
    nameLabel.Parent = holder

    local distLabel = Instance.new("TextLabel")
    distLabel.Name = "DistanceLabel"
    distLabel.AnchorPoint = Vector2.new(0.5, 0)
    distLabel.Position = UDim2.new(0.5, 0, 1, 3)
    distLabel.Size = UDim2.new(0, 250, 0, 10)
    distLabel.ZIndex = 5
    applyLabelStyle(distLabel)
    distLabel.Parent = holder

    local weaponLabel = Instance.new("TextLabel")
    weaponLabel.Name = "WeaponLabel"
    weaponLabel.AnchorPoint = Vector2.new(0.5, 0)
    weaponLabel.Position = UDim2.new(0.5, 0, 1, 14)
    weaponLabel.Size = UDim2.new(0, 250, 0, 10)
    weaponLabel.ZIndex = 5
    applyLabelStyle(weaponLabel)
    weaponLabel.Parent = holder

    local weaponIcon = Instance.new("ImageLabel")
    weaponIcon.Name = "WeaponIcon"
    weaponIcon.AnchorPoint = Vector2.new(0.5, 0)
    weaponIcon.Position = UDim2.new(0.5, 0, 1, 25)
    weaponIcon.Size = UDim2.new(0, 24, 0, 12)
    weaponIcon.BackgroundTransparency = 1
    weaponIcon.BorderSizePixel = 0
    weaponIcon.ScaleType = Enum.ScaleType.Fit
    weaponIcon.ZIndex = 5
    weaponIcon.Visible = false
    weaponIcon.Parent = holder

    local flagsContainer = Instance.new("Frame")
    flagsContainer.Name = "Flags"
    flagsContainer.AnchorPoint = Vector2.new(0, 0)
    flagsContainer.Position = UDim2.new(1, 4, 0, 0)
    flagsContainer.Size = UDim2.new(0, 80, 1, 0)
    flagsContainer.BackgroundTransparency = 1
    flagsContainer.BorderSizePixel = 0
    flagsContainer.ZIndex = 5
    flagsContainer.Parent = holder

    local flagsList = Instance.new("UIListLayout")
    flagsList.SortOrder = Enum.SortOrder.LayoutOrder
    flagsList.FillDirection = Enum.FillDirection.Vertical
    flagsList.Padding = UDim.new(0, 1)
    flagsList.Parent = flagsContainer

    local flagLabels = {}
    for i = 1, 6 do
        local fl = Instance.new("TextLabel")
        fl.Name = "Flag_" .. tostring(i)
        fl.Size = UDim2.new(1, 0, 0, 10)
        fl.ZIndex = 5
        applyLabelStyle(fl)
        fl.TextXAlignment = Enum.TextXAlignment.Left
        fl.Visible = false
        fl.Parent = flagsContainer
        flagLabels[i] = fl
    end

    local tracerLine = Instance.new("Frame")
    tracerLine.Name = "Tracer"
    tracerLine.BorderSizePixel = 0
    tracerLine.ZIndex = 1
    tracerLine.Visible = false
    tracerLine.Parent = gui

    local lookLine = Instance.new("Frame")
    lookLine.Name = "LookLine"
    lookLine.BorderSizePixel = 0
    lookLine.ZIndex = 2
    lookLine.Visible = false
    lookLine.Parent = gui

    local headDot = Instance.new("Frame")
    headDot.Name = "HeadDot"
    headDot.AnchorPoint = Vector2.new(0.5, 0.5)
    headDot.BorderSizePixel = 0
    headDot.ZIndex = 4
    headDot.Visible = false
    headDot.Parent = gui

    local headDotCorner = Instance.new("UICorner")
    headDotCorner.CornerRadius = UDim.new(1, 0)
    headDotCorner.Parent = headDot

    local headDotStroke = Instance.new("UIStroke")
    headDotStroke.Thickness = 1
    headDotStroke.Color = Color3.fromRGB(0, 0, 0)
    headDotStroke.Parent = headDot

    local offscreenArrow = Instance.new("ImageLabel")
    offscreenArrow.Name = "Offscreen"
    offscreenArrow.AnchorPoint = Vector2.new(0.5, 0.5)
    offscreenArrow.Size = UDim2.new(0, 16, 0, 16)
    offscreenArrow.BackgroundTransparency = 1
    offscreenArrow.BorderSizePixel = 0
    offscreenArrow.Image = "rbxassetid://10888371946"
    offscreenArrow.ZIndex = 6
    offscreenArrow.Visible = false
    offscreenArrow.Parent = gui

    local skeletonLines = {}
    for i = 1, 16 do
        local l = Instance.new("Frame")
        l.Name = "Skel_" .. tostring(i)
        l.BorderSizePixel = 0
        l.ZIndex = 2
        l.Visible = false
        l.Parent = gui
        skeletonLines[i] = l
    end

    local chamHighlight = Instance.new("Highlight")
    chamHighlight.Name = "Cham"
    chamHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    chamHighlight.Enabled = false

    Cache[player] = {
        Holder = holder,
        Glow = glow,
        GlowGrad = glowGrad,
        Filled = filled,
        FilledGrad = filledGrad,
        BoxOutline = boxOutline,
        Box = box,
        BoxGrad = boxGrad,
        BoxInner = boxInner,
        HealthOutline = healthOutline,
        HealthBg = healthBg,
        HealthBar = healthBar,
        HealthText = healthText,
        ArmorOutline = armorOutline,
        ArmorBg = armorBg,
        ArmorBar = armorBar,
        NameLabel = nameLabel,
        DistanceLabel = distLabel,
        WeaponLabel = weaponLabel,
        WeaponIcon = weaponIcon,
        FlagsContainer = flagsContainer,
        FlagLabels = flagLabels,
        TracerLine = tracerLine,
        LookLine = lookLine,
        HeadDot = headDot,
        OffscreenArrow = offscreenArrow,
        SkeletonLines = skeletonLines,
        ChamHighlight = chamHighlight
    }
end

local function destroyPlayerEsp(player)
    local obj = Cache[player]
    if obj then
        pcall(function()
            obj.Holder:Destroy()
            obj.TracerLine:Destroy()
            obj.LookLine:Destroy()
            obj.HeadDot:Destroy()
            obj.OffscreenArrow:Destroy()
            obj.ChamHighlight:Destroy()
            for _, l in ipairs(obj.SkeletonLines) do
                l:Destroy()
            end
        end)
        Cache[player] = nil
    end
end

local function hidePlayerEsp(obj)
    obj.Holder.Visible = false
    obj.TracerLine.Visible = false
    obj.LookLine.Visible = false
    obj.HeadDot.Visible = false
    obj.OffscreenArrow.Visible = false
    obj.ChamHighlight.Enabled = false
    for _, l in ipairs(obj.SkeletonLines) do
        l.Visible = false
    end
end

local function getHealthColor(ratio)
    if ratio > 0.5 then
        return Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(0, 255, 120), ratio)
    else
        return Color3.fromRGB(255, 50, 50):Lerp(Color3.fromRGB(255, 200, 0), ratio * 2)
    end
end

local function getWeaponInfo(char)
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then
        return "None", nil
    end
    local name = tool.Name
    local lower = string.lower(name)
    local iconId = nil

    for key, id in pairs(WEAPON_ICONS) do
        if string.find(lower, key) then
            iconId = id
            break
        end
    end

    return name, iconId
end

local function updateEsp()
    Camera = Workspace.CurrentCamera
    if not Camera then return end

    if Esp.Table.LimitFPS > 0 then
        local now = os.clock()
        if now - lastFrameTime < (1 / Esp.Table.LimitFPS) then
            return
        end
        lastFrameTime = now
    end

    if not Esp.Table.Enabled then
        for _, obj in pairs(Cache) do
            hidePlayerEsp(obj)
        end
        return
    end

    local screenSize = Camera.ViewportSize
    local screenCenter = Vector2.new(math.floor(screenSize.X * 0.5), math.floor(screenSize.Y * 0.5))

    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end

        local obj = Cache[player]
        if not obj then
            createPlayerEsp(player)
            obj = Cache[player]
        end

        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")
        local hum = char and char:FindFirstChildOfClass("Humanoid")

        if not (char and root and head and hum and hum.Health > 0) then
            hidePlayerEsp(obj)
            continue
        end

        if Esp.Table.TeamCheck and player.Team and LocalPlayer.Team and player.Team == LocalPlayer.Team then
            hidePlayerEsp(obj)
            continue
        end

        if not Esp.Table.Bots.Enabled and string.find(string.lower(player.Name), string.lower(Esp.Table.Bots.Name)) then
            hidePlayerEsp(obj)
            continue
        end

        local dist = (root.Position - Camera.CFrame.Position).Magnitude
        if dist > Esp.Table.MaxDistance then
            hidePlayerEsp(obj)
            continue
        end

        local rootVp, rootOn = Camera:WorldToViewportPoint(root.Position)
        local isBehind = rootVp.Z <= 0

        if isBehind or not rootOn then
            if Esp.Table.Offscreen.Enabled then
                local camCf = Camera.CFrame
                local relVec = camCf:PointToObjectSpace(root.Position)
                local flatAngle = math.atan2(-relVec.Z, relVec.X) - math.pi * 0.5
                local radius = Esp.Table.Offscreen.Radius
                local arrowSize = Esp.Table.Offscreen.Size

                local posX = screenCenter.X + math.cos(flatAngle) * radius
                local posY = screenCenter.Y + math.sin(flatAngle) * radius

                posX = math.clamp(posX, arrowSize, screenSize.X - arrowSize)
                posY = math.clamp(posY, arrowSize, screenSize.Y - arrowSize)

                obj.OffscreenArrow.Position = UDim2.new(0, math.floor(posX), 0, math.floor(posY))
                obj.OffscreenArrow.Size = UDim2.new(0, arrowSize, 0, arrowSize)
                obj.OffscreenArrow.Rotation = math.deg(flatAngle) + 90
                obj.OffscreenArrow.ImageColor3 = Esp.Table.Offscreen.Color
                obj.OffscreenArrow.Visible = true
            else
                obj.OffscreenArrow.Visible = false
            end

            obj.Holder.Visible = false
            obj.TracerLine.Visible = false
            obj.LookLine.Visible = false
            obj.HeadDot.Visible = false
            for _, l in ipairs(obj.SkeletonLines) do
                l.Visible = false
            end
            continue
        else
            obj.OffscreenArrow.Visible = false
        end

        local minScreenX, minScreenY = math.huge, math.huge
        local maxScreenX, maxScreenY = -math.huge, -math.huge
        local cornersValid = false

        if Esp.Table.Boxes["Bounding Box"].Enabled then
            local corners = getBoundingCorners(char, Esp.Table.Boxes["Bounding Box"].IncludeAccessories)
            if corners then
                for i = 1, 8 do
                    local p, on = Camera:WorldToViewportPoint(corners[i])
                    if p.Z > 0 then
                        if p.X < minScreenX then minScreenX = p.X end
                        if p.Y < minScreenY then minScreenY = p.Y end
                        if p.X > maxScreenX then maxScreenX = p.X end
                        if p.Y > maxScreenY then maxScreenY = p.Y end
                        cornersValid = true
                    end
                end
            end
        end

        local posX, posY, W, H

        if cornersValid and Esp.Table.Boxes["Bounding Box"].Enabled then
            posX = math.floor(minScreenX)
            posY = math.floor(minScreenY)
            W = math.floor(maxScreenX - minScreenX) + Esp.Table.Boxes["Bounding Box"].BoxX
            H = math.floor(maxScreenY - minScreenY) + Esp.Table.Boxes["Bounding Box"].BoxY
        else
            local cf = root.CFrame
            local topOff = 1.8 + Esp.Table.Boxes["Bounding Box"].BoxY
            local botOff = -3
            local topWorld = (cf * CFrame.new(0, topOff, 0)).Position
            local botWorld = (cf * CFrame.new(0, botOff, 0)).Position

            local topVp = Camera:WorldToViewportPoint(topWorld)
            local botVp = Camera:WorldToViewportPoint(botWorld)

            H = math.abs(botVp.Y - topVp.Y)
            W = H * 0.6 + Esp.Table.Boxes["Bounding Box"].BoxX

            W = math.floor(W)
            if W % 2 ~= 0 then W = W + 1 end
            H = math.floor(H)
            if H % 2 ~= 0 then H = H + 1 end

            local midX = math.floor(topVp.X)
            local midY = math.floor((topVp.Y + botVp.Y) * 0.5)
            posX = midX - math.floor(W * 0.5)
            posY = midY - math.floor(H * 0.5)
        end

        if W < 4 or H < 4 then
            hidePlayerEsp(obj)
            continue
        end

        obj.Holder.Position = UDim2.new(0, posX, 0, posY)
        obj.Holder.Size = UDim2.new(0, W, 0, H)
        obj.Holder.Visible = true

        local boxesCfg = Esp.Table.Boxes
        local boxVisible = boxesCfg.Enabled

        obj.Box.Visible = boxVisible
        obj.BoxOutline.Visible = boxVisible
        obj.BoxInner.Visible = boxVisible

        if boxVisible then
            obj.BoxGrad.Color = ColorSequence.new(boxesCfg.Gradients.Top, boxesCfg.Gradients.Bot)
        end

        if boxesCfg["Box Glow"].Enabled and boxVisible then
            local glowScale = math.clamp(math.min(W, H) / 130, 0.1, 0.35)
            local pad = math.max(2, math.round(20 * glowScale))
            obj.Glow.SliceScale = pad / 20
            obj.Glow.Size = UDim2.new(0, W + pad * 2, 0, H + pad * 2)
            obj.GlowGrad.Color = ColorSequence.new(boxesCfg["Box Glow"].Top, boxesCfg["Box Glow"].Bot)
            obj.GlowGrad.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, boxesCfg["Box Glow"].Transparency[1]),
                NumberSequenceKeypoint.new(1, boxesCfg["Box Glow"].Transparency[2])
            })
            obj.Glow.Visible = true
        else
            obj.Glow.Visible = false
        end

        if boxesCfg.Filled.Enabled and boxVisible then
            obj.Filled.Visible = true
            obj.FilledGrad.Color = ColorSequence.new(boxesCfg.Filled.Top, boxesCfg.Filled.Bot)
            obj.FilledGrad.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, boxesCfg.Filled.Transparency[1]),
                NumberSequenceKeypoint.new(1, boxesCfg.Filled.Transparency[2])
            })
        else
            obj.Filled.Visible = false
        end

        local hpCfg = Esp.Table.Bars["Health Bar"]
        if hpCfg.Enabled then
            local maxHp = hum.MaxHealth
            local curHp = math.clamp(hum.Health, 0, maxHp)
            local ratio = maxHp > 0 and (curHp / maxHp) or 0

            obj.HealthOutline.Position = UDim2.new(0, -6, 0, -1)
            obj.HealthOutline.Size = UDim2.new(0, 4, 0, H + 2)
            obj.HealthBg.Size = UDim2.new(0, 2, 0, H)
            obj.HealthBar.Size = UDim2.new(1, 0, ratio, 0)

            local barColor = hpCfg.DynamicColor and getHealthColor(ratio) or hpCfg.Color
            obj.HealthBar.BackgroundColor3 = barColor

            if hpCfg.ShowNumber and curHp < maxHp then
                obj.HealthText.Text = tostring(math.floor(curHp))
                obj.HealthText.TextColor3 = barColor
                obj.HealthText.Visible = true
            else
                obj.HealthText.Visible = false
            end
            obj.HealthOutline.Visible = true
        else
            obj.HealthOutline.Visible = false
            obj.HealthText.Visible = false
        end

        local armorCfg = Esp.Table.Bars["Armor Bar"]
        if armorCfg.Enabled then
            local armorVal = char:FindFirstChild("Armor") or char:FindFirstChild("Shield")
            local armorNum = 100
            if armorVal and armorVal:IsA("NumberValue") then
                armorNum = math.clamp(armorVal.Value, 0, 100)
            end
            local armorRatio = armorNum / 100
            local offsetLeft = hpCfg.Enabled and -11 or -6

            obj.ArmorOutline.Position = UDim2.new(0, offsetLeft, 0, -1)
            obj.ArmorOutline.Size = UDim2.new(0, 4, 0, H + 2)
            obj.ArmorBg.Size = UDim2.new(0, 2, 0, H)
            obj.ArmorBar.Size = UDim2.new(1, 0, armorRatio, 0)
            obj.ArmorBar.BackgroundColor3 = armorCfg.Color
            obj.ArmorOutline.Visible = true
        else
            obj.ArmorOutline.Visible = false
        end

        local textCfg = Esp.Table.Texts

        if textCfg.Name.Enabled then
            local str = textCfg.Name.UseDisplayName and (player.DisplayName or player.Name) or player.Name
            obj.NameLabel.Text = str
            obj.NameLabel.TextColor3 = textCfg.Name.Color
            obj.NameLabel.Visible = true
        else
            obj.NameLabel.Visible = false
        end

        local bottomY = 3

        if textCfg.Distance.Enabled then
            obj.DistanceLabel.Position = UDim2.new(0.5, 0, 1, bottomY)
            obj.DistanceLabel.Text = tostring(math.floor(dist)) .. " ST"
            obj.DistanceLabel.TextColor3 = textCfg.Distance.Color
            obj.DistanceLabel.Visible = true
            bottomY = bottomY + 11
        else
            obj.DistanceLabel.Visible = false
        end

        local toolName, toolIcon = getWeaponInfo(char)

        if textCfg.Weapon.Enabled then
            obj.WeaponLabel.Position = UDim2.new(0.5, 0, 1, bottomY)
            obj.WeaponLabel.Text = toolName
            obj.WeaponLabel.TextColor3 = textCfg.Weapon.Color
            obj.WeaponLabel.Visible = true
            bottomY = bottomY + 11
        else
            obj.WeaponLabel.Visible = false
        end

        if textCfg.WeaponIcon.Enabled and toolIcon then
            local iconSize = textCfg.WeaponIcon.Size
            obj.WeaponIcon.Position = UDim2.new(0.5, 0, 1, bottomY)
            obj.WeaponIcon.Size = UDim2.new(0, iconSize, 0, math.floor(iconSize * 0.5))
            obj.WeaponIcon.Image = toolIcon
            obj.WeaponIcon.ImageColor3 = textCfg.WeaponIcon.Color
            obj.WeaponIcon.Visible = true
        else
            obj.WeaponIcon.Visible = false
        end

        if textCfg.Flags.Enabled or textCfg.State.Enabled then
            local activeFlags = {}

            if textCfg.State.Enabled then
                table.insert(activeFlags, hum:GetState().Name)
            end

            if textCfg.Flags.Enabled then
                if hum.Jump then
                    table.insert(activeFlags, "JUMP")
                end
                if hum.Sit then
                    table.insert(activeFlags, "SIT")
                end
                if hum.MoveDirection.Magnitude > 0.05 then
                    table.insert(activeFlags, "MOV")
                end
                if hum.Health < hum.MaxHealth * 0.3 then
                    table.insert(activeFlags, "LOW")
                end
                if char:FindFirstChildOfClass("ForceField") then
                    table.insert(activeFlags, "FF")
                end
            end

            for i = 1, 6 do
                local fl = obj.FlagLabels[i]
                if activeFlags[i] then
                    fl.Text = activeFlags[i]
                    fl.TextColor3 = textCfg.Flags.Color
                    fl.Visible = true
                else
                    fl.Visible = false
                end
            end
            obj.FlagsContainer.Visible = true
        else
            obj.FlagsContainer.Visible = false
        end

        if Esp.Table.Tracers.Enabled then
            local originPos
            if Esp.Table.Tracers.Origin == "Bottom" then
                originPos = Vector2.new(screenCenter.X, screenSize.Y)
            elseif Esp.Table.Tracers.Origin == "Center" then
                originPos = screenCenter
            elseif Esp.Table.Tracers.Origin == "Mouse" then
                local m = UserInputService:GetMouseLocation()
                originPos = Vector2.new(m.X, m.Y)
            else
                originPos = Vector2.new(screenCenter.X, screenSize.Y)
            end

            local destPos = Vector2.new(posX + math.floor(W * 0.5), posY + H)
            drawLine(obj.TracerLine, originPos, destPos, Esp.Table.Tracers.Color, Esp.Table.Tracers.Thickness)
        else
            obj.TracerLine.Visible = false
        end

        if Esp.Table.HeadDot.Enabled then
            local headVp, headOn = Camera:WorldToViewportPoint(head.Position)
            if headOn and headVp.Z > 0 then
                local rad = Esp.Table.HeadDot.Radius
                obj.HeadDot.Position = UDim2.new(0, math.floor(headVp.X), 0, math.floor(headVp.Y))
                obj.HeadDot.Size = UDim2.new(0, rad * 2, 0, rad * 2)
                obj.HeadDot.BackgroundColor3 = Esp.Table.HeadDot.Color
                obj.HeadDot.BackgroundTransparency = Esp.Table.HeadDot.Filled and 0 or 1
                obj.HeadDot.Visible = true
            else
                obj.HeadDot.Visible = false
            end
        else
            obj.HeadDot.Visible = false
        end

        if Esp.Table.LookDirection.Enabled then
            local startVp, startOn = Camera:WorldToViewportPoint(head.Position)
            local forwardPos = head.Position + (head.CFrame.LookVector * Esp.Table.LookDirection.Length)
            local endVp, endOn = Camera:WorldToViewportPoint(forwardPos)

            if (startOn or endOn) and startVp.Z > 0 and endVp.Z > 0 then
                drawLine(
                    obj.LookLine,
                    Vector2.new(startVp.X, startVp.Y),
                    Vector2.new(endVp.X, endVp.Y),
                    Esp.Table.LookDirection.Color,
                    Esp.Table.LookDirection.Thickness
                )
            else
                obj.LookLine.Visible = false
            end
        else
            obj.LookLine.Visible = false
        end

        if Esp.Table.Skeleton.Enabled then
            local isR15 = hum.RigType == Enum.HumanoidRigType.R15
            local joints = isR15 and R15_JOINTS or R6_JOINTS
            local lineIdx = 1

            for _, pair in ipairs(joints) do
                local p1 = char:FindFirstChild(pair[1])
                local p2 = char:FindFirstChild(pair[2])

                if p1 and p2 then
                    local vp1, on1 = Camera:WorldToViewportPoint(p1.Position)
                    local vp2, on2 = Camera:WorldToViewportPoint(p2.Position)

                    if (on1 or on2) and vp1.Z > 0 and vp2.Z > 0 then
                        local l = obj.SkeletonLines[lineIdx]
                        if l then
                            drawLine(
                                l,
                                Vector2.new(vp1.X, vp1.Y),
                                Vector2.new(vp2.X, vp2.Y),
                                Esp.Table.Skeleton.Color,
                                Esp.Table.Skeleton.Thickness
                            )
                            lineIdx = lineIdx + 1
                        end
                    end
                end
            end

            for i = lineIdx, #obj.SkeletonLines do
                obj.SkeletonLines[i].Visible = false
            end
        else
            for _, l in ipairs(obj.SkeletonLines) do
                l.Visible = false
            end
        end

        if Esp.Table.Chams.Enabled then
            obj.ChamHighlight.Adornee = char
            obj.ChamHighlight.Parent = char
            obj.ChamHighlight.FillColor = Esp.Table.Chams.FillColor
            obj.ChamHighlight.OutlineColor = Esp.Table.Chams.OutlineColor
            obj.ChamHighlight.FillTransparency = Esp.Table.Chams.FillTransparency
            obj.ChamHighlight.OutlineTransparency = Esp.Table.Chams.OutlineTransparency
            obj.ChamHighlight.DepthMode = Esp.Table.Chams.VisibleOnly and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
            obj.ChamHighlight.Enabled = true
        else
            obj.ChamHighlight.Enabled = false
        end
    end
end

function Esp:Load()
    ensureGui()

    if Connections.Render then return end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            createPlayerEsp(player)
        end
    end

    Connections.PlayerAdded = Players.PlayerAdded:Connect(function(player)
        createPlayerEsp(player)
    end)

    Connections.PlayerRemoving = Players.PlayerRemoving:Connect(function(player)
        destroyPlayerEsp(player)
    end)

    Connections.Render = RunService.RenderStepped:Connect(updateEsp)
end

function Esp:Unload()
    for key, conn in pairs(Connections) do
        pcall(function()
            conn:Disconnect()
        end)
        Connections[key] = nil
    end

    for player in pairs(Cache) do
        destroyPlayerEsp(player)
    end

    if ScreenGui then
        pcall(function()
            ScreenGui:Destroy()
        end)
        ScreenGui = nil
    end
end

return Esp
