--========================================================
--                    R Y N Q   H U B
--                  O B S I D I A N
--          Premium monochrome WindUI interface
--========================================================

-- Load WindUI safely
local loaded, WindUI = pcall(function()
    return loadstring(game:HttpGet(
        "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
    ))()
end)

if not loaded or not WindUI then
    warn("[RYNQ] WindUI failed to load: " .. tostring(WindUI))
    return
end

--========================================================
-- ASSETS & PALETTE
--========================================================

local Logo = "https://www.image2url.com/r2/default/images/1796123681313-411b4e7d-19b5-4d20-af4b-837c23bd85f8.png"

local C = {
    Black = Color3.fromRGB(0, 0, 0),
    White = Color3.fromRGB(255, 255, 255),
    Grey = Color3.fromRGB(155, 155, 155),
    MidGrey = Color3.fromRGB(85, 85, 85),
    Dark = Color3.fromRGB(16, 16, 16),

    -- Semantic status colors; these are intentionally not theme accents.
    Success = Color3.fromRGB(46, 204, 113),
    Warning = Color3.fromRGB(255, 174, 0),
    Danger = Color3.fromRGB(239, 68, 68),
    Info = Color3.fromRGB(59, 130, 246),
}

local function notify(title, message, icon)
    WindUI:Notify({
        Title = title,
        Content = message,
        Icon = icon or "info",
        Duration = 3,
    })
end

--========================================================
-- OBSIDIAN THEME
--========================================================

WindUI:AddTheme({
    Name = "OBSIDIAN",

    Primary = C.White,
    White = C.White,
    Black = C.Black,

    Dialog = C.Dark,

    Background = C.Black,
    BackgroundTransparency = 0,
    Hover = C.White,

    PanelBackground = C.White,
    PanelBackgroundTransparency = 0.965,

    WindowBackground = C.Black,
    WindowShadow = C.Black,

    WindowTopbarTitle = C.White,
    WindowTopbarAuthor = C.Grey,
    WindowTopbarIcon = C.White,
    WindowTopbarButtonIcon = C.White,

    WindowSearchBarBackground = C.Dark,

    -- Navigation
    TabBackground = C.White,
    TabBackgroundHover = C.White,
    TabBackgroundHoverTransparency = 0.94,
    TabBackgroundActive = C.White,
    TabBackgroundActiveTransparency = 0.88,
    TabText = C.White,
    TabTextTransparency = 0.35,
    TabTextTransparencyActive = 0,
    TabTitle = C.White,
    TabIcon = C.White,
    TabIconTransparency = 0.38,
    TabIconTransparencyActive = 0,
    TabBorderTransparency = 1,
    TabBorderTransparencyActive = 0.65,
    TabBorder = C.White,

    -- Elements
    ElementBackground = C.White,
    ElementBackgroundTransparency = 0.94,
    ElementBackgroundHover = WindUI.Creator:AddColor(
        "ElementBackground",
        "#FFFFFF",
        0.12
    ),
    ElementTitle = C.White,
    ElementDesc = C.Grey,
    ElementIcon = C.White,

    -- Popups
    PopupBackground = C.Dark,
    PopupBackgroundTransparency = "BackgroundTransparency",
    PopupTitle = C.White,
    PopupContent = C.White,
    PopupIcon = C.White,

    -- Dialogs
    DialogBackground = C.Dark,
    DialogBackgroundTransparency = "BackgroundTransparency",
    DialogTitle = C.White,
    DialogContent = C.White,
    DialogIcon = C.White,

    -- Toggles
    Toggle = C.MidGrey,
    ToggleBar = C.White,

    -- Checkboxes
    Checkbox = C.White,
    CheckboxIcon = C.Black,
    CheckboxBorder = C.White,
    CheckboxBorderTransparency = 0.7,

    -- Sliders
    SliderIcon = C.White,
    Slider = C.White,
    SliderThumb = C.White,
    SliderIconFrom = C.White,
    SliderIconTo = C.White,

    -- Tooltips
    Tooltip = Color3.fromRGB(45, 45, 45),
    TooltipText = C.White,
    TooltipSecondary = C.Grey,
    TooltipSecondaryText = C.Black,

    -- Sections
    TabSectionIcon = C.White,
    SectionIcon = C.White,
    SectionExpandIcon = C.White,
    SectionExpandIconTransparency = 0.4,
    SectionBox = C.White,
    SectionBoxTransparency = 0.965,
    SectionBoxBorder = C.White,
    SectionBoxBorderTransparency = 0.78,
    SectionBoxBackground = C.White,
    SectionBoxBackgroundTransparency = 0.97,

    -- Search
    SearchBarBorder = C.White,
    SearchBarBorderTransparency = 0.78,

    -- Notifications
    Notification = C.Dark,
    NotificationTitle = C.White,
    NotificationTitleTransparency = 0,
    NotificationContent = C.White,
    NotificationContentTransparency = 0.35,
    NotificationDuration = C.White,
    NotificationDurationTransparency = 0.88,
    NotificationBorder = C.White,
    NotificationBorderTransparency = 0.72,

    DropdownTabBorder = C.White,

    LabelBackground = C.White,
    LabelBackgroundTransparency = 0.95,
})

