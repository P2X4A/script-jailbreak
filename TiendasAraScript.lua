--=============================================================
--  🦜 ARA HUB · Jailbreak · V.2.0.7
--  Todo configurable · Aim · ESP · Movilidad · Sistema
--=============================================================
if getgenv then
    local prev = getgenv().AraHub
    if type(prev) == "table" and type(prev.Unload) == "function" then
        pcall(prev.Unload)
    end
end

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Workspace        = game:GetService("Workspace")
local VIM              = game:GetService("VirtualInputManager")

local UIS = UserInputService
local LP  = Players.LocalPlayer

local VERSION = "V.2.0.7"

local function getCam()
    return Workspace.CurrentCamera
end

local guiParent = (gethui and gethui()) or game:GetService("CoreGui")

--// ===== TEMA =====
local T = {
    Bg        = Color3.fromRGB(16, 16, 19),
    Panel     = Color3.fromRGB(24, 24, 29),
    Panel2    = Color3.fromRGB(31, 31, 37),
    Box       = Color3.fromRGB(42, 42, 50),
    Line      = Color3.fromRGB(52, 52, 62),
    Text      = Color3.fromRGB(238, 238, 242),
    Dim       = Color3.fromRGB(140, 140, 152),
    Accent    = Color3.fromRGB(255, 138, 61),
    AccentDim = Color3.fromRGB(120, 62, 26),
    Good      = Color3.fromRGB(96, 210, 130),
}
local ROLECOL = {
    Prisoner = Color3.fromRGB(255, 138, 61),
    Criminal = Color3.fromRGB(255, 64, 64),
    Police   = Color3.fromRGB(64, 140, 255),
}

--// ===== CONFIG =====
local function defaults()
    return {
        Aim = {
            Enabled = false, Key = Enum.KeyCode.Z, Part = "Cabeza", Mode = "Cámara",
            Smooth = 35, FOV = 140, WallCheck = false, TeamCheck = true, MaxDist = 900,
            Pred = 0, AutoFire = false, FireRate = 12, ShowFOV = true,
            HoldOnly = true, Sort = "Centro",
        },
        ESP = {
            Enabled = false, Key = Enum.KeyCode.X,
            Roles = { Prisoner = true, Criminal = true, Police = true },
            VisibleOnly = false, TeamCheck = false, Names = true, Dist = true,
            Health = true, Role = true, MaxDist = 900, TextSize = 11, Fill = 62,
            Outline = true, OnScreen = false, Fade = true,
        },
        Mov = {
            Fly = false, FlyKey = Enum.KeyCode.V, Speed = 90, SafeCap = 130,
            AntiKick = true, Smooth = 25, Vert = true, Hover = false,
            SpeedOn = false, SpeedKey = Enum.KeyCode.C, Walk = 45, Jump = 60,
            InfJump = false,
        },
        Sys = { MenuKey = Enum.KeyCode.RightShift, Notifs = true, Scale = 100, Transparency = 0 },
    }
end
local Config = defaults()
local Conn = {}
local renders = {}

--// ===== UTIL =====
local function new(class, props, children)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then o[k] = v end
    end
    for _, c in ipairs(children or {}) do c.Parent = o end
    if props and props.Parent then o.Parent = props.Parent end
    return o
end

local function corner(r, p)
    return new("UICorner", { CornerRadius = UDim.new(0, p or 6), Parent = r })
end
local function stroke(r, c, th, tr)
    return new("UIStroke", {
        Color = c or T.Line, Thickness = th or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = r,
    })
end

local function roleOf(plr)
    local t = plr.Team
    if not t then return nil end
    local n = string.lower(t.Name)
    if string.find(n, "prison") then return "Prisoner" end
    if string.find(n, "crim")   then return "Criminal" end
    if string.find(n, "police") or string.find(n, "cop") or string.find(n, "guard") then return "Police" end
    return nil
end

local function alive(plr)
    local ch = plr.Character
    if not ch then return false end
    local h = ch:FindFirstChildOfClass("Humanoid")
    return h ~= nil and h.Health > 0 and ch:FindFirstChild("HumanoidRootPart") ~= nil
end

local function sameTeam(plr)
    if plr == LP then return true end
    local a, b = plr.Team, LP.Team
    if a and b then return a == b end
    return plr.TeamColor == LP.TeamColor
end

local function hrpOf(plr)
    local ch = plr.Character
    return ch and ch:FindFirstChild("HumanoidRootPart")
end

--// ===== GUI BASE =====
local Screen = new("ScreenGui", {
    Name = "AraHub", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = guiParent,
})

local notifHolder = new("Frame", {
    Parent = Screen, Size = UDim2.fromOffset(240, 200),
    Position = UDim2.new(0.5, -120, 0, 14), BackgroundTransparency = 1, ZIndex = 400,
}, { new("UIListLayout", {
    Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
}) })

local function notify(text)
    if not Config.Sys.Notifs then return end
    local f = new("Frame", {
        Parent = notifHolder, Size = UDim2.fromOffset(230, 30),
        BackgroundColor3 = T.Panel2, BackgroundTransparency = 0.05, ZIndex = 401,
    })
    corner(f, 6); stroke(f, T.AccentDim, 1, 0.2)
    new("TextLabel", {
        Parent = f, Size = UDim2.new(1, -18, 1, 0), Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 11.5,
        TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Text = text, ZIndex = 402,
    })
    task.delay(2.2, function()
        pcall(function()
            TweenService:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
            task.wait(0.32)
            f:Destroy()
        end)
    end)
end

--// ===== VENTANA =====
local Main = new("Frame", {
    Parent = Screen, Size = UDim2.fromOffset(352, 474),
    Position = UDim2.new(0.5, -176, 0.5, -237),
    BackgroundColor3 = T.Bg, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, ZIndex = 10,
})
corner(Main, 10); stroke(Main, T.Line, 1)

new("UIGradient", {
    Parent = Main, Rotation = 125,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(44, 24, 12)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(18, 18, 22)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(13, 13, 16)),
    }),
})

local UIScaleMain = new("UIScale", { Parent = Main, Scale = 1 })

--// ===== PANTALLA DE CARGA =====
local Loading = new("CanvasGroup", {
    Parent = Screen, Size = UDim2.fromOffset(352, 474),
    Position = UDim2.new(0.5, -176, 0.5, -237),
    BackgroundColor3 = T.Bg, BackgroundTransparency = 0.18,
    BorderSizePixel = 0, GroupTransparency = 0, ZIndex = 600,
})
corner(Loading, 10); stroke(Loading, T.Accent, 1, 0.25)
new("UIGradient", {
    Parent = Loading, Rotation = 125,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(52, 28, 12)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(20, 20, 24)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(13, 13, 16)),
    }),
})

local LScale = new("UIScale", { Parent = Loading, Scale = 1 })

local Parrot = new("TextLabel", {
    Parent = Loading, Size = UDim2.new(1, 0, 0, 58), Position = UDim2.fromOffset(0, 116),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 42,
    TextColor3 = T.Text, Text = "🦜", ZIndex = 602,
}, { new("UIScale", { Scale = 1 }) })
local ParrotScale = Parrot:FindFirstChildOfClass("UIScale")

new("TextLabel", {
    Parent = Loading, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 182),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 19,
    TextColor3 = T.Text, Text = "ARA HUB", ZIndex = 602,
})
new("TextLabel", {
    Parent = Loading, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 208),
    BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9.5,
    TextColor3 = T.Accent, Text = "JAILBREAK · " .. VERSION, ZIndex = 602,
})

local LBarTrack = new("Frame", {
    Parent = Loading, Size = UDim2.new(1, -80, 0, 5), Position = UDim2.new(0, 40, 0, 252),
    BackgroundColor3 = T.Box, BorderSizePixel = 0, ZIndex = 602,
})
corner(LBarTrack, 3)
local LBarFill = new("Frame", {
    Parent = LBarTrack, Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Accent,
    BorderSizePixel = 0, ZIndex = 603,
})
corner(LBarFill, 3)

local LStep = new("TextLabel", {
    Parent = Loading, Size = UDim2.new(1, -80, 0, 14), Position = UDim2.new(0, 40, 0, 266),
    BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 10,
    TextColor3 = T.Dim, TextXAlignment = Enum.TextXAlignment.Left, Text = "Iniciando…", ZIndex = 602,
})
local LPct = new("TextLabel", {
    Parent = Loading, Size = UDim2.new(0, 60, 0, 14), Position = UDim2.new(1, -100, 0, 266),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10,
    TextColor3 = T.Accent, TextXAlignment = Enum.TextXAlignment.Right, Text = "0%", ZIndex = 602,
})

local LCredit = new("TextLabel", {
    Parent = Loading, Size = UDim2.new(1, -80, 0, 14), Position = UDim2.new(0, 40, 1, -34),
    BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9,
    TextColor3 = T.Dim, Text = "Preparando entorno…", ZIndex = 602,
})

-- pulso del loro
task.spawn(function()
    local up = true
    while Loading.Parent do
        local goal = up and 1.12 or 1
        up = not up
        pcall(function()
            TweenService:Create(ParrotScale, TweenInfo.new(0.42, Enum.EasingStyle.Sine), { Scale = goal }):Play()
        end)
        task.wait(0.42)
    end
end)

local function setStep(text, pct)
    LStep.Text = text
    LPct.Text = pct .. "%"
    pcall(function()
        TweenService:Create(LBarFill, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(pct / 100, 1) }):Play()
    end)
end

--// ===== RESTO DEL HUD =====
local Header = new("Frame", {
    Parent = Main, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = T.Panel,
    BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 20,
})
new("Frame", { Parent = Header, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = T.Accent, BorderSizePixel = 0, ZIndex = 21 })

new("TextLabel", {
    Parent = Header, Size = UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(14, 0),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 15,
    TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Text = "🦜 ARA HUB", ZIndex = 21,
})
new("TextLabel", {
    Parent = Header, Size = UDim2.new(1, -60, 0, 13), Position = UDim2.new(0, 14, 1, -14),
    BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9,
    TextColor3 = T.Accent, TextXAlignment = Enum.TextXAlignment.Left, Text = "JAILBREAK", ZIndex = 21,
})

local Close = new("TextButton", {
    Parent = Header, Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -34, 0, 10),
    BackgroundColor3 = T.Panel2, Text = "×", Font = Enum.Font.GothamBold, TextSize = 16,
    TextColor3 = T.Dim, AutoButtonColor = false, ZIndex = 22,
})
corner(Close, 6)

local TabBar = new("Frame", {
    Parent = Main, Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 52),
    BackgroundTransparency = 1, ZIndex = 20,
}, { new("UIListLayout", { Padding = UDim.new(0, 4), FillDirection = Enum.FillDirection.Horizontal }) })

local Pages = new("Frame", {
    Parent = Main, Size = UDim2.new(1, -20, 1, -122), Position = UDim2.fromOffset(10, 84),
    BackgroundTransparency = 1, ZIndex = 20,
})

local Footer = new("Frame", {
    Parent = Main, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -22),
    BackgroundColor3 = T.Panel, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 20,
})
local FooterHint = new("TextLabel", {
    Parent = Footer, Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(10, 0),
    BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 9.5,
    TextColor3 = T.Dim, TextXAlignment = Enum.TextXAlignment.Left, Text = "—", ZIndex = 21,
})
new("TextLabel", {
    Parent = Footer, Size = UDim2.fromOffset(60, 22), Position = UDim2.new(1, -66, 0, 0),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9.5,
    TextColor3 = T.Accent, TextXAlignment = Enum.TextXAlignment.Right, Text = VERSION, ZIndex = 21,
})

--// ===== WIDGETS =====
local pages, tabBtns = {}, {}
local current = nil

local function page(id)
    local p = new("ScrollingFrame", {
        Parent = Pages, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.Line,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 20,
    }, { new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
    pages[id] = p
    return p
end

local function switchTab(id)
    for k, p in pairs(pages) do p.Visible = (k == id) end
    for k, b in pairs(tabBtns) do
        b.BackgroundColor3 = (k == id) and T.Accent or T.Panel2
        b.TextColor3 = (k == id) and Color3.fromRGB(20, 20, 20) or T.Dim
    end
    current = id
end

local function addTab(id, text)
    local b = new("TextButton", {
        Parent = TabBar, Size = UDim2.new(1 / 4, -3, 1, 0), BackgroundColor3 = T.Panel2,
        Text = text, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = T.Dim,
        AutoButtonColor = false, ZIndex = 21,
    })
    corner(b, 5)
    tabBtns[id] = b
    page(id)
    b.MouseButton1Click:Connect(function() switchTab(id) end)
end

local function row(text, h)
    local height = h or 30
    local r = new("Frame", {
        Parent = pages[current], Size = UDim2.new(1, -4, 0, height),
        BackgroundColor3 = T.Panel, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 21,
    })
    corner(r, 6)
    local lbl = new("TextLabel", {
        Parent = r,
        Size = height > 32 and UDim2.new(1, -70, 0, 16) or UDim2.new(1, -70, 1, 0),
        Position = height > 32 and UDim2.fromOffset(10, 4) or UDim2.fromOffset(10, 0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 11.5,
        TextColor3 = T.Text, TextXAlignment = Enum.TextXAlignment.Left, Text = text, ZIndex = 22,
    })
    r.MouseEnter:Connect(function() r.BackgroundTransparency = 0.08 end)
    r.MouseLeave:Connect(function() r.BackgroundTransparency = 0.25 end)
    return r, lbl
end

local function caption(text)
    new("TextLabel", {
        Parent = pages[current], Size = UDim2.new(1, -6, 0, 16), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = T.Dim, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left, Text = text, ZIndex = 21,
    })
end

local function section(text)
    new("TextLabel", {
        Parent = pages[current], Size = UDim2.new(1, -6, 0, 20), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = T.Accent,
        TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(text), ZIndex = 21,
    })
end

local function checkWidget(r, get, set)
    local box = new("Frame", {
        Parent = r, Size = UDim2.fromOffset(17, 17), Position = UDim2.new(1, -26, 0.5, -8.5),
        BackgroundColor3 = get() and T.Accent or T.Box, BorderSizePixel = 0, ZIndex = 22,
    })
    corner(box, 4); stroke(box, T.Line, 1, 0.3)
    local tick = new("TextLabel", {
        Parent = box, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(20, 20, 20),
        Text = "✓", Visible = get() and true or false, ZIndex = 23,
    })
    local function render()
        local on = get() and true or false
        box.BackgroundColor3 = on and T.Accent or T.Box
        tick.Visible = on
    end
    local hit = new("TextButton", {
        Parent = r, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false, ZIndex = 24,
    })
    hit.MouseButton1Click:Connect(function() set(not get()); render() end)
    render()
    renders[#renders + 1] = render
    return { render = render }
end

local function toggleWidget(r, get, set)
    local track = new("Frame", {
        Parent = r, Size = UDim2.fromOffset(34, 18), Position = UDim2.new(1, -44, 0.5, -9),
        BackgroundColor3 = get() and T.Accent or T.Box, BorderSizePixel = 0, ZIndex = 22,
    })
    corner(track, 9)
    local knob = new("Frame", {
        Parent = track, Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(get() and 18 or 2, 2),
        BackgroundColor3 = T.Text, BorderSizePixel = 0, ZIndex = 23,
    })
    corner(knob, 7)
    local function render()
        local on = get() and true or false
        track.BackgroundColor3 = on and T.Accent or T.Box
        knob.Position = UDim2.fromOffset(on and 18 or 2, 2)
    end
    local hit = new("TextButton", {
        Parent = r, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false, ZIndex = 24,
    })
    hit.MouseButton1Click:Connect(function() set(not get()); render() end)
    render()
    renders[#renders + 1] = render
    return { render = render }
end

local function sliderWidget(r, min, max, get, set, suffix, step)
    local inc = step or 1
    local val = new("TextLabel", {
        Parent = r, Size = UDim2.fromOffset(56, 14), Position = UDim2.new(1, -74, 0, 4),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = T.Accent, TextXAlignment = Enum.TextXAlignment.Right,
        Text = tostring(get()) .. (suffix or ""), ZIndex = 22,
    })
    local track = new("Frame", {
        Parent = r, Size = UDim2.new(1, -78, 0, 5), Position = UDim2.new(0, 10, 0, 30),
        BackgroundColor3 = T.Box, BorderSizePixel = 0, ZIndex = 22,
    })
    corner(track, 3)
    local fill = new("Frame", {
        Parent = track, Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Accent,
        BorderSizePixel = 0, ZIndex = 23,
    })
    corner(fill, 3)

    local function clampSet(v) set(CLAMP(math.floor(v + 0.5), min, max)) end
    local function render()
        fill.Size = UDim2.fromScale(CLAMP((get() - min) / math.max(max - min, 1), 0, 1), 1)
        val.Text = tostring(get()) .. (suffix or "")
    end

    local minus = new("TextButton", {
        Parent = r, Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -40, 0, 26),
        BackgroundColor3 = T.Box, Text = "−", Font = Enum.Font.GothamBold, TextSize = 13,
        TextColor3 = T.Dim, AutoButtonColor = false, ZIndex = 25,
    })
    corner(minus, 4)
    minus.MouseButton1Click:Connect(function() clampSet(get() - inc); render() end)

    local plus = new("TextButton", {
        Parent = r, Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -20, 0, 26),
        BackgroundColor3 = T.Box, Text = "+", Font = Enum.Font.GothamBold, TextSize = 13,
        TextColor3 = T.Accent, AutoButtonColor = false, ZIndex = 25,
    })
    corner(plus, 4)
    plus.MouseButton1Click:Connect(function() clampSet(get() + inc); render() end)

    local drag = new("TextButton", {
        Parent = r, Size = UDim2.new(1, -78, 0, 22), Position = UDim2.new(0, 10, 0, 22),
        BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 24,
    })
    local dragging = false
    local function applyAt(x)
        local rel = CLAMP((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        clampSet(min + (max - min) * rel)
        render()
    end
    drag.MouseButton1Down:Connect(function(x) dragging = true; applyAt(x) end)
    drag.MouseMoved:Connect(function(x) if dragging then applyAt(x) end end)
    drag.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch then dragging = true; applyAt(i.Position.X) end
    end)
    drag.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.Touch then applyAt(i.Position.X) end
    end)
    Conn[#Conn + 1] = UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    render()
    renders[#renders + 1] = render
    return { render = render }
end

local function segmentWidget(r, options, get, set, w)
    local bw = w or 44
    local holder = new("Frame", {
        Parent = r, Size = UDim2.new(0, (#options * (bw + 3)) - 3, 0, 22),
        Position = UDim2.new(1, -((#options * (bw + 3)) - 3) - 10, 0.5, -11),
        BackgroundTransparency = 1, ZIndex = 22,
    }, { new("UIListLayout", { Padding = UDim.new(0, 3), FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
    local btns = {}
    local function render()
        for opt, b in pairs(btns) do
            local on = get() == opt
            b.BackgroundColor3 = on and T.Accent or T.Box
            b.TextColor3 = on and Color3.fromRGB(20, 20, 20) or T.Dim
        end
    end
    for _, opt in ipairs(options) do
        local b = new("TextButton", {
            Parent = holder, Size = UDim2.fromOffset(bw, 22), BackgroundColor3 = T.Box,
            Text = opt, Font = Enum.Font.GothamBold, TextSize = 9.5, TextColor3 = T.Dim,
            AutoButtonColor = false, ZIndex = 23,
        })
        corner(b, 4)
        b.MouseButton1Click:Connect(function() set(opt); render() end)
        btns[opt] = b
    end
    render()
    renders[#renders + 1] = render
    return { render = render }
end

local function keybindWidget(r, get, set)
    local b = new("TextButton", {
        Parent = r, Size = UDim2.fromOffset(56, 22), Position = UDim2.new(1, -66, 0.5, -11),
        BackgroundColor3 = T.Box, Text = get().Name, Font = Enum.Font.GothamBold,
        TextSize = 10, TextColor3 = T.Accent, AutoButtonColor = false, ZIndex = 22,
    })
    corner(b, 4); stroke(b, T.AccentDim, 1, 0.4)
    local listening = false
    b.MouseButton1Click:Connect(function()
        if listening then return end
        listening = true
        b.Text = "…"
        local conn
        conn = UIS.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                set(input.KeyCode); b.Text = input.KeyCode.Name
                listening = false; conn:Disconnect()
            end
        end)
        task.delay(4, function() if listening then listening = false; b.Text = get().Name end end)
    end)
    return { render = function() b.Text = get().Name end }
end

local function buttonWidget(r, text, cb, accent)
    local b = new("TextButton", {
        Parent = r, Size = UDim2.fromOffset(70, 22), Position = UDim2.new(1, -80, 0.5, -11),
        BackgroundColor3 = accent and T.Accent or T.Panel2, Text = text, Font = Enum.Font.GothamBold,
        TextSize = 10, TextColor3 = accent and Color3.fromRGB(20, 20, 20) or T.Dim,
        AutoButtonColor = false, ZIndex = 22,
    })
    corner(b, 4)
    b.MouseButton1Click:Connect(cb)
    return b
end

--// ===== PÁGINAS =====
addTab("AIM", "AIM")
addTab("ESP", "ESP")
addTab("MOV", "MOVILIDAD")
addTab("SYS", "SYS")

-- AIM
do
    switchTab("AIM")
    local r1 = row("Activar aimbot")
    toggleWidget(r1, function() return Config.Aim.Enabled end, function(v)
        Config.Aim.Enabled = v
        notify(v and "Aimbot activado" or "Aimbot desactivado")
    end)

    local rK = row("Tecla")
    keybindWidget(rK, function() return Config.Aim.Key end, function(v) Config.Aim.Key = v end)

    local rP = row("Zona de disparo")
    segmentWidget(rP, { "Cabeza", "Cuerpo", "Auto" }, function() return Config.Aim.Part end,
        function(v) Config.Aim.Part = v end, 40)
    caption("Cabeza = headshot · Cuerpo = torso · Auto = cabeza y si falla, torso.")

    local rM = row("Modo de apuntado")
    segmentWidget(rM, { "Cámara", "Mouse" }, function() return Config.Aim.Mode end,
        function(v) Config.Aim.Mode = v end, 52)

    local rH = row("Solo al apuntar")
    toggleWidget(rH, function() return Config.Aim.HoldOnly end, function(v) Config.Aim.HoldOnly = v end)
    caption("Activado: solo apunta mientras mantienes clic derecho o la tecla.")

    local rS = row("Suavizado", 46)
    sliderWidget(rS, 1, 100, function() return Config.Aim.Smooth end, function(v) Config.Aim.Smooth = v end, "%")

    local rF = row("FOV", 46)
    sliderWidget(rF, 20, 600, function() return Config.Aim.FOV end, function(v) Config.Aim.FOV = v end, "px", 5)

    local rW = row("Ignorar paredes")
    toggleWidget(rW, function() return not Config.Aim.WallCheck end, function(v) Config.Aim.WallCheck = not v end)

    local rT = row("Ocultar mi equipo")
    toggleWidget(rT, function() return Config.Aim.TeamCheck end, function(v) Config.Aim.TeamCheck = v end)

    local rD = row("Alcance máx.", 46)
    sliderWidget(rD, 50, 2000, function() return Config.Aim.MaxDist end, function(v) Config.Aim.MaxDist = v end, "m", 25)

    local rPr = row("Predicción", 46)
    sliderWidget(rPr, 0, 100, function() return Config.Aim.Pred end, function(v) Config.Aim.Pred = v end, "%", 5)
    caption("Adelanta el disparo según el movimiento del objetivo.")

    local rSort = row("Prioridad")
    segmentWidget(rSort, { "Centro", "Cerca" }, function() return Config.Aim.Sort end,
        function(v) Config.Aim.Sort = v end, 52)

    local rAF = row("Auto disparo")
    toggleWidget(rAF, function() return Config.Aim.AutoFire end, function(v) Config.Aim.AutoFire = v end)

    local rFR = row("Cadencia", 46)
    sliderWidget(rFR, 1, 30, function() return Config.Aim.FireRate end, function(v) Config.Aim.FireRate = v end, "/s")

    local rFV = row("Mostrar círculo FOV")
    toggleWidget(rFV, function() return Config.Aim.ShowFOV end, function(v) Config.Aim.ShowFOV = v end)
end

-- ESP
do
    switchTab("ESP")
    local r0 = row("Activar ESP")
    toggleWidget(r0, function() return Config.ESP.Enabled end, function(v)
        Config.ESP.Enabled = v
        notify(v and "ESP activado" or "ESP desactivado")
        updateESP()
    end)

    local rK = row("Tecla")
    keybindWidget(rK, function() return Config.ESP.Key end, function(v) Config.ESP.Key = v end)

    section("Roles")
    for _, role in ipairs({ "Prisoner", "Criminal", "Police" }) do
        local r = row(role == "Prisoner" and "Prisionero" or role == "Criminal" and "Criminal" or "Policía")
        checkWidget(r, function() return Config.ESP.Roles[role] end, function(v)
            Config.ESP.Roles[role] = v
            updateESP()
        end)
        new("Frame", {
            Parent = r, Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(0, 12),
            BackgroundColor3 = ROLECOL[role], BorderSizePixel = 0, ZIndex = 22,
        })
    end

    section("Filtros")
    local rV = row("Solo visibles")
    toggleWidget(rV, function() return Config.ESP.VisibleOnly end, function(v)
        Config.ESP.VisibleOnly = v; updateESP()
    end)

    local rT = row("Ocultar mi equipo")
    toggleWidget(rT, function() return Config.ESP.TeamCheck end, function(v)
        Config.ESP.TeamCheck = v; updateESP()
        notify(v and "Filtrando mi equipo" or "Mostrando mi equipo")
    end)

    local rSc = row("Solo en pantalla")
    toggleWidget(rSc, function() return Config.ESP.OnScreen end, function(v) Config.ESP.OnScreen = v; updateESP() end)

    local rD = row("Distancia máx.", 46)
    sliderWidget(rD, 50, 3000, function() return Config.ESP.MaxDist end, function(v) Config.ESP.MaxDist = v; updateESP() end, "m", 25)
    caption("Tú decides a qué distancia se dibuja. El desvanecido suaviza el corte.")

    local rFd = row("Desvanecido")
    toggleWidget(rFd, function() return Config.ESP.Fade end, function(v) Config.ESP.Fade = v; updateESP() end)

    section("Etiqueta")
    local rN = row("Nombre")
    toggleWidget(rN, function() return Config.ESP.Names end, function(v) Config.ESP.Names = v; updateESP() end)

    local rRo = row("Rol")
    toggleWidget(rRo, function() return Config.ESP.Role end, function(v) Config.ESP.Role = v; updateESP() end)

    local rDi = row("Distancia")
    toggleWidget(rDi, function() return Config.ESP.Dist end, function(v) Config.ESP.Dist = v; updateESP() end)

    local rH = row("Vida")
    toggleWidget(rH, function() return Config.ESP.Health end, function(v) Config.ESP.Health = v; updateESP() end)

    local rTs = row("Tamaño texto", 46)
    sliderWidget(rTs, 8, 20, function() return Config.ESP.TextSize end, function(v) Config.ESP.TextSize = v; updateESP() end, "px")

    section("Resaltado")
    local rFi = row("Relleno", 46)
    sliderWidget(rFi, 0, 95, function() return Config.ESP.Fill end, function(v) Config.ESP.Fill = v; updateESP() end, "%")

    local rOl = row("Contorno")
    toggleWidget(rOl, function() return Config.ESP.Outline end, function(v) Config.ESP.Outline = v; updateESP() end)
end

-- MOVILIDAD
do
    switchTab("MOV")
    section("Vuelo")
    local r1 = row("Activar fly")
    toggleWidget(r1, function() return Config.Mov.Fly end, function(v)
        Config.Mov.Fly = v
        if v then startFly() else stopFly() end
        notify(v and "Fly activado" or "Fly desactivado")
    end)

    local rK = row("Tecla")
    keybindWidget(rK, function() return Config.Mov.FlyKey end, function(v) Config.Mov.FlyKey = v end)

    local rS = row("Velocidad", 46)
    sliderWidget(rS, 20, 500, function() return Config.Mov.Speed end, function(v) Config.Mov.Speed = v end, "", 5)

    local rC = row("Tope seguro", 46)
    sliderWidget(rC, 60, 400, function() return Config.Mov.SafeCap end, function(v) Config.Mov.SafeCap = v end, "", 5)
    caption("Sobre el tope entra en ráfagas para no acumular retroceso.")

    local rA = row("Anti-retroceso")
    toggleWidget(rA, function() return Config.Mov.AntiKick end, function(v) Config.Mov.AntiKick = v end)

    local rSm = row("Suavizado", 46)
    sliderWidget(rSm, 1, 100, function() return Config.Mov.Smooth end, function(v) Config.Mov.Smooth = v end, "%")

    local rVt = row("Vuelo vertical")
    toggleWidget(rVt, function() return Config.Mov.Vert end, function(v) Config.Mov.Vert = v end)
    caption("Espacio sube, Ctrl baja.")

    local rHv = row("Anclar altura")
    toggleWidget(rHv, function() return Config.Mov.Hover end, function(v) Config.Mov.Hover = v end)

    section("Movimiento")
    local rIj = row("Salto infinito")
    toggleWidget(rIj, function() return Config.Mov.InfJump end, function(v) Config.Mov.InfJump = v end)

    section("Velocidad a pie")
    local r2 = row("Activar velocidad")
    toggleWidget(r2, function() return Config.Mov.SpeedOn end, function(v)
        Config.Mov.SpeedOn = v
        applySpeed()
        notify(v and "Velocidad activada" or "Velocidad desactivada")
    end)

    local rK2 = row("Tecla")
    keybindWidget(rK2, function() return Config.Mov.SpeedKey end, function(v) Config.Mov.SpeedKey = v end)

    local rW = row("Caminar", 46)
    sliderWidget(rW, 16, 400, function() return Config.Mov.Walk end, function(v) Config.Mov.Walk = v; applySpeed() end)

    local rJ = row("Salto", 46)
    sliderWidget(rJ, 50, 400, function() return Config.Mov.Jump end, function(v) Config.Mov.Jump = v; applySpeed() end, "", 5)
end

-- SYS
do
    switchTab("SYS")
    local rV = row("Versión")
    new("TextLabel", {
        Parent = rV, Size = UDim2.new(0, 70, 1, 0), Position = UDim2.new(1, -80, 0, 0),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = T.Accent, TextXAlignment = Enum.TextXAlignment.Right, Text = VERSION, ZIndex = 22,
    })

    section("HUD")
    local rMk = row("Tecla del menú")
    keybindWidget(rMk, function() return Config.Sys.MenuKey end, function(v) Config.Sys.MenuKey = v; updateHint() end)

    local rSc = row("Escala", 46)
    sliderWidget(rSc, 70, 130, function() return Config.Sys.Scale end, function(v)
        Config.Sys.Scale = v
        UIScaleMain.Scale = v / 100
    end, "%")

    local rTr = row("Transparencia", 46)
    sliderWidget(rTr, 0, 80, function() return Config.Sys.Transparency end, function(v)
        Config.Sys.Transparency = v
        Main.BackgroundTransparency = v / 100
        Header.BackgroundTransparency = 0.12 + (v / 100) * 0.5
        Footer.BackgroundTransparency = 0.2 + (v / 100) * 0.5
    end, "%")

    local rNt = row("Notificaciones")
    toggleWidget(rNt, function() return Config.Sys.Notifs end, function(v) Config.Sys.Notifs = v end)

    section("Script")
    local rR = row("Restablecer todo")
    buttonWidget(rR, "Reset", function()
        resetConfig()
        for _, f in ipairs(renders) do pcall(f) end
        UIScaleMain.Scale = 1
        Main.BackgroundTransparency = 0
        updateHint()
        notify("Config restablecida")
    end)

    local rU = row("Desvincular script")
    buttonWidget(rU, "Unload", function() Unload() end, true)
end

--// ===== ARRASTRE =====
do
    local drag, off
    Header.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true
            off = Vector2.new(i.Position.X - Main.AbsolutePosition.X, i.Position.Y - Main.AbsolutePosition.Y)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            Main.Position = UDim2.fromOffset(i.Position.X - off.X, i.Position.Y - off.Y)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
    end)
    Close.MouseButton1Click:Connect(function() Main.Visible = false end)

    local Mobile = new("TextButton", {
        Parent = Screen, Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0, 14, 1, -62),
        BackgroundColor3 = T.Accent, Text = "🦜", Font = Enum.Font.GothamBold, TextSize = 18,
        TextColor3 = Color3.fromRGB(20, 20, 20), AutoButtonColor = false,
        Visible = UIS.TouchEnabled, ZIndex = 300,
    })
    corner(Mobile, 22); stroke(Mobile, Color3.fromRGB(255, 190, 140), 1, 0.5)
    Mobile.MouseButton1Click:Connect(function() Main.Visible = not Main.Visible end)
end

--// ===== ESP =====
local espData = {}

local function clearESPEntry(plr)
    local d = espData[plr]
    if not d then return end
    pcall(function() d.hl:Destroy() end)
    pcall(function() d.bb:Destroy() end)
    espData[plr] = nil
end

local function clearAllESP()
    for plr in pairs(espData) do clearESPEntry(plr) end
    CLEAR_TABLE(espData)
end

local function createESP(plr)
    local ch = plr.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local role = roleOf(plr) or "Police"

    local hl = new("Highlight", {
        Parent = ch, Adornee = ch, FillColor = ROLECOL[role],
        OutlineColor = Color3.fromRGB(255, 255, 255),
        FillTransparency = 1 - Config.ESP.Fill / 100, OutlineTransparency = 0.25,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    })

    local bb = new("BillboardGui", {
        Parent = root, Adornee = root, Size = UDim2.fromOffset(160, 52),
        StudsOffset = Vector3.new(0, 3, 0), AlwaysOnTop = true, MaxDistance = Config.ESP.MaxDist,
    })
    local stack = new("Frame", { Parent = bb, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 },
        { new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 1) }) })
    local roleL = new("TextLabel", {
        Parent = stack, Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = math.max(7, Config.ESP.TextSize - 3), TextColor3 = T.Dim,
        TextStrokeTransparency = 0.5, TextStrokeColor3 = Color3.new(),
        Text = role == "Prisoner" and "PRISIONERO" or role == "Criminal" and "CRIMINAL" or "POLICÍA",
    })
    local nameL = new("TextLabel", {
        Parent = stack, Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = Config.ESP.TextSize, TextColor3 = ROLECOL[role],
        TextStrokeTransparency = 0.4, TextStrokeColor3 = Color3.new(), Text = plr.Name,
    })
    local infoL = new("TextLabel", {
        Parent = stack, Size = UDim2.new(1, 0, 0, 12), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = math.max(7, Config.ESP.TextSize - 2), TextColor3 = T.Text,
        TextStrokeTransparency = 0.5, TextStrokeColor3 = Color3.new(), Text = "",
    })
    local hpBar = new("Frame", {
        Parent = stack, Size = UDim2.fromOffset(70, 3), BackgroundColor3 = Color3.fromRGB(50, 50, 50),
        BorderSizePixel = 0,
    }, { new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Good, BorderSizePixel = 0 }) })

    local d = {
        hl = hl, bb = bb, roleL = roleL, nameL = nameL, infoL = infoL,
        hpBar = hpBar, fill = hpBar:FindFirstChild("Fill"),
    }
    espData[plr] = d
    return d
end

local function visibleTo(plr)
    local cam = getCam()
    if not cam then return true end
    local root = hrpOf(plr)
    if not root then return false end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ignore = {}
    if LP.Character then ignore[#ignore + 1] = LP.Character end
    if plr.Character then ignore[#ignore + 1] = plr.Character end
    params.FilterDescendantsInstances = ignore
    return Workspace:Raycast(cam.CFrame.Position, root.Position - cam.CFrame.Position, params) == nil
end

function updateESP()
    if not Config.ESP.Enabled then clearAllESP(); return end
    local cam = getCam()
    if not cam then return end

    for _, plr in ipairs(Players:GetPlayers()) do
        local d = espData[plr]
        local ok = plr ~= LP and alive(plr)
        if ok then
            local r = roleOf(plr)
            if not r or Config.ESP.Roles[r] ~= true then ok = false end
            if ok and Config.ESP.TeamCheck and sameTeam(plr) then ok = false end
        end

        local root = ok and hrpOf(plr)
        local dist = 0
        if ok and root then
            dist = (root.Position - cam.CFrame.Position).Magnitude
            if dist > Config.ESP.MaxDist then ok = false end
        end
        if ok and Config.ESP.OnScreen and root then
            local _, on = cam:WorldToViewportPoint(root.Position)
            if not on then ok = false end
        end

        if not ok then
            if d then clearESPEntry(plr) end
        else
            if not d then d = createESP(plr) end
            if d then
                local vis = visibleTo(plr)
                if Config.ESP.VisibleOnly and not vis then
                    d.hl.Enabled = false
                    d.bb.Enabled = false
                else
                    d.hl.Enabled = true
                    d.bb.Enabled = true
                    local fade = 0
                    if Config.ESP.Fade then
                        fade = CLAMP(dist / math.max(Config.ESP.MaxDist, 1), 0, 1) * 0.28
                    end
                    d.hl.FillTransparency = math.min(1, (1 - Config.ESP.Fill / 100) + fade + (vis and 0 or 0.2))
                    d.hl.OutlineTransparency = Config.ESP.Outline and (vis and 0.25 or 0.6) or 1
                    d.bb.MaxDistance = Config.ESP.MaxDist

                    d.roleL.Visible = Config.ESP.Role
                    d.roleL.TextSize = math.max(7, Config.ESP.TextSize - 3)
                    d.nameL.Visible = Config.ESP.Names
                    d.nameL.TextSize = Config.ESP.TextSize
                    d.infoL.TextSize = math.max(7, Config.ESP.TextSize - 2)

                    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
                    local bits = {}
                    if Config.ESP.Dist then bits[#bits + 1] = math.floor(dist) .. "m" end
                    if Config.ESP.Health and hum then bits[#bits + 1] = math.floor(hum.Health) .. "hp" end
                    d.infoL.Text = table.concat(bits, " · ")
                    d.infoL.Visible = #bits > 0
                    d.hpBar.Visible = Config.ESP.Health
                    if hum then
                        local pct = CLAMP(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                        d.fill.Size = UDim2.fromScale(pct, 1)
                        d.fill.BackgroundColor3 = Color3.fromRGB(
                            math.floor(255 * (1 - pct) + 90 * pct), math.floor(90 * (1 - pct) + 210 * pct), 90)
                    end
                end
            end
        end
    end
end

--// ===== AIMBOT =====
local AimGui = new("Frame", {
    Parent = Screen, Size = UDim2.fromOffset(140, 140), Position = UDim2.new(0.5, -70, 0.5, -70),
    BackgroundTransparency = 1, Visible = false, ZIndex = 5,
})
local AimCircle = new("Frame", {
    Parent = AimGui, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
})
corner(AimCircle, 999); stroke(AimCircle, T.Accent, 1, 0.55)

local lastFire = 0

local function aimPartOf(char)
    if Config.Aim.Part == "Cabeza" then
        return char:FindFirstChild("Head")
    elseif Config.Aim.Part == "Cuerpo" then
        return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    else
        return char:FindFirstChild("Head") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
    end
end

local function aimTarget()
    local cam = getCam()
    if not cam then return nil end
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local best, bestScore = nil, math.huge

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and alive(plr) and not (Config.Aim.TeamCheck and sameTeam(plr)) then
            local char = plr.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root then
                local dist = (root.Position - cam.CFrame.Position).Magnitude
                if dist <= Config.Aim.MaxDist then
                    local part = aimPartOf(char)
                    if part then
                        local pos = part.Position
                        if Config.Aim.Pred > 0 then
                            pos = pos + root.AssemblyLinearVelocity * (dist / 200) * (Config.Aim.Pred / 100)
                        end
                        local sp, on = cam:WorldToViewportPoint(pos)
                        if on and sp.Z > 0 then
                            local score = Config.Aim.Sort == "Cerca"
                                and dist
                                or (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if score < Config.Aim.FOV / 2 or Config.Aim.Sort == "Cerca" then
                                if score < bestScore then
                                    local clear = true
                                    if Config.Aim.WallCheck then
                                        local params = RaycastParams.new()
                                        params.FilterType = Enum.RaycastFilterType.Exclude
                                        local ig = {}
                                        if LP.Character then ig[#ig + 1] = LP.Character end
                                        ig[#ig + 1] = char
                                        params.FilterDescendantsInstances = ig
                                        clear = Workspace:Raycast(cam.CFrame.Position, pos - cam.CFrame.Position, params) == nil
                                    end
                                    if clear then best, bestScore = { part = part, pos = pos }, score end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

local function doFire()
    local cam = getCam()
    if not cam then return end
    local c = cam.ViewportSize / 2
    pcall(function()
        VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 1)
        VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 1)
    end)
end

--// ===== FLY =====
local bv, bg, flyConn, flyBurst = nil, nil, nil, 0
local applySpeed

local function ensureFly()
    local char = LP.Character
    if not char then return nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    if not bv or bv.Parent ~= root then
        if bv then pcall(function() bv:Destroy() end) end
        if bg then pcall(function() bg:Destroy() end) end
        bv = new("BodyVelocity", { Parent = root, MaxForce = Vector3.new(1e5, 1e5, 1e5), Velocity = Vector3.new(0, 0, 0) })
        bg = new("BodyGyro", { Parent = root, MaxTorque = Vector3.new(4e4, 4e4, 4e4), P = 2500, D = 400, CFrame = CFrame.new() })
    end
    return bv, bg, root
end

function startFly()
    if flyConn then flyConn:Disconnect() end
    flyConn = RunService.RenderStepped:Connect(function(dt)
        if not Config.Mov.Fly then return end
        local char = LP.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end

        local seated = hum.SeatPart
        local target = seated and (seated.AssemblyRootPart or seated.Parent:FindFirstChildWhichIsA("BasePart")) or nil
        local vel, gyro, root = ensureFly()
        if not vel or not root then return end

        local cam = getCam()
        if not cam then return end
        local fwd, side, vert = 0, 0, 0
        if UIS:IsKeyDown(Enum.KeyCode.W) then fwd = fwd + 1 end
        if UIS:IsKeyDown(Enum.KeyCode.S) then fwd = fwd - 1 end
        if UIS:IsKeyDown(Enum.KeyCode.D) then side = side + 1 end
        if UIS:IsKeyDown(Enum.KeyCode.A) then side = side - 1 end
        if Config.Mov.Vert then
            if UIS:IsKeyDown(Enum.KeyCode.Space) then vert = vert + 1 end
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vert = vert - 1 end
        end

        local dir = cam.CFrame.LookVector * fwd + cam.CFrame.RightVector * side + Vector3.new(0, vert, 0)
        if dir.Magnitude < 0.05 then
            dir = Vector3.new(0, 0, 0)
        else
            dir = dir.Unit
        end

        local speed = Config.Mov.Speed
        if Config.Mov.AntiKick and speed > Config.Mov.SafeCap then
            flyBurst = flyBurst + dt
            if (flyBurst % 0.21) > 0.16 then
                speed = 0
            else
                speed = math.min(speed, Config.Mov.SafeCap) * math.min(speed / math.max(Config.Mov.SafeCap, 1), 4)
            end
        end

        local goal = dir * speed
        vel.Velocity = vel.Velocity:Lerp(goal, CLAMP((Config.Mov.Smooth / 100) * 2, 0.05, 1))
        if seated and target and target ~= root then
            vel.Parent = target
            gyro.Parent = target
        end
        gyro.CFrame = cam.CFrame * CFrame.Angles(-math.rad(90), 0, 0)
    end)
end

function stopFly()
    if flyConn then flyConn:Disconnect(); flyConn = nil end
    if bv then pcall(function() bv:Destroy() end); bv = nil end
    if bg then pcall(function() bg:Destroy() end); bg = nil end
    if applySpeed then pcall(applySpeed) end
end

--// ===== VELOCIDAD =====
local speedConn
applySpeed = function()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if Config.Mov.SpeedOn then
        if hum.WalkSpeed ~= Config.Mov.Walk then hum.WalkSpeed = Config.Mov.Walk end
        if hum.JumpPower ~= Config.Mov.Jump then hum.JumpPower = Config.Mov.Jump end
    elseif hum.WalkSpeed ~= 16 then
        hum.WalkSpeed = 16
        hum.JumpPower = 50
    end
end

local function hookChar(char)
    local hum = char:WaitForChild("Humanoid", 8)
    if not hum then return end
    if speedConn then speedConn:Disconnect() end
    speedConn = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if Config.Mov.SpeedOn and not Config.Mov.Fly and hum.WalkSpeed ~= Config.Mov.Walk then
            hum.WalkSpeed = Config.Mov.Walk
        end
    end)
    Conn[#Conn + 1] = hum.StateChanged:Connect(function(_, new)
        if Config.Mov.InfJump and (new == Enum.HumanoidStateType.Freefall or new == Enum.HumanoidStateType.Landed) then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
    applySpeed()
end

--// ===== BUCLE =====
RunService:BindToRenderStep("AraSpeed", Enum.RenderPriority.Character.Value + 1, function()
    if Config.Mov.SpeedOn and not Config.Mov.Fly then pcall(applySpeed) end
end)

RunService.RenderStepped:Connect(function()
    AimGui.Visible = Config.Aim.Enabled and Config.Aim.ShowFOV
    if not Config.Aim.Enabled then return end
    local px = Config.Aim.FOV
    AimGui.Size = UDim2.fromOffset(px, px)
    AimGui.Position = UDim2.new(0.5, -px / 2, 0.5, -px / 2)

    local holding = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) or UIS:IsKeyDown(Config.Aim.Key)
    if Config.Aim.HoldOnly and not holding then return end

    local t = aimTarget()
    local cam = getCam()
    if t and cam then
        local k = CLAMP(Config.Aim.Smooth / 100, 0.01, 1)
        if Config.Aim.Mode == "Mouse" and mousemoverel then
            local sp = cam:WorldToViewportPoint(t.pos)
            local center = cam.ViewportSize / 2
            local d = Vector2.new(sp.X, sp.Y) - center
            pcall(mousemoverel, d.X * k, d.Y * k)
        else
            cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, t.pos), k)
        end

        if Config.Aim.AutoFire then
            local now = os.clock()
            if now - lastFire >= 1 / math.max(Config.Aim.FireRate, 1) then
                lastFire = now
                doFire()
            end
        end
    end
end)

task.spawn(function()
    while Screen.Parent do
        pcall(updateESP)
        task.wait(0.14)
    end
end)

task.spawn(function()
    while Screen.Parent do
        task.wait(0.6)
        for _, f in ipairs(renders) do pcall(f) end
    end
end)

Conn[#Conn + 1] = LP:GetPropertyChangedSignal("Team"):Connect(function() pcall(updateESP) end)
Conn[#Conn + 1] = Players.PlayerRemoving:Connect(function(p) clearESPEntry(p) end)

if LP.Character then task.spawn(hookChar, LP.Character) end
Conn[#Conn + 1] = LP.CharacterAdded:Connect(function(c) task.spawn(hookChar, c) end)

local function updateHint()
    FooterHint.Text = Config.Sys.MenuKey.Name .. " · menú"
end
updateHint()

--// ===== TECLAS =====
Conn[#Conn + 1] = UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    local k = input.KeyCode
    if k == Config.Sys.MenuKey then
        Main.Visible = not Main.Visible
    elseif k == Config.Aim.Key then
        Config.Aim.Enabled = not Config.Aim.Enabled
        notify(Config.Aim.Enabled and "Aimbot activado" or "Aimbot desactivado")
    elseif k == Config.ESP.Key then
        Config.ESP.Enabled = not Config.ESP.Enabled
        notify(Config.ESP.Enabled and "ESP activado" or "ESP desactivado")
        updateESP()
    elseif k == Config.Mov.FlyKey then
        Config.Mov.Fly = not Config.Mov.Fly
        if Config.Mov.Fly then startFly() else stopFly() end
        notify(Config.Mov.Fly and "Fly activado" or "Fly desactivado")
    elseif k == Config.Mov.SpeedKey then
        Config.Mov.SpeedOn = not Config.Mov.SpeedOn
        applySpeed()
        notify(Config.Mov.SpeedOn and "Velocidad activada" or "Velocidad desactivada")
    end
end)

--// ===== RESET =====
function resetConfig()
    local d = defaults()
    for k, v in pairs(d) do
        if type(v) == "table" then
            for k2, v2 in pairs(v) do Config[k][k2] = v2 end
        else
            Config[k] = v
        end
    end
end

--// ===== UNLOAD =====
function Unload()
    pcall(function() RunService:UnbindFromRenderStep("AraSpeed") end)
    pcall(stopFly)
    pcall(clearAllESP)
    pcall(function()
        local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 16; hum.JumpPower = 50 end
    end)
    if speedConn then pcall(function() speedConn:Disconnect() end) end
    for _, c in ipairs(Conn) do pcall(function() c:Disconnect() end) end
    CLEAR_TABLE(Conn)
    pcall(function() Screen:Destroy() end)
    if getgenv then getgenv().AraHub = nil end
end
if getgenv then getgenv().AraHub = { Unload = Unload } end

--// ===== SECUENCIA DE CARGA =====
task.spawn(function()
    local steps = {
        { "Iniciando servicios", 12, 0.30 },
        { "Construyendo interfaz", 38, 0.36 },
        { "Cargando módulos", 66, 0.34 },
        { "Enlazando eventos", 88, 0.30 },
        { "Listo", 100, 0.26 },
    }
    for _, s in ipairs(steps) do
        setStep(s[1], s[2])
        task.wait(s[3])
    end

    LCredit.Text = "Bienvenido"
    task.wait(0.12)

    Main.Visible = true
    pcall(function()
        TweenService:Create(Loading, TweenInfo.new(0.34, Enum.EasingStyle.Quad), { GroupTransparency = 1 }):Play()
        TweenService:Create(LScale, TweenInfo.new(0.34, Enum.EasingStyle.Quad), { Scale = 1.04 }):Play()
    end)
    task.wait(0.36)
    Loading:Destroy()

    switchTab("AIM")
    notify("🦜 Ara Hub " .. VERSION .. " cargado")
end)