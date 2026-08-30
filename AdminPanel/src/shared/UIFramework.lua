--[[
    ╔═══════════════════════════════════════════════════════════════╗
    ║                     UIFramework for Roblox                     ║
    ║                      Standalone Build v1.0.0                   ║
    ║                                                                 ║
    ║  A modern, customizable UI Framework with Panel design         ║
    ║  Built for use with Roblox Executors                          ║
    ╚═══════════════════════════════════════════════════════════════╝
    
    Usage:
    
    local UIFramework = loadstring(game:HttpGet("YOUR_RAW_URL"))()
    
    -- Create Panel
    local panel = UIFramework.CreatePanel({
        Title = "My Panel"
    })
    
    -- Add tabs
    local settingsTab = panel:AddTab({
        Name = "Settings",
        Icon = "gear"
    })
    
    -- Add components
    UIFramework.Toggle.new({
        Text = "Enable Feature",
        Icon = "star",
        Value = true,
        Parent = settingsTab,
        OnChange = function(value)
            print("Toggle:", value)
        end
    })
    
    Components:
    - Container (Panel with sidebar)
    - Label, Input, Button, Toggle
    - Slider, Checkbox, Dropdown (Single/Multiple)
    - Tab Navigation
    
    Built: 2025-12-20T15:37:13.883Z
]]

-- Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- Main Framework Table
local UIFramework = {}
UIFramework.Version = "1.0.0"
UIFramework.BuildDate = "2025-12-20T15:37:13.883Z"


-- ═══════════════════════════════════════════════════════════════
-- THEME MODULE
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Theme Configuration
    Modern Design with Multiple Themes
]]

local Theme = {}

-- ═══════════════════════════════════════════════════════════════
-- THEME PRESETS
-- ═══════════════════════════════════════════════════════════════

Theme.Presets = {
    -- ═══════════════════════════════════════
    -- PLATINUM GRAY (Default)
    -- ═══════════════════════════════════════
    PlatinumGray = {
        Name = "PlatinumGray",
        Colors = {
            -- Primary (Platinum Silver)
            Primary = Color3.fromRGB(180, 180, 185),
            PrimaryHover = Color3.fromRGB(200, 200, 205),
            PrimaryActive = Color3.fromRGB(160, 160, 165),
            PrimaryGlow = Color3.fromRGB(180, 180, 185),
            
            -- Secondary
            Secondary = Color3.fromRGB(120, 120, 125),
            SecondaryHover = Color3.fromRGB(140, 140, 145),
            
            -- Accent (Cool Gray)
            Accent = Color3.fromRGB(150, 155, 165),
            AccentHover = Color3.fromRGB(170, 175, 185),
            
            -- Background (Dark Gray)
            Background = Color3.fromRGB(25, 25, 28),
            BackgroundSecondary = Color3.fromRGB(35, 35, 38),
            BackgroundTertiary = Color3.fromRGB(45, 45, 48),
            
            -- Surface
            Surface = Color3.fromRGB(32, 32, 35),
            SurfaceHover = Color3.fromRGB(42, 42, 45),
            SurfaceBorder = Color3.fromRGB(60, 60, 65),
            
            -- Text
            TextPrimary = Color3.fromRGB(240, 240, 245),
            TextSecondary = Color3.fromRGB(180, 180, 185),
            TextMuted = Color3.fromRGB(120, 120, 125),
            TextDisabled = Color3.fromRGB(80, 80, 85),
            
            -- Status
            Success = Color3.fromRGB(100, 200, 120),
            SuccessHover = Color3.fromRGB(120, 220, 140),
            Warning = Color3.fromRGB(255, 200, 100),
            WarningHover = Color3.fromRGB(255, 220, 130),
            Error = Color3.fromRGB(255, 100, 100),
            ErrorHover = Color3.fromRGB(255, 130, 130),
            Info = Color3.fromRGB(120, 170, 220),
            InfoHover = Color3.fromRGB(140, 190, 240),
            
            -- Components
            InputBackground = Color3.fromRGB(35, 35, 38),
            InputBorder = Color3.fromRGB(60, 60, 65),
            InputFocus = Color3.fromRGB(180, 180, 185),
            
            ToggleOff = Color3.fromRGB(60, 60, 65),
            ToggleOn = Color3.fromRGB(180, 180, 185),
            ToggleKnob = Color3.fromRGB(255, 255, 255),
            
            SliderTrack = Color3.fromRGB(45, 45, 48),
            SliderFill = Color3.fromRGB(180, 180, 185),
            SliderKnob = Color3.fromRGB(255, 255, 255),
            
            DropdownBackground = Color3.fromRGB(35, 35, 38),
            DropdownItemHover = Color3.fromRGB(42, 42, 45),
            
            TabActive = Color3.fromRGB(180, 180, 185),
            TabInactive = Color3.fromRGB(45, 45, 48),
            
            Shadow = Color3.fromRGB(0, 0, 0),
            Glow = Color3.fromRGB(180, 180, 185),
        }
    },
    
    -- ═══════════════════════════════════════
    -- TYPOGRAPHY CONTRAST
    -- ═══════════════════════════════════════
    TypographyContrast = {
        Name = "TypographyContrast",
        Colors = {
            -- Primary (High Contrast)
            Primary = Color3.fromRGB(255, 255, 255),
            PrimaryHover = Color3.fromRGB(240, 240, 240),
            PrimaryActive = Color3.fromRGB(220, 220, 220),
            PrimaryGlow = Color3.fromRGB(255, 255, 255),
            
            -- Secondary
            Secondary = Color3.fromRGB(100, 100, 100),
            SecondaryHover = Color3.fromRGB(120, 120, 120),
            
            -- Accent (Bold Black)
            Accent = Color3.fromRGB(0, 0, 0),
            AccentHover = Color3.fromRGB(30, 30, 30),
            
            -- Background (Pure Black)
            Background = Color3.fromRGB(0, 0, 0),
            BackgroundSecondary = Color3.fromRGB(10, 10, 10),
            BackgroundTertiary = Color3.fromRGB(20, 20, 20),
            
            -- Surface
            Surface = Color3.fromRGB(15, 15, 15),
            SurfaceHover = Color3.fromRGB(25, 25, 25),
            SurfaceBorder = Color3.fromRGB(50, 50, 50),
            
            -- Text (Maximum Contrast)
            TextPrimary = Color3.fromRGB(255, 255, 255),
            TextSecondary = Color3.fromRGB(200, 200, 200),
            TextMuted = Color3.fromRGB(120, 120, 120),
            TextDisabled = Color3.fromRGB(70, 70, 70),
            
            -- Status (Vibrant for visibility)
            Success = Color3.fromRGB(0, 255, 100),
            SuccessHover = Color3.fromRGB(50, 255, 130),
            Warning = Color3.fromRGB(255, 255, 0),
            WarningHover = Color3.fromRGB(255, 255, 80),
            Error = Color3.fromRGB(255, 0, 0),
            ErrorHover = Color3.fromRGB(255, 50, 50),
            Info = Color3.fromRGB(0, 150, 255),
            InfoHover = Color3.fromRGB(50, 180, 255),
            
            -- Components
            InputBackground = Color3.fromRGB(10, 10, 10),
            InputBorder = Color3.fromRGB(50, 50, 50),
            InputFocus = Color3.fromRGB(255, 255, 255),
            
            ToggleOff = Color3.fromRGB(50, 50, 50),
            ToggleOn = Color3.fromRGB(255, 255, 255),
            ToggleKnob = Color3.fromRGB(0, 0, 0),
            
            SliderTrack = Color3.fromRGB(20, 20, 20),
            SliderFill = Color3.fromRGB(255, 255, 255),
            SliderKnob = Color3.fromRGB(255, 255, 255),
            
            DropdownBackground = Color3.fromRGB(10, 10, 10),
            DropdownItemHover = Color3.fromRGB(25, 25, 25),
            
            TabActive = Color3.fromRGB(255, 255, 255),
            TabInactive = Color3.fromRGB(20, 20, 20),
            
            Shadow = Color3.fromRGB(0, 0, 0),
            Glow = Color3.fromRGB(255, 255, 255),
        }
    },
    
    -- ═══════════════════════════════════════
    -- VIBRANT ACCENTS
    -- ═══════════════════════════════════════
    VibrantAccents = {
        Name = "VibrantAccents",
        Colors = {
            -- Primary (Vibrant Purple)
            Primary = Color3.fromRGB(138, 43, 226),
            PrimaryHover = Color3.fromRGB(155, 89, 232),
            PrimaryActive = Color3.fromRGB(118, 33, 196),
            PrimaryGlow = Color3.fromRGB(138, 43, 226),
            
            -- Secondary
            Secondary = Color3.fromRGB(80, 60, 100),
            SecondaryHover = Color3.fromRGB(100, 80, 120),
            
            -- Accent (Vibrant Cyan)
            Accent = Color3.fromRGB(0, 255, 255),
            AccentHover = Color3.fromRGB(80, 255, 255),
            
            -- Background (Dark)
            Background = Color3.fromRGB(18, 16, 20),
            BackgroundSecondary = Color3.fromRGB(26, 24, 30),
            BackgroundTertiary = Color3.fromRGB(35, 32, 40),
            
            -- Surface
            Surface = Color3.fromRGB(30, 28, 35),
            SurfaceHover = Color3.fromRGB(42, 40, 48),
            SurfaceBorder = Color3.fromRGB(60, 55, 70),
            
            -- Text
            TextPrimary = Color3.fromRGB(255, 255, 255),
            TextSecondary = Color3.fromRGB(200, 195, 210),
            TextMuted = Color3.fromRGB(130, 125, 140),
            TextDisabled = Color3.fromRGB(85, 80, 95),
            
            -- Status (Vibrant Colors)
            Success = Color3.fromRGB(0, 255, 136),
            SuccessHover = Color3.fromRGB(50, 255, 160),
            Warning = Color3.fromRGB(255, 200, 0),
            WarningHover = Color3.fromRGB(255, 220, 50),
            Error = Color3.fromRGB(255, 71, 87),
            ErrorHover = Color3.fromRGB(255, 107, 120),
            Info = Color3.fromRGB(0, 200, 255),
            InfoHover = Color3.fromRGB(80, 220, 255),
            
            -- Components
            InputBackground = Color3.fromRGB(26, 24, 30),
            InputBorder = Color3.fromRGB(60, 55, 70),
            InputFocus = Color3.fromRGB(138, 43, 226),
            
            ToggleOff = Color3.fromRGB(60, 55, 70),
            ToggleOn = Color3.fromRGB(138, 43, 226),
            ToggleKnob = Color3.fromRGB(255, 255, 255),
            
            SliderTrack = Color3.fromRGB(35, 32, 40),
            SliderFill = Color3.fromRGB(138, 43, 226),
            SliderKnob = Color3.fromRGB(255, 255, 255),
            
            DropdownBackground = Color3.fromRGB(26, 24, 30),
            DropdownItemHover = Color3.fromRGB(42, 40, 48),
            
            TabActive = Color3.fromRGB(138, 43, 226),
            TabInactive = Color3.fromRGB(35, 32, 40),
            
            Shadow = Color3.fromRGB(0, 0, 0),
            Glow = Color3.fromRGB(138, 43, 226),
        }
    },
    
    -- ═══════════════════════════════════════
    -- FUTURISTIC
    -- ═══════════════════════════════════════
    Futuristic = {
        Name = "Futuristic",
        Colors = {
            -- Primary (Neon Cyan)
            Primary = Color3.fromRGB(0, 255, 255),
            PrimaryHover = Color3.fromRGB(80, 255, 255),
            PrimaryActive = Color3.fromRGB(0, 220, 220),
            PrimaryGlow = Color3.fromRGB(0, 255, 255),
            
            -- Secondary
            Secondary = Color3.fromRGB(0, 150, 150),
            SecondaryHover = Color3.fromRGB(0, 180, 180),
            
            -- Accent (Neon Green)
            Accent = Color3.fromRGB(0, 255, 150),
            AccentHover = Color3.fromRGB(50, 255, 180),
            
            -- Background (Deep Blue-Black)
            Background = Color3.fromRGB(5, 10, 20),
            BackgroundSecondary = Color3.fromRGB(10, 18, 32),
            BackgroundTertiary = Color3.fromRGB(15, 28, 45),
            
            -- Surface
            Surface = Color3.fromRGB(12, 22, 38),
            SurfaceHover = Color3.fromRGB(20, 35, 55),
            SurfaceBorder = Color3.fromRGB(0, 150, 200),
            
            -- Text
            TextPrimary = Color3.fromRGB(200, 255, 255),
            TextSecondary = Color3.fromRGB(100, 200, 220),
            TextMuted = Color3.fromRGB(50, 120, 150),
            TextDisabled = Color3.fromRGB(30, 80, 100),
            
            -- Status (Neon Colors)
            Success = Color3.fromRGB(0, 255, 150),
            SuccessHover = Color3.fromRGB(50, 255, 180),
            Warning = Color3.fromRGB(255, 200, 0),
            WarningHover = Color3.fromRGB(255, 220, 50),
            Error = Color3.fromRGB(255, 50, 100),
            ErrorHover = Color3.fromRGB(255, 80, 130),
            Info = Color3.fromRGB(0, 200, 255),
            InfoHover = Color3.fromRGB(50, 220, 255),
            
            -- Components
            InputBackground = Color3.fromRGB(10, 18, 32),
            InputBorder = Color3.fromRGB(0, 150, 200),
            InputFocus = Color3.fromRGB(0, 255, 255),
            
            ToggleOff = Color3.fromRGB(15, 35, 55),
            ToggleOn = Color3.fromRGB(0, 255, 255),
            ToggleKnob = Color3.fromRGB(255, 255, 255),
            
            SliderTrack = Color3.fromRGB(20, 35, 55),
            SliderFill = Color3.fromRGB(0, 255, 255),
            SliderKnob = Color3.fromRGB(255, 255, 255),
            
            DropdownBackground = Color3.fromRGB(10, 18, 32),
            DropdownItemHover = Color3.fromRGB(20, 35, 55),
            
            TabActive = Color3.fromRGB(0, 255, 255),
            TabInactive = Color3.fromRGB(20, 35, 55),
            
            Shadow = Color3.fromRGB(0, 0, 0),
            Glow = Color3.fromRGB(0, 255, 255),
        }
    },
}

-- ═══════════════════════════════════════════════════════════════
-- CURRENT THEME (Default: PlatinumGray)
-- ═══════════════════════════════════════════════════════════════

Theme.CurrentTheme = "PlatinumGray"
Theme.Colors = Theme.Presets.PlatinumGray.Colors

-- ═══════════════════════════════════════════════════════════════
-- TYPOGRAPHY (Compact Style)
-- ═══════════════════════════════════════════════════════════════

Theme.Typography = {
    FontFamily = Enum.Font.GothamMedium,
    FontFamilyBold = Enum.Font.GothamBold,
    FontFamilyLight = Enum.Font.Gotham,
    
    -- Font Sizes (Compact)
    Title = 18,
    Subtitle = 14,
    Body = 12,
    Small = 11,
    Tiny = 10,
    
    LineHeight = 1.4,
}

-- ═══════════════════════════════════════════════════════════════
-- SPACING
-- ═══════════════════════════════════════════════════════════════

Theme.Spacing = {
    None = 0,
    XS = 4,
    SM = 6,
    MD = 10,
    LG = 14,
    XL = 18,
    XXL = 24,
}

-- ═══════════════════════════════════════════════════════════════
-- BORDER RADIUS (4px-6px for panel)
-- ═══════════════════════════════════════════════════════════════

Theme.BorderRadius = {
    None = UDim.new(0, 0),
    XS = UDim.new(0, 2),   -- Smallest elements
    SM = UDim.new(0, 3),   -- Small elements
    MD = UDim.new(0, 4),   -- Medium elements
    LG = UDim.new(0, 6),   -- Large elements, main panel
    XL = UDim.new(0, 6),   -- Extra large
    XXL = UDim.new(0, 6),  -- Main panel
    Full = UDim.new(0, 9999), -- Pill shape (toggle knob)
}

-- ═══════════════════════════════════════════════════════════════
-- SIZES
-- ═══════════════════════════════════════════════════════════════

Theme.Sizes = {
    -- Component Heights (Compact)
    InputHeight = 32,
    ButtonHeight = 32,
    ToggleHeight = 20,
    ToggleWidth = 40,
    CheckboxSize = 18,
    SliderHeight = 6,
    SliderKnobSize = 16,
    
    -- Layout (Compact)
    SidebarWidth = 180,
    HeaderHeight = 44,
    
    -- Icons (Compact)
    IconSmall = 12,
    IconMedium = 14,
    IconLarge = 16,
    
    -- Resize Handle
    ResizeHandleSize = 16,
    MinPanelWidth = 400,
    MinPanelHeight = 300,
}

-- ═══════════════════════════════════════════════════════════════
-- BORDER SETTINGS (Modern - Subtle)
-- ═══════════════════════════════════════════════════════════════

Theme.Border = {
    Thickness = 1,
    Opacity = 0.3, -- Subtle borders
}

-- ═══════════════════════════════════════════════════════════════
-- ANIMATION
-- ═══════════════════════════════════════════════════════════════

Theme.Animation = {
    Duration = 0.25,
    EasingStyle = Enum.EasingStyle.Quint,
    EasingDirection = Enum.EasingDirection.Out,
}

-- ═══════════════════════════════════════════════════════════════
-- THEME CHANGE EVENT SYSTEM
-- ═══════════════════════════════════════════════════════════════

Theme._listeners = {}
Theme._componentRegistry = {}

-- Register a callback to be called when theme changes
function Theme.OnThemeChange(callback)
    table.insert(Theme._listeners, callback)
    return #Theme._listeners -- Return listener ID for removal
end

-- Remove a theme change listener
function Theme.RemoveListener(listenerId)
    Theme._listeners[listenerId] = nil
end

-- Register a UI component for automatic theme updates
function Theme.RegisterComponent(instance, propertyMap)
    -- propertyMap = { BackgroundColor3 = "Background", TextColor3 = "TextPrimary", ... }
    table.insert(Theme._componentRegistry, {
        Instance = instance,
        PropertyMap = propertyMap
    })
end

-- Trigger all theme change callbacks
function Theme._notifyListeners()
    for _, callback in pairs(Theme._listeners) do
        if type(callback) == "function" then
            pcall(callback, Theme.CurrentTheme, Theme.Colors)
        end
    end
    
    -- Update registered components
    for i = #Theme._componentRegistry, 1, -1 do
        local entry = Theme._componentRegistry[i]
        if entry.Instance and entry.Instance.Parent then
            for property, colorKey in pairs(entry.PropertyMap) do
                if Theme.Colors[colorKey] then
                    pcall(function()
                        entry.Instance[property] = Theme.Colors[colorKey]
                    end)
                end
            end
        else
            -- Remove destroyed instances
            table.remove(Theme._componentRegistry, i)
        end
    end
end

-- ═══════════════════════════════════════════════════════════════
-- THEME FUNCTIONS
-- ═══════════════════════════════════════════════════════════════

-- Set theme by name
function Theme.SetTheme(themeName)
    if Theme.Presets[themeName] then
        Theme.CurrentTheme = themeName
        Theme.Colors = Theme.Presets[themeName].Colors
        Theme._notifyListeners()
        return true
    end
    return false
end

-- Get current theme name
function Theme.GetCurrentTheme()
    return Theme.CurrentTheme
end

-- Get all available themes
function Theme.GetAvailableThemes()
    local themes = {}
    for name, _ in pairs(Theme.Presets) do
        table.insert(themes, name)
    end
    table.sort(themes)
    return themes
end

-- Get TweenInfo helper
function Theme.GetTweenInfo(duration)
    return TweenInfo.new(
        duration or Theme.Animation.Duration,
        Theme.Animation.EasingStyle,
        Theme.Animation.EasingDirection
    )
end

-- Check if theme is dark
function Theme.IsDarkTheme()
    local bg = Theme.Colors.Background
    local brightness = (bg.R + bg.G + bg.B) / 3
    return brightness < 0.5
end

-- ═══════════════════════════════════════════════════════════════
-- ICONS MODULE
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Icons
    Text-based icons using Symbols and Emojis
    
    Usage: 
        Icons.Get("home") -- returns emoji/symbol
        Icons.CreateLabel("home", 16, Color3.new(1,1,1)) -- returns TextLabel
]]

local Icons = {}

-- ═══════════════════════════════════════════════════════════════
-- ICON LIBRARY (Symbols & Emojis)
-- ═══════════════════════════════════════════════════════════════

