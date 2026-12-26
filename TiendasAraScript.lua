--=============================================================
--  🦜 Tiendas Ara HUB · Jailbreak · v2.1.0
--  Aimbot · ESP multirol · Fly · Teleport · Anti-AFK · Auto-Rob
--  LocalScript / ejecutor
--
--  USO
--   1. Ejecuta dentro de Jailbreak.
--   2. RightShift abre / cierra el menú.
--   3. Z aimbot · X ESP · V fly · B velocidad (todo rebindable).
--   4. ESP: marca uno, varios o los tres roles con las casillas.
--   5. Clic derecho sobre un bind = borrarlo.
--=============================================================

if getgenv then
    local prev = getgenv().AraHub
    if type(prev) == "table" and type(prev.Unload) == "function" then
        pcall(prev.Unload)
    end
end

--// ============ SERVICIOS ============
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Workspace        = game:GetService("Workspace")
local Lighting         = game:GetService("Lighting")

local UIS = UserInputService
local LP  = Players.LocalPlayer

local function getCam()
    return Workspace.CurrentCamera
end

local guiParent = (gethui and gethui()) or game:GetService("CoreGui")

--// ============ HELPERS COMPAT LUA 5.4 ============
local function CLAMP(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function CLEAR_TABLE(t)
    for k in pairs(t) do
        t[k] = nil
    end
end

local function ZERO3()
    return Vector3.new(0, 0, 0)
end

--// ============ CONEXIONES ============
local Conn = {}
local function bind(signal, fn)
    local c = signal:Connect(fn)
    Conn[#Conn + 1] = c
    return c
end

--// ============ BYPASS ============
local function hardenCharacter(char)
    pcall(function()
        local hum = char:WaitForChild("Humanoid", 5)
        if hum and sethiddenproperty then
            sethiddenproperty(hum, "MaxSlopeAngle", 90)
        end
    end)
end
if LP.Character then hardenCharacter(LP.Character) end
bind(LP.CharacterAdded, hardenCharacter)

--// ============ TEMA MODERNO (Neón / Vibrante) ============
local Theme = {
    Bg        = Color3.fromRGB(15, 10, 20),
    Bg2       = Color3.fromRGB(25, 15, 35),
    Panel     = Color3.fromRGB(35, 25, 50),
    Row       = Color3.fromRGB(45, 32, 60),
    RowHover  = Color3.fromRGB(58, 40, 75),
    Stroke    = Color3.fromRGB(80, 40, 120),
    Text      = Color3.fromRGB(255, 240, 250),
    Sub       = Color3.fromRGB(200, 160, 200),
    Accent    = Color3.fromRGB(255, 40, 120),   -- Rosa neón
    Accent2   = Color3.fromRGB(255, 140, 60),   -- Naranja vivo
    Accent3   = Color3.fromRGB(120, 200, 255),  -- Cian claro
    On        = Color3.fromRGB(255, 255, 255),
    Off       = Color3.fromRGB(60, 40, 60),
    Good      = Color3.fromRGB(50, 255, 120),   -- Verde neón
    Bad       = Color3.fromRGB(255, 50, 60),    -- Rojo vivo
    Warn      = Color3.fromRGB(255, 180, 40),   -- Amarillo naranja
}

--// ============ ROLES (Colores ESP) ============
-- Policía = Azul, Prisionero = Naranja, Criminal = Rojo
local ROLES = {
    Prisoner = { label = "Prisionero", color = Color3.fromRGB(255, 165, 0),  match = { "prison" } },
    Criminal = { label = "Criminal",   color = Color3.fromRGB(255, 40, 60),   match = { "crim" } },
    Police   = { label = "Policia",    color = Color3.fromRGB(70, 155, 255),  match = { "police", "cop" } },
}
local ROLE_ORDER = { "Prisionero", "Criminal", "Policia" }

--// ============ CONFIG ============
local Config = {
    MenuKey = Enum.KeyCode.RightShift,
    Aim = { Enabled = false, Key = Enum.KeyCode.Z, Role = "Todos", FOV = 140, Smooth = 0.30 },
    ESP = {
        Enabled = false, Key = Enum.KeyCode.X,
        Roles = { Prisionero = true, Criminal = true, Policia = true },
        Names = true, Dist = true, Health = true, MaxDist = 900, Tracers = true,
    },
    Fly = { Enabled = false, Key = Enum.KeyCode.V, Speed = 90 },
    Teleport = { Enabled = false },
    AntiAFK = { Enabled = false },
    Rob = { Enabled = false, Key = Enum.KeyCode.B, Range = 20 },
}

local VERSION = "v2.1.0"

local TELEPORT_LOCATIONS = {
    { label = "Banco",  pos = Vector3.new(-1014, 24, 1004) },
    { label = "Museo",  pos = Vector3.new(-980, 25, 1050) },
    { label = "Policia",pos = Vector3.new(-1050, 20, 950) },
    { label = "Aeropuerto", pos = Vector3.new(-1200, 20, 800) },
    { label = "Spawn",  pos = Vector3.new(-1000, 20, 1000) },
}

--// ============ FUNCIONES AUXILIARES ============
local function new(class, props, parent)
    local i = Instance.new(class)
    for k, v in pairs(props or {}) do
        local ok, err = pcall(function() i[k] = v end)
        if not ok then warn("[Ara] Prop invalida " .. tostring(k) .. ": " .. tostring(err)) end
    end
    if parent then i.Parent = parent end
    return i
end

--// ============ PANTALLA DE CARGA (INTRO) ============
local LoadingScreen = new("ScreenGui", {
    Name = "AraLoading", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 2147483647, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, guiParent)

local LoadBg = new("Frame", {
    Name = "LoadBg", Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, 0),
    BackgroundColor3 = Theme.Bg, BorderSizePixel = 0,
}, LoadingScreen)
new("UICorner", { CornerRadius = UDim.new(0, 0) }, LoadBg)

-- Gradiente animado de fondo
local loadGrad = new("UIGradient", {
    Name = "LoadGrad", Rotation = 45,
    Color = ColorSequence.new(Theme.Bg, Theme.Bg2, Theme.Bg),
}, LoadBg)

-- Decoración: círculos de acento
local deco1 = new("Frame", {
    Name = "Deco1", Size = UDim2.fromOffset(120, 120), Position = UDim2.fromScale(0.18, 0.22),
    BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
}, LoadBg)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, deco1)
deco1.BackgroundTransparency = 0.85

local deco2 = new("Frame", {
    Name = "Deco2", Size = UDim2.fromOffset(80, 80), Position = UDim2.fromScale(0.78, 0.78),
    BackgroundColor3 = Theme.Accent2, BorderSizePixel = 0,
}, LoadBg)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, deco2)
deco2.BackgroundTransparency = 0.88

-- Título principal con efecto
local LoadTitle = new("TextLabel", {
    Name = "LoadTitle", Size = UDim2.new(1, 0, 0, 42), Position = UDim2.fromScale(0.5, 0.38),
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBlack, TextSize = 30,
    TextColor3 = Theme.Text, Text = "🦜 Tiendas Ara HUB",
}, LoadBg)

-- Subtítulo
local LoadSub = new("TextLabel", {
    Name = "LoadSub", Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromScale(0.5, 0.46),
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
    Font = Enum.Font.Gotham, TextSize = 13,
    TextColor3 = Theme.Sub, Text = "Bienvenido a Tiendas Ara Hub",
}, LoadBg)

-- Línea divisoria sutil
local loadLine = new("Frame", {
    Name = "LoadLine", Size = UDim2.new(0, 60, 0, 2), Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
}, LoadBg)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, loadLine)

-- Texto de progreso
local LoadProg = new("TextLabel", {
    Name = "LoadProg", Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromScale(0.5, 0.545),
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
    Font = Enum.Font.Gotham, TextSize = 11,
    TextColor3 = Theme.Accent2, Text = "Iniciando...",
}, LoadBg)

-- Barra de progreso moderna
local LoadBarContainer = new("Frame", {
    Name = "LoadBarContainer", Size = UDim2.new(0, 260, 0, 6), Position = UDim2.fromScale(0.5, 0.595),
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Theme.Off, BorderSizePixel = 0,
}, LoadBg)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, LoadBarContainer)

local LoadBarFill = new("Frame", {
    Name = "LoadBarFill", Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
}, LoadBarContainer)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, LoadBarFill)

-- Brillo sobre la barra
local LoadBarGlow = new("Frame", {
    Name = "LoadBarGlow", Size = UDim2.new(0, 20, 1, 0), Position = UDim2.new(0, -20, 0, 0),
    BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
}, LoadBarFill)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, LoadBarGlow)

