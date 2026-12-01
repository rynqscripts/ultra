
--==================================================
--                 R Y N Q   H U B
--              WindUI Custom Interface
--==================================================

-- Load WindUI
local success, WindUI = pcall(function()
    return loadstring(game:HttpGet(
        "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
    ))()
end)

if not success or not WindUI then
    warn("[RYNQ] Failed to load WindUI!")
    return
end

--==================================================
--                    THEME
--==================================================

WindUI:AddTheme({
    Name = "Rynq Bloodline",

    Accent = Color3.fromHex("#8B0000"),
    Background = Color3.fromHex("#100607"),
    Outline = Color3.fromHex("#5C1018"),

    Text = Color3.fromHex("#F5EEEE"),
    Placeholder = Color3.fromHex("#8B777A"),

    Button = Color3.fromHex("#4A0000"),
    Icon = Color3.fromHex("#D71920"),
})

--==================================================
--                  MAIN WINDOW
--==================================================

local Window = WindUI:CreateWindow({
    Title = "Rynq Hub",

    Icon = "https://www.image2url.com/r2/default/images/1796123681313-411b4e7d-19b5-4d20-af4b-837c23bd85f8.png",

    Author = "RYNQ  •  Premium Interface",

    Folder = "RynqHub",

    Size = UDim2.fromOffset(600, 470),

    MinSize = Vector2.new(500, 350),
    MaxSize = Vector2.new(900, 650),

    Position = UDim2.new(0.5, -300, 0.5, -235),

    Theme = "Rynq Bloodline",

    Transparent = false,
    Resizable = true,

    SideBarWidth = 190,

    HideSearchBar = false,
    ScrollBarEnabled = true,

    BackgroundImageTransparency = 0.88,

    -- Use a direct image URL or Roblox asset ID.
    Background = "https://www.image2url.com/r2/default/images/1796124059594-0021f118-f3c5-4e01-b23f-3dc697b5d012.jpg",

    ShadowTransparency = 0.25,

    Radius = 12,
    ElementsRadius = 8,

    TopBarButtonIconSize = 18,

    NewElements = true,
    Acrylic = false,

    AutoScale = true,

    Topbar = {
        Height = 52,
        ButtonsType = "Mac",
    },

    OpenButton = {
        Title = "Open Rynq Hub",
        Icon = "monitor",

        CornerRadius = UDim.new(0, 12),
        StrokeThickness = 2,

        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(
                0,
                Color3.fromHex("#8B0000")
            ),

            ColorSequenceKeypoint.new(
                1,
                Color3.fromHex("#D71920")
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
            print("[RYNQ] User profile clicked")
        end,
    },
})

--==================================================
--                    HOME TAB
--==================================================

local HomeTab = Window:Tab({
    Title = "Home",
    Icon = "house",
})

HomeTab:Section({
    Title = "Welcome to Rynq Hub",
})

HomeTab:Paragraph({
    Title = "RYNQ HUB",
    Desc = "Welcome to Rynq Hub. Your premium gaming interface.",
})

HomeTab:Divider()

HomeTab:Button({
    Title = "Recenter Window",
    Icon = "maximize",
    Callback = function()
        Window:SetToTheCenter()
    end,
})

HomeTab:Button({
    Title = "Destroy Interface",
    Icon = "trash",
    Callback = function()
        Window:Destroy()
    end,
})

--==================================================
--                  SETTINGS TAB
--==================================================

local SettingsTab = Window:Tab({
    Title = "Settings",
    Icon = "settings",
})

SettingsTab:Section({
    Title = "Interface Settings",
})

SettingsTab:Button({
    Title = "Toggle Fullscreen",
    Icon = "maximize",
    Callback = function()
        Window:ToggleFullscreen()
    end,
})

SettingsTab:Button({
    Title = "Reset Window Position",
    Icon = "crosshair",
    Callback = function()
        Window:SetToTheCenter()
    end,
})

SettingsTab:Divider()

SettingsTab:Paragraph({
    Title = "RYNQ Bloodline",
    Desc = "Custom Rynq dark crimson theme.",
})

--==================================================
--                   FINAL SETUP
--==================================================

Window:OnOpen(function()
    print("[RYNQ] Interface opened")
end)

Window:OnClose(function()
    print("[RYNQ] Interface closed")
end)

print("[RYNQ] Rynq Hub loaded successfully!")