-- Apply theme before creating the window
WindUI:SetTheme("OBSIDIAN")

--========================================================
-- WINDOW
--========================================================

local Window = WindUI:CreateWindow({
    Title = "RYNQ",
    Icon = Logo,
    Author = "OBSIDIAN  •  PREMIUM  /  V2.3",
    Folder = "RynqHub",

    Size = UDim2.fromOffset(700, 530),
    MinSize = Vector2.new(620, 460),
    MaxSize = Vector2.new(1080, 820),
    Position = UDim2.new(0.5, 0, 0.5, 0),

    Theme = "OBSIDIAN",
    Transparent = false,
    Acrylic = false,
    Resizable = true,
    AutoScale = true,
    NewElements = true,

    SideBarWidth = 190,
    HideSearchBar = true,
    ScrollBarEnabled = false,
    HidePanelBackground = false,

    BackgroundImageTransparency = 1,
    ShadowTransparency = 0.35,
    Radius = 17,
    ElementsRadius = 15,

    ToggleKey = Enum.KeyCode.RightShift,

    Topbar = {
        Height = 72,
        ButtonsType = "Mac",
    },
    TopBarButtonIconSize = 16,

    -- Floating draggable launcher with the Rynq logo.
    OpenButton = {
        Title = "RYNQ",
        Icon = Logo,
        CornerRadius = UDim.new(0, 12),
        StrokeThickness = 2,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C.Black),
            ColorSequenceKeypoint.new(0.48, Color3.fromRGB(55, 55, 55)),
            ColorSequenceKeypoint.new(1, C.White),
        }),
        OnlyMobile = false,
        Enabled = true,
        Draggable = true,
        Scale = 1,
    },

    User = {
        Enabled = true,
        Anonymous = false,
        Callback = function()
            notify("RYNQ PROFILE", "Profile panel selected.", "user")
        end,
    },
})

--========================================================
-- TOPBAR BRANDING
--========================================================

Window:Tag({
    Title = "OBSIDIAN",
    Icon = "shield-check",
    Color = C.White,
})

Window:Tag({
    Title = "V2.3",
    Icon = "sparkles",
    Color = C.Grey,
})

-- Extra Mac-style topbar shortcuts.
Window:CreateTopbarButton("rynq-status", "activity", function()
    notify("RYNQ STATUS", "OBSIDIAN is online and ready.", "check-circle")
end, 980)

Window:CreateTopbarButton("rynq-center", "crosshair", function()
    Window:SetToTheCenter()
end, 970)

--========================================================
-- HOME
--========================================================

local Home = Window:Tab({
    Title = "Overview",
    Icon = "house",
    Desc = "Your Rynq command center",
})

Home:Section({
    Title = "Welcome back",
    Icon = "sparkles",
})

Home:Paragraph({
    Title = "RYNQ  /  OBSIDIAN",
    Desc = "A clean, monochrome interface. Built around pure black, pure white, and carefully balanced details.",
})

Home:Divider()

Home:Section({
    Title = "Quick actions",
    Icon = "zap",
})

Home:Button({
    Title = "Show welcome notification",
    Desc = "Preview the OBSIDIAN notification style.",
    Icon = "bell",
    Callback = function()
        notify("WELCOME TO RYNQ", "OBSIDIAN is ready.", "sparkles")
    end,
})

Home:Button({
    Title = "Center interface",
    Desc = "Move the window back to the center of your screen.",
    Icon = "focus",
    Callback = function()
        Window:SetToTheCenter()
        notify("WINDOW CENTERED", "The interface has been repositioned.", "check")
    end,
})

--========================================================
-- PLAYER
--========================================================

local Player = Window:Tab({
    Title = "Player",
    Icon = "user-round",
    Desc = "Local player information",
})

Player:Section({
    Title = "Session",
    Icon = "activity",
})

local player = game:GetService("Players").LocalPlayer

Player:Paragraph({
    Title = "PLAYER",
    Desc = "Username: " .. tostring(player.Name)
        .. "\nDisplay name: " .. tostring(player.DisplayName)
        .. "\nUser ID: " .. tostring(player.UserId),
})

Player:Button({
    Title = "Copy username",
    Icon = "copy",
    Callback = function()
        if setclipboard then
            setclipboard(player.Name)
            notify("COPIED", "Username copied to clipboard.", "check")
        else
            notify("UNAVAILABLE", "Clipboard access is not supported by this executor.", "alert-circle")
        end
    end,
})


--========================================================
-- COMPONENTS PLAYGROUND
--========================================================

local Components = Window:Tab({
    Title = "Components",
    Icon = "blocks",
    Desc = "Interactive WindUI component showcase",
})

Components:Section({
    Title = "Live component showcase",
    Icon = "component",
})

Components:Paragraph({
    Title = "THE RYNQ COMPONENT LAB",
    Desc = "Explore toggles, sliders, selectors, text fields, keybinds, dialogs and action buttons. These are UI demonstrations and do not change game mechanics.",
    Buttons = {
        {
            Title = "Test notification",
            Icon = "bell",
            Callback = function()
                notify("COMPONENT LAB", "Your component actions are working.", "check-circle")
            end,
        },
    },
})

Components:Divider()

Components:Section({
    Title = "Switches & sliders",
    Icon = "sliders-horizontal",
})

Components:Toggle({
    Title = "Example toggle",
    Desc = "A standard interactive switch.",
    Icon = "toggle-right",
    Value = true,
    Callback = function(value)
        notify("TOGGLE UPDATED", "Example toggle: " .. tostring(value), "toggle-right")
    end,
})

Components:Toggle({
    Title = "Notifications",
    Desc = "Demo preference switch.",
    Icon = "bell",
    Value = false,
    Callback = function(value)
        print("[RYNQ] Demo notifications:", value)
    end,
})

Components:Toggle({
    Title = "Compact labels",
    Desc = "Another independent demo switch.",
    Icon = "text",
    Value = false,
    Callback = function(value)
        print("[RYNQ] Compact labels:", value)
    end,
})

Components:Slider({
    Title = "Scale preview",
    Desc = "Demo slider from 50% to 150%.",
    Step = 5,
    Value = {
        Min = 50,
        Max = 150,
        Default = 100,
    },
    Callback = function(value)
        print("[RYNQ] Scale preview:", value)
    end,
})

Components:Slider({
    Title = "Animation speed",
    Desc = "Demo value from 1 to 10.",
    Step = 1,
    Value = {
        Min = 1,
        Max = 10,
        Default = 5,
    },
    Callback = function(value)
        print("[RYNQ] Animation speed:", value)
    end,
})

Components:Divider()

Components:Section({
    Title = "Selectors",
    Icon = "list-filter",
})

Components:Dropdown({
    Title = "Select a style",
    Desc = "Choose one sample interface style.",
    Values = { "Obsidian", "Midnight", "Silver", "Classic" },
    Value = "Obsidian",
    Callback = function(value)
        notify("STYLE SELECTED", tostring(value), "palette")
    end,
})

Components:Dropdown({
    Title = "Choose modules",
    Desc = "Multi-select demonstration.",
    Values = { "Dashboard", "Player card", "Notifications", "Animations", "Widgets" },
    Value = { "Dashboard", "Notifications" },
    Multi = true,
    AllowNone = true,
    Callback = function(values)
        print("[RYNQ] Selected modules:", game:GetService("HttpService"):JSONEncode(values))
    end,
})

Components:Divider()

Components:Section({
    Title = "Text fields",
    Icon = "text-cursor-input",
})

Components:Input({
    Title = "Display name",
    Desc = "Enter a sample display name.",
    Value = "Rynq User",
    InputIcon = "user",
    Placeholder = "Type something...",
    Callback = function(value)
        print("[RYNQ] Display name input:", value)
    end,
})