-- Animación de carga
task.spawn(function()
    -- Efecto de fade-in inicial
    LoadBg.BackgroundTransparency = 1
    LoadTitle.TextTransparency = 1
    LoadSub.TextTransparency = 1
    LoadProg.TextTransparency = 1
    LoadBarContainer.BackgroundTransparency = 1
    LoadBarFill.BackgroundTransparency = 1
    deco1.BackgroundTransparency = 1
    deco2.BackgroundTransparency = 1

    TweenService:Create(LoadBg, TweenInfo.new(0.6), { BackgroundTransparency = 0 }):Play()
    task.wait(0.2)
    TweenService:Create(deco1, TweenInfo.new(0.5), { BackgroundTransparency = 0.85 }):Play()
    TweenService:Create(deco2, TweenInfo.new(0.5), { BackgroundTransparency = 0.88 }):Play()
    task.wait(0.2)
    TweenService:Create(LoadTitle, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
    TweenService:Create(LoadSub, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
    TweenService:Create(LoadLine, TweenInfo.new(0.5), { BackgroundTransparency = 0 }):Play()
    task.wait(0.3)
    TweenService:Create(LoadProg, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
    TweenService:Create(LoadBarContainer, TweenInfo.new(0.4), { BackgroundTransparency = 0 }):Play()
    TweenService:Create(LoadBarFill, TweenInfo.new(0.4), { BackgroundTransparency = 0 }):Play()
    task.wait(0.3)

    local steps = {
        { text = "Inicializando núcleo...",   wait = 0.35 },
        { text = "Cargando módulos de juego...", wait = 0.45 },
        { text = "Conectando servicios...", wait = 0.5 },
        { text = "Aplicando tema visual...", wait = 0.4 },
        { text = "Preparando interfaz...", wait = 0.45 },
        { text = "Todo listo.", wait = 0.35 },
    }
    for _, step in ipairs(steps) do
        LoadProg.Text = step.text
        TweenService:Create(LoadBarFill, TweenInfo.new(step.wait, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 1, 0) }):Play()
        task.wait(step.wait + 0.25)
    end
    task.wait(0.25)

    -- Efecto de salida
    TweenService:Create(LoadBarFill, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(LoadBarContainer, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(LoadProg, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
    TweenService:Create(LoadLine, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(LoadSub, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
    TweenService:Create(LoadTitle, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
    TweenService:Create(deco1, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(deco2, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
    TweenService:Create(LoadBg, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
    task.wait(0.6)
    pcall(function() LoadingScreen:Destroy() end)
end)

--// ============ GUI PRINCIPAL ============
local Screen = new("ScreenGui", {
    Name = "AraHub", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 2147483000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, guiParent)

local Main = new("Frame", {
    Name = "Main", Size = UDim2.fromOffset(360, 540),
    Position = UDim2.fromOffset(40, 100),
    BackgroundColor3 = Theme.Bg, BorderSizePixel = 0,
}, Screen)
new("UICorner", { CornerRadius = UDim.new(0, 16) }, Main)
new("UIStroke", { Color = Theme.Accent, Thickness = 2, Transparency = 0.2 }, Main)

-- Gradiente del menú principal
local mainGrad = new("UIGradient", {
    Rotation = 45,
    Color = ColorSequence.new(Theme.Bg, Theme.Bg2),
}, Main)

local Header = new("Frame", {
    Name = "Header", Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
}, Main)
new("UICorner", { CornerRadius = UDim.new(0, 16) }, Header)
new("Frame", {
    Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -20),
    BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
}, Header)
new("Frame", {
    Size = UDim2.new(0, 4, 0, 28), Position = UDim2.fromOffset(0, 16),
    BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
}, Header)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, Header:FindFirstChildWhichIsA("Frame"))

-- Título principal (izquierda)
new("TextLabel", {
    Name = "Title", Text = "🦜 Ara HUB", Size = UDim2.new(1, -120, 0, 24), Position = UDim2.fromOffset(18, 6),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 20,
    TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left,
}, Header)

-- Versión (izquierda, debajo del título)
new("TextLabel", {
    Name = "Version", Text = VERSION, Size = UDim2.new(0, 60, 0, 18), Position = UDim2.fromOffset(18, 32),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13,
    TextColor3 = Theme.Accent2, TextXAlignment = Enum.TextXAlignment.Left,
}, Header)

new("TextLabel", {
    Name = "Subtitle", Text = "Jailbreak", Size = UDim2.new(1, -120, 0, 14), Position = UDim2.fromOffset(18, 50),
    BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12,
    TextColor3 = Theme.Sub, TextXAlignment = Enum.TextXAlignment.Left,
}, Header)

local HideBtn = new("TextButton", {
    Name = "HideBtn", Text = "✕", Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -40, 0, 16),
    BackgroundColor3 = Theme.Bad, TextColor3 = Theme.On, Font = Enum.Font.GothamBold,
    TextSize = 14, BorderSizePixel = 0, AutoButtonColor = false,
}, Header)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, HideBtn)

local Body = new("ScrollingFrame", {
    Name = "Body", Size = UDim2.new(1, -20, 1, -70), Position = UDim2.fromOffset(10, 66),
    BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 4, ScrollBarImageColor3 = Theme.Accent,
    CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, Main)
new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, Body)
new("UIPadding", { PaddingBottom = UDim.new(0, 14) }, Body)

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

--// ============ WIDGETS MEJORADOS ============
local function section(text)
    local f = new("Frame", { Name = "Section", Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 }, Body)
    new("Frame", {
        Size = UDim2.new(0, 4, 0, 16), Position = UDim2.fromOffset(0, 6),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
    }, f)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, f:FindFirstChildWhichIsA("Frame"))
    new("TextLabel", {
        Name = "Label", Text = text, Size = UDim2.new(1, -14, 1, 0), Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 13,
        TextColor3 = Theme.Accent2, TextXAlignment = Enum.TextXAlignment.Left,
    }, f)
    return f
end

local function row(text, height, pad)
    height = height or 36
    pad = pad or 14
    local f = new("Frame", {
        Name = "Row", Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = Theme.Row, BorderSizePixel = 0,
    }, Body)
    new("UICorner", { CornerRadius = UDim.new(0, 12) }, f)
    new("UIStroke", { Color = Theme.Stroke, Thickness = 1.5, Transparency = 0.3 }, f)
    local centered = height <= 42
    local lbl = new("TextLabel", {
        Name = "Label", Text = text,
        Size = centered and UDim2.new(1, -pad - 110, 1, 0) or UDim2.new(1, -pad - 10, 0, 18),
        Position = centered and UDim2.fromOffset(pad, 0) or UDim2.fromOffset(pad, 9),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12,
        TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = centered and Enum.TextYAlignment.Center or Enum.TextYAlignment.Top,
    }, f)
    bind(f.MouseEnter, function()
        TweenService:Create(f, TweenInfo.new(0.15), { BackgroundColor3 = Theme.RowHover }):Play()
    end)
    bind(f.MouseLeave, function()
        TweenService:Create(f, TweenInfo.new(0.15), { BackgroundColor3 = Theme.Row }):Play()
    end)
    return f, lbl
end

local function toggleWidget(parent, get, set, color)
    color = color or Theme.Accent
    local track = new("Frame", {
        Name = "Track", Size = UDim2.fromOffset(44, 24), Position = UDim2.new(1, -12, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Theme.Off, BorderSizePixel = 0,
    }, parent)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
    local stroke = new("UIStroke", { Color = color, Thickness = 1.5, Transparency = 0.4 }, track)
    local knob = new("Frame", {
        Name = "Knob", Size = UDim2.fromOffset(20, 20), Position = UDim2.new(0, 2, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, track)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
    local btn = new("TextButton", { Name = "Btn", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, track)

    local function render(v)
        TweenService:Create(track, TweenInfo.new(0.2), { BackgroundColor3 = v and color or Theme.Off }):Play()
        TweenService:Create(stroke, TweenInfo.new(0.2), { Transparency = v and 0 or 0.4 }):Play()
        TweenService:Create(knob, TweenInfo.new(0.2), {
            Position = v and UDim2.new(1, -22, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        }):Play()
    end
    bind(btn.MouseButton1Click, function()
        local nv = not get()
        set(nv)
        render(nv)
    end)
    render(get())
    return { render = render }
end

local function checkWidget(parent, get, set, color)
    local box = new("Frame", {
        Name = "Box", Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -12, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
    }, parent)
    new("UICorner", { CornerRadius = UDim.new(0, 8) }, box)
    local stroke = new("UIStroke", { Color = color, Thickness = 2 }, box)
    local mark = new("TextLabel", {
        Name = "Mark", Text = "✓", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = Theme.On, Visible = false,
    }, box)
    local btn = new("TextButton", { Name = "Btn", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, box)

    local function render()
        local v = get()
        box.BackgroundColor3 = v and color or Theme.Panel
        stroke.Color = v and color or Theme.Stroke
        mark.Visible = v
    end
    bind(btn.MouseButton1Click, function()
        local nv = not get()
        set(nv)
        render()
    end)
    render()
    return { render = render }
end

local listening = nil
local function keyName(k) return k and k.Name or "—" end

local function keybindWidget(parent, get, set)
    local b = new("TextButton", {
        Name = "KeyBtn", Text = keyName(get()), Size = UDim2.fromOffset(66, 24), Position = UDim2.new(1, -60, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Theme.Panel, TextColor3 = Theme.Sub,
        Font = Enum.Font.GothamBold, TextSize = 11, BorderSizePixel = 0, AutoButtonColor = false,
    }, parent)
    new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)

    local function render()
        b.Text = keyName(get())
        b.TextColor3 = (listening and listening.btn == b) and Theme.Accent or Theme.Sub
    end
    bind(b.MouseButton1Click, function()
        if listening then listening.render() end
        listening = { btn = b, get = get, set = set, render = render }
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
        Name = "ValueLabel", Size = UDim2.fromOffset(60, 18), Position = UDim2.new(1, -12, 0, 7), AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Right,
    }, parent)

    local bar = new("Frame", {
        Name = "Bar", Size = UDim2.new(1, -26, 0, 7), Position = UDim2.new(0, 14, 1, -14),
        BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
    }, parent)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
    local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, bar)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
    local dot = new("Frame", {
        Name = "Dot", Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, bar)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)

    local function render(v)
        local a = CLAMP((v - min) / (max - min), 0, 1)
        fill.Size = UDim2.fromScale(a, 1)
        dot.Position = UDim2.new(a, 0, 0.5, 0)
        valueLabel.Text = tostring(math.floor(v + 0.5))
    end
    local function fromX(x)
        local rel = CLAMP((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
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
        Name = "Holder", Size = UDim2.new(1, -26, 0, 28), Position = UDim2.fromOffset(14, 34), BackgroundTransparency = 1,
    }, parent)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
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
            Name = opt.value .. "Btn", Text = opt.label, Size = UDim2.new(1 / #options, -5, 1, 0),
            BackgroundColor3 = Theme.Panel, TextColor3 = Theme.Sub, Font = Enum.Font.Gotham,
            TextSize = 11, BorderSizePixel = 0, AutoButtonColor = false,
        }, holder)
        new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
        buttons[opt.value] = b
        bind(b.MouseButton1Click, function()
            set(opt.value)
            render()
        end)
    end

    render()
    return { render = render }
end

local function caption(text, color)
    color = color or Theme.Sub
    return new("TextLabel", {
        Name = "Caption", Text = text, Size = UDim2.new(1, -12, 0, 16), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = color,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
    }, Body)
end

--// ============ EQUIPOS ============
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

--// ============ ESP (solo Highlight) ============
local espData = {}
local espCounter = nil

local function destroyESP(plr)
    local d = espData[plr]
    if not d then return end
    espData[plr] = nil
    if d.hl then pcall(function() d.hl:Destroy() end) end
    if d.bb then pcall(function() d.bb:Destroy() end) end
    if d.tracer then pcall(function() d.tracer:Destroy() end) end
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
        hl.FillTransparency = 0.65
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = char
    end)

    local bb = Instance.new("BillboardGui")
    bb.Name = "AraESP"
    bb.Size = UDim2.fromOffset(200, 52)
    bb.StudsOffset = Vector3.new(0, 3.4, 0)
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.MaxDistance = Config.ESP.MaxDist
    bb.Parent = hrp

    local nameLbl = new("TextLabel", {
        Text = plr.Name, Size = UDim2.new(1, 0, 0, 17), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = col,
        TextStrokeTransparency = 0.3,
    }, bb)
    local distLbl = new("TextLabel", {
        Text = "", Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 17),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11,
        TextColor3 = Color3.fromRGB(240, 210, 200), TextStrokeTransparency = 0.3,
    }, bb)
    local roleLbl = new("TextLabel", {
        Text = ROLES[role] and ROLES[role].label or "", Size = UDim2.new(1, 0, 0, 13),
        Position = UDim2.fromOffset(0, 31), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Theme.Sub,
        TextStrokeTransparency = 0.3,
    }, bb)

    local barBg = new("Frame", {
        Size = UDim2.new(1, -70, 0, 4), Position = UDim2.new(0.5, 0, 0, 48),
        AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.fromRGB(35, 25, 35),
        BorderSizePixel = 0, Visible = Config.ESP.Health,
    }, bb)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, barBg)
    local healthFill = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Good, BorderSizePixel = 0,
    }, barBg)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, healthFill)

    local tracer
    if Config.ESP.Tracers then
        pcall(function()
            tracer = Instance.new("Beam")
            tracer.Name = "AraTracer"
            local att0 = Instance.new("Attachment")
            local att1 = Instance.new("Attachment")
            att0.Parent = hrp
            att1.Parent = hrp
            tracer.Attachment0 = att0
            tracer.Attachment1 = att1
            tracer.Color = ColorSequence.new(col)
            tracer.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.3),
                NumberSequenceKeypoint.new(1, 0.5),
            })
            tracer.Width0 = 0.06
            tracer.Width1 = 0.06
            tracer.FaceCamera = true
            tracer.Parent = Workspace
        end)
    end

    espData[plr] = {
        char = char, role = role, hl = hl, bb = bb, tracer = tracer,
        nameLbl = nameLbl, distLbl = distLbl, roleLbl = roleLbl,
        healthBar = barBg, healthFill = healthFill,
    }
end

local function reconcileESP()
    if not Config.ESP.Enabled then
        clearAllESP()
        return
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local should = passesESP(plr) and isAlive(plr)
            local d = espData[plr]
            if should then
                if d and d.char ~= plr.Character then
                    destroyESP(plr)
                    d = nil
                end
                if not d then createESP(plr, roleOf(plr)) end
            elseif d then
                destroyESP(plr)
            end
        end
    end
end

task.spawn(function()
    while Screen.Parent do
        task.wait(0.1)
        pcall(function()
            reconcileESP()
            local cam = getCam()
            local count = 0
            if Config.ESP.Enabled and cam then
                for plr, d in pairs(espData) do
                    local role = roleOf(plr)
                    if role and Config.ESP.Roles[role] then
                        count = count + 1
                        local col = roleColor(role)
                        if d.role ~= role then
                            d.role = role
                            if d.hl then
                                d.hl.FillColor = col
                                d.hl.OutlineColor = col
                            end
                            d.nameLbl.TextColor3 = col
                            d.roleLbl.Text = ROLES[role] and ROLES[role].label or ""
                            if d.tracer then
                                pcall(function()
                                    d.tracer.Color = ColorSequence.new(col)
                                end)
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
                            d.roleLbl.Visible = Config.ESP.Names

                            if d.tracer then
                                d.tracer.Enabled = visible and Config.ESP.Tracers
                                if visible and Config.ESP.Tracers then
                                    pcall(function()
                                        d.tracer.Attachment0.WorldPosition = hrp.Position
                                        d.tracer.Attachment1.WorldPosition = cam.CFrame.Position
                                    end)
                                end
                            end

                            if d.healthBar then
                                d.healthBar.Visible = Config.ESP.Health
                                local frac = CLAMP(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                                d.healthFill.Size = UDim2.fromScale(frac, 1)
                                d.healthFill.BackgroundColor3 = Theme.Bad:Lerp(Theme.Good, frac)
                            end
                        end
                    end
                end
            end
            if espCounter then espCounter.Text = "Activos: " .. count end
        end)
    end
end)

bind(Players.PlayerAdded, function()
    task.delay(0.4, function()
        if Config.ESP.Enabled then pcall(reconcileESP) end
    end)
end)
bind(Players.PlayerRemoving, destroyESP)

--// ============ AIMBOT ============
local aiming = false

local FOVCircle = new("Frame", {
    Name = "FOVCircle", Size = UDim2.fromOffset(2, 2), AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1, Visible = false, ZIndex = 5,
}, Screen)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, FOVCircle)
local fovStroke = new("UIStroke", { Color = Theme.Accent, Thickness = 2, Transparency = 0.3 }, FOVCircle)

local function getTarget()
    local cam = getCam()
    if not cam then return nil end
    local best, bestScore = nil, math.huge
    local mouse = UIS:GetMouseLocation()
    local rayOrigin = cam.CFrame.Position

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and isAlive(plr) and passesAim(plr) then
            local char = plr.Character
            local hrp = char:FindFirstChild("HumanoidRootPart")
            local head = char:FindFirstChild("Head")
            local targetPart = head or hrp

            if targetPart then
                local sp, onScreen = cam:WorldToViewportPoint(targetPart.Position)
                if onScreen and sp.Z > 0 then
                    local d = (Vector2.new(sp.X, sp.Y) - mouse).Magnitude
                    if d <= Config.Aim.FOV and d < bestScore then
                        local ok, hit = pcall(function()
                            local ray = Ray.new(rayOrigin, (targetPart.Position - rayOrigin).Unit * 1000)
                            return Workspace:FindPartOnRay(ray, LP.Character)
                        end)
                        local score = d
                        if ok and hit and hit:IsDescendantOf(char) then
                            score = d - 50
                        end
                        if score < bestScore then
                            best, bestScore = targetPart, score
                        end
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

--// ============ FLY (CFrame, sin reversión del servidor) ============
local fly = {
    enabled = false,
    conn = nil,
    target = nil,
    isVehicle = false,
}

local function flyDetach()
    fly.target = nil
    fly.isVehicle = false

    local char = LP.Character
    if char then
        for _, partObj in ipairs(char:GetDescendants()) do
            if partObj:IsA("BasePart") then
                partObj.CanCollide = true
            end
        end
    end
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

    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.PlatformStand = not isVehicle end
end

local function flyStep()
    if not fly.enabled then return end
    local char = LP.Character
    if not char then return end
    local cam = getCam()
    if not cam then return end

    local part, isVehicle = flyTarget()
    if not part then return end
    if part ~= fly.target then flyAttach(part, isVehicle) end

    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    if hum and not isVehicle and not hum.PlatformStand then
        hum.PlatformStand = true
    end

    local camCF = cam.CFrame
    local move = ZERO3()
    if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + camCF.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - camCF.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + camCF.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - camCF.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.LeftShift) then
        move = move - Vector3.new(0, 1, 0)
    end

    local mag = move.Magnitude
    if mag > 0 then move = move / mag end

    local newPos = hrp.Position + move * Config.Fly.Speed * 0.05
    hrp.CFrame = CFrame.new(newPos) * CFrame.Angles(0, camCF:ToOrientation(), 0)

    for _, partObj in ipairs(char:GetDescendants()) do
        if partObj:IsA("BasePart") then
            partObj.CanCollide = false
        end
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
    if hum then hum.PlatformStand = false end
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then pcall(function() hrp.AssemblyLinearVelocity = ZERO3() end) end
end

