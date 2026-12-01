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
    Topbar = {
  Height = 52,           -- Height of the topbar
  ButtonsType = "Mac" -- "Default" or "Mac" style
}
    User = { -- user information located at the bottom left
        Enabled = true, -- can be toggled with Window.User:Enable() or Window.User:Disable()
        Anonymous = false, -- can be toggled with Window.User:SetAnonymous(true) --(true or false)
        Callback = function() -- callback on click. optional. it can be removed
            print("clicked to the 'user icon'")
        end,
    },
})
