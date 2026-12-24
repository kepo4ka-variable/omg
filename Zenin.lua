--[[
    BANIN UI - Public Interface Package
    Version: 1.2.0

    This file contains the menu layout and its public control interface only.
    It does not include game logic, targeting code, movement automation,
    rendering hooks, remote requests, or configuration storage.

    Load this file in an environment that provides the documented SynUI
    menu API. The returned BANIN table exposes control values and callbacks
    so a separate, trusted implementation can connect its own behavior.

    Quick start:
        local BANIN = dofile("BANIN_UI_Public.lua")
        local enabled = BANIN.Get("Aimbot Enabled", false)
        BANIN.On("Aimbot Enabled", function(value)
            print("Aimbot Enabled:", value)
        end)

    Public API:
        BANIN.Get(name, fallback)  Read a control value.
        BANIN.Set(name, value)     Update a writable control.
        BANIN.GetAll()             Return a snapshot of all control values.
        BANIN.On(name, callback)   Subscribe to a control or button event.
        BANIN.Pages                Access the created menu pages.
        BANIN.Elements             Access the underlying element handles.

    Keep storage credentials and server-side authorization outside this file.
]]

local BANIN = {}
BANIN.Name = "BANIN"
BANIN.Version = "1.2.0"
BANIN.State = {}
BANIN.Elements = {}
BANIN.Callbacks = {}
BANIN.Pages = {}
BANIN.Sections = {}
BANIN.Ready = false

-- Register an event listener. Multiple listeners may subscribe to one control.
function BANIN.On(name, callback)
    assert(type(name) == "string" and name ~= "", "BANIN.On: invalid element name")
    assert(type(callback) == "function", "BANIN.On: callback must be a function")

    local listeners = BANIN.Callbacks[name]
    if not listeners then
        listeners = {}
        BANIN.Callbacks[name] = listeners
    end

    listeners[#listeners + 1] = callback
    return callback
end

-- Read the live widget value when possible, then fall back to the cached state.
function BANIN.Get(name, fallback)
    local element = BANIN.Elements[name]
    if element and type(element.get) == "function" then
        local ok, value = pcall(element.get, element)
        if ok then
            BANIN.State[name] = value
            return value
        end
    end
    local value = BANIN.State[name]
    if value == nil then return fallback end
    return value
end

-- Update a widget through its public handle. The second return value is an error.
function BANIN.Set(name, value, silent)
    local element = BANIN.Elements[name]
    if not element or type(element.set) ~= "function" then
        return false, "Unknown or read-only element: " .. tostring(name)
    end
    local ok, err = pcall(element.set, element, value, silent == true)
    if not ok then return false, tostring(err) end
    BANIN.State[name] = value
    return true
end

-- Return a fresh snapshot; callers can safely edit this table without changing UI state.
function BANIN.GetAll()
    local values = {}
    for name in pairs(BANIN.Elements) do
        values[name] = BANIN.Get(name)
    end
    return values
end

-- Return a registered widget or page without exposing internal lookup logic.
function BANIN.GetElement(name)
    return BANIN.Elements[name]
end

function BANIN.GetPage(name)
    return BANIN.Pages[name]
end

local function emit(name, ...)
    local listeners = BANIN.Callbacks[name]
    if not listeners then return end
    for i = 1, #listeners do
        local ok, err = pcall(listeners[i], ...)
        if not ok and type(client) == "table" and type(client.log) == "function" then
            pcall(client.log, "[BANIN] callback " .. name .. ": " .. tostring(err))
        end
    end
end

local ICONS = {
    Aim = "rbxassetid://7733765307",
    AntiAim = "rbxassetid://7733774602",
    Resolver = "rbxassetid://7733949149",
    Visuals = "rbxassetid://7733774602",
    Misc = "rbxassetid://7733919017",
    Configs = "rbxassetid://7733793319",
    Settings = "rbxassetid://7734053495",
}

-- Create a widget, register its handle, and cache its initial value.
local function bind(section, kind, name, ...)
    local method = section[kind]
    if type(method) ~= "function" then
        error("BANIN UI: API method missing: " .. tostring(kind), 2)
    end
    local element = method(section, name, ...)
    BANIN.Elements[name] = element
    if element and type(element.get) == "function" then
        local ok, value = pcall(element.get, element)
        if ok then BANIN.State[name] = value end
    end
    -- Buttons receive their action in the constructor. Replacing that callback
    -- with a value-change listener would silently disable the button action.
    if kind ~= "new_button" and element and type(element.set_callback) == "function" then
        element:set_callback(function(value)
            BANIN.State[name] = value
            emit(name, value)
        end)
    end
    return element
end

-- All public pages are created through this helper so they remain discoverable.
local function tab(name, icon)
    if type(menu) ~= "table" or type(menu.new_tab) ~= "function" then
        error("BANIN UI requires menu.new_tab from the documented Lua API")
    end
    local page = menu.new_tab(name, icon)
    BANIN.Pages[name] = page
    return page
end

-- Sections are split between the left and right columns of each page.
local function section(page, name, side)
    if not page or type(page.new_section) ~= "function" then
        error("BANIN UI: new_section is unavailable")
    end
    local sec = page:new_section(name, side or "Left")
    BANIN.Sections[name] = sec
    return sec
end

local function label(sec, text)
    return bind(sec, "new_label", text)
end
local function toggle(sec, name, default)
    return bind(sec, "new_toggle", name, default == true)
end
local function slider(sec, name, min, max, default, decimals, suffix)
    return bind(sec, "new_slider", name, min, max, default, decimals or 0, suffix or "")
end
local function combo(sec, name, options, default)
    return bind(sec, "new_combobox", name, options, default or options[1])
end
local function keybind(sec, name, mode, key)
    return bind(sec, "new_keybind", name, mode or "Toggle", key or "None")
end
local function color(sec, name, default)
    return bind(sec, "new_colorpicker", name, default)
end
local function textbox(sec, name, placeholder, default)
    return bind(sec, "new_textbox", name, placeholder or "Enter a value", default or "")
end
local function button(sec, name, callback)
    local handler = callback or function(...)
        emit(name, ...)
    end
    return bind(sec, "new_button", name, handler)
end

-- AIM: control layout only; runtime behavior is supplied by the host script.
local aimPage = tab("BANIN | Aim", ICONS.Aim)
local aimMain = section(aimPage, "Aimbot", "Left")
local aimTarget = section(aimPage, "Target Selection", "Right")
local aimAccuracy = section(aimPage, "Accuracy", "Left")
local aimAdvanced = section(aimPage, "Advanced", "Right")
label(aimMain, "GENERAL")
toggle(aimMain, "Aimbot Enabled", false)
keybind(aimMain, "Aimbot Bind", "Hold", "None")
combo(aimMain, "Activation Mode", {"Always", "On Key", "Toggle"}, "On Key")
combo(aimMain, "Aim Mode", {"Single Target", "Multi Target"}, "Single Target")
toggle(aimMain, "Visible Check", true)
toggle(aimMain, "Team Check", true)
label(aimTarget, "TARGET PRIORITY")
combo(aimTarget, "Priority", {"Closest to Crosshair", "Lowest Health", "Closest Distance", "Highest Threat"}, "Closest to Crosshair")
combo(aimTarget, "Hitbox", {"Head", "Upper Body", "Body", "Nearest"}, "Head")
slider(aimTarget, "Maximum Distance", 25, 2000, 500, 0, " studs")
slider(aimTarget, "Field of View", 1, 180, 30, 0, "°")
label(aimAccuracy, "ACCURACY SETTINGS")
slider(aimAccuracy, "Smoothness", 0, 100, 15, 0, "%")
slider(aimAccuracy, "Prediction", 0, 100, 0, 0, "%")
slider(aimAccuracy, "Hit Chance", 0, 100, 100, 0, "%")
toggle(aimAccuracy, "Auto Prediction", false)
toggle(aimAccuracy, "Adaptive Smoothness", false)
label(aimAdvanced, "ADVANCED OPTIONS")
toggle(aimAdvanced, "Ignore Knocked Targets", true)
toggle(aimAdvanced, "Ignore Force Fields", true)
toggle(aimAdvanced, "Target Lock", false)
slider(aimAdvanced, "Target Switch Delay", 0, 1000, 100, 0, " ms")

-- ANTI AIM: controls are intentionally independent of any angle override logic.
local aaPage = tab("BANIN | Anti-Aim", ICONS.AntiAim)
local aaMain = section(aaPage, "Anti-Aim", "Left")
local aaYaw = section(aaPage, "Yaw Settings", "Right")
local aaPitch = section(aaPage, "Pitch Settings", "Left")
local aaExtra = section(aaPage, "Additional", "Right")
label(aaMain, "GENERAL")
toggle(aaMain, "Anti-Aim Enabled", false)
keybind(aaMain, "Anti-Aim Bind", "Toggle", "None")
combo(aaMain, "Base Direction", {"Forward", "Backward", "Left", "Right", "At Target"}, "Backward")
combo(aaMain, "Desync Mode", {"Off", "Static", "Jitter", "Adaptive"}, "Off")
label(aaYaw, "YAW CONTROL")
slider(aaYaw, "Yaw Offset", -180, 180, 180, 0, "°")
combo(aaYaw, "Yaw Pattern", {"Static", "Jitter", "Spin", "Random"}, "Static")
slider(aaYaw, "Jitter Range", 0, 180, 30, 0, "°")
label(aaPitch, "PITCH CONTROL")
combo(aaPitch, "Pitch Mode", {"Off", "Down", "Up", "Zero", "Custom"}, "Off")
slider(aaPitch, "Pitch Offset", -89, 89, 0, 0, "°")
toggle(aaPitch, "Adaptive Pitch", false)
label(aaExtra, "EXTRA OPTIONS")
toggle(aaExtra, "Freestanding", false)
keybind(aaExtra, "Freestanding Bind", "Toggle", "None")
toggle(aaExtra, "Edge Detection", false)
toggle(aaExtra, "Avoid Overlap", true)

-- RESOLVER: exposes tuning values and diagnostic display preferences.
local resolverPage = tab("BANIN | Resolver", ICONS.Resolver)
local resolverMain = section(resolverPage, "Resolver", "Left")
local resolverLogic = section(resolverPage, "Analysis", "Right")
local resolverVisual = section(resolverPage, "Diagnostics", "Left")
local resolverExtra = section(resolverPage, "Advanced", "Right")
label(resolverMain, "RESOLVER CONTROL")
toggle(resolverMain, "Resolver Enabled", false)
combo(resolverMain, "Resolver Mode", {"Adaptive", "Experimental", "Manual"}, "Adaptive")
toggle(resolverMain, "Use Hit History", true)
toggle(resolverMain, "Use Miss History", true)
label(resolverLogic, "ANALYSIS")
slider(resolverLogic, "Confidence Threshold", 1, 100, 65, 0, "%")
slider(resolverLogic, "History Samples", 2, 64, 16, 0, " samples")
combo(resolverLogic, "Detection Profile", {"Conservative", "Balanced", "Aggressive"}, "Balanced")
toggle(resolverLogic, "Adaptive Weighting", true)
label(resolverVisual, "DEBUG DISPLAY")
toggle(resolverVisual, "Show Resolver Status", false)
toggle(resolverVisual, "Show Confidence", false)
toggle(resolverVisual, "Show Detection Details", false)
label(resolverExtra, "ADVANCED")
slider(resolverExtra, "Learning Rate", 1, 100, 25, 0, "%")
slider(resolverExtra, "Evidence Decay", 0, 100, 10, 0, "%")
toggle(resolverExtra, "Reset Learning On Round", false)

-- VISUALS: presentation settings only; no overlay renderer is created here.
local visualsPage = tab("BANIN | Visuals", ICONS.Visuals)
local visualsMain = section(visualsPage, "Player Overlay", "Left")
local visualsStyle = section(visualsPage, "Appearance", "Right")
local visualsWorld = section(visualsPage, "World", "Left")
local visualsHud = section(visualsPage, "HUD", "Right")
label(visualsMain, "PLAYER DISPLAY")
toggle(visualsMain, "Player Overlay", false)
toggle(visualsMain, "Bounding Boxes", false)
toggle(visualsMain, "Player Names", false)
toggle(visualsMain, "Health Bars", false)
toggle(visualsMain, "Distance Labels", false)
toggle(visualsMain, "Team Colors", true)
label(visualsStyle, "VISUAL STYLE")
combo(visualsStyle, "Box Style", {"Corner", "Full", "Outline"}, "Corner")
combo(visualsStyle, "Health Bar Style", {"Side", "Bottom", "Text"}, "Side")
color(visualsStyle, "Enemy Color", Color3.fromRGB(220, 70, 70))
color(visualsStyle, "Team Color", Color3.fromRGB(90, 150, 230))
color(visualsStyle, "Text Color", Color3.fromRGB(245, 245, 245))
label(visualsWorld, "WORLD DISPLAY")
toggle(visualsWorld, "World Markers", false)
toggle(visualsWorld, "Objective Markers", false)
toggle(visualsWorld, "Item Labels", false)
label(visualsHud, "ON-SCREEN DISPLAY")
toggle(visualsHud, "Watermark", true)
toggle(visualsHud, "Keybind List", false)
toggle(visualsHud, "Hit Notifications", false)
toggle(visualsHud, "Hit Logs", false)
combo(visualsHud, "Notification Position", {"Center", "Bottom Right", "Top Right"}, "Center")

-- MISC: general options and convenience controls.
local miscPage = tab("BANIN | Misc", ICONS.Misc)
local miscMovement = section(miscPage, "Movement", "Left")
local miscUtility = section(miscPage, "Utilities", "Right")
local miscAudio = section(miscPage, "Audio Feedback", "Left")
local miscOther = section(miscPage, "Other", "Right")
label(miscMovement, "MOVEMENT OPTIONS")
toggle(miscMovement, "Auto Sprint", false)
toggle(miscMovement, "Bunny Hop", false)
toggle(miscMovement, "Strafe Assist", false)
slider(miscMovement, "Movement Assist Strength", 0, 100, 50, 0, "%")
label(miscUtility, "QUALITY OF LIFE")
toggle(miscUtility, "Auto Respawn", false)
toggle(miscUtility, "Auto Rejoin", false)
toggle(miscUtility, "Low Resource Mode", false)
combo(miscUtility, "Performance Profile", {"Default", "Balanced", "Low Usage"}, "Default")
label(miscAudio, "SOUND")
toggle(miscAudio, "Hit Sound", false)
combo(miscAudio, "Hit Sound Style", {"Default", "Metallic", "Bell", "Custom"}, "Default")
slider(miscAudio, "Hit Sound Volume", 0, 100, 60, 0, "%")
toggle(miscAudio, "Kill Sound", false)
label(miscOther, "OTHER OPTIONS")
toggle(miscOther, "Show Welcome Message", true)
toggle(miscOther, "Show Notifications", true)
toggle(miscOther, "Enable Debug Output", false)

-- CONFIGS: buttons emit events; connect them to a separate local/cloud provider.
local configPage = tab("BANIN | Configs", ICONS.Configs)
local localConfig = section(configPage, "Local Configurations", "Left")
local cloudConfig = section(configPage, "Cloud Configurations", "Right")
local configInfo = section(configPage, "Configuration Details", "Left")
label(localConfig, "LOCAL STORAGE")
textbox(localConfig, "Local Config Name", "Configuration name", "default")
button(localConfig, "Save Local Configuration")
button(localConfig, "Load Local Configuration")
button(localConfig, "Delete Local Configuration")
combo(localConfig, "Local Config Slot", {"Default", "Slot 2", "Slot 3", "Slot 4"}, "Default")
label(cloudConfig, "COMMUNITY CONFIGURATIONS")
textbox(cloudConfig, "Cloud Config Search", "Search by configuration name", "")
textbox(cloudConfig, "Cloud Config Name", "Configuration name", "")
button(cloudConfig, "Refresh Cloud Configurations")
button(cloudConfig, "Publish Configuration")
button(cloudConfig, "Load Cloud Configuration")
label(configInfo, "CONFIGURATION NOTES")
label(configInfo, "Storage actions are exposed as callbacks for an external config provider.")
label(configInfo, "Cloud publishing must validate the creator username on the server.")
label(configInfo, "Never trust client-supplied owner data for edit or delete permissions.")

-- SETTINGS: appearance and menu preferences.
local settingsPage = tab("BANIN | Settings", ICONS.Settings)
local interface = section(settingsPage, "Interface", "Left")
local accent = section(settingsPage, "Appearance", "Right")
local menuControl = section(settingsPage, "Menu Control", "Left")
local about = section(settingsPage, "About", "Right")
label(interface, "INTERFACE OPTIONS")
toggle(interface, "Show Watermark", true)
toggle(interface, "Show Welcome Splash", true)
toggle(interface, "Show Tooltips", true)
toggle(interface, "Animations", true)
combo(interface, "Animation Style", {"Smooth", "Snappy", "Minimal"}, "Smooth")
slider(interface, "Animation Speed", 50, 150, 100, 0, "%")
label(accent, "COLOR CUSTOMIZATION")
color(accent, "Accent Color", Color3.fromRGB(150, 42, 42))
combo(accent, "Theme Preset", {"Dark Red", "Crimson", "Graphite", "Midnight"}, "Dark Red")
toggle(accent, "Use Custom Accent", false)
label(menuControl, "MENU BEHAVIOR")
keybind(menuControl, "Menu Toggle", "Toggle", "RightShift")
toggle(menuControl, "Unlock Cursor When Open", true)
toggle(menuControl, "Restore Cursor When Closed", true)
toggle(menuControl, "Remember Last Tab", true)
label(about, "BANIN UI")
label(about, "Public interface package")
label(about, "Version " .. BANIN.Version)
label(about, "Built for the documented SynUI Lua API")
label(about, "Controls are exposed through BANIN.Get, BANIN.Set and BANIN.On")

BANIN.Ready = true

if type(client) == "table" and type(client.log) == "function" then
    pcall(client.log, string.format("[BANIN] interface %s initialized (%d controls)", BANIN.Version, (function()
        local count = 0
        for _ in pairs(BANIN.Elements) do count = count + 1 end
        return count
    end)()))
end

return BANIN
