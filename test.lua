local Halcyon = loadstring(game:HttpGet("https://raw.githubusercontent.com/ScriptsForDays/Halcyon/main/dist/Halcyon.luau"))()
local Window = Halcyon:CreateWindow({
	Title = "My Hub",
    Icon = "https://www.image2url.com/r2/default/images/1796123681313-411b4e7d-19b5-4d20-af4b-837c23bd85f8.png",
	HeaderStyle = "Sidebar",
	Close = false,
	NotificationCenter = true,
})
Window:Set("Search", false)
