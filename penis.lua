local VERSION = "4.16"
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
local gidNotifyGui, gidNotifyStack, gidNotifyOrder
gidNotifyOrder = 0

local function getViewportWidth()
    local width = 1280
    pcall(function()
        local camera = workspace.CurrentCamera
        if camera then width = camera.ViewportSize.X end
    end)
    return tonumber(width) or 1280
end

local function isTouchDevice()
    local ok, value = pcall(input.is_touch)
    return (ok and value == true) or getViewportWidth() < 700
end

local function toast(title, message, dur)
    local ok, err = pcall(function()
        local TweenService = game:GetService("TweenService")
        local core = game:GetService("CoreGui")

        if not gidNotifyGui or not gidNotifyGui.Parent then
            gidNotifyGui = Instance.new("ScreenGui")
            gidNotifyGui.Name = "GIDNotifications"
            gidNotifyGui.IgnoreGuiInset = true
            gidNotifyGui.ResetOnSpawn = false
            gidNotifyGui.DisplayOrder = 999998
            gidNotifyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            gidNotifyGui.Parent = core

            gidNotifyStack = Instance.new("Frame")
            gidNotifyStack.Name = "Stack"
            gidNotifyStack.AnchorPoint = Vector2.new(0.5, 0)
            gidNotifyStack.Position = UDim2.new(0.5, 0, 0.5, 30)
            local touch = isTouchDevice()
            local noticeWidth = math.max(240, math.min(420, getViewportWidth() - (touch and 24 or 40)))
            gidNotifyStack.Size = UDim2.fromOffset(noticeWidth, 0)
            gidNotifyStack.AutomaticSize = Enum.AutomaticSize.Y
            gidNotifyStack.BackgroundTransparency = 1
            gidNotifyStack.Parent = gidNotifyGui

            local layout = Instance.new("UIListLayout")
            layout.SortOrder = Enum.SortOrder.LayoutOrder
            layout.Padding = UDim.new(0, 4)
            layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
            layout.Parent = gidNotifyStack
        end

        gidNotifyOrder = gidNotifyOrder + 1
        local row = Instance.new("Frame")
        row.Name = "Notice"
        row.LayoutOrder = gidNotifyOrder
        local touch = isTouchDevice()
        row.Size = UDim2.new(1, 0, 0, touch and 34 or 27)
        row.BackgroundColor3 = Color3.fromRGB(31, 32, 35)
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        row.Parent = gidNotifyStack

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = row

        local outline = Instance.new("UIStroke")
        outline.Color = Color3.fromRGB(112, 115, 121)
        outline.Thickness = 1
        outline.Transparency = 1
        outline.Parent = row

        local heading = Instance.new("TextLabel")
        heading.BackgroundTransparency = 1
        heading.Position = UDim2.fromOffset(11, 0)
        heading.Size = UDim2.new(1, -22, 1, 0)
        heading.Font = Enum.Font.GothamMedium
        heading.TextSize = touch and 12 or 10
        heading.TextXAlignment = Enum.TextXAlignment.Left
        heading.TextColor3 = Color3.fromRGB(235, 236, 238)
        heading.TextTransparency = 1
        heading.TextTruncate = Enum.TextTruncate.AtEnd
        heading.RichText = true
        local function safeText(value)
            return tostring(value or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
        end
        local accent = safeText(title or "gid.lua"):upper()
        local bodyText = safeText(message or ""):upper()
        local accentColor = tostring(title):upper() == "KILLED" and "#E7B76B" or "#A8D9E8"
        heading.Text = '<font color="' .. accentColor .. '">' .. accent .. '</font>  ' .. bodyText
        heading.Parent = row

        local enterInfo = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        TweenService:Create(row, enterInfo, { BackgroundTransparency = 0.12 }):Play()
        TweenService:Create(outline, enterInfo, { Transparency = 0.35 }):Play()
        TweenService:Create(heading, enterInfo, { TextTransparency = 0 }):Play()

        task.delay(math.max(0.6, tonumber(dur) or 1.2), function()
            if not row or not row.Parent then return end
            local fade = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            local tweens = {
                TweenService:Create(row, fade, { BackgroundTransparency = 1 }),
                TweenService:Create(outline, fade, { Transparency = 1 }),
                TweenService:Create(heading, fade, { TextTransparency = 1 }),
            }
            for _, tween in ipairs(tweens) do tween:Play() end
            tweens[1].Completed:Wait()
            if row then row:Destroy() end
            if gidNotifyStack and gidNotifyStack.Parent and #gidNotifyStack:GetChildren() <= 1 then
                gidNotifyGui:Destroy()
                gidNotifyGui, gidNotifyStack = nil, nil
            end
        end)
    end)
    if not ok then
        pcall(notify, title, message, dur or 1.2, false)
        fault("notify", err)
    end
end

local Players = game:GetService("Players")
local VIM = game:GetService("VirtualInputManager")

local function showWelcomeSplash()
    local ok, err = pcall(function()
        preloadSplashAvatar()
        local TweenService = game:GetService("TweenService")
        local touch = isTouchDevice()
        local viewportWidth = getViewportWidth()
        local avatarSize = math.max(76, math.min(112, math.floor(viewportWidth * 0.22)))
        local screenGui = Instance.new("ScreenGui")
        screenGui.Name = "GIDWelcomeSplash"
        screenGui.IgnoreGuiInset = true
        screenGui.ResetOnSpawn = false
        screenGui.DisplayOrder = 999999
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
        avatar.Size = UDim2.fromOffset(avatarSize, avatarSize)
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
        title.TextSize = touch and 16 or 25
        title.TextScaled = touch
        title.TextWrapped = true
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
        creator.TextSize = touch and 10 or 12
        creator.TextScaled = touch
        creator.TextWrapped = true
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

local function keyDown(key)
    local norm = normalizeKeyName(key)
    if not norm then return false end

    local candidates = { norm, string.lower(norm), string.upper(norm) }
    for i = 1, #candidates do
        local k = candidates[i]
        local ok, down = pcall(input.is_key_down, k)
        if ok and down == true then return true end
    end

    local okCode, enumCode = pcall(function() return Enum.KeyCode[norm] end)
    if okCode and enumCode then
        local okU, isDown = pcall(function()
            return game:GetService("UserInputService"):IsKeyDown(enumCode)
        end)
        if okU and isDown == true then return true end
    end
    return false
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
        if ok then rawState, parsedKey, parsedMode = extractBindPayload(value) end
    end

    local mode = parsedMode or rt.mode or meta.mode or "Hold"
    rt.mode = mode
    local keyName = parsedKey or rt.lastKey or meta.defaultKey
    if parsedKey then rt.lastKey = parsedKey end

    local physDown = (not blocked) and keyDown(keyName) or false
    local active = false

    if rawState ~= nil then
        -- new_keybind handles its own selected key and mode; get() is the live active state.
        active = rawState == true and not blocked
        rt.toggled = active
        rt.prevRaw = rawState == true
    elseif mode == "Always" then
        active = true
    elseif mode == "Toggle" then
        if not blocked and physDown and not rt.prevRaw then
            rt.toggled = not rt.toggled
        end
        rt.prevRaw = physDown
        active = rt.toggled
    else
        active = not blocked and physDown
        rt.prevRaw = physDown
    end

    local pressed = active and not rt.prevActive
    local released = (not active) and rt.prevActive
    rt.prevActive = active

    BIND_EVENTS[key] = {
        active = active,
        pressed = pressed,
        released = released,
        mode = mode,
        key = parsedKey or (rawState ~= nil and "native" or keyName or ""),
    }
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

local tRage = menu.new_tab("gid | Rage", ICON)
local sRage = tRage:new_section("Ragebot", "Left")
local sWeap = tRage:new_section("Weapon configs", "Right")
local sOv = tRage:new_section("Overrides", "Left")
local sBoost = tRage:new_section("Boost / Auto stop", "Right")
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

addKb("k_boost", sBoost:new_keybind("Boost (hold)", "Hold", "V"), "Hold", "V")
add("boost_dmg", sBoost:new_slider("Boost min damage", 1, 100, 10, 0, " HP"))
add("boost_hc", sBoost:new_slider("Boost hitchance", 1, 100, 20, 0, "%"))
add("boost_hb", sBoost:new_combobox("Boost hitboxes", { "Head + Body", "Head Only", "Body Only", "All" }, "Head + Body"))
add("boost_dt", sBoost:new_toggle("Flush DT on boost press", false))
add("autostop", sBoost:new_toggle("Auto stop", true))
add("stop_crouch", sBoost:new_toggle("Crouch while stopping", false))
add("stop_style", sBoost:new_combobox("Auto stop style", { "Both", "Brake", "Keys" }, "Both"))

add("lc_break", sExp:new_toggle("Break lag-comp when peeking (auto teleport)", true))
add("lc_speed", sExp:new_slider("Min speed to teleport", 5, 60, 14, 0, ""))
add("lc_cd", sExp:new_slider("Teleport cooldown", 200, 3000, 800, 0, " ms"))
add("dt_assist", sExp:new_toggle("Manual DT second shot (only when menu DT is off)", false))
add("dt_hc", sExp:new_slider("DT min hitchance", 1, 100, 60, 0, "%"))
add("dt_speed", sExp:new_slider("DT max speed", 0, 40, 6, 0, ""))

local tAA = menu.new_tab("gid | AntiAim", ICON)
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

local tRes = menu.new_tab("gid | Resolver", ICON)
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
add("re_phase_shift", sResExp:new_slider("RTT phase lead ticks", 0, 24, 6, 0, "t"))
add("re_desync_poke", sResExp:new_toggle("Desync-window side inversion", true))
add("re_lby_snap", sResExp:new_toggle("LBY/desync delta snap", true))
add("re_lc_rewind", sResExp:new_toggle("Lagcomp backtrack exploit", true))

local tMisc = menu.new_tab("gid | Misc", ICON)
local sTag = tMisc:new_section("Clantag / Chat", "Left")
local sSnd = tMisc:new_section("Sounds", "Right")
local sCfg = tMisc:new_section("Config / Debug", "Right")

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
local AIM_DIAG = { shots = 0, hits = 0, misses = 0, last = "none", reasons = {} }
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
    rageSig = nil, rageState = nil, resSig = nil, lastBoost = false,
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

local function hitboxMask(boost)
    if boost then
        local m = C.boost_hb
        if m == "Head Only" then return 1 end
        if m == "Body Only" then return 6 end
        if m == "All" then return 31 end
        return 7
    end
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
    local pingMs = getPingMs()
    S.pingMs = pingMs
    if pingMs > 140 then hc = hc + 4 elseif pingMs > 100 then hc = hc + 2 end
    if C.hc_auto then hc = hc + HCB.bump end
    local ns = C.nospread and server.nospread == true
    if ns then hc = 1 end
    if K("k_mindmg") then dmg = C.ov_dmg end
    local boost = K("k_boost")
    if boost then dmg, hc = C.boost_dmg, C.boost_hc; if ns then hc = 1 end end
    hc = clamp(round(hc), 1, 100)
    S.hcNeed = hc
    return clamp(round(dmg), 1, 100), hc, boost
end

local function applyGlobalRage(dmg, hc, mask)
    local mp = C.mp_on and 1 or 0
    local scale = clamp(C.mp_scale or 90, 20, 100)
    local sig = (((scale * 2 + mp) * 32 + mask) * 128 + hc) * 128 + dmg
    if sig == S.rageSig then return end
    S.rageSig = sig
    local list = listForMask(mask)
    local sc = scale / 100
    R("override_min_damage", dmg); R("override_hitchance", hc)
    R("override_hitboxes", list); R("override_hitbox_priority", list)
    for i = 1, #list do
        local ok = pcall(rage.set_hitbox_config, list[i],
            { min_damage = dmg, hitchance = hc, multipoint = mp == 1, multipoint_scale = sc, scale = sc })
        if not ok then pcall(rage.set_hitbox_config, list[i], { min_damage = dmg, hitchance = hc, multipoint = mp == 1 }) end
    end
end

local function maskHas(m, bit) return math.floor(m / bit) % 2 == 1 end
local function maskAnd(a, b)
    local r = 0
    for i = 0, 4 do local bit = 2 ^ i; if maskHas(a, bit) and maskHas(b, bit) then r = r + bit end end
    return r
end

local function policyMask(st, wantBaim)
    local m = 31
    if st.air then m = 6 elseif st.cls == 2 then m = ((st.conf or 0.5) >= 0.7) and 7 or 6 end
    if st.misses >= 2 or (st.jitter and not st.periodic) or wantBaim then m = maskAnd(m, 6) end
    return m
end

local function setBacktrackFor(plr, enabled)
    local on = enabled == true
    if type(SetBacktrackEnabled) == "function" then pcall(SetBacktrackEnabled, on) end
    R("set_backtrack_enabled", on)
    if plr ~= nil then P("set", plr, "Backtrack", on) end
end

local function perPlayerRage(plr, slot, st, baseDmg, tickN, now, globalMask)
    local hp = tonumber(try("hp", entity.get_player_health, plr)) or 100
    local off = type(slot) == "number" and slot or 0
    if (tickN + off) % 4 == 0 then
        local okG, gr = pcall(movement.is_grounded, plr)
        st.air = okG and gr == false
        st.cls = st.air and 3 or ((pcall(movement.get_speed, plr) and 2) or 1)
        if D.eye and (C.lethal_baim or C.wb_on or C.prio_lethal) then
            local okH, hd, hw = pcall(rage.get_damage, D.eye, plr, "head")
            local okB, bd, bw = pcall(rage.get_damage, D.eye, plr, "chest")
            hd, bd = (okH and type(hd) == "number") and hd or 0, (okB and type(bd) == "number") and bd or 0
            st.bodyLethal = bd >= hp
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
    if st.mdApplied ~= dmg then st.mdApplied = dmg; P("set", plr, "Override min damage", dmg) end

    local wantBaim = (C.res_on and st.baimMiss) or (C.auto_baim and hp <= (C.baim_hp or 40))
        or (C.lethal_baim and st.bodyLethal) or (C.baim_air and st.air)
    wantBaim = wantBaim == true
    if st.baimApplied ~= wantBaim then st.baimApplied = wantBaim; P("set", plr, "Override prefer body aim", wantBaim and "Force" or "-") end

    local wantSafe = (C.res_safe and C.res_on and (st.jitter or (st.conf or 0.5) < 0.45) and st.misses >= 1) == true
    if st.safeApplied ~= wantSafe then st.safeApplied = wantSafe; P("set", plr, "Override safe point", wantSafe and "Force" or "-") end

    local mask = globalMask
    if C.smart_hb then mask = maskAnd(globalMask, policyMask(st, wantBaim)); if mask == 0 then mask = globalMask end end
    if st.hbMask ~= mask and (C.smart_hb or st.hbMask ~= nil) then st.hbMask = mask; P("set", plr, "Override hitboxes", listForMask(mask)) end

    local wantPrio = (C.prio_lethal and (st.bodyLethal or hp <= 30)) == true
    if wantPrio ~= (st.prioApplied == true) then st.prioApplied = wantPrio; P("set", plr, "High priority", wantPrio) end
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
end
local function fallbackUnbanned(st, list)
    for i = 1, #list do if not isBanned(st, list[i]) then return list[i] end end
    st.bans = {}; return list[1]
end
local function trackSide(st, tickN, d)
    local side = (d > 6) and 1 or ((d < -6) and -1 or 0)
    st.hist[#st.hist + 1] = { t = tickN, d = d, side = side }
    if #st.hist > 32 then table.remove(st.hist, 1) end
    if side ~= 0 then
        if st.lastSide ~= 0 and side ~= st.lastSide then st.flips[#st.flips + 1] = tickN; st.lastFlipTick = tickN end
        st.lastSide = side
    end
    while st.flips[1] and tickN - st.flips[1] > 64 do table.remove(st.flips, 1) end
    local n = #st.flips; st.jitter = n >= 4; st.periodic = false
    if n >= 4 then
        local sum, mn, mx = 0, math.huge, 0
        for i = 2, n do local g = st.flips[i] - st.flips[i - 1]; sum = sum + g; if g < mn then mn = g end; if g > mx then mx = g end end
        if mx - mn <= 1 then st.periodic = true; st.period = sum / (n - 1) end
    end
end
local function predictSide(st, tickN)
    if not st.periodic or st.period < 1 or st.lastSide == 0 then return nil end
    local lead = C.re_on and (C.re_phase_shift or 6) or clamp(round((S.pingMs or 75) / 1000 * 64), 0, 24)
    local nf = math.max(0, math.floor((tickN + lead - st.lastFlipTick) / st.period + 1e-6))
    return (nf % 2 == 0) and st.lastSide or -st.lastSide
end
local function updateConf(st)
    local c = 0.55 + math.min(st.hitStreak or 0, 3) * 0.12 - st.misses * 0.22
    if st.jitter then c = c - (st.periodic and 0.08 or 0.3) end
    if st.forced and st.cur ~= nil and (st.sc[banKey(st, st.cur)] or 0) > 1 then c = c + 0.15 end
    st.conf = clamp(c, 0, 1)
end
local function exploitAngle(st, tickN, now)
    local d = st.d or 58
    local side = d >= 0 and 1 or -1
    local mag = clamp(math.abs(d), 24, 86)
    local pred = C.res_predict and predictSide(st, tickN) or nil
    if pred then side = pred end
    if C.re_desync_poke and (st.choked > 0 or st.misses >= 1) and st.misses % 2 == 1 then side = -side end
    if C.re_lby_snap and math.abs(st.lbyDelta or 0) > 25 then
        local lbySide = (st.lbyDelta >= 0) and 1 or -1
        side = (st.misses >= 2) and -lbySide or lbySide
        mag = clamp(math.max(mag, math.abs(st.lbyDelta) * 0.75), 29, 86)
    end
    if C.re_lc_rewind and now < (st.lcBoostUntil or 0) then mag = 86; side = -side end
    return fallbackUnbanned(st, { side * mag, -side * mag, side * 58, -side * 58, side * 86, -side * 86, 0 })
end
local function smartPick(st, tickN, now)
    if C.res_mode == "Exploit-Phase" and C.re_on then return exploitAngle(st, tickN, now) end
    local d = st.d or 58; local side = d >= 0 and 1 or -1
    local pred = C.res_predict and predictSide(st, tickN) or nil
    if pred then side = pred end
    local mag = clamp(math.abs(d), 18, 86); local n = 0
    n = n + 1; CANDS[n] = side * mag; n = n + 1; CANDS[n] = -side * mag
    for i = 1, #SMART_MAGS do local m = SMART_MAGS[i]; n = n + 1; CANDS[n] = side * m; n = n + 1; CANDS[n] = -side * m end
    n = n + 1; CANDS[n] = 0
    local best, bestSc = nil, -math.huge
    for i = 1, n do
        local a = CANDS[i]
        if not isBanned(st, a) then
            local sgn = (a > 0) and 1 or ((a < 0) and -1 or 0)
            local sc = (sgn == side and 1.0 or 0) + (math.abs(a - side * mag) <= 6 and 0.8 or 0)
                + (sgn ~= 0 and sgn == st.nativeSide and 0.35 or 0) + ((st.lbyDelta or 0) * a > 0 and 0.2 or 0)
                + (a == 0 and ((mag < 22) and 0.6 or -0.4) or 0) + (st.sc[banKey(st, a)] or 0) - math.abs(math.abs(a) - mag) * 0.004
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
        local prev = st.hist[#st.hist - 1]
        local histSide = (prev and prev.side ~= 0) and -prev.side or -s
        return fallbackUnbanned(st, { histSide * ((now < st.lcBoostUntil) and 86 or mag), histSide * 58, -histSide * 58, 0 })
    end
    if st.jitter and st.misses % 2 == 1 then s = -s end
    return fallbackUnbanned(st, { s * mag, -s * mag, s * 58, -s * 58, s * 29, -s * 29, 0, s * 86, -s * 86 })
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
    local mode = C.res_mode
    local lk = st.locks[st.cls]
    local lockOk = C.res_lock and mode ~= "Brute-force" and mode ~= "Opposite" and lk ~= nil
        and (now - lk.t) < (C.res_lock_t or 6) and (not st.jitter or (now - lk.t) < 1.2)
    local want = true
    if C.res_native_first then
        want = lockOk or st.misses >= 1 or now < (st.preferCustom or 0)
            or (C.res_predict and st.jitter and st.periodic) or (mode == "Exploit-Phase" and C.re_on)
    end
    if not want then
        if st.forced then st.forced, st.applied, st.cur = false, nil, nil; P("set", plr, "Force body yaw", false) end
        return
    end
    local angle = lockOk and lk.a or ((mode == "Smart" or mode == "Adaptive" or mode == "Exploit-Phase") and smartPick(st, tickN, now) or pickAngle(st, mode, now))
    st.cur = angle
    if not st.forced then st.forced, st.applied = true, nil; P("set", plr, "Force body yaw", true) end
    if st.applied ~= angle then st.applied = angle; P("set", plr, "Override yaw offset", angle) end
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
    local needScan = headPos and tickN % 2 == 0 and (mode == "Adaptive" or mode == "Freestand" or C.def_auto or C.lc_break or C.res_mode == "Freestanding")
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
local function brakeNow()
    pcall(function()
        local root = Players.LocalPlayer and Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local v = root.AssemblyLinearVelocity
        if v.X * v.X + v.Z * v.Z < 0.25 then return end
        root.AssemblyLinearVelocity = Vector3.new(v.X * 0.12, v.Y, v.Z * 0.12)
    end)
end
local function autoStopTick()
    local want = false
    if C.autostop and C.rage_on and D.target and not typingNow() then
        local okG, grounded = pcall(movement.is_grounded)
        if okG and grounded ~= false then
            local th = D.target.hitchance
            want = (type(th) == "number" and th > 1.0001) and (th < math.min(100, (S.hcNeed or 0) + 20)) or true
        end
    end
    local style = C.stop_style or "Both"
    S.stopKeys = want and (style == "Keys" or style == "Both")
    if want and (style == "Brake" or style == "Both") then brakeNow() end
    setCrouch(want and C.stop_crouch == true)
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

local M = { keys = {}, strafeSide = false }
local function setMoveKey(name, on)
    on = on == true; if M.keys[name] == on then return end; M.keys[name] = on
    local kc = Enum.KeyCode[name]; if kc then pcall(function() VIM:SendKeyEvent(on, kc, false, game) end) end
end
local function releaseMoveKeys() for name, down in pairs(M.keys) do if down then setMoveKey(name, false) end end end
local function movementTick(tickN)
    if typingNow() then releaseMoveKeys(); return end
    local okG, grounded = pcall(movement.is_grounded); grounded = okG and grounded == true
    setMoveKey("Space", C.mv_bhop == true and keyDown("Space") and grounded)
    if C.mv_strafe == true and okG and not grounded then
        local okD, mx = pcall(input.get_mouse_delta); local dx = (okD and type(mx) == "number") and mx or 0
        if math.abs(dx) > 0.15 then M.strafeSide = dx > 0 elseif tickN % 5 == 0 then M.strafeSide = not M.strafeSide end
        setMoveKey("A", not M.strafeSide); setMoveKey("D", M.strafeSide)
    elseif not S.stopKeys then setMoveKey("A", false); setMoveKey("D", false) end
    local circle = K("k_circle")
    if circle then setMoveKey("W", true); local side = math.floor(tickN / 6) % 2 == 0; setMoveKey("A", side); setMoveKey("D", not side)
    elseif not S.stopKeys then setMoveKey("W", false) end
    local stopKeysHeld = keyDown("W") or keyDown("A") or keyDown("S") or keyDown("D")
    if ((C.mv_faststop == true and not stopKeysHeld) or (S.stopKeys == true and grounded)) and okG and not circle and not (C.mv_strafe and not grounded) then
        local okV, vel = pcall(movement.get_velocity); local cam = workspace.CurrentCamera
        if okV and typeof(vel) == "Vector3" and cam then
            local fl = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
            local fr = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
            if fl.Magnitude > 0 and fr.Magnitude > 0 then
                fl, fr = fl.Unit, fr.Unit; local f, r = vel:Dot(fl), vel:Dot(fr)
                setMoveKey("S", f > 2.5); setMoveKey("W", f < -2.5); setMoveKey("A", r > 2.5); setMoveKey("D", r < -2.5)
                if vel.Magnitude < 2 then releaseMoveKeys() end
            end
        end
    else setMoveKey("S", false); if not circle then setMoveKey("W", false) end end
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

local function onTick()
    local tickN = S.tc + 1; S.tc = tickN; local now = os.clock()
    if tickN - S.poll >= 4 then S.poll = tickN; pollCfg() end
    pollBinds()

    local lpl = entity.get_local_player()
    local okA, alive = pcall(entity.is_alive, lpl)
    if not (okA and alive) then setCrouch(false); releaseMoveKeys(); D.lastHp = nil; return end

    local okT, tgt = pcall(rage.get_target); D.target = okT and tgt or nil
    local okE, eye = pcall(client.eye_position); D.eye = (okE and typeof(eye) == "Vector3") and eye or nil

    refreshServerInfo(); refreshEnemies()
    if tickN % 8 == 1 or not S.group then S.group = weaponGroup() end
    if S.group ~= HCB.group then HCB.group, HCB.bump, HCB.rate = S.group, 0, 0; S.rageSig = nil end

    if C.rage_on then
        if S.rageState ~= true then S.rageState = true; S.rageSig = nil; R("override_enabled", true) end
        R("override_target_selection", C.target)
        local dmg, hc, boost = computeBase(); local gmask = hitboxMask(boost)
        applyGlobalRage(dmg, hc, gmask)
        R("override_force_baim", K("k_baim")); R("override_force_safe_point", K("k_safe"))
        if boost and not S.lastBoost and C.boost_dt then R("shift_ticks") end; S.lastBoost = boost

        local mode = C.res_mode
        local rsig = tostring(C.res_on) .. mode .. tostring(C.res_baim)
        if rsig ~= S.resSig then
            S.resSig = rsig; pcall(plist.reset_all)
            for _, s in pairs(ST) do s.applied, s.forced, s.baimApplied, s.safeApplied, s.mdApplied, s.hbMask, s.prioApplied = nil, nil, nil, nil, nil, nil, nil end
            R("set_resolver_enabled", C.res_on)
            local nativeMode = (mode == "Brute-force") and "Brute-force" or ((mode == "Freestanding") and "Freestanding" or "Adaptive")
            R("set_resolver_mode", nativeMode)
            R("set_resolver_baim_after_misses", mode == "Smart" and 0 or (C.res_baim or 2))
        end
        S.customRes = (C.res_on == true)
        for i = 1, S.enemN do
            local plr = ENEM[i]; local slot = slotKey(plr); local st = getST(slot)
            if S.customRes then resolveEnemy(plr, st, tickN, now) end
            perPlayerRage(plr, slot, st, dmg, tickN, now, gmask)
        end
    elseif S.rageState ~= false then
        S.rageState, S.customRes = false, false; R("override_enabled", false); pcall(plist.reset_all); S.resSig = nil
    end

    aaTick(lpl, tickN, now); exploitTick(tickN, now); autoStopTick(); movementTick(tickN)
    if tickN % 8 == 0 then miscTick() end

    trackBind("mindmg", K("k_mindmg"), "Min damage override (" .. tostring(C.ov_dmg) .. " HP)")
    trackBind("baim", K("k_baim"), "Force baim")
    trackBind("safe", K("k_safe"), "Force safe point")
    trackBind("tp", K("k_tp"), "Flush / teleport")
end

events.on_tick(function() local ok, err = pcall(onTick); if not ok then fault("tick", err) end end)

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

local function applyConfirmedHit(slot, shot)
    stats.hits = stats.hits + 1; AIM_DIAG.hits = AIM_DIAG.hits + 1; AIM_DIAG.last = "hit"; S.rageSig = nil; hcRecord("hit")
    if slot ~= nil then
        HURT_ACK[slot] = os.clock(); local st = getST(slot)
        st.misses, st.baimMiss, st.lcBoostUntil = 0, false, 0; st.hitStreak = (st.hitStreak or 0) + 1
        if shot and shot.custom and shot.off ~= nil then
            if C.res_learn then learn(st, shot.off, 2.0) end
            if C.res_lock then st.locks[shot.cls or st.cls] = { a = shot.off, t = os.clock() } end
            st.preferCustom = os.clock() + 25
        end
    end
end

client.set_event_callback("aim_fire", function(e)
    AIM_DIAG.shots = AIM_DIAG.shots + 1; AIM_DIAG.last = "shot"
    if type(e) ~= "table" then return end
    local slot = targetSlot(e); local st = slot ~= nil and ST[slot] or nil; local forced = st ~= nil and st.forced == true
    local shot = { t = os.clock(), hc = tonumber(e.hitchance), custom = forced, off = forced and st.applied or nil, cls = st and st.cls or 1 }
    if e.id ~= nil then SHOTS[e.id] = shot end; if slot ~= nil then LASTSHOT[slot] = shot end
    S.shotN = S.shotN + 1; if S.shotN % 24 == 0 then purgeShots() end; dtAssist(shot)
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
    if slot ~= nil then
        local st = getST(slot); st.misses = st.misses + 1; st.hitStreak = 0; st.bruteIdx = (st.bruteIdx % #BRUTE_SET) + 1
        if shot and shot.custom and shot.off ~= nil then banAngle(st, shot.off); if C.res_learn then learn(st, shot.off, -1.3) end; st.locks[shot.cls or st.cls] = nil end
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
local cfgShare = sCfg:new_textbox("Share code", "Paste compact config here", "")
local cloudWorkerUrl = sCfg:new_textbox("Cloudflare Worker URL", "https://your-worker.workers.dev", "")
local cloudConfigCode = sCfg:new_textbox("Cloud config code", "12-character code", "")

local function restoreCloudDetails()
    local ok, saved = pcall(database.read, "gid_cloud_refs")
    if not ok or type(saved) ~= "table" then return end
    if type(saved.url) == "string" then pcall(cloudWorkerUrl.set, cloudWorkerUrl, saved.url, true) end
    if type(saved.code) == "string" then pcall(cloudConfigCode.set, cloudConfigCode, saved.code, true) end
end

local function saveCloudDetails()
    local okUrl, url = pcall(cloudWorkerUrl.get, cloudWorkerUrl)
    local okCode, code = pcall(cloudConfigCode.get, cloudConfigCode)
    if not okUrl or not okCode then
        toast("CLOUD", "Could not read Worker fields", 1.6)
        return
    end
    local called, result = pcall(database.write, "gid_cloud_refs", {
        url = tostring(url or ""),
        code = tostring(code or "")
    })
    local ok = called and result ~= false
    if ok then
        local flushed, flushResult = pcall(database.flush)
        ok = flushed and flushResult ~= false
    end
    toast("CLOUD", ok and "Worker URL and code remembered" or "Could not save Worker details", 1.6)
end

restoreCloudDetails()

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
        if not KB[k] then
            local ok, v = pcall(h.get, h)
            if ok then
                local c = safeConfigValue(v)
                if c ~= nil then data[k] = c end
            end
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

local function cfgSchema()
    local sig = 5381
    for i = 1, #CFG_KEYS do
        local key = CFG_KEYS[i]
        for j = 1, #key do
            sig = (sig * 33 + string.byte(key, j)) % 65521
        end
        sig = (sig * 33 + 1) % 65521
    end
    return toBase36(sig), toBase36(#CFG_KEYS)
end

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
    if sig ~= expectedSig or count ~= expectedCount then return nil, "config version mismatch" end

    local data, accepted = {}, 0
    for token in body:gmatch("%S+") do
        local indexText, encoded = token:match("^([%w]+)=(.+)$")
        local index = fromBase36(indexText)
        local key = index and CFG_KEYS[index] or nil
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
        if h and not KB[k] then
            local c = safeConfigValue(v)
            if c ~= nil then
                local okSet, result = pcall(h.set, h, c, true)
                if okSet and result ~= false then applied = applied + 1 end
            end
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

local function saveCfg()
    local code = compactCfg(collectCfg())
    local called, result = pcall(database.write, DB_KEY, { compact = code })
    local ok = called and result ~= false
    if ok then
        local flushed, flushResult = pcall(database.flush)
        ok = flushed and flushResult ~= false
    end
    toast("gid.lua", ok and ("Saved compact config (" .. #code .. " chars)") or "Save failed", 1.5)
end

local function loadCfg(silent)
    local ok, data = pcall(database.read, DB_KEY)
    if not ok or data == nil then ok, data = pcall(database.read, "gid_cfg_v3") end
    if not ok or data == nil then
        if not silent then toast("gid.lua", "No saved config", 1.5) end
        return
    end
    if type(data) == "string" then
        local parsed, result = parseAnyCfg(data)
        if not parsed then
            if not silent then toast("gid.lua", "Saved config is invalid: " .. tostring(result), 1.5) end
            return
        end
        local n = applyCfg(parsed)
        if not silent then toast("gid.lua", "Loaded " .. tostring(n) .. " settings", 1.5) end
        return
    end
    if type(data) == "table" then
        if type(data.compact) == "string" then
            local parsed, result = parseAnyCfg(data.compact)
            if not parsed then
                if not silent then toast("gid.lua", "Saved config is invalid: " .. tostring(result), 1.5) end
                return
            end
            local n = applyCfg(parsed)
            if not silent then toast("gid.lua", "Loaded " .. tostring(n) .. " settings", 1.5) end
            return
        end
        local n = applyCfg(data.settings or data)
        if not silent then toast("gid.lua", "Loaded legacy config (" .. tostring(n) .. ")", 1.5) end
        return
    end
    if not silent then toast("gid.lua", "Unsupported saved config", 1.5) end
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

local function loadCloudCfg()
    local okUrl, base = pcall(cloudWorkerUrl.get, cloudWorkerUrl)
    local okCode, code = pcall(cloudConfigCode.get, cloudConfigCode)
    base = okUrl and tostring(base or "") or ""
    code = okCode and tostring(code or "") or ""
    base = base:gsub("%s+", ""):gsub("/+$", "")
    code = code:upper():gsub("%s+", "")
    if not base:match("^https://[%w%.%-]+") then
        toast("CLOUD", "Enter a valid HTTPS Worker URL", 1.8)
        return
    end
    if not code:match("^[A-Z0-9]+$") or #code < 3 or #code > 48 then
        toast("CLOUD", "Invalid config code", 1.8)
        return
    end

    local response = request({
        Url = base .. "/cfg?id=" .. code,
        Method = "GET",
        Headers = { ["Accept"] = "application/json" }
    })
    if type(response) ~= "table" or response.Success ~= true then
        local detail = type(response) == "table" and (response.Error or response.StatusCode or response.StatusMessage) or "No response"
        toast("CLOUD", "Load failed: " .. tostring(detail), 2.2)
        return
    end

    local decodedOk, remote = pcall(json.parse, tostring(response.Body or ""))
    if not decodedOk or type(remote) ~= "table" then
        toast("CLOUD", "Worker returned invalid JSON", 2.0)
        return
    end
    local payload = remote.data or remote.settings
    local parsed, parseErr
    if type(payload) == "string" then
        parsed, parseErr = parseAnyCfg(payload)
    elseif type(payload) == "table" then
        if type(payload.compact) == "string" then
            parsed, parseErr = parseAnyCfg(payload.compact)
        else
            parsed = payload.settings or payload
        end
    end
    if type(parsed) ~= "table" then
        toast("CLOUD", "Invalid config: " .. tostring(parseErr or "empty payload"), 2.0)
        return
    end
    local applied = applyCfg(parsed)
    toast("CLOUD", "Loaded " .. tostring(applied) .. " settings [" .. code .. "]", 2.0)
end

local function startCloudLoad()
    task.spawn(function()
        local ok, err = pcall(loadCloudCfg)
        if not ok then toast("CLOUD", "Request error: " .. tostring(err), 2.0) end
    end)
end


sCfg:new_button("Save config", saveCfg)
sCfg:new_button("Load config", function() loadCfg(false) end)
sCfg:new_button("Export share code", exportCfg)
sCfg:new_button("Import share code", importCfg)
sCfg:new_button("Load from Cloudflare", startCloudLoad)
sCfg:new_button("Remember Cloud URL / code", saveCloudDetails)
sCfg:new_label("Cloud upload is managed on the Worker website; this client only loads by code.")
sCfg:new_button("Reset resolver / desync memory", function() resetTrackers(); D.bad, D.bias = {}, false; toast("gid.lua", "Memory reset", 1.2) end)
sCfg:new_button("Dump UI flags to console", function()
    local ok, list = pcall(ui.list)
    if ok and type(list) == "table" then for i, p in ipairs(list) do client.log(tostring(i) .. " " .. tostring(p)) end end
end)
sAA:new_button("Test AA binds to console", function()
    for _, k in ipairs({ "k_invert", "k_tp" }) do
        local ev = BIND_EVENTS[k] or {}
        client.log(string.format("[gid][bind] %s active=%s pressed=%s key=%s mode=%s inv_yaw=%s",
            k, tostring(ev.active), tostring(ev.pressed), tostring(ev.key), tostring(ev.mode), tostring(S.invYaw)))
    end
end)

sRage:new_button("Aim telemetry: print session report", function()
    local total = AIM_DIAG.hits + AIM_DIAG.misses; local rate = total > 0 and (100 * AIM_DIAG.hits / total) or 0
    diagLog("aim", { shots = AIM_DIAG.shots, confirmed_hits = AIM_DIAG.hits, misses = AIM_DIAG.misses, confirmed_hit_pct = string.format("%.1f", rate), last = AIM_DIAG.last })
end)
sRage:new_button("Aim telemetry: reset counters", function() AIM_DIAG.shots, AIM_DIAG.hits, AIM_DIAG.misses, AIM_DIAG.last, AIM_DIAG.reasons = 0, 0, 0, "reset", {}; toast("gid.lua", "Aim telemetry reset", 1.2) end)
sRes:new_button("Resolver diagnostics: print miss breakdown", function()
    diagLog("resolver", { misses = RES_DIAG.misses, last_reason = RES_DIAG.lastReason, last_target = RES_DIAG.lastTarget, spread = RES_DIAG.reasons.spread or 0, resolver = RES_DIAG.reasons.resolver or 0, lagcomp = RES_DIAG.reasons.lagcomp or 0, occlusion = RES_DIAG.reasons.occlusion or 0, unknown = RES_DIAG.reasons.unknown or 0 })
end)
sRes:new_button("Resolver diagnostics: reset counters", function() RES_DIAG.misses, RES_DIAG.reasons, RES_DIAG.lastReason, RES_DIAG.lastTarget = 0, {}, "reset", "none"; toast("gid.lua", "Resolver diagnostics reset", 1.2) end)
sAA:new_button("Anti-aim monitor: print state report", function()
    local invEvent = BIND_EVENTS.k_invert or {}
    diagLog("anti-aim", {
        ticks = AA_DIAG.ticks,
        active_ticks = AA_DIAG.activeTicks,
        state = AA_DIAG.lastState,
        state_changes = AA_DIAG.stateChanges,
        defensive_ticks = AA_DIAG.defensiveTicks,
        side_logic = tostring(C.inv_mode),
        freestand_cover = tostring(D.cover),
        inverter_active = tostring(invEvent.active),
        inverter_pressed = tostring(invEvent.pressed),
        inverter_key = tostring(invEvent.key),
        inv_yaw = tostring(S.invYaw),
        desync_side = AA_DIAG.lastDesyncSide
    })
end)
sAA:new_button("Anti-aim monitor: reset counters", function() AA_DIAG.ticks, AA_DIAG.activeTicks, AA_DIAG.stateChanges, AA_DIAG.defensiveTicks = 0, 0, 0, 0; toast("gid.lua", "Anti-aim monitor reset", 1.2) end)

client.set_event_callback("shutdown", function()
    if gidNotifyGui then pcall(function() gidNotifyGui:Destroy() end) end
    gidNotifyGui, gidNotifyStack = nil, nil
    setCrouch(false); pcall(releaseMoveKeys); pcall(plist.reset_all)
    A("reset"); R("reset"); pcall(sounds.reset_hitsound); pcall(sounds.reset_killsound); pcall(clantag.reset)
end)

loadCfg(true)

toast("gid.lua v" .. VERSION, "loaded", 2)
client.log("[gid] v" .. VERSION .. " loaded")

client.set_event_callback("shutdown", function()
    pcall(function()
        for name, down in pairs(M.keys) do
            if down then local kc = Enum.KeyCode[name]; if kc then VIM:SendKeyEvent(false, kc, false, game) end end
        end
    end)
end)
