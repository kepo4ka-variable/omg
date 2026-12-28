local G = {}
G.VERSION = "11.6"
local Players = game:GetService("Players")
local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)
G.DB_STORE = {}
function G.DB_STORE.readSafe(key)
    local ok, value = pcall(function()
        return database.read(key)
    end)
    return ok, value
end

function G.DB_STORE.writeCopies(keys, value)
    local written = {}
    for _, key in ipairs(keys) do
        local ok, result = pcall(function()
            return database.write(key, value)
        end)
        if ok and result ~= false then
            written[#written + 1] = key
        end
    end

    pcall(function()
        if type(database.flush) == "function" then database.flush() end
    end)

    local verified = 0
    for _, key in ipairs(written) do
        local ok, saved = G.DB_STORE.readSafe(key)
        local matches = ok and saved ~= nil and saved == value
        if ok and type(value) == "table" and type(saved) == "table" then
            if value.compact ~= nil then
                matches = saved.compact == value.compact
            elseif value.animations ~= nil then
                matches = saved.animations == value.animations
                    and saved.speed == value.speed
                    and saved.scale == value.scale
                    and saved.watermarkVisible == value.watermarkVisible
                if matches and type(value.accent) == "table" then
                    matches = type(saved.accent) == "table"
                        and saved.accent.r == value.accent.r
                        and saved.accent.g == value.accent.g
                        and saved.accent.b == value.accent.b
                end
            end
        end
        if ok and not matches and type(json) == "table" and type(json.stringify) == "function" then
            local okA, expected = pcall(json.stringify, value)
            if okA and type(expected) == "string" then
                if type(saved) == "string" then
                    matches = saved == expected
                elseif type(saved) == "table" then
                    local okB, actual = pcall(json.stringify, saved)
                    matches = okB and actual == expected
                end
            end
        end
        if matches then verified = verified + 1 end
    end
    return verified
end

G.faults = {}
function G.fault(tag, err)
    G.faults[tag] = (G.faults[tag] or 0) + 1
    if G.faults[tag] <= 3 then
        pcall(client.error, "[gid][" .. tag .. "] " .. tostring(err))
    end
end

function G.mk(tbl, label)
    return function(name, ...)
        local f = tbl and tbl[name]
        if type(f) == "function" then
            local ok, e = pcall(f, ...)
            if not ok then G.fault(label .. "." .. name, e) end
            return ok
        end
        G.fault(label .. "." .. name, "API method unavailable")
        return false
    end
end
G.R, G.A, G.P = G.mk(rage, "rage"), G.mk(aa, "aa"), G.mk(plist, "plist")

function G.try(tag, fn, ...)
    local ok, a = pcall(fn, ...)
    if not ok then G.fault(tag, a) return nil end
    return a
end

local function clamp(v, a, b)
    if v < a then return a elseif v > b then return b end
    return v
end
function G.lerp(a, b, t) return a + (b - a) * t end
local function wrap180(d) return (d + 180) % 360 - 180 end
local function round(x) return math.floor(x + 0.5) end
local function irand(a, b)
    a, b = math.floor(a), math.floor(b)
    if b < a then b = a end
    return math.random(a, b)
end
G.toast = nil
G.GIDUI = {}
do
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local rgb = Color3.fromRGB
local T = {
    bg = rgb(13, 13, 17), side = rgb(17, 17, 22), card = rgb(20, 20, 26), field = rgb(24, 24, 31),
    line = rgb(33, 33, 42), sel = rgb(30, 30, 39), accent = rgb(84, 101, 245), off = rgb(38, 38, 47),
    text = rgb(232, 232, 238), sub = rgb(150, 150, 162), dim = rgb(92, 92, 105), knobOff = rgb(120, 120, 134),
    white = rgb(255, 255, 255),
}
local function font(weight)
    return Font.new("rbxasset://fonts/families/Inter.json", weight, Enum.FontStyle.Normal)
end
local F = font(Enum.FontWeight.Regular)
local FM = font(Enum.FontWeight.Medium)
local FB = font(Enum.FontWeight.Bold)

local conns = {}
local function connect(signal, fn)
    local c = signal:Connect(fn)
    conns[#conns + 1] = c
    return c
end

local LOGO_ID = "78631036205622"
local LOGO_URLS = {
    "rbxthumb://type=Asset&id=" .. LOGO_ID .. "&w=420&h=420",
    "rbxassetid://" .. LOGO_ID,
    "http://www.roblox.com/asset/?id=" .. LOGO_ID,
    "rbxthumb://type=Asset&id=" .. LOGO_ID .. "&w=150&h=150",
}
local logoGood
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
-- tries every URL form until one loads; shows "G" only if all of them fail
local function logoImage(props, parent)
    local img = new("ImageLabel", props, parent)
    img.BackgroundTransparency, img.ScaleType = 1, Enum.ScaleType.Fit
    img.Image = logoGood or LOGO_URLS[1]
    if logoGood then return img end
    task.spawn(function()
        for _, url in ipairs(LOGO_URLS) do
            img.Image = url
            for _ = 1, 15 do
                task.wait(0.2)
                local ok, loaded = pcall(function() return img.IsLoaded end)
                if ok and loaded then logoGood = url return end
            end
        end
        local t = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "G",
            TextScaled = true, TextColor3 = Color3.fromRGB(84, 101, 245), ZIndex = img.ZIndex }, img)
        t.Font = Enum.Font.GothamBold
        img.Image = ""
        pcall(client.log, "[gid] logo " .. LOGO_ID .. " did not load with any URL")
    end)
    return img
end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function stroke(o, color) return new("UIStroke", { Color = color or T.line, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
local function frame(parent, x, y, w, h, color, props)
    local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0, BackgroundColor3 = color or T.bg, BackgroundTransparency = color and 0 or 1 }, parent)
    if props then for k, v in pairs(props) do f[k] = v end end
    return f
end
local function label(parent, text, size, color, x, y, w, h, face, align)
    return new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Text = text, TextSize = size, TextColor3 = color, FontFace = face or F,
        TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end
local function button(parent, x, y, w, h, color, text)
    return new("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0, AutoButtonColor = false, Text = text or "",
        BackgroundColor3 = color or T.bg, BackgroundTransparency = color and 0 or 1, TextColor3 = T.text, TextSize = 13, FontFace = F }, parent)
end
local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function tween(o, props) TweenService:Create(o, QUICK, props):Play() end
local OPEN = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SOFT = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function soft(o, props, info) TweenService:Create(o, info or SOFT, props):Play() end
local function hover(o, normal, over)
    o.MouseEnter:Connect(function() tween(o, { BackgroundColor3 = over }) end)
    o.MouseLeave:Connect(function() tween(o, { BackgroundColor3 = normal }) end)
end

local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local Gui = Instance.new("ScreenGui")
Gui.Name = "GIDMenu"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 1000000
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = PlayerGui

-- ---------- notifications ----------
local toastHolder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(300, 400), ZIndex = 50 }, Gui)
new("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, toastHolder)
local toastRows, toastN = {}, 0
local TOAST_STYLE = {
    HIT = { rgb(120, 225, 140), "+" }, KILLED = { rgb(84, 101, 245), "X" }, MISS = { rgb(240, 95, 105), "!" },
    ["LEAK FOUND"] = { rgb(235, 190, 80), "*" }, ["AI PEEK"] = { rgb(150, 120, 255), ">" },
}
local function dropToast(row)
    local i = table.find(toastRows, row)
    if not i then return end
    table.remove(toastRows, i)
    local card = row:FindFirstChild("Card")
    if card then soft(card, { Position = UDim2.fromOffset(330, 0) }) end
    task.delay(0.22, function() row:Destroy() end)
end
G.toast = function(title, message, dur)
    if not Gui.Parent then return end
    toastN = toastN + 1
    dur = dur or 2
    local style = TOAST_STYLE[tostring(title)] or { T.accent, "G" }
    local row = new("Frame", { Size = UDim2.fromOffset(310, 48), BackgroundTransparency = 1, LayoutOrder = toastN }, toastHolder)
    local card = frame(row, 330, 0, 310, 48, T.bg, { Name = "Card", ClipsDescendants = true })
    corner(card, 6); stroke(card)
    local icon = frame(card, 10, 11, 24, 24, T.field)
    corner(icon, 12); stroke(icon, style[1])
    if style[2] == "G" then
        logoImage({ Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(20, 20) }, icon)
    else
        label(icon, style[2], 13, style[1], 0, 0, 24, 24, FB, Enum.TextXAlignment.Center)
    end
    label(card, tostring(title), 12, style[1], 44, 7, 256, 15, FB)
    label(card, tostring(message), 11, T.text, 44, 24, 256, 15)
    local progress = frame(card, 0, 46, 310, 2, style[1])
    TweenService:Create(progress, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.fromOffset(0, 2) }):Play()
    soft(card, { Position = UDim2.fromOffset(0, 0) }, OPEN)
    toastRows[#toastRows + 1] = row
    if #toastRows > 5 then dropToast(toastRows[1]) end
    task.delay(dur, function() dropToast(row) end)
end

-- ---------- window ----------
local W, H, SIDE, TOP = 800, 590, 166, 46
local Main = new("Frame", { Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundColor3 = T.bg, BorderSizePixel = 0, Active = true }, Gui)
corner(Main, 10); stroke(Main)
local scale = new("UIScale", { Scale = 1 }, Main)
local fitScale, userScale = 1, 1
local function fit()
    local v = Gui.AbsoluteSize
    if v.X > 0 and v.Y > 0 then fitScale = math.min(1, (v.X - 16) / W, (v.Y - 16) / H); scale.Scale = fitScale * userScale end
end
fit()
connect(Gui:GetPropertyChangedSignal("AbsoluteSize"), fit)

local Side = frame(Main, 0, 0, SIDE, H, T.side)
corner(Side, 10)
frame(Side, SIDE - 10, 0, 10, H, T.side)
frame(Main, SIDE, 0, 1, H, T.line)

local logo = frame(Side, 10, 8, 34, 34, rgb(12, 22, 44))
corner(logo, 7)
logoImage({ Size = UDim2.fromScale(1, 1) }, logo)
label(Side, "GID", 15, T.text, 52, 9, 110, 18, FB)
label(Side, "Roblox HvH", 10, T.sub, 52, 27, 110, 14)
frame(Side, 10, 50, SIDE - 20, 1, T.line)

local lp = game:GetService("Players").LocalPlayer
frame(Side, 10, H - 52, SIDE - 20, 1, T.line)
local avatar = new("ImageLabel", { Position = UDim2.fromOffset(12, H - 42), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = T.sel, BorderSizePixel = 0,
    Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(lp.UserId or 0) .. "&w=48&h=48" }, Side)
corner(avatar, 16)
label(Side, tostring(lp.Name or "player"), 12, T.text, 52, H - 42, 106, 16, FM)
label(Side, "gid.lua", 10, T.sub, 52, H - 25, 106, 14)

local Content = frame(Main, SIDE + 1, TOP, W - SIDE - 1, H - TOP, nil, { ClipsDescendants = true })
frame(Main, SIDE + 1, TOP, W - SIDE - 1, 1, T.line)

-- popup layer: one shared list, sub-panels, tooltip
local Shade = button(Main, 0, 0, W, H)
Shade.Visible, Shade.ZIndex = false, 10
local popups = {}
local function closePopups(keep)
    for i = #popups, 1, -1 do
        local p = popups[i]
        if p == keep then break end
        p.Visible = false
        popups[i] = nil
    end
    Shade.Visible = #popups > 0
end
connect(Shade.MouseButton1Click, function() closePopups() end)

local function localPos(obj)
    local s = scale.Scale
    local d = obj.AbsolutePosition - Main.AbsolutePosition
    return d.X / s, d.Y / s
end
local function showPopup(panel, anchor, w, h, parentPanel)
    closePopups(parentPanel)
    local x, y = localPos(anchor)
    x = math.clamp(x, 8, W - w - 8)
    y = y + 28
    if y + h > H - 8 then y = math.max(8, y - h - 34) end
    panel.Position = UDim2.fromOffset(x, y)
    panel.Size = UDim2.fromOffset(w, 0)
    panel.Visible = true
    soft(panel, { Size = UDim2.fromOffset(w, h) })
    popups[#popups + 1] = panel
    Shade.Visible = true
end

local List = button(Main, 0, 0, 150, 100, T.field)
List.Visible, List.ZIndex, List.ClipsDescendants = false, 15, true
corner(List, 7); stroke(List)
local listItems = {}
local function openList(anchor, options, isOn, pick, parentPanel)
    for i = 1, math.max(#options, #listItems) do
        local it = listItems[i]
        if not it then
            local b = button(List, 4, 4 + (i - 1) * 24, 10, 24, T.sel)
            corner(b, 5)
            local tx = label(b, "", 12, T.text, 8, 0, 10, 24)
            it = { b = b, tx = tx }
            listItems[i] = it
            connect(b.MouseButton1Click, function() if it.pick then it.pick() end end)
        end
        local opt = options[i]
        it.b.Visible = opt ~= nil
        if opt ~= nil then
            local function paint()
                local on = isOn(opt)
                it.tx.TextColor3 = on and T.accent or T.text
                it.b.BackgroundTransparency = on and 0 or 1
            end
            it.tx.Text = tostring(opt)
            paint()
            it.pick = function()
                if pick(opt) then
                    for j = 1, #options do
                        local on = isOn(options[j])
                        listItems[j].tx.TextColor3 = on and T.accent or T.text
                        listItems[j].b.BackgroundTransparency = on and 0 or 1
                    end
                else
                    closePopups(parentPanel)
                end
            end
        end
    end
    local w = math.max(130, anchor.Size.X.Offset)
    for i = 1, #options do
        listItems[i].b.Size = UDim2.fromOffset(w - 8, 24)
        listItems[i].tx.Size = UDim2.fromOffset(w - 16, 24)
    end
    showPopup(List, anchor, w, #options * 24 + 8, parentPanel)
end

local Tip = frame(Main, 0, 0, 220, 60, T.field, { Visible = false, ZIndex = 18, ClipsDescendants = true })
corner(Tip, 8); stroke(Tip)
local tipTitle = label(Tip, "", 12, T.text, 10, 6, 200, 16, FB)
local tipBody = label(Tip, "", 11, T.sub, 10, 22, 200, 34)
tipBody.TextWrapped = true
tipBody.TextYAlignment = Enum.TextYAlignment.Top
local tipToken = 0
local function tooltip(row, title, text)
    connect(row.MouseEnter, function()
        tipToken = tipToken + 1
        local token = tipToken
        task.delay(0.45, function()
            if token ~= tipToken or not row.Parent or #popups > 0 then return end
            local x, y = localPos(row)
            Tip.Position = UDim2.fromOffset(math.clamp(x + 8, 8, W - 228), math.max(8, y - 62))
            tipTitle.Text, tipBody.Text = title, text
            Tip.Size = UDim2.fromOffset(220, 0)
            Tip.Visible = true
            soft(Tip, { Size = UDim2.fromOffset(220, 60) })
        end)
    end)
    connect(row.MouseLeave, function() tipToken = tipToken + 1; Tip.Visible = false end)
end

-- ---------- one global input handler ----------
local drag -- function(pos) of whatever is being dragged
connect(UIS.InputChanged, function(input)
    if drag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then drag(input.Position) end
end)
connect(UIS.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then drag = nil end
end)
local function isPress(input) return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch end

local function makeDraggable(handle)
    connect(handle.InputBegan, function(input)
        if not isPress(input) then return end
        closePopups()
        local start, origin = input.Position, Main.Position
        drag = function(pos)
            local d = pos - start
            Main.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
        end
    end)
end
local TopBar = frame(Main, SIDE + 1, 0, W - SIDE - 1, TOP, nil, { Active = true })
makeDraggable(TopBar)
makeDraggable(frame(Side, 0, 0, SIDE, 48, nil, { Active = true }))

-- ---------- row widgets ----------
local ROW = 37
local searchRows = {}

local function handle(get, set)
    local h = {}
    function h.get() return get() end
    function h.set(_, v, silent)
        set(v)
        if not silent and h.changed then h.changed(get()) end
    end
    function h.fire() if h.changed then h.changed(get()) end end
    return h
end

local Card = {}
Card.__index = Card

local function refreshCard(card)
    local y = 0
    for i = 1, #card.rows do
        local r = card.rows[i]
        if r.shown and r.match then
            r.frame.Visible = true
            r.frame.Position = UDim2.fromOffset(0, y)
            r.sep.Visible = y > 0
            y = y + r.height
        else
            r.frame.Visible = false
        end
    end
    card.body.Size = UDim2.fromOffset(card.width, y)
    if card.holder then
        card.holder.Visible = y > 0
        card.holder.Size = UDim2.fromOffset(card.width, y + 24)
    end
    if card.onResize then card.onResize(y) end
end

function Card:row(text, height, tip)
    height = height or ROW
    local f = frame(self.body, 0, 0, self.width, height, nil, { Active = true })
    f.BackgroundColor3 = T.sel
    corner(f, 9)
    connect(f.MouseEnter, function() tween(f, { BackgroundTransparency = 0.55 }) end)
    connect(f.MouseLeave, function() tween(f, { BackgroundTransparency = 1 }) end)
    local sep = frame(f, 10, 0, self.width - 20, 1, T.line)
    local lab = label(f, text, 13, T.text, 13, 0, math.floor(self.width * 0.52), height)
    local r = { frame = f, sep = sep, label = lab, height = height, shown = true, match = true, key = string.lower(text), card = self }
    self.rows[#self.rows + 1] = r
    if self.holder then searchRows[#searchRows + 1] = r end
    if tip then tooltip(f, text, tip) end
    refreshCard(self)
    return r
end

-- extra settings sit directly under their switch
function Card:attach() return self end
-- a group of extra settings becomes its own card in the same column
function Card:folder(text) return self.page.section(text, self.side) end

function Card:new_toggle(text, default, tip)
    local r = self:row(text, ROW, tip)
    r.controlWidth = 34
    r.label.Size = UDim2.fromOffset(self.width - 90, ROW)
    local b = button(r.frame, self.width - 46, 9, 34, 19, T.off)
    corner(b, 10)
    local knob = frame(b, 3, 3, 13, 13, T.knobOff)
    corner(knob, 7)
    local state = default == true
    local function paint(animate)
        local bg, pos, col = state and T.accent or T.off, UDim2.fromOffset(state and 18 or 3, 3), state and T.white or T.knobOff
        if animate and Gui.Enabled then tween(b, { BackgroundColor3 = bg }); tween(knob, { Position = pos, BackgroundColor3 = col })
        else b.BackgroundColor3, knob.Position, knob.BackgroundColor3 = bg, pos, col end
    end
    paint(false)
    local h = handle(function() return state end, function(v) state = v == true; paint(false) end)
    connect(b.MouseButton1Click, function() state = not state; paint(true); h.fire() end)
    h.row = r
    return h
end

function Card:new_slider(text, lo, hi, default, decimals, suffix, tip)
    local r = self:row(text, ROW, tip)
    local boxW, trackW = 46, math.floor(self.width * 0.32)
    r.controlWidth = boxW + trackW + 10
    local box = new("TextBox", { Position = UDim2.fromOffset(self.width - boxW - 12, 7), Size = UDim2.fromOffset(boxW, 23), BackgroundColor3 = T.field, BorderSizePixel = 0,
        TextColor3 = T.text, TextSize = 11, FontFace = FM, ClearTextOnFocus = true, Text = "" }, r.frame)
    corner(box, 6); stroke(box)
    local hit = button(r.frame, self.width - boxW - trackW - 22, 6, trackW, 25)
    local track = frame(hit, 0, 11, trackW, 3, T.off)
    local fill = frame(track, 0, 0, 0, 3, T.accent)
    local knob = frame(track, 0, -4, 11, 11, T.white)
    corner(knob, 6)
    local value = tonumber(default) or lo
    local mult = 10 ^ (decimals or 0)
    local function paint(animate)
        local rel = hi > lo and (value - lo) / (hi - lo) or 0
        if animate then
            tween(fill, { Size = UDim2.new(rel, 0, 1, 0) })
            tween(knob, { Position = UDim2.new(rel, -5, 0, -4) })
        else
            fill.Size = UDim2.new(rel, 0, 1, 0)
            knob.Position = UDim2.new(rel, -5, 0, -4)
        end
        box.Text = tostring(value) .. (suffix or "")
    end
    local grow = new("UIScale", { Scale = 1 }, knob)
    local function assign(v)
        v = tonumber(v)
        if not v or v ~= v then return end
        value = math.floor(math.clamp(v, lo, hi) * mult + 0.5) / mult
        paint(Main.Visible)
    end
    paint(false)
    local h = handle(function() return value end, assign)
    local function fromPos(pos)
        local width = track.AbsoluteSize.X
        if width <= 0 then return end
        local before = value
        assign(lo + (hi - lo) * math.clamp((pos.X - track.AbsolutePosition.X) / width, 0, 1))
        if value ~= before then h.fire() end
    end
    connect(hit.InputBegan, function(input)
        if isPress(input) then drag = fromPos; tween(grow, { Scale = 1.4 }); fromPos(input.Position) end
    end)
    connect(box.FocusLost, function()
        local typed = tonumber((box.Text:gsub(",", "."):match("%-?[%d%.]+")))
        if typed then assign(typed); h.fire() else paint() end
    end)
    connect(UIS.InputEnded, function(input)
        if isPress(input) and grow.Scale ~= 1 then tween(grow, { Scale = 1 }) end
    end)
    h.row = r
    return h
end

local function fieldButton(r, width, x)
    local b = button(r.frame, x, 6, width, 25, T.field)
    corner(b, 6); stroke(b)
    hover(b, T.field, T.sel)
    local tx = label(b, "", 12, T.text, 9, 0, width - 28, 25)
    label(b, "v", 10, T.sub, width - 17, -1, 10, 25, FM)
    return b, tx
end

function Card:new_combobox(text, options, default, tip)
    local r = self:row(text, ROW, tip)
    local width = math.floor(self.width * 0.45)
    r.controlWidth = width
    local b, tx = fieldButton(r, width, self.width - width - 12)
    local current = default or options[1]
    tx.Text = tostring(current)
    local h = handle(function() return current end, function(v)
        if table.find(options, v) then current = v; tx.Text = tostring(v) end
    end)
    connect(b.MouseButton1Click, function()
        openList(b, options, function(o) return o == current end, function(o)
            current = o; tx.Text = tostring(o); h.fire(); return false
        end, self.parentPanel)
    end)
    h.row = r
    return h
end

-- multi-select dropdown; returns one boolean handle per item
function Card:new_multi(text, items, tip)
    local r = self:row(text, ROW, tip)
    local width = math.floor(self.width * 0.45)
    r.controlWidth = width
    local b, tx = fieldButton(r, width, self.width - width - 12)
    local names, state, handles = {}, {}, {}
    local function paint()
        local on = {}
        for _, n in ipairs(names) do if state[n] then on[#on + 1] = n end end
        tx.Text = #on > 0 and table.concat(on, ", ") or "None"
    end
    for i, item in ipairs(items) do
        local name = item[1]
        names[i], state[name] = name, item[2] == true
        handles[i] = handle(function() return state[name] end, function(v) state[name] = v == true; paint() end)
    end
    paint()
    connect(b.MouseButton1Click, function()
        openList(b, names, function(n) return state[n] end, function(n)
            state[n] = not state[n]; paint(); handles[table.find(names, n)].fire(); return true
        end, self.parentPanel)
    end)
    return handles
end

function Card:new_textbox(text, placeholder, default, tip)
    local r = self:row(text, ROW, tip)
    local width = math.floor(self.width * 0.52)
    r.controlWidth = width
    local box = new("TextBox", { Position = UDim2.fromOffset(self.width - width - 12, 6), Size = UDim2.fromOffset(width, 25), BackgroundColor3 = T.field, BorderSizePixel = 0,
        TextColor3 = T.text, PlaceholderColor3 = T.dim, PlaceholderText = placeholder or "", TextSize = 11, FontFace = F, ClearTextOnFocus = false, ClipsDescendants = true, Text = default or "" }, r.frame)
    corner(box, 6); stroke(box)
    local h = handle(function() return box.Text end, function(v) box.Text = tostring(v or "") end)
    connect(box.FocusLost, function() h.fire() end)
    h.row = r
    return h
end

function Card:new_keybind(text, mode, key, tip)
    local r = self:row(text, ROW, tip)
    r.controlWidth = 124
    local keyB = button(r.frame, self.width - 136, 6, 56, 25, T.field)
    local modeB = button(r.frame, self.width - 74, 6, 62, 25, T.field)
    corner(keyB, 6); stroke(keyB); corner(modeB, 6); stroke(modeB)
    hover(keyB, T.field, T.sel); hover(modeB, T.field, T.sel)
    keyB.TextSize, modeB.TextSize, modeB.TextColor3 = 11, 11, T.sub
    local keyName, bindMode, capture = key or "", mode or "Hold", nil
    local function paint() keyB.Text = capture and "..." or (keyName ~= "" and keyName or "None"); modeB.Text = bindMode end
    paint()
    local h = handle(function() return { key = keyName, mode = bindMode } end, function(v)
        if type(v) == "string" then keyName = v
        elseif type(v) == "table" then
            if type(v.key) == "string" then keyName = v.key end
            if v.mode == "Hold" or v.mode == "Toggle" or v.mode == "Always" then bindMode = v.mode end
        end
        paint()
    end)
    function h.state() return keyName, bindMode end
    connect(keyB.MouseButton1Click, function()
        if capture then return end
        capture = UIS.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
            local name = input.KeyCode.Name
            if name == "Unknown" then return end
            keyName = (name == "Escape") and "" or name
            capture:Disconnect(); capture = nil
            paint(); h.fire()
        end)
        paint()
    end)
    connect(modeB.MouseButton1Click, function()
        bindMode = bindMode == "Hold" and "Toggle" or (bindMode == "Toggle" and "Always" or "Hold")
        paint(); h.fire()
    end)
    h.row = r
    return h
end

function Card:new_button(text, callback, tip)
    local r = self:row(text, ROW, tip)
    r.label.Visible = false
    local b = button(r.frame, 10, 5, self.width - 20, 27, T.field, text)
    corner(b, 6); stroke(b)
    b.TextSize, b.FontFace, b.TextTruncate = 12, FM, Enum.TextTruncate.AtEnd
    hover(b, T.field, T.sel)
    connect(b.MouseButton1Click, function()
        b.BackgroundColor3 = T.accent
        tween(b, { BackgroundColor3 = T.field })
        local ok, err = pcall(callback)
        if not ok then warn("[gid] " .. tostring(err)) end
    end)
    local card = self
    return { Destroy = function()
        local i = table.find(card.rows, r)
        if i then table.remove(card.rows, i) end
        local j = table.find(searchRows, r)
        if j then table.remove(searchRows, j) end
        r.frame:Destroy()
        refreshCard(card)
    end }
end

function Card:new_label(text)
    local r = self:row(text, ROW)
    r.label.Size = UDim2.fromOffset(self.width - 26, ROW)
    r.label.TextColor3, r.label.TextSize, r.label.TextWrapped = T.sub, 11, true
    return r.label
end

local function setShown(h, shown)
    local r = h.row
    if r.shown ~= shown then r.shown = shown; refreshCard(r.card) end
end

-- ---------- navigation ----------
local COLW = math.floor((W - SIDE - 1 - 36) / 2)
local pages, current = {}, nil
local groups = {}
local SLIDE = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function slide(o, props, animate)
    if animate then TweenService:Create(o, SLIDE, props):Play()
    else for k, v in pairs(props) do o[k] = v end end
end
local function layoutNav(animate)
    local y = 58
    for _, g in ipairs(groups) do
        slide(g.header, { Position = UDim2.fromOffset(0, y) }, animate)
        y = y + 24
        local h = g.open and g.count * 34 or 0
        slide(g.holder, { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(SIDE, h) }, animate)
        -- the tabs slide out to the left and fade while the list closes
        slide(g.inner, { Position = UDim2.fromOffset(g.open and 0 or -40, 0) }, animate)
        for _, p in ipairs(g.pages) do
            slide(p.text, { TextTransparency = g.open and 0 or 1 }, animate)
            slide(p.icon, { ImageTransparency = g.open and 0 or 1 }, animate)
        end
        slide(g.arrow, { Rotation = g.open and 90 or 0 }, animate)
        y = y + h + 4
    end
end

local function selectPage(page)
    closePopups()
    Tip.Visible = false
    for _, p in ipairs(pages) do
        local on = p == page
        p.frame.Visible = on
        if on and p ~= current then
            p.frame.Position = UDim2.fromOffset(0, 22)
            soft(p.frame, { Position = UDim2.fromOffset(0, 0) })
        end
        tween(p.button, { BackgroundTransparency = on and 0 or 1 })
        p.icon.ImageColor3 = on and T.accent or T.sub
    end
    current = page
end

-- clicking the caption folds its tabs away, clicking again brings them back
local function group(text)
    local header = button(Side, 0, 0, SIDE, 22)
    label(header, text, 10, T.dim, 14, 0, 120, 22, FM)
    local arrow = label(header, ">", 11, T.dim, SIDE - 28, 0, 14, 22, FM, Enum.TextXAlignment.Center)
    local holder = frame(Side, 0, 0, SIDE, 0, nil, { ClipsDescendants = true })
    local inner = frame(holder, 0, 0, SIDE, 200)
    local g = { header = header, arrow = arrow, holder = holder, inner = inner, open = true, count = 0, pages = {} }
    groups[#groups + 1] = g
    connect(header.MouseButton1Click, function()
        closePopups()
        g.open = not g.open
        layoutNav(true)
    end)
    layoutNav(false)
end

local function column(parent, x)
    local s = new("ScrollingFrame", { Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(COLW, H - TOP - 16), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = T.off, CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y }, parent)
    new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, s)
    connect(s:GetPropertyChangedSignal("CanvasPosition"), function() closePopups(); Tip.Visible = false end)
    return s
end

local function page(name, icon)
    local f = frame(Content, 0, 0, W - SIDE - 1, H - TOP, nil, { Visible = false })
    local g = groups[#groups]
    local b = button(g.inner, 6, g.count * 34, SIDE - 12, 31, T.sel)
    b.BackgroundTransparency = 1
    corner(b, 7)
    local img = new("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(9, 8), Size = UDim2.fromOffset(15, 15), Image = icon, ImageColor3 = T.sub }, b)
    local text = label(b, name, 13, T.text, 34, 0, 110, 31)
    local p = { frame = f, button = b, icon = img, text = text, columns = { column(f, 12), column(f, 24 + COLW) }, order = 0 }
    pages[#pages + 1] = p
    g.count = g.count + 1
    g.pages[#g.pages + 1] = p
    layoutNav(false)
    connect(b.MouseButton1Click, function() selectPage(p) end)
    connect(b.MouseEnter, function() if current ~= p then tween(b, { BackgroundTransparency = 0.5 }) end end)
    connect(b.MouseLeave, function() if current ~= p then tween(b, { BackgroundTransparency = 1 }) end end)
    function p.section(title, side)
        p.order = p.order + 1
        local holder = frame(p.columns[side == "Right" and 2 or 1], 0, 0, COLW, 24, nil, { LayoutOrder = p.order })
        label(holder, string.upper(title), 10, T.dim, 12, 4, COLW - 20, 16, FM)
        local body = frame(holder, 0, 24, COLW, 0, T.card)
        corner(body, 9); stroke(body)
        return setmetatable({ holder = holder, body = body, width = COLW, rows = {}, page = p, side = side }, Card)
    end
    if not current then selectPage(p) end
    return p
end

-- ---------- top bar ----------
local saveB = button(TopBar, 10, 9, 30, 28, T.field)
corner(saveB, 6); stroke(saveB)
new("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(14, 14), Image = "rbxassetid://7733793319", ImageColor3 = T.text }, saveB)

local function topDrop(x, width, options, default, onPick)
    local b = button(TopBar, x, 9, width, 28, T.field)
    corner(b, 6); stroke(b)
    local tx = label(b, default, 13, T.text, 11, 0, width - 32, 28)
    label(b, "v", 10, T.sub, width - 19, -1, 10, 28, FM)
    local value = default
    local function set(v) value = v; tx.Text = v end
    connect(b.MouseButton1Click, function()
        openList(b, options, function(o) return o == value end, function(o) set(o); onPick(o); return false end)
    end)
    return set
end

local searchBox = new("TextBox", { Position = UDim2.fromOffset(W - SIDE - 1 - 176, 9), Size = UDim2.fromOffset(164, 28), BackgroundColor3 = T.field, BorderSizePixel = 0,
    TextColor3 = T.text, PlaceholderColor3 = T.dim, PlaceholderText = "Search", TextSize = 12, FontFace = F, ClearTextOnFocus = false, Text = "" }, TopBar)
corner(searchBox, 6); stroke(searchBox)
connect(searchBox:GetPropertyChangedSignal("Text"), function()
    local q = string.lower(searchBox.Text)
    closePopups()
    local touched = {}
    for _, r in ipairs(searchRows) do
        r.match = q == "" or string.find(r.key, q, 1, true) ~= nil
        touched[r.card] = true
    end
    for card in pairs(touched) do refreshCard(card) end
end)

-- ---------- open / close ----------
local function setCursor(unlocked)
    pcall(function() if unlocked then input.unlock_cursor() else input.lock_cursor() end end)
end
local open = true
local token = 0
local home = Main.Position
local CLOSE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local function lowered(p) return UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + 40) end
local function animateOpen()
    Main.Visible = true
    scale.Scale = fitScale * userScale * 0.85
    Main.Position = lowered(home)
    soft(scale, { Scale = fitScale * userScale }, OPEN)
    soft(Main, { Position = home }, OPEN)
end
local function toggleMenu()
    open = not open
    token = token + 1
    local mine = token
    closePopups()
    Tip.Visible, drag = false, nil
    setCursor(open)
    if open then
        animateOpen()
    else
        -- remember where the window was, also if it was dragged
        home = Main.Position
        soft(scale, { Scale = fitScale * userScale * 0.85 }, CLOSE)
        soft(Main, { Position = lowered(home) }, CLOSE)
        task.delay(0.17, function()
            if mine == token then Main.Visible = false end
        end)
    end
end
connect(UIS.InputBegan, function(input)
    if (input.KeyCode == Enum.KeyCode.RightShift or input.KeyCode == Enum.KeyCode.Insert) and not UIS:GetFocusedTextBox() then
        if G.GIDUI.editing and G.GIDUI.editing() then G.GIDUI.exitEdit() else toggleMenu() end
    end
end)
-- touch devices have no RightShift: a small floating button
if UIS.TouchEnabled and not UIS.KeyboardEnabled then
    local b = button(Gui, 12, 80, 44, 44, T.side, "GID")
    corner(b, 22); stroke(b)
    connect(b.MouseButton1Click, toggleMenu)
end
setCursor(true)
animateOpen()

-- ---------- crosshair HUD ----------
local Hud = Instance.new("ScreenGui")
Hud.Name = "GIDHud"
Hud.ResetOnSpawn = false
Hud.IgnoreGuiInset = true
Hud.DisplayOrder = 999999
Hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Hud.Parent = PlayerGui
local hudBox = frame(Hud, 0, 0, 200, 150, nil, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.5) })
local ORDER = { "title", "dt", "res", "state", "inv", "dmg", "baim", "safe" }
local hudRows = {}
for _, key in ipairs(ORDER) do
    local title = key == "title"
    local t = new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.fromOffset(200, title and 16 or 13),
        Text = "", TextSize = title and 14 or 11, FontFace = FB, TextColor3 = T.white, TextTransparency = 1, TextStrokeTransparency = 1, Visible = false }, hudBox)
    hudRows[key] = { t = t, on = false, h = title and 16 or 13, token = 0 }
end
local bar = frame(hudBox, 0, 0, 36, 3, T.off, { AnchorPoint = Vector2.new(0.5, 0), Visible = false })
corner(bar, 2)
local barFill = frame(bar, 0, 0, 0, 3, T.accent)
corner(barFill, 2)

local function hudLayout()
    local y = 20
    for _, key in ipairs(ORDER) do
        local r = hudRows[key]
        if r.on then
            soft(r.t, { Position = UDim2.new(0.5, 0, 0, y) })
            y = y + r.h
            if key == "dt" then
                soft(bar, { Position = UDim2.new(0.5, 0, 0, y) })
                y = y + 6
            end
        end
    end
end

-- values: key -> { text, color }; a missing key slides out
local function hud(values, charge)
    local changed = false
    for _, key in ipairs(ORDER) do
        local r, v = hudRows[key], values and values[key]
        if v then
            if r.t.Text ~= v[1] then r.t.Text = v[1] end
            if r.color ~= v[2] then r.color = v[2]; tween(r.t, { TextColor3 = v[2] }) end
        end
        local on = v ~= nil
        if on ~= r.on then
            r.on, changed = on, true
            r.token = r.token + 1
            local mine = r.token
            if on then
                r.t.Visible = true
                soft(r.t, { TextTransparency = 0, TextStrokeTransparency = 0.5 })
            else
                soft(r.t, { TextTransparency = 1, TextStrokeTransparency = 1 })
                task.delay(0.22, function() if mine == r.token then r.t.Visible = false end end)
            end
        end
    end
    if changed then hudLayout() end
    bar.Visible = hudRows.dt.on
    if charge and bar.Visible then tween(barFill, { Size = UDim2.fromScale(charge, 1), BackgroundColor3 = charge >= 1 and T.accent or Color3.fromRGB(235, 160, 70) }) end
end

-- Lightweight top-right watermark and active-keybind HUD. Both are updated by
-- the existing four-tick HUD routine; they do not create their own frame loop.
local watermarkBox = frame(Hud, 0, 0, 0, 30, T.bg, {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), ZIndex = 20,
    AutomaticSize = Enum.AutomaticSize.X,
})
corner(watermarkBox, 6); stroke(watermarkBox, T.line)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }, watermarkBox)
new("UIPadding", { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) }, watermarkBox)
local function wmText(order, color, face, size)
    return new("TextLabel", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30),
        Text = "", TextSize = size or 12, TextColor3 = color, FontFace = face or FM, LayoutOrder = order, ZIndex = 22 }, watermarkBox)
end
local function wmSep(order) frame(watermarkBox, 0, 0, 1, 14, T.line, { LayoutOrder = order, ZIndex = 22 }) end
logoImage({ Size = UDim2.fromOffset(22, 22), LayoutOrder = 1, ZIndex = 22 }, watermarkBox)
wmSep(2); local wmUser = wmText(3, T.text)
wmSep(4); local wmPing = wmText(5, T.sub)
wmSep(6); local wmFps = wmText(7, T.sub)
wmSep(8); local wmTime = wmText(9, T.sub)

local hotkeyBox = frame(Hud, 0, 0, 190, 28, T.bg, {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 54), ZIndex = 20, ClipsDescendants = true,
})
corner(hotkeyBox, 6); stroke(hotkeyBox, T.line)
local hotkeyHeader = label(hotkeyBox, "Keybinds", 12, T.text, 0, 0, 190, 27, FB, Enum.TextXAlignment.Center)
hotkeyHeader.ZIndex = 22
frame(hotkeyBox, 0, 27, 190, 1, T.accent, { ZIndex = 22 })
local hotkeyRows = {}
for i = 1, 7 do
    local row = frame(hotkeyBox, 0, 31 + (i - 1) * 21, 190, 20, nil, { ZIndex = 21, Visible = false })
    local name = label(row, "", 11, T.text, 10, 0, 120, 20, FM)
    local key = label(row, "", 10, T.sub, 120, 0, 60, 20, FM, Enum.TextXAlignment.Right)
    name.ZIndex, key.ZIndex = 22, 22
    hotkeyRows[i] = { frame = row, name = name, key = key }
end
hotkeyBox.Visible = false

local function setWatermark(visible, username, ping, version)
    watermarkBox.Visible = visible == true
    if not watermarkBox.Visible then return end
    wmUser.Text = tostring(username or "player")
    wmPing.Text = math.floor(tonumber(ping) or 0) .. " ms"
    local ok, ft = pcall(globals.frametime)
    wmFps.Text = ((ok and tonumber(ft) and ft > 0) and math.floor(1 / ft + 0.5) or "--") .. " fps"
    local okT, t = pcall(os.date, "%H:%M")
    wmTime.Text = okT and tostring(t) or tostring(version)
end

local hotkeyCount = -1
local function setHotkeys(visible, entries)
    local count = visible and type(entries) == "table" and math.min(#entries, #hotkeyRows) or 0
    for i = 1, count do
        hotkeyRows[i].name.Text = tostring(entries[i].name or "Bind")
        hotkeyRows[i].key.Text = "[" .. tostring(entries[i].key or "on") .. "]"
    end
    if count == hotkeyCount then return end
    hotkeyCount = count
    for i, row in ipairs(hotkeyRows) do row.frame.Visible = i <= count end
    if count > 0 then
        hotkeyBox.Visible = true
        soft(hotkeyBox, { Size = UDim2.fromOffset(190, 34 + count * 21) })
    else
        soft(hotkeyBox, { Size = UDim2.fromOffset(190, 0) })
        task.delay(0.22, function() if hotkeyCount == 0 then hotkeyBox.Visible = false end end)
    end
end

local editing = false
do
    local KEY = "gid_layout"
    local function element(name, obj, w, h)
        return { name = name, obj = obj, w = w, h = h, home = obj.Position, s = 1 }
    end
    local list = {
        element("hud", hudBox, 170, 130),
        element("watermark", watermarkBox, 330, 30),
        element("hotkeys", hotkeyBox, 190, 181),
        element("notify", toastHolder, 300, 100),
        element("menu", Main, W, H),
    }
    local scales = {
        hud = new("UIScale", { Scale = 1 }, hudBox),
        watermark = new("UIScale", { Scale = 1 }, watermarkBox),
        hotkeys = new("UIScale", { Scale = 1 }, hotkeyBox),
        notify = new("UIScale", { Scale = 1 }, toastHolder),
    }
    local TITLES = { hud = "HUD", watermark = "WATERMARK", hotkeys = "HOTKEYS", notify = "NOTIFICATIONS", menu = "MENU" }

    local function setScale(e, v)
        e.s = math.floor(math.clamp(v, 0.5, 2) * 20 + 0.5) / 20
        if e.name == "menu" then
            userScale = e.s
            scale.Scale = fitScale * userScale
        else
            scales[e.name].Scale = e.s
        end
    end
    local function place(e, fx, fy)
        e.fx, e.fy = math.clamp(fx, 0, 1), math.clamp(fy, 0, 1)
        e.obj.Position = UDim2.fromScale(e.fx, e.fy)
        if e.name == "menu" then home = e.obj.Position end
    end

    local function saveLayout()
        local parts = {}
        for _, e in ipairs(list) do
            parts[#parts + 1] = string.format("%s=%s,%s,%.2f", e.name, e.fx and string.format("%.4f", e.fx) or "-", e.fy and string.format("%.4f", e.fy) or "-", e.s)
        end
        G.DB_STORE.writeCopies({ KEY }, table.concat(parts, ";"))
    end
    local ok, stored = G.DB_STORE.readSafe(KEY)
    if ok and type(stored) == "string" then
        for name, fx, fy, sc in string.gmatch(stored, "(%a+)=([^,;]+),([^,;]+),([%d%.]+)") do
            for _, e in ipairs(list) do
                if e.name == name then
                    if tonumber(fx) and tonumber(fy) then place(e, tonumber(fx), tonumber(fy)) end
                    setScale(e, tonumber(sc) or 1)
                end
            end
        end
    end

    local Edit = Instance.new("ScreenGui")
    Edit.Name = "GIDEdit"
    Edit.ResetOnSpawn = false
    Edit.IgnoreGuiInset = true
    Edit.DisplayOrder = 1000001
    Edit.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    Edit.Enabled = false
    Edit.Parent = PlayerGui

    local function refresh(e)
        local b = e.box
        b.AnchorPoint = e.obj.AnchorPoint
        b.Position = e.obj.Position
        local s = e.s * (e.name == "menu" and fitScale or 1)
        b.Size = UDim2.fromOffset(e.w * s, e.h * s)
        b.Text = TITLES[e.name] .. "  " .. math.floor(e.s * 100 + 0.5) .. "%"
    end

    local exit
    -- the menu box goes first so the small boxes stay on top of it
    for i = #list, 1, -1 do
        local e = list[i]
        local b = button(Edit, 0, 0, 10, 10, T.accent)
        b.BackgroundTransparency, b.TextSize, b.FontFace = 0.8, 13, FB
        corner(b, 8); stroke(b, T.accent)
        e.box = b
        connect(b.InputBegan, function(input)
            if not isPress(input) then return end
            local start, view = input.Position, Edit.AbsoluteSize
            local origin = e.obj.Position
            local ox = origin.X.Scale * view.X + origin.X.Offset
            local oy = origin.Y.Scale * view.Y + origin.Y.Offset
            drag = function(pos)
                place(e, (ox + pos.X - start.X) / view.X, (oy + pos.Y - start.Y) / view.Y)
                refresh(e)
            end
        end)
        connect(b.InputChanged, function(input)
            if input.UserInputType == Enum.UserInputType.MouseWheel then
                setScale(e, e.s + (input.Position.Z > 0 and 0.05 or -0.05))
                refresh(e)
            end
        end)
        -- right click: back to the default place and size
        connect(b.MouseButton2Click, function()
            e.fx, e.fy = nil, nil
            e.obj.Position = e.home
            if e.name == "menu" then home = e.home end
            setScale(e, 1)
            refresh(e)
        end)
    end

    local bar_ = button(Edit, 0, 0, 440, 40, T.side)
    bar_.AnchorPoint, bar_.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 60)
    corner(bar_, 9); stroke(bar_)
    label(bar_, "Drag to move  |  Wheel to resize  |  Right click to reset", 11, T.sub, 12, 0, 330, 40)
    local done = button(bar_, 352, 6, 80, 28, T.accent, "Done")
    corner(done, 6)

    exit = function()
        if not editing then return end
        editing, drag = false, nil
        Edit.Enabled = false
        saveLayout()
        open = true
        setCursor(true)
        animateOpen()
    end
    connect(done.MouseButton1Click, function() exit() end)

    G.GIDUI.editPositions = function()
        if editing then return end
        closePopups()
        Tip.Visible = false
        editing, open = true, false
        token = token + 1
        Main.Visible = false
        Edit.Enabled = true
        for _, e in ipairs(list) do refresh(e) end
        setCursor(true)
    end
    G.GIDUI.exitEdit = exit
    G.GIDUI.editing = function() return editing end
    G.GIDUI.editGui = Edit
end

G.GIDUI.hud = hud
G.GIDUI.watermark = setWatermark
G.GIDUI.hotkeys = setHotkeys
G.GIDUI.hudColors = { white = T.white, accent = T.accent, sub = T.sub, green = Color3.fromRGB(130, 230, 140), orange = Color3.fromRGB(235, 160, 70), red = Color3.fromRGB(240, 95, 105) }
G.GIDUI.page = page
G.GIDUI.group = group
G.GIDUI.topDrop = topDrop
G.GIDUI.saveButton = saveB
G.GIDUI.setShown = setShown
G.GIDUI.connect = connect
G.GIDUI.isOpen = function() return open end
G.GIDUI.destroy = function()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    setCursor(false)
    Gui:Destroy()
    Hud:Destroy()
    G.GIDUI.editGui:Destroy()
end
end

function G.getPingMs()
    local lp = Players.LocalPlayer
    if lp and type(lp.GetNetworkPing) == "function" then
        local ok, p = pcall(lp.GetNetworkPing, lp)
        if ok and type(p) == "number" and p >= 0 then
            return clamp(round(p * 1000), 1, 2000)
        end
    end
    local lat = tonumber(G.try("lat", client.latency))
    if lat and lat > 0 then return clamp(round(lat * 1000), 1, 2000) end
    return 75
end

G.U, G.KBH, G.C, G.B, G.RAW = {}, {}, {}, {}, {}
G.KB = {}
G.bindState = {}
G.save = { dirty = false, at = 0 }
function G.markDirty() G.save.dirty, G.save.at = true, os.clock() end

G.KEY_ALIASES = {
    CONTROL = "LeftControl", CTRL = "LeftControl", LCTRL = "LeftControl", RCTRL = "RightControl",
    SHIFT = "LeftShift", LSHIFT = "LeftShift", RSHIFT = "RightShift", ALT = "LeftAlt",
    SPACEBAR = "Space", ESC = "Escape", ENTER = "Return",
}

function G.add(key, h)
    G.U[key] = h
    G.C[key] = h.get()
    h.changed = function(v) G.C[key] = v; G.markDirty() end
    return h
end

function G.addKb(key, h)
    G.U[key], G.KBH[key], G.KB[key] = h, h, true
    G.bindState[key] = { down = false, toggled = false }
    h.changed = G.markDirty
    return h
end

G.NORMC = {}
function G.normKey(name)
    local n = G.NORMC[name]
    if n == nil then
        local up = string.upper(name)
        if name == "" or up == "NONE" or up == "UNKNOWN" then n = false
        else n = G.KEY_ALIASES[up] or (#name == 1 and up or name) end
        G.NORMC[name] = n
    end
    return n
end

function G.keyDown(key)
    local ok, down = pcall(input.is_key_down, key)
    return ok and down == true
end

function G.typingNow()
    local ok, typing = pcall(input.is_typing)
    return ok and typing == true
end

function G.pollBinds()
    local blocked = G.typingNow()
    for key, h in pairs(G.KBH) do
        local name, mode = h.state()
        local norm = G.normKey(name)
        local down = (not blocked) and norm ~= false and G.keyDown(norm) or false
        local st = G.bindState[key]
        if mode == "Toggle" then
            if down and not st.down then st.toggled = not st.toggled end
            G.B[key] = st.toggled
        else
            G.B[key] = mode == "Always" or down
        end
        st.down, G.RAW[key] = down, down
    end
end

function G.K(key) return G.B[key] == true end

G.GIDUI.group("AIMBOT")
G.pRage = G.GIDUI.page("Rage", "rbxassetid://7733765307")
G.pAA = G.GIDUI.page("Anti-Aim", "rbxassetid://7733774602")
G.pRes = G.GIDUI.page("Resolver", "rbxassetid://7733949149")
G.GIDUI.group("COMMON")
G.pMisc = G.GIDUI.page("Misc", "rbxassetid://7733919017")
G.pCfg = G.GIDUI.page("Configs", "rbxassetid://7733793319")

-- ---------------- Rage ----------------
G.sMain = G.pRage.section("Main", "Left")
G.add("rage_on", G.sMain:new_toggle("Enabled", true))
G.add("target", G.sMain:new_combobox("Target", { "Highest damage", "Near crosshair", "Best hitchance", "Cycle" }, "Highest damage"))
G.hStop = G.add("autostop", G.sMain:new_toggle("Quick Stop", true, "Stops you before a shot is possible"))
G.oStop = G.sMain:attach(G.hStop.row)
G.add("stop_mode", G.oStop:new_combobox("Stop Method", { "Hard", "Brake", "Keys" }, "Hard"))
G.add("stop_max", G.oStop:new_slider("Max hold (x0.1s)", 5, 40, 15, 0))
G.add("stop_release", G.oStop:new_slider("Free after shot (x10ms)", 0, 100, 35, 0))
G.add("smart_hb", G.sMain:new_toggle("Adaptive Hitboxes", true))
G.add("prio_lethal", G.sMain:new_toggle("Prioritize Lethal", true))

G.sSel = G.pRage.section("Selection", "Left")
G.hb = G.sSel:new_multi("Hitboxes", { { "Head", true }, { "Chest", true }, { "Stomach", true }, { "Legs", true }, { "Arms", false } },
    "Body parts that the aimbot will recognize and aim for")
G.add("hb_head", G.hb[1]); G.add("hb_chest", G.hb[2]); G.add("hb_pelvis", G.hb[3]); G.add("hb_legs", G.hb[4]); G.add("hb_arms", G.hb[5])
G.hMp = G.add("mp_on", G.sSel:new_toggle("Multipoint", true))
G.add("mp_scale", G.sSel:attach(G.hMp.row):new_slider("Point Scale", 20, 100, 90, 0, "%"))
G.GROUPS = { "Sniper", "Pistol", "Other" }
G.GDEF = { Sniper = { 100, 45 }, Pistol = { 70, 40 }, Other = { 70, 40 } }
G.GK, G.hcRows, G.dmgRows = {}, {}, {}
for _, g in ipairs(G.GROUPS) do
    G.GK[g] = { dmg = "dmg_" .. g, hc = "hc_" .. g }
    G.hcRows[g] = G.add(G.GK[g].hc, G.sSel:new_slider("Hit Chance", 1, 100, G.GDEF[g][2], 0, "%"))
end
for _, g in ipairs(G.GROUPS) do
    G.dmgRows[g] = G.add(G.GK[g].dmg, G.sSel:new_slider("Min Damage", 1, 100, G.GDEF[g][1], 0))
end
G.oHc = G.sSel:folder("Hit Chance Options")
G.add("nospread", G.oHc:new_toggle("NoSpread server: 1%", true))
G.add("hc_auto", G.oHc:new_toggle("Auto-tune", true))
G.add("hc_max_bump", G.oHc:new_slider("Auto-tune max", 0, 30, 14, 0, "%"))

G.sOther = G.pRage.section("Other", "Right")
G.hDt = G.add("dt_assist", G.sOther:new_toggle("Double Tap Assist", false, "Manual second shot when the menu DT is off"))
G.oDt = G.sOther:attach(G.hDt.row)
G.add("dt_hc", G.oDt:new_slider("DT Hit Chance", 1, 100, 60, 0, "%"))
G.add("dt_speed", G.oDt:new_slider("DT Max Speed", 0, 40, 6, 0))
G.hLc = G.add("lc_break", G.sOther:new_toggle("Break Lag-Comp", true, "Teleport when you peek with fake lag"))
G.oLc = G.sOther:attach(G.hLc.row)
G.add("lc_speed", G.oLc:new_slider("Teleport Speed", 5, 60, 14, 0))
G.add("lc_cd", G.oLc:new_slider("Teleport CD (ms)", 200, 3000, 800, 0))
G.add("lethal_dmg", G.sOther:new_toggle("Min Damage = Enemy HP", true))

G.add("hc_lethal", G.sOther:new_slider("Lethal HC Relief", 0, 30, 10, 0, "%"))
G.add("hc_air", G.sOther:new_slider("Air Target HC Bonus", 0, 20, 5, 0, "%"))

G.sPeek = G.pRage.section("AI Peek", "Right")
G.addKb("k_peek", G.sPeek:new_keybind("AI Peek", "Hold", "V"))
G.add("pk_dist", G.sPeek:new_slider("Peek Distance", 3, 14, 8, 0))
G.add("pk_draw", G.sPeek:new_toggle("Draw Peek Radius", true))
G.add("pk_move", G.sPeek:new_combobox("Peek Movement", { "Auto", "Humanoid", "Keys", "Velocity", "CFrame" }, "Auto"))

G.sBody = G.pRage.section("Body Aim", "Right")
G.hAb = G.add("auto_baim", G.sBody:new_toggle("On Low HP", true))
G.add("baim_hp", G.sBody:attach(G.hAb.row):new_slider("Baim HP", 1, 100, 40, 0))
G.add("lethal_baim", G.sBody:new_toggle("If Lethal", true))
G.add("baim_air", G.sBody:new_toggle("Airborne Enemies", true))

G.sOv = G.pRage.section("Overrides", "Right")
G.addKb("k_mindmg", G.sOv:new_keybind("Min Damage", "Toggle", "E"))
G.add("ov_dmg", G.sOv:new_slider("Override Value", 1, 100, 10, 0))
G.addKb("k_baim", G.sOv:new_keybind("Force Baim", "Toggle", "B"))
G.addKb("k_safe", G.sOv:new_keybind("Safe Point", "Toggle", "N"))

G.scope = "Auto"
G.shownGroup = nil
G.S_group = function() return "Other" end
function G.showGroup(g)
    if g == G.shownGroup then return end
    G.shownGroup = g
    for _, name in ipairs(G.GROUPS) do
        G.GIDUI.setShown(G.hcRows[name], name == g)
        G.GIDUI.setShown(G.dmgRows[name], name == g)
    end
end
G.syncScope = nil
G.showGroup("Other")
G.GIDUI.topDrop(176, 110, { "Auto", "Sniper", "Pistol", "Other" }, "Auto", function(v)
    G.scope = v
    G.showGroup(v == "Auto" and G.S_group() or v)
end)
G.syncScope = function()
    if G.scope == "Auto" and G.GIDUI.isOpen() then G.showGroup(G.S_group()) end
end

-- ---------------- Anti-Aim ----------------
G.sAA = G.pAA.section("Main", "Left")
G.add("aa_on", G.sAA:new_toggle("Enabled", true))
G.add("ar_on", G.sAA:new_toggle("Anti-Resolver", true, "Unpredictable side, limit and choke, changed between sent updates"))
G.add("ar_flick", G.sAA:new_toggle("Random Yaw Flick", true, "Rare 125-180 flick on one update while visible"))
G.add("aa_pitch", G.sAA:new_combobox("Pitch", { "Down", "Up", "Zero", "Jitter", "Random" }, "Down"))
G.add("aa_yaw", G.sAA:new_slider("Yaw", -180, 180, 180, 0))
G.hMod = G.add("aa_mod", G.sAA:new_combobox("Yaw Modifier", { "Off", "Jitter", "Random Jitter", "Sway", "Random", "Spin", "Center", "3-Way", "5-Way" }, "Random Jitter"))
G.oMod = G.sAA:attach(G.hMod.row)
G.add("aa_amp", G.oMod:new_slider("Modifier Range", 0, 90, 28, 0))
G.add("aa_speed", G.oMod:new_slider("Modifier Speed", 1, 40, 12, 0))

G.sDS = G.pAA.section("Desync", "Left")
G.add("ds_on", G.sDS:new_toggle("Desync", true))
G.add("inv_mode", G.sDS:new_combobox("Side Logic", { "Adaptive", "Random", "Freestand", "Jitter", "Key" }, "Adaptive", "Used when Anti-Resolver is off (Key always works)"))
G.oSide = G.sDS:folder("Side Settings")
G.add("ds_min", G.oSide:new_slider("Min limit", 0, 86, 48, 0))
G.add("flip_min", G.oSide:new_slider("Flip min (ticks)", 1, 32, 1, 0))
G.add("flip_max", G.oSide:new_slider("Flip max (ticks)", 1, 64, 5, 0))
G.add("ds_calm", G.oSide:new_slider("Slow when hidden", 1, 16, 6, 0, "x"))
G.add("inv_ticks", G.oSide:new_slider("Jitter period", 2, 32, 8, 0))
G.add("fs_flip", G.oSide:new_toggle("Flip freestand", false))
G.add("antibrute", G.oSide:new_toggle("Anti-brute", true))
G.add("bad_time", G.oSide:new_slider("Remember hit (s)", 1, 10, 3, 0))
G.oLim = G.sDS:folder("Limits Per State")
G.add("ds_stand", G.oLim:new_slider("Stand Limit", 0, 86, 86, 0))
G.add("ds_move", G.oLim:new_slider("Move Limit", 0, 86, 80, 0))
G.add("ds_air", G.oLim:new_slider("Air Limit", 0, 86, 86, 0))
G.add("ds_crouch", G.oLim:new_slider("Crouch Limit", 0, 86, 86, 0))

G.addKb("k_invert", G.sDS:new_keybind("Inverter", "Toggle", "F"))

G.sFL = G.pAA.section("Fake Lag", "Right")
G.add("fl_on", G.sFL:new_toggle("Fake Lag", true))
G.add("fl_mode", G.sFL:new_combobox("Mode", { "Adaptive", "Static", "Random", "Fluctuate" }, "Adaptive"))
G.add("fl_limit", G.sFL:new_slider("Max Choke", 0, 14, 8, 0, "t"))
G.oFl = G.sFL:folder("Choke Per State")
G.add("fl_min", G.oFl:new_slider("Min (Random)", 0, 14, 2, 0, "t"))
G.add("fl_stand", G.oFl:new_slider("Stand Choke", 0, 14, 4, 0, "t"))
G.add("fl_move", G.oFl:new_slider("Move Choke", 0, 14, 8, 0, "t"))
G.add("fl_air", G.oFl:new_slider("Air Choke", 0, 14, 10, 0, "t"))
G.add("fl_crouch", G.oFl:new_slider("Crouch Choke", 0, 14, 6, 0, "t"))
G.add("fl_var", G.oFl:new_slider("Variability", 0, 100, 20, 0, "%"))

-- ---------------- Resolver ----------------
G.sRes = G.pRes.section("Main", "Left")
G.RESOLVER_MODES = {
    "AI", "Smart", "Adaptive", "Brute-force", "Freestanding",
    "Opposite", "Jitter-Aware", "LBY-Predict", "Lagcomp-Shift", "Exploit-Phase",
}
G.add("res_on", G.sRes:new_toggle("Enabled", true))
G.add("res_mode", G.sRes:new_combobox("Mode", G.RESOLVER_MODES, "AI"))
G.add("res_predict", G.sRes:new_toggle("Predict Jitter", true))
G.add("res_learn", G.sRes:new_toggle("Learn From Shots", true))
G.hLock = G.add("res_lock", G.sRes:new_toggle("Lock After Hit", true))
G.add("res_lock_t", G.sRes:attach(G.hLock.row):new_slider("Lock time (s)", 1, 12, 6, 0))
G.add("res_ban_t", G.sRes:new_slider("Ban Missed (s)", 1, 10, 4, 0))
G.add("res_baim", G.sRes:new_slider("Baim After Misses", 0, 5, 2, 0))
G.add("res_safe", G.sRes:new_toggle("Safe Point On Jitter", true))
G.oRes = G.sRes:folder("Advanced")
G.add("res_jit", G.oRes:new_toggle("Detect jitter", true))
G.add("res_strict_hurt", G.oRes:new_toggle("Strict hurt check", false))
G.add("res_native_first", G.oRes:new_toggle("Native first", false))

G.sResExp = G.pRes.section("Exploit", "Right")
G.add("re_on", G.sResExp:new_toggle("Enabled", true))
G.add("re_leak", G.sResExp:new_toggle("LEAK Resolver", true, "Self-calibrated read of the real angle"))
G.add("re_bracket", G.sResExp:new_toggle("DT Bracket", true))
G.hGate = G.add("re_gate", G.sResExp:new_toggle("Phase Lock", true, "Holds fire on jitter flip ticks"))
G.add("re_gate_margin", G.sResExp:attach(G.hGate.row):new_slider("Lock Margin", 1, 3, 1, 0))
G.add("re_desync_poke", G.sResExp:new_toggle("Side Inversion", true))
G.add("re_lby_snap", G.sResExp:new_toggle("LBY Snap", true))
G.add("re_lead_trim", G.sResExp:new_slider("Lead Trim", -8, 8, 0, 0, "t"))

G.sResExp:new_button("Reset AI Memory", function() G.aiReset() end)

-- ---------------- Misc / Configs ----------------
G.sTag = G.pMisc.section("Clantag / Chat", "Left")
G.sSnd = G.pMisc.section("Sounds", "Right")

G.SettingsUI = {}
G.SettingsUI.localSection = G.pCfg.section("Local", "Left")
G.SettingsUI.cloud = G.pCfg.section("Cloud", "Right")
G.SettingsUI.debug = G.pMisc.section("Diagnostics", "Left")

G.sDis = G.pMisc.section("Disguise", "Left")
G.add("dis_on", G.sDis:new_toggle("Enable Disguise", false, "Wear another player's skin. Only you see it"))
G.add("dis_user", G.sDis:new_textbox("Nick or ID", "Username / UserId", ""))
G.sDis:new_button("Apply Skin", function() G.disApply() end)
G.disLabel = G.sDis:new_label("Disguise: off")

G.sMove = G.pMisc.section("Movement", "Left")
G.add("cf_walk_on", G.sMove:new_toggle("CFrame Walk", false, "Move with normal player input using HumanoidRootPart CFrame"))
G.add("cf_walk_speed", G.sMove:new_slider("CFrame Speed (studs/s)", 8, 120, 32, 0))
G.sPos = G.pMisc.section("Interface", "Right")
G.sPos:new_button("Edit Positions", function() G.GIDUI.editPositions() end)
G.sHud = G.pMisc.section("HUD", "Right")
G.add("hud_on", G.sHud:new_toggle("Crosshair HUD", true))
G.add("wm_on", G.sHud:new_toggle("Watermark", true))
G.add("hk_on", G.sHud:new_toggle("Active keybinds", true))
G.add("ct_on", G.sTag:new_toggle("Clantag", true))
G.add("ct_text", G.sTag:new_textbox("Text", "gid.lua", "gid.lua"))
G.add("ct_mode", G.sTag:new_combobox("Animation", { "Static", "Marquee", "Typewriter" }, "Typewriter"))
G.add("ct_speed", G.sTag:new_slider("Step (ms)", 100, 1000, 300, 0))

G.sndList = { "skeet", "neverlose", "bell", "bubble", "fatality", "coin" }
G.okS, G.sn = pcall(function() return sounds.get_hitsound_names() end)
if G.okS and type(G.sn) == "table" and #G.sn > 0 then G.sndList = G.sn end
G.add("hs_on", G.sSnd:new_toggle("Custom Hitsound", true))
G.add("hs_name", G.sSnd:new_combobox("Hitsound", G.sndList, "skeet"))
G.add("hs_vol", G.sSnd:new_slider("Volume", 10, 200, 100, 0, "%"))
G.add("hs_pitch", G.sSnd:new_slider("Pitch", 50, 200, 100, 0, "%"))
G.add("kl_on", G.sSnd:new_toggle("Custom Killsound", false))
G.add("kl_name", G.sSnd:new_combobox("Killsound", G.sndList, "neverlose"))

G.pollBinds()
G.stats = { hits = 0, misses = 0, spreadPen = 0, spreadMpPen = 0, lcBiasTicks = 0 }
G.AIM_DIAG = { shots = 0, hits = 0, misses = 0, last = "none", reasons = {}, label = nil, ms = 0, n = 0, peak = 0, at = 0 }
G.RES_DIAG = { misses = 0, reasons = {}, lastReason = "none", lastTarget = "none" }
G.AA_DIAG = { ticks = 0, activeTicks = 0, lastState = "unknown", stateChanges = 0,
    defensiveTicks = 0, lastDesyncSide = "unknown" }

function G.diagLog(tag, fields)
    local out = {}
    for k, v in pairs(fields) do out[#out + 1] = tostring(k) .. "=" .. tostring(v) end
    table.sort(out)
    pcall(client.log, "[gid][" .. tag .. "] " .. table.concat(out, " | "))
end

G.ST, G.ENEM, G.HURT_ACK = {}, {}, {}
G.SHOTS, G.LASTSHOT = {}, {}
G.HCB = { bump = 0, rate = 0, group = nil }
G.server = { nospread = false }
G.prevBind = {}
G.INV_CYCLE = { 90, 180, -90, 180 }
G.S = {
    tc = 0, poll = -99, enemN = 0, group = nil, customRes = false,
    rageSig = nil, rageState = nil, resSig = nil, pingT = -99, rageRetry = 0,
    selSent = nil, baimSent = nil, safeSent = nil,
    ctSig = nil, hsSig = nil, klSig = nil,
    aaActive = false, aaFull = 0, modSig = nil, extOn = false, lastTp = false,
    invActive = false, invStep = 0, invYaw = nil, lastInvYaw = nil,
    invKeyPrev = false, invLastEdge = -99,
    crouch = false, serverT = 0, stopKeys = false,
    pingMs = 75, hcNeed = 40, shotN = 0,
}

G.S_group = function() return G.S.group or "Other" end
G.HN = 24
G.D = {
    inv = false, lim = 86, nextFlip = 0, bias = false, biasCover = nil, cover = nil,
    hurtUntil = 0, exposed = false, exposedAt = -99, wasHot = false, lastHp = nil,
    bad = {}, hist = {}, hi = 0,
    nextChoke = 0, chokeLim = 8, lastDef = -99, eye = nil, target = nil,
}
for i = 1, G.HN do G.D.hist[i] = { t = 0, inv = false, bucket = 3 } end

function G.slotKey(plr)
    local ok, s = pcall(entity.get_player_slot, plr)
    if ok and s ~= nil then return s end
    return plr
end

function G.targetSlot(e)
    if type(e) ~= "table" then return nil end
    local target = e.target
    if target == nil then target = e.player end
    if target == nil then target = e.slot or e.victim end
    if target == nil then return nil end
    if type(target) == "number" or type(target) == "string" then return target end
    return G.slotKey(target)
end

function G.newState()
    return {
        misses = 0, bans = {}, locks = {}, sc = {}, cur = nil, d = 58, lbyDelta = 0,
        flips = {}, lastSide = 0, lastFlipTick = 0, period = 0, jitter = false, periodic = false,
        baimMiss = false, bodyLethal = false, wb = false, air = false, cls = 1,
        hist = {}, bruteIdx = 1, conf = 0.5, hitStreak = 0,
        forced = false, preferCustom = 0, nativeSide = 0, choked = 0,
        prevSide = 0, curSide = 0, sideH = { [1] = 0, [-1] = 0 }, sideM = { [1] = 0, [-1] = 0 },
        lastMissA = nil, gated = nil, gateRun = 0, pickSig = nil, pickT = 0,
        -- Beta-Bayesian evidence per candidate angle; neutral prior is Beta(1, 1).
        bayes = {},
    }
end
function G.getST(slot)
    local s = G.ST[slot]
    if not s then s = G.newState(); G.ST[slot] = s end
    return s
end

function G.resetTrackers()
    G.ST, G.HURT_ACK, G.SHOTS, G.LASTSHOT = {}, {}, {}, {}
    G.stats.spreadPen, G.stats.spreadMpPen, G.stats.lcBiasTicks = 0, 0, 0
    pcall(plist.reset_all)
    G.S.rageSig = nil
end

function G.hcRecord(kind)
    if kind ~= "hit" and kind ~= "spread" then return end
    G.HCB.rate = G.HCB.rate * 0.9 + (kind == "spread" and 0.1 or 0)
    local nb = 0
    if G.C.hc_auto then nb = clamp(round((G.HCB.rate - 0.08) * 40), 0, G.C.hc_max_bump or 14) end
    if nb ~= G.HCB.bump then G.HCB.bump = nb; G.S.rageSig = nil end
end

function G.takeShot(e, slot)
    local shot
    if e.id ~= nil then shot = G.SHOTS[e.id]; G.SHOTS[e.id] = nil end
    if not shot and slot ~= nil then shot = G.LASTSHOT[slot] end
    if shot and slot ~= nil and G.LASTSHOT[slot] == shot then G.LASTSHOT[slot] = nil end
    return shot
end

function G.purgeShots()
    local cut = os.clock() - 8
    for id, sh in pairs(G.SHOTS) do if sh.t < cut then G.SHOTS[id] = nil end end
    for slot, sh in pairs(G.LASTSHOT) do if sh.t < cut then G.LASTSHOT[slot] = nil end end
end

function G.refreshEnemies()
    local n = 0
    local ok, list = pcall(entity.get_enemies)
    if ok and type(list) == "table" then
        for i = 1, #list do
            local p = list[i]
            local okA, alive = pcall(entity.is_alive, p)
            if okA and alive then n = n + 1; G.ENEM[n] = p end
        end
    end
    for i = n + 1, G.S.enemN do G.ENEM[i] = nil end
    G.S.enemN = n
end

function G.has(s, ...)
    for _, p in ipairs({ ... }) do if string.find(s, p, 1, true) then return true end end
    return false
end

function G.weaponGroup()
    local ok, w = pcall(weapon.get_active)
    if not ok or type(w) ~= "table" then return "Other" end
    local n = string.lower(tostring(w.name or ""))
    local t = string.lower(tostring(w.type or ""))
    if G.has(t, "sniper") or G.has(n, "awp", "ssg", "scout", "g3sg1", "scar") then return "Sniper" end
    if G.has(t, "pistol") or G.has(n, "glock", "usp", "p250", "deagle", "five", "tec", "dual", "cz", "r8", "p2000") then return "Pistol" end
    return "Other"
end

function G.refreshServerInfo()
    local now = os.clock()
    if now - G.S.serverT < 2 then return end
    G.S.serverT = now
    local ok, s = pcall(client.get_server_info)
    if ok and type(s) == "table" then G.server = s end
end

G.HB = { "head", "chest", "pelvis", "legs", "arms" }
G.maskLists = {}
function G.listForMask(mask)
    local l = G.maskLists[mask]
    if not l then
        l = {}
        for i = 1, 5 do if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then l[#l + 1] = G.HB[i] end end
        G.maskLists[mask] = l
    end
    return l
end

function G.hitboxMask()
    local mask = 0
    if G.C.hb_head then mask = mask + 1 end
    if G.C.hb_chest then mask = mask + 2 end
    if G.C.hb_pelvis then mask = mask + 4 end
    if G.C.hb_legs then mask = mask + 8 end
    if G.C.hb_arms then mask = mask + 16 end
    return mask == 0 and 1 or mask
end

function G.computeBase()
    local g = G.S.group or "Other"
    local k = G.GK[g]
    local dmg, hc = G.C[k.dmg], G.C[k.hc]
    if G.S.tc - G.S.pingT >= 32 then G.S.pingT = G.S.tc; G.S.pingMs = G.getPingMs() end
    local pingMs = G.S.pingMs
    if pingMs > 140 then hc = hc + 4 elseif pingMs > 100 then hc = hc + 2 end
    if G.C.hc_auto then hc = hc + G.HCB.bump end
    local tgt = G.D.target
    local tst = tgt and tgt.slot ~= nil and G.ST[tgt.slot] or nil
    if tst then
        if tst.bodyLethal then hc = hc - (G.C.hc_lethal or 0) end
        if tst.air then hc = hc + (G.C.hc_air or 0) end
    end
    local ns = G.C.nospread and G.server.nospread == true
    if ns then hc = 1 end
    if G.K("k_mindmg") then dmg = G.C.ov_dmg end
    hc = clamp(round(hc), 1, 100)
    G.S.hcNeed = hc
    G.S.minDmg = clamp(round(dmg), 1, 100)
    return clamp(round(dmg), 1, 100), hc
end

function G.applyGlobalRage(dmg, hc, mask)
    local mp = G.C.mp_on and 1 or 0
    local scale = clamp(G.C.mp_scale or 90, 20, 100)
    local sig = (((scale * 2 + mp) * 32 + mask) * 128 + hc) * 128 + dmg
    if sig == G.S.rageSig and (G.S.rageRetry == 0 or G.S.tc < G.S.rageRetry) then return end
    local list = G.listForMask(mask)
    local sc = scale / 100
    local applied = true
    if not G.R("override_min_damage", dmg) then applied = false end
    if not G.R("override_hitchance", hc) then applied = false end
    if not G.R("override_hitboxes", list) then applied = false end
    if not G.R("override_hitbox_priority", list) then applied = false end
    for i = 1, #list do
        local ok = pcall(rage.set_hitbox_config, list[i],
            { min_damage = dmg, hitchance = hc, multipoint = mp == 1, multipoint_scale = sc, scale = sc })
        if not ok then
            pcall(rage.set_hitbox_config, list[i], { min_damage = dmg, hitchance = hc, multipoint = mp == 1 })
        end
    end
    G.S.rageSig = sig
    G.S.rageRetry = applied and 0 or (G.S.tc + 64)
end

function G.maskHas(m, bit) return math.floor(m / bit) % 2 == 1 end
function G.maskAnd(a, b)
    local r = 0
    for i = 0, 4 do local bit = 2 ^ i; if G.maskHas(a, bit) and G.maskHas(b, bit) then r = r + bit end end
    return r
end

function G.policyMask(st, wantBaim)
    local m = 31
    if st.air then m = 6 elseif st.cls == 2 then m = ((st.conf or 0.5) >= 0.5) and 7 or 6 end
    if st.misses >= 2 or (st.jitter and not st.periodic) or wantBaim then m = G.maskAnd(m, 6) end
    return m
end

function G.perPlayerRage(plr, slot, st, baseDmg, tickN, now, globalMask)
    local hp = tonumber(G.try("hp", entity.get_player_health, plr)) or 100
    local off = type(slot) == "number" and slot or (st.cls or 0)
    if off then
        local okG, gr = pcall(movement.is_grounded, plr)
        st.air = okG and gr == false
        local okSpeed, enemySpeed = pcall(movement.get_speed, plr)
        local moving = okSpeed and type(enemySpeed) == "number" and enemySpeed > 5
        st.cls = st.air and 3 or (moving and 2 or 1)
    end
    if G.D.eye and slot == G.S.dmgSlot and (G.C.lethal_baim or G.C.prio_lethal or G.C.autostop) then
        local okH, hd = pcall(rage.get_damage, G.D.eye, plr, "head")
        local okB, bd = pcall(rage.get_damage, G.D.eye, plr, "chest")
        hd, bd = (okH and type(hd) == "number") and hd or 0, (okB and type(bd) == "number") and bd or 0
        st.bodyLethal = bd >= hp
        st.best = math.max(hd, bd)
    end
    local dmg = baseDmg
    if G.C.lethal_dmg and hp < dmg then dmg = math.max(1, hp) end
    dmg = clamp(round(dmg), 1, 100)
    if st.mdApplied ~= dmg and G.P("set", plr, "Override min damage", dmg) then st.mdApplied = dmg end

    local wantBaim = (G.C.res_on and st.baimMiss) or (G.C.auto_baim and hp <= (G.C.baim_hp or 40))
        or (G.C.lethal_baim and st.bodyLethal) or (G.C.baim_air and st.air)
    wantBaim = wantBaim == true
    if st.baimApplied ~= wantBaim and G.P("set", plr, "Override prefer body aim", wantBaim and "Force" or "-") then st.baimApplied = wantBaim end

    local wantSafe = (G.C.res_safe and G.C.res_on and (st.jitter or (st.conf or 0.5) < 0.45) and st.misses >= 1) == true
    if st.safeApplied ~= wantSafe and G.P("set", plr, "Override safe point", wantSafe and "Force" or "-") then st.safeApplied = wantSafe end

    local mask = globalMask
    if G.C.smart_hb then mask = G.maskAnd(globalMask, G.policyMask(st, wantBaim)); if mask == 0 then mask = globalMask end end
    if st.hbMask ~= mask and (G.C.smart_hb or st.hbMask ~= nil) and G.P("set", plr, "Override hitboxes", G.listForMask(mask)) then st.hbMask = mask end

    local wantPrio = (G.C.prio_lethal and (st.bodyLethal or hp <= 30)) == true
    if wantPrio ~= (st.prioApplied == true) and G.P("set", plr, "High priority", wantPrio) then st.prioApplied = wantPrio end
end

G.BRUTE_SET = { 58, -58, 29, -29, 0, 86, -86, 42, -42 }
G.SMART_MAGS = { 58, 29, 86, 42 }
G.CANDS = {}
function G.qa(a) return round(a / 6) * 6 end
function G.banKey(st, a) return st.cls * 1000 + G.qa(a) end
function G.isBanned(st, a)
    local k = G.banKey(st, a); local e = st.bans[k]
    if e and os.clock() < e then return true end
    if e then st.bans[k] = nil end
    return false
end
function G.banAngle(st, a) if a ~= nil then st.bans[G.banKey(st, a)] = os.clock() + (G.C.res_ban_t or 4) end end
function G.learn(st, a, delta)
    if a == nil then return end
    local k = G.banKey(st, a)
    for kk, vv in pairs(st.sc) do
        if kk ~= k then local nv = vv * 0.93; st.sc[kk] = (nv > -0.05 and nv < 0.05) and nil or nv end
    end
    st.sc[k] = clamp((st.sc[k] or 0) + delta, -4, 6)

    -- Keep a small Beta posterior alongside the existing score system.
    -- Hits increase alpha, resolver misses increase beta; bounded evidence
    -- prevents one long session from overpowering fresh observations.
    st.bayes = st.bayes or {}
    local posterior = st.bayes[k] or { a = 1, b = 1 }
    if delta > 0 then posterior.a = posterior.a + 1
    elseif delta < 0 then posterior.b = posterior.b + 1 end
    local total = posterior.a + posterior.b
    if total > 24 then
        posterior.a = 1 + (posterior.a - 1) * 0.75
        posterior.b = 1 + (posterior.b - 1) * 0.75
    end
    st.bayes[k] = posterior
end

function G.bayesScore(st, angle)
    local posterior = st.bayes and st.bayes[G.banKey(st, angle)]
    if not posterior then return 0 end
    local odds = math.log((posterior.a or 1) / (posterior.b or 1))
    return clamp(odds, -1.25, 1.25) * 0.85
end
function G.fallbackUnbanned(st, list)
    for i = 1, #list do if not G.isBanned(st, list[i]) then return list[i] end end
    st.bans = {}; return list[1]
end
function G.trackSide(st, tickN, d)
    local side = (d > 6) and 1 or ((d < -6) and -1 or 0)
    st.prevSide, st.curSide = st.curSide, side
    local fl = st.flips
    if side ~= 0 then
        if st.lastSide ~= 0 and side ~= st.lastSide then fl[#fl + 1] = tickN; st.lastFlipTick = tickN end
        st.lastSide = side
    end
    while fl[1] and tickN - fl[1] > 64 do table.remove(fl, 1) end
    local n = #fl; st.jitter = n >= 4; st.periodic = false
    if n >= 4 then
        local mn, mx = math.huge, 0
        for i = 2, n do local g = fl[i] - fl[i - 1]; if g < mn then mn = g end; if g > mx then mx = g end end
        if mx - mn <= 1 then st.periodic = true; st.period = (fl[n] - fl[1]) / (n - 1) end
    end
end
function G.leadTicks()
    return clamp(round((G.S.pingMs or 75) / 1000 * 64) + (G.C.re_lead_trim or 0), 0, 32)
end
function G.predictSide(st, tickN)
    if not st.periodic or st.period < 1 or st.lastSide == 0 then return nil end
    local lead = G.leadTicks()
    local nf = math.max(0, math.floor((tickN + lead - st.lastFlipTick) / st.period + 1e-6))
    return (nf % 2 == 0) and st.lastSide or -st.lastSide
end
function G.updateConf(st)
    local c = 0.55 + math.min(st.hitStreak or 0, 3) * 0.12 - st.misses * 0.22
    if st.jitter then c = c - (st.periodic and 0.08 or 0.3) end
    if st.forced and st.cur ~= nil and (st.sc[G.banKey(st, st.cur)] or 0) > 1 then c = c + 0.15 end
    st.conf = clamp(c, 0, 1)
end
-- One scorer for Smart / Adaptive / Exploit-Phase. The exploits are score
-- bonuses, so hit/miss learning stays active in every mode.
function G.recordSide(st, a, hit)
    if a == nil or a == 0 then return end
    local h, m = st.sideH, st.sideM
    h[1], h[-1], m[1], m[-1] = h[1] * 0.92, h[-1] * 0.92, m[1] * 0.92, m[-1] * 0.92
    local side = a > 0 and 1 or -1
    if hit then h[side] = h[side] + 1 else m[side] = m[side] + 1 end
    st.pickSig = nil
end
function G.smartPick(st, tickN, now)
    local d = st.d or 58; local side = d >= 0 and 1 or -1
    local pred = G.C.res_predict and G.predictSide(st, tickN) or nil
    if pred then side = pred end
    local mag = clamp(math.abs(d), 18, 86)
    local exp = G.C.re_on and G.C.res_mode == "Exploit-Phase"
    local lby = st.lbyDelta or 0
    local lbySide, lbyMag = 0, 0
    if exp and G.C.re_lby_snap and math.abs(lby) > 25 then
        lbySide = lby >= 0 and 1 or -1
        if st.misses >= 2 then lbySide = -lbySide end
        lbyMag = clamp(math.abs(lby) * 0.75, 29, 86)
    end
    local poke = 0
    if exp and G.C.re_desync_poke and st.misses >= 1 and st.lastMissA and st.lastMissA ~= 0 then
        poke = st.lastMissA > 0 and -1 or 1
    end

    -- Recompute only when something relevant changed (or every 4 ticks).
    local sig = side * (round(mag / 4) + 1) * 1000 + lbySide * round(lbyMag / 8) * 100000
        + st.misses + st.cls * 40 + st.nativeSide * 7000000
    if sig == st.pickSig and st.cur ~= nil and tickN - st.pickT < 4 and not G.isBanned(st, st.cur) then return st.cur end
    st.pickSig, st.pickT = sig, tickN

    local n = 2
    G.CANDS[1], G.CANDS[2] = side * mag, -side * mag
    for i = 1, #G.SMART_MAGS do local v = G.SMART_MAGS[i]; G.CANDS[n + 1], G.CANDS[n + 2] = side * v, -side * v; n = n + 2 end
    n = n + 1; G.CANDS[n] = 0
    if lbySide ~= 0 then n = n + 1; G.CANDS[n] = lbySide * lbyMag end

    local curQ = st.cur and G.qa(st.cur) or nil
    local sideH, sideM = st.sideH, st.sideM
    local bias1 = ((sideH[1] + 0.5) / (sideH[1] + sideM[1] + 1) - 0.5) * 1.6
    local bias2 = ((sideH[-1] + 0.5) / (sideH[-1] + sideM[-1] + 1) - 0.5) * 1.6
    local best, bestSc = nil, -math.huge
    for i = 1, n do
        local a = G.CANDS[i]
        if not G.isBanned(st, a) then
            local sgn = (a > 0) and 1 or ((a < 0) and -1 or 0)
            local sc = (sgn == side and 1.0 or 0) + (math.abs(a - side * mag) <= 6 and 0.8 or 0)
                + (sgn ~= 0 and sgn == st.nativeSide and 0.35 or 0) + (lby * a > 0 and 0.2 or 0)
                + (a == 0 and ((mag < 22) and 0.6 or -0.4) or 0) + (st.sc[G.banKey(st, a)] or 0)
                + G.bayesScore(st, a) - math.abs(math.abs(a) - mag) * 0.004
            if sgn == 1 then sc = sc + bias1 elseif sgn == -1 then sc = sc + bias2 end
            if lbySide ~= 0 then
                if sgn == lbySide then sc = sc + 0.5 end
                if math.abs(a - lbySide * lbyMag) <= 6 then sc = sc + 0.5 end
            end
            if poke ~= 0 and sgn == poke then sc = sc + 0.5 end
            if curQ and G.qa(a) == curQ then sc = sc + 0.12 end
            if sc > bestSc then best, bestSc = a, sc end
        end
    end
    if best == nil then st.bans = {}; best = side * mag end
    return best
end
function G.pickAngle(st, mode, now)
    local d = st.d or 58; local mag = clamp(math.abs(d), 18, 86); local s = d >= 0 and 1 or -1
    if mode == "Brute-force" then
        local ordered = {}; for i = 0, #G.BRUTE_SET - 1 do ordered[#ordered + 1] = G.BRUTE_SET[((st.bruteIdx + i - 1) % #G.BRUTE_SET) + 1] end
        return G.fallbackUnbanned(st, ordered)
    elseif mode == "Freestanding" then
        local fsSide = (G.D.cover == 1) and -1 or ((G.D.cover == -1) and 1 or s)
        return G.fallbackUnbanned(st, { fsSide * mag, -fsSide * mag, fsSide * 58, -fsSide * 58, 0 })
    elseif mode == "Opposite" then
        return G.fallbackUnbanned(st, { -s * mag, -s * 58, -s * 86, 0, s * mag })
    elseif mode == "Jitter-Aware" then
        local jSide = (st.misses % 2 == 0) and s or -s
        return G.fallbackUnbanned(st, { jSide * mag, -jSide * mag, jSide * 42, -jSide * 42, 0 })
    elseif mode == "LBY-Predict" then
        local lbyMag = clamp(math.abs(st.lbyDelta ~= 0 and st.lbyDelta or d), 18, 86)
        local lbySide = (st.lbyDelta ~= 0) and (st.lbyDelta >= 0 and 1 or -1) or s
        return G.fallbackUnbanned(st, { lbySide * lbyMag, -lbySide * lbyMag, lbySide * 58, 0 })
    elseif mode == "Lagcomp-Shift" then
        local histSide = (st.prevSide ~= 0) and -st.prevSide or -s
        return G.fallbackUnbanned(st, { histSide * mag, histSide * 58, -histSide * 58, 0 })
    end
    if st.jitter and st.misses % 2 == 1 then s = -s end
    return G.fallbackUnbanned(st, { s * mag, -s * mag, s * 58, -s * 58, s * 29, -s * 29, 0, s * 86, -s * 86 })
end

-- Exploit: do not let the ragebot fire on the ticks where a periodic jitter is
-- about to flip by the time the shot lands. Never holds more than 3 ticks.
function G.phaseGate(plr, st, tickN)
    local want = false
    if G.C.re_on and G.C.re_gate and st.periodic and st.lastFlipTick > 0 then
        local p = round(st.period)
        local margin = math.min(G.C.re_gate_margin or 1, math.floor((p - 2) / 2))
        if p >= 4 and margin >= 1 then
            local ph = (tickN + G.leadTicks() - st.lastFlipTick) % p
            want = ph < margin or ph > p - margin
        end
    end
    if want then st.gateRun = st.gateRun + 1; if st.gateRun > 3 then want = false end else st.gateRun = 0 end
    if want ~= (st.gated == true) and G.P("set", plr, "Whitelist", want) then st.gated = want end
end

-- ==========================================
-- LEAK RESOLVER
-- Every player runs the same engine, and the same readers work on enemies and on
-- ourselves. For ourselves the true offset is known (aa.get_info), so we test
-- every reader against it. A reader that follows our real side while we desync is
-- leaking it, and we read the same thing from enemies. Shots then verify it.
-- ==========================================
G.LEAK = { ch = {}, active = nil, calUntil = 0, stable = 0, lastSign = 0, announced = nil }

function G.yawDiff(a, b) if a and b then return wrap180(a - b) end return nil end
function G.lateral(plr, eye, part)
    local okA, a = pcall(entity.get_player_hitbox_position, plr, part)
    local okB, b = pcall(entity.get_player_hitbox_position, plr, "pelvis")
    if not (okA and okB and typeof(a) == "Vector3" and typeof(b) == "Vector3") then return nil end
    local r = math.rad(eye)
    return (a.X - b.X) * math.cos(r) - (a.Z - b.Z) * math.sin(r)
end
function G.prop(plr, name)
    local ok, v = pcall(entity.get_prop, plr, name)
    return ok and tonumber(v) or nil
end
function G.call1(fn, plr)
    local ok, v = pcall(fn, plr)
    return ok and tonumber(v) or nil
end

-- min = smallest reading that still carries a sign
G.READERS = {
    { name = "goal_feet_yaw", min = 4, get = function(p, a, eye) return G.yawDiff(tonumber(a.goal_feet_yaw), eye) end },
    { name = "lby", min = 4, get = function(p, a, eye) return G.yawDiff(tonumber(a.lby), eye) end },
    { name = "torso_yaw", min = 4, get = function(p, a, eye) return G.yawDiff(tonumber(a.torso_yaw), eye) end },
    { name = "anim_desync", min = 4, get = function(p, a) return tonumber(a.desync) end },
    { name = "body_twist", min = 4, get = function(p) return G.call1(entity.get_player_twist_deg, p) end },
    { name = "lby_deg", min = 4, get = function(p, a, eye) return G.yawDiff(G.call1(entity.get_player_lby_deg, p), eye) end },
    { name = "head_hitbox", min = 0.04, get = function(p, a, eye) return G.lateral(p, eye, "head") end },
    { name = "chest_hitbox", min = 0.04, get = function(p, a, eye) return G.lateral(p, eye, "chest") end },
}
function G.channel(i)
    local c = G.LEAK.ch[i]
    if not c then c = { corr = 0, n = 0, pos = 0, neg = 0, sumT = 0, sumX = 0, hits = 0, misses = 0 }; G.LEAK.ch[i] = c end
    return c
end
function G.usable(c)
    return c.n >= 40 and c.pos >= 10 and c.neg >= 10 and math.abs(c.corr) >= 0.8 and c.misses - c.hits < 4
end

function G.pickLeak()
    local best, bestScore = nil, 0
    for i = 1, #G.READERS do
        local c = G.LEAK.ch[i]
        if c and G.usable(c) then
            local score = math.abs(c.corr) + (c.hits + 1) / (c.hits + c.misses + 2)
            if score > bestScore then best, bestScore = i, score end
        end
    end
    G.LEAK.active = best
    if best and G.LEAK.announced ~= best then
        G.LEAK.announced = best
        G.toast("LEAK FOUND", G.READERS[best].name .. " shows the real angle", 3)
    end
end

function G.leakSample(me, tickN)
    local okI, info = pcall(aa.get_info)
    if not okI or type(info) ~= "table" then return end
    local real, fake = tonumber(info.real_yaw), tonumber(info.fake_yaw)
    if not (real and fake) then return end
    local truth = wrap180(real - fake)
    if math.abs(truth) < 15 then G.LEAK.stable = 0; return end
    local sgn = truth > 0 and 1 or -1
    if sgn ~= G.LEAK.lastSign then G.LEAK.lastSign, G.LEAK.stable = sgn, 0; return end
    G.LEAK.stable = G.LEAK.stable + 1
    if G.LEAK.stable < 2 then return end
    local okA, anim = pcall(entity.get_anim_state, me)
    if not okA or type(anim) ~= "table" then return end
    local eye = tonumber(anim.eye_angles_y) or fake
    for i = 1, #G.READERS do
        local r = G.READERS[i]
        local x = r.get(me, anim, eye)
        if x and x == x then
            local c = G.channel(i)
            local obs = (math.abs(x) >= r.min) and (x > 0 and 1 or -1) or 0
            c.n = math.min(c.n + 1, 1000)
            c.corr = c.corr + (obs * sgn - c.corr) / math.min(c.n, 60)
            if sgn > 0 then c.pos = math.min(c.pos + 1, 1000) else c.neg = math.min(c.neg + 1, 1000) end
            if obs ~= 0 then c.sumT, c.sumX = c.sumT * 0.98 + math.abs(truth), c.sumX * 0.98 + math.abs(x) end
        end
    end
    G.LEAK.samples = (G.LEAK.samples or 0) + 1
    if G.LEAK.samples % 8 == 0 then G.pickLeak() end
end

-- Every usable channel votes; weight = calibration quality * shot record.
function G.leakEstimate(plr, anim)
    if not anim then return nil end
    local eye = tonumber(anim.eye_angles_y) or 0
    local vote, total, magSum, top, topW = 0, 0, 0, nil, 0
    for i = 1, #G.READERS do
        local r, c = G.READERS[i], G.LEAK.ch[i]
        if c and G.usable(c) and c.sumX > 0 then
            local x = r.get(plr, anim, eye)
            if x and x == x and math.abs(x) >= r.min then
                local w = math.abs(c.corr) * (c.hits + 1) / (c.hits + c.misses + 2)
                local side = ((x > 0) == (c.corr > 0)) and 1 or -1
                vote, total = vote + side * w, total + w
                magSum = magSum + w * clamp(math.abs(x) * c.sumT / c.sumX, 18, 86)
                if w > topW then top, topW = i, w end
            end
        end
    end
    if total <= 0 or math.abs(vote) / total < 0.34 then return nil end
    return (vote > 0 and 1 or -1) * magSum / total, top
end

function G.leakResult(shot, hit)
    local i = shot and shot.leak
    if not i then return end
    local c = G.channel(i)
    c.hits, c.misses = c.hits * 0.95, c.misses * 0.95
    if hit then c.hits = c.hits + 1 else c.misses = c.misses + 1 end
    G.pickLeak()
end

-- ==========================================
-- AI RESOLVER: online logistic regression over candidate angles.
-- Priors make it usable from the first shot; every head hit / resolver miss
-- moves the shared weights and the per-target correction.
-- ==========================================
G.AI = { prior = { 0.8, 0.9, 0.4, 0.3, 0.7, 1.0, 0.6, 0.6, 0.5, 0.1, -0.3 }, w = {}, n = 0, KEY = "gid_ai_v1" }
for i, v in ipairs(G.AI.prior) do G.AI.w[i] = v end
do
    local ok, raw = G.DB_STORE.readSafe(G.AI.KEY)
    if ok and type(raw) == "string" then
        local i = 0
        for num in string.gmatch(raw, "[^,]+") do
            i = i + 1
            local v = tonumber(num)
            if G.AI.prior[i] and v and v == v then G.AI.w[i] = clamp(v, -3, 3) end
        end
    end
end
function G.aiSave()
    local t = {}
    for i = 1, #G.AI.w do t[i] = string.format("%.4f", G.AI.w[i]) end
    G.DB_STORE.writeCopies({ G.AI.KEY }, table.concat(t, ","))
end
function G.aiReset()
    for i, v in ipairs(G.AI.prior) do G.AI.w[i] = v end
    for _, st in pairs(G.ST) do st.aiW, st.lastHitA, st.lastMissA, st.bans = nil, nil, nil, {} end
    G.AI.n = 0; G.aiSave(); G.toast("gid.lua", "AI memory reset", 1.6)
end

local function sign(v) if not v then return 0 end return v > 0 and 1 or (v < 0 and -1 or 0) end
function G.aiFeatures(st, a, pred, leak)
    local sa, d, lby = sign(a), st.d or 58, st.lbyDelta or 0
    return {
        sa * sign(d),
        sa * (pred or 0),
        math.abs(lby) > 20 and sa * sign(lby) or 0,
        sa * (st.nativeSide or 0),
        sa * sign(leak),
        leak and (1 - math.min(math.abs(a - leak) / 58, 1)) or 0,
        1 - math.min(math.abs(math.abs(a) - clamp(math.abs(d), 18, 86)) / 58, 1),
        -sa * sign(st.lastMissA),
        sa * sign(st.lastHitA),
        math.abs(a) / 86,
        a == 0 and 1 or 0,
    }
end
function G.aiScore(st, x)
    local sum = 0
    for i = 1, #x do sum = sum + (G.AI.w[i] + (st.aiW and st.aiW[i] or 0)) * x[i] end
    return sum
end
function G.aiPick(st, leak)
    local pred = G.C.res_predict and G.predictSide(st, G.S.tc) or nil
    local mag = clamp(math.abs(st.d or 58), 18, 86)
    local list = { mag, -mag, 29, -29, 42, -42, 58, -58, 86, -86, 0 }
    if leak then list[#list + 1] = leak end
    local best, bestSc, bestX = nil, -math.huge, nil
    local scored = {}
    for _, a in ipairs(list) do
        if not G.isBanned(st, a) then
            local x = G.aiFeatures(st, a, pred, leak)
            local sc = G.aiScore(st, x) + 0.5 * (st.sc[G.banKey(st, a)] or 0) + G.bayesScore(st, a)
            if st.cur and G.qa(a) == G.qa(st.cur) then sc = sc + 0.15 end
            scored[#scored + 1] = { a = a, sc = sc }
            if sc > bestSc then best, bestSc, bestX = a, sc, x end
        end
    end
    if not best then st.bans = {}; return mag end
    -- best angle on the other side, used as the DoubleTap follow-up
    local second, secondSc = nil, -math.huge
    for _, c in ipairs(scored) do
        if c.a * best < 0 and c.sc > secondSc then second, secondSc = c.a, c.sc end
    end
    st.aiX, st.aiSecond = bestX, second
    return best
end
function G.aiLearn(st, x, label, weight)
    if not x then return end
    local p = 1 / (1 + math.exp(-clamp(G.aiScore(st, x), -20, 20)))
    local g = (label - p) * weight
    st.aiW = st.aiW or {}
    for i = 1, #x do
        G.AI.w[i] = clamp(G.AI.w[i] + 0.08 * g * x[i] + 0.002 * (G.AI.prior[i] - G.AI.w[i]), -3, 3)
        st.aiW[i] = clamp((st.aiW[i] or 0) * 0.98 + 0.2 * g * x[i], -2, 2)
    end
    G.AI.n = G.AI.n + 1
end

function G.resolveEnemy(plr, st, tickN, now)
    if tickN - (st.trackAt or -99) < 2 then return end
    st.trackAt = tickN
    local okA, anim = pcall(entity.get_anim_state, plr)
    if okA and type(anim) == "table" then
        local eyeY = tonumber(anim.eye_angles_y) or 0
        local footY = tonumber(anim.goal_feet_yaw) or eyeY
        local lby = tonumber(anim.lby)
        local d = type(anim.desync) == "number" and anim.desync or wrap180(eyeY - footY)
        st.d, st.lbyDelta = d, lby and wrap180(eyeY - lby) or wrap180(eyeY - footY)
        st.choked = tonumber(anim.choked) or 0
        if G.C.res_jit then G.trackSide(st, tickN, d) else st.jitter, st.periodic = false, false end
    end
    -- the expensive part (leak readers + AI) runs every 8 ticks, or after 4
    -- if the desync side or the miss count changed
    local age = tickN - (st.pickAt or -99)
    local changed = st.curSide ~= st.pickSideSeen or st.misses ~= st.pickMissSeen
    if st.forced and age < 8 and not (changed and age >= 4) then return end
    st.pickAt, st.pickSideSeen, st.pickMissSeen = tickN, st.curSide, st.misses
    do
        local okN, info = pcall(rage.get_resolver_info, plr)
        if okN and type(info) == "table" then st.nativeSide = tonumber(info.side) or 0 end
    end
    G.updateConf(st)
    local mode = G.C.res_mode
    local lk = st.locks[st.cls]
    local lockOk = G.C.res_lock and mode ~= "Brute-force" and mode ~= "Opposite" and lk ~= nil
        and (now - lk.t) < (G.C.res_lock_t or 6) and (not st.jitter or (now - lk.t) < 1.2)
    local want = true
    if G.C.res_native_first then
        want = lockOk or st.misses >= 1 or now < (st.preferCustom or 0)
            or (G.C.res_predict and st.jitter and st.periodic) or mode == "AI" or (mode == "Exploit-Phase" and G.C.re_on)
    end
    local leak, leakCh = nil, nil
    if G.C.re_leak and G.LEAK.active and okA then
        leak, leakCh = G.leakEstimate(plr, anim)
        if leak and G.isBanned(st, leak) then leak, leakCh = nil, nil end
    end
    st.leakUsed = leak and leakCh or nil
    local bracket = st.bracketUntil and tickN < st.bracketUntil
    if not (want or leak or bracket) then
        if st.forced and G.P("set", plr, "Force body yaw", false) then
            st.forced, st.applied, st.cur = false, nil, nil
        end
        return
    end
    local angle
    if bracket and st.bracketA then angle = st.bracketA
    elseif mode == "AI" then angle = G.aiPick(st, leak)
    else angle = leak or (lockOk and lk.a) or ((mode == "Smart" or mode == "Adaptive" or mode == "Exploit-Phase") and G.smartPick(st, tickN, now) or G.pickAngle(st, mode, now)) end
    st.cur = angle
    if not st.forced and G.P("set", plr, "Force body yaw", true) then
        st.forced, st.applied = true, nil
    end
    if st.applied ~= angle and G.P("set", plr, "Override yaw offset", angle) then st.applied = angle end
end

G.NONE = {}; G.last1, G.last2 = {}, {}
function G.clearAaCache() for k in pairs(G.last1) do G.last1[k], G.last2[k] = nil, nil end; G.S.modSig = nil; G.S.lastInvYaw = nil end
function G.apA(name, v1, v2)
    local k1, k2 = (v1 == nil) and G.NONE or v1, (v2 == nil) and G.NONE or v2
    if G.last1[name] ~= nil and G.last1[name] == k1 and G.last2[name] == k2 then return end
    G.last1[name], G.last2[name] = k1, k2
    if v2 == nil then G.A(name, v1) else G.A(name, v1, v2) end
end
G.aaCfg = { amp = 28, speed = 12, scale = 1 }
G.STATE_KEY = { Standing = "stand", Running = "move", Crouching = "crouch", InAir = "air" }
G.STATE_SCALE = { stand = 1, move = 0.8, air = 1.15, crouch = 1 }
G.MODS_PRESET = { ["Center"] = true, ["3-Way"] = true, ["5-Way"] = true }
G.rj = { sign = 1, left = 0 }
function G.setModifier(mode)
    if mode == "Off" then G.A("override_yaw_modifier", "Disabled"); return end
    if G.MODS_PRESET[mode] then G.A("override_yaw_modifier", mode, G.aaCfg.amp); return end
    G.A("override_yaw_modifier", function(t)
        local amp = G.aaCfg.amp * G.aaCfg.scale
        if mode == "Jitter" then return (t % 2 == 0) and amp or -amp
        elseif mode == "Random Jitter" then G.rj.left = G.rj.left - 1; if G.rj.left <= 0 then G.rj.sign = -G.rj.sign; G.rj.left = math.random(1, 3) end; return G.rj.sign * amp * (0.6 + 0.4 * math.random())
        elseif mode == "Sway" then return math.sin(t * G.aaCfg.speed * 0.02) * amp
        elseif mode == "Random" then return (math.random() * 2 - 1) * amp
        elseif mode == "Spin" then return (t * G.aaCfg.speed * 3) % 360 - 180 end
        return 0
    end)
end

function G.bucketOf(l) return l < 50 and 1 or (l < 70 and 2 or 3) end
function G.comboKey(inv, b) return (inv and 2 or 1) * 4 + b end
function G.recordHist(now, inv, lim)
    local b = G.bucketOf(lim)
    if G.D.hi ~= 0 and G.D.hist[G.D.hi].inv == inv and G.D.hist[G.D.hi].bucket == b then return end
    G.D.hi = G.D.hi % G.HN + 1; G.D.hist[G.D.hi].t, G.D.hist[G.D.hi].inv, G.D.hist[G.D.hi].bucket = now, inv, b
end
-- Anti-resolver: the side only changes between choke cycles (so every update the
-- enemy receives is an independent guess), hold times have no period, and the
-- limit jumps between three bands that sit away from the usual 29 / 58 brute angles.
G.AR = { left = 0, inv = false, lim = 80, run = 0, hit = false, choke = 8, flickIn = 12, flick = nil }
function G.arLimit(maxLim)
    local r = math.random()
    if r < 0.55 then return irand(math.max(0, maxLim - 10), maxLim) end
    if r < 0.80 then return math.min(maxLim, irand(38, 49)) end
    return math.min(maxLim, irand(14, 23))
end
function G.arCycle(now, hot, maxLim)
    G.AR.flick = nil
    G.AR.left = G.AR.left - 1
    G.AR.flickIn = G.AR.flickIn - 1
    if G.AR.flickIn <= 0 then
        G.AR.flickIn = irand(7, 23)
        if hot and G.C.ar_flick then G.AR.flick = (math.random() < 0.5 and -1 or 1) * irand(125, 180) end
    end
    local maxChoke = G.C.fl_limit or 8
    G.AR.choke = irand(math.max(1, maxChoke - 5), math.max(1, maxChoke))
    if G.AR.left > 0 and not G.AR.hit then return end
    local flip = G.AR.hit or G.AR.run >= 2 or math.random() < 0.6
    local inv = G.AR.inv
    if flip then inv = not inv; G.AR.run = 0 else G.AR.run = G.AR.run + 1 end
    local lim = G.arLimit(maxLim)
    for _ = 1, 6 do
        local exp = G.C.antibrute and G.D.bad[G.comboKey(inv, G.bucketOf(lim))]
        if not (exp and exp > now) then break end
        lim = G.arLimit(maxLim)
    end
    G.AR.inv, G.AR.lim, G.AR.hit = inv, lim, false
    local r = math.random()
    G.AR.left = r < 0.55 and 1 or (r < 0.83 and 2 or (r < 0.95 and 3 or 4))
    if not hot then G.AR.left = G.AR.left * 3 end
end
function G.markBad(now)
    local lat = tonumber(client.latency()) or 0.05; local tt = now - lat; local bi, bt = nil, -1
    for i = 1, G.HN do local e = G.D.hist[i]; if e.t > 0 and e.t <= tt and e.t > bt then bi, bt = i, e.t end end
    if not bi then return end
    local ttl = now + (G.C.bad_time or 3); local e0 = G.D.hist[bi]; G.D.bad[G.comboKey(e0.inv, e0.bucket)] = ttl
    local n = 0; for _, exp in pairs(G.D.bad) do if exp > now then n = n + 1 end end; if n >= 5 then G.D.bad = {} end
end
function G.onHurt(now)
    if not G.C.antibrute then return end
    G.markBad(now); G.D.hurtUntil = now + 0.35; G.D.nextFlip = 0; G.AR.hit = true
    if G.C.inv_mode == "Key" or G.C.inv_mode == "Freestand" or G.C.inv_mode == "Jitter" then G.D.bias = not G.D.bias; G.D.biasCover = G.D.cover end
end
function G.pickConfig(now, minLim, maxLim)
    for _ = 1, 8 do
        local inv = math.random() < 0.5; local lim = irand(minLim, maxLim)
        local exp = G.D.bad[G.comboKey(inv, G.bucketOf(lim))]
        if not (exp and exp > now) then return inv, lim end
    end
    G.D.bad = {}; return math.random() < 0.5, maxLim
end
G.FS_OFFS = { 1.2, 2.4 }
function G.traceFrac(a, b)
    local ok, f = pcall(trace.line, a, b)
    return ok and tonumber(f) or 1
end
function G.computeCover(headPos, nearHead)
    local flat = Vector3.new(nearHead.X - headPos.X, 0, nearHead.Z - headPos.Z)
    if flat.Magnitude < 0.1 then return end
    local right = Vector3.new(-flat.Unit.Z, 0, flat.Unit.X); local fl, fr = 0, 0
    for i = 1, #G.FS_OFFS do
        local off = G.FS_OFFS[i]
        fl = fl + G.traceFrac(nearHead, headPos - right * off)
        fr = fr + G.traceFrac(nearHead, headPos + right * off)
    end
    if fr < fl - 0.08 then G.D.cover = 1 elseif fl < fr - 0.08 then G.D.cover = -1 end
end
function G.scanEnemies(headPos, needCover)
    local exposed, nearHead, nearD, checked = false, nil, math.huge, 0
    for i = 1, G.S.enemN do
        local ok, hp = pcall(entity.get_player_hitbox_position, G.ENEM[i], "head")
        if ok and typeof(hp) == "Vector3" then
            local dir = headPos - hp; local dist = dir.Magnitude
            if dist < nearD then nearD, nearHead = dist, hp end
            if not exposed and checked < 5 and dist > 1.5 and dist < 500 then
                checked = checked + 1
                local okT, frac = pcall(trace.line, hp + dir.Unit * 1.2, headPos)
                if okT and (tonumber(frac) or 0) >= 0.97 then exposed = true end
            end
        end
    end
    G.D.exposed = exposed; if exposed then G.D.exposedAt = os.clock() end
    if needCover and nearHead then G.computeCover(headPos, nearHead) end
end
function G.desyncDecide(now, tickN, sk, hot)
    local maxLim = G.C["ds_" .. sk] or 86; local minLim = math.min(G.C.ds_min or 0, maxLim); local mode = G.C.inv_mode; local inv, lim
    if G.C.ar_on and mode ~= "Key" then
        inv, lim = G.AR.inv ~= G.K("k_invert"), math.min(G.AR.lim, maxLim)
    elseif mode == "Key" then inv, lim = (G.K("k_invert") ~= G.D.bias), maxLim
    elseif mode == "Freestand" then
        if G.D.cover ~= G.D.biasCover then G.D.bias, G.D.biasCover = false, G.D.cover end
        local base = (G.D.cover ~= nil) and ((G.D.cover == 1) ~= G.C.fs_flip) or G.D.inv
        inv, lim = ((base ~= G.K("k_invert")) ~= G.D.bias), maxLim
    elseif mode == "Jitter" then
        inv, lim = ((math.floor(tickN / math.max(1, G.C.inv_ticks or 8)) % 2 == 0) ~= G.D.bias), maxLim
    else
        if tickN >= G.D.nextFlip then
            local lo, hi = G.C.flip_min or 1, math.max(G.C.flip_min or 1, G.C.flip_max or 5)
            if now < G.D.hurtUntil then lo, hi = 1, 2 elseif mode == "Adaptive" and not hot then lo, hi = lo * (G.C.ds_calm or 6), hi * (G.C.ds_calm or 6) end
            G.D.nextFlip = tickN + irand(lo, hi); G.D.inv, G.D.lim = G.pickConfig(now, minLim, maxLim)
        end
        inv, lim = G.D.inv, math.min(G.D.lim, maxLim)
    end
    G.D.inv, G.D.lim = inv, lim; G.recordHist(now, inv, lim); return inv, lim
end
function G.chokeTick(tickN, sk)
    if not G.C.fl_on then G.apA("override_fake_lag", false); return end
    G.apA("override_fake_lag", true)
    local m, lim = G.C.fl_mode, G.C.fl_limit
    if G.C.ar_on and (G.D.exposed or os.clock() - G.D.exposedAt < 0.35) then lim = G.AR.choke
    elseif m == "Adaptive" then lim = G.C["fl_" .. sk] or G.C.fl_limit
    elseif m == "Random" then
        if tickN >= G.D.nextChoke then G.D.nextChoke = tickN + irand(3, 9); G.D.chokeLim = irand(math.min(G.C.fl_min or 2, G.C.fl_limit or 8), G.C.fl_limit or 8) end
        lim = G.D.chokeLim
    elseif m == "Fluctuate" then lim = (math.floor(tickN / 16) % 2 == 0) and (G.C.fl_limit or 8) or math.min(G.C.fl_min or 2, G.C.fl_limit or 8) end
    G.apA("override_fake_lag_limit", clamp(round(lim or 8), 0, 14)); G.apA("override_fake_lag_variability", G.C.fl_var or 20)
end

function G.inverterCycleTick(now)
    local down = G.RAW.k_invert == true
    if down and not G.S.invKeyPrev and (now - G.S.invLastEdge) >= 0.12 then
        G.S.invLastEdge = now
        G.S.invStep = (G.S.invStep % #G.INV_CYCLE) + 1
        G.S.invYaw = G.INV_CYCLE[G.S.invStep]
        G.S.invActive = true
        G.last1["override_yaw"] = nil
        G.toast("gid.lua", "INV: " .. tostring(G.S.invYaw) .. "°", 1.0)
    end
    G.S.invKeyPrev = down
end

function G.aaTick(lpl, tickN, now)
    G.AA_DIAG.ticks = G.AA_DIAG.ticks + 1
    if not G.C.aa_on then
        if G.S.aaActive then G.A("reset"); G.S.aaActive, G.S.invActive, G.S.invYaw = false, false, nil; G.clearAaCache() end
        return
    end
    if not G.S.aaActive then G.S.aaActive = true; G.clearAaCache() end
    if tickN - G.S.aaFull >= 64 then G.S.aaFull = tickN; G.clearAaCache() end
    local okS, stName = pcall(movement.get_state); local sk = G.STATE_KEY[okS and stName or "Standing"] or "stand"
    G.AA_DIAG.activeTicks = G.AA_DIAG.activeTicks + 1
    if G.AA_DIAG.lastState ~= sk then G.AA_DIAG.stateChanges = G.AA_DIAG.stateChanges + 1; G.AA_DIAG.lastState = sk end
    local okI, info = pcall(aa.get_info); local headPos, defensive = nil, false
    if okI and type(info) == "table" then headPos, defensive = info.server_head_pos, info.defensive == true end
    if defensive then G.AA_DIAG.defensiveTicks = G.AA_DIAG.defensiveTicks + 1 end
    if typeof(headPos) ~= "Vector3" then headPos = G.D.eye end
    local mode = G.C.inv_mode
    local needScan = headPos and tickN % 4 == 0 and (mode == "Adaptive" or mode == "Freestand" or G.C.lc_break or G.C.res_mode == "Freestanding")
    if G.S.enemN == 0 then G.D.exposed = false elseif needScan then G.scanEnemies(headPos, mode == "Freestand" or G.C.res_mode == "Freestanding") end
    local hot = G.D.exposed or (now - G.D.exposedAt) < 0.35
    if hot and not G.D.wasHot then G.D.nextFlip = 0 end; G.D.wasHot = hot
    local hp = tonumber(G.try("myhp", entity.get_player_health, lpl))
    if hp and G.D.lastHp and hp < G.D.lastHp then G.onHurt(now) end; G.D.lastHp = hp

    G.inverterCycleTick(now)
    if G.S.invActive and G.S.invYaw ~= nil and G.S.lastInvYaw ~= G.S.invYaw then
        G.S.lastInvYaw = G.S.invYaw
        G.last1["override_yaw"] = nil
    end

    if G.C.ar_on then
        local choked = (okI and type(info) == "table" and tonumber(info.choked_ticks)) or 0
        if choked <= (G.D.lastChoked or 0) then G.arCycle(now, hot, G.C["ds_" .. sk] or 86) end
        G.D.lastChoked = choked
    end
    local pitch = G.C.aa_pitch
    if pitch == "Jitter" then pitch = (tickN % 2 == 0) and 89 or -89 end
    local yaw = G.C.aa_yaw
    if G.S.invActive and G.S.invYaw ~= nil then yaw = wrap180(G.S.invYaw) end
    if G.C.ar_on and G.AR.flick then yaw = wrap180(yaw + G.AR.flick) end
    G.apA("override_pitch", pitch); G.apA("override_yaw", yaw, "camera")
    G.aaCfg.amp, G.aaCfg.speed, G.aaCfg.scale = G.C.aa_amp or 28, G.C.aa_speed or 12, G.STATE_SCALE[sk]
    local mod = G.C.aa_mod; local msig = G.MODS_PRESET[mod] and (mod .. "|" .. tostring(G.C.aa_amp)) or mod
    if msig ~= G.S.modSig then G.S.modSig = msig; G.setModifier(mod) end
    if G.C.ds_on then
        local inv, lim = G.desyncDecide(now, tickN, sk, hot)
        if now < G.LEAK.calUntil then inv, lim = math.floor(tickN / 16) % 2 == 0, 58 end
        G.apA("override_body_yaw", true); G.apA("override_inverter", inv); G.AA_DIAG.lastDesyncSide = inv and "inverted" or "normal"
        G.apA("override_desync_limits", lim, lim)
    else G.apA("override_body_yaw", false) end
    G.chokeTick(tickN, sk)
end

G.AS = { want = false, since = nil, holdUntil = 0, coolUntil = 0, ready = true, shootable = false, hum = nil, walk = nil }

function G.localCharacter()
    local lp = Players.LocalPlayer
    return lp and lp.Character
end

function G.brakeNow(factor)
    local char = G.localCharacter(); if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart"); if not root then return end
    local v = root.AssemblyLinearVelocity
    if v.X * v.X + v.Z * v.Z < 0.04 then return end
    root.AssemblyLinearVelocity = Vector3.new(v.X * factor, v.Y, v.Z * factor)
end

function G.freezeWalk()
    local char = G.localCharacter(); if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid"); if not hum then return end
    if G.AS.hum ~= hum then G.AS.hum, G.AS.walk = hum, nil end
    local ws = hum.WalkSpeed
    if ws > 0 then G.AS.walk = ws; hum.WalkSpeed = 0 end
end

function G.restoreWalk()
    local hum, walk = G.AS.hum, G.AS.walk
    G.AS.walk = nil
    if hum and walk then pcall(function() if hum.WalkSpeed == 0 then hum.WalkSpeed = walk end end) end
end

function G.autoStopRelease()
    G.AS.want, G.AS.since = false, nil
    G.S.stopKeys = false
    G.restoreWalk()
end

-- Can the current weapon fire at all? (knife, grenade, empty, reloading -> no stop)
function G.weaponReady()
    local ok, w = pcall(weapon.get_active)
    if not ok or type(w) ~= "table" then return true end
    if w.is_reloading == true then return false end
    if type(w.ammo) == "number" and w.ammo <= 0 and (tonumber(w.max_ammo) or 0) > 0 then return false end
    local n = string.lower(tostring(w.name or "") .. " " .. tostring(w.type or ""))
    return not G.has(n, "knife", "grenade", "flash", "smoke", "molotov", "decoy", "bomb", "c4", "melee")
end

-- Is there somebody we could damage right now? Does not depend on rage.get_target,
-- which stays empty while we are too inaccurate to shoot (i.e. while running).
function G.hasShot(dmg)
    local need = (G.S.hcNeed or 0) + 25
    local tgt = G.D.target
    if tgt then
        local ok, hc = pcall(function() return tonumber(tgt.hitchance) end)
        return not (ok and hc and hc >= need and need < 100)
    end
    for i = 1, G.S.enemN do
        local plr = G.ENEM[i]
        local st = G.ST[G.slotKey(plr)]
        local best = st and st.best or 0
        if best > 0 then
            if best >= dmg then return true end
            local okHp, hp = pcall(entity.get_player_health, plr)
            if best >= ((okHp and tonumber(hp)) or dmg) then return true end
        end
    end
    return false
end

function G.autoStopTick(tickN, now)
    if not (G.C.autostop and G.C.rage_on) or G.typingNow() then
        if G.AS.want or G.AS.walk then G.autoStopRelease() end
        return
    end
    local okG, grounded = pcall(movement.is_grounded)
    if okG and grounded == false then G.autoStopRelease(); return end

    if tickN % 8 == 1 then G.AS.ready = G.weaponReady() end
    if tickN % 2 == 0 or G.D.target then G.AS.shootable = G.AS.ready and G.hasShot(G.S.minDmg or 1) end
    if G.AS.shootable then G.AS.holdUntil = now + 0.18 end

    local want = G.AS.ready and now < G.AS.holdUntil and now >= G.AS.coolUntil
    if want then
        G.AS.since = G.AS.since or now
        if now - G.AS.since > (G.C.stop_max or 15) / 10 then
            G.AS.coolUntil, want = now + 0.6, false
        end
    end
    if not want then
        if G.AS.want or G.AS.walk then G.autoStopRelease() end
        return
    end

    G.AS.want = true
    local mode = G.C.stop_mode or "Hard"
    G.S.stopKeys = mode == "Keys"
    if mode == "Hard" then pcall(G.freezeWalk); pcall(G.brakeNow, 0)
    else
        G.restoreWalk()
        if mode == "Brake" then pcall(G.brakeNow, 0.12) end
    end
end

-- After a shot: give movement back for a moment so you can peek and hide.
function G.autoStopShot()
    local free = (G.C.stop_release or 35) / 100
    G.AS.since = nil
    if free > 0 then G.AS.coolUntil = os.clock() + free end
end

G.X = { dtNext = 0, lcLast = -99 }
function G.exploitTick(tickN, now)
    if not (G.C.lc_break and G.C.aa_on and G.C.fl_on) or tickN % 2 ~= 0 then return end
    if now - G.X.lcLast < (G.C.lc_cd or 800) / 1000 or not (G.D.exposed or (now - G.D.exposedAt) < 0.35) then return end
    local okS, sp = pcall(movement.get_speed)
    if not (okS and type(sp) == "number" and sp >= (G.C.lc_speed or 14)) then return end
    local okC, choking = pcall(aa.is_fake_lag_choking)
    if okC and choking == true then G.X.lcLast = now; G.A("force_teleport") end
end
function G.dtAssist(shot)
    if not G.C.dt_assist then return end
    local now = os.clock(); if now < G.X.dtNext or (shot and shot.hc and shot.hc < (G.C.dt_hc or 60)) then return end
    local okC, charged = pcall(rage.is_double_tap_charged); if not (okC and charged == true) then return end
    local okA, active = pcall(rage.is_double_tap_active); if okA and active == true then return end
    local okS, sp = pcall(movement.get_speed); if okS and type(sp) == "number" and sp > (G.C.dt_speed or 6) then return end
    G.X.dtNext = now + 0.6; G.R("shift_ticks", nil, true)
end

G.M = { keys = {} }
function G.setMoveKey(name, on)
    on = on == true; if (G.M.keys[name] == true) == on then return end; G.M.keys[name] = on
    local kc = Enum.KeyCode[name]; if kc then pcall(function() VIM:SendKeyEvent(on, kc, false, game) end) end
end
function G.releaseMoveKeys() for name, down in pairs(G.M.keys) do if down then G.setMoveKey(name, false) end end end
-- "Keys" stop method: tap the opposite direction while we still have speed.
function G.movementTick()
    if G.PK.dir and G.peekMethod() == "Keys" then return end
    if not G.S.stopKeys then G.releaseMoveKeys(); return end
    local okV, vel = pcall(movement.get_velocity); local cam = workspace.CurrentCamera
    if not (okV and typeof(vel) == "Vector3" and cam) then G.releaseMoveKeys(); return end
    local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
    local f = vel.X * look.X + vel.Z * look.Z
    local r = vel.X * right.X + vel.Z * right.Z
    G.setMoveKey("S", f > 2.5); G.setMoveKey("W", f < -2.5); G.setMoveKey("A", r > 2.5); G.setMoveKey("D", r < -2.5)
end

-- ---------------- Disguise (client side: only you see it) ----------------
G.DIS = { char = nil, sig = "", added = {}, hidden = {}, busy = false, ids = {} }
do
    local Players = game:GetService("Players")
    local LOOK = { "Accessory", "Shirt", "Pants", "ShirtGraphic", "BodyColors", "CharacterMesh" }
    local function isLook(o)
        for _, class in ipairs(LOOK) do if o:IsA(class) then return true end end
        return false
    end
    local function status(text) if G.disLabel then G.disLabel.Text = text end end
    -- originals are only unparented, so switching off gives the old look back
    local function hide(o)
        G.DIS.hidden[#G.DIS.hidden + 1] = { o = o, parent = o.Parent }
        o.Parent = nil
    end

    function G.DIS.restore()
        if G.DIS.conn then G.DIS.conn:Disconnect(); G.DIS.conn = nil end
        for _, part in ipairs(G.DIS.originals or {}) do pcall(function() part.LocalTransparencyModifier = 0 end) end
        G.DIS.originals = nil
        for _, o in ipairs(G.DIS.added) do pcall(function() o:Destroy() end) end
        for _, h in ipairs(G.DIS.hidden) do pcall(function() if h.parent and h.parent.Parent then h.o.Parent = h.parent end end) end
        if G.DIS.mesh then
            local m = G.DIS.mesh
            pcall(function() m.head.MeshId, m.head.TextureID = m.id, m.tex end)
        end
        G.DIS.added, G.DIS.hidden, G.DIS.mesh = {}, {}, nil
    end

    local function resolveId(text)
        local n = tonumber(text)
        if n then return n end
        local key = string.lower(text)
        if not G.DIS.ids[key] then
            local ok, id = pcall(function() return Players:GetUserIdFromNameAsync(text) end)
            if ok and type(id) == "number" then G.DIS.ids[key] = id end
        end
        return G.DIS.ids[key]
    end

    local function buildModel(id)
        local errors = {}
        local ways = {
            function() return Players:CreateHumanoidModelFromDescription(Players:GetHumanoidDescriptionFromUserId(id), Enum.HumanoidRigType.R6) end,
            function() return Players:CreateHumanoidModelFromUserId(id) end,
        }
        for _, way in ipairs(ways) do
            local ok, model = pcall(way)
            if ok and model then return model end
            errors[#errors + 1] = tostring(model)
        end
        return nil, table.concat(errors, " | ")
    end

    -- our body part for each avatar limb; names are compared without case, "_" and spaces
    local LIMBS = {
        Head = { "head" },
        Torso = { "torso", "uppertorso", "chest", "body" },
        ["Left Arm"] = { "leftarm", "leftupperarm", "larm" },
        ["Right Arm"] = { "rightarm", "rightupperarm", "rarm" },
        ["Left Leg"] = { "leftleg", "leftupperleg", "lleg" },
        ["Right Leg"] = { "rightleg", "rightupperleg", "rleg" },
    }
    local function clean(n) return (string.gsub(string.lower(n), "[%s_]", "")) end
    local function findParts(char)
        local byName, names = {}, {}
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then
                local k = clean(d.Name)
                if not byName[k] then byName[k] = d; names[#names + 1] = d.Name end
            end
        end
        local map, n = {}, 0
        for limb, aliases in pairs(LIMBS) do
            for _, a in ipairs(aliases) do
                if byName[a] then map[limb] = byName[a]; n = n + 1; break end
            end
        end
        return map, n, names, byName
    end

    local function apply(char, id, sig)
        local model, err = buildModel(id)
        if G.DIS.sig ~= sig or G.DIS.char ~= char or not char.Parent then if model then model:Destroy() end return end
        if not model then
            status("Failed: " .. string.sub(tostring(err), 1, 90))
            G.fault("disguise", err)
            return
        end
        local map, count, names, byName = findParts(char)
        if count < 2 then
            model:Destroy()
            local list = table.concat(names, ", ")
            status("Unknown rig: " .. string.sub(list, 1, 90))
            pcall(client.log, "[gid] character parts: " .. list)
            return
        end

        -- remember how hats sit on their limb before the joints are gone
        local hats = {}
        for _, acc in ipairs(model:GetChildren()) do
            local h = acc:IsA("Accessory") and acc:FindFirstChild("Handle")
            local w = h and h:FindFirstChildWhichIsA("JointInstance")
            if w and w.Part0 and w.Part1 then
                local limb = (w.Part0 == h) and w.Part1 or w.Part0
                local offset = (w.Part0 == h) and (w.C1 * w.C0:Inverse()) or (w.C0 * w.C1:Inverse())
                hats[#hats + 1] = { part = h, limb = limb.Name, offset = offset }
            end
        end
        local follow = {}
        for limb, mine in pairs(map) do
            local theirs = model:FindFirstChild(limb)
            if theirs then follow[#follow + 1] = { part = theirs, to = mine } end
        end
        for _, h in ipairs(hats) do
            if map[h.limb] then follow[#follow + 1] = { part = h.part, to = map[h.limb], offset = h.offset } end
        end
        local used, shown = {}, {}
        for _, f in ipairs(follow) do used[f.part] = true end
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("JointInstance") then d:Destroy()
            elseif d:IsA("BasePart") then
                d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
                if used[d] then shown[#shown + 1] = d else d.Transparency = 1 end
            end
        end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if hum then pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end) end
        model.Name = "GIDSkin"
        model.Parent = workspace.CurrentCamera
        G.DIS.added[#G.DIS.added + 1] = model

        local originals = {}
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then originals[#originals + 1] = d end
        end
        local headPart = map.Head or byName.head
        G.DIS.originals = originals
        G.DIS.conn = game:GetService("RunService").RenderStepped:Connect(function()
            local cam = workspace.CurrentCamera
            local firstPerson = headPart and cam and (cam.CFrame.Position - headPart.Position).Magnitude < 1.5
            for _, f in ipairs(follow) do
                if f.to.Parent then f.part.CFrame = f.offset and (f.to.CFrame * f.offset) or f.to.CFrame end
            end
            for _, part in ipairs(shown) do part.LocalTransparencyModifier = firstPerson and 1 or 0 end
            for _, part in ipairs(originals) do part.LocalTransparencyModifier = 1 end
        end)
        status("Wearing " .. tostring(id) .. " (" .. count .. "/6 limbs)")
        G.toast("Disguise", "Skin applied", 1.6)
    end

    function G.disApply()
        local text = string.gsub(tostring(G.U.dis_user.get()), "%s+", "")
        if text == "" then status("Type a nick or UserId first"); return end
        G.C.dis_user = text
        G.U.dis_on:set(true)
        G.C.dis_on = true
        if G.DIS.busy then status("Still loading..."); return end
        G.DIS.sig = "\0"
        G.DIS.tick()
    end

    -- cheap check a few times a second: handles respawns, config loads and edits
    function G.DIS.tick()
        local lp = Players.LocalPlayer
        local char = lp and (lp.Character or workspace:FindFirstChild(lp.Name))
        local text = string.gsub(tostring(G.C.dis_user or ""), "%s+", "")
        local sig = (G.C.dis_on and text ~= "") and string.lower(text) or ""
        if (char == G.DIS.char and sig == G.DIS.sig) or G.DIS.busy then return end
        G.DIS.restore()
        G.DIS.char, G.DIS.sig = char, sig
        if sig == "" then status("Off"); return end
        if not char then G.DIS.char = nil; status("No character found (spawn first)"); return end
        G.DIS.busy = true
        status("Loading...")
        task.spawn(function()
            local ok, err = pcall(function()
                local id = resolveId(text)
                if not id then
                    status("Player not found: " .. text)
                    G.toast("Disguise", "Player not found: " .. text, 2.5)
                    return
                end
                apply(char, id, sig)
            end)
            if not ok then status("Failed: " .. string.sub(tostring(err), 1, 90)); G.fault("disguise", err) end
            G.DIS.busy = false
        end)
    end
end


-- ---------------- Disguise: W follows the camera heading ----------------
-- Keep the real Humanoid as the mover; the disguised limbs already mirror it.
-- This is intentionally skipped when CFrame Walk, Quick Stop or AI Peek owns movement.
game:GetService("RunService").RenderStepped:Connect(function()
    if G.C.dis_on ~= true or not G.DIS.conn then return end
    if G.C.cf_walk_on == true or G.AS.want or G.PK.dir then return end
    if G.typingNow() or not G.keyDown("W") then return end

    local char = G.localCharacter()
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local cam = workspace.CurrentCamera
    if not (hum and root and hum.Health > 0 and cam) then return end

    local forward = flatUnit(cam.CFrame.LookVector)
    if not forward then forward = flatUnit(root.CFrame.LookVector) end
    if not forward then return end

    -- Preserve W as camera-forward; include A/D for natural diagonal steering.
    local direction = forward
    local right = flatUnit(cam.CFrame.RightVector)
    if right then
        if G.keyDown("A") then direction = direction - right end
        if G.keyDown("D") then direction = direction + right end
    end
    if direction.Magnitude < 0.05 then return end
    direction = direction.Unit

    pcall(function()
        hum:Move(direction, false) -- false = direction is already in world space
        -- Explicitly align the root with camera yaw, including games with AutoRotate off.
        local position = root.Position
        root.CFrame = CFrame.new(position, position + direction)
    end)
end)

function G.miscTick()
    G.DIS.tick()
    local sig = tostring(G.C.ct_on) .. "|" .. tostring(G.C.ct_text) .. "|" .. tostring(G.C.ct_mode) .. "|" .. tostring(G.C.ct_speed)
    if sig ~= G.S.ctSig then
        G.S.ctSig = sig
        if not G.C.ct_on then pcall(clantag.reset)
        else local txt = tostring(G.C.ct_text or ""); if txt == "" then txt = "gid.lua" end
            pcall(clantag.set, string.sub(txt, 1, 32), string.lower(tostring(G.C.ct_mode)), (G.C.ct_speed or 300) / 1000) end
    end
    local hsig = tostring(G.C.hs_on) .. "|" .. tostring(G.C.hs_name) .. "|" .. tostring(G.C.hs_vol) .. "|" .. tostring(G.C.hs_pitch)
    if hsig ~= G.S.hsSig then
        G.S.hsSig = hsig
        if G.C.hs_on then pcall(sounds.override_hitsound, G.C.hs_name, (G.C.hs_vol or 100) / 100, (G.C.hs_pitch or 100) / 100)
        else pcall(sounds.reset_hitsound) end
    end
    local ksig = tostring(G.C.kl_on) .. "|" .. tostring(G.C.kl_name)
    if ksig ~= G.S.klSig then
        G.S.klSig = ksig
        if G.C.kl_on then pcall(sounds.override_killsound, G.C.kl_name, 1.0, 1.0) else pcall(sounds.reset_killsound) end
    end
end

function G.trackBind(key, state, label)
    local prev = G.prevBind[key]; G.prevBind[key] = state
    if prev ~= nil and prev ~= state then G.toast("gid.lua", label .. ": " .. (state and "ON" or "OFF"), 1.0) end
end

G.HUD_STATE = { stand = "STAND", move = "MOVE", air = "AIR", crouch = "CROUCH" }
G.hudOut = {}
function G.hudTick(now)
    local showCrosshair = G.C.hud_on == true or G.GIDUI.editing()
    if not showCrosshair then
        G.GIDUI.hud(nil)
    else
        local col = G.GIDUI.hudColors
        table.clear(G.hudOut)
        G.hudOut.title = { "GID", math.sin(now * 3) > 0 and col.white or col.accent }
        local charge
        local okA, active = pcall(rage.is_double_tap_active)
        if okA and active == true then
            local okC, ticks = pcall(rage.get_double_tap_charge)
            charge = okC and type(ticks) == "number" and clamp(ticks / 14, 0, 1) or 1
            G.hudOut.dt = { "DT", charge >= 1 and col.green or col.orange }
        end
        if G.C.res_on then G.hudOut.res = { string.upper(tostring(G.C.res_mode)) .. (G.LEAK.active and " + LEAK" or ""), col.accent } end
        if G.C.aa_on then G.hudOut.state = { G.HUD_STATE[G.AA_DIAG.lastState] or "STAND", col.sub } end
        if G.S.invActive and G.S.invYaw then G.hudOut.inv = { "INV " .. tostring(G.S.invYaw), col.accent } end
        if G.K("k_mindmg") then G.hudOut.dmg = { "DMG " .. tostring(G.C.ov_dmg), col.white } end
        if G.K("k_baim") then G.hudOut.baim = { "BAIM", col.red } end
        if G.K("k_safe") then G.hudOut.safe = { "SAFE", col.green } end
        G.GIDUI.hud(G.hudOut, charge)
    end

    local username = "player"
    pcall(function()
        local lp = game:GetService("Players").LocalPlayer
        if lp and type(lp.Name) == "string" then username = lp.Name end
    end)
    local ping = 0
    local pingOK, pingValue = pcall(G.getPingMs)
    if pingOK then ping = tonumber(pingValue) or 0 end
    G.GIDUI.watermark(G.C.wm_on ~= false, username, ping, G.VERSION)

    local activeBinds = {}
    local bindNames = {
        k_mindmg = "Min Damage", k_baim = "Force Baim", k_safe = "Safe Point",
        k_peek = "AI Peek", k_invert = "Inverter",
    }
    for _, key in ipairs({ "k_peek", "k_mindmg", "k_baim", "k_safe", "k_invert" }) do
        if G.K(key) then
            local handle = G.KBH[key]
            local keyName = "ON"
            if handle then
                local ok, bindName = pcall(handle.state)
                if ok and type(bindName) == "string" and bindName ~= "" then keyName = bindName end
            end
            activeBinds[#activeBinds + 1] = { name = bindNames[key] or key, key = keyName }
        end
    end
    G.GIDUI.hotkeys(G.C.hk_on == true, activeBinds)
end

-- ==========================================
-- AI PEEK: hold the key. Samples points to both sides, picks the one that can
-- damage an enemy (weighted by which side worked before), walks out, returns.
-- ==========================================
G.PK = { phase = "idle", driving = false, home = nil, goal = nil, side = 0, t = 0, shot = false, score = { [1] = 0, [-1] = 0 } }

G.PK.order, G.PK.auto = { "Humanoid", "Keys", "Velocity" }, 1

function G.peekMethod()
    local m = G.C.pk_move
    if m and m ~= "Auto" then return m end
    return G.PK.order[G.PK.auto]
end

-- ---------------- CFrame Walk (manual, camera-relative keyboard input) ----------------
-- Read keys through the Lua API instead of Humanoid.MoveDirection: setting
-- WalkSpeed to zero can make MoveDirection unusable in some controllers.
G.CFM = { hum = nil, walkSpeed = nil }

local function flatUnit(v)
    if typeof(v) ~= "Vector3" then return nil end
    local flat = Vector3.new(v.X, 0, v.Z)
    local mag = flat.Magnitude
    if mag < 0.001 then return nil end
    return flat / mag
end

function G.cameraInputDirection()
    local cam = workspace.CurrentCamera
    if not cam then return nil end

    local forward = flatUnit(cam.CFrame.LookVector)
    local right = flatUnit(cam.CFrame.RightVector)
    if not forward then
        local char = G.localCharacter()
        local root = char and char:FindFirstChild("HumanoidRootPart")
        forward = root and flatUnit(root.CFrame.LookVector)
    end
    if not forward or not right then return nil end

    local direction = Vector3.new(0, 0, 0)
    if G.keyDown("W") then direction = direction + forward end
    if G.keyDown("S") then direction = direction - forward end
    if G.keyDown("D") then direction = direction + right end
    if G.keyDown("A") then direction = direction - right end

    local magnitude = direction.Magnitude
    if magnitude < 0.05 then return nil end
    return direction / magnitude
end

function G.cframeWalkRestore()
    local hum, walkSpeed = G.CFM.hum, G.CFM.walkSpeed
    G.CFM.hum, G.CFM.walkSpeed = nil, nil
    if not (hum and type(walkSpeed) == "number") then return end
    pcall(function()
        if hum.Parent and hum.WalkSpeed == 0 then
            -- Hand the saved speed back to Quick Stop if it is currently holding Hard stop.
            if G.AS.want and G.C.stop_mode == "Hard" then
                G.AS.hum, G.AS.walk = hum, walkSpeed
            else
                hum.WalkSpeed = walkSpeed
            end
        end
    end)
end

function G.cframeWalkTick(dt)
    if G.C.cf_walk_on ~= true or G.typingNow() then
        G.cframeWalkRestore()
        return
    end

    local char = G.localCharacter()
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not (hum and root and hum.Health > 0) then
        G.cframeWalkRestore()
        return
    end

    if G.CFM.hum ~= hum then
        G.cframeWalkRestore()
        G.CFM.hum = hum
        -- Auto Stop may already have saved the pre-stop speed for this Humanoid.
        G.CFM.walkSpeed = (G.AS.hum == hum and G.AS.walk) or hum.WalkSpeed
    end

    -- Keep native translation off; the CFrame step below is the only horizontal mover.
    local speedOk = pcall(function()
        if hum.WalkSpeed ~= 0 then
            if not G.AS.want then G.CFM.walkSpeed = hum.WalkSpeed end
            hum.WalkSpeed = 0
        end
    end)
    if not speedOk then return end

    -- Quick Stop and AI Peek retain ownership while active.
    if G.AS.want or G.PK.dir then return end

    local velocity = root.AssemblyLinearVelocity
    pcall(function()
        if math.abs(velocity.X) > 0.01 or math.abs(velocity.Z) > 0.01 then
            root.AssemblyLinearVelocity = Vector3.new(0, velocity.Y, 0)
        end
    end)

    local direction = G.cameraInputDirection()
    if not direction then return end

    local speed = clamp(tonumber(G.C.cf_walk_speed) or 32, 8, 120)
    local step = clamp(tonumber(dt) or (1 / 60), 0, 0.05)
    if step <= 0 then return end

    pcall(function()
        local nextPosition = root.Position + direction * speed * step
        -- Face the actual travel direction as well as translating the root.
        root.CFrame = CFrame.new(nextPosition, nextPosition + direction)
    end)
end

-- Heartbeat runs after the physics step, so physics is less likely to overwrite
-- the CFrame displacement in the same frame.
game:GetService("RunService").Heartbeat:Connect(function(dt)
    G.cframeWalkTick(dt)
end)

client.set_event_callback("shutdown", function()
    G.cframeWalkRestore()
    G.autoStopRelease()
end)

-- ---------------- AI Peek ----------------
game:GetService("RunService").Stepped:Connect(function(_, dt)
    local dir = G.PK.dir
    if not dir then return end
    local char = G.localCharacter()
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not (hum and root) then return end
    local now, method = os.clock(), G.peekMethod()
    -- Auto: no progress in 0.25 s means the game ignores this method, try the next
    if not G.PK.checkPos then
        G.PK.checkPos, G.PK.checkT = root.Position, now
    elseif now - G.PK.checkT > 0.25 then
        local m = root.Position - G.PK.checkPos
        if m.X * m.X + m.Z * m.Z < 0.16 and (G.C.pk_move or "Auto") == "Auto" then
            G.releaseMoveKeys()
            G.PK.auto = G.PK.auto % #G.PK.order + 1
            method = G.peekMethod()
        end
        G.PK.checkPos, G.PK.checkT = root.Position, now
    end
    local speed = G.AS.walk or hum.WalkSpeed
    if speed <= 0 then speed = 16 end
    if method == "Humanoid" then
        pcall(function() hum:Move(dir, false) end)
    elseif method == "Keys" then
        local cam = workspace.CurrentCamera
        local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
        local f = dir:Dot(Vector3.new(look.X, 0, look.Z).Unit)
        local r = dir:Dot(Vector3.new(right.X, 0, right.Z).Unit)
        G.setMoveKey("W", f > 0.38); G.setMoveKey("S", f < -0.38)
        G.setMoveKey("D", r > 0.38); G.setMoveKey("A", r < -0.38)
    elseif method == "Velocity" then
        pcall(function()
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(dir.X * speed, v.Y, dir.Z * speed)
        end)
    else
        pcall(function()
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
            root.CFrame = root.CFrame + dir * speed * math.min(dt or 0.016, 0.05)
        end)
    end
end)

function G.peekHalt()
    if not G.PK.dir then return end
    G.PK.dir, G.PK.checkPos = nil, nil
    G.releaseMoveKeys()
    local char = G.localCharacter()
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then pcall(function() hum:Move(Vector3.new(0, 0, 0), false) end) end
end

function G.peekStop()
    G.peekHalt()
    G.PK.phase, G.PK.driving, G.PK.home, G.PK.goal, G.PK.scan, G.PK.info = "idle", false, nil, nil, nil, nil
end

-- true when arrived
function G.peekSteer(pos, goal)
    local d = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
    if d.Magnitude < 0.9 then G.peekHalt(); return true end
    G.PK.dir, G.PK.driving = d.Unit, true
    return false
end

-- our own lines: fixed count, hidden when not needed, so nothing piles up
do
    local N, lines = 40, {}
    for i = 1, N do
        local l = Drawing.new("Line")
        l.Thickness, l.Color, l.Visible = 2, Color3.fromRGB(84, 101, 245), false
        lines[i] = l
    end
    local dot = Drawing.new("Circle")
    dot.Radius, dot.Color, dot.Filled, dot.Visible = 6, Color3.fromRGB(120, 225, 140), true, false
    local text = Drawing.new("Text")
    text.Size, text.Center, text.Outline, text.Color, text.Visible = 14, true, true, Color3.fromRGB(235, 235, 240), false

    local function project(p)
        local x, y, on = render.world_to_screen(p)
        return Vector2.new(x, y), on
    end

    game:GetService("RunService").RenderStepped:Connect(function()
        local center = G.PK.home
        -- preview around yourself while the menu is open, to tune the radius
        if not center and G.GIDUI.isOpen() then
            local char = G.localCharacter()
            local root = char and char:FindFirstChild("HumanoidRootPart")
            center = root and root.Position
        end
        local show = G.C.pk_draw and center ~= nil
        local radius = G.C.pk_dist or 8
        for i = 1, N do
            local l = lines[i]
            if show then
                local a1, a2 = (i - 1) / N * math.pi * 2, i / N * math.pi * 2
                local p1, on1 = project(center + Vector3.new(math.cos(a1) * radius, -2.8, math.sin(a1) * radius))
                local p2, on2 = project(center + Vector3.new(math.cos(a2) * radius, -2.8, math.sin(a2) * radius))
                l.From, l.To, l.Visible = p1, p2, on1 and on2
            else
                l.Visible = false
            end
        end
        local goal = G.C.pk_draw and G.PK.phase == "out" and G.PK.goal
        if goal then
            local p, on = project(goal)
            dot.Position, dot.Visible = p, on
        else
            dot.Visible = false
        end
        local cam = workspace.CurrentCamera
        if G.PK.home and cam then
            text.Text = "PEEK: " .. tostring(G.PK.info or G.PK.phase)
            text.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2 + 90)
            text.Visible = true
        else
            text.Visible = false
        end
    end)

    client.set_event_callback("shutdown", function()
        for i = 1, N do pcall(function() lines[i]:Remove() end) end
        pcall(function() dot:Remove() end)
        pcall(function() text:Remove() end)
    end)
end
pcall(render3d.clear)

function G.peekSay(text)
    G.PK.info = text
    local now = os.clock()
    if now - (G.PK.saidAt or 0) < 1.5 then return end
    G.PK.saidAt = now
    G.toast("AI PEEK", text, 1.5)
end

-- the list of points is built once, then tested two per tick (no lag spikes)
function G.peekScan(home)
    local list = {}
    for i = 1, G.S.enemN do
        local plr = G.ENEM[i]
        local ok, ep = pcall(entity.get_player_position, plr)
        if ok and typeof(ep) == "Vector3" then
            local flat = Vector3.new(ep.X - home.X, 0, ep.Z - home.Z)
            if flat.Magnitude > 1 then
                local fwd = flat.Unit
                local right = Vector3.new(-fwd.Z, 0, fwd.X)
                for k = 1, 3 do
                    local dist = (G.C.pk_dist or 8) * k / 3
                    for _, side in ipairs({ 1, -1 }) do
                        list[#list + 1] = { plr = plr, side = side, dist = dist, p = home + right * (side * dist) }
                        list[#list + 1] = { plr = plr, side = side, dist = dist, p = home + (right * side + fwd).Unit * dist }
                    end
                end
            end
        end
    end
    return { list = list, i = 1, best = nil, bestSc = -math.huge, top = 0 }
end

function G.peekStep(scan, home)
    local eye = G.D.eye
    if not eye then return end
    for _ = 1, 2 do
        local c = scan.list[scan.i]
        if not c then return end
        scan.i = scan.i + 1
        if G.traceFrac(home, c.p) >= 0.95 and G.traceFrac(c.p, c.p - Vector3.new(0, 8, 0)) < 1 then
            local from = c.p + (eye - home)
            local hp = tonumber(G.try("hp", entity.get_player_health, c.plr)) or 100
            local okH, head = pcall(rage.get_damage, from, c.plr, "head")
            head = okH and tonumber(head) or 0
            local okB, body = pcall(rage.get_damage, from, c.plr, "chest")
            local dmg = math.max(head, okB and tonumber(body) or 0)
            scan.top = math.max(scan.top, dmg)
            if dmg >= math.min(G.S.minDmg or 1, hp) then
                local sc = math.min(dmg, hp) - c.dist * 2 + (dmg >= hp and 50 or 0) + G.PK.score[c.side] * 8
                if sc > scan.bestSc then scan.best, scan.bestSc = c, sc end
            end
        end
    end
end

function G.peekHurt()
    if G.PK.phase ~= "out" and G.PK.phase ~= "back" then return end
    G.PK.score[G.PK.side] = clamp((G.PK.score[G.PK.side] or 0) - 1, -3, 3)
    if G.PK.phase == "out" then G.PK.phase = "back" end
end

function G.peekShot()
    if G.PK.phase ~= "out" then return end
    G.PK.shot = true
    G.PK.score[G.PK.side] = clamp((G.PK.score[G.PK.side] or 0) + 0.5, -3, 3)
    G.PK.phase, G.PK.t = "back", os.clock()
end

function G.peekTick(lpl, tickN, now)
    if not (G.K("k_peek") and G.C.rage_on) or G.typingNow() then
        if G.PK.phase ~= "idle" then G.peekStop() end
        return
    end
    local ok, pos = pcall(entity.get_player_position, lpl)
    if not (ok and typeof(pos) == "Vector3") then return end
    local pk = G.PK
    if pk.phase == "idle" then pk.phase, pk.home, pk.t = "wait", pos, 0 end

    if pk.phase == "wait" then
        if now >= pk.t then
            if not G.weaponReady() then
                G.peekSay("weapon not ready")
            elseif G.S.enemN == 0 then
                G.peekSay("no enemies")
            else
                if not pk.scan then pk.scan = G.peekScan(pk.home) end
                pk.info = pk.info or "searching"
                G.peekStep(pk.scan, pk.home)
                if pk.scan.i > #pk.scan.list then
                    local c = pk.scan.best
                    if c then
                        pk.goal, pk.side, pk.phase, pk.t = c.p, c.side, "out", now
                    else
                        pk.t = now + 0.15
                        G.peekSay(string.format("no point: best %d dmg, need %d", math.floor(pk.scan.top), G.S.minDmg or 1))
                    end
                    pk.scan = nil
                end
            end
        end
    elseif pk.phase == "out" then
        if now - pk.t > 1.2 then pk.phase = "back"
        else
            local left = Vector3.new(pk.goal.X - pos.X, 0, pk.goal.Z - pos.Z).Magnitude
            if left > 1.5 then
                -- still on the way: auto stop stays off
                G.AS.coolUntil = now + 0.1
                if G.AS.want or G.AS.walk then G.autoStopRelease() end
                G.peekSteer(pos, pk.goal)
            else
                G.peekHalt()
            end
            pk.info = string.format("out (%s) %.1f left", G.peekMethod(), left)
        end
    end
    if pk.phase == "back" then
        pk.info = "back (" .. G.peekMethod() .. ")"
        -- auto stop must not freeze the way home
        G.AS.coolUntil = now + 0.15
        if G.AS.want or G.AS.walk then G.autoStopRelease() end
        if G.peekSteer(pos, pk.home) or now - pk.t > 2.5 then
            G.peekHalt() pk.phase, pk.driving, pk.t = "wait", false, now + 0.35 end
    end

end

function G.onTick()
    local tickN = G.S.tc + 1; G.S.tc = tickN; local now = os.clock()
    G.pollBinds()

    local lpl = entity.get_local_player()
    local okA, alive = pcall(entity.is_alive, lpl)
    if not (okA and alive) then G.autoStopRelease(); G.peekStop(); G.releaseMoveKeys(); G.D.lastHp = nil; if G.GIDUI.editing() then G.hudTick(now) else G.GIDUI.hud(nil) end; return end

    local okT, tgt = pcall(rage.get_target); G.D.target = okT and tgt or nil
    local okE, eye = pcall(client.eye_position); G.D.eye = (okE and typeof(eye) == "Vector3") and eye or nil

    G.refreshServerInfo()
    if tickN - (G.S.enemyRefreshTick or 0) >= 2 then
        G.S.enemyRefreshTick = tickN
        G.refreshEnemies()
    end
    if tickN % 8 == 1 or not G.S.group then G.S.group = G.weaponGroup() end
    if G.S.group ~= G.HCB.group then G.HCB.group, G.HCB.bump, G.HCB.rate = G.S.group, 0, 0; G.S.rageSig = nil end

    if G.C.rage_on then
        if G.S.rageState ~= true then
            local enabled = G.R("override_enabled", true)
            G.S.rageState = enabled and true or nil
            if enabled then G.S.rageSig = nil end
        end
        if G.S.tc % 64 == 0 then G.S.selSent, G.S.baimSent, G.S.safeSent = nil, nil, nil end
        if G.S.selSent ~= G.C.target then G.S.selSent = G.C.target; G.R("override_target_selection", G.C.target) end
        local dmg, hc = G.computeBase(); local gmask = G.hitboxMask()
        G.applyGlobalRage(dmg, hc, gmask)
        local fb, fs = G.K("k_baim"), G.K("k_safe")
        if G.S.baimSent ~= fb then G.S.baimSent = fb; G.R("override_force_baim", fb) end
        if G.S.safeSent ~= fs then G.S.safeSent = fs; G.R("override_force_safe_point", fs) end

        local mode = G.C.res_mode
        local rsig = tostring(G.C.res_on) .. mode .. tostring(G.C.res_baim)
        if rsig ~= G.S.resSig then
            G.S.resSig = rsig; pcall(plist.reset_all)
            for _, s in pairs(G.ST) do s.applied, s.forced, s.baimApplied, s.safeApplied, s.mdApplied, s.hbMask, s.prioApplied, s.gated = nil, nil, nil, nil, nil, nil, nil, nil end
            G.R("set_resolver_enabled", G.C.res_on)
            local nativeMode = (mode == "Brute-force") and "Brute-force" or ((mode == "Freestanding") and "Freestanding" or "Adaptive")
            G.R("set_resolver_mode", nativeMode)
            G.R("set_resolver_baim_after_misses", mode == "Smart" and 0 or (G.C.res_baim or 2))
        end
        G.S.customRes = (G.C.res_on == true)
        G.S.dmgSlot = (tickN % 4 == 0 and G.S.enemN > 0) and G.slotKey(G.ENEM[math.floor(tickN / 4) % G.S.enemN + 1]) or nil
        for i = 1, G.S.enemN do
            local plr = G.ENEM[i]; local slot = G.slotKey(plr); local st = G.getST(slot)
            if G.S.customRes then G.phaseGate(plr, st, tickN) end
            if G.S.customRes then G.resolveEnemy(plr, st, tickN, now) end
            if slot == G.S.dmgSlot or (tickN + i) % 4 == 0 then G.perPlayerRage(plr, slot, st, dmg, tickN, now, gmask) end
        end
    elseif G.S.rageState ~= false then
        local disabled = G.R("override_enabled", false)
        G.S.rageState = disabled and false or nil
        G.S.selSent, G.S.baimSent, G.S.safeSent = nil, nil, nil
        G.S.customRes = false
        pcall(plist.reset_all)
        G.S.resSig = nil
    end

    G.aaTick(lpl, tickN, now); G.exploitTick(tickN, now); G.autoStopTick(tickN, now); G.peekTick(lpl, tickN, now); G.movementTick()
    if G.C.re_leak and G.C.aa_on and G.C.ds_on and (tickN % (G.LEAK.active and 16 or 4) == 0) then G.leakSample(lpl, tickN) end
    if tickN % 8 == 0 then G.miscTick() end
    if tickN % 4 == 0 then G.hudTick(now) end
    if tickN % 16 == 0 and G.syncScope then G.syncScope() end

    G.trackBind("mindmg", G.K("k_mindmg"), "Min damage override")
    G.trackBind("baim", G.K("k_baim"), "Force baim")
    G.trackBind("safe", G.K("k_safe"), "Force safe point")
end

events.on_tick(function()
    local started = os.clock()
    local ok, err = pcall(G.onTick)
    if not ok then G.fault("tick", err) end
    local now = os.clock()
    local ms = (now - started) * 1000
    local d = G.AIM_DIAG
    d.ms, d.n = d.ms + ms, d.n + 1
    if ms > d.peak then d.peak = ms end
    if now - d.at >= 1 then
        if d.label and G.GIDUI.isOpen() then
            d.label.Text = string.format("tick %.2f / %.2f ms  S:%d H:%d M:%d", d.ms / d.n, d.peak, d.shots, d.hits, d.misses)
        end
        d.ms, d.n, d.peak, d.at = 0, 0, 0, now
    end
end)

G.eventLogAt = {}
function G.dumpEvent(tag, e)
    local now = os.clock()
    if now - (G.eventLogAt[tag] or -10) < 1 then return end
    G.eventLogAt[tag] = now
    local text = tostring(e)
    if type(e) == "table" then
        local parts = {}
        for k, v in pairs(e) do parts[#parts + 1] = tostring(k) .. "=" .. tostring(v) end
        table.sort(parts); text = table.concat(parts, ", ")
    end
    pcall(client.error, "[gid][event] " .. tag .. ": " .. text)
end

function G.parseMissKind(e)
    local code = e.code or e.miss_code or e.type_id or e.reason_id
    if type(code) == "number" then
        if code == 1 then return "spread" elseif code == 2 then return "resolver" elseif code == 3 then return "occlusion"
        elseif code == 4 then return "death_local" elseif code == 5 then return "death_target" elseif code == 7 then return "lagcomp" end
    end
    local r = string.lower(tostring(e.reason or e.flags or e.miss_reason or "unknown"))
    if string.find(r, "spread", 1, true) then return "spread" end
    if string.find(r, "occlu", 1, true) then return "occlusion" end
    if string.find(r, "death (local)", 1, true) or string.find(r, "local death", 1, true) then return "death_local" end
    if string.find(r, "death (target)", 1, true) or string.find(r, "target death", 1, true) then return "death_target" end
    if string.find(r, "lagcomp", 1, true) or string.find(r, "lag comp", 1, true) then return "lagcomp" end
    if r == "resolver" or string.find(r, "resolver", 1, true) then return "resolver" end
    return "unknown"
end

-- Exploit: the first shot is out; point the resolver at the mirrored angle so the
-- DoubleTap follow-up covers the other side.
function G.dtBracket(slot, st, shot, e)
    if not (G.C.re_on and G.C.re_bracket and G.C.res_on and st and st.forced) then return false end
    local a = st.applied
    if not a or math.abs(a) < 12 or G.S.tc < (st.bracketCd or 0) or st.conf >= 0.85 then return false end
    local plr = e.player
    if plr == nil then
        for i = 1, G.S.enemN do if G.slotKey(G.ENEM[i]) == slot then plr = G.ENEM[i]; break end end
    end
    if plr == nil then return false end
    local okC, charged = pcall(rage.is_double_tap_charged)
    if not (okC and charged == true) then return false end
    local b = (G.C.res_mode == "AI" and st.aiSecond) or -a
    st.bracketA, st.bracketUntil, st.bracketCd = b, G.S.tc + 6, G.S.tc + 40
    shot.bracket = true
    if G.P("set", plr, "Override yaw offset", b) then st.applied, st.leakUsed = b, nil end
    local okA, active = pcall(rage.is_double_tap_active)
    if not (okA and active == true) then G.R("shift_ticks", nil, true) end
    return true
end

function G.applyConfirmedHit(slot, shot, where)
    local head = string.find(tostring(where or ""), "HEAD", 1, true) ~= nil
    if head then G.leakResult(shot, true) end
    G.stats.hits = G.stats.hits + 1; G.AIM_DIAG.hits = G.AIM_DIAG.hits + 1; G.AIM_DIAG.last = "hit"; G.hcRecord("hit")
    if slot ~= nil then
        G.HURT_ACK[slot] = os.clock(); local st = G.getST(slot)
        st.misses, st.baimMiss = 0, false; st.hitStreak = (st.hitStreak or 0) + 1
        if shot and shot.custom and shot.off ~= nil then
            if G.C.res_learn then
                G.learn(st, shot.off, head and 2.0 or 0.4)
                if head then G.recordSide(st, shot.off, true); st.lastHitA, st.lastMissA = shot.off, nil end
                G.aiLearn(st, shot.x, 1, head and 1 or 0.25)
            end
            if head and G.C.res_lock then st.locks[shot.cls or st.cls] = { a = shot.off, t = os.clock() } end
            st.preferCustom = os.clock() + 25
        end
    end
end

client.set_event_callback("aim_fire", function(e)
    G.AIM_DIAG.shots = G.AIM_DIAG.shots + 1; G.AIM_DIAG.last = "shot"
    if type(e) ~= "table" then return end
    local slot = G.targetSlot(e); local st = slot ~= nil and G.ST[slot] or nil; local forced = st ~= nil and st.forced == true
    local shot = { t = os.clock(), hc = tonumber(e.hitchance), custom = forced, off = forced and st.applied or nil, cls = st and st.cls or 1, leak = forced and st.leakUsed or nil, x = forced and G.C.res_mode == "AI" and st.aiX or nil }
    if e.id ~= nil then G.SHOTS[e.id] = shot end; if slot ~= nil then G.LASTSHOT[slot] = shot end
    G.S.shotN = G.S.shotN + 1; if G.S.shotN % 24 == 0 then G.purgeShots() end; if not G.dtBracket(slot, st, shot, e) then G.dtAssist(shot) end; G.autoStopShot(); G.peekShot()
end)

G.HITGROUP_NAMES = {
    [0] = "BODY", [1] = "HEAD", [2] = "CHEST", [3] = "STOMACH",
    [4] = "LEFT ARM", [5] = "RIGHT ARM", [6] = "LEFT LEG", [7] = "RIGHT LEG",
    [8] = "NECK"
}

function G.hitlogName(e, slot)
    local name = e.name or e.player_name or e.victim_name
    if type(name) == "string" and name ~= "" then return name end
    local who = e.player or e.target or e.victim
    if who ~= nil and type(who) ~= "number" and type(who) ~= "string" then
        local ok, value = pcall(function() return who.Name or who.name end)
        if ok and type(value) == "string" and value ~= "" then return value end
    end
    if slot ~= nil then
        local ok, value = pcall(entity.get_player_name, slot)
        if ok and type(value) == "string" and value ~= "" then return value end
    end
    return "PLAYER"
end

function G.hitlogWhere(e)
    local value = e.hitgroup_name or e.hitbox_name
    if type(value) == "string" and value ~= "" then return string.upper(value) end
    value = e.hitbox or e.hitgroup
    if type(value) == "string" and value ~= "" then return string.upper(value) end
    local numeric = tonumber(value)
    return G.HITGROUP_NAMES[numeric] or "BODY"
end

function G.showHitlog(e, slot, damage)
    local name = G.hitlogName(e, slot)
    local health = tonumber(e.health_remaining or e.remaining_health or e.health)
    if damage > 100 or (health ~= nil and health <= 0) then
        G.toast("KILLED", name, 2.4)
        return
    end
    local hpText = health and tostring(math.max(0, math.floor(health))) or "?"
    local line = name .. " IN THE " .. G.hitlogWhere(e) .. " FOR " ..
        tostring(math.floor(damage)) .. " DAMAGE (" .. hpText .. " HEALTH LEFT)"
    G.toast("HIT", line, 2.0)
end

client.set_event_callback("player_hurt", function(e)
    if type(e) ~= "table" then G.dumpEvent("player_hurt", e); return end
    local lpl = entity.get_local_player()
    local mySlot = lpl and G.slotKey(lpl) or nil
    local hurt = e.slot or e.victim or e.player
    if hurt ~= nil and (hurt == lpl or hurt == mySlot) then G.peekHurt() end
    local attacker = e.attacker
    if attacker ~= nil then
        local attackerSlot = (type(attacker) == "number" or type(attacker) == "string") and attacker or G.slotKey(attacker)
        if attacker ~= lpl and attackerSlot ~= mySlot then return end
    end
    local damage = tonumber(e.damage) or 0
    if damage <= 0 then return end

    local victim = e.slot or e.victim or e.player or e.target
    local slot = (type(victim) == "number" or type(victim) == "string") and victim or (victim and G.slotKey(victim))
    local now = os.clock()
    local previousAck = slot ~= nil and G.HURT_ACK[slot] or nil
    if previousAck and now - previousAck <= 0.25 then return end

    local shot = slot ~= nil and G.LASTSHOT[slot] or nil
    if shot then G.LASTSHOT[slot] = nil end
    if shot and (shot.bracket or (slot ~= nil and G.ST[slot] and G.S.tc < (G.ST[slot].bracketUntil or 0))) then shot = nil end
    G.applyConfirmedHit(slot, shot, G.hitlogWhere(e))
    G.showHitlog(e, slot, damage)
end)

client.set_event_callback("aim_hit", function(e)
    if type(e) ~= "table" then G.dumpEvent("aim_hit", e); return end
    local slot = G.targetSlot(e)
    local now = os.clock()
    local damage = tonumber(e.damage) or 0
    if damage <= 0 then G.dumpEvent("aim_hit_without_damage", e); return end

    local previousAck = slot ~= nil and G.HURT_ACK[slot] or nil
    if previousAck and now - previousAck <= 0.25 then return end

    local shot = G.takeShot(e, slot)
    if G.C.res_strict_hurt and damage <= 0 then
        G.dumpEvent("aim_hit_unconfirmed", e)
        return
    end
    G.showHitlog(e, slot, damage)
    G.applyConfirmedHit(slot, shot, G.hitlogWhere(e))
end)

client.set_event_callback("aim_miss", function(e)
    if type(e) ~= "table" then G.dumpEvent("aim_miss", e); return end
    G.stats.misses = G.stats.misses + 1; G.AIM_DIAG.misses = G.AIM_DIAG.misses + 1
    local kind = G.parseMissKind(e)
    G.AIM_DIAG.reasons[kind] = (G.AIM_DIAG.reasons[kind] or 0) + 1; G.AIM_DIAG.last = "miss:" .. tostring(kind)
    G.RES_DIAG.misses = G.RES_DIAG.misses + 1; G.RES_DIAG.reasons[kind] = (G.RES_DIAG.reasons[kind] or 0) + 1; G.RES_DIAG.lastReason = tostring(kind)
    local plr = e.player or e.target; local slot = G.targetSlot(e); G.RES_DIAG.lastTarget = slot ~= nil and tostring(slot) or "unknown"
    local now = os.clock(); local shot = G.takeShot(e, slot)
    if kind == "death_local" then G.onHurt(now); return
    elseif kind == "death_target" then if slot ~= nil then G.ST[slot] = nil end; if plr ~= nil then G.P("reset", plr) end; return
    elseif kind == "spread" then G.hcRecord("spread"); return
    elseif kind == "occlusion" then return
    elseif kind == "lagcomp" then
        G.stats.lcBiasTicks = clamp(tonumber(e.rewind or e.delta) or 2, -8, 12)
        if slot ~= nil then local st = G.getST(slot); st.locks[st.cls] = nil end; return
    elseif kind == "unknown" then
        G.dumpEvent("aim_miss_unknown", e)
        return
    end
    G.hcRecord("resolver")
    G.leakResult(shot, false)
    G.toast("MISS", G.hitlogName(e, slot) .. " - resolver", 2)
    if slot ~= nil and G.C.res_learn and shot and shot.custom then G.aiLearn(G.getST(slot), shot.x, 0, 1) end
    if slot ~= nil then
        local st = G.getST(slot); st.misses = st.misses + 1; st.hitStreak = 0; st.bruteIdx = (st.bruteIdx % #G.BRUTE_SET) + 1
        if shot and shot.custom and shot.off ~= nil then G.banAngle(st, shot.off); st.lastMissA = shot.off; if G.C.res_learn then G.learn(st, shot.off, -1.3); G.recordSide(st, shot.off, false) end; st.locks[shot.cls or st.cls] = nil end
        local lim = G.C.res_baim; if G.C.res_on and lim > 0 and st.misses >= lim then st.baimMiss = true end
    end
end)

client.set_event_callback("round_start", function() G.aiSave(); G.resetTrackers(); G.D.bias, G.D.bad, G.D.lastHp, G.D.nextFlip = false, {}, nil, 0 end)

client.set_event_callback("player_death", function(e)
    if type(e) ~= "table" then return end
    local lpl = entity.get_local_player(); local mySlot = G.slotKey(lpl)
    local function isMe(x) return x ~= nil and (x == lpl or x == mySlot) end
    if isMe(e.victim) then G.onHurt(os.clock()); G.peekStop() end
    local vs = e.victim
    if vs ~= nil then
        local key = (type(vs) == "number" or type(vs) == "string") and vs or G.slotKey(vs)
        G.ST[key], G.HURT_ACK[key] = nil, nil
        if type(vs) ~= "number" and type(vs) ~= "string" then G.P("reset", vs) end
    end
end)

G.DB_KEY = "gid_cfg_v34"
G.CFG_PREFIX = "GID2:"
G.LEGACY_PREFIX = "GIDCFG1:"
G.cfgShare = G.SettingsUI.localSection:new_textbox("Share code", "Paste code here", "")
G.SettingsUI.nameBox = G.SettingsUI.cloud:new_textbox("Config name", "Name", "My config")
G.SettingsUI.codeBox = G.SettingsUI.cloud:new_textbox("Config code", "Code", "")
do
    for _, key in ipairs({ "gid_cloud_last_code", "gid_cloud_last_code_backup" }) do
        local ok, value = G.DB_STORE.readSafe(key)
        if ok and type(value) == "string" and value ~= "" then
            G.SettingsUI.lastCode = value
            G.SettingsUI.codeBox:set(value, true)
            break
        end
    end
end

function G.safeConfigValue(v, depth)
    depth = depth or 0
    local t = type(v)
    if t == "boolean" or t == "string" then return v end
    if t == "number" then
        if v == v and v ~= math.huge and v ~= -math.huge then return v end
        return nil
    end
    if t ~= "table" or depth >= 3 then return nil end
    local out = {}
    for k, x in pairs(v) do
        if type(k) == "string" or type(k) == "number" then
            local c = G.safeConfigValue(x, depth + 1)
            if c ~= nil then out[k] = c end
        end
    end
    return out
end

function G.collectCfg()
    local data = {}
    for k, h in pairs(G.U) do
        local ok, v = pcall(h.get, h)
        if ok then
            local c = G.safeConfigValue(v)
            if c ~= nil then data[k] = c end
        end
    end
    return data
end

G.CFG_DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
function G.toBase36(n)
    n = math.floor(math.max(0, tonumber(n) or 0))
    if n == 0 then return "0" end
    local out = ""
    while n > 0 do
        local r = n % 36
        out = G.CFG_DIGITS:sub(r + 1, r + 1) .. out
        n = math.floor(n / 36)
    end
    return out
end

function G.fromBase36(str)
    if type(str) ~= "string" or str == "" then return nil end
    local n = 0
    for i = 1, #str do
        local p = G.CFG_DIGITS:find(string.lower(str:sub(i, i)), 1, true)
        if not p then return nil end
        n = n * 36 + p - 1
    end
    return n
end

function G.cfgEscape(str)
    return (tostring(str):gsub("([^%w%._%-~])", function(ch)
        return string.format("%%%02X", string.byte(ch))
    end))
end

function G.cfgUnescape(str)
    local i = 1
    while i <= #str do
        if str:sub(i, i) == "%" then
            local hex = str:sub(i + 1, i + 2)
            if #hex ~= 2 or not hex:match("^%x%x$") then return nil end
            i = i + 3
        else
            i = i + 1
        end
    end
    return (str:gsub("%%(%x%x)", function(hex)
        return string.char(tonumber(hex, 16))
    end))
end

G.CFG_KEYS, G.CFG_INDEX = {}, {}
for key in pairs(G.U) do G.CFG_KEYS[#G.CFG_KEYS + 1] = key end
table.sort(G.CFG_KEYS)
for i, key in ipairs(G.CFG_KEYS) do G.CFG_INDEX[key] = i end
G.V113_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute ar_flick ar_on auto_baim autostop bad_time baim_air baim_hp ct_mode ct_on ct_speed ct_text dis_on dis_user dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_air hc_auto hc_lethal hc_max_bump hk_on hs_name hs_on hs_pitch hs_vol hud_on inv_mode inv_ticks k_baim k_mindmg k_peek k_safe kl_name kl_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg pk_dist pk_draw pk_move prio_lethal rage_on re_bracket re_desync_poke re_gate re_gate_margin re_lby_snap re_lead_trim re_leak re_on res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_max stop_mode stop_release target wm_on", "%S+") do G.V113_KEYS[#G.V113_KEYS + 1] = key end
G.V112_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute ar_flick ar_on auto_baim autostop bad_time baim_air baim_hp ct_mode ct_on ct_speed ct_text def_auto def_cd def_flick dis_on dis_user dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed ext_mode ext_on ext_pct fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_air hc_auto hc_lethal hc_max_bump hk_on hs_name hs_on hs_pitch hs_vol hud_on inv_mode inv_ticks k_baim k_invert k_mindmg k_peek k_safe k_tp kl_name kl_on ks_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg pk_dist pk_draw pk_move prio_lethal rage_on re_bracket re_desync_poke re_gate re_gate_margin re_lby_snap re_lc_rewind re_lead_trim re_leak re_on res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_crouch stop_max stop_mode stop_release target wb_dmg wb_on wm_on", "%S+") do G.V112_KEYS[#G.V112_KEYS + 1] = key end
G.V111_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute ar_flick ar_on auto_baim autostop bad_time baim_air baim_hp ct_mode ct_on ct_speed ct_text def_auto def_cd def_flick dis_on dis_user dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed ext_mode ext_on ext_pct fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_air hc_auto hc_lethal hc_max_bump hk_on hs_name hs_on hs_pitch hs_vol hud_on inv_mode inv_ticks k_baim k_invert k_mindmg k_peek k_safe k_tp kl_name kl_on ks_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg pk_dist pk_draw prio_lethal rage_on re_bracket re_desync_poke re_gate re_gate_margin re_lby_snap re_lc_rewind re_lead_trim re_leak re_on res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_crouch stop_max stop_mode stop_release target wb_dmg wb_on wm_on", "%S+") do G.V111_KEYS[#G.V111_KEYS + 1] = key end
G.V103_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute ar_flick ar_on auto_baim autostop bad_time baim_air baim_hp ct_mode ct_on ct_speed ct_text def_auto def_cd def_flick dis_on dis_user dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed ext_mode ext_on ext_pct fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_auto hc_max_bump hk_on hs_name hs_on hs_pitch hs_vol hud_on inv_mode inv_ticks k_baim k_invert k_mindmg k_safe k_tp kl_name kl_on ks_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg prio_lethal rage_on re_bracket re_desync_poke re_gate re_gate_margin re_lby_snap re_lc_rewind re_lead_trim re_leak re_on res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_crouch stop_max stop_mode stop_release target wb_dmg wb_on wm_on", "%S+") do G.V103_KEYS[#G.V103_KEYS + 1] = key end

function G.cfgSchema(keys)
    keys = keys or G.CFG_KEYS
    local sig = 5381
    for i = 1, #keys do
        local key = keys[i]
        for j = 1, #key do
            sig = (sig * 33 + string.byte(key, j)) % 65521
        end
        sig = (sig * 33 + 1) % 65521
    end
    return G.toBase36(sig), G.toBase36(#keys)
end

-- Key list of 6.6.2, so configs and share codes saved by it still load.
G.OLD_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute auto_baim autostop bad_time baim_air baim_hp boost_dmg boost_dt boost_hb boost_hc ct_mode ct_on ct_speed ct_text def_auto def_cd def_flick dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed ext_mode ext_on ext_pct fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_auto hc_max_bump hs_name hs_on hs_pitch hs_vol inv_mode inv_ticks k_baim k_boost k_invert k_mindmg k_safe k_tp kl_name kl_on ks_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg prio_lethal rage_on re_desync_poke re_lby_snap re_lc_rewind re_on re_phase_shift res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_crouch stop_style target wb_dmg wb_on", "%S+") do G.OLD_KEYS[#G.OLD_KEYS + 1] = key end

G.V70_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute auto_baim autostop bad_time baim_air baim_hp ct_mode ct_on ct_speed ct_text def_auto def_cd def_flick dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed ext_mode ext_on ext_pct fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_auto hc_max_bump hs_name hs_on hs_pitch hs_vol inv_mode inv_ticks k_baim k_invert k_mindmg k_safe k_tp kl_name kl_on ks_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg prio_lethal rage_on re_desync_poke re_gate re_gate_margin re_lby_snap re_lc_rewind re_lead_trim re_on res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_crouch stop_max stop_mode stop_release target wb_dmg wb_on", "%S+") do G.V70_KEYS[#G.V70_KEYS + 1] = key end

G.V101_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute ar_flick ar_on auto_baim autostop bad_time baim_air baim_hp ct_mode ct_on ct_speed ct_text def_auto def_cd def_flick dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed ext_mode ext_on ext_pct fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_auto hc_max_bump hs_name hs_on hs_pitch hs_vol hud_on inv_mode inv_ticks k_baim k_invert k_mindmg k_safe k_tp kl_name kl_on ks_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg prio_lethal rage_on re_bracket re_desync_poke re_gate re_gate_margin re_lby_snap re_lc_rewind re_lead_trim re_leak re_on res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_crouch stop_max stop_mode stop_release target wb_dmg wb_on", "%S+") do G.V101_KEYS[#G.V101_KEYS + 1] = key end
G.V100_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute ar_flick ar_on auto_baim autostop bad_time baim_air baim_hp ct_mode ct_on ct_speed ct_text def_auto def_cd def_flick dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed ext_mode ext_on ext_pct fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_auto hc_max_bump hs_name hs_on hs_pitch hs_vol inv_mode inv_ticks k_baim k_invert k_mindmg k_safe k_tp kl_name kl_on ks_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg prio_lethal rage_on re_bracket re_desync_poke re_gate re_gate_margin re_lby_snap re_lc_rewind re_lead_trim re_leak re_on res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_crouch stop_max stop_mode stop_release target wb_dmg wb_on", "%S+") do G.V100_KEYS[#G.V100_KEYS + 1] = key end
G.V80_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute auto_baim autostop bad_time baim_air baim_hp ct_mode ct_on ct_speed ct_text def_auto def_cd def_flick dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed ext_mode ext_on ext_pct fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_auto hc_max_bump hs_name hs_on hs_pitch hs_vol inv_mode inv_ticks k_baim k_invert k_mindmg k_safe k_tp kl_name kl_on ks_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg prio_lethal rage_on re_bracket re_desync_poke re_gate re_gate_margin re_lby_snap re_lc_rewind re_lead_trim re_leak re_on res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_crouch stop_max stop_mode stop_release target wb_dmg wb_on", "%S+") do G.V80_KEYS[#G.V80_KEYS + 1] = key end

function G.encodeCfgValue(v)
    local t = type(v)
    if t == "boolean" then return v and "b1" or "b0" end
    if t == "number" then return "n" .. string.format("%.10g", v) end
    if t == "string" then return "s" .. G.cfgEscape(v) end
    if t == "table" then
        local ok, raw = pcall(json.stringify, v)
        if ok and type(raw) == "string" then return "j" .. G.cfgEscape(raw) end
    end
    return nil
end

function G.compactCfg(data)
    local sig, count = G.cfgSchema()
    local tokens = {}
    for i, key in ipairs(G.CFG_KEYS) do
        local value = data[key]
        if value ~= nil then
            local encoded = G.encodeCfgValue(value)
            if encoded then tokens[#tokens + 1] = G.toBase36(i) .. "=" .. encoded end
        end
    end
    return G.CFG_PREFIX .. sig .. ":" .. count .. " " .. table.concat(tokens, " ")
end

function G.decodeCfgValue(raw)
    if type(raw) ~= "string" or #raw < 1 then return nil end
    local tag, body = raw:sub(1, 1), raw:sub(2)
    if tag == "b" then
        if body == "1" then return true elseif body == "0" then return false end
    elseif tag == "n" then
        local n = tonumber(body)
        if n and n == n and n ~= math.huge and n ~= -math.huge then return n end
    elseif tag == "s" then
        return G.cfgUnescape(body)
    elseif tag == "j" then
        local decoded = G.cfgUnescape(body)
        if not decoded then return nil end
        local ok, value = pcall(json.parse, decoded)
        if ok then return G.safeConfigValue(value) end
    end
    return nil
end

function G.parseCompactCfg(raw)
    local sig, count, body = raw:match("^GID2:([%w]+):([%w]+)%s*(.*)$")
    if not sig then return nil, "bad header" end
    local expectedSig, expectedCount = G.cfgSchema()
    local keys = G.CFG_KEYS
    if sig ~= expectedSig or count ~= expectedCount then
        keys = nil
        for _, list in ipairs({ G.V113_KEYS, G.V112_KEYS, G.V111_KEYS, G.V103_KEYS, G.V101_KEYS, G.V100_KEYS, G.V80_KEYS, G.V70_KEYS, G.OLD_KEYS }) do
            local oldSig, oldCount = G.cfgSchema(list)
            if sig == oldSig and count == oldCount then keys = list; break end
        end
        if not keys then return nil, "config version mismatch" end
    end

    local data, accepted = {}, 0
    for token in body:gmatch("%S+") do
        local indexText, encoded = token:match("^([%w]+)=(.+)$")
        local index = G.fromBase36(indexText)
        local key = index and keys[index] or nil
        if key then
            local value = G.decodeCfgValue(encoded)
            if value ~= nil then data[key] = value; accepted = accepted + 1 end
        end
    end
    return data, accepted
end

function G.applyCfg(data)
    if type(data) ~= "table" then return 0 end
    local applied = 0
    for k, v in pairs(data) do
        local h = G.U[k]
        if h then
            local c = G.safeConfigValue(v)
            if c ~= nil and pcall(h.set, h, c, true) then
                applied = applied + 1
                if not G.KB[k] then G.C[k] = h.get() end
            end
        end
    end
    G.markDirty()
    return applied
end

function G.parseAnyCfg(raw)
    if type(raw) ~= "string" then return nil, "not text" end
    raw = raw:gsub("^%s+", ""):gsub("%s+$", "")
    if raw:sub(1, #G.CFG_PREFIX) == G.CFG_PREFIX then
        return G.parseCompactCfg(raw)
    end
    if raw:sub(1, #G.LEGACY_PREFIX) == G.LEGACY_PREFIX then
        raw = raw:sub(#G.LEGACY_PREFIX + 1)
    end
    local ok, payload = pcall(json.parse, raw)
    if not ok or type(payload) ~= "table" then return nil, "invalid json" end
    if payload.app == "gid.lua" and type(payload.settings) == "table" then
        return payload.settings
    end
    return payload.settings or payload
end

G.SettingsUI.slot = 1
do
    local ok, v = G.DB_STORE.readSafe("gid_slot")
    if ok and tonumber(v) then G.SettingsUI.slot = clamp(math.floor(tonumber(v)), 1, 3) end
end
G.SettingsUI.slotKeys = function(n)
    if n == 1 then return { G.DB_KEY, "gid_cfg_v34_backup" } end
    return { "gid_slot_" .. n, "gid_slot_" .. n .. "_backup" }
end
G.SettingsUI.lastPersistedConfigCode = nil

G.SettingsUI.saveCfg = function(silent)
    local code = G.compactCfg(G.collectCfg())
    local snapshot = {
        compact = code,
        version = G.VERSION,
        saved_at = os.time(),
    }
    G.save.dirty = false
    local verified = G.DB_STORE.writeCopies(G.SettingsUI.slotKeys(G.SettingsUI.slot), snapshot)
    if verified > 0 then
        G.SettingsUI.lastPersistedConfigCode = code
        if not silent then
            G.toast("gid.lua", "Saved config · " .. tostring(verified) .. " local copies", 1.6)
        end
        return true
    end
    if not silent then G.toast("gid.lua", "Save failed: database did not confirm the write", 2.0) end
    return false
end

G.SettingsUI.readSavedConfig = function()
    local function hasCompatibleSettings(candidate)
        if type(candidate) ~= "table" then return false end
        for key in pairs(candidate) do
            if G.U[key] ~= nil then return true end
        end
        return false
    end

    local keys = G.SettingsUI.slotKeys(G.SettingsUI.slot)
    if G.SettingsUI.slot == 1 then
        keys[#keys + 1] = "gid_cfg_v34_backup2"
        keys[#keys + 1] = "gid_cfg_last_good"
        keys[#keys + 1] = "gid_cfg_v3"
    end
    for _, key in ipairs(keys) do
        local ok, stored = G.DB_STORE.readSafe(key)
        if ok and stored ~= nil then
            if type(stored) == "string" then
                local parsed = G.parseAnyCfg(stored)
                if hasCompatibleSettings(parsed) then return parsed, key end
            elseif type(stored) == "table" then
                if type(stored.compact) == "string" then
                    local parsed = G.parseAnyCfg(stored.compact)
                    if hasCompatibleSettings(parsed) then return parsed, key end
                else
                    local candidate = stored.settings or stored
                    if hasCompatibleSettings(candidate) then return candidate, key end
                end
            end
        end
    end
    return nil, nil
end

G.SettingsUI.loadCfg = function(silent)
    local data, sourceKey = G.SettingsUI.readSavedConfig()
    if not data then
        if not silent then G.toast("gid.lua", "No local config · use Find cloud configs", 1.8) end
        return false
    end
    local n = G.applyCfg(data)
    local code = G.compactCfg(G.collectCfg())
    G.SettingsUI.lastPersistedConfigCode = code
    G.save.dirty = false
    if not silent then G.toast("gid.lua", "Loaded " .. tostring(n) .. " settings", 1.5) end
    return true
end

function G.exportCfg()
    local code = G.compactCfg(G.collectCfg())
    local ok = pcall(G.cfgShare.set, G.cfgShare, code, true)
    G.toast("gid.lua", ok and ("Compact code ready (" .. #code .. " chars)") or "Export failed", 2.0)
end

function G.importCfg()
    local okText, raw = pcall(G.cfgShare.get, G.cfgShare)
    if not okText or type(raw) ~= "string" or raw == "" then
        G.toast("gid.lua", "Paste a share code first", 1.5)
        return
    end
    local data, err = G.parseAnyCfg(raw)
    if not data then
        G.toast("gid.lua", "Invalid config: " .. tostring(err), 1.8)
        return
    end
    local n = G.applyCfg(data)
    G.toast("gid.lua", "Imported " .. tostring(n) .. " settings", 1.8)
end





G.SettingsUI.workerURL = "https://cfg.kupai4849.workers.dev"
G.SettingsUI.busy = false

G.SettingsUI.getLocalUsername = function()
    local player = Players.LocalPlayer
    if not player then return nil end
    local name = tostring(player.Name or "")
    if name == "" or name == "nil" then return nil end
    return name
end

G.SettingsUI.readFields = function()
    local okName, name = pcall(G.SettingsUI.nameBox.get, G.SettingsUI.nameBox)
    local okCode, code = pcall(G.SettingsUI.codeBox.get, G.SettingsUI.codeBox)
    if not okName or not okCode then return nil, nil, "Could not read cloud fields" end
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    code = tostring(code or ""):upper():gsub("%s+", "")
    if #name < 1 or #name > 40 then return nil, nil, "Config name must be 1-40 characters" end
    return name, code
end

G.SettingsUI.readCode = function()
    local ok, value = pcall(G.SettingsUI.codeBox.get, G.SettingsUI.codeBox)
    if not ok then return nil, "Could not read config code" end
    local code = tostring(value or ""):upper():gsub("%s+", "")
    if not code:match("^[A-Z0-9]+$") or #code < 3 or #code > 48 then
        return nil, "Enter a valid config code"
    end
    return code
end

G.SettingsUI.request = function(method, path, body)
    local requester
    if type(http) == "table" and type(http.request) == "function" then
        requester = http.request
    elseif type(request) == "function" then
        requester = request
    elseif type(http_request) == "function" then
        requester = http_request
    end
    if not requester then return nil, "HTTP request API is unavailable" end

    local options = {
        Url = G.SettingsUI.workerURL .. path,
        Method = method,
        Headers = {
            ["Content-Type"] = "application/json",
            ["Accept"] = "application/json",
            ["X-GID-CLIENT"] = "GID-LUA/1",
        },
    }
    if body ~= nil then
        local okEncode, encoded = pcall(json.stringify, body)
        if not okEncode or type(encoded) ~= "string" then return nil, "Could not encode cloud request" end
        options.Body = encoded
    end

    local ok, response = pcall(requester, options)
    if not ok then return nil, tostring(response) end
    if type(response) ~= "table" then return nil, "Invalid Worker response" end
    if response.Success ~= true then
        local detail = tostring(response.StatusCode or response.Error or "Request failed")
        local decodedOk, decoded = pcall(json.parse, tostring(response.Body or ""))
        if decodedOk and type(decoded) == "table" and decoded.error then detail = tostring(decoded.error) end
        return nil, detail
    end
    local decodedOk, decoded = pcall(json.parse, tostring(response.Body or ""))
    if not decodedOk or type(decoded) ~= "table" then return nil, "Worker returned invalid JSON" end
    return decoded
end

G.SettingsUI.run = function(tag, callback)
    if G.SettingsUI.busy then G.toast("CLOUD", "A request is already running", 1.5); return end
    G.SettingsUI.busy = true
    task.spawn(function()
        local ok, err = pcall(callback)
        if not ok then
            G.fault("cloud." .. tag, err)
            G.toast("CLOUD", tag .. " failed: " .. tostring(err), 2)
        end
        G.SettingsUI.busy = false
    end)
end

G.SettingsUI.payload = function()
    local owner = G.SettingsUI.getLocalUsername()
    local name, _, fieldError = G.SettingsUI.readFields()
    if not owner then return nil, "Could not read LocalPlayer.Name" end
    if fieldError then return nil, fieldError end
    return { owner_username = owner, config_name = name, data = G.collectCfg() }
end

G.SettingsUI.publish = function()
    G.SettingsUI.run("publish", function()
        local payload, err = G.SettingsUI.payload()
        if not payload then G.toast("CLOUD", err, 1.8); return end
        local result, requestError = G.SettingsUI.request("POST", "/api/export", payload)
        if not result then G.toast("CLOUD", "Publish failed: " .. tostring(requestError), 2.2); return end
        if type(result.id) ~= "string" then G.toast("CLOUD", "Worker did not return a code", 2); return end
        G.SettingsUI.lastCode = result.id
        pcall(G.SettingsUI.codeBox.set, G.SettingsUI.codeBox, result.id, true)
        G.DB_STORE.writeCopies({ "gid_cloud_last_code", "gid_cloud_last_code_backup", "gid_cloud_last_code_backup2" }, result.id)
        local copied = false
        if type(setclipboard) == "function" then copied = pcall(setclipboard, result.id)
        elseif type(toclipboard) == "function" then copied = pcall(toclipboard, result.id) end
        G.toast("CLOUD", (copied and "Published & copied: " or "Published: ") .. result.id, 2.4)
        client.log("[gid][cloud] created code=" .. result.id .. " owner=" .. payload.owner_username .. " name=" .. payload.config_name)
    end)
end

G.SettingsUI.loadCode = function(code)
    code = tostring(code or ""):upper():gsub("%s+", "")
    if not code:match("^[A-Z0-9]+$") or #code < 3 or #code > 48 then
        G.toast("CLOUD", "Enter a valid config code", 1.8)
        return false
    end
    local result, err = G.SettingsUI.request("GET", "/cfg?id=" .. code)
    if not result then
        G.toast("CLOUD", "Load failed: " .. tostring(err), 2.2)
        return false
    end

    local payload = result.data or result.settings or result.config or result.payload or result
    if type(payload) == "string" then
        local parsed, parseError = G.parseAnyCfg(payload)
        if not parsed then G.toast("CLOUD", "Invalid config: " .. tostring(parseError), 2); return false end
        payload = parsed
    end
    if type(payload) == "table" and type(payload.compact) == "string" then
        local parsed, parseError = G.parseAnyCfg(payload.compact)
        if not parsed then G.toast("CLOUD", "Invalid config: " .. tostring(parseError), 2); return false end
        payload = parsed
    elseif type(payload) == "table" and type(payload.settings) == "table" then
        payload = payload.settings
    elseif type(payload) == "table" and type(payload.data) == "table" then
        payload = payload.data
    end
    if type(payload) ~= "table" then
        G.toast("CLOUD", "Config data is empty", 2)
        return false
    end

    local applied = G.applyCfg(payload)
    if applied <= 0 then
        G.toast("CLOUD", "Config has no settings compatible with this script", 2.2)
        return false
    end

    G.SettingsUI.lastCode = code
    pcall(G.SettingsUI.codeBox.set, G.SettingsUI.codeBox, code, true)
    pcall(G.SettingsUI.nameBox.set, G.SettingsUI.nameBox, tostring(result.config_name or "Imported config"), true)
    G.DB_STORE.writeCopies({ "gid_cloud_last_code", "gid_cloud_last_code_backup", "gid_cloud_last_code_backup2" }, code)
    G.SettingsUI.saveCfg(true)
    G.toast("CLOUD", "Loaded " .. tostring(result.config_name or code) .. " · " .. tostring(applied) .. " settings", 2.4)
    client.log("[gid][cloud] loaded code=" .. code .. " creator=" .. tostring(result.owner_username or "unknown") .. " settings=" .. tostring(applied))
    return true
end

G.SettingsUI.load = function()
    G.SettingsUI.run("load", function()
        local code, fieldError = G.SettingsUI.readCode()
        if not code then
            if G.SettingsUI.lastCode and G.SettingsUI.lastCode ~= "" then
                code = G.SettingsUI.lastCode
            else
                G.toast("CLOUD", "No code entered. Loading your cloud list...", 1.8)
                G.SettingsUI.findCloudConfigs(true)
                return
            end
        end
        G.SettingsUI.loadCode(code)
    end)
end

G.SettingsUI.cloudButtons = {}
G.SettingsUI.findCloudConfigs = function(alreadyBusy)
    local function fetchAndRender()
        local result, err = G.SettingsUI.request("GET", "/api/configs")
        if not result then G.toast("CLOUD", "List failed: " .. tostring(err), 2.2); return end
        local items = type(result.items) == "table" and result.items or {}
        local username = string.lower(G.SettingsUI.getLocalUsername() or "")
        local own, others = {}, {}
        for _, item in ipairs(items) do
            if type(item) == "table" and type(item.id) == "string" then
                if string.lower(tostring(item.owner_username or "")) == username then
                    own[#own + 1] = item
                else
                    others[#others + 1] = item
                end
            end
        end
        local selected = #own > 0 and own or others
        for _, button in ipairs(G.SettingsUI.cloudButtons) do
            pcall(function() button:Destroy() end)
        end
        G.SettingsUI.cloudButtons = {}
        local limit = math.min(#selected, 20)
        for i = 1, limit do
            local item = selected[i]
            local configName = tostring(item.config_name or "Untitled")
            local code = tostring(item.id)
            local ownerText = item.owner_username and (" · " .. tostring(item.owner_username)) or ""
            local label = "Load " .. configName .. " · " .. code .. ownerText
            local button = G.SettingsUI.cloud:new_button(label, function()
                G.SettingsUI.run("load listed config", function()
                    G.SettingsUI.loadCode(code)
                end)
            end)
            if button then G.SettingsUI.cloudButtons[#G.SettingsUI.cloudButtons + 1] = button end
        end
        if #selected == 0 then
            G.toast("CLOUD", "No cloud configs found", 2)
        elseif #own == 0 then
            G.toast("CLOUD", "No configs by you · showing shared configs", 2.2)
        else
            G.toast("CLOUD", "Found " .. tostring(#own) .. " configs · choose one below", 2.2)
        end
        client.log("[gid][cloud] listed " .. tostring(#items) .. " configs; own=" .. tostring(#own))
    end
    if alreadyBusy then
        fetchAndRender()
    else
        G.SettingsUI.run("list", fetchAndRender)
    end
end

G.SettingsUI.update = function()
    G.SettingsUI.run("update", function()
        local owner = G.SettingsUI.getLocalUsername()
        local _, code, fieldError = G.SettingsUI.readFields()
        if not owner then G.toast("CLOUD", "Could not read LocalPlayer.Name", 1.8); return end
        if fieldError then G.toast("CLOUD", fieldError, 1.8); return end
        if not code:match("^[A-Z0-9]+$") or #code < 3 or #code > 48 then G.toast("CLOUD", "Enter a valid config code", 1.8); return end
        local payload, err = G.SettingsUI.payload()
        if not payload then G.toast("CLOUD", err, 1.8); return end
        local result, requestError = G.SettingsUI.request("PUT", "/cfg?id=" .. code, payload)
        if not result then G.toast("CLOUD", "Update failed: " .. tostring(requestError), 2.2); return end
        G.toast("CLOUD", "Updated " .. code, 2)
        client.log("[gid][cloud] updated code=" .. code .. " owner=" .. owner)
    end)
end

G.SettingsUI.delete = function()
    G.SettingsUI.run("delete", function()
        local owner = G.SettingsUI.getLocalUsername()
        local code, fieldError = G.SettingsUI.readCode()
        if not owner then G.toast("CLOUD", "Could not read LocalPlayer.Name", 1.8); return end
        if not code then G.toast("CLOUD", fieldError, 1.8); return end
        local result, err = G.SettingsUI.request("DELETE", "/cfg?id=" .. code .. "&owner=" .. owner)
        if not result then G.toast("CLOUD", "Delete failed: " .. tostring(err), 2.2); return end
        G.toast("CLOUD", "Deleted " .. code, 2)
        client.log("[gid][cloud] deleted code=" .. code .. " owner=" .. owner)
    end)
end


G.SettingsUI.cloud:new_button("Publish my config", G.SettingsUI.publish)
G.SettingsUI.cloud:new_button("Load config by code", G.SettingsUI.load)
G.SettingsUI.cloud:new_button("Update my config", G.SettingsUI.update)
G.SettingsUI.cloud:new_button("Delete my config", G.SettingsUI.delete)
G.SettingsUI.cloud:new_button("Find my cloud configs", G.SettingsUI.findCloudConfigs)

G.SettingsUI.localSection:new_button("Save config", function() G.SettingsUI.saveCfg(false) end)
G.SettingsUI.localSection:new_button("Load config", function() G.SettingsUI.loadCfg(false) end)
G.SettingsUI.localSection:new_button("Export share code", G.exportCfg)
G.SettingsUI.localSection:new_button("Import share code", G.importCfg)

G.sResExp:new_button("LEAK: calibrate now (8 s)", function()
    if not (G.C.aa_on and G.C.ds_on) then G.toast("LEAK", "Enable anti-aim and desync first", 2.5); return end
    G.LEAK.ch, G.LEAK.active, G.LEAK.announced = {}, nil, nil
    G.LEAK.calUntil = os.clock() + 8
    G.toast("LEAK", "Calibrating, stay alive for 8 s", 3)
end)
G.sResExp:new_button("LEAK: report to console", function()
    client.log("[gid][leak] active=" .. (G.LEAK.active and G.READERS[G.LEAK.active].name or "none"))
    for i = 1, #G.READERS do
        local c = G.LEAK.ch[i]
        client.log(string.format("[gid][leak] %-14s samples=%d corr=%.2f hits=%d misses=%d", G.READERS[i].name,
            c and c.n or 0, c and c.corr or 0, c and c.hits or 0, c and c.misses or 0))
    end
    G.toast("LEAK", G.LEAK.active and ("Using " .. G.READERS[G.LEAK.active].name) or "No leak found yet", 3)
end)
G.AIM_DIAG.label = G.SettingsUI.debug:new_label("tick: ...")
G.SettingsUI.debug:new_button("Reset resolver / desync memory", function() G.resetTrackers(); G.D.bad, G.D.bias = {}, false; G.toast("gid.lua", "Memory reset", 1.2) end)

G.GIDUI.connect(G.GIDUI.saveButton.MouseButton1Click, function() G.SettingsUI.saveCfg(false) end)
G.GIDUI.topDrop(48, 120, { "Slot 1", "Slot 2", "Slot 3" }, "Slot " .. G.SettingsUI.slot, function(name)
    local n = tonumber(string.sub(name, -1)) or 1
    if n == G.SettingsUI.slot then return end
    G.SettingsUI.saveCfg(true)
    G.SettingsUI.slot = n
    G.DB_STORE.writeCopies({ "gid_slot" }, n)
    -- an empty slot starts as a copy of the current settings
    if not G.SettingsUI.loadCfg(true) then G.SettingsUI.saveCfg(true) end
    G.toast("gid.lua", name .. " loaded", 1.4)
end)

G.SettingsUI.persistenceRunning = true
G.SettingsUI.startConfigAutosave = function()
    task.spawn(function()
        while G.SettingsUI.persistenceRunning do
            task.wait(1)
            -- write only after a change, once the user stops touching the menu
            if G.SettingsUI.persistenceRunning and G.save.dirty and os.clock() - G.save.at > 2 then
                G.save.dirty = false
                local ok, code = pcall(function() return G.compactCfg(G.collectCfg()) end)
                if ok and code ~= G.SettingsUI.lastPersistedConfigCode then G.SettingsUI.saveCfg(true) end
            end
        end
    end)
end

client.set_event_callback("shutdown", function()
    G.SettingsUI.persistenceRunning = false
    pcall(function() G.SettingsUI.saveCfg(true) end)
    pcall(G.aiSave); pcall(G.peekStop)
    pcall(G.GIDUI.destroy)
    pcall(G.DIS.restore)
    pcall(G.autoStopRelease); pcall(G.releaseMoveKeys); pcall(plist.reset_all)
    G.A("reset"); G.R("reset"); pcall(sounds.reset_hitsound); pcall(sounds.reset_killsound); pcall(clantag.reset)
end)

if not G.SettingsUI.loadCfg(true) then G.SettingsUI.saveCfg(true) end
G.SettingsUI.startConfigAutosave()

G.toast("gid.lua v" .. G.VERSION, "loaded", 2)
client.log("[gid] v" .. G.VERSION .. " loaded")

client.set_event_callback("shutdown", function()
    pcall(function()
        for name, down in pairs(G.M.keys) do
            if down then local kc = Enum.KeyCode[name]; if kc then VIM:SendKeyEvent(false, kc, false, game) end end
        end
    end)
end)
