--[[ ==========================================================================
     Tiendas Ara HUB  ·  v5.1.1  ·  Jailbreak (cliente)
     Reescritura completa y pulida. Version compatible con ejecutores Lua 5.4.
        · Aim: BindToRenderStep, suavizado por dt, raycast linea de vision,
               fijado de objetivo, cabeza/torso, FOV circular.
        · ESP: dirigido por eventos + barrido lento, Highlight + BillboardGui,
               nombre, distancia, vida, filtro por roles.
        · Fly: LinearVelocity + AlignOrientation, fisica suave, vehiculos.
        · Noclip: colisiones desactivadas del personaje local.
        · UI: pestanas, animaciones, persistencia en disco, notificaciones,
               minimizar, cierre con Escape, controles tactiles, tema oscuro.
     Repositorio: https://github.com/P2X4A/script-jailbreak
     ========================================================================== ]]

if getgenv then
    local prev = getgenv().AraHub
    if type(prev) == "table" and type(prev.Unload) == "function" then
        pcall(prev.Unload)
    end
end

-------------------------------------------------------------- SERVICIOS ------
local Players       = game:GetService("Players")
local RunService    = game:GetService("RunService")
local UIS           = game:GetService("UserInputService")
local TweenService  = game:GetService("TweenService")
local HttpService   = game:GetService("HttpService")
local Workspace     = game:GetService("Workspace")
local GuiService    = game:GetService("GuiService")
local LP            = Players.LocalPlayer

local V2, V3   = Vector2.new, Vector3.new
local CF       = CFrame.new
local OF       = UDim2.fromOffset
local UD2      = UDim2.new
local TWEEN    = TweenInfo.new
local INST     = Instance.new
local ROUND    = function(v) return math.floor(v + 0.5) end
local CLAMP    = function(v, lo, hi) return math.min(math.max(v, lo), hi) end

local Conn = {}
local function bind(sig, fn)
    local c = sig:Connect(fn)
    Conn[#Conn + 1] = c
    return c
end
local function unbindAll()
    for i = #Conn, 1, -1 do
        local c = Conn[i]
        pcall(function() c:Disconnect() end)
        Conn[i] = nil
    end
end

local PlayerConns = {}
local function bindPlayer(plr, sig, fn)
    local c = sig:Connect(fn)
    PlayerConns[plr] = PlayerConns[plr] or {}
    table.insert(PlayerConns[plr], c)
    return c
end
local function clearPlayerConns(plr)
    if PlayerConns[plr] then
        for i = #PlayerConns[plr], 1, -1 do
            local c = PlayerConns[plr][i]
            pcall(function() c:Disconnect() end)
            PlayerConns[plr][i] = nil
        end
        PlayerConns[plr] = nil
    end
end

local function getCam() return Workspace.CurrentCamera end
local function getGuiInset()
    local ok, inset = pcall(function() return GuiService:GetGuiInset() end)
    return ok and inset or V2(0, 0)
end

local function charOf(plr)
    local c = plr and plr.Character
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

------------------------------------------------------------- CONFIGURACIÓN --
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
    Noclip = { Enabled = false, Key = "N" },
    UI = { Minimized = false, Tab = 1 },
}

local function deepCopy(t)
    local o = {}
    for k, v in pairs(t) do
        o[k] = type(v) == "table" and deepCopy(v) or v
    end
    return o
end

local Config = deepCopy(DEFAULTS)

local function loadConfig()
    if not (writefile and isfile and isfolder and makefolder and readfile) then return end
    pcall(function()
        if not isfile(FILE) then return end
        local raw = readfile(FILE)
        if type(raw) ~= "string" or #raw == 0 then return end
        local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
        if not ok or type(data) ~= "table" then return end
        for k, v in pairs(data) do
            if type(v) == "table" and type(Config[k]) == "table" then
                for k2, v2 in pairs(v) do
                    if Config[k][k2] ~= nil then
                        local dv = DEFAULTS[k][k2]
                        if type(v2) == type(dv) or dv == nil then
                            Config[k][k2] = v2
                        end
                    end
                end
            elseif Config[k] ~= nil then
                local dv = DEFAULTS[k]
                if type(dv) == "table" then
                    -- no sobrescribir tablas enteras desde JSON
                elseif type(v) == type(dv) then
                    Config[k] = v
                end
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

----------------------------------------------------------------- TEMA -------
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
    local t = plr and plr.Team
    if not t then return end
    local n = string.lower(t.Name)
    for _, role in ipairs(ROLE_ORDER) do
        for _, pat in ipairs(ROLE_MATCH[role]) do
            if string.find(n, pat, 1, true) then return role end
        end
    end
end
local function roleColor(role) return ROLE_COLOR[role] or Theme.Dim end

---------------------------------------------------------- ENDURECER PERSONAJE --
local function hardenCharacter(char)
    local hum = char:WaitForChild("Humanoid", 8)
    if not hum then return end
    pcall(function() hum.MaxSlopeAngle = 90 end)
    if sethiddenproperty then
        pcall(function() sethiddenproperty(hum, "MaxSlopeAngle", 90) end)
    end
end

----------------------------------------------------------- GUI BASE ----------
local function new(class, props, parent)
    local i = INST(class)
    for k, v in pairs(props or {}) do
        local ok, err = pcall(function() i[k] = v end)
        if not ok then warn("[Ara] Prop invalida " .. tostring(k) .. ": " .. tostring(err)) end
    end
    if parent then i.Parent = parent end
    return i
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function stroke(p, c, t, th)
    return new("UIStroke", { Color = c, Transparency = t or 0.4, Thickness = th or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
end
local function pad(p, n) return new("UIPadding", { PaddingLeft = UDim.new(0, n), PaddingRight = UDim.new(0, n),
    PaddingTop = UDim.new(0, n), PaddingBottom = UDim.new(0, n) }, p) end

local Screen = new("ScreenGui", {
    Name = "AraHub", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 2147483000,
}, (gethui and gethui()) or LP:WaitForChild("PlayerGui"))

------------------------------------------------------------ NOTIFICACIONES --
local Toasts = new("Frame", {
    AnchorPoint = V2(1, 1), Position = UD2(1, -14, 1, -14),
    Size = OF(300, 0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1, ZIndex = 50,
}, Screen)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
    VerticalAlignment = Enum.VerticalAlignment.Bottom }, Toasts)

local toastCount = 0
local function notify(text, kind)
    kind = kind or "info"
    local col = kind == "ok" and Theme.Good or kind == "warn" and Theme.Warn or kind == "bad" and Theme.Bad or Theme.Accent
    toastCount = toastCount + 1
    local card = new("Frame", {
        Size = UD2(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Surface, BackgroundTransparency = 0.08,
        LayoutOrder = toastCount, ZIndex = 51,
    }, Toasts)
    corner(card, 10)
    local s = stroke(card, col, 0.3, 1.5)
    local bar = new("Frame", {
        Size = UD2(0, 3, 1, -16), Position = UD2(0, 10, 0, 8),
        BackgroundColor3 = col, ZIndex = 52,
    }, card)
    corner(bar, 2)
    local lbl = new("TextLabel", {
        Size = UD2(1, -34, 1, 0), Position = UD2(0, 22, 0, 0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 12,
        TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
        Text = text, ZIndex = 52,
    }, card)
    card.BackgroundTransparency = 1
    TweenService:Create(card, TWEEN(0.2), { BackgroundTransparency = 0.08 }):Play()
    TweenService:Create(s, TWEEN(0.2), { Transparency = 0.3 }):Play()
    task.delay(2.8, function()
        if not card.Parent then return end
        local t = TweenService:Create(card, TWEEN(0.25), { BackgroundTransparency = 1 })
        TweenService:Create(s, TWEEN(0.25), { Transparency = 1 }):Play()
        TweenService:Create(lbl, TWEEN(0.25), { TextTransparency = 1 }):Play()
        t:Play(); t.Completed:Wait(); card:Destroy()
    end)
end

------------------------------------------------------------ PANEL PRINCIPAL --
local Main = new("Frame", {
    Name = "Main", Position = UD2(0, 50, 0, 100), Size = OF(400, 560),
    BackgroundColor3 = Theme.Bg, BorderSizePixel = 0, ClipsDescendants = true,
    Visible = not Config.UI.Minimized, ZIndex = 10,
}, Screen)
corner(Main, 16)
stroke(Main, Theme.Stroke, 0.2, 1.5)

local BgImage = new("ImageLabel", {
    Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1,
    Image = "rbxassetid://9968344956", ScaleType = Enum.ScaleType.Crop,
    ImageTransparency = 0.85, ZIndex = 10,
}, Main)
corner(BgImage, 16)

local Header = new("Frame", {
    Size = UD2(1, 0, 0, 80), BackgroundColor3 = Theme.Bg2, BorderSizePixel = 0, ZIndex = 12,
}, Main)
corner(Header, 16)
new("Frame", { Size = UD2(1, 0, 0, 24), Position = UD2(0, 0, 1, -24), BackgroundColor3 = Theme.Bg2,
    BorderSizePixel = 0, ZIndex = 12 }, Header)

local Grad = new("Frame", { Size = UD2(1, 0, 0, 2), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
    ZIndex = 13 }, Header)
new("UIGradient", {
    Color = ColorSequence.new(Theme.Accent, Theme.Accent2),
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
    }),
}, Grad)

local Logo = new("Frame", {
    Size = OF(34, 34), Position = UD2(0, 16, 0, 16),
    BackgroundColor3 = Theme.Accent, ZIndex = 14,
}, Header)
corner(Logo, 10)
new("UIGradient", { Color = ColorSequence.new(Theme.Accent, Theme.Accent2) }, Logo)
new("TextLabel", {
    Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack,
    Text = "A", TextSize = 18, TextColor3 = Color3.new(1, 1, 1), ZIndex = 15,
}, Logo)

new("TextLabel", {
    Size = OF(160, 18), Position = UD2(0, 60, 0, 16), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, Text = "TIENDAS ARA", TextSize = 15,
    TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14,
}, Header)

new("TextLabel", {
    Size = OF(120, 14), Position = UD2(0, 60, 0, 36), BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium, Text = "Jailbreak  ·  v5.1.1", TextSize = 11,
    TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14,
}, Header)

local VerChip = new("TextLabel", {
    Size = OF(44, 16), Position = UD2(0, 116, 0, 20), BackgroundColor3 = Theme.Surface,
    Font = Enum.Font.GothamBold, Text = "v5.1", TextSize = 10, TextColor3 = Theme.Accent2, ZIndex = 14,
}, Header)
corner(VerChip, 6)

local StatusRow = new("Frame", {
    Size = OF(150, 14), Position = UD2(0, 60, 0, 56), BackgroundTransparency = 1, ZIndex = 14,
}, Header)
local StatusDot = new("Frame", {
    Size = OF(6, 6), Position = UD2(0, 0, 0.5, -3), AnchorPoint = V2(0, 0.5),
    BackgroundColor3 = Theme.Good, ZIndex = 15,
}, StatusRow)
corner(StatusDot, 3)
local StatusLbl = new("TextLabel", {
    Size = OF(138, 12), Position = UD2(0, 11, 0, 0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium, Text = "listo", TextSize = 10,
    TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 15,
}, StatusRow)

local function headerBtn(txt, x, color)
    local b = new("TextButton", {
        Size = OF(24, 24), Position = UD2(1, x, 0, 20), BackgroundColor3 = Theme.Surface,
        Font = Enum.Font.GothamBold, Text = txt, TextSize = 13,
        TextColor3 = color or Theme.Dim, AutoButtonColor = false, ZIndex = 15,
    }, Header)
    corner(b, 8)
    bind(b.MouseEnter, function()
        TweenService:Create(b, TWEEN(0.12), { BackgroundColor3 = Theme.SurfaceHi, TextColor3 = Theme.Text }):Play()
    end)
    bind(b.MouseLeave, function()
        TweenService:Create(b, TWEEN(0.12), { BackgroundColor3 = Theme.Surface, TextColor3 = color or Theme.Dim }):Play()
    end)
    return b
end

local MinBtn = headerBtn("—", -60)
local CloseBtn = headerBtn("×", -34)

-- pestañas
local TabBar = new("Frame", {
    Size = UD2(1, 0, 0, 38), Position = UD2(0, 0, 0, 80), BackgroundColor3 = Theme.Bg2,
    BackgroundTransparency = 0.3, ZIndex = 12,
}, Main)
new("Frame", { Size = UD2(1, 0, 0, 1), Position = UD2(0, 0, 1, -1), BackgroundColor3 = Theme.Stroke,
    BorderSizePixel = 0, ZIndex = 12 }, TabBar)

local Body = new("Frame", { Size = UD2(1, 0, 1, -118), Position = UD2(0, 0, 0, 118), BackgroundTransparency = 1,
    ZIndex = 12 }, Main)

local TABS = { "Visual", "Combate", "Vuelo", "Ajustes" }
local tabButtons, pages = {}, {}
local activeTab = CLAMP(Config.UI.Tab or 1, 1, #TABS)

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
        ScrollBarThickness = 4, ScrollBarImageColor3 = Theme.Stroke,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = idx == activeTab, ZIndex = 12,
    }, Body)
    pad(page, 14)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, page)
    pages[idx] = page
end

local function switchTab(i)
    activeTab = i
    Config.UI.Tab = i
    queueSave()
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
    Size = UD2(1, 0, 0, 30), Position = UD2(0, 0, 1, -30), BackgroundColor3 = Theme.Bg2,
    BackgroundTransparency = 0.25, ZIndex = 12,
}, Main)
new("TextLabel", {
    Size = UD2(1, -24, 1, 0), Position = UD2(0, 12, 0, 0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium, Text = "Ara HUB  ·  guardado automatico", TextSize = 9,
    TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
}, Footer)

-- píldora minimizada
local Pill = new("TextButton", {
    Size = OF(120, 36), Position = UD2(0, 50, 0, 100), BackgroundColor3 = Theme.Bg,
    Font = Enum.Font.GothamBold, Text = "Ara HUB", TextSize = 12,
    TextColor3 = Theme.Text, AutoButtonColor = false, Visible = Config.UI.Minimized, ZIndex = 10,
}, Screen)
corner(Pill, 12)
stroke(Pill, Theme.Accent, 0.4, 1.5)
new("TextLabel", {
    Size = OF(8, 8), Position = UD2(0, 14, 0.5, 0), AnchorPoint = V2(0, 0.5),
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
bind(CloseBtn.MouseButton1Click, function()
    setMinimized(true)
    task.delay(0.15, function() pcall(Unload) end)
end)

------------------------------------------------------------- ARRASTRE --------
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
        Main.Position = UD2(0, CLAMP(p.X, 0, Screen.AbsoluteSize.X - Main.AbsoluteSize.X),
            0, CLAMP(p.Y, 0, Screen.AbsoluteSize.Y - Main.AbsoluteSize.Y))
    end)
    bind(UIS.InputEnded, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

-------------------------------------------------------------- WIDGETS -------
local order = 0
local function nextOrder() order = order + 1; return order end

local function section(page, title)
    local f = new("Frame", { Size = UD2(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = nextOrder(),
        ZIndex = 12 }, page)
    new("Frame", { Size = OF(3, 14), Position = UD2(0, 0, 0.5, 0), AnchorPoint = V2(0, 0.5),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, ZIndex = 13 }, f)
    new("TextLabel", {
        Size = UD2(1, -14, 1, 0), Position = UD2(0, 12, 0, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, Text = string.upper(title), TextSize = 10,
        TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
    }, f)
    return f
end

local function row(page, text, h)
    h = h or 42
    local f = new("Frame", {
        Size = UD2(1, 0, 0, h), BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0.2, LayoutOrder = nextOrder(), ZIndex = 12,
    }, page)
    corner(f, 10)
    local s = stroke(f, Theme.Stroke, 0.5, 1)
    bind(f.MouseEnter, function() TweenService:Create(s, TWEEN(0.12), { Color = Theme.SurfaceHi, Transparency = 0.15 }):Play() end)
    bind(f.MouseLeave, function() TweenService:Create(s, TWEEN(0.12), { Color = Theme.Stroke, Transparency = 0.5 }):Play() end)
    local centered = h <= 42
    local lbl = new("TextLabel", {
        Size = centered and UD2(1, -130, 1, 0) or UD2(1, -24, 0, 18),
        Position = centered and UD2(0, 14, 0, 0) or UD2(0, 14, 0, 8),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, Text = text, TextSize = 12,
        TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13,
    }, f)
    return f, lbl
end

local function toggle(page, label, get, set)
    local r = row(page, label)
    local track = new("Frame", {
        Size = OF(42, 22), Position = UD2(1, -14, 0.5, 0), AnchorPoint = V2(1, 0.5),
        BackgroundColor3 = Theme.SurfaceHi, ZIndex = 13,
    }, r)
    corner(track, 11)
    local knob = new("Frame", {
        Size = OF(18, 18), Position = UD2(0, 2, 0.5, 0), AnchorPoint = V2(0, 0.5),
        BackgroundColor3 = Theme.Dim, ZIndex = 14,
    }, track)
    corner(knob, 9)
    local btn = new("TextButton", { Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 15 }, track)

    local function render()
        local v = get() and true or false
        TweenService:Create(track, TWEEN(0.18), {
            BackgroundColor3 = v and Theme.Accent or Theme.SurfaceHi,
        }):Play()
        TweenService:Create(knob, TWEEN(0.18), {
            Position = v and UD2(1, -20, 0.5, 0) or UD2(0, 2, 0.5, 0),
            BackgroundColor3 = v and Color3.new(1, 1, 1) or Theme.Dim,
        }):Play()
    end
    bind(btn.MouseButton1Click, function() set(not get()); render(); queueSave() end)
    render()
    return { render = render }
end

local function check(page, label, get, set)
    local r = row(page, label, 36)
    local box = new("Frame", {
        Size = OF(20, 20), Position = UD2(1, -14, 0.5, 0), AnchorPoint = V2(1, 0.5),
        BackgroundColor3 = Theme.SurfaceHi, ZIndex = 13,
    }, r)
    corner(box, 6)
    local s = stroke(box, Theme.Stroke, 0.4, 1)
    local mark = new("TextLabel", {
        Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        Text = "✓", TextSize = 14, TextColor3 = Theme.Bg, Visible = false, ZIndex = 14,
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
        Size = OF(66, 24), Position = UD2(1, -62, 0.5, 0), AnchorPoint = V2(1, 0.5),
        BackgroundColor3 = Theme.SurfaceHi, Font = Enum.Font.GothamBold,
        Text = keyName(get()), TextSize = 10, TextColor3 = Theme.Text,
        AutoButtonColor = false, ZIndex = 14,
    }, r)
    corner(b, 7)
    local s = stroke(b, Theme.Stroke, 0.4, 1)
    local ctl = { btn = b, set = set }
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
    local r = row(page, label, 48)
    local value = new("TextLabel", {
        Size = OF(56, 16), Position = UD2(1, -14, 0, 8), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, Text = "", TextSize = 11, TextColor3 = Theme.Accent2,
        TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 13,
    }, r)
    local bar = new("Frame", {
        Size = UD2(1, -26, 0, 5), Position = UD2(0, 14, 1, -14),
        BackgroundColor3 = Theme.SurfaceHi, ZIndex = 13,
    }, r)
    corner(bar, 3)
    local fill = new("Frame", { Size = UD2(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, ZIndex = 14 }, bar)
    corner(fill, 3)
    new("UIGradient", { Color = ColorSequence.new(Theme.Accent, Theme.Accent2) }, fill)
    local knob = new("Frame", {
        Size = OF(12, 12), AnchorPoint = V2(0.5, 0.5), Position = UD2(0, 0, 0.5, 0),
        BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 15,
    }, bar)
    corner(knob, 6)
    local hit = new("TextButton", { Size = UD2(1, 0, 1, 16), Position = UD2(0, 0, 0.5, -8),
        BackgroundTransparency = 1, Text = "", ZIndex = 16 }, bar)
    local held = false

    local function render()
        local v = CLAMP(get(), min, max)
        local a = (v - min) / (max - min)
        fill.Size = UD2(a, 0, 1, 0)
        knob.Position = UD2(a, 0, 0.5, 0)
        value.Text = fmt and fmt(v) or tostring(ROUND(v))
    end

    local function apply(absX)
        local a = CLAMP((absX - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local v = min + (max - min) * a
        if step then v = ROUND(v / step) * step end
        set(CLAMP(v, min, max))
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
    local r = row(page, label, 66)
    local holder = new("Frame", {
        Size = UD2(1, -26, 0, 30), Position = UD2(0, 14, 0, 32),
        BackgroundColor3 = Theme.SurfaceHi, BackgroundTransparency = 0.3, ZIndex = 13,
    }, r)
    corner(holder, 8)
    local btns = {}
    for i, opt in ipairs(options) do
        local b = new("TextButton", {
            Size = UD2(1 / #options, -4, 1, -6), Position = UD2((i - 1) / #options, 2, 0, 3),
            BackgroundColor3 = Theme.Surface, BackgroundTransparency = 0.4,
            Font = Enum.Font.GothamBold, Text = opt, TextSize = 10,
            TextColor3 = Theme.Dim, AutoButtonColor = false, ZIndex = 14,
        }, holder)
        corner(b, 6)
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
    local r = row(page, label, 46)
    if sub then
        new("TextLabel", {
            Size = UD2(1, -130, 0, 14), Position = UD2(0, 14, 0, 26), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, Text = sub, TextSize = 10, TextColor3 = Theme.Dim,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13,
        }, r)
    end
    local b = new("TextButton", {
        Size = OF(84, 26), Position = UD2(1, -14, 0.5, 0), AnchorPoint = V2(1, 0.5),
        BackgroundColor3 = color or Theme.Accent, Font = Enum.Font.GothamBold,
        Text = btnText, TextSize = 10, TextColor3 = Color3.new(1, 1, 1),
        AutoButtonColor = false, ZIndex = 14,
    }, r)
    corner(b, 7)
    bind(b.MouseEnter, function() TweenService:Create(b, TWEEN(0.12), { BackgroundTransparency = 0.15 }):Play() end)
    bind(b.MouseLeave, function() TweenService:Create(b, TWEEN(0.12), { BackgroundTransparency = 0 }):Play() end)
    bind(b.MouseButton1Click, fn)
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

------------------------------------------------------------------ AIMBOT ----
local aiming = false
local currentTarget, stickUntil = nil, 0

local FOVCircle = new("Frame", {
    AnchorPoint = V2(0.5, 0.5), Size = OF(Config.Aim.FOV * 2, Config.Aim.FOV * 2),
    BackgroundTransparency = 1, Visible = false, ZIndex = 30,
}, Screen)
corner(FOVCircle, 999)
local fovStroke = stroke(FOVCircle, Theme.Accent, 0.35, 1.5)
local dot = new("Frame", { Size = OF(3, 3), AnchorPoint = V2(0.5, 0.5), Position = UD2(0.5, 0, 0.5, 0),
    BackgroundColor3 = Theme.Accent, ZIndex = 31 }, FOVCircle)
corner(dot, 2)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function hasLOS(hrp, camPos)
    if not Config.Aim.VisibleCheck then return true end
    local lpChar = LP and LP.Character
    if not lpChar or not hrp then return false end
    rayParams.FilterDescendantsInstances = { lpChar, hrp.Parent }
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
    if not (char and hrp and hum and hum.Health > 0) then return end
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
    local inset = getGuiInset()
    mouse = V2(mouse.X - inset.X, mouse.Y - inset.Y)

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
    local inset = getGuiInset()
    FOVCircle.Position = UD2(0, mouse.X - inset.X, 0, mouse.Y - inset.Y)
    FOVCircle.Size = OF(Config.Aim.FOV * 2, Config.Aim.FOV * 2)
    FOVCircle.Visible = true

    local target = getTarget()
    if target then
        fovStroke.Color = Theme.Accent2
        local alpha = 1 - math.exp(-16 * dt / CLAMP(Config.Aim.Smooth, 0.02, 5))
        cam.CFrame = cam.CFrame:Lerp(CF(cam.CFrame.Position, target), CLAMP(alpha, 0, 1))
    else
        fovStroke.Color = Theme.Accent
    end
end)

-------------------------------------------------------------------- FLY -----
local fly = { lv = nil, ao = nil, att = nil, conn = nil, part = nil }
local held = { F = false, B = false, L = false, R = false, U = false, D = false }

local function flyDetach()
    for _, k in ipairs({ "lv", "ao", "att" }) do
        local o = fly[k]
        if o then pcall(function() o:Destroy() end) end
        fly[k] = nil
    end
    fly.part = nil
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
    fly.part = part
end

local function flyTarget()
    local _, hrp, hum = charOf(LP)
    if not hrp then return end
    if hum and hum.SeatPart then
        local seat = hum.SeatPart
        local model = seat:FindFirstAncestorOfClass("Model")
        return (model and model.PrimaryPart) or seat, true
    end
    return hrp, false
end

local function flyStep()
    local part, inVehicle = flyTarget()
    if not part then return end
    if part ~= fly.part then flyAttach(part, inVehicle) end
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
    local part, inVehicle = flyTarget()
    if not part then return end
    flyAttach(part, inVehicle)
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

------------------------------------------------------------------- ESP ------
local espData = {}

local function destroyESP(plr)
    local d = espData[plr]
    if not d then return end
    espData[plr] = nil
    clearPlayerConns(plr)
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
        Size = OF(172, 46), StudsOffset = V3(0, 3.2, 0), AlwaysOnTop = true,
        MaxDistance = math.min(Config.ESP.MaxDist, 1000), LightInfluence = 0,
    }, hrp)

    local frame = new("Frame", { Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1 }, bb)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 2) }, frame)

    local tag = new("TextLabel", {
        Size = OF(100, 14), BackgroundColor3 = Theme.Bg, BackgroundTransparency = 0.15,
        Font = Enum.Font.GothamBold, Text = role and string.upper(ROLE_LABEL[role]) or "JUGADOR",
        TextSize = 9, TextColor3 = col, LayoutOrder = 1, Visible = Config.ESP.RoleTag,
    }, frame)
    corner(tag, 4)

    local nameLbl = new("TextLabel", {
        Size = OF(172, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        Text = plr.DisplayName, TextSize = 11, TextColor3 = Theme.Text,
        TextStrokeTransparency = 0.4, LayoutOrder = 2, Visible = Config.ESP.Names,
    }, frame)

    local distLbl = new("TextLabel", {
        Size = OF(64, 12), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
        Text = "", TextSize = 10, TextColor3 = Theme.Dim, LayoutOrder = 3, Visible = Config.ESP.Distance,
    }, frame)

    local barBg = new("Frame", {
        Size = OF(100, 5), BackgroundColor3 = Theme.Bg, BackgroundTransparency = 0.25,
        LayoutOrder = 4, Visible = Config.ESP.Health,
    }, frame)
    corner(barBg, 3)
    local barFill = new("Frame", { Size = UD2(1, 0, 1, 0), BackgroundColor3 = Theme.Good, BorderSizePixel = 0 },
        barBg)
    corner(barFill, 3)

    local d = { hl = hl, bb = bb, char = char, tag = tag, nameLbl = nameLbl, distLbl = distLbl,
        barFill = barFill, role = role }
    espData[plr] = d

    local function paintHealth()
        local frac = CLAMP(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        d.barFill.Size = UD2(frac, 0, 1, 0)
        d.barFill.BackgroundColor3 = Theme.Bad:Lerp(Theme.Good, frac)
    end
    paintHealth()
    d.healthConn = hum.HealthChanged:Connect(paintHealth)
    bindPlayer(plr, hum.Died, function() destroyESP(plr) end)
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

------------------------------------------------------------------ NOCLIP ---
local noclipConn = nil
local function setNoclip(on)
    Config.Noclip.Enabled = on
    if on then
        noclipConn = bind(RunService.Stepped, function()
            local char = charOf(LP)
            if char then
                for _, v in ipairs(char:GetDescendants()) do
                    if v:IsA("BasePart") then
                        pcall(function() v.CanCollide = false end)
                    end
                end
            end
        end)
    else
        if noclipConn then
            pcall(function() noclipConn:Disconnect() end)
            noclipConn = nil
        end
    end
    queueSave()
    notify(on and "Noclip activado" or "Noclip desactivado", on and "ok" or "info")
end

------------------------------------------------------------------- MENÚ -----
-- VISUAL
local pageV = pages[1]
section(pageV, "Objetivos")
local espW = toggle(pageV, "ESP", function() return Config.ESP.Enabled end, setESP)

local roleChecks = {}
local roleCounters = {}

for _, role in ipairs(ROLE_ORDER) do
    local rr = new("Frame", {
        Size = UD2(1, 0, 0, 38), BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0.2, LayoutOrder = nextOrder(), ZIndex = 12,
    }, pageV)
    corner(rr, 10)
    local rs = stroke(rr, Theme.Stroke, 0.5, 1)

    local swatch = new("Frame", {
        Size = OF(5, 20), Position = UD2(0, 14, 0.5, 0), AnchorPoint = V2(0, 0.5),
        BackgroundColor3 = roleColor(role), ZIndex = 13,
    }, rr)
    corner(swatch, 3)

    new("TextLabel", {
        Size = UD2(1, -160, 1, 0), Position = UD2(0, 30, 0, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, Text = ROLE_LABEL[role], TextSize = 12,
        TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13,
    }, rr)

    local count = new("TextLabel", {
        Size = OF(34, 16), Position = UD2(1, -48, 0.5, 0), AnchorPoint = V2(1, 0.5),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, Text = "0",
        TextSize = 11, TextColor3 = roleColor(role), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 13,
    }, rr)
    roleCounters[role] = count

    local overlay = new("TextButton", {
        Size = UD2(1, -48, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 12,
    }, rr)

    local cb = check(rr, "", function() return Config.ESP.Roles[role] end, function(v)
        Config.ESP.Roles[role] = v
        scheduleReconcile()
    end)
    roleChecks[role] = cb
    cb.render()

    bind(overlay.MouseButton1Click, function()
        Config.ESP.Roles[role] = not Config.ESP.Roles[role]
        roleChecks[role].render()
        scheduleReconcile()
        queueSave()
    end)
    bind(rr.MouseEnter, function() TweenService:Create(rs, TWEEN(0.12), { Color = roleColor(role), Transparency = 0.2 }):Play() end)
    bind(rr.MouseLeave, function() TweenService:Create(rs, TWEEN(0.12), { Color = Theme.Stroke, Transparency = 0.5 }):Play() end)
end

section(pageV, "Apariencia")
local maxDistW = slider(pageV, "Distancia maxima", 50, 1500, 10,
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

caption(pageV, "Clic derecho sobre un atajo lo borra. Todo se guarda en disco automaticamente.")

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

local roleSeg = segment(pageC, "Equipo objetivo", { "Todos", "Preso", "Criminal", "Policia" },
    function() return Config.Aim.Role end,
    function(v)
        Config.Aim.Role = ({ "Todos", "Prisoner", "Criminal", "Police" })[({ Todos = 1, Preso = 2, Criminal = 3, ["Policia"] = 4 })[v]]
    end)

local fovW = slider(pageC, "Campo de vision (FOV)", 30, 600, 5,
    function() return Config.Aim.FOV end,
    function(v) Config.Aim.FOV = v; FOVCircle.Size = OF(v * 2, v * 2) end)

local smoothW = slider(pageC, "Suavizado", 0.05, 2, 0.01,
    function() return Config.Aim.Smooth end,
    function(v) Config.Aim.Smooth = v end,
    function(v) return string.format("%.2f", v) end)

local losW = toggle(pageC, "Solo con linea de vision", function() return Config.Aim.VisibleCheck end, function(v)
    Config.Aim.VisibleCheck = v
end)
local stickW = toggle(pageC, "Fijar objetivo", function() return Config.Aim.Stick end, function(v)
    Config.Aim.Stick = v
end)

caption(pageC, "El aimbot se activa manteniendo clic derecho (o el boton tactil AIM).")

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

section(pageF, "Noclip")
local noclipW = toggle(pageF, "Activar noclip", function() return Config.Noclip.Enabled end, setNoclip)
local noclipKeyW = keybind(pageF, "Tecla de noclip", function() return keyOf(Config.Noclip.Key) end, function(k)
    Config.Noclip.Key = k and k.Name or nil
end)

section(pageF, "Controles")
caption(pageF, "W / S adelante y atras · A / D lateral · Espacio y Ctrl vertical.")
caption(pageF, "En movil usa la cruceta inferior izquierda. Dentro de un vehiculo el vuelo se aplica al chasis.")

-- AJUSTES
local pageA = pages[4]
section(pageA, "Interfaz")
local menuKeyW = keybind(pageA, "Tecla del menu", function() return keyOf(Config.MenuKey) end,
    function(k) Config.MenuKey = (k and k.Name) or "RightShift" end)

action(pageA, "Guardar configuracion", "Escribe ahora en disco", "Guardar", Theme.Accent, function()
    saveConfig(); notify("Configuracion guardada", "ok")
end)

action(pageA, "Restablecer valores", "Vuelve a los valores por defecto", "Restablecer", Theme.Warn, function()
    Config = deepCopy(DEFAULTS)
    saveConfig()
    pcall(function()
        espW.render(); aimW.render(); flyW.render(); noclipW.render()
        maxDistW.render(); healthW.render(); nameW.render(); distW.render(); tagW.render()
        fovW.render(); smoothW.render(); speedW.render()
        losW.render(); stickW.render()
        espKeyW.render(); aimKeyW.render(); flyKeyW.render(); noclipKeyW.render()
        menuKeyW.render()
        for _, cb in pairs(roleChecks) do cb.render() end
        for _, c in pairs(tabButtons) do c.render() end
    end)
    switchTab(1)
    notify("Valores restablecidos", "warn")
end)

section(pageA, "Sesion")
action(pageA, "Cerrar el hub", "Descarga todo y restaura el personaje", "Descargar", Theme.Bad, function()
    notify("Descargando Ara HUB…", "bad")
    task.delay(0.25, function() pcall(Unload) end)
end)

------------------------------------------------------------------ INPUT -----
local function onKey(k, down)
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
    if Config.Noclip.Key and k == keyOf(Config.Noclip.Key) then setNoclip(not Config.Noclip.Enabled); return end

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
        if l.set then l.set(inp.KeyCode) end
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

------------------------------------------------------------- TACTIL ----------
local TOUCH = UIS.TouchEnabled and not UIS.KeyboardEnabled
local TouchUI = new("Frame", { Size = UD2(1, 0, 1, 0), BackgroundTransparency = 1, Visible = TOUCH, ZIndex = 25 }, Screen)

local AimBtn = new("TextButton", {
    Size = OF(66, 66), Position = UD2(1, -88, 1, -160), AnchorPoint = V2(1, 1),
    BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.25,
    Font = Enum.Font.GothamBold, Text = "AIM", TextSize = 12,
    TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, ZIndex = 26,
}, TouchUI)
corner(AimBtn, 34)
stroke(AimBtn, Theme.Accent2, 0.4, 1.5)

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
    Size = OF(116, 116), Position = UD2(0, 26, 1, -146), AnchorPoint = V2(0, 1),
    BackgroundTransparency = 1, ZIndex = 26,
}, TouchUI)
local function dpadBtn(txt, x, y, flag)
    local b = new("TextButton", {
        Size = OF(36, 36), Position = UD2(0, x, 0, y), BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0.3, Font = Enum.Font.GothamBold, Text = txt,
        TextSize = 14, TextColor3 = Theme.Text, AutoButtonColor = false, ZIndex = 27,
    }, DPad)
    corner(b, 10)
    bind(b.InputBegan, function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then held[flag] = true end
    end)
    bind(b.InputEnded, function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then held[flag] = false end
    end)
end
dpadBtn("▲", 40, 0, "F")
dpadBtn("▼", 40, 76, "B")
dpadBtn("◀", 0, 38, "L")
dpadBtn("▶", 80, 38, "R")
dpadBtn("↑", 40, 38, "U")
dpadBtn("↓", 80, 0, "D")

----------------------------------------------------------------- VIDA -------
local function onChar(char)
    hardenCharacter(char)
    local hum = char:WaitForChild("Humanoid", 10)
    if hum then
        bindPlayer(char, hum.Died, function()
            if Config.Fly.Enabled then
                stopFly()
                task.delay(1.6, function()
                    if Config.Fly.Enabled and Screen.Parent then pcall(startFly) end
                end)
            end
        end)
    end
    if Config.Fly.Enabled then
        task.delay(0.7, function() if Screen.Parent then pcall(startFly) end end)
    end
    scheduleReconcile()
end

bind(LP.CharacterAdded, onChar)
if LP.Character then task.spawn(onChar, LP.Character) end

bind(Players.PlayerAdded, function(plr)
    bindPlayer(plr, plr.Changed, function(prop)
        if prop == "Team" then scheduleReconcile() end
    end)
    scheduleReconcile()
end)
for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= LP then
        bindPlayer(plr, plr.Changed, function(prop)
            if prop == "Team" then scheduleReconcile() end
        end)
    end
end
bind(Players.PlayerRemoving, function(plr)
    clearPlayerConns(plr)
    destroyESP(plr)
end)

----------------------------------------------------------- BUCLE ESTADO ----
local lastRender = {}
task.spawn(function()
    while Screen.Parent do
        local ok = pcall(function()
            local cam = getCam()
            local visible, count = 0, 0

            for plr, d in pairs(espData) do
                local role = roleOf(plr)
                if role and Config.ESP.Roles[role] then
                    count = count + 1
                    if d.bb and d.char then
                        local hrp = d.char:FindFirstChild("HumanoidRootPart")
                        if hrp and cam then
                            local dist = (hrp.Position - cam.CFrame.Position).Magnitude
                            d.distLbl.Text = string.format("%d m", ROUND(dist * 0.28))
                            d.bb.Enabled = dist <= Config.ESP.MaxDist
                            if d.bb.Enabled then visible = visible + 1 end
                        end
                    end
                end
            end

            for role, lbl in pairs(roleCounters) do
                lbl.Text = tostring(0)
            end

            local byRole = { Prisoner = 0, Criminal = 0, Police = 0 }
            for plr in pairs(espData) do
                local r = roleOf(plr)
                if r then byRole[r] = (byRole[r] or 0) + 1 end
            end
            for role, lbl in pairs(roleCounters) do
                lbl.Text = tostring(byRole[role] or 0)
            end

            if StatusLbl then
                StatusLbl.Text = string.format("%d jugadores · %s", #Players:GetPlayers(),
                    Config.Aim.Enabled and "aim" or "idle")
                StatusDot.BackgroundColor3 = Config.Aim.Enabled and Theme.Accent2 or Theme.Good
            end
        end)
        if not ok then warn("[Ara] Error en bucle de estado") end
        task.wait(0.1)
    end
end)

task.spawn(function()
    while Screen.Parent do
        pcall(scheduleReconcile)
        task.wait(1.5)
    end
end)

------------------------------------------------------------------ UNLOAD ----
local function Unload()
    unbindAll()
    pcall(function() RunService:UnbindFromRenderStep(AIM_STEP) end)
    pcall(stopFly)
    setNoclip(false)
    clearAllESP()
    saveConfig()
    pcall(function() Screen:Destroy() end)
    if getgenv().AraHub and getgenv().AraHub.Unload == Unload then getgenv().AraHub = nil end
end

getgenv().AraHub = {
    Version = "5.1.1",
    Unload = Unload,
    Config = Config,
}

if Config.ESP.Enabled then scheduleReconcile() end
if Config.Fly.Enabled then task.delay(1, function() pcall(startFly) end) end
if Config.Noclip.Enabled then task.delay(1, function() setNoclip(true) end) end

notify("Ara HUB v5.1.1 cargado", "ok")
notify("Derecha: aim · " .. keyName(keyOf(Config.MenuKey)) .. ": menu", "info")
