--=============================================================
--  🦜 Tiendas Ara HUB · Jailbreak  ·  v3.0.0
--  Aimbot · ESP multirol + esqueletos · Fly anti-rubberband · Noclip
--  LocalScript / ejecutor
--
--  RightShift menú · Z aimbot · X ESP · V fly · N noclip (todo rebindable)
--  Clic derecho sobre un bind = borrarlo
--=============================================================
if getgenv then
    local prev = getgenv().AraHub
    if type(prev) == "table" and type(prev.Unload) == "function" then pcall(prev.Unload) end
end

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Workspace        = game:GetService("Workspace")

local UIS = UserInputService
local LP  = Players.LocalPlayer
local V3  = Vector3.new
local V2  = Vector2.new

local getCam = Workspace.CurrentCamera and function() return Workspace.CurrentCamera end or function() return nil end

local guiParent = (gethui and gethui()) or game:GetService("CoreGui")

--// ============ CONEXIONES ============
local Conn = {}
local function bind(signal, fn)
    local c = signal:Connect(fn)
    Conn[#Conn + 1] = c
    return c
end

--// ============ BYPASS BASE ============
local function hardenCharacter(char)
    pcall(function()
        local hum = char:WaitForChild("Humanoid", 5)
        if hum and sethiddenproperty then sethiddenproperty(hum, "MaxSlopeAngle", 90) end
    end)
end
if LP.Character then hardenCharacter(LP.Character) end
bind(LP.CharacterAdded, hardenCharacter)

--// ============ TEMA ============
local Theme = {
    Bg        = Color3.fromRGB(10, 12, 17),
    Panel     = Color3.fromRGB(20, 24, 32),
    Row       = Color3.fromRGB(27, 32, 42),
    RowHover  = Color3.fromRGB(37, 44, 57),
    Stroke    = Color3.fromRGB(46, 54, 70),
    Text      = Color3.fromRGB(234, 240, 248),
    Sub       = Color3.fromRGB(134, 147, 166),
    Accent    = Color3.fromRGB(255, 138, 61),
    On        = Color3.fromRGB(14, 17, 22),
    Off       = Color3.fromRGB(52, 60, 76),
    Good      = Color3.fromRGB(63, 185, 80),
    Bad       = Color3.fromRGB(248, 81, 73),
    Bone      = Color3.fromRGB(235, 240, 250),
}

--// ============ ROLES ============
local ROLES = {
    Prisoner = { label = "Prisionero", color = Color3.fromRGB(255, 165, 55), match = { "prison" } },
    Criminal = { label = "Criminal",   color = Color3.fromRGB(245, 66, 66),  match = { "crim" } },
    Police   = { label = "Policia",    color = Color3.fromRGB(70, 155, 255), match = { "police", "cop" } },
}
local ROLE_ORDER = { "Prisoner", "Criminal", "Police" }

--// ============ CONFIG ============
local Config = {
    MenuKey = Enum.KeyCode.RightShift,
    Aim  = { Enabled = false, Key = Enum.KeyCode.Z, Role = "Todos", FOV = 140, Smooth = 0.30 },
    ESP  = {
        Enabled = false, Key = Enum.KeyCode.X,
        Roles = { Prisoner = true, Criminal = true, Police = true },
        SkelEnabled = false,
        Skel = { Prisoner = true, Criminal = true, Police = true },
        Names = true, Dist = true, Health = true, MaxDist = 900,
    },
    Fly    = { Enabled = false, Key = Enum.KeyCode.V, Speed = 90 },
    Noclip = { Enabled = false, Key = Enum.KeyCode.N },
}

local function new(class, props, parent)
    local i = Instance.new(class)
    for k, v in pairs(props) do i[k] = v end
    i.Parent = parent
    return i
end

--// ============ GUI ============
local Screen = new("ScreenGui", {
    Name = "AraHub", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 2147483000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, guiParent)

local Main = new("Frame", {
    Size = UDim2.fromOffset(364, 528),
    Position = UDim2.fromOffset(48, 100),
    BackgroundColor3 = Theme.Bg, BorderSizePixel = 0, ClipsDescendants = true,
}, Screen)
new("UICorner", { CornerRadius = UDim.new(0, 12) }, Main)
new("UIStroke", { Color = Theme.Stroke, Thickness = 1 }, Main)

-- fondo
local BgImage = new("ImageLabel", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    Image = "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcT-5i-vbKQdx7doIPc0_Ho9VvpHme449AqV1TnpsZqoleDAsNd0x3GSi-o&s=10",
    ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.62, ZIndex = 1,
}, Main)
new("UICorner", { CornerRadius = UDim.new(0, 12) }, BgImage)
new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Bg,
    BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 2,
}, Main)

local Header = new("Frame", {
    Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Theme.Panel,
    BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 3,
}, Main)
new("UICorner", { CornerRadius = UDim.new(0, 12) }, Header)
new("Frame", {
    Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -18),
    BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.15,
    BorderSizePixel = 0, ZIndex = 3,
}, Header)
new("Frame", {
    Size = UDim2.new(0, 3, 0, 22), Position = UDim2.fromOffset(0, 12),
    BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, ZIndex = 4,
}, Header)