Icons.Map = {
    -- Navigation
    ["home"] = "🏠",
    ["dashboard"] = "📊",
    ["menu"] = "☰",
    ["settings"] = "⚙",
    ["gear"] = "⚙",
    ["cog"] = "⚙",
    ["search"] = "🔍",
    ["filter"] = "🔍",
    
    -- Actions
    ["check"] = "✓",
    ["xmark"] = "✕",
    ["x"] = "✕",
    ["plus"] = "+",
    ["minus"] = "−",
    ["edit"] = "✎",
    ["trash"] = "🗑",
    ["delete"] = "🗑",
    ["save"] = "💾",
    ["download"] = "⬇",
    ["upload"] = "⬆",
    ["refresh"] = "↻",
    ["sync"] = "↻",
    ["copy"] = "📋",
    ["paste"] = "📋",
    ["cut"] = "✂",
    ["undo"] = "↶",
    ["redo"] = "↷",
    
    -- Arrows
    ["arrow-up"] = "↑",
    ["arrow-down"] = "↓",
    ["arrow-left"] = "←",
    ["arrow-right"] = "→",
    ["chevron-up"] = "▲",
    ["chevron-down"] = "▼",
    ["chevron-left"] = "◀",
    ["chevron-right"] = "▶",
    ["forward"] = "→",
    ["backward"] = "←",
    ["arrows-left-right"] = "⇔",
    ["external-link"] = "↗",
    
    -- Media
    ["play"] = "▶",
    ["pause"] = "⏸",
    ["stop"] = "⏹",
    ["music"] = "♪",
    ["volume-high"] = "🔊",
    ["volume-low"] = "🔈",
    ["volume-off"] = "🔇",
    ["video"] = "🎬",
    ["image"] = "🖼",
    ["camera"] = "📷",
    
    -- Communication
    ["bell"] = "🔔",
    ["envelope"] = "✉",
    ["mail"] = "✉",
    ["message"] = "💬",
    ["comments"] = "💬",
    ["phone"] = "📞",
    ["send"] = "➤",
    
    -- User
    ["user"] = "👤",
    ["users"] = "👥",
    ["user-gear"] = "👤",
    
    -- Status
    ["circle-check"] = "✓",
    ["circle-xmark"] = "✕",
    ["circle-info"] = "ℹ",
    ["triangle-exclamation"] = "⚠",
    ["warning"] = "⚠",
    ["info"] = "ℹ",
    ["success"] = "✓",
    ["error"] = "✕",
    
    -- Objects
    ["star"] = "★",
    ["heart"] = "♥",
    ["flag"] = "⚑",
    ["bookmark"] = "🔖",
    ["lock"] = "🔒",
    ["unlock"] = "🔓",
    ["key"] = "🔑",
    ["eye"] = "👁",
    ["eye-slash"] = "◌",
    ["globe"] = "🌐",
    ["bolt"] = "⚡",
    ["power"] = "⏻",
    ["zap"] = "⚡",
    ["sun"] = "☀",
    ["moon"] = "🌙",
    ["cloud"] = "☁",
    ["fire"] = "🔥",
    ["snowflake"] = "❄",
    ["water"] = "💧",
    
    -- Files
    ["file"] = "📄",
    ["folder"] = "📁",
    ["folder-open"] = "📂",
    ["clipboard"] = "📋",
    ["clipboard-list"] = "📋",
    ["list-check"] = "☑",
    
    -- Gaming
    ["gamepad"] = "🎮",
    ["trophy"] = "🏆",
    ["crown"] = "👑",
    ["swords"] = "⚔",
    ["target"] = "🎯",
    
    -- Layout
    ["grid"] = "⊞",
    ["list"] = "☰",
    ["layers"] = "▤",
    ["layer-group"] = "▤",
    ["expand"] = "⤢",
    ["minimize"] = "−",
    ["maximize"] = "□",
    
    -- Tech
    ["code"] = "</>",
    ["terminal"] = ">_",
    ["database"] = "🗃",
    ["server"] = "🖥",
    ["keyboard"] = "⌨",
    
    -- Misc
    ["palette"] = "🎨",
    ["brush"] = "🖌",
    ["gift"] = "🎁",
    ["package"] = "📦",
    ["box"] = "📦",
    ["cube"] = "📦",
    ["cubes"] = "📦",
    ["tag"] = "🏷",
    ["dollar"] = "💲",
    ["coins"] = "🪙",
    ["cart"] = "🛒",
    ["spinner"] = "◌",
    ["loading"] = "◌",
    ["ghost"] = "👻",
    ["icons"] = "🔣",
    ["sliders"] = "☰",
    ["toggle-on"] = "⊙",
    ["font"] = "A",
    ["hand-pointer"] = "👆",
    ["square-check"] = "☑",
    ["exchange"] = "⇄",
    ["map"] = "🗺",
    ["location-dot"] = "📍",
    ["chart-line"] = "📈",
    ["chart-bar"] = "📊",
    ["pie-chart"] = "📊",
    ["trending-up"] = "📈",
    ["trending-down"] = "📉",
    
    -- Default
    ["default"] = "●"
}

-- Default icon
Icons.Default = "●"

-- ═══════════════════════════════════════════════════════════════
-- ICON FUNCTIONS
-- ═══════════════════════════════════════════════════════════════

-- Get icon symbol/emoji by name
function Icons.Get(name)
    return Icons.Map[name] or Icons.Default
end

-- Check if icon exists
function Icons.Exists(name)
    return Icons.Map[name] ~= nil
end

-- Set/Add custom icon
function Icons.Set(name, symbol)
    Icons.Map[name] = symbol
end

-- Remove icon
function Icons.Remove(name)
    Icons.Map[name] = nil
end

-- Get all icon names
function Icons.GetAll()
    local names = {}
    for name, _ in pairs(Icons.Map) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

-- ═══════════════════════════════════════════════════════════════
-- ICON CREATION FUNCTIONS
-- ═══════════════════════════════════════════════════════════════

-- Create TextLabel for icon
function Icons.CreateLabel(iconName, size, color)
    size = size or 16
    local icon = Instance.new("TextLabel")
    icon.Name = "Icon"
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.new(0, size, 0, size)
    icon.Text = Icons.Get(iconName)
    icon.TextColor3 = color or Color3.fromRGB(248, 250, 252)
    icon.TextSize = size * 0.85
    icon.Font = Enum.Font.GothamBold
    icon.TextXAlignment = Enum.TextXAlignment.Center
    icon.TextYAlignment = Enum.TextYAlignment.Center
    return icon
end

-- Create TextButton for clickable icon
function Icons.CreateButton(iconName, size, color)
    size = size or 16
    local icon = Instance.new("TextButton")
    icon.Name = "IconButton"
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.new(0, size, 0, size)
    icon.Text = Icons.Get(iconName)
    icon.TextColor3 = color or Color3.fromRGB(248, 250, 252)
    icon.TextSize = size * 0.85
    icon.Font = Enum.Font.GothamBold
    icon.TextXAlignment = Enum.TextXAlignment.Center
    icon.TextYAlignment = Enum.TextYAlignment.Center
    icon.AutoButtonColor = false
    return icon
end

-- ═══════════════════════════════════════════════════════════════
-- BULK OPERATIONS
-- ═══════════════════════════════════════════════════════════════

-- Load icons from a table
function Icons.LoadLibrary(iconTable)
    for name, symbol in pairs(iconTable) do
        Icons.Map[name] = symbol
    end
end

-- Set default icon
function Icons.SetDefault(symbol)
    Icons.Default = symbol
end

-- Clear all icons
function Icons.Clear()
    Icons.Map = {}
end

-- ═══════════════════════════════════════════════════════════════
-- UTILITIES MODULE
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Utilities
    Helper functions for UI creation and management
]]

local TweenService = game:GetService("TweenService")

local Utilities = {}

-- Create a new Instance with properties
function Utilities.Create(className, properties)
    local instance = Instance.new(className)
    
    for property, value in pairs(properties or {}) do
        if property ~= "Parent" and property ~= "Children" then
            instance[property] = value
        end
    end
    
    -- Add children
    if properties and properties.Children then
        for _, child in ipairs(properties.Children) do
            child.Parent = instance
        end
    end
    
    -- Set parent last
    if properties and properties.Parent then
        instance.Parent = properties.Parent
    end
    
    return instance
end

-- Apply corner radius
function Utilities.ApplyCorner(instance, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = radius
    corner.Parent = instance
    return corner
end

-- Apply padding
function Utilities.ApplyPadding(instance, padding)
    local uiPadding = Instance.new("UIPadding")
    
    if type(padding) == "number" then
        uiPadding.PaddingTop = UDim.new(0, padding)
        uiPadding.PaddingBottom = UDim.new(0, padding)
        uiPadding.PaddingLeft = UDim.new(0, padding)
        uiPadding.PaddingRight = UDim.new(0, padding)
    else
        uiPadding.PaddingTop = UDim.new(0, padding.Top or 0)
        uiPadding.PaddingBottom = UDim.new(0, padding.Bottom or 0)
        uiPadding.PaddingLeft = UDim.new(0, padding.Left or 0)
        uiPadding.PaddingRight = UDim.new(0, padding.Right or 0)
    end
    
    uiPadding.Parent = instance
    return uiPadding
end

-- Apply list layout
function Utilities.ApplyListLayout(instance, config)
    config = config or {}
    
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = config.Direction or Enum.FillDirection.Vertical
    layout.HorizontalAlignment = config.HorizontalAlignment or Enum.HorizontalAlignment.Left
    layout.VerticalAlignment = config.VerticalAlignment or Enum.VerticalAlignment.Top
    layout.SortOrder = config.SortOrder or Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, config.Padding or 8)
    layout.Parent = instance
    
    return layout
end

-- Apply grid layout
function Utilities.ApplyGridLayout(instance, config)
    config = config or {}
    
    local layout = Instance.new("UIGridLayout")
    layout.CellSize = config.CellSize or UDim2.new(0, 100, 0, 100)
    layout.CellPadding = config.CellPadding or UDim2.new(0, 8, 0, 8)
    layout.FillDirection = config.Direction or Enum.FillDirection.Horizontal
    layout.HorizontalAlignment = config.HorizontalAlignment or Enum.HorizontalAlignment.Left
    layout.VerticalAlignment = config.VerticalAlignment or Enum.VerticalAlignment.Top
    layout.SortOrder = config.SortOrder or Enum.SortOrder.LayoutOrder
    layout.Parent = instance
    
    return layout
end

-- Apply stroke
function Utilities.ApplyStroke(instance, config)
    config = config or {}
    
    local stroke = Instance.new("UIStroke")
    stroke.Color = config.Color or Color3.fromRGB(71, 85, 105)
    stroke.Thickness = config.Thickness or 1
    stroke.Transparency = config.Transparency or 0
    stroke.ApplyStrokeMode = config.Mode or Enum.ApplyStrokeMode.Border
    stroke.Parent = instance
    
    return stroke
end

-- Apply gradient
function Utilities.ApplyGradient(instance, config)
    config = config or {}
    
    local gradient = Instance.new("UIGradient")
    gradient.Color = config.Color or ColorSequence.new(Color3.fromRGB(255, 255, 255))
    gradient.Rotation = config.Rotation or 0
    gradient.Transparency = config.Transparency or NumberSequence.new(0)
    gradient.Parent = instance
    
    return gradient
end

-- Apply aspect ratio
function Utilities.ApplyAspectRatio(instance, ratio)
    local aspect = Instance.new("UIAspectRatioConstraint")
    aspect.AspectRatio = ratio or 1
    aspect.Parent = instance
    return aspect
end

-- Apply size constraint
function Utilities.ApplySizeConstraint(instance, minSize, maxSize)
    local constraint = Instance.new("UISizeConstraint")
    if minSize then
        constraint.MinSize = minSize
    end
    if maxSize then
        constraint.MaxSize = maxSize
    end
    constraint.Parent = instance
    return constraint
end

-- Tween function
function Utilities.Tween(instance, properties, duration, easingStyle, easingDirection)
    local tweenInfo = TweenInfo.new(
        duration or 0.2,
        easingStyle or Enum.EasingStyle.Quint,
        easingDirection or Enum.EasingDirection.Out
    )
    
    local tween = TweenService:Create(instance, tweenInfo, properties)
    tween:Play()
    return tween
end

-- Spring tween (using sine for smoother feel)
function Utilities.SpringTween(instance, properties, duration)
    return Utilities.Tween(instance, properties, duration or 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

-- Generate unique ID
local idCounter = 0
function Utilities.GenerateId()
    idCounter = idCounter + 1
    return "UI_" .. tostring(idCounter) .. "_" .. tostring(tick())
end

-- Clamp value between min and max
function Utilities.Clamp(value, min, max)
    return math.max(min, math.min(max, value))
end

-- Lerp between two values
function Utilities.Lerp(a, b, t)
    return a + (b - a) * t
end

-- Map value from one range to another
function Utilities.Map(value, inMin, inMax, outMin, outMax)
    return outMin + (value - inMin) * (outMax - outMin) / (inMax - inMin)
end

-- Round to decimal places
function Utilities.Round(value, decimals)
    local mult = 10 ^ (decimals or 0)
    return math.floor(value * mult + 0.5) / mult
end

-- Debounce function
function Utilities.Debounce(callback, delay)
    local lastCall = 0
    
    return function(...)
        local now = tick()
        if now - lastCall >= delay then
            lastCall = now
            return callback(...)
        end
    end
end

-- Deep copy table
function Utilities.DeepCopy(original)
    local copy = {}
    for key, value in pairs(original) do
        if type(value) == "table" then
            copy[key] = Utilities.DeepCopy(value)
        else
            copy[key] = value
        end
    end
    return copy
end

-- Merge tables
function Utilities.Merge(base, override)
    local result = Utilities.DeepCopy(base)
    for key, value in pairs(override or {}) do
        if type(value) == "table" and type(result[key]) == "table" then
            result[key] = Utilities.Merge(result[key], value)
        else
            result[key] = value
        end
    end
    return result
end

-- Wait for child with timeout
function Utilities.WaitForChild(parent, childName, timeout)
    timeout = timeout or 5
    local child = parent:WaitForChild(childName, timeout)
    return child
end

-- Safe destroy
function Utilities.Destroy(instance)
    if instance and instance.Parent then
        instance:Destroy()
    end
end

-- Make draggable (Smooth version using UserInputService)
function Utilities.MakeDraggable(frame, handle)
    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    
    handle = handle or frame
    
    local dragging = false
    local dragStart = Vector2.new(0, 0)
    local startPos = UDim2.new(0, 0, 0, 0)
    local targetPos = UDim2.new(0, 0, 0, 0)
    local currentPos = UDim2.new(0, 0, 0, 0)
    local smoothness = 0.15 -- Lower = smoother, higher = more responsive
    local renderConnection = nil
    
    -- Smooth interpolation for position
    local function lerpUDim2(a, b, t)
        return UDim2.new(
            a.X.Scale + (b.X.Scale - a.X.Scale) * t,
            a.X.Offset + (b.X.Offset - a.X.Offset) * t,
            a.Y.Scale + (b.Y.Scale - a.Y.Scale) * t,
            a.Y.Offset + (b.Y.Offset - a.Y.Offset) * t
        )
    end
    
    -- Start dragging
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
           input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            currentPos = frame.Position
            targetPos = frame.Position
            
            -- Start render loop for smooth movement
            if not renderConnection then
                renderConnection = RunService.RenderStepped:Connect(function(deltaTime)
                    if dragging then
                        -- Smooth interpolation
                        currentPos = lerpUDim2(currentPos, targetPos, math.min(1, smoothness / deltaTime * 0.016))
                        frame.Position = currentPos
                    end
                end)
            end
        end
    end)
    
    -- Track mouse movement globally
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or
                        input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            targetPos = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)
    
    -- Stop dragging
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
           input.UserInputType == Enum.UserInputType.Touch then
            if dragging then
                dragging = false
                -- Snap to final position
                frame.Position = targetPos
                
                -- Clean up render connection
                if renderConnection then
                    renderConnection:Disconnect()
                    renderConnection = nil
                end
            end
        end
    end)
end

-- Create shadow effect
function Utilities.CreateShadow(parent, offset, blur)
    offset = offset or 4
    blur = blur or 12
    
    local shadow = Instance.new("ImageLabel")
    shadow.Name = "Shadow"
    shadow.AnchorPoint = Vector2.new(0.5, 0.5)
    shadow.BackgroundTransparency = 1
    shadow.Position = UDim2.new(0.5, 0, 0.5, offset)
    shadow.Size = UDim2.new(1, blur * 2, 1, blur * 2)
    shadow.ZIndex = parent.ZIndex - 1
    shadow.Image = "rbxassetid://6014261993" -- Shadow image
    shadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
    shadow.ImageTransparency = 0.5
    shadow.ScaleType = Enum.ScaleType.Slice
    shadow.SliceCenter = Rect.new(49, 49, 450, 450)
    shadow.Parent = parent
    
    return shadow
end

-- ═══════════════════════════════════════════════════════════════
-- LABEL COMPONENT
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Label Component
    Text display with optional icon support
]]

local Label = {}
Label.__index = Label

--[[
    Create a new Label
    
    @param config {
        Text: string - Label text
        Icon: string - Font Awesome icon name
        Size: UDim2 - Label size
        TextSize: number - Font size
        TextColor: Color3 - Text color
        Font: Enum.Font - Font
        TextXAlignment: Enum.TextXAlignment
        TextYAlignment: Enum.TextYAlignment
        RichText: boolean - Enable rich text
        Parent: Instance - Parent instance
        OnClick: function - Click callback
    }
]]
function Label.new(config)
    local self = setmetatable({}, Label)
    
    config = config or {}
    
    self.Text = config.Text or "Label"
    self.Icon = config.Icon
    self.Size = config.Size or UDim2.new(1, 0, 0, 24)
    self.TextSize = config.TextSize or Theme.Typography.Body
    self.TextColor = config.TextColor or Theme.Colors.TextPrimary
    self.Font = config.Font or Theme.Typography.FontFamily
    self.TextXAlignment = config.TextXAlignment or Enum.TextXAlignment.Left
    self.TextYAlignment = config.TextYAlignment or Enum.TextYAlignment.Center
    self.RichText = config.RichText or false
    self.Parent = config.Parent
    self.OnClick = config.OnClick
    
    self:_Build()
    self:_RegisterThemeListener()
    
    return self
end

function Label:_Build()
    -- Container. Auto-grows on Y so wrapped multi-line text never overlaps the
    -- element below it. Width still fills the parent.
    self.Frame = Utilities.Create("Frame", {
        Name = "Label",
        Size = UDim2.new(self.Size.X.Scale, self.Size.X.Offset, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = self.Parent
    })
    
    Utilities.ApplyListLayout(self.Frame, {
        Direction = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        Padding = Theme.Spacing.SM
    })
    
    -- Icon
    if self.Icon then
        self.IconLabel = Icons.CreateLabel(self.Icon, self.TextSize, self.TextColor)
        self.IconLabel.LayoutOrder = 1
        self.IconLabel.Parent = self.Frame
    end
    
    -- Text. AutomaticSize.Y + TextWrapped lets it expand to as many lines as the
    -- content needs, which in turn grows the container above.
    self.TextLabel = Utilities.Create("TextLabel", {
        Name = "Text",
        Size = UDim2.new(1, self.Icon and -(self.TextSize + Theme.Spacing.SM) or 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = self.Text,
        TextColor3 = self.TextColor,
        TextSize = self.TextSize,
        Font = self.Font,
        TextXAlignment = self.TextXAlignment,
        TextYAlignment = self.TextYAlignment,
        TextWrapped = true,
        RichText = self.RichText,
        LayoutOrder = 2,
        Parent = self.Frame
    })
    
    -- Click functionality
    if self.OnClick then
        local clickDetector = Utilities.Create("TextButton", {
            Name = "ClickDetector",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = "",
            Parent = self.Frame
        })
        
        clickDetector.Activated:Connect(function()
            if self.OnClick then
                self.OnClick(self.Text)
            end
        end)
    end
end

-- Set text
function Label:SetText(text)
    self.Text = text
    self.TextLabel.Text = text
end

-- Set icon
function Label:SetIcon(iconName)
    self.Icon = iconName
    if self.IconLabel then
        self.IconLabel.Text = Icons.Get(iconName)
    end
end

-- Set color
function Label:SetColor(color)
    self.TextColor = color
    self.TextLabel.TextColor3 = color
    if self.IconLabel then
        self.IconLabel.TextColor3 = color
    end
end

-- Get frame
function Label:GetFrame()
    return self.Frame
end

-- Apply theme
function Label:ApplyTheme()
    if self.TextLabel then
        Utilities.Tween(self.TextLabel, { TextColor3 = self.TextColor or Theme.Colors.TextPrimary }, 0.2)
    end
    if self.IconLabel then
        Utilities.Tween(self.IconLabel, { TextColor3 = self.TextColor or Theme.Colors.TextPrimary }, 0.2)
    end
end

-- Register for theme updates
function Label:_RegisterThemeListener()
    self._themeListenerId = Theme.OnThemeChange(function()
        self:ApplyTheme()
    end)
end

-- Destroy
function Label:Destroy()
    if self.Frame then
        self.Frame:Destroy()
    end
end

-- ═══════════════════════════════════════════════════════════════
-- INPUT COMPONENT
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Input Component
    Text input field with icon support and callbacks
]]

