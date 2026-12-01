
--========================================================
--                   R Y N Q   H U B
--                    OBSIDIAN UI
--========================================================

local WindUI = loadstring(game:HttpGet(
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
))()

--========================================================
--                       ASSETS
--========================================================

local Logo = "https://www.image2url.com/r2/default/images/1796123681313-411b4e7d-19b5-4d20-af4b-837c23bd85f8.png"

--========================================================
--                       COLORS
--========================================================

local White = Color3.fromRGB(255,255,255)
local Black = Color3.fromRGB(0,0,0)
local Grey = Color3.fromRGB(150,150,150)

--========================================================
--                    OBSIDIAN THEME
--========================================================

WindUI:AddTheme({
    Name = "OBSIDIAN",

    Primary = White,
    White = White,
    Black = Black,

    Dialog = Black,

    Background = Black,
    BackgroundTransparency = 0,

    Hover = White,

    PanelBackground = White,
    PanelBackgroundTransparency = 0.96,

    WindowBackground = Black,
    WindowShadow = Black,

    WindowTopbarTitle = White,
    WindowTopbarAuthor = Grey,
    WindowTopbarIcon = White,
    WindowTopbarButtonIcon = White,

    WindowSearchBarBackground = Black,

    TabBackground = White,
    TabBackgroundHover = White,
    TabBackgroundHoverTransparency = 0.94,

    TabBackgroundActive = White,
    TabBackgroundActiveTransparency = 0.88,

    TabText = White,
    TabTextTransparency = 0.35,
    TabTextTransparencyActive = 0,

    TabTitle = White,
    TabIcon = White,
    TabIconTransparency = 0.4,
    TabIconTransparencyActive = 0,

    TabBorderTransparency = 1,
    TabBorderTransparencyActive = 0.6,
    TabBorder = White,

    ElementBackground = White,
    ElementBackgroundTransparency = 0.94,

    ElementBackgroundHover = WindUI.Creator:AddColor(
        "ElementBackground",
        "#FFFFFF",
        0.12
    ),

    ElementTitle = White,
    ElementDesc = Grey,
    ElementIcon = White,

    PopupBackground = Black,
    PopupBackgroundTransparency = "BackgroundTransparency",
    PopupTitle = White,
    PopupContent = White,
    PopupIcon = White,

    DialogBackground = Black,
    DialogBackgroundTransparency = "BackgroundTransparency",
    DialogTitle = White,
    DialogContent = White,
    DialogIcon = White,

    Toggle = Grey,
    ToggleBar = White,

    Checkbox = Color3.fromHex("#FFFFFF"),
    CheckboxIcon = Black,
    CheckboxBorder = White,
    CheckboxBorderTransparency = 0.75,

    SliderIcon = White,
    Slider = White,
    SliderThumb = White,
    SliderIconFrom = White,
    SliderIconTo = White,

    Tooltip = Color3.fromHex("#333333"),
    TooltipText = White,
    TooltipSecondary = Grey,
    TooltipSecondaryText = White,

    TabSectionIcon = White,
    SectionIcon = White,

    SectionExpandIcon = White,
    SectionExpandIconTransparency = 0.4,

    SectionBox = White,
    SectionBoxTransparency = 0.96,
    SectionBoxBorder = White,
    SectionBoxBorderTransparency = 0.75,

    SectionBoxBackground = White,
    SectionBoxBackgroundTransparency = 0.97,

    SearchBarBorder = White,
    SearchBarBorderTransparency = 0.75,

    Notification = Black,
    NotificationTitle = White,
    NotificationTitleTransparency = 0,
    NotificationContent = White,
    NotificationContentTransparency = 0.4,
    NotificationDuration = White,
    NotificationDurationTransparency = 0.9,
    NotificationBorder = White,
    NotificationBorderTransparency = 0.7,

    DropdownTabBorder = White,

    LabelBackground = White,
    LabelBackgroundTransparency = 0.95,
})

--========================================================
--                     MAIN WINDOW
--========================================================

local Window = WindUI:CreateWindow({
    Title = "R Y N Q",

    Icon = Logo,

    Author = "OBSIDIAN EDITION",

    Folder = "RynqHub",

    Size = UDim2.fromOffset(650, 480),

    MinSize = Vector2.new(500, 350),
    MaxSize = Vector2.new(950, 700),

    Theme = "OBSIDIAN",

    Transparent = false,
    Resizable = true,

    -- Horizontal navigation
    SideBarWidth = 150,

    HideSearchBar = true,
    ScrollBarEnabled = false,

    BackgroundImageTransparency = 1,

    Radius = 14,
    ElementsRadius = 10,

    NewElements = true,
    Acrylic = false,
    AutoScale = true,

    Topbar = {
        Height = 55,
        ButtonsType = "Mac",
    },

    --====================================================
    --                 FLOATING LAUNCHER
    --====================================================

    OpenButton = {
        Title = "RYNQ  |  OBSIDIAN",

        Icon = Logo,

        CornerRadius = UDim.new(0, 14),

        StrokeThickness = 2,

        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(
                0,
                Black
            ),

            ColorSequenceKeypoint.new(
                0.5,
                Color3.fromRGB(65,65,65)
            ),

            ColorSequenceKeypoint.new(
                1,
                White
            ),
        }),

        OnlyMobile = false,
        Enabled = true,
        Draggable = true,
    },

    User = {
        Enabled = true,
        Anonymous = false,

        Callback = function()
            print("[RYNQ] Profile opened")
        end,
    },
})

--========================================================
--                      WINDOW TAG
--========================================================

Window:Tag({
    Title = "OBSIDIAN",
    Icon = "shield-check",
    Color = White,
})

--========================================================
--                       HOME TAB
--========================================================

local Home = Window:Tab({
    Title = "Home",
    Icon = "house",
    Desc = "Main dashboard",
})

Home:Section({
    Title = "Welcome to Rynq",
})

Home:Paragraph({
    Title = "OBSIDIAN",
    Desc = "Pure black. Pure white. A new Rynq experience.",
})

Home:Divider()

Home:Button({
    Title = "Center Window",
    Icon = "maximize",
    Callback = function()
        Window:SetToTheCenter()
    end,
})

--========================================================
--                      VISUALS TAB
--========================================================

local Visuals = Window:Tab({
    Title = "Visuals",
    Icon = "eye",
    Desc = "Visual configuration",
})

Visuals:Section({
    Title = "Appearance",
})

Visuals:Paragraph({
    Title = "OBSIDIAN THEME",
    Desc = "Monochrome design with white borders and deep black backgrounds.",
})

Visuals:Button({
    Title = "Apply OBSIDIAN",
    Icon = "palette",
    Callback = function()
        WindUI:SetTheme("OBSIDIAN")
    end,
})

--========================================================
--                     SETTINGS TAB
--========================================================

local Settings = Window:Tab({
    Title = "Settings",
    Icon = "settings",
    Desc = "Interface configuration",
})

Settings:Section({
    Title = "Window",
})

Settings:Button({
    Title = "Center Window",
    Icon = "crosshair",
    Callback = function()
        Window:SetToTheCenter()
    end,
})

Settings:Button({
    Title = "Fullscreen",
    Icon = "maximize",
    Callback = function()
        Window:ToggleFullscreen()
    end,
})

Settings:Section({
    Title = "Information",
})

Settings:Paragraph({
    Title = "RYNQ HUB",
    Desc = "OBSIDIAN Edition | Version 1.0",
})

--========================================================
--                     INITIALIZATION
--========================================================

Window:OnOpen(function()
    print("[RYNQ] OBSIDIAN opened")
end)

Window:OnClose(function()
    print("[RYNQ] OBSIDIAN closed")
end)

print("[RYNQ] OBSIDIAN loaded successfully")