new("TextLabel", {
    Text = "🦜 Tiendas Ara HUB", Size = UDim2.new(1, -84, 0, 18), Position = UDim2.fromOffset(14, 7),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 14,
    TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
}, Header)
new("TextLabel", {
    Text = "Jailbreak · v3 · esqueletos · fly · noclip", Size = UDim2.new(1, -84, 0, 14),
    Position = UDim2.fromOffset(14, 25), BackgroundTransparency = 1,
    Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Theme.Sub,
    TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
}, Header)

local HideBtn = new("TextButton", {
    Text = "—", Size = UDim2.fromOffset(26, 24), Position = UDim2.new(1, -34, 0, 11),
    BackgroundColor3 = Theme.Row, TextColor3 = Theme.Text, Font = Enum.Font.GothamBold,
    TextSize = 14, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 4,
}, Header)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, HideBtn)

local Body = new("ScrollingFrame", {
    Size = UDim2.new(1, -16, 1, -58), Position = UDim2.fromOffset(8, 52),
    BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3,
    ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent,
    CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, Main)
new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, Body)
new("UIPadding", { PaddingBottom = UDim.new(0, 8) }, Body)

local dragging, dragStart, startPos
bind(Header.InputBegan, function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging, dragStart, startPos = true, i.Position, Main.Position
    end
end)
bind(UIS.InputChanged, function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - dragStart
        Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
bind(UIS.InputEnded, function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

--// ============ WIDGETS ============
local function section(text)
    local f = new("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1 }, Body)
    local bar = new("Frame", {
        Size = UDim2.new(0, 3, 0, 13), Position = UDim2.fromOffset(0, 6),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
    }, f)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
    new("TextLabel", {
        Text = text, Size = UDim2.new(1, -10, 1, 0), Position = UDim2.fromOffset(10, 0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left,
    }, f)
    return f
end

local function row(text, height, pad)
    height = height or 32
    pad = pad or 10
    local f = new("Frame", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = Theme.Row, BorderSizePixel = 0,
    }, Body)
    new("UICorner", { CornerRadius = UDim.new(0, 7) }, f)
    new("UIStroke", { Color = Theme.Stroke, Thickness = 1, Transparency = 0.5 }, f)
    local centered = height <= 38
    local lbl = new("TextLabel", {
        Text = text,
        Size = centered and UDim2.new(1, -pad - 100, 1, 0) or UDim2.new(1, -pad - 10, 0, 18),
        Position = centered and UDim2.fromOffset(pad, 0) or UDim2.fromOffset(pad, 8),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12,
        TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = centered and Enum.TextYAlignment.Center or Enum.TextYAlignment.Top,
    }, f)
    bind(f.MouseEnter, function()
        TweenService:Create(f, TweenInfo.new(0.12), { BackgroundColor3 = Theme.RowHover }):Play()
    end)
    bind(f.MouseLeave, function()
        TweenService:Create(f, TweenInfo.new(0.12), { BackgroundColor3 = Theme.Row }):Play()
    end)
    return f, lbl
end

local function toggleWidget(parent, get, set)
    local track = new("Frame", {
        Size = UDim2.fromOffset(38, 20), Position = UDim2.new(1, -9, 0.5, 0),
        AnchorPoint = V2(1, 0.5), BackgroundColor3 = Theme.Off, BorderSizePixel = 0,
    }, parent)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 2, 0.5, 0),
        AnchorPoint = V2(0, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, track)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
    local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, track)

    local function render(v)
        TweenService:Create(track, TweenInfo.new(0.15), { BackgroundColor3 = v and Theme.Accent or Theme.Off }):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = v and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        }):Play()
    end
    bind(btn.MouseButton1Click, function() set(not get()) end)
    render(get())
    return { render = render }
end

-- checkbox mejorada
local function checkWidget(parent, get, set, color, glyph)
    local box = new("Frame", {
        Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -10, 0.5, 0),
        AnchorPoint = V2(1, 0.5), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
    }, parent)
    new("UICorner", { CornerRadius = UDim.new(0, 6) }, box)
    local stroke = new("UIStroke", { Color = Theme.Stroke, Thickness = 1.5 }, box)
    local mark = new("TextLabel", {
        Text = glyph or "✓", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Theme.On, Visible = false,
    }, box)
    local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, box)

    local function render()
        local v = get()
        TweenService:Create(box, TweenInfo.new(0.14), {
            BackgroundColor3 = v and color or Theme.Panel,
            Size = v and UDim2.fromOffset(24, 24) or UDim2.fromOffset(22, 22),
        }):Play()
        stroke.Color = v and color or Theme.Stroke
        mark.Visible = v
        mark.TextColor3 = v and Theme.On or Theme.On
    end
    bind(btn.MouseButton1Click, function() set(not get()) end)
    bind(box.MouseEnter, function()
        if not get() then stroke.Color = Theme.Accent end
    end)
    bind(box.MouseLeave, function()
        if not get() then stroke.Color = Theme.Stroke end
    end)
    render()
    return { render = render }
end

local listening = nil
local keyName = function(k) return k and k.Name or "—" end

