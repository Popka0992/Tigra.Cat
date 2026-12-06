local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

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
            Color = Color3.fromRGB(255, 255, 255)
        }
    },
    Texts = {
        Name = {
            Enabled = true,
            Color = Color3.fromRGB(255, 255, 255)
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
            Size = 26
        },
        State = {
            Enabled = false,
            Color = Color3.fromRGB(255, 255, 255)
        }
    }
}

local PixelFont
local fontTtf = "smallest_pixel-7.ttf"
local fontJson = "smallest_pixel-7.font"

if writefile and readfile and isfile and getcustomasset then
    if not isfile(fontTtf) then
        local s, data = pcall(function()
            return game:HttpGet("https://raw.githubusercontent.com/i77lhm/storage/main/fonts/smallest_pixel-7.ttf")
        end)
        if s and data and #data > 0 then
            writefile(fontTtf, data)
        end
    end

    if not isfile(fontJson) then
        local config = HttpService:JSONEncode({
            name = "SmallestPixel",
            faces = {
                {
                    name = "Regular",
                    weight = 400,
                    style = "normal",
                    assetId = getcustomasset(fontTtf)
                }
            }
        })
        writefile(fontJson, config)
    end

    local s, loaded = pcall(function()
        return Font.new(getcustomasset(fontJson))
    end)
    if s and loaded then
        PixelFont = loaded
    end
end

if not PixelFont then
    local s, fallback = pcall(function()
        return Font.fromId(12187377099)
    end)
    if s and fallback then
        PixelFont = fallback
    end
end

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

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SyrnikiEsp"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999999
ScreenGui.Parent = getContainer()

local Cache = {}
local Connections = {}
local lastFrameTime = 0

local function applyLabelStyle(label)
    if PixelFont then
        label.FontFace = PixelFont
    else
        label.Font = Enum.Font.Code
    end
    label.TextSize = 9
    label.TextStrokeTransparency = 0
    label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.TextYAlignment = Enum.TextYAlignment.Center
end

local function createEspBox(player)
    local holder = Instance.new("Frame")
    holder.Name = player.Name
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.Visible = false
    holder.Parent = ScreenGui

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

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "NameLabel"
    nameLabel.AnchorPoint = Vector2.new(0.5, 1)
    nameLabel.Position = UDim2.new(0.5, 0, 0, -3)
    nameLabel.Size = UDim2.new(0, 200, 0, 9)
    nameLabel.ZIndex = 5
    applyLabelStyle(nameLabel)
    nameLabel.Parent = holder

    local distLabel = Instance.new("TextLabel")
    distLabel.Name = "DistanceLabel"
    distLabel.AnchorPoint = Vector2.new(0.5, 0)
    distLabel.Position = UDim2.new(0.5, 0, 1, 3)
    distLabel.Size = UDim2.new(0, 200, 0, 9)
    distLabel.ZIndex = 5
    applyLabelStyle(distLabel)
    distLabel.Parent = holder

    local weaponLabel = Instance.new("TextLabel")
    weaponLabel.Name = "WeaponLabel"
    weaponLabel.AnchorPoint = Vector2.new(0.5, 0)
    weaponLabel.Position = UDim2.new(0.5, 0, 1, 13)
    weaponLabel.Size = UDim2.new(0, 200, 0, 9)
    weaponLabel.ZIndex = 5
    applyLabelStyle(weaponLabel)
    weaponLabel.Parent = holder

    local stateLabel = Instance.new("TextLabel")
    stateLabel.Name = "StateLabel"
    stateLabel.AnchorPoint = Vector2.new(0, 0)
    stateLabel.Position = UDim2.new(1, 4, 0, 0)
    stateLabel.Size = UDim2.new(0, 100, 0, 9)
    stateLabel.ZIndex = 5
    applyLabelStyle(stateLabel)
    stateLabel.TextXAlignment = Enum.TextXAlignment.Left
    stateLabel.Parent = holder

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
        NameLabel = nameLabel,
        DistanceLabel = distLabel,
        WeaponLabel = weaponLabel,
        StateLabel = stateLabel
    }
end

local function destroyPlayerEsp(player)
    if Cache[player] then
        Cache[player].Holder:Destroy()
        Cache[player] = nil
    end
end

