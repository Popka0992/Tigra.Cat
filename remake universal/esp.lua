if getgenv().Syrniki and getgenv().Syrniki.Unload then
    pcall(getgenv().Syrniki.Unload, getgenv().Syrniki)
end

local cloneref = cloneref or function(instance) return instance end
local Workspace = cloneref(game:GetService("Workspace"))
local Players = cloneref(game:GetService("Players"))
local RunService = cloneref(game:GetService("RunService"))
local HttpService = cloneref(game:GetService("HttpService"))
local CoreGui = cloneref(game:GetService("CoreGui"))

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local HTTP_REQUEST = request or (syn and syn.request) or (http and http.request) or http_request

local WorldToViewportPoint = Camera.WorldToViewportPoint
local NewVector3, NewVector2, Dim, Dim2, DimOffset = Vector3.new, Vector2.new, UDim.new, UDim2.new, UDim2.fromOffset
local NumSeq, NumKey = NumberSequence.new, NumberSequenceKeypoint.new
local Format, Clear, Floor, Clamp, Abs, Tan, Rad, Huge = string.format, table.clear, math.floor, math.clamp, math.abs, math.tan, math.rad, math.huge
local osClock = os.clock

local ZeroVector3 = NewVector3(0, 0, 0)
local CameraPosition = ZeroVector3
local CachedFocalLength = 0
local ViewPortY = 0
local ViewportCache = {}

local function CameraCache()
    Camera = Workspace.CurrentCamera or Camera
    if not Camera then return end
    local vp = Camera.ViewportSize
    if vp.Y > 0 then
        ViewPortY = vp.Y
        local fov = Camera.FieldOfView
        if fov and fov > 0 then
            CachedFocalLength = ViewPortY / (2 * Tan(Rad(fov) * 0.5))
        end
    end
end
CameraCache()
Camera:GetPropertyChangedSignal("FieldOfView"):Connect(CameraCache)
Camera:GetPropertyChangedSignal("ViewportSize"):Connect(CameraCache)

local function GetGuiParent()
    local ok, res = pcall(gethui)
    if ok and res then return res end
    return CoreGui
end

local function SetProp(obj, prop, val)
    if obj[prop] ~= val then
        obj[prop] = val
    end
end

local function Changed(data, key, val)
    if data.Last[key] == val then return false end
    data.Last[key] = val
    return true
end

local function NormalizeName(name)
    if typeof(name) ~= "string" then return "" end
    return (name:lower():gsub("[%s_%-]", ""))
end

local function BuildWeaponViewport(tool)
    local visualParts = {}
    for _, desc in ipairs(tool:GetDescendants()) do
        if desc:IsA("BasePart") and desc.Transparency < 0.9 and desc.Size.Magnitude >= 0.05 then
            table.insert(visualParts, desc)
        end
    end
    if #visualParts == 0 then return nil end

    local vp = Instance.new("ViewportFrame")
    vp.BackgroundTransparency = 1
    vp.Size = Dim2(1, 0, 1, 0)
    vp.Ambient = Color3.fromRGB(180, 180, 180)
    vp.LightColor = Color3.fromRGB(255, 255, 255)
    vp.LightDirection = NewVector3(-1, -1.4, -1).Unit

    local model = Instance.new("Model")
    local clonedParts = {}
    for _, p in ipairs(visualParts) do
        local cp = p:Clone()
        cp.CanCollide = false
        cp.Anchored = true
        for _, child in ipairs(cp:GetChildren()) do
            if not child:IsA("SpecialMesh") and not child:IsA("Texture") then
                child:Destroy()
            end
        end
        cp.Parent = model
        table.insert(clonedParts, cp)
    end

    model.Parent = vp
    local centerCf = model:GetBoundingBox()
    for _, cp in ipairs(clonedParts) do
        cp.CFrame = centerCf:Inverse() * cp.CFrame
    end

    local _, size = model:GetBoundingBox()
    local maxDim = math.max(size.X, size.Y, size.Z)
    local camDir = (size.Z == maxDim and NewVector3(1.15, 0.35, 0.45) or NewVector3(0.45, 0.35, 1.15)).Unit

    local cam = Instance.new("Camera")
    cam.FieldOfView = 30
    cam.CFrame = CFrame.lookAt(camDir * 0.6, ZeroVector3)
    cam.Parent = vp
    vp.CurrentCamera = cam
    return vp