local function keybindWidget(parent, get, set)
    local b = new("TextButton", {
        Text = keyName(get()), Size = UDim2.fromOffset(60, 20), Position = UDim2.new(1, -54, 0.5, 0),
        AnchorPoint = V2(1, 0.5), BackgroundColor3 = Theme.Panel, TextColor3 = Theme.Sub,
        Font = Enum.Font.GothamBold, TextSize = 11, BorderSizePixel = 0, AutoButtonColor = false,
    }, parent)
    new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)

    local function render()
        b.Text = keyName(get())
        b.TextColor3 = (listening and listening.btn == b) and Theme.Accent or Theme.Sub
    end
    bind(b.MouseButton1Click, function()
        if listening then listening.render() end
        listening = { btn = b, set = set, render = render }
        b.Text = "pulsa..."
        b.TextColor3 = Theme.Accent
    end)
    bind(b.MouseButton2Click, function()
        set(nil)
        if listening and listening.btn == b then listening = nil end
        render()
    end)
    render()
    return { render = render }
end

local function sliderWidget(parent, min, max, get, set)
    local valueLabel = new("TextLabel", {
        Size = UDim2.fromOffset(52, 16), Position = UDim2.new(1, -10, 0, 7), AnchorPoint = V2(1, 0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Right,
    }, parent)

    local bar = new("Frame", {
        Size = UDim2.new(1, -20, 0, 5), Position = UDim2.new(0, 10, 1, -11),
        BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
    }, parent)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
    local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, bar)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
    local dot = new("Frame", {
        Size = UDim2.fromOffset(10, 10), AnchorPoint = V2(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, bar)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)

    local function render(v)
        local a = math.clamp((v - min) / (max - min), 0, 1)
        fill.Size = UDim2.fromScale(a, 1)
        dot.Position = UDim2.new(a, 0, 0.5, 0)
        valueLabel.Text = tostring(math.floor(v + 0.5))
    end
    local function fromX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local v = min + (max - min) * rel
        set(v)
        render(v)
    end
    local held = false
    bind(bar.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            held = true
            fromX(i.Position.X)
        end
    end)
    bind(UIS.InputChanged, function(i)
        if held and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            fromX(i.Position.X)
        end
    end)
    bind(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            held = false
        end
    end)
    render(get())
    return { render = function() render(get()) end }
end

local function segmentWidget(parent, options, get, set)
    local holder = new("Frame", {
        Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 29), BackgroundTransparency = 1,
    }, parent)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, holder)

    local buttons = {}
    local function render()
        for value, b in pairs(buttons) do
            local on = (get() == value)
            b.BackgroundColor3 = on and Theme.Accent or Theme.Panel
            b.TextColor3 = on and Theme.On or Theme.Sub
            b.Font = on and Enum.Font.GothamBold or Enum.Font.Gotham
        end
    end

    for _, opt in ipairs(options) do
        local b = new("TextButton", {
            Text = opt.label, Size = UDim2.new(1 / #options, -3, 1, 0),
            BackgroundColor3 = Theme.Panel, TextColor3 = Theme.Sub, Font = Enum.Font.Gotham,
            TextSize = 11, BorderSizePixel = 0, AutoButtonColor = false,
        }, holder)
        new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
        buttons[opt.value] = b
        bind(b.MouseButton1Click, function()
            set(opt.value)
            render()
        end)
    end

    render()
    return { render = render }
end

local function caption(text)
    return new("TextLabel", {
        Text = text, Size = UDim2.new(1, -8, 0, 15), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Theme.Sub,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
    }, Body)
end

--// ============ ROLES ============
local function roleOf(plr)
    local t = plr.Team and plr.Team.Name
    if not t then return nil end
    t = t:lower()
    for _, key in ipairs(ROLE_ORDER) do
        for _, pat in ipairs(ROLES[key].match) do
            if t:find(pat, 1, true) then return key end
        end
    end
    return nil
end

local function roleColor(role)
    local r = role and ROLES[role]
    return r and r.color or Color3.fromRGB(210, 210, 210)
end

local function isAlive(plr)
    local char = plr.Character
    if not char or not char.Parent then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") ~= nil
end

local function passesESP(plr)
    local r = roleOf(plr)
    return r ~= nil and Config.ESP.Roles[r] == true
end

local function passesAim(plr)
    if Config.Aim.Role == "Todos" then return roleOf(plr) ~= nil end
    return roleOf(plr) == Config.Aim.Role
end

--// ============ ESP ============
local espData = {}
local espCounter = nil
local roleCounters = {}

local function destroyESP(plr)
    local d = espData[plr]
    if not d then return end
    espData[plr] = nil
    if d.hl then pcall(function() d.hl:Destroy() end) end
    if d.bb then pcall(function() d.bb:Destroy() end) end
end

local function clearAllESP()
    for plr in pairs(espData) do destroyESP(plr) end
end

local function createESP(plr, role)
    if plr == LP or espData[plr] then return end
    local char = plr.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local col = roleColor(role)

    local hl
    pcall(function()
        hl = Instance.new("Highlight")
        hl.Adornee = char
        hl.FillColor = col
        hl.OutlineColor = col
        hl.FillTransparency = 0.75
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = char
    end)

    local bb = Instance.new("BillboardGui")
    bb.Name = "AraESP"
    bb.Size = UDim2.fromOffset(200, 50)
    bb.StudsOffset = V3(0, 3.3, 0)
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.MaxDistance = Config.ESP.MaxDist
    bb.Parent = hrp

    local nameLbl = new("TextLabel", {
        Text = plr.Name, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = col, TextStrokeTransparency = 0.3,
    }, bb)
    local distLbl = new("TextLabel", {
        Text = "", Size = UDim2.new(1, 0, 0, 13), Position = UDim2.fromOffset(0, 16),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11,
        TextColor3 = Color3.fromRGB(238, 238, 238), TextStrokeTransparency = 0.3,
    }, bb)

    local barBg = new("Frame", {
        Size = UDim2.new(1, -60, 0, 3), Position = UDim2.new(0.5, 0, 0, 32),
        AnchorPoint = V2(0.5, 0), BackgroundColor3 = Color3.fromRGB(25, 25, 25),
        BorderSizePixel = 0, Visible = Config.ESP.Health,
    }, bb)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, barBg)
    local healthFill = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Good, BorderSizePixel = 0,
    }, barBg)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, healthFill)

    espData[plr] = {
        char = char, role = role, hl = hl, bb = bb,
        nameLbl = nameLbl, distLbl = distLbl,
        healthBar = barBg, healthFill = healthFill,
    }