local Input = {}
Input.__index = Input

--[[
    Create a new Input
    
    @param config {
        Label: string - Label text (displayed on left side)
        LabelIcon: string - Icon for label
        Placeholder: string - Placeholder text
        Text: string - Initial text
        Icon: string - Font Awesome icon name (inside input)
        Size: UDim2 - Input size
        InputWidth: UDim - Width of input field (default: 0.5 scale)
        Password: boolean - Password mode
        MaxLength: number - Maximum characters
        ClearButton: boolean - Show clear button
        Disabled: boolean - Disable input
        Parent: Instance - Parent instance
        OnChange: function(text) - Text change callback
        OnFocus: function() - Focus callback
        OnFocusLost: function(text, enterPressed) - Focus lost callback
        OnSubmit: function(text) - Enter pressed callback
    }
]]
function Input.new(config)
    local self = setmetatable({}, Input)
    
    config = config or {}
    
    self.Label = config.Label
    self.LabelIcon = config.LabelIcon
    self.Placeholder = config.Placeholder or "Enter text..."
    self.Text = config.Text or ""
    self.Icon = config.Icon
    self.Size = config.Size or UDim2.new(1, 0, 0, Theme.Sizes.InputHeight)
    self.InputWidth = config.InputWidth or UDim.new(0.5, 0)
    self.Password = config.Password or false
    self.MaxLength = config.MaxLength or 999
    self.ClearButton = config.ClearButton ~= false
    self.Disabled = config.Disabled or false
    self.Parent = config.Parent
    
    -- Callbacks
    self.OnChange = config.OnChange
    self.OnFocus = config.OnFocus
    self.OnFocusLost = config.OnFocusLost
    self.OnSubmit = config.OnSubmit
    
    self:_Build()
    self:_RegisterThemeListener()
    
    return self
end

function Input:_Build()
    -- Main container (for label + input layout)
    self.Frame = Utilities.Create("Frame", {
        Name = "Input",
        Size = self.Size,
        BackgroundTransparency = 1,
        Parent = self.Parent
    })
    
    -- Calculate input width based on whether label exists
    local inputWidth = self.Label and self.InputWidth or UDim.new(1, 0)
    
    -- Left side (Label + Icon) - only if Label is provided
    if self.Label then
        self.LeftContainer = Utilities.Create("Frame", {
            Name = "Left",
            Size = UDim2.new(1 - inputWidth.Scale, -inputWidth.Offset - Theme.Spacing.MD, 1, 0),
            BackgroundTransparency = 1,
            Parent = self.Frame
        })
        
        Utilities.ApplyListLayout(self.LeftContainer, {
            Direction = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = Theme.Spacing.SM
        })
        
        -- Label Icon
        if self.LabelIcon then
            self.LabelIconElement = Icons.CreateLabel(self.LabelIcon, 16, Theme.Colors.TextSecondary)
            self.LabelIconElement.LayoutOrder = 1
            self.LabelIconElement.Parent = self.LeftContainer
        end
        
        -- Label Text
        self.LabelText = Utilities.Create("TextLabel", {
            Name = "Label",
            Size = UDim2.new(1, self.LabelIcon and -26 or 0, 1, 0),
            BackgroundTransparency = 1,
            Text = self.Label,
            TextColor3 = Theme.Colors.TextPrimary,
            TextSize = Theme.Typography.Body,
            Font = Theme.Typography.FontFamily,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            LayoutOrder = 2,
            Parent = self.LeftContainer
        })
    end
    
    -- Input container (positioned on right if label exists)
    self.InputFrame = Utilities.Create("Frame", {
        Name = "InputFrame",
        Size = UDim2.new(inputWidth.Scale, inputWidth.Offset, 1, 0),
        Position = self.Label and UDim2.new(1, 0, 0, 0) or UDim2.new(0, 0, 0, 0),
        AnchorPoint = self.Label and Vector2.new(1, 0) or Vector2.new(0, 0),
        BackgroundColor3 = Theme.Colors.InputBackground,
        BorderSizePixel = 0,
        Parent = self.Frame
    })
    
    Utilities.ApplyCorner(self.InputFrame, Theme.BorderRadius.LG)
    self.Stroke = Utilities.ApplyStroke(self.InputFrame, {
        Color = Theme.Colors.InputBorder,
        Thickness = 1,
        Transparency = 0.5
    })
    
    -- Content container
    local contentPadding = Theme.Spacing.MD
    local iconOffset = self.Icon and (20 + Theme.Spacing.SM) or 0
    local clearOffset = self.ClearButton and (24 + Theme.Spacing.SM) or 0
    
    -- Icon (inside input)
    if self.Icon then
        self.IconLabel = Icons.CreateLabel(self.Icon, 18, Theme.Colors.TextSecondary)
        self.IconLabel.Position = UDim2.new(0, contentPadding, 0.5, 0)
        self.IconLabel.AnchorPoint = Vector2.new(0, 0.5)
        self.IconLabel.Parent = self.InputFrame
    end
    
    -- TextBox
    self.TextBox = Utilities.Create("TextBox", {
        Name = "TextBox",
        Size = UDim2.new(1, -(contentPadding * 2 + iconOffset + clearOffset), 1, 0),
        Position = UDim2.new(0, contentPadding + iconOffset, 0, 0),
        BackgroundTransparency = 1,
        Text = self.Text,
        PlaceholderText = self.Placeholder,
        PlaceholderColor3 = Theme.Colors.TextMuted,
        TextColor3 = Theme.Colors.TextPrimary,
        TextSize = Theme.Typography.Body,
        Font = Theme.Typography.FontFamily,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        TextEditable = not self.Disabled,
        Parent = self.InputFrame
    })
    
    -- Clear button
    if self.ClearButton then
        self.ClearBtn = Utilities.Create("TextButton", {
            Name = "ClearButton",
            Size = UDim2.new(0, 20, 0, 20),
            Position = UDim2.new(1, -contentPadding - 20, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = Theme.Colors.BackgroundTertiary,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            Visible = #self.Text > 0,
            Parent = self.InputFrame
        })
        
        local clearIcon = Icons.CreateLabel("x", 12, Theme.Colors.TextSecondary)
        clearIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
        clearIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        clearIcon.Parent = self.ClearBtn
        
        Utilities.ApplyCorner(self.ClearBtn, Theme.BorderRadius.SM)
        
        self.ClearBtn.Activated:Connect(function()
            self:SetText("")
            self.TextBox:CaptureFocus()
        end)
        
        self.ClearBtn.MouseEnter:Connect(function()
            Utilities.Tween(self.ClearBtn, { BackgroundColor3 = Theme.Colors.Error })
        end)
        
        self.ClearBtn.MouseLeave:Connect(function()
            Utilities.Tween(self.ClearBtn, { BackgroundColor3 = Theme.Colors.BackgroundTertiary })
        end)
    end
    
    -- Events
    self.TextBox.Focused:Connect(function()
        self:_OnFocus()
    end)
    
    self.TextBox.FocusLost:Connect(function(enterPressed)
        self:_OnFocusLost(enterPressed)
    end)
    
    self.TextBox:GetPropertyChangedSignal("Text"):Connect(function()
        self:_OnTextChanged()
    end)
    
    -- Disabled state
    if self.Disabled then
        self:SetDisabled(true)
    end
end

function Input:_OnFocus()
    Utilities.Tween(self.Stroke, { Color = Theme.Colors.InputFocus })
    
    if self.IconLabel then
        Utilities.Tween(self.IconLabel, { TextColor3 = Theme.Colors.Primary })
    end
    
    if self.OnFocus then
        self.OnFocus()
    end
end

function Input:_OnFocusLost(enterPressed)
    Utilities.Tween(self.Stroke, { Color = Theme.Colors.InputBorder })
    
    if self.IconLabel then
        Utilities.Tween(self.IconLabel, { TextColor3 = Theme.Colors.TextSecondary })
    end
    
    if enterPressed and self.OnSubmit then
        self.OnSubmit(self.TextBox.Text)
    end
    
    if self.OnFocusLost then
        self.OnFocusLost(self.TextBox.Text, enterPressed)
    end
end

function Input:_OnTextChanged()
    local text = self.TextBox.Text
    
    -- Enforce max length
    if #text > self.MaxLength then
        text = string.sub(text, 1, self.MaxLength)
        self.TextBox.Text = text
    end
    
    self.Text = text
    
    -- Update clear button visibility
    if self.ClearBtn then
        self.ClearBtn.Visible = #text > 0
    end
    
    if self.OnChange then
        self.OnChange(text)
    end
end

-- Set text
function Input:SetText(text)
    self.Text = text
    self.TextBox.Text = text
end

-- Get text
function Input:GetText()
    return self.TextBox.Text
end

-- Set placeholder
function Input:SetPlaceholder(text)
    self.Placeholder = text
    self.TextBox.PlaceholderText = text
end

-- Set disabled
function Input:SetDisabled(disabled)
    self.Disabled = disabled
    self.TextBox.TextEditable = not disabled
    
    if disabled then
        self.InputFrame.BackgroundColor3 = Theme.Colors.BackgroundTertiary
        self.TextBox.TextColor3 = Theme.Colors.TextDisabled
        if self.LabelText then
            self.LabelText.TextColor3 = Theme.Colors.TextDisabled
        end
        if self.LabelIconElement then
            self.LabelIconElement.TextColor3 = Theme.Colors.TextDisabled
        end
    else
        self.InputFrame.BackgroundColor3 = Theme.Colors.InputBackground
        self.TextBox.TextColor3 = Theme.Colors.TextPrimary
        if self.LabelText then
            self.LabelText.TextColor3 = Theme.Colors.TextPrimary
        end
        if self.LabelIconElement then
            self.LabelIconElement.TextColor3 = Theme.Colors.TextSecondary
        end
    end
end

-- Set label text
function Input:SetLabel(text)
    self.Label = text
    if self.LabelText then
        self.LabelText.Text = text
    end
end

-- Focus
function Input:Focus()
    self.TextBox:CaptureFocus()
end

-- Get frame
function Input:GetFrame()
    return self.Frame
end

-- Apply theme
function Input:ApplyTheme()
    if not self.Disabled then
        Utilities.Tween(self.InputFrame, { BackgroundColor3 = Theme.Colors.InputBackground }, 0.2)
        Utilities.Tween(self.Stroke, { Color = Theme.Colors.InputBorder }, 0.2)
        if self.TextBox then
            Utilities.Tween(self.TextBox, { TextColor3 = Theme.Colors.TextPrimary }, 0.2)
            self.TextBox.PlaceholderColor3 = Theme.Colors.TextMuted
        end
        if self.IconLabel then
            Utilities.Tween(self.IconLabel, { TextColor3 = Theme.Colors.TextSecondary }, 0.2)
        end
        if self.ClearBtn then
            Utilities.Tween(self.ClearBtn, { 
                BackgroundColor3 = Theme.Colors.BackgroundTertiary,
                TextColor3 = Theme.Colors.TextSecondary
            }, 0.2)
        end
        -- Label elements
        if self.LabelText then
            Utilities.Tween(self.LabelText, { TextColor3 = Theme.Colors.TextPrimary }, 0.2)
        end
        if self.LabelIconElement then
            Utilities.Tween(self.LabelIconElement, { TextColor3 = Theme.Colors.TextSecondary }, 0.2)
        end
    end
end

-- Register for theme updates
function Input:_RegisterThemeListener()
    self._themeListenerId = Theme.OnThemeChange(function()
        self:ApplyTheme()
    end)
end

-- Destroy
function Input:Destroy()
    if self.Frame then
        self.Frame:Destroy()
    end
end

-- ═══════════════════════════════════════════════════════════════
-- BUTTON COMPONENT
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Button Component
    Clickable button with icon support and variants
]]

local Button = {}
Button.__index = Button

--[[
    Create a new Button
    
    @param config {
        Text: string - Button text
        Icon: string - Font Awesome icon name
        IconPosition: string - "left" or "right"
        Size: UDim2 - Button size
        Variant: string - "primary", "secondary", "success", "warning", "error", "ghost"
        Disabled: boolean - Disable button
        Loading: boolean - Show loading state
        Parent: Instance - Parent instance
        OnClick: function() - Click callback
        OnHover: function(hovering) - Hover callback
    }
]]
function Button.new(config)
    local self = setmetatable({}, Button)
    
    config = config or {}
    
    self.Text = config.Text or "Button"
    self.Icon = config.Icon
    self.IconPosition = config.IconPosition or "left"
    self.Size = config.Size or UDim2.new(0, 120, 0, Theme.Sizes.ButtonHeight)
    self.Variant = config.Variant or "primary"
    self.Disabled = config.Disabled or false
    self.Loading = config.Loading or false
    self.Parent = config.Parent
    
    -- Callbacks
    self.OnClick = config.OnClick
    self.OnHover = config.OnHover
    
    self:_Build()
    self:_RegisterThemeListener()
    
    return self
end

-- Get colors based on variant
function Button:_GetVariantColors()
    -- Use white text on dark buttons for visibility
    local whiteText = Color3.fromRGB(255, 255, 255)
    local darkText = Color3.fromRGB(30, 30, 30)
    
    local variants = {
        primary = {
            Background = Theme.Colors.Primary,
            BackgroundHover = Theme.Colors.PrimaryHover,
            Text = whiteText -- Always white on primary buttons
        },
        secondary = {
            Background = Theme.Colors.Secondary,
            BackgroundHover = Theme.Colors.SecondaryHover,
            Text = whiteText -- Always white on secondary buttons
        },
        success = {
            Background = Theme.Colors.Success,
            BackgroundHover = Theme.Colors.SuccessHover,
            Text = darkText -- Dark text on bright green
        },
        warning = {
            Background = Theme.Colors.Warning,
            BackgroundHover = Theme.Colors.WarningHover,
            Text = darkText -- Dark text on yellow
        },
        error = {
            Background = Theme.Colors.Error,
            BackgroundHover = Theme.Colors.ErrorHover,
            Text = whiteText -- White on red
        },
        ghost = {
            Background = Color3.fromRGB(0, 0, 0),
            BackgroundHover = Theme.Colors.BackgroundTertiary,
            Text = Theme.Colors.TextPrimary,
            Transparent = true
        }
    }
    
    return variants[self.Variant] or variants.primary
end

function Button:_Build()
    local colors = self:_GetVariantColors()
    
    -- Button
    self.Btn = Utilities.Create("TextButton", {
        Name = "Button",
        Size = self.Size,
        BackgroundColor3 = colors.Background,
        BackgroundTransparency = colors.Transparent and 1 or 0,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Parent = self.Parent
    })
    
    Utilities.ApplyCorner(self.Btn, Theme.BorderRadius.LG)
    
    if colors.Transparent then
        Utilities.ApplyStroke(self.Btn, {
            Color = Theme.Colors.SurfaceBorder,
            Thickness = 1,
            Transparency = 0.5
        })
    end
    
    -- Content container
    self.ContentContainer = Utilities.Create("Frame", {
        Name = "Content",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Parent = self.Btn
    })
    
    Utilities.ApplyListLayout(self.ContentContainer, {
        Direction = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = Theme.Spacing.SM
    })
    
    -- Icon (left)
    if self.Icon and self.IconPosition == "left" then
        self.IconLabel = Icons.CreateLabel(self.Icon, 16, colors.Text)
        self.IconLabel.LayoutOrder = 1
        self.IconLabel.Parent = self.ContentContainer
    end
    
    -- Text
    if self.Text and self.Text ~= "" then
        self.TextLabel = Utilities.Create("TextLabel", {
            Name = "Text",
            Size = UDim2.new(0, 0, 0, 20),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Text = self.Text,
            TextColor3 = colors.Text,
            TextSize = Theme.Typography.Body,
            Font = Theme.Typography.FontFamilyBold,
            LayoutOrder = 2,
            Parent = self.ContentContainer
        })
    end
    
    -- Icon (right)
    if self.Icon and self.IconPosition == "right" then
        self.IconLabel = Icons.CreateLabel(self.Icon, 16, colors.Text)
        self.IconLabel.LayoutOrder = 3
        self.IconLabel.Parent = self.ContentContainer
    end
    
    -- Loading spinner
    self.LoadingSpinner = Icons.CreateLabel("spinner", 16, colors.Text)
    self.LoadingSpinner.Name = "LoadingSpinner"
    self.LoadingSpinner.Position = UDim2.new(0.5, 0, 0.5, 0)
    self.LoadingSpinner.AnchorPoint = Vector2.new(0.5, 0.5)
    self.LoadingSpinner.Visible = false
    self.LoadingSpinner.Parent = self.Btn
    
    -- Events
    self.Btn.MouseEnter:Connect(function()
        if not self.Disabled and not self.Loading then
            self:_OnHover(true)
        end
    end)
    
    self.Btn.MouseLeave:Connect(function()
        if not self.Disabled and not self.Loading then
            self:_OnHover(false)
        end
    end)
    
    self.Btn.MouseButton1Down:Connect(function()
        if not self.Disabled and not self.Loading then
            Utilities.Tween(self.Btn, { Size = self.Size - UDim2.new(0, 4, 0, 2) }, 0.1)
        end
    end)
    
    self.Btn.MouseButton1Up:Connect(function()
        if not self.Disabled and not self.Loading then
            Utilities.Tween(self.Btn, { Size = self.Size }, 0.1)
        end
    end)
    
    self.Btn.Activated:Connect(function()
        if not self.Disabled and not self.Loading and self.OnClick then
            self.OnClick()
        end
    end)
    
    -- Apply disabled state
    if self.Disabled then
        self:SetDisabled(true)
    end
    
    -- Apply loading state
    if self.Loading then
        self:SetLoading(true)
    end
end

function Button:_OnHover(hovering)
    local colors = self:_GetVariantColors()
    
    if hovering then
        Utilities.Tween(self.Btn, { 
            BackgroundColor3 = colors.BackgroundHover,
            BackgroundTransparency = colors.Transparent and 0 or 0
        })
    else
        Utilities.Tween(self.Btn, { 
            BackgroundColor3 = colors.Background,
            BackgroundTransparency = colors.Transparent and 1 or 0
        })
    end
    
    if self.OnHover then
        self.OnHover(hovering)
    end
end

-- Set text
function Button:SetText(text)
    self.Text = text
    if self.TextLabel then
        self.TextLabel.Text = text
    end
end

-- Set icon
function Button:SetIcon(iconName)
    self.Icon = iconName
    if self.IconLabel then
        self.IconLabel.Text = Icons.Get(iconName)
    end
end

-- Set disabled
function Button:SetDisabled(disabled)
    self.Disabled = disabled
    
    if disabled then
        self.Btn.BackgroundColor3 = Theme.Colors.BackgroundTertiary
        if self.TextLabel then
            self.TextLabel.TextColor3 = Theme.Colors.TextDisabled
        end
        if self.IconLabel then
            self.IconLabel.TextColor3 = Theme.Colors.TextDisabled
        end
    else
        local colors = self:_GetVariantColors()
        self.Btn.BackgroundColor3 = colors.Background
        if self.TextLabel then
            self.TextLabel.TextColor3 = colors.Text
        end
        if self.IconLabel then
            self.IconLabel.TextColor3 = colors.Text
        end
    end
end

-- Set loading
function Button:SetLoading(loading)
    self.Loading = loading
    
    self.ContentContainer.Visible = not loading
    self.LoadingSpinner.Visible = loading
    
    if loading then
        -- Rotate spinner
        task.spawn(function()
            while self.Loading and self.LoadingSpinner do
                for i = 0, 360, 30 do
                    if not self.Loading then break end
                    self.LoadingSpinner.Rotation = i
                    task.wait(0.05)
                end
            end
        end)
    end
end

-- Set variant
function Button:SetVariant(variant)
    self.Variant = variant
    local colors = self:_GetVariantColors()
    
    self.Btn.BackgroundColor3 = colors.Background
    self.Btn.BackgroundTransparency = colors.Transparent and 1 or 0
    
    if self.TextLabel then
        self.TextLabel.TextColor3 = colors.Text
    end
    if self.IconLabel then
        self.IconLabel.TextColor3 = colors.Text
    end
end

-- Get button instance
function Button:GetButton()
    return self.Btn
end

-- Apply theme
function Button:ApplyTheme()
    local colors = self:_GetVariantColors()
    if not self.Disabled then
        Utilities.Tween(self.Btn, { BackgroundColor3 = colors.Background }, 0.2)
        if self.TextLabel then
            Utilities.Tween(self.TextLabel, { TextColor3 = colors.Text }, 0.2)
        end
        if self.IconLabel then
            Utilities.Tween(self.IconLabel, { TextColor3 = colors.Text }, 0.2)
        end
    end
end

-- Register for theme updates
function Button:_RegisterThemeListener()
    self._themeListenerId = Theme.OnThemeChange(function()
        self:ApplyTheme()
    end)
end

-- Destroy
function Button:Destroy()
    if self.Btn then
        self.Btn:Destroy()
    end
end

-- ═══════════════════════════════════════════════════════════════
-- TOGGLE COMPONENT
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Toggle Component
    On/Off switch with icon support and callbacks
]]

local Toggle = {}
Toggle.__index = Toggle

--[[
    Create a new Toggle
    
    @param config {
        Text: string - Toggle label text
        Icon: string - Font Awesome icon name
        Value: boolean - Initial value
        Size: UDim2 - Container size
        Disabled: boolean - Disable toggle
        Parent: Instance - Parent instance
        OnChange: function(value) - Value change callback
    }
]]
function Toggle.new(config)
    local self = setmetatable({}, Toggle)
    
    config = config or {}
    
    self.Text = config.Text or "Toggle"
    self.Icon = config.Icon
    self.Value = config.Value or false
    self.Size = config.Size or UDim2.new(1, 0, 0, 32)
    self.Disabled = config.Disabled or false
    self.Parent = config.Parent
    
    -- Callbacks
    self.OnChange = config.OnChange
    
    self:_Build()
    self:_RegisterThemeListener()
    
    return self
end

function Toggle:_Build()
    -- Container
    self.Frame = Utilities.Create("Frame", {
        Name = "Toggle",
        Size = self.Size,
        BackgroundTransparency = 1,
        Parent = self.Parent
    })
    
    -- Left side (icon + text)
    self.LeftContainer = Utilities.Create("Frame", {
        Name = "Left",
        Size = UDim2.new(1, -Theme.Sizes.ToggleWidth - Theme.Spacing.MD, 1, 0),
        BackgroundTransparency = 1,
        Parent = self.Frame
    })
    
    Utilities.ApplyListLayout(self.LeftContainer, {
        Direction = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = Theme.Spacing.SM
    })
    
    -- Icon
    if self.Icon then
        self.IconLabel = Icons.CreateLabel(self.Icon, 18, Theme.Colors.TextSecondary)
        self.IconLabel.LayoutOrder = 1
        self.IconLabel.Parent = self.LeftContainer
    end
    
    -- Text
    self.TextLabel = Utilities.Create("TextLabel", {
        Name = "Text",
        Size = UDim2.new(1, self.Icon and -28 or 0, 1, 0),
        BackgroundTransparency = 1,
        Text = self.Text,
        TextColor3 = Theme.Colors.TextPrimary,
        TextSize = Theme.Typography.Body,
        Font = Theme.Typography.FontFamily,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 2,
        Parent = self.LeftContainer
    })
    
    -- Toggle switch
    self.Switch = Utilities.Create("TextButton", {
        Name = "Switch",
        Size = UDim2.new(0, Theme.Sizes.ToggleWidth, 0, Theme.Sizes.ToggleHeight),
        Position = UDim2.new(1, 0, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = self.Value and Theme.Colors.ToggleOn or Theme.Colors.ToggleOff,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Parent = self.Frame
    })
    
    Utilities.ApplyCorner(self.Switch, Theme.BorderRadius.Full)
    
    -- Toggle knob
    self.Knob = Utilities.Create("Frame", {
        Name = "Knob",
        Size = UDim2.new(0, Theme.Sizes.ToggleHeight - 4, 0, Theme.Sizes.ToggleHeight - 4),
        Position = self.Value and UDim2.new(1, -2, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        AnchorPoint = self.Value and Vector2.new(1, 0.5) or Vector2.new(0, 0.5),
        BackgroundColor3 = Theme.Colors.ToggleKnob,
        BorderSizePixel = 0,
        Parent = self.Switch
    })
    
    Utilities.ApplyCorner(self.Knob, Theme.BorderRadius.Full)
    
    -- Events
    self.Switch.Activated:Connect(function()
        if not self.Disabled then
            self:Toggle()
        end
    end)
    
    self.Switch.MouseEnter:Connect(function()
        if not self.Disabled then
            Utilities.SpringTween(self.Knob, { 
                Size = UDim2.new(0, Theme.Sizes.ToggleHeight - 2, 0, Theme.Sizes.ToggleHeight - 4)
            }, 0.2)
        end
    end)
    
    self.Switch.MouseLeave:Connect(function()
        Utilities.SpringTween(self.Knob, { 
            Size = UDim2.new(0, Theme.Sizes.ToggleHeight - 4, 0, Theme.Sizes.ToggleHeight - 4)
        }, 0.2)
    end)
    
    -- Apply disabled state
    if self.Disabled then
        self:SetDisabled(true)
    end
end

-- Toggle value
function Toggle:Toggle()
    self:SetValue(not self.Value)
end

-- Set value
function Toggle:SetValue(value)
    self.Value = value
    
    -- Animate
    if value then
        Utilities.Tween(self.Switch, { BackgroundColor3 = Theme.Colors.ToggleOn })
        Utilities.SpringTween(self.Knob, { 
            Position = UDim2.new(1, -2, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5)
        })
    else
        Utilities.Tween(self.Switch, { BackgroundColor3 = Theme.Colors.ToggleOff })
        Utilities.SpringTween(self.Knob, { 
            Position = UDim2.new(0, 2, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5)
        })
    end
    
    if self.OnChange then
        self.OnChange(value)
    end
end

-- Get value
function Toggle:GetValue()
    return self.Value
end

-- Set text
function Toggle:SetText(text)
    self.Text = text
    self.TextLabel.Text = text
end

-- Set disabled
function Toggle:SetDisabled(disabled)
    self.Disabled = disabled
    
    if disabled then
        self.Switch.BackgroundColor3 = Theme.Colors.BackgroundTertiary
        self.Knob.BackgroundColor3 = Theme.Colors.TextMuted
        self.TextLabel.TextColor3 = Theme.Colors.TextDisabled
        if self.IconLabel then
            self.IconLabel.TextColor3 = Theme.Colors.TextDisabled
        end
    else
        self.Switch.BackgroundColor3 = self.Value and Theme.Colors.ToggleOn or Theme.Colors.ToggleOff
        self.Knob.BackgroundColor3 = Theme.Colors.ToggleKnob
        self.TextLabel.TextColor3 = Theme.Colors.TextPrimary
        if self.IconLabel then
            self.IconLabel.TextColor3 = Theme.Colors.TextSecondary
        end
    end
end

-- Get frame
function Toggle:GetFrame()
    return self.Frame
end

-- Apply theme
function Toggle:ApplyTheme()
    if not self.Disabled then
        Utilities.Tween(self.Switch, { 
            BackgroundColor3 = self.Value and Theme.Colors.ToggleOn or Theme.Colors.ToggleOff 
        }, 0.2)
        Utilities.Tween(self.Knob, { BackgroundColor3 = Theme.Colors.ToggleKnob }, 0.2)
        Utilities.Tween(self.TextLabel, { TextColor3 = Theme.Colors.TextPrimary }, 0.2)
        if self.IconLabel then
            Utilities.Tween(self.IconLabel, { TextColor3 = Theme.Colors.TextSecondary }, 0.2)
        end
    end
end

-- Register for theme updates
function Toggle:_RegisterThemeListener()
    self._themeListenerId = Theme.OnThemeChange(function()
        self:ApplyTheme()
    end)
end

-- Destroy
function Toggle:Destroy()
    if self.Frame then
        self.Frame:Destroy()
    end
end

-- ═══════════════════════════════════════════════════════════════
-- SLIDER COMPONENT
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Slider Component
    Range slider with icon support and callbacks
]]

local UserInputService = game:GetService("UserInputService")

local Slider = {}
Slider.__index = Slider

--[[
    Create a new Slider
    
    @param config {
        Text: string - Slider label text
        Icon: string - Font Awesome icon name
        Value: number - Initial value
        Min: number - Minimum value
        Max: number - Maximum value
        Step: number - Step increment
        Decimals: number - Decimal places for display
        ShowValue: boolean - Show current value
        Size: UDim2 - Container size
        Disabled: boolean - Disable slider
        Parent: Instance - Parent instance
        OnChange: function(value) - Value change callback
        OnDragStart: function() - Drag start callback
        OnDragEnd: function(value) - Drag end callback
    }
]]
function Slider.new(config)
    local self = setmetatable({}, Slider)
    
    config = config or {}
    
    self.Text = config.Text or "Slider"
    self.Icon = config.Icon
    self.Min = config.Min or 0
    self.Max = config.Max or 100
    self.Step = config.Step or 1
    self.Decimals = config.Decimals or 0
    self.ShowValue = config.ShowValue ~= false
    self.Size = config.Size or UDim2.new(1, 0, 0, 50)
    self.Disabled = config.Disabled or false
    self.Parent = config.Parent
    
    -- Clamp initial value
    self.Value = Utilities.Clamp(config.Value or self.Min, self.Min, self.Max)
    
    -- Callbacks
    self.OnChange = config.OnChange
    self.OnDragStart = config.OnDragStart
    self.OnDragEnd = config.OnDragEnd
    
    self.IsDragging = false
    
    self:_Build()
    self:_RegisterThemeListener()
    
    return self
end

function Slider:_Build()
    -- Container
    self.Frame = Utilities.Create("Frame", {
        Name = "Slider",
        Size = self.Size,
        BackgroundTransparency = 1,
        Parent = self.Parent
    })
    
    -- Header row (icon + text + value)
    self.HeaderRow = Utilities.Create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Parent = self.Frame
    })
    
    -- Left container
    local leftContainer = Utilities.Create("Frame", {
        Name = "Left",
        Size = UDim2.new(0.7, 0, 1, 0),
        BackgroundTransparency = 1,
        Parent = self.HeaderRow
    })
    
    Utilities.ApplyListLayout(leftContainer, {
        Direction = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = Theme.Spacing.SM
    })
    
    -- Icon
    if self.Icon then
        self.IconLabel = Icons.CreateLabel(self.Icon, 16, Theme.Colors.TextSecondary)
        self.IconLabel.LayoutOrder = 1
        self.IconLabel.Parent = leftContainer
    end
    
    -- Text
    self.TextLabel = Utilities.Create("TextLabel", {
        Name = "Text",
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = self.Text,
        TextColor3 = Theme.Colors.TextPrimary,
        TextSize = Theme.Typography.Body,
        Font = Theme.Typography.FontFamily,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 2,
        Parent = leftContainer
    })
    
    -- Value display
    if self.ShowValue then
        self.ValueLabel = Utilities.Create("TextLabel", {
            Name = "Value",
            Size = UDim2.new(0.3, 0, 1, 0),
            Position = UDim2.new(0.7, 0, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(Utilities.Round(self.Value, self.Decimals)),
            TextColor3 = Theme.Colors.Primary,
            TextSize = Theme.Typography.Body,
            Font = Theme.Typography.FontFamilyBold,
            TextXAlignment = Enum.TextXAlignment.Right,
            Parent = self.HeaderRow
        })
    end
    
    -- Slider track
    self.Track = Utilities.Create("Frame", {
        Name = "Track",
        Size = UDim2.new(1, 0, 0, Theme.Sizes.SliderHeight),
        Position = UDim2.new(0, 0, 0, 30),
        BackgroundColor3 = Theme.Colors.SliderTrack,
        BorderSizePixel = 0,
        Parent = self.Frame
    })
    
    Utilities.ApplyCorner(self.Track, Theme.BorderRadius.Full)
    
    -- Fill
    local fillPercent = (self.Value - self.Min) / (self.Max - self.Min)
    self.Fill = Utilities.Create("Frame", {
        Name = "Fill",
        Size = UDim2.new(fillPercent, 0, 1, 0),
        BackgroundColor3 = Theme.Colors.SliderFill,
        BorderSizePixel = 0,
        Parent = self.Track
    })
    
    Utilities.ApplyCorner(self.Fill, Theme.BorderRadius.Full)
    
    -- Knob
    self.Knob = Utilities.Create("TextButton", {
        Name = "Knob",
        Size = UDim2.new(0, Theme.Sizes.SliderKnobSize, 0, Theme.Sizes.SliderKnobSize),
        Position = UDim2.new(fillPercent, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Theme.Colors.SliderKnob,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Parent = self.Track
    })
    
    Utilities.ApplyCorner(self.Knob, Theme.BorderRadius.Full)
    
    -- Click area for track
    self.ClickArea = Utilities.Create("TextButton", {
        Name = "ClickArea",
        Size = UDim2.new(1, 0, 1, 20),
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        Text = "",
        Parent = self.Track
    })
    
    -- Events
    self.Knob.MouseButton1Down:Connect(function()
        self:_StartDrag()
    end)
    
    self.ClickArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
           input.UserInputType == Enum.UserInputType.Touch then
            self:_HandleClick(input)
            self:_StartDrag()
        end
    end)
    
    self.Knob.MouseEnter:Connect(function()
        if not self.Disabled then
            Utilities.SpringTween(self.Knob, {
                Size = UDim2.new(0, Theme.Sizes.SliderKnobSize + 4, 0, Theme.Sizes.SliderKnobSize + 4)
            })
        end
    end)
    
    self.Knob.MouseLeave:Connect(function()
        if not self.IsDragging then
            Utilities.SpringTween(self.Knob, {
                Size = UDim2.new(0, Theme.Sizes.SliderKnobSize, 0, Theme.Sizes.SliderKnobSize)
            })
        end
    end)
    
    -- Apply disabled state
    if self.Disabled then
        self:SetDisabled(true)
    end
end

function Slider:_StartDrag()
    if self.Disabled then return end
    
    self.IsDragging = true
    
    if self.OnDragStart then
        self.OnDragStart()
    end
    
    local inputConnection
    local endConnection
    
    inputConnection = UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or
           input.UserInputType == Enum.UserInputType.Touch then
            self:_HandleDrag(input)
        end
    end)
    
    endConnection = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
           input.UserInputType == Enum.UserInputType.Touch then
            self.IsDragging = false
            
            Utilities.SpringTween(self.Knob, {
                Size = UDim2.new(0, Theme.Sizes.SliderKnobSize, 0, Theme.Sizes.SliderKnobSize)
            })
            
            if self.OnDragEnd then
                self.OnDragEnd(self.Value)
            end
            
            if inputConnection then
                inputConnection:Disconnect()
            end
            if endConnection then
                endConnection:Disconnect()
            end
        end
    end)
end

function Slider:_HandleClick(input)
    if self.Disabled then return end
    
    local trackAbsPos = self.Track.AbsolutePosition.X
    local trackAbsSize = self.Track.AbsoluteSize.X
    local mouseX = input.Position.X
    
    local percent = Utilities.Clamp((mouseX - trackAbsPos) / trackAbsSize, 0, 1)
    local newValue = self.Min + (self.Max - self.Min) * percent
    
    -- Apply step
    newValue = math.floor(newValue / self.Step + 0.5) * self.Step
    newValue = Utilities.Clamp(newValue, self.Min, self.Max)
    
    self:SetValue(newValue)
end

function Slider:_HandleDrag(input)
    if self.Disabled or not self.IsDragging then return end
    
    local trackAbsPos = self.Track.AbsolutePosition.X
    local trackAbsSize = self.Track.AbsoluteSize.X
    local mouseX = input.Position.X
    
    local percent = Utilities.Clamp((mouseX - trackAbsPos) / trackAbsSize, 0, 1)
    local newValue = self.Min + (self.Max - self.Min) * percent
    
    -- Apply step
    newValue = math.floor(newValue / self.Step + 0.5) * self.Step
    newValue = Utilities.Clamp(newValue, self.Min, self.Max)
    
    self:SetValue(newValue)
end

-- Set value
function Slider:SetValue(value)
    value = Utilities.Clamp(value, self.Min, self.Max)
    
    -- Apply step
    value = math.floor(value / self.Step + 0.5) * self.Step
    
    if value ~= self.Value then
        self.Value = value
        
        local percent = (value - self.Min) / (self.Max - self.Min)
        
        -- Update UI
        Utilities.Tween(self.Fill, { Size = UDim2.new(percent, 0, 1, 0) }, 0.1)
        Utilities.Tween(self.Knob, { Position = UDim2.new(percent, 0, 0.5, 0) }, 0.1)
        
        if self.ValueLabel then
            self.ValueLabel.Text = tostring(Utilities.Round(value, self.Decimals))
        end
        
        if self.OnChange then
            self.OnChange(value)
        end
    end
end

-- Get value
function Slider:GetValue()
    return self.Value
end

-- Set text
function Slider:SetText(text)
    self.Text = text
    self.TextLabel.Text = text
end

-- Set range
function Slider:SetRange(min, max)
    self.Min = min
    self.Max = max
    self:SetValue(Utilities.Clamp(self.Value, min, max))
end

-- Set disabled
function Slider:SetDisabled(disabled)
    self.Disabled = disabled
    
    if disabled then
        self.Track.BackgroundColor3 = Theme.Colors.BackgroundTertiary
        self.Fill.BackgroundColor3 = Theme.Colors.TextMuted
        self.Knob.BackgroundColor3 = Theme.Colors.TextMuted
        self.TextLabel.TextColor3 = Theme.Colors.TextDisabled
        if self.IconLabel then
            self.IconLabel.TextColor3 = Theme.Colors.TextDisabled
        end
        if self.ValueLabel then
            self.ValueLabel.TextColor3 = Theme.Colors.TextDisabled
        end
    else
        self.Track.BackgroundColor3 = Theme.Colors.SliderTrack
        self.Fill.BackgroundColor3 = Theme.Colors.SliderFill
        self.Knob.BackgroundColor3 = Theme.Colors.SliderKnob
        self.TextLabel.TextColor3 = Theme.Colors.TextPrimary
        if self.IconLabel then
            self.IconLabel.TextColor3 = Theme.Colors.TextSecondary
        end
        if self.ValueLabel then
            self.ValueLabel.TextColor3 = Theme.Colors.Primary
        end
    end
end

-- Get frame
function Slider:GetFrame()
    return self.Frame
end

-- Apply theme
function Slider:ApplyTheme()
    if not self.Disabled then
        Utilities.Tween(self.Track, { BackgroundColor3 = Theme.Colors.SliderTrack }, 0.2)
        Utilities.Tween(self.Fill, { BackgroundColor3 = Theme.Colors.SliderFill }, 0.2)
        Utilities.Tween(self.Knob, { BackgroundColor3 = Theme.Colors.SliderKnob }, 0.2)
        Utilities.Tween(self.TextLabel, { TextColor3 = Theme.Colors.TextPrimary }, 0.2)
        if self.IconLabel then
            Utilities.Tween(self.IconLabel, { TextColor3 = Theme.Colors.TextSecondary }, 0.2)
        end
        if self.ValueLabel then
            Utilities.Tween(self.ValueLabel, { TextColor3 = Theme.Colors.Primary }, 0.2)
        end
    end
end

-- Register for theme updates
function Slider:_RegisterThemeListener()
    self._themeListenerId = Theme.OnThemeChange(function()
        self:ApplyTheme()
    end)
end

-- Destroy
function Slider:Destroy()
    if self.Frame then
        self.Frame:Destroy()
    end
end

-- ═══════════════════════════════════════════════════════════════
-- CHECKBOX COMPONENT
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Checkbox Component
    Checkbox with icon support and callbacks
]]

local Checkbox = {}
Checkbox.__index = Checkbox

--[[
    Create a new Checkbox
    
    @param config {
        Text: string - Checkbox label text
        Icon: string - Font Awesome icon name
        Value: boolean - Initial checked state
        Size: UDim2 - Container size
        Disabled: boolean - Disable checkbox
        Parent: Instance - Parent instance
        OnChange: function(value) - Value change callback
    }
]]
function Checkbox.new(config)
    local self = setmetatable({}, Checkbox)
    
    config = config or {}
    
    self.Text = config.Text or "Checkbox"
    self.Icon = config.Icon
    self.Value = config.Value or false
    self.Size = config.Size or UDim2.new(1, 0, 0, 28)
    self.Disabled = config.Disabled or false
    self.Parent = config.Parent
    
    -- Callbacks
    self.OnChange = config.OnChange
    
    self:_Build()
    self:_RegisterThemeListener()
    
    return self
end

function Checkbox:_Build()
    -- Container
    self.Frame = Utilities.Create("TextButton", {
        Name = "Checkbox",
        Size = self.Size,
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        Parent = self.Parent
    })
    
    -- Left side (icon + text) - similar to Toggle
    self.LeftContainer = Utilities.Create("Frame", {
        Name = "Left",
        Size = UDim2.new(1, -Theme.Sizes.CheckboxSize - Theme.Spacing.MD, 1, 0),
        BackgroundTransparency = 1,
        Parent = self.Frame
    })
    
    Utilities.ApplyListLayout(self.LeftContainer, {
        Direction = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = Theme.Spacing.SM
    })
    
    -- Icon
    if self.Icon then
        self.IconLabel = Icons.CreateLabel(self.Icon, 16, Theme.Colors.TextSecondary)
        self.IconLabel.LayoutOrder = 1
        self.IconLabel.Parent = self.LeftContainer
    end
    
    -- Text
    self.TextLabel = Utilities.Create("TextLabel", {
        Name = "Text",
        Size = UDim2.new(1, self.Icon and -26 or 0, 1, 0),
        BackgroundTransparency = 1,
        Text = self.Text,
        TextColor3 = Theme.Colors.TextPrimary,
        TextSize = Theme.Typography.Body,
        Font = Theme.Typography.FontFamily,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = 2,
        Parent = self.LeftContainer
    })
    
    -- Checkbox box (positioned on the right, like Toggle)
    self.Box = Utilities.Create("Frame", {
        Name = "Box",
        Size = UDim2.new(0, Theme.Sizes.CheckboxSize, 0, Theme.Sizes.CheckboxSize),
        Position = UDim2.new(1, 0, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = self.Value and Theme.Colors.Primary or Theme.Colors.InputBackground,
        BorderSizePixel = 0,
        Parent = self.Frame
    })
    
    Utilities.ApplyCorner(self.Box, Theme.BorderRadius.SM)
    self.BoxStroke = Utilities.ApplyStroke(self.Box, {
        Color = self.Value and Theme.Colors.Primary or Theme.Colors.InputBorder,
        Thickness = 1,
        Transparency = self.Value and 0 or 0.5
    })
    
    -- Checkmark
    self.Checkmark = Icons.CreateLabel("check", 14, Theme.Colors.TextPrimary)
    self.Checkmark.Name = "Checkmark"
    self.Checkmark.Position = UDim2.new(0.5, 0, 0.5, 0)
    self.Checkmark.AnchorPoint = Vector2.new(0.5, 0.5)
    self.Checkmark.TextTransparency = self.Value and 0 or 1
    self.Checkmark.Parent = self.Box
    
    -- Events
    self.Frame.Activated:Connect(function()
        if not self.Disabled then
            self:Toggle()
        end
    end)
    
    self.Frame.MouseEnter:Connect(function()
        if not self.Disabled then
            Utilities.Tween(self.BoxStroke, { 
                Color = Theme.Colors.Primary 
            })
        end
    end)
    
    self.Frame.MouseLeave:Connect(function()
        if not self.Disabled then
            Utilities.Tween(self.BoxStroke, { 
                Color = self.Value and Theme.Colors.Primary or Theme.Colors.InputBorder 
            })
        end
    end)
    
    -- Apply disabled state
    if self.Disabled then
        self:SetDisabled(true)
    end
end

-- Toggle value
function Checkbox:Toggle()
    self:SetValue(not self.Value)
end

-- Set value
function Checkbox:SetValue(value)
    self.Value = value
    
    if value then
        Utilities.Tween(self.Box, { BackgroundColor3 = Theme.Colors.Primary })
        Utilities.Tween(self.BoxStroke, { Color = Theme.Colors.Primary })
        Utilities.Tween(self.Checkmark, { TextTransparency = 0 })
        Utilities.SpringTween(self.Box, { Size = UDim2.new(0, Theme.Sizes.CheckboxSize + 2, 0, Theme.Sizes.CheckboxSize + 2) }, 0.15)
        task.delay(0.15, function()
            if self.Box then
                Utilities.SpringTween(self.Box, { Size = UDim2.new(0, Theme.Sizes.CheckboxSize, 0, Theme.Sizes.CheckboxSize) })
            end
        end)
    else
        Utilities.Tween(self.Box, { BackgroundColor3 = Theme.Colors.InputBackground })
        Utilities.Tween(self.BoxStroke, { Color = Theme.Colors.InputBorder })
        Utilities.Tween(self.Checkmark, { TextTransparency = 1 })
    end
    
    if self.OnChange then
        self.OnChange(value)
    end
end

-- Get value
function Checkbox:GetValue()
    return self.Value
end

-- Set text
function Checkbox:SetText(text)
    self.Text = text
    self.TextLabel.Text = text
end

-- Set disabled
function Checkbox:SetDisabled(disabled)
    self.Disabled = disabled
    
    if disabled then
        self.Box.BackgroundColor3 = Theme.Colors.BackgroundTertiary
        self.BoxStroke.Color = Theme.Colors.BackgroundTertiary
        self.Checkmark.TextColor3 = Theme.Colors.TextMuted
        self.TextLabel.TextColor3 = Theme.Colors.TextDisabled
        if self.IconLabel then
            self.IconLabel.TextColor3 = Theme.Colors.TextDisabled
        end
    else
        self.Box.BackgroundColor3 = self.Value and Theme.Colors.Primary or Theme.Colors.InputBackground
        self.BoxStroke.Color = self.Value and Theme.Colors.Primary or Theme.Colors.InputBorder
        self.Checkmark.TextColor3 = Theme.Colors.TextPrimary
        self.TextLabel.TextColor3 = Theme.Colors.TextPrimary
        if self.IconLabel then
            self.IconLabel.TextColor3 = Theme.Colors.TextSecondary
        end
    end
end

-- Get frame
function Checkbox:GetFrame()
    return self.Frame
end

-- Apply theme
function Checkbox:ApplyTheme()
    if not self.Disabled then
        Utilities.Tween(self.Box, { 
            BackgroundColor3 = self.Value and Theme.Colors.Primary or Theme.Colors.InputBackground 
        }, 0.2)
        Utilities.Tween(self.BoxStroke, { 
            Color = self.Value and Theme.Colors.Primary or Theme.Colors.InputBorder 
        }, 0.2)
        Utilities.Tween(self.Checkmark, { TextColor3 = Theme.Colors.TextPrimary }, 0.2)
        Utilities.Tween(self.TextLabel, { TextColor3 = Theme.Colors.TextPrimary }, 0.2)
        if self.IconLabel then
            Utilities.Tween(self.IconLabel, { TextColor3 = Theme.Colors.TextSecondary }, 0.2)
        end
    end
end

-- Register for theme updates
function Checkbox:_RegisterThemeListener()
    self._themeListenerId = Theme.OnThemeChange(function()
        self:ApplyTheme()
    end)
end

-- Destroy
function Checkbox:Destroy()
    if self.Frame then
        self.Frame:Destroy()
    end
end

-- ═══════════════════════════════════════════════════════════════
-- DROPDOWN COMPONENT
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Dropdown Component
    Single and Multiple selection dropdown with icon support
]]

local Dropdown = {}
Dropdown.__index = Dropdown

--[[
    Create a new Dropdown
    
    @param config {
        Label: string - Label text (displayed on left side)
        LabelIcon: string - Icon for label
        Text: string - Dropdown placeholder
        Icon: string - Font Awesome icon name (inside dropdown)
        Options: table - Array of options {Text, Value, Icon}
        Value: any - Initial selected value (single) or table (multiple)
        Multiple: boolean - Allow multiple selection
        MaxHeight: number - Maximum dropdown height
        Searchable: boolean - Enable search
        Size: UDim2 - Dropdown size
        DropdownWidth: UDim - Width of dropdown field (default: 0.5 scale)
        Disabled: boolean - Disable dropdown
        Parent: Instance - Parent instance
        OnChange: function(value) - Selection change callback
        OnOpen: function() - Dropdown open callback
        OnClose: function() - Dropdown close callback
    }
]]
function Dropdown.new(config)
    local self = setmetatable({}, Dropdown)
    
    config = config or {}
    
    self.Label = config.Label
    self.LabelIcon = config.LabelIcon
    self.Text = config.Text or "Select..."
    self.Icon = config.Icon
    self.Options = config.Options or {}
    self.Multiple = config.Multiple or false
    self.MaxHeight = config.MaxHeight or 200
    self.Searchable = config.Searchable or false
    self.Size = config.Size or UDim2.new(1, 0, 0, Theme.Sizes.InputHeight)
    self.DropdownWidth = config.DropdownWidth or UDim.new(0.5, 0)
    self.Disabled = config.Disabled or false
    self.Parent = config.Parent
    
    -- Initialize value
    if self.Multiple then
        self.Value = config.Value or {}
    else
        self.Value = config.Value
    end
    
    -- Callbacks
    self.OnChange = config.OnChange
    self.OnOpen = config.OnOpen
    self.OnClose = config.OnClose
    
    self.IsOpen = false
    self.OptionButtons = {}
    self.FilteredOptions = {} -- Will be initialized with all options in _Build
    
    self:_Build()
    self:_RegisterThemeListener()
    
    return self
end

function Dropdown:_Build()
    -- Main container (for label + dropdown layout)
    self.Frame = Utilities.Create("Frame", {
        Name = "Dropdown",
        Size = self.Size,
        BackgroundTransparency = 1,
        ClipsDescendants = false,
        ZIndex = 10,
        Parent = self.Parent
    })
    
    -- Calculate dropdown width (always show label, so always use DropdownWidth)
    local dropdownWidth = self.DropdownWidth
    
    -- Left side (Label + Icon) - always show label
    self.LeftContainer = Utilities.Create("Frame", {
        Name = "Left",
        Size = UDim2.new(1 - dropdownWidth.Scale, -dropdownWidth.Offset - Theme.Spacing.MD, 1, 0),
        Position = UDim2.new(0, 0, 0, 0),
        BackgroundTransparency = 1,
        Parent = self.Frame
    })
    
    Utilities.ApplyListLayout(self.LeftContainer, {
        Direction = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = Theme.Spacing.SM
    })
    
    -- Label Icon
    if self.LabelIcon then
        self.LabelIconElement = Icons.CreateLabel(self.LabelIcon, 16, Theme.Colors.TextSecondary)
        self.LabelIconElement.LayoutOrder = 1
        self.LabelIconElement.Parent = self.LeftContainer
    end
    
    -- Label Text (always show)
    self.LabelText = Utilities.Create("TextLabel", {
        Name = "Label",
        Size = UDim2.new(1, self.LabelIcon and -26 or 0, 1, 0),
        BackgroundTransparency = 1,
        Text = self.Label or "Dropdown",
        TextColor3 = Theme.Colors.TextPrimary,
        TextSize = Theme.Typography.Body,
        Font = Theme.Typography.FontFamily,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        LayoutOrder = 2,
        Parent = self.LeftContainer
    })
    
    -- Dropdown button container
    self.DropdownContainer = Utilities.Create("Frame", {
        Name = "DropdownContainer",
        Size = UDim2.new(dropdownWidth.Scale, dropdownWidth.Offset, 1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = false,
        Parent = self.Frame
    })
    
    -- Main button
    self.MainButton = Utilities.Create("TextButton", {
        Name = "MainButton",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Theme.Colors.InputBackground,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Parent = self.DropdownContainer
    })
    
    Utilities.ApplyCorner(self.MainButton, Theme.BorderRadius.LG)
    self.Stroke = Utilities.ApplyStroke(self.MainButton, {
        Color = Theme.Colors.InputBorder,
        Thickness = 1,
        Transparency = 0.5
    })
    
    -- Content container
    local contentPadding = Theme.Spacing.MD
    
    -- Icon
    if self.Icon then
        self.IconLabel = Icons.CreateLabel(self.Icon, 18, Theme.Colors.TextSecondary)
        self.IconLabel.Position = UDim2.new(0, contentPadding, 0.5, 0)
        self.IconLabel.AnchorPoint = Vector2.new(0, 0.5)
        self.IconLabel.Parent = self.MainButton
    end
    
    -- Selected text
    local iconOffset = self.Icon and 32 or 0
    self.SelectedText = Utilities.Create("TextLabel", {
        Name = "SelectedText",
        Size = UDim2.new(1, -(contentPadding * 2 + iconOffset + 24), 1, 0),
        Position = UDim2.new(0, contentPadding + iconOffset, 0, 0),
        BackgroundTransparency = 1,
        Text = self:_GetDisplayText(),
        TextColor3 = self:_HasValue() and Theme.Colors.TextPrimary or Theme.Colors.TextMuted,
        TextSize = Theme.Typography.Body,
        Font = Theme.Typography.FontFamily,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = self.MainButton
    })
    
    -- Arrow icon
    self.Arrow = Icons.CreateLabel("chevron-down", 16, Theme.Colors.TextSecondary)
    self.Arrow.Name = "Arrow"
    self.Arrow.Position = UDim2.new(1, -contentPadding - 16, 0.5, 0)
    self.Arrow.AnchorPoint = Vector2.new(0, 0.5)
    self.Arrow.Parent = self.MainButton
    
    -- Get ScreenGui for overlay
    local Players = game:GetService("Players")
    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    
    -- Create or get dropdown overlay ScreenGui
    self.OverlayGui = playerGui:FindFirstChild("UIFramework_DropdownOverlay")
    if not self.OverlayGui then
        self.OverlayGui = Utilities.Create("ScreenGui", {
            Name = "UIFramework_DropdownOverlay",
            ResetOnSpawn = false,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            DisplayOrder = 1000, -- Above other UIs
            Parent = playerGui
        })
    end
    
    -- Dropdown panel (rendered in overlay for proper display)
    self.Panel = Utilities.Create("Frame", {
        Name = "DropdownPanel",
        Size = UDim2.new(0, self.Size.X.Offset > 0 and self.Size.X.Offset or 200, 0, 0),
        Position = UDim2.new(0, 0, 0, 0),
        BackgroundColor3 = Theme.Colors.DropdownBackground,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Visible = false,
        Parent = self.OverlayGui
    })
    
    Utilities.ApplyCorner(self.Panel, Theme.BorderRadius.MD)
    Utilities.ApplyStroke(self.Panel, {
        Color = Theme.Colors.SurfaceBorder,
        Thickness = 1
    })
    
    -- Search box (if searchable)
    local searchHeight = 0
    if self.Searchable then
        searchHeight = Theme.Sizes.InputHeight + Theme.Spacing.SM
        
        self.SearchContainer = Utilities.Create("Frame", {
            Name = "SearchContainer",
            Size = UDim2.new(1, 0, 0, Theme.Sizes.InputHeight),
            BackgroundTransparency = 1,
            ZIndex = 101,
            Parent = self.Panel
        })
        
        Utilities.ApplyPadding(self.SearchContainer, {
            Top = Theme.Spacing.SM,
            Left = Theme.Spacing.SM,
            Right = Theme.Spacing.SM
        })
        
        self.SearchBox = Utilities.Create("TextBox", {
            Name = "SearchBox",
            Size = UDim2.new(1, 0, 0, Theme.Sizes.InputHeight - Theme.Spacing.SM),
            BackgroundColor3 = Theme.Colors.BackgroundTertiary,
            BorderSizePixel = 0,
            Text = "",
            PlaceholderText = "Search...",
            PlaceholderColor3 = Theme.Colors.TextMuted,
            TextColor3 = Theme.Colors.TextPrimary,
            TextSize = Theme.Typography.Body,
            Font = Theme.Typography.FontFamily,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            ZIndex = 101,
            Parent = self.SearchContainer
        })
        
        Utilities.ApplyCorner(self.SearchBox, Theme.BorderRadius.SM)
        Utilities.ApplyPadding(self.SearchBox, Theme.Spacing.SM)
        
        self.SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
            self:_FilterOptions(self.SearchBox.Text)
        end)
    end
    
    -- Options scroll frame (auto scrollbar)
    self.OptionsContainer = Utilities.Create("ScrollingFrame", {
        Name = "Options",
        Size = UDim2.new(1, 0, 1, -searchHeight),
        Position = UDim2.new(0, 0, 0, searchHeight),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Colors.Primary,
        ScrollBarImageTransparency = 0.3,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 101,
        Parent = self.Panel
    })
    
    Utilities.ApplyPadding(self.OptionsContainer, Theme.Spacing.XS)
    Utilities.ApplyListLayout(self.OptionsContainer, {
        Padding = 2
    })
    
    -- Initialize FilteredOptions with all options and build
    for _, option in ipairs(self.Options) do
        table.insert(self.FilteredOptions, option)
    end
    self:_BuildOptions()
    
    -- Events
    self.MainButton.Activated:Connect(function()
        if not self.Disabled then
            self:Toggle()
        end
    end)
    
    self.MainButton.MouseEnter:Connect(function()
        if not self.Disabled then
            Utilities.Tween(self.Stroke, { Color = Theme.Colors.Primary })
        end
    end)
    
    self.MainButton.MouseLeave:Connect(function()
        if not self.Disabled and not self.IsOpen then
            Utilities.Tween(self.Stroke, { Color = Theme.Colors.InputBorder })
        end
    end)
    
    -- Click outside to close
    local UserInputService = game:GetService("UserInputService")
    local GuiService = game:GetService("GuiService")
    self._clickConnection = UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if self.IsOpen then
                -- Check if click is outside dropdown
                -- GetMouseLocation includes GuiInset, AbsolutePosition doesn't - need to compensate
                local guiInset = GuiService:GetGuiInset()
                local mousePos = UserInputService:GetMouseLocation() - guiInset
                local buttonPos = self.MainButton.AbsolutePosition
                local buttonSize = self.MainButton.AbsoluteSize
                local panelPos = self.Panel.AbsolutePosition
                local panelSize = self.Panel.AbsoluteSize
                
                local inButton = mousePos.X >= buttonPos.X and mousePos.X <= buttonPos.X + buttonSize.X
                    and mousePos.Y >= buttonPos.Y and mousePos.Y <= buttonPos.Y + buttonSize.Y
                local inPanel = mousePos.X >= panelPos.X and mousePos.X <= panelPos.X + panelSize.X
                    and mousePos.Y >= panelPos.Y and mousePos.Y <= panelPos.Y + panelSize.Y
                
                if not inButton and not inPanel then
                    self:Close()
                end
            end
        end
    end)
    
    -- Cleanup panel when frame is destroyed
    self.Frame.Destroying:Connect(function()
        if self.Panel then
            self.Panel:Destroy()
        end
        if self._clickConnection then
            self._clickConnection:Disconnect()
        end
    end)
    
    -- Apply disabled state
    if self.Disabled then
        self:SetDisabled(true)
    end
end

function Dropdown:_BuildOptions()
    -- Clear existing
    for _, btn in pairs(self.OptionButtons) do
        btn:Destroy()
    end
    self.OptionButtons = {}
    
    -- Remove existing "No results" message
    local noResultsMsg = self.OptionsContainer:FindFirstChild("NoResults")
    if noResultsMsg then
        noResultsMsg:Destroy()
    end
    
    -- Use FilteredOptions (will be empty array if search found nothing)
    local options = self.FilteredOptions
    
    -- Show "No results" message if search returned nothing
    if #options == 0 and self.Searchable and self.SearchBox and self.SearchBox.Text ~= "" then
        Utilities.Create("TextLabel", {
            Name = "NoResults",
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundTransparency = 1,
            Text = "No results found",
            TextColor3 = Theme.Colors.TextMuted,
            TextSize = Theme.Typography.Body,
            Font = Theme.Typography.FontFamily,
            ZIndex = 102,
            Parent = self.OptionsContainer
        })
        return
    end
    
    for i, option in ipairs(options) do
        local optionText = type(option) == "table" and option.Text or tostring(option)
        local optionValue = type(option) == "table" and option.Value or option
        local optionIcon = type(option) == "table" and option.Icon or nil
        
        local optBtn = Utilities.Create("TextButton", {
            Name = "Option_" .. i,
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = Theme.Colors.DropdownItemHover,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = i,
            ZIndex = 102,
            Parent = self.OptionsContainer
        })
        
        Utilities.ApplyCorner(optBtn, Theme.BorderRadius.SM)
        
        -- Checkbox for multiple selection
        local leftOffset = Theme.Spacing.SM
        if self.Multiple then
            local checkbox = Utilities.Create("Frame", {
                Name = "Checkbox",
                Size = UDim2.new(0, 16, 0, 16),
                Position = UDim2.new(0, Theme.Spacing.SM, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = self:_IsSelected(optionValue) and Theme.Colors.Primary or Theme.Colors.InputBackground,
                BorderSizePixel = 0,
                ZIndex = 103,
                Parent = optBtn
            })
            
            Utilities.ApplyCorner(checkbox, Theme.BorderRadius.SM)
            Utilities.ApplyStroke(checkbox, {
                Color = self:_IsSelected(optionValue) and Theme.Colors.Primary or Theme.Colors.InputBorder,
                Thickness = 1
            })
            
            Utilities.Create("TextLabel", {
                Name = "Check",
                Size = UDim2.new(0, 12, 0, 12),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Text = Icons.Get("check"),
                TextColor3 = Theme.Colors.TextPrimary,
                TextTransparency = self:_IsSelected(optionValue) and 0 or 1,
                TextSize = 12,
                Font = Enum.Font.GothamBold,
                ZIndex = 104,
                Parent = checkbox
            })
            
            leftOffset = Theme.Spacing.SM + 24
        end
        
        -- Option icon
        if optionIcon then
            local optIcon = Icons.CreateLabel(optionIcon, 16, Theme.Colors.TextSecondary)
            optIcon.Position = UDim2.new(0, leftOffset, 0.5, 0)
            optIcon.AnchorPoint = Vector2.new(0, 0.5)
            optIcon.ZIndex = 103
            optIcon.Parent = optBtn
            leftOffset = leftOffset + 24
        end
        
        -- Option text
        Utilities.Create("TextLabel", {
            Name = "Text",
            Size = UDim2.new(1, -(leftOffset + Theme.Spacing.SM), 1, 0),
            Position = UDim2.new(0, leftOffset, 0, 0),
            BackgroundTransparency = 1,
            Text = optionText,
            TextColor3 = Theme.Colors.TextPrimary,
            TextSize = Theme.Typography.Body,
            Font = Theme.Typography.FontFamily,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 103,
            Parent = optBtn
        })
        
        -- Selected indicator (single selection)
        if not self.Multiple and self:_IsSelected(optionValue) then
            local selectedIcon = Icons.CreateLabel("check", 16, Theme.Colors.Primary)
            selectedIcon.Name = "Selected"
            selectedIcon.Position = UDim2.new(1, -Theme.Spacing.SM - 16, 0.5, 0)
            selectedIcon.AnchorPoint = Vector2.new(0, 0.5)
            selectedIcon.ZIndex = 103
            selectedIcon.Parent = optBtn
        end
        
        -- Hover effect
        optBtn.MouseEnter:Connect(function()
            Utilities.Tween(optBtn, { BackgroundTransparency = 0 })
        end)
        
        optBtn.MouseLeave:Connect(function()
            Utilities.Tween(optBtn, { BackgroundTransparency = 1 })
        end)
        
        -- Click handler
        optBtn.Activated:Connect(function()
            self:_SelectOption(optionValue, optionText)
        end)
        
        table.insert(self.OptionButtons, optBtn)
    end
end

function Dropdown:_FilterOptions(searchText)
    searchText = string.lower(searchText)
    self.FilteredOptions = {}
    
    if searchText == "" then
        -- Empty search = show all options
        for _, option in ipairs(self.Options) do
            table.insert(self.FilteredOptions, option)
        end
    else
        -- Filter by search text
        for _, option in ipairs(self.Options) do
            local optionText = type(option) == "table" and option.Text or tostring(option)
            if string.find(string.lower(optionText), searchText, 1, true) then
                table.insert(self.FilteredOptions, option)
            end
        end
        -- If no results, FilteredOptions stays empty = will show "No results" message
    end
    
    self:_BuildOptions()
end

function Dropdown:_SelectOption(value, text)
    if self.Multiple then
        -- Toggle selection
        local index = table.find(self.Value, value)
        if index then
            table.remove(self.Value, index)
        else
            table.insert(self.Value, value)
        end
        self:_BuildOptions()
    else
        self.Value = value
        self:Close()
    end
    
    -- Update display
    self.SelectedText.Text = self:_GetDisplayText()
    self.SelectedText.TextColor3 = self:_HasValue() and Theme.Colors.TextPrimary or Theme.Colors.TextMuted
    
    if self.OnChange then
        self.OnChange(self.Value)
    end
end

function Dropdown:_UpdateLabelTheme()
    if self.LabelText then
        self.LabelText.TextColor3 = Theme.Colors.TextPrimary
    end
    if self.LabelIconElement then
        self.LabelIconElement.TextColor3 = Theme.Colors.TextSecondary
    end
end

function Dropdown:_IsSelected(value)
    if self.Multiple then
        return table.find(self.Value, value) ~= nil
    else
        return self.Value == value
    end
end

function Dropdown:_HasValue()
    if self.Multiple then
        return #self.Value > 0
    else
        return self.Value ~= nil
    end
end

function Dropdown:_GetDisplayText()
    if self.Multiple then
        if #self.Value == 0 then
            return self.Text
        elseif #self.Value == 1 then
            -- Find text for value
            for _, option in ipairs(self.Options) do
                local optionValue = type(option) == "table" and option.Value or option
                if optionValue == self.Value[1] then
                    return type(option) == "table" and option.Text or tostring(option)
                end
            end
            return tostring(self.Value[1])
        else
            return #self.Value .. " selected"
        end
    else
        if self.Value == nil then
            return self.Text
        end
        -- Find text for value
        for _, option in ipairs(self.Options) do
            local optionValue = type(option) == "table" and option.Value or option
            if optionValue == self.Value then
                return type(option) == "table" and option.Text or tostring(option)
            end
        end
        return tostring(self.Value)
    end
end

-- Toggle dropdown
function Dropdown:Toggle()
    if self.IsOpen then
        self:Close()
    else
        self:Open()
    end
end

-- Open dropdown
function Dropdown:Open()
    if self.IsOpen or self.Disabled then return end
    
    self.IsOpen = true
    self.Panel.Visible = true
    
    -- Calculate height
    local optionCount = #self.Options
    local optionHeight = 36 + 2 -- height + padding
    local searchHeight = self.Searchable and (Theme.Sizes.InputHeight + Theme.Spacing.SM) or 0
    local totalHeight = math.min(
        optionCount * optionHeight + Theme.Spacing.XS * 2 + searchHeight,
        self.MaxHeight
    )
    
    -- Position panel below the dropdown button (using absolute position)
    -- AbsolutePosition and ScreenGui with IgnoreGuiInset = false use the same coordinate system
    -- So we don't need to subtract the inset
    local buttonPos = self.MainButton.AbsolutePosition
    local buttonSize = self.MainButton.AbsoluteSize
    local panelX = buttonPos.X
    local panelY = buttonPos.Y + buttonSize.Y + Theme.Spacing.XS
    local panelWidth = buttonSize.X
    
    self.Panel.Position = UDim2.new(0, panelX, 0, panelY)
    Utilities.Tween(self.Panel, { Size = UDim2.new(0, panelWidth, 0, totalHeight) })
    Utilities.Tween(self.Arrow, { Rotation = 180 })
    Utilities.Tween(self.Stroke, { Color = Theme.Colors.Primary })
    
    if self.Searchable and self.SearchBox then
        self.SearchBox.Text = ""
        -- Reset FilteredOptions to all options
        self.FilteredOptions = {}
        for _, option in ipairs(self.Options) do
            table.insert(self.FilteredOptions, option)
        end
        self:_BuildOptions()
        task.delay(0.1, function()
            if self.SearchBox then
                self.SearchBox:CaptureFocus()
            end
        end)
    end
    
    if self.OnOpen then
        self.OnOpen()
    end
end

-- Close dropdown
function Dropdown:Close()
    if not self.IsOpen then return end
    
    self.IsOpen = false
    
    -- Collapse panel
    local currentWidth = self.Panel.Size.X.Offset
    Utilities.Tween(self.Panel, { Size = UDim2.new(0, currentWidth, 0, 0) })
    Utilities.Tween(self.Arrow, { Rotation = 0 })
    Utilities.Tween(self.Stroke, { Color = Theme.Colors.InputBorder })
    
    task.delay(0.2, function()
        if self.Panel then
            self.Panel.Visible = false
        end
    end)
    
    if self.OnClose then
        self.OnClose()
    end
end

-- Set value
function Dropdown:SetValue(value)
    if self.Multiple then
        self.Value = type(value) == "table" and value or {}
    else
        self.Value = value
    end
    
    self.SelectedText.Text = self:_GetDisplayText()
    self.SelectedText.TextColor3 = self:_HasValue() and Theme.Colors.TextPrimary or Theme.Colors.TextMuted
    self:_BuildOptions()
end

-- Get value
function Dropdown:GetValue()
    return self.Value
end

-- Set options
function Dropdown:SetOptions(options)
    self.Options = options
    -- Reset FilteredOptions to all new options
    self.FilteredOptions = {}
    for _, option in ipairs(options) do
        table.insert(self.FilteredOptions, option)
    end
    self:_BuildOptions()
end

-- Add option
function Dropdown:AddOption(option)
    table.insert(self.Options, option)
    self:_BuildOptions()
end

-- Remove option
function Dropdown:RemoveOption(value)
    for i, option in ipairs(self.Options) do
        local optionValue = type(option) == "table" and option.Value or option
        if optionValue == value then
            table.remove(self.Options, i)
            break
        end
    end
    self:_BuildOptions()
end

-- Clear selection
function Dropdown:Clear()
    if self.Multiple then
        self.Value = {}
    else
        self.Value = nil
    end
    
    self.SelectedText.Text = self.Text
    self.SelectedText.TextColor3 = Theme.Colors.TextMuted
    self:_BuildOptions()
end

-- Set disabled
function Dropdown:SetDisabled(disabled)
    self.Disabled = disabled
    
    if disabled then
        self:Close()
        self.MainButton.BackgroundColor3 = Theme.Colors.BackgroundTertiary
        self.SelectedText.TextColor3 = Theme.Colors.TextDisabled
        self.Arrow.TextColor3 = Theme.Colors.TextDisabled
        if self.IconLabel then
            self.IconLabel.TextColor3 = Theme.Colors.TextDisabled
        end
        if self.LabelText then
            self.LabelText.TextColor3 = Theme.Colors.TextDisabled
        end
        if self.LabelIconElement then
            self.LabelIconElement.TextColor3 = Theme.Colors.TextDisabled
        end
    else
        self.MainButton.BackgroundColor3 = Theme.Colors.InputBackground
        self.SelectedText.TextColor3 = self:_HasValue() and Theme.Colors.TextPrimary or Theme.Colors.TextMuted
        self.Arrow.TextColor3 = Theme.Colors.TextSecondary
        if self.IconLabel then
            self.IconLabel.TextColor3 = Theme.Colors.TextSecondary
        end
        if self.LabelText then
            self.LabelText.TextColor3 = Theme.Colors.TextPrimary
        end
        if self.LabelIconElement then
            self.LabelIconElement.TextColor3 = Theme.Colors.TextSecondary
        end
    end
end

-- Get frame
function Dropdown:GetFrame()
    return self.Frame
end

-- Apply theme
function Dropdown:ApplyTheme()
    -- Update label theme
    self:_UpdateLabelTheme()
    
    if not self.Disabled then
        -- Main button
        Utilities.Tween(self.MainButton, { BackgroundColor3 = Theme.Colors.InputBackground }, 0.2)
        Utilities.Tween(self.Stroke, { Color = self.IsOpen and Theme.Colors.Primary or Theme.Colors.InputBorder }, 0.2)
        Utilities.Tween(self.SelectedText, { 
            TextColor3 = self:_HasValue() and Theme.Colors.TextPrimary or Theme.Colors.TextMuted 
        }, 0.2)
        Utilities.Tween(self.Arrow, { TextColor3 = Theme.Colors.TextSecondary }, 0.2)
        if self.IconLabel then
            Utilities.Tween(self.IconLabel, { TextColor3 = Theme.Colors.TextSecondary }, 0.2)
        end
        
        -- Panel
        if self.Panel then
            Utilities.Tween(self.Panel, { BackgroundColor3 = Theme.Colors.DropdownBackground }, 0.2)
            
            -- Panel stroke
            local panelStroke = self.Panel:FindFirstChildOfClass("UIStroke")
            if panelStroke then
                Utilities.Tween(panelStroke, { Color = Theme.Colors.SurfaceBorder }, 0.2)
            end
        end
        
        -- Search box
        if self.SearchBox then
            Utilities.Tween(self.SearchBox, { 
                BackgroundColor3 = Theme.Colors.BackgroundTertiary,
                TextColor3 = Theme.Colors.TextPrimary
            }, 0.2)
            self.SearchBox.PlaceholderColor3 = Theme.Colors.TextMuted
        end
        
        -- Options container scrollbar
        if self.OptionsContainer then
            self.OptionsContainer.ScrollBarImageColor3 = Theme.Colors.Primary
        end
        
        -- Rebuild options to update all colors
        self:_BuildOptions()
    end
end

-- Register for theme updates
function Dropdown:_RegisterThemeListener()
    self._themeListenerId = Theme.OnThemeChange(function()
        self:ApplyTheme()
    end)
end

-- Destroy
function Dropdown:Destroy()
    if self.Frame then
        self.Frame:Destroy()
    end
end

-- ═══════════════════════════════════════════════════════════════
-- TAB COMPONENT
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Tab Component
    Tab navigation with icon support and content switching
]]

local Tab = {}
Tab.__index = Tab

--[[
    Create a new Tab Group
    
    @param config {
        Tabs: table - Array of tab configs {Id, Text, Icon, Content}
        ActiveTab: string - Initial active tab ID
        Orientation: string - "horizontal" or "vertical"
        Size: UDim2 - Container size
        TabSize: UDim2 - Individual tab button size
        Parent: Instance - Parent instance
        OnChange: function(tabId) - Tab change callback
    }
]]
function Tab.new(config)
    local self = setmetatable({}, Tab)
    
    config = config or {}
    
    self.Tabs = config.Tabs or {}
    self.ActiveTab = config.ActiveTab
    self.Orientation = config.Orientation or "horizontal"
    self.Size = config.Size or UDim2.new(1, 0, 0, 400)
    self.TabSize = config.TabSize
    self.Parent = config.Parent
    
    -- Callbacks
    self.OnChange = config.OnChange
    
    self.TabButtons = {}
    self.TabContents = {}
    
    self:_Build()
    self:_RegisterThemeListener()
    
    return self
end

function Tab:_Build()
    -- Container
    self.Frame = Utilities.Create("Frame", {
        Name = "TabGroup",
        Size = self.Size,
        BackgroundTransparency = 1,
        Parent = self.Parent
    })
    
    -- Tab header
    local headerHeight = self.Orientation == "horizontal" and 44 or self.Size.Y.Offset
    local headerWidth = self.Orientation == "horizontal" and self.Size.X.Offset or 180
    
    self.Header = Utilities.Create("Frame", {
        Name = "Header",
        Size = self.Orientation == "horizontal" 
            and UDim2.new(1, 0, 0, headerHeight)
            or UDim2.new(0, headerWidth, 1, 0),
        BackgroundColor3 = Theme.Colors.BackgroundSecondary,
        BorderSizePixel = 0,
        Parent = self.Frame
    })
    
    if self.Orientation == "horizontal" then
        -- Bottom border
        Utilities.Create("Frame", {
            Name = "Border",
            Size = UDim2.new(1, 0, 0, 1),
            Position = UDim2.new(0, 0, 1, -1),
            BackgroundColor3 = Theme.Colors.SurfaceBorder,
            BorderSizePixel = 0,
            Parent = self.Header
        })
    else
        -- Right border
        Utilities.Create("Frame", {
            Name = "Border",
            Size = UDim2.new(0, 1, 1, 0),
            Position = UDim2.new(1, -1, 0, 0),
            BackgroundColor3 = Theme.Colors.SurfaceBorder,
            BorderSizePixel = 0,
            Parent = self.Header
        })
    end
    
    -- Tab buttons container
    self.TabButtonsContainer = Utilities.Create("Frame", {
        Name = "TabButtons",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Parent = self.Header
    })
    
    Utilities.ApplyPadding(self.TabButtonsContainer, Theme.Spacing.SM)
    Utilities.ApplyListLayout(self.TabButtonsContainer, {
        Direction = self.Orientation == "horizontal" 
            and Enum.FillDirection.Horizontal 
            or Enum.FillDirection.Vertical,
        HorizontalAlignment = self.Orientation == "horizontal" 
            and Enum.HorizontalAlignment.Left 
            or Enum.HorizontalAlignment.Center,
        VerticalAlignment = self.Orientation == "horizontal" 
            and Enum.VerticalAlignment.Center 
            or Enum.VerticalAlignment.Top,
        Padding = Theme.Spacing.XS
    })
    
    -- Content area
    self.ContentArea = Utilities.Create("Frame", {
        Name = "ContentArea",
        Size = self.Orientation == "horizontal"
            and UDim2.new(1, 0, 1, -headerHeight)
            or UDim2.new(1, -headerWidth, 1, 0),
        Position = self.Orientation == "horizontal"
            and UDim2.new(0, 0, 0, headerHeight)
            or UDim2.new(0, headerWidth, 0, 0),
        BackgroundTransparency = 1,
        Parent = self.Frame
    })
    
    -- Build tabs
    for i, tabConfig in ipairs(self.Tabs) do
        self:_BuildTab(tabConfig, i)
    end
    
    -- Set initial active tab
    if not self.ActiveTab and #self.Tabs > 0 then
        self.ActiveTab = self.Tabs[1].Id or "tab_1"
    end
    
    if self.ActiveTab then
        self:SelectTab(self.ActiveTab)
    end
end

function Tab:_BuildTab(tabConfig, index)
    local tabId = tabConfig.Id or "tab_" .. index
    local tabText = tabConfig.Text or "Tab " .. index
    local tabIcon = tabConfig.Icon
    
    -- Calculate tab size
    local tabButtonSize
    if self.TabSize then
        tabButtonSize = self.TabSize
    elseif self.Orientation == "horizontal" then
        tabButtonSize = UDim2.new(0, 120, 0, 32)
    else
        tabButtonSize = UDim2.new(1, -Theme.Spacing.SM * 2, 0, 40)
    end
    
    -- Tab button
    local tabBtn = Utilities.Create("TextButton", {
        Name = "Tab_" .. tabId,
        Size = tabButtonSize,
        BackgroundColor3 = Theme.Colors.TabInactive,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = index,
        Parent = self.TabButtonsContainer
    })
    
    Utilities.ApplyCorner(tabBtn, Theme.BorderRadius.MD)
    
    -- Button content
    local contentContainer = Utilities.Create("Frame", {
        Name = "Content",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Parent = tabBtn
    })
    
    Utilities.ApplyListLayout(contentContainer, {
        Direction = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = Theme.Spacing.SM
    })
    
    -- Icon
    local iconLabel
    if tabIcon then
        iconLabel = Icons.CreateLabel(tabIcon, 16, Theme.Colors.TextSecondary)
        iconLabel.LayoutOrder = 1
        iconLabel.Parent = contentContainer
    end
    
    -- Text
    local textLabel = Utilities.Create("TextLabel", {
        Name = "Text",
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = tabText,
        TextColor3 = Theme.Colors.TextSecondary,
        TextSize = Theme.Typography.Body,
        Font = Theme.Typography.FontFamily,
        LayoutOrder = 2,
        Parent = contentContainer
    })
    
    -- Active indicator (bottom line for horizontal, left line for vertical)
    local indicator
    if self.Orientation == "horizontal" then
        indicator = Utilities.Create("Frame", {
            Name = "Indicator",
            Size = UDim2.new(0.6, 0, 0, 2),
            Position = UDim2.new(0.5, 0, 1, 0),
            AnchorPoint = Vector2.new(0.5, 1),
            BackgroundColor3 = Theme.Colors.Primary,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = tabBtn
        })
    else
        indicator = Utilities.Create("Frame", {
            Name = "Indicator",
            Size = UDim2.new(0, 3, 0.6, 0),
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = Theme.Colors.Primary,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = tabBtn
        })
    end
    Utilities.ApplyCorner(indicator, Theme.BorderRadius.Full)
    
    -- Tab content (auto scrollbar)
    local tabContent = Utilities.Create("ScrollingFrame", {
        Name = "Content_" .. tabId,
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Colors.Primary,
        ScrollBarImageTransparency = 0.3,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.Always,
        Visible = false,
        Parent = self.ContentArea
    })
    
    Utilities.ApplyPadding(tabContent, Theme.Spacing.MD)
    Utilities.ApplyListLayout(tabContent, {
        Padding = Theme.Spacing.MD
    })
    
    -- Store references
    self.TabButtons[tabId] = {
        Button = tabBtn,
        Icon = iconLabel,
        Text = textLabel,
        Indicator = indicator
    }
    self.TabContents[tabId] = tabContent
    
    -- Events
    tabBtn.MouseEnter:Connect(function()
        if self.ActiveTab ~= tabId then
            Utilities.Tween(tabBtn, { BackgroundTransparency = 0.5 })
        end
    end)
    
    tabBtn.MouseLeave:Connect(function()
        if self.ActiveTab ~= tabId then
            Utilities.Tween(tabBtn, { BackgroundTransparency = 1 })
        end
    end)
    
    tabBtn.Activated:Connect(function()
        self:SelectTab(tabId)
    end)
    
    return tabContent, tabId
end

-- Select tab
function Tab:SelectTab(tabId)
    -- Use white text on active tab for visibility on dark TabActive background
    local activeTextColor = Color3.fromRGB(255, 255, 255)
    
    -- Deselect current tab
    if self.ActiveTab and self.TabButtons[self.ActiveTab] then
        local currentTab = self.TabButtons[self.ActiveTab]
        Utilities.Tween(currentTab.Button, { 
            BackgroundTransparency = 1,
            BackgroundColor3 = Theme.Colors.TabInactive
        })
        if currentTab.Icon then
            Utilities.Tween(currentTab.Icon, { TextColor3 = Theme.Colors.TextSecondary })
        end
        Utilities.Tween(currentTab.Text, { TextColor3 = Theme.Colors.TextSecondary })
        Utilities.Tween(currentTab.Indicator, { BackgroundTransparency = 1 })
        
        if self.TabContents[self.ActiveTab] then
            self.TabContents[self.ActiveTab].Visible = false
        end
    end
    
    -- Select new tab
    if self.TabButtons[tabId] then
        self.ActiveTab = tabId
        local newTab = self.TabButtons[tabId]
        
        Utilities.Tween(newTab.Button, { 
            BackgroundTransparency = 0,
            BackgroundColor3 = Theme.Colors.TabActive
        })
        if newTab.Icon then
            Utilities.Tween(newTab.Icon, { TextColor3 = activeTextColor })
        end
        Utilities.Tween(newTab.Text, { TextColor3 = activeTextColor })
        Utilities.Tween(newTab.Indicator, { BackgroundTransparency = 0 })
        
        if self.TabContents[tabId] then
            self.TabContents[tabId].Visible = true
        end
        
        if self.OnChange then
            self.OnChange(tabId)
        end
    end
end

-- Get tab content
function Tab:GetTabContent(tabId)
    return self.TabContents[tabId]
end

-- Add tab
function Tab:AddTab(tabConfig)
    local index = #self.Tabs + 1
    table.insert(self.Tabs, tabConfig)
    return self:_BuildTab(tabConfig, index)
end

-- Remove tab
function Tab:RemoveTab(tabId)
    if self.TabButtons[tabId] then
        self.TabButtons[tabId].Button:Destroy()
        self.TabButtons[tabId] = nil
    end
    
    if self.TabContents[tabId] then
        self.TabContents[tabId]:Destroy()
        self.TabContents[tabId] = nil
    end
    
    for i, tab in ipairs(self.Tabs) do
        if tab.Id == tabId then
            table.remove(self.Tabs, i)
            break
        end
    end
    
    -- Select first available tab if current was removed
    if self.ActiveTab == tabId then
        self.ActiveTab = nil
        if #self.Tabs > 0 then
            self:SelectTab(self.Tabs[1].Id)
        end
    end
end

-- Get active tab
function Tab:GetActiveTab()
    return self.ActiveTab
end

-- Get frame
function Tab:GetFrame()
    return self.Frame
end

-- Apply theme
function Tab:ApplyTheme()
    -- Use white text on active tab for visibility
    local activeTextColor = Color3.fromRGB(255, 255, 255)
    
    -- Update header background (tab bar)
    if self.Header then
        Utilities.Tween(self.Header, { BackgroundColor3 = Theme.Colors.BackgroundSecondary }, 0.2)
        
        -- Update border
        local border = self.Header:FindFirstChild("Border")
        if border then
            Utilities.Tween(border, { BackgroundColor3 = Theme.Colors.SurfaceBorder }, 0.2)
        end
    end
    
    -- Update scroll bar color in tab contents
    for tabId, tabContent in pairs(self.TabContents) do
        if tabContent then
            tabContent.ScrollBarImageColor3 = Theme.Colors.Primary
        end
    end
    
    -- Update all tabs
    for tabId, tabData in pairs(self.TabButtons) do
        local isActive = tabId == self.ActiveTab
        
        Utilities.Tween(tabData.Button, {
            BackgroundTransparency = isActive and 0 or 1,
            BackgroundColor3 = isActive and Theme.Colors.TabActive or Theme.Colors.TabInactive
        }, 0.2)
        
        if tabData.Icon then
            Utilities.Tween(tabData.Icon, {
                TextColor3 = isActive and activeTextColor or Theme.Colors.TextSecondary
            }, 0.2)
        end
        
        Utilities.Tween(tabData.Text, {
            TextColor3 = isActive and activeTextColor or Theme.Colors.TextSecondary
        }, 0.2)
        
        Utilities.Tween(tabData.Indicator, {
            BackgroundColor3 = Theme.Colors.Primary,
            BackgroundTransparency = isActive and 0 or 1
        }, 0.2)
    end
end

-- Register for theme updates
function Tab:_RegisterThemeListener()
    self._themeListenerId = Theme.OnThemeChange(function()
        self:ApplyTheme()
    end)
end

-- Destroy
function Tab:Destroy()
    if self.Frame then
        self.Frame:Destroy()
    end
end

-- ═══════════════════════════════════════════════════════════════
-- CONTAINER COMPONENT
-- ═══════════════════════════════════════════════════════════════

--[[
    UIFramework Container Component
    Panel Style Container with Sidebar, Header, and Content Area
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local Container = {}
Container.__index = Container

-- Import dependencies
--[[
    Create a new Panel Container
    
    @param config {
        Title: string - Panel title
        Size: UDim2 - Panel size
        Position: UDim2 - Panel position
        Draggable: boolean - Allow dragging
        Closable: boolean - Show close button
        Minimizable: boolean - Show minimize button
        ShowSidebar: boolean - Show sidebar
        SidebarWidth: number - Sidebar width
        Parent: Instance - Parent instance
        OnClose: function - Close callback
        OnMinimize: function - Minimize callback
    }
]]
function Container.new(config)
    local self = setmetatable({}, Container)
    
    config = config or {}
    
    self.Title = config.Title or "Panel"
    self.Size = config.Size or UDim2.new(0, 800, 0, 600)
    self.Position = config.Position or UDim2.new(0.5, 0, 0.5, 0) -- Center of screen
    self.Draggable = config.Draggable ~= false
    self.Closable = config.Closable ~= false
    self.Minimizable = config.Minimizable ~= false
    self.Resizable = config.Resizable ~= false -- Enable resize by default
    self.ShowSidebar = config.ShowSidebar ~= false
    self.SidebarWidth = config.SidebarWidth or Theme.Sizes.SidebarWidth
    self.MinWidth = config.MinWidth or Theme.Sizes.MinPanelWidth
    self.MinHeight = config.MinHeight or Theme.Sizes.MinPanelHeight
    self.Parent = config.Parent or Players.LocalPlayer:WaitForChild("PlayerGui")
    
    -- Transparency settings
    self.Transparency = config.Transparency or 0 -- Main panel transparency (0-1)
    self.HeaderTransparency = config.HeaderTransparency or 0
    self.SidebarTransparency = config.SidebarTransparency or 0
    self.ContentTransparency = config.ContentTransparency or 0
    
    -- Blur effect settings
    self.BlurEnabled = config.BlurEnabled or false
    self.BlurSize = config.BlurSize or 10
    
    -- Callbacks
    self.OnClose = config.OnClose
    self.OnMinimize = config.OnMinimize
    self.OnResize = config.OnResize
    
    self.Tabs = {}
    self.CurrentTab = nil
    self.IsMinimized = false
    self.IsVisible = true
    self.BlurEffect = nil
    
    self:_Build()
    self:_RegisterThemeListener()
    
    -- Apply blur if enabled
    if self.BlurEnabled then
        self:_CreateBlurEffect()
    end
    
    return self
end

-- Build the container UI
function Container:_Build()
    -- ScreenGui
    self.ScreenGui = Utilities.Create("ScreenGui", {
        Name = "UIFramework_Container",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = self.Parent
    })
    
    -- Main Frame (Modern - Supports Transparency)
    self.Frame = Utilities.Create("Frame", {
        Name = "MainFrame",
        Size = self.Size,
        Position = self.Position,
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Theme.Colors.Background,
        BackgroundTransparency = self.Transparency,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = self.ScreenGui
    })
    
    Utilities.ApplyCorner(self.Frame, Theme.BorderRadius.LG)
    
    -- Resize Handle (Bottom-Right Corner)
    if self.Resizable then
        self:_BuildResizeHandle()
    end
    
    -- Header
    self:_BuildHeader()
    
    -- Body Container
    self.BodyContainer = Utilities.Create("Frame", {
        Name = "BodyContainer",
        Size = UDim2.new(1, 0, 1, -Theme.Sizes.HeaderHeight),
        Position = UDim2.new(0, 0, 0, Theme.Sizes.HeaderHeight),
        BackgroundTransparency = 1,
        ClipsDescendants = true, -- Prevent content overflow
        Parent = self.Frame
    })
    
    -- Apply corner radius for bottom corners
    Utilities.ApplyCorner(self.BodyContainer, Theme.BorderRadius.LG)
    
    -- Sidebar
    if self.ShowSidebar then
        self:_BuildSidebar()
    end
    
    -- Content Area
    self:_BuildContentArea()
    
    -- Make draggable (from anywhere on the panel)
    if self.Draggable then
        Utilities.MakeDraggable(self.Frame, self.Frame)
    end
end

-- Build header section
function Container:_BuildHeader()
    self.Header = Utilities.Create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, Theme.Sizes.HeaderHeight),
        BackgroundColor3 = Theme.Colors.BackgroundSecondary,
        BackgroundTransparency = self.HeaderTransparency,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = self.Frame
    })
    
    -- Apply corner radius to match main frame (for top corners)
    Utilities.ApplyCorner(self.Header, Theme.BorderRadius.LG)
    
    -- Header bottom border (subtle)
    Utilities.Create("Frame", {
        Name = "Border",
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = Theme.Colors.SurfaceBorder,
        BackgroundTransparency = 0.6,
        BorderSizePixel = 0,
        Parent = self.Header
    })
    
    -- Logo/Icon container
    local logoContainer = Utilities.Create("Frame", {
        Name = "LogoContainer",
        Size = UDim2.new(0, 28, 0, 28),
        Position = UDim2.new(0, Theme.Spacing.MD, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = Theme.Colors.Primary,
        Parent = self.Header
    })
    Utilities.ApplyCorner(logoContainer, Theme.BorderRadius.MD)
    
    -- Logo Icon
    local logoIcon = Icons.CreateLabel("box", 18, Theme.Colors.TextPrimary)
    logoIcon.Name = "LogoIcon"
    logoIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
    logoIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    logoIcon.Parent = logoContainer
    
    -- Title
    self.TitleLabel = Utilities.Create("TextLabel", {
        Name = "Title",
        Size = UDim2.new(0, 200, 1, 0),
        Position = UDim2.new(0, Theme.Spacing.MD + 36, 0, 0),
        BackgroundTransparency = 1,
        Text = self.Title,
        TextColor3 = Theme.Colors.TextPrimary,
        TextSize = Theme.Typography.Subtitle,
        Font = Theme.Typography.FontFamilyBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = self.Header
    })
    
    -- Window Controls Container (macOS style)
    local controlsContainer = Utilities.Create("Frame", {
        Name = "Controls",
        Size = UDim2.new(0, 50, 0, 16),
        Position = UDim2.new(1, -Theme.Spacing.MD, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Parent = self.Header
    })
    
    Utilities.ApplyListLayout(controlsContainer, {
        Direction = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = Theme.Spacing.SM
    })
    
    -- Minimize Button (White circle)
    if self.Minimizable then
        self.MinimizeBtn = self:_CreateCircleButton(
            Color3.fromRGB(255, 255, 255), -- White
            function() self:ToggleMinimize() end
        )
        self.MinimizeBtn.Name = "MinimizeButton"
        self.MinimizeBtn.LayoutOrder = 1
        self.MinimizeBtn.Parent = controlsContainer
    end
    
    -- Close Button (Red circle)
    if self.Closable then
        self.CloseBtn = self:_CreateCircleButton(
            Color3.fromRGB(255, 95, 87), -- Red
            function() self:Close() end
        )
        self.CloseBtn.Name = "CloseButton"
        self.CloseBtn.LayoutOrder = 2
        self.CloseBtn.Parent = controlsContainer
    end
end

-- Create circular window control button (macOS style)
function Container:_CreateCircleButton(color, callback)
    local size = 14
    
    local btn = Utilities.Create("TextButton", {
        Size = UDim2.new(0, size, 0, size),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false
    })
    
    Utilities.ApplyCorner(btn, Theme.BorderRadius.Full)
    
    -- Subtle border
    Utilities.ApplyStroke(btn, {
        Color = Color3.fromRGB(0, 0, 0),
        Thickness = 1,
        Transparency = 0.8
    })
    
    btn.MouseEnter:Connect(function()
        Utilities.Tween(btn, { BackgroundTransparency = 0.2 }, 0.1)
    end)
    
    btn.MouseLeave:Connect(function()
        Utilities.Tween(btn, { BackgroundTransparency = 0 }, 0.1)
    end)
    
    btn.Activated:Connect(callback)
    
    return btn
end

-- Build resize handle (invisible, just for resizing)
function Container:_BuildResizeHandle()
    local UserInputService = game:GetService("UserInputService")
    
    self.ResizeHandle = Utilities.Create("TextButton", {
        Name = "ResizeHandle",
        Size = UDim2.new(0, 16, 0, 16),
        Position = UDim2.new(1, 0, 1, 0),
        AnchorPoint = Vector2.new(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 100,
        Parent = self.Frame
    })
    
    local isResizing = false
    local startPos = nil
    local startSize = nil
    
    self.ResizeHandle.MouseButton1Down:Connect(function()
        isResizing = true
        startPos = UserInputService:GetMouseLocation()
        startSize = self.Frame.Size
        
        local moveConnection
        local releaseConnection
        
        moveConnection = UserInputService.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement then
                local currentPos = UserInputService:GetMouseLocation()
                local delta = currentPos - startPos
                
                local newWidth = math.max(self.MinWidth, startSize.X.Offset + delta.X)
                local newHeight = math.max(self.MinHeight, startSize.Y.Offset + delta.Y)
                
                self.Frame.Size = UDim2.new(0, newWidth, 0, newHeight)
                self.Size = self.Frame.Size
                
                if self.OnResize then
                    self.OnResize(newWidth, newHeight)
                end
            end
        end)
        
        releaseConnection = UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                isResizing = false
                
                if moveConnection then moveConnection:Disconnect() end
                if releaseConnection then releaseConnection:Disconnect() end
            end
        end)
    end)
end

-- Build sidebar (fixed width for proper tab button fill)
function Container:_BuildSidebar()
    self.Sidebar = Utilities.Create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, self.SidebarWidth, 1, 0), -- Fixed width
        BackgroundColor3 = Theme.Colors.BackgroundSecondary,
        BackgroundTransparency = self.SidebarTransparency,
        BorderSizePixel = 0,
        ClipsDescendants = true, -- Prevent content overflow
        Parent = self.BodyContainer
    })
    
    -- Apply corner radius for bottom-left corner
    Utilities.ApplyCorner(self.Sidebar, Theme.BorderRadius.LG)
    
    -- Sidebar right border (subtle)
    Utilities.Create("Frame", {
        Name = "Border",
        Size = UDim2.new(0, 1, 1, 0),
        Position = UDim2.new(1, -1, 0, 0),
        BackgroundColor3 = Theme.Colors.SurfaceBorder,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Parent = self.Sidebar
    })
    
    -- Sidebar content (auto scrollbar)
    self.SidebarContent = Utilities.Create("ScrollingFrame", {
        Name = "Content",
        Size = UDim2.new(1, -2, 1, 0), -- Full width minus border
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Colors.Primary,
        ScrollBarImageTransparency = 0.5,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ClipsDescendants = true, -- Prevent content overflow
        Parent = self.Sidebar
    })
    
    Utilities.ApplyPadding(self.SidebarContent, Theme.Spacing.SM)
    Utilities.ApplyListLayout(self.SidebarContent, {
        Padding = Theme.Spacing.XS
    })
end

-- Build content area
function Container:_BuildContentArea()
    local offsetX = self.ShowSidebar and self.SidebarWidth or 0
    
    self.ContentArea = Utilities.Create("Frame", {
        Name = "ContentArea",
        Size = UDim2.new(1, -offsetX, 1, 0),
        Position = UDim2.new(0, offsetX, 0, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true, -- Prevent content overflow
        Parent = self.BodyContainer
    })
    
    -- Apply corner radius for bottom-right corner (when no sidebar, also bottom-left)
    Utilities.ApplyCorner(self.ContentArea, Theme.BorderRadius.LG)
    
    -- Content scroll frame (auto scrollbar)
    self.Content = Utilities.Create("ScrollingFrame", {
        Name = "Content",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Colors.Primary,
        ScrollBarImageTransparency = 0.3,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        HorizontalScrollBarInset = Enum.ScrollBarInset.None,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        ClipsDescendants = true, -- Prevent content overflow
        Parent = self.ContentArea
    })
    
    -- Padding inside scroll area
    Utilities.Create("UIPadding", {
        PaddingTop = UDim.new(0, Theme.Spacing.MD),
        PaddingBottom = UDim.new(0, Theme.Spacing.XL),
        PaddingLeft = UDim.new(0, Theme.Spacing.LG),
        PaddingRight = UDim.new(0, Theme.Spacing.LG),
        Parent = self.Content
    })
    -- Note: No UIListLayout here - tabs are shown one at a time, not stacked
end

-- Add a tab to sidebar
function Container:AddTab(config)
    config = config or {}
    
    local tabId = config.Id or Utilities.GenerateId()
    local tabName = config.Name or "Tab"
    local tabIcon = config.Icon or "folder"
    local callback = config.Callback
    
    -- Tab Button (Full width of sidebar)
    local tabButton = Utilities.Create("TextButton", {
        Name = "Tab_" .. tabId,
        Size = UDim2.new(1, 0, 0, 28), -- Full width, fixed height
        BackgroundColor3 = Theme.Colors.BackgroundSecondary,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Parent = self.SidebarContent
    })
    
    Utilities.ApplyCorner(tabButton, Theme.BorderRadius.MD)
    
    -- Tab Icon (positioned left)
    local iconLabel = Icons.CreateLabel(tabIcon, 16, Theme.Colors.TextSecondary)
    iconLabel.Size = UDim2.new(0, 16, 0, 16)
    iconLabel.Position = UDim2.new(0, Theme.Spacing.SM, 0.5, 0)
    iconLabel.AnchorPoint = Vector2.new(0, 0.5)
    iconLabel.Parent = tabButton
    
    -- Tab Text (positioned after icon)
    local textLabel = Utilities.Create("TextLabel", {
        Name = "Text",
        Size = UDim2.new(1, -Theme.Spacing.SM * 2 - 22, 1, 0), -- Full width minus padding and icon
        Position = UDim2.new(0, Theme.Spacing.SM + 22, 0, 0),
        BackgroundTransparency = 1,
        Text = tabName,
        TextColor3 = Theme.Colors.TextSecondary,
        TextSize = Theme.Typography.Small,
        Font = Theme.Typography.FontFamily,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = tabButton
    })
    
    -- Active indicator
    local indicator = Utilities.Create("Frame", {
        Name = "Indicator",
        Size = UDim2.new(0, 2, 0, 16),
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = Theme.Colors.Primary,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = tabButton
    })
    Utilities.ApplyCorner(indicator, Theme.BorderRadius.Full)
    
    -- Content container for this tab (auto-size for scrolling)
    local tabContent = Utilities.Create("Frame", {
        Name = "TabContent_" .. tabId,
        Size = UDim2.new(1, 0, 0, 0), -- Width 100%, Height auto
        AutomaticSize = Enum.AutomaticSize.Y, -- Auto height based on content
        BackgroundTransparency = 1,
        Visible = false,
        Parent = self.Content
    })
    
    -- List layout for tab content - items stack vertically
    local listLayout = Utilities.Create("UIListLayout", {
        Padding = UDim.new(0, Theme.Spacing.SM),
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = tabContent
    })
    
    -- Update canvas size when content changes
    listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if tabContent.Visible then
            local padding = Theme.Spacing.MD + Theme.Spacing.XL -- Top + Bottom padding
            self.Content.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + padding)
        end
    end)
    
    -- Store tab data
    self.Tabs[tabId] = {
        Id = tabId,
        Name = tabName,
        Button = tabButton,
        Icon = iconLabel,
        Text = textLabel,
        Indicator = indicator,
        Content = tabContent,
        Callback = callback
    }
    
    -- Tab interactions
    tabButton.MouseEnter:Connect(function()
        if self.CurrentTab ~= tabId then
            Utilities.Tween(tabButton, { BackgroundTransparency = 0.5 })
        end
    end)
    
    tabButton.MouseLeave:Connect(function()
        if self.CurrentTab ~= tabId then
            Utilities.Tween(tabButton, { BackgroundTransparency = 1 })
        end
    end)
    
    tabButton.Activated:Connect(function()
        self:SelectTab(tabId)
        if callback then
            callback(tabId)
        end
    end)
    
    -- Auto-select first tab
    if not self.CurrentTab then
        self:SelectTab(tabId)
    end
    
    return tabContent, tabId
end

-- Select a tab
function Container:SelectTab(tabId)
    -- Use white text on active tab (dark Primary background)
    local activeTextColor = Color3.fromRGB(255, 255, 255)
    
    -- Deselect current tab
    if self.CurrentTab and self.Tabs[self.CurrentTab] then
        local currentTab = self.Tabs[self.CurrentTab]
        Utilities.Tween(currentTab.Button, { BackgroundTransparency = 1 })
        Utilities.Tween(currentTab.Icon, { TextColor3 = Theme.Colors.TextSecondary })
        Utilities.Tween(currentTab.Text, { TextColor3 = Theme.Colors.TextSecondary })
        Utilities.Tween(currentTab.Indicator, { BackgroundTransparency = 1 })
        currentTab.Content.Visible = false
    end
    
    -- Select new tab
    if self.Tabs[tabId] then
        local newTab = self.Tabs[tabId]
        self.CurrentTab = tabId
        
        Utilities.Tween(newTab.Button, { 
            BackgroundTransparency = 0,
            BackgroundColor3 = Theme.Colors.Primary
        })
        Utilities.Tween(newTab.Icon, { TextColor3 = activeTextColor })
        Utilities.Tween(newTab.Text, { TextColor3 = activeTextColor })
        Utilities.Tween(newTab.Indicator, { BackgroundTransparency = 0 })
        newTab.Content.Visible = true
        
        -- Reset scroll position when switching tabs
        self.Content.CanvasPosition = Vector2.new(0, 0)
        
        -- Recalculate canvas size for new tab
        local listLayout = newTab.Content:FindFirstChildOfClass("UIListLayout")
        if listLayout then
            local padding = Theme.Spacing.MD + Theme.Spacing.XL
            self.Content.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + padding)
        end
    end
end

-- Get tab content
function Container:GetTabContent(tabId)
    if self.Tabs[tabId] then
        return self.Tabs[tabId].Content
    end
    return nil
end

-- Toggle minimize (instant, no animation)
function Container:ToggleMinimize()
    self.IsMinimized = not self.IsMinimized
    
    if self.IsMinimized then
        self._OriginalSize = self.Frame.Size
        self.Frame.Size = UDim2.new(0, self.Size.X.Offset, 0, Theme.Sizes.HeaderHeight)
        self.BodyContainer.Visible = false
    else
        self.Frame.Size = self._OriginalSize or self.Size
        self.BodyContainer.Visible = true
    end
    
    if self.OnMinimize then
        self.OnMinimize(self.IsMinimized)
    end
end

-- Show container (instant, no animation)
function Container:Show()
    self.IsVisible = true
    self.Frame.Visible = true
    self.Frame.Size = self.Size
    
    -- Show blur if enabled
    if self.BlurEnabled then
        self:_CreateBlurEffect()
    end
end

-- Hide container (instant, no animation)
function Container:Hide()
    self.IsVisible = false
    self.Frame.Visible = false
    
    -- Hide blur
    self:_RemoveBlurEffect()
end

-- Close container (instant, no animation)
function Container:Close()
    if self.OnClose then
        self.OnClose()
    end
    self:Hide()
    self:Destroy()
end

-- Destroy container
function Container:Destroy()
    -- Remove blur effect
    if self.BlurEffect then
        self.BlurEffect:Destroy()
        self.BlurEffect = nil
    end
    
    if self.ScreenGui then
        self.ScreenGui:Destroy()
    end
end

-- Set title
function Container:SetTitle(title)
    self.Title = title
    if self.TitleLabel then
        self.TitleLabel.Text = title
    end
end

-- Set transparency for all panel elements
function Container:SetTransparency(transparency)
    self.Transparency = transparency
    if self.Frame then
        Utilities.Tween(self.Frame, { BackgroundTransparency = transparency }, 0.2)
    end
    if self.Header then
        Utilities.Tween(self.Header, { BackgroundTransparency = transparency }, 0.2)
    end
    if self.Sidebar then
        Utilities.Tween(self.Sidebar, { BackgroundTransparency = transparency }, 0.2)
    end
end

-- Set individual transparency values
function Container:SetHeaderTransparency(transparency)
    self.HeaderTransparency = transparency
    if self.Header then
        Utilities.Tween(self.Header, { BackgroundTransparency = transparency }, 0.2)
    end
end

function Container:SetSidebarTransparency(transparency)
    self.SidebarTransparency = transparency
    if self.Sidebar then
        Utilities.Tween(self.Sidebar, { BackgroundTransparency = transparency }, 0.2)
    end
end

-- Apply current theme colors to all container elements
function Container:ApplyTheme()
    if not self.Frame then return end
    
    -- Main frame
    Utilities.Tween(self.Frame, { BackgroundColor3 = Theme.Colors.Background }, 0.2)
    
    -- Header
    if self.Header then
        Utilities.Tween(self.Header, { BackgroundColor3 = Theme.Colors.BackgroundSecondary }, 0.2)
        
        local border = self.Header:FindFirstChild("Border")
        if border then 
            Utilities.Tween(border, { BackgroundColor3 = Theme.Colors.SurfaceBorder }, 0.2)
        end
        
        local logoContainer = self.Header:FindFirstChild("LogoContainer")
        if logoContainer then
            Utilities.Tween(logoContainer, { BackgroundColor3 = Theme.Colors.Primary }, 0.2)
            local icon = logoContainer:FindFirstChild("LogoIcon")
            if icon then 
                Utilities.Tween(icon, { TextColor3 = Theme.Colors.TextPrimary }, 0.2)
            end
        end
        
        if self.TitleLabel then
            Utilities.Tween(self.TitleLabel, { TextColor3 = Theme.Colors.TextPrimary }, 0.2)
        end
        
        -- Window controls (circular buttons don't change with theme)
    end
    
    -- Sidebar
    if self.Sidebar then
        Utilities.Tween(self.Sidebar, { BackgroundColor3 = Theme.Colors.BackgroundSecondary }, 0.2)
        
        local border = self.Sidebar:FindFirstChild("Border")
        if border then 
            Utilities.Tween(border, { BackgroundColor3 = Theme.Colors.SurfaceBorder }, 0.2)
        end
        
        -- Sidebar title
        if self.SidebarContent then
            local title = self.Sidebar:FindFirstChild("SidebarTitle")
            if title then
                Utilities.Tween(title, { TextColor3 = Theme.Colors.TextMuted }, 0.2)
            end
        end
    end
    
    -- Update tabs (use white text on active tab for visibility)
    local activeTextColor = Color3.fromRGB(255, 255, 255)
    for tabId, tabData in pairs(self.Tabs) do
        if tabData.Button then
            local isActive = tabId == self.CurrentTab
            
            Utilities.Tween(tabData.Button, {
                BackgroundTransparency = isActive and 0 or 1,
                BackgroundColor3 = Theme.Colors.Primary
            }, 0.2)
            
            local icon = tabData.Button:FindFirstChild("Icon")
            if icon then
                Utilities.Tween(icon, {
                    TextColor3 = isActive and activeTextColor or Theme.Colors.TextSecondary
                }, 0.2)
            end
            
            local text = tabData.Button:FindFirstChild("Text")
            if text then
                Utilities.Tween(text, {
                    TextColor3 = isActive and activeTextColor or Theme.Colors.TextSecondary
                }, 0.2)
            end
            
            local indicator = tabData.Button:FindFirstChild("Indicator")
            if indicator then
                Utilities.Tween(indicator, {
                    BackgroundColor3 = Theme.Colors.Primary,
                    BackgroundTransparency = isActive and 0 or 1
                }, 0.2)
            end
        end
    end
    
    -- Content area
    if self.ContentArea then
        Utilities.Tween(self.ContentArea, { BackgroundColor3 = Theme.Colors.Background }, 0.2)
    end
    
    if self.Content then
        self.Content.ScrollBarImageColor3 = Theme.Colors.Primary
    end
end

-- Register for theme updates
function Container:_RegisterThemeListener()
    self._themeListenerId = Theme.OnThemeChange(function()
        self:ApplyTheme()
    end)
end

-- Create blur effect
function Container:_CreateBlurEffect()
    if self.BlurEffect then return end
    
    self.BlurEffect = Instance.new("BlurEffect")
    self.BlurEffect.Name = "UIFramework_PanelBlur"
    self.BlurEffect.Size = 0
    self.BlurEffect.Parent = Lighting
    
    -- Animate blur in
    Utilities.Tween(self.BlurEffect, { Size = self.BlurSize }, 0.3)
end

-- Remove blur effect
function Container:_RemoveBlurEffect()
    if not self.BlurEffect then return end
    
    -- Animate blur out
    Utilities.Tween(self.BlurEffect, { Size = 0 }, 0.2)
    
    task.delay(0.2, function()
        if self.BlurEffect then
            self.BlurEffect:Destroy()
            self.BlurEffect = nil
        end
    end)
end

-- Set blur enabled
function Container:SetBlurEnabled(enabled)
    self.BlurEnabled = enabled
    
    if enabled and self.IsVisible then
        self:_CreateBlurEffect()
    else
        self:_RemoveBlurEffect()
    end
end

-- Set blur size
function Container:SetBlurSize(size)
    self.BlurSize = size
    
    if self.BlurEffect then
        Utilities.Tween(self.BlurEffect, { Size = size }, 0.2)
    end
end


-- ═══════════════════════════════════════════════════════════════
-- FRAMEWORK EXPORTS & HELPERS
-- ═══════════════════════════════════════════════════════════════

-- Export all modules
UIFramework.Theme = Theme
UIFramework.Icons = Icons
UIFramework.Utilities = Utilities

-- Theme helper functions
function UIFramework.SetTheme(themeName)
    return Theme.SetTheme(themeName)
end

function UIFramework.GetCurrentTheme()
    return Theme.GetCurrentTheme()
end

function UIFramework.GetAvailableThemes()
    return Theme.GetAvailableThemes()
end
UIFramework.Label = Label
UIFramework.Input = Input
UIFramework.Button = Button
UIFramework.Toggle = Toggle
UIFramework.Slider = Slider
UIFramework.Checkbox = Checkbox
UIFramework.Dropdown = Dropdown
UIFramework.Tab = Tab
UIFramework.Container = Container

-- Quick create Panel
function UIFramework.CreatePanel(config)
    config = config or {}
    
    -- Set theme before creating panel if specified
    if config.Theme then
        Theme.SetTheme(config.Theme)
    end
    
    return Container.new({
        Title = config.Title or "Panel",
        Size = config.Size or UDim2.new(0, 700, 0, 500),
        Position = config.Position,
        Draggable = config.Draggable ~= false,
        Closable = config.Closable ~= false,
        Minimizable = config.Minimizable ~= false,
        Resizable = config.Resizable ~= false,
        ShowSidebar = config.ShowSidebar ~= false,
        SidebarWidth = config.SidebarWidth,
        MinWidth = config.MinWidth,
        MinHeight = config.MinHeight,
        Transparency = config.Transparency,
        HeaderTransparency = config.HeaderTransparency,
        SidebarTransparency = config.SidebarTransparency,
        ContentTransparency = config.ContentTransparency,
        BlurEnabled = config.BlurEnabled or false,
        BlurSize = config.BlurSize,
        Parent = config.Parent,
        OnClose = config.OnClose,
        OnMinimize = config.OnMinimize,
        OnResize = config.OnResize
    })
end

-- Alias for backward compatibility
UIFramework.CreateAdminPanel = UIFramework.CreatePanel

-- Create section header
function UIFramework.CreateSection(config)
    config = config or {}
    return Label.new({
        Text = config.Text or "Section",
        Icon = config.Icon,
        Size = UDim2.new(1, 0, 0, 32),
        TextSize = Theme.Typography.Subtitle,
        TextColor = config.Color or Theme.Colors.TextPrimary,
        Font = Theme.Typography.FontFamilyBold,
        Parent = config.Parent
    })
end

-- Create divider (responds to theme changes)
function UIFramework.CreateDivider(config)
    config = config or {}
    local divider = Utilities.Create("Frame", {
        Name = "Divider",
        Size = config.Size or UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = config.Color or Theme.Colors.SurfaceBorder,
        BorderSizePixel = 0,
        Parent = config.Parent
    })
    
    -- Register for theme updates (only if no custom color specified)
    if not config.Color then
        Theme.RegisterComponent(divider, {
            BackgroundColor3 = "SurfaceBorder"
        })
    end
    
    return divider
end

-- Create spacer
function UIFramework.CreateSpacer(config)
    config = config or {}
    return Utilities.Create("Frame", {
        Name = "Spacer",
        Size = config.Size or UDim2.new(1, 0, 0, config.Height or 16),
        BackgroundTransparency = 1,
        Parent = config.Parent
    })
end

-- Create card container
function UIFramework.CreateCard(config)
    config = config or {}

    -- Auto-height by default so stacked children never overlap. Callers can still
    -- pass an explicit Size to opt out.
    local autoSize = config.AutoSize ~= false and config.Size == nil

    local card = Utilities.Create("Frame", {
        Name = config.Name or "Card",
        Size = config.Size or UDim2.new(1, 0, 0, 0),
        AutomaticSize = autoSize and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
        BackgroundColor3 = config.Color or Theme.Colors.Surface,
        BorderSizePixel = 0,
        Parent = config.Parent
    })
    Utilities.ApplyCorner(card, Theme.BorderRadius.LG)
    Utilities.ApplyStroke(card, { Color = Theme.Colors.SurfaceBorder, Thickness = 1 })
    if config.Padding ~= false then
        Utilities.ApplyPadding(card, config.Padding or Theme.Spacing.MD)
    end
    if config.AutoLayout ~= false then
        Utilities.ApplyListLayout(card, { Padding = config.LayoutPadding or Theme.Spacing.SM })
    end
    return card
end

-- Create button group (horizontal buttons)
function UIFramework.CreateButtonGroup(config)
    config = config or {}
    local group = Utilities.Create("Frame", {
        Name = "ButtonGroup",
        Size = config.Size or UDim2.new(1, 0, 0, Theme.Sizes.ButtonHeight),
        BackgroundTransparency = 1,
        Parent = config.Parent
    })
    Utilities.ApplyListLayout(group, {
        Direction = Enum.FillDirection.Horizontal,
        HorizontalAlignment = config.Alignment or Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = config.Spacing or Theme.Spacing.SM
    })
    return group
end

-- Notification system
function UIFramework.Notify(config)
    config = config or {}
    local player = Players.LocalPlayer
    local playerGui = player:FindFirstChild("PlayerGui")
    if not playerGui then return end
    
    local screenGui = playerGui:FindFirstChild("UIFramework_Notifications")
    
    if not screenGui then
        screenGui = Utilities.Create("ScreenGui", {
            Name = "UIFramework_Notifications",
            ResetOnSpawn = false,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            Parent = playerGui
        })
        local container = Utilities.Create("Frame", {
            Name = "Container",
            Size = UDim2.new(0, 350, 1, 0),
            Position = UDim2.new(1, -20, 0, 0),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundTransparency = 1,
            Parent = screenGui
        })
        Utilities.ApplyPadding(container, Theme.Spacing.LG)
        Utilities.ApplyListLayout(container, {
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            Padding = Theme.Spacing.SM
        })
    end
    
    local container = screenGui:FindFirstChild("Container")
    if not container then return end
    
    local typeColors = {
        success = Theme.Colors.Success,
        warning = Theme.Colors.Warning,
        error = Theme.Colors.Error,
        info = Theme.Colors.Info
    }
    local typeIcons = {
        success = "circle-check",
        warning = "triangle-exclamation",
        error = "circle-xmark",
        info = "circle-info"
    }
    
    local notifType = config.Type or "info"
    local color = typeColors[notifType] or Theme.Colors.Info
    local icon = config.Icon or typeIcons[notifType]
    
    local notif = Utilities.Create("Frame", {
        Name = "Notification",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Colors.Surface,
        BorderSizePixel = 0,
        Parent = container
    })
    
    Utilities.ApplyCorner(notif, Theme.BorderRadius.MD)
    Utilities.ApplyStroke(notif, { Color = color, Thickness = 1 })
    
    -- Accent bar
    Utilities.Create("Frame", {
        Name = "Accent",
        Size = UDim2.new(0, 4, 1, 0),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        Parent = notif
    })
    
    -- Content
    local content = Utilities.Create("Frame", {
        Name = "Content",
        Size = UDim2.new(1, -8, 0, 0),
        Position = UDim2.new(0, 8, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = notif
    })
    
    Utilities.ApplyPadding(content, Theme.Spacing.MD)
    Utilities.ApplyListLayout(content, {
        Direction = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        Padding = Theme.Spacing.SM
    })
    
    -- Icon
    Utilities.Create("TextLabel", {
        Name = "Icon",
        Size = UDim2.new(0, 20, 0, 20),
        BackgroundTransparency = 1,
        Text = Icons.Get(icon),
        TextColor3 = color,
        TextSize = 18,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        LayoutOrder = 1,
        Parent = content
    })
    
    -- Text container
    local textContainer = Utilities.Create("Frame", {
        Name = "TextContainer",
        Size = UDim2.new(1, -30, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Parent = content
    })
    
    Utilities.ApplyListLayout(textContainer, { Padding = 4 })
    
    -- Title
    if config.Title then
        Utilities.Create("TextLabel", {
            Name = "Title",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = config.Title,
            TextColor3 = Theme.Colors.TextPrimary,
            TextSize = Theme.Typography.Body,
            Font = Theme.Typography.FontFamilyBold,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            LayoutOrder = 1,
            Parent = textContainer
        })
    end
    
    -- Message
    Utilities.Create("TextLabel", {
        Name = "Message",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = config.Message or "Notification",
        TextColor3 = Theme.Colors.TextSecondary,
        TextSize = Theme.Typography.Small,
        Font = Theme.Typography.FontFamily,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        LayoutOrder = 2,
        Parent = textContainer
    })
    
    -- Animate in
    notif.Position = UDim2.new(1, 0, 0, 0)
    Utilities.SpringTween(notif, { Position = UDim2.new(0, 0, 0, 0) })
    
    -- Auto dismiss
    local duration = config.Duration or 5
    task.delay(duration, function()
        if notif and notif.Parent then
            Utilities.Tween(notif, { Position = UDim2.new(1, 0, 0, 0) }, 0.3)
            task.wait(0.3)
            if notif then notif:Destroy() end
        end
    end)
    
    return notif
end

-- Return the framework
return UIFramework
