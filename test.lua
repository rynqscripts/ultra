
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "Rynq Hub",
    Icon = "https://www.image2url.com/r2/default/images/1796123681313-411b4e7d-19b5-4d20-af4b-837c23bd85f8.png",
    NewElements = true,
    Author = "@just.lucass",
    Folder = "RynqHub",

    Size = UDim2.fromOffset(580, 460),
    MinSize = Vector2.new(560, 350),
    MaxSize = Vector2.new(850, 560),

    Transparent = false,
    Theme = "Midnight",
    Resizable = true,
    SideBarWidth = 200,
    HideSearchBar = true,
    ScrollBarEnabled = false,

    BackgroundImageTransparency = 0.42,
    Background = "https://www.image2url.com/r2/default/images/1796124059594-0021f118-f3c5-4e01-b23f-3dc697b5d012.jpg",

    Topbar = {
        Height = 52,
        ButtonsType = "Mac"
    },

    OpenButton = {
        Title = "Open Example UI",
        Icon = "monitor",
        CornerRadius = UDim.new(0, 16),
        StrokeThickness = 2,
        Color = ColorSequence.new(
            Color3.fromHex("#FF0F7B"),
            Color3.fromHex("#F89B29")
        ),
        OnlyMobile = false,
        Enabled = true,
        Draggable = true,
    },

    User = {
        Enabled = true,
        Anonymous = false,

        Callback = function()
            print("Clicked the user icon")
        end,
    },
})