end

local function GetWeaponViewport(weaponName, tool)
    if not tool or weaponName == "none" then return nil end
    local key = NormalizeName(weaponName)
    local cached = ViewportCache[key]
    if cached == nil then
        cached = BuildWeaponViewport(tool) or false
        ViewportCache[key] = cached
    end
    if not cached then return nil end
    local clone = cached:Clone()
    local cam = clone:FindFirstChildOfClass("Camera")
    if cam then clone.CurrentCamera = cam end
    return clone
end

getgenv().Syrniki = {
    Loaded = false,
    Cache = {},
    Holder = nil,
    Threads = {},
    PreRender = nil,
    LastRenderTime = 0,
    Table = {
        Enabled = false,
        TeamCheck = true,
        MaxDistance = 1000,
        LimitFPS = 0,
        Bots = {
            Enabled = false,
            Name = "bot",
        },
        Boxes = {
            Enabled = true,
            ["Bounding Box"] = {
                Enabled = false,
                IncludeAccessories = false,
                BoxX = 0,
                BoxY = 2,
            },
            ["Box Glow"] = {
                Enabled = true,
                Top = Color3.fromRGB(255, 255, 255),
                Bot = Color3.fromRGB(255, 255, 255),
                Transparency = {0.85, 0.85},
            },
            Gradients = {
                Top = Color3.fromRGB(255, 255, 255),
                Bot = Color3.fromRGB(255, 255, 255),
            },
            Filled = {
                Enabled = false,
                Top = Color3.fromRGB(255, 255, 255),
                Bot = Color3.fromRGB(255, 255, 255),
                Transparency = {0.85, 0.85},
            },
        },
        Bars = {
            ["Health Bar"] = {
                Enabled = true,
                Color = Color3.fromRGB(255, 255, 255),
            },
        },
        Texts = {
            Name = {
                Enabled = true,
                Color = Color3.fromRGB(255, 255, 255),
            },
            Distance = {
                Enabled = true,
                Color = Color3.fromRGB(200, 200, 200),
            },
            Weapon = {
                Enabled = true,
                Color = Color3.fromRGB(255, 255, 255),
            },
            WeaponIcon = {
                Enabled = false,
                Size = 26,
            },
            State = {
                Enabled = false,
                Color = Color3.fromRGB(255, 255, 255),
            },
        },
    },
}

local Syrniki = getgenv().Syrniki
local Table = Syrniki.Table

