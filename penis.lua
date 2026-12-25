local VERSION = "8.1"
local ICON = "rbxassetid://10734975692"
local SPLASH_AVATAR = "rbxassetid://78631036205622"
local SPLASH_AVATAR_THUMB = "rbxthumb://type=Asset&id=78631036205622&w=420&h=420"
local splashAvatarPreloaded = false
local function preloadSplashAvatar()
    if splashAvatarPreloaded then return end
    splashAvatarPreloaded = true
    pcall(function()
        game:GetService("ContentProvider"):PreloadAsync({ SPLASH_AVATAR })
    end)
end

local DB_STORE = {}
function DB_STORE.readSafe(key)
    local ok, value = pcall(function()
        return database.read(key)
    end)
    return ok, value
end

function DB_STORE.writeCopies(keys, value)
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
        local ok, saved = DB_STORE.readSafe(key)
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

local faults = {}
local function fault(tag, err)
    faults[tag] = (faults[tag] or 0) + 1
    if faults[tag] <= 3 then
        pcall(client.error, "[gid][" .. tag .. "] " .. tostring(err))
    end
end

local function mk(tbl, label)
    return function(name, ...)
        local f = tbl and tbl[name]
        if type(f) == "function" then
            local ok, e = pcall(f, ...)
            if not ok then fault(label .. "." .. name, e) end
            return ok
        end
        fault(label .. "." .. name, "API method unavailable")
        return false
    end
end
local R, A, P = mk(rage, "rage"), mk(aa, "aa"), mk(plist, "plist")

local function try(tag, fn, ...)
    local ok, a = pcall(fn, ...)
    if not ok then fault(tag, a) return nil end
    return a
end

local function clamp(v, a, b)
    if v < a then return a elseif v > b then return b end
    return v
end
local function lerp(a, b, t) return a + (b - a) * t end
local function wrap180(d) return (d + 180) % 360 - 180 end
local function round(x) return math.floor(x + 0.5) end
local function irand(a, b)
    a, b = math.floor(a), math.floor(b)
    if b < a then b = a end
    return math.random(a, b)
end
local toast
do
local gidNotifyGui, gidNotifyStack, gidNotifyOrder
local gidNotifyRows = {}
gidNotifyOrder = 0

local NOTIFY_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
local NOTIFY_FONT_BOLD = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
local NOTIFY_ENTER = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local NOTIFY_EXIT = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local NOTIFY_MAX = 5

local function ensureNotifyGui()
    if gidNotifyGui and gidNotifyGui.Parent and gidNotifyStack and gidNotifyStack.Parent then
        return gidNotifyGui, gidNotifyStack
    end

    local core = game:GetService("CoreGui")
    gidNotifyGui = Instance.new("ScreenGui")
    gidNotifyGui.Name = "GIDNotifications"
    gidNotifyGui.IgnoreGuiInset = true
    gidNotifyGui.ResetOnSpawn = false
    gidNotifyGui.DisplayOrder = 1000002
    gidNotifyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gidNotifyGui.Parent = core

    gidNotifyStack = Instance.new("Frame")
    gidNotifyStack.Name = "Stack"
    gidNotifyStack.AnchorPoint = Vector2.new(0.5, 0)
    gidNotifyStack.Position = UDim2.new(0.5, 0, 0.5, 48)
    gidNotifyStack.Size = UDim2.fromOffset(292, 0)
    gidNotifyStack.AutomaticSize = Enum.AutomaticSize.Y
    gidNotifyStack.BackgroundTransparency = 1
    gidNotifyStack.Parent = gidNotifyGui

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 6)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = gidNotifyStack

    gidNotifyRows = {}
    return gidNotifyGui, gidNotifyStack
end

local function removeNotifyRow(row)
    for i = #gidNotifyRows, 1, -1 do
        if gidNotifyRows[i] == row then
            table.remove(gidNotifyRows, i)
            break
        end
    end
end

local function notifyToast(title, message, dur)
    local ok, err = pcall(function()
        local TweenService = game:GetService("TweenService")
        local guiRef, stackRef = ensureNotifyGui()
        gidNotifyOrder = gidNotifyOrder + 1

        local duration = math.max(0.8, tonumber(dur) or 1.6)
        local accent = Color3.fromRGB(157, 71, 79)
        local key = tostring(title or "GID"):upper()
        if key == "KILLED" then
            accent = Color3.fromRGB(192, 154, 96)
        elseif key == "HIT" then
            accent = Color3.fromRGB(155, 177, 166)
        elseif key == "CLOUD" then
            accent = Color3.fromRGB(169, 139, 151)
        end

        local row = Instance.new("Frame")
        row.Name = "Notice"
        row.LayoutOrder = -gidNotifyOrder
        row.Size = UDim2.fromOffset(284, 48)
        row.Position = UDim2.fromOffset(18, 0)
        row.BackgroundColor3 = Color3.fromRGB(25, 24, 27)
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        row.ClipsDescendants = true
        row.Parent = stackRef

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 6)
        corner.Parent = row

        local gradient = Instance.new("UIGradient")
        gradient.Rotation = 0
        gradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(48, 46, 49)),
            ColorSequenceKeypoint.new(0.48, Color3.fromRGB(29, 28, 31)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(19, 19, 22)),
        })
        gradient.Parent = row

        local outline = Instance.new("UIStroke")
        outline.Color = Color3.fromRGB(83, 72, 75)
        outline.Thickness = 1
        outline.Transparency = 1
        outline.Parent = row

        local accentBar = Instance.new("Frame")
        accentBar.Name = "Accent"
        accentBar.Position = UDim2.fromOffset(0, 7)
        accentBar.Size = UDim2.new(0, 3, 1, -14)
        accentBar.BackgroundColor3 = accent
        accentBar.BackgroundTransparency = 1
        accentBar.BorderSizePixel = 0
        accentBar.Parent = row
        local accentCorner = Instance.new("UICorner")
        accentCorner.CornerRadius = UDim.new(1, 0)
        accentCorner.Parent = accentBar

        local iconBack = Instance.new("Frame")
        iconBack.Size = UDim2.fromOffset(24, 24)
        iconBack.Position = UDim2.fromOffset(10, 10)
        iconBack.BackgroundColor3 = accent:Lerp(Color3.fromRGB(25, 24, 27), 0.72)
        iconBack.BackgroundTransparency = 1
        iconBack.BorderSizePixel = 0
        iconBack.Parent = row
        local iconCorner = Instance.new("UICorner")
        iconCorner.CornerRadius = UDim.new(1, 0)
        iconCorner.Parent = iconBack

        local iconText = Instance.new("TextLabel")
        iconText.BackgroundTransparency = 1
        iconText.Size = UDim2.fromScale(1, 1)
        iconText.FontFace = NOTIFY_FONT_BOLD
        iconText.Text = "!"
        iconText.TextSize = 14
        iconText.TextColor3 = accent
        iconText.TextTransparency = 1
        iconText.Parent = iconBack

        local titleLabel = Instance.new("TextLabel")
        titleLabel.Name = "Title"
        titleLabel.BackgroundTransparency = 1
        titleLabel.Position = UDim2.fromOffset(43, 6)
        titleLabel.Size = UDim2.new(1, -54, 0, 15)
        titleLabel.FontFace = NOTIFY_FONT_BOLD
        titleLabel.Text = tostring(title or "GID")
        titleLabel.TextSize = 10
        titleLabel.TextColor3 = accent
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left
        titleLabel.TextYAlignment = Enum.TextYAlignment.Center
        titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
        titleLabel.TextTransparency = 1
        titleLabel.Parent = row

        local bodyLabel = Instance.new("TextLabel")
        bodyLabel.Name = "Message"
        bodyLabel.BackgroundTransparency = 1
        bodyLabel.Position = UDim2.fromOffset(43, 21)
        bodyLabel.Size = UDim2.new(1, -54, 0, 17)
        bodyLabel.FontFace = NOTIFY_FONT
        bodyLabel.Text = tostring(message or "")
        bodyLabel.TextSize = 9
        bodyLabel.TextColor3 = Color3.fromRGB(202, 199, 201)
        bodyLabel.TextXAlignment = Enum.TextXAlignment.Left
        bodyLabel.TextYAlignment = Enum.TextYAlignment.Center
        bodyLabel.TextTruncate = Enum.TextTruncate.AtEnd
        bodyLabel.TextTransparency = 1
        bodyLabel.Parent = row

        local progressBack = Instance.new("Frame")
        progressBack.Position = UDim2.new(0, 9, 1, -3)
        progressBack.Size = UDim2.new(1, -18, 0, 2)
        progressBack.BackgroundColor3 = Color3.fromRGB(54, 50, 53)
        progressBack.BackgroundTransparency = 1
        progressBack.BorderSizePixel = 0
        progressBack.Parent = row

        local progress = Instance.new("Frame")
        progress.Size = UDim2.fromScale(1, 1)
        progress.BackgroundColor3 = accent
        progress.BackgroundTransparency = 1
        progress.BorderSizePixel = 0
        progress.Parent = progressBack

        local progressGradient = Instance.new("UIGradient")
        progressGradient.Color = ColorSequence.new(accent:Lerp(Color3.new(1, 1, 1), 0.22), accent)
        progressGradient.Parent = progress

        table.insert(gidNotifyRows, 1, row)
        while #gidNotifyRows > NOTIFY_MAX do
            local oldest = table.remove(gidNotifyRows)
            if oldest and oldest.Parent then oldest:Destroy() end
        end

        TweenService:Create(row, NOTIFY_ENTER, {
            Position = UDim2.fromOffset(0, 0),
            BackgroundTransparency = 0.04,
        }):Play()
        TweenService:Create(outline, NOTIFY_ENTER, { Transparency = 0.32 }):Play()
        TweenService:Create(iconBack, NOTIFY_ENTER, { BackgroundTransparency = 0 }):Play()
        TweenService:Create(iconText, NOTIFY_ENTER, { TextTransparency = 0 }):Play()
        TweenService:Create(titleLabel, NOTIFY_ENTER, { TextTransparency = 0 }):Play()
        TweenService:Create(bodyLabel, NOTIFY_ENTER, { TextTransparency = 0 }):Play()
        TweenService:Create(progressBack, NOTIFY_ENTER, { BackgroundTransparency = 0 }):Play()
        TweenService:Create(progress, NOTIFY_ENTER, { BackgroundTransparency = 0 }):Play()

        local progressTween = TweenService:Create(progress, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
            Size = UDim2.new(0, 0, 1, 0),
        })
        progressTween:Play()

        task.delay(duration, function()
            if not row.Parent then removeNotifyRow(row); return end
            local fadeTweens = {
                TweenService:Create(row, NOTIFY_EXIT, {
                    Position = UDim2.fromOffset(12, 0),
                    BackgroundTransparency = 1,
                }),
                TweenService:Create(outline, NOTIFY_EXIT, { Transparency = 1 }),
                TweenService:Create(titleLabel, NOTIFY_EXIT, { TextTransparency = 1 }),
                TweenService:Create(bodyLabel, NOTIFY_EXIT, { TextTransparency = 1 }),
                TweenService:Create(iconText, NOTIFY_EXIT, { TextTransparency = 1 }),
            }
            for i = 1, #fadeTweens do fadeTweens[i]:Play() end
            fadeTweens[1].Completed:Wait()
            if row.Parent then row:Destroy() end
            removeNotifyRow(row)

            task.delay(0.05, function()
                if gidNotifyGui == guiRef and gidNotifyStack == stackRef and #gidNotifyRows == 0 then
                    if guiRef.Parent then guiRef:Destroy() end
                    gidNotifyGui, gidNotifyStack = nil, nil
                    gidNotifyRows = {}
                end
            end)
        end)
    end)
    if not ok then
        pcall(notify, title, message, dur or 1.5, false)
        fault("notify", err)
    end
end
toast = notifyToast
end

local Players = game:GetService("Players")
local VIM = game:GetService("VirtualInputManager")

local function showWelcomeSplash()
    local ok, err = pcall(function()
        preloadSplashAvatar()
        local TweenService = game:GetService("TweenService")
        local screenGui = Instance.new("ScreenGui")
        screenGui.Name = "GIDWelcomeSplash"
        screenGui.IgnoreGuiInset = true
        screenGui.ResetOnSpawn = false
        screenGui.DisplayOrder = 1000001
        screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        screenGui.Parent = game:GetService("CoreGui")

        local shade = Instance.new("Frame")
        shade.Name = "Shade"
        shade.Size = UDim2.new(1, 0, 1, 0)
        shade.Position = UDim2.new(0, 0, 0, 0)
        shade.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        shade.BackgroundTransparency = 1
        shade.BorderSizePixel = 0
        shade.Active = false
        shade.ZIndex = 1
        shade.Parent = screenGui

        local avatar = Instance.new("ImageLabel")
        avatar.Name = "GIDAvatar"
        avatar.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
        avatar.BackgroundTransparency = 1
        avatar.AnchorPoint = Vector2.new(0.5, 0.5)
        avatar.Position = UDim2.new(0.5, 0, 0.285, 0)
        avatar.Size = UDim2.fromOffset(112, 112)
        avatar.Image = SPLASH_AVATAR
        avatar.ImageColor3 = Color3.fromRGB(255, 255, 255)
        avatar.ImageTransparency = 1
        avatar.ScaleType = Enum.ScaleType.Fit
        avatar.ZIndex = 3
        avatar.Parent = screenGui

        task.spawn(function()
            local elapsed = 0
            while avatar.Parent and not avatar.IsLoaded and elapsed < 1.0 do
                task.wait(0.1)
                elapsed += 0.1
            end

            if avatar.Parent and not avatar.IsLoaded then
                pcall(function() avatar.Image = SPLASH_AVATAR_THUMB end)
                elapsed = 0
                while avatar.Parent and not avatar.IsLoaded and elapsed < 2.5 do
                    task.wait(0.1)
                    elapsed += 0.1
                end
            end

            if avatar.Parent and not avatar.IsLoaded then
                pcall(client.error, "[gid][welcome] avatar failed as direct image and asset thumbnail; check asset type, moderation, and experience permissions")
            end
        end)

        local avatarCorner = Instance.new("UICorner")
        avatarCorner.CornerRadius = UDim.new(0, 8)
        avatarCorner.Parent = avatar

        local avatarStroke = Instance.new("UIStroke")
        avatarStroke.Color = Color3.fromRGB(190, 190, 190)
        avatarStroke.Thickness = 1
        avatarStroke.Transparency = 1
        avatarStroke.Parent = avatar

        local title = Instance.new("TextLabel")
        title.Name = "WelcomeTitle"
        title.BackgroundTransparency = 1
        title.AnchorPoint = Vector2.new(0.5, 0.5)
        title.Position = UDim2.new(0.5, 0, 1.12, 0)
        title.Size = UDim2.new(0.94, 0, 0, 58)
        title.Font = Enum.Font.Arcade
        title.Text = "WELCOME TO GOD IN DEADS"
        title.TextColor3 = Color3.fromRGB(255, 255, 255)
        title.TextSize = 25
        title.TextScaled = false
        title.TextTransparency = 1
        title.TextStrokeTransparency = 1
        title.TextXAlignment = Enum.TextXAlignment.Center
        title.TextYAlignment = Enum.TextYAlignment.Center
        title.ZIndex = 2
        title.Parent = screenGui

        local creator = Instance.new("TextLabel")
        creator.Name = "CreatorCredit"
        creator.BackgroundTransparency = 1
        creator.AnchorPoint = Vector2.new(0.5, 0.5)
        creator.Position = UDim2.new(0.5, 0, 0.605, 0)
        creator.Size = UDim2.new(0.9, 0, 0, 26)
        creator.Font = Enum.Font.Arcade
        creator.Text = "CREATED BY NOWHUD"
        creator.TextColor3 = Color3.fromRGB(190, 190, 198)
        creator.TextSize = 12
        creator.TextScaled = false
        creator.TextTransparency = 1
        creator.TextStrokeTransparency = 1
        creator.TextXAlignment = Enum.TextXAlignment.Center
        creator.TextYAlignment = Enum.TextYAlignment.Center
        creator.ZIndex = 2
        creator.Parent = screenGui

        local function tween(object, duration, style, direction, properties)
            local info = TweenInfo.new(duration, style, direction)
            local animation = TweenService:Create(object, info, properties)
            animation:Play()
            animation.Completed:Wait()
        end

        task.spawn(function()
            local success = pcall(function()
                tween(shade, 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                    BackgroundTransparency = 0.5
                })

                local avatarTween = TweenService:Create(avatar,
                    TweenInfo.new(0.65, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                        ImageTransparency = 0,
                        Position = UDim2.new(0.5, 0, 0.29, 0)
                    })
                local strokeTween = TweenService:Create(avatarStroke,
                    TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        Transparency = 0.25
                    })
                avatarTween:Play()
                strokeTween:Play()

                local titleTween = TweenService:Create(title,
                    TweenInfo.new(0.8, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                        Position = UDim2.new(0.5, 0, 0.505, 0),
                        TextTransparency = 0
                    })
                titleTween:Play()
                titleTween.Completed:Wait()

                task.wait(0.25)
                tween(creator, 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
                    TextTransparency = 0
                })

                task.wait(1.15)
                local fadeInfo = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
                local fadeShade = TweenService:Create(shade, fadeInfo, { BackgroundTransparency = 1 })
                local fadeTitle = TweenService:Create(title, fadeInfo, { TextTransparency = 1 })
                local fadeCreator = TweenService:Create(creator, fadeInfo, { TextTransparency = 1 })
                local fadeAvatar = TweenService:Create(avatar, fadeInfo, { ImageTransparency = 1 })
                local fadeStroke = TweenService:Create(avatarStroke, fadeInfo, { Transparency = 1 })
                fadeShade:Play()
                fadeTitle:Play()
                fadeCreator:Play()
                fadeAvatar:Play()
                fadeStroke:Play()
                fadeTitle.Completed:Wait()
            end)

            if screenGui and screenGui.Parent then
                screenGui:Destroy()
            end
        end)
    end)

    if not ok then
        pcall(client.error, "[gid][welcome] " .. tostring(err))
    end
end

showWelcomeSplash()

local GIDUI = {}
do

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Icons = {
	User = "rbxassetid://7743875962",
	Mountain = "rbxassetid://7734008868",
	Crosshair = "rbxassetid://7733765307",
	Eye = "rbxassetid://7733774602",
	Briefcase = "rbxassetid://7733919017",
	Scissors = "rbxassetid://7734052570",
	Map = "rbxassetid://7733992829",
	File = "rbxassetid://7733793319",
	Settings = "rbxassetid://7734053495",
	ChevronDown = "rbxassetid://7733717447",
	Tag = "rbxassetid://7734075797",
	Globe = "rbxassetid://7733954760",
	GitBranch = "rbxassetid://7733949149",
	Monitor = "rbxassetid://7734002839",
}

local Fonts = {
	Sub = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal),
	Medium = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal),
	Bold = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal),
	Mono = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal),
}

local Theme = {
	Background = Color3.fromRGB(16, 16, 19),
	Header = Color3.fromRGB(13, 13, 15),
	Card = Color3.fromRGB(22, 22, 26),
	Element = Color3.fromRGB(30, 30, 35),
	ElementHover = Color3.fromRGB(38, 38, 45),
	Border = Color3.fromRGB(36, 36, 42),
	Accent = Color3.fromRGB(157, 71, 79),
	AccentSoft = Color3.fromRGB(195, 119, 126),
	Blue = Color3.fromRGB(78, 108, 245),
	TextPrimary = Color3.fromRGB(242, 242, 246),
	TextSecondary = Color3.fromRGB(142, 142, 152),
	ToggleOff = Color3.fromRGB(46, 46, 54),
}

local IS_DESKTOP = UserInputService.KeyboardEnabled == true and UserInputService.MouseEnabled == true
local IS_TOUCH_DEVICE = UserInputService.TouchEnabled == true and not IS_DESKTOP
local ToggleMenu
local UI_SETTINGS = {
    animations = true,
    speed = 100,
    scale = 100,
    watermarkVisible = true,
    accent = { r = 157, g = 71, b = 79 },
}
do
    local saved
    local function hasUIValues(value)
        return type(value) == "table" and (
            type(value.animations) == "boolean"
            or type(value.speed) == "number"
            or type(value.scale) == "number"
            or type(value.watermarkVisible) == "boolean"
            or type(value.accent) == "table"
        )
    end
    for _, key in ipairs({ "gid_ui_settings", "gid_ui_settings_backup", "gid_ui_settings_backup2" }) do
        local ok, value = DB_STORE.readSafe(key)
        if ok and hasUIValues(value) then saved = value; break end
    end
    if type(saved) == "table" then
        if type(saved.animations) == "boolean" then UI_SETTINGS.animations = saved.animations end
        if type(saved.speed) == "number" then UI_SETTINGS.speed = math.clamp(saved.speed, 40, 200) end
        if type(saved.scale) == "number" then UI_SETTINGS.scale = math.clamp(saved.scale, 60, 110) end
        if type(saved.watermarkVisible) == "boolean" then UI_SETTINGS.watermarkVisible = saved.watermarkVisible end
        if type(saved.accent) == "table" then
            local r, g, b = tonumber(saved.accent.r), tonumber(saved.accent.g), tonumber(saved.accent.b)
            if r and g and b and r >= 0 and r <= 255 and g >= 0 and g <= 255 and b >= 0 and b <= 255 then
                UI_SETTINGS.accent = { r = math.floor(r + 0.5), g = math.floor(g + 0.5), b = math.floor(b + 0.5) }
                Theme.Accent = Color3.fromRGB(UI_SETTINGS.accent.r, UI_SETTINGS.accent.g, UI_SETTINGS.accent.b)
                Theme.AccentSoft = Theme.Accent:Lerp(Color3.new(1, 1, 1), 0.28)
            end
        end
    end
end
local function saveUISettings()
    local accent = {
        r = math.floor(Theme.Accent.R * 255 + 0.5),
        g = math.floor(Theme.Accent.G * 255 + 0.5),
        b = math.floor(Theme.Accent.B * 255 + 0.5),
    }
    UI_SETTINGS.accent = accent
    local stored = {
        animations = UI_SETTINGS.animations,
        speed = UI_SETTINGS.speed,
        scale = UI_SETTINGS.scale,
        watermarkVisible = UI_SETTINGS.watermarkVisible,
        accent = accent,
    }
    local verified = DB_STORE.writeCopies({ "gid_ui_settings", "gid_ui_settings_backup", "gid_ui_settings_backup2" }, stored)
    if verified == 0 then fault("database.ui_settings", "could not verify UI settings write") end
end
local TweenFast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TweenSmooth = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

local function Tween(obj, info, props)
    if not UI_SETTINGS.animations then
        for property, value in pairs(props) do
            pcall(function() obj[property] = value end)
        end
        return nil
    end
    local speed = math.clamp(tonumber(UI_SETTINGS.speed) or 100, 40, 200) / 100
    local adjusted = TweenInfo.new(
        info.Time / speed,
        info.EasingStyle,
        info.EasingDirection,
        info.RepeatCount,
        info.Reverses,
        info.DelayTime
    )
    local t = TweenService:Create(obj, adjusted, props)
    t:Play()
    return t
end

local function AddCorner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = parent
	return corner
end

local function AddStroke(parent, color, thickness, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Theme.Border
	stroke.Thickness = thickness or 1
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function AddGradientLine(parent, position, centerAlpha, edgeOffset)
	local line = Instance.new("Frame")
	line.Size = UDim2.new(1, -(edgeOffset or 24), 0, 1)
	line.Position = position
	line.AnchorPoint = Vector2.new(0.5, 0)
	line.BackgroundColor3 = Color3.new(1, 1, 1)
	line.BorderSizePixel = 0
	line.ZIndex = parent.ZIndex + 3
	line.Parent = parent

	local alpha = centerAlpha or 0.15
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(61, 35, 40)),
		ColorSequenceKeypoint.new(0.5, Theme.AccentSoft),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(61, 35, 40)),
	})
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, math.min(0.92, alpha + 0.4)),
		NumberSequenceKeypoint.new(0.5, alpha),
		NumberSequenceKeypoint.new(0.8, math.min(0.92, alpha + 0.4)),
		NumberSequenceKeypoint.new(1, 1),
	})
	grad.Parent = line
	return line
end

local function ApplyFadeGradient(frame)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.Accent),
		ColorSequenceKeypoint.new(0.5, Theme.AccentSoft),
		ColorSequenceKeypoint.new(1, Theme.Accent),
	})
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.22, 0.15),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.78, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	grad.Parent = frame
end

local function CreateIcon(parent, iconId, size, color)
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromOffset(size or 14, size or 14)
	img.BackgroundTransparency = 1
	img.Image = iconId
	img.ImageColor3 = color or Theme.TextSecondary
	img.ScaleType = Enum.ScaleType.Fit
	img.Parent = parent
	return img
end

local function IsPointInFrame(frame, pos)
	if not frame.Visible then return false end
	local p = frame.AbsolutePosition
	local s = frame.AbsoluteSize
	return pos.X >= p.X and pos.X <= p.X + s.X and pos.Y >= p.Y and pos.Y <= p.Y + s.Y
end

local existing = PlayerGui:FindFirstChild("GIDMenu")
if existing then
	existing:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "GIDMenu"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 1000000
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local function GetBaseScale()
	local vs = ScreenGui.AbsoluteSize
	if vs.X <= 0 or vs.Y <= 0 then return 1 end
    if IS_TOUCH_DEVICE then
        return math.clamp((UI_SETTINGS.scale or 100) / 100, 0.84, 1.0)
    end
	return math.clamp(math.min((vs.X - 24) / 664, (vs.Y - 24) / 424) * ((UI_SETTINGS.scale or 100) / 100), 0.5, 1.15)
end

-- ==========================================
-- GID watermark
-- ==========================================
local Watermark = Instance.new("Frame")
Watermark.Name = "Watermark"
Watermark.Size = UDim2.fromOffset(0, 30)
Watermark.AutomaticSize = Enum.AutomaticSize.X
Watermark.Position = UDim2.fromOffset(14, 14)
Watermark.BackgroundColor3 = Color3.fromRGB(12, 12, 15)
Watermark.BorderSizePixel = 0
Watermark.ZIndex = 50
Watermark.Parent = ScreenGui
AddCorner(Watermark, 15)
AddStroke(Watermark, Theme.Border, 1)

local WatermarkScale = Instance.new("UIScale")
WatermarkScale.Scale = GetBaseScale()
WatermarkScale.Parent = Watermark

local WmContainer = Instance.new("Frame")
WmContainer.Size = UDim2.fromOffset(0, 30)
WmContainer.AutomaticSize = Enum.AutomaticSize.X
WmContainer.BackgroundTransparency = 1
WmContainer.ZIndex = 51
WmContainer.Parent = Watermark

local WmPad = Instance.new("UIPadding")
WmPad.PaddingLeft = UDim.new(0, 8)
WmPad.PaddingRight = UDim.new(0, 12)
WmPad.Parent = WmContainer

local WmLayout = Instance.new("UIListLayout")
WmLayout.FillDirection = Enum.FillDirection.Horizontal
WmLayout.VerticalAlignment = Enum.VerticalAlignment.Center
WmLayout.Padding = UDim.new(0, 8)
WmLayout.Parent = WmContainer

AddGradientLine(Watermark, UDim2.new(0.5, 0, 1, -1), 0.3, 28)

local WmBadge = Instance.new("Frame")
WmBadge.Size = UDim2.fromOffset(20, 20)
WmBadge.BackgroundColor3 = Color3.fromRGB(40, 17, 19)
WmBadge.BorderSizePixel = 0
WmBadge.ZIndex = 52
WmBadge.Parent = WmContainer
AddCorner(WmBadge, 10)

local WmLogo = Instance.new("TextLabel")
WmLogo.Size = UDim2.fromScale(1, 1)
WmLogo.BackgroundTransparency = 1
WmLogo.Text = "G"
WmLogo.FontFace = Fonts.Bold
WmLogo.TextSize = 12
WmLogo.TextColor3 = Theme.Accent
WmLogo.ZIndex = 53
WmLogo.Parent = WmBadge

local function AddWmSeparator()
	local sep = Instance.new("Frame")
	sep.Size = UDim2.fromOffset(1, 14)
	sep.BackgroundColor3 = Theme.Border
	sep.BorderSizePixel = 0
	sep.ZIndex = 52
	sep.Parent = WmContainer
end

local function AddWmSegment(iconId, iconColor, text)
	AddWmSeparator()
	local seg = Instance.new("Frame")
	seg.Size = UDim2.fromOffset(0, 20)
	seg.AutomaticSize = Enum.AutomaticSize.X
	seg.BackgroundTransparency = 1
	seg.ZIndex = 52
	seg.Parent = WmContainer

	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.VerticalAlignment = Enum.VerticalAlignment.Center
	lay.Padding = UDim.new(0, 5)
	lay.Parent = seg

	local ic = CreateIcon(seg, iconId, 12, iconColor)
	ic.ZIndex = 53

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromOffset(0, 20)
	lbl.AutomaticSize = Enum.AutomaticSize.X
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.FontFace = Fonts.Medium
	lbl.TextSize = 11
	lbl.TextColor3 = Theme.TextPrimary
	lbl.ZIndex = 53
	lbl.Parent = seg
end

local watermarkUsername = (LocalPlayer and LocalPlayer.Name) or "PLAYER"
AddWmSegment(Icons.Tag, Theme.Accent, "GID LUA")
AddWmSegment(Icons.Globe, Theme.Blue, watermarkUsername)
AddWmSegment(Icons.GitBranch, Theme.Accent, "BEST")
AddWmSegment(Icons.Monitor, Theme.TextPrimary, "External")

do
    local dragging, dragInput, dragStart, startPos
    local touchPress, touchMoved = false, false
    Watermark.Active = true
    Watermark.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = Watermark.Position
            touchPress = input.UserInputType == Enum.UserInputType.Touch
            touchMoved = false
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    local wasTap = touchPress and not touchMoved
                    dragging = false
                    touchPress = false
                    if IS_TOUCH_DEVICE and wasTap and ToggleMenu then
                        ToggleMenu()
                    end
                end
            end)
        end
    end)
    Watermark.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            if math.abs(delta.X) > 8 or math.abs(delta.Y) > 8 then touchMoved = true end
            if not IS_TOUCH_DEVICE or touchMoved then
                Watermark.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end
    end)
end

-- ==========================================
-- DROPDOWN POPUP
-- ==========================================
local DropdownPopup = Instance.new("Frame")
DropdownPopup.Size = UDim2.fromOffset(140, 0)
DropdownPopup.BackgroundColor3 = Theme.Card
DropdownPopup.BorderSizePixel = 0
DropdownPopup.ClipsDescendants = true
DropdownPopup.Visible = false
DropdownPopup.Active = true
DropdownPopup.ZIndex = 101
DropdownPopup.Parent = ScreenGui
AddCorner(DropdownPopup, 6)
AddStroke(DropdownPopup, Theme.Border, 1)

local DropdownListLayout = Instance.new("UIListLayout")
DropdownListLayout.Padding = UDim.new(0, 2)
DropdownListLayout.Parent = DropdownPopup

local DropdownPadding = Instance.new("UIPadding")
DropdownPadding.PaddingTop = UDim.new(0, 4)
DropdownPadding.PaddingBottom = UDim.new(0, 4)
DropdownPadding.PaddingLeft = UDim.new(0, 4)
DropdownPadding.PaddingRight = UDim.new(0, 4)
DropdownPadding.Parent = DropdownPopup

local activeDropdownClose = nil
local dropdownToken = 0

local function CloseDropdown()
	if DropdownPopup.Visible then
		dropdownToken += 1
		local token = dropdownToken
		Tween(DropdownPopup, TweenFast, { Size = UDim2.fromOffset(DropdownPopup.Size.X.Offset, 0) })
		task.delay(0.16, function()
			if dropdownToken == token then
				DropdownPopup.Visible = false
			end
		end)
	end
	if activeDropdownClose then
		activeDropdownClose()
		activeDropdownClose = nil
	end
end

-- ==========================================
-- COLOR PICKER POPUP
-- ==========================================
local PickerFrame = Instance.new("Frame")
PickerFrame.Size = UDim2.fromOffset(212, 0)
PickerFrame.BackgroundColor3 = Theme.Card
PickerFrame.BorderSizePixel = 0
PickerFrame.ClipsDescendants = true
PickerFrame.Visible = false
PickerFrame.Active = true
PickerFrame.ZIndex = 100
PickerFrame.Parent = ScreenGui
AddCorner(PickerFrame, 10)
AddStroke(PickerFrame, Theme.Border, 1)
AddGradientLine(PickerFrame, UDim2.new(0.5, 0, 0, 0), 0.12, 24)

local PickerScale = Instance.new("UIScale")
PickerScale.Scale = 0.88
PickerScale.Parent = PickerFrame

local SVBox = Instance.new("Frame")
SVBox.Size = UDim2.fromOffset(170, 134)
SVBox.Position = UDim2.fromOffset(10, 12)
SVBox.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
SVBox.BorderSizePixel = 0
SVBox.ClipsDescendants = true
SVBox.Active = true
SVBox.ZIndex = 101
SVBox.Parent = PickerFrame
AddCorner(SVBox, 6)

local SatLayer = Instance.new("Frame")
SatLayer.Size = UDim2.fromScale(1, 1)
SatLayer.BackgroundColor3 = Color3.new(1, 1, 1)
SatLayer.BorderSizePixel = 0
SatLayer.ZIndex = 102
SatLayer.Parent = SVBox
local SatGrad = Instance.new("UIGradient")
SatGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
SatGrad.Parent = SatLayer

local ValLayer = Instance.new("Frame")
ValLayer.Size = UDim2.fromScale(1, 1)
ValLayer.BackgroundColor3 = Color3.new(0, 0, 0)
ValLayer.BorderSizePixel = 0
ValLayer.ZIndex = 103
ValLayer.Parent = SVBox
local ValGrad = Instance.new("UIGradient")
ValGrad.Rotation = 90
ValGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
ValGrad.Parent = ValLayer

local SVCursorOuter = Instance.new("Frame")
SVCursorOuter.Size = UDim2.fromOffset(12, 12)
SVCursorOuter.AnchorPoint = Vector2.new(0.5, 0.5)
SVCursorOuter.Position = UDim2.fromScale(1, 0)
SVCursorOuter.BackgroundTransparency = 1
SVCursorOuter.ZIndex = 105
SVCursorOuter.Parent = SVBox
AddCorner(SVCursorOuter, 6)
AddStroke(SVCursorOuter, Color3.fromRGB(15, 15, 18), 2)

local SVCursorInner = Instance.new("Frame")
SVCursorInner.Size = UDim2.fromOffset(8, 8)
SVCursorInner.AnchorPoint = Vector2.new(0.5, 0.5)
SVCursorInner.Position = UDim2.fromScale(0.5, 0.5)
SVCursorInner.BackgroundTransparency = 1
SVCursorInner.ZIndex = 106
SVCursorInner.Parent = SVCursorOuter
AddCorner(SVCursorInner, 4)
AddStroke(SVCursorInner, Color3.new(1, 1, 1), 1.5)

local HueBar = Instance.new("Frame")
HueBar.Size = UDim2.fromOffset(14, 134)
HueBar.Position = UDim2.fromOffset(188, 12)
HueBar.BackgroundColor3 = Color3.new(1, 1, 1)
HueBar.BorderSizePixel = 0
HueBar.Active = true
HueBar.ZIndex = 101
HueBar.Parent = PickerFrame
AddCorner(HueBar, 5)

local HueGrad = Instance.new("UIGradient")
HueGrad.Rotation = 90
HueGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.000, Color3.fromRGB(255, 0, 0)),
	ColorSequenceKeypoint.new(0.167, Color3.fromRGB(255, 255, 0)),
	ColorSequenceKeypoint.new(0.333, Color3.fromRGB(0, 255, 0)),
	ColorSequenceKeypoint.new(0.500, Color3.fromRGB(0, 255, 255)),
	ColorSequenceKeypoint.new(0.667, Color3.fromRGB(0, 0, 255)),
	ColorSequenceKeypoint.new(0.833, Color3.fromRGB(255, 0, 255)),
	ColorSequenceKeypoint.new(1.000, Color3.fromRGB(255, 0, 0)),
})
HueGrad.Parent = HueBar

local HueCursor = Instance.new("Frame")
HueCursor.Size = UDim2.new(1, 4, 0, 5)
HueCursor.AnchorPoint = Vector2.new(0.5, 0.5)
HueCursor.Position = UDim2.new(0.5, 0, 0, 0)
HueCursor.BackgroundColor3 = Color3.new(1, 1, 1)
HueCursor.BorderSizePixel = 0
HueCursor.ZIndex = 104
HueCursor.Parent = HueBar
AddCorner(HueCursor, 2)
AddStroke(HueCursor, Color3.fromRGB(20, 20, 24), 1)

local PickerPreview = Instance.new("Frame")
PickerPreview.Size = UDim2.fromOffset(20, 20)
PickerPreview.Position = UDim2.fromOffset(10, 154)
PickerPreview.BackgroundColor3 = Theme.Accent
PickerPreview.BorderSizePixel = 0
PickerPreview.ZIndex = 101
PickerPreview.Parent = PickerFrame
AddCorner(PickerPreview, 10)

local HexLabel = Instance.new("TextLabel")
HexLabel.Size = UDim2.fromOffset(164, 20)
HexLabel.Position = UDim2.fromOffset(38, 154)
HexLabel.BackgroundColor3 = Theme.Element
HexLabel.Text = "#FF4E44"
HexLabel.FontFace = Fonts.Mono
HexLabel.TextSize = 11
HexLabel.TextColor3 = Theme.TextPrimary
HexLabel.ZIndex = 101
HexLabel.Parent = PickerFrame
AddCorner(HexLabel, 5)

local pickerState = {
	h = 0, s = 1, v = 1,
	curS = 1, curV = 1, curH = 0,
	draggingSV = false,
	draggingHue = false,
	token = 0,
	activeSwatch = nil,
	callback = nil,
}

local function FormatHex(c)
	return string.format("#%02X%02X%02X", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
end

local function ApplyPickerColor()
	local color = Color3.fromHSV(pickerState.h, pickerState.s, pickerState.v)
	SVBox.BackgroundColor3 = Color3.fromHSV(pickerState.h, 1, 1)
	PickerPreview.BackgroundColor3 = color
	HexLabel.Text = FormatHex(color)
	if pickerState.activeSwatch then
		pickerState.activeSwatch.BackgroundColor3 = color
	end
	if pickerState.callback then
		pickerState.callback(color)
	end
end

RunService.RenderStepped:Connect(function(dt)
	if not PickerFrame.Visible then return end
	local alpha = 1 - math.exp(-7 * dt)
	pickerState.curS = pickerState.curS + (pickerState.s - pickerState.curS) * alpha
	pickerState.curV = pickerState.curV + (pickerState.v - pickerState.curV) * alpha
	pickerState.curH = pickerState.curH + (pickerState.h - pickerState.curH) * alpha

	SVCursorOuter.Position = UDim2.fromScale(pickerState.curS, 1 - pickerState.curV)
	HueCursor.Position = UDim2.new(0.5, 0, pickerState.curH, 0)
end)

local function CloseAllPopups()
	if PickerFrame.Visible then
		pickerState.token += 1
		local token = pickerState.token
		Tween(PickerFrame, TweenFast, { Size = UDim2.fromOffset(212, 0) })
		Tween(PickerScale, TweenFast, { Scale = GetBaseScale() * 0.88 })
		task.delay(0.16, function()
			if pickerState.token == token then
				PickerFrame.Visible = false
				pickerState.activeSwatch = nil
			end
		end)
	end
	pickerState.draggingSV = false
	pickerState.draggingHue = false
	CloseDropdown()
end

-- Закрытие попапов только по НОВОМУ клику/тапу строго за пределами попапа
UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local pos = input.Position
	if PickerFrame.Visible and not IsPointInFrame(PickerFrame, pos) then
		if not (pickerState.activeSwatch and IsPointInFrame(pickerState.activeSwatch, pos)) then
			CloseAllPopups()
		end
	elseif DropdownPopup.Visible and not IsPointInFrame(DropdownPopup, pos) then
		CloseDropdown()
	end
end)

local function OpenColorPicker(swatchBtn, initialColor, onChanged)
	if PickerFrame.Visible and pickerState.activeSwatch == swatchBtn then
		CloseAllPopups()
		return
	end
	CloseDropdown()
	pickerState.token += 1

	local h, s, v = initialColor:ToHSV()
	pickerState.h, pickerState.s, pickerState.v = h, s, v
	pickerState.curH, pickerState.curS, pickerState.curV = h, s, v
	SVCursorOuter.Position = UDim2.fromScale(s, 1 - v)
	HueCursor.Position = UDim2.new(0.5, 0, h, 0)

	pickerState.activeSwatch = swatchBtn
	pickerState.callback = onChanged
	ApplyPickerColor()

	local scale = GetBaseScale()
	local absPos = swatchBtn.AbsolutePosition
	local absSize = swatchBtn.AbsoluteSize
	local viewSize = ScreenGui.AbsoluteSize
	local w, hPx = 212 * scale, 184 * scale
	local posX = math.clamp(absPos.X + absSize.X + 8, 8, math.max(8, viewSize.X - w - 8))
	local posY = math.clamp(absPos.Y - 20, 8, math.max(8, viewSize.Y - hPx - 8))
	PickerFrame.Position = UDim2.fromOffset(posX, posY)

	PickerFrame.Visible = true
	PickerFrame.Size = UDim2.fromOffset(212, 0)
	PickerScale.Scale = scale * 0.88
	Tween(PickerFrame, TweenSmooth, { Size = UDim2.fromOffset(212, 184) })
	Tween(PickerScale, TweenSmooth, { Scale = scale })
end

local function UpdateSVFromInput(pos)
	local relX = math.clamp((pos.X - SVBox.AbsolutePosition.X) / math.max(1, SVBox.AbsoluteSize.X), 0, 1)
	local relY = math.clamp((pos.Y - SVBox.AbsolutePosition.Y) / math.max(1, SVBox.AbsoluteSize.Y), 0, 1)
	pickerState.s = relX
	pickerState.v = 1 - relY
	ApplyPickerColor()
end

local function UpdateHueFromInput(pos)
	local relY = math.clamp((pos.Y - HueBar.AbsolutePosition.Y) / math.max(1, HueBar.AbsoluteSize.Y), 0, 1)
	pickerState.h = relY
	ApplyPickerColor()
end

SVBox.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		pickerState.draggingSV = true
		UpdateSVFromInput(input.Position)
	end
end)

HueBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		pickerState.draggingHue = true
		UpdateHueFromInput(input.Position)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		if pickerState.draggingSV then
			UpdateSVFromInput(input.Position)
		elseif pickerState.draggingHue then
			UpdateHueFromInput(input.Position)
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		pickerState.draggingSV = false
		pickerState.draggingHue = false
	end
end)

-- ==========================================
-- ОСНОВНОЕ ОКНО
-- ==========================================
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = IS_TOUCH_DEVICE and UDim2.new(1, -16, 1, -80) or UDim2.fromOffset(664, 424)
MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
MainFrame.Position = UDim2.fromScale(0.5, 0.5)
MainFrame.BackgroundColor3 = Theme.Background
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui
AddCorner(MainFrame, 10)
AddStroke(MainFrame, Theme.Border, 1)

local MainScale = Instance.new("UIScale")
MainScale.Parent = MainFrame
MainScale.Scale = GetBaseScale() * 0.94
Tween(MainScale, TweenSmooth, { Scale = GetBaseScale() })

ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	local s = GetBaseScale()
	WatermarkScale.Scale = s
	if IS_TOUCH_DEVICE then
		MainFrame.Size = UDim2.new(1, -16, 1, -80)
	end
	if MainFrame.Visible then
		MainScale.Scale = s
	end
end)

AddGradientLine(MainFrame, UDim2.new(0.5, 0, 0, 0), 0.12, 48)

local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 42)
TopBar.BackgroundColor3 = Theme.Header
TopBar.BorderSizePixel = 0
TopBar.Parent = MainFrame
AddCorner(TopBar, 10)

local TopBarCover = Instance.new("Frame")
TopBarCover.Size = UDim2.new(1, 0, 0, 10)
TopBarCover.Position = UDim2.new(0, 0, 1, -10)
TopBarCover.BackgroundColor3 = Theme.Header
TopBarCover.BorderSizePixel = 0
TopBarCover.Parent = TopBar

local TopDivider = Instance.new("Frame")
TopDivider.Size = UDim2.new(1, 0, 0, 1)
TopDivider.Position = UDim2.new(0, 0, 1, -1)
TopDivider.BackgroundColor3 = Theme.Border
TopDivider.BorderSizePixel = 0
TopDivider.Parent = TopBar

do
	local dragging, dragInput, dragStart, startPos
	TopBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			CloseAllPopups()
			dragging = true
			dragStart = input.Position
			startPos = MainFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	TopBar.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
end

local LogoLabel = Instance.new("TextLabel")
LogoLabel.Size = UDim2.fromOffset(22, 22)
LogoLabel.Position = UDim2.new(0, 14, 0.5, -11)
LogoLabel.BackgroundTransparency = 1
LogoLabel.Text = "G"
LogoLabel.FontFace = Fonts.Bold
LogoLabel.TextSize = 17
LogoLabel.TextColor3 = Theme.Accent
LogoLabel.Parent = TopBar
LogoLabel.Visible = not IS_TOUCH_DEVICE

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.fromOffset(132, 22)
TitleLabel.Position = UDim2.new(0, 38, 0.5, -11)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "GID Internal"
TitleLabel.FontFace = Fonts.Bold
TitleLabel.TextSize = 13
TitleLabel.TextColor3 = Theme.TextPrimary
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = TopBar
TitleLabel.Visible = not IS_TOUCH_DEVICE

local function SetCursorUnlocked(unlocked)
    pcall(function()
        if unlocked then
            input.unlock_cursor()
        else
            input.lock_cursor()
        end
    end)
end

Watermark.Visible = IS_TOUCH_DEVICE or UI_SETTINGS.watermarkVisible

local accentSaveToken = 0
local function applyAccentColor(newColor, persist)
    if typeof(newColor) ~= "Color3" then return end
    local oldAccent, oldSoft = Theme.Accent, Theme.AccentSoft
    Theme.Accent = newColor
    Theme.AccentSoft = newColor:Lerp(Color3.new(1, 1, 1), 0.28)
    for _, object in ipairs(ScreenGui:GetDescendants()) do
        if object:IsA("GuiObject") then
            pcall(function()
                if object.BackgroundColor3 == oldAccent then object.BackgroundColor3 = Theme.Accent end
            end)
        end
        if object:IsA("TextLabel") or object:IsA("TextButton") then
            if object.TextColor3 == oldAccent then object.TextColor3 = Theme.Accent end
        elseif object:IsA("ImageLabel") or object:IsA("ImageButton") then
            if object.ImageColor3 == oldAccent then object.ImageColor3 = Theme.Accent end
        elseif object:IsA("UIStroke") then
            if object.Color == oldAccent then object.Color = Theme.Accent end
        elseif object:IsA("UIGradient") then
            local oldPoints = object.Color.Keypoints
            local newPoints = {}
            local changed = false
            for i, point in ipairs(oldPoints) do
                local color = point.Value
                if color == oldAccent then color = Theme.Accent; changed = true
                elseif color == oldSoft then color = Theme.AccentSoft; changed = true end
                newPoints[i] = ColorSequenceKeypoint.new(point.Time, color)
            end
            if changed then object.Color = ColorSequence.new(newPoints) end
        end
    end
    UI_SETTINGS.accent = {
        r = math.floor(newColor.R * 255 + 0.5),
        g = math.floor(newColor.G * 255 + 0.5),
        b = math.floor(newColor.B * 255 + 0.5),
    }
    if persist then
        accentSaveToken = accentSaveToken + 1
        local token = accentSaveToken
        task.delay(0.45, function()
            if token == accentSaveToken and ScreenGui and ScreenGui.Parent then saveUISettings() end
        end)
    end
end

local SubTabBar = Instance.new("Frame")
SubTabBar.Size = IS_TOUCH_DEVICE and UDim2.new(1, -12, 1, 0) or UDim2.new(1, -200, 1, 0)
SubTabBar.Position = IS_TOUCH_DEVICE and UDim2.new(0, 6, 0, 0) or UDim2.new(0, 190, 0, 0)
SubTabBar.BackgroundTransparency = 1
SubTabBar.Parent = TopBar
SubTabBar.Visible = false
SubTabBar.ZIndex = 20

local SubTabDivider = Instance.new("Frame")
SubTabDivider.Size = UDim2.new(1, 0, 0, 1)
SubTabDivider.Position = UDim2.new(0, 0, 1, -1)
SubTabDivider.BackgroundColor3 = Theme.Border
SubTabDivider.BackgroundTransparency = 0.25
SubTabDivider.BorderSizePixel = 0
SubTabDivider.Parent = SubTabBar

-- ==========================================
-- НИЖНЯЯ ПАНЕЛЬ
-- ==========================================
local BottomBar = Instance.new("Frame")
BottomBar.Name = "BottomBar"
BottomBar.Size = UDim2.new(1, 0, 0, 42)
BottomBar.Position = UDim2.new(0, 0, 1, -42)
BottomBar.BackgroundColor3 = Theme.Header
BottomBar.BorderSizePixel = 0
BottomBar.Parent = MainFrame
AddCorner(BottomBar, 10)

local BottomBarCover = Instance.new("Frame")
BottomBarCover.Size = UDim2.new(1, 0, 0, 10)
BottomBarCover.BackgroundColor3 = Theme.Header
BottomBarCover.BorderSizePixel = 0
BottomBarCover.Parent = BottomBar

local BottomDivider = Instance.new("Frame")
BottomDivider.Size = UDim2.new(1, 0, 0, 1)
BottomDivider.BackgroundColor3 = Theme.Border
BottomDivider.BorderSizePixel = 0
BottomDivider.Parent = BottomBar

local BottomButtonsHolder = Instance.new("Frame")
BottomButtonsHolder.Size = UDim2.fromScale(1, 1)
BottomButtonsHolder.BackgroundTransparency = 1
BottomButtonsHolder.ZIndex = 2
BottomButtonsHolder.Parent = BottomBar

local BottomLayout = Instance.new("UIListLayout")
BottomLayout.FillDirection = Enum.FillDirection.Horizontal
BottomLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
BottomLayout.VerticalAlignment = Enum.VerticalAlignment.Center
BottomLayout.Padding = UDim.new(0, IS_TOUCH_DEVICE and 2 or 8)
BottomLayout.Parent = BottomButtonsHolder

local ContentHolder = Instance.new("Frame")
ContentHolder.Size = UDim2.new(1, -24, 1, -104)
ContentHolder.Position = UDim2.new(0, 12, 0, 52)
ContentHolder.BackgroundTransparency = 1
ContentHolder.ClipsDescendants = true
ContentHolder.Parent = MainFrame

-- ==========================================
-- КОНСТРУКТОРЫ UI-КОМПОНЕНТОВ
-- ==========================================
local function CreateTwoColumnPage(name)
	local page = Instance.new("Frame")
	page.Name = name
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.Visible = false
	page.Parent = ContentHolder

	local function makeColumn(posX)
		local scroll = Instance.new("ScrollingFrame")
        if IS_TOUCH_DEVICE then
            scroll.Size = UDim2.new(1, 0, 0.5, -5)
            scroll.Position = UDim2.new(0, 0, posX == 0 and 0 or 0.5, posX == 0 and 0 or 5)
        else
            scroll.Size = UDim2.new(0.5, -6, 1, 0)
            scroll.Position = UDim2.new(posX, posX == 0 and 0 or 6, 0, 0)
        end
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 2
		scroll.ScrollBarImageColor3 = Theme.Border
		scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.Parent = page

		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 10)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = scroll

		return scroll
	end

	return page, makeColumn(0), makeColumn(0.5)
end

local function CreateCard(parent, title, subtitle)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Theme.Card
	card.BorderSizePixel = 0
	card.Parent = parent
	AddCorner(card, 8)
	local cardStroke = AddStroke(card, Theme.Border, 1)

	card.MouseEnter:Connect(function()
		Tween(cardStroke, TweenFast, { Color = Color3.fromRGB(52, 52, 60) })
	end)
	card.MouseLeave:Connect(function()
		Tween(cardStroke, TweenFast, { Color = Theme.Border })
	end)

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = card

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = card

	if title then
		local header = Instance.new("TextLabel")
		header.Size = UDim2.new(1, 0, 0, 16)
		header.BackgroundTransparency = 1
		header.Text = title
		header.FontFace = Fonts.Bold
		header.TextSize = 13
		header.TextColor3 = Theme.TextPrimary
		header.TextXAlignment = Enum.TextXAlignment.Left
		header.Parent = card
	end

	if subtitle then
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, 0, 0, 14)
		sub.BackgroundTransparency = 1
		sub.Text = subtitle
		sub.FontFace = Fonts.Sub
		sub.TextSize = 11
		sub.TextColor3 = Theme.TextSecondary
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Parent = card
	end

	return card
end

local function AddToggle(card, text, defaultState, callback)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 24)
	row.BackgroundTransparency = 1
	row.Parent = card

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -48, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.FontFace = Fonts.Medium
	label.TextSize = 12
	label.TextColor3 = defaultState and Theme.TextPrimary or Theme.TextSecondary
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local switch = Instance.new("TextButton")
	switch.Size = UDim2.fromOffset(32, 16)
	switch.Position = UDim2.new(1, -32, 0.5, -8)
	switch.Text = ""
	switch.AutoButtonColor = false
	switch.BackgroundColor3 = defaultState and Theme.Accent or Theme.ToggleOff
	switch.Parent = row
	AddCorner(switch, 8)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(10, 10)
	knob.Position = defaultState and UDim2.new(1, -13, 0.5, -5) or UDim2.new(0, 3, 0.5, -5)
	knob.BackgroundColor3 = Color3.fromRGB(245, 245, 245)
	knob.BorderSizePixel = 0
	knob.Parent = switch
	AddCorner(knob, 5)

	local state = defaultState == true
	local function setValue(value, silent)
		state = value == true
		Tween(switch, TweenFast, { BackgroundColor3 = state and Theme.Accent or Theme.ToggleOff })
		Tween(knob, TweenSmooth, { Position = state and UDim2.new(1, -13, 0.5, -5) or UDim2.new(0, 3, 0.5, -5) })
		Tween(label, TweenFast, { TextColor3 = state and Theme.TextPrimary or Theme.TextSecondary })
		if callback and not silent then callback(state) end
	end
	switch.MouseButton1Click:Connect(function() setValue(not state, false) end)
	return {
		get = function() return state end,
		set = function(_, value, silent) setValue(value, silent) end,
	}
end

local function AddSlider(card, text, minVal, maxVal, defaultVal, suffix, callback, precision)
	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, 0, 0, 48)
	container.BackgroundTransparency = 1
	container.Parent = card

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -82, 0, 18)
	title.BackgroundTransparency = 1
	title.Text = text
	title.FontFace = Fonts.Medium
	title.TextSize = 12
	title.TextColor3 = Theme.TextPrimary
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextYAlignment = Enum.TextYAlignment.Center
	title.Parent = container

	local valueBox = Instance.new("Frame")
	valueBox.Name = "ValueBox"
	valueBox.Size = UDim2.fromOffset(70, 21)
	valueBox.Position = UDim2.new(1, -70, 0, -1)
	valueBox.BackgroundColor3 = Theme.Element
	valueBox.BorderSizePixel = 0
	valueBox.Parent = container
	AddCorner(valueBox, 6)
	local valueStroke = AddStroke(valueBox, Theme.Border, 1, 0.08)

	local valInput = Instance.new("TextBox")
	valInput.Name = "ValueInput"
	valInput.Size = UDim2.fromScale(1, 1)
	valInput.BackgroundTransparency = 1
	valInput.ClearTextOnFocus = false
	valInput.Text = ""
	valInput.PlaceholderText = "0"
	valInput.FontFace = Fonts.Mono
	valInput.TextSize = 10
	valInput.TextColor3 = Theme.TextPrimary
	valInput.PlaceholderColor3 = Theme.TextSecondary
	valInput.TextXAlignment = Enum.TextXAlignment.Center
	valInput.TextYAlignment = Enum.TextYAlignment.Center
	valInput.TextTruncate = Enum.TextTruncate.AtEnd
	valInput.MultiLine = false
	valInput.Parent = valueBox

	local hitbox = Instance.new("Frame")
	hitbox.Name = "SliderHitbox"
	hitbox.Size = UDim2.new(1, 0, 0, 24)
	hitbox.Position = UDim2.new(0, 0, 0, 22)
	hitbox.BackgroundTransparency = 1
	hitbox.Active = true
	hitbox.Parent = container

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Size = UDim2.new(1, -12, 0, 4)
	track.Position = UDim2.new(0, 6, 0.5, -2)
	track.BackgroundColor3 = Color3.fromRGB(43, 46, 52)
	track.BorderSizePixel = 0
	track.Parent = hitbox
	AddCorner(track, 3)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = Theme.Accent
	fill.BorderSizePixel = 0
	fill.Parent = track
	AddCorner(fill, 3)

	local fillGradient = Instance.new("UIGradient")
	fillGradient.Color = ColorSequence.new(Theme.Accent, Theme.AccentSoft)
	fillGradient.Parent = fill

	local thumb = Instance.new("Frame")
	thumb.Name = "Thumb"
	thumb.Size = UDim2.fromOffset(12, 12)
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.Position = UDim2.new(0, 0, 0.5, 0)
	thumb.BackgroundColor3 = Color3.fromRGB(239, 243, 247)
	thumb.BorderSizePixel = 0
	thumb.ZIndex = 3
	thumb.Parent = track
	AddCorner(thumb, 8)
	local thumbStroke = AddStroke(thumb, Theme.Accent, 1.5, 0)
	thumbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local value = tonumber(defaultVal) or minVal
	local decimals = math.clamp(tonumber(precision) or 0, 0, 2)
	local suffixText = suffix or ""
	local parentScroll = card.Parent and card.Parent:IsA("ScrollingFrame") and card.Parent or nil
	local dragging = false
	local editing = false

	local function formatValue(v)
		if decimals <= 0 then return tostring(math.floor(v + 0.5)) end
		return string.format("%." .. tostring(decimals) .. "f", v)
	end

	local function refreshText()
		if not editing then
			valInput.Text = formatValue(value) .. suffixText
		end
	end

	local function setValue(v, silent)
		v = math.clamp(tonumber(v) or minVal, minVal, maxVal)
		if decimals <= 0 then
			v = math.floor(v + 0.5)
		else
			local mult = 10 ^ decimals
			v = math.floor(v * mult + 0.5) / mult
		end
		value = v
		local rel = (maxVal == minVal) and 0 or math.clamp((value - minVal) / (maxVal - minVal), 0, 1)
		fill.Size = UDim2.new(rel, 0, 1, 0)
		thumb.Position = UDim2.new(rel, 0, 0.5, 0)
		refreshText()
		if callback and not silent then callback(value) end
	end

	local function update(inputX)
		local width = math.max(1, track.AbsoluteSize.X)
		local rel = math.clamp((inputX - track.AbsolutePosition.X) / width, 0, 1)
		setValue(minVal + (maxVal - minVal) * rel, false)
	end

	valInput.Focused:Connect(function()
		editing = true
		valInput.Text = formatValue(value)
		Tween(valueBox, TweenFast, { BackgroundColor3 = Theme.ElementHover })
		Tween(valueStroke, TweenFast, { Color = Theme.Accent, Transparency = 0 })
		valInput.CursorPosition = #valInput.Text + 1
	end)

	valInput.FocusLost:Connect(function()
		local typed = tostring(valInput.Text or ""):gsub("%s+", ""):gsub(",", ".")
		local parsed = tonumber(typed)
		editing = false
		if parsed then
			setValue(parsed, false)
		else
			setValue(value, true)
		end
		Tween(valueBox, TweenFast, { BackgroundColor3 = Theme.Element })
		Tween(valueStroke, TweenFast, { Color = Theme.Border, Transparency = 0.08 })
	end)

	hitbox.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			if parentScroll then parentScroll.ScrollingEnabled = false end
			Tween(thumb, TweenFast, { Size = UDim2.fromOffset(15, 15) })
			update(input.Position.X)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			update(input.Position.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			if parentScroll then parentScroll.ScrollingEnabled = true end
			Tween(thumb, TweenFast, { Size = UDim2.fromOffset(12, 12) })
		end
	end)

	setValue(value, true)
	return {
		get = function() return value end,
		set = function(_, v, silent) setValue(v, silent) end,
	}
end

local function AddDropdown(card, text, options, defaultOption, callback)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 28)
	row.BackgroundTransparency = 1
	row.Parent = card

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.43, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.FontFace = Fonts.Medium
	label.TextSize = 12
	label.TextColor3 = Theme.TextSecondary
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local current = defaultOption or options[1]
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.57, 0, 1, 0)
	btn.Position = UDim2.new(0.43, 0, 0, 0)
	btn.BackgroundColor3 = Theme.Element
	btn.Text = "  " .. tostring(current)
	btn.FontFace = Fonts.Medium
	btn.TextSize = 12
	btn.TextColor3 = Theme.TextPrimary
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.AutoButtonColor = false
	btn.Parent = row
	AddCorner(btn, 5)
	AddStroke(btn, Theme.Border, 1)

	local arrow = CreateIcon(btn, Icons.ChevronDown, 12, Theme.TextSecondary)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.new(1, -12, 0.5, 0)

	local function setValue(value, silent)
		local found = false
		for _, option in ipairs(options) do
			if option == value then found = true; break end
		end
		if not found then return end
		current = value
		btn.Text = "  " .. tostring(current)
		if callback and not silent then callback(current) end
	end

	btn.MouseEnter:Connect(function()
		Tween(btn, TweenFast, { BackgroundColor3 = Theme.ElementHover })
	end)
	btn.MouseLeave:Connect(function()
		Tween(btn, TweenFast, { BackgroundColor3 = Theme.Element })
	end)

	btn.MouseButton1Click:Connect(function()
		if DropdownPopup.Visible and activeDropdownClose then
			CloseAllPopups()
			return
		end
		CloseAllPopups()
		dropdownToken += 1
		for _, child in ipairs(DropdownPopup:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
		for _, opt in ipairs(options) do
			local item = Instance.new("TextButton")
			item.Size = UDim2.new(1, 0, 0, 25)
			item.BackgroundColor3 = (opt == current) and Theme.ElementHover or Theme.Card
			item.Text = "  " .. tostring(opt)
			item.FontFace = Fonts.Medium
			item.TextSize = 12
			item.TextColor3 = (opt == current) and Theme.Accent or Theme.TextPrimary
			item.TextXAlignment = Enum.TextXAlignment.Left
			item.AutoButtonColor = false
			item.ZIndex = 102
			item.Parent = DropdownPopup
			AddCorner(item, 4)
			item.MouseButton1Click:Connect(function()
				setValue(opt, false)
				CloseDropdown()
			end)
		end

		local absPos, absSize, viewSize = btn.AbsolutePosition, btn.AbsoluteSize, ScreenGui.AbsoluteSize
		local targetH = #options * 27 + 8
		local posY = math.clamp(absPos.Y + absSize.Y + 4, 8, math.max(8, viewSize.Y - targetH - 8))
		DropdownPopup.Position = UDim2.fromOffset(absPos.X, posY)
		DropdownPopup.Size = UDim2.fromOffset(absSize.X, 0)
		DropdownPopup.Visible = true
		Tween(arrow, TweenFast, { Rotation = 180 })
		Tween(DropdownPopup, TweenSmooth, { Size = UDim2.fromOffset(absSize.X, targetH) })
		activeDropdownClose = function() Tween(arrow, TweenFast, { Rotation = 0 }) end
	end)

	return {
		get = function() return current end,
		set = function(_, value, silent) setValue(value, silent) end,
	}
end

local function AddColorRow(card, text, colors, callback)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 22)
	row.BackgroundTransparency = 1
	row.Parent = card

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.5, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.FontFace = Fonts.Medium
	label.TextSize = 12
	label.TextColor3 = Theme.TextSecondary
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(0.5, 0, 1, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 0)
	holder.BackgroundTransparency = 1
	holder.Parent = row

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.Parent = holder

	for i, c in ipairs(colors) do
		local currentColor = c
		local swatch = Instance.new("TextButton")
		swatch.Size = UDim2.fromOffset(16, 16)
		swatch.BackgroundColor3 = currentColor
		swatch.Text = ""
		swatch.AutoButtonColor = false
		swatch.Parent = holder
		AddCorner(swatch, 8)

		swatch.MouseEnter:Connect(function()
			Tween(swatch, TweenFast, { Size = UDim2.fromOffset(18, 18) })
		end)
		swatch.MouseLeave:Connect(function()
			Tween(swatch, TweenFast, { Size = UDim2.fromOffset(16, 16) })
		end)

		swatch.MouseButton1Click:Connect(function()
			OpenColorPicker(swatch, currentColor, function(newColor)
				currentColor = newColor
				if callback then callback(newColor, i) end
			end)
		end)
	end
end


local function AddTextbox(card, text, placeholder, defaultValue)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 38)
	row.BackgroundTransparency = 1
	row.Parent = card
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.38, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.FontFace = Fonts.Medium
	label.TextSize = 12
	label.TextColor3 = Theme.TextSecondary
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row
	local box = Instance.new("TextBox")
	box.Size = UDim2.new(0.62, 0, 0, 28)
	box.Position = UDim2.new(0.38, 0, 0.5, -14)
	box.BackgroundColor3 = Theme.Element
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.Text = tostring(defaultValue or "")
	box.PlaceholderText = tostring(placeholder or "")
	box.PlaceholderColor3 = Theme.TextSecondary
	box.TextColor3 = Theme.TextPrimary
	box.FontFace = Fonts.Mono
	box.TextSize = 11
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Parent = row
	AddCorner(box, 5)
	AddStroke(box, Theme.Border, 1)
	local value = box.Text
	box.FocusLost:Connect(function() value = box.Text end)
	return {
		get = function() value = box.Text; return box.Text end,
		set = function(_, v, silent) value = tostring(v or ""); box.Text = value end,
	}
end

local function AddKeybind(card, text, defaultMode, defaultKey)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 28)
	row.BackgroundTransparency = 1
	row.Parent = card
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -146, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.FontFace = Fonts.Medium
	label.TextSize = 12
	label.TextColor3 = Theme.TextPrimary
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local keyButton = Instance.new("TextButton")
	keyButton.Size = UDim2.fromOffset(62, 24)
	keyButton.Position = UDim2.new(1, -136, 0.5, -12)
	keyButton.BackgroundColor3 = Theme.Element
	keyButton.TextColor3 = Theme.TextPrimary
	keyButton.FontFace = Fonts.Mono
	keyButton.TextSize = 11
	keyButton.AutoButtonColor = false
	keyButton.Parent = row
	AddCorner(keyButton, 5)
	AddStroke(keyButton, Theme.Border, 1)

	local modeButton = Instance.new("TextButton")
	modeButton.Size = UDim2.fromOffset(66, 24)
	modeButton.Position = UDim2.new(1, -68, 0.5, -12)
	modeButton.BackgroundColor3 = Theme.Element
	modeButton.TextColor3 = Theme.AccentSoft
	modeButton.FontFace = Fonts.Medium
	modeButton.TextSize = 10
	modeButton.AutoButtonColor = false
	modeButton.Parent = row
	AddCorner(modeButton, 5)
	AddStroke(modeButton, Theme.Border, 1)

	local keyName = tostring(defaultKey or "")
	local mode = tostring(defaultMode or "Hold")
	local capturing = false
	local captureConnection

	local function draw()
		keyButton.Text = capturing and "PRESS..." or (keyName ~= "" and keyName:upper() or "NONE")
		modeButton.Text = string.upper(mode)
	end
	local function setValue(v)
		if type(v) == "string" then
			keyName = v
		elseif type(v) == "table" then
			if type(v.key) == "string" then keyName = v.key end
			if type(v.mode) == "string" then mode = v.mode end
		end
		if mode ~= "Hold" and mode ~= "Toggle" and mode ~= "Always" then mode = "Hold" end
		draw()
	end

	keyButton.MouseButton1Click:Connect(function()
		capturing = true
		draw()
		if captureConnection then captureConnection:Disconnect() end
		captureConnection = UserInputService.InputBegan:Connect(function(input)
			if not capturing or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			local newKey = input.KeyCode and input.KeyCode.Name
			if not newKey or newKey == "Unknown" then return end
			keyName = newKey
			capturing = false
			if captureConnection then captureConnection:Disconnect(); captureConnection = nil end
			draw()
		end)
	end)
	modeButton.MouseButton1Click:Connect(function()
		local modes = { "Hold", "Toggle", "Always" }
		local currentIndex = table.find(modes, mode) or 1
		mode = modes[(currentIndex % #modes) + 1]
		draw()
	end)
	draw()
	return {
		get = function() return { key = keyName, mode = mode } end,
		set = function(_, v, silent) setValue(v) end,
	}
end

local function AddButton(card, text, callback)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 30)
	button.BackgroundColor3 = Theme.Element
	button.Text = text
	button.TextColor3 = Theme.TextPrimary
	button.FontFace = Fonts.Bold
	button.TextSize = 11
	button.AutoButtonColor = false
	button.Parent = card
	AddCorner(button, 6)
	AddStroke(button, Theme.Border, 1)
	button.MouseEnter:Connect(function() Tween(button, TweenFast, { BackgroundColor3 = Theme.ElementHover }) end)
	button.MouseLeave:Connect(function() Tween(button, TweenFast, { BackgroundColor3 = Theme.Element }) end)
	button.MouseButton1Click:Connect(function()
		if callback then
			local ok, err = pcall(callback)
			if not ok then warn("[GID UI] " .. tostring(err)) end
		end
	end)
	return button
end

local function AddLabel(card, text)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 24)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextWrapped = true
	label.FontFace = Fonts.Sub
	label.TextSize = 10
	label.TextColor3 = Theme.TextSecondary
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = card
	return label
end


local allPages = {}
local menuTabs = {}
local currentMenuPage = nil
local menu = {}

local SUBTAB_MAP = {
    Aimbot = {
        ["Ragebot"] = "Aimbot",
        ["Weapon configs"] = "Weapons",
        ["Overrides"] = "Overrides",
        ["Auto Stop"] = "Auto Stop",
        ["Exploits"] = "Exploits",
    },
    AntiAim = {
        ["Angles"] = "General",
        ["Desync engine"] = "General",
        ["Desync limit per state"] = "Limits",
        ["Fake lag"] = "Fake Lag",
        ["Defensive / Extra"] = "Defensive",
        ["Inverter / Utility Keys"] = "Keys",
    },
    Resolver = {
        ["Resolver"] = "General",
        ["Resolver Exploit"] = "Exploit",
    },
    Misc = {
        ["Clantag / Chat"] = "Chat",
        ["Sounds"] = "Sounds",
    },
    Configs = {
        ["Local Configs"] = "Local",
        ["Cloud Configs"] = "Cloud",
    },
    Settings = {
        ["Interface"] = "Interface",
        ["Diagnostics"] = "Diagnostics",
    },
}

local function SetSubPage(entry, key)
    if not entry or not entry.pages[key] then return end
    for pageKey, record in pairs(entry.pages) do
        record.page.Visible = pageKey == key
        if pageKey == key then
            record.page.Position = UDim2.fromOffset(7, 0)
            Tween(record.page, TweenSmooth, { Position = UDim2.fromOffset(0, 0) })
        end
    end
    for subKey, item in pairs(entry.subButtons) do
        local active = subKey == key
        Tween(item.button, TweenSmooth, {
            Size = UDim2.fromOffset(active and item.activeWidth or 28, 26),
            BackgroundTransparency = active and 0 or 1,
        })
        Tween(item.icon, TweenFast, { ImageColor3 = active and Theme.Accent or Theme.TextSecondary })
        Tween(item.label, TweenFast, { TextTransparency = active and 0 or 1 })
        Tween(item.accent, TweenFast, { BackgroundTransparency = active and 0.1 or 1 })
    end
    entry.currentSub = key
end

local function SetMenuPage(name)
    local entry = allPages[name]
    if not entry then return end
    for pageName, pageEntry in pairs(allPages) do
        pageEntry.subHolder.Visible = pageName == name
        for subKey, record in pairs(pageEntry.pages) do
            record.page.Visible = pageName == name and subKey == pageEntry.currentSub
        end
    end
    for _, tabEntry in ipairs(menuTabs) do
        local active = tabEntry.name == name
        Tween(tabEntry.button, TweenSmooth, { BackgroundTransparency = active and 0 or 1 })
        Tween(tabEntry.icon, TweenFast, { ImageColor3 = active and Theme.Accent or Theme.TextSecondary })
        Tween(tabEntry.label, TweenFast, { TextColor3 = active and Theme.TextPrimary or Theme.TextSecondary })
        Tween(tabEntry.accent, TweenFast, { BackgroundTransparency = active and 0.08 or 1 })
    end
    currentMenuPage = name
    SubTabBar.Visible = entry.currentSub ~= nil
    if entry.currentSub then SetSubPage(entry, entry.currentSub) end
end

local TabIcons = {
    Aimbot = Icons.Crosshair,
    AntiAim = Icons.Eye,
    Resolver = Icons.Settings,
    Misc = Icons.Briefcase,
    Configs = Icons.File,
    Settings = Icons.Settings,
    Sub = {
        Aimbot = Icons.Crosshair,
        Weapons = Icons.Briefcase,
        Overrides = Icons.Tag,
        Boost = Icons.Scissors,
        ["Auto Stop"] = Icons.Mountain,
        Exploits = Icons.GitBranch,
        General = Icons.User,
        Limits = Icons.Mountain,
        ["Fake Lag"] = Icons.GitBranch,
        Defensive = Icons.Eye,
        Keys = Icons.Settings,
        Exploit = Icons.GitBranch,
        Chat = Icons.Tag,
        Sounds = Icons.Monitor,
        Local = Icons.File,
        Cloud = Icons.Globe,
        Interface = Icons.Monitor,
        Diagnostics = Icons.Settings,
    },
}

function menu.new_tab(title, icon)
    local cleanName = tostring(title):match("|%s*(.+)$") or tostring(title)
    local displayName = cleanName == "AntiAim" and "Anti-Aim" or cleanName
    local subHolder = Instance.new("Frame")
    subHolder.Name = cleanName .. "Subtabs"
    subHolder.Size = UDim2.fromScale(1, 1)
    subHolder.BackgroundTransparency = 1
    subHolder.ZIndex = 21
    subHolder.Visible = false
    subHolder.Parent = SubTabBar
    local subLayout = Instance.new("UIListLayout")
    subLayout.FillDirection = Enum.FillDirection.Horizontal
    subLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    subLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    subLayout.Padding = UDim.new(0, 4)
    subLayout.Parent = subHolder

    local entry = {
        name = cleanName,
        pages = {},
        subButtons = {},
        currentSub = nil,
        subHolder = subHolder,
    }
    allPages[cleanName] = entry

    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(IS_TOUCH_DEVICE and 54 or 92, 30)
    button.BackgroundColor3 = Theme.Element
    button.BackgroundTransparency = 1
    button.Text = ""
    button.AutoButtonColor = false
    button.Parent = BottomButtonsHolder
    AddCorner(button, 7)

    local iconImage = CreateIcon(button, TabIcons[cleanName] or icon or Icons.Settings, IS_TOUCH_DEVICE and 12 or 14, Theme.TextSecondary)
    iconImage.Position = UDim2.new(0, IS_TOUCH_DEVICE and 5 or 10, 0.5, -7)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, IS_TOUCH_DEVICE and -20 or -26, 1, 0)
    label.Position = UDim2.fromOffset(IS_TOUCH_DEVICE and 20 or 26, 0)
    label.BackgroundTransparency = 1
    local mobileTabNames = { Aimbot = "AIM", AntiAim = "AA", Resolver = "RES", Misc = "MISC", Configs = "CFG", Settings = "SET" }
    label.Text = IS_TOUCH_DEVICE and (mobileTabNames[cleanName] or displayName) or displayName
    label.FontFace = Fonts.Bold
    label.TextSize = IS_TOUCH_DEVICE and 8 or 11
    label.TextColor3 = Theme.TextSecondary
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = button

    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(0, 34, 0, 1)
    accent.Position = UDim2.new(0.5, 0, 1, -1)
    accent.AnchorPoint = Vector2.new(0.5, 0)
    accent.BackgroundColor3 = Color3.new(1, 1, 1)
    accent.BackgroundTransparency = 1
    accent.BorderSizePixel = 0
    accent.Parent = button
    ApplyFadeGradient(accent)

    local tabEntry = { name = cleanName, button = button, icon = iconImage, label = label, accent = accent }
    table.insert(menuTabs, tabEntry)
    button.MouseButton1Click:Connect(function() SetMenuPage(cleanName) end)

    return {
        _entry = entry,
        new_section = function(_, sectionTitle, side)
            local category = (SUBTAB_MAP[cleanName] and SUBTAB_MAP[cleanName][sectionTitle]) or "General"
            local record = entry.pages[category]
            if not record then
                local page, left, right = CreateTwoColumnPage(cleanName .. "_" .. category)
                left.Visible = false
                right.Visible = false
                record = { page = page, left = left, right = right, sides = {} }
                entry.pages[category] = record

                local subButton = Instance.new("TextButton")
                subButton.Name = category .. "Button"
                subButton.Size = UDim2.fromOffset(IS_TOUCH_DEVICE and 24 or 28, 26)
                subButton.BackgroundColor3 = Theme.Element
                subButton.BackgroundTransparency = 1
                subButton.ZIndex = 22
                subButton.ClipsDescendants = true
                subButton.Text = ""
                subButton.AutoButtonColor = false
                subButton.Parent = subHolder
                AddCorner(subButton, 6)

                local subIcon = CreateIcon(subButton, TabIcons.Sub[category] or Icons.Settings, 13, Theme.TextSecondary)
                subIcon.ZIndex = 23
                subIcon.Position = UDim2.new(0, 7.5, 0.5, -6.5)

                local subLabel = Instance.new("TextLabel")
                subLabel.Size = UDim2.new(0, IS_TOUCH_DEVICE and 58 or 74, 1, 0)
                subLabel.Position = UDim2.fromOffset(25, 0)
                subLabel.BackgroundTransparency = 1
                subLabel.Text = string.upper(category)
                subLabel.FontFace = Fonts.Bold
                subLabel.TextSize = 10
                subLabel.TextColor3 = Theme.TextPrimary
                subLabel.ZIndex = 23
                subLabel.TextTransparency = 1
                subLabel.TextXAlignment = Enum.TextXAlignment.Left
                subLabel.Parent = subButton

                local subAccent = Instance.new("Frame")
                subAccent.Size = UDim2.new(1, -12, 0, 1)
                subAccent.Position = UDim2.new(0.5, 0, 1, -1)
                subAccent.AnchorPoint = Vector2.new(0.5, 0)
                subAccent.BackgroundColor3 = Color3.new(1, 1, 1)
                subAccent.BackgroundTransparency = 1
                subAccent.ZIndex = 23
                subAccent.BorderSizePixel = 0
                subAccent.Parent = subButton
                ApplyFadeGradient(subAccent)

                entry.subButtons[category] = {
                    button = subButton,
                    icon = subIcon,
                    label = subLabel,
                    accent = subAccent,
                    activeWidth = IS_TOUCH_DEVICE and math.clamp(28 + math.ceil(#category * 4.8), 46, 68)
                        or math.clamp(34 + math.ceil(#category * 6.2), 58, 88),
                }
                subButton.MouseButton1Click:Connect(function()
                    SetSubPage(entry, category)
                end)

                if not entry.currentSub then entry.currentSub = category end
            end

            local useRight = side == "Right"
            if useRight then record.sides.Right = true else record.sides.Left = true end
            if record.sides.Left and record.sides.Right then
                record.left.Visible = true
                record.right.Visible = true
                if IS_TOUCH_DEVICE then
                    record.left.Position = UDim2.new(0, 0, 0, 0)
                    record.left.Size = UDim2.new(1, 0, 0.5, -5)
                    record.right.Position = UDim2.new(0, 0, 0.5, 5)
                    record.right.Size = UDim2.new(1, 0, 0.5, -5)
                else
                    record.left.Position = UDim2.new(0, 0, 0, 0)
                    record.left.Size = UDim2.new(0.5, -6, 1, 0)
                    record.right.Position = UDim2.new(0.5, 6, 0, 0)
                    record.right.Size = UDim2.new(0.5, -6, 1, 0)
                end
            elseif record.sides.Right then
                record.left.Visible = false
                record.right.Visible = true
                record.right.Position = UDim2.new(0, 0, 0, 0)
                record.right.Size = UDim2.fromScale(1, 1)
            else
                record.right.Visible = false
                record.left.Visible = true
                record.left.Position = UDim2.new(0, 0, 0, 0)
                record.left.Size = UDim2.fromScale(1, 1)
            end

            local parent = useRight and record.right or record.left
            local card = CreateCard(parent, sectionTitle, nil)
            if entry.currentSub == category then
                SetSubPage(entry, category)
            end
            if not currentMenuPage then SetMenuPage(cleanName) end

            return {
                new_toggle = function(_, text, defaultValue, callback)
                    return AddToggle(card, text, defaultValue, callback)
                end,
                new_slider = function(_, text, minValue, maxValue, defaultValue, precision, suffix, callback)
                    return AddSlider(card, text, minValue, maxValue, defaultValue, suffix, callback, precision)
                end,
                new_combobox = function(_, text, options, defaultValue, callback)
                    return AddDropdown(card, text, options, defaultValue, callback)
                end,
                new_textbox = function(_, text, placeholder, defaultValue)
                    return AddTextbox(card, text, placeholder, defaultValue)
                end,
                new_keybind = function(_, text, mode, defaultKey)
                    return AddKeybind(card, text, mode, defaultKey)
                end,
                new_button = function(_, text, callback)
                    return AddButton(card, text, callback)
                end,
                new_label = function(_, text)
                    return AddLabel(card, text)
                end,
                new_color = function(_, text, defaultColor, callback)
                    return AddColorRow(card, text, { defaultColor or Theme.Accent }, function(color)
                        if callback then callback(color) end
                    end)
                end,
            }
        end,
    }
end

local menuOpen = MainFrame.Visible
local menuTransitionToken = 0
local function SetCursorState(unlocked)
    pcall(function()
        if unlocked then input.unlock_cursor() else input.lock_cursor() end
    end)
end

ToggleMenu = function(forceOpen)
    local nextOpen = (forceOpen == nil) and not menuOpen or forceOpen == true
    if nextOpen == menuOpen then return end
    menuOpen = nextOpen
    menuTransitionToken = menuTransitionToken + 1
    local token = menuTransitionToken
    CloseAllPopups()

    if menuOpen then
        MainFrame.Visible = true
        SetCursorState(true)
        MainScale.Scale = GetBaseScale() * 0.92
        Tween(MainScale, TweenSmooth, { Scale = GetBaseScale() })
    else
        SetCursorState(false)
        Tween(MainScale, TweenFast, { Scale = GetBaseScale() * 0.92 })
        task.delay(UI_SETTINGS.animations and 0.16 or 0, function()
            if token == menuTransitionToken and not menuOpen then
                MainFrame.Visible = false
            end
        end)
    end
end

if menuOpen then SetCursorState(true) end

UserInputService.InputBegan:Connect(function(inputObject, gameProcessed)
    if not gameProcessed and not UserInputService:GetFocusedTextBox() and inputObject.KeyCode == Enum.KeyCode.RightShift then
        ToggleMenu()
    end
end)

GIDUI.menu = menu
GIDUI.ScreenGui = ScreenGui
GIDUI.MainFrame = MainFrame
GIDUI.ToggleMenu = ToggleMenu
GIDUI.SetCursorState = SetCursorState
GIDUI.UI_SETTINGS = UI_SETTINGS
GIDUI.SetAnimations = function(value)
    UI_SETTINGS.animations = value == true
    saveUISettings()
end
GIDUI.SetAnimationSpeed = function(value)
    UI_SETTINGS.speed = math.clamp(tonumber(value) or 100, 40, 200)
    saveUISettings()
end
GIDUI.SetScale = function(value)
    UI_SETTINGS.scale = math.clamp(tonumber(value) or 100, 60, 110)
    local scale = GetBaseScale()
    WatermarkScale.Scale = scale
    MainScale.Scale = scale
    saveUISettings()
end
GIDUI.SetWatermarkVisible = function(value)
    if not IS_DESKTOP then return end
    UI_SETTINGS.watermarkVisible = value == true
    Watermark.Visible = UI_SETTINGS.watermarkVisible
    saveUISettings()
end
GIDUI.SetAccent = function(color)
    if not IS_DESKTOP then return end
    applyAccentColor(color, true)
end
GIDUI.IsDesktop = IS_DESKTOP
GIDUI.Theme = Theme
end

local function getPingMs()
    local lp = Players.LocalPlayer
    if lp and type(lp.GetNetworkPing) == "function" then
        local ok, p = pcall(lp.GetNetworkPing, lp)
        if ok and type(p) == "number" and p >= 0 then
            return clamp(round(p * 1000), 1, 2000)
        end
    end
    local lat = tonumber(try("lat", client.latency))
    if lat and lat > 0 then return clamp(round(lat * 1000), 1, 2000) end
    return 75
end

local U, KB, KBMETA, cfg, C = {}, {}, {}, {}, {}
local bindRuntime = {}
local B = {}
local BIND_EVENTS = {}

local KEY_ALIASES = {
    ["CONTROL"] = "LeftControl",
    ["CTRL"] = "LeftControl",
    ["LCTRL"] = "LeftControl",
    ["RCTRL"] = "RightControl",
    ["SHIFT"] = "LeftShift",
    ["LSHIFT"] = "LeftShift",
    ["RSHIFT"] = "RightShift",
    ["ALT"] = "LeftAlt",
    ["SPACEBAR"] = "Space",
    ["ESC"] = "Escape",
    ["RETURN"] = "Return",
    ["ENTER"] = "Return",
}

local function add(key, h)
    U[key] = h
    cfg[key] = h
    return h
end

local function addKb(key, h, mode, defaultKey)
    U[key] = h
    KB[key] = true
    KBMETA[key] = { mode = mode or "Hold", defaultKey = defaultKey or "" }
    cfg[key] = h
    bindRuntime[key] = {
        prevRaw = false,
        prevActive = false,
        toggled = false,
        lastKey = defaultKey or "",
        mode = mode or "Hold",
    }
    return h
end

local function normalizeKeyName(name)
    if type(name) ~= "string" then return nil end
    local s = name:gsub("^Enum%.KeyCode%.", ""):gsub("^KeyCode%.", "")
    s = s:gsub("[%[%]]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" then return nil end
    local upper = string.upper(s)
    if upper == "UNKNOWN" or upper == "NONE" or upper == "NIL" then return nil end
    if KEY_ALIASES[upper] then return KEY_ALIASES[upper] end
    if #s == 1 then return string.upper(s) end
    return s
end

local KEYC, NORMC = {}, {}
local UIS_CACHE
local function normKey(name)
    if type(name) ~= "string" then return nil end
    local n = NORMC[name]
    if n == nil then n = normalizeKeyName(name) or false; NORMC[name] = n end
    return n or nil
end
local function uisDown(code) return UIS_CACHE:IsKeyDown(code) end
local function keyCodeOf(name) return Enum.KeyCode[name] end
local function keyDown(key)
    local norm = normKey(key)
    if not norm then return false end
    local e = KEYC[norm]
    if not e then
        local ok, code = pcall(keyCodeOf, norm)
        e = { low = string.lower(norm), code = ok and code or nil }
        KEYC[norm] = e
    end
    local ok, down = pcall(input.is_key_down, norm)
    if ok and down == true then return true end
    if e.code then
        if not UIS_CACHE then UIS_CACHE = game:GetService("UserInputService") end
        local okU, isDown = pcall(uisDown, e.code)
        return okU and isDown == true
    end
    ok, down = pcall(input.is_key_down, e.low)
    return ok and down == true
end

local function typingNow()
    local ok, typing = pcall(input.is_typing)
    return ok and typing == true
end

local function extractBindPayload(v)
    local state, keyName, mode = nil, nil, nil

    local function parseScalarState(x)
        if type(x) == "boolean" then return x end
        if type(x) == "number" then return x ~= 0 end
        if type(x) == "string" then
            local low = string.lower(x):gsub("%s+", "")
            if low == "true" or low == "1" or low == "on" or low == "active"
                or low == "pressed" or low == "enabled" then return true end
            if low == "false" or low == "0" or low == "off" or low == "inactive"
                or low == "disabled" then return false end
        end
        return nil
    end

    local directBool = parseScalarState(v)
    if directBool ~= nil then return directBool, nil, nil end
    if type(v) == "string" then return nil, normalizeKeyName(v), nil end

    if type(v) == "table" then
        local modeFields = { "mode", "bindMode", "bind_mode", "type" }
        for i = 1, #modeFields do
            local mv = v[modeFields[i]]
            if type(mv) == "string" and mv ~= "" then
                local low = string.lower(mv)
                if low:find("toggle", 1, true) then mode = "Toggle"
                elseif low:find("always", 1, true) then mode = "Always"
                elseif low:find("hold", 1, true) then mode = "Hold" end
                break
            end
        end

        local stateFields = { "active", "isActive", "state", "enabled", "toggled", "down", "held", "value" }
        for i = 1, #stateFields do
            local parsed = parseScalarState(v[stateFields[i]])
            if parsed ~= nil then state = parsed; break end
        end

        local keyFields = { "key", "keyName", "key_name", "bind", "name", "code", "keycode" }
        for i = 1, #keyFields do
            local kv = v[keyFields[i]]
            if type(kv) == "string" and kv ~= "" then
                keyName = normalizeKeyName(kv)
                if keyName then break end
            end
        end

        if state == nil and type(v[1]) ~= "nil" then
            state = parseScalarState(v[1])
            if state == nil and type(v[1]) == "string" then
                keyName = normalizeKeyName(v[1])
            end
        end
        if not keyName and type(v[2]) == "string" then
            keyName = normalizeKeyName(v[2])
        end
    end

    return state, keyName, mode
end

local function evalBindRecoded(key, blocked)
    local h = U[key]
    local meta = KBMETA[key] or { mode = "Hold", defaultKey = "" }
    local rt = bindRuntime[key]
    if not rt then
        rt = { prevRaw = false, prevActive = false, toggled = false, lastKey = meta.defaultKey, mode = meta.mode }
        bindRuntime[key] = rt
    end

    local rawState, parsedKey, parsedMode = nil, nil, nil
    if h then
        local ok, value = pcall(h.get, h)
        if ok then
            if type(value) == "table" and type(value.key) == "string" and type(value.mode) == "string"
                and value.state == nil and value.active == nil then
                parsedKey, parsedMode = normKey(value.key), value.mode
            else
                rawState, parsedKey, parsedMode = extractBindPayload(value)
            end
        end
    end

    local mode = parsedMode or rt.mode or meta.mode or "Hold"
    rt.mode = mode
    local keyName = parsedKey or rt.lastKey or meta.defaultKey
    if parsedKey then rt.lastKey = parsedKey end

    local physDown = (not blocked) and keyDown(keyName) or false
    local active = false

    if mode == "Always" then
        active = true
    elseif mode == "Toggle" then
        local edgeSource = (rawState ~= nil) and rawState or physDown
        if not blocked and edgeSource and not rt.prevRaw then
            rt.toggled = not rt.toggled
        end
        rt.prevRaw = edgeSource
        active = rt.toggled
    else
        if blocked then
            active = false
        elseif rawState ~= nil then
            active = rawState or physDown
        else
            active = physDown
        end
        rt.prevRaw = physDown
    end

    local pressed = active and not rt.prevActive
    local released = (not active) and rt.prevActive
    rt.prevActive = active

    local ev = BIND_EVENTS[key]
    if not ev then ev = {}; BIND_EVENTS[key] = ev end
    ev.active, ev.pressed, ev.released, ev.mode, ev.key = active, pressed, released, mode, keyName or ""
    return active
end

local function pollBinds()
    local blocked = typingNow()
    for key in pairs(KB) do
        B[key] = evalBindRecoded(key, blocked)
    end
end

local function K(key) return B[key] == true end

local function pollCfg()
    for k, h in pairs(U) do
        if not KB[k] then
            local ok, v = pcall(h.get, h)
            if ok then C[k] = v end
        end
    end
end

local tRage = GIDUI.menu.new_tab("gid | Aimbot", ICON)
local sRage = tRage:new_section("Ragebot", "Left")
local sWeap = tRage:new_section("Weapon configs", "Right")
local sOv = tRage:new_section("Overrides", "Left")
local sStop = tRage:new_section("Auto Stop", "Left")
local sExp = tRage:new_section("Exploits", "Left")

add("rage_on", sRage:new_toggle("Enable ragebot", true))
add("target", sRage:new_combobox("Target selection", { "Highest damage", "Near crosshair", "Best hitchance", "Cycle" }, "Highest damage"))
add("hb_head", sRage:new_toggle("Hitbox: head", true))
add("hb_chest", sRage:new_toggle("Hitbox: chest", true))
add("hb_pelvis", sRage:new_toggle("Hitbox: pelvis", true))
add("hb_legs", sRage:new_toggle("Hitbox: legs", true))
add("hb_arms", sRage:new_toggle("Hitbox: arms", false))
add("mp_on", sRage:new_toggle("Multipoint", true))
add("mp_scale", sRage:new_slider("Multipoint scale", 20, 100, 90, 0, "%"))
add("lethal_dmg", sRage:new_toggle("Min dmg -> enemy HP if lower", true))
add("auto_baim", sRage:new_toggle("Baim when HP low", true))
add("baim_hp", sRage:new_slider("Baim HP threshold", 1, 100, 40, 0, " HP"))
add("lethal_baim", sRage:new_toggle("Baim if body shot is lethal", true))
add("baim_air", sRage:new_toggle("Baim airborne enemies", true))
add("wb_on", sRage:new_toggle("Raise min dmg on wallbangs", true))
add("wb_dmg", sRage:new_slider("Wallbang min damage", 1, 100, 30, 0, " HP"))
add("nospread", sRage:new_toggle("NoSpread server: hitchance 1% (seeded)", true))
add("hc_auto", sRage:new_toggle("Auto-tune hitchance (learns from spread misses)", true))
add("hc_max_bump", sRage:new_slider("Auto-tune max bonus", 0, 30, 14, 0, "%"))
add("smart_hb", sRage:new_toggle("Adaptive hitboxes per target (state / confidence)", true))
add("prio_lethal", sRage:new_toggle("Prioritize lethal / low-HP targets", true))


local GROUPS = { "Sniper", "Pistol", "Other" }
local GDEF = { Sniper = { 100, 45 }, Pistol = { 70, 40 }, Other = { 70, 40 } }
local GK = {}
for _, g in ipairs(GROUPS) do
    GK[g] = { dmg = "dmg_" .. g, hc = "hc_" .. g }
    add(GK[g].dmg, sWeap:new_slider(g .. " min damage", 1, 100, GDEF[g][1], 0, " HP"))
    add(GK[g].hc, sWeap:new_slider(g .. " hitchance", 1, 100, GDEF[g][2], 0, "%"))
end

addKb("k_mindmg", sOv:new_keybind("Min damage override", "Toggle", "E"), "Toggle", "E")
add("ov_dmg", sOv:new_slider("Override min damage", 1, 100, 10, 0, " HP"))
addKb("k_baim", sOv:new_keybind("Force baim", "Toggle", "B"), "Toggle", "B")
addKb("k_safe", sOv:new_keybind("Force safe point", "Toggle", "N"), "Toggle", "N")

add("autostop", sStop:new_toggle("Auto stop", true))
add("stop_crouch", sStop:new_toggle("Crouch while stopping", false))
add("stop_mode", sStop:new_combobox("Stop method", { "Hard", "Brake", "Keys" }, "Hard"))
add("stop_max", sStop:new_slider("Max time held without a shot", 5, 40, 15, 0, " x0.1s"))
add("stop_release", sStop:new_slider("Free movement after a shot", 0, 100, 35, 0, " x10ms"))

add("lc_break", sExp:new_toggle("Break lag-comp when peeking (auto teleport)", true))
add("lc_speed", sExp:new_slider("Min speed to teleport", 5, 60, 14, 0, ""))
add("lc_cd", sExp:new_slider("Teleport cooldown", 200, 3000, 800, 0, " ms"))
add("dt_assist", sExp:new_toggle("Manual DT second shot (only when menu DT is off)", false))
add("dt_hc", sExp:new_slider("DT min hitchance", 1, 100, 60, 0, "%"))
add("dt_speed", sExp:new_slider("DT max speed", 0, 40, 6, 0, ""))

local tAA = GIDUI.menu.new_tab("gid | AntiAim", ICON)
local sAA = tAA:new_section("Angles", "Left")
local sDS = tAA:new_section("Desync engine", "Right")
local sLim = tAA:new_section("Desync limit per state", "Left")
local sFL = tAA:new_section("Fake lag", "Right")
local sDef = tAA:new_section("Defensive / Extra", "Left")
local sMan = tAA:new_section("Inverter / Utility Keys", "Right")

add("aa_on", sAA:new_toggle("Enable anti-aim", true))
add("aa_pitch", sAA:new_combobox("Pitch", { "Down", "Up", "Zero", "Jitter", "Random" }, "Down"))
add("aa_yaw", sAA:new_slider("Base yaw", -180, 180, 180, 0, "°"))
add("aa_mod", sAA:new_combobox("Yaw modifier", { "Off", "Jitter", "Random Jitter", "Sway", "Random", "Spin", "Center", "3-Way", "5-Way" }, "Random Jitter"))
add("aa_amp", sAA:new_slider("Modifier amplitude", 0, 90, 28, 0, "°"))
add("aa_speed", sAA:new_slider("Modifier speed", 1, 40, 12, 0, ""))

add("ds_on", sDS:new_toggle("Desync", true))
add("inv_mode", sDS:new_combobox("Side logic", { "Adaptive", "Random", "Freestand", "Jitter", "Key" }, "Adaptive"))
add("ds_min", sDS:new_slider("Min limit (random modes)", 0, 86, 48, 0, "°"))
add("flip_min", sDS:new_slider("Flip interval min", 1, 32, 1, 0, "t"))
add("flip_max", sDS:new_slider("Flip interval max", 1, 64, 5, 0, "t"))
add("ds_calm", sDS:new_slider("Slow-down when hidden", 1, 16, 6, 0, "x"))
add("inv_ticks", sDS:new_slider("Jitter mode period", 2, 32, 8, 0, "t"))
add("fs_flip", sDS:new_toggle("Flip freestand side", false))
add("antibrute", sDS:new_toggle("Anti-brute (learn from hits)", true))
add("bad_time", sDS:new_slider("Remember hit angle", 1, 10, 3, 0, "s"))

add("ds_stand", sLim:new_slider("Stand limit", 0, 86, 86, 0, "°"))
add("ds_move", sLim:new_slider("Move limit", 0, 86, 80, 0, "°"))
add("ds_air", sLim:new_slider("Air limit", 0, 86, 86, 0, "°"))
add("ds_crouch", sLim:new_slider("Crouch limit", 0, 86, 86, 0, "°"))

add("fl_on", sFL:new_toggle("Fake lag", true))
add("fl_mode", sFL:new_combobox("Mode", { "Adaptive", "Static", "Random", "Fluctuate" }, "Adaptive"))
add("fl_limit", sFL:new_slider("Max choke", 0, 14, 8, 0, "t"))
add("fl_min", sFL:new_slider("Min choke (Random / Fluctuate)", 0, 14, 2, 0, "t"))
add("fl_stand", sFL:new_slider("Stand choke", 0, 14, 4, 0, "t"))
add("fl_move", sFL:new_slider("Move choke", 0, 14, 8, 0, "t"))
add("fl_air", sFL:new_slider("Air choke", 0, 14, 10, 0, "t"))
add("fl_crouch", sFL:new_slider("Crouch choke", 0, 14, 6, 0, "t"))
add("fl_var", sFL:new_slider("Variability", 0, 100, 20, 0, "%"))

add("def_flick", sDef:new_toggle("Defensive flick", false))
add("def_auto", sDef:new_toggle("Auto defensive (burns DT charge)", false))
add("def_cd", sDef:new_slider("Auto defensive cooldown", 1, 10, 2, 0, "s"))
add("ext_on", sDef:new_toggle("Extended angles", false))
add("ext_mode", sDef:new_combobox("Extended mode", { "Static", "Flip with side", "Random" }, "Flip with side"))
add("ext_pct", sDef:new_slider("Extended amount", -100, 100, 40, 0, "%"))

addKb("k_invert", sMan:new_keybind("Invert cycle (90/180/-90/180)", "Toggle", "F"), "Toggle", "F")
addKb("k_tp", sMan:new_keybind("Flush / teleport", "Hold", "G"), "Hold", "G")

local tRes = GIDUI.menu.new_tab("gid | Resolver", ICON)
local sRes = tRes:new_section("Resolver", "Left")
local sResExp = tRes:new_section("Resolver Exploit", "Right")
local RESOLVER_MODES = {
    "Smart", "Adaptive", "Brute-force", "Freestanding",
    "Opposite", "Jitter-Aware", "LBY-Predict", "Lagcomp-Shift", "Exploit-Phase",
}
add("res_on", sRes:new_toggle("Enable resolver", true))
add("res_mode", sRes:new_combobox("Mode", RESOLVER_MODES, "Exploit-Phase"))
add("res_jit", sRes:new_toggle("Detect jitter", true))
add("res_lock", sRes:new_toggle("Lock angle after hit", true))
add("res_lock_t", sRes:new_slider("Lock time", 1, 12, 6, 0, "s"))
add("res_ban_t", sRes:new_slider("Ban missed angle", 1, 10, 4, 0, "s"))
add("res_baim", sRes:new_slider("Baim after misses (0 = off)", 0, 5, 2, 0, ""))
add("res_safe", sRes:new_toggle("Safe point on jitter targets", true))
add("res_strict_hurt", sRes:new_toggle("Strict hurt confirmation", false))
add("res_native_first", sRes:new_toggle("Native-first (fallback before miss)", false))
add("res_predict", sRes:new_toggle("Predict periodic jitter flips", true))
add("res_learn", sRes:new_toggle("Learn angles from hits / misses", true))

add("re_on", sResExp:new_toggle("Enable resolver exploit", true))
add("re_lead_trim", sResExp:new_slider("Lead trim (added to ping)", -8, 8, 0, 0, "t"))
add("re_leak", sResExp:new_toggle("LEAK resolver: read the real angle (self-calibrated)", true))
add("re_bracket", sResExp:new_toggle("DT bracket: second shot on the opposite side", true))
add("re_gate", sResExp:new_toggle("Phase lock: hold fire on jitter flip ticks", true))
add("re_gate_margin", sResExp:new_slider("Phase lock margin", 1, 3, 1, 0, "t"))
add("re_desync_poke", sResExp:new_toggle("Desync-window side inversion", true))
add("re_lby_snap", sResExp:new_toggle("LBY/desync delta snap", true))
add("re_lc_rewind", sResExp:new_toggle("Lagcomp backtrack exploit", true))

local tMisc = GIDUI.menu.new_tab("gid | Misc", ICON)
local sTag = tMisc:new_section("Clantag / Chat", "Left")
local sSnd = tMisc:new_section("Sounds", "Right")

local SettingsUI = {}
SettingsUI.configTab = GIDUI.menu.new_tab("gid | Configs", ICON)
SettingsUI.localSection = SettingsUI.configTab:new_section("Local Configs", "Left")
SettingsUI.cloud = SettingsUI.configTab:new_section("Cloud Configs", "Right")
SettingsUI.tab = GIDUI.menu.new_tab("gid | Settings", ICON)
SettingsUI.interface = SettingsUI.tab:new_section("Interface", "Left")
SettingsUI.debug = SettingsUI.tab:new_section("Diagnostics", "Right")

add("ct_on", sTag:new_toggle("Clantag", true))
add("ct_text", sTag:new_textbox("Text", "gid.lua", "gid.lua"))
add("ct_mode", sTag:new_combobox("Animation", { "Static", "Marquee", "Typewriter" }, "Typewriter"))
add("ct_speed", sTag:new_slider("Step", 100, 1000, 300, 0, " ms"))
add("ks_on", sTag:new_toggle("Kill say", false))

local sndList = { "skeet", "neverlose", "bell", "bubble", "fatality", "coin" }
local okS, sn = pcall(function() return sounds.get_hitsound_names() end)
if okS and type(sn) == "table" and #sn > 0 then sndList = sn end
add("hs_on", sSnd:new_toggle("Custom hitsound", true))
add("hs_name", sSnd:new_combobox("Hitsound", sndList, "skeet"))
add("hs_vol", sSnd:new_slider("Hitsound volume", 10, 200, 100, 0, "%"))
add("hs_pitch", sSnd:new_slider("Hitsound pitch", 50, 200, 100, 0, "%"))
add("kl_on", sSnd:new_toggle("Custom killsound", false))
add("kl_name", sSnd:new_combobox("Killsound", sndList, "neverlose"))

pollCfg()
pollBinds()

local stats = { hits = 0, misses = 0, spreadPen = 0, spreadMpPen = 0, lcBiasTicks = 0 }
local AIM_DIAG = { shots = 0, hits = 0, misses = 0, last = "none", lastShotAt = 0, statusLabel = nil, statusUpdated = 0, reasons = {} }
local RES_DIAG = { misses = 0, reasons = {}, lastReason = "none", lastTarget = "none" }
local AA_DIAG = { ticks = 0, activeTicks = 0, lastState = "unknown", stateChanges = 0,
    defensiveTicks = 0, lastDesyncSide = "unknown" }

local function diagLog(tag, fields)
    local out = {}
    for k, v in pairs(fields) do out[#out + 1] = tostring(k) .. "=" .. tostring(v) end
    table.sort(out)
    pcall(client.log, "[gid][" .. tag .. "] " .. table.concat(out, " | "))
end

local ST, ENEM, HURT_ACK = {}, {}, {}
local SHOTS, LASTSHOT = {}, {}
local HCB = { bump = 0, rate = 0, group = nil }
local server = { nospread = false }
local prevBind = {}
local INV_CYCLE = { 90, 180, -90, 180 }
local S = {
    tc = 0, poll = -99, enemN = 0, group = nil, customRes = false,
    rageSig = nil, rageState = nil, resSig = nil, pingT = -99, rageRetry = 0,
    selSent = nil, baimSent = nil, safeSent = nil, btAny = false, btSent = nil,
    ctSig = nil, hsSig = nil, klSig = nil,
    aaActive = false, aaFull = 0, modSig = nil, extOn = false, lastTp = false,
    invActive = false, invStep = 0, invYaw = nil, lastInvYaw = nil,
    invKeyPrev = false, invLastEdge = -99,
    crouch = false, serverT = 0, stopKeys = false,
    pingMs = 75, hcNeed = 40, shotN = 0,
}

local HN = 24
local D = {
    inv = false, lim = 86, nextFlip = 0, bias = false, biasCover = nil, cover = nil,
    hurtUntil = 0, exposed = false, exposedAt = -99, wasHot = false, lastHp = nil,
    bad = {}, hist = {}, hi = 0,
    nextChoke = 0, chokeLim = 8, lastDef = -99, eye = nil, target = nil,
}
for i = 1, HN do D.hist[i] = { t = 0, inv = false, bucket = 3 } end

local function slotKey(plr)
    local ok, s = pcall(entity.get_player_slot, plr)
    if ok and s ~= nil then return s end
    return plr
end

local function targetSlot(e)
    if type(e) ~= "table" then return nil end
    local target = e.target
    if target == nil then target = e.player end
    if target == nil then target = e.slot or e.victim end
    if target == nil then return nil end
    if type(target) == "number" or type(target) == "string" then return target end
    return slotKey(target)
end

local function newState()
    return {
        misses = 0, bans = {}, locks = {}, sc = {}, cur = nil, d = 58, lbyDelta = 0,
        flips = {}, lastSide = 0, lastFlipTick = 0, period = 0, jitter = false, periodic = false,
        baimMiss = false, bodyLethal = false, wb = false, air = false, cls = 1,
        lcBoostUntil = 0, hist = {}, bruteIdx = 1, conf = 0.5, hitStreak = 0,
        forced = false, preferCustom = 0, nativeSide = 0, choked = 0,
        prevSide = 0, curSide = 0, sideH = { [1] = 0, [-1] = 0 }, sideM = { [1] = 0, [-1] = 0 },
        lastMissA = nil, gated = nil, gateRun = 0, pickSig = nil, pickT = 0,
        -- Beta-Bayesian evidence per candidate angle; neutral prior is Beta(1, 1).
        bayes = {},
    }
end
local function getST(slot)
    local s = ST[slot]
    if not s then s = newState(); ST[slot] = s end
    return s
end

local function resetTrackers()
    ST, HURT_ACK, SHOTS, LASTSHOT = {}, {}, {}, {}
    stats.spreadPen, stats.spreadMpPen, stats.lcBiasTicks = 0, 0, 0
    pcall(plist.reset_all)
    S.rageSig = nil
end

local function hcRecord(kind)
    if kind ~= "hit" and kind ~= "spread" then return end
    HCB.rate = HCB.rate * 0.9 + (kind == "spread" and 0.1 or 0)
    local nb = 0
    if C.hc_auto then nb = clamp(round((HCB.rate - 0.08) * 40), 0, C.hc_max_bump or 14) end
    if nb ~= HCB.bump then HCB.bump = nb; S.rageSig = nil end
end

local function takeShot(e, slot)
    local shot
    if e.id ~= nil then shot = SHOTS[e.id]; SHOTS[e.id] = nil end
    if not shot and slot ~= nil then shot = LASTSHOT[slot] end
    if shot and slot ~= nil and LASTSHOT[slot] == shot then LASTSHOT[slot] = nil end
    return shot
end

local function purgeShots()
    local cut = os.clock() - 8
    for id, sh in pairs(SHOTS) do if sh.t < cut then SHOTS[id] = nil end end
    for slot, sh in pairs(LASTSHOT) do if sh.t < cut then LASTSHOT[slot] = nil end end
end

local function refreshEnemies()
    local n = 0
    local ok, list = pcall(entity.get_enemies)
    if ok and type(list) == "table" then
        for i = 1, #list do
            local p = list[i]
            local okA, alive = pcall(entity.is_alive, p)
            if okA and alive then n = n + 1; ENEM[n] = p end
        end
    end
    for i = n + 1, S.enemN do ENEM[i] = nil end
    S.enemN = n
end

local function has(s, ...)
    for _, p in ipairs({ ... }) do if string.find(s, p, 1, true) then return true end end
    return false
end

local function weaponGroup()
    local ok, w = pcall(weapon.get_active)
    if not ok or type(w) ~= "table" then return "Other" end
    local n = string.lower(tostring(w.name or ""))
    local t = string.lower(tostring(w.type or ""))
    if has(t, "sniper") or has(n, "awp", "ssg", "scout", "g3sg1", "scar") then return "Sniper" end
    if has(t, "pistol") or has(n, "glock", "usp", "p250", "deagle", "five", "tec", "dual", "cz", "r8", "p2000") then return "Pistol" end
    return "Other"
end

local function refreshServerInfo()
    local now = os.clock()
    if now - S.serverT < 2 then return end
    S.serverT = now
    local ok, s = pcall(client.get_server_info)
    if ok and type(s) == "table" then server = s end
end

local HB = { "head", "chest", "pelvis", "legs", "arms" }
local maskLists = {}
local function listForMask(mask)
    local l = maskLists[mask]
    if not l then
        l = {}
        for i = 1, 5 do if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then l[#l + 1] = HB[i] end end
        maskLists[mask] = l
    end
    return l
end

local function hitboxMask()
    local mask = 0
    if C.hb_head then mask = mask + 1 end
    if C.hb_chest then mask = mask + 2 end
    if C.hb_pelvis then mask = mask + 4 end
    if C.hb_legs then mask = mask + 8 end
    if C.hb_arms then mask = mask + 16 end
    return mask == 0 and 1 or mask
end

local function computeBase()
    local g = S.group or "Other"
    local k = GK[g]
    local dmg, hc = C[k.dmg], C[k.hc]
    if S.tc - S.pingT >= 32 then S.pingT = S.tc; S.pingMs = getPingMs() end
    local pingMs = S.pingMs
    if pingMs > 140 then hc = hc + 4 elseif pingMs > 100 then hc = hc + 2 end
    if C.hc_auto then hc = hc + HCB.bump end
    local ns = C.nospread and server.nospread == true
    if ns then hc = 1 end
    if K("k_mindmg") then dmg = C.ov_dmg end
    hc = clamp(round(hc), 1, 100)
    S.hcNeed = hc
    S.minDmg = clamp(round(dmg), 1, 100)
    return clamp(round(dmg), 1, 100), hc
end

local function applyGlobalRage(dmg, hc, mask)
    local mp = C.mp_on and 1 or 0
    local scale = clamp(C.mp_scale or 90, 20, 100)
    local sig = (((scale * 2 + mp) * 32 + mask) * 128 + hc) * 128 + dmg
    if sig == S.rageSig and (S.rageRetry == 0 or S.tc < S.rageRetry) then return end
    local list = listForMask(mask)
    local sc = scale / 100
    local applied = true
    if not R("override_min_damage", dmg) then applied = false end
    if not R("override_hitchance", hc) then applied = false end
    if not R("override_hitboxes", list) then applied = false end
    if not R("override_hitbox_priority", list) then applied = false end
    for i = 1, #list do
        local ok = pcall(rage.set_hitbox_config, list[i],
            { min_damage = dmg, hitchance = hc, multipoint = mp == 1, multipoint_scale = sc, scale = sc })
        if not ok then
            pcall(rage.set_hitbox_config, list[i], { min_damage = dmg, hitchance = hc, multipoint = mp == 1 })
        end
    end
    S.rageSig = sig
    S.rageRetry = applied and 0 or (S.tc + 64)
end

local function maskHas(m, bit) return math.floor(m / bit) % 2 == 1 end
local function maskAnd(a, b)
    local r = 0
    for i = 0, 4 do local bit = 2 ^ i; if maskHas(a, bit) and maskHas(b, bit) then r = r + bit end end
    return r
end

local function policyMask(st, wantBaim)
    local m = 31
    if st.air then m = 6 elseif st.cls == 2 then m = ((st.conf or 0.5) >= 0.5) and 7 or 6 end
    if st.misses >= 2 or (st.jitter and not st.periodic) or wantBaim then m = maskAnd(m, 6) end
    return m
end

local BT = setmetatable({}, { __mode = "k" })
local function setBacktrackFor(plr, enabled)
    local on = enabled == true
    if on then S.btAny = true end
    if plr ~= nil and BT[plr] ~= on then BT[plr] = on; P("set", plr, "Backtrack", on) end
end
local function commitBacktrack()
    local on = S.btAny
    if S.btSent == on or (S.btSent == nil and not on) then return end
    S.btSent = on
    if type(SetBacktrackEnabled) == "function" then pcall(SetBacktrackEnabled, on) end
    R("set_backtrack_enabled", on)
end

local function perPlayerRage(plr, slot, st, baseDmg, tickN, now, globalMask)
    local hp = tonumber(try("hp", entity.get_player_health, plr)) or 100
    local off = type(slot) == "number" and slot or (st.cls or 0)
    if (tickN + off) % 4 == 0 then
        local okG, gr = pcall(movement.is_grounded, plr)
        st.air = okG and gr == false
        local okSpeed, enemySpeed = pcall(movement.get_speed, plr)
        local moving = okSpeed and type(enemySpeed) == "number" and enemySpeed > 5
        st.cls = st.air and 3 or (moving and 2 or 1)
        if D.eye and (C.lethal_baim or C.wb_on or C.prio_lethal or C.autostop) then
            local okH, hd, hw = pcall(rage.get_damage, D.eye, plr, "head")
            local okB, bd, bw = pcall(rage.get_damage, D.eye, plr, "chest")
            hd, bd = (okH and type(hd) == "number") and hd or 0, (okB and type(bd) == "number") and bd or 0
            st.bodyLethal = bd >= hp
            st.best = math.max(hd, bd)
            st.wb = (hd >= bd) and (hd > 0 and hw == true) or (bd > 0 and bw == true)
        end
    end
    if C.re_on and C.re_lc_rewind then
        setBacktrackFor(plr, (st.lcBoostUntil and now < st.lcBoostUntil) or (S.pingMs or 75) > 110)
    end
    local dmg = baseDmg
    if C.lethal_dmg and hp < dmg then dmg = math.max(1, hp) end
    if C.wb_on and st.wb then dmg = math.max(dmg, math.min(C.wb_dmg or 30, hp)) end
    dmg = clamp(round(dmg), 1, 100)
    if st.mdApplied ~= dmg and P("set", plr, "Override min damage", dmg) then st.mdApplied = dmg end

    local wantBaim = (C.res_on and st.baimMiss) or (C.auto_baim and hp <= (C.baim_hp or 40))
        or (C.lethal_baim and st.bodyLethal) or (C.baim_air and st.air)
    wantBaim = wantBaim == true
    if st.baimApplied ~= wantBaim and P("set", plr, "Override prefer body aim", wantBaim and "Force" or "-") then st.baimApplied = wantBaim end

    local wantSafe = (C.res_safe and C.res_on and (st.jitter or (st.conf or 0.5) < 0.45) and st.misses >= 1) == true
    if st.safeApplied ~= wantSafe and P("set", plr, "Override safe point", wantSafe and "Force" or "-") then st.safeApplied = wantSafe end

    local mask = globalMask
    if C.smart_hb then mask = maskAnd(globalMask, policyMask(st, wantBaim)); if mask == 0 then mask = globalMask end end
    if st.hbMask ~= mask and (C.smart_hb or st.hbMask ~= nil) and P("set", plr, "Override hitboxes", listForMask(mask)) then st.hbMask = mask end

    local wantPrio = (C.prio_lethal and (st.bodyLethal or hp <= 30)) == true
    if wantPrio ~= (st.prioApplied == true) and P("set", plr, "High priority", wantPrio) then st.prioApplied = wantPrio end
end

local BRUTE_SET = { 58, -58, 29, -29, 0, 86, -86, 42, -42 }
local SMART_MAGS = { 58, 29, 86, 42 }
local CANDS = {}
local function qa(a) return round(a / 6) * 6 end
local function banKey(st, a) return st.cls * 1000 + qa(a) end
local function isBanned(st, a)
    local k = banKey(st, a); local e = st.bans[k]
    if e and os.clock() < e then return true end
    if e then st.bans[k] = nil end
    return false
end
local function banAngle(st, a) if a ~= nil then st.bans[banKey(st, a)] = os.clock() + (C.res_ban_t or 4) end end
local function learn(st, a, delta)
    if a == nil then return end
    local k = banKey(st, a)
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

local function bayesScore(st, angle)
    local posterior = st.bayes and st.bayes[banKey(st, angle)]
    if not posterior then return 0 end
    local odds = math.log((posterior.a or 1) / (posterior.b or 1))
    return clamp(odds, -1.25, 1.25) * 0.85
end
local function fallbackUnbanned(st, list)
    for i = 1, #list do if not isBanned(st, list[i]) then return list[i] end end
    st.bans = {}; return list[1]
end
local function trackSide(st, tickN, d)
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
local function leadTicks()
    return clamp(round((S.pingMs or 75) / 1000 * 64) + (C.re_lead_trim or 0), 0, 32)
end
local function predictSide(st, tickN)
    if not st.periodic or st.period < 1 or st.lastSide == 0 then return nil end
    local lead = leadTicks()
    local nf = math.max(0, math.floor((tickN + lead - st.lastFlipTick) / st.period + 1e-6))
    return (nf % 2 == 0) and st.lastSide or -st.lastSide
end
local function updateConf(st)
    local c = 0.55 + math.min(st.hitStreak or 0, 3) * 0.12 - st.misses * 0.22
    if st.jitter then c = c - (st.periodic and 0.08 or 0.3) end
    if st.forced and st.cur ~= nil and (st.sc[banKey(st, st.cur)] or 0) > 1 then c = c + 0.15 end
    st.conf = clamp(c, 0, 1)
end
-- One scorer for Smart / Adaptive / Exploit-Phase. The exploits are score
-- bonuses, so hit/miss learning stays active in every mode.
local function recordSide(st, a, hit)
    if a == nil or a == 0 then return end
    local h, m = st.sideH, st.sideM
    h[1], h[-1], m[1], m[-1] = h[1] * 0.92, h[-1] * 0.92, m[1] * 0.92, m[-1] * 0.92
    local side = a > 0 and 1 or -1
    if hit then h[side] = h[side] + 1 else m[side] = m[side] + 1 end
    st.pickSig = nil
end
local function smartPick(st, tickN, now)
    local d = st.d or 58; local side = d >= 0 and 1 or -1
    local pred = C.res_predict and predictSide(st, tickN) or nil
    if pred then side = pred end
    local mag = clamp(math.abs(d), 18, 86)
    local exp = C.re_on and C.res_mode == "Exploit-Phase"
    local lby = st.lbyDelta or 0
    local lbySide, lbyMag = 0, 0
    if exp and C.re_lby_snap and math.abs(lby) > 25 then
        lbySide = lby >= 0 and 1 or -1
        if st.misses >= 2 then lbySide = -lbySide end
        lbyMag = clamp(math.abs(lby) * 0.75, 29, 86)
    end
    local boost = exp and C.re_lc_rewind and now < (st.lcBoostUntil or 0)
    local poke = 0
    if exp and C.re_desync_poke and st.misses >= 1 and st.lastMissA and st.lastMissA ~= 0 then
        poke = st.lastMissA > 0 and -1 or 1
    end

    -- Recompute only when something relevant changed (or every 4 ticks).
    local sig = side * (round(mag / 4) + 1) * 1000 + lbySide * round(lbyMag / 8) * 100000
        + st.misses + st.cls * 40 + (boost and 20 or 0) + st.nativeSide * 7000000
    if sig == st.pickSig and st.cur ~= nil and tickN - st.pickT < 4 and not isBanned(st, st.cur) then return st.cur end
    st.pickSig, st.pickT = sig, tickN

    local n = 2
    CANDS[1], CANDS[2] = side * mag, -side * mag
    for i = 1, #SMART_MAGS do local v = SMART_MAGS[i]; CANDS[n + 1], CANDS[n + 2] = side * v, -side * v; n = n + 2 end
    n = n + 1; CANDS[n] = 0
    if lbySide ~= 0 then n = n + 1; CANDS[n] = lbySide * lbyMag end

    local curQ = st.cur and qa(st.cur) or nil
    local sideH, sideM = st.sideH, st.sideM
    local bias1 = ((sideH[1] + 0.5) / (sideH[1] + sideM[1] + 1) - 0.5) * 1.6
    local bias2 = ((sideH[-1] + 0.5) / (sideH[-1] + sideM[-1] + 1) - 0.5) * 1.6
    local best, bestSc = nil, -math.huge
    for i = 1, n do
        local a = CANDS[i]
        if not isBanned(st, a) then
            local sgn = (a > 0) and 1 or ((a < 0) and -1 or 0)
            local sc = (sgn == side and 1.0 or 0) + (math.abs(a - side * mag) <= 6 and 0.8 or 0)
                + (sgn ~= 0 and sgn == st.nativeSide and 0.35 or 0) + (lby * a > 0 and 0.2 or 0)
                + (a == 0 and ((mag < 22) and 0.6 or -0.4) or 0) + (st.sc[banKey(st, a)] or 0)
                + bayesScore(st, a) - math.abs(math.abs(a) - mag) * 0.004
            if sgn == 1 then sc = sc + bias1 elseif sgn == -1 then sc = sc + bias2 end
            if lbySide ~= 0 then
                if sgn == lbySide then sc = sc + 0.5 end
                if math.abs(a - lbySide * lbyMag) <= 6 then sc = sc + 0.5 end
            end
            if poke ~= 0 and sgn == poke then sc = sc + 0.5 end
            if boost and math.abs(a) >= 80 then sc = sc + 0.6 end
            if curQ and qa(a) == curQ then sc = sc + 0.12 end
            if sc > bestSc then best, bestSc = a, sc end
        end
    end
    if best == nil then st.bans = {}; best = side * mag end
    return best
end
local function pickAngle(st, mode, now)
    local d = st.d or 58; local mag = clamp(math.abs(d), 18, 86); local s = d >= 0 and 1 or -1
    if mode == "Brute-force" then
        local ordered = {}; for i = 0, #BRUTE_SET - 1 do ordered[#ordered + 1] = BRUTE_SET[((st.bruteIdx + i - 1) % #BRUTE_SET) + 1] end
        return fallbackUnbanned(st, ordered)
    elseif mode == "Freestanding" then
        local fsSide = (D.cover == 1) and -1 or ((D.cover == -1) and 1 or s)
        return fallbackUnbanned(st, { fsSide * mag, -fsSide * mag, fsSide * 58, -fsSide * 58, 0 })
    elseif mode == "Opposite" then
        return fallbackUnbanned(st, { -s * mag, -s * 58, -s * 86, 0, s * mag })
    elseif mode == "Jitter-Aware" then
        local jSide = (st.misses % 2 == 0) and s or -s
        return fallbackUnbanned(st, { jSide * mag, -jSide * mag, jSide * 42, -jSide * 42, 0 })
    elseif mode == "LBY-Predict" then
        local lbyMag = clamp(math.abs(st.lbyDelta ~= 0 and st.lbyDelta or d), 18, 86)
        local lbySide = (st.lbyDelta ~= 0) and (st.lbyDelta >= 0 and 1 or -1) or s
        return fallbackUnbanned(st, { lbySide * lbyMag, -lbySide * lbyMag, lbySide * 58, 0 })
    elseif mode == "Lagcomp-Shift" then
        local histSide = (st.prevSide ~= 0) and -st.prevSide or -s
        return fallbackUnbanned(st, { histSide * ((now < st.lcBoostUntil) and 86 or mag), histSide * 58, -histSide * 58, 0 })
    end
    if st.jitter and st.misses % 2 == 1 then s = -s end
    return fallbackUnbanned(st, { s * mag, -s * mag, s * 58, -s * 58, s * 29, -s * 29, 0, s * 86, -s * 86 })
end

-- Exploit: do not let the ragebot fire on the ticks where a periodic jitter is
-- about to flip by the time the shot lands. Never holds more than 3 ticks.
local function phaseGate(plr, st, tickN)
    local want = false
    if C.re_on and C.re_gate and st.periodic and st.lastFlipTick > 0 then
        local p = round(st.period)
        local margin = math.min(C.re_gate_margin or 1, math.floor((p - 2) / 2))
        if p >= 4 and margin >= 1 then
            local ph = (tickN + leadTicks() - st.lastFlipTick) % p
            want = ph < margin or ph > p - margin
        end
    end
    if want then st.gateRun = st.gateRun + 1; if st.gateRun > 3 then want = false end else st.gateRun = 0 end
    if want ~= (st.gated == true) and P("set", plr, "Whitelist", want) then st.gated = want end
end

-- ==========================================
-- LEAK RESOLVER
-- Every player runs the same engine, and the same readers work on enemies and on
-- ourselves. For ourselves the true offset is known (aa.get_info), so we test
-- every reader against it. A reader that follows our real side while we desync is
-- leaking it, and we read the same thing from enemies. Shots then verify it.
-- ==========================================
local LEAK = { ch = {}, active = nil, calUntil = 0, stable = 0, lastSign = 0, announced = nil }

local function yawDiff(a, b) if a and b then return wrap180(a - b) end return nil end
local function lateral(plr, eye, part)
    local okA, a = pcall(entity.get_player_hitbox_position, plr, part)
    local okB, b = pcall(entity.get_player_hitbox_position, plr, "pelvis")
    if not (okA and okB and typeof(a) == "Vector3" and typeof(b) == "Vector3") then return nil end
    local r = math.rad(eye)
    return (a.X - b.X) * math.cos(r) - (a.Z - b.Z) * math.sin(r)
end
local function prop(plr, name)
    local ok, v = pcall(entity.get_prop, plr, name)
    return ok and tonumber(v) or nil
end
local function call1(fn, plr)
    local ok, v = pcall(fn, plr)
    return ok and tonumber(v) or nil
end

-- min = smallest reading that still carries a sign
local READERS = {
    { name = "resolved_yaw", min = 4, get = function(p, a, eye) return yawDiff(prop(p, "resolved_yaw"), eye) end },
    { name = "goal_feet_yaw", min = 4, get = function(p, a, eye) return yawDiff(tonumber(a.goal_feet_yaw), eye) end },
    { name = "lby", min = 4, get = function(p, a, eye) return yawDiff(tonumber(a.lby), eye) end },
    { name = "torso_yaw", min = 4, get = function(p, a, eye) return yawDiff(tonumber(a.torso_yaw), eye) end },
    { name = "anim_desync", min = 4, get = function(p, a) return tonumber(a.desync) end },
    { name = "body_twist", min = 4, get = function(p) return call1(entity.get_player_twist_deg, p) end },
    { name = "lby_deg", min = 4, get = function(p, a, eye) return yawDiff(call1(entity.get_player_lby_deg, p), eye) end },
    { name = "head_hitbox", min = 0.04, get = function(p, a, eye) return lateral(p, eye, "head") end },
    { name = "chest_hitbox", min = 0.04, get = function(p, a, eye) return lateral(p, eye, "chest") end },
}
local function channel(i)
    local c = LEAK.ch[i]
    if not c then c = { corr = 0, n = 0, pos = 0, neg = 0, sumT = 0, sumX = 0, hits = 0, misses = 0 }; LEAK.ch[i] = c end
    return c
end
local function usable(c)
    return c.n >= 40 and c.pos >= 10 and c.neg >= 10 and math.abs(c.corr) >= 0.8 and c.misses - c.hits < 4
end

local function pickLeak()
    local best, bestScore = nil, 0
    for i = 1, #READERS do
        local c = LEAK.ch[i]
        if c and usable(c) then
            local score = math.abs(c.corr) + (c.hits + 1) / (c.hits + c.misses + 2)
            if score > bestScore then best, bestScore = i, score end
        end
    end
    LEAK.active = best
    if best and LEAK.announced ~= best then
        LEAK.announced = best
        toast("LEAK FOUND", READERS[best].name .. " shows the real angle", 3)
    end
end

local function leakSample(me, tickN)
    local okI, info = pcall(aa.get_info)
    if not okI or type(info) ~= "table" then return end
    local real, fake = tonumber(info.real_yaw), tonumber(info.fake_yaw)
    if not (real and fake) then return end
    local truth = wrap180(real - fake)
    if math.abs(truth) < 15 then LEAK.stable = 0; return end
    local sgn = truth > 0 and 1 or -1
    if sgn ~= LEAK.lastSign then LEAK.lastSign, LEAK.stable = sgn, 0; return end
    LEAK.stable = LEAK.stable + 1
    if LEAK.stable < 2 or tickN % 2 ~= 0 then return end
    local okA, anim = pcall(entity.get_anim_state, me)
    if not okA or type(anim) ~= "table" then return end
    local eye = tonumber(anim.eye_angles_y) or fake
    for i = 1, #READERS do
        local r = READERS[i]
        local x = r.get(me, anim, eye)
        if x and x == x then
            local c = channel(i)
            local obs = (math.abs(x) >= r.min) and (x > 0 and 1 or -1) or 0
            c.n = math.min(c.n + 1, 1000)
            c.corr = c.corr + (obs * sgn - c.corr) / math.min(c.n, 60)
            if sgn > 0 then c.pos = math.min(c.pos + 1, 1000) else c.neg = math.min(c.neg + 1, 1000) end
            if obs ~= 0 then c.sumT, c.sumX = c.sumT * 0.98 + math.abs(truth), c.sumX * 0.98 + math.abs(x) end
        end
    end
    LEAK.samples = (LEAK.samples or 0) + 1
    if LEAK.samples % 8 == 0 then pickLeak() end
end

local function leakEstimate(plr, anim)
    local i = LEAK.active
    if not i or not anim then return nil end
    local r, c = READERS[i], LEAK.ch[i]
    local x = r.get(plr, anim, tonumber(anim.eye_angles_y) or 0)
    if not x or math.abs(x) < r.min or c.sumX <= 0 then return nil end
    local mag = clamp(math.abs(x) * c.sumT / c.sumX, 18, 86)
    return ((x > 0) == (c.corr > 0)) and mag or -mag
end

local function leakResult(shot, hit)
    local i = shot and shot.leak
    if not i then return end
    local c = channel(i)
    if hit then c.hits = c.hits + 1 else c.misses = c.misses + 1 end
    pickLeak()
end

local function resolveEnemy(plr, st, tickN, now)
    local okA, anim = pcall(entity.get_anim_state, plr)
    if okA and type(anim) == "table" then
        local eyeY = tonumber(anim.eye_angles_y) or 0
        local footY = tonumber(anim.goal_feet_yaw) or eyeY
        local lby = tonumber(anim.lby)
        local d = type(anim.desync) == "number" and anim.desync or wrap180(eyeY - footY)
        st.d, st.lbyDelta = d, lby and wrap180(eyeY - lby) or wrap180(eyeY - footY)
        st.choked = tonumber(anim.choked) or 0
        if C.res_jit then trackSide(st, tickN, d) else st.jitter, st.periodic = false, false end
    end
    if tickN % 4 == 0 then
        local okN, info = pcall(rage.get_resolver_info, plr)
        if okN and type(info) == "table" then st.nativeSide = tonumber(info.side) or 0 end
    end
    updateConf(st)
    phaseGate(plr, st, tickN)
    local mode = C.res_mode
    local lk = st.locks[st.cls]
    local lockOk = C.res_lock and mode ~= "Brute-force" and mode ~= "Opposite" and lk ~= nil
        and (now - lk.t) < (C.res_lock_t or 6) and (not st.jitter or (now - lk.t) < 1.2)
    local want = true
    if C.res_native_first then
        want = lockOk or st.misses >= 1 or now < (st.preferCustom or 0)
            or (C.res_predict and st.jitter and st.periodic) or (mode == "Exploit-Phase" and C.re_on)
    end
    local leak = nil
    if C.re_leak and LEAK.active and okA then
        leak = leakEstimate(plr, anim)
        if leak and isBanned(st, leak) then leak = nil end
    end
    st.leakUsed = leak and LEAK.active or nil
    local bracket = st.bracketUntil and tickN < st.bracketUntil
    if not (want or leak or bracket) then
        if st.forced and P("set", plr, "Force body yaw", false) then
            st.forced, st.applied, st.cur = false, nil, nil
        end
        return
    end
    local angle = (bracket and st.bracketA) or leak or (lockOk and lk.a) or ((mode == "Smart" or mode == "Adaptive" or mode == "Exploit-Phase") and smartPick(st, tickN, now) or pickAngle(st, mode, now))
    st.cur = angle
    if not st.forced and P("set", plr, "Force body yaw", true) then
        st.forced, st.applied = true, nil
    end
    if st.applied ~= angle and P("set", plr, "Override yaw offset", angle) then st.applied = angle end
end

local NONE = {}; local last1, last2 = {}, {}
local function clearAaCache() for k in pairs(last1) do last1[k], last2[k] = nil, nil end; S.modSig = nil; S.lastInvYaw = nil end
local function apA(name, v1, v2)
    local k1, k2 = (v1 == nil) and NONE or v1, (v2 == nil) and NONE or v2
    if last1[name] ~= nil and last1[name] == k1 and last2[name] == k2 then return end
    last1[name], last2[name] = k1, k2
    if v2 == nil then A(name, v1) else A(name, v1, v2) end
end
local aaCfg = { amp = 28, speed = 12, scale = 1 }
local STATE_KEY = { Standing = "stand", Running = "move", Crouching = "crouch", InAir = "air" }
local STATE_SCALE = { stand = 1, move = 0.8, air = 1.15, crouch = 1 }
local MODS_PRESET = { ["Center"] = true, ["3-Way"] = true, ["5-Way"] = true }
local rj = { sign = 1, left = 0 }
local function setModifier(mode)
    if mode == "Off" then A("override_yaw_modifier", "Disabled"); return end
    if MODS_PRESET[mode] then A("override_yaw_modifier", mode, aaCfg.amp); return end
    A("override_yaw_modifier", function(t)
        local amp = aaCfg.amp * aaCfg.scale
        if mode == "Jitter" then return (t % 2 == 0) and amp or -amp
        elseif mode == "Random Jitter" then rj.left = rj.left - 1; if rj.left <= 0 then rj.sign = -rj.sign; rj.left = math.random(1, 3) end; return rj.sign * amp * (0.6 + 0.4 * math.random())
        elseif mode == "Sway" then return math.sin(t * aaCfg.speed * 0.02) * amp
        elseif mode == "Random" then return (math.random() * 2 - 1) * amp
        elseif mode == "Spin" then return (t * aaCfg.speed * 3) % 360 - 180 end
        return 0
    end)
end

local function bucketOf(l) return l < 50 and 1 or (l < 70 and 2 or 3) end
local function comboKey(inv, b) return (inv and 2 or 1) * 4 + b end
local function recordHist(now, inv, lim)
    local b = bucketOf(lim)
    if D.hi ~= 0 and D.hist[D.hi].inv == inv and D.hist[D.hi].bucket == b then return end
    D.hi = D.hi % HN + 1; D.hist[D.hi].t, D.hist[D.hi].inv, D.hist[D.hi].bucket = now, inv, b
end
local function markBad(now)
    local lat = tonumber(client.latency()) or 0.05; local tt = now - lat; local bi, bt = nil, -1
    for i = 1, HN do local e = D.hist[i]; if e.t > 0 and e.t <= tt and e.t > bt then bi, bt = i, e.t end end
    if not bi then return end
    local ttl = now + (C.bad_time or 3); local e0 = D.hist[bi]; D.bad[comboKey(e0.inv, e0.bucket)] = ttl
    local n = 0; for _, exp in pairs(D.bad) do if exp > now then n = n + 1 end end; if n >= 5 then D.bad = {} end
end
local function onHurt(now)
    if not C.antibrute then return end
    markBad(now); D.hurtUntil = now + 0.35; D.nextFlip = 0
    if C.inv_mode == "Key" or C.inv_mode == "Freestand" or C.inv_mode == "Jitter" then D.bias = not D.bias; D.biasCover = D.cover end
end
local function pickConfig(now, minLim, maxLim)
    for _ = 1, 8 do
        local inv = math.random() < 0.5; local lim = irand(minLim, maxLim)
        local exp = D.bad[comboKey(inv, bucketOf(lim))]
        if not (exp and exp > now) then return inv, lim end
    end
    D.bad = {}; return math.random() < 0.5, maxLim
end
local FS_OFFS = { 1.2, 2.4 }
local function computeCover(headPos, nearHead)
    local flat = Vector3.new(nearHead.X - headPos.X, 0, nearHead.Z - headPos.Z)
    if flat.Magnitude < 0.1 then return end
    local right = Vector3.new(-flat.Unit.Z, 0, flat.Unit.X); local fl, fr = 0, 0
    for i = 1, #FS_OFFS do
        local off = FS_OFFS[i]
        fl = fl + ((pcall(trace.line, headPos - right * off, nearHead) and 1) or 1)
        fr = fr + ((pcall(trace.line, headPos + right * off, nearHead) and 1) or 1)
    end
    if fr < fl - 0.08 then D.cover = 1 elseif fl < fr - 0.08 then D.cover = -1 end
end
local function scanEnemies(headPos, needCover)
    local exposed, nearHead, nearD, checked = false, nil, math.huge, 0
    for i = 1, S.enemN do
        local ok, hp = pcall(entity.get_player_hitbox_position, ENEM[i], "head")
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
    D.exposed = exposed; if exposed then D.exposedAt = os.clock() end
    if needCover and nearHead then computeCover(headPos, nearHead) end
end
local function desyncDecide(now, tickN, sk, hot, defNow)
    local maxLim = C["ds_" .. sk] or 86; local minLim = math.min(C.ds_min or 0, maxLim); local mode = C.inv_mode; local inv, lim
    if defNow then inv, lim = math.random() < 0.5, maxLim
    elseif mode == "Key" then inv, lim = (K("k_invert") ~= D.bias), maxLim
    elseif mode == "Freestand" then
        if D.cover ~= D.biasCover then D.bias, D.biasCover = false, D.cover end
        local base = (D.cover ~= nil) and ((D.cover == 1) ~= C.fs_flip) or D.inv
        inv, lim = ((base ~= K("k_invert")) ~= D.bias), maxLim
    elseif mode == "Jitter" then
        inv, lim = ((math.floor(tickN / math.max(1, C.inv_ticks or 8)) % 2 == 0) ~= D.bias), maxLim
    else
        if tickN >= D.nextFlip then
            local lo, hi = C.flip_min or 1, math.max(C.flip_min or 1, C.flip_max or 5)
            if now < D.hurtUntil then lo, hi = 1, 2 elseif mode == "Adaptive" and not hot then lo, hi = lo * (C.ds_calm or 6), hi * (C.ds_calm or 6) end
            D.nextFlip = tickN + irand(lo, hi); D.inv, D.lim = pickConfig(now, minLim, maxLim)
        end
        inv, lim = D.inv, math.min(D.lim, maxLim)
    end
    D.inv, D.lim = inv, lim; recordHist(now, inv, lim); return inv, lim
end
local function chokeTick(tickN, sk)
    if not C.fl_on then apA("override_fake_lag", false); return end
    apA("override_fake_lag", true)
    local m, lim = C.fl_mode, C.fl_limit
    if m == "Adaptive" then lim = C["fl_" .. sk] or C.fl_limit
    elseif m == "Random" then
        if tickN >= D.nextChoke then D.nextChoke = tickN + irand(3, 9); D.chokeLim = irand(math.min(C.fl_min or 2, C.fl_limit or 8), C.fl_limit or 8) end
        lim = D.chokeLim
    elseif m == "Fluctuate" then lim = (math.floor(tickN / 16) % 2 == 0) and (C.fl_limit or 8) or math.min(C.fl_min or 2, C.fl_limit or 8) end
    apA("override_fake_lag_limit", clamp(round(lim or 8), 0, 14)); apA("override_fake_lag_variability", C.fl_var or 20)
end

local function inverterCycleTick(now)
    if typingNow() then S.invKeyPrev = false; return end
    local rt = bindRuntime.k_invert
    local keyName = (rt and rt.lastKey ~= "" and rt.lastKey) or (BIND_EVENTS.k_invert and BIND_EVENTS.k_invert.key) or "F"
    local down = keyDown(keyName)
    if down and not S.invKeyPrev and (now - S.invLastEdge) >= 0.12 then
        S.invLastEdge = now
        S.invStep = (S.invStep % #INV_CYCLE) + 1
        S.invYaw = INV_CYCLE[S.invStep]
        S.invActive = true
        last1["override_yaw"] = nil
        toast("gid.lua", "INV: " .. tostring(S.invYaw) .. "°", 1.0)
    end
    S.invKeyPrev = down
end

local function aaTick(lpl, tickN, now)
    AA_DIAG.ticks = AA_DIAG.ticks + 1
    if not C.aa_on then
        if S.aaActive then A("reset"); S.aaActive, S.extOn, S.lastTp, S.invActive, S.invYaw = false, false, false, false, nil; clearAaCache() end
        return
    end
    if not S.aaActive then S.aaActive = true; clearAaCache() end
    if tickN - S.aaFull >= 64 then S.aaFull = tickN; clearAaCache() end
    local okS, stName = pcall(movement.get_state); local sk = STATE_KEY[okS and stName or "Standing"] or "stand"
    AA_DIAG.activeTicks = AA_DIAG.activeTicks + 1
    if AA_DIAG.lastState ~= sk then AA_DIAG.stateChanges = AA_DIAG.stateChanges + 1; AA_DIAG.lastState = sk end
    local okI, info = pcall(aa.get_info); local headPos, defensive = nil, false
    if okI and type(info) == "table" then headPos, defensive = info.server_head_pos, info.defensive == true end
    if defensive then AA_DIAG.defensiveTicks = AA_DIAG.defensiveTicks + 1 end
    if typeof(headPos) ~= "Vector3" then headPos = D.eye end
    local mode = C.inv_mode
    local needScan = headPos and tickN % 4 == 0 and (mode == "Adaptive" or mode == "Freestand" or C.def_auto or C.lc_break or C.res_mode == "Freestanding")
    if S.enemN == 0 then D.exposed = false elseif needScan then scanEnemies(headPos, mode == "Freestand" or C.res_mode == "Freestanding") end
    local hot = D.exposed or (now - D.exposedAt) < 0.35
    if hot and not D.wasHot then D.nextFlip = 0 end; D.wasHot = hot
    local hp = tonumber(try("myhp", entity.get_player_health, lpl))
    if hp and D.lastHp and hp < D.lastHp then onHurt(now) end; D.lastHp = hp

    inverterCycleTick(now)
    if S.invActive and S.invYaw ~= nil and S.lastInvYaw ~= S.invYaw then
        S.lastInvYaw = S.invYaw
        last1["override_yaw"] = nil
    end

    local flick = defensive and C.def_flick; local pitch = C.aa_pitch
    if pitch == "Jitter" then pitch = (tickN % 2 == 0) and 89 or -89 end
    local yaw = C.aa_yaw
    if flick then pitch = (math.random() < 0.5) and 89 or -89; local o = irand(125, 235); yaw = wrap180((C.aa_yaw or 180) + (math.random() < 0.5 and -o or o)) end
    if S.invActive and S.invYaw ~= nil then
        yaw = wrap180(S.invYaw)
    end
    apA("override_pitch", pitch); apA("override_yaw", yaw, "camera")
    aaCfg.amp, aaCfg.speed, aaCfg.scale = C.aa_amp or 28, C.aa_speed or 12, STATE_SCALE[sk]
    local mod = C.aa_mod; local msig = MODS_PRESET[mod] and (mod .. "|" .. tostring(C.aa_amp)) or mod
    if msig ~= S.modSig then S.modSig = msig; setModifier(mod) end
    if C.ds_on then
        local inv, lim = desyncDecide(now, tickN, sk, hot, flick)
        if now < LEAK.calUntil then inv, lim = math.floor(tickN / 16) % 2 == 0, 58 end
        apA("override_body_yaw", true); apA("override_inverter", inv); AA_DIAG.lastDesyncSide = inv and "inverted" or "normal"
        apA("override_desync_limits", lim, lim)
    else apA("override_body_yaw", false) end
    if C.ext_on then
        local pct = C.ext_pct or 40
        if C.ext_mode == "Flip with side" then pct = D.inv and pct or -pct elseif C.ext_mode == "Random" then local a = math.abs(pct); pct = irand(-a, a) end
        apA("override_extended_angles_enabled", true); apA("override_extended_angles", clamp(pct, -100, 100)); S.extOn = true
    elseif S.extOn then S.extOn = false; apA("override_extended_angles_enabled", nil); apA("override_extended_angles", nil) end
    chokeTick(tickN, sk)
    local tp = K("k_tp"); if tp and not S.lastTp then A("force_teleport") end; S.lastTp = tp
    if C.def_auto and hot and not D.target and S.enemN > 0 and (now - D.lastDef) > (C.def_cd or 2) then
        local ok, ch = pcall(rage.is_double_tap_charged); if ok and ch then D.lastDef = now; R("shift_ticks") end
    end
end

local function setCrouch(on)
    if on == S.crouch then return end; S.crouch = on
    pcall(function() VIM:SendKeyEvent(on, Enum.KeyCode.LeftControl, false, game) end)
end

local AS = { want = false, since = nil, holdUntil = 0, coolUntil = 0, ready = true, shootable = false, hum = nil, walk = nil }

local function localCharacter()
    local lp = Players.LocalPlayer
    return lp and lp.Character
end

local function brakeNow(factor)
    local char = localCharacter(); if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart"); if not root then return end
    local v = root.AssemblyLinearVelocity
    if v.X * v.X + v.Z * v.Z < 0.04 then return end
    root.AssemblyLinearVelocity = Vector3.new(v.X * factor, v.Y, v.Z * factor)
end

local function freezeWalk()
    local char = localCharacter(); if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid"); if not hum then return end
    if AS.hum ~= hum then AS.hum, AS.walk = hum, nil end
    local ws = hum.WalkSpeed
    if ws > 0 then AS.walk = ws; hum.WalkSpeed = 0 end
end

local function restoreWalk()
    local hum, walk = AS.hum, AS.walk
    AS.walk = nil
    if hum and walk then pcall(function() if hum.WalkSpeed == 0 then hum.WalkSpeed = walk end end) end
end

local function autoStopRelease()
    AS.want, AS.since = false, nil
    S.stopKeys = false
    restoreWalk()
    setCrouch(false)
end

-- Can the current weapon fire at all? (knife, grenade, empty, reloading -> no stop)
local function weaponReady()
    local ok, w = pcall(weapon.get_active)
    if not ok or type(w) ~= "table" then return true end
    if w.is_reloading == true then return false end
    if type(w.ammo) == "number" and w.ammo <= 0 and (tonumber(w.max_ammo) or 0) > 0 then return false end
    local n = string.lower(tostring(w.name or "") .. " " .. tostring(w.type or ""))
    return not has(n, "knife", "grenade", "flash", "smoke", "molotov", "decoy", "bomb", "c4", "melee")
end

-- Is there somebody we could damage right now? Does not depend on rage.get_target,
-- which stays empty while we are too inaccurate to shoot (i.e. while running).
local function hasShot(dmg)
    local need = (S.hcNeed or 0) + 25
    local tgt = D.target
    if tgt then
        local ok, hc = pcall(function() return tonumber(tgt.hitchance) end)
        return not (ok and hc and hc >= need and need < 100)
    end
    for i = 1, S.enemN do
        local plr = ENEM[i]
        local st = ST[slotKey(plr)]
        local best = st and st.best or 0
        if best > 0 then
            if best >= dmg then return true end
            local okHp, hp = pcall(entity.get_player_health, plr)
            if best >= ((okHp and tonumber(hp)) or dmg) then return true end
        end
    end
    return false
end

local function autoStopTick(tickN, now)
    if not (C.autostop and C.rage_on) or typingNow() then
        if AS.want or AS.walk then autoStopRelease() end
        return
    end
    local okG, grounded = pcall(movement.is_grounded)
    if okG and grounded == false then autoStopRelease(); return end

    if tickN % 8 == 1 then AS.ready = weaponReady() end
    if tickN % 2 == 0 or D.target then AS.shootable = AS.ready and hasShot(S.minDmg or 1) end
    if AS.shootable then AS.holdUntil = now + 0.18 end

    local want = AS.ready and now < AS.holdUntil and now >= AS.coolUntil
    if want then
        AS.since = AS.since or now
        if now - AS.since > (C.stop_max or 15) / 10 then
            AS.coolUntil, want = now + 0.6, false
        end
    end
    if not want then
        if AS.want or AS.walk then autoStopRelease() end
        return
    end

    AS.want = true
    local mode = C.stop_mode or "Hard"
    S.stopKeys = mode == "Keys"
    if mode == "Hard" then pcall(freezeWalk); pcall(brakeNow, 0)
    else
        restoreWalk()
        if mode == "Brake" then pcall(brakeNow, 0.12) end
    end
    setCrouch(C.stop_crouch == true)
end

-- After a shot: give movement back for a moment so you can peek and hide.
local function autoStopShot()
    local free = (C.stop_release or 35) / 100
    AS.since = nil
    if free > 0 then AS.coolUntil = os.clock() + free end
end

local X = { dtNext = 0, lcLast = -99 }
local function exploitTick(tickN, now)
    if not (C.lc_break and C.aa_on and C.fl_on) or tickN % 2 ~= 0 then return end
    if now - X.lcLast < (C.lc_cd or 800) / 1000 or not (D.exposed or (now - D.exposedAt) < 0.35) then return end
    local okS, sp = pcall(movement.get_speed)
    if not (okS and type(sp) == "number" and sp >= (C.lc_speed or 14)) then return end
    local okC, choking = pcall(aa.is_fake_lag_choking)
    if okC and choking == true then X.lcLast = now; A("force_teleport") end
end
local function dtAssist(shot)
    if not C.dt_assist then return end
    local now = os.clock(); if now < X.dtNext or (shot and shot.hc and shot.hc < (C.dt_hc or 60)) then return end
    local okC, charged = pcall(rage.is_double_tap_charged); if not (okC and charged == true) then return end
    local okA, active = pcall(rage.is_double_tap_active); if okA and active == true then return end
    local okS, sp = pcall(movement.get_speed); if okS and type(sp) == "number" and sp > (C.dt_speed or 6) then return end
    X.dtNext = now + 0.6; R("shift_ticks", nil, true)
end

local M = { keys = {} }
local function setMoveKey(name, on)
    on = on == true; if (M.keys[name] == true) == on then return end; M.keys[name] = on
    local kc = Enum.KeyCode[name]; if kc then pcall(function() VIM:SendKeyEvent(on, kc, false, game) end) end
end
local function releaseMoveKeys() for name, down in pairs(M.keys) do if down then setMoveKey(name, false) end end end
-- "Keys" stop method: tap the opposite direction while we still have speed.
local function movementTick()
    if not S.stopKeys then releaseMoveKeys(); return end
    local okV, vel = pcall(movement.get_velocity); local cam = workspace.CurrentCamera
    if not (okV and typeof(vel) == "Vector3" and cam) then releaseMoveKeys(); return end
    local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
    local f = vel.X * look.X + vel.Z * look.Z
    local r = vel.X * right.X + vel.Z * right.Z
    setMoveKey("S", f > 2.5); setMoveKey("W", f < -2.5); setMoveKey("A", r > 2.5); setMoveKey("D", r < -2.5)
end

local function miscTick()
    local sig = tostring(C.ct_on) .. "|" .. tostring(C.ct_text) .. "|" .. tostring(C.ct_mode) .. "|" .. tostring(C.ct_speed)
    if sig ~= S.ctSig then
        S.ctSig = sig
        if not C.ct_on then pcall(clantag.reset)
        else local txt = tostring(C.ct_text or ""); if txt == "" then txt = "gid.lua" end
            pcall(clantag.set, string.sub(txt, 1, 32), string.lower(tostring(C.ct_mode)), (C.ct_speed or 300) / 1000) end
    end
    local hsig = tostring(C.hs_on) .. "|" .. tostring(C.hs_name) .. "|" .. tostring(C.hs_vol) .. "|" .. tostring(C.hs_pitch)
    if hsig ~= S.hsSig then
        S.hsSig = hsig
        if C.hs_on then pcall(sounds.override_hitsound, C.hs_name, (C.hs_vol or 100) / 100, (C.hs_pitch or 100) / 100)
        else pcall(sounds.reset_hitsound) end
    end
    local ksig = tostring(C.kl_on) .. "|" .. tostring(C.kl_name)
    if ksig ~= S.klSig then
        S.klSig = ksig
        if C.kl_on then pcall(sounds.override_killsound, C.kl_name, 1.0, 1.0) else pcall(sounds.reset_killsound) end
    end
end

local function trackBind(key, state, label)
    local prev = prevBind[key]; prevBind[key] = state
    if prev ~= nil and prev ~= state then toast("gid.lua", label .. ": " .. (state and "ON" or "OFF"), 1.0) end
end

local function profilePhase(name, started)
    local perf = AIM_DIAG.perf
    if not perf then return end
    perf.phases = perf.phases or {}
    local item = perf.phases[name]
    if not item then item = { total = 0, samples = 0, max = 0, last = 0 }; perf.phases[name] = item end
    local elapsed = (os.clock() - started) * 1000
    item.last = elapsed
    item.total = item.total + elapsed
    item.samples = item.samples + 1
    if elapsed > item.max then item.max = elapsed end
end

local function onTick()
    local tickN = S.tc + 1; S.tc = tickN; local now = os.clock()
    if tickN - S.poll >= 4 then S.poll = tickN; pollCfg() end
    pollBinds()

    local lpl = entity.get_local_player()
    local okA, alive = pcall(entity.is_alive, lpl)
    if not (okA and alive) then autoStopRelease(); releaseMoveKeys(); D.lastHp = nil; return end

    local okT, tgt = pcall(rage.get_target); D.target = okT and tgt or nil
    if AIM_DIAG.statusLabel and now - AIM_DIAG.statusUpdated >= 0.25 then
        AIM_DIAG.statusUpdated = now
        local targetState = D.target and "TARGET" or "NO TARGET"
        local fireAge = AIM_DIAG.lastShotAt > 0 and string.format("%.1fs", now - AIM_DIAG.lastShotAt) or "never"
        AIM_DIAG.statusLabel.Text = string.format("AIM %s / %s / HC %d / S:%d H:%d M:%d / %s / %s",
            C.rage_on and "ON" or "OFF", targetState, S.hcNeed or 0, AIM_DIAG.shots, AIM_DIAG.hits,
            AIM_DIAG.misses, tostring(AIM_DIAG.last), fireAge)
    end
    local okE, eye = pcall(client.eye_position); D.eye = (okE and typeof(eye) == "Vector3") and eye or nil

    local phaseStarted = os.clock()
    refreshServerInfo()
    if tickN - (S.enemyRefreshTick or 0) >= 2 then
        S.enemyRefreshTick = tickN
        refreshEnemies()
    end
    profilePhase("scan", phaseStarted)
    if tickN % 8 == 1 or not S.group then S.group = weaponGroup() end
    if S.group ~= HCB.group then HCB.group, HCB.bump, HCB.rate = S.group, 0, 0; S.rageSig = nil end

    if C.rage_on then
        if S.rageState ~= true then
            local enabled = R("override_enabled", true)
            S.rageState = enabled and true or nil
            if enabled then S.rageSig = nil end
        end
        if S.tc % 64 == 0 then S.selSent, S.baimSent, S.safeSent = nil, nil, nil end
        if S.selSent ~= C.target then S.selSent = C.target; R("override_target_selection", C.target) end
        local dmg, hc = computeBase(); local gmask = hitboxMask()
        applyGlobalRage(dmg, hc, gmask)
        local fb, fs = K("k_baim"), K("k_safe")
        if S.baimSent ~= fb then S.baimSent = fb; R("override_force_baim", fb) end
        if S.safeSent ~= fs then S.safeSent = fs; R("override_force_safe_point", fs) end

        local mode = C.res_mode
        local rsig = tostring(C.res_on) .. mode .. tostring(C.res_baim)
        if rsig ~= S.resSig then
            S.resSig = rsig; pcall(plist.reset_all)
            for _, s in pairs(ST) do s.applied, s.forced, s.baimApplied, s.safeApplied, s.mdApplied, s.hbMask, s.prioApplied, s.gated = nil, nil, nil, nil, nil, nil, nil, nil end
            R("set_resolver_enabled", C.res_on)
            local nativeMode = (mode == "Brute-force") and "Brute-force" or ((mode == "Freestanding") and "Freestanding" or "Adaptive")
            R("set_resolver_mode", nativeMode)
            R("set_resolver_baim_after_misses", mode == "Smart" and 0 or (C.res_baim or 2))
        end
        S.customRes = (C.res_on == true)
        phaseStarted = os.clock()
        S.btAny = false
        for i = 1, S.enemN do
            local plr = ENEM[i]; local slot = slotKey(plr); local st = getST(slot)
            if S.customRes then resolveEnemy(plr, st, tickN, now) end
            perPlayerRage(plr, slot, st, dmg, tickN, now, gmask)
        end
        commitBacktrack()
        profilePhase("target_logic", phaseStarted)
    elseif S.rageState ~= false then
        local disabled = R("override_enabled", false)
        S.rageState = disabled and false or nil
        S.selSent, S.baimSent, S.safeSent = nil, nil, nil
        S.customRes = false
        pcall(plist.reset_all)
        S.resSig = nil
    end

    phaseStarted = os.clock()
    aaTick(lpl, tickN, now); exploitTick(tickN, now); autoStopTick(tickN, now); movementTick()
    if C.re_leak and C.aa_on and C.ds_on then leakSample(lpl, tickN) end
    profilePhase("movement_aa", phaseStarted)
    if tickN % 8 == 0 then
        phaseStarted = os.clock(); miscTick(); profilePhase("misc", phaseStarted)
    end

    trackBind("mindmg", K("k_mindmg"), "Min damage override")
    trackBind("baim", K("k_baim"), "Force baim")
    trackBind("safe", K("k_safe"), "Force safe point")
    trackBind("tp", K("k_tp"), "Flush / teleport")
end

AIM_DIAG.perf = {
    startedAt = os.clock(),
    totalMs = 0,
    samples = 0,
    lastMs = 0,
    maxMs = 0,
    avgMs = 0,
    label = nil,
    phaseLabel = nil,
    phases = {},
}

events.on_tick(function()
    local started = os.clock()
    local ok, err = pcall(onTick)
    local elapsed = (os.clock() - started) * 1000
    AIM_DIAG.perf.lastMs = elapsed
    AIM_DIAG.perf.totalMs = AIM_DIAG.perf.totalMs + elapsed
    AIM_DIAG.perf.samples = AIM_DIAG.perf.samples + 1
    if elapsed > AIM_DIAG.perf.maxMs then AIM_DIAG.perf.maxMs = elapsed end

    local now = os.clock()
    if now - AIM_DIAG.perf.startedAt >= 1 then
        AIM_DIAG.perf.avgMs = AIM_DIAG.perf.samples > 0 and AIM_DIAG.perf.totalMs / AIM_DIAG.perf.samples or 0
        if AIM_DIAG.perf.label then
            AIM_DIAG.perf.label.Text = string.format(
                "Script tick: avg %.2f ms  |  peak %.2f ms  |  last %.2f ms  |  players %d",
                AIM_DIAG.perf.avgMs, AIM_DIAG.perf.maxMs, AIM_DIAG.perf.lastMs, S.enemN or 0
            )
        end
        if AIM_DIAG.perf.phaseLabel then
            local names = { "scan", "target_logic", "movement_aa", "misc" }
            local parts = {}
            for i = 1, #names do
                local name = names[i]
                local item = AIM_DIAG.perf.phases[name]
                if item and item.samples > 0 then
                    parts[#parts + 1] = string.format("%s %.2f/%.2f ms", name, item.total / item.samples, item.max)
                end
            end
            AIM_DIAG.perf.phaseLabel.Text = "Phase avg/peak: " .. (#parts > 0 and table.concat(parts, " | ") or "collecting...")
        end
        AIM_DIAG.perf.startedAt = now
        AIM_DIAG.perf.totalMs = 0
        AIM_DIAG.perf.samples = 0
        AIM_DIAG.perf.maxMs = 0
        for _, item in pairs(AIM_DIAG.perf.phases) do
            item.total, item.samples, item.max = 0, 0, 0
        end
    end
    if not ok then fault("tick", err) end
end)

local eventLogAt = {}
local function dumpEvent(tag, e)
    local now = os.clock()
    if now - (eventLogAt[tag] or -10) < 1 then return end
    eventLogAt[tag] = now
    local text = tostring(e)
    if type(e) == "table" then
        local parts = {}
        for k, v in pairs(e) do parts[#parts + 1] = tostring(k) .. "=" .. tostring(v) end
        table.sort(parts); text = table.concat(parts, ", ")
    end
    pcall(client.error, "[gid][event] " .. tag .. ": " .. text)
end

local function parseMissKind(e)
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
local function dtBracket(slot, st, shot, e)
    if not (C.re_on and C.re_bracket and C.res_on and st and st.forced) then return false end
    local a = st.applied
    if not a or math.abs(a) < 12 or S.tc < (st.bracketCd or 0) or st.conf >= 0.85 then return false end
    local plr = e.player
    if plr == nil then
        for i = 1, S.enemN do if slotKey(ENEM[i]) == slot then plr = ENEM[i]; break end end
    end
    if plr == nil then return false end
    local okC, charged = pcall(rage.is_double_tap_charged)
    if not (okC and charged == true) then return false end
    st.bracketA, st.bracketUntil, st.bracketCd = -a, S.tc + 6, S.tc + 40
    shot.bracket = true
    if P("set", plr, "Override yaw offset", -a) then st.applied, st.leakUsed = -a, nil end
    local okA, active = pcall(rage.is_double_tap_active)
    if not (okA and active == true) then R("shift_ticks", nil, true) end
    return true
end

local function applyConfirmedHit(slot, shot)
    leakResult(shot, true)
    stats.hits = stats.hits + 1; AIM_DIAG.hits = AIM_DIAG.hits + 1; AIM_DIAG.last = "hit"; hcRecord("hit")
    if slot ~= nil then
        HURT_ACK[slot] = os.clock(); local st = getST(slot)
        st.misses, st.baimMiss, st.lcBoostUntil = 0, false, 0; st.hitStreak = (st.hitStreak or 0) + 1
        if shot and shot.custom and shot.off ~= nil then
            if C.res_learn then learn(st, shot.off, 2.0); recordSide(st, shot.off, true) end
            if C.res_lock then st.locks[shot.cls or st.cls] = { a = shot.off, t = os.clock() } end
            st.preferCustom = os.clock() + 25
        end
    end
end

client.set_event_callback("aim_fire", function(e)
    AIM_DIAG.shots = AIM_DIAG.shots + 1; AIM_DIAG.last = "shot"; AIM_DIAG.lastShotAt = os.clock()
    if type(e) ~= "table" then return end
    local slot = targetSlot(e); local st = slot ~= nil and ST[slot] or nil; local forced = st ~= nil and st.forced == true
    local shot = { t = os.clock(), hc = tonumber(e.hitchance), custom = forced, off = forced and st.applied or nil, cls = st and st.cls or 1, leak = forced and st.leakUsed or nil }
    if e.id ~= nil then SHOTS[e.id] = shot end; if slot ~= nil then LASTSHOT[slot] = shot end
    S.shotN = S.shotN + 1; if S.shotN % 24 == 0 then purgeShots() end; if not dtBracket(slot, st, shot, e) then dtAssist(shot) end; autoStopShot()
end)

local HITGROUP_NAMES = {
    [0] = "BODY", [1] = "HEAD", [2] = "CHEST", [3] = "STOMACH",
    [4] = "LEFT ARM", [5] = "RIGHT ARM", [6] = "LEFT LEG", [7] = "RIGHT LEG",
    [8] = "NECK"
}

local function hitlogName(e, slot)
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

local function hitlogWhere(e)
    local value = e.hitgroup_name or e.hitbox_name
    if type(value) == "string" and value ~= "" then return string.upper(value) end
    value = e.hitbox or e.hitgroup
    if type(value) == "string" and value ~= "" then return string.upper(value) end
    local numeric = tonumber(value)
    return HITGROUP_NAMES[numeric] or "BODY"
end

local function showHitlog(e, slot, damage)
    local name = hitlogName(e, slot)
    local health = tonumber(e.health_remaining or e.remaining_health or e.health)
    if damage > 100 or (health ~= nil and health <= 0) then
        toast("KILLED", name, 2.4)
        return
    end
    local hpText = health and tostring(math.max(0, math.floor(health))) or "?"
    local line = name .. " IN THE " .. hitlogWhere(e) .. " FOR " ..
        tostring(math.floor(damage)) .. " DAMAGE (" .. hpText .. " HEALTH LEFT)"
    toast("HIT", line, 2.0)
end

client.set_event_callback("player_hurt", function(e)
    if type(e) ~= "table" then dumpEvent("player_hurt", e); return end
    local lpl = entity.get_local_player()
    local mySlot = lpl and slotKey(lpl) or nil
    local attacker = e.attacker
    if attacker ~= nil then
        local attackerSlot = (type(attacker) == "number" or type(attacker) == "string") and attacker or slotKey(attacker)
        if attacker ~= lpl and attackerSlot ~= mySlot then return end
    end
    local damage = tonumber(e.damage) or 0
    if damage <= 0 then return end

    local victim = e.slot or e.victim or e.player or e.target
    local slot = (type(victim) == "number" or type(victim) == "string") and victim or (victim and slotKey(victim))
    local now = os.clock()
    local previousAck = slot ~= nil and HURT_ACK[slot] or nil
    if previousAck and now - previousAck <= 0.25 then return end

    local shot = slot ~= nil and LASTSHOT[slot] or nil
    if shot then LASTSHOT[slot] = nil end
    if shot and (shot.bracket or (slot ~= nil and ST[slot] and S.tc < (ST[slot].bracketUntil or 0))) then shot = nil end
    applyConfirmedHit(slot, shot)
    showHitlog(e, slot, damage)
end)

client.set_event_callback("aim_hit", function(e)
    if type(e) ~= "table" then dumpEvent("aim_hit", e); return end
    local slot = targetSlot(e)
    local now = os.clock()
    local damage = tonumber(e.damage) or 0
    if damage <= 0 then dumpEvent("aim_hit_without_damage", e); return end

    local previousAck = slot ~= nil and HURT_ACK[slot] or nil
    if previousAck and now - previousAck <= 0.25 then return end

    local shot = takeShot(e, slot)
    if C.res_strict_hurt and damage <= 0 then
        dumpEvent("aim_hit_unconfirmed", e)
        return
    end
    showHitlog(e, slot, damage)
    applyConfirmedHit(slot, shot)
end)

client.set_event_callback("aim_miss", function(e)
    if type(e) ~= "table" then dumpEvent("aim_miss", e); return end
    stats.misses = stats.misses + 1; AIM_DIAG.misses = AIM_DIAG.misses + 1
    local kind = parseMissKind(e)
    AIM_DIAG.reasons[kind] = (AIM_DIAG.reasons[kind] or 0) + 1; AIM_DIAG.last = "miss:" .. tostring(kind)
    RES_DIAG.misses = RES_DIAG.misses + 1; RES_DIAG.reasons[kind] = (RES_DIAG.reasons[kind] or 0) + 1; RES_DIAG.lastReason = tostring(kind)
    local plr = e.player or e.target; local slot = targetSlot(e); RES_DIAG.lastTarget = slot ~= nil and tostring(slot) or "unknown"
    local now = os.clock(); local shot = takeShot(e, slot)
    if kind == "death_local" then onHurt(now); return
    elseif kind == "death_target" then if slot ~= nil then ST[slot] = nil end; if plr ~= nil then P("reset", plr) end; return
    elseif kind == "spread" then hcRecord("spread"); return
    elseif kind == "occlusion" then return
    elseif kind == "lagcomp" then
        stats.lcBiasTicks = clamp(tonumber(e.rewind or e.delta) or 2, -8, 12)
        if slot ~= nil then local st = getST(slot); st.lcBoostUntil = now + 1.5; st.locks[st.cls] = nil end; return
    elseif kind == "unknown" then
        dumpEvent("aim_miss_unknown", e)
        return
    end
    hcRecord("resolver")
    leakResult(shot, false)
    if slot ~= nil then
        local st = getST(slot); st.misses = st.misses + 1; st.hitStreak = 0; st.bruteIdx = (st.bruteIdx % #BRUTE_SET) + 1
        if shot and shot.custom and shot.off ~= nil then banAngle(st, shot.off); st.lastMissA = shot.off; if C.res_learn then learn(st, shot.off, -1.3); recordSide(st, shot.off, false) end; st.locks[shot.cls or st.cls] = nil end
        local lim = C.res_baim; if C.res_on and lim > 0 and st.misses >= lim then st.baimMiss = true end
    end
end)

client.set_event_callback("round_start", function() resetTrackers(); D.bias, D.bad, D.lastHp, D.nextFlip = false, {}, nil, 0 end)

local KS = { "1", "sit down", "nice try", "gid.lua on top", "cfg issue" }; local lastKs = 0
client.set_event_callback("player_death", function(e)
    if type(e) ~= "table" then return end
    local lpl = entity.get_local_player(); local mySlot = slotKey(lpl)
    local function isMe(x) return x ~= nil and (x == lpl or x == mySlot) end
    if isMe(e.victim) then onHurt(os.clock())
    elseif isMe(e.attacker) and C.ks_on and os.clock() - lastKs > 1 then lastKs = os.clock(); pcall(chat.say, KS[math.random(1, #KS)]) end
    local vs = e.victim
    if vs ~= nil then
        local key = (type(vs) == "number" or type(vs) == "string") and vs or slotKey(vs)
        ST[key], HURT_ACK[key] = nil, nil
        if type(vs) ~= "number" and type(vs) ~= "string" then P("reset", vs) end
    end
end)

local DB_KEY = "gid_cfg_v34"
local CFG_PREFIX = "GID2:"
local LEGACY_PREFIX = "GIDCFG1:"
local cfgShare = SettingsUI.localSection:new_textbox("Share code", "Paste compact config here", "")
SettingsUI.nameBox = SettingsUI.cloud:new_textbox("Config name", "Give your config a name", "My config")
SettingsUI.codeBox = SettingsUI.cloud:new_textbox("Config code", "Paste or publish a code", "")
do
    local savedCode
    for _, key in ipairs({ "gid_cloud_last_code", "gid_cloud_last_code_backup", "gid_cloud_last_code_backup2" }) do
        local ok, value = DB_STORE.readSafe(key)
        if ok and type(value) == "string" and value ~= "" then savedCode = value; break end
    end
    if savedCode then
        SettingsUI.lastCode = savedCode
        pcall(SettingsUI.codeBox.set, SettingsUI.codeBox, savedCode, true)
    end
end
SettingsUI.cloud:new_label("Creator is your Roblox Username. Only the creator can update or delete their config.")

SettingsUI.interface:new_toggle("Interface animations", GIDUI.UI_SETTINGS.animations, function(value)
    GIDUI.SetAnimations(value)
end)
SettingsUI.interface:new_slider("Animation speed", 50, 180, GIDUI.UI_SETTINGS.speed, 0, "%", function(value)
    GIDUI.SetAnimationSpeed(value)
end)
SettingsUI.interface:new_slider("Menu scale", 70, 110, GIDUI.UI_SETTINGS.scale, 0, "%", function(value)
    GIDUI.SetScale(value)
end)
if GIDUI.IsDesktop then
    SettingsUI.interface:new_label("DESKTOP OPTIONS")
    SettingsUI.interface:new_toggle("Show watermark", GIDUI.UI_SETTINGS.watermarkVisible, function(value)
        GIDUI.SetWatermarkVisible(value)
    end)
    SettingsUI.interface:new_color("Custom accent", GIDUI.Theme.Accent, function(color)
        GIDUI.SetAccent(color)
    end)
else
    SettingsUI.interface:new_label("Watermark tap toggles the menu on touch devices.")
end
SettingsUI.interface:new_button("Center menu and watermark", function()
    GIDUI.MainFrame.Position = UDim2.fromScale(0.5, 0.5)
    local watermark = GIDUI.ScreenGui:FindFirstChild("Watermark")
    if watermark then watermark.Position = UDim2.fromOffset(14, 14) end
end)

local function safeConfigValue(v, depth)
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
            local c = safeConfigValue(x, depth + 1)
            if c ~= nil then out[k] = c end
        end
    end
    return out
end

local function collectCfg()
    local data = {}
    for k, h in pairs(cfg) do
        local ok, v = pcall(h.get, h)
        if ok then
            local c = safeConfigValue(v)
            if c ~= nil then data[k] = c end
        end
    end
    return data
end

local CFG_DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local function toBase36(n)
    n = math.floor(math.max(0, tonumber(n) or 0))
    if n == 0 then return "0" end
    local out = ""
    while n > 0 do
        local r = n % 36
        out = CFG_DIGITS:sub(r + 1, r + 1) .. out
        n = math.floor(n / 36)
    end
    return out
end

local function fromBase36(str)
    if type(str) ~= "string" or str == "" then return nil end
    local n = 0
    for i = 1, #str do
        local p = CFG_DIGITS:find(string.lower(str:sub(i, i)), 1, true)
        if not p then return nil end
        n = n * 36 + p - 1
    end
    return n
end

local function cfgEscape(str)
    return (tostring(str):gsub("([^%w%._%-~])", function(ch)
        return string.format("%%%02X", string.byte(ch))
    end))
end

local function cfgUnescape(str)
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

local CFG_KEYS, CFG_INDEX = {}, {}
for key in pairs(cfg) do CFG_KEYS[#CFG_KEYS + 1] = key end
table.sort(CFG_KEYS)
for i, key in ipairs(CFG_KEYS) do CFG_INDEX[key] = i end

local function cfgSchema(keys)
    keys = keys or CFG_KEYS
    local sig = 5381
    for i = 1, #keys do
        local key = keys[i]
        for j = 1, #key do
            sig = (sig * 33 + string.byte(key, j)) % 65521
        end
        sig = (sig * 33 + 1) % 65521
    end
    return toBase36(sig), toBase36(#keys)
end

-- Key list of 6.6.2, so configs and share codes saved by it still load.
local OLD_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute auto_baim autostop bad_time baim_air baim_hp boost_dmg boost_dt boost_hb boost_hc ct_mode ct_on ct_speed ct_text def_auto def_cd def_flick dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed ext_mode ext_on ext_pct fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_auto hc_max_bump hs_name hs_on hs_pitch hs_vol inv_mode inv_ticks k_baim k_boost k_invert k_mindmg k_safe k_tp kl_name kl_on ks_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg prio_lethal rage_on re_desync_poke re_lby_snap re_lc_rewind re_on re_phase_shift res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_crouch stop_style target wb_dmg wb_on", "%S+") do OLD_KEYS[#OLD_KEYS + 1] = key end

local V70_KEYS = {}
for key in string.gmatch("aa_amp aa_mod aa_on aa_pitch aa_speed aa_yaw antibrute auto_baim autostop bad_time baim_air baim_hp ct_mode ct_on ct_speed ct_text def_auto def_cd def_flick dmg_Other dmg_Pistol dmg_Sniper ds_air ds_calm ds_crouch ds_min ds_move ds_on ds_stand dt_assist dt_hc dt_speed ext_mode ext_on ext_pct fl_air fl_crouch fl_limit fl_min fl_mode fl_move fl_on fl_stand fl_var flip_max flip_min fs_flip hb_arms hb_chest hb_head hb_legs hb_pelvis hc_Other hc_Pistol hc_Sniper hc_auto hc_max_bump hs_name hs_on hs_pitch hs_vol inv_mode inv_ticks k_baim k_invert k_mindmg k_safe k_tp kl_name kl_on ks_on lc_break lc_cd lc_speed lethal_baim lethal_dmg mp_on mp_scale nospread ov_dmg prio_lethal rage_on re_desync_poke re_gate re_gate_margin re_lby_snap re_lc_rewind re_lead_trim re_on res_baim res_ban_t res_jit res_learn res_lock res_lock_t res_mode res_native_first res_on res_predict res_safe res_strict_hurt smart_hb stop_crouch stop_max stop_mode stop_release target wb_dmg wb_on", "%S+") do V70_KEYS[#V70_KEYS + 1] = key end

local function encodeCfgValue(v)
    local t = type(v)
    if t == "boolean" then return v and "b1" or "b0" end
    if t == "number" then return "n" .. string.format("%.10g", v) end
    if t == "string" then return "s" .. cfgEscape(v) end
    if t == "table" then
        local ok, raw = pcall(json.stringify, v)
        if ok and type(raw) == "string" then return "j" .. cfgEscape(raw) end
    end
    return nil
end

local function compactCfg(data)
    local sig, count = cfgSchema()
    local tokens = {}
    for i, key in ipairs(CFG_KEYS) do
        local value = data[key]
        if value ~= nil then
            local encoded = encodeCfgValue(value)
            if encoded then tokens[#tokens + 1] = toBase36(i) .. "=" .. encoded end
        end
    end
    return CFG_PREFIX .. sig .. ":" .. count .. " " .. table.concat(tokens, " ")
end

local function decodeCfgValue(raw)
    if type(raw) ~= "string" or #raw < 1 then return nil end
    local tag, body = raw:sub(1, 1), raw:sub(2)
    if tag == "b" then
        if body == "1" then return true elseif body == "0" then return false end
    elseif tag == "n" then
        local n = tonumber(body)
        if n and n == n and n ~= math.huge and n ~= -math.huge then return n end
    elseif tag == "s" then
        return cfgUnescape(body)
    elseif tag == "j" then
        local decoded = cfgUnescape(body)
        if not decoded then return nil end
        local ok, value = pcall(json.parse, decoded)
        if ok then return safeConfigValue(value) end
    end
    return nil
end

local function parseCompactCfg(raw)
    local sig, count, body = raw:match("^GID2:([%w]+):([%w]+)%s*(.*)$")
    if not sig then return nil, "bad header" end
    local expectedSig, expectedCount = cfgSchema()
    local keys = CFG_KEYS
    if sig ~= expectedSig or count ~= expectedCount then
        keys = nil
        for _, list in ipairs({ V70_KEYS, OLD_KEYS }) do
            local oldSig, oldCount = cfgSchema(list)
            if sig == oldSig and count == oldCount then keys = list; break end
        end
        if not keys then return nil, "config version mismatch" end
    end

    local data, accepted = {}, 0
    for token in body:gmatch("%S+") do
        local indexText, encoded = token:match("^([%w]+)=(.+)$")
        local index = fromBase36(indexText)
        local key = index and keys[index] or nil
        if key then
            local value = decodeCfgValue(encoded)
            if value ~= nil then data[key] = value; accepted = accepted + 1 end
        end
    end
    return data, accepted
end

local function applyCfg(data)
    if type(data) ~= "table" then return 0 end
    local applied = 0
    for k, v in pairs(data) do
        local h = cfg[k]
        if h then
            local c = safeConfigValue(v)
            if c ~= nil and pcall(h.set, h, c, true) then applied = applied + 1 end
        end
    end
    pollCfg()
    pollBinds()
    return applied
end

local function parseAnyCfg(raw)
    if type(raw) ~= "string" then return nil, "not text" end
    raw = raw:gsub("^%s+", ""):gsub("%s+$", "")
    if raw:sub(1, #CFG_PREFIX) == CFG_PREFIX then
        return parseCompactCfg(raw)
    end
    if raw:sub(1, #LEGACY_PREFIX) == LEGACY_PREFIX then
        raw = raw:sub(#LEGACY_PREFIX + 1)
    end
    local ok, payload = pcall(json.parse, raw)
    if not ok or type(payload) ~= "table" then return nil, "invalid json" end
    if payload.app == "gid.lua" and type(payload.settings) == "table" then
        return payload.settings
    end
    return payload.settings or payload
end

SettingsUI.configStorageKeys = {
    DB_KEY,
    "gid_cfg_v34_backup",
    "gid_cfg_v34_backup2",
    "gid_cfg_last_good",
}
SettingsUI.lastPersistedConfigCode = nil
SettingsUI.lastPersistenceAt = 0

SettingsUI.saveCfg = function(silent)
    local code = compactCfg(collectCfg())
    local snapshot = {
        compact = code,
        version = VERSION,
        saved_at = os.time(),
    }
    local verified = DB_STORE.writeCopies(SettingsUI.configStorageKeys, snapshot)
    if verified > 0 then
        SettingsUI.lastPersistedConfigCode = code
        SettingsUI.lastPersistenceAt = os.clock()
        if not silent then
            toast("gid.lua", "Saved config · " .. tostring(verified) .. " local copies", 1.6)
        end
        return true
    end
    if not silent then toast("gid.lua", "Save failed: database did not confirm the write", 2.0) end
    return false
end

SettingsUI.readSavedConfig = function()
    local function hasCompatibleSettings(candidate)
        if type(candidate) ~= "table" then return false end
        for key in pairs(candidate) do
            if cfg[key] ~= nil then return true end
        end
        return false
    end

    local keys = {
        DB_KEY,
        "gid_cfg_v34_backup",
        "gid_cfg_v34_backup2",
        "gid_cfg_last_good",
        "gid_cfg_v3",
    }
    for _, key in ipairs(keys) do
        local ok, stored = DB_STORE.readSafe(key)
        if ok and stored ~= nil then
            if type(stored) == "string" then
                local parsed = parseAnyCfg(stored)
                if hasCompatibleSettings(parsed) then return parsed, key end
            elseif type(stored) == "table" then
                if type(stored.compact) == "string" then
                    local parsed = parseAnyCfg(stored.compact)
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

SettingsUI.loadCfg = function(silent)
    local data, sourceKey = SettingsUI.readSavedConfig()
    if not data then
        if not silent then toast("gid.lua", "No local config · use Find cloud configs", 1.8) end
        return false
    end
    local n = applyCfg(data)
    local code = compactCfg(collectCfg())
    SettingsUI.lastPersistedConfigCode = code
    SettingsUI.lastPersistenceAt = os.clock()
    SettingsUI.saveCfg(true)
    if not silent then toast("gid.lua", "Loaded " .. tostring(n) .. " settings", 1.5) end
    return true
end

local function exportCfg()
    local code = compactCfg(collectCfg())
    local ok = pcall(cfgShare.set, cfgShare, code, true)
    toast("gid.lua", ok and ("Compact code ready (" .. #code .. " chars)") or "Export failed", 2.0)
end

local function importCfg()
    local okText, raw = pcall(cfgShare.get, cfgShare)
    if not okText or type(raw) ~= "string" or raw == "" then
        toast("gid.lua", "Paste a share code first", 1.5)
        return
    end
    local data, err = parseAnyCfg(raw)
    if not data then
        toast("gid.lua", "Invalid config: " .. tostring(err), 1.8)
        return
    end
    local n = applyCfg(data)
    toast("gid.lua", "Imported " .. tostring(n) .. " settings", 1.8)
end





SettingsUI.workerURL = "https://cfg.kupai4849.workers.dev"
SettingsUI.busy = false

SettingsUI.getLocalUsername = function()
    local player = Players.LocalPlayer
    if not player then return nil end
    local name = tostring(player.Name or "")
    if name == "" or name == "nil" then return nil end
    return name
end

SettingsUI.readFields = function()
    local okName, name = pcall(SettingsUI.nameBox.get, SettingsUI.nameBox)
    local okCode, code = pcall(SettingsUI.codeBox.get, SettingsUI.codeBox)
    if not okName or not okCode then return nil, nil, "Could not read cloud fields" end
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    code = tostring(code or ""):upper():gsub("%s+", "")
    if #name < 1 or #name > 40 then return nil, nil, "Config name must be 1-40 characters" end
    return name, code
end

SettingsUI.readCode = function()
    local ok, value = pcall(SettingsUI.codeBox.get, SettingsUI.codeBox)
    if not ok then return nil, "Could not read config code" end
    local code = tostring(value or ""):upper():gsub("%s+", "")
    if not code:match("^[A-Z0-9]+$") or #code < 3 or #code > 48 then
        return nil, "Enter a valid config code"
    end
    return code
end

SettingsUI.request = function(method, path, body)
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
        Url = SettingsUI.workerURL .. path,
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

SettingsUI.run = function(tag, callback)
    if SettingsUI.busy then toast("CLOUD", "A request is already running", 1.5); return end
    SettingsUI.busy = true
    task.spawn(function()
        local ok, err = pcall(callback)
        if not ok then
            fault("cloud." .. tag, err)
            toast("CLOUD", tag .. " failed: " .. tostring(err), 2)
        end
        SettingsUI.busy = false
    end)
end

SettingsUI.payload = function()
    local owner = SettingsUI.getLocalUsername()
    local name, _, fieldError = SettingsUI.readFields()
    if not owner then return nil, "Could not read LocalPlayer.Name" end
    if fieldError then return nil, fieldError end
    return { owner_username = owner, config_name = name, data = collectCfg() }
end

SettingsUI.publish = function()
    SettingsUI.run("publish", function()
        local payload, err = SettingsUI.payload()
        if not payload then toast("CLOUD", err, 1.8); return end
        local result, requestError = SettingsUI.request("POST", "/api/export", payload)
        if not result then toast("CLOUD", "Publish failed: " .. tostring(requestError), 2.2); return end
        if type(result.id) ~= "string" then toast("CLOUD", "Worker did not return a code", 2); return end
        SettingsUI.lastCode = result.id
        pcall(SettingsUI.codeBox.set, SettingsUI.codeBox, result.id, true)
        DB_STORE.writeCopies({ "gid_cloud_last_code", "gid_cloud_last_code_backup", "gid_cloud_last_code_backup2" }, result.id)
        local copied = false
        if type(setclipboard) == "function" then copied = pcall(setclipboard, result.id)
        elseif type(toclipboard) == "function" then copied = pcall(toclipboard, result.id) end
        toast("CLOUD", (copied and "Published & copied: " or "Published: ") .. result.id, 2.4)
        client.log("[gid][cloud] created code=" .. result.id .. " owner=" .. payload.owner_username .. " name=" .. payload.config_name)
    end)
end

SettingsUI.loadCode = function(code)
    code = tostring(code or ""):upper():gsub("%s+", "")
    if not code:match("^[A-Z0-9]+$") or #code < 3 or #code > 48 then
        toast("CLOUD", "Enter a valid config code", 1.8)
        return false
    end
    local result, err = SettingsUI.request("GET", "/cfg?id=" .. code)
    if not result then
        toast("CLOUD", "Load failed: " .. tostring(err), 2.2)
        return false
    end

    local payload = result.data or result.settings or result.config or result.payload or result
    if type(payload) == "string" then
        local parsed, parseError = parseAnyCfg(payload)
        if not parsed then toast("CLOUD", "Invalid config: " .. tostring(parseError), 2); return false end
        payload = parsed
    end
    if type(payload) == "table" and type(payload.compact) == "string" then
        local parsed, parseError = parseAnyCfg(payload.compact)
        if not parsed then toast("CLOUD", "Invalid config: " .. tostring(parseError), 2); return false end
        payload = parsed
    elseif type(payload) == "table" and type(payload.settings) == "table" then
        payload = payload.settings
    elseif type(payload) == "table" and type(payload.data) == "table" then
        payload = payload.data
    end
    if type(payload) ~= "table" then
        toast("CLOUD", "Config data is empty", 2)
        return false
    end

    local applied = applyCfg(payload)
    if applied <= 0 then
        toast("CLOUD", "Config has no settings compatible with this script", 2.2)
        return false
    end

    SettingsUI.lastCode = code
    pcall(SettingsUI.codeBox.set, SettingsUI.codeBox, code, true)
    pcall(SettingsUI.nameBox.set, SettingsUI.nameBox, tostring(result.config_name or "Imported config"), true)
    DB_STORE.writeCopies({ "gid_cloud_last_code", "gid_cloud_last_code_backup", "gid_cloud_last_code_backup2" }, code)
    SettingsUI.saveCfg(true)
    toast("CLOUD", "Loaded " .. tostring(result.config_name or code) .. " · " .. tostring(applied) .. " settings", 2.4)
    client.log("[gid][cloud] loaded code=" .. code .. " creator=" .. tostring(result.owner_username or "unknown") .. " settings=" .. tostring(applied))
    return true
end

SettingsUI.load = function()
    SettingsUI.run("load", function()
        local code, fieldError = SettingsUI.readCode()
        if not code then
            if SettingsUI.lastCode and SettingsUI.lastCode ~= "" then
                code = SettingsUI.lastCode
            else
                toast("CLOUD", "No code entered. Loading your cloud list...", 1.8)
                SettingsUI.findCloudConfigs(true)
                return
            end
        end
        SettingsUI.loadCode(code)
    end)
end

SettingsUI.cloudButtons = {}
SettingsUI.findCloudConfigs = function(alreadyBusy)
    local function fetchAndRender()
        local result, err = SettingsUI.request("GET", "/api/configs")
        if not result then toast("CLOUD", "List failed: " .. tostring(err), 2.2); return end
        local items = type(result.items) == "table" and result.items or {}
        local username = string.lower(SettingsUI.getLocalUsername() or "")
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
        for _, button in ipairs(SettingsUI.cloudButtons) do
            pcall(function() button:Destroy() end)
        end
        SettingsUI.cloudButtons = {}
        local limit = math.min(#selected, 20)
        for i = 1, limit do
            local item = selected[i]
            local configName = tostring(item.config_name or "Untitled")
            local code = tostring(item.id)
            local ownerText = item.owner_username and (" · " .. tostring(item.owner_username)) or ""
            local label = "Load " .. configName .. " · " .. code .. ownerText
            local button = SettingsUI.cloud:new_button(label, function()
                SettingsUI.run("load listed config", function()
                    SettingsUI.loadCode(code)
                end)
            end)
            if button then SettingsUI.cloudButtons[#SettingsUI.cloudButtons + 1] = button end
        end
        if #selected == 0 then
            toast("CLOUD", "No cloud configs found", 2)
        elseif #own == 0 then
            toast("CLOUD", "No configs by you · showing shared configs", 2.2)
        else
            toast("CLOUD", "Found " .. tostring(#own) .. " configs · choose one below", 2.2)
        end
        client.log("[gid][cloud] listed " .. tostring(#items) .. " configs; own=" .. tostring(#own))
    end
    if alreadyBusy then
        fetchAndRender()
    else
        SettingsUI.run("list", fetchAndRender)
    end
end

SettingsUI.update = function()
    SettingsUI.run("update", function()
        local owner = SettingsUI.getLocalUsername()
        local _, code, fieldError = SettingsUI.readFields()
        if not owner then toast("CLOUD", "Could not read LocalPlayer.Name", 1.8); return end
        if fieldError then toast("CLOUD", fieldError, 1.8); return end
        if not code:match("^[A-Z0-9]+$") or #code < 3 or #code > 48 then toast("CLOUD", "Enter a valid config code", 1.8); return end
        local payload, err = SettingsUI.payload()
        if not payload then toast("CLOUD", err, 1.8); return end
        local result, requestError = SettingsUI.request("PUT", "/cfg?id=" .. code, payload)
        if not result then toast("CLOUD", "Update failed: " .. tostring(requestError), 2.2); return end
        toast("CLOUD", "Updated " .. code, 2)
        client.log("[gid][cloud] updated code=" .. code .. " owner=" .. owner)
    end)
end

SettingsUI.delete = function()
    SettingsUI.run("delete", function()
        local owner = SettingsUI.getLocalUsername()
        local code, fieldError = SettingsUI.readCode()
        if not owner then toast("CLOUD", "Could not read LocalPlayer.Name", 1.8); return end
        if not code then toast("CLOUD", fieldError, 1.8); return end
        local result, err = SettingsUI.request("DELETE", "/cfg?id=" .. code .. "&owner=" .. owner)
        if not result then toast("CLOUD", "Delete failed: " .. tostring(err), 2.2); return end
        toast("CLOUD", "Deleted " .. code, 2)
        client.log("[gid][cloud] deleted code=" .. code .. " owner=" .. owner)
    end)
end


SettingsUI.cloud:new_button("Publish my config", SettingsUI.publish)
SettingsUI.cloud:new_button("Load config by code", SettingsUI.load)
SettingsUI.cloud:new_button("Update my config", SettingsUI.update)
SettingsUI.cloud:new_button("Delete my config", SettingsUI.delete)
SettingsUI.cloud:new_button("Find my cloud configs", SettingsUI.findCloudConfigs)
SettingsUI.cloud:new_label("If the local database is empty, find your saved cloud configs here. Only the creator can update or delete.")

SettingsUI.localSection:new_button("Save config", function() SettingsUI.saveCfg(false) end)
SettingsUI.localSection:new_button("Load config", function() SettingsUI.loadCfg(false) end)
SettingsUI.localSection:new_button("Export share code", exportCfg)
SettingsUI.localSection:new_button("Import share code", importCfg)
SettingsUI.localSection:new_label("Local auto-save is enabled. Multiple verified copies are kept in the database.")
AIM_DIAG.statusLabel = SettingsUI.debug:new_label("AIM monitor: waiting for first tick")
AIM_DIAG.perf.label = SettingsUI.debug:new_label("Script tick: collecting samples...")
AIM_DIAG.perf.phaseLabel = SettingsUI.debug:new_label("Phase avg/peak: collecting...")
SettingsUI.debug:new_label("Tick time measures this script callback only, not the full game FPS.")
sResExp:new_button("LEAK: calibrate now (8 s)", function()
    if not (C.aa_on and C.ds_on) then toast("LEAK", "Enable anti-aim and desync first", 2.5); return end
    LEAK.ch, LEAK.active, LEAK.announced = {}, nil, nil
    LEAK.calUntil = os.clock() + 8
    toast("LEAK", "Calibrating, stay alive for 8 s", 3)
end)
sResExp:new_button("LEAK: print report to console", function()
    client.log("[gid][leak] active=" .. (LEAK.active and READERS[LEAK.active].name or "none"))
    for i = 1, #READERS do
        local c = LEAK.ch[i]
        client.log(string.format("[gid][leak] %-14s samples=%d corr=%.2f hits=%d misses=%d", READERS[i].name,
            c and c.n or 0, c and c.corr or 0, c and c.hits or 0, c and c.misses or 0))
    end
    toast("LEAK", LEAK.active and ("Using " .. READERS[LEAK.active].name) or "No leak found yet", 3)
end)
SettingsUI.debug:new_button("Reset resolver / desync memory", function() resetTrackers(); D.bad, D.bias = {}, false; toast("gid.lua", "Memory reset", 1.2) end)
SettingsUI.debug:new_button("Dump UI flags to console", function()
    local ok, list = pcall(ui.list)
    if ok and type(list) == "table" then for i, p in ipairs(list) do client.log(tostring(i) .. " " .. tostring(p)) end end
end)
-- Configs and Settings are independent first-class navigation tabs.

SettingsUI.persistenceRunning = true
SettingsUI.startConfigAutosave = function()
    task.spawn(function()
        while SettingsUI.persistenceRunning do
            task.wait(10)
            if not SettingsUI.persistenceRunning then break end
            local ok, code = pcall(function() return compactCfg(collectCfg()) end)
            if ok and type(code) == "string" then
                local changed = code ~= SettingsUI.lastPersistedConfigCode
                local heartbeat = (os.clock() - SettingsUI.lastPersistenceAt) >= 60
                if changed or heartbeat then SettingsUI.saveCfg(true) end
            end
        end
    end)
end

client.set_event_callback("shutdown", function()
    SettingsUI.persistenceRunning = false
    pcall(function() SettingsUI.saveCfg(true) end)
    if GIDUI.SetCursorState then pcall(GIDUI.SetCursorState, false) end
    if GIDUI.ScreenGui then pcall(function() GIDUI.ScreenGui:Destroy() end) end
    if gidNotifyGui then pcall(function() gidNotifyGui:Destroy() end) end
    gidNotifyGui, gidNotifyStack = nil, nil
    pcall(autoStopRelease); pcall(releaseMoveKeys); pcall(plist.reset_all)
    A("reset"); R("reset"); pcall(sounds.reset_hitsound); pcall(sounds.reset_killsound); pcall(clantag.reset)
end)

SettingsUI.loadCfg(true)
if not SettingsUI.lastPersistedConfigCode then
    local ok, code = pcall(function() return compactCfg(collectCfg()) end)
    if ok then
        SettingsUI.lastPersistedConfigCode = code
        pcall(SettingsUI.saveCfg, true)
    end
    SettingsUI.lastPersistenceAt = os.clock()
end
SettingsUI.startConfigAutosave()

toast("gid.lua v" .. VERSION, "loaded", 2)
client.log("[gid] v" .. VERSION .. " loaded")

client.set_event_callback("shutdown", function()
    pcall(function()
        for name, down in pairs(M.keys) do
            if down then local kc = Enum.KeyCode[name]; if kc then VIM:SendKeyEvent(false, kc, false, game) end end
        end
    end)
end)