end

--// ============ ESQUELETOS ============
local skelData = {}
local hasDrawing = type(Drawing) == "table" and type(Drawing.new) == "function"

local function destroySkel(plr)
    local d = skelData[plr]
    if not d then return end
    skelData[plr] = nil
    for _, j in ipairs(d.joints) do
        if j.line then pcall(function() j.line:Remove() end) end
        if j.beam then pcall(function() j.beam:Destroy() end) end
        if j.a0 then pcall(function() j.a0:Destroy() end) end
        if j.a1 then pcall(function() j.a1:Destroy() end) end
    end
end

local function clearAllSkel()
    for plr in pairs(skelData) do destroySkel(plr) end
end

local function createSkel(plr, role)
    if plr == LP or skelData[plr] then return end
    local char = plr.Character
    if not char then return end

    local col = roleColor(role)
    local d = { char = char, role = role, joints = table.create(16) }

    for _, obj in ipairs(char:GetDescendants()) do
        if obj:IsA("Motor6D") and obj.Part0 and obj.Part1 then
            local j = { p0 = obj.Part0, p1 = obj.Part1 }
            if hasDrawing then
                local line = Drawing.new("Line")
                line.Color = col
                line.Thickness = 1
                line.Transparency = 0.85
                line.Visible = false
                j.line = line
            else
                local a0 = Instance.new("Attachment")
                local a1 = Instance.new("Attachment")
                a0.Parent, a1.Parent = j.p0, j.p1
                local beam = Instance.new("Beam")
                beam.Attachment0 = a0
                beam.Attachment1 = a1
                beam.Color = ColorSequence.new(col)
                beam.Width0, beam.Width1 = 0.09, 0.09
                beam.FaceCamera = true
                beam.Parent = j.p0
                j.a0, j.a1, j.beam = a0, a1, beam
            end
            d.joints[#d.joints + 1] = j
        end
    end

    skelData[plr] = d
end

bind(RunService.RenderStepped, function()
    if next(skelData) == nil then return end
    local cam = getCam()
    if not cam then return end
    for plr, d in pairs(skelData) do
        local char = plr.Character
        if not char then
            destroySkel(plr)
        elseif d.joints[1] and d.joints[1].line then
            for _, j in ipairs(d.joints) do
                local p0, p1 = j.p0, j.p1
                if p0.Parent and p1.Parent then
                    local a, onA = cam:WorldToViewportPoint(p0.Position)
                    local b, onB = cam:WorldToViewportPoint(p1.Position)
                    if onA and onB and a.Z > 0 and b.Z > 0 then
                        j.line.From = V2(a.X, a.Y)
                        j.line.To = V2(b.X, b.Y)
                        j.line.Visible = true
                    else
                        j.line.Visible = false
                    end
                else
                    j.line.Visible = false
                end
            end
        end
    end
end)

--// ============ RECONCILIACIÓN ============
local function reconcileESP()
    if not Config.ESP.Enabled then
        clearAllESP()
        clearAllSkel()
        return
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local role = roleOf(plr)
            local alive = isAlive(plr)
            local should = role ~= nil and Config.ESP.Roles[role] == true and alive
            local shouldSkel = should and Config.ESP.SkelEnabled and Config.ESP.Skel[role] == true

            local d = espData[plr]
            if should then
                if d and d.char ~= plr.Character then
                    destroyESP(plr)
                    d = nil
                end
                if not d then createESP(plr, role) end
            elseif d then
                destroyESP(plr)
            end

            local s = skelData[plr]
            if shouldSkel then
                if s and s.char ~= plr.Character then
                    destroySkel(plr)
                    s = nil
                end
                if not s then createSkel(plr, role) end
            elseif s then
                destroySkel(plr)
            end
        end
    end
end

task.spawn(function()
    while Screen.Parent do
        task.wait(0.12)
        pcall(function()
            reconcileESP()
            local cam = getCam()
            local count = 0
            local byRole = { Prisoner = 0, Criminal = 0, Police = 0 }

            if Config.ESP.Enabled and cam then
                for plr, d in pairs(espData) do
                    local role = roleOf(plr)
                    if role and Config.ESP.Roles[role] then
                        count += 1
                        byRole[role] = byRole[role] + 1

                        if d.role ~= role then
                            d.role = role
                            local col = roleColor(role)
                            if d.hl then
                                d.hl.FillColor = col
                                d.hl.OutlineColor = col
                            end
                            d.nameLbl.TextColor3 = col
                            local s = skelData[plr]
                            if s then
                                s.role = role
                                for _, j in ipairs(s.joints) do
                                    if j.line then j.line.Color = col end
                                    if j.beam then j.beam.Color = ColorSequence.new(col) end
                                end
                            end
                        end

                        local char = plr.Character
                        local hrp = char and char:FindFirstChild("HumanoidRootPart")
                        local hum = char and char:FindFirstChildOfClass("Humanoid")
                        if hrp and hum then
                            local dist = (cam.CFrame.Position - hrp.Position).Magnitude
                            local visible = dist <= Config.ESP.MaxDist
                            d.bb.Enabled = visible
                            if d.hl then d.hl.Enabled = visible end
                            d.bb.MaxDistance = Config.ESP.MaxDist
                            d.nameLbl.Visible = Config.ESP.Names
                            d.distLbl.Visible = Config.ESP.Dist
                            d.distLbl.Text = string.format("%d m", math.floor(dist))
                            if d.healthBar then
                                d.healthBar.Visible = Config.ESP.Health
                                local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                                d.healthFill.Size = UDim2.fromScale(frac, 1)
                                d.healthFill.BackgroundColor3 = Theme.Bad:Lerp(Theme.Good, frac)
                            end
                        end
                    end
                end
            end

            if espCounter then espCounter.Text = "Activos: " .. count end
            for key, lbl in pairs(roleCounters) do lbl.Text = tostring(byRole[key] or 0) end
        end)
    end
end)

bind(Players.PlayerAdded, function()
    task.delay(0.4, function()
        if Config.ESP.Enabled then pcall(reconcileESP) end
    end)
end)
bind(Players.PlayerRemoving, function(plr)
    destroyESP(plr)
    destroySkel(plr)
end)

--// ============ AIMBOT ============
local aiming = false

local FOVCircle = new("Frame", {
    Size = UDim2.fromOffset(2, 2), AnchorPoint = V2(0.5, 0.5),
    BackgroundTransparency = 1, Visible = false, ZIndex = 5,
}, Screen)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, FOVCircle)
local fovStroke = new("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.5 }, FOVCircle)

local function getTarget()
    local cam = getCam()
    if not cam then return nil end
    local best, bestScore = nil, math.huge
    local mouse = UIS:GetMouseLocation()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and isAlive(plr) and passesAim(plr) then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local sp, onScreen = cam:WorldToViewportPoint(hrp.Position)
                if onScreen and sp.Z > 0 then
                    local d = (V2(sp.X, sp.Y) - mouse).Magnitude
                    if d <= Config.Aim.FOV and d < bestScore then
                        best, bestScore = hrp, d
                    end
                end
            end
        end
    end
    return best
end

bind(RunService.RenderStepped, function()
    if not (Config.Aim.Enabled and aiming) then
        FOVCircle.Visible = false
        return
    end
    local cam = getCam()
    if not cam then return end

    local mouse = UIS:GetMouseLocation()
    FOVCircle.Visible = true
    FOVCircle.Size = UDim2.fromOffset(Config.Aim.FOV * 2, Config.Aim.FOV * 2)
    FOVCircle.Position = UDim2.fromOffset(mouse.X, mouse.Y)

    local ok, target = pcall(getTarget)
    if ok and target and target.Parent then
        fovStroke.Color = Theme.Good
        local goal = CFrame.lookAt(cam.CFrame.Position, target.Position)
        cam.CFrame = cam.CFrame:Lerp(goal, Config.Aim.Smooth)
    else
        fovStroke.Color = Theme.Accent
    end
end)

--// ============ FLY ============
local fly = {
    enabled = false, conn = nil, bg = nil, target = nil, isVehicle = false,
    cur = V3(0, 0, 0), savedCollide = nil, movers = table.create(16),
    lastPos = nil, stuck = 0, checkT = 0, stateT = 0,
}

local function restoreMovers()
    for _, m in ipairs(fly.movers) do
        pcall(function()
            if m.force then m.obj.MaxForce = m.force end
            if m.torque then m.obj.MaxTorque = m.torque end
            if m.enabled ~= nil then m.obj.Enabled = m.enabled end
        end)
    end
    table.clear(fly.movers)
end

local function neutralize(model)
    for _, m in ipairs(model:GetDescendants()) do
        if m:IsA("BodyVelocity") or m:IsA("BodyGyro") or m:IsA("BodyThrust") then
            local entry = { obj = m }
            pcall(function()
                entry.force = m.MaxForce
                entry.torque = m.MaxTorque
                m.MaxForce = V3(0, 0, 0)
                m.MaxTorque = V3(0, 0, 0)
            end)
            fly.movers[#fly.movers + 1] = entry
        elseif m:IsA("AlignPosition") or m:IsA("AlignOrientation")
            or m:IsA("VectorForce") or m:IsA("LinearVelocity") then
            local entry = { obj = m }
            pcall(function()
                entry.enabled = m.Enabled
                m.Enabled = false
            end)
            fly.movers[#fly.movers + 1] = entry
        end
    end
end

local function flyDetach()
    if fly.bg then pcall(function() fly.bg:Destroy() end) fly.bg = nil end
    restoreMovers()
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp and fly.savedCollide ~= nil then
        pcall(function() hrp.CanCollide = fly.savedCollide end)
    end
    fly.savedCollide = nil
    fly.target = nil
    fly.isVehicle = false
    fly.cur = V3(0, 0, 0)
    fly.lastPos = nil
    fly.stuck = 0
end

local function flyTarget()
    local char = LP.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local seat = hum and hum.SeatPart
    if seat and seat.Parent then
        local model = seat:FindFirstAncestorOfClass("Model")
        local part = (model and model.PrimaryPart) or seat
        if part then return part, true end
    end
    return hrp, false
end

local function flyAttach(part, isVehicle)
    flyDetach()
    fly.target = part
    fly.isVehicle = isVehicle

    local bg = Instance.new("BodyGyro")
    bg.MaxTorque = V3(1e6, 1e6, 1e6)
    bg.P = 4500
    bg.D = 160
    bg.CFrame = part.CFrame
    bg.Parent = part
    fly.bg = bg

    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if isVehicle then
        if hum then hum.PlatformStand = false end
        neutralize(part:FindFirstAncestorOfClass("Model") or part.Parent)
    else
        if hum then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Physics) end)
            hum.PlatformStand = true
        end
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            pcall(function() hrp:SetNetworkOwner(LP) end)
            fly.savedCollide = hrp.CanCollide
            hrp.CanCollide = false
        end
    end
end

local function flyStep(dt)
    if not fly.enabled then return end
    local char = LP.Character
    if not char then return end
    local cam = getCam()
    if not cam then return end

    local part, isVehicle = flyTarget()
    if not part then return end
    if part ~= fly.target then flyAttach(part, isVehicle) end
    if not fly.bg then return end

    local look = cam.CFrame
    local move = V3(0, 0, 0)
    if UIS:IsKeyDown(Enum.KeyCode.W) then move += look.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then move -= look.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then move += look.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then move -= look.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then move += V3(0, 1, 0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.LeftShift) then
        move -= V3(0, 1, 0)
    end

    local mag = move.Magnitude
    if mag > 0 then move /= mag end

    local desired = move * Config.Fly.Speed
    local alpha = 1 - math.exp(-dt * 14)
    fly.cur = fly.cur:Lerp(desired, alpha)
    if fly.cur.Magnitude < 0.05 then fly.cur = V3(0, 0, 0) end

    pcall(function() part.AssemblyLinearVelocity = fly.cur end)
    fly.bg.CFrame = look

    -- reafirmar estado (algunas cosas lo resetean)
    fly.stateT += dt
    if fly.stateT >= 0.25 and not isVehicle then
        fly.stateT = 0
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Physics) end)
            if not hum.PlatformStand then hum.PlatformStand = true end
        end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp and hrp.CanCollide then hrp.CanCollide = false end
    end

    -- corrección anti-retroceso
    fly.checkT += dt
    if fly.checkT >= 0.16 then
        fly.checkT = 0
        if desired.Magnitude > 20 then
            if fly.lastPos and (part.Position - fly.lastPos).Magnitude < 1 then
                fly.stuck += 1
                if fly.stuck >= 3 then
                    pcall(function() part.CFrame = part.CFrame + desired.Unit * 1.2 end)
                    fly.stuck = 0
                end
            else
                fly.stuck = 0
            end
        end
        fly.lastPos = part.Position
    end
end

local function stopFly()
    fly.enabled = false
    if fly.conn then
        fly.conn:Disconnect()
        fly.conn = nil
    end
    flyDetach()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
    end
end

local function startFly()
    if fly.conn then return end
    fly.enabled = true
    fly.conn = bind(RunService.Heartbeat, function(dt)
        pcall(flyStep, dt)
    end)
end

--// ============ NOCLIP ============
local noclip = { enabled = false, conn = nil, saved = {} }

local function restoreNoclip()
    for part, v in pairs(noclip.saved) do
        pcall(function() if part.Parent then part.CanCollide = v end end)
    end
    table.clear(noclip.saved)
end

local function noclipStep()
    local char = LP.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            if noclip.saved[p] == nil then noclip.saved[p] = true end
            p.CanCollide = false
        end
    end
end

local function stopNoclip()
    noclip.enabled = false
    if noclip.conn then
        noclip.conn:Disconnect()
        noclip.conn = nil
    end
    restoreNoclip()
end

local function startNoclip()
    if noclip.conn then return end
    noclip.enabled = true
    noclip.conn = bind(RunService.Stepped, function()
        pcall(noclipStep)
    end)
end

--// ============ ESTADO ============
local function setAim(v)
    Config.Aim.Enabled = v
    if not v then aiming = false end
end
local function setESP(v)
    Config.ESP.Enabled = v
    if v then pcall(reconcileESP) else clearAllESP() clearAllSkel() end
end
local function setFly(v)
    Config.Fly.Enabled = v
    if v then startFly() else stopFly() end
end
local function setNoclip(v)
    Config.Noclip.Enabled = v
    if v then startNoclip() else stopNoclip() end
end

local aimW, espW, flyW, noclipW, skelMasterW
local aimSeg
local roleChecks, skelChecks = {}, {}

--// ============ MENÚ ============
section("MENÚ")
do
    local r = row("Mostrar / ocultar menú")
    keybindWidget(r, function() return Config.MenuKey end, function(k) Config.MenuKey = k end)
end

section("AIMBOT")
do
    local r = row("Aimbot (clic derecho apunta)")
    aimW = toggleWidget(r, function() return Config.Aim.Enabled end, setAim)
    keybindWidget(r, function() return Config.Aim.Key end, function(k) Config.Aim.Key = k end)

    local rTeam = row("Equipo objetivo", 62)
    aimSeg = segmentWidget(rTeam, {
        { label = "Todos", value = "Todos" },
        { label = "Prisionero", value = "Prisoner" },
        { label = "Criminal", value = "Criminal" },
        { label = "Policia", value = "Police" },
    }, function() return Config.Aim.Role end, function(v) Config.Aim.Role = v end)
    caption("El aim solo fija al equipo marcado.")

    local rFov = row("FOV", 44)
    sliderWidget(rFov, 30, 500, function() return Config.Aim.FOV end, function(v) Config.Aim.FOV = v end)

    local rSm = row("Suavizado", 44)
    sliderWidget(rSm, 0.05, 1, function() return Config.Aim.Smooth end, function(v) Config.Aim.Smooth = v end)
end

section("ESP")
do
    local r = row("ESP")
    espW = toggleWidget(r, function() return Config.ESP.Enabled end, setESP)
    keybindWidget(r, function() return Config.ESP.Key end, function(k) Config.ESP.Key = k end)

    local rQuick = row("Selección rápida")
    local function miniBtn(text, xoff, color)
        local b = new("TextButton", {
            Text = text, Size = UDim2.fromOffset(58, 20), Position = UDim2.new(1, xoff, 0.5, 0),
            AnchorPoint = V2(1, 0.5), BackgroundColor3 = Theme.Panel, TextColor3 = color,
            Font = Enum.Font.GothamBold, TextSize = 10, BorderSizePixel = 0, AutoButtonColor = false,
        }, rQuick)
        new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
        return b
    end
    local bAll = miniBtn("Todos", -72, Theme.Good)
    local bNone = miniBtn("Ninguno", -10, Theme.Bad)

    local function refreshRoles()
        for _, w in pairs(roleChecks) do w.render() end
        for _, w in pairs(skelChecks) do w.render() end
    end

    local function setAll(rolesTable, value, skelToo)
        for key in pairs(ROLES) do
            rolesTable[key] = value
            if skelToo then Config.ESP.Skel[key] = value end
        end
        refreshRoles()
        pcall(reconcileESP)
    end

    bind(bAll.MouseButton1Click, function() setAll(Config.ESP.Roles, true, true) end)
    bind(bNone.MouseButton1Click, function() setAll(Config.ESP.Roles, false, true) end)

    for _, key in ipairs(ROLE_ORDER) do
        local roleRow = row(ROLES[key].label, 32, 30)
        -- overlay para clic en toda la fila
        local overlay = new("TextButton", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
        }, roleRow)

        local swatch = new("Frame", {
            Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(12, 11),
            BackgroundColor3 = ROLES[key].color, BorderSizePixel = 0,
        }, roleRow)
        new("UICorner", { CornerRadius = UDim.new(1, 0) }, swatch)

        local count = new("TextLabel", {
            Text = "0", Size = UDim2.fromOffset(26, 20), Position = UDim2.new(1, -38, 0.5, 0),
            AnchorPoint = V2(1, 0.5), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
            TextSize = 11, TextColor3 = ROLES[key].color, TextXAlignment = Enum.TextXAlignment.Right,
        }, roleRow)
        roleCounters[key] = count

        roleChecks[key] = checkWidget(roleRow, function()
            return Config.ESP.Roles[key] == true
        end, function(v)
            Config.ESP.Roles[key] = v
            pcall(reconcileESP)
        end, ROLES[key].color)

        bind(overlay.MouseButton1Click, function()
            Config.ESP.Roles[key] = not Config.ESP.Roles[key]
            roleChecks[key].render()
            pcall(reconcileESP)
        end)
    end
    caption("Marca los roles que quieras ver. El número a la derecha es cuántos hay ahora.")

    local rN = row("Mostrar nombre")
    toggleWidget(rN, function() return Config.ESP.Names end, function(v) Config.ESP.Names = v end)

    local rD = row("Mostrar distancia")
    toggleWidget(rD, function() return Config.ESP.Dist end, function(v) Config.ESP.Dist = v end)

    local rH = row("Barra de vida")
    toggleWidget(rH, function() return Config.ESP.Health end, function(v) Config.ESP.Health = v end)

    local rM = row("Distancia máxima", 44)
    sliderWidget(rM, 50, 3000, function() return Config.ESP.MaxDist end, function(v) Config.ESP.MaxDist = v end)

    local rC = row("Objetivos", 30)
    espCounter = new("TextLabel", {
        Text = "Activos: 0", Size = UDim2.new(0, 90, 1, 0), Position = UDim2.new(1, -10, 0, 0),
        AnchorPoint = V2(1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 11, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Right,
    }, rC)
end

section("ESQUELETOS")
do
    local r = row("Esqueletos")
    skelMasterW = toggleWidget(r, function() return Config.ESP.SkelEnabled end, function(v)
        Config.ESP.SkelEnabled = v
        if not v then clearAllSkel() end
        pcall(reconcileESP)
    end)
    caption("Dibuja el esqueleto de los jugadores. Elige abajo de qué roles.")

    for _, key in ipairs(ROLE_ORDER) do
        local skelRow = row(ROLES[key].label, 32, 30)
        local overlay = new("TextButton", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
        }, skelRow)
        local swatch = new("Frame", {
            Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(12, 11),
            BackgroundColor3 = Theme.Bone, BorderSizePixel = 0,
        }, skelRow)
        new("UICorner", { CornerRadius = UDim.new(1, 0) }, swatch)

        skelChecks[key] = checkWidget(skelRow, function()
            return Config.ESP.Skel[key] == true
        end, function(v)
            Config.ESP.Skel[key] = v
            pcall(reconcileESP)
        end, ROLES[key].color, "⋀")

        bind(overlay.MouseButton1Click, function()
            Config.ESP.Skel[key] = not Config.ESP.Skel[key]
            skelChecks[key].render()
            pcall(reconcileESP)
        end)
    end
    caption("Requiere el ESP encendido. Si el ejecutor no tiene Drawing, usa beams.")