-- Загрузка шрифта Smallest Pixel
do
    local function RegisterFont(name, assetId, url)
        local fontResult = nil
        pcall(function()
            if isfile and writefile and readfile and getcustomasset then
                if isfile(assetId) and #readfile(assetId) < 500 then
                    if delfile then delfile(assetId) end
                end
                if not isfile(assetId) and HTTP_REQUEST then
                    local res = HTTP_REQUEST({ Url = url, Method = "GET" })
                    if res and res.Body and #res.Body > 500 then
                        writefile(assetId, res.Body)
                    end
                end
                if isfile(assetId) then
                    local jsonName = name .. ".font"
                    local info = {
                        name = name,
                        faces = {
                            {
                                name = "Regular",
                                weight = 400,
                                style = "normal",
                                assetId = getcustomasset(assetId)
                            }
                        }
                    }
                    writefile(jsonName, HttpService:JSONEncode(info))
                    fontResult = Font.new(getcustomasset(jsonName), Enum.FontWeight.Regular, Enum.FontStyle.Normal)
                end
            end
        end)
        return fontResult
    end

    Syrniki.SmallestPixel = RegisterFont("SmallestPixel", "smallest_pixel-7.ttf", "https://raw.githubusercontent.com/i77lhm/storage/main/fonts/smallest_pixel-7.ttf")

    if not Syrniki.SmallestPixel then
        pcall(function()
            Syrniki.SmallestPixel = Font.fromId(12187377099, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
        end)
    end

    Syrniki.SmallestPixel = Syrniki.SmallestPixel or Font.fromEnum(Enum.Font.Code)
end

function Syrniki:CreateObjects(className, props)
    local inst = Instance.new(className)
    for prop, val in pairs(props or {}) do
        inst[prop] = val
    end
    return inst
end

-- Создание пиксельного TextLabel без субпиксельных сдвигов
local function CreatePixelLabel(parent, font, size, order, text, color, xAlign)
    local isCenter = (xAlign == nil or xAlign == Enum.TextXAlignment.Center)
    local lbl = Syrniki:CreateObjects("TextLabel", {
        Parent = parent,
        FontFace = font,
        TextSize = size,
        LayoutOrder = order or 1,
        TextColor3 = color or Color3.fromRGB(255, 255, 255),
        Text = text or "",
        TextXAlignment = xAlign or Enum.TextXAlignment.Center,
        BorderSizePixel = 0,
        Visible = false,
        BackgroundTransparency = 1,
        ZIndex = 5,
        -- Растягиваем на 100% ширины бокса для центрирования без дробных пикселей:
        Size = isCenter and Dim2(1, 0, 0, size) or Dim2(0, 0, 0, size),
        AutomaticSize = isCenter and Enum.AutomaticSize.None or Enum.AutomaticSize.X,
        TextStrokeTransparency = 0,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
    })
    return lbl
end

function Syrniki:CreateHolder()
    if self.Holder and self.Holder.Parent then return end
    self.Holder = self:CreateObjects("ScreenGui", {
        Name = "\n",
        Parent = GetGuiParent(),
        ScreenInsets = Enum.ScreenInsets.None,
        ZIndexBehavior = Enum.ZIndexBehavior.Global,
        ResetOnSpawn = false,
        DisplayOrder = 10,
        IgnoreGuiInset = true,
    })
end

function Syrniki:InitEsp(Data)
    local Objects = Data.Objects

    Objects["TargetHolder"] = self:CreateObjects("Frame", {
        Parent = self.Holder,
        Visible = false,
        BackgroundTransparency = 1,
        Position = Dim2(0, 0, 0, 0),
        Size = Dim2(0, 0, 0, 0),
        BorderSizePixel = 0,
    })

    -- Верхний контейнер (Имя)
    Objects["TopHolder"] = self:CreateObjects("Frame", {
        Parent = Objects["TargetHolder"],
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        AnchorPoint = NewVector2(0, 1),
        Position = Dim2(0, 0, 0, -3),
        Size = Dim2(1, 0, 0, 0),
        BorderSizePixel = 0,
    })
    self:CreateObjects("UIListLayout", {
        Parent = Objects["TopHolder"],
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        Padding = Dim(0, 1),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    -- Нижний контейнер (Дистанция, Оружие)
    Objects["BottomHolder"] = self:CreateObjects("Frame", {
        Parent = Objects["TargetHolder"],
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Position = Dim2(0, 0, 1, 3),
        Size = Dim2(1, 0, 0, 0),
        BorderSizePixel = 0,
    })
    self:CreateObjects("UIListLayout", {
        Parent = Objects["BottomHolder"],
        Padding = Dim(0, 1),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    -- Правый контейнер (Флаги)
    Objects["RightHolder"] = self:CreateObjects("Frame", {
        Parent = Objects["TargetHolder"],
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundTransparency = 1,
        Position = Dim2(1, 5, 0, -1),
        Size = Dim2(0, 0, 1, 0),
        BorderSizePixel = 0,
    })
    self:CreateObjects("UIListLayout", {
        Parent = Objects["RightHolder"],
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        Padding = Dim(0, 1),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    -- Box Glow
    Objects["BoxGlow"] = self:CreateObjects("ImageLabel", {
        Parent = Objects["TargetHolder"],
        Image = "rbxassetid://110204605000367",
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(NewVector2(21, 21), NewVector2(79, 79)),
        ImageTransparency = 0.65,
        ResampleMode = Enum.ResamplerMode.Pixelated,
        BackgroundTransparency = 1,
        Position = Dim2(0, -21, 0, -21),
        Size = Dim2(1, 42, 1, 42),
        BorderSizePixel = 0,
    })
    Objects["BoxGlowGradient"] = self:CreateObjects("UIGradient", {
        Parent = Objects["BoxGlow"],
        Rotation = 90,
        Color = ColorSequence.new(Color3.fromRGB(0, 0, 0)),
        Transparency = NumSeq({NumKey(0, 0), NumKey(1, 0)}),
    })

    -- Box Fill
    Objects["BoxFill"] = self:CreateObjects("Frame", {
        Parent = Objects["TargetHolder"],
        Visible = false,
        BackgroundTransparency = 0,
        Position = Dim2(0, 0, 0, 0),
        Size = Dim2(1, 0, 1, 0),
        BorderSizePixel = 0,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
    })
    Objects["BoxFillGradient"] = self:CreateObjects("UIGradient", {
        Parent = Objects["BoxFill"],
        Rotation = 90,
        Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
        Transparency = NumSeq({NumKey(0, 1), NumKey(1, 1)}),
    })

    -- Box Outline (Черная обводка толщиной 3)
    Objects["BoxOutlineHolder"] = self:CreateObjects("Frame", {
        Parent = Objects["TargetHolder"],
        Visible = false,
        BackgroundTransparency = 1,
        Position = Dim2(0, 0, 0, 0),
        Size = Dim2(1, 0, 1, 0),
        BorderSizePixel = 0,
    })
    self:CreateObjects("UIStroke", {
        Parent = Objects["BoxOutlineHolder"],
        Thickness = 3,
        LineJoinMode = Enum.LineJoinMode.Miter,
    })

    -- Box Inline (Цветная линия)
    Objects["BoxInlineHolder"] = self:CreateObjects("Frame", {
        Parent = Objects["TargetHolder"],
        Visible = false,
        BackgroundTransparency = 1,
        Position = Dim2(0, -1, 0, -1),
        Size = Dim2(1, 2, 1, 2),
        BorderSizePixel = 0,
    })
    local inlineStroke = self:CreateObjects("UIStroke", {
        Parent = Objects["BoxInlineHolder"],
        Color = Color3.fromRGB(255, 255, 255),
        LineJoinMode = Enum.LineJoinMode.Miter,
        Thickness = 1,
    })
    Objects["BoxInlineGradient"] = self:CreateObjects("UIGradient", {
        Parent = inlineStroke,
        Rotation = 90,
        Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
    })

    -- HEALTH BAR (Идеально подогнан под высоту рамки H + 2)
    Objects["HealthBarOutline"] = self:CreateObjects("Frame", {
        Parent = Objects["TargetHolder"],
        ZIndex = 5,
        Visible = false,
        AnchorPoint = NewVector2(1, 0),
        Position = Dim2(0, -6, 0, -1),
        Size = Dim2(0, 2, 1, 2),
        BorderSizePixel = 0,
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    })
    self:CreateObjects("UIStroke", {
        Parent = Objects["HealthBarOutline"],
        Thickness = 1,
        LineJoinMode = Enum.LineJoinMode.Miter,
        Color = Color3.fromRGB(0, 0, 0),
    })

    Objects["HealthBar"] = self:CreateObjects("Frame", {
        Parent = Objects["HealthBarOutline"],
        ZIndex = 6,
        AnchorPoint = NewVector2(0, 1),
        Position = Dim2(0, 0, 1, 0),
        Size = Dim2(1, 0, 1, 0),
        BorderSizePixel = 0,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
    })
    Objects["HealthBarGradient"] = self:CreateObjects("UIGradient", {
        Parent = Objects["HealthBar"],
        Rotation = 90,
        Color = ColorSequence.new(Table.Bars["Health Bar"].Color),
    })

    Objects["HealthBarText"] = self:CreateObjects("TextLabel", {
        Parent = Objects["HealthBarOutline"],
        FontFace = Syrniki.SmallestPixel,
        TextSize = 10,
        ZIndex = 10,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = "",
        TextXAlignment = Enum.TextXAlignment.Center,
        BorderSizePixel = 0,
        Visible = false,
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.XY,
        AnchorPoint = NewVector2(0.5, 0.5),
        Position = Dim2(0.5, 0, 1, 0),
        TextStrokeTransparency = 0,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
    })

    -- ТЕКСТЫ (Нативный размер 10px для четких пикселей)
    Objects["TargetName"] = CreatePixelLabel(Objects["TopHolder"], Syrniki.SmallestPixel, 10, 2, "", Table.Texts.Name.Color)
    Objects["Distance"] = CreatePixelLabel(Objects["BottomHolder"], Syrniki.SmallestPixel, 10, 1, "", Table.Texts.Distance.Color)
    Objects["Weapon"] = CreatePixelLabel(Objects["BottomHolder"], Syrniki.SmallestPixel, 10, 2, "none", Table.Texts.Weapon.Color)

    Objects["StateFlag"] = CreatePixelLabel(Objects["RightHolder"], Syrniki.SmallestPixel, 10, 1, "Standing", Table.Texts.State.Color, Enum.TextXAlignment.Left)

    Objects["WeaponIcon"] = self:CreateObjects("Frame", {
        Parent = Objects["BottomHolder"],
        LayoutOrder = 3,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        Size = DimOffset(50, 26),
        ZIndex = 5,
    })
end

function Syrniki:CalculateBox(Data)
    local RootPart = Data.RootPart
    if not RootPart then return nil, nil, nil, nil, false end

    local RootScreen, OnScreen = WorldToViewportPoint(Camera, RootPart.Position)
    if not OnScreen or RootScreen.Z <= 0 then return nil, nil, nil, nil, false end

    local BoundingBox = Table.Boxes["Bounding Box"]
    if BoundingBox.Enabled and Data.Character then
        local ScrMinX, ScrMinY = Huge, Huge
        local ScrMaxX, ScrMaxY = -Huge, -Huge
        local HasValidParts = false

        for _, Part in ipairs(Data.Character:GetChildren()) do
            if Part:IsA("BasePart") and Part.Transparency ~= 1 and Part ~= RootPart then
                if not BoundingBox.IncludeAccessories and Part.Parent:IsA("Accessory") then
                    continue
                end
                local PartScreen, PartOnScreen = WorldToViewportPoint(Camera, Part.Position)
                if PartOnScreen and PartScreen.Z > 0 then
                    HasValidParts = true
                    local Cf, Sz = Part.CFrame, Part.Size
                    local HX, HY, HZ = Sz.X * 0.5, Sz.Y * 0.5, Sz.Z * 0.5
                    local RX, UY, LZ = Cf.RightVector, Cf.UpVector, Cf.LookVector
                    local DepthScale = (CachedFocalLength > 0 and CachedFocalLength or (ViewPortY * 0.7)) / PartScreen.Z
                    local Ex = (Abs(RX.X * HX) + Abs(UY.X * HY) + Abs(LZ.X * HZ)) * DepthScale
                    local Ey = (Abs(RX.Y * HX) + Abs(UY.Y * HY) + Abs(LZ.Y * HZ)) * DepthScale

                    if PartScreen.X - Ex < ScrMinX then ScrMinX = PartScreen.X - Ex end
                    if PartScreen.X + Ex > ScrMaxX then ScrMaxX = PartScreen.X + Ex end
                    if PartScreen.Y - Ey < ScrMinY then ScrMinY = PartScreen.Y - Ey end
                    if PartScreen.Y + Ey > ScrMaxY then ScrMaxY = PartScreen.Y + Ey end
                end
            end
        end

        if HasValidParts then
            local PadX, PadY = BoundingBox.BoxX, BoundingBox.BoxY
            local W = (ScrMaxX - ScrMinX) + PadX
            local H = (ScrMaxY - ScrMinY) + PadY
            return W, H, ScrMinX - (PadX * 0.5), ScrMinY - (PadY * 0.5), true
        end
    end

    local Scale = (RootPart.Size.Y * ViewPortY) / (RootScreen.Z * 2)
    local W, H = 3 * Scale, 4.5 * Scale
    return W, H, RootScreen.X - (W * 0.5), RootScreen.Y - (H * 0.5), true
end

function Syrniki:AddTarget(Target)
    local IsPlayer = Target:IsA("Player")
    local BotName = Table.Bots.Name or "bot"
    local IsBot = not IsPlayer and Target.Name == BotName and Target:IsA("Model")
    if not IsPlayer and not IsBot then return end
    if self.Cache[Target] or (IsPlayer and Target == LocalPlayer) then return end

    local Data = {
        Target = Target,
        IsBot = IsBot,
        IsPlayer = IsPlayer,
        Objects = {},
        Conns = {},
        Last = {},
        Character = nil,
        RootPart = nil,
        Humanoid = nil,
        CurrentWeapon = "none",
        ToolInstance = nil,
        WeaponDirty = true,
        IconWeapon = nil,
    }

    self:InitEsp(Data)
    self.Cache[Target] = Data

    local function BindCharacter(char)
        Data.Character = char
        Data.WeaponDirty = true
        if not char then return end
        Data.Conns.ChildAdded = char.ChildAdded:Connect(function() Data.WeaponDirty = true end)
        Data.Conns.ChildRemoved = char.ChildRemoved:Connect(function() Data.WeaponDirty = true end)
    end

    if IsPlayer then
        Data.Conns.CharAdded = Target.CharacterAdded:Connect(BindCharacter)
        if Target.Character then BindCharacter(Target.Character) end
    else
        BindCharacter(Target)
    end
end

function Syrniki:RemoveTarget(Target)
    local Data = self.Cache[Target]
    if not Data then return end
    for _, conn in pairs(Data.Conns) do conn:Disconnect() end
    Clear(Data.Conns)
    if Data.Objects.TargetHolder then
        Data.Objects.TargetHolder:Destroy()
    end
    Clear(Data.Objects)
    self.Cache[Target] = nil
end

function Syrniki:HideTarget(Data)
    local holder = Data.Objects.TargetHolder
    if holder and holder.Visible then
        holder.Visible = false
    end
end

function Syrniki:Update(Target, Data)
    local Objects = Data.Objects
    local BoxesCfg, TextsCfg = Table.Boxes, Table.Texts

    if Data.IsPlayer then
        Data.Character = Target.Character
    end

    local Character = Data.Character
    if not Character or not Character.Parent then
        return self:HideTarget(Data)
    end

    if Table.TeamCheck and Data.IsPlayer and LocalPlayer.Team and Target.Team == LocalPlayer.Team then
        return self:HideTarget(Data)
    end

    local RootPart = Data.RootPart
    if not RootPart or not RootPart.Parent then
        RootPart = Character:FindFirstChild("HumanoidRootPart")
            or Character.PrimaryPart
            or Character:FindFirstChild("Torso")
            or Character:FindFirstChild("UpperTorso")
            or Character:FindFirstChild("Head")
        Data.RootPart = RootPart
    end

    local Humanoid = Data.Humanoid
    if not Humanoid or not Humanoid.Parent then
        Humanoid = Character:FindFirstChildOfClass("Humanoid")
        Data.Humanoid = Humanoid
    end

    if not RootPart or not Humanoid or Humanoid.Health <= 0 then
        return self:HideTarget(Data)
    end

    local Distance = (CameraPosition - RootPart.Position).Magnitude
    if Distance > Table.MaxDistance then
        return self:HideTarget(Data)
    end

    local W, H, X, Y, OnScreen = self:CalculateBox(Data)
    if not OnScreen or not W then
        return self:HideTarget(Data)
    end

    -- Округляем до целых пикселей, исключая смещение на 0.5px
    W = Floor(W + 0.5)
    H = Floor(H + 0.5)
    X = Floor(X + 0.5)
    Y = Floor(Y + 0.5)

    SetProp(Objects.TargetHolder, "Visible", true)

    if Changed(Data, "Pos", X * 100000 + Y) then
        Objects.TargetHolder.Position = DimOffset(X, Y)
    end

    if Changed(Data, "Size", W * 100000 + H) then
        Objects.TargetHolder.Size = DimOffset(W, H)
        Objects.BoxGlow.Size = DimOffset(W + 42, H + 42)
        Objects.HealthBarOutline.Size = DimOffset(2, H + 2)
    end

    -- BOXES
    if BoxesCfg.Enabled then
        local glow = BoxesCfg["Box Glow"]
        SetProp(Objects.BoxGlow, "ImageTransparency", glow.Enabled and 0 or 1)
        if glow.Enabled then
            if Changed(Data, "GlowTop", glow.Top) or Changed(Data, "GlowBot", glow.Bot) then
                Objects.BoxGlowGradient.Color = ColorSequence.new(glow.Top, glow.Bot)
            end
            local t1, t2 = glow.Transparency[1], glow.Transparency[2]
            if Changed(Data, "GlowT1", t1) or Changed(Data, "GlowT2", t2) then
                Objects.BoxGlowGradient.Transparency = NumSeq({NumKey(0, t1), NumKey(1, t2)})
            end
        end

        SetProp(Objects.BoxOutlineHolder, "Visible", true)
        SetProp(Objects.BoxInlineHolder, "Visible", true)
        if Changed(Data, "GradTop", BoxesCfg.Gradients.Top) or Changed(Data, "GradBot", BoxesCfg.Gradients.Bot) then
            Objects.BoxInlineGradient.Color = ColorSequence.new(BoxesCfg.Gradients.Top, BoxesCfg.Gradients.Bot)
        end

        local fill = BoxesCfg.Filled
        SetProp(Objects.BoxFill, "Visible", fill.Enabled)
        if fill.Enabled then
            if Changed(Data, "FillTop", fill.Top) or Changed(Data, "FillBot", fill.Bot) then
                Objects.BoxFillGradient.Color = ColorSequence.new(fill.Top, fill.Bot)
            end
            local t1, t2 = fill.Transparency[1], fill.Transparency[2]
            if Changed(Data, "FillT1", t1) or Changed(Data, "FillT2", t2) then
                Objects.BoxFillGradient.Transparency = NumSeq({NumKey(0, t1), NumKey(1, t2)})
            end
        end
    else
        SetProp(Objects.BoxGlow, "ImageTransparency", 1)
        SetProp(Objects.BoxOutlineHolder, "Visible", false)
        SetProp(Objects.BoxInlineHolder, "Visible", false)
        SetProp(Objects.BoxFill, "Visible", false)
    end

    -- NAME
    SetProp(Objects.TargetName, "Visible", TextsCfg.Name.Enabled)
    if TextsCfg.Name.Enabled then
        local name = Data.IsBot and "Bot" or (Target.DisplayName or Target.Name)
        if Changed(Data, "Name", name) then Objects.TargetName.Text = name end
        if Changed(Data, "NameColor", TextsCfg.Name.Color) then Objects.TargetName.TextColor3 = TextsCfg.Name.Color end
    end

    -- DISTANCE
    SetProp(Objects.Distance, "Visible", TextsCfg.Distance.Enabled)
    if TextsCfg.Distance.Enabled then
        local d = Floor(Distance)
        if Changed(Data, "Dist", d) then Objects.Distance.Text = Format("%d st", d) end
        if Changed(Data, "DistColor", TextsCfg.Distance.Color) then Objects.Distance.TextColor3 = TextsCfg.Distance.Color end
    end

    -- HEALTH BAR
    local HealthCfg = Table.Bars["Health Bar"]
    SetProp(Objects.HealthBarOutline, "Visible", HealthCfg.Enabled)
    if HealthCfg.Enabled then
        local health = Humanoid.Health
        local maxHealth = math.max(Humanoid.MaxHealth, 1)
        local ratio = Clamp(health / maxHealth, 0, 1)

        if Changed(Data, "Ratio", ratio) then
            Objects.HealthBar.Size = Dim2(1, 0, ratio, 0)
        end
        if Changed(Data, "HealthColor", HealthCfg.Color) then
            Objects.HealthBarGradient.Color = ColorSequence.new(HealthCfg.Color)
        end

        if ratio < 1 then
            SetProp(Objects.HealthBarText, "Visible", true)
            local hp = Floor(health)
            if Changed(Data, "HP", hp) then
                Objects.HealthBarText.Text = Format("%d", hp)
                Objects.HealthBarText.Position = Dim2(0.5, 0, 1 - ratio, 0)
            end
        else
            SetProp(Objects.HealthBarText, "Visible", false)
        end
    end

    -- STATE
    SetProp(Objects.StateFlag, "Visible", TextsCfg.State.Enabled)
    if TextsCfg.State.Enabled then
        local st = Humanoid:GetState()
        local text = "Standing"
        if st == Enum.HumanoidStateType.Jumping or st == Enum.HumanoidStateType.Freefall then
            text = "Jumping"
        elseif Humanoid.MoveDirection.Magnitude > 0 then
            text = "Walking"
        end
        if Changed(Data, "State", text) then Objects.StateFlag.Text = text end
        if Changed(Data, "StateColor", TextsCfg.State.Color) then Objects.StateFlag.TextColor3 = TextsCfg.State.Color end
    end

    -- WEAPON & WEAPON ICON
    if Data.WeaponDirty then
        local tool = Character:FindFirstChildOfClass("Tool")
        Data.CurrentWeapon = tool and tool.Name or "none"
        Data.ToolInstance = tool
        Data.WeaponDirty = false
    end

    local weapon = Data.CurrentWeapon
    local hasWeapon = weapon ~= "none"
    local iconCfg = TextsCfg.WeaponIcon
    local showIcon = iconCfg and iconCfg.Enabled and hasWeapon
    local showText = TextsCfg.Weapon.Enabled and hasWeapon and not showIcon

    SetProp(Objects.Weapon, "Visible", showText)
    if showText then
        if Changed(Data, "Weapon", weapon) then Objects.Weapon.Text = weapon end
        if Changed(Data, "WeaponColor", TextsCfg.Weapon.Color) then Objects.Weapon.TextColor3 = TextsCfg.Weapon.Color end
    end

    if showIcon then
        local iconSize = iconCfg.Size or 26
        if Changed(Data, "IconSize", iconSize) then
            Objects.WeaponIcon.Size = DimOffset(Floor(iconSize * 1.9), iconSize)
        end
        if Data.IconWeapon ~= weapon then
            Data.IconWeapon = weapon
            Objects.WeaponIcon:ClearAllChildren()
            local vp = GetWeaponViewport(weapon, Data.ToolInstance)
            if vp then
                vp.Size = Dim2(1, 0, 1, 0)
                vp.Position = Dim2(0, 0, 0, 0)
                vp.BackgroundTransparency = 1
                vp.BorderSizePixel = 0
                vp.ZIndex = 10
                vp.Visible = true
                vp.Parent = Objects.WeaponIcon
            end
        end
        SetProp(Objects.WeaponIcon, "Visible", #Objects.WeaponIcon:GetChildren() > 0)
    elseif Objects.WeaponIcon.Visible or Data.IconWeapon then
        Objects.WeaponIcon.Visible = false
        Objects.WeaponIcon:ClearAllChildren()
        Data.IconWeapon = nil
    end
end

function Syrniki:Load()
    if self.Loaded then return self end
    self.Loaded = true

    CameraCache()
    self:CreateHolder()

    for _, Player in ipairs(Players:GetPlayers()) do
        self:AddTarget(Player)
    end

    self.Threads.PlayerAdded = Players.PlayerAdded:Connect(function(Player)
        self:AddTarget(Player)
    end)
    self.Threads.PlayerRemoving = Players.PlayerRemoving:Connect(function(Player)
        self:RemoveTarget(Player)
    end)

    self.PreRender = RunService.RenderStepped:Connect(function()
        if not Table.Enabled then
            for _, Data in pairs(self.Cache) do
                self:HideTarget(Data)
            end
            return
        end

        if Table.LimitFPS and Table.LimitFPS > 0 then
            local now = osClock()
            if now - self.LastRenderTime < (1 / Table.LimitFPS) then return end
            self.LastRenderTime = now
        end

        Camera = Workspace.CurrentCamera
        if not Camera then return end
        CameraCache()
        CameraPosition = Camera.CFrame.Position

        for Target, Data in pairs(self.Cache) do
            self:Update(Target, Data)
        end
    end)

    self.Threads.Watchdog = task.spawn(function()
        while self.Loaded do
            task.wait(2.5)
            if not self.Holder or not self.Holder.Parent then
                self:CreateHolder()
                for _, Data in pairs(self.Cache) do
                    if Data.Objects.TargetHolder then
                        Data.Objects.TargetHolder.Parent = self.Holder
                    end
                end
            end
            for _, Player in ipairs(Players:GetPlayers()) do
                if Player ~= LocalPlayer and not self.Cache[Player] then
                    self:AddTarget(Player)
                end
            end
            if Table.Bots.Enabled then
                local botName = Table.Bots.Name or "bot"
                for _, obj in ipairs(Workspace:GetChildren()) do
                    if obj:IsA("Model") and obj.Name == botName and not self.Cache[obj] then
                        self:AddTarget(obj)
                    end
                end
            end
        end
    end)

    return self
end

function Syrniki:Unload()
    self.Loaded = false
    if self.PreRender then
        self.PreRender:Disconnect()
        self.PreRender = nil
    end
    for Target in pairs(self.Cache) do
        self:RemoveTarget(Target)
    end
    for _, conn in pairs(self.Threads) do
        if typeof(conn) == "thread" then
            pcall(task.cancel, conn)
        elseif conn.Disconnect then
            conn:Disconnect()
        end
    end
    Clear(self.Threads)
    if self.Holder then
        self.Holder:Destroy()
        self.Holder = nil
    end
    for _, vp in pairs(ViewportCache) do
        if vp then vp:Destroy() end
    end
    Clear(ViewportCache)
    Clear(self.Cache)
end

return Syrniki
