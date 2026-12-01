
--========================================================
--                      R Y N Q
--                   O B S I D I A N
--              PURE BLACK / PURE WHITE UI
--========================================================

-- LOAD WINDUI
local WindUI = loadstring(game:HttpGet(
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
))()

--========================================================
--                    COLOR PALETTE
--========================================================

local Colors = {
    Black = Color3.fromRGB(0, 0, 0),
    White = Color3.fromRGB(255, 255, 255),
    Grey = Color3.fromRGB(145, 145, 145),
    DarkGrey = Color3.fromRGB(35, 35, 35),

    -- Status colors (kept separate)
    Blue = Color3.fromHex("#0091FF"),
    Green = Color3.fromHex("#22C55E"),
    Red = Color3.fromHex("#EF4444"),
    Orange = Color3.fromHex("#F59E0B"),
}

--========================================================
--                    OBSIDIAN THEME
--========================================================

WindUI:AddTheme({
    Name = "OBSIDIAN",

    Primary = Colors.White,

    White = Colors.White,
    Black = Colors.Black,

    Dialog = Colors.Black,

    Background = Colors.Black,
    BackgroundTransparency = 0,

    Hover = Colors.White,

    PanelBackground = Colors.White,
    PanelBackgroundTransparency = 0.96,

    WindowBackground = Colors.Black,

    WindowShadow = Colors.Black,

    WindowTopbarTitle = Colors.White,
    WindowTopbarAuthor = Colors.Grey,
    WindowTopbarIcon = Colors.White,
    WindowTopbarButtonIcon = Colors.White,

    WindowSearchBarBackground = Colors.DarkGrey,

    -- TAB COLORS
    TabBackground = Colors.White,
    TabBackgroundHover = Colors.White,
    TabBackgroundHoverTransparency = 0.94,

    TabBackgroundActive = Colors.White,
    TabBackgroundActiveTransparency = 0.88,

    TabText = Colors.White,
    TabTextTransparency = 0.4,
    TabTextTransparencyActive = 0,

    TabTitle = Colors.White,

    TabIcon = Colors.White,
    TabIconTransparency = 0.4,
    TabIconTransparencyActive = 0,

    TabBorderTransparency = 1,
    TabBorderTransparencyActive = 0.65,
    TabBorder = Colors.White,

    -- ELEMENTS
    ElementBackground = Colors.White,
    ElementBackgroundTransparency = 0.94,

    ElementBackgroundHover = WindUI.Creator:AddColor(
        "ElementBackground",
        "#FFFFFF",
        0.12
    ),

    ElementTitle = Colors.White,
    ElementDesc = Colors.Grey,
    ElementIcon = Colors.White,

    -- POPUPS
    PopupBackground = Colors.Black,
    PopupBackgroundTransparency = "BackgroundTransparency",

    PopupTitle = Colors.White,
    PopupContent = Colors.White,
    PopupIcon = Colors.White,

    -- DIALOGS
    DialogBackground = Colors.Black,
    DialogBackgroundTransparency = "BackgroundTransparency",

    DialogTitle = Colors.White,
    DialogContent = Colors.White,
    DialogIcon = Colors.White,

    -- TOGGLES
    Toggle = Colors.Grey,
    ToggleBar = Colors.White,

    -- CHECKBOXES
    Checkbox = Colors.Blue,
    CheckboxIcon = Colors.White,
    CheckboxBorder = Colors.White,
    CheckboxBorderTransparency = 0.75,

    -- SLIDERS
    SliderIcon = Colors.White,
    Slider = Colors.Blue,
    SliderThumb = Colors.White,
    SliderIconFrom = Colors.White,
    SliderIconTo = Colors.White,

    -- TOOLTIP
    Tooltip = Color3.fromHex("#333333"),
    TooltipText = Colors.White,

    TooltipSecondary = Colors.Blue,
    TooltipSecondaryText = Colors.White,

    -- SECTION ICONS
    TabSectionIcon = Colors.White,
    SectionIcon = Colors.White,

    SectionExpandIcon = Colors.White,
    SectionExpandIconTransparency = 0.4,

    SectionBox = Colors.White,
    SectionBoxTransparency = 0.96,

    SectionBoxBorder = Colors.White,
    SectionBoxBorderTransparency = 0.75,

    SectionBoxBackground = Colors.White,
    SectionBoxBackgroundTransparency = 0.97,

    -- SEARCH
    SearchBarBorder = Colors.White,
    SearchBarBorderTransparency = 0.75,

    -- NOTIFICATIONS
    Notification = Colors.Black,
    NotificationTitle = Colors.White,
    NotificationTitleTransparency = 0,

    NotificationContent = Colors.White,
    NotificationContentTransparency = 0.35,

    NotificationDuration = Colors.White,
    NotificationDurationTransparency = 0.85,

    NotificationBorder = Colors.White,
    NotificationBorderTransparency = 0.75,

    -- DROPDOWN
    DropdownTabBorder = Colors.White,

    -- LABEL
    LabelBackground = Colors.White,
    LabelBackgroundTransparency = 0.94,
})

--========================================================
--                    MAIN WINDOW
--========================================================

local Window = WindUI:CreateWindow({
    Title = "Rynq Hub",

    Icon = "https://www.image2url.com/r2/default/images/1796123681313-411b4e7d-19b5-4d20-af4b-837c23bd85f8.png",

    Author = "OBSIDIAN  |  RYNQ",

    Folder = "RynqHub",

    Size = UDim2.fromOffset(620, 480),

    MinSize = Vector2.new(500, 350),
    MaxSize = Vector2.new(950, 700),

    Position = UDim2.new(0.5, -310, 0.5, -240),

    Theme = "OBSIDIAN",

    Transparent = false,
    Resizable = true,

    SideBarWidth = 175,

    HideSearchBar = false,
    ScrollBarEnabled = false,

    BackgroundImageTransparency = 1,

    ShadowTransparency = 0.3,

    Radius = 12,
    ElementsRadius = 9,

    TopBarButtonIconSize = 18,

    NewElements = true,
    Acrylic = false,
    AutoScale = true,

    ToggleKey = Enum.KeyCode.RightShift,

    Topbar = {
        Height = 52,
        ButtonsType = "Mac",
    },

    -- FLOATING OPEN BUTTON
    OpenButton = {
        Title = "OBSIDIAN",

        Icon = "app-window",

        CornerRadius = UDim.new(1, 0),

        StrokeThickness = 2,

        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(
                0,
                Colors.Black
            ),

            ColorSequenceKeypoint.new(
                0.5,
                Color3.fromRGB(90, 90, 90)
            ),

            ColorSequenceKeypoint.new(
                1,
                Colors.White
            ),
        }),

        OnlyMobile = false,
        Enabled = true,
        Draggable = true,

        Scale = 0.9,
    },

    User = {
        Enabled = true,
        Anonymous = false,

        Callback = function()
            print("[OBSIDIAN] Profile clicked")
        end,
    },
})

--========================================================
--                    WINDOW TAG
--========================================================

Window:Tag({
    Title = "OBSIDIAN",
    Icon = "shield-check",
    Color = Colors.White,
})

--========================================================
--                    HOME TAB
--========================================================

local Home = Window:Tab({
    Title = "Home",
    Icon = "house",
    Desc = "Main dashboard",
})

Home:Section({
    Title = "Welcome",
})

Home:Paragraph({
    Title = "RYNQ HUB",
    Desc = "Welcome to OBSIDIAN. A pure monochrome interface built for Rynq.",
})

Home:Divider()

Home:Paragraph({
    Title = "OBSIDIAN EDITION",
    Desc = "Pure Black. Pure White. Nothing unnecessary.",
})

Home:Button({
    Title = "Center Window",
    Icon = "maximize",
    Callback = function()
        Window:SetToTheCenter()
    end,
})

--========================================================
--                    VISUALS TAB
--========================================================

local Visuals = Window:Tab({
    Title = "Visuals",
    Icon = "eye",
    Desc = "Interface appearance",
})

Visuals:Section({
    Title = "Appearance",
})

Visuals:Paragraph({
    Title = "OBSIDIAN",
    Desc = "Black backgrounds, white highlights and clean monochrome styling.",
})

Visuals:Button({
    Title = "Reapply OBSIDIAN Theme",
    Icon = "palette",
    Callback = function()
        WindUI:SetTheme("OBSIDIAN")
    end,
})

Visuals:Button({
    Title = "Toggle Transparency",
    Icon = "layers",
    Callback = function()
        Window:ToggleTransparency(true)
    end,
})

--========================================================
--                    SETTINGS TAB
--========================================================

local Settings = Window:Tab({
    Title = "Settings",
    Icon = "settings",
    Desc = "Hub settings",
})

Settings:Section({
    Title = "Window Controls",
})

Settings:Button({
    Title = "Center Window",
    Icon = "crosshair",
    Callback = function()
        Window:SetToTheCenter()
    end,
})

Settings:Button({
    Title = "Toggle Fullscreen",
    Icon = "maximize",
    Callback = function()
        Window:ToggleFullscreen()
    end,
})

Settings:Button({
    Title = "Close Interface",
    Icon = "x",
    Callback = function()
        Window:Close()
    end,
})

Settings:Section({
    Title = "Information",
})

Settings:Paragraph({
    Title = "RYNQ HUB",
    Desc = "Theme: OBSIDIAN\nVersion: 1.0\nPalette: Pure Black & Pure White",
})

--========================================================
--                    FLOATING DOCK
--========================================================

-- The draggable OpenButton acts as the floating dock launcher.
-- WindUI's sidebar holds the actual navigation tabs.

Window:OnOpen(function()
    print("[OBSIDIAN] Interface opened")
end)

Window:OnClose(function()
    print("[OBSIDIAN] Interface closed")
end)

Window:OnDestroy(function()
    print("[OBSIDIAN] Interface destroyed")
end)

--========================================================
--                    INITIALIZATION
--========================================================

print("================================")
print("       RYNQ HUB - OBSIDIAN")
print("================================")
print("[RYNQ] Theme loaded")
print("[RYNQ] Window created")
print("[RYNQ] Navigation initialized")
print("[RYNQ] Ready")
print("================================")