end

section("FLY")
do
    local r = row("Fly (a pie y en vehículo)")
    flyW = toggleWidget(r, function() return Config.Fly.Enabled end, setFly)
    keybindWidget(r, function() return Config.Fly.Key end, function(k) Config.Fly.Key = k end)

    local rS = row("Velocidad", 44)
    sliderWidget(rS, 20, 400, function() return Config.Fly.Speed end, function(v) Config.Fly.Speed = v end)

    caption("Física pura con aceleración suave: evita el retroceso del anticheat. WASD mueve, Espacio sube, Ctrl/Shift baja.")
end

section("NOCLIP")
do
    local r = row("Noclip (atravesar todo)")
    noclipW = toggleWidget(r, function() return Config.Noclip.Enabled end, setNoclip)
    keybindWidget(r, function() return Config.Noclip.Key end, function(k) Config.Noclip.Key = k end)
    caption("Solo afecta a tu personaje. En vehículos sigue chocando.")
end

section("SISTEMA")
do
    local r = row("Reconstruir ESP")
    local b = new("TextButton", {
        Text = "↻", Size = UDim2.fromOffset(26, 20), Position = UDim2.new(1, -10, 0.5, 0),
        AnchorPoint = V2(1, 0.5), BackgroundColor3 = Theme.Panel, TextColor3 = Theme.Accent,
        Font = Enum.Font.GothamBold, TextSize = 13, BorderSizePixel = 0, AutoButtonColor = false,
    }, r)
    new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
    bind(b.MouseButton1Click, function()
        clearAllESP()
        clearAllSkel()
        pcall(reconcileESP)
    end)
end

--// ============ INPUT ============
bind(UIS.InputBegan, function(input, gpe)
    if gpe or UIS:GetFocusedTextBox() then return end

    if listening then
        if input.KeyCode == Enum.KeyCode.Escape then
            listening.set(nil)
        elseif input.KeyCode ~= Enum.KeyCode.Unknown then
            listening.set(input.KeyCode)
        end
        local l = listening
        listening = nil
        l.render()
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        if Config.Aim.Enabled then aiming = true end
        return
    end

    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local k = input.KeyCode
    if not k or k == Enum.KeyCode.Unknown then return end

    if k == Config.MenuKey then
        Main.Visible = not Main.Visible
        return
    end
    if Config.Aim.Key and k == Config.Aim.Key then setAim(not Config.Aim.Enabled) return end
    if Config.ESP.Key and k == Config.ESP.Key then setESP(not Config.ESP.Enabled) return end
    if Config.Fly.Key and k == Config.Fly.Key then setFly(not Config.Fly.Enabled) return end
    if Config.Noclip.Key and k == Config.Noclip.Key then setNoclip(not Config.Noclip.Enabled) return end
end)

bind(UIS.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then aiming = false end
end)

bind(HideBtn.MouseButton1Click, function() Main.Visible = false end)

--// ============ RESPAWN ============
bind(LP.CharacterAdded, function(char)
    aiming = false
    if fly.enabled then stopFly() end
    restoreNoclip()

    local hum = char:WaitForChild("Humanoid", 10)
    if hum then
        bind(hum.Died, function()
            if fly.enabled then stopFly() end
            if Config.Fly.Enabled then
                task.delay(2, function()
                    if Config.Fly.Enabled and LP.Character then startFly() end
                end)
            end
        end)
    end

    task.wait(0.8)
    if Config.Fly.Enabled and LP.Character then startFly() end
    if Config.Noclip.Enabled then startNoclip() end
    if Config.ESP.Enabled then pcall(reconcileESP) end
end)

--// ============ UNLOAD ============
local function Unload()
    pcall(stopFly)
    pcall(stopNoclip)
    pcall(clearAllESP)
    pcall(clearAllSkel)
    for _, c in ipairs(Conn) do pcall(function() c:Disconnect() end) end
    table.clear(Conn)
    pcall(function() Screen:Destroy() end)
    if getgenv then getgenv().AraHub = nil end
end
if getgenv then getgenv().AraHub = { Unload = Unload } end

task.spawn(function()
    while Screen.Parent do
        task.wait(0.5)
        if aimW then aimW.render(Config.Aim.Enabled) end
        if espW then espW.render(Config.ESP.Enabled) end
        if flyW then flyW.render(Config.Fly.Enabled) end
        if noclipW then noclipW.render(Config.Noclip.Enabled) end
        if skelMasterW then skelMasterW.render(Config.ESP.SkelEnabled) end
        if aimSeg then aimSeg.render() end
    end
end)