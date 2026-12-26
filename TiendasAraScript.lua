--[[ ==========================================================================
     Tiendas Ara HUB  ·  v5.0.0  ·  Jailbreak (cliente)
     Reescritura completa.
       · Aim: BindToRenderStep (Camera+1), suavizado normalizado por dt,
              raycast de linea de vision, fijado de objetivo, cabeza/torso.
       · ESP: dirigido por eventos (Team / CharacterAdded / Died) en lugar de
              sondeo constante, con barrido de seguridad lento.
       · Fly: LinearVelocity + AlignOrientation, estado Physics, soporte de
              vehiculos sin pisar su chasis.
       · UI: pestanas, animaciones, persistencia en disco, controles tactiles,
              notificaciones, minimizar, cierre con Escape y boton de descarga.
     ========================================================================== ]]

if getgenv().AraHub then pcall(function() getgenv().AraHub.Unload() end) end

local Players       = game:GetService("Players")
local RunService    = game:GetService("RunService")
local UIS           = game:GetService("UserInputService")
local TweenService  = game:GetService("TweenService")
local HttpService   = game:GetService("HttpService")
local Workspace     = game:GetService("Workspace")
local LP            = Players.LocalPlayer

local V2, V3   = Vector2.new, Vector3.new
local CF       = CFrame.new
local OF       = UDim2.fromOffset
local TWEEN    = TweenInfo.new
local INST     = Instance.new
local ROUND    = function(v) return math.floor(v + 0.5) end

local Conn = {}
local function bind(sig, fn)
    local c = sig:Connect(fn); Conn[#Conn + 1] = c; return c
end
local function unbindAll()
    for _, c in ipairs(Conn) do pcall(function() c:Disconnect() end) end
    table.clear(Conn)
end

local function getCam() return Workspace.CurrentCamera end
local function charOf(plr)
    local c = plr.Character
    if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart")
    if not (h and r) then return end
    return c, r, h
end
local function isAlive(plr)
    local _, _, h = charOf(plr)
    return h ~= nil and h.Health > 0
end

------------------------------------------------------------------ CONFIG ----
local DIR, FILE = "AraHub", "AraHub/config.json"

local DEFAULTS = {
    MenuKey = "RightShift",
    Aim = {
        Enabled = false, Key = "Z", Smooth = 0.35, FOV = 150,
        Part = "Cabeza", Role = "Todos", VisibleCheck = true, Stick = true,
    },
    ESP = {
        Enabled = false, Key = "X", MaxDist = 900,
        Health = true, Names = true, Distance = true, RoleTag = true,
        Roles = { Prisoner = true, Criminal = true, Police = true },
    },
    Fly = { Enabled = false, Key = "V", Speed = 110 },
    UI = { Minimized = false, Tab = 1 },
}

local function deepCopy(t)
    local o = {}
    for k, v in pairs(t) do o[k] = type(v) == "table" and deepCopy(v) or v end
    return o
end

local Config = deepCopy(DEFAULTS)

local function loadConfig()
    if not (writefile and isfile and isfolder and makefolder) then return end
    pcall(function()
        if not isfolder(DIR) then makefolder(DIR) end
        if not isfile(FILE) then return end
        local data = HttpService:JSONDecode(readfile(FILE))
        for k, v in pairs(data) do
            if type(v) == "table" and type(Config[k]) == "table" then
                for k2, v2 in pairs(v) do
                    if Config[k][k2] ~= nil then Config[k][k2] = v2 end
                end
            elseif Config[k] ~= nil then
                Config[k] = v
            end
        end
    end)
end

local function saveConfig()
    if not (writefile and isfolder and makefolder) then return end
    pcall(function()
        if not isfolder(DIR) then makefolder(DIR) end
        writefile(FILE, HttpService:JSONEncode(Config))
    end)
end

local saveQueued = false
local function queueSave()
    if saveQueued then return end
    saveQueued = true
    task.delay(1, function() saveQueued = false; saveConfig() end)
end

local function keyOf(n) return n and Enum.KeyCode[n] end
local function keyName(k) return k and k.Name or "—" end

loadConfig()

------------------------------------------------------------------- TEMA ----
local Theme = {
    Bg        = Color3.fromRGB(14, 15, 20),
    Bg2       = Color3.fromRGB(20, 22, 30),
    Surface   = Color3.fromRGB(27, 30, 40),
    SurfaceHi = Color3.fromRGB(37, 41, 55),
    Stroke    = Color3.fromRGB(50, 55, 72),
    Text      = Color3.fromRGB(234, 237, 246),
    Dim       = Color3.fromRGB(136, 144, 165),
    Accent    = Color3.fromRGB(124, 92, 255),
    Accent2   = Color3.fromRGB(64, 196, 255),
    Good      = Color3.fromRGB(74, 222, 128),
    Warn      = Color3.fromRGB(250, 204, 21),
    Bad       = Color3.fromRGB(248, 113, 113),
}

local ROLE_ORDER = { "Prisoner", "Criminal", "Police" }
local ROLE_MATCH = {
    Prisoner = { "prison", "convict" },
    Criminal = { "crim", "robber" },
    Police   = { "police", "cop", "guard" },
}
local ROLE_COLOR = {
    Prisoner = Color3.fromRGB(96, 224, 150),
    Criminal = Color3.fromRGB(244, 96, 96),
    Police   = Color3.fromRGB(72, 152, 255),
}
local ROLE_LABEL = { Prisoner = "Preso", Criminal = "Criminal", Police = "Policía" }

local function roleOf(plr)
    local t = plr.Team
    if not t then return end
    local n = string.lower(t.Name)
    for _, role in ipairs(ROLE_ORDER) do
        for _, pat in ipairs(ROLE_MATCH[role]) do
            if string.find(n, pat, 1, true) then return role end
        end
    end
end

local function roleColor(role) return ROLE_COLOR[role] or Theme.Dim end

local function passesESP(plr)
    local r = roleOf(plr)
    if not r then return true end          -- equipo desconocido: se muestra igual
    return Config.ESP.Roles[r] == true
end

local function passesAim(plr)
    if Config.Aim.Role == "Todos" then return true end
    return roleOf(plr) == Config.Aim.Role
end

---------------------------------------------------------- ENDURECER CHAR ----
local function hardenCharacter(char)
    local hum = char:WaitForChild("Humanoid", 8)
    if not hum then return end
    pcall(function() hum.MaxSlopeAngle = 90 end)
    if sethiddenproperty then
        pcall(function() sethiddenproperty(hum, "MaxSlopeAngle", 90) end)
    end
end

--------------------------------------------------------------- GUI BASE ----
local function new(class, props, parent)
    local i = INST(class)
    for k, v in pairs(props or {}) do i[k] = v end
    i.Parent = parent
    return i
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function stroke(p, c, t, th)
    return new("UIStroke", { Color = c, Transparency = t or 0.4, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
end
local function pad(p, n) return new("UIPadding", { PaddingLeft = UDim.new(0, n), PaddingRight = UDim.new(0, n), PaddingTop = UDim.new(0, n), PaddingBottom = UDim.new(0, n) }, p) end

local Screen = new("ScreenGui", {
    Name = "AraHub", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 2147483000,
}, (gethui and gethui()) or LP:WaitForChild("PlayerGui"))

------------------------------------------------------------ NOTIFICACIONES --
local Toasts = new("Frame", {
    AnchorPoint = V2(1, 1), Position = UD2(1, -14, 1, -14),
    Size = OF(280, 0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1, ZIndex = 40,
}, Screen)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom }, Toasts)

local toastCount = 0
local function notify(text, kind)
    kind = kind or "info"
    local col = kind == "ok" and Theme.Good or kind == "warn" and Theme.Warn or kind == "bad" and Theme.Bad or Theme.Accent
    toastCount += 1
    local card = new("Frame", {
        Size = UD2(1, 0, 0, 34), BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 1, LayoutOrder = toastCount, ZIndex = 41,
    }, Toasts)
    corner(card, 9)
    local s = stroke(card, col, 1, 1)
    new("Frame", { Size = UD2(0, 3, 1, -14), Position = UD2(0, 8, 0, 7), BackgroundColor3 = col, ZIndex = 42 }, card)
    local lbl = new("TextLabel", {
        Size = UD2(1, -26, 1, 0), Position = UD2(0, 18, 0, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Text = text, ZIndex = 42,
    }, card)
    TweenService:Create(card, TWEEN(0.18), { BackgroundTransparency = 0.05 }):Play()
    TweenService:Create(s, TWEEN(0.18), { Transparency = 0.55 }):Play()
    task.delay(2.6, function()
        if not card.Parent then return end
        local t = TweenService:Create(card, TWEEN(0.22), { BackgroundTransparency = 1 })
        TweenService:Create(s, TWEEN(0.22), { Transparency = 1 }):Play()
        TweenService:Create(lbl, TWEEN(0.22), { TextTransparency = 1 }):Play()
        t:Play(); t.Completed:Wait(); card:Destroy()
    end)
end

------------------------------------------------------------ PANEL PRINCIPAL -
local Main = new("Frame", {
    Name = "Main", Position = UD2(0, 46, 0, 90), Size = OF(384, 528),
    BackgroundColor3 = Theme.Bg, BorderSizePixel = 0, ClipsDescendants = true,
    Visible = not Config.UI.Minimized, ZIndex = 10,
}, Screen)
corner(Main, 14)
stroke(Main, Theme.Stroke, 0.25, 1)

local BgImage = new("ImageLabel", {
    Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1,
    Image = "rbxassetid://9968344956", ScaleType = Enum.ScaleType.Crop,
    ImageTransparency = 0.8, ZIndex = 10,
}, Main)
corner(BgImage, 14)

local Header = new("Frame", {
    Size = UD2(1, 0, 0, 74), BackgroundColor3 = Theme.Bg2, BorderSizePixel = 0, ZIndex = 12,
}, Main)
corner(Header, 14)
new("Frame", { Size = UD2(1, 0, 0, 20), Position = UD2(0, 0, 1, -20), BackgroundColor3 = Theme.Bg2, BorderSizePixel = 0, ZIndex = 12 }, Header)

local Grad = new("Frame", { Size = UD2(1, 0, 0, 2), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, ZIndex = 13 }, Header)
local GradG = new("UIGradient", {
    Color = ColorSequence.new(Theme.Accent, Theme.Accent2),
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1),
    }),
}, Grad)

local Logo = new("Frame", {
    Size = OF(30, 30), Position = UD2(0, 14, 0, 14),
    BackgroundColor3 = Theme.Accent, ZIndex = 14,
}, Header)
corner(Logo, 9)
new("UIGradient", { Color = ColorSequence.new(Theme.Accent, Theme.Accent2) }, Logo)
new("TextLabel", {
    Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack,
    Text = "A", TextSize = 17, TextColor3 = Color3.new(1, 1, 1), ZIndex = 15,
}, Logo)

new("TextLabel", {
    Size = OF(150, 16), Position = UD2(0, 54, 0, 15), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, Text = "TIENDAS ARA", TextSize = 14,
    TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14,
}, Header)

new("TextLabel", {
    Size = OF(50, 12), Position = UD2(0, 54, 0, 33), BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium, Text = "Jailbreak", TextSize = 10,
    TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14,
}, Header)

local VerChip = new("TextLabel", {
    Size = OF(38, 14), Position = UD2(0, 108, 0, 16), BackgroundColor3 = Theme.Surface,
    Font = Enum.Font.GothamBold, Text = "v5.0", TextSize = 9, TextColor3 = Theme.Accent2, ZIndex = 14,
}, Header)
corner(VerChip, 5)

local StatusRow = new("Frame", {
    Size = OF(140, 14), Position = UD2(0, 54, 0, 48), BackgroundTransparency = 1, ZIndex = 14,
}, Header)
local StatusDot = new("Frame", {
    Size = OF(6, 6), Position = UD2(0, 0, 0.5, -3), AnchorPoint = V2(0, 0.5),
    BackgroundColor3 = Theme.Good, ZIndex = 15,
}, StatusRow)
corner(StatusDot, 3)
local StatusLbl = new("TextLabel", {
    Size = OF(130, 12), Position = UD2(0, 11, 0, 0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium, Text = "listo", TextSize = 10,
    TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 15,
}, StatusRow)

local function headerBtn(txt, x, color)
    local b = new("TextButton", {
        Size = OF(22, 22), Position = UD2(1, x, 0, 16), BackgroundColor3 = Theme.Surface,
        Font = Enum.Font.GothamBold, Text = txt, TextSize = 12,
        TextColor3 = color or Theme.Dim, AutoButtonColor = false, ZIndex = 15,
    }, Header)
    corner(b, 6)
    bind(b.MouseEnter, function() TweenService:Create(b, TWEEN(0.12), { BackgroundColor3 = Theme.SurfaceHi, TextColor3 = Theme.Text }):Play() end)
    bind(b.MouseLeave, function() TweenService:Create(b, TWEEN(0.12), { BackgroundColor3 = Theme.Surface, TextColor3 = color or Theme.Dim }):Play() end)
    return b
end

local MinBtn = headerBtn("—", -58)
local CloseBtn = headerBtn("×", -32)

-- barra de pestañas
local TabBar = new("Frame", {
    Size = UD2(1, 0, 0, 34), Position = UD2(0, 0, 0, 74), BackgroundColor3 = Theme.Bg2,
    BackgroundTransparency = 0.35, ZIndex = 12,
}, Main)
new("Frame", { Size = UD2(1, 0, 0, 1), Position = UD2(0, 0, 1, -1), BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0, ZIndex = 12 }, TabBar)

local Body = new("Frame", { Size = UD2(1, 0, 1, -108), Position = UD2(0, 0, 0, 108), BackgroundTransparency = 1, ZIndex = 12 }, Main)

local TABS = { "Visual", "Combate", "Vuelo", "Ajustes" }
local tabButtons, pages = {}, {}
local activeTab = math.clamp(Config.UI.Tab or 1, 1, #TABS)

for idx, name in ipairs(TABS) do
    local b = new("TextButton", {
        Size = UD2(1 / #TABS, 0, 1, -1), Position = UD2((idx - 1) / #TABS, 0, 0, 0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, Text = name,
        TextSize = 11, TextColor3 = Theme.Dim, AutoButtonColor = false, ZIndex = 13,
    }, TabBar)
    local ul = new("Frame", {
        Size = UD2(0, 0, 0, 2), Position = UD2(0.5, 0, 1, -2), AnchorPoint = V2(0.5, 1),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, ZIndex = 14,
    }, b)
    new("UIGradient", { Color = ColorSequence.new(Theme.Accent, Theme.Accent2) }, ul)
    tabButtons[idx] = { btn = b, under = ul }

    local page = new("ScrollingFrame", {
        Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1,
        CanvasSize = UD2(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Stroke,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = idx == activeTab, ZIndex = 12,
    }, Body)
    pad(page, 12)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, page)
    pages[idx] = page
end

local function switchTab(i)
    activeTab = i
    Config.UI.Tab = i
    for k, t in pairs(tabButtons) do
        local on = k == i
        pages[k].Visible = on
        TweenService:Create(t.btn, TWEEN(0.15), { TextColor3 = on and Theme.Text or Theme.Dim }):Play()
        TweenService:Create(t.under, TWEEN(0.18), { Size = on and UD2(0.55, 0, 0, 2) or UD2(0, 0, 0, 2) }):Play()
    end
end
for i, t in pairs(tabButtons) do
    bind(t.btn.MouseButton1Click, function() switchTab(i) end)
end
switchTab(activeTab)

-- pie
local Footer = new("Frame", {
    Size = UD2(1, 0, 0, 26), Position = UD2(0, 0, 1, -26), BackgroundColor3 = Theme.Bg2,
    BackgroundTransparency = 0.3, ZIndex = 12,
}, Main)
new("TextLabel", {
    Size = UD2(1, -24, 1, 0), Position = UD2(0, 12, 0, 0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium, Text = "Ara HUB  ·  guardado automático", TextSize = 9,
    TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
}, Footer)
local SaveDot = new("Frame", {
    Size = OF(5, 5), Position = UD2(1, -14, 0.5, 0), AnchorPoint = V2(0.5, 0.5),
    BackgroundColor3 = Theme.Good, ZIndex = 13,
}, Footer)
corner(SaveDot, 3)

-- píldora minimizada
local Pill = new("TextButton", {
    Size = OF(112, 32), Position = UD2(0, 46, 0, 90), BackgroundColor3 = Theme.Bg,
    Font = Enum.Font.GothamBold, Text = "Ara HUB", TextSize = 12,
    TextColor3 = Theme.Text, AutoButtonColor = false, Visible = Config.UI.Minimized, ZIndex = 10,
}, Screen)
corner(Pill, 10)
stroke(Pill, Theme.Accent, 0.45, 1)
new("TextLabel", {
    Size = OF(8, 8), Position = UD2(0, 10, 0.5, 0), AnchorPoint = V2(0, 0.5),
    BackgroundColor3 = Theme.Good, BackgroundTransparency = 1, Text = "●",
    TextColor3 = Theme.Good, TextSize = 10, ZIndex = 11,
}, Pill)

local function setMinimized(on)
    Config.UI.Minimized = on
    Main.Visible = not on
    Pill.Visible = on
    queueSave()
end
bind(MinBtn.MouseButton1Click, function() setMinimized(true) end)
bind(Pill.MouseButton1Click, function() setMinimized(false) end)

------------------------------------------------------------ ARRASTRE -------
do
    local dragging, off
    bind(Header.InputBegan, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging, off = true, inp.Position - Main.AbsolutePosition
        end
    end)
    bind(UIS.InputChanged, function(inp)
        if not dragging then return end
        if inp.UserInputType ~= Enum.UserInputType.MouseMovement and inp.UserInputType ~= Enum.UserInputType.Touch then return end
        local p = inp.Position - off
        Main.Position = UD2(0, math.clamp(p.X, 0, Screen.AbsoluteSize.X - Main.AbsoluteSize.X),
            0, math.clamp(p.Y, 0, Screen.AbsoluteSize.Y - Main.AbsoluteSize.Y))
    end)
    bind(UIS.InputEnded, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

-------------------------------------------------------------- WIDGETS ------
local order = 0
local function nextOrder() order += 1; return order end

local function section(page, title)
    local f = new("Frame", { Size = UD2(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = nextOrder(), ZIndex = 12 }, page)
    new("Frame", { Size = OF(3, 12), Position = UD2(0, 0, 0.5, 0), AnchorPoint = V2(0, 0.5), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, ZIndex = 13 }, f)
    new("TextLabel", {
        Size = UD2(1, -12, 1, 0), Position = UD2(0, 10, 0, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, Text = string.upper(title), TextSize = 10,
        TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
    }, f)
    return f
end

local function row(page, text, h)
    h = h or 40
    local f = new("Frame", {
        Size = UD2(1, 0, 0, h), BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0.25, LayoutOrder = nextOrder(), ZIndex = 12,
    }, page)
    corner(f, 9)
    local s = stroke(f, Theme.Stroke, 0.55, 1)
    bind(f.MouseEnter, function() TweenService:Create(s, TWEEN(0.12), { Color = Theme.SurfaceHi, Transparency = 0.2 }):Play() end)
    bind(f.MouseLeave, function() TweenService:Create(s, TWEEN(0.12), { Color = Theme.Stroke, Transparency = 0.55 }):Play() end)
    local centered = h <= 40
    local lbl = new("TextLabel", {
        Size = centered and UD2(1, -110, 1, 0) or UD2(1, -20, 0, 16),
        Position = centered and UD2(0, 12, 0, 0) or UD2(0, 12, 0, 8),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, Text = text, TextSize = 12,
        TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13,
    }, f)
    return f, lbl
end

local function toggle(page, label, get, set)
    local r = row(page, label)
    local track = new("Frame", {
        Size = OF(38, 20), Position = UD2(1, -12, 0.5, 0), AnchorPoint = V2(1, 0.5),
        BackgroundColor3 = Theme.SurfaceHi, ZIndex = 13,
    }, r)
    corner(track, 10)
    local knob = new("Frame", {
        Size = OF(16, 16), Position = UD2(0, 2, 0.5, 0), AnchorPoint = V2(0, 0.5),
        BackgroundColor3 = Theme.Dim, ZIndex = 14,
    }, track)
    corner(knob, 8)
    local btn = new("TextButton", { Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 15 }, track)

    local function render()
        local v = get() and true or false
        TweenService:Create(track, TWEEN(0.16), {
            BackgroundColor3 = v and Theme.Accent or Theme.SurfaceHi, BackgroundTransparency = v and 0 or 0,
        }):Play()
        TweenService:Create(knob, TWEEN(0.16), {
            Position = v and UD2(1, -18, 0.5, 0) or UD2(0, 2, 0.5, 0),
            BackgroundColor3 = v and Color3.new(1, 1, 1) or Theme.Dim,
        }):Play()
    end
    bind(btn.MouseButton1Click, function() set(not get()); render(); queueSave() end)
    render()
    return { render = render }
end

local function check(page, label, get, set)
    local r = row(page, label, 34)
    local box = new("Frame", {
        Size = OF(18, 18), Position = UD2(1, -12, 0.5, 0), AnchorPoint = V2(1, 0.5),
        BackgroundColor3 = Theme.SurfaceHi, ZIndex = 13,
    }, r)
    corner(box, 5)
    local s = stroke(box, Theme.Stroke, 0.4, 1)
    local mark = new("TextLabel", {
        Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        Text = "✓", TextSize = 13, TextColor3 = Theme.Bg, Visible = false, ZIndex = 14,
    }, box)
    local btn = new("TextButton", { Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 15 }, box)
    local function render()
        local v = get() and true or false
        mark.Visible = v
        TweenService:Create(box, TWEEN(0.14), { BackgroundColor3 = v and Theme.Accent or Theme.SurfaceHi }):Play()
        TweenService:Create(s, TWEEN(0.14), { Transparency = v and 1 or 0.4 }):Play()
    end
    bind(btn.MouseButton1Click, function() set(not get()); render(); queueSave() end)
    render()
    return { render = render }
end

local listening
local function keybind(page, label, get, set)
    local r = row(page, label)
    local b = new("TextButton", {
        Size = OF(62, 22), Position = UD2(1, -58, 0.5, 0), AnchorPoint = V2(1, 0.5),
        BackgroundColor3 = Theme.SurfaceHi, Font = Enum.Font.GothamBold,
        Text = keyName(get()), TextSize = 10, TextColor3 = Theme.Text,
        AutoButtonColor = false, ZIndex = 14,
    }, r)
    corner(b, 6)
    local s = stroke(b, Theme.Stroke, 0.4, 1)
    local ctl = { btn = b }
    local function render()
        local k = get()
        b.Text = k and keyName(k) or "—"
        b.TextColor3 = k and Theme.Text or Theme.Dim
    end
    ctl.render = render
    bind(b.MouseButton1Click, function()
        if listening then
            if listening.btn == b then
                listening = nil; render(); s.Color = Theme.Stroke
                return
            end
            pcall(listening.render)
            listening.btn.BackgroundColor3 = Theme.SurfaceHi
        end
        listening = ctl
        b.Text = "…"; b.TextColor3 = Theme.Accent
        s.Color = Theme.Accent
    end)
    bind(b.MouseButton2Click, function()
        if listening and listening.btn == b then listening = nil end
        set(nil); render(); s.Color = Theme.Stroke
        queueSave()
    end)
    render()
    return ctl
end

local function slider(page, label, min, max, step, get, set, fmt)
    local r = row(page, label, 46)
    local value = new("TextLabel", {
        Size = OF(56, 16), Position = UD2(1, -12, 0, 7), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, Text = "", TextSize = 11, TextColor3 = Theme.Accent2,
        TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 13,
    }, r)
    local bar = new("Frame", {
        Size = UD2(1, -24, 0, 5), Position = UD2(0, 12, 1, -13),
        BackgroundColor3 = Theme.SurfaceHi, ZIndex = 13,
    }, r)
    corner(bar, 3)
    local fill = new("Frame", { Size = UD2(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, ZIndex = 14 }, bar)
    corner(fill, 3)
    new("UIGradient", { Color = ColorSequence.new(Theme.Accent, Theme.Accent2) }, fill)
    local knob = new("Frame", {
        Size = OF(11, 11), AnchorPoint = V2(0.5, 0.5), Position = UD2(0, 0, 0.5, 0),
        BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 15,
    }, bar)
    corner(knob, 6)
    local hit = new("TextButton", { Size = UD2(1, 0, 1, 14), Position = UD2(0, 0, 0.5, -7), BackgroundTransparency = 1, Text = "", ZIndex = 16 }, bar)
    local held = false

    local function render()
        local v = math.clamp(get(), min, max)
        local a = (v - min) / (max - min)
        fill.Size = UD2(a, 0, 1, 0)
        knob.Position = UD2(a, 0, 0.5, 0)
        value.Text = fmt and fmt(v) or tostring(ROUND(v))
    end

    local function apply(absX)
        local a = math.clamp((absX - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local v = min + (max - min) * a
        if step then v = ROUND(v / step) * step end
        set(math.clamp(v, min, max))
        render()
    end

    bind(hit.InputBegan, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            held = true; apply(inp.Position.X)
        end
    end)
    bind(UIS.InputChanged, function(inp)
        if held and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            apply(inp.Position.X)
        end
    end)
    bind(UIS.InputEnded, function(inp)
        if held and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
            held = false; queueSave()
        end
    end)
    render()
    return { render = render }
end

local function segment(page, label, options, get, set)
    local r = row(page, label, 62)
    local holder = new("Frame", {
        Size = UD2(1, -24, 0, 26), Position = UD2(0, 12, 0, 30),
        BackgroundColor3 = Theme.SurfaceHi, BackgroundTransparency = 0.35, ZIndex = 13,
    }, r)
    corner(holder, 7)
    local btns = {}
    for i, opt in ipairs(options) do
        local b = new("TextButton", {
            Size = UD2(1 / #options, -3, 1, -4), Position = UD2((i - 1) / #options, 0, 0, 2),
            BackgroundColor3 = Theme.Surface, BackgroundTransparency = 0.4,
            Font = Enum.Font.GothamBold, Text = opt, TextSize = 10,
            TextColor3 = Theme.Dim, AutoButtonColor = false, ZIndex = 14,
        }, holder)
        corner(b, 5)
        btns[i] = { btn = b, val = opt }
        bind(b.MouseButton1Click, function() set(opt); queueSave() end)
    end
    local function render()
        local cur = get()
        for _, e in ipairs(btns) do
            local on = e.val == cur
            TweenService:Create(e.btn, TWEEN(0.14), {
                BackgroundColor3 = on and Theme.Accent or Theme.Surface,
                BackgroundTransparency = on and 0 or 0.4,
                TextColor3 = on and Color3.new(1, 1, 1) or Theme.Dim,
            }):Play()
        end
    end
    render()
    return { render = render }
end

local function action(page, label, sub, btnText, color, fn)
    local r = row(page, label, 44)
    if sub then
        new("TextLabel", {
            Size = UD2(1, -120, 0, 14), Position = UD2(0, 12, 0, 24), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, Text = sub, TextSize = 10, TextColor3 = Theme.Dim,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13,
        }, r)
    end
    local b = new("TextButton", {
        Size = OF(78, 24), Position = UD2(1, -12, 0.5, 0), AnchorPoint = V2(1, 0.5),
        BackgroundColor3 = color or Theme.Accent, Font = Enum.Font.GothamBold,
        Text = btnText, TextSize = 10, TextColor3 = Color3.new(1, 1, 1),
        AutoButtonColor = false, ZIndex = 14,
    }, r)
    corner(b, 6)
    bind(b.MouseEnter, function() TweenService:Create(b, TWEEN(0.12), { BackgroundTransparency = 0.15 }):Play() end)
    bind(b.MouseLeave, function() TweenService:Create(b, TWEEN(0.12), { BackgroundTransparency = 0 }):Play() end)
    bind(b.MouseButton1Click, function() fn() end)
    return r
end

local function caption(page, text)
    local l = new("TextLabel", {
        Size = UD2(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, Text = text, TextSize = 10, TextColor3 = Theme.Dim,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = nextOrder(), ZIndex = 12,
    }, page)
    return l
end

--------------------------------------------------------------- AIMBOT ------
local aiming = false
local currentTarget, stickUntil = nil, 0

local FOVCircle = new("Frame", {
    AnchorPoint = V2(0.5, 0.5), Size = OF(Config.Aim.FOV * 2, Config.Aim.FOV * 2),
    BackgroundTransparency = 1, Visible = false, ZIndex = 30,
}, Screen)
corner(FOVCircle, 999)
local fovStroke = stroke(FOVCircle, Theme.Accent, 0.35, 1.5)
local dot = new("Frame", { Size = OF(3, 3), AnchorPoint = V2(0.5, 0.5), Position = UD2(0.5, 0, 0.5, 0), BackgroundColor3 = Theme.Accent, ZIndex = 31 }, FOVCircle)
corner(dot, 2)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function hasLOS(hrp, camPos)
    if not Config.Aim.VisibleCheck then return true end
    rayParams.FilterDescendantsInstances = { LP.Character, hrp.Parent }
    local hit = Workspace:Raycast(camPos, hrp.Position - camPos, rayParams)
    return hit == nil or hit.Instance:IsDescendantOf(hrp.Parent)
end

local function aimPoint(char, hrp)
    if Config.Aim.Part == "Cabeza" then
        local head = char:FindFirstChild("Head")
        if head and head:IsA("BasePart") then return head.Position end
    end
    return hrp.Position
end

local function evaluate(plr, cam, mouse, fovMult)
    local char, hrp, hum = charOf(plr)
    if not (char and hrp and hum.Health > 0) then return end
    local pos = aimPoint(char, hrp)
    local sp, onScreen = cam:WorldToViewportPoint(pos)
    if not onScreen or sp.Z <= 0 then return end
    local d = (V2(sp.X, sp.Y) - mouse).Magnitude
    if d > Config.Aim.FOV * (fovMult or 1) then return end
    if not hasLOS(hrp, cam.CFrame.Position) then return end
    return d, pos
end

local function getTarget()
    local cam = getCam()
    if not cam then return end
    local mouse = UIS:GetMouseLocation()

    if Config.Aim.Stick and currentTarget and os.clock() < stickUntil then
        if currentTarget.Parent and isAlive(currentTarget) and passesAim(currentTarget) then
            local _, pos = evaluate(currentTarget, cam, mouse, 1.35)
            if pos then return pos end
        end
        currentTarget = nil
    end

    local best, bestD, bestPos
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and passesAim(plr) then
            local d, pos = evaluate(plr, cam, mouse, 1)
            if d and (not bestD or d < bestD) then
                best, bestD, bestPos = plr, d, pos
            end
        end
    end

    if best then
        currentTarget = best
        stickUntil = os.clock() + 0.6
        return bestPos
    end
    currentTarget = nil
end

local AIM_STEP = "AraHubAim"
RunService:BindToRenderStep(AIM_STEP, Enum.RenderPriority.Camera.Value + 1, function(dt)
    if not (Config.Aim.Enabled and aiming) then
        if FOVCircle.Visible then FOVCircle.Visible = false end
        return
    end
    local cam = getCam()
    if not cam then return end

    local mouse = UIS:GetMouseLocation()
    FOVCircle.Position = UD2(0, mouse.X, 0, mouse.Y)
    FOVCircle.Size = OF(Config.Aim.FOV * 2, Config.Aim.FOV * 2)
    FOVCircle.Visible = true

    local target = getTarget()
    if target then
        fovStroke.Color = Theme.Accent2
        local alpha = 1 - math.exp(-16 * dt / math.max(Config.Aim.Smooth, 0.02))
        cam.CFrame = cam.CFrame:Lerp(CF(cam.CFrame.Position, target), math.clamp(alpha, 0, 1))
    else
        fovStroke.Color = Theme.Accent
    end
end)

--------------------------------------------------------------- FLY ---------
local fly = { lv = nil, ao = nil, att = nil, conn = nil }
local held = { F = false, B = false, L = false, R = false, U = false, D = false }

local function flyTarget()
    local _, hrp, hum = charOf(LP)
    if not hrp then return end
    if hum.SeatPart then
        local seat = hum.SeatPart
        local model = seat:FindFirstAncestorOfClass("Model")
        return (model and model.PrimaryPart) or seat, true
    end
    return hrp, false
end

local function flyDetach()
    for _, k in ipairs({ "lv", "ao", "att" }) do
        local o = fly[k]
        if o then pcall(function() o:Destroy() end) end
        fly[k] = nil
    end
end

local function flyAttach(part, inVehicle)
    flyDetach()
    local _, _, hum = charOf(LP)
    if not part then return end
    if not inVehicle and hum then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Physics) end)
    end
    local att = INST("Attachment")
    att.Parent = part
    fly.att = att

    local lv = INST("LinearVelocity")
    lv.Attachment0 = att
    lv.MaxForce = math.huge
    lv.VectorVelocity = V3(0, 0, 0)
    lv.Parent = part
    fly.lv = lv

    local ao = INST("AlignOrientation")
    ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
    ao.Attachment0 = att
    ao.MaxTorque = math.huge
    ao.Responsiveness = 60
    ao.RigidityEnabled = false
    ao.Parent = part
    fly.ao = ao
end

local function flyStep()
    local part, inVehicle = flyTarget()
    if not part then return end
    if part ~= fly.att or not fly.att then flyAttach(part, inVehicle) end
    local cam = getCam()
    if not cam then return end

    local mv = V3(
        (held.R and 1 or 0) - (held.L and 1 or 0),
        (held.U and 1 or 0) - (held.D and 1 or 0),
        (held.F and 1 or 0) - (held.B and 1 or 0)
    )
    if mv.Magnitude > 0 then mv = mv.Unit * Config.Fly.Speed end

    local rel = cam.CFrame:VectorToWorldSpace(mv)
    if fly.lv then fly.lv.VectorVelocity = rel end
    if fly.ao then fly.ao.CFrame = cam.CFrame.Rotation end
end

local function startFly()
    if fly.conn then return end
    local _, hrp = charOf(LP)
    if not hrp then return end
    flyAttach(select(1, flyTarget()), select(2, flyTarget()))
    fly.conn = bind(RunService.RenderStepped, function()
        if not fly.conn then return end
        pcall(flyStep)
    end)
end

local function stopFly()
    if fly.conn then
        pcall(function() fly.conn:Disconnect() end)
        fly.conn = nil
    end
    flyDetach()
    local _, hrp, hum = charOf(LP)
    if hum and not hum.SeatPart then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
    end
    if hrp then pcall(function() hrp.AssemblyLinearVelocity = V3(0, 0, 0) end) end
end

----------------------------------------------------------------- ESP --------
local espData = {}
local espCounter = 0

local function destroyESP(plr)
    local d = espData[plr]
    if not d then return end
    espData[plr] = nil
    if d.healthConn then pcall(function() d.healthConn:Disconnect() end) end
    if d.hl then pcall(function() d.hl:Destroy() end) end
    if d.bb then pcall(function() d.bb:Destroy() end) end
end

local function clearAllESP()
    for plr in pairs(espData) do destroyESP(plr) end
end

local function createESP(plr)
    local char, hrp, hum = charOf(plr)
    if not (char and hrp and hum) then return end
    local role = roleOf(plr)
    local col = roleColor(role)

    local hl = new("Highlight", {
        FillColor = col, FillTransparency = 0.62,
        OutlineColor = col:Lerp(Color3.new(1, 1, 1), 0.35), OutlineTransparency = 0.15,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, char)

    local bb = new("BillboardGui", {
        Size = OF(168, 44), StudsOffset = V3(0, 3.1, 0), AlwaysOnTop = true,
        MaxDistance = math.min(Config.ESP.MaxDist, 1000), LightInfluence = 0,
    }, hrp)

    local frame = new("Frame", { Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1 }, bb)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 2) }, frame)

    local tag = new("TextLabel", {
        Size = OF(96, 14), BackgroundColor3 = Theme.Bg, BackgroundTransparency = 0.15,
        Font = Enum.Font.GothamBold, Text = role and string.upper(ROLE_LABEL[role]) or "JUGADOR",
        TextSize = 9, TextColor3 = col, LayoutOrder = 1, Visible = Config.ESP.RoleTag,
    }, frame)
    corner(tag, 4)

    local nameLbl = new("TextLabel", {
        Size = OF(168, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        Text = plr.DisplayName, TextSize = 11, TextColor3 = Theme.Text,
        TextStrokeTransparency = 0.4, LayoutOrder = 2, Visible = Config.ESP.Names,
    }, frame)

    local distLbl = new("TextLabel", {
        Size = OF(64, 12), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
        Text = "", TextSize = 10, TextColor3 = Theme.Dim, LayoutOrder = 3, Visible = Config.ESP.Distance,
    }, frame)

    local barBg = new("Frame", {
        Size = OF(96, 5), BackgroundColor3 = Theme.Bg, BackgroundTransparency = 0.25,
        LayoutOrder = 4, Visible = Config.ESP.Health,
    }, frame)
    corner(barBg, 3)
    local barFill = new("Frame", { Size = UD2(1, 0, 1, 0), BackgroundColor3 = Theme.Good, BorderSizePixel = 0 }, barBg)
    corner(barFill, 3)

    local d = { hl = hl, bb = bb, char = char, tag = tag, nameLbl = nameLbl, distLbl = distLbl, barFill = barFill, role = role }
    espData[plr] = d

    local function paintHealth()
        local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        d.barFill.Size = UD2(frac, 0, 1, 0)
        d.barFill.BackgroundColor3 = Theme.Bad:Lerp(Theme.Good, frac)
    end
    paintHealth()
    d.healthConn = hum.HealthChanged:Connect(paintHealth)
end

local reconcileQueued = false
local function scheduleReconcile()
    if reconcileQueued then return end
    reconcileQueued = true
    task.delay(0.08, function()
        reconcileQueued = false
        pcall(function()
            if not Screen.Parent then return end
            local seen = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP then
                    seen[plr] = true
                    local should = Config.ESP.Enabled and passesESP(plr) and isAlive(plr)
                    local d = espData[plr]
                    if should and not d then
                        createESP(plr)
                    elseif should and d then
                        local role = roleOf(plr)
                        if role ~= d.role or d.char ~= plr.Character then
                            destroyESP(plr)
                            createESP(plr)
                        end
                    elseif not should and d then
                        destroyESP(plr)
                    end
                end
            end
            for plr in pairs(espData) do
                if not seen[plr] then destroyESP(plr) end
            end
        end)
    end)
end

local function applyESPSettings()
    for _, d in pairs(espData) do
        d.tag.Visible = Config.ESP.RoleTag
        d.nameLbl.Visible = Config.ESP.Names
        d.distLbl.Visible = Config.ESP.Distance
        d.barFill.Parent.Visible = Config.ESP.Health
        if d.bb then d.bb.MaxDistance = math.min(Config.ESP.MaxDist, 1000) end
    end
end

local function setESP(on)
    Config.ESP.Enabled = on
    if not on then clearAllESP() end
    scheduleReconcile()
    queueSave()
    notify(on and "ESP activado" or "ESP desactivado", on and "ok" or "info")
end

local function setAim(on)
    Config.Aim.Enabled = on
    if not on then currentTarget = nil; FOVCircle.Visible = false end
    queueSave()
    notify(on and "Aimbot activado" or "Aimbot desactivado", on and "ok" or "info")
end

local function setFly(on)
    Config.Fly.Enabled = on
    if on then startFly() else stopFly() end
    queueSave()
    notify(on and "Vuelo activado" or "Vuelo desactivado", on and "ok" or "info")
end

----------------------------------------------------------------- MENÚ -------
-- VISUAL
local pageV = pages[1]
section(pageV, "Objetivos")
local espW = toggle(pageV, "ESP", function() return Config.ESP.Enabled end, setESP)
local roleChecks = {}
local roleCounters = {}

for _, role in ipairs(ROLE_ORDER) do
    local rr = new("Frame", {
        Size = UD2(1, 0, 0, 36), BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0.25, LayoutOrder = nextOrder(), ZIndex = 12,
    }, pageV)
    corner(rr, 9)
    local rs = stroke(rr, Theme.Stroke, 0.55, 1)

    local swatch = new("Frame", {
        Size = OF(5, 18), Position = UD2(0, 12, 0.5, 0), AnchorPoint = V2(0, 0.5),
        BackgroundColor3 = roleColor(role), ZIndex = 13,
    }, rr)
    corner(swatch, 3)

    new("TextLabel", {
        Size = UD2(1, -140, 1, 0), Position = UD2(0, 28, 0, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, Text = ROLE_LABEL[role], TextSize = 12,
        TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
    }, rr)

    local count = new("TextLabel", {
        Size = OF(30, 14), Position = UD2(1, -44, 0.5, 0), AnchorPoint = V2(1, 0.5),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, Text = "0",
        TextSize = 10, TextColor3 = roleColor(role), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 13,
    }, rr)
    roleCounters[role] = count

    local overlay = new("TextButton", {
        Size = UD2(1, -44, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 12,
    }, rr)

    local cb = check(rr, "", function() return Config.ESP.Roles[role] end, function(v)
        Config.ESP.Roles[role] = v
        scheduleReconcile()
    end)
    roleChecks[role] = cb
    -- el check se dibuja encima del overlay: lo reposicionamos
    cb.render()

    bind(overlay.MouseButton1Click, function()
        Config.ESP.Roles[role] = not Config.ESP.Roles[role]
        roleChecks[role].render()
        scheduleReconcile()
        queueSave()
    end)
    bind(rr.MouseEnter, function() TweenService:Create(rs, TWEEN(0.12), { Color = roleColor(role), Transparency = 0.25 }):Play() end)
    bind(rr.MouseLeave, function() TweenService:Create(rs, TWEEN(0.12), { Color = Theme.Stroke, Transparency = 0.55 }):Play() end)
end

section(pageV, "Apariencia")
local maxDistW = slider(pageV, "Distancia máxima", 50, 1500, 10,
    function() return Config.ESP.MaxDist end,
    function(v) Config.ESP.MaxDist = v; applyESPSettings() end)

local healthW = toggle(pageV, "Barra de vida", function() return Config.ESP.Health end, function(v)
    Config.ESP.Health = v; applyESPSettings()
end)
local nameW = toggle(pageV, "Nombres", function() return Config.ESP.Names end, function(v)
    Config.ESP.Names = v; applyESPSettings()
end)
local distW = toggle(pageV, "Distancia", function() return Config.ESP.Distance end, function(v)
    Config.ESP.Distance = v; applyESPSettings()
end)
local tagW = toggle(pageV, "Etiqueta de rol", function() return Config.ESP.RoleTag end, function(v)
    Config.ESP.RoleTag = v; applyESPSettings()
end)

section(pageV, "Atajos")
local espKeyW = keybind(pageV, "Tecla de ESP", function() return keyOf(Config.ESP.Key) end, function(k)
    Config.ESP.Key = k and k.Name or nil
end)

caption(pageV, "Clic derecho sobre un atajo lo borra. Todo se guarda en disco.")

-- COMBATE
local pageC = pages[2]
section(pageC, "Aimbot")
local aimW = toggle(pageC, "Activar aimbot", function() return Config.Aim.Enabled end, setAim)

local aimKeyW = keybind(pageC, "Tecla de aimbot", function() return keyOf(Config.Aim.Key) end, function(k)
    Config.Aim.Key = k and k.Name or nil
end)

local aimSeg = segment(pageC, "Punto de mira", { "Cabeza", "Torso" },
    function() return Config.Aim.Part end,
    function(v) Config.Aim.Part = v end)

local roleSeg = segment(pageC, "Equipo objetivo", { "Todos", "Preso", "Criminal", "Policía" },
    function() return Config.Aim.Role end,
    function(v)
        Config.Aim.Role = ({ "Todos", "Prisoner", "Criminal", "Police" })[({ Todos = 1, Preso = 2, Criminal = 3, ["Policía"] = 4 })[v]]
    end)

local fovW = slider(pageC, "Campo de visión (FOV)", 30, 600, 5,
    function() return Config.Aim.FOV end,
    function(v) Config.Aim.FOV = v; FOVCircle.Size = OF(v * 2, v * 2) end)

local smoothW = slider(pageC, "Suavizado", 0.05, 1, 0.01,
    function() return Config.Aim.Smooth end,
    function(v) Config.Aim.Smooth = v end,
    function(v) return string.format("%.2f", v) end)

local losW = toggle(pageC, "Solo con línea de visión", function() return Config.Aim.VisibleCheck end, function(v)
    Config.Aim.VisibleCheck = v
end)
local stickW = toggle(pageC, "Fijar objetivo", function() return Config.Aim.Stick end, function(v)
    Config.Aim.Stick = v
end)

caption(pageC, "El aimbot usa el clic derecho (o el botón táctil). El suavizado es independiente de los FPS.")

-- VUELO
local pageF = pages[3]
section(pageF, "Vuelo")
local flyW = toggle(pageF, "Activar vuelo", function() return Config.Fly.Enabled end, setFly)
local flyKeyW = keybind(pageF, "Tecla de vuelo", function() return keyOf(Config.Fly.Key) end, function(k)
    Config.Fly.Key = k and k.Name or nil
end)
local speedW = slider(pageF, "Velocidad", 20, 400, 5,
    function() return Config.Fly.Speed end,
    function(v) Config.Fly.Speed = v end)

section(pageF, "Controles")
caption(pageF, "W / S adelante y atrás · A / D lateral · Espacio y Ctrl vertical. En móvil usa la cruceta inferior izquierda.")
caption(pageF, "Dentro de un vehículo el vuelo se aplica al chasis, sin tocar tu Humanoid.")

-- AJUSTES
local pageA = pages[4]
section(pageA, "Interfaz")
local menuKeyW = keybind(pageA, "Tecla del menú", function() return keyOf(Config.MenuKey) end,
    function(k) Config.MenuKey = (k and k.Name) or "RightShift" end)

action(pageA, "Guardar configuración", "Escribe ahora en disco", "Guardar", Theme.Accent, function()
    saveConfig(); notify("Configuración guardada", "ok")
end)

action(pageA, "Restablecer", "Vuelve a los valores por defecto", "Restablecer", Theme.Warn, function()
    Config = deepCopy(DEFAULTS)
    saveConfig()
    notify("Valores restablecidos", "warn")
    task.delay(0.35, function() pcall(Unload); task.wait(0.1); pcall(loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/TU_USUARIO/TU_REPO@main/arahab.lua"))) end)
end)

section(pageA, "Sesión")
action(pageA, "Cerrar el hub", "Descarga todo y restaura el personaje", "Descargar", Theme.Bad, function()
    notify("Descargando Ara HUB…", "bad")
    task.delay(0.25, function() pcall(Unload) end)
end)

------------------------------------------------------------------ INPUT -----
local function onKey(k, down)
    if not Config.ESP.Enabled and not Config.Aim.Enabled and not Config.Fly.Enabled and k ~= keyOf(Config.MenuKey) then
        -- sigue evaluando igualmente, es solo un atajo
    end
    if k == keyOf(Config.MenuKey) then
        local vis = not Main.Visible
        setMinimized(false)
        Main.Visible = vis
        Pill.Visible = false
        queueSave()
        return
    end
    if Config.ESP.Key and k == keyOf(Config.ESP.Key) then setESP(not Config.ESP.Enabled); return end
    if Config.Aim.Key and k == keyOf(Config.Aim.Key) then setAim(not Config.Aim.Enabled); return end
    if Config.Fly.Key and k == keyOf(Config.Fly.Key) then setFly(not Config.Fly.Enabled); return end

    if not down then return end
    if k == Enum.KeyCode.W then held.F = true
    elseif k == Enum.KeyCode.S then held.B = true
    elseif k == Enum.KeyCode.A then held.L = true
    elseif k == Enum.KeyCode.D then held.R = true
    elseif k == Enum.KeyCode.Space then held.U = true
    elseif k == Enum.KeyCode.LeftControl then held.D = true
    end
end

bind(UIS.InputBegan, function(inp)
    if UIS:GetFocusedTextBox() then return end

    if listening and inp.KeyCode ~= Enum.KeyCode.Unknown then
        local l = listening
        listening = nil
        l.btn.BackgroundColor3 = Theme.SurfaceHi
        l.set and l.set(inp.KeyCode) or nil
        pcall(l.render)
        queueSave()
        return
    end

    if inp.UserInputType == Enum.UserInputType.MouseButton2 then
        if Config.Aim.Enabled then aiming = true end
        return
    end

    if inp.KeyCode == Enum.KeyCode.Escape then
        if listening then
            listening = nil
            return
        end
        if Main.Visible then setMinimized(true) end
        return
    end

    onKey(inp.KeyCode, true)
end)

bind(UIS.InputEnded, function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton2 then aiming = false; return end
    if inp.KeyCode == Enum.KeyCode.W then held.F = false
    elseif inp.KeyCode == Enum.KeyCode.S then held.B = false
    elseif inp.KeyCode == Enum.KeyCode.A then held.L = false
    elseif inp.KeyCode == Enum.KeyCode.D then held.R = false
    elseif inp.KeyCode == Enum.KeyCode.Space then held.U = false
    elseif inp.KeyCode == Enum.KeyCode.LeftControl then held.D = false
    end
end)

--------------------------------------------------------------- TÁCTIL -------
local TOUCH = UIS.TouchEnabled and not UIS.KeyboardEnabled
local TouchUI = new("Frame", { Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1, Visible = TOUCH, ZIndex = 25 }, Screen)

local AimBtn = new("TextButton", {
    Size = OF(64, 64), Position = UD2(1, -84, 1, -150), AnchorPoint = V2(1, 1),
    BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.25,
    Font = Enum.Font.GothamBold, Text = "AIM", TextSize = 12,
    TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, ZIndex = 26,
}, TouchUI)
corner(AimBtn, 32)
stroke(AimBtn, Theme.Accent2, 0.4, 1)

bind(AimBtn.InputBegan, function(inp)
    if inp.UserInputType == Enum.UserInputType.Touch then
        aiming = true
        TweenService:Create(AimBtn, TWEEN(0.1), { BackgroundTransparency = 0 }):Play()
    end
end)
bind(AimBtn.InputEnded, function(inp)
    if inp.UserInputType == Enum.UserInputType.Touch then
        aiming = false
        TweenService:Create(AimBtn, TWEEN(0.1), { BackgroundTransparency = 0.25 }):Play()
    end
end)

local DPad = new("Frame", {
    Size = OF(112, 112), Position = UD2(0, 24, 1, -136), AnchorPoint = V2(0, 1),
    BackgroundTransparency = 1, ZIndex = 26,
}, TouchUI)
local function dpadBtn(txt, x, y, flag)
    local b = new("TextButton", {
        Size = OF(34, 34), Position = UD2(0, x, 0, y), BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0.3, Font = Enum.Font.GothamBold, Text = txt,
        TextSize = 14, TextColor3 = Theme.Text, AutoButtonColor = false, ZIndex = 27,
    }, DPad)
    corner(b, 8)
    bind(b.InputBegan, function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then held[flag] = true end
    end)
    bind(b.InputEnded, function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then held[flag] = false end
    end)
end
dpadBtn("▲", 39, 0, "F")
dpadBtn("▼", 39, 74, "B")
dpadBtn("◀", 0, 37, "L")
dpadBtn("▶", 78, 37, "R")
dpadBtn("↑", 39, 37, "U")
dpadBtn("↓", 78, 0, "D")

----------------------------------------------------------------- VIDA -------
local function onChar(char)
    hardenCharacter(char)
    local hum = char:WaitForChild("Humanoid", 10)
    if hum then
        bind(hum.Died, function()
            if Config.Fly.Enabled then
                stopFly()
                task.delay(1.6, function()
                    if Config.Fly.Enabled and Screen.Parent then pcall(startFly) end
                end)
            end
        end)
    end
    if Config.Fly.Enabled then task.delay(0.7, function() if Screen.Parent then pcall(startFly) end end) end
    scheduleReconcile()
end

bind(LP.CharacterAdded, onChar)
if LP.Character then task.spawn(onChar, LP.Character) end

bind(Players.PlayerAdded, function(plr)
    bind(plr.Changed, function(prop)
        if prop == "Team" then scheduleReconcile() end
    end)
    scheduleReconcile()
end)
for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= LP then
        bind(plr.Changed, function(prop)
            if prop == "Team" then scheduleReconcile() end
        end)
    end
end
bind(Players.PlayerRemoving, destroyESP)

------------------------------------------------------------ BUCLE ESTADO ----
task.spawn(function()
    while Screen.Parent do
        local ok = pcall(function()
            local cam = getCam()
            local visible, count, fps = 0, 0, 0

            for plr, d in pairs(espData) do
                local role = roleOf(plr)
                if role and Config.ESP.Roles[role] then
                    count += 1
                    if d.bb and d.char then
                        local hrp = d.char:FindFirstChild("HumanoidRootPart")
                        if hrp and cam then
                            local dist = (hrp.Position - cam.CFrame.Position).Magnitude
                            d.distLbl.Text = string.format("%d m", ROUND(dist * 0.28))
                            d.bb.Enabled = dist <= Config.ESP.MaxDist
                            if d.bb.Enabled then visible += 1 end
                        end
                    end
                end
            end

            for role, lbl in pairs(roleCounters) do
                lbl.Text = tostring(visible > 0 and 0 or 0)
            end

            -- recuento real por rol
            local byRole = { Prisoner = 0, Criminal = 0, Police = 0 }
            for plr in pairs(espData) do
                local r = roleOf(plr)
                if r then byRole[r] += 1 end
            end
            for role, lbl in pairs(roleCounters) do
                lbl.Text = tostring(byRole[role] or 0)
            end

            if espCounter then espCounter.Text = string.format("%d activos", visible) end

            if StatusLbl then
                StatusLbl.Text = string.format("%d jugadores · %s", #Players:GetPlayers(),
                    Config.Aim.Enabled and "aim" or "idle")
                StatusDot.BackgroundColor3 = Config.Aim.Enabled and Theme.Accent2 or Theme.Good
            end
        end)
        task.wait(0.1)
    end
end)

task.spawn(function()
    while Screen.Parent do
        for _, w in pairs(roleChecks) do pcall(w.render) end
        task.wait(0.35)
    end
end)

task.spawn(function()
    while Screen.Parent do
        pcall(scheduleReconcile)
        task.wait(1.5)
    end
end)

----------------------------------------------------------------- UNLOAD -----
local function Unload()
    unbindAll()
    pcall(function() RunService:UnbindFromRenderStep(AIM_STEP) end)
    pcall(stopFly)
    clearAllESP()
    saveConfig()
    pcall(function() Screen:Destroy() end)
    if getgenv().AraHub and getgenv().AraHub.Unload == Unload then getgenv().AraHub = nil end
end

getgenv().AraHub = {
    Version = "5.0.0",
    Unload = Unload,
    Config = Config,
}

if Config.ESP.Enabled then scheduleReconcile() end
if Config.Fly.Enabled then task.delay(1, function() pcall(startFly) end) end

notify("Ara HUB v5 cargado", "ok")
notify("Derecha: aim · " .. keyName(keyOf(Config.MenuKey)) .. ": menú", "info")