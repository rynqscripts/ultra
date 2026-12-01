local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "Rynq Hub", -- window title
    Icon = "door-open", -- lucide icon or "rbxassetid://" or URL. optional
    Author = "By @Lucas", -- window subtitle. optional
    Folder = "RynqHub", -- folder to save keys and images
    
    Size = UDim2.fromOffset(580, 460), -- window size
    MinSize = Vector2.new(560, 350), -- minimal window size
    MaxSize = Vector2.new(850, 560), -- maximum window size
    Transparent = flase, -- window transparency
    Theme = "Indigo", -- library theme
    Resizable = true, -- the ability to rezize window
    SideBarWidth = 200, -- sidebar (tabs) width
    HideSearchBar = true, -- hide search bar
    ScrollBarEnabled = false, -- scrollbars that are located to the right of the scroll frame
 
    BackgroundImageTransparency = 0.42, -- background image transparency
    Background = "rbxassetid://1234", -- rbxassetid
    
    User = { -- user information located at the bottom left
        Enabled = true, -- can be toggled with Window.User:Enable() or Window.User:Disable()
        Anonymous = true, -- can be toggled with Window.User:SetAnonymous(true) --(true or false)
        Callback = function() -- callback on click. optional. it can be removed
            print("clicked to the 'user icon'")
        end,
    },
    OpenButton = {
  Title = "Open Example UI",
  Icon = "monitor",
  CornerRadius = UDim.new(0,16),
  StrokeThickness = 2,
  Color = ColorSequence.new( -- only gradient 
      Color3.fromHex("FF0F7B"), 
      Color3.fromHex("F89B29")
  ),
  OnlyMobile = false,
  Enabled = true,
  Draggable = true,
},

    KeySystem = { -- key system from this library
        --  ↓ DEPRECATED
        -- Key = { "1234", "5678" },
 
        -- ✓ use this instead:
        KeyValidator = function(enteredKey)
            if enteredKey == "1234" then
                return true -- this means the key is correct
            end
            return false -- this is if the key is not correct 
        end,
 
        Note = "Example Key System.",
        
        Thumbnail = { -- the image which is located on the left. optional. it can be removed
            Image = "rbxassetid://1234",
            Title = "Thumbnail example", -- optional. it can be removed
        },
        URL = "YOUR LINK TO GET KEY (Discord, Linkvertise, Pastebin, etc.)", -- link to get the key
        
        SaveKey = true, -- automatically save and load the key.
    },
})