local function updateEsp()
    if Esp.Table.LimitFPS > 0 then
        local now = os.clock()
        if now - lastFrameTime < (1 / Esp.Table.LimitFPS) then
            return
        end
        lastFrameTime = now
    end

    if not Esp.Table.Enabled then
        for _, obj in pairs(Cache) do
            obj.Holder.Visible = false
        end
        return
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end

        local obj = Cache[player]
        if not obj then
            createEspBox(player)
            obj = Cache[player]
        end

        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")

        if not (char and root and hum and hum.Health > 0) then
            obj.Holder.Visible = false
            continue
        end

        if Esp.Table.TeamCheck and player.Team and LocalPlayer.Team and player.Team == LocalPlayer.Team then
            obj.Holder.Visible = false
            continue
        end

        if not Esp.Table.Bots.Enabled and string.find(string.lower(player.Name), string.lower(Esp.Table.Bots.Name)) then
            obj.Holder.Visible = false
            continue
        end

        local dist = (root.Position - Camera.CFrame.Position).Magnitude
        if dist > Esp.Table.MaxDistance then
            obj.Holder.Visible = false
            continue
        end

        local cf = root.CFrame
        local topOff = 1.8 + Esp.Table.Boxes["Bounding Box"].BoxY
        local botOff = -3
        local topWorld = (cf * CFrame.new(0, topOff, 0)).Position
        local botWorld = (cf * CFrame.new(0, botOff, 0)).Position

        local topVp, topOn = Camera:WorldToViewportPoint(topWorld)
        local botVp, botOn = Camera:WorldToViewportPoint(botWorld)

        if not (topOn or botOn) or topVp.Z <= 0 then
            obj.Holder.Visible = false
            continue
        end

        local H = math.abs(botVp.Y - topVp.Y)
        local W = H * 0.6 + Esp.Table.Boxes["Bounding Box"].BoxX

        W = math.floor(W)
        if W % 2 ~= 0 then W = W + 1 end
        H = math.floor(H)
        if H % 2 ~= 0 then H = H + 1 end

        if W < 4 or H < 4 then
            obj.Holder.Visible = false
            continue
        end

        local midX = math.floor(topVp.X)
        local midY = math.floor((topVp.Y + botVp.Y) * 0.5)
        local posX = midX - math.floor(W * 0.5)
        local posY = midY - math.floor(H * 0.5)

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
            local scale = math.clamp(math.min(W, H) / 120, 0.08, 0.3)
            local pad = math.max(2, math.round(20 * scale))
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

        if Esp.Table.Bars["Health Bar"].Enabled then
            obj.HealthOutline.Position = UDim2.new(0, -6, 0, -1)
            obj.HealthOutline.Size = UDim2.new(0, 4, 0, H + 2)
            obj.HealthBg.Size = UDim2.new(0, 2, 0, H)
            local maxHp = hum.MaxHealth
            local curHp = math.clamp(hum.Health, 0, maxHp)
            local ratio = maxHp > 0 and (curHp / maxHp) or 0
            obj.HealthBar.Size = UDim2.new(1, 0, ratio, 0)
            obj.HealthBar.BackgroundColor3 = Esp.Table.Bars["Health Bar"].Color
            obj.HealthOutline.Visible = true
        else
            obj.HealthOutline.Visible = false
        end

        local textCfg = Esp.Table.Texts

        if textCfg.Name.Enabled then
            obj.NameLabel.Text = player.DisplayName or player.Name
            obj.NameLabel.TextColor3 = textCfg.Name.Color
            obj.NameLabel.Visible = true
        else
            obj.NameLabel.Visible = false
        end

        local nextBottomOffset = 3

        if textCfg.Distance.Enabled then
            obj.DistanceLabel.Position = UDim2.new(0.5, 0, 1, nextBottomOffset)
            obj.DistanceLabel.Text = tostring(math.floor(dist)) .. " ST"
            obj.DistanceLabel.TextColor3 = textCfg.Distance.Color
            obj.DistanceLabel.Visible = true
            nextBottomOffset = nextBottomOffset + 10
        else
            obj.DistanceLabel.Visible = false
        end

        if textCfg.Weapon.Enabled then
            local tool = char:FindFirstChildOfClass("Tool")
            obj.WeaponLabel.Position = UDim2.new(0.5, 0, 1, nextBottomOffset)
            obj.WeaponLabel.Text = tool and tool.Name or "None"
            obj.WeaponLabel.TextColor3 = textCfg.Weapon.Color
            obj.WeaponLabel.Visible = true
        else
            obj.WeaponLabel.Visible = false
        end

        if textCfg.State.Enabled then
            obj.StateLabel.Text = hum:GetState().Name
            obj.StateLabel.TextColor3 = textCfg.State.Color
            obj.StateLabel.Visible = true
        else
            obj.StateLabel.Visible = false
        end
    end
end

function Esp:Load()
    if Connections.Render then return end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            createEspBox(player)
        end
    end

    Connections.PlayerAdded = Players.PlayerAdded:Connect(function(player)
        createEspBox(player)
    end)

    Connections.PlayerRemoving = Players.PlayerRemoving:Connect(function(player)
        destroyPlayerEsp(player)
    end)

    Connections.Render = RunService.RenderStepped:Connect(updateEsp)
end

function Esp:Unload()
    for key, conn in pairs(Connections) do
        conn:Disconnect()
        Connections[key] = nil
    end

    for player in pairs(Cache) do
        destroyPlayerEsp(player)
    end

    if ScreenGui then
        ScreenGui:Destroy()
    end
end

return Esp
