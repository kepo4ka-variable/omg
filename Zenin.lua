local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("ZENIN_GUI")
if old then old:Destroy() end

local Theme = {
    Background = Color3.fromRGB(15, 15, 18),
    Header = Color3.fromRGB(12, 12, 15),
    Card = Color3.fromRGB(22, 22, 26),
    Element = Color3.fromRGB(30, 30, 35),
    Hover = Color3.fromRGB(39, 39, 45),
    Border = Color3.fromRGB(39, 39, 45),
    Accent = Color3.fromRGB(150, 42, 42),
    AccentSoft = Color3.fromRGB(190, 62, 58),
    Text = Color3.fromRGB(240, 240, 244),
    Muted = Color3.fromRGB(145, 145, 155),
    Off = Color3.fromRGB(48, 48, 56),
}

local Font = Enum.Font.Gotham
local FontBold = Enum.Font.GothamBold
local Values = {}
local Elements = {}
local Connections = {}
local function register(name, value, callback)
    Values[name] = value
    Elements[name] = { Value = value, Default = value, Callback = callback }
end
local function setValue(name, value)
    Values[name] = value
    local entry = Elements[name]
    if entry then
        entry.Value = value
        if entry.Callback then task.spawn(entry.Callback, value) end
    end
end
local function getValue(name, fallback)
    local value = Values[name]
    if value == nil then return fallback end
    return value
end

local function corner(object, radius)
    local item = Instance.new("UICorner")
    item.CornerRadius = UDim.new(0, radius or 7)
    item.Parent = object
    return item
end
local function stroke(object, color, thickness)
    local item = Instance.new("UIStroke")
    item.Color = color or Theme.Border
    item.Thickness = thickness or 1
    item.Parent = object
    return item
end
local function tween(object, duration, properties)
    local item = TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), properties)
    item:Play()
    return item
end
local function makeLabel(parent, text, size, color, bold)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = color or Theme.Text
    label.TextSize = size or 12
    label.Font = bold and FontBold or Font
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = parent
    return label
end

local gui = Instance.new("ScreenGui")
gui.Name = "ZENIN_GUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local watermark = Instance.new("TextButton")
watermark.Name = "Watermark"
watermark.Size = UDim2.fromOffset(132, 30)
watermark.Position = UDim2.fromOffset(14, 14)
watermark.BackgroundColor3 = Theme.Header
watermark.Text = "B   ZENIN  |  TEST"
watermark.TextColor3 = Theme.Text
watermark.TextSize = 11
watermark.Font = FontBold
watermark.AutoButtonColor = false
watermark.Parent = gui
corner(watermark, 8)
stroke(watermark, Theme.Border)

local window = Instance.new("Frame")
window.Name = "MainWindow"
window.Size = UDim2.fromOffset(720, 500)
window.Position = UDim2.fromScale(0.5, 0.5)
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.BackgroundColor3 = Theme.Background
window.BorderSizePixel = 0
window.Parent = gui
corner(window, 10)
stroke(window, Theme.Border)

local mobileLayout = false
local refreshCards
local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local size = camera.ViewportSize
    mobileLayout = size.X < 650
    local width = math.max(280, math.min(720, size.X - 20))
    local height = math.max(300, math.min(500, size.Y - 24))
    window.Size = UDim2.fromOffset(width, height)
end
updateScale()
if workspace.CurrentCamera then
    table.insert(Connections, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        updateScale()
        refreshCards()
    end))
end

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 46)
header.BackgroundColor3 = Theme.Header
header.BorderSizePixel = 0
header.Parent = window
corner(header, 10)
local headerCover = Instance.new("Frame")
headerCover.Size = UDim2.new(1, 0, 0, 10)
headerCover.Position = UDim2.new(0, 0, 1, -10)
headerCover.BackgroundColor3 = Theme.Header
headerCover.BorderSizePixel = 0
headerCover.Parent = header
local logo = makeLabel(header, "B", 18, Theme.AccentSoft, true)
logo.Position = UDim2.fromOffset(16, 0)
logo.Size = UDim2.fromOffset(22, 46)
local title = makeLabel(header, "ZENIN", 13, Theme.Text, true)
title.Position = UDim2.fromOffset(42, 0)
title.Size = UDim2.fromOffset(100, 46)
local version = makeLabel(header, "COMMUNITY INTERFACE", 9, Theme.Muted, false)
version.Position = UDim2.fromOffset(142, 1)
version.Size = UDim2.fromOffset(180, 44)

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(28, 28)
close.Position = UDim2.new(1, -40, 0, 9)
close.BackgroundColor3 = Theme.Element
close.Text = "×"
close.TextColor3 = Theme.Muted
close.TextSize = 18
close.Font = Font
close.AutoButtonColor = false
close.Parent = header
corner(close, 6)

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -24, 0, 34)
tabBar.Position = UDim2.fromOffset(12, 54)
tabBar.BackgroundTransparency = 1
tabBar.Parent = window
local tab = Instance.new("TextButton")
tab.Size = UDim2.fromOffset(90, 30)
tab.BackgroundColor3 = Theme.Element
tab.Text = "TEST"
tab.TextColor3 = Theme.Text
tab.TextSize = 11
tab.Font = FontBold
tab.AutoButtonColor = false
tab.Parent = tabBar
corner(tab, 6)
local tabLine = Instance.new("Frame")
tabLine.Size = UDim2.new(1, -18, 0, 2)
tabLine.Position = UDim2.new(0, 9, 1, -3)
tabLine.BackgroundColor3 = Theme.AccentSoft
tabLine.BorderSizePixel = 0
tabLine.Parent = tab

local content = Instance.new("ScrollingFrame")
content.Name = "TestContent"
content.Size = UDim2.new(1, -24, 1, -104)
content.Position = UDim2.fromOffset(12, 94)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 3
content.ScrollBarImageColor3 = Theme.Accent
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.CanvasSize = UDim2.new()
content.Parent = window
local columns = Instance.new("Frame")
columns.Name = "ResponsiveColumns"
columns.Size = UDim2.new(1, 0, 0, 0)
columns.AutomaticSize = Enum.AutomaticSize.Y
columns.BackgroundTransparency = 1
columns.Parent = content
local columnsLayout = Instance.new("UIListLayout")
columnsLayout.FillDirection = Enum.FillDirection.Horizontal
columnsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
columnsLayout.VerticalAlignment = Enum.VerticalAlignment.Top
columnsLayout.Padding = UDim.new(0, 10)
columnsLayout.SortOrder = Enum.SortOrder.LayoutOrder
columnsLayout.Parent = columns
local leftColumn = Instance.new("Frame")
leftColumn.Name = "LeftColumn"
leftColumn.Size = UDim2.new(0.5, -5, 0, 0)
leftColumn.AutomaticSize = Enum.AutomaticSize.Y
leftColumn.BackgroundTransparency = 1
leftColumn.Parent = columns
local rightColumn = Instance.new("Frame")
rightColumn.Name = "RightColumn"
rightColumn.Size = UDim2.new(0.5, -5, 0, 0)
rightColumn.AutomaticSize = Enum.AutomaticSize.Y
rightColumn.BackgroundTransparency = 1
rightColumn.Parent = columns
local function makeColumnLayout(column)
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = column
    return layout
end
makeColumnLayout(leftColumn)
makeColumnLayout(rightColumn)
local cardCount = 0
local allCards = {}
refreshCards = function()
    local camera = workspace.CurrentCamera
    local isMobile = camera and camera.ViewportSize.X < 650
    leftColumn.Size = isMobile and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -5, 0, 0)
    rightColumn.Size = UDim2.new(0.5, -5, 0, 0)
    rightColumn.Visible = not isMobile
    for index, frame in ipairs(allCards) do
        if isMobile then
            frame.Parent = leftColumn
        elseif index % 2 == 1 then
            frame.Parent = leftColumn
        else
            frame.Parent = rightColumn
        end
        frame.Size = UDim2.new(1, 0, 0, 0)
    end
end

local function card(name, description)
    local frame = Instance.new("Frame")
    frame.Name = name:gsub("%s+", "")
    frame.Size = UDim2.new(1, 0, 0, 0)
    frame.AutomaticSize = Enum.AutomaticSize.Y
    frame.BackgroundColor3 = Theme.Card
    frame.BorderSizePixel = 0
    cardCount = cardCount + 1
    table.insert(allCards, frame)
    frame.Parent = cardCount % 2 == 1 and leftColumn or rightColumn
    corner(frame, 8)
    stroke(frame, Theme.Border)
    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 11)
    padding.PaddingBottom = UDim.new(0, 11)
    padding.PaddingLeft = UDim.new(0, 12)
    padding.PaddingRight = UDim.new(0, 12)
    padding.Parent = frame
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 9)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = frame
    local heading = makeLabel(frame, name, 13, Theme.Text, true)
    heading.Size = UDim2.new(1, 0, 0, 17)
    if description then
        local sub = makeLabel(frame, description, 10, Theme.Muted, false)
        sub.Size = UDim2.new(1, 0, 0, 14)
    end
    refreshCards()
    return frame
end

local function addToggle(parent, name, default, callback)
    register(name, default == true, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundTransparency = 1
    row.Parent = parent
    local label = makeLabel(row, name, 11, default and Theme.Text or Theme.Muted, false)
    label.Size = UDim2.new(1, -62, 1, 0)
    label.TextSize = 12
    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(42, 22)
    button.Position = UDim2.new(1, -42, 0.5, -11)
    button.BackgroundColor3 = default and Theme.Accent or Theme.Off
    button.Text = ""
    button.AutoButtonColor = false
    button.Parent = row
    corner(button, 9)
    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(16, 16)
    knob.Position = UDim2.new(default and 1 or 0, default and -19 or 3, 0.5, -8)
    knob.BackgroundColor3 = Color3.fromRGB(245, 245, 247)
    knob.Parent = button
    corner(knob, 7)
    local state = default == true
    button.Activated:Connect(function()
        state = not state
        setValue(name, state)
        tween(button, 0.14, { BackgroundColor3 = state and Theme.Accent or Theme.Off })
        tween(knob, 0.14, { Position = UDim2.new(state and 1 or 0, state and -19 or 3, 0.5, -8) })
        label.TextColor3 = state and Theme.Text or Theme.Muted
    end)
end

local function addSlider(parent, name, minValue, maxValue, default, suffix, callback)
    register(name, default, callback)
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 52)
    wrap.BackgroundTransparency = 1
    wrap.Parent = parent
    local label = makeLabel(wrap, name, 11, Theme.Text, false)
    label.Size = UDim2.new(1, -70, 0, 17)
    local valueLabel = makeLabel(wrap, tostring(default) .. (suffix or ""), 10, Theme.AccentSoft, true)
    valueLabel.Size = UDim2.fromOffset(68, 17)
    valueLabel.Position = UDim2.new(1, -68, 0, 0)
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    local track = Instance.new("TextButton")
    track.Size = UDim2.new(1, 0, 0, 5)
    track.Position = UDim2.fromOffset(0, 37)
    track.BackgroundColor3 = Theme.Off
    track.Text = ""
    track.AutoButtonColor = false
    track.Parent = wrap
    corner(track, 4)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(math.clamp((default - minValue) / (maxValue - minValue), 0, 1), 0, 1, 0)
    fill.BackgroundColor3 = Theme.Accent
    fill.Parent = track
    corner(fill, 4)
    local dragging = false
    local function update(x)
        local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        local value = minValue + (maxValue - minValue) * alpha
        value = math.floor(value * 100 + 0.5) / 100
        setValue(name, value)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        valueLabel.Text = tostring(value) .. (suffix or "")
    end
    track.Activated:Connect(function() end)
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            update(input.Position.X)
        end
    end)
    table.insert(Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update(input.Position.X)
        end
    end))
    table.insert(Connections, UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end))
end

local function addDropdown(parent, name, options, default, callback)
    register(name, default, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 46)
    row.BackgroundTransparency = 1
    row.Parent = parent
    local label = makeLabel(row, name, 11, Theme.Text, false)
    label.Size = UDim2.new(0.48, 0, 1, 0)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0.52, 0, 0, 34)
    button.Position = UDim2.new(0.48, 0, 0, 6)
    button.BackgroundColor3 = Theme.Element
    button.Text = tostring(default) .. "  ▾"
    button.TextColor3 = Theme.Text
    button.TextSize = 10
    button.Font = Font
    button.AutoButtonColor = false
    button.Parent = row
    corner(button, 5)
    local index = table.find(options, default) or 1
    button.Activated:Connect(function()
        index = index % #options + 1
        setValue(name, options[index])
        button.Text = tostring(options[index]) .. "  ▾"
    end)
end

local function addColor(parent, name, defaultColor, callback)
    local palette = {
        defaultColor,
        Color3.fromRGB(150, 42, 42),
        Color3.fromRGB(190, 62, 58),
        Color3.fromRGB(82, 105, 150),
        Color3.fromRGB(92, 145, 112),
        Color3.fromRGB(145, 112, 170),
    }
    register(name, defaultColor, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 28)
    row.BackgroundTransparency = 1
    row.Parent = parent
    local label = makeLabel(row, name, 11, Theme.Text, false)
    label.Size = UDim2.new(1, -54, 1, 0)
    local swatch = Instance.new("TextButton")
    swatch.Size = UDim2.fromOffset(38, 20)
    swatch.Position = UDim2.new(1, -38, 0.5, -10)
    swatch.BackgroundColor3 = defaultColor
    swatch.Text = ""
    swatch.AutoButtonColor = false
    swatch.Parent = row
    corner(swatch, 5)
    local index = 1
    swatch.Activated:Connect(function()
        index = index % #palette + 1
        local color = palette[index]
        setValue(name, color)
        tween(swatch, 0.12, { BackgroundColor3 = color })
    end)
end

local function addButton(parent, name, callback)
    register(name, false, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, 0, 0, 36)
    button.BackgroundColor3 = Theme.Element
    button.Text = name
    button.TextColor3 = Theme.Text
    button.TextSize = 11
    button.Font = FontBold
    button.AutoButtonColor = false
    button.Parent = parent
    corner(button, 6)
    button.Activated:Connect(function()
        if callback then task.spawn(callback) end
        tween(button, 0.12, { BackgroundColor3 = Theme.Hover })
        task.delay(0.13, function()
            if button.Parent then tween(button, 0.12, { BackgroundColor3 = Theme.Element }) end
        end)
    end)
end

local aim = card("Aimbot", "Target selection and aim behavior")
addToggle(aim, "Enabled", false)
addToggle(aim, "Visible Check", true)
addToggle(aim, "Team Check", true)
addToggle(aim, "Prediction", true)
addToggle(aim, "Multipoint", true)
addDropdown(aim, "Target Mode", {"Closest To Crosshair", "Lowest Health", "Closest Distance"}, "Closest To Crosshair")
addDropdown(aim, "Hitbox", {"Head", "Upper Body", "Body", "Nearest"}, "Head")
addSlider(aim, "Field Of View", 1, 180, 30, "°")
addSlider(aim, "Smoothness", 0, 100, 15, "%")
addSlider(aim, "Prediction Amount", 0, 100, 35, "%")

local antiAim = card("Anti-Aim", "Angle and state controls")
addToggle(antiAim, "Enabled", false)
addToggle(antiAim, "Inverter", false)
addDropdown(antiAim, "Yaw Mode", {"Off", "Static", "Jitter", "Random"}, "Off")
addSlider(antiAim, "Yaw Offset", -180, 180, 0, "°")
addDropdown(antiAim, "Pitch Mode", {"Off", "Up", "Down", "Custom"}, "Off")
addSlider(antiAim, "Pitch Offset", -89, 89, 0, "°")

local resolver = card("Resolver", "Resolver configuration and diagnostics")
addToggle(resolver, "Resolver Enabled", true)
addToggle(resolver, "Adaptive Mode", true)
addToggle(resolver, "Use Hit History", true)
addDropdown(resolver, "Resolver Method", {"Adaptive", "Static", "Experimental"}, "Adaptive")
addSlider(resolver, "Confidence", 0, 100, 65, "%")
addSlider(resolver, "History Size", 1, 32, 8, "")

local visuals = card("Visuals", "Interface-only visual preferences")
addToggle(visuals, "Show Watermark", true, function(value) watermark.Visible = value end)
addToggle(visuals, "Show Crosshair", false)
addToggle(visuals, "Show Notifications", true)
addToggle(visuals, "Show Hit Logs", true)
addToggle(visuals, "Show Keybind List", false)
addDropdown(visuals, "Notification Position", {"Center", "Bottom Right", "Top Right"}, "Center")
addSlider(visuals, "Notification Duration", 1, 10, 3, "s")

local misc = card("Miscellaneous", "General options and interface utilities")
addToggle(misc, "Welcome Message", true)
addToggle(misc, "Performance Mode", false)
addToggle(misc, "Low Animation Mode", false)
addToggle(misc, "Show FPS Counter", false)
addDropdown(misc, "Menu Toggle Key", {"RightShift", "Insert", "End"}, "RightShift")
addButton(misc, "Reset Interface Values", function()
    for name, entry in pairs(Elements) do
        if entry.Default ~= nil then setValue(name, entry.Default) end
    end
end)

local configs = card("Configurations", "Local interface presets")
addDropdown(configs, "Preset", {"Default", "Minimal", "High Contrast"}, "Default")
addToggle(configs, "Auto Save", true)
addToggle(configs, "Include Colors", true)
addToggle(configs, "Include Keybinds", true)
addButton(configs, "Export Settings", function()
    local count = 0
    for _ in pairs(Values) do count = count + 1 end
    print("[ZENIN] Settings ready for export:", count)
end)

local settings = card("Settings", "Menu appearance and behavior")
addToggle(settings, "Animations", true)
addToggle(settings, "Unlock Cursor When Open", true)
addToggle(settings, "Remember Last Tab", true)
addDropdown(settings, "Theme", {"Dark Red", "Crimson", "Graphite", "Midnight"}, "Dark Red")
addColor(settings, "Accent Color", Theme.Accent)
addSlider(settings, "Animation Speed", 50, 150, 100, "%")

local dragging = false
local dragInput
local dragStart, startPosition
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = window.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
table.insert(Connections, UserInputService.InputChanged:Connect(function(input)
    if dragging and dragInput and input == dragInput then
        local delta = input.Position - dragStart
        window.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end))

local open = true
local function setOpen(state)
    open = state
    if state then
        window.Visible = true
        tween(window, 0.18, { BackgroundTransparency = 0 })
    else
        tween(window, 0.14, { BackgroundTransparency = 1 })
        task.delay(0.15, function()
            if not open and window.Parent then window.Visible = false end
        end)
    end
end
close.Activated:Connect(function() setOpen(false) end)
watermark.Activated:Connect(function() setOpen(not open) end)

local toggleKey = Enum.KeyCode.RightShift
table.insert(Connections, UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == toggleKey then setOpen(not open) end
end))

local function cleanup()
    for _, connection in ipairs(Connections) do
        if connection and connection.Connected then connection:Disconnect() end
    end
    gui:Destroy()
end

table.insert(Connections, script.Destroying:Connect(cleanup))

print(string.format("[ZENIN] Test interface loaded (%d controls)", (function()
    local count = 0
    for _ in pairs(Values) do count = count + 1 end
    return count
end)()))
