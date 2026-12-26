--// Crimson Zone - Blood Zone menu
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer
local Mouse = LP:GetMouse()

local MENU_NAME = "CRIMSON ZONE  //  Blood Zone"
local TOGGLE_KEYS = {
    [Enum.KeyCode.Insert] = true,
    [Enum.KeyCode.RightShift] = true,
}
local genv = (getgenv and getgenv()) or _G

local function getParent()
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok2 and cg then return cg end
    return LP:WaitForChild("PlayerGui")
end
local parent = getParent()
if parent:FindFirstChild("CrimsonMenu") then parent.CrimsonMenu:Destroy() end
if parent:FindFirstChild("CrimsonHUD") then parent.CrimsonHUD:Destroy() end
if _G.__CrimsonCleanup then pcall(_G.__CrimsonCleanup) end

local function cam() return workspace.CurrentCamera end
local function myHum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function myRoot()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

--// Theme
local C = {
    BG = Color3.fromRGB(13, 9, 11), SIDE = Color3.fromRGB(22, 14, 17),
    PANEL = Color3.fromRGB(33, 21, 25), HOVER = Color3.fromRGB(52, 30, 36),
    ACCENT = Color3.fromRGB(226, 38, 62), TEXT = Color3.fromRGB(246, 238, 238),
    MUTED = Color3.fromRGB(176, 142, 148), OFF = Color3.fromRGB(72, 44, 52),
    GREEN = Color3.fromRGB(96, 224, 132), RED = Color3.fromRGB(255, 92, 92),
}
local TI = TweenInfo.new(0.15, Enum.EasingStyle.Quad)
local function tween(o, props) TweenService:Create(o, TI, props):Play() end

local function new(class, props, par)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = par
    return o
end
local function round(o, r) new("UICorner", {CornerRadius = UDim.new(0, math.floor((r or 6) / 2))}, o) return o end

local function makeDraggable(handle, target)
    local dragging, startPos, startInput
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startPos, startInput = true, target.Position, i.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startInput
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

--// Registries
local features, featureOrder = {}, {}
local sliders = {}
local function registerFeature(name, toggleFn, getFn, setFn)
    if not features[name] then table.insert(featureOrder, name) end
    features[name] = {Toggle = toggleFn, Get = getFn, Set = setFn}
end
local waitingForKey = false

--// Overlay: HUD + on-screen toasts (visible even when the menu is hidden)
local overlay = new("ScreenGui", {
    Name = "CrimsonHUD", ResetOnSpawn = false, DisplayOrder = 999998,
    IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, parent)

local toastBox = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70),
    Size = UDim2.fromOffset(260, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
}, overlay)
new("UIListLayout", {
    Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder,
}, toastBox)

local toastN = 0
local function notify(text, kind)
    local color = (kind == "on" and C.GREEN) or (kind == "off" and C.RED) or C.ACCENT
    toastN += 1
    local t = new("Frame", {
        Size = UDim2.fromOffset(250, 26), BackgroundColor3 = C.BG, BackgroundTransparency = 1,
        BorderSizePixel = 0, LayoutOrder = toastN,
    }, toastBox)
    round(t, 6)
    local stripe = new("Frame", {
        Size = UDim2.new(0, 3, 1, -8), Position = UDim2.fromOffset(5, 4), BackgroundColor3 = color,
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, t)
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1,
        Text = text, TextColor3 = C.TEXT, TextTransparency = 1, Font = Enum.Font.Ubuntu, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, t)
    tween(t, {BackgroundTransparency = 0.15})
    tween(stripe, {BackgroundTransparency = 0})
    tween(lbl, {TextTransparency = 0})

    local frames = {}
    for _, c in ipairs(toastBox:GetChildren()) do
        if c:IsA("Frame") then table.insert(frames, c) end
    end
    if #frames > 4 then
        table.sort(frames, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
        frames[1]:Destroy()
    end

    task.delay(2, function()
        if t and t.Parent then
            tween(t, {BackgroundTransparency = 1})
            tween(stripe, {BackgroundTransparency = 1})
            tween(lbl, {TextTransparency = 1})
            task.delay(0.25, function() if t then t:Destroy() end end)
        end
    end)
end

-- HUD (draggable, shows toggle states)
local hudOnlyEnabled = false
local hud = new("Frame", {
    Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(160, 0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = C.BG, BackgroundTransparency = 0.45, BorderSizePixel = 0,
}, overlay)
round(hud, 8)
new("UIListLayout", {Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder}, hud)
new("UIPadding", {
    PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
    PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
}, hud)
local hudHeader = new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "ACTIVE", TextColor3 = C.MUTED,
    Font = Enum.Font.GothamBlack, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0,
}, hud)
makeDraggable(hudHeader, hud)

local hudRows, hudCount = {}, 0
local function hudAdd(name)
    hudCount += 1
    local row = new("Frame", {Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, LayoutOrder = hudCount}, hud)
    local nameLbl = new("TextLabel", {
        Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1, Text = name, TextColor3 = C.MUTED,
        Font = Enum.Font.Ubuntu, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)
    local stLbl = new("TextLabel", {
        Size = UDim2.fromOffset(28, 15), Position = UDim2.new(1, -28, 0, 0), BackgroundTransparency = 1,
        Text = "OFF", TextColor3 = C.RED, Font = Enum.Font.GothamBlack, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    hudRows[name] = {row = row, name = nameLbl, state = stLbl, on = false}
    row.Visible = not hudOnlyEnabled
end
local function hudSet(name, on)
    local r = hudRows[name]
    if not r then return end
    r.on = on
    r.state.Text = on and "ON" or "OFF"
    r.state.TextColor3 = on and C.GREEN or C.RED
    r.name.TextColor3 = on and C.TEXT or C.MUTED
    r.row.Visible = on or not hudOnlyEnabled
end
local function hudRefresh()
    for _, r in pairs(hudRows) do r.row.Visible = r.on or not hudOnlyEnabled end
end

--// Window
local WIN_W, WIN_H = 620, 440
local gui = new("ScreenGui", {
    Name = "CrimsonMenu", ResetOnSpawn = false, DisplayOrder = 999999,
    IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, parent)
registerFeature("Show / hide menu", function() gui.Enabled = not gui.Enabled end, function() return gui.Enabled end)

local main = new("Frame", {
    Size = UDim2.fromOffset(WIN_W, WIN_H), Position = UDim2.new(0.5, -WIN_W/2, 0.5, -WIN_H/2),
    BackgroundColor3 = C.BG, BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
round(main, 10)
new("UIStroke", {Color = C.ACCENT, Thickness = 1, Transparency = 0.6}, main)

local titleBar = new("Frame", {Size = UDim2.new(1,0,0,34), BackgroundColor3 = C.SIDE, BorderSizePixel = 0}, main)
round(titleBar, 10)
new("Frame", {Size = UDim2.new(1,0,0,10), Position = UDim2.new(0,0,1,-10), BackgroundColor3 = C.SIDE, BorderSizePixel = 0}, titleBar)
new("Frame", {Size = UDim2.new(1,0,0,2), Position = UDim2.new(0,0,1,-2), BackgroundColor3 = C.ACCENT, BorderSizePixel = 0}, titleBar)
new("TextLabel", {
    Size = UDim2.new(1,-100,1,0), Position = UDim2.fromOffset(14,0), BackgroundTransparency = 1,
    Text = MENU_NAME, TextColor3 = C.TEXT, Font = Enum.Font.GothamBlack, TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local function titleButton(text, x)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(24,24), Position = UDim2.new(1,x,0,5), BackgroundColor3 = C.PANEL,
        Text = text, TextColor3 = C.TEXT, Font = Enum.Font.GothamBlack, TextSize = 14, AutoButtonColor = false,
    }, titleBar)
    round(b, 6)
    b.MouseEnter:Connect(function() tween(b, {BackgroundColor3 = C.HOVER}) end)
    b.MouseLeave:Connect(function() tween(b, {BackgroundColor3 = C.PANEL}) end)
    return b
end
local closeBtn = titleButton("x", -32)
local minBtn = titleButton("-", -62)

local body = new("Frame", {Size = UDim2.new(1,0,1,-34), Position = UDim2.fromOffset(0,34), BackgroundTransparency = 1}, main)

local sidebar = new("ScrollingFrame", {
    Size = UDim2.new(1,0,0,34), BackgroundColor3 = C.SIDE, BorderSizePixel = 0,
    ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
    ScrollingDirection = Enum.ScrollingDirection.X,
}, body)
new("UIListLayout", {Padding = UDim.new(0,2), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder}, sidebar)
new("UIPadding", {PaddingTop = UDim.new(0,3), PaddingLeft = UDim.new(0,6), PaddingRight = UDim.new(0,6)}, sidebar)

local pageHolder = new("Frame", {
    Size = UDim2.new(1,-16,1,-62), Position = UDim2.fromOffset(8,42), BackgroundTransparency = 1,
}, body)

new("TextLabel", {
    Size = UDim2.new(1,-16,0,16), Position = UDim2.new(0,8,1,-19), BackgroundTransparency = 1,
    Text = "Insert / RShift: hide   |   Blood Zone", TextColor3 = C.MUTED, Font = Enum.Font.Ubuntu, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, body)

makeDraggable(titleBar, main)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    tween(main, {Size = minimized and UDim2.fromOffset(WIN_W, 34) or UDim2.fromOffset(WIN_W, WIN_H)})
    minBtn.Text = minimized and "+" or "-"
end)
UIS.InputBegan:Connect(function(i, gp)
    if gp or waitingForKey then return end
    if TOGGLE_KEYS[i.KeyCode] then gui.Enabled = not gui.Enabled end
end)

--// Tabs
local content
local tabs = {}
local order = 0
local function nextOrder() order += 1 return order end

local function selectTab(name)
    for n, t in pairs(tabs) do
        local on = (n == name)
        t.page.Visible = on
        t.bar.Visible = on
        tween(t.btn, {BackgroundColor3 = on and C.PANEL or C.SIDE, TextColor3 = on and C.TEXT or C.MUTED})
    end
end

local function newTab(name)
    local btn = new("TextButton", {
        Size = UDim2.new(0,0,1,-4), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.SIDE,
        Text = name, TextColor3 = C.MUTED, Font = Enum.Font.Ubuntu, TextSize = 13,
        AutoButtonColor = false, LayoutOrder = nextOrder(), BorderSizePixel = 0,
    }, sidebar)
    round(btn, 6)
    new("UIPadding", {PaddingLeft = UDim.new(0,12), PaddingRight = UDim.new(0,12)}, btn)
    local bar = new("Frame", {
        Size = UDim2.new(1,0,0,2), Position = UDim2.new(0,0,1,-2), BackgroundColor3 = C.ACCENT,
        BorderSizePixel = 0, Visible = false,
    }, btn)
    local page = new("ScrollingFrame", {
        Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.ACCENT, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
    }, pageHolder)
    new("UIListLayout", {Padding = UDim.new(0,5), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    new("UIPadding", {PaddingRight = UDim.new(0,6), PaddingBottom = UDim.new(0,8)}, page)
    tabs[name] = {btn = btn, bar = bar, page = page}
    btn.MouseButton1Click:Connect(function() selectTab(name) end)
    content = page
    return page
end

--// Components
local function section(text)
    return new("TextLabel", {
        Size = UDim2.new(1,0,0,20), BackgroundTransparency = 1, Text = string.upper(text),
        TextColor3 = C.ACCENT, Font = Enum.Font.GothamBlack, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(),
    }, content)
end

local function note(text, height)
    return new("TextLabel", {
        Size = UDim2.new(1,0,0,height or 30), BackgroundTransparency = 1, Text = text, TextWrapped = true,
        TextColor3 = C.MUTED, Font = Enum.Font.Ubuntu, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = nextOrder(),
    }, content)
end

local function button(text, cb)
    local b = new("TextButton", {
        Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.PANEL, Text = text, TextColor3 = C.TEXT,
        Font = Enum.Font.Ubuntu, TextSize = 12, AutoButtonColor = false,
        LayoutOrder = nextOrder(), BorderSizePixel = 0,
    }, content)
    round(b)
    b.MouseEnter:Connect(function() tween(b, {BackgroundColor3 = C.HOVER}) end)
    b.MouseLeave:Connect(function() tween(b, {BackgroundColor3 = C.PANEL}) end)
    b.MouseButton1Click:Connect(function() cb(b) end)
    return b
end

local function textInput(placeholder, default)
    local t = new("TextBox", {
        Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.PANEL, Text = default or "",
        PlaceholderText = placeholder, PlaceholderColor3 = C.MUTED, TextColor3 = C.TEXT,
        Font = Enum.Font.Ubuntu, TextSize = 12, ClearTextOnFocus = false,
        LayoutOrder = nextOrder(), BorderSizePixel = 0,
    }, content)
    round(t)
    return t
end

local function toggle(text, cb, opts)
    local noHud = opts and opts.noHud
    local row = new("Frame", {Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.PANEL, LayoutOrder = nextOrder(), BorderSizePixel = 0}, content)
    round(row)
    new("TextLabel", {
        Size = UDim2.new(1,-60,1,0), Position = UDim2.fromOffset(10,0), BackgroundTransparency = 1,
        Text = text, TextColor3 = C.TEXT, Font = Enum.Font.Ubuntu, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local sw = new("Frame", {Size = UDim2.fromOffset(18,18), Position = UDim2.new(1,-30,0.5,-9), BackgroundColor3 = C.OFF, BorderSizePixel = 0}, row)
    round(sw, 4)
    local knob = new("Frame", {Size = UDim2.fromOffset(8,8), Position = UDim2.fromOffset(5,5), BackgroundColor3 = C.TEXT, BackgroundTransparency = 1, BorderSizePixel = 0}, sw)
    round(knob, 2)
    local hit = new("TextButton", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = ""}, row)

    local state = false
    local obj = {}
    function obj.Set(s, silent)
        state = s and true or false
        tween(sw, {BackgroundColor3 = state and C.ACCENT or C.OFF})
        tween(knob, {BackgroundTransparency = state and 0 or 1})
        if not noHud then hudSet(text, state) end
        if not silent then cb(state) end
    end
    function obj.Get() return state end
    function obj.Toggle() obj.Set(not state) end
    hit.MouseButton1Click:Connect(obj.Toggle)
    if not noHud then hudAdd(text) end
    registerFeature(text, obj.Toggle, obj.Get, obj.Set)
    return obj
end

local function slider(text, min, max, default, step, cb)
    local row = new("Frame", {Size = UDim2.new(1,0,0,44), BackgroundColor3 = C.PANEL, LayoutOrder = nextOrder(), BorderSizePixel = 0}, content)
    round(row)
    new("TextLabel", {
        Size = UDim2.new(1,-70,0,20), Position = UDim2.fromOffset(10,4), BackgroundTransparency = 1,
        Text = text, TextColor3 = C.TEXT, Font = Enum.Font.Ubuntu, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local valLbl = new("TextLabel", {
        Size = UDim2.fromOffset(60,20), Position = UDim2.new(1,-70,0,4), BackgroundTransparency = 1,
        TextColor3 = C.MUTED, Font = Enum.Font.Ubuntu, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    local bar = new("Frame", {Size = UDim2.new(1,-20,0,6), Position = UDim2.new(0,10,1,-14), BackgroundColor3 = C.OFF, BorderSizePixel = 0}, row)
    round(bar, 3)
    local fill = new("Frame", {Size = UDim2.fromScale(0,1), BackgroundColor3 = C.ACCENT, BorderSizePixel = 0}, bar)
    round(fill, 3)
    local hit = new("TextButton", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = ""}, row)

    local value = default
    local function fmt(v) return step < 1 and string.format("%.3f", v) or tostring(math.floor(v + 0.5)) end
    local function setValue(v, silent)
        v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
        value = v
        fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
        valLbl.Text = fmt(v)
        if not silent then cb(v) end
    end
    setValue(default, true)
    sliders[text] = {Get = function() return value end, Set = function(v) setValue(v) end}

    local dragging = false
    local function fromX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        setValue(min + (max - min) * rel)
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            fromX(i.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            fromX(i.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local function buildDropdown(prompt)
    local btn = new("TextButton", {
        Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.PANEL, Text = "  " .. prompt, TextColor3 = C.TEXT,
        Font = Enum.Font.Ubuntu, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false, LayoutOrder = nextOrder(), BorderSizePixel = 0,
    }, content)
    round(btn)
    local arrow = new("TextLabel", {
        Size = UDim2.fromOffset(24,30), Position = UDim2.new(1,-26,0,0), BackgroundTransparency = 1,
        Text = "v", TextColor3 = C.MUTED, Font = Enum.Font.GothamBlack, TextSize = 12,
    }, btn)
    btn.MouseEnter:Connect(function() tween(btn, {BackgroundColor3 = C.HOVER}) end)
    btn.MouseLeave:Connect(function() tween(btn, {BackgroundColor3 = C.PANEL}) end)

    local list = new("ScrollingFrame", {
        Size = UDim2.new(1,0,0,110), BackgroundColor3 = C.SIDE, BorderSizePixel = 0, Visible = false,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.ACCENT, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(),
    }, content)
    round(list)
    new("UIListLayout", {Padding = UDim.new(0,2)}, list)
    new("UIPadding", {PaddingTop = UDim.new(0,3), PaddingLeft = UDim.new(0,3), PaddingRight = UDim.new(0,3), PaddingBottom = UDim.new(0,3)}, list)

    local api = {}
    function api.setText(t) btn.Text = "  " .. (t or prompt) end
    function api.clear()
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("TextButton") or c.Name == "Empty" then c:Destroy() end
        end
    end
    function api.addItem(text, onClick)
        local b = new("TextButton", {
            Size = UDim2.new(1,-4,0,24), BackgroundColor3 = C.PANEL, BorderSizePixel = 0, AutoButtonColor = false,
            Text = "  " .. text, TextColor3 = C.TEXT, Font = Enum.Font.Ubuntu, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, list)
        round(b, 4)
        b.MouseEnter:Connect(function() tween(b, {BackgroundColor3 = C.HOVER}) end)
        b.MouseLeave:Connect(function() tween(b, {BackgroundColor3 = C.PANEL}) end)
        b.MouseButton1Click:Connect(function()
            list.Visible = false
            arrow.Text = "v"
            onClick()
        end)
    end
    function api.empty(text)
        new("TextLabel", {
            Name = "Empty", Size = UDim2.new(1,0,0,24), BackgroundTransparency = 1, Text = text,
            TextColor3 = C.MUTED, Font = Enum.Font.Ubuntu, TextSize = 11,
        }, list)
    end
    api._btn, api._list, api._arrow = btn, list, arrow
    return api
end

local dropdowns = {}
local function playerDropdown(prompt, filter, onPick)
    local api = buildDropdown(prompt)
    function api.refresh()
        api.clear()
        local count = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and filter(p) then
                count += 1
                api.addItem(p.DisplayName .. "  (@" .. p.Name .. ")", function() onPick(p, api) end)
            end
        end
        if count == 0 then api.empty("No players") end
    end
    api._btn.MouseButton1Click:Connect(function()
        api._list.Visible = not api._list.Visible
        api._arrow.Text = api._list.Visible and "^" or "v"
    end)
    table.insert(dropdowns, api)
    return api
end

local function listDropdown(prompt, getItems, onPick)
    local api = buildDropdown(prompt)
    function api.refresh()
        api.clear()
        local items = getItems()
        if #items == 0 then api.empty("Nothing here") end
        for _, name in ipairs(items) do
            api.addItem(name, function() onPick(name, api) end)
        end
    end
    api._btn.MouseButton1Click:Connect(function()
        api._list.Visible = not api._list.Visible
        api._arrow.Text = api._list.Visible and "^" or "v"
        if api._list.Visible then api.refresh() end
    end)
    return api
end

local function refreshDropdowns()
    for _, d in ipairs(dropdowns) do d.refresh() end
end

--// Shared state
local allies = {}
local BZ = {
    RageFOV = 400, RageDelay = 0.08, SkipDead = true, SkipProt = true,
    FastMult = 3, HitSize = 8, HitTrans = 0.6, HitPart = "HumanoidRootPart",
    MinSpeed = 16, ProxRange = 60, FOVVal = 70, FullRate = 12,
}
local selected, specCharConn
local bringTarget

local function stopSpectate()
    if specCharConn then specCharConn:Disconnect() specCharConn = nil end
    local h = myHum()
    if h then cam().CameraSubject = h end
end
local function applySpectate(plr)
    local ch = plr.Character
    local h = ch and ch:FindFirstChildOfClass("Humanoid")
    if h then cam().CameraSubject = h end
end

--// TAB: PLAYERS
newTab("Players")
section("Spectate")
local specDrop = playerDropdown("Select player to spectate",
    function() return true end,
    function(p, api)
        stopSpectate()
        selected = p
        api.setText("Spectating: " .. p.DisplayName)
        applySpectate(p)
        specCharConn = p.CharacterAdded:Connect(function()
            task.wait(0.3)
            if selected == p then applySpectate(p) end
        end)
    end)

local function doStopSpectating()
    selected = nil
    stopSpectate()
    specDrop.setText("Select player to spectate")
end
button("Stop spectating", doStopSpectating)
registerFeature("Stop spectating", doStopSpectating)

local function doTpToSpectated()
    local plr = selected
    if not plr then return notify("Spectate someone first") end
    local theirRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    local myR = myRoot()
    if not (theirRoot and myR) then return notify("Player has no character") end
    myR.CFrame = theirRoot.CFrame * CFrame.new(0, 0, 3)
    doStopSpectating()
    notify("Teleported")
end
button("Teleport to spectated player", doTpToSpectated)
registerFeature("Teleport to spectated player", doTpToSpectated)

LP.CharacterAdded:Connect(function()
    if selected then task.wait(0.3) applySpectate(selected) end
end)

section("Bring player")
local bringDrop = playerDropdown("Select player to bring",
    function() return true end,
    function(p, api)
        bringTarget = p
        api.setText("Bring: " .. p.DisplayName)
    end)

local bringing = false
button("Attempt to bring", function()
    local plr = bringTarget
    if not plr then return notify("Select a player first") end
    if bringing then return end
    bringing = true
    local t0 = os.clock()
    local conn
    conn = RunService.Heartbeat:Connect(function()
        local theirRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        local myR = myRoot()
        if not theirRoot or not myR or os.clock() - t0 > 1.5 then
            conn:Disconnect()
            bringing = false
            return
        end
        pcall(function()
            theirRoot.AssemblyLinearVelocity = Vector3.zero
            theirRoot.CFrame = myR.CFrame * CFrame.new(0, 0, -4)
        end)
    end)
end)
note("Often only moves them on your screen; the server usually ignores it.", 28)

section("Allies")
playerDropdown("Add ally",
    function(p) return not allies[p.UserId] end,
    function(p) allies[p.UserId] = true refreshDropdowns() notify("Added " .. p.DisplayName) end)
playerDropdown("Remove ally",
    function(p) return allies[p.UserId] end,
    function(p) allies[p.UserId] = nil refreshDropdowns() notify("Removed " .. p.DisplayName) end)

Players.PlayerAdded:Connect(function() task.defer(refreshDropdowns) end)
Players.PlayerRemoving:Connect(function(p)
    if p == selected then doStopSpectating() end
    if p == bringTarget then
        bringTarget = nil
        bringDrop.setText("Select player to bring")
    end
    task.defer(refreshDropdowns)
end)
refreshDropdowns()

--// TAB: BLOOD ZONE
newTab("Blood Zone")

section("Rage")
toggle("Rage fire (auto shoot)", function(on) BZ.Rage = on end)
slider("Rage FOV", 50, 1500, BZ.RageFOV, 10, function(v) BZ.RageFOV = v end)
slider("Rage shot delay (s)", 0.03, 0.5, BZ.RageDelay, 0.01, function(v) BZ.RageDelay = v end)
toggle("Hold trigger (automatic guns)", function(on) BZ.RageHold = on end)
toggle("Snap camera to target", function(on) BZ.RageSnap = on end)
toggle("Wallbang (shoot through walls)", function(on) BZ.Wallbang = on end)
note("Wallbang works with Silent aim or Rage fire (it needs hookmetamethod). Shots aimed at a target skip any walls in between. Turn Wall check OFF in the Combat tab, or targets behind walls get ignored. If the server checks line of sight, hits behind walls may still do no damage.", 70)
note("Aims at the enemy closest to your crosshair inside the Rage FOV and fires your equipped gun by itself, using the Combat tab's target part, wall check and prediction. Shots are redirected with the same hook as Silent aim, so it needs hookmetamethod; 'Snap camera' is the fallback.", 56)

section("Targeting")
toggle("Skip dead targets", function(on) BZ.SkipDead = on end).Set(true)
toggle("Skip spawn-protected targets", function(on) BZ.SkipProt = on end).Set(true)
toggle("Prefer low-health targets", function(on) BZ.PreferLow = on end)
note("These apply to aimlock, silent aim, triggerbot and Rage. Dead players are detected with the Humanoid's Dead attribute; spawn protection with a ForceField.", 44)

section("Gun mods (experimental)")
toggle("No spread", function(on) BZ.NoSpread = on if BZ.applyGuns then BZ.applyGuns() end end)
toggle("No recoil", function(on) BZ.NoRecoil = on if BZ.applyGuns then BZ.applyGuns() end end)
toggle("Fast fire", function(on) BZ.FastFire = on if BZ.applyGuns then BZ.applyGuns() end end)
slider("Fast fire multiplier", 1, 10, BZ.FastMult, 0.5, function(v) BZ.FastMult = v if BZ.applyGuns then BZ.applyGuns() end end)
toggle("Full auto (hold LMB)", function(on) BZ.FullAuto = on if BZ.applyGuns then BZ.applyGuns() end end)
slider("Full auto rate (shots/s)", 2, 30, BZ.FullRate, 1, function(v) BZ.FullRate = v end)
button("Full auto method: tool activate", function(b)
    BZ.FullClick = not BZ.FullClick
    b.Text = "Full auto method: " .. (BZ.FullClick and "mouse click" or "tool activate")
end)
toggle("Instant reload", function(on) BZ.InstantReload = on if BZ.applyGuns then BZ.applyGuns() end end)
toggle("Long bullet range", function(on) BZ.LongRange = on if BZ.applyGuns then BZ.applyGuns() end end)
button("Scan weapons (copy report)", function() if BZ.scan then BZ.scan() end end)
note("Full auto: hold left mouse and your equipped gun is fired repeatedly at the chosen rate, so semi-auto guns act like automatic ones. It also flips automatic / semi-auto flags in weapon tables if it finds any. If shots don't register, try the 'mouse click' method or lower the rate; the server may cap fire rate.", 70)
note("Looks for weapon config tables in memory (needs getgc) and weapon tool attributes, then edits keys whose names contain spread, recoil, cooldown / fire rate, reload or range. Blood Zone's real key names aren't public, so use the scan button to check what was found. If the server validates shots, some mods will do nothing.", 84)

section("Hitbox expander")
toggle("Hitbox expander", function(on) BZ.Hitbox = on if not on and BZ.hitRestore then BZ.hitRestore() end end)
slider("Hitbox size", 2, 30, BZ.HitSize, 1, function(v) BZ.HitSize = v end)
slider("Hitbox transparency", 0, 1, BZ.HitTrans, 0.05, function(v) BZ.HitTrans = v end)
button("Hitbox part: Body", function(b)
    if BZ.hitRestore then BZ.hitRestore() end
    BZ.HitPart = (BZ.HitPart == "HumanoidRootPart") and "Head" or "HumanoidRootPart"
    b.Text = "Hitbox part: " .. (BZ.HitPart == "Head" and "Head" or "Body")
end)
note("Enlarges other players' hitbox part on your screen so shots connect more easily. It only helps if the game checks hits from your side.", 44)

section("Movement mods")
toggle("No slow", function(on) BZ.NoSlow = on end)
slider("Minimum walk speed", 8, 40, BZ.MinSpeed, 1, function(v) BZ.MinSpeed = v end)
toggle("Infinite stamina", function(on) BZ.Stamina = on end)
note("No slow keeps your walk speed from dropping below the slider. Infinite stamina refills any stamina value or attribute on your player or character.", 44)

section("Survival")
local adConn, adAway, adChar, adHome, adSafe, adPlat = nil, false, nil, nil, nil, nil
local adThreshold, adHeight = 35, 1500

local function adReturn(goHome)
    if adPlat then adPlat:Destroy() adPlat = nil end
    local wasAway = adAway
    adAway = false
    if wasAway and goHome and adHome and adChar and adChar.Parent and LP.Character == adChar then
        adChar:PivotTo(adHome)
        local r = adChar:FindFirstChild("HumanoidRootPart")
        if r then r.AssemblyLinearVelocity = Vector3.zero end
    end
end

toggle("Low-HP retreat", function(on)
    if adConn then adConn:Disconnect() adConn = nil end
    adReturn(true)
    if not on then return end
    adConn = RunService.Heartbeat:Connect(function()
        local ch, hum, root = LP.Character, myHum(), myRoot()
        if not ch or not hum or not root then
            adAway = false
            if adPlat then adPlat:Destroy() adPlat = nil end
            return
        end
        if adAway and adChar ~= ch then
            adReturn(false)
            return
        end
        if hum.Health <= 0 then return end

        local pct = hum.Health / math.max(hum.MaxHealth, 1) * 100
        if not adAway then
            if pct < adThreshold then
                adChar = ch
                adHome = ch:GetPivot()
                local base = adHome.Position
                adSafe = CFrame.new(base.X, base.Y + adHeight, base.Z)
                adPlat = Instance.new("Part")
                adPlat.Name = "ScoobisSafePlatform"
                adPlat.Anchored = true
                adPlat.CanCollide = true
                adPlat.Transparency = 0.6
                adPlat.Size = Vector3.new(80, 2, 80)
                adPlat.CFrame = CFrame.new(adSafe.Position - Vector3.new(0, 3.5, 0))
                adPlat.Parent = workspace
                ch:PivotTo(adSafe)
                root.AssemblyLinearVelocity = Vector3.zero
                adAway = true
                notify("Retreat: moved away", "on")
            end
        else
            if pct > adThreshold then
                adReturn(true)
                notify("Retreat: back", "off")
            else
                local off = root.Position - adSafe.Position
                if off.Y < -6 or Vector3.new(off.X, 0, off.Z).Magnitude > 30 then
                    ch:PivotTo(adSafe)
                    root.AssemblyLinearVelocity = Vector3.zero
                end
            end
        end
    end)
end)
slider("Retreat health %", 5, 90, adThreshold, 1, function(v) adThreshold = v end)
slider("Retreat height (studs)", 200, 5000, adHeight, 100, function(v) adHeight = v end)
note("When your health drops below the set percentage, you're teleported straight up above the map onto a platform only you can see, and held there until your health is back above it. Then you return to where you were.", 80)


section("Alerts")
toggle("Proximity alert", function(on) BZ.Prox = on end)
slider("Alert range (studs)", 20, 200, BZ.ProxRange, 5, function(v) BZ.ProxRange = v end)
local nearLbl = note("Nearest enemy: -", 18)
BZ.nearLbl = nearLbl

section("Session")
local sessLbl = note("Session: starting...", 60)
local sessStart, sessBase, sessDeaths = os.clock(), {}, 0
local function lsValues()
    local out = {}
    local ls = LP:FindFirstChild("leaderstats")
    if ls then
        for _, v in ipairs(ls:GetChildren()) do
            if v:IsA("ValueBase") and type(v.Value) == "number" then out[v.Name] = v.Value end
        end
    end
    return out
end
local function resetSession()
    sessStart, sessBase, sessDeaths = os.clock(), lsValues(), 0
end
resetSession()
local function hookDeath(ch)
    local h = ch:WaitForChild("Humanoid", 5)
    if h then h.Died:Connect(function() sessDeaths += 1 end) end
end
if LP.Character then task.spawn(hookDeath, LP.Character) end
LP.CharacterAdded:Connect(function(ch) task.spawn(hookDeath, ch) end)
task.spawn(function()
    while gui.Parent do
        local cur = lsValues()
        local parts, rates = {}, {}
        local mins = math.max((os.clock() - sessStart) / 60, 0.01)
        for name, v in pairs(cur) do
            local d = v - (sessBase[name] or v)
            table.insert(parts, string.format("%s %+d", name, math.floor(d)))
            local ln = name:lower()
            if (ln:find("bux") or ln:find("blood") or ln:find("cash") or ln:find("money")) and mins > 0.2 then
                table.insert(rates, string.format("%s/hr %d", name, math.floor(d / mins * 60)))
            end
        end
        table.sort(parts)
        sessLbl.Text = string.format("%s\n%s\nDeaths %d  |  %.0f min",
            #parts > 0 and table.concat(parts, "  |  ") or "No leaderstats found",
            #rates > 0 and table.concat(rates, "  |  ") or "-", sessDeaths, mins)
        task.wait(1)
    end
end)
button("Reset session", resetSession)

section("Visual mods")
local Lighting = game:GetService("Lighting")
local lightOrig
local fbConn
toggle("Fullbright", function(on)
    if fbConn then fbConn:Disconnect() fbConn = nil end
    if on then
        lightOrig = lightOrig or {
            Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
            GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
        }
        fbConn = RunService.Heartbeat:Connect(function()
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.FogEnd = 1e6
            Lighting.GlobalShadows = false
            Lighting.Ambient = Color3.fromRGB(190, 190, 190)
            Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
        end)
    elseif lightOrig then
        for k, v in pairs(lightOrig) do pcall(function() Lighting[k] = v end) end
        lightOrig = nil
    end
end)

local fxConn
local fxOrig = {}
local FX = {BlurEffect = true, ColorCorrectionEffect = true, BloomEffect = true, SunRaysEffect = true, DepthOfFieldEffect = true}
toggle("Remove screen effects", function(on)
    if fxConn then fxConn:Disconnect() fxConn = nil end
    if on then
        local last = 0
        fxConn = RunService.Heartbeat:Connect(function()
            if os.clock() - last < 0.5 then return end
            last = os.clock()
            for _, holder in ipairs({Lighting, workspace.CurrentCamera}) do
                if holder then
                    for _, e in ipairs(holder:GetChildren()) do
                        if FX[e.ClassName] and e.Enabled then
                            if fxOrig[e] == nil then fxOrig[e] = true end
                            e.Enabled = false
                        end
                    end
                end
            end
        end)
    else
        for e in pairs(fxOrig) do pcall(function() e.Enabled = true end) end
        fxOrig = {}
    end
end)

local fovConn
toggle("Custom FOV", function(on)
    if fovConn then fovConn:Disconnect() fovConn = nil end
    if on then
        fovConn = RunService.RenderStepped:Connect(function()
            local c = cam()
            if c then c.FieldOfView = BZ.FOVVal end
        end)
    end
end)
slider("Field of view", 40, 120, BZ.FOVVal, 1, function(v) BZ.FOVVal = v end)

local fpsOrig
toggle("FPS boost", function(on)
    if on then
        fpsOrig = {quality = nil, shadows = Lighting.GlobalShadows, emitters = {}}
        pcall(function()
            fpsOrig.quality = settings().Rendering.QualityLevel
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        Lighting.GlobalShadows = false
        for _, d in ipairs(workspace:GetDescendants()) do
            if (d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")) and d.Enabled then
                d.Enabled = false
                table.insert(fpsOrig.emitters, d)
            end
        end
    elseif fpsOrig then
        pcall(function() if fpsOrig.quality then settings().Rendering.QualityLevel = fpsOrig.quality end end)
        Lighting.GlobalShadows = fpsOrig.shadows
        for _, d in ipairs(fpsOrig.emitters) do pcall(function() d.Enabled = true end) end
        fpsOrig = nil
    end
end)

section("Server")
local TeleportService = game:GetService("TeleportService")
local function hop(pickFullest)
    local ok, res = pcall(function()
        return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Desc&limit=100")
    end)
    if not ok then return notify("Server list request failed") end
    local ok2, data = pcall(function() return HttpService:JSONDecode(res).data end)
    if not ok2 or type(data) ~= "table" then return notify("Could not read server list") end
    local best
    for _, s in ipairs(data) do
        if s.id ~= game.JobId and s.playing and s.maxPlayers and s.playing < s.maxPlayers then
            if not best
                or (pickFullest and s.playing > best.playing)
                or (not pickFullest and s.playing < best.playing) then
                best = s
            end
        end
    end
    if not best then return notify("No suitable server found") end
    notify(string.format("Joining server with %d/%d players", best.playing, best.maxPlayers))
    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, best.id, LP) end)
end
button("Hop to fullest server", function() hop(true) end)
button("Hop to emptiest server", function() hop(false) end)
button("Rejoin this server", function()
    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
end)

--// TAB: MOVEMENT
newTab("Movement")
section("Flight")
local flying, flySpeed, bv, bgyro, flyConn = false, 60, nil, nil, nil
local flyToggle
local function stopFly()
    flying = false
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if bv then bv:Destroy() bv = nil end
    if bgyro then bgyro:Destroy() bgyro = nil end
    local h = myHum()
    if h then h.PlatformStand = false end
end
local function startFly()
    local root, hum = myRoot(), myHum()
    if not root or not hum then return end
    flying = true
    hum.PlatformStand = true
    bv = new("BodyVelocity", {MaxForce = Vector3.new(1e9,1e9,1e9), Velocity = Vector3.zero}, root)
    bgyro = new("BodyGyro", {MaxTorque = Vector3.new(1e9,1e9,1e9), P = 9e4, CFrame = root.CFrame}, root)
    flyConn = RunService.RenderStepped:Connect(function()
        local r = myRoot()
        if not r or not bv or not bgyro then return stopFly() end
        local cf = cam().CFrame
        local dir = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) then dir += Vector3.yAxis end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.Q) then dir -= Vector3.yAxis end
        bv.Velocity = dir.Magnitude > 0 and dir.Unit * flySpeed or Vector3.zero
        bgyro.CFrame = cf
    end)
end
flyToggle = toggle("Fly", function(on) if on then startFly() else stopFly() end end)
slider("Fly speed", 10, 300, flySpeed, 5, function(v) flySpeed = v end)
note("WASD to move, Space/E up, Shift/Q down.", 18)
LP.CharacterAdded:Connect(function()
    if flying then stopFly() flyToggle.Set(false, true) end
end)

section("Movement")
local noclipConn
toggle("Noclip", function(on)
    if noclipConn then noclipConn:Disconnect() noclipConn = nil end
    if on then
        noclipConn = RunService.Stepped:Connect(function()
            local ch = LP.Character
            if ch then
                for _, p in ipairs(ch:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanCollide = false end
                end
            end
        end)
    end
end)

local ijOn = false
toggle("Infinite jump", function(on) ijOn = on end)
UIS.JumpRequest:Connect(function()
    local h = myHum()
    if ijOn and h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

section("Character")
slider("Walk speed", 0, 200, 16, 1, function(v)
    local h = myHum()
    if h then h.WalkSpeed = v end
end)
slider("Jump power", 0, 300, 50, 5, function(v)
    local h = myHum()
    if h then h.UseJumpPower = true h.JumpPower = v end
end)

section("TP walk")
local tpwalkConn
local tpwalkSpeed = 1
toggle("TP walk", function(on)
    if tpwalkConn then tpwalkConn:Disconnect() tpwalkConn = nil end
    if on then
        tpwalkConn = RunService.Heartbeat:Connect(function(dt)
            local hum, root = myHum(), myRoot()
            if hum and root and hum.MoveDirection.Magnitude > 0 then
                root.CFrame = root.CFrame + hum.MoveDirection * tpwalkSpeed * dt * 60
            end
        end)
    end
end)
slider("TP walk speed", 0.1, 5, tpwalkSpeed, 0.1, function(v) tpwalkSpeed = v end)


--// TAB: COMBAT
newTab("Combat")
local Settings = {
    Aim = false, ShowFOV = false, FOV = 150, Smooth = 0.35,
    Part = "Head", TeamCheck = false, WallCheck = false, SkipDowned = true,
    Silent = false, ShowSilentFOV = false, SilentFOV = 120, Prediction = 0.135,
    AutoPred = true, PingScale = 1, DistMs = 20,
    Box = false, Skeleton = false,
    Trigger = false, TrigDelay = 0.05, TrigClick = false,
}
local hasDrawing = pcall(function() Drawing.new("Line"):Remove() end)

local fovCircle, silentCircle
if hasDrawing then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1
    fovCircle.NumSides = 64
    fovCircle.Filled = false
    fovCircle.Color = C.ACCENT
    fovCircle.Visible = false

    silentCircle = Drawing.new("Circle")
    silentCircle.Thickness = 1
    silentCircle.NumSides = 64
    silentCircle.Filled = false
    silentCircle.Color = Color3.fromRGB(255, 90, 90)
    silentCircle.Visible = false
end

-- Silent aim state (shared so re-executing doesn't stack hooks)
local state = genv.__CrimsonSilent or {}
genv.__CrimsonSilent = state
state.Enabled = false
state.Target = nil
state.AimPos = nil
state.Prediction = Settings.Prediction
state.Mouse = Mouse

local hookOK = false
if not state.Hooked then
    hookOK = pcall(function()
        local old
        old = hookmetamethod(game, "__index", newcclosure(function(self, key)
            if state.Enabled and state.Target and self == state.Mouse
                and (key == "Hit" or key == "Target")
                and not (checkcaller and checkcaller()) then
                local t = state.Target
                if key == "Target" then return t end
                return CFrame.new(state.AimPos or t.Position)
            end
            return old(self, key)
        end))
        state.Hooked = true
    end)
else
    hookOK = true
end

if not state.RayHooked and type(hookmetamethod) == "function" then
    pcall(function()
        local oldNC
        oldNC = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            if state.Enabled and state.Target and self == workspace and not (checkcaller and checkcaller()) then
                if getnamecallmethod() == "Raycast" then
                    local args = table.pack(...)
                    local origin, dir = args[1], args[2]
                    if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and dir.Magnitude >= 150 then
                        local c = LP.Character
                        local head = c and c:FindFirstChild("Head")
                        local cm = workspace.CurrentCamera
                        local near = (head and (origin - head.Position).Magnitude < 25)
                            or (cm and (origin - cm.CFrame.Position).Magnitude < 25)
                        if near then
                            local aim = state.AimPos or state.Target.Position
                            args[2] = (aim - origin).Unit * dir.Magnitude
                            if BZ.Wallbang then
                                local p = args[3]
                                local filt, ftype = {}, Enum.RaycastFilterType.Exclude
                                local water, cg, respect = false, "Default", false
                                if typeof(p) == "RaycastParams" then
                                    filt, ftype = p.FilterDescendantsInstances, p.FilterType
                                    water, cg, respect = p.IgnoreWater, p.CollisionGroup, p.RespectCanCollide
                                end
                                local tchar = state.Target.Parent
                                if ftype == Enum.RaycastFilterType.Exclude and tchar then
                                    local lastRes
                                    for _ = 1, 12 do
                                        local np = RaycastParams.new()
                                        np.FilterType = Enum.RaycastFilterType.Exclude
                                        np.FilterDescendantsInstances = filt
                                        np.IgnoreWater, np.CollisionGroup, np.RespectCanCollide = water, cg, respect
                                        local res = oldNC(self, args[1], args[2], np)
                                        lastRes = res
                                        if not res or res.Instance:IsDescendantOf(tchar) then return res end
                                        local nf = {}
                                        for i, v in ipairs(filt) do nf[i] = v end
                                        nf[#nf + 1] = res.Instance
                                        filt = nf
                                    end
                                    return lastRes
                                end
                            end
                            return oldNC(self, table.unpack(args, 1, args.n))
                        end
                    end
                end
            end
            return oldNC(self, ...)
        end))
        state.RayHooked = true
    end)
end

section("Aimlock")
toggle("Aimlock (hold RMB)", function(on) Settings.Aim = on end)
toggle("Show aimlock FOV", function(on) Settings.ShowFOV = on end)
toggle("Team check", function(on) Settings.TeamCheck = on end)
toggle("Wall check", function(on) Settings.WallCheck = on end)
local skipToggle = toggle("Skip KO'd / grabbed", function(on) Settings.SkipDowned = on end)
skipToggle.Set(true)
local partBtn = button("Target part: Head", function(b)
    Settings.Part = (Settings.Part == "Head") and "HumanoidRootPart" or "Head"
    b.Text = "Target part: " .. (Settings.Part == "Head" and "Head" or "Body")
end)
slider("FOV radius", 20, 800, Settings.FOV, 5, function(v) Settings.FOV = v end)
slider("Smoothness", 0.05, 1, Settings.Smooth, 0.05, function(v) Settings.Smooth = v end)

section("Triggerbot")
toggle("Triggerbot (hold RMB)", function(on) Settings.Trigger = on end)
slider("Trigger delay (s)", 0, 0.5, Settings.TrigDelay, 0.01, function(v) Settings.TrigDelay = v end)
local trigBtn
trigBtn = button("Fire method: tool activate", function(b)
    Settings.TrigClick = not Settings.TrigClick
    b.Text = "Fire method: " .. (Settings.TrigClick and "mouse click" or "tool activate")
end)
note("Fires only while RMB is held and your crosshair is on a living enemy. Allies, KO'd players (if 'Skip KO'd' is on), team mates (if team check is on) and anything behind a wall are ignored.", 56)

section("Silent aim")
local silentToggle
silentToggle = toggle("Silent aim", function(on)
    if on and not hookOK then
        silentToggle.Set(false, true)
        return notify("Executor lacks hookmetamethod")
    end
    Settings.Silent = on
    state.Enabled = on
end)
toggle("Show silent FOV", function(on) Settings.ShowSilentFOV = on end)
slider("Silent FOV radius", 20, 800, Settings.SilentFOV, 5, function(v) Settings.SilentFOV = v end)
note("Shots go to the closest enemy inside the circle. Uses the target part, team and wall checks above. Allies are skipped.", 42)

section("Auto prediction")
toggle("Auto prediction", function(on) Settings.AutoPred = on end).Set(true)
slider("Ping scale", 0, 2, Settings.PingScale, 0.05, function(v) Settings.PingScale = v end)
slider("Distance (ms per 100 studs)", 0, 100, Settings.DistMs, 1, function(v) Settings.DistMs = v end)
slider("Manual prediction (auto off)", 0, 0.3, Settings.Prediction, 0.005, function(v)
    Settings.Prediction = v
    state.Prediction = v
end)
local pingLbl = note("Ping: ...", 18)
note("Predicts where the target will be: lead time = your ping x ping scale + extra time for distance, applied to the target's measured velocity. Applies to both aimlock and silent aim. When this is off, both use the manual prediction slider (seconds of lead) instead.", 80)

--// TAB: VISUALS
newTab("Visuals")
section("ESP")
if not hasDrawing then
    local n = note("Your executor doesn't support the Drawing library, so ESP is unavailable.", 30)
    n.TextColor3 = Color3.fromRGB(255,120,120)
end
toggle("Box ESP", function(on) Settings.Box = on end)
toggle("Skeleton ESP", function(on) Settings.Skeleton = on end)
section("Color legend")
note("Green: enemy visible\nRed: enemy behind wall\nWhite: ally visible\nBlue: ally behind wall", 64)

--// TAB: KEYBINDS
newTab("Keybinds")
local binds = {}
local pickedFeature, pickedKey

local function keyName(k)
    if k == Enum.UserInputType.MouseButton3 then return "Middle Mouse" end
    return k.Name
end

section("Add keybind")
listDropdown("Select feature",
    function()
        local t = {}
        for _, n in ipairs(featureOrder) do table.insert(t, n) end
        return t
    end,
    function(name, api)
        pickedFeature = name
        api.setText(name)
    end)

local keyBtn
keyBtn = button("Key: click to set", function(b)
    waitingForKey = true
    b.Text = "Press a key... (Esc cancels)"
end)

local bindsHolder
local function refreshBinds()
    for _, c in ipairs(bindsHolder:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    local names = {}
    for n in pairs(binds) do table.insert(names, n) end
    table.sort(names)
    if #names == 0 then
        local e = new("Frame", {Size = UDim2.new(1,0,0,22), BackgroundTransparency = 1}, bindsHolder)
        new("TextLabel", {
            Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "No keybinds yet",
            TextColor3 = C.MUTED, Font = Enum.Font.Ubuntu, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        }, e)
        return
    end
    for _, n in ipairs(names) do
        local row = new("Frame", {Size = UDim2.new(1,0,0,26), BackgroundColor3 = C.PANEL, BorderSizePixel = 0}, bindsHolder)
        round(row, 5)
        new("TextLabel", {
            Size = UDim2.new(1,-40,1,0), Position = UDim2.fromOffset(8,0), BackgroundTransparency = 1,
            Text = n .. "   [" .. keyName(binds[n]) .. "]", TextColor3 = C.TEXT, Font = Enum.Font.Ubuntu,
            TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)
        local x = new("TextButton", {
            Size = UDim2.fromOffset(22,18), Position = UDim2.new(1,-28,0.5,-9), BackgroundColor3 = C.OFF,
            Text = "x", TextColor3 = C.TEXT, Font = Enum.Font.GothamBlack, TextSize = 12, AutoButtonColor = false,
        }, row)
        round(x, 4)
        x.MouseButton1Click:Connect(function()
            binds[n] = nil
            refreshBinds()
            notify("Removed keybind")
        end)
    end
end

button("Bind key", function()
    if not pickedFeature then return notify("Select a feature first") end
    if not pickedKey then return notify("Set a key first") end
    binds[pickedFeature] = pickedKey
    refreshBinds()
    notify(pickedFeature .. " -> " .. keyName(pickedKey))
end)

section("Active keybinds")
bindsHolder = new("Frame", {
    Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
    LayoutOrder = nextOrder(),
}, content)
new("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder}, bindsHolder)
refreshBinds()

UIS.InputBegan:Connect(function(i, gp)
    if waitingForKey then
        if i.UserInputType == Enum.UserInputType.Keyboard then
            waitingForKey = false
            if i.KeyCode == Enum.KeyCode.Escape then
                keyBtn.Text = pickedKey and ("Key: " .. keyName(pickedKey)) or "Key: click to set"
            else
                pickedKey = i.KeyCode
                keyBtn.Text = "Key: " .. keyName(pickedKey)
            end
        elseif i.UserInputType == Enum.UserInputType.MouseButton3 then
            waitingForKey = false
            pickedKey = Enum.UserInputType.MouseButton3
            keyBtn.Text = "Key: " .. keyName(pickedKey)
        end
        return
    end
    if gp then return end
    for name, key in pairs(binds) do
        if i.KeyCode == key or i.UserInputType == key then
            local f = features[name]
            if f then
                f.Toggle()
                if f.Get then
                    local on = f.Get()
                    notify(name .. ": " .. (on and "ON" or "OFF"), on and "on" or "off")
                else
                    notify(name)
                end
            end
        end
    end
end)

--// TAB: CONFIGS
newTab("Configs")
local CONFIG_DIR = "CrimsonZone"
local AUTOLOAD_FILE = CONFIG_DIR .. "/autoload.txt"

local function fsOK()
    return type(writefile) == "function" and type(readfile) == "function"
        and type(isfolder) == "function" and type(makefolder) == "function"
        and type(listfiles) == "function"
end
local function ensureDir()
    if not isfolder(CONFIG_DIR) then makefolder(CONFIG_DIR) end
end
local function cleanName(s)
    s = tostring(s or "")
    s = s:gsub("[^%w_%- ]", "")
    s = s:gsub("^%s+", "")
    s = s:gsub("%s+$", "")
    return s
end
local function listConfigs()
    local out = {}
    if not fsOK() then return out end
    pcall(function()
        ensureDir()
        for _, path in ipairs(listfiles(CONFIG_DIR)) do
            local n = path:match("([^/\\]+)%.json$")
            if n then table.insert(out, n) end
        end
    end)
    table.sort(out)
    return out
end
local function encodeKey(k)
    return (k.EnumType == Enum.KeyCode and "KeyCode:" or "UserInputType:") .. k.Name
end
local function decodeKey(str)
    local kind, name = tostring(str):match("^(%w+):(.+)$")
    if kind ~= "KeyCode" and kind ~= "UserInputType" then return nil end
    local ok, v = pcall(function() return Enum[kind][name] end)
    return ok and v or nil
end

local function collectConfig()
    local data = {version = 1, toggles = {}, sliders = {}, binds = {}, part = Settings.Part}
    for name, f in pairs(features) do
        if f.Set and f.Get then data.toggles[name] = f.Get() end
    end
    for name, s in pairs(sliders) do data.sliders[name] = s.Get() end
    for name, key in pairs(binds) do data.binds[name] = encodeKey(key) end
    return data
end

local function applyConfig(data)
    if type(data.sliders) == "table" then
        for name, v in pairs(data.sliders) do
            local s = sliders[name]
            if s and type(v) == "number" then pcall(s.Set, v) end
        end
    end
    if type(data.toggles) == "table" then
        for name, v in pairs(data.toggles) do
            local f = features[name]
            if f and f.Set then pcall(f.Set, v == true) end
        end
    end
    if data.part == "Head" or data.part == "HumanoidRootPart" then
        Settings.Part = data.part
        partBtn.Text = "Target part: " .. (Settings.Part == "Head" and "Head" or "Body")
    end
    if type(data.binds) == "table" then
        for k in pairs(binds) do binds[k] = nil end
        for name, str in pairs(data.binds) do
            local key = decodeKey(str)
            if key and features[name] then binds[name] = key end
        end
        refreshBinds()
    end
end

local selectedCfg
local cfgDrop

local function saveConfig(name)
    if not fsOK() then return notify("Executor has no file support") end
    local ok, err = pcall(function()
        ensureDir()
        writefile(CONFIG_DIR .. "/" .. name .. ".json", HttpService:JSONEncode(collectConfig()))
    end)
    if ok then
        selectedCfg = name
        cfgDrop.setText(name)
        notify("Saved config: " .. name)
    else
        notify("Save failed")
    end
end

local function loadConfig(name, quiet)
    if not fsOK() then return notify("Executor has no file support") end
    local ok, raw = pcall(readfile, CONFIG_DIR .. "/" .. name .. ".json")
    if not ok or not raw then return notify("Config not found") end
    local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not ok2 or type(data) ~= "table" then return notify("Bad config file") end
    applyConfig(data)
    if not quiet then notify("Loaded config: " .. name) end
end

section("Save")
if not fsOK() then
    local n = note("Your executor doesn't expose file functions, so configs can't be saved.", 30)
    n.TextColor3 = Color3.fromRGB(255,120,120)
end
local nameBox = textInput("Config name", "default")
button("Save config", function()
    local name = cleanName(nameBox.Text)
    if name == "" then return notify("Enter a config name") end
    saveConfig(name)
end)

section("Load")
cfgDrop = listDropdown("Select config", listConfigs, function(name, api)
    selectedCfg = name
    api.setText(name)
end)
button("Load selected config", function()
    if not selectedCfg then return notify("Select a config first") end
    loadConfig(selectedCfg)
end)
button("Delete selected config", function()
    if not selectedCfg then return notify("Select a config first") end
    if type(delfile) ~= "function" then return notify("Executor can't delete files") end
    pcall(delfile, CONFIG_DIR .. "/" .. selectedCfg .. ".json")
    notify("Deleted: " .. selectedCfg)
    selectedCfg = nil
    cfgDrop.setText("Select config")
end)

section("Autoload")
button("Autoload selected on execute", function()
    if not selectedCfg then return notify("Select a config first") end
    if not fsOK() then return notify("Executor has no file support") end
    pcall(function() ensureDir() writefile(AUTOLOAD_FILE, selectedCfg) end)
    notify("Autoload: " .. selectedCfg)
end)
button("Clear autoload", function()
    if type(delfile) == "function" then pcall(delfile, AUTOLOAD_FILE) end
    notify("Autoload cleared")
end)

--// TAB: MISC
newTab("Misc")
local unloadMenu
section("Utility")
local afkConn
toggle("Anti-AFK", function(on)
    if afkConn then afkConn:Disconnect() afkConn = nil end
    if on then
        afkConn = LP.Idled:Connect(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.zero)
        end)
    end
end)
button("Rejoin server", function()
    game:GetService("TeleportService"):Teleport(game.PlaceId, LP)
end)

section("HUD")
local hudToggle = toggle("Show HUD", function(on) hud.Visible = on end, {noHud = true})
hudToggle.Set(true)
toggle("HUD: only show enabled", function(on)
    hudOnlyEnabled = on
    hudRefresh()
end, {noHud = true})

section("Menu")
button("Unload menu", function() unloadMenu() end)

--// Targeting / ESP logic
local function isEnemy(p)
    if allies[p.UserId] then return false end
    if not Settings.TeamCheck then return true end
    if p.Team == nil or LP.Team == nil then return true end
    return p.Team ~= LP.Team
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function visible(part, char)
    rayParams.FilterDescendantsInstances = {LP.Character}
    local origin = cam().CFrame.Position
    local res = workspace:Raycast(origin, part.Position - origin, rayParams)
    return (not res) or res.Instance:IsDescendantOf(char)
end

--// Auto prediction
local Stats = game:GetService("Stats")
local pingMs, lastPing = 50, 0
local velData = {}

local function updatePing()
    if os.clock() - lastPing < 0.5 then return end
    lastPing = os.clock()
    pcall(function() pingMs = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
    pingLbl.Text = string.format("Ping: %d ms", pingMs)
end

local function trackVelocity()
    updatePing()
    local now = os.clock()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if r then
                local d = velData[p]
                if d and d.root == r then
                    local dt = now - d.t
                    if dt > 0 then
                        local raw = (r.Position - d.pos) / dt
                        if raw.Magnitude > 120 then
                            d.vel = Vector3.zero
                        else
                            d.vel = d.vel:Lerp(raw, 1 - math.exp(-dt * 25))
                        end
                        d.pos, d.t = r.Position, now
                    end
                else
                    velData[p] = {root = r, pos = r.Position, t = now, vel = Vector3.zero}
                end
            else
                velData[p] = nil
            end
        end
    end
end
local velConn = RunService.Heartbeat:Connect(trackVelocity)
Players.PlayerRemoving:Connect(function(p) velData[p] = nil end)

local function predictedPos(part)
    local pos = part.Position
    local char = part.Parent
    local plr = char and Players:GetPlayerFromCharacter(char)
    local d = plr and velData[plr]
    if not d then return pos end

    local vel = d.vel
    local hum = char:FindFirstChildOfClass("Humanoid")
    local airborne = hum and hum.FloorMaterial == Enum.Material.Air
    if not airborne then vel = Vector3.new(vel.X, 0, vel.Z) end

    local dist = (pos - cam().CFrame.Position).Magnitude
    local t = (pingMs / 1000) * Settings.PingScale + (Settings.DistMs / 1000) * (dist / 100)
    t = math.clamp(t, 0, 0.5)

    local out = pos + vel * t
    if airborne then
        out = out - Vector3.new(0, 0.5 * workspace.Gravity * t * t, 0)
    end
    return out
end

local function aimPoint(part)
    if Settings.AutoPred then return predictedPos(part) end
    local plr = part.Parent and Players:GetPlayerFromCharacter(part.Parent)
    local d = plr and velData[plr]
    local vel = d and d.vel or Vector3.zero
    return part.Position + vel * Settings.Prediction
end

local function isDowned(char)
    local be = char:FindFirstChild("BodyEffects")
    local ko = be and be:FindFirstChild("K.O")
    if ko and ko.Value then return true end
    return char:FindFirstChild("GRABBING_CONSTRAINT") ~= nil
end

local function getTarget(fov)
    local mouse = UIS:GetMouseLocation()
    local best, bestScore = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and isEnemy(p) then
            local char = p.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local part = char and char:FindFirstChild(Settings.Part)
            if hum and hum.Health > 0 and part and not (Settings.SkipDowned and isDowned(char))
                and not (BZ.SkipDead and hum:GetAttribute("Dead"))
                and not (BZ.SkipProt and char:FindFirstChildOfClass("ForceField")) then
                local pos, onScreen = cam():WorldToViewportPoint(part.Position)
                if onScreen then
                    local d = (Vector2.new(pos.X, pos.Y) - mouse).Magnitude
                    local score = d
                    if BZ.PreferLow then score = d * (0.4 + hum.Health / math.max(hum.MaxHealth, 1)) end
                    if d < fov and score < bestScore and (not Settings.WallCheck or visible(part, char)) then
                        best, bestScore = part, score
                    end
                end
            end
        end
    end
    return best
end

local R15 = {
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
}
local R6 = {
    {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},
    {"Torso","Left Leg"},{"Torso","Right Leg"},
}

local C_ENEMY_VIS  = Color3.fromRGB(0, 255, 70)
local C_ENEMY_WALL = Color3.fromRGB(255, 40, 40)
local C_ALLY_VIS   = Color3.fromRGB(255, 255, 255)
local C_ALLY_WALL  = Color3.fromRGB(60, 120, 255)

local esp = {}

local function makeESP(p)
    local o = {box = Drawing.new("Square"), lines = {}}
    o.box.Thickness = 1
    o.box.Filled = false
    o.box.Visible = false
    for i = 1, #R15 do
        local l = Drawing.new("Line")
        l.Thickness = 1
        l.Visible = false
        o.lines[i] = l
    end
    esp[p] = o
    return o
end

local function removeESP(p)
    local o = esp[p]
    if not o then return end
    pcall(function() o.box:Remove() end)
    for _, l in ipairs(o.lines) do pcall(function() l:Remove() end) end
    esp[p] = nil
end

local function hideESP(o)
    o.box.Visible = false
    for _, l in ipairs(o.lines) do l.Visible = false end
end

Players.PlayerRemoving:Connect(removeESP)

local function w2s(pos)
    local v, on = cam():WorldToViewportPoint(pos)
    return Vector2.new(v.X, v.Y), on, v.Z
end

--// Blood Zone logic
do
    local cleanup = {}

    -- Rage fire
    local rageHeld, rageLast = nil, 0
    local function rageRelease()
        state.Force = nil
        if rageHeld then
            local t = rageHeld
            rageHeld = nil
            pcall(function() t:Deactivate() end)
        end
    end
    local rageConn = RunService.Heartbeat:Connect(function()
        if not BZ.Rage then
            if rageHeld or state.Force then rageRelease() end
            return
        end
        local ch = LP.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        local part = tool and getTarget(BZ.RageFOV)
        if not part then
            rageRelease()
            return
        end
        local aim = aimPoint(part)
        state.Force = {Part = part, Pos = aim}
        if BZ.RageSnap then
            local c = cam()
            if c then c.CFrame = CFrame.new(c.CFrame.Position, aim) end
        end
        local now = os.clock()
        if BZ.RageHold then
            if rageHeld ~= tool then
                rageHeld = tool
                pcall(function() tool:Activate() end)
            end
        elseif now - rageLast >= BZ.RageDelay then
            rageLast = now
            rageHeld = tool
            pcall(function() tool:Activate() end)
            task.delay(0.04, function()
                if rageHeld == tool then
                    rageHeld = nil
                    pcall(function() tool:Deactivate() end)
                end
            end)
        end
    end)
    table.insert(cleanup, function() rageConn:Disconnect() rageRelease() end)

    -- Full auto
    local function overMenu()
        if not gui.Enabled then return false end
        local m = UIS:GetMouseLocation()
        local p, sz = main.AbsolutePosition, main.AbsoluteSize
        return m.X >= p.X and m.X <= p.X + sz.X and m.Y >= p.Y and m.Y <= p.Y + sz.Y
    end
    local faLast = 0
    local faConn = RunService.Heartbeat:Connect(function()
        if not BZ.FullAuto or BZ.Rage then return end
        if not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then return end
        if UIS:GetFocusedTextBox() or overMenu() then return end
        local ch = LP.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        if not tool then return end
        local now = os.clock()
        if now - faLast < 1 / math.max(BZ.FullRate, 1) then return end
        faLast = now
        if BZ.FullClick and type(mouse1click) == "function" then
            pcall(mouse1click)
        else
            pcall(function() tool:Activate() end)
            task.delay(0.02, function() pcall(function() tool:Deactivate() end) end)
        end
    end)
    table.insert(cleanup, function() faConn:Disconnect() end)

    -- Gun mods
    local gunTabs, scanning = {}, false
    local origT = setmetatable({}, {__mode = "k"})
    local origA = setmetatable({}, {__mode = "k"})
    local HINTS = {"spread", "recoil", "firerate", "fire_rate", "cooldown", "reload", "ammo", "damage", "range", "bullet", "magazine", "rpm", "delay", "firemode", "automatic"}

    local function looksLikeGun(t)
        local hits, seen, count = 0, {}, 0
        for k in next, t do
            count += 1
            if count > 150 then return false end
            if type(k) == "string" then
                local lk = k:lower()
                for _, h in ipairs(HINTS) do
                    if not seen[h] and lk:find(h, 1, true) then
                        seen[h] = true
                        hits += 1
                    end
                end
            end
        end
        return hits >= 3
    end

    local RULES = {
        {flag = "NoSpread", match = function(k) return k:find("spread", 1, true) or k:find("bloom", 1, true) end,
         new = function(k, v) return 0 end},
        {flag = "NoRecoil", match = function(k) return k:find("recoil", 1, true) end,
         new = function(k, v) return 0 end},
        {flag = "FastFire", match = function(k)
            return k:find("firerate", 1, true) or k:find("fire_rate", 1, true) or k:find("cooldown", 1, true)
                or k:find("firedelay", 1, true) or k:find("fire_delay", 1, true) or k:find("shootdelay", 1, true)
                or k:find("rpm", 1, true) end,
         new = function(k, v)
            if k:find("rpm", 1, true) or (k:find("rate", 1, true) and v > 2) then return v * BZ.FastMult end
            return v / BZ.FastMult
         end},
        {flag = "InstantReload", match = function(k) return k:find("reload", 1, true) end,
         new = function(k, v)
            if k:find("speed", 1, true) or k:find("mult", 1, true) then return v * 5 end
            return 0.05
         end},
        {flag = "LongRange", match = function(k)
            return (k:find("range", 1, true) or k:find("maxdist", 1, true) or k:find("distance", 1, true)) and not k:find("min", 1, true) end,
         new = function(k, v) return math.max(v, 5000) end},
    }

    local function applyTable(t)
        for _, rule in ipairs(RULES) do
            local on = BZ[rule.flag]
            for k, v in next, t do
                if type(k) == "string" and type(v) == "number" then
                    local lk = k:lower()
                    if rule.match(lk) then
                        local o = origT[t]
                        if not o then o = {} origT[t] = o end
                        if on then
                            if o[k] == nil then o[k] = v end
                            pcall(function() t[k] = rule.new(lk, o[k]) end)
                        elseif o[k] ~= nil then
                            pcall(function() t[k] = o[k] end)
                            o[k] = nil
                        end
                    end
                end
            end
        end
    end

    local AUTO_ON = {auto = true, automatic = true, fullauto = true, full_auto = true, isauto = true, isautomatic = true, canauto = true}
    local AUTO_OFF = {semi = true, semiauto = true, semi_auto = true, issemi = true, issemiauto = true, singlefire = true, singleshot = true}
    local function applyBools(t)
        for k, v in next, t do
            if type(k) == "string" and type(v) == "boolean" then
                local lk = k:lower()
                local want
                if AUTO_ON[lk] then want = true elseif AUTO_OFF[lk] then want = false end
                if want ~= nil then
                    local o = origT[t]
                    if not o then o = {} origT[t] = o end
                    if BZ.FullAuto then
                        if o[k] == nil then o[k] = v end
                        pcall(function() t[k] = want end)
                    elseif o[k] ~= nil then
                        pcall(function() t[k] = o[k] end)
                        o[k] = nil
                    end
                end
            end
        end
    end

    local function applyTool(tool)
        local attrs = tool:GetAttributes()
        for _, rule in ipairs(RULES) do
            local on = BZ[rule.flag]
            for name, v in pairs(attrs) do
                if type(v) == "number" then
                    local lk = name:lower()
                    if rule.match(lk) then
                        local o = origA[tool]
                        if not o then o = {} origA[tool] = o end
                        if on then
                            if o[name] == nil then o[name] = v end
                            pcall(function() tool:SetAttribute(name, rule.new(lk, o[name])) end)
                        elseif o[name] ~= nil then
                            pcall(function() tool:SetAttribute(name, o[name]) end)
                            o[name] = nil
                        end
                    end
                end
            end
        end
    end

    local function applyAll()
        for _, t in ipairs(gunTabs) do applyTable(t) applyBools(t) end
        local bp = LP:FindFirstChild("Backpack")
        if bp then for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then applyTool(t) end end end
        local ch = LP.Character
        if ch then for _, t in ipairs(ch:GetChildren()) do if t:IsA("Tool") then applyTool(t) end end end
    end

    local function scanGuns(cb)
        if type(getgc) ~= "function" then return notify("Executor has no getgc") end
        if scanning then return end
        scanning = true
        task.spawn(function()
            local found = {}
            local ok, gc = pcall(getgc, true)
            if ok and type(gc) == "table" then
                for i, t in ipairs(gc) do
                    if type(t) == "table" and t ~= BZ and t ~= origT and t ~= origA then
                        local okk, isGun = pcall(looksLikeGun, t)
                        if okk and isGun then table.insert(found, t) end
                    end
                    if i % 1500 == 0 then task.wait() end
                end
            end
            gunTabs = found
            scanning = false
            if cb then cb(#found) end
        end)
    end

    local function anyMod()
        return BZ.NoSpread or BZ.NoRecoil or BZ.FastFire or BZ.InstantReload or BZ.LongRange or BZ.FullAuto
    end

    BZ.applyGuns = function()
        if #gunTabs == 0 and not scanning and anyMod() then
            scanGuns(function(n)
                applyAll()
                notify("Gun mods: " .. n .. " weapon tables found")
            end)
        else
            applyAll()
        end
    end

    BZ.scan = function()
        scanGuns(function(n)
            local lines = {"Weapon tables found: " .. n}
            for i = 1, math.min(n, 12) do
                local keys = {}
                for k, v in next, gunTabs[i] do
                    if type(k) == "string" and (type(v) == "number" or type(v) == "boolean") then
                        table.insert(keys, k .. "=" .. tostring(v))
                    end
                end
                table.sort(keys)
                table.insert(lines, "[" .. i .. "] " .. table.concat(keys, ", "))
            end
            local tool = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
            if tool then
                local ak = {}
                for k, v in pairs(tool:GetAttributes()) do table.insert(ak, k .. "=" .. tostring(v)) end
                table.sort(ak)
                table.insert(lines, "Equipped tool " .. tool.Name .. " attributes: " .. table.concat(ak, ", "))
            end
            local report = table.concat(lines, "\n")
            if type(setclipboard) == "function" then pcall(setclipboard, report) end
            notify("Found " .. n .. " weapon tables (report copied)")
        end)
    end

    local function rescanSoon()
        if not anyMod() then return end
        task.delay(1, function() scanGuns(applyAll) end)
    end
    local bpConn
    local function watchBackpack(bp)
        if bpConn then bpConn:Disconnect() end
        bpConn = bp.ChildAdded:Connect(rescanSoon)
    end
    local bp0 = LP:FindFirstChild("Backpack")
    if bp0 then watchBackpack(bp0) end
    local charConn = LP.CharacterAdded:Connect(function()
        local bp = LP:WaitForChild("Backpack", 5)
        if bp then watchBackpack(bp) end
        rescanSoon()
    end)
    table.insert(cleanup, function()
        if bpConn then bpConn:Disconnect() end
        charConn:Disconnect()
        BZ.NoSpread, BZ.NoRecoil, BZ.FastFire, BZ.InstantReload, BZ.LongRange, BZ.FullAuto = false, false, false, false, false, false
        applyAll()
    end)

    -- Hitbox expander
    local hbOrig = setmetatable({}, {__mode = "k"})
    BZ.hitRestore = function()
        for part, o in pairs(hbOrig) do
            pcall(function()
                part.Size = o.Size
                part.Transparency = o.Transparency
                part.CanCollide = o.CanCollide
            end)
        end
        hbOrig = setmetatable({}, {__mode = "k"})
    end
    local hbLast = 0
    local hbConn = RunService.Heartbeat:Connect(function()
        if not BZ.Hitbox or os.clock() - hbLast < 0.25 then return end
        hbLast = os.clock()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and isEnemy(p) then
                local ch = p.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                local part = ch and ch:FindFirstChild(BZ.HitPart)
                if hum and hum.Health > 0 and part then
                    if not hbOrig[part] then
                        hbOrig[part] = {Size = part.Size, Transparency = part.Transparency, CanCollide = part.CanCollide}
                    end
                    local s = BZ.HitSize
                    part.Size = Vector3.new(s, s, s)
                    part.Transparency = BZ.HitTrans
                    part.CanCollide = false
                end
            end
        end
    end)
    table.insert(cleanup, function() hbConn:Disconnect() BZ.hitRestore() end)

    -- No slow + infinite stamina
    local stMax = {}
    local stLast = 0
    local moveConn = RunService.Heartbeat:Connect(function()
        if BZ.NoSlow then
            local hum = myHum()
            if hum and hum.WalkSpeed < BZ.MinSpeed then hum.WalkSpeed = BZ.MinSpeed end
        end
        if BZ.Stamina and os.clock() - stLast > 0.2 then
            stLast = os.clock()
            for _, holder in ipairs({LP, LP.Character}) do
                if holder then
                    for name, v in pairs(holder:GetAttributes()) do
                        local ln = name:lower()
                        if type(v) == "number" and ln:find("stamina", 1, true) and not ln:find("max", 1, true) then
                            local key = holder:GetFullName() .. "." .. name
                            local cap = holder:GetAttribute("Max" .. name)
                            local mx = math.max(stMax[key] or 0, v, type(cap) == "number" and cap or 0)
                            stMax[key] = mx
                            if v < mx then holder:SetAttribute(name, mx) end
                        end
                    end
                    for _, c in ipairs(holder:GetChildren()) do
                        local ln = c.Name:lower()
                        if (c:IsA("NumberValue") or c:IsA("IntValue")) and ln:find("stamina", 1, true) and not ln:find("max", 1, true) then
                            local key = c:GetFullName()
                            local mx = math.max(stMax[key] or 0, c.Value)
                            stMax[key] = mx
                            if c.Value < mx then c.Value = mx end
                        end
                    end
                end
            end
        end
    end)
    table.insert(cleanup, function() moveConn:Disconnect() end)

    -- Proximity alert + nearest enemy readout
    local alerted = {}
    local proxLast = 0
    local proxConn = RunService.Heartbeat:Connect(function()
        if os.clock() - proxLast < 0.2 then return end
        proxLast = os.clock()
        local root = myRoot()
        if not root then return end
        local bestName, bestD, bestHp
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and isEnemy(p) then
                local ch = p.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                local r = ch and ch:FindFirstChild("HumanoidRootPart")
                if hum and r and hum.Health > 0 then
                    local d = (r.Position - root.Position).Magnitude
                    if not bestD or d < bestD then bestName, bestD, bestHp = p.DisplayName, d, hum.Health end
                    if BZ.Prox and d <= BZ.ProxRange and (alerted[p] or 0) < os.clock() then
                        alerted[p] = os.clock() + 4
                        local rel = root.CFrame:PointToObjectSpace(r.Position)
                        local where = rel.Z > 0 and "behind you" or "ahead"
                        notify(string.format("%s %d studs %s", p.DisplayName, math.floor(d), where))
                    end
                end
            end
        end
        if BZ.nearLbl then
            BZ.nearLbl.Text = bestName and string.format("Nearest enemy: %s - %d studs - %d HP", bestName, math.floor(bestD), math.floor(bestHp)) or "Nearest enemy: none"
        end
    end)
    table.insert(cleanup, function() proxConn:Disconnect() end)

    _G.__BZCleanup = function()
        for _, f in ipairs(cleanup) do pcall(f) end
    end
end

--// Triggerbot
do
    local lastShot = 0
    local heldTool
    local pressed = false
    local m1p = mouse1press or mouse1down
    local m1r = mouse1release or mouse1up
    Settings.TrigClick = false
    local tparams = RaycastParams.new()
    tparams.FilterType = Enum.RaycastFilterType.Exclude

    local function release()
        if pressed then
            pressed = false
            if m1r then pcall(m1r) end
        end
        if heldTool then
            local t = heldTool
            heldTool = nil
            pcall(function() t:Deactivate() end)
        end
    end

    local function aimedTool()
        if not Settings.Trigger then return nil end
        if not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return nil end
        if UIS:GetFocusedTextBox() then return nil end
        local c = workspace.CurrentCamera
        local ch = LP.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        if not (c and tool) then return nil end
        local m = UIS:GetMouseLocation()
        local ray = c:ViewportPointToRay(m.X, m.Y)
        tparams.FilterDescendantsInstances = {ch}
        local res = workspace:Raycast(ray.Origin, ray.Direction * 1000, tparams)
        if not res then return nil end
        local model = res.Instance:FindFirstAncestorOfClass("Model")
        local p = model and Players:GetPlayerFromCharacter(model)
        if not p or p == LP or not isEnemy(p) then return nil end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return nil end
        if Settings.SkipDowned then
            local be = model:FindFirstChild("BodyEffects")
            local ko = be and be:FindFirstChild("K.O")
            if ko and ko.Value == true then return nil end
        end
        return tool
    end

    Settings.TrigRelease = release
    Settings.TrigConn = RunService.Heartbeat:Connect(function()
        local tool = aimedTool()
        if not tool then
            release()
            return
        end
        if os.clock() - lastShot < Settings.TrigDelay then return end
        lastShot = os.clock()
        if Settings.TrigClick and m1p and m1r then
            pcall(m1p)
            pressed = true
            task.delay(0.03, function()
                if pressed then release() end
            end)
        else
            heldTool = tool
            pcall(function() tool:Activate() end)
            task.defer(release)
        end
    end)
end

--// Aimlock: runs right after the camera script so it keeps the mouse lock
local AIM_STEP = "CrimsonAimlock"
pcall(function() RunService:UnbindFromRenderStep(AIM_STEP) end)
local lastBehavior = UIS.MouseBehavior
RunService:BindToRenderStep(AIM_STEP, Enum.RenderPriority.Camera.Value + 1, function()
    local c = cam()
    if not c then return end
    local rmb = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    if not (Settings.Aim and rmb) then
        lastBehavior = UIS.MouseBehavior
        return
    end
    if lastBehavior == Enum.MouseBehavior.LockCenter then
        UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
    end
    local t = getTarget(Settings.FOV)
    if t then
        local aimAt = aimPoint(t)
        local goal = CFrame.new(c.CFrame.Position, aimAt)
        c.CFrame = c.CFrame:Lerp(goal, Settings.Smooth)
    end
end)

--// Main render loop (circles, silent aim target, ESP)
local loop = RunService.RenderStepped:Connect(function()
    local c = cam()
    if not c then return end
    local mousePos = UIS:GetMouseLocation()

    if fovCircle then
        fovCircle.Visible = Settings.Aim and Settings.ShowFOV
        fovCircle.Radius = Settings.FOV
        fovCircle.Position = mousePos
    end
    if silentCircle then
        silentCircle.Visible = Settings.Silent and Settings.ShowSilentFOV
        silentCircle.Radius = Settings.SilentFOV
        silentCircle.Position = mousePos
    end

    local force = state.Force
    state.Enabled = Settings.Silent or force ~= nil
    if force then
        state.Target = force.Part
        state.AimPos = force.Pos
    elseif Settings.Silent then
        local t = getTarget(Settings.SilentFOV)
        state.Target = t
        if t then state.AimPos = aimPoint(t) end
    else
        state.Target = nil
    end

    if not hasDrawing then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local o = esp[p] or makeESP(p)
            local char = p.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if (Settings.Box or Settings.Skeleton) and hum and hum.Health > 0 and root then
                local _, onScreen, depth = w2s(root.Position)
                if onScreen and depth > 0 then
                    local isAlly = allies[p.UserId] == true
                    local vis = visible(root, char)
                    local color
                    if isAlly then
                        color = vis and C_ALLY_VIS or C_ALLY_WALL
                    else
                        color = vis and C_ENEMY_VIS or C_ENEMY_WALL
                    end

                    if Settings.Box then
                        local top = w2s(root.Position + Vector3.new(0, 2.8, 0))
                        local bot = w2s(root.Position - Vector3.new(0, 3.2, 0))
                        local h = math.abs(bot.Y - top.Y)
                        local w = h / 1.8
                        o.box.Size = Vector2.new(w, h)
                        o.box.Position = Vector2.new(top.X - w/2, top.Y)
                        o.box.Color = color
                        o.box.Visible = true
                    else
                        o.box.Visible = false
                    end

                    if Settings.Skeleton then
                        local joints = char:FindFirstChild("UpperTorso") and R15 or R6
                        for i, l in ipairs(o.lines) do
                            local pair = joints[i]
                            if pair then
                                local a, b = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
                                if a and b then
                                    local pa, onA = w2s(a.Position)
                                    local pb, onB = w2s(b.Position)
                                    l.From, l.To = pa, pb
                                    l.Color = color
                                    l.Visible = onA and onB
                                else
                                    l.Visible = false
                                end
                            else
                                l.Visible = false
                            end
                        end
                    else
                        for _, l in ipairs(o.lines) do l.Visible = false end
                    end
                else
                    hideESP(o)
                end
            else
                hideESP(o)
            end
        end
    end
end)

_G.__CrimsonCleanup = function()
    if _G.__BZCleanup then _G.__BZCleanup() end
    loop:Disconnect()
    if Settings.TrigConn then Settings.TrigConn:Disconnect() end
    if Settings.TrigRelease then Settings.TrigRelease() end
    if velConn then velConn:Disconnect() end
    pcall(function() RunService:UnbindFromRenderStep(AIM_STEP) end)
    state.Enabled = false
    state.Target = nil
    state.Force = nil
    if fovCircle then pcall(function() fovCircle:Remove() end) end
    if silentCircle then pcall(function() silentCircle:Remove() end) end
    for p in pairs(esp) do removeESP(p) end
end

--// Unload
unloadMenu = function()
    if _G.__CrimsonCleanup then _G.__CrimsonCleanup() end
    stopFly() stopSpectate()
    if adConn then adConn:Disconnect() end
    adReturn(true)
    if tpwalkConn then tpwalkConn:Disconnect() end
    if noclipConn then noclipConn:Disconnect() end
    if afkConn then afkConn:Disconnect() end
    gui:Destroy()
    overlay:Destroy()
end
closeBtn.MouseButton1Click:Connect(unloadMenu)

selectTab("Players")
notify("Loaded - Insert to hide/show")
if game.PlaceId ~= 13955927965 then notify("This is not Blood Zone - the Blood Zone tab may not work here") end

-- Autoload config (if one is set)
task.defer(function()
    if type(isfile) == "function" and type(readfile) == "function" and fsOK() then
        local ok, has = pcall(isfile, AUTOLOAD_FILE)
        if ok and has then
            local ok2, name = pcall(readfile, AUTOLOAD_FILE)
            if ok2 and name and name ~= "" then
                selectedCfg = name
                cfgDrop.setText(name)
                loadConfig(name, true)
                notify("Autoloaded: " .. name)
            end
        end
    end
end)
