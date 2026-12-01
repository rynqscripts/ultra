local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "Rynq Hub", -- window title
    Icon = "https://www.image2url.com/r2/default/images/1796123681313-411b4e7d-19b5-4d20-af4b-837c23bd85f8.png", -- lucide icon or "rbxassetid://" or URL. optional
    NewElements = true, -- new elements style. optional
    Author = "@just.lucass", -- window subtitle. optional
    Folder = "RynqHub", -- folder to save keys and images
    
    Size = UDim2.fromOffset(580, 460), -- window size
    MinSize = Vector2.new(560, 350), -- minimal window size
    MaxSize = Vector2.new(850, 560), -- maximum window size
    Transparent = false, -- window transparency
    Theme = "Midnight", -- library theme
    Resizable = true, -- the ability to rezize window
    SideBarWidth = 200, -- sidebar (tabs) width
    HideSearchBar = true, -- hide search bar
    ScrollBarEnabled = false, -- scrollbars that are located to the right of the scroll frame
 
    BackgroundImageTransparency = 0.42, -- background image transparency
    Background = "https://www.image2url.com/r2/default/images/1796124059594-0021f118-f3c5-4e01-b23f-3dc697b5d012.jpg", -- rbxassetid
    
    User = { -- user information located at the bottom left
        Enabled = true, -- can be toggled with Window.User:Enable() or Window.User:Disable()
        Anonymous = false, -- can be toggled with Window.User:SetAnonymous(true) --(true or false)
        Callback = function() -- callback on click. optional. it can be removed
            print("clicked to the 'user icon'")
        end,
    },
})

WindUI:AddTheme({
    Name = "Obsidian",

    Primary = Color3.fromHex("#8B5CF6"),

    White = Color3.fromHex("#FFFFFF"),
    Black = Color3.fromHex("#000000"),

    Dialog = Color3.fromHex("#151722"),
    Background = Color3.fromHex("#08090D"),
    BackgroundTransparency = 0,
    Hover = Color3.fromHex("#FFFFFF"),

    PanelBackground = Color3.fromHex("#FFFFFF"),
    PanelBackgroundTransparency = 0.96,

    WindowBackground = Color3.fromHex("#08090D"),
    WindowShadow = Color3.fromHex("#000000"),

    WindowTopbarTitle = Color3.fromHex("#FFFFFF"),
    WindowTopbarAuthor = Color3.fromHex("#A1A1AA"),
    WindowTopbarIcon = Color3.fromHex("#8B5CF6"),
    WindowTopbarButtonIcon = Color3.fromHex("#A1A1AA"),

    WindowSearchBarBackground = Color3.fromHex("#151722"),

    TabBackground = Color3.fromHex("#FFFFFF"),
    TabBackgroundHover = Color3.fromHex("#8B5CF6"),
    TabBackgroundHoverTransparency = 0.88,
    TabBackgroundActive = Color3.fromHex("#8B5CF6"),
    TabBackgroundActiveTransparency = 0.82,

    TabText = Color3.fromHex("#FFFFFF"),
    TabTextTransparency = 0.35,
    TabTextTransparencyActive = 0,

    TabTitle = Color3.fromHex("#FFFFFF"),
    TabIcon = Color3.fromHex("#A1A1AA"),
    TabIconTransparency = 0.4,
    TabIconTransparencyActive = 0,

    TabBorderTransparency = 1,
    TabBorderTransparencyActive = 0.65,
    TabBorder = Color3.fromHex("#8B5CF6"),

    ElementBackground = Color3.fromHex("#FFFFFF"),
    ElementBackgroundTransparency = 0.94,
    ElementBackgroundHover = WindUI.Creator:AddColor(
        "ElementBackground", "#8B5CF6", 1/10
    ),

    ElementTitle = Color3.fromHex("#FFFFFF"),
    ElementDesc = Color3.fromHex("#A1A1AA"),
    ElementIcon = Color3.fromHex("#8B5CF6"),

    PopupBackground = Color3.fromHex("#151722"),
    PopupBackgroundTransparency = 0,
    PopupTitle = Color3.fromHex("#FFFFFF"),
    PopupContent = Color3.fromHex("#D4D4D8"),
    PopupIcon = Color3.fromHex("#8B5CF6"),

    DialogBackground = Color3.fromHex("#151722"),
    DialogBackgroundTransparency = 0,
    DialogTitle = Color3.fromHex("#FFFFFF"),
    DialogContent = Color3.fromHex("#D4D4D8"),
    DialogIcon = Color3.fromHex("#8B5CF6"),

    Toggle = Color3.fromHex("#8B5CF6"),
    ToggleBar = Color3.fromHex("#FFFFFF"),

    Checkbox = Color3.fromHex("#8B5CF6"),
    CheckboxIcon = Color3.fromHex("#FFFFFF"),
    CheckboxBorder = Color3.fromHex("#8B5CF6"),
    CheckboxBorderTransparency = 0.3,

    SliderIcon = Color3.fromHex("#A78BFA"),
    Slider = Color3.fromHex("#8B5CF6"),
    SliderThumb = Color3.fromHex("#FFFFFF"),
    SliderIconFrom = Color3.fromHex("#8B5CF6"),
    SliderIconTo = Color3.fromHex("#38BDF8"),

    Tooltip = Color3.fromHex("#202130"),
    TooltipText = Color3.fromHex("#FFFFFF"),
    TooltipSecondary = Color3.fromHex("#8B5CF6"),
    TooltipSecondaryText = Color3.fromHex("#FFFFFF"),

    TabSectionIcon = Color3.fromHex("#8B5CF6"),
    SectionIcon = Color3.fromHex("#A78BFA"),

    SectionExpandIcon = Color3.fromHex("#FFFFFF"),
    SectionExpandIconTransparency = 0.4,

    SectionBox = Color3.fromHex("#FFFFFF"),
    SectionBoxTransparency = 0.95,
    SectionBoxBorder = Color3.fromHex("#8B5CF6"),
    SectionBoxBorderTransparency = 0.8,
    SectionBoxBackground = Color3.fromHex("#151722"),
    SectionBoxBackgroundTransparency = 0.15,

    SearchBarBorder = Color3.fromHex("#8B5CF6"),
    SearchBarBorderTransparency = 0.75,

    Notification = Color3.fromHex("#151722"),
    NotificationTitle = Color3.fromHex("#FFFFFF"),
    NotificationTitleTransparency = 0,
    NotificationContent = Color3.fromHex("#A1A1AA"),
    NotificationContentTransparency = 0.2,
    NotificationDuration = Color3.fromHex("#8B5CF6"),
    NotificationDurationTransparency = 0.1,
    NotificationBorder = Color3.fromHex("#8B5CF6"),
    NotificationBorderTransparency = 0.75,

    DropdownTabBorder = Color3.fromHex("#8B5CF6"),

    LabelBackground = Color3.fromHex("#8B5CF6"),
    LabelBackgroundTransparency = 0.85,
})