local function startFly()
    if fly.conn then return end
    fly.enabled = true
    fly.conn = bind(RunService.RenderStepped, function()
        pcall(flyStep)
    end)
end

bind(LP.CharacterAdded, function(char)
    aiming = false
    if fly.enabled then stopFly() end
    task.wait(0.5)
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
    if Config.ESP.Enabled then pcall(reconcileESP) end
end)

--// ============ TELEPORT ============
local function teleportTo(pos)
    local char = LP.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local hum = char:FindFirstChildOfClass("Humanoid")

    pcall(function()
        if hum then hum.PlatformStand = true end
        hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    end)

    task.wait(0.05)

    pcall(function()
        char:PivotTo(CFrame.new(pos))
    end)

    task.wait(0.05)

    pcall(function()
        if hum then hum.PlatformStand = false end
    end)
end

--// ============ AUTO-ROB (EFICIENTE) ============
local robCache = {}
local robCacheTime = 0

local function refreshRobCache()
    robCache = {}
    robCacheTime = os.clock()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("ProximityPrompt") or obj:IsA("ClickDetector") then
            local parent = obj.Parent
            if parent and parent:IsA("BasePart") and parent.Parent then
                robCache[#robCache + 1] = obj
            end
        end
    end
end

task.spawn(function()
    while Screen.Parent do
        task.wait(5)
        pcall(refreshRobCache)
    end
end)

local function autoRobStep()
    if not Config.Rob.Enabled then return end
    local char = LP.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local range = Config.Rob.Range

    for _, obj in ipairs(robCache) do
        if obj and obj.Parent then
            local dist = (hrp.Position - obj.Parent.Position).Magnitude
            if dist <= range then
                pcall(function()
                    if obj:IsA("ProximityPrompt") then
                        fireproximityprompt(obj)
                    elseif obj:IsA("ClickDetector") then
                        fireclickdetector(obj)
                    end
                end)
            end
        end
    end
end

task.spawn(function()
    while Screen.Parent do
        task.wait(0.8)
        pcall(autoRobStep)
    end
end)

--// ============ ESTADO ============
local function setAim(v)
    Config.Aim.Enabled = v
    if not v then aiming = false end
end
local function setESP(v)
    Config.ESP.Enabled = v
    if v then pcall(reconcileESP) else clearAllESP() end
end
local function setFly(v)
    Config.Fly.Enabled = v
    if v then startFly() else stopFly() end
end
local function setRob(v)
    Config.Rob.Enabled = v
end
local function setAntiAFK(v)
    Config.AntiAFK.Enabled = v
end

local aimW, espW, flyW, robW, tpW, afkW
local aimSeg, espSeg
local roleChecks = {}
local afkTick = 0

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

    local rTeam = row("Equipo objetivo", 68)
    aimSeg = segmentWidget(rTeam, {
        { label = "Todos", value = "Todos" },
        { label = "Prisionero", value = "Prisionero" },
        { label = "Criminal", value = "Criminal" },
        { label = "Policia", value = "Policia" },
    }, function() return Config.Aim.Role end, function(v) Config.Aim.Role = v end)
    caption("El aim solo fija al equipo marcado. Prioriza cabeza.")

    local rFov = row("FOV", 48)
    sliderWidget(rFov, 30, 500, function() return Config.Aim.FOV end, function(v) Config.Aim.FOV = v end)

    local rSm = row("Suavizado", 48)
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
            Text = text, Size = UDim2.fromOffset(62, 24), Position = UDim2.new(1, xoff, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Theme.Panel, TextColor3 = color,
            Font = Enum.Font.GothamBold, TextSize = 10, BorderSizePixel = 0, AutoButtonColor = false,
        }, rQuick)
        new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
        return b
    end
    local bAll = miniBtn("Todos", -76, Theme.Good)
    local bNone = miniBtn("Ninguno", -14, Theme.Bad)
    local function refreshRoles()
        for key, w in pairs(roleChecks) do w.render() end
    end
    bind(bAll.MouseButton1Click, function()
        for key in pairs(ROLES) do Config.ESP.Roles[key] = true end
        refreshRoles()
        pcall(reconcileESP)
    end)
    bind(bNone.MouseButton1Click, function()
        for key in pairs(ROLES) do Config.ESP.Roles[key] = false end
        refreshRoles()
        pcall(reconcileESP)
    end)

    for _, key in ipairs(ROLE_ORDER) do
        local roleRow = row(ROLES[key].label, 34, 30)
        local swatch = new("Frame", {
            Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(14, 10),
            BackgroundColor3 = ROLES[key].color, BorderSizePixel = 0,
        }, roleRow)
        new("UICorner", { CornerRadius = UDim.new(1, 0) }, swatch)
        roleChecks[key] = checkWidget(roleRow, function()
            return Config.ESP.Roles[key] == true
        end, function(v)
            Config.ESP.Roles[key] = v
            pcall(reconcileESP)
        end, ROLES[key].color)
    end
    caption("Marca los roles que quieras ver (uno, varios o los tres).")

    local rN = row("Mostrar nombre")
    toggleWidget(rN, function() return Config.ESP.Names end, function(v) Config.ESP.Names = v end, Theme.Good)

    local rD = row("Mostrar distancia")
    toggleWidget(rD, function() return Config.ESP.Dist end, function(v) Config.ESP.Dist = v end, Theme.Good)

    local rH = row("Barra de vida")
    toggleWidget(rH, function() return Config.ESP.Health end, function(v) Config.ESP.Health = v end, Theme.Good)

    local rT = row("Tracers (línea al jugador)")
    toggleWidget(rT, function() return Config.ESP.Tracers end, function(v) Config.ESP.Tracers = v end, Theme.Good)

    local rM = row("Distancia máxima", 48)
    sliderWidget(rM, 50, 3000, function() return Config.ESP.MaxDist end, function(v) Config.ESP.MaxDist = v end)

    local rC = row("Objetivos", 30)
    espCounter = new("TextLabel", {
        Text = "Activos: 0", Size = UDim2.new(0, 100, 1, 0), Position = UDim2.new(1, -14, 0, 0),
        AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Right,
    }, rC)
end

section("FLY")
do
    local r = row("Fly (a pie y en vehículo)")
    flyW = toggleWidget(r, function() return Config.Fly.Enabled end, setFly)
    keybindWidget(r, function() return Config.Fly.Key end, function(k) Config.Fly.Key = k end)

    local rS = row("Velocidad", 48)
    sliderWidget(rS, 20, 400, function() return Config.Fly.Speed end, function(v) Config.Fly.Speed = v end)

    caption("WASD se mueve · Espacio sube · Ctrl/Shift baja. Vehículos se reenganchan solos.")
end

section("TELEPORT")
do
    local r = row("Teleport a ubicación", 34)
    local tpBtnHolder = new("Frame", {
        Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(12, 34), BackgroundTransparency = 1,
    }, r)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, tpBtnHolder)

    local savedPos = nil
    local function makeTpBtn(text, pos)
        local b = new("TextButton", {
            Text = text, Size = UDim2.new(1 / #TELEPORT_LOCATIONS, -4, 1, 0),
            BackgroundColor3 = Theme.Panel, TextColor3 = Theme.Sub, Font = Enum.Font.Gotham,
            TextSize = 10, BorderSizePixel = 0, AutoButtonColor = false,
        }, tpBtnHolder)
        new("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
        bind(b.MouseButton1Click, function()
            teleportTo(pos)
        end)
        return b
    end

    for _, loc in ipairs(TELEPORT_LOCATIONS) do
        makeTpBtn(loc.label, loc.pos)
    end

    local bSave = new("TextButton", {
        Text = "Guardar", Size = UDim2.fromOffset(60, 22), Position = UDim2.new(1, -70, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Theme.Accent, TextColor3 = Theme.On,
        Font = Enum.Font.GothamBold, TextSize = 10, BorderSizePixel = 0, AutoButtonColor = false,
    }, r)
    new("UICorner", { CornerRadius = UDim.new(0, 6) }, bSave)
    bind(bSave.MouseButton1Click, function()
        local char = LP.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            savedPos = hrp.Position
            bSave.Text = "Guardado ✓"
            task.delay(1.5, function()
                if bSave.Text == "Guardado ✓" then bSave.Text = "Guardar" end
            end)
        end
    end)

    local bLoad = new("TextButton", {
        Text = "Cargar", Size = UDim2.fromOffset(56, 22), Position = UDim2.new(1, -8, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Theme.Panel, TextColor3 = Theme.Sub,
        Font = Enum.Font.GothamBold, TextSize = 10, BorderSizePixel = 0, AutoButtonColor = false,
    }, r)
    new("UICorner", { CornerRadius = UDim.new(0, 6) }, bLoad)
    bind(bLoad.MouseButton1Click, function()
        if savedPos then teleportTo(savedPos) end
    end)

    caption("Las coordenadas son aproximadas del mapa base de Jailbreak. Usa Guardar/Cargar para tu posición personal.")
end

section("ANTI-AFK")
do
    local r = row("Anti-AFK (evitar expulsión por inactividad)")
    afkW = toggleWidget(r, function() return Config.AntiAFK.Enabled end, setAntiAFK)
    keybindWidget(r, function() return Config.MenuKey end, function(k) Config.MenuKey = k end)

    caption("Mueve tu personaje ligeramente cada 30 segundos para evitar ser expulsado por inactividad.")
end

section("ROB")
do
    local r = row("Auto-Rob (automatizar robos)")
    robW = toggleWidget(r, function() return Config.Rob.Enabled end, setRob)
    keybindWidget(r, function() return Config.Rob.Key end, function(k) Config.Rob.Key = k end)

    local rR = row("Rango", 48)
    sliderWidget(rR, 5, 50, function() return Config.Rob.Range end, function(v) Config.Rob.Range = v end)

    caption("Activa y acerca al objetivo (banco, tienda, caja, etc.) para robar automáticamente.")
    caption("⚠ Advertencia: puede causar problemas de rendimiento en ejecutores débiles.", Theme.Warn)
end

section("SISTEMA")
do
    local r = row("Reconstruir ESP")
    local b = new("TextButton", {
        Text = "↻", Size = UDim2.fromOffset(30, 24), Position = UDim2.new(1, -14, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = Theme.Panel, TextColor3 = Theme.Accent,
        Font = Enum.Font.GothamBold, TextSize = 14, BorderSizePixel = 0, AutoButtonColor = false,
    }, r)
    new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
    bind(b.MouseButton1Click, function()
        clearAllESP()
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
    if Config.Rob.Key and k == Config.Rob.Key then setRob(not Config.Rob.Enabled) return end
end)

bind(UIS.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        aiming = false
    end
end)

bind(HideBtn.MouseButton1Click, function() Main.Visible = false end)

--// ============ ANTI-AFK LOOP ============
task.spawn(function()
    while Screen.Parent do
        task.wait(30)
        if Config.AntiAFK.Enabled then
            pcall(function()
                local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.Jump = true
                    task.wait(0.5)
                    hum.Jump = false
                end
            end)
            afkTick = afkTick + 1
        end
    end
end)

--// ============ UNLOAD ============
local function Unload()
    pcall(stopFly)
    pcall(clearAllESP)
    for _, c in ipairs(Conn) do pcall(function() c:Disconnect() end) end
    CLEAR_TABLE(Conn)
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
        if robW then robW.render(Config.Rob.Enabled) end
        if afkW then afkW.render(Config.AntiAFK.Enabled) end
        if aimSeg then aimSeg.render() end
    end
end)