Components:Input({
    Title = "Notes",
    Desc = "Multi-line text area example.",
    Value = "",
    InputIcon = "notebook-pen",
    Type = "Textarea",
    Placeholder = "Write your notes here...",
    Callback = function(value)
        print("[RYNQ] Notes updated:", #tostring(value), "characters")
    end,
})

Components:Divider()

Components:Section({
    Title = "Keybind & actions",
    Icon = "keyboard",
})

Components:Keybind({
    Title = "Demo keybind",
    Desc = "Select a key to trigger a sample notification.",
    Value = "G",
    Callback = function(value)
        notify("KEYBIND CHANGED", "Selected key: " .. tostring(value), "keyboard")
    end,
})

Components:Button({
    Title = "Open confirmation dialog",
    Desc = "Preview the native WindUI dialog component.",
    Icon = "message-square",
    Callback = function()
        local Dialog = Window:Dialog({
            Icon = "shield-check",
            Title = "RYNQ confirmation",
            Content = "This is a sample confirmation dialog for the component showcase.",
            Buttons = {
                {
                    Title = "Confirm",
                    Callback = function()
                        notify("CONFIRMED", "Dialog confirmation received.", "check")
                    end,
                },
                {
                    Title = "Cancel",
                    Callback = function()
                        notify("CANCELLED", "Dialog closed.", "x")
                    end,
                },
            },
        })
        Dialog:Show()
    end,
})

Components:Button({
    Title = "Reset demo values",
    Desc = "Restore the sample controls to their defaults.",
    Icon = "rotate-ccw",
    Callback = function()
        notify("DEMO RESET", "Reopen the tab to view the default examples.", "refresh-cw")
    end,
})

--========================================================
-- WIDGETS
--========================================================

local Widgets = Window:Tab({
    Title = "Widgets",
    Icon = "layout-dashboard",
    Desc = "Cards, status panels and utility actions",
})

Widgets:Section({
    Title = "Status cards",
    Icon = "activity",
})

Widgets:Paragraph({
    Title = "SYSTEM STATUS",
    Desc = "RYNQ HUB  •  ONLINE\nINTERFACE  •  OBSIDIAN\nCOMPONENTS  •  LOADED\nBUILD  •  V2.2",
})

Widgets:Paragraph({
    Title = "QUICK TIP",
    Desc = "Use RightShift to show or hide the interface. Drag the floating Rynq launcher to reposition it.",
    Buttons = {
        {
            Title = "Got it",
            Icon = "check",
            Callback = function()
                notify("TIP SAVED", "You're ready to explore Rynq Hub.", "check")
            end,
        },
    },
})

Widgets:Divider()

Widgets:Section({
    Title = "Quick utilities",
    Icon = "wrench",
})

Widgets:Button({
    Title = "Show current player",
    Desc = "Display the local player's name.",
    Icon = "user-round",
    Callback = function()
        notify("CURRENT PLAYER", player.Name .. "  /  " .. player.DisplayName, "user")
    end,
})

Widgets:Button({
    Title = "Copy UserId",
    Desc = "Copy your Roblox UserId if clipboard support is available.",
    Icon = "copy",
    Callback = function()
        if setclipboard then
            setclipboard(tostring(player.UserId))
            notify("COPIED", "UserId copied to clipboard.", "check")
        else
            notify("NOT SUPPORTED", "Clipboard is unavailable in this executor.", "alert-circle")
        end
    end,
})

Widgets:Button({
    Title = "Preview status dialog",
    Desc = "Open a small Rynq information dialog.",
    Icon = "info",
    Callback = function()
        local Dialog = Window:Dialog({
            Icon = "info",
            Title = "About OBSIDIAN",
            Content = "Rynq Hub is using the OBSIDIAN monochrome interface.",
            Buttons = {
                {
                    Title = "Close",
                    Callback = function()
                        print("[RYNQ] Info dialog closed")
                    end,
                },
            },
        })
        Dialog:Show()
    end,
})

--========================================================
-- PROFILE
--========================================================

local Profile = Window:Tab({
    Title = "Profile",
    Icon = "contact-round",
    Desc = "Your local session profile",
})

Profile:Section({
    Title = "Player identity",
    Icon = "user-round",
})

Profile:Paragraph({
    Title = tostring(player.DisplayName),
    Desc = "@" .. tostring(player.Name)
        .. "\nUser ID: " .. tostring(player.UserId)
        .. "\nAccount age: " .. tostring(player.AccountAge) .. " days",
})

Profile:Button({
    Title = "Copy profile username",
    Icon = "copy",
    Callback = function()
        if setclipboard then
            setclipboard("@" .. player.Name)
            notify("PROFILE COPIED", "Username copied.", "check")
        else
            notify("UNAVAILABLE", "Clipboard access is not supported.", "alert-circle")
        end
    end,
})


--========================================================
-- VISUALS
--========================================================

local Visuals = Window:Tab({
    Title = "Visuals",
    Icon = "palette",
    Desc = "Theme and interface appearance",
})

Visuals:Section({
    Title = "Theme",
    Icon = "contrast",
})

Visuals:Paragraph({
    Title = "OBSIDIAN",
    Desc = "Pure black surfaces, pure white typography, subtle borders, and neutral grey supporting text.",
})

Visuals:Button({
    Title = "Apply OBSIDIAN theme",
    Icon = "paintbrush",
    Callback = function()
        WindUI:SetTheme("OBSIDIAN")
        notify("THEME APPLIED", "OBSIDIAN is now active.", "check")
    end,
})

Visuals:Section({
    Title = "Theme palette",
    Icon = "swatch-book",
})

Visuals:Paragraph({
    Title = "CORE COLORS",
    Desc = "BLACK  #000000\nWHITE  #FFFFFF\nGREY  #9B9B9B",
})

Visuals:Paragraph({
    Title = "STATUS COLORS",
    Desc = "Success: Green\nWarning: Amber\nError: Red\nInformation: Blue\nThese are reserved for status feedback, not the main interface palette.",
})

--========================================================
-- SETTINGS
--========================================================

local Settings = Window:Tab({
    Title = "Settings",
    Icon = "settings",
    Desc = "Window controls and preferences",
})

Settings:Section({
    Title = "Window controls",
    Icon = "panels-top-left",
})

Settings:Button({
    Title = "Center window",
    Icon = "crosshair",
    Callback = function()
        Window:SetToTheCenter()
        notify("DONE", "Window centered.", "check")
    end,
})

Settings:Button({
    Title = "Toggle fullscreen",
    Icon = "maximize",
    Callback = function()
        Window:ToggleFullscreen()
    end,
})

Settings:Section({
    Title = "Launcher",
    Icon = "app-window",
})

Settings:Paragraph({
    Title = "FLOATING RYNQ BUTTON",
    Desc = "The draggable OBSIDIAN launcher uses your Rynq logo and a black-to-white edge gradient. Press RightShift to toggle the interface.",
})

Settings:Button({
    Title = "Show launcher",
    Icon = "mouse-pointer-2",
    Callback = function()
        Window:EditOpenButton({
            Enabled = true,
            Title = "RYNQ  /  OBSIDIAN",
            Icon = Logo,
            Draggable = true,
        })
        notify("LAUNCHER ENABLED", "The floating launcher is enabled.", "check")
    end,
})

--========================================================
-- ABOUT
--========================================================

local About = Window:Tab({
    Title = "About",
    Icon = "info",
    Desc = "About this interface",
})

About:Section({
    Title = "RYNQ HUB",
    Icon = "shield",
})

About:Paragraph({
    Title = "OBSIDIAN EDITION",
    Desc = "Version 2.3\nInterface: WindUI\nTheme: OBSIDIAN\nComponents: Expanded showcase\nDesign: Pure monochrome",
})

About:Button({
    Title = "Show status",
    Icon = "activity",
    Callback = function()
        notify("RYNQ STATUS", "The interface is running.", "check")
    end,
})

--========================================================
-- LIFECYCLE
--========================================================

Window:OnOpen(function()
    print("[RYNQ] OBSIDIAN opened")
end)

Window:OnClose(function()
    print("[RYNQ] OBSIDIAN closed")
end)

Window:OnDestroy(function()
    print("[RYNQ] OBSIDIAN destroyed")
end)

print("==========================================")
print("          RYNQ HUB  |  OBSIDIAN")
print("==========================================")
print("[RYNQ] Theme: OBSIDIAN")
print("[RYNQ] NewElements: enabled")
print("[RYNQ] Mac topbar: 72px")
print("[RYNQ] Compact frame: 700x530")
print("[RYNQ] Large component styling: enabled")
print("[RYNQ] Navigation: initialized")
print("[RYNQ] Component lab: loaded")
print("[RYNQ] Widgets and profile: loaded")
print("[RYNQ] Floating launcher: enabled")
print("[RYNQ] Ready")
print("==========================================")
