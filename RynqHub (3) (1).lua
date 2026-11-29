-- ╔══════════════════════════════════════════════╗
-- ║  RYNQ HUB  ·  Graphite Premium  ·  v2.0      ║
-- ║  Home · Games · Universal · Wallhop · Tools  ║
-- ║  Developed by Lucas the Founder · RYNQ TEAM  ║
-- ╚══════════════════════════════════════════════╝

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local Workspace        = game:GetService("Workspace")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService      = game:GetService("TextService")
local Lighting         = game:GetService("Lighting")
local Stats            = game:GetService("Stats")
local TeleportService  = game:GetService("TeleportService")
local HttpService      = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")

local genv = getgenv()
if genv.RynqHubUnload then pcall(genv.RynqHubUnload) end

local player = Players.LocalPlayer
local Cleanup = {}
local function track(c) Cleanup[#Cleanup + 1] = c return c end
local alive = true

-- Global wallhop config (editable live: getgenv().Wallhop_Config.flickAngle = 45)
genv.Wallhop_Config = {
	wallCheckDistance = 2.5,
	jumpCooldown      = 0.3,
	flickAngle        = 60,
	flickDuration     = 0.25,
	autoWallHop       = true,
	requireVertical   = true,
	sampleBand        = 1.2,
	sampleCount       = 9,
	seamTolerance     = 0.6,
	directions        = 8,
}
local function C() return genv.Wallhop_Config end

-- =====================================================================
-- WALLHOP LOGIC  (by @Lucas)
-- =====================================================================
local humanoid, hrp
do
	local lastJumpTime = 0
	local flick = { active = false, t = 0, baseYaw = 0 }

	local rayParams = RaycastParams.new()
	local okF, ft = pcall(function() return Enum.RaycastFilterType.Exclude end)
	rayParams.FilterType = okF and ft or Enum.RaycastFilterType.Blacklist
	rayParams.IgnoreWater = true

	local RAY_DIRS = {}
	for i = 0, C().directions - 1 do
		local a = (i / C().directions) * math.pi * 2
		RAY_DIRS[i + 1] = Vector3.new(math.cos(a), 0, math.sin(a))
	end

	local function normalizeAngle(a) return (a + math.pi) % (2 * math.pi) - math.pi end
	local function getYaw(cf) local l = cf.LookVector return math.atan2(-l.X, -l.Z) end
	local function smoothstep(s) s = math.clamp(s, 0, 1) return s * s * (3 - 2 * s) end

	local function setYawAbsolute(yaw)
		local cf, pos = hrp.CFrame, hrp.CFrame.Position
		local delta = normalizeAngle(yaw - getYaw(cf))
		if math.abs(delta) < 1e-4 then return end
		local lv, av = hrp.AssemblyLinearVelocity, hrp.AssemblyAngularVelocity
		hrp.CFrame = CFrame.new(pos) * CFrame.Angles(0, delta, 0) * (cf - pos)
		hrp.AssemblyLinearVelocity  = lv
		hrp.AssemblyAngularVelocity = av
	end

	local function getFeetY()
		return hrp.Position.Y - hrp.Size.Y * 0.5 - (humanoid.HipHeight or 0)
	end

	local function isWallHit(result)
		if not result or not result.Instance or not result.Instance.CanCollide then return false end
		if C().requireVertical and math.abs(result.Normal.Y) >= 0.35 then return false end
		return true
	end

	local function findSeam()
		local origin = hrp.Position
		local feetY  = getFeetY()
		local halfBand = C().sampleBand
		local n        = C().sampleCount
		local step     = (halfBand * 2) / (n - 1)
		for _, dir in ipairs(RAY_DIRS) do
			local prevPart, prevY = nil, nil
			for k = 1, n do
				local y = feetY - halfBand + step * (k - 1)
				local o = Vector3.new(origin.X, y, origin.Z)
				local r = Workspace:Raycast(o, dir * C().wallCheckDistance, rayParams)
				if isWallHit(r) then
					local part = r.Instance
					if prevPart and part ~= prevPart then
						local seamY = (prevY + y) * 0.5
						if math.abs(seamY - feetY) <= C().seamTolerance then return true end
					end
					prevPart = part
					prevY    = y
				else
					prevPart, prevY = nil, nil
				end
			end
		end
		return false
	end

	local function startFlick()
		if flick.active then return end
		flick.active  = true
		flick.t       = 0
		flick.baseYaw = getYaw(hrp.CFrame)
		humanoid.AutoRotate = false
	end

	local function updateFlick(dt)
		if not flick.active then return end
		flick.t = flick.t + dt
		local a = math.clamp(flick.t / C().flickDuration, 0, 1)
		local angle = math.rad(C().flickAngle)
		local offset
		if a < 1/3 then
			offset = -angle * smoothstep(a * 3)
		elseif a < 2/3 then
			offset = -angle + (2 * angle) * smoothstep((a - 1/3) * 3)
		else
			offset = angle - angle * smoothstep((a - 2/3) * 3)
		end
		setYawAbsolute(flick.baseYaw + offset)
		if a >= 1 then
			flick.active = false
			setYawAbsolute(flick.baseYaw)
			humanoid.AutoRotate = true
		end
	end

	local function onCharacter(char)
		humanoid = char:WaitForChild("Humanoid")
		hrp      = char:WaitForChild("HumanoidRootPart")
		rayParams.FilterDescendantsInstances = { char }
		flick.active = false
		lastJumpTime = 0
	end

	track(player.CharacterAdded:Connect(onCharacter))
	if player.Character then task.spawn(onCharacter, player.Character) end

	track(RunService.RenderStepped:Connect(function(dt)
		if not alive then return end
		if not hrp or not humanoid or humanoid.Health <= 0 then return end
		updateFlick(dt)
		if not C().autoWallHop then return end
		if flick.active then return end
		if os.clock() - lastJumpTime < C().jumpCooldown then return end
		if humanoid.FloorMaterial ~= Enum.Material.Air then return end
		local state = humanoid:GetState()
		if state == Enum.HumanoidStateType.Climbing or state == Enum.HumanoidStateType.Swimming then return end
		if not findSeam() then return end
		lastJumpTime = os.clock()
		startFlick()
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end))
end

-- =====================================================================
-- THEME
-- =====================================================================
local P0 = Color3.fromHex("0E0E10")
local P1 = Color3.fromHex("232327")
local P2 = Color3.fromHex("3E3E45")
local P3 = Color3.fromHex("63636E")
local P4 = Color3.fromHex("9A9AA6")
local P5 = Color3.fromHex("C9C9D2")
local P6 = Color3.fromHex("F2F2F5")
local GREEN = Color3.fromRGB(48, 209, 88)
local RED   = Color3.fromRGB(255, 69, 58)


-- Themes: P0 (darkest) .. P6 (lightest). The chosen theme is remembered between runs.
local THEMES = {
	{ name = "Graphite", p = { "0E0E10", "232327", "3E3E45", "63636E", "9A9AA6", "C9C9D2", "F2F2F5" } },
	{ name = "Midnight", p = { "090C14", "151A29", "283250", "4B5A80", "8E9DBF", "C0CAE3", "EEF3FF" } },
	{ name = "Crimson",  p = { "120809", "2A1417", "4D2A2F", "7F484F", "BA8B91", "E0BFC3", "FFF1F2" } },
	{ name = "Emerald",  p = { "08120D", "14281F", "244638", "427564", "86B8A5", "BFDFD1", "EFFFF7" } },
	{ name = "Violet",   p = { "0F0A16", "211729", "3E2C58", "6C5294", "A996CF", "D1C4EA", "F6F0FF" } },
	{ name = "Gold",     p = { "120E07", "2A220F", "4D401C", "806C34", "BEA96B", "E2D4A2", "FFF8E1" } },
	{ name = "Ocean",    p = { "07111A", "10252E", "1E4350", "3A7384", "7FB8C8", "B8DEE8", "EAFBFF" } },
	{ name = "Rose",     p = { "140A10", "2C1622", "4F2A40", "834968", "C58CAC", "E5C0D3", "FFF0F7" } },
}
local currentTheme = "Graphite"
local THEME_FILE = "RynqHub_theme.txt"
local function setPalette(def)
	local c = {}
	for i, h in ipairs(def.p) do c[i] = Color3.fromHex(h) end
	P0, P1, P2, P3, P4, P5, P6 = c[1], c[2], c[3], c[4], c[5], c[6], c[7]
	currentTheme = def.name
end
pcall(function()
	if isfile and readfile and isfile(THEME_FILE) then
		local want = readfile(THEME_FILE)
		for _, t in ipairs(THEMES) do
			if t.name == want then setPalette(t) end
		end
	end
end)

local LOGO_URL      = "https://www.image2url.com/r2/default/images/1795773751010-60417bde-59ae-4081-9f06-08d2c460e67c.png"
local LOGO_FALLBACK = "rbxthumb://type=Asset&id=1000110745&w=420&h=420"
local LOGO_FILE     = "RynqHub_logo.png"

-- =====================================================================
-- HELPERS
-- =====================================================================
local function tw(obj, t, props, style, dir)
	local tween = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

local function getGuiParent()
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then return h end
	ok, h = pcall(function() return game:GetService("CoreGui") end)
	if ok and h then return h end
	return player:WaitForChild("PlayerGui")
end

local guiParent = getGuiParent()
for _, n in ipairs({ "RynqHub" }) do
	local o = guiParent:FindFirstChild(n)
	if o then o:Destroy() end
end
pcall(function()
	local ob = Lighting:FindFirstChild("RynqBlur")
	if ob then ob:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "RynqHub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent

local blur = Instance.new("BlurEffect")
blur.Name = "RynqBlur"
blur.Size = 0
pcall(function() blur.Parent = Lighting end)

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(0, 12)
	c.Parent = o
	return c
end

local function stroke(o, color, th, transp)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = th or 1
	s.Transparency = transp or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

-- animated outline: a bright arc travelling round a dim graphite border
local function premiumStroke(o, th, seconds)
	local s = Instance.new("UIStroke")
	s.Thickness = th
	s.Color = P6
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.00, P2),
		ColorSequenceKeypoint.new(0.20, P6),
		ColorSequenceKeypoint.new(0.40, P2),
		ColorSequenceKeypoint.new(0.70, P3),
		ColorSequenceKeypoint.new(0.85, P5),
		ColorSequenceKeypoint.new(1.00, P2),
	})
	g.Parent = s
	TweenService:Create(g, TweenInfo.new(seconds or 5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	return s, g
end

local function label(par, text, size, font, color, pos, sz, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color or P6
	l.TextSize = size
	l.Font = font or Enum.Font.GothamBold
	l.Position = pos or UDim2.new()
	l.Size = sz or UDim2.new(1, 0, 1, 0)
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.Parent = par
	return l
end

-- ---------------------------------------------------------------------
-- Lucide-style icons (24x24 grid) drawn with rounded line segments
-- ---------------------------------------------------------------------
local function poly(pts, closed)
	local s = {}
	for i = 1, #pts - 2, 2 do s[#s + 1] = { pts[i], pts[i + 1], pts[i + 2], pts[i + 3] } end
	if closed then s[#s + 1] = { pts[#pts - 1], pts[#pts], pts[1], pts[2] } end
	return s
end
local function ell(cx, cy, rx, ry, n)
	n = n or 14
	local s = {}
	for i = 0, n - 1 do
		local a1, a2 = (i / n) * math.pi * 2, ((i + 1) / n) * math.pi * 2
		s[#s + 1] = { cx + rx * math.cos(a1), cy + ry * math.sin(a1), cx + rx * math.cos(a2), cy + ry * math.sin(a2) }
	end
	return s
end
local function cat(...)
	local out = {}
	for _, t in ipairs({ ... }) do for _, v in ipairs(t) do out[#out + 1] = v end end
	return out
end

local function arc(cx, cy, r, a1, a2, n)
	local s = {}
	for i = 0, n - 1 do
		local t1 = math.rad(a1 + (a2 - a1) * i / n)
		local t2 = math.rad(a1 + (a2 - a1) * (i + 1) / n)
		s[#s + 1] = { cx + r * math.cos(t1), cy + r * math.sin(t1), cx + r * math.cos(t2), cy + r * math.sin(t2) }
	end
	return s
end

local ICONS = {
	x        = { {18,6,6,18}, {6,6,18,18} },
	minus    = { {5,12,19,12} },
	plus     = { {5,12,19,12}, {12,5,12,19} },
	check    = { {20,6,9,17}, {9,17,4,12} },
	zap      = poly({13,2, 3,14, 12,14, 11,22, 21,10, 12,10}, true),
	activity = poly({22,12, 18,12, 15,21, 9,3, 6,12, 2,12}),
	home     = cat(poly({3,11, 12,3, 21,11}), poly({5,10, 5,20, 19,20, 19,10}), poly({10,20, 10,14, 14,14, 14,20})),
	globe    = cat(ell(12,12,9,9,16), { {3,12,21,12} }, ell(12,12,4,9,12)),
	eye      = cat(poly({2,12, 6,7, 12,5, 18,7, 22,12, 18,17, 12,19, 6,17}, true), ell(12,12,3,3,10)),
	terminal = cat(poly({4,6, 10,12, 4,18}), { {12,19,20,19} }),
	folder   = poly({3,6, 9,6, 11,9, 21,9, 21,19, 3,19}, true),
	sliders  = cat({ {3,7,21,7}, {3,17,21,17} }, ell(9,7,2.4,2.4,10), ell(15,17,2.4,2.4,10)),
	search   = cat(ell(11,11,7,7,14), { {16,16,21,21} }),
	copy     = cat(poly({9,9, 20,9, 20,20, 9,20}, true), poly({5,15, 4,15, 4,4, 15,4, 15,5})),
	trash    = cat({ {3,6,21,6}, {8,4,16,4}, {10,10,10,16}, {14,10,14,16} }, poly({5,6, 6,20, 18,20, 19,6})),
	play     = poly({6,4, 20,12, 6,20}, true),
	chevron  = { {9,6,15,12}, {15,12,9,18} },
	user     = cat(ell(12,8,4,4,10), poly({4,21, 5,17, 9,15, 15,15, 19,17, 20,21})),
	ban      = cat(ell(12,12,9,9,16), { {5.6,5.6,18.4,18.4} }),
	power    = cat({ {12,2,12,12} }, poly({6.5,5.5, 4,9, 4,14, 8,19, 12,20, 16,19, 20,14, 20,9, 17.5,5.5})),
	pin      = cat(ell(12,10,3,3,10), poly({12,22, 6,15, 5,10, 7,5, 12,3, 17,5, 19,10, 18,15, 12,22})),
	users    = cat(ell(9,8,3.5,3.5,10), poly({2,21, 3,17, 7,15, 11,15, 15,17, 16,21}), ell(17,8,2.5,2.5,8)),
	clock    = cat(ell(12,12,9,9,16), poly({12,7, 12,12, 16,14})),
	refresh  = cat(arc(12,12,8,-60,240,12), poly({20,3, 20,9, 14,9})),
	signal   = { {3,20,3,16}, {9,20,9,12}, {15,20,15,8}, {21,20,21,4} },
	crosshair = cat(ell(12,12,7,7,16), { {12,2,12,7}, {12,17,12,22}, {2,12,7,12}, {17,12,22,12} }),
	target   = cat(ell(12,12,9,9,16), ell(12,12,5,5,12), ell(12,12,1.2,1.2,6)),
	gamepad  = cat(poly({3,9, 7,6, 17,6, 21,9, 21,16, 18,18, 15,15, 9,15, 6,18, 3,16}, true), { {8,10,8,13}, {6.5,11.5,9.5,11.5} }, ell(16,10.5,0.8,0.8,6), ell(18,12.5,0.8,0.8,6)),
	leaf     = cat(poly({4,20, 5,11, 11,5, 20,4, 19,13, 13,19}, true), { {4,20,13,11} }),
	coin     = cat(ell(12,12,9,9,16), { {12,6.5,12,17.5}, {9.5,9.5,14.5,9.5}, {9.5,14.5,14.5,14.5} }),
	sword    = cat({ {5,19,17,7}, {3,21,6,18} }, poly({14,4, 20,4, 20,10})),
	star     = poly({12,3, 14.6,9, 21,9.5, 16,13.8, 17.6,20.5, 12,17, 6.4,20.5, 8,13.8, 3,9.5, 9.4,9}, true),
}

local function lucide(name, par, px, color, thickness)
	local box = Instance.new("CanvasGroup")
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromOffset(px, px)
	box.Parent = par
	local k = px / 24
	local th = thickness or math.max(1.5, 2 * k)
	for _, s in ipairs(ICONS[name]) do
		local a = Vector2.new(s[1] * k, s[2] * k)
		local b = Vector2.new(s[3] * k, s[4] * k)
		local d = b - a
		local mid = (a + b) / 2
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(mid.X, mid.Y)
		f.Size = UDim2.fromOffset(d.Magnitude + th * 0.6, th)
		f.Rotation = math.deg(math.atan2(d.Y, d.X))
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		corner(f, UDim.new(0.5, 0))
		f.Parent = box
	end
	return box
end

local function tintIcon(box, color, t)
	if not box or not box.Parent then return end
	for _, f in ipairs(box:GetChildren()) do
		if f:IsA("Frame") then tw(f, t or 0.2, { BackgroundColor3 = color }) end
	end
end

-- ---------------------------------------------------------------------
-- Logo (your image is downloaded once and loaded as a custom asset;
-- the decal is shown while it loads / if the executor can't do it)
-- ---------------------------------------------------------------------
local logoImages = {}
local logoAsset = nil

local function applyLogo(img)
	if not (logoAsset and img and img.Parent) then return end
	tw(img, 0.25, { ImageTransparency = 1 }).Completed:Connect(function()
		if img and img.Parent then
			img.Image = logoAsset
			tw(img, 0.35, { ImageTransparency = 0 })
		end
	end)
end

local function httpGet(url, minLen)
	minLen = minLen or 100
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if ok and type(res) == "string" and #res > minLen then return res end
	local req = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
	if req then
		local ok2, r = pcall(req, { Url = url, Method = "GET" })
		if ok2 and type(r) == "table" and r.Body and #r.Body > minLen and (r.StatusCode == 200 or r.Success) then return r.Body end
	end
	return nil
end

task.spawn(function()
	pcall(function()
		local gca = getcustomasset or getsynasset
		if not (writefile and gca) then return end
		if not (isfile and isfile(LOGO_FILE)) then
			local body = httpGet(LOGO_URL)
			if not body then return end
			writefile(LOGO_FILE, body)
		end
		logoAsset = gca(LOGO_FILE)
		for _, img in ipairs(logoImages) do applyLogo(img) end
	end)
end)

local function makeLogo(par, size, pos)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromOffset(size, size)
	holder.Position = pos or UDim2.new()
	holder.BackgroundColor3 = P1
	holder.BorderSizePixel = 0
	corner(holder, UDim.new(0.3, 0))
	stroke(holder, P2, 1)
	holder.Parent = par

	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.new(1, -8, 1, -8)
	img.Image = logoAsset or LOGO_FALLBACK
	img.ScaleType = Enum.ScaleType.Fit
	corner(img, UDim.new(0.25, 0))
	img.Parent = holder
	table.insert(logoImages, img)
	return holder, img
end

-- Letter-by-letter words (splash)
local function makeWord(par, text, size, y)
	local font = Enum.Font.GothamBlack
	local h = size + 10
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, y)
	holder.Parent = par
	local letters, x = {}, 0
	for i = 1, #text do
		local ch = text:sub(i, i)
		local w = TextService:GetTextSize(ch, size, font, Vector2.new(1000, 1000)).X
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Text = ch
		l.Font = font
		l.TextSize = size
		l.TextColor3 = P6
		l.TextTransparency = 1
		l.Size = UDim2.fromOffset(w, h)
		l.Position = UDim2.fromOffset(x, 20)
		l.Parent = holder
		letters[i] = { label = l, x = x }
		x = x + w
	end
	holder.Size = UDim2.fromOffset(x, h)
	return letters
end

local function wordIn(letters)
	for i, l in ipairs(letters) do
		l.label.Position = UDim2.fromOffset(l.x, 20)
		task.delay((i - 1) * 0.07, function()
			tw(l.label, 0.7, { TextTransparency = 0, Position = UDim2.fromOffset(l.x, 0) }, Enum.EasingStyle.Back)
		end)
	end
	return 0.7 + (#letters - 1) * 0.07
end

local function wordOut(letters)
	for i, l in ipairs(letters) do
		task.delay((i - 1) * 0.05, function()
			tw(l.label, 0.45, { TextTransparency = 1, Position = UDim2.fromOffset(l.x, -18) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
	end
	return 0.45 + (#letters - 1) * 0.05
end

-- =====================================================================
-- UI KIT  (iOS-style toggles, sliders, buttons, cards, toasts)
-- =====================================================================
local F  = { state = {}, apply = {}, ui = {}, vals = { speed = 32, jump = 70, fly = 60, gravity = 196.2 } }
local UI = { userScale = 1, baseScale = 1 }

function F.set(key, on)
	F.state[key] = on and true or false
	local fn = F.apply[key]
	if fn then pcall(fn, F.state[key]) end
	for _, setter in ipairs(F.ui[key] or {}) do setter(F.state[key]) end
end

-- global drag handler (sliders + window)
local activeDrag = nil
track(UserInputService.InputChanged:Connect(function(input)
	if activeDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		activeDrag(input)
	end
end))
track(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		activeDrag = nil
	end
end))

local function nextOrder(p)
	local n = (p:GetAttribute("n") or 0) + 1
	p:SetAttribute("n", n)
	return n
end

local function newCard(page, h)
	local c = Instance.new("Frame")
	c.Size = UDim2.new(1, 0, 0, h)
	c.BackgroundColor3 = P1
	c.BorderSizePixel = 0
	c.LayoutOrder = nextOrder(page)
	c.Parent = page
	corner(c, UDim.new(0, 14))
	local st = stroke(c, P2, 1)
	c.MouseEnter:Connect(function() tw(st, 0.25, { Color = P3 }) end)
	c.MouseLeave:Connect(function() tw(st, 0.3, { Color = P2 }) end)
	return c, st
end

local function section(page, text)
	local l = label(page, string.upper(text), 10, Enum.Font.GothamBold, P3, nil, UDim2.new(1, 0, 0, 22), Enum.TextXAlignment.Left)
	l.LayoutOrder = nextOrder(page)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 4)
	pad.PaddingTop = UDim.new(0, 6)
	pad.Parent = l
	return l
end

-- expanding circle, clipped by a CanvasGroup host (used by buttons)
local function ripple(host, x, y, color, maxSize, dur)
	local r = Instance.new("Frame")
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = UDim2.fromOffset(x, y)
	r.Size = UDim2.fromOffset(0, 0)
	r.BackgroundColor3 = color or P6
	r.BackgroundTransparency = 0.72
	r.BorderSizePixel = 0
	r.ZIndex = 2
	r.Parent = host
	corner(r, UDim.new(0.5, 0))
	tw(r, dur or 0.6, { Size = UDim2.fromOffset(maxSize, maxSize), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad).Completed:Connect(function() r:Destroy() end)
end

-- Toggle v3: liquid-fill pill with ON/OFF text, glowing knob, shimmer while on, ring burst + sparks when switched on
-- soft click sound for toggles / buttons (silent if the client sound file is missing)
function UI.click(speed)
	pcall(function()
		local snd = Instance.new("Sound")
		snd.SoundId = "rbxasset://sounds/switch.mp3"
		snd.Volume = 0.35
		snd.PlaybackSpeed = speed or 1
		snd.Parent = gui
		snd:Play()
		task.delay(1.2, function() snd:Destroy() end)
	end)
end

local function makeToggle(parent, initial, cb, key, scale)
	local s = scale or 1
	local PW, PH, K = 64 * s, 32 * s, 26 * s
	local pad = 3 * s

	local pill = Instance.new("CanvasGroup")
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -16, 0.5, 0)
	pill.Size = UDim2.fromOffset(PW, PH)
	pill.BackgroundColor3 = RED
	pill.BorderSizePixel = 0
	pill.Parent = parent
	corner(pill, UDim.new(0.5, 0))
	local ps = stroke(pill, RED, 1, 0.5)
	-- liquid fill: a gradient circle that floods the pill from the knob when switched on
	local liquid = Instance.new("Frame")
	liquid.AnchorPoint = Vector2.new(0.5, 0.5)
	liquid.Size = UDim2.fromOffset(0, 0)
	liquid.Position = UDim2.new(0, pad + K / 2, 0.5, 0)
	liquid.BackgroundColor3 = Color3.new(1, 1, 1)
	liquid.BorderSizePixel = 0
	liquid.Parent = pill
	corner(liquid, UDim.new(0.5, 0))
	local lqg = Instance.new("UIGradient")
	lqg.Color = ColorSequence.new(GREEN, Color3.fromRGB(46, 204, 190))
	lqg.Rotation = 20
	lqg.Parent = liquid
	local gloss = Instance.new("Frame")
	gloss.Size = UDim2.fromScale(1, 1)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BorderSizePixel = 0
	gloss.Parent = pill
	local gg = Instance.new("UIGradient")
	gg.Rotation = 90
	gg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(0.5, 0.95),
		NumberSequenceKeypoint.new(1, 1),
	})
	gg.Parent = gloss

	local shine = Instance.new("Frame")
	shine.Size = UDim2.fromScale(1, 1)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 1
	shine.BorderSizePixel = 0
	shine.Parent = pill
	local sg = Instance.new("UIGradient")
	sg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	sg.Offset = Vector2.new(-1, 0)
	sg.Parent = shine
	TweenService:Create(sg, TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Offset = Vector2.new(1, 0) }):Play()

	local txtOn = label(pill, "ON", 10, Enum.Font.GothamBlack, Color3.new(1, 1, 1), UDim2.fromOffset(9 * s, 0), UDim2.new(0.5, 0, 1, 0), Enum.TextXAlignment.Left)
	local txtOff = label(pill, "OFF", 10, Enum.Font.GothamBlack, Color3.new(1, 1, 1), UDim2.new(0.5, -9 * s, 0, 0), UDim2.new(0.5, 0, 1, 0), Enum.TextXAlignment.Right)

	local halo = Instance.new("Frame")
	halo.AnchorPoint = Vector2.new(0, 0.5)
	halo.Size = UDim2.fromOffset(K + 8 * s, K + 8 * s)
	halo.Position = UDim2.new(0, pad - 4 * s, 0.5, 0)
	halo.BackgroundColor3 = RED
	halo.BackgroundTransparency = 0.9
	halo.BorderSizePixel = 0
	halo.Parent = pill
	corner(halo, UDim.new(0.5, 0))

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Size = UDim2.fromOffset(K, K)
	knob.Position = UDim2.new(0, pad, 0.5, 0)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BorderSizePixel = 0
	knob.ZIndex = 3
	knob.Parent = pill
	corner(knob, UDim.new(0.5, 0))
	local kg = Instance.new("UIGradient")
	kg.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 205, 212))
	kg.Rotation = 90
	kg.Parent = knob

	local kOn = lucide("check", knob, math.floor(14 * s + 0.5), GREEN, 2.2)
	kOn.AnchorPoint = Vector2.new(0.5, 0.5)
	kOn.Position = UDim2.fromScale(0.5, 0.5)
	local kOff = lucide("x", knob, math.floor(12 * s + 0.5), RED, 2.2)
	kOff.AnchorPoint = Vector2.new(0.5, 0.5)
	kOff.Position = UDim2.fromScale(0.5, 0.5)

	local state = initial and true or false

	local function offColor() return RED:Lerp(P0, 0.5) end

	local function burst()
		-- ring
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.new(1, -16 - PW / 2, 0.5, 0)
		r.Size = UDim2.fromOffset(PW, PH)
		r.BackgroundTransparency = 1
		r.Parent = parent
		corner(r, UDim.new(0.5, 0))
		local st = stroke(r, GREEN, 2, 0.1)
		tw(r, 0.6, { Size = UDim2.fromOffset(PW + 34 * s, PH + 34 * s) }, Enum.EasingStyle.Quad)
		tw(st, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad).Completed:Connect(function() r:Destroy() end)
		-- sparks
		local cx = -(16 + pad + K / 2)
		for i = 1, 7 do
			local sp = Instance.new("Frame")
			sp.AnchorPoint = Vector2.new(0.5, 0.5)
			sp.Position = UDim2.new(1, cx, 0.5, 0)
			sp.Size = UDim2.fromOffset(4, 4)
			sp.BackgroundColor3 = i % 2 == 0 and GREEN or Color3.new(1, 1, 1)
			sp.BorderSizePixel = 0
			sp.Parent = parent
			corner(sp, UDim.new(0.5, 0))
			local a = (i / 7) * math.pi * 2 + math.random() * 0.6
			local d = 20 + math.random() * 14
			tw(sp, 0.55, { Position = UDim2.new(1, cx + math.cos(a) * d, 0.5, math.sin(a) * d), BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1) }, Enum.EasingStyle.Quad).Completed:Connect(function() sp:Destroy() end)
		end
	end

	local function render(on, instant, width)
		local t = instant and 0 or 0.45
		local w = width or K
		local col = on and GREEN or offColor()
		tw(pill, instant and 0 or 0.3, { BackgroundColor3 = offColor() })
		tw(ps, instant and 0 or 0.3, { Color = on and GREEN or RED, Transparency = on and 0.1 or 0.55 })
		local x = on and (PW - pad - w) or pad
		tw(liquid, instant and 0 or 0.6, {
			Position = UDim2.new(0, x + w / 2, 0.5, 0),
			Size = on and UDim2.fromOffset(PW * 2.4, PW * 2.4) or UDim2.fromOffset(0, 0),
		}, Enum.EasingStyle.Quart)
		tw(knob, t, { Size = UDim2.fromOffset(w, K), Position = UDim2.new(0, x, 0.5, 0) }, Enum.EasingStyle.Back)
		tw(halo, t, { Position = UDim2.new(0, x - 4 * s, 0.5, 0), BackgroundColor3 = on and GREEN or RED, BackgroundTransparency = on and 0.62 or 0.92 }, Enum.EasingStyle.Back)
		tw(kOn, instant and 0 or 0.25, { GroupTransparency = on and 0 or 1 })
		tw(kOff, instant and 0 or 0.25, { GroupTransparency = on and 1 or 0 })
		tw(txtOn, instant and 0 or 0.25, { TextTransparency = on and 0.05 or 1 })
		tw(txtOff, instant and 0 or 0.25, { TextTransparency = on and 1 or 0.25 })
		tw(shine, instant and 0 or 0.3, { BackgroundTransparency = on and 0 or 1 })
	end
	render(state, true)

	local obj = {}
	function obj.set(on, instant)
		on = on and true or false
		local changed = on ~= state
		state = on
		render(state, instant)
		if changed and not instant and on then burst() end
	end
	function obj.get() return state end

	local hit = Instance.new("TextButton")
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 8
	hit.Parent = pill
	hit.MouseButton1Down:Connect(function() render(state, false, K * 1.3) end)
	hit.MouseLeave:Connect(function() render(state, false) end)
	hit.MouseButton1Click:Connect(function()
		UI.click(state and 0.9 or 1.15)
		if key then
			F.set(key, not F.state[key])
		else
			obj.set(not state)
			if cb then task.spawn(cb, state) end
		end
	end)

	if key then
		F.ui[key] = F.ui[key] or {}
		table.insert(F.ui[key], function(on) obj.set(on) end)
		state = F.state[key] and true or false
		render(state, true)
	end
	return obj
end


local function iconBubble(card, name, y)
	local b = Instance.new("Frame")
	b.Size = UDim2.fromOffset(38, 38)
	b.Position = UDim2.fromOffset(14, y)
	b.BackgroundColor3 = P2
	b.BorderSizePixel = 0
	b.Parent = card
	corner(b, UDim.new(0.5, 0))
	local ic = lucide(name, b, 18, P6, 1.8)
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, 0.5)
	card.MouseEnter:Connect(function() tw(b, 0.25, { BackgroundColor3 = P3 }) end)
	card.MouseLeave:Connect(function() tw(b, 0.3, { BackgroundColor3 = P2 }) end)
	return b
end

local function toggleRow(page, key, title, desc, icon, cb)
	local card = newCard(page, 64)
	local tx = 16
	if icon then iconBubble(card, icon, 13); tx = 64 end
	label(card, title, 14, Enum.Font.GothamBold, P6, UDim2.fromOffset(tx, 13), UDim2.new(1, -tx - 90, 0, 18))
	label(card, desc or "", 11, Enum.Font.Gotham, P4, UDim2.fromOffset(tx, 33), UDim2.new(1, -tx - 90, 0, 16))
	return card, makeToggle(card, F.state[key], cb, key)
end

-- Slider: ticks, gradient fill with a travelling shimmer, glowing knob, value pops while dragging
local function sliderRow(page, title, min, max, default, dec, cb)
	local card = newCard(page, 72)
	label(card, title, 13, Enum.Font.GothamBold, P6, UDim2.fromOffset(16, 10), UDim2.new(0.6, 0, 0, 18))
	local valL = label(card, "", 13, Enum.Font.GothamBold, P4, UDim2.new(1, -96, 0, 10), UDim2.fromOffset(80, 18), Enum.TextXAlignment.Right)

	local track_ = Instance.new("TextButton")
	track_.Text = ""
	track_.AutoButtonColor = false
	track_.Position = UDim2.new(0, 16, 0, 38)
	track_.Size = UDim2.new(1, -32, 0, 8)
	track_.BackgroundColor3 = P0
	track_.BorderSizePixel = 0
	track_.Parent = card
	corner(track_, UDim.new(0.5, 0))
	stroke(track_, P2, 1, 0.3)

	for i = 1, 3 do
		local tk = Instance.new("Frame")
		tk.AnchorPoint = Vector2.new(0.5, 0.5)
		tk.Position = UDim2.new(i / 4, 0, 0.5, 0)
		tk.Size = UDim2.fromOffset(1, 8)
		tk.BackgroundColor3 = P2
		tk.BorderSizePixel = 0
		tk.ZIndex = 1
		tk.Parent = track_
	end

	local fill = Instance.new("CanvasGroup")
	fill.BackgroundColor3 = P6
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 2
	fill.Parent = track_
	corner(fill, UDim.new(0.5, 0))
	local fg = Instance.new("UIGradient")
	fg.Color = ColorSequence.new(P3, P6)
	fg.Parent = fill
	local shimmer = Instance.new("Frame")
	shimmer.Size = UDim2.fromScale(1, 1)
	shimmer.BackgroundColor3 = Color3.new(1, 1, 1)
	shimmer.BorderSizePixel = 0
	shimmer.Parent = fill
	local sg = Instance.new("UIGradient")
	sg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	sg.Offset = Vector2.new(-1, 0)
	sg.Parent = shimmer
	TweenService:Create(sg, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Offset = Vector2.new(1, 0) }):Play()

	local halo = Instance.new("Frame")
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Size = UDim2.fromOffset(24, 24)
	halo.Position = UDim2.new(0, 0, 0.5, 0)
	halo.BackgroundColor3 = P6
	halo.BackgroundTransparency = 0.88
	halo.BorderSizePixel = 0
	halo.ZIndex = 3
	halo.Parent = track_
	corner(halo, UDim.new(0.5, 0))

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.fromOffset(16, 16)
	knob.Position = UDim2.new(0, 0, 0.5, 0)
	knob.BackgroundColor3 = P6
	knob.BorderSizePixel = 0
	knob.ZIndex = 4
	knob.Parent = track_
	corner(knob, UDim.new(0.5, 0))
	local ks = stroke(knob, P2, 1.5)

	local lo = label(card, tostring(min), 9, Enum.Font.GothamMedium, P3, UDim2.fromOffset(16, 52), UDim2.fromOffset(60, 12))
	local hi = label(card, tostring(max), 9, Enum.Font.GothamMedium, P3, UDim2.new(1, -76, 0, 52), UDim2.fromOffset(60, 12), Enum.TextXAlignment.Right)

	local m = 10 ^ dec
	local val = default
	local function show(v, animate)
		val = v
		local a = (max == min) and 0 or math.clamp((v - min) / (max - min), 0, 1)
		local t = animate and 0.07 or 0
		tw(fill, t, { Size = UDim2.fromScale(a, 1) }, Enum.EasingStyle.Sine)
		tw(knob, t, { Position = UDim2.new(a, 0, 0.5, 0) }, Enum.EasingStyle.Sine)
		tw(halo, t, { Position = UDim2.new(a, 0, 0.5, 0) }, Enum.EasingStyle.Sine)
		valL.Text = (dec > 0) and string.format("%." .. dec .. "f", v) or tostring(math.floor(v + 0.5))
	end
	show(default, false)

	local function fromX(x, animate)
		local a = math.clamp((x - track_.AbsolutePosition.X) / math.max(track_.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor((min + (max - min) * a) * m + 0.5) / m
		show(v, animate)
		if cb then cb(v) end
	end

	local function grab(on)
		if on then
			tw(knob, 0.25, { Size = UDim2.fromOffset(22, 22) }, Enum.EasingStyle.Back)
			tw(halo, 0.3, { Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 0.78 }, Enum.EasingStyle.Back)
			tw(valL, 0.2, { TextColor3 = P6, TextSize = 16 }, Enum.EasingStyle.Back)
			tw(ks, 0.2, { Color = P6 })
		else
			tw(knob, 0.3, { Size = UDim2.fromOffset(16, 16) }, Enum.EasingStyle.Back)
			tw(halo, 0.35, { Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 0.88 }, Enum.EasingStyle.Back)
			tw(valL, 0.3, { TextColor3 = P4, TextSize = 13 }, Enum.EasingStyle.Back)
			tw(ks, 0.3, { Color = P2 })
		end
	end

	track_.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			grab(true)
			fromX(input.Position.X, true)
			activeDrag = function(i) fromX(i.Position.X, true) end
			local c; c = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					grab(false)
					c:Disconnect()
				end
			end)
		end
	end)
	return card, { set = function(v) show(v, false) end, get = function() return val end }
end

-- Button: rounded canvas, hover shine sweep, press squash, ripple from the click point, label bounce
local function makeButton(parent, text, icon, cb, w, h, style)
	local base, hov, txtCol
	if style == "danger" then
		base, hov, txtCol = Color3.fromRGB(176, 44, 38), RED, P6
	elseif style == "primary" then
		base, hov, txtCol = P6, Color3.new(1, 1, 1), P0
	else
		base, hov, txtCol = P2, P3, P6
	end
	w, h = w or 110, h or 32

	local b = Instance.new("CanvasGroup")
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundColor3 = base
	b.BorderSizePixel = 0
	b.Parent = parent
	corner(b, UDim.new(0, 10))
	local st = stroke(b, P3, 1, 0.5)
	local sc = Instance.new("UIScale")
	sc.Parent = b

	local shine = Instance.new("Frame")
	shine.Size = UDim2.fromScale(1, 1)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BorderSizePixel = 0
	shine.ZIndex = 1
	shine.Parent = b
	local shg = Instance.new("UIGradient")
	shg.Rotation = 20
	shg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, 0.8),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	shg.Offset = Vector2.new(-1, 0)
	shg.Parent = shine

	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 1)
	content.ZIndex = 3
	content.Parent = b
	local ll = Instance.new("UIListLayout")
	ll.FillDirection = Enum.FillDirection.Horizontal
	ll.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ll.VerticalAlignment = Enum.VerticalAlignment.Center
	ll.Padding = UDim.new(0, 6)
	ll.Parent = content
	local ic
	if icon then ic = lucide(icon, content, 14, txtCol, 1.7) end
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Text = text
	tl.Font = Enum.Font.GothamBold
	tl.TextSize = 12
	tl.TextColor3 = txtCol
	tl.AutomaticSize = Enum.AutomaticSize.X
	tl.Size = UDim2.fromOffset(0, 16)
	tl.Parent = content

	local hit = Instance.new("TextButton")
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 6
	hit.Parent = b

	hit.MouseEnter:Connect(function()
		tw(b, 0.2, { BackgroundColor3 = hov })
		tw(st, 0.2, { Transparency = 0 })
		shg.Offset = Vector2.new(-1, 0)
		tw(shg, 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end)
	hit.MouseLeave:Connect(function()
		tw(b, 0.25, { BackgroundColor3 = base })
		tw(st, 0.25, { Transparency = 0.5 })
		tw(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	hit.MouseButton1Down:Connect(function(x, y)
		tw(sc, 0.1, { Scale = 0.92 })
		local ratio = b.AbsoluteSize.X / math.max(w, 1)
		local lx = (x - b.AbsolutePosition.X) / math.max(ratio, 0.01)
		local ly = (y - b.AbsolutePosition.Y) / math.max(ratio, 0.01)
		ripple(b, lx, ly, style == "primary" and P0 or P6, w * 2.2, 0.65)
	end)
	hit.MouseButton1Up:Connect(function() tw(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end)
	hit.MouseButton1Click:Connect(function()
		-- little label bounce + icon spin
		tl.Position = UDim2.fromOffset(0, 3)
		tw(tl, 0.35, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
		if ic then
			ic.Rotation = -25
			tw(ic, 0.4, { Rotation = 0 }, Enum.EasingStyle.Back)
		end
		if cb then task.spawn(cb, b, tl) end
	end)
	return b, tl
end

-- Segmented control with a sliding indicator. options = { "A", "B", ... }
local function segmentRow(page, title, options, default, cb, w)
	local n = #options
	local cell = w or 78
	local card = newCard(page, title and 58 or 52)
	local totalW = n * cell + 6
	local holder = Instance.new("Frame")
	holder.BackgroundColor3 = P0
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromOffset(totalW, 32)
	if title then
		holder.AnchorPoint = Vector2.new(1, 0.5)
		holder.Position = UDim2.new(1, -14, 0.5, 0)
		label(card, title, 13, Enum.Font.GothamBold, P6, UDim2.fromOffset(16, 0), UDim2.new(1, -totalW - 40, 1, 0))
	else
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
	end
	holder.Parent = card
	corner(holder, UDim.new(0, 10))
	stroke(holder, P2, 1)

	local ind = Instance.new("Frame")
	ind.Size = UDim2.fromOffset(cell - 2, 26)
	ind.BackgroundColor3 = P3
	ind.BorderSizePixel = 0
	ind.Parent = holder
	corner(ind, UDim.new(0, 8))
	stroke(ind, P4, 1, 0.5)

	local labels, cur = {}, 1
	local function posOf(i) return UDim2.fromOffset(3 + (i - 1) * cell + 1, 3) end
	local function paint(i, instant)
		cur = i
		tw(ind, instant and 0 or 0.4, { Position = posOf(i) }, Enum.EasingStyle.Back)
		for k, l in ipairs(labels) do
			tw(l, instant and 0 or 0.2, { TextColor3 = k == i and P6 or P4 })
		end
	end
	for i, opt in ipairs(options) do
		local btn = Instance.new("TextButton")
		btn.BackgroundTransparency = 1
		btn.Text = ""
		btn.Position = UDim2.fromOffset(3 + (i - 1) * cell, 0)
		btn.Size = UDim2.fromOffset(cell, 32)
		btn.ZIndex = 3
		btn.Parent = holder
		local l = label(btn, opt, 11, Enum.Font.GothamBold, P4, nil, nil, Enum.TextXAlignment.Center)
		labels[i] = l
		btn.MouseButton1Click:Connect(function()
			if cur == i then return end
			paint(i)
			if cb then task.spawn(cb, opt, i) end
		end)
	end
	local di = 1
	for i, opt in ipairs(options) do if opt == default then di = i end end
	paint(di, true)
	return card, { set = function(opt) for i, o in ipairs(options) do if o == opt then paint(i) end end end, get = function() return options[cur] end }
end

local function makeInput(parent, placeholder, w, h)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromOffset(w or 200, h or 34)
	holder.BackgroundColor3 = P0
	holder.BorderSizePixel = 0
	holder.Parent = parent
	corner(holder, UDim.new(0, 10))
	local st = stroke(holder, P2, 1)
	local box = Instance.new("TextBox")
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromOffset(12, 0)
	box.Size = UDim2.new(1, -24, 1, 0)
	box.Font = Enum.Font.Gotham
	box.TextSize = 13
	box.TextColor3 = P6
	box.PlaceholderText = placeholder or ""
	box.PlaceholderColor3 = P3
	box.Text = ""
	box.ClearTextOnFocus = false
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Parent = holder
	box.Focused:Connect(function() tw(st, 0.25, { Color = P5 }) end)
	box.FocusLost:Connect(function() tw(st, 0.3, { Color = P2 }) end)
	return holder, box
end

-- label + text box row
local function inputRow(page, title, placeholder, default, cb)
	local card = newCard(page, 64)
	label(card, title, 13, Enum.Font.GothamBold, P6, UDim2.fromOffset(16, 8), UDim2.new(1, -32, 0, 18))
	local holder, box = makeInput(card, placeholder, 100, 28)
	holder.Position = UDim2.fromOffset(16, 30)
	holder.Size = UDim2.new(1, -32, 0, 28)
	box.Text = default or ""
	box.FocusLost:Connect(function() if cb then cb(box.Text) end end)
	return card, box
end


local function makeScroller(parent, pad)
	local sf = Instance.new("ScrollingFrame")
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.Size = UDim2.fromScale(1, 1)
	sf.ScrollBarThickness = 3
	sf.ScrollBarImageColor3 = P3
	sf.CanvasSize = UDim2.new()
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.ScrollingDirection = Enum.ScrollingDirection.Y
	sf.Parent = parent
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0, pad or 8)
	ll.Parent = sf
	return sf, ll
end

-- toasts
local toastN = 0
function UI.toast(text, icon, good)
	if not alive then return end
	toastN = toastN + 1
	local slot = (toastN - 1) % 4
	local t = Instance.new("CanvasGroup")
	t.AnchorPoint = Vector2.new(1, 1)
	t.Size = UDim2.fromOffset(250, 44)
	t.Position = UDim2.new(1, 280, 1, -20 - slot * 52)
	t.BackgroundColor3 = P1
	t.BorderSizePixel = 0
	t.Parent = gui
	corner(t, UDim.new(0, 14))
	stroke(t, P3, 1)
	local ic = lucide(icon or "check", t, 16, good == false and RED or GREEN, 2)
	ic.Position = UDim2.fromOffset(14, 14)
	label(t, text, 12, Enum.Font.GothamMedium, P6, UDim2.fromOffset(40, 0), UDim2.new(1, -50, 1, 0))
	tw(t, 0.55, { Position = UDim2.new(1, -20, 1, -20 - slot * 52) }, Enum.EasingStyle.Back)
	task.delay(2.6, function()
		if t.Parent then
			tw(t, 0.4, { Position = UDim2.new(1, 280, 1, -20 - slot * 52), GroupTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In).Completed:Connect(function() t:Destroy() end)
		end
	end)
end


-- =====================================================================
-- FEATURES (shared by Universal tab, Admin commands and Home)
-- =====================================================================
local function getChar() return player.Character end
local function getHum() local c = player.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function getRoot() local c = player.Character return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso")) end

F.state.wallhop = C().autoWallHop
F.state.reqvert = C().requireVertical
F.apply.wallhop = function(on) C().autoWallHop = on end
F.apply.reqvert = function(on) C().requireVertical = on end

do
	local noclipped = {}
	local flyBV, flyBG
	local fb = {}

	F.apply.speed = function(on)
		local h = getHum()
		if h and not on then h.WalkSpeed = 16 end
	end
	F.apply.jump = function(on)
		local h = getHum()
		if h and not on then
			if h.UseJumpPower then h.JumpPower = 50 else h.JumpHeight = 7.2 end
		end
	end

	F.apply.noclip = function(on)
		if not on then
			for p in pairs(noclipped) do if p and p.Parent then p.CanCollide = true end end
			noclipped = {}
		end
	end

	local function killFly()
		if flyBV then flyBV:Destroy() flyBV = nil end
		if flyBG then flyBG:Destroy() flyBG = nil end
		local h = getHum()
		if h then h.PlatformStand = false end
	end
	F.apply.fly = function(on) if not on then killFly() end end

	F.apply.fullbright = function(on)
		if on then
			fb = { Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient }
			Lighting.Brightness = 2
			Lighting.ClockTime = 14
			Lighting.FogEnd = 1e5
			Lighting.GlobalShadows = false
			Lighting.Ambient = Color3.fromRGB(178, 178, 178)
			Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
		elseif fb[1] then
			Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd = fb[1], fb[2], fb[3]
			Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient = fb[4], fb[5], fb[6]
		end
	end

	-- anti afk
	track(player.Idled:Connect(function()
		if not F.state.antiafk then return end
		pcall(function()
			local vu = game:GetService("VirtualUser")
			vu:CaptureController()
			vu:ClickButton2(Vector2.new())
		end)
	end))

	-- infinite jump
	track(UserInputService.JumpRequest:Connect(function()
		if F.state.infjump then
			local h = getHum()
			if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
		end
	end))

	-- per-frame enforcement
	track(RunService.Heartbeat:Connect(function(dt)
		local h = getHum()
		if not h then return end
		if F.state.speed then h.WalkSpeed = F.vals.speed end
		if F.state.jump then
			if h.UseJumpPower then h.JumpPower = F.vals.jump
			else h.JumpHeight = F.vals.jump ^ 2 / (2 * Workspace.Gravity) end
		end
		if F.state.noclip then
			local ch = player.Character
			if ch then
				for _, p in ipairs(ch:GetDescendants()) do
					if p:IsA("BasePart") and p.CanCollide then noclipped[p] = true; p.CanCollide = false end
				end
			end
		end
		if F.state.fly then
			local root = getRoot()
			local cam = Workspace.CurrentCamera
			if root and cam then
				if not flyBV or flyBV.Parent ~= root then
					killFly()
					flyBV = Instance.new("BodyVelocity")
					flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
					flyBV.Velocity = Vector3.zero
					flyBV.Parent = root
					flyBG = Instance.new("BodyGyro")
					flyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
					flyBG.P = 9e4
					flyBG.Parent = root
				end
				h.PlatformStand = true
				local md = cam.CFrame:VectorToObjectSpace(h.MoveDirection)
				local up = 0
				if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then up = 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then up = -1 end
				local dir = cam.CFrame.LookVector * (-md.Z) + cam.CFrame.RightVector * md.X + Vector3.new(0, up, 0)
				flyBV.Velocity = dir * F.vals.fly
				flyBG.CFrame = cam.CFrame
			end
		end
	end))

	function F.cleanup()
		for k, on in pairs(F.state) do
			if on and F.apply[k] then pcall(F.apply[k], false) end
		end
		killFly()
	end
end

function F.rejoin()
	pcall(function()
		if #Players:GetPlayers() <= 1 then
			player:Kick("\nRejoining...")
			task.wait()
			TeleportService:Teleport(game.PlaceId, player)
		else
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
		end
	end)
end

function F.serverHop()
	local body = httpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
	if not body then UI.toast("Couldn't reach the server list", "x", false) return end
	local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
	if not ok or not data or not data.data then UI.toast("Bad server list response", "x", false) return end
	for _, s in ipairs(data.data) do
		if s.id ~= game.JobId and s.playing and s.maxPlayers and s.playing < s.maxPlayers then
			UI.toast("Hopping server…", "globe")
			pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, player) end)
			return
		end
	end
	UI.toast("No other server found", "x", false)
end

local function copyText(s)
	local fn = setclipboard or toclipboard or (syn and syn.write_clipboard)
	if fn then pcall(fn, s) UI.toast("Copied to clipboard", "copy") else UI.toast("Clipboard not supported", "x", false) end
end

-- =====================================================================
-- GAMES ENGINE: detection, Roblox API metadata, trackers, ESP, aim assist
-- =====================================================================
local Games = { listeners = {}, meta = {}, cleanups = {} }

-- Edit place IDs here (a game can have a lobby + a match place). Games whose ID is
-- unknown (gag2) are also matched by name and resolved through the Roblox search API.
Games.list = {
	{ key = "flick", name = "[FPS] Flick",       short = "Flick",     places = { 8795154789 },                  match = { "%[fps%] flick", "^flick" },       accent = Color3.fromRGB(255, 99, 82),  icon = "crosshair" },
	{ key = "gag",   name = "Grow a Garden",     short = "GAG",       places = { 126884695634066 },             match = { "grow a garden" }, exclude = { "grow a garden 2", "grow a garden ii" }, accent = Color3.fromRGB(86, 224, 120), icon = "leaf" },
	{ key = "gag2",  name = "Grow a Garden 2",   short = "GAG 2",     places = {}, search = "Grow a Garden 2",  match = { "grow a garden 2", "grow a garden ii" }, accent = Color3.fromRGB(176, 238, 84), icon = "leaf" },
	{ key = "dr",    name = "Dead Rails",        short = "Dead Rails",places = { 116495829188952, 70876832253163 }, match = { "dead rails" },               accent = Color3.fromRGB(255, 178, 64), icon = "target" },
	{ key = "mm2",   name = "Murder Mystery 2",  short = "MM2",       places = { 142823291 },                   match = { "murder mystery 2" },              accent = Color3.fromRGB(190, 112, 255), icon = "sword" },
}
for _, g in ipairs(Games.list) do g.placeId = g.places[1] end

Games.byKey = {}
for _, g in ipairs(Games.list) do Games.byKey[g.key] = g end

Games.gameName = nil     -- real name of the experience we are in
Games.current = nil      -- entry of Games.list, or nil when unsupported

local function matchesName(g, lname)
	for _, ex in ipairs(g.exclude or {}) do
		if lname:find(ex, 1, true) then return false end
	end
	for _, m in ipairs(g.match) do
		if lname:find(m) then return true end
	end
	return false
end

function Games.detect()
	for _, g in ipairs(Games.list) do
		for _, id in ipairs(g.places) do
			if id == game.PlaceId then Games.current = g return g end
		end
		if g.placeId and g.placeId == game.PlaceId then Games.current = g return g end
		if g.universeId and g.universeId == game.GameId then Games.current = g return g end
	end
	local lname = (Games.gameName or ""):lower()
	if lname ~= "" then
		for _, g in ipairs(Games.list) do
			if matchesName(g, lname) then
				Games.current = g
				if not g.placeId then g.placeId = game.PlaceId end
				return g
			end
		end
	end
	Games.current = nil
	return nil
end

function Games.displayName()
	return Games.gameName or (Games.current and Games.current.name) or "Universal"
end

function Games.accent()
	return Games.current and Games.current.accent or P6
end

function Games.onUpdate(fn) table.insert(Games.listeners, fn) end
local function fireUpdate()
	for _, fn in ipairs(Games.listeners) do pcall(fn) end
end

-- name of the experience we are in (also decides support)
task.spawn(function()
	pcall(function()
		local info = MarketplaceService:GetProductInfo(game.PlaceId)
		if info and info.Name then Games.gameName = info.Name end
	end)
	if not Games.gameName then
		local ok, n = pcall(function() return game.Name end)
		if ok and n and n ~= "" and n ~= "Game" then Games.gameName = n end
	end
	Games.detect()
	fireUpdate()
end)
Games.detect()

-- ---------------------------------------------------------------------
-- Roblox web API (games / icons / banners). roproxy is the fallback.
-- ---------------------------------------------------------------------
local function jget(url)
	local body = httpGet(url, 2)
	if not body then
		local alt = url:gsub("roblox%.com", "roproxy.com")
		if alt ~= url then body = httpGet(alt, 2) end
	end
	if not body then return nil end
	local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
	return ok and data or nil
end

local function loadImage(url, key)
	local gca = getcustomasset or getsynasset
	if not (writefile and gca and url) then return nil end
	local file = "RynqHub_" .. key .. ".png"
	local ok, asset = pcall(function()
		if not (isfile and isfile(file)) then
			local body = httpGet(url, 200)
			if not body then return nil end
			writefile(file, body)
		end
		return gca(file)
	end)
	return ok and asset or nil
end

local function meta(universeId)
	local m = Games.meta[universeId]
	if not m then m = {} Games.meta[universeId] = m end
	return m
end

function Games.iconAlts(g)
	local l = {}
	local m = g and g.universeId and meta(g.universeId) or nil
	if m and m.icon then l[#l + 1] = m.icon end
	if g and g.universeId then l[#l + 1] = "rbxthumb://type=GameIcon&id=" .. g.universeId .. "&w=150&h=150" end
	if g and g.placeId then l[#l + 1] = "rbxthumb://type=GameIcon&id=" .. g.placeId .. "&w=150&h=150" end
	return l
end

function Games.metaFor(g)
	if g and g.universeId then return meta(g.universeId) end
	return {}
end
function Games.metaCurrent()
	return meta(game.GameId)
end

function Games.refresh()
	-- resolve universe ids
	for _, g in ipairs(Games.list) do
		if not g.universeId then
			if g.placeId then
				local d = jget("https://apis.roblox.com/universes/v1/places/" .. g.placeId .. "/universe")
				if d and d.universeId then g.universeId = d.universeId end
			elseif g.search then
				local d = jget("https://apis.roblox.com/search-api/omni-search?searchQuery=" .. HttpService:UrlEncode(g.search) .. "&sessionId=rynq&pageType=all")
				if d and d.searchResults then
					for _, grp in ipairs(d.searchResults) do
						for _, c in ipairs(grp.contents or {}) do
							if not g.universeId and c.name and matchesName(g, c.name:lower()) then
								g.universeId = c.universeId
								g.placeId = c.rootPlaceId
							end
						end
					end
				end
			end
		end
	end
	if Games.current and Games.current.placeId == game.PlaceId then Games.current.universeId = Games.current.universeId or game.GameId end

	local ids, seen = {}, {}
	local function add(id) if id and id ~= 0 and not seen[id] then seen[id] = true ids[#ids + 1] = id end end
	for _, g in ipairs(Games.list) do add(g.universeId) end
	add(game.GameId)
	if #ids == 0 then fireUpdate() return end
	local list = table.concat(ids, ",")

	local d = jget("https://games.roblox.com/v1/games?universeIds=" .. list)
	if d and d.data then
		for _, e in ipairs(d.data) do
			local m = meta(e.id)
			m.name, m.playing, m.visits, m.root = e.name, e.playing, e.visits, e.rootPlaceId
			for _, g in ipairs(Games.list) do
				if g.universeId == e.id then g.placeId = g.placeId or e.rootPlaceId end
			end
		end
	end
	fireUpdate()

	local ic = jget("https://thumbnails.roblox.com/v1/games/icons?universeIds=" .. list .. "&returnPolicy=PlaceHolder&size=256x256&format=Png&isCircular=false")
	if ic and ic.data then
		for _, e in ipairs(ic.data) do
			local m = meta(e.targetId)
			if e.imageUrl and not m.icon then m.icon = loadImage(e.imageUrl, "icon_" .. e.targetId) end
		end
	end
	fireUpdate()

	local bn = jget("https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds=" .. list .. "&countPerUniverse=1&defaults=true&size=768x432&format=Png&isCircular=false")
	if bn and bn.data then
		for _, e in ipairs(bn.data) do
			local t = e.thumbnails and e.thumbnails[1]
			local m = meta(e.universeId)
			if t and t.imageUrl and not m.banner then m.banner = loadImage(t.imageUrl, "banner_" .. e.universeId) end
		end
	end
	fireUpdate()
end

task.spawn(function()
	while alive do
		pcall(Games.refresh)
		for _ = 1, 30 do
			if not alive then return end
			task.wait(1)
		end
	end
end)

function Games.join(g)
	if not g or not g.placeId then UI.toast("Place ID not resolved yet", "x", false) return end
	UI.toast("Joining " .. g.name .. "…", "play")
	pcall(function() TeleportService:Teleport(g.placeId, player) end)
end

local function fmtNum(n)
	if type(n) ~= "number" then return "--" end
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return out
end
Games.fmtNum = fmtNum

-- ---------------------------------------------------------------------
-- Instance trackers (NPC humanoids + proximity prompts), filled lazily
-- ---------------------------------------------------------------------
local NPC = { list = {}, started = false }
function NPC.start()
	if NPC.started then return end
	NPC.started = true
	local function consider(h)
		if h:IsA("Humanoid") then
			local m = h.Parent
			if m and m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then NPC.list[m] = true end
		end
	end
	track(Workspace.DescendantAdded:Connect(consider))
	task.spawn(function()
		local n = 0
		for _, d in ipairs(Workspace:GetDescendants()) do
			consider(d)
			n = n + 1
			if n % 1500 == 0 then task.wait() end
		end
	end)
end
function NPC.get()
	for m in pairs(NPC.list) do
		if not m.Parent then NPC.list[m] = nil end
	end
	return NPC.list
end

local PP = { list = {}, started = false }
function PP.start()
	if PP.started then return end
	PP.started = true
	track(Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") then PP.list[d] = true end
	end))
	task.spawn(function()
		local n = 0
		for _, d in ipairs(Workspace:GetDescendants()) do
			if d:IsA("ProximityPrompt") then PP.list[d] = true end
			n = n + 1
			if n % 1500 == 0 then task.wait() end
		end
	end)
end
function PP.get()
	for p in pairs(PP.list) do
		if not p.Parent then PP.list[p] = nil end
	end
	return PP.list
end

local function promptPos(p)
	local par = p.Parent
	if par and par:IsA("BasePart") then return par.Position end
	if par and par:IsA("Attachment") then return par.WorldPosition end
	if par and par:IsA("Model") then return par:GetPivot().Position end
	return nil
end

local function firePrompt(p)
	if not fireproximityprompt then return false end
	pcall(function()
		p.HoldDuration = 0
		p.RequiresLineOfSight = false
	end)
	return pcall(fireproximityprompt, p)
end

-- run `fn` every `interval` seconds while F.state[key] stays on
local loopTok = {}
local function loopFeature(key, interval, fn, onStop)
	F.apply[key] = function(on)
		loopTok[key] = (loopTok[key] or 0) + 1
		local tok = loopTok[key]
		if on then
			task.spawn(function()
				while alive and F.state[key] and loopTok[key] == tok do
					local ok, err = pcall(fn)
					if not ok then warn("[Rynq] " .. key .. ": " .. tostring(err)) end
					local iv = type(interval) == "function" and interval() or interval
					task.wait(iv)
				end
			end)
		elseif onStop then
			pcall(onStop)
		end
	end
end

local function equip(tool)
	local h = getHum()
	if h and tool and tool.Parent ~= player.Character then pcall(function() h:EquipTool(tool) end) end
end

local function aliveChar(char)
	local h = char and char:FindFirstChildOfClass("Humanoid")
	return h and h.Health > 0 and h
end

local function tpTo(cf)
	local r = getRoot()
	if r then
		r.AssemblyLinearVelocity = Vector3.zero
		r.CFrame = cf
	end
end

-- ---------------------------------------------------------------------
-- ESP library: highlight + dark info card (name / role / distance / health) + optional tracers
-- ---------------------------------------------------------------------
local ESPLib = { cfg = { maxDist = 1500, fill = 0.72, tracers = false }, hlCount = 0 }
do
	local folder = Instance.new("Folder")
	folder.Name = "RynqESP"
	folder.Parent = guiParent
	local items = {}
	local pConns = {}
	local hasDrawing = pcall(function() return Drawing.new end) and Drawing ~= nil
	ESPLib.hasDrawing = hasDrawing

	local function newLine()
		local ok, l = pcall(function()
			local ln = Drawing.new("Line")
			ln.Thickness = 1.5
			ln.Transparency = 0.9
			ln.Visible = false
			return ln
		end)
		return ok and l or nil
	end

	function ESPLib.add(model, opts)
		if not model or items[model] then return end
		local adornee
		if model:IsA("Model") then
			adornee = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
		elseif model:IsA("BasePart") then
			adornee = model
		end
		if not adornee then return end

		local f = Instance.new("Folder")
		f.Name = model.Name
		f.Parent = folder

		local hl
		if not opts.noHl and ESPLib.hlCount < 28 then   -- Roblox draws at most ~31 highlights
			ESPLib.hlCount = ESPLib.hlCount + 1
			hl = Instance.new("Highlight")
			hl.Adornee = model
			hl.FillTransparency = ESPLib.cfg.fill
			hl.OutlineTransparency = 0
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Parent = f
		end

		local bb = Instance.new("BillboardGui")
		bb.Adornee = adornee
		bb.Size = UDim2.fromOffset(opts.w or 136, opts.hp and 40 or 34)
		bb.StudsOffset = Vector3.new(0, opts.offset or 3.2, 0)
		bb.AlwaysOnTop = true
		bb.Parent = f

		local card = Instance.new("Frame")
		card.Size = UDim2.fromScale(1, 1)
		card.BackgroundColor3 = P0
		card.BackgroundTransparency = 0.12
		card.BorderSizePixel = 0
		card.Parent = bb
		corner(card, UDim.new(0, 9))
		local cs = stroke(card, P6, 1.2, 0.25)
		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(0, 3, 1, -12)
		bar.Position = UDim2.fromOffset(6, 6)
		bar.BackgroundColor3 = P6
		bar.BorderSizePixel = 0
		bar.Parent = card
		corner(bar, UDim.new(0.5, 0))
		local nameL = label(card, "", 12, Enum.Font.GothamBold, P6, UDim2.fromOffset(16, 3), UDim2.new(1, -22, 0, 16))
		nameL.TextTruncate = Enum.TextTruncate.AtEnd
		local subL = label(card, "", 10, Enum.Font.GothamMedium, P4, UDim2.fromOffset(16, 19), UDim2.new(1, -22, 0, 13))
		local hpBack, hpFill
		if opts.hp then
			hpBack = Instance.new("Frame")
			hpBack.Position = UDim2.new(0, 16, 1, -9)
			hpBack.Size = UDim2.new(1, -24, 0, 3)
			hpBack.BackgroundColor3 = P2
			hpBack.BorderSizePixel = 0
			hpBack.Parent = card
			corner(hpBack, UDim.new(0.5, 0))
			hpFill = Instance.new("Frame")
			hpFill.Size = UDim2.fromScale(1, 1)
			hpFill.BackgroundColor3 = GREEN
			hpFill.BorderSizePixel = 0
			hpFill.Parent = hpBack
			corner(hpFill, UDim.new(0.5, 0))
		end

		local item = { model = model, adornee = adornee, f = f, hl = hl, bb = bb, cs = cs, bar = bar, nameL = nameL, subL = subL, hpFill = hpFill, opts = opts, dist = 0 }
		if opts.tracer then item.line = newLine() end
		items[model] = item
	end

	local function drop(model)
		local it = items[model]
		if not it then return end
		items[model] = nil
		if it.hl then ESPLib.hlCount = ESPLib.hlCount - 1 end
		pcall(function() if it.line then it.line:Remove() end end)
		pcall(function() it.f:Destroy() end)
	end
	ESPLib.drop = drop

	function ESPLib.clear(kind)
		for m, it in pairs(items) do
			if not kind or it.opts.kind == kind then drop(m) end
		end
	end

	-- players
	function ESPLib.players(on, opts)
		for _, c in ipairs(pConns) do c:Disconnect() end
		pConns = {}
		ESPLib.clear(opts and opts.kind or "player")
		if not on then return end
		opts = opts or {}
		opts.kind = opts.kind or "player"
		opts.hp = true
		opts.tracer = true
		local function build(plr)
			if plr == player then return end
			local function onChar(char)
				if not char then return end
				char:WaitForChild("HumanoidRootPart", 6)
				task.wait(0.15)
				if not char.Parent then return end
				local o = {}
				for k, v in pairs(opts) do o[k] = v end
				o.plr = plr
				ESPLib.add(char, o)
			end
			if plr.Character then task.spawn(onChar, plr.Character) end
			pConns[#pConns + 1] = plr.CharacterAdded:Connect(function(c) task.spawn(onChar, c) end)
		end
		for _, p in ipairs(Players:GetPlayers()) do build(p) end
		pConns[#pConns + 1] = Players.PlayerAdded:Connect(build)
	end

	local acc = 0
	track(RunService.RenderStepped:Connect(function(dt)
		acc = acc + dt
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local doText = acc >= 0.12
		if doText then acc = 0 end
		local vp = cam.ViewportSize
		for model, it in pairs(items) do
			if not model.Parent or not it.adornee.Parent then
				drop(model)
			else
				local pos = it.adornee.Position
				local dist = (cam.CFrame.Position - pos).Magnitude
				it.dist = dist
				local visible = dist <= ESPLib.cfg.maxDist
				if it.opts.hide and it.opts.hide(it) then visible = false end
				if it.hl then it.hl.Enabled = visible end
				it.bb.Enabled = visible
				if doText and visible then
					local col = it.opts.color and it.opts.color(it) or P6
					if it.hl then
						it.hl.FillColor = col
						it.hl.OutlineColor = col
						it.hl.FillTransparency = ESPLib.cfg.fill
					end
					it.cs.Color = col
					it.bar.BackgroundColor3 = col
					it.nameL.Text = it.opts.name and it.opts.name(it) or model.Name
					it.nameL.TextColor3 = P6
					it.subL.TextColor3 = col
					local sub = it.opts.sub and it.opts.sub(it) or ""
					it.subL.Text = (sub ~= "" and (sub .. "  ·  ") or "") .. math.floor(dist + 0.5) .. " studs"
					if it.hpFill then
						local hum = model:FindFirstChildOfClass("Humanoid")
						if hum and hum.MaxHealth > 0 then
							local r = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
							tw(it.hpFill, 0.15, { Size = UDim2.fromScale(r, 1), BackgroundColor3 = Color3.fromRGB(255, 69, 58):Lerp(GREEN, r) })
						end
					end
				end
				if it.line then
					if ESPLib.cfg.tracers and visible then
						local sp, on = cam:WorldToViewportPoint(pos)
						if on then
							it.line.From = Vector2.new(vp.X / 2, vp.Y)
							it.line.To = Vector2.new(sp.X, sp.Y)
							it.line.Color = it.opts.color and it.opts.color(it) or P6
							it.line.Visible = true
						else
							it.line.Visible = false
						end
					else
						it.line.Visible = false
					end
				end
			end
		end
	end))

	table.insert(Games.cleanups, function()
		ESPLib.clear()
		for _, c in ipairs(pConns) do c:Disconnect() end
		pcall(function() folder:Destroy() end)
	end)
end

-- generic player ESP (Universal tab + every game page)
F.state.esp_tracers = false
F.apply.esp = function(on)
	ESPLib.players(on, {
		kind = "player",
		name = function(it) return it.plr and it.plr.DisplayName or it.model.Name end,
		sub = function(it)
			return it.plr and it.plr.Team and it.plr.Team.Name or ""
		end,
		color = function(it)
			if it.plr and it.plr.Team then return it.plr.TeamColor.Color end
			return Color3.fromRGB(235, 235, 245)
		end,
	})
end
F.apply.esp_tracers = function(on) ESPLib.cfg.tracers = on end

-- ---------------------------------------------------------------------
-- Aim assist: smooth / hard lock, FOV circle, wall + team check, auto shoot, hitbox
-- ---------------------------------------------------------------------
local Aim = {
	cfg = {
		enabled = false, mode = "Smooth", smooth = 40, fov = 170, part = "Head",
		wallCheck = true, teamCheck = true, showFov = true, prediction = 0,
		autoShoot = false, shootDelay = 0.09, players = true, npcs = false, activation = "Always",
		hitbox = false, hitboxSize = 6,
	},
	target = nil,
}
F.state.aim_wall, F.state.aim_team, F.state.aim_fov, F.state.aim_players = true, true, true, true
do
	local rp = RaycastParams.new()
	local okF, ft = pcall(function() return Enum.RaycastFilterType.Exclude end)
	rp.FilterType = okF and ft or Enum.RaycastFilterType.Blacklist
	rp.IgnoreWater = true

	local circle = Instance.new("Frame")
	circle.Name = "AimFov"
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromOffset(Aim.cfg.fov * 2, Aim.cfg.fov * 2)
	circle.BackgroundTransparency = 1
	circle.Visible = false
	circle.Parent = gui
	corner(circle, UDim.new(1, 0))
	local cStroke = stroke(circle, P6, 1.5, 0.4)
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(4, 4)
	dot.BackgroundColor3 = P6
	dot.BorderSizePixel = 0
	dot.Parent = circle
	corner(dot, UDim.new(0.5, 0))
	local locked = false
	local function setLocked(v)
		if v == locked then return end
		locked = v
		tw(cStroke, 0.2, { Color = v and GREEN or P6, Transparency = v and 0.1 or 0.4 })
		tw(dot, 0.2, { BackgroundColor3 = v and GREEN or P6 })
	end

	local function pickPart(char)
		local pn = Aim.cfg.part
		if pn == "Torso" then
			return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
		elseif pn == "Head" then
			return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
		end
		-- Closest: whichever of head / torso is nearer the crosshair
		local cam = Workspace.CurrentCamera
		local c = cam.ViewportSize / 2
		local best, bd
		for _, n in ipairs({ "Head", "UpperTorso", "Torso", "HumanoidRootPart" }) do
			local p = char:FindFirstChild(n)
			if p then
				local sp = cam:WorldToViewportPoint(p.Position)
				local d = (Vector2.new(sp.X, sp.Y) - c).Magnitude
				if not bd or d < bd then best, bd = p, d end
			end
		end
		return best
	end

	local function visible(part, char)
		if not Aim.cfg.wallCheck then return true end
		local cam = Workspace.CurrentCamera
		local origin = cam.CFrame.Position
		rp.FilterDescendantsInstances = { player.Character, char, cam }
		return Workspace:Raycast(origin, part.Position - origin, rp) == nil
	end

	local function findTarget()
		local cam = Workspace.CurrentCamera
		if not cam then return nil end
		local center = cam.ViewportSize / 2
		local best, bestD = nil, Aim.cfg.fov
		local function try(char, plr)
			if char == player.Character then return end
			local hum = aliveChar(char)
			if not hum then return end
			if Aim.cfg.teamCheck and plr and plr.Team ~= nil and plr.Team == player.Team then return end
			local part = pickPart(char)
			if not part then return end
			local sp, on = cam:WorldToViewportPoint(part.Position)
			if not on then return end
			local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
			if d < bestD and visible(part, char) then
				best, bestD = { char = char, part = part, hum = hum, dist = d }, d
			end
		end
		if Aim.cfg.players then
			for _, p in ipairs(Players:GetPlayers()) do
				if p.Character then try(p.Character, p) end
			end
		end
		if Aim.cfg.npcs then
			NPC.start()
			for m in pairs(NPC.get()) do try(m, nil) end
		end
		return best
	end

	local function shoot()
		local char = player.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if tool then
			pcall(function() tool:Activate() end)
		elseif mouse1click then
			pcall(mouse1click)
		else
			pcall(function()
				local vim = game:GetService("VirtualInputManager")
				local c = Workspace.CurrentCamera.ViewportSize / 2
				vim:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
				vim:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
			end)
		end
	end
	Aim.shoot = shoot

	local lastShot = 0
	local function step(dt)
		local cfg = Aim.cfg
		circle.Visible = cfg.enabled and cfg.showFov
		circle.Size = UDim2.fromOffset(cfg.fov * 2, cfg.fov * 2)
		if not cfg.enabled then Aim.target = nil setLocked(false) return end
		if cfg.activation == "Hold RMB" and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			Aim.target = nil
			setLocked(false)
			return
		end
		local t = findTarget()
		Aim.target = t
		setLocked(t ~= nil)
		if not t then return end
		local cam = Workspace.CurrentCamera
		local pos = t.part.Position
		if cfg.prediction > 0 then pos = pos + t.part.AssemblyLinearVelocity * (cfg.prediction / 100) end
		local goal = CFrame.lookAt(cam.CFrame.Position, pos)
		local alpha
		if cfg.mode == "Hard lock" then
			alpha = 1
		else
			local base = math.clamp(1 - (cfg.smooth / 100) * 0.96, 0.03, 1)
			alpha = 1 - (1 - base) ^ (math.clamp(dt, 0, 0.1) * 60)
		end
		cam.CFrame = cam.CFrame:Lerp(goal, alpha)
		if cfg.autoShoot and (cfg.mode == "Hard lock" or t.dist < 22) and os.clock() - lastShot >= cfg.shootDelay then
			lastShot = os.clock()
			shoot()
		end
	end
	RunService:BindToRenderStep("RynqAim", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local ok, err = pcall(step, dt)
		if not ok then warn("[Rynq] aim: " .. tostring(err)) end
	end)

	-- hitbox expander (client-side)
	local hb = {}
	local function restoreHb()
		for part, o in pairs(hb) do
			if part and part.Parent then
				pcall(function()
					part.Size, part.Transparency, part.CanCollide = o[1], o[2], o[3]
				end)
			end
		end
		hb = {}
	end
	loopFeature("hitbox", 0.4, function()
		local s = Aim.cfg.hitboxSize
		local function grow(char, plr)
			if char == player.Character then return end
			if Aim.cfg.teamCheck and plr and plr.Team ~= nil and plr.Team == player.Team then return end
			local r = char:FindFirstChild("HumanoidRootPart")
			if r and aliveChar(char) then
				if not hb[r] then hb[r] = { r.Size, r.Transparency, r.CanCollide } end
				r.Size = Vector3.new(s, s, s)
				r.Transparency = 0.75
				r.CanCollide = false
			end
		end
		if Aim.cfg.players then
			for _, p in ipairs(Players:GetPlayers()) do if p.Character then grow(p.Character, p) end end
		end
		if Aim.cfg.npcs then
			NPC.start()
			for m in pairs(NPC.get()) do grow(m, nil) end
		end
	end, restoreHb)

	F.apply.aim = function(on) Aim.cfg.enabled = on end
	F.apply.aim_auto = function(on) Aim.cfg.autoShoot = on end
	F.apply.aim_wall = function(on) Aim.cfg.wallCheck = on end
	F.apply.aim_team = function(on) Aim.cfg.teamCheck = on end
	F.apply.aim_fov = function(on) Aim.cfg.showFov = on end
	F.apply.aim_players = function(on) Aim.cfg.players = on end
	F.apply.aim_npcs = function(on) Aim.cfg.npcs = on end

	table.insert(Games.cleanups, function()
		pcall(function() RunService:UnbindFromRenderStep("RynqAim") end)
		restoreHb()
		pcall(function() circle:Destroy() end)
	end)
end

-- ---------------------------------------------------------------------
-- Per-game logic.  Remote / object names are wrapped in pcall: if a game update renames
-- one, that single feature quietly does nothing instead of breaking the hub.
-- ---------------------------------------------------------------------
local RStorage = game:GetService("ReplicatedStorage")

local function posOf(inst)
	if not inst then return nil end
	if inst:IsA("BasePart") then return inst.Position end
	if inst:IsA("Model") then return inst:GetPivot().Position end
	return nil
end

local function nearestPlayer(range, pred)
	local root = getRoot()
	if not root then return nil end
	local best, bd = nil, range or math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Character then
			local r = p.Character:FindFirstChild("HumanoidRootPart")
			if r and aliveChar(p.Character) and (not pred or pred(p)) then
				local d = (r.Position - root.Position).Magnitude
				if d < bd then best, bd = { plr = p, root = r, dist = d }, d end
			end
		end
	end
	return best
end

-- ============================ MURDER MYSTERY 2 ============================
local MM2 = { roles = {}, started = false, bagFull = false, coinSpeed = 30, killRange = 12, throwRange = 120 }
do
	local function parse(data)
		if typeof(data) ~= "table" then return end
		for name, info in pairs(data) do
			if typeof(name) == "string" and typeof(info) == "table" and info.Role ~= nil then
				MM2.roles[name] = { role = tostring(info.Role), dead = (info.Dead == true) or (info.Killed == true) }
			end
		end
	end
	local function remote(...)
		local cur = RStorage
		for _, n in ipairs({ ... }) do cur = cur and cur:FindFirstChild(n) end
		return cur
	end

	-- MM2 keeps every player's role in its own data table (PlayerDataChanged / GetPlayerData);
	-- we read that table directly and fall back to the Knife / Gun tools.
	function MM2.start()
		if MM2.started then return end
		MM2.started = true
		local ev = remote("Remotes", "Gameplay", "PlayerDataChanged")
		if ev and ev:IsA("RemoteEvent") then track(ev.OnClientEvent:Connect(parse)) end
		local coin = remote("Remotes", "Gameplay", "CoinCollected")
		if coin and coin:IsA("RemoteEvent") then
			track(coin.OnClientEvent:Connect(function(_, cur, max)
				if type(cur) == "number" and type(max) == "number" then MM2.bagFull = cur >= max end
			end))
		end
		for _, n in ipairs({ "RoundStart", "LoadingMap", "RoundEndFade" }) do
			local e = remote("Remotes", "Gameplay", n)
			if e and e:IsA("RemoteEvent") then
				track(e.OnClientEvent:Connect(function()
					MM2.bagFull = false
					if n ~= "RoundStart" then MM2.roles = {} end
				end))
			end
		end
		task.spawn(function()
			local f = remote("Remotes", "Extras", "GetPlayerData")
			while alive do
				if f and f:IsA("RemoteFunction") then
					local ok, d = pcall(function() return f:InvokeServer() end)
					if ok then parse(d) end
				end
				task.wait(2)
			end
		end)
	end

	function MM2.has(plr, n)
		local c = plr.Character
		local t = c and c:FindFirstChild(n)
		if t then return t end
		local b = plr:FindFirstChild("Backpack")
		return b and b:FindFirstChild(n)
	end

	function MM2.roleOf(plr)
		local r = MM2.roles[plr.Name]
		if r and r.dead then return "Dead" end
		if MM2.has(plr, "Knife") then return "Murderer" end
		if MM2.has(plr, "Gun") then return (r and r.role == "Hero") and "Hero" or "Sheriff" end
		if r and (r.role == "Murderer" or r.role == "Sheriff" or r.role == "Hero") then return r.role end
		return "Innocent"
	end

	MM2.roleColor = {
		Murderer = Color3.fromRGB(255, 69, 58),
		Sheriff  = Color3.fromRGB(64, 156, 255),
		Hero     = Color3.fromRGB(255, 214, 10),
		Innocent = Color3.fromRGB(92, 232, 130),
		Dead     = Color3.fromRGB(120, 120, 132),
	}

	function MM2.find(role)
		for _, p in ipairs(Players:GetPlayers()) do
			if MM2.roleOf(p) == role then return p end
		end
	end

	local gd
	function MM2.gunDrop()
		if gd and gd.Parent then return gd end
		gd = Workspace:FindFirstChild("GunDrop", true)
		return gd
	end

	-- ESP: roles + gun
	local baseEsp = F.apply.esp
	F.apply.esp = function(on)
		if on and F.state.mm2_esp then return end
		baseEsp(on)
	end
	F.apply.mm2_esp = function(on)
		if on then MM2.start() end
		ESPLib.players(on, {
			kind = "player",
			name = function(it) return it.plr and it.plr.DisplayName or it.model.Name end,
			sub = function(it) return it.plr and string.upper(MM2.roleOf(it.plr)) or "" end,
			color = function(it) return MM2.roleColor[it.plr and MM2.roleOf(it.plr) or "Innocent"] or P6 end,
			hide = function(it) return it.plr ~= nil and MM2.roleOf(it.plr) == "Dead" end,
		})
		if not on and F.state.esp then baseEsp(true) end
	end
	loopFeature("mm2_gunesp", 0.6, function()
		local g = MM2.gunDrop()
		if g and g.Parent then
			ESPLib.add(g, {
				kind = "gun", offset = 2.4,
				name = function() return "Gun dropped" end,
				sub = function() return "GRAB IT" end,
				color = function() return MM2.roleColor.Hero end,
			})
		end
	end, function() ESPLib.clear("gun") end)

	-- bag state: read MM2's own coin-bag GUI ("Full" label), with the CoinCollected event as backup
	function MM2.bagIsFull()
		local ok, full = pcall(function()
			local mg = player.PlayerGui:FindFirstChild("MainGUI")
			local g = mg and mg:FindFirstChild("Game")
			local cont = g and g:FindFirstChild("CoinBags") and g.CoinBags:FindFirstChild("Container")
			if not cont then return false end
			for _, c in ipairs(cont:GetChildren()) do
				local f = c:FindFirstChild("Full")
				if f and f.Visible and c.Visible then return true end
			end
			return false
		end)
		return (ok and full) or MM2.bagFull
	end

	-- auto grab gun: touches the drop from where you stand (like walking over it), teleports only as a fallback
	local grabbing = false
	function MM2.grabGun()
		if grabbing then return false end
		local g = MM2.gunDrop()
		local root = getRoot()
		if not (g and g.Parent and root and aliveChar(player.Character)) then return false end
		if MM2.roleOf(player) == "Murderer" then return false end
		grabbing = true
		local part
		if g:IsA("BasePart") and g:FindFirstChild("TouchInterest") then part = g end
		if not part then
			for _, d in ipairs(g:GetDescendants()) do
				if d:IsA("BasePart") and d:FindFirstChild("TouchInterest") then part = d break end
			end
		end
		part = part or (g:IsA("BasePart") and g) or g:FindFirstChildWhichIsA("BasePart", true)
		local function gotGun() return MM2.has(player, "Gun") ~= nil end
		if part and firetouchinterest then
			for _ = 1, 5 do
				pcall(function() firetouchinterest(root, part, 0) firetouchinterest(root, part, 1) end)
				task.wait(0.05)
				if gotGun() then grabbing = false return true end
			end
		end
		if part then
			local back = root.CFrame
			tpTo(CFrame.new(part.Position + Vector3.new(0, 2, 0)))
			task.wait(0.25)
			tpTo(back)
		end
		grabbing = false
		return gotGun()
	end
	loopFeature("mm2_grab", 0.4, function() MM2.grabGun() end)

	-- coin farm: flies to the nearest uncollected Coin_Server, stops when the bag is full
	local cc
	loopFeature("mm2_coins", 0.12, function()
		if MM2.bagIsFull() then return end
		local root = getRoot()
		if not (root and aliveChar(player.Character)) then return end
		if not (cc and cc.Parent) then cc = Workspace:FindFirstChild("CoinContainer", true) end
		if not cc then return end
		local best, bd
		for _, c in ipairs(cc:GetChildren()) do
			if c:IsA("BasePart") and c.Name == "Coin_Server" and not c:GetAttribute("Collected") then
				local d = (c.Position - root.Position).Magnitude
				if not bd or d < bd then best, bd = c, d end
			end
		end
		if not best then return end
		local t = math.max(bd / MM2.coinSpeed, 0.05)
		local tween = TweenService:Create(root, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = CFrame.new(best.Position) })
		tween:Play()
		local t0 = os.clock()
		while alive and F.state.mm2_coins and best.Parent and not best:GetAttribute("Collected") and os.clock() - t0 < t + 0.3 do task.wait() end
		pcall(function() tween:Cancel() end)
		if best.Parent and firetouchinterest then
			pcall(function() firetouchinterest(root, best, 0) firetouchinterest(root, best, 1) end)
		end
		root.AssemblyLinearVelocity = Vector3.zero
	end)

	-- murderer: stab (KnifeStabbed once, then HandleTouched for every target)
	local function stab(list)
		local knife = MM2.has(player, "Knife")
		if not knife or #list == 0 then return 0 end
		local char = player.Character
		if not (char and char:FindFirstChild("Knife")) then
			equip(knife)
			task.wait(0.1)
		end
		local k = char and char:FindFirstChild("Knife")
		local ev = k and k:FindFirstChild("Events")
		local stabbed = ev and ev:FindFirstChild("KnifeStabbed")
		local touched = ev and ev:FindFirstChild("HandleTouched")
		if not (stabbed and touched) then return 0 end
		pcall(function() stabbed:FireServer() end)
		local n = 0
		for _, p in ipairs(list) do
			local r = p.Character and (p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChildWhichIsA("BasePart"))
			if r then
				pcall(function() touched:FireServer(r) end)
				n = n + 1
			end
		end
		return n
	end
	local function others(pred)
		local out = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player and aliveChar(p.Character) and (not pred or pred(p)) then out[#out + 1] = p end
		end
		return out
	end
	function MM2.stabAll()
		if MM2.roleOf(player) ~= "Murderer" then return -1 end
		return stab(others())
	end
	function MM2.stabSheriff()
		if MM2.roleOf(player) ~= "Murderer" then return -1 end
		return stab(others(function(p) local r = MM2.roleOf(p) return r == "Sheriff" or r == "Hero" end))
	end

	loopFeature("mm2_kill", 0.25, function()
		if MM2.roleOf(player) ~= "Murderer" then return end
		local root = getRoot()
		if not root then return end
		local list = others(function(p)
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			return r and (r.Position - root.Position).Magnitude <= MM2.killRange
		end)
		stab(list)
	end)

	local firedFull = false
	loopFeature("mm2_killfull", 0.5, function()
		if MM2.roleOf(player) ~= "Murderer" then firedFull = false return end
		if MM2.bagIsFull() then
			if not firedFull then
				firedFull = true
				stab(others())
			end
		else
			firedFull = false
		end
	end)

	-- murderer: throw the knife (Throw / KnifeThrown remote: hand CFrame, target CFrame)
	local lastThrow = 0
	function MM2.throwKnife()
		if MM2.roleOf(player) ~= "Murderer" then return false end
		local knife = MM2.has(player, "Knife")
		local root = getRoot()
		if not (knife and root) then return false end
		local tgt = nearestPlayer(MM2.throwRange)
		if not tgt then return false end
		local char = player.Character
		if not char:FindFirstChild("Knife") then
			equip(knife)
			task.wait(0.1)
		end
		local k = char:FindFirstChild("Knife")
		if not k then return false end
		local ev = k:FindFirstChild("Events")
		local rem = k:FindFirstChild("Throw") or (ev and ev:FindFirstChild("KnifeThrown"))
		if not (rem and rem:IsA("RemoteEvent")) then return false end
		local pos = tgt.root.Position + tgt.root.AssemblyLinearVelocity * 0.12
		local hand = char:FindFirstChild("RightHand") or root
		local handle = k:FindFirstChild("Handle")
		pcall(function() rem:FireServer(handle and handle.CFrame or CFrame.new(hand.Position), CFrame.new(pos)) end)
		return true
	end
	loopFeature("mm2_throw", 0.25, function()
		if os.clock() - lastThrow < 2 then return end
		if MM2.throwKnife() then lastThrow = os.clock() end
	end)

	-- sheriff / hero: Gun.Shoot remote (gun reaches 300 studs)
	local lastShot = 0
	function MM2.shootMurderer()
		local gun0 = MM2.has(player, "Gun")
		local root = getRoot()
		if not (gun0 and root) then return false end
		local m = MM2.find("Murderer")
		local mr = m and m.Character and m.Character:FindFirstChild("HumanoidRootPart")
		if not (mr and aliveChar(m.Character)) then return false end
		if (mr.Position - root.Position).Magnitude > 300 then return false end
		local char = player.Character
		if not char:FindFirstChild("Gun") then
			equip(gun0)
			task.wait(0.1)
		end
		local gun = char:FindFirstChild("Gun")
		local shoot = gun and gun:FindFirstChild("Shoot")
		if not (shoot and shoot:IsA("RemoteEvent")) then return false end
		local att = root:FindFirstChild("GunRaycastAttachment")
		local origin = att and att.WorldCFrame or CFrame.new(root.Position)
		local pos = mr.Position + mr.AssemblyLinearVelocity * 0.1
		pcall(function() shoot:FireServer(origin, CFrame.new(pos)) end)
		return true
	end
	loopFeature("mm2_shoot", 0.2, function()
		if os.clock() - lastShot < 3.3 then return end
		if MM2.shootMurderer() then lastShot = os.clock() end
	end)

	function MM2.summary()
		local me = MM2.roleOf(player)
		local m, s = MM2.find("Murderer"), MM2.find("Sheriff")
		local h = MM2.find("Hero")
		return me, m and m.DisplayName or "--", (s or h) and (s or h).DisplayName or "--"
	end
end

-- ============================ GROW A GARDEN ============================
local GAG = { collectDelay = 0.6, sellDelay = 25, seeds = "Carrot, Strawberry, Blueberry, Tomato" }
do
	function GAG.farm()
		local farms = Workspace:FindFirstChild("Farm")
		if not farms then return nil end
		for _, f in ipairs(farms:GetChildren()) do
			local imp = f:FindFirstChild("Important")
			local data = imp and imp:FindFirstChild("Data")
			local owner = data and data:FindFirstChild("Owner")
			if owner and owner.Value == player.Name then return f end
		end
	end
	function GAG.event(name)
		local ge = RStorage:FindFirstChild("GameEvents")
		return ge and ge:FindFirstChild(name, true)
	end

	function GAG.collect()
		local farm = GAG.farm()
		local root = getRoot()
		if not (farm and root) then return 0 end
		PP.start()
		local scope = (farm:FindFirstChild("Important") and farm.Important:FindFirstChild("Plants_Physical")) or farm
		local home = root.CFrame
		local n, moved = 0, false
		for p in pairs(PP.get()) do
			if p.Enabled and p:IsDescendantOf(scope) then
				local pos = promptPos(p)
				if pos then
					if (root.Position - pos).Magnitude > math.max(p.MaxActivationDistance - 2, 6) then
						tpTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
						moved = true
						task.wait(0.04)
					end
					firePrompt(p)
					n = n + 1
					if n >= 30 then break end
				end
			end
		end
		if moved then tpTo(home) end
		return n
	end
	loopFeature("gag_collect", function() return GAG.collectDelay end, function() GAG.collect() end)

	function GAG.sell()
		local ev = GAG.event("Sell_Inventory")
		local root = getRoot()
		if not (ev and root) then return false end
		local home = root.CFrame
		local steven = Workspace:FindFirstChild("Steven", true)
		local p = posOf(steven)
		if p then tpTo(CFrame.new(p + Vector3.new(0, 3, 4))) task.wait(0.3) end
		pcall(function() ev:FireServer() end)
		task.wait(0.4)
		tpTo(home)
		return true
	end
	loopFeature("gag_sell", function() return GAG.sellDelay end, function() GAG.sell() end)

	function GAG.buy()
		local ev = GAG.event("BuySeedStock")
		if not ev then return false end
		for name in GAG.seeds:gmatch("[^,]+") do
			name = name:match("^%s*(.-)%s*$")
			if name ~= "" then
				pcall(function() ev:FireServer(name) end)
				task.wait(0.15)
			end
		end
		return true
	end
	loopFeature("gag_buy", 8, function() GAG.buy() end)
end

-- ============================ GROW A GARDEN 2 ============================
local GAG2 = { radius = 60, delay = 0.5 }
do
	local words = { "harvest", "collect", "pick", "gather", "claim", "take" }
	local function wanted(p)
		if F.state.gag2_any then return true end
		local t = ((p.ActionText or "") .. " " .. (p.ObjectText or "")):lower()
		for _, w in ipairs(words) do
			if t:find(w, 1, true) then return true end
		end
		return false
	end
	function GAG2.collect()
		local root = getRoot()
		if not root then return 0 end
		PP.start()
		local n = 0
		for p in pairs(PP.get()) do
			if p.Enabled then
				local pos = promptPos(p)
				if pos and (pos - root.Position).Magnitude <= GAG2.radius and wanted(p) then
					firePrompt(p)
					n = n + 1
					if n >= 40 then break end
				end
			end
		end
		return n
	end
	loopFeature("gag2_collect", function() return GAG2.delay end, function() GAG2.collect() end)
end

-- ============================ DEAD RAILS ============================
local DR = { radius = 30 }
do
	local function runtime() return Workspace:FindFirstChild("RuntimeItems") end

	loopFeature("dr_bonds", 0.35, function()
		local root = getRoot()
		if not (root and aliveChar(player.Character)) then return end
		local fold = runtime()
		if not fold then return end
		local best, bd
		for _, it in ipairs(fold:GetChildren()) do
			if it.Name:lower():find("bond") then
				local p = posOf(it)
				if p then
					local d = (p - root.Position).Magnitude
					if not bd or d < bd then best, bd = it, d end
				end
			end
		end
		if not best then return end
		tpTo(CFrame.new(posOf(best) + Vector3.new(0, 3, 0)))
		task.wait(0.12)
		for _, d in ipairs(best:GetDescendants()) do
			if d:IsA("ProximityPrompt") then firePrompt(d) end
		end
		pcall(function()
			local r = RStorage.Remotes.Tool.PickUpTool
			r:FireServer(best)
		end)
		task.wait(0.2)
	end)

	loopFeature("dr_items", 0.5, function()
		local root = getRoot()
		if not root then return end
		PP.start()
		local fold = runtime()
		local n = 0
		for p in pairs(PP.get()) do
			if p.Enabled and (not fold or p:IsDescendantOf(fold)) then
				local pos = promptPos(p)
				if pos and (pos - root.Position).Magnitude <= DR.radius then
					firePrompt(p)
					n = n + 1
					if n >= 25 then break end
				end
			end
		end
	end)

	loopFeature("dr_itemesp", 1, function()
		local fold = runtime()
		if not fold then return end
		for _, it in ipairs(fold:GetChildren()) do
			if it:IsA("Model") or it:IsA("BasePart") then
				ESPLib.add(it, {
					kind = "item", noHl = true, offset = 1.6, w = 120,
					name = function(i) return i.model.Name end,
					color = function(i)
						if i.model.Name:lower():find("bond") then return Color3.fromRGB(255, 214, 10) end
						return Color3.fromRGB(120, 200, 255)
					end,
				})
			end
		end
	end, function() ESPLib.clear("item") end)

	loopFeature("dr_npcesp", 1.2, function()
		NPC.start()
		for m in pairs(NPC.get()) do
			if aliveChar(m) then
				ESPLib.add(m, {
					kind = "npc", hp = true,
					name = function(i) return i.model.Name end,
					sub = function() return "ENEMY" end,
					color = function() return Color3.fromRGB(255, 92, 80) end,
				})
			end
		end
	end, function() ESPLib.clear("npc") end)
end

-- ---------------------------------------------------------------------
-- cleanup + per-game defaults
-- ---------------------------------------------------------------------
do
	local done = false
	Games.onUpdate(function()
		local g = Games.current
		if done or not g then return end
		done = true
		if g.key == "dr" then
			F.set("aim_npcs", true)
			F.set("aim_players", false)
		elseif g.key == "mm2" then
			MM2.start()
		end
	end)
end

do
	local baseCleanup = F.cleanup
	function F.cleanup()
		pcall(baseCleanup)
		for _, fn in ipairs(Games.cleanups) do pcall(fn) end
	end
end

-- =====================================================================
-- MOVING GRADIENTS, THEME ENGINE, OWNER BADGE
-- =====================================================================
UI.spins = {}
UI.animBg, UI.bgSpeed = true, 1
function UI.addSpin(grad, speed, base)
	table.insert(UI.spins, { g = grad, s = speed or 20, b = base or 0 })
end
track(RunService.RenderStepped:Connect(function()
	if not UI.animBg then return end
	local t = os.clock() * UI.bgSpeed
	for i = #UI.spins, 1, -1 do
		local e = UI.spins[i]
		if e.g.Parent then e.g.Rotation = (e.b + t * e.s) % 360 else table.remove(UI.spins, i) end
	end
end))
F.state.cust_anim = true
F.apply.cust_anim = function(on) UI.animBg = on end

-- recolours everything already on screen from the old palette to the new one (single pass)
function UI.applyTheme(name)
	local def
	for _, t in ipairs(THEMES) do if t.name == name then def = t end end
	if not def then return end
	local old = { P0, P1, P2, P3, P4, P5, P6 }
	setPalette(def)
	local new = { P0, P1, P2, P3, P4, P5, P6 }
	local map = {}
	for i = 1, 7 do map[old[i]:ToHex()] = new[i] end
	local function m(c) return c and map[c:ToHex()] end
	local function fix(o)
		pcall(function()
			if o:IsA("GuiObject") then
				local c = m(o.BackgroundColor3)
				if c then tw(o, 0.4, { BackgroundColor3 = c }) end
				if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
					local tc = m(o.TextColor3)
					if tc then tw(o, 0.4, { TextColor3 = tc }) end
					if o:IsA("TextBox") then
						local pc = m(o.PlaceholderColor3)
						if pc then o.PlaceholderColor3 = pc end
					end
				end
				if o:IsA("ImageLabel") or o:IsA("ImageButton") then
					local ic = m(o.ImageColor3)
					if ic then tw(o, 0.4, { ImageColor3 = ic }) end
				end
				if o:IsA("ScrollingFrame") then
					local sc = m(o.ScrollBarImageColor3)
					if sc then o.ScrollBarImageColor3 = sc end
				end
			elseif o:IsA("UIStroke") then
				local c = m(o.Color)
				if c then tw(o, 0.4, { Color = c }) end
			elseif o:IsA("UIGradient") then
				local kps, nk, changed = o.Color.Keypoints, {}, false
				for _, kp in ipairs(kps) do
					local c = m(kp.Value)
					if c then changed = true end
					nk[#nk + 1] = ColorSequenceKeypoint.new(kp.Time, c or kp.Value)
				end
				if changed then o.Color = ColorSequence.new(nk) end
			end
		end)
	end
	local n = 0
	for _, d in ipairs(gui:GetDescendants()) do
		fix(d)
		n = n + 1
		if n % 500 == 0 then task.wait() end
	end
	pcall(function() if writefile then writefile(THEME_FILE, name) end end)
end

-- =====================================================================
-- MORE UNIVERSAL FEATURES: click teleport, spin, freecam, fps boost, waypoints, TP tool
-- =====================================================================
F.vals.spin, F.vals.fcspeed = 12, 60
F.state.clicktp, F.state.spin, F.state.freecam, F.state.fpsboost = false, false, false, false
do
	local mouse = player:GetMouse()
	track(UserInputService.InputBegan:Connect(function(input, gp)
		if gp or not F.state.clicktp then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			local r = getRoot()
			if r and mouse.Hit then r.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3.5, 0)) end
		end
	end))

	track(RunService.Heartbeat:Connect(function(dt)
		if F.state.spin then
			local r = getRoot()
			if r then r.CFrame = r.CFrame * CFrame.Angles(0, math.rad(F.vals.spin) * dt * 60, 0) end
		end
	end))

	-- freecam (PC): hold right mouse to look, WASD + E/Q to move, Shift = faster
	local fc = {}
	F.apply.freecam = function(on)
		local cam = Workspace.CurrentCamera
		if not cam then return end
		if on then
			fc.old = cam.CameraType
			fc.cf = cam.CFrame
			fc.rx, fc.ry = cam.CFrame:ToOrientation()
			cam.CameraType = Enum.CameraType.Scriptable
			local r = getRoot()
			if r then r.Anchored = true end
		else
			cam.CameraType = fc.old or Enum.CameraType.Custom
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			local r = getRoot()
			if r then r.Anchored = false end
		end
	end
	track(RunService.RenderStepped:Connect(function(dt)
		if not F.state.freecam then return end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local rmb = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		UserInputService.MouseBehavior = rmb and Enum.MouseBehavior.LockCurrentPosition or Enum.MouseBehavior.Default
		if rmb then
			local d = UserInputService:GetMouseDelta()
			fc.ry = fc.ry - d.X * 0.004
			fc.rx = math.clamp(fc.rx - d.Y * 0.004, -1.5, 1.5)
		end
		local rot = CFrame.fromOrientation(fc.rx, fc.ry, 0)
		local k = function(c) return UserInputService:IsKeyDown(c) and 1 or 0 end
		local mv = Vector3.new(k(Enum.KeyCode.D) - k(Enum.KeyCode.A), k(Enum.KeyCode.E) + k(Enum.KeyCode.Space) - k(Enum.KeyCode.Q) - k(Enum.KeyCode.LeftControl), k(Enum.KeyCode.S) - k(Enum.KeyCode.W))
		local sp = F.vals.fcspeed * (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and 3 or 1)
		fc.cf = CFrame.new(fc.cf.Position + rot:VectorToWorldSpace(mv) * sp * dt) * rot
		cam.CFrame = fc.cf
	end))

	-- fps boost
	local saved
	F.apply.fpsboost = function(on)
		if on then
			saved = { shadows = Lighting.GlobalShadows, fx = {} }
			pcall(function() saved.q = settings().Rendering.QualityLevel settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
			Lighting.GlobalShadows = false
			for _, d in ipairs(Workspace:GetDescendants()) do
				if (d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")) and d.Enabled then
					d.Enabled = false
					saved.fx[#saved.fx + 1] = d
				end
			end
		elseif saved then
			Lighting.GlobalShadows = saved.shadows
			pcall(function() if saved.q then settings().Rendering.QualityLevel = saved.q end end)
			for _, d in ipairs(saved.fx) do pcall(function() d.Enabled = true end) end
			saved = nil
		end
	end

	-- waypoint + teleport tool
	F.waypoint = nil
	function F.setWaypoint()
		local r = getRoot()
		if not r then UI.toast("No character", "x", false) return end
		F.waypoint = r.CFrame
		UI.toast("Waypoint saved", "pin")
	end
	function F.gotoWaypoint()
		local r = getRoot()
		if r and F.waypoint then r.CFrame = F.waypoint UI.toast("Teleported to waypoint", "pin")
		else UI.toast("No waypoint saved", "x", false) end
	end
	function F.giveTpTool()
		local bp = player:FindFirstChildOfClass("Backpack")
		if not bp then return end
		local tool = Instance.new("Tool")
		tool.Name = "Rynq TP"
		tool.RequiresHandle = false
		tool.CanBeDropped = false
		tool.Activated:Connect(function()
			local r = getRoot()
			if r and mouse.Hit then r.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3.5, 0)) end
		end)
		tool.Parent = bp
		UI.toast("Rynq TP tool added", "zap")
	end
	table.insert(Games.cleanups, function()
		pcall(function() local bp = player:FindFirstChildOfClass("Backpack") local t = bp and bp:FindFirstChild("Rynq TP") if t then t:Destroy() end end)
	end)
end

-- =====================================================================
-- DYNAMIC ISLAND: live stats pill at the top; notifications expand out of it
-- =====================================================================
local Island = { queue = {}, mode = "idle", fps = 60, ping = 0 }
do
	local classicToast = UI.toast
	UI.islandOn = true
	F.state.cust_island = true
	F.state.cust_joins = false

	local root = Instance.new("CanvasGroup")
	root.Name = "RynqIsland"
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Position = UDim2.new(0.5, 0, 0, 12)
	root.Size = UDim2.fromOffset(176, 36)
	root.BackgroundColor3 = Color3.fromRGB(7, 7, 9)
	root.BorderSizePixel = 0
	root.ZIndex = 30
	root.Visible = false
	corner(root, UDim.new(0, 18))
	premiumStroke(root, 1.2, 7)
	root.Parent = gui
	Island.root = root
	local isc = Instance.new("UIScale")
	isc.Scale = 0
	isc.Parent = root

	local logo = makeLogo(root, 22, UDim2.fromOffset(8, 7))
	logo.ZIndex = 31
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromOffset(160, 18)
	dot.Size = UDim2.fromOffset(7, 7)
	dot.BackgroundColor3 = GREEN
	dot.BorderSizePixel = 0
	dot.ZIndex = 31
	dot.Parent = root
	corner(dot, UDim.new(1, 0))
	TweenService:Create(dot, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.7 }):Play()

	local txt = label(root, "Rynq", 12, Enum.Font.GothamBold, Color3.new(1, 1, 1), UDim2.fromOffset(36, 0), UDim2.new(1, -60, 0, 36), Enum.TextXAlignment.Left)
	txt.ZIndex = 31
	txt.RichText = true
	local noteIcon

	-- expanded stats panel
	local panel = Instance.new("Frame")
	panel.BackgroundTransparency = 1
	panel.Position = UDim2.fromOffset(0, 40)
	panel.Size = UDim2.new(1, 0, 0, 86)
	panel.Visible = false
	panel.ZIndex = 31
	panel.Parent = root
	local statL = {}
	for i, name in ipairs({ "FPS", "PING", "PLAYERS" }) do
		local x = 16 + (i - 1) * 104
		local cap = label(panel, name, 9, Enum.Font.GothamBold, Color3.fromRGB(130, 130, 140), UDim2.fromOffset(x, 4), UDim2.fromOffset(90, 12))
		cap.ZIndex = 32
		local v = label(panel, "--", 20, Enum.Font.GothamBlack, Color3.new(1, 1, 1), UDim2.fromOffset(x, 16), UDim2.fromOffset(90, 26))
		v.ZIndex = 32
		statL[i] = v
	end
	local gameL = label(panel, "", 11, Enum.Font.GothamMedium, Color3.fromRGB(170, 170, 180), UDim2.fromOffset(16, 52), UDim2.new(1, -32, 0, 14))
	gameL.ZIndex = 32
	gameL.TextTruncate = Enum.TextTruncate.AtEnd
	local idL = label(panel, "", 10, Enum.Font.Code, Color3.fromRGB(120, 120, 130), UDim2.fromOffset(16, 68), UDim2.new(1, -32, 0, 14))
	idL.ZIndex = 32

	local function size(w, h, t, style)
		tw(root, t or 0.5, { Size = UDim2.fromOffset(w, h) }, style or Enum.EasingStyle.Back)
	end
	local function idleText()
		local c = Games.current
		local fpsCol = Island.fps >= 50 and "78e08f" or (Island.fps >= 30 and "ffd166" or "ff6b6b")
		txt.Text = string.format('<font color="#%s">%d</font> fps  <font color="#6c6c78">·</font>  %d ms', fpsCol, Island.fps, Island.ping)
	end
	local function toIdle()
		Island.mode = "idle"
		if noteIcon then noteIcon:Destroy() noteIcon = nil end
		txt.Position = UDim2.fromOffset(36, 0)
		txt.Size = UDim2.new(1, -60, 0, 36)
		txt.TextXAlignment = Enum.TextXAlignment.Left
		dot.Visible = true
		panel.Visible = false
		idleText()
		size(176, 36, 0.5)
	end

	-- stats sampling
	local frames, acc = 0, 0
	track(RunService.Heartbeat:Connect(function(dt)
		frames = frames + 1
		acc = acc + dt
		if acc >= 0.5 then
			Island.fps = math.floor(frames / acc + 0.5)
			frames, acc = 0, 0
			pcall(function() Island.ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
			if Island.mode == "idle" then idleText()
			elseif Island.mode == "open" then
				statL[1].Text = tostring(Island.fps)
				statL[2].Text = Island.ping .. " ms"
				statL[3].Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
			end
		end
	end))

	local hit = Instance.new("TextButton")
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.new(1, 0, 0, 36)
	hit.ZIndex = 40
	hit.Parent = root
	local openTok = 0
	hit.MouseButton1Click:Connect(function()
		if Island.mode == "open" then
			openTok = openTok + 1
			toIdle()
		elseif Island.mode == "idle" then
			Island.mode = "open"
			openTok = openTok + 1
			local tok = openTok
			panel.Visible = true
			txt.Text = "Rynq Hub  ·  Online"
			dot.Visible = true
			statL[1].Text, statL[2].Text, statL[3].Text = tostring(Island.fps), Island.ping .. " ms", #Players:GetPlayers() .. "/" .. Players.MaxPlayers
			gameL.Text = Games.displayName()
			idL.Text = "Place ID  " .. tostring(game.PlaceId)
			size(332, 130, 0.55)
			dot.Position = UDim2.fromOffset(312, 18)
			task.delay(7, function() if Island.mode == "open" and openTok == tok then toIdle() end end)
		end
	end)

	local running = false
	local function run()
		if running then return end
		running = true
		task.spawn(function()
			while #Island.queue > 0 and alive do
				local it = table.remove(Island.queue, 1)
				if Island.mode == "open" then toIdle() task.wait(0.4) end
				Island.mode = "note"
				panel.Visible = false
				dot.Visible = false
				if noteIcon then noteIcon:Destroy() end
				noteIcon = lucide(it.icon or "check", root, 16, it.good == false and RED or GREEN, 2)
				noteIcon.Position = UDim2.fromOffset(40, 10)
				noteIcon.ZIndex = 32
				txt.TextXAlignment = Enum.TextXAlignment.Left
				txt.Position = UDim2.fromOffset(66, 0)
				txt.Text = it.text
				local w = TextService:GetTextSize(it.text, 12, Enum.Font.GothamBold, Vector2.new(500, 40)).X
				w = math.clamp(w + 100, 200, 460)
				txt.Size = UDim2.fromOffset(w - 80, 36)
				size(w, 40, 0.5)
				task.wait(2.3)
				if #Island.queue == 0 then toIdle() task.wait(0.4) end
			end
			running = false
		end)
	end

	function Island.push(text, icon, good)
		if #Island.queue > 4 then table.remove(Island.queue, 1) end
		table.insert(Island.queue, { text = tostring(text), icon = icon, good = good })
		run()
	end

	function UI.toast(text, icon, good)
		if UI.islandOn and root.Parent and root.Visible then Island.push(text, icon, good) else classicToast(text, icon, good) end
	end
	F.apply.cust_island = function(on) UI.islandOn = on end

	track(Players.PlayerAdded:Connect(function(p) if F.state.cust_joins then Island.push(p.DisplayName .. " joined", "users") end end))
	track(Players.PlayerRemoving:Connect(function(p) if F.state.cust_joins then Island.push(p.DisplayName .. " left", "users", false) end end))
	F.apply.cust_joins = function() end

	task.spawn(function()
		repeat task.wait(0.2) until UI.opened or not alive
		if not alive then return end
		task.wait(0.6)
		idleText()
		root.Visible = true
		tw(isc, 0.7, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
end

-- OWNER badge: gold/black crown pill with the Rynq logo above your head (client side, owner account only)
Games.OWNER_NAME = "vyroncrea"
Games.isOwner = player.Name:lower() == Games.OWNER_NAME
if Games.isOwner then
	local badge
	local GOLD, GOLD2, DARK = Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 236, 160), Color3.fromRGB(8, 8, 8)
	local function attach(char)
		local head = char:WaitForChild("Head", 10)
		if not head or not alive then return end
		pcall(function() if badge then badge:Destroy() end end)
		local bb = Instance.new("BillboardGui")
		bb.Name = "RynqOwnerBadge"
		bb.Adornee = head
		bb.Size = UDim2.fromOffset(230, 84)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 2.9, 0)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.Parent = guiParent
		badge = bb

		local root = Instance.new("Frame")
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.fromScale(0.5, 0.45)
		root.Size = UDim2.fromOffset(180, 40)
		root.BackgroundTransparency = 1
		root.Parent = bb
		local rs = Instance.new("UIScale")
		rs.Scale = 0
		rs.Parent = root

		-- soft pulsing glow behind the pill
		local glow = Instance.new("Frame")
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.new(1, 22, 1, 22)
		glow.BackgroundColor3 = GOLD
		glow.BackgroundTransparency = 0.82
		glow.BorderSizePixel = 0
		glow.Parent = root
		corner(glow, UDim.new(0.5, 0))
		TweenService:Create(glow, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.93, Size = UDim2.new(1, 34, 1, 34) }):Play()

		local pill = Instance.new("CanvasGroup")
		pill.Size = UDim2.fromScale(1, 1)
		pill.BackgroundColor3 = Color3.new(1, 1, 1)
		pill.BorderSizePixel = 0
		pill.Parent = root
		corner(pill, UDim.new(0.5, 0))
		local pg = Instance.new("UIGradient")
		pg.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, DARK),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(40, 30, 8)),
			ColorSequenceKeypoint.new(0.8, Color3.fromRGB(170, 124, 18)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 205, 70)),
		})
		pg.Parent = pill
		TweenService:Create(pg, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()

		-- animated gold border
		local st = Instance.new("UIStroke")
		st.Thickness = 2
		st.Color = Color3.new(1, 1, 1)
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = pill
		local sgg = Instance.new("UIGradient")
		sgg.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, GOLD),
			ColorSequenceKeypoint.new(0.35, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.7, GOLD),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 84, 10)),
		})
		sgg.Parent = st
		TweenService:Create(sgg, TweenInfo.new(2.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()

		-- shine sweep
		local shine = Instance.new("Frame")
		shine.Size = UDim2.fromScale(1, 1)
		shine.BackgroundColor3 = Color3.new(1, 1, 1)
		shine.BorderSizePixel = 0
		shine.ZIndex = 6
		shine.Parent = pill
		local sg = Instance.new("UIGradient")
		sg.Rotation = 20
		sg.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.44, 1),
			NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(0.56, 1), NumberSequenceKeypoint.new(1, 1),
		})
		sg.Offset = Vector2.new(-1, 0)
		sg.Parent = shine
		TweenService:Create(sg, TweenInfo.new(2.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Offset = Vector2.new(1, 0) }):Play()

		-- logo in a gold disc
		local disc = Instance.new("Frame")
		disc.Position = UDim2.fromOffset(6, 6)
		disc.Size = UDim2.fromOffset(28, 28)
		disc.BackgroundColor3 = Color3.fromRGB(14, 12, 6)
		disc.BorderSizePixel = 0
		disc.ZIndex = 3
		disc.Parent = pill
		corner(disc, UDim.new(1, 0))
		stroke(disc, GOLD, 1.5, 0)
		makeLogo(disc, 20, UDim2.fromOffset(4, 4)).ZIndex = 4

		-- OWNER text with a gold-white gradient
		local t = label(pill, "O W N E R", 15, Enum.Font.GothamBlack, Color3.new(1, 1, 1), UDim2.fromOffset(38, 0), UDim2.new(1, -46, 1, 0), Enum.TextXAlignment.Center)
		t.ZIndex = 4
		t.TextStrokeTransparency = 0.4
		t.TextStrokeColor3 = Color3.fromRGB(40, 26, 0)
		local tg = Instance.new("UIGradient")
		tg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD2), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, GOLD) })
		tg.Parent = t
		TweenService:Create(tg, TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()

		-- subtitle
		local sub = label(bb, "RYNQ TEAM  ·  FOUNDER", 10, Enum.Font.GothamBold, GOLD, UDim2.fromScale(0, 0.78), UDim2.new(1, 0, 0, 14), Enum.TextXAlignment.Center)
		sub.TextTransparency = 1
		sub.TextStrokeTransparency = 0.5
		sub.TextStrokeColor3 = Color3.new(0, 0, 0)

		tw(rs, 0.7, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(0.4, function() if sub.Parent then tw(sub, 0.6, { TextTransparency = 0 }) end end)
		TweenService:Create(bb, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0) }):Play()

		-- twinkling gold sparks
		task.spawn(function()
			while bb.Parent and alive do
				local sp = Instance.new("Frame")
				local sz = math.random(4, 7)
				sp.AnchorPoint = Vector2.new(0.5, 0.5)
				sp.Size = UDim2.fromOffset(sz, sz)
				sp.Rotation = 45
				sp.BackgroundColor3 = math.random() > 0.5 and GOLD2 or GOLD
				sp.BorderSizePixel = 0
				local x = math.random(10, 170)
				sp.Position = UDim2.fromOffset(x, math.random(4, 34))
				sp.Parent = root
				tw(sp, 1.1, { Position = UDim2.fromOffset(x + math.random(-14, 14), -14), BackgroundTransparency = 1, Rotation = 225, Size = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quad)
				task.delay(1.2, function() sp:Destroy() end)
				task.wait(0.22)
			end
		end)
	end
	if player.Character then task.spawn(attach, player.Character) end
	track(player.CharacterAdded:Connect(function(c) task.spawn(attach, c) end))
	table.insert(Games.cleanups, function() pcall(function() if badge then badge:Destroy() end end) end)
end

-- =====================================================================
-- TAB: HOME
-- =====================================================================
UI.sliders = {}
local startClock = os.clock()

-- small helpers shared by the tabs
local function buttonCard(page, specs, h)
	local bc = newCard(page, h or 52)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.Parent = bc
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	rl.Padding = UDim.new(0, 8)
	rl.Parent = row
	local pd = Instance.new("UIPadding")
	pd.PaddingLeft = UDim.new(0, 14)
	pd.Parent = row
	for _, s in ipairs(specs) do
		makeButton(row, s[1], s[2], s[3], s[4] or 110, 32, s[5])
	end
	return bc
end

-- rounded image box that shows a downloaded asset, or a vector icon until it arrives
local function imageBox(parent, size, pos, iconName, radius)
	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(size, size)
	box.Position = pos
	box.BackgroundColor3 = P2
	box.BorderSizePixel = 0
	box.Parent = parent
	corner(box, UDim.new(0, radius or 12))
	local st = stroke(box, P3, 1)
	local fallback = lucide(iconName or "gamepad", box, math.floor(size * 0.45), P4, 1.8)
	fallback.AnchorPoint = Vector2.new(0.5, 0.5)
	fallback.Position = UDim2.fromScale(0.5, 0.5)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.ScaleType = Enum.ScaleType.Crop
	img.ImageTransparency = 1
	img.Parent = box
	corner(img, UDim.new(0, radius or 12))
	local key
	local function set(cands)
		if type(cands) == "string" then cands = { cands } end
		if type(cands) ~= "table" or #cands == 0 then return end
		local k = table.concat(cands, "|")
		if key == k then return end
		key = k
		task.spawn(function()
			for _, a in ipairs(cands) do
				if not img.Parent then return end
				img.Image = a
				local t0 = os.clock()
				while os.clock() - t0 < 2.5 and img.Parent and not img.IsLoaded do task.wait(0.1) end
				if img.IsLoaded then
					tw(img, 0.4, { ImageTransparency = 0 })
					fallback.Visible = false
					return
				end
			end
			key = nil
		end)
	end
	return box, set, st
end

local function pill(parent, text, color, w)
	local p = Instance.new("Frame")
	p.AnchorPoint = Vector2.new(1, 0.5)
	p.Size = UDim2.fromOffset(w or 100, 24)
	p.BackgroundColor3 = P0
	p.BorderSizePixel = 0
	p.Parent = parent
	corner(p, UDim.new(0.5, 0))
	local st = stroke(p, color, 1, 0.45)
	local l = label(p, text, 10, Enum.Font.GothamBold, color, nil, nil, Enum.TextXAlignment.Center)
	return p, l, st
end

local function buildHome(page)
	-- welcome banner
	local banner = newCard(page, 84)
	local av = Instance.new("ImageLabel")
	av.Size = UDim2.fromOffset(56, 56)
	av.Position = UDim2.fromOffset(16, 14)
	av.BackgroundColor3 = P2
	av.BorderSizePixel = 0
	av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
	av.Parent = banner
	corner(av, UDim.new(0.5, 0))
	stroke(av, P5, 2)
	label(banner, "Welcome back, " .. player.DisplayName, 17, Enum.Font.GothamBlack, P6, UDim2.fromOffset(84, 16), UDim2.new(1, -200, 0, 24))
	label(banner, "@" .. player.Name .. "  ·  ID " .. player.UserId, 11, Enum.Font.Gotham, P4, UDim2.fromOffset(84, 42), UDim2.new(1, -200, 0, 16))
	local tp = pill(banner, "RYNQ TEAM", P5, 96)
	tp.Position = UDim2.new(1, -16, 0.5, 0)

	-- current game card (banner + icon from the Roblox API)
	local gc = newCard(page, 150)
	local ban = Instance.new("ImageLabel")
	ban.Size = UDim2.fromScale(1, 1)
	ban.BackgroundTransparency = 1
	ban.ScaleType = Enum.ScaleType.Crop
	ban.ImageTransparency = 1
	ban.Parent = gc
	corner(ban, UDim.new(0, 14))
	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = P0
	shade.BorderSizePixel = 0
	shade.Parent = gc
	corner(shade, UDim.new(0, 14))
	local sg = Instance.new("UIGradient")
	sg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.08),
		NumberSequenceKeypoint.new(0.55, 0.4),
		NumberSequenceKeypoint.new(1, 0.78),
	})
	sg.Parent = shade

	local _, setIcon, iconStroke = imageBox(gc, 76, UDim2.fromOffset(16, 16), "gamepad", 16)
	label(gc, "YOU'RE PLAYING", 10, Enum.Font.GothamBold, P4, UDim2.fromOffset(106, 16), UDim2.new(1, -250, 0, 14))
	local gname = label(gc, "Loading game…", 19, Enum.Font.GothamBlack, P6, UDim2.fromOffset(106, 30), UDim2.new(1, -250, 0, 24))
	gname.TextTruncate = Enum.TextTruncate.AtEnd
	local pidL = label(gc, "", 11, Enum.Font.Gotham, P5, UDim2.fromOffset(106, 58), UDim2.new(1, -250, 0, 14))
	local playL = label(gc, "", 12, Enum.Font.GothamBold, P6, UDim2.fromOffset(122, 76), UDim2.new(1, -250, 0, 16))
	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(8, 8)
	dot.Position = UDim2.fromOffset(106, 80)
	dot.BackgroundColor3 = GREEN
	dot.BorderSizePixel = 0
	dot.Parent = gc
	corner(dot, UDim.new(0.5, 0))
	local hint = label(gc, "", 11, Enum.Font.GothamMedium, P4, UDim2.fromOffset(16, 112), UDim2.new(1, -150, 0, 16))
	local sp, sl, sst = pill(gc, "CHECKING…", P4, 132)
	sp.Position = UDim2.new(1, -14, 0, 28)
	local cb = makeButton(gc, "Copy ID", "copy", function() copyText(tostring(game.PlaceId)) end, 96, 30)
	cb.AnchorPoint = Vector2.new(1, 1)
	cb.Position = UDim2.new(1, -14, 1, -12)

	local function refreshGame()
		local g = Games.current
		local m = Games.metaCurrent()
		gname.Text = m.name or Games.gameName or (g and g.name) or "Loading game…"
		pidL.Text = "Place ID  ·  " .. game.PlaceId .. "     Universe  ·  " .. (game.GameId ~= 0 and tostring(game.GameId) or "--")
		playL.Text = m.playing and (Games.fmtNum(m.playing) .. " playing now") or "-- playing now"
		if g then
			sl.Text, sl.TextColor3, sst.Color = "SUPPORTED", GREEN, GREEN
			hint.Text = "Rynq has scripts for " .. g.name .. "  ·  open the Games tab"
			hint.TextColor3 = g.accent
			iconStroke.Color = g.accent
		else
			sl.Text, sl.TextColor3, sst.Color = "NOT SUPPORTED", RED, RED
			hint.Text = "No game scripts yet  ·  the Universal tab still works here"
			hint.TextColor3 = P4
		end
		setIcon(Games.iconAlts(g or { universeId = game.GameId, placeId = game.PlaceId }))
		if m.banner then
			ban.Image = m.banner
			tw(ban, 0.6, { ImageTransparency = 0.32 })
		end
	end
	Games.onUpdate(function() if gc.Parent then refreshGame() end end)
	refreshGame()

	-- stat tiles
	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.new(1, 0, 0, 78)
	grid.LayoutOrder = nextOrder(page)
	grid.Parent = page
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.new(0.25, -6, 1, 0)
	gl.CellPadding = UDim2.fromOffset(8, 0)
	gl.Parent = grid

	local function tile(icon, title)
		local f = Instance.new("Frame")
		f.BackgroundColor3 = P1
		f.BorderSizePixel = 0
		f.Parent = grid
		corner(f, UDim.new(0, 14))
		local st = stroke(f, P2, 1)
		f.MouseEnter:Connect(function() tw(st, 0.25, { Color = P3 }) end)
		f.MouseLeave:Connect(function() tw(st, 0.3, { Color = P2 }) end)
		local ic = lucide(icon, f, 14, P4, 1.7)
		ic.Position = UDim2.fromOffset(12, 12)
		label(f, title, 10, Enum.Font.GothamBold, P3, UDim2.fromOffset(32, 11), UDim2.new(1, -40, 0, 16))
		return label(f, "--", 20, Enum.Font.GothamBlack, P6, UDim2.fromOffset(12, 36), UDim2.new(1, -20, 0, 28))
	end
	local fpsL    = tile("activity", "FPS")
	local pingL   = tile("signal", "PING")
	local plrL    = tile("users", "PLAYERS")
	local uptimeL = tile("clock", "SESSION")

	local frames = 0
	track(RunService.RenderStepped:Connect(function() frames = frames + 1 end))
	task.spawn(function()
		while alive do
			task.wait(0.5)
			if not gui.Parent then break end
			fpsL.Text = tostring(math.floor(frames * 2 + 0.5))
			frames = 0
			local ok, ping = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
			pingL.Text = ok and (ping .. "ms") or "--"
			plrL.Text = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
			local s = math.floor(os.clock() - startClock)
			uptimeL.Text = string.format("%d:%02d", math.floor(s / 60), s % 60)
		end
	end)

	-- supported games
	section(page, "Supported games")
	for _, g in ipairs(Games.list) do
		local row = newCard(page, 66)
		local _, setRowIcon, rst = imageBox(row, 46, UDim2.fromOffset(12, 10), g.icon, 12)
		label(row, g.name, 14, Enum.Font.GothamBold, P6, UDim2.fromOffset(70, 12), UDim2.new(1, -200, 0, 18))
		local sub = label(row, "", 11, Enum.Font.Gotham, P4, UDim2.fromOffset(70, 34), UDim2.new(1, -200, 0, 16))
		sub.TextTruncate = Enum.TextTruncate.AtEnd

		local here, hl = pill(row, "YOU'RE HERE", GREEN, 104)
		here.Position = UDim2.new(1, -14, 0.5, 0)
		local join = makeButton(row, "Join", "play", function() Games.join(g) end, 84, 30, "primary")
		join.AnchorPoint = Vector2.new(1, 0.5)
		join.Position = UDim2.new(1, -14, 0.5, 0)

		local function upd()
			local m = Games.metaFor(g)
			local pid = g.placeId and tostring(g.placeId) or "resolving…"
			sub.Text = "Place ID  " .. pid .. "   ·   " .. (m.playing and (Games.fmtNum(m.playing) .. " playing") or "-- playing")
			local isHere = Games.current == g
			here.Visible = isHere
			join.Visible = not isHere
			rst.Color = isHere and g.accent or P3
			setRowIcon(Games.iconAlts(g))
		end
		Games.onUpdate(function() if row.Parent then upd() end end)
		upd()
	end

	section(page, "Quick toggles")
	toggleRow(page, "wallhop", "Auto Wallhop", "Hops on wall seams  ·  logic by @Lucas", "zap")
	toggleRow(page, "fullbright", "Fullbright", "Light up every corner of the map", "eye")
	toggleRow(page, "antiafk", "Anti AFK", "Never get kicked for idling", "power")

	section(page, "Server")
	buttonCard(page, {
		{ "Rejoin", "play", function() UI.toast("Rejoining…", "play") F.rejoin() end, 110 },
		{ "Server hop", "globe", function() task.spawn(F.serverHop) end, 120 },
		{ "Reset", "ban", function() local h = getHum() if h then h.Health = 0 end end, 100, "danger" },
	})
end

-- =====================================================================
-- TAB: UNIVERSAL
-- =====================================================================
local function buildUniversal(page)
	section(page, "Movement")
	toggleRow(page, "speed", "Walk speed", "Override your WalkSpeed", "activity")
	local _, s1 = sliderRow(page, "Speed value", 16, 300, F.vals.speed, 0, function(v) F.vals.speed = v end)
	UI.sliders.speed = s1
	toggleRow(page, "jump", "Jump power", "Override your jump strength", "signal")
	local _, s2 = sliderRow(page, "Jump value", 50, 300, F.vals.jump, 0, function(v) F.vals.jump = v end)
	UI.sliders.jump = s2
	toggleRow(page, "infjump", "Infinite jump", "Jump again while airborne", "zap")
	toggleRow(page, "noclip", "Noclip", "Walk straight through walls", "ban")
	toggleRow(page, "fly", "Fly", "WASD + Space / Ctrl  (or thumbstick)", "globe")
	local _, s3 = sliderRow(page, "Fly speed", 10, 300, F.vals.fly, 0, function(v) F.vals.fly = v end)
	UI.sliders.fly = s3
	toggleRow(page, "spin", "Spin", "Spin your character around", "refresh")
	sliderRow(page, "Spin speed", 1, 60, F.vals.spin, 0, function(v) F.vals.spin = v end)
	toggleRow(page, "clicktp", "Click teleport", "Hold Ctrl and click to teleport (PC)", "pin")
	toggleRow(page, "freecam", "Freecam", "Fly the camera: hold right mouse to look, WASD + E/Q, Shift = fast (PC)", "eye")
	sliderRow(page, "Freecam speed", 10, 300, F.vals.fcspeed, 0, function(v) F.vals.fcspeed = v end)

	section(page, "World")
	toggleRow(page, "fullbright", "Fullbright", "Remove shadows and darkness", "eye")
	local _, s4 = sliderRow(page, "Gravity", 0, 400, math.floor(Workspace.Gravity + 0.5), 0, function(v) Workspace.Gravity = v end)
	UI.sliders.gravity = s4
	local _, s5 = sliderRow(page, "Field of view", 30, 120, 70, 0, function(v)
		local cam = Workspace.CurrentCamera
		if cam then cam.FieldOfView = v end
	end)
	UI.sliders.fov = s5
	sliderRow(page, "Time of day", 0, 24, math.floor(Lighting.ClockTime), 0, function(v) Lighting.ClockTime = v end)
	toggleRow(page, "fpsboost", "FPS boost", "Lower quality, no shadows, particles off", "activity")

	section(page, "Players")
	toggleRow(page, "esp", "Player ESP", "Glow, name card, health and distance through walls", "users")
	toggleRow(page, "esp_tracers", "Tracers", "Lines from the bottom of the screen to players", "activity")
	sliderRow(page, "ESP max distance  (studs)", 100, 5000, ESPLib.cfg.maxDist, 0, function(v) ESPLib.cfg.maxDist = v end)
	toggleRow(page, "antiafk", "Anti AFK", "Never get kicked for idling", "power")

	section(page, "Utility")
	local bc = newCard(page, 52)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.Parent = bc
	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	rl.Padding = UDim.new(0, 8)
	rl.Parent = row
	local pd = Instance.new("UIPadding")
	pd.PaddingLeft = UDim.new(0, 14)
	pd.Parent = row
	makeButton(row, "Reset", "ban", function() local h = getHum() if h then h.Health = 0 end end, 100, 32)
	makeButton(row, "Rejoin", "play", function() UI.toast("Rejoining…", "play") F.rejoin() end, 110, 32)
	makeButton(row, "Server hop", "globe", function() task.spawn(F.serverHop) end, 120, 32)
	buttonCard(page, {
		{ "TP tool", "zap", function() F.giveTpTool() end, 110 },
		{ "Set waypoint", "pin", function() F.setWaypoint() end, 130 },
		{ "Go to waypoint", "pin", function() F.gotoWaypoint() end, 140, "primary" },
	})
end

-- =====================================================================
-- TAB: WALLHOP
-- =====================================================================
local function buildWallhop(page)
	section(page, "Auto wallhop")
	toggleRow(page, "wallhop", "Auto Wallhop", "Hops automatically when it finds a wall seam", "zap")
	toggleRow(page, "reqvert", "Vertical walls only", "Ignore floors and ceilings", "check")

	section(page, "Flick")
	sliderRow(page, "Flick angle  (degrees)", 10, 120, C().flickAngle, 0, function(v) C().flickAngle = v end)
	sliderRow(page, "Flick duration  (seconds)", 0.1, 0.6, C().flickDuration, 2, function(v) C().flickDuration = v end)
	sliderRow(page, "Hop cooldown  (seconds)", 0.1, 1, C().jumpCooldown, 2, function(v) C().jumpCooldown = v end)

	section(page, "Detection")
	sliderRow(page, "Wall check distance  (studs)", 1, 5, C().wallCheckDistance, 1, function(v) C().wallCheckDistance = v end)
	sliderRow(page, "Seam tolerance  (studs)", 0.1, 1.5, C().seamTolerance, 2, function(v) C().seamTolerance = v end)
	sliderRow(page, "Sample band  (studs)", 0.4, 2.5, C().sampleBand, 1, function(v) C().sampleBand = v end)

	local about = newCard(page, 48)
	label(about, "Wallhop logic by @Lucas  ·  values also live in getgenv().Wallhop_Config", 11, Enum.Font.Gotham, P4, UDim2.fromOffset(16, 0), UDim2.new(1, -32, 1, 0))
end

-- =====================================================================
-- TAB: GAMES
-- =====================================================================
local function gameHeader(p, g, tagline)
	local c = newCard(p, 70)
	local _, setIcon, st = imageBox(c, 46, UDim2.fromOffset(12, 12), g.icon, 12)
	label(c, g.name, 15, Enum.Font.GothamBlack, P6, UDim2.fromOffset(70, 12), UDim2.new(1, -190, 0, 20))
	local sub = label(c, tagline, 11, Enum.Font.Gotham, P4, UDim2.fromOffset(70, 36), UDim2.new(1, -190, 0, 16))
	sub.TextTruncate = Enum.TextTruncate.AtEnd
	local here, hl = pill(c, "ACTIVE HERE", GREEN, 104)
	here.Position = UDim2.new(1, -14, 0.5, 0)
	local join = makeButton(c, "Join game", "play", function() Games.join(g) end, 104, 30, "primary")
	join.AnchorPoint = Vector2.new(1, 0.5)
	join.Position = UDim2.new(1, -14, 0.5, 0)
	local function upd()
		local isHere = Games.current == g
		here.Visible = isHere
		join.Visible = not isHere
		st.Color = isHere and g.accent or P3
		local m = Games.metaFor(g)
		setIcon(Games.iconAlts(g))
	end
	Games.onUpdate(function() if c.Parent then upd() end end)
	upd()
	return c
end

local function aimSection(p, title)
	section(p, title or "Aimbot")
	toggleRow(p, "aim", "Aimbot", "Locks the camera onto the best target inside the FOV circle", "crosshair")
	segmentRow(p, "Lock mode", { "Smooth", "Hard lock" }, Aim.cfg.mode, function(o) Aim.cfg.mode = o end, 84)
	sliderRow(p, "Smoothness  (higher = slower, smoother)", 1, 100, Aim.cfg.smooth, 0, function(v) Aim.cfg.smooth = v end)
	sliderRow(p, "FOV radius  (px)", 40, 500, Aim.cfg.fov, 0, function(v) Aim.cfg.fov = v end)
	segmentRow(p, "Target part", { "Head", "Torso", "Closest" }, Aim.cfg.part, function(o) Aim.cfg.part = o end, 74)
	segmentRow(p, "Activation  (Always = mobile friendly)", { "Always", "Hold RMB" }, Aim.cfg.activation, function(o) Aim.cfg.activation = o end, 84)
	sliderRow(p, "Prediction  (lead on moving targets)", 0, 30, 0, 0, function(v) Aim.cfg.prediction = v end)
	toggleRow(p, "aim_auto", "Auto shoot", "Fires by itself when the target is on your crosshair", "zap")
	sliderRow(p, "Shoot delay  (seconds)", 0.03, 0.5, Aim.cfg.shootDelay, 2, function(v) Aim.cfg.shootDelay = v end)
	toggleRow(p, "aim_players", "Target players", "Lock onto other players", "users")
	toggleRow(p, "aim_npcs", "Target NPCs / bots", "Lock onto non-player humanoids", "user")
	toggleRow(p, "aim_wall", "Wall check", "Ignore targets behind walls", "ban")
	toggleRow(p, "aim_team", "Team check", "Ignore your teammates", "check")
	toggleRow(p, "aim_fov", "Show FOV circle", "Turns green while locked on", "eye")
end

local function espSection(p)
	section(p, "ESP")
	toggleRow(p, "esp", "Player ESP", "Glow + name card, health and distance", "eye")
	toggleRow(p, "esp_tracers", ESPLib.hasDrawing and "Tracers" or "Tracers  (needs Drawing API)", "Lines from the bottom of the screen to players", "activity")
	sliderRow(p, "ESP max distance  (studs)", 100, 5000, ESPLib.cfg.maxDist, 0, function(v) ESPLib.cfg.maxDist = v end)
	sliderRow(p, "Glow fill  (higher = more see-through)", 0, 1, ESPLib.cfg.fill, 2, function(v) ESPLib.cfg.fill = v end)
end

local GAME_PAGES = {}

-- API handed to external game scripts (Rynq_<game>.lua)
local Kit = {
	F = F, UI = UI, Games = Games, ESPLib = ESPLib, Aim = Aim, MM2 = MM2,
	section = section, toggleRow = toggleRow, sliderRow = sliderRow, segmentRow = segmentRow,
	buttonCard = buttonCard, makeButton = makeButton, newCard = newCard, label = label, lucide = lucide,
	inputRow = inputRow, gameHeader = gameHeader, aimSection = aimSection, espSection = espSection,
	tw = tw, corner = corner, stroke = stroke, makeLogo = makeLogo, loopFeature = loopFeature,
	getRoot = getRoot, getHum = getHum, equip = equip, aliveChar = aliveChar, tpTo = tpTo,
	nearestPlayer = nearestPlayer, track = track, httpGet = httpGet, copyText = copyText,
	alive = function() return alive end,
	pal = function() return { P0, P1, P2, P3, P4, P5, P6 } end,
	GREEN = GREEN, RED = RED, gui = gui, guiParent = guiParent,
}

-- Each game's full script lives in its own file and is loaded when the game page opens.
-- Fill scriptBase (a folder URL ending in "/") or scriptUrls[key], or drop Rynq_<key>.lua
-- into  workspace/RynqHub/.  Without any of them the built-in page below is used.
Games.scriptBase = ""
Games.scriptUrls = { mm2 = "", flick = "", gag = "", gag2 = "", dr = "" }
function Games.fetchScript(k)
	local name = "Rynq_" .. k .. ".lua"
	local src, from
	local u = Games.scriptUrls[k]
	if u and u ~= "" then src = httpGet(u, 300) from = "URL" end
	if not src and Games.scriptBase ~= "" then src = httpGet(Games.scriptBase .. name, 300) from = "server" end
	if not src and readfile and isfile then
		for _, path in ipairs({ "RynqHub/" .. name, name }) do
			local ok, has = pcall(isfile, path)
			if ok and has then
				local ok2, body = pcall(readfile, path)
				if ok2 and body and #body > 300 then src, from = body, "workspace file" break end
			end
		end
	end
	if not src then return nil end
	local fn, err = loadstring(src, "=" .. name)
	if not fn then warn("[Rynq Hub] " .. name .. " did not compile: " .. tostring(err)) return nil end
	local ok, builder = pcall(fn, Kit)
	if not ok or type(builder) ~= "function" then warn("[Rynq Hub] " .. name .. " failed: " .. tostring(builder)) return nil end
	return builder, from
end

GAME_PAGES.flick = function(p)
	gameHeader(p, Games.byKey.flick, "Aim assist, auto shoot, hitboxes and ESP")
	aimSection(p, "Aimbot")
	section(p, "Hitbox")
	toggleRow(p, "hitbox", "Hitbox expander", "Makes enemy hitboxes bigger (client side)", "target")
	sliderRow(p, "Hitbox size  (studs)", 2, 20, Aim.cfg.hitboxSize, 0, function(v) Aim.cfg.hitboxSize = v end)
	espSection(p)
	section(p, "Utility")
	toggleRow(p, "antiafk", "Anti AFK", "Never get kicked for idling", "power")
end

GAME_PAGES.gag = function(p)
	gameHeader(p, Games.byKey.gag, "Auto collect, auto sell, auto buy seeds")
	section(p, "Auto farm")
	toggleRow(p, "gag_collect", "Auto collect", "Harvests every ready plant in your farm", "leaf")
	sliderRow(p, "Collect delay  (seconds)", 0.2, 3, GAG.collectDelay, 1, function(v) GAG.collectDelay = v end)
	toggleRow(p, "gag_sell", "Auto sell", "Goes to Steven, sells your inventory, comes back", "coin")
	sliderRow(p, "Sell every  (seconds)", 5, 120, GAG.sellDelay, 0, function(v) GAG.sellDelay = v end)
	toggleRow(p, "gag_buy", "Auto buy seeds", "Buys the seeds listed below whenever they are in stock", "plus")
	inputRow(p, "Seeds to buy  (comma separated)", "Carrot, Strawberry, ...", GAG.seeds, function(t) GAG.seeds = t end)
	section(p, "Actions")
	buttonCard(p, {
		{ "Collect now", "leaf", function() local n = GAG.collect() UI.toast("Fired " .. n .. " harvest prompts", "check") end, 128 },
		{ "Sell now", "coin", function() UI.toast(GAG.sell() and "Sold" or "Sell remote not found", GAG.sell and "check" or "x") end, 104 },
		{ "Buy now", "plus", function() UI.toast(GAG.buy() and "Bought" or "Buy remote not found", "check") end, 104 },
	})
	section(p, "Utility")
	toggleRow(p, "esp", "Player ESP", "Glow + name card, health and distance", "eye")
	toggleRow(p, "antiafk", "Anti AFK", "Never get kicked for idling", "power")
end

GAME_PAGES.gag2 = function(p)
	gameHeader(p, Games.byKey.gag2, "Auto collect nearby harvestables")
	section(p, "Auto farm")
	toggleRow(p, "gag2_collect", "Auto collect", "Fires every harvest / collect prompt around you", "leaf")
	sliderRow(p, "Collect radius  (studs)", 10, 200, GAG2.radius, 0, function(v) GAG2.radius = v end)
	sliderRow(p, "Collect delay  (seconds)", 0.2, 3, GAG2.delay, 1, function(v) GAG2.delay = v end)
	toggleRow(p, "gag2_any", "Fire every prompt", "Ignore the prompt text (use if nothing gets collected)", "zap")
	section(p, "Actions")
	buttonCard(p, {
		{ "Collect now", "leaf", function() UI.toast("Fired " .. GAG2.collect() .. " prompts", "check") end, 128 },
	})
	section(p, "Utility")
	toggleRow(p, "esp", "Player ESP", "Glow + name card, health and distance", "eye")
	toggleRow(p, "antiafk", "Anti AFK", "Never get kicked for idling", "power")
end

GAME_PAGES.dr = function(p)
	gameHeader(p, Games.byKey.dr, "Bond farm, item collector, enemy aimbot and ESP")
	section(p, "Auto farm")
	toggleRow(p, "dr_bonds", "Auto bonds", "Flies to the nearest bond and picks it up", "coin")
	toggleRow(p, "dr_items", "Auto collect items", "Picks up every item prompt around you", "plus")
	sliderRow(p, "Collect radius  (studs)", 8, 120, DR.radius, 0, function(v) DR.radius = v end)
	aimSection(p, "Aimbot  (targets enemies)")
	section(p, "ESP")
	toggleRow(p, "dr_itemesp", "Item ESP", "Bonds, ammo, weapons and loot", "star")
	toggleRow(p, "dr_npcesp", "Enemy ESP", "Zombies, outlaws and bosses", "target")
	sliderRow(p, "ESP max distance  (studs)", 100, 5000, ESPLib.cfg.maxDist, 0, function(v) ESPLib.cfg.maxDist = v end)
	section(p, "Utility")
	toggleRow(p, "antiafk", "Anti AFK", "Never get kicked for idling", "power")
end

GAME_PAGES.mm2 = function(p)
	gameHeader(p, Games.byKey.mm2, "Role ESP, gun grab, coin farm, knife and sheriff tools")

	-- live role board (read from MM2's own player data table)
	local card = newCard(p, 74)
	local function col(i, title)
		local w = 1 / 3
		label(card, title, 10, Enum.Font.GothamBold, P3, UDim2.new(w * (i - 1), 16, 0, 12), UDim2.new(w, -20, 0, 14))
		local l = label(card, "--", 15, Enum.Font.GothamBlack, P6, UDim2.new(w * (i - 1), 16, 0, 34), UDim2.new(w, -20, 0, 24))
		l.TextTruncate = Enum.TextTruncate.AtEnd
		return l
	end
	local meL, murL, sheL = col(1, "YOU ARE"), col(2, "MURDERER"), col(3, "SHERIFF / HERO")
	task.spawn(function()
		while alive and card.Parent do
			if Games.current and Games.current.key == "mm2" then
				local me, m, s = MM2.summary()
				meL.Text, meL.TextColor3 = me, MM2.roleColor[me] or P6
				murL.Text, murL.TextColor3 = m, MM2.roleColor.Murderer
				sheL.Text, sheL.TextColor3 = s, MM2.roleColor.Sheriff
			else
				meL.Text, murL.Text, sheL.Text = "not in MM2", "--", "--"
			end
			task.wait(0.5)
		end
	end)

	section(p, "ESP")
	toggleRow(p, "mm2_esp", "Role ESP", "Murderer red · Sheriff blue · Hero gold · Innocent green", "eye")
	toggleRow(p, "mm2_gunesp", "Gun ESP", "Marks the dropped gun through walls", "star")
	toggleRow(p, "esp_tracers", ESPLib.hasDrawing and "Tracers" or "Tracers  (needs Drawing API)", "Lines from the bottom of the screen to players", "activity")
	sliderRow(p, "ESP max distance  (studs)", 100, 5000, ESPLib.cfg.maxDist, 0, function(v) ESPLib.cfg.maxDist = v end)

	section(p, "Auto farm")
	toggleRow(p, "mm2_coins", "Auto coin farm", "Flies to every coin, stops when the bag is full", "coin")
	sliderRow(p, "Farm speed  (studs / second)", 15, 80, MM2.coinSpeed, 0, function(v) MM2.coinSpeed = v end)
	toggleRow(p, "mm2_grab", "Auto grab gun", "Grabs the sheriff's gun the moment it drops", "crosshair")

	section(p, "Murderer")
	toggleRow(p, "mm2_kill", "Knife aura", "Stabs anyone who comes into range", "sword")
	sliderRow(p, "Aura range  (studs)", 4, 30, MM2.killRange, 0, function(v) MM2.killRange = v end)
	toggleRow(p, "mm2_killfull", "Stab all when bag is full", "One sweep that stabs everyone the moment your bag fills", "coin")
	toggleRow(p, "mm2_throw", "Auto throw knife", "Throws at the nearest player in range", "zap")
	sliderRow(p, "Throw range  (studs)", 20, 300, MM2.throwRange, 0, function(v) MM2.throwRange = v end)

	section(p, "Sheriff / Hero")
	toggleRow(p, "mm2_shoot", "Auto shoot murderer", "Shoots the murderer as soon as you hold the gun", "target")

	section(p, "Actions")
	buttonCard(p, {
		{ "Grab gun", "crosshair", function() UI.toast(MM2.grabGun() and "Grabbed" or "No gun on the ground", "check") end, 112 },
		{ "Shoot murderer", "target", function() UI.toast(MM2.shootMurderer() and "Shot fired" or "Need the gun + a murderer", "check") end, 142 },
		{ "Throw knife", "sword", function() UI.toast(MM2.throwKnife() and "Thrown" or "Need the knife + a target", "check") end, 118 },
	})
	buttonCard(p, {
		{ "Stab all", "sword", function() local n = MM2.stabAll() UI.toast(n < 0 and "You're not the murderer" or ("Stabbed " .. n), n < 0 and "x" or "check", n >= 0) end, 112 },
		{ "Stab sheriff", "target", function() local n = MM2.stabSheriff() UI.toast(n < 0 and "You're not the murderer" or ("Stabbed " .. n), n < 0 and "x" or "check", n >= 0) end, 128 },
	})
	section(p, "Utility")
	toggleRow(p, "antiafk", "Anti AFK", "Never get kicked for idling", "power")
end

local function buildGames(page)
	local order = { "flick", "gag", "gag2", "dr", "mm2" }
	local names = {}
	for i, k in ipairs(order) do names[i] = Games.byKey[k].short end

	local picked = false
	local holders, loaded = {}, {}
	local seg

	-- each game's script is "loaded" the first time its page opens (and right away for the game you are in)
	local function loadPage(k)
		if loaded[k] then return end
		loaded[k] = true
		local g, f = Games.byKey[k], holders[k]
		local lc = newCard(f, 78)
		local spin = lucide("refresh", lc, 20, g.accent, 2)
		spin.Position = UDim2.fromOffset(16, 16)
		task.spawn(function()
			while lc.Parent do
				spin.Rotation = (spin.Rotation + 12) % 360
				task.wait(0.02)
			end
		end)
		label(lc, "Loading " .. g.name .. " script", 14, Enum.Font.GothamBlack, P6, UDim2.fromOffset(48, 12), UDim2.new(1, -64, 0, 20))
		local sub = label(lc, "Reading game data", 11, Enum.Font.Gotham, P4, UDim2.fromOffset(48, 32), UDim2.new(1, -64, 0, 14))
		local tr = Instance.new("Frame")
		tr.Position = UDim2.fromOffset(16, 58)
		tr.Size = UDim2.new(1, -32, 0, 6)
		tr.BackgroundColor3 = P0
		tr.BorderSizePixel = 0
		tr.Parent = lc
		corner(tr, UDim.new(0.5, 0))
		local fl = Instance.new("Frame")
		fl.Size = UDim2.fromScale(0, 1)
		fl.BackgroundColor3 = g.accent
		fl.BorderSizePixel = 0
		fl.Parent = tr
		corner(fl, UDim.new(0.5, 0))
		task.spawn(function()
			tw(fl, 0.35, { Size = UDim2.fromScale(0.45, 1) }, Enum.EasingStyle.Quad)
			task.wait(0.35)
			sub.Text = "Looking for Rynq_" .. k .. ".lua"
			local builder, from
			local fetched = false
			task.spawn(function() builder, from = Games.fetchScript(k) fetched = true end)
			local t0 = os.clock()
			while not fetched and os.clock() - t0 < 12 do task.wait(0.05) end
			tw(fl, 0.4, { Size = UDim2.fromScale(0.85, 1) }, Enum.EasingStyle.Quad)
			sub.Text = builder and ("Loaded game script (" .. from .. ")") or "Using built-in script"
			task.wait(0.4)
			local ok, err
			if builder then ok, err = pcall(builder, f, Kit) end
			if not ok then
				if builder then warn("[Rynq Hub] external " .. k .. " page failed, using built-in: " .. tostring(err)) end
				for _, c in ipairs(f:GetChildren()) do if c ~= lc then c:Destroy() end end
				ok, err = pcall(GAME_PAGES[k], f)
			end
			sub.Text = ok and "Ready" or "Failed"
			tw(fl, 0.25, { Size = UDim2.fromScale(1, 1) })
			task.wait(0.3)
			lc:Destroy()
			if not ok then
				warn("[Rynq Hub] game page '" .. k .. "' failed: " .. tostring(err))
				local el = label(f, "This game page failed to load:\n" .. tostring(err), 12, Enum.Font.Code, RED, nil, UDim2.new(1, 0, 0, 60), Enum.TextXAlignment.Left)
				el.TextWrapped = true
				el.LayoutOrder = 99
			end
		end)
	end

	local function show(key)
		for k, f in pairs(holders) do f.Visible = (k == key) end
		loadPage(key)
	end

	local startKey = (Games.current and Games.current.key) or "mm2"
	local _, segObj = segmentRow(page, nil, names, Games.byKey[startKey].short, function(_, i)
		picked = true
		show(order[i])
	end, 86)
	seg = segObj

	local container = Instance.new("Frame")
	container.BackgroundTransparency = 1
	container.AutomaticSize = Enum.AutomaticSize.Y
	container.Size = UDim2.new(1, 0, 0, 0)
	container.LayoutOrder = nextOrder(page)
	container.Parent = page
	local cl = Instance.new("UIListLayout")
	cl.SortOrder = Enum.SortOrder.LayoutOrder
	cl.Parent = container

	for i, k in ipairs(order) do
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.AutomaticSize = Enum.AutomaticSize.Y
		f.Size = UDim2.new(1, 0, 0, 0)
		f.Visible = false
		f.LayoutOrder = i
		f.Parent = container
		local l = Instance.new("UIListLayout")
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Padding = UDim.new(0, 8)
		l.Parent = f
		holders[k] = f
	end
	show(startKey)

	Games.onUpdate(function()
		if picked or not Games.current or not container.Parent then return end
		seg.set(Games.current.short)
		show(Games.current.key)
	end)
end

-- =====================================================================
-- RYNQ COMMANDS: original command bar (press ;  or use the Tools tab)
-- =====================================================================
local Cmd = { list = {} }
do
	local function findPlayer(q)
		q = (q or ""):lower()
		if q == "" then return nil end
		if q == "me" then return player end
		local best
		for _, p in ipairs(Players:GetPlayers()) do
			local n, d = p.Name:lower(), p.DisplayName:lower()
			if n == q or d == q then return p end
			if not best and (n:sub(1, #q) == q or d:sub(1, #q) == q) then best = p end
		end
		return best
	end
	local function add(name, desc, fn, aliases)
		Cmd.list[#Cmd.list + 1] = { name = name, desc = desc, fn = fn }
		for _, a in ipairs(aliases or {}) do Cmd.list[#Cmd.list + 1] = { name = a, desc = desc, fn = fn, alias = true } end
	end
	local function flag(key, on) return function() F.set(key, on) end end
	local viewing

	add("fly", "Fly with WASD, Space and Ctrl", function(a) if tonumber(a[1]) then F.vals.fly = tonumber(a[1]) end F.set("fly", true) end)
	add("unfly", "Stop flying", flag("fly", false))
	add("noclip", "Walk through walls", flag("noclip", true))
	add("clip", "Turn noclip off", flag("noclip", false))
	add("speed", "speed [number]  set walk speed", function(a) F.vals.speed = tonumber(a[1]) or 50 F.set("speed", true) end, { "ws" })
	add("unspeed", "Back to normal speed", flag("speed", false), { "unws" })
	add("jump", "jump [number]  set jump power", function(a) F.vals.jump = tonumber(a[1]) or 100 F.set("jump", true) end, { "jp" })
	add("unjump", "Back to normal jump", flag("jump", false), { "unjp" })
	add("infjump", "Jump again in mid air", flag("infjump", true))
	add("uninfjump", "Turn infinite jump off", flag("infjump", false))
	add("fullbright", "Remove darkness and fog", flag("fullbright", true), { "fb" })
	add("unfullbright", "Restore lighting", flag("fullbright", false), { "unfb" })
	add("antiafk", "Never get kicked for idling", flag("antiafk", true))
	add("fov", "fov [number]  camera field of view", function(a)
		local cam = Workspace.CurrentCamera
		if cam then cam.FieldOfView = math.clamp(tonumber(a[1]) or 70, 1, 120) end
	end)
	add("gravity", "gravity [number]  world gravity", function(a) Workspace.Gravity = tonumber(a[1]) or 196.2 end)
	add("goto", "goto [player]  teleport to a player", function(a)
		local t = findPlayer(a[1])
		local r, tr = getRoot(), t and t.Character and t.Character:FindFirstChild("HumanoidRootPart")
		if r and tr then r.CFrame = tr.CFrame * CFrame.new(0, 0, 3) else error("player not found") end
	end, { "to", "tp" })
	add("view", "view [player]  spectate a player", function(a)
		local t = findPlayer(a[1])
		local h = t and t.Character and t.Character:FindFirstChildOfClass("Humanoid")
		if not h then error("player not found") end
		Workspace.CurrentCamera.CameraSubject = h
		viewing = true
	end, { "spectate" })
	add("unview", "Stop spectating", function()
		local h = getHum()
		if h then Workspace.CurrentCamera.CameraSubject = h end
		viewing = nil
	end, { "unspectate" })
	add("sit", "Sit down", function() local h = getHum() if h then h.Sit = true end end)
	add("reset", "Reset your character", function() local h = getHum() if h then h.Health = 0 end end, { "re" })
	add("rejoin", "Rejoin this server", function() F.rejoin() end, { "rj" })
	add("serverhop", "Join a different server", function() F.serverHop() end, { "hop" })
	add("copyid", "Copy this game's Place ID", function() copyText(tostring(game.PlaceId)) end)
	add("copypos", "Copy your position", function()
		local r = getRoot()
		if r then local p = r.Position copyText(string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)) end
	end)
	add("clicktp", "Ctrl+click teleport", flag("clicktp", true))
	add("unclicktp", "Turn click teleport off", flag("clicktp", false))
	add("spin", "spin [speed]  spin around", function(a) F.vals.spin = tonumber(a[1]) or 12 F.set("spin", true) end)
	add("unspin", "Stop spinning", flag("spin", false))
	add("freecam", "Detach the camera", flag("freecam", true), { "fc" })
	add("unfreecam", "Return the camera", flag("freecam", false), { "unfc" })
	add("fpsboost", "Lower graphics for more FPS", flag("fpsboost", true), { "boost" })
	add("unfpsboost", "Restore graphics", flag("fpsboost", false))
	add("setpos", "Save a waypoint here", function() F.setWaypoint() end, { "waypoint" })
	add("tppos", "Teleport to your waypoint", function() F.gotoWaypoint() end)
	add("tptool", "Get a click-teleport tool", function() F.giveTpTool() end)
	add("cmds", "Show every command", function() Cmd.showAll = true end, { "commands", "help" })
	add("unload", "Remove Rynq Hub", function() if UI.unload then task.spawn(UI.unload) end end)

	-- UI
	local bar = Instance.new("CanvasGroup")
	bar.Name = "RynqCommands"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -70)
	bar.Size = UDim2.fromOffset(440, 50)
	bar.BackgroundColor3 = P1
	bar.BorderSizePixel = 0
	bar.GroupTransparency = 1
	bar.Visible = false
	bar.ZIndex = 20
	corner(bar, UDim.new(0, 16))
	premiumStroke(bar, 1.5, 6)
	bar.Parent = gui
	local bscale = Instance.new("UIScale")
	bscale.Scale = 0.9
	bscale.Parent = bar
	makeLogo(bar, 26, UDim2.fromOffset(12, 12))
	local box = Instance.new("TextBox")
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromOffset(48, 0)
	box.Size = UDim2.new(1, -60, 1, 0)
	box.Font = Enum.Font.GothamMedium
	box.TextSize = 14
	box.TextColor3 = P6
	box.PlaceholderColor3 = P4
	box.PlaceholderText = "Type a command…   (;cmds for the list)"
	box.Text = ""
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ClearTextOnFocus = false
	box.ZIndex = 21
	box.Parent = bar

	local sugg = Instance.new("Frame")
	sugg.AnchorPoint = Vector2.new(0.5, 1)
	sugg.Position = UDim2.new(0.5, 0, 1, -126)
	sugg.Size = UDim2.fromOffset(440, 0)
	sugg.BackgroundColor3 = P1
	sugg.BorderSizePixel = 0
	sugg.ClipsDescendants = true
	sugg.Visible = false
	sugg.ZIndex = 20
	corner(sugg, UDim.new(0, 14))
	stroke(sugg, P3, 1)
	sugg.Parent = gui
	local sl = Instance.new("UIListLayout")
	sl.Padding = UDim.new(0, 2)
	sl.Parent = sugg
	local sp = Instance.new("UIPadding")
	sp.PaddingTop, sp.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	sp.PaddingLeft, sp.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	sp.Parent = sugg

	local function refresh()
		for _, c in ipairs(sugg:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
		local q = box.Text:gsub("^;", ""):match("^(%S*)") or ""
		q = q:lower()
		local shown = 0
		local limit = Cmd.showAll and 9 or 6
		for _, c in ipairs(Cmd.list) do
			if not c.alias and (Cmd.showAll or q == "" or c.name:find(q, 1, true) == 1) and shown < limit then
				shown = shown + 1
				local l = Instance.new("TextLabel")
				l.BackgroundTransparency = 1
				l.Size = UDim2.new(1, 0, 0, 20)
				l.Font = Enum.Font.GothamMedium
				l.TextSize = 12
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.TextColor3 = P5
				l.RichText = true
				l.Text = string.format('<font color="#%s"><b>;%s</b></font>   %s', P6:ToHex(), c.name, c.desc)
				l.ZIndex = 21
				l.LayoutOrder = shown
				l.Parent = sugg
			end
		end
		sugg.Visible = shown > 0 and bar.Visible
		tw(sugg, 0.2, { Size = UDim2.fromOffset(440, shown > 0 and (shown * 22 + 12) or 0) }, Enum.EasingStyle.Quint)
	end
	box:GetPropertyChangedSignal("Text"):Connect(function() Cmd.showAll = false refresh() end)

	function Cmd.set(open)
		Cmd.open = open
		if open then
			bar.Visible = true
			tw(bar, 0.3, { GroupTransparency = 0 }, Enum.EasingStyle.Quad)
			tw(bscale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			task.defer(function()
				RunService.RenderStepped:Wait()
				box.Text = ""
				box:CaptureFocus()
				refresh()
			end)
		else
			box:ReleaseFocus()
			tw(bar, 0.2, { GroupTransparency = 1 }, Enum.EasingStyle.Quad)
			tw(bscale, 0.25, { Scale = 0.9 }, Enum.EasingStyle.Quad)
			tw(sugg, 0.15, { Size = UDim2.fromOffset(440, 0) })
			task.delay(0.22, function() if not Cmd.open then bar.Visible = false sugg.Visible = false end end)
		end
	end
	function Cmd.toggle() Cmd.set(not Cmd.open) end

	function Cmd.run(text)
		text = (text or ""):gsub("^%s*;?%s*", "")
		local parts = {}
		for w in text:gmatch("%S+") do parts[#parts + 1] = w end
		local name = table.remove(parts, 1)
		if not name then return end
		name = name:lower()
		for _, c in ipairs(Cmd.list) do
			if c.name == name then
				local ok, err = pcall(c.fn, parts)
				if ok then
					if not Cmd.showAll then UI.toast(";" .. name, "check") end
				else
					UI.toast(tostring(err):gsub("^.-:%d+:%s*", ""), "x", false)
				end
				return
			end
		end
		UI.toast("Unknown command ;" .. name, "x", false)
	end

	box.FocusLost:Connect(function(enter)
		if enter then
			local t = box.Text
			Cmd.run(t)
			if Cmd.showAll then
				box.Text = ""
				box:CaptureFocus()
				refresh()
				return
			end
			Cmd.set(false)
		elseif Cmd.open then
			Cmd.set(false)
		end
	end)

	track(UserInputService.InputBegan:Connect(function(input, gp)
		if gp or not alive then return end
		if input.KeyCode == Enum.KeyCode.Semicolon then Cmd.set(true) end
	end))
	table.insert(Games.cleanups, function() pcall(function() bar:Destroy() sugg:Destroy() end) end)
end

-- =====================================================================
-- TAB: TOOLS  (Infinite Yield / Dex++ / SimpleSpy, loaded live and rebranded to Rynq)
-- =====================================================================
local Tools = {}
do
	local function lit(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

	-- Infinite Yield: dark Rynq theme + Rynq name, patched in memory before it runs
	local function patchIY(src)
		local function rep(a, b) src = src:gsub(lit(a), b) end
		local function pat(p, b) src = src:gsub(p, b) end
		pat("Color3%.fromRGB%(%s*36%s*,%s*36%s*,%s*37%s*%)", "Color3.fromRGB(13, 13, 15)")
		pat("Color3%.fromRGB%(%s*46%s*,%s*46%s*,%s*47%s*%)", "Color3.fromRGB(22, 22, 25)")
		pat("Color3%.fromRGB%(%s*78%s*,%s*78%s*,%s*79%s*%)", "Color3.fromRGB(46, 46, 52)")
		rep("Infinite Yield FE v", "Rynq Admin v")
		rep("Infinite Yield", "Rynq Admin")
		rep("Edge // Zwolf // Moon // Toon // Peyton // ATP", "Rynq // developed by Lucas // IY by Edge, Zwolf, Moon, Toon, Peyton, ATP")
		return src
	end

	local DEFS = {
		{
			key = "cmds", title = "Rynq Commands", icon = "zap",
			desc = "Original Rynq command bar · fly, noclip, speed, goto, view, hop and more. Press ; anywhere",
			run = function(setStatus) Cmd.toggle() setStatus("Open  ·  press ; to toggle", GREEN) end,
		},
		{
			key = "admin", title = "Rynq Admin", icon = "terminal",
			desc = "Infinite Yield · 400+ commands, re-themed dark and rebranded",
			urls = { "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source" },
			patch = patchIY, flag = "IY_LOADED",
		},
		{
			key = "explorer", title = "Rynq Explorer", icon = "folder",
			desc = "Dex++ by Chillz · instance explorer and property editor",
			urls = { "https://github.com/AZYsGithub/DexPlusPlus/releases/latest/download/out.lua", "https://raw.githubusercontent.com/infyiff/backup/main/dex.lua", "https://raw.githubusercontent.com/Babyhamsta/RBLX_Scripts/main/Universal/BypassedDarkDexV3.lua" },
			tag = "Rynq Explorer",
			rules = { { "Dex%s*%+%+", "Rynq Explorer" }, { "^Dex$", "Rynq Explorer" }, { "Dex Explorer", "Rynq Explorer" } },
		},
		{
			key = "spy", title = "Rynq Spy", icon = "eye",
			desc = "SimpleSpy V3 · remote spy, call logger and script generator",
			urls = { "https://raw.githubusercontent.com/infyiff/backup/main/SimpleSpyV3/main.lua" },
			tag = "Rynq Spy", flag = "SimpleSpyExecuted",
			rules = { { "SimpleSpy%s*[Vv]?%s*3?", "Rynq Spy" } },
		},
	}

	local function guiRoots()
		local r = {}
		pcall(function() if gethui then r[#r + 1] = gethui() end end)
		pcall(function() r[#r + 1] = game:GetService("CoreGui") end)
		pcall(function() r[#r + 1] = player:FindFirstChildOfClass("PlayerGui") end)
		return r
	end
	local function snapshot()
		local s = {}
		for _, root in ipairs(guiRoots()) do
			for _, c in ipairs(root:GetChildren()) do s[c] = true end
		end
		return s
	end

	local function rebrand(inst, def)
		if not (inst:IsA("TextLabel") or inst:IsA("TextButton")) then return end
		local t = inst.Text
		local n = t
		for _, r in ipairs(def.rules or {}) do n = n:gsub(r[1], r[2]) end
		if def.tag and n:find(def.tag, 1, true) and not n:find("Lucas", 1, true) and #n < 30 then
			n = n .. "  ·  developed by Lucas"
		end
		if n ~= t then pcall(function() inst.Text = n end) end
	end

	local function watch(def, before)
		if not def.rules then return end
		task.spawn(function()
			local conns, seen = {}, {}
			local t0 = os.clock()
			while alive and os.clock() - t0 < 25 do
				for _, root in ipairs(guiRoots()) do
					for _, c in ipairs(root:GetChildren()) do
						if not before[c] and not seen[c] and c.Name ~= gui.Name and c.Name ~= "RynqESP" then
							seen[c] = true
							for _, d in ipairs(c:GetDescendants()) do rebrand(d, def) end
							conns[#conns + 1] = c.DescendantAdded:Connect(function(d)
								task.defer(rebrand, d, def)
							end)
						end
					end
				end
				task.wait(0.4)
			end
			task.wait(8)
			for _, c in ipairs(conns) do c:Disconnect() end
		end)
	end

	-- stand-ins for executor functions some tools expect (only filled when missing)
	function Tools.shims()
		local g = genv
		if not g.cloneref then g.cloneref = function(x) return x end end
		if not g.protectgui and not g.protect_gui then g.protectgui = function() end end
		if not g.getnilinstances then g.getnilinstances = function() return {} end end
		if not g.getloadedmodules then g.getloadedmodules = function() return {} end end
		if not g.getscripts then g.getscripts = function() return {} end end
		if not g.getconnections then g.getconnections = function() return {} end end
		if not g.decompile then g.decompile = function() return "-- decompiler not supported by your executor" end end
		if not g.getcallingscript then g.getcallingscript = function() return nil end end
	end

	function Tools.launch(def, setStatus)
		if def.run then def.run(setStatus) return end
		if def.flag and genv[def.flag] then
			UI.toast(def.title .. " is already open", "check")
			setStatus("Already running", GREEN)
			return
		end
		Tools.shims()
		local lastErr = "download failed"
		for i, u in ipairs(def.urls) do
			setStatus(i == 1 and "Downloading…" or ("Trying source " .. i .. " of " .. #def.urls .. "…"), P4)
			local src = httpGet(u, 500)
			if not src then
				lastErr = "download failed"
			else
				local fn, err
				if def.patch then
					local ok, patched = pcall(def.patch, src)
					if ok and patched then fn, err = loadstring(patched) end
				end
				if not fn then fn, err = loadstring(src) end
				if not fn then
					lastErr = "compile: " .. tostring(err)
				else
					local before = snapshot()
					watch(def, before)
					local done, ok2, e2 = false, true, nil
					task.spawn(function()
						ok2, e2 = pcall(fn)
						done = true
					end)
					local t0 = os.clock()
					while not done and os.clock() - t0 < 3 do task.wait(0.1) end
					if done and not ok2 then
						lastErr = tostring(e2)
						warn("[Rynq] " .. def.title .. " source " .. i .. ": " .. lastErr)
					else
						setStatus("Running", GREEN)
						UI.toast(def.title .. " launched", "play")
						return
					end
				end
			end
		end
		local short = tostring(lastErr):gsub("^.-:%d+:%s*", "")
		if #short > 48 then short = short:sub(1, 48) .. "…" end
		UI.toast(def.title .. " failed to start", "x", false)
		setStatus("Failed: " .. short, RED)
		warn("[Rynq] " .. def.title .. ": all sources failed. Last error: " .. tostring(lastErr))
	end

	function Tools.build(page)
		section(page, "Launch")
		for _, def in ipairs(DEFS) do
			local card = newCard(page, 92)
			iconBubble(card, def.icon, 27)
			label(card, def.title, 15, Enum.Font.GothamBlack, P6, UDim2.fromOffset(64, 14), UDim2.new(1, -200, 0, 20))
			local d = label(card, def.desc, 11, Enum.Font.Gotham, P4, UDim2.fromOffset(64, 36), UDim2.new(1, -200, 0, 30))
			d.TextWrapped = true
			d.TextYAlignment = Enum.TextYAlignment.Top
			local status = label(card, "Ready", 10, Enum.Font.GothamBold, P3, UDim2.fromOffset(64, 70), UDim2.new(1, -200, 0, 14))
			local function setStatus(t, col)
				status.Text = t
				status.TextColor3 = col or P4
			end
			local b = makeButton(card, "Launch", "play", function() task.spawn(Tools.launch, def, setStatus) end, 96, 34, "primary")
			b.AnchorPoint = Vector2.new(1, 0.5)
			b.Position = UDim2.new(1, -16, 0.5, 0)
		end

		section(page, "Notes")
		local n = newCard(page, 96)
		local t = label(n, "Everything loads straight from its source each time you press Launch and is re-themed and renamed in memory. Nothing is saved to disk.\n\nCredits: Infinite Yield by Edge, Zwolf, Moon, Toon, Peyton, ATP  ·  Dex++ by Chillz  ·  SimpleSpy by exxtremestuffs. Rynq Commands is original Rynq code.", 11, Enum.Font.Gotham, P4, UDim2.fromOffset(16, 10), UDim2.new(1, -32, 1, -20))
		t.TextWrapped = true
		t.TextYAlignment = Enum.TextYAlignment.Top
	end
end
local function buildTools(page) Tools.build(page) end

-- =====================================================================
-- TAB: SETTINGS
-- =====================================================================
local function buildSettings(page)
	section(page, "Interface")
	local kc = newCard(page, 56)
	iconBubble(kc, "eye", 9)
	label(kc, "Toggle menu", 14, Enum.Font.GothamBold, P6, UDim2.fromOffset(64, 11), UDim2.new(1, -170, 0, 18))
	label(kc, "Hide or show the hub at any time", 11, Enum.Font.Gotham, P4, UDim2.fromOffset(64, 31), UDim2.new(1, -170, 0, 14))
	local chip = Instance.new("Frame")
	chip.AnchorPoint = Vector2.new(1, 0.5)
	chip.Position = UDim2.new(1, -14, 0.5, 0)
	chip.Size = UDim2.fromOffset(92, 26)
	chip.BackgroundColor3 = P0
	chip.BorderSizePixel = 0
	chip.Parent = kc
	corner(chip, UDim.new(0, 8))
	stroke(chip, P3, 1)
	label(chip, "RightShift", 11, Enum.Font.Code, P6, nil, nil, Enum.TextXAlignment.Center)

	sliderRow(page, "Interface scale", 0.7, 1.3, 1, 2, function(v)
		UI.userScale = v
		if UI.applyScale then UI.applyScale() end
	end)

	section(page, "Hub")
	local uc = newCard(page, 60)
	iconBubble(uc, "power", 11)
	label(uc, "Unload Rynq Hub", 14, Enum.Font.GothamBold, P6, UDim2.fromOffset(64, 12), UDim2.new(1, -190, 0, 18))
	label(uc, "Turns every feature off and removes the UI", 11, Enum.Font.Gotham, P4, UDim2.fromOffset(64, 32), UDim2.new(1, -190, 0, 14))
	local ub = makeButton(uc, "Unload", "x", function() if UI.unload then UI.unload() end end, 100, 34, "danger")
	ub.AnchorPoint = Vector2.new(1, 0.5)
	ub.Position = UDim2.new(1, -14, 0.5, 0)

	section(page, "About")
	local ab = newCard(page, 96)
	makeLogo(ab, 52, UDim2.fromOffset(14, 22))
	label(ab, "Rynq Hub  ·  v2.1", 15, Enum.Font.GothamBlack, P6, UDim2.fromOffset(80, 14), UDim2.new(1, -94, 0, 20))
	label(ab, "Developed by Lucas the Founder  ·  RYNQ TEAM", 11, Enum.Font.GothamMedium, P5, UDim2.fromOffset(80, 38), UDim2.new(1, -94, 0, 16))
	label(ab, "Wallhop logic by @Lucas  ·  Graphite Premium UI", 11, Enum.Font.Gotham, P4, UDim2.fromOffset(80, 56), UDim2.new(1, -94, 0, 16))
end

-- =====================================================================
-- TAB: INFO
-- =====================================================================
local function infoRow(page, title, getFn, copyable)
	local card = newCard(page, 54)
	label(card, string.upper(title), 9, Enum.Font.GothamBold, P3, UDim2.fromOffset(16, 8), UDim2.new(1, -110, 0, 12))
	local v = label(card, "--", 14, Enum.Font.GothamBold, P6, UDim2.fromOffset(16, 24), UDim2.new(1, -110, 0, 20))
	v.TextTruncate = Enum.TextTruncate.AtEnd
	if copyable then
		local b = makeButton(card, "Copy", "copy", function() copyText(tostring(getFn())) end, 76, 28)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, -12, 0.5, 0)
	end
	local function upd() v.Text = tostring(getFn()) end
	upd()
	task.spawn(function()
		while alive and card.Parent do
			task.wait(1)
			pcall(upd)
		end
	end)
	return card
end

local function buildInfo(page)
	section(page, "Player")
	local pc = newCard(page, 112)
	local av = Instance.new("ImageLabel")
	av.Size = UDim2.fromOffset(84, 84)
	av.Position = UDim2.fromOffset(16, 14)
	av.BackgroundColor3 = P2
	av.BorderSizePixel = 0
	av.Image = "rbxthumb://type=AvatarBust&id=" .. player.UserId .. "&w=150&h=150"
	av.Parent = pc
	corner(av, UDim.new(0, 22))
	stroke(av, P5, 2)
	label(pc, player.DisplayName, 20, Enum.Font.GothamBlack, P6, UDim2.fromOffset(116, 16), UDim2.new(1, -240, 0, 26))
	label(pc, "@" .. player.Name, 13, Enum.Font.GothamMedium, P4, UDim2.fromOffset(116, 44), UDim2.new(1, -240, 0, 18))
	label(pc, "User ID  " .. player.UserId .. "   ·   Account age  " .. player.AccountAge .. " days", 11, Enum.Font.Gotham, P4, UDim2.fromOffset(116, 68), UDim2.new(1, -130, 0, 16))
	if Games.isOwner then
		local op = Instance.new("Frame")
		op.AnchorPoint = Vector2.new(1, 0)
		op.Position = UDim2.new(1, -14, 0, 16)
		op.Size = UDim2.fromOffset(88, 26)
		op.BackgroundColor3 = Color3.new(1, 1, 1)
		op.BorderSizePixel = 0
		op.Parent = pc
		corner(op, UDim.new(0.5, 0))
		stroke(op, Color3.fromRGB(255, 205, 60), 1.2)
		local og = Instance.new("UIGradient")
		og.Color = ColorSequence.new(Color3.fromRGB(10, 10, 10), Color3.fromRGB(255, 196, 40))
		og.Parent = op
		local ol = label(op, "OWNER", 11, Enum.Font.GothamBlack, Color3.new(1, 1, 1), nil, nil, Enum.TextXAlignment.Center)
		ol.TextStrokeTransparency = 0.4
	end
	local cb = makeButton(pc, "Copy username", "copy", function() copyText(player.Name) end, 136, 28)
	cb.Position = UDim2.fromOffset(116, 80)

	section(page, "Current game")
	infoRow(page, "Game", function() return Games.displayName() end, false)
	infoRow(page, "Place ID", function() return game.PlaceId end, true)
	infoRow(page, "Universe ID", function() return game.GameId end, true)
	infoRow(page, "Job ID", function() return game.JobId ~= "" and game.JobId or "(studio / private)" end, true)
	infoRow(page, "Players online", function()
		local m = Games.metaCurrent()
		return (m.playing and (Games.fmtNum(m.playing) .. " in the game  ·  ") or "") .. #Players:GetPlayers() .. "/" .. Players.MaxPlayers .. " in this server"
	end, false)
	infoRow(page, "Rynq support", function()
		return Games.current and ("Supported  ·  " .. Games.current.name) or "Not supported (Universal tab works)"
	end, false)

	section(page, "Session")
	infoRow(page, "Executor", function()
		local ok, n, v = pcall(function() return identifyexecutor() end)
		return ok and (tostring(n) .. (v and ("  " .. tostring(v)) or "")) or "unknown"
	end, false)
	infoRow(page, "Ping", function()
		local ok, ping = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
		return ok and (ping .. " ms") or "--"
	end, false)
	infoRow(page, "Hub", function() return "Rynq Hub v2.1  ·  theme " .. currentTheme end, false)
end

-- =====================================================================
-- TAB: CUSTOMIZATION
-- =====================================================================
local function buildCustomization(page)
	section(page, "Theme")
	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.new(1, 0, 0, math.ceil(#THEMES / 2) * 78)
	grid.LayoutOrder = nextOrder(page)
	grid.Parent = page
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.new(0.5, -4, 0, 70)
	gl.CellPadding = UDim2.fromOffset(8, 8)
	gl.Parent = grid

	-- preview colours are nudged by 1 blue step so the live recolour never touches them
	local function pv(hex)
		local c = Color3.fromHex(hex)
		local r, g, b = math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)
		return Color3.fromRGB(r, g, b < 255 and b + 1 or 254)
	end

	local checks = {}
	for _, t in ipairs(THEMES) do
		local card = Instance.new("TextButton")
		card.AutoButtonColor = false
		card.Text = ""
		card.BackgroundColor3 = pv(t.p[1])
		card.BorderSizePixel = 0
		card.Parent = grid
		corner(card, UDim.new(0, 14))
		local st = stroke(card, pv(t.p[3]), 1.5)
		for i = 2, 7 do
			local sw = Instance.new("Frame")
			sw.Position = UDim2.fromOffset(14 + (i - 2) * 22, 14)
			sw.Size = UDim2.fromOffset(18, 18)
			sw.BackgroundColor3 = pv(t.p[i])
			sw.BorderSizePixel = 0
			sw.Parent = card
			corner(sw, UDim.new(0.5, 0))
		end
		label(card, t.name, 14, Enum.Font.GothamBlack, pv(t.p[7]), UDim2.fromOffset(14, 40), UDim2.new(1, -60, 0, 20))
		local tick = Instance.new("Frame")
		tick.AnchorPoint = Vector2.new(1, 1)
		tick.Position = UDim2.new(1, -12, 1, -12)
		tick.Size = UDim2.fromOffset(22, 22)
		tick.BackgroundColor3 = pv(t.p[7])
		tick.BorderSizePixel = 0
		tick.Parent = card
		corner(tick, UDim.new(0.5, 0))
		local ic = lucide("check", tick, 12, pv(t.p[1]), 2.4)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.fromScale(0.5, 0.5)
		checks[t.name] = { tick = tick, st = st, col = pv(t.p[7]), dim = pv(t.p[3]) }
		card.MouseEnter:Connect(function() tw(st, 0.2, { Color = pv(t.p[5]) }) end)
		card.MouseLeave:Connect(function()
			tw(st, 0.25, { Color = currentTheme == t.name and checks[t.name].col or checks[t.name].dim })
		end)
		card.MouseButton1Click:Connect(function()
			task.spawn(UI.applyTheme, t.name)
			UI.toast(t.name .. " theme applied", "check")
			for n, c in pairs(checks) do
				local on = n == t.name
				tw(c.tick, 0.3, { BackgroundTransparency = on and 0 or 1, Size = UDim2.fromOffset(on and 22 or 4, on and 22 or 4) }, Enum.EasingStyle.Back)
				tw(c.st, 0.3, { Color = on and c.col or c.dim })
			end
		end)
	end
	for n, c in pairs(checks) do
		local on = n == currentTheme
		c.tick.BackgroundTransparency = on and 0 or 1
		c.tick.Size = UDim2.fromOffset(on and 22 or 4, on and 22 or 4)
		c.st.Color = on and c.col or c.dim
	end

	section(page, "Background")
	toggleRow(page, "cust_anim", "Animated gradient", "Slowly moving gradient behind the hub and the loader", "star")
	toggleRow(page, "cust_island", "Dynamic Island", "Live FPS and ping pill at the top. Notifications expand out of it", "activity")
	toggleRow(page, "cust_joins", "Join and leave alerts", "Show players joining and leaving in the Island", "users")
	sliderRow(page, "Gradient speed", 0.2, 4, UI.bgSpeed, 1, function(v) UI.bgSpeed = v end)

	section(page, "Window")
	sliderRow(page, "Window opacity", 0.55, 1, 1, 2, function(v)
		if UI.main and not UI.minimized and not UI.hidden then UI.main.GroupTransparency = 1 - v end
	end)
end

-- =====================================================================
-- TAB: PLAYERS
-- =====================================================================
local function buildPlayers(page)
	section(page, "In this server")
	local rows = {}
	local function addRow(p)
		if rows[p] then return end
		local c = newCard(page, 56)
		rows[p] = c
		local av = Instance.new("ImageLabel")
		av.Position = UDim2.fromOffset(10, 8)
		av.Size = UDim2.fromOffset(40, 40)
		av.BackgroundColor3 = P2
		av.BorderSizePixel = 0
		av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150"
		av.Parent = c
		corner(av, UDim.new(0.5, 0))
		local n = label(c, p.DisplayName, 13, Enum.Font.GothamBold, P6, UDim2.fromOffset(60, 9), UDim2.new(1, -250, 0, 18))
		n.TextTruncate = Enum.TextTruncate.AtEnd
		local u = label(c, "@" .. p.Name, 11, Enum.Font.Gotham, P4, UDim2.fromOffset(60, 29), UDim2.new(1, -250, 0, 16))
		u.TextTruncate = Enum.TextTruncate.AtEnd
		if p == player then
			local pl = pill(c, "YOU", P5, 60)
			pl.Position = UDim2.new(1, -14, 0.5, 0)
		else
			local v = makeButton(c, "View", "eye", function()
				local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if h then Workspace.CurrentCamera.CameraSubject = h UI.toast("Viewing " .. p.DisplayName, "eye")
				else UI.toast("Player has no character", "x", false) end
			end, 84, 30)
			v.AnchorPoint = Vector2.new(1, 0.5)
			v.Position = UDim2.new(1, -14, 0.5, 0)
			local g = makeButton(c, "Goto", "pin", function()
				local r, tr = getRoot(), p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r and tr then r.CFrame = tr.CFrame * CFrame.new(0, 0, 3) UI.toast("Teleported to " .. p.DisplayName, "pin")
				else UI.toast("Can't reach that player", "x", false) end
			end, 84, 30, "primary")
			g.AnchorPoint = Vector2.new(1, 0.5)
			g.Position = UDim2.new(1, -106, 0.5, 0)
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do addRow(p) end
	track(Players.PlayerAdded:Connect(function(p) if page.Parent then addRow(p) end end))
	track(Players.PlayerRemoving:Connect(function(p)
		if rows[p] then rows[p]:Destroy() rows[p] = nil end
	end))
	makeButton(newCard(page, 52), "Stop viewing", "x", function()
		local h = getHum()
		if h then Workspace.CurrentCamera.CameraSubject = h end
	end, 130, 32).Position = UDim2.fromOffset(14, 10)
end


local TABS = {
	{ name = "Home",      icon = "home",    scroll = true, build = buildHome },
	{ name = "Games",     icon = "gamepad", scroll = true, build = buildGames },
	{ name = "Info",      icon = "user",    scroll = true, build = buildInfo },
	{ name = "Players",   icon = "users",   scroll = true, build = buildPlayers },
	{ name = "Universal", icon = "globe",   scroll = true, build = buildUniversal },
	{ name = "Wallhop",   icon = "zap",     scroll = true, build = buildWallhop },
	{ name = "Tools",     icon = "terminal",scroll = true, build = buildTools },
	{ name = "Customize", icon = "star",    scroll = true, build = buildCustomization },
	{ name = "Settings",  icon = "sliders", scroll = true, build = buildSettings },
}

-- =====================================================================
-- WINDOW
-- =====================================================================
local WIN_W, WIN_H = 720, 480

local function destroyAll()
	alive = false
	pcall(F.cleanup)
	for _, c in ipairs(Cleanup) do pcall(function() c:Disconnect() end) end
	if humanoid then pcall(function() humanoid.AutoRotate = true end) end
	pcall(function() blur:Destroy() end)
	pcall(function() gui:Destroy() end)
	genv.RynqHubUnload = nil
end
genv.RynqHubUnload = destroyAll

local function buildMain()
	local W, H, HEAD, SIDE, MINW = WIN_W, WIN_H, 60, 172, 310
	local TAB_H, TAB_GAP, TAB_Y0 = 34, 3, 12

	local main = Instance.new("CanvasGroup")
	main.Name = "Main"
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.Position = UDim2.fromScale(0.5, 0.5)
	main.Size = UDim2.fromOffset(W, H)
	main.BackgroundColor3 = P0
	main.BorderSizePixel = 0
	main.GroupTransparency = 1
	main.Active = true -- sinks input: dragging never rotates the camera
	corner(main, UDim.new(0, 22))
	local oStroke = premiumStroke(main, 1.5, 6)
	main.Parent = gui

	local scale = Instance.new("UIScale")
	scale.Scale = 0.6
	scale.Parent = main
	UI.scaleObj = scale
	UI.main = main

	local function targetScale()
		local cam = Workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local base = math.min(1, (vp.X - 30) / W, (vp.Y - 30) / H)
		return math.max(base, 0.4) * UI.userScale
	end
	function UI.applyScale()
		if UI.opened and not UI.hidden then tw(scale, 0.25, { Scale = targetScale() }) end
	end
	local cam0 = Workspace.CurrentCamera
	if cam0 then track(cam0:GetPropertyChangedSignal("ViewportSize"):Connect(UI.applyScale)) end

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.BorderSizePixel = 0
	bg.ZIndex = 0
	bg.Parent = main
	local bgg = Instance.new("UIGradient")
	bgg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, P1), ColorSequenceKeypoint.new(0.5, P0), ColorSequenceKeypoint.new(1, P1) })
	bgg.Rotation = 90
	bgg.Parent = bg
	UI.addSpin(bgg, 14, 90)

	-- ---------------- header ----------------
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, HEAD)
	header.BackgroundTransparency = 1
	header.Active = true
	header.Parent = main

	local logoHolder = makeLogo(header, 38, UDim2.fromOffset(18, 11))
	local logoScale = Instance.new("UIScale")
	logoScale.Scale = 0
	logoScale.Parent = logoHolder
	logoHolder.Rotation = -120

	local titleL = label(header, "Rynq", 18, Enum.Font.GothamBlack, P6, UDim2.fromOffset(68, 24), UDim2.fromOffset(60, 20))
	titleL.TextTransparency = 1
	local subL = label(header, "Home", 12, Enum.Font.GothamMedium, P4, UDim2.fromOffset(68, 40), UDim2.fromOffset(140, 16))
	subL.TextTransparency = 1

	local chip = Instance.new("CanvasGroup")
	chip.BackgroundTransparency = 1
	chip.Position = UDim2.fromOffset(122, 14)
	chip.Size = UDim2.fromOffset(38, 16)
	chip.GroupTransparency = 1
	chip.Parent = header
	corner(chip, UDim.new(0.5, 0))
	stroke(chip, P3, 1)
	label(chip, "HUB", 8, Enum.Font.GothamBold, P5, nil, nil, Enum.TextXAlignment.Center)

	local icons = {}
	local function ctl(key, iconName, x)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(30, 30)
		b.Position = UDim2.new(1, x, 0, 15)
		b.BackgroundColor3 = P1
		b.AutoButtonColor = false
		b.Text = ""
		b.Parent = header
		corner(b, UDim.new(0.5, 0))
		stroke(b, P2, 1)
		local ic = lucide(iconName, b, 14, P5, 1.6)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.fromScale(0.5, 0.5)
		icons[key] = ic
		return b
	end
	local minBtn   = ctl("min", "minus", -(18 + 30 + 8 + 30))
	local closeBtn = ctl("close", "x", -(18 + 30))

	-- Online status (top of the hub)
	local online = Instance.new("Frame")
	online.AnchorPoint = Vector2.new(1, 0)
	online.Position = UDim2.new(1, -(18 + 30 + 8 + 30 + 12), 0, 18)
	online.Size = UDim2.fromOffset(86, 24)
	online.BackgroundColor3 = P1
	online.BorderSizePixel = 0
	online.Parent = header
	corner(online, UDim.new(0.5, 0))
	stroke(online, GREEN, 1, 0.55)
	local odot = Instance.new("Frame")
	odot.AnchorPoint = Vector2.new(0.5, 0.5)
	odot.Position = UDim2.fromOffset(15, 12)
	odot.Size = UDim2.fromOffset(8, 8)
	odot.BackgroundColor3 = GREEN
	odot.BorderSizePixel = 0
	odot.Parent = online
	corner(odot, UDim.new(0.5, 0))
	local oring = Instance.new("Frame")
	oring.AnchorPoint = Vector2.new(0.5, 0.5)
	oring.Position = UDim2.fromOffset(15, 12)
	oring.Size = UDim2.fromOffset(8, 8)
	oring.BackgroundTransparency = 1
	oring.Parent = online
	corner(oring, UDim.new(0.5, 0))
	local ostroke = stroke(oring, GREEN, 1.5, 1)
	label(online, "Online", 11, Enum.Font.GothamBold, GREEN, UDim2.fromOffset(28, 0), UDim2.new(1, -32, 1, 0))
	task.spawn(function()
		while alive and online.Parent do
			oring.Size = UDim2.fromOffset(8, 8)
			ostroke.Transparency = 0.2
			tw(oring, 1.2, { Size = UDim2.fromOffset(24, 24) }, Enum.EasingStyle.Quad)
			tw(ostroke, 1.2, { Transparency = 1 }, Enum.EasingStyle.Quad)
			task.wait(1.6)
		end
	end)

	local function hover(btn, key, bgOn, icOn, spin)
		btn.MouseEnter:Connect(function()
			tw(btn, 0.2, { BackgroundColor3 = bgOn })
			tintIcon(icons[key], icOn)
			if spin then tw(icons[key], 0.4, { Rotation = 90 }, Enum.EasingStyle.Back) end
		end)
		btn.MouseLeave:Connect(function()
			tw(btn, 0.25, { BackgroundColor3 = P1 })
			tintIcon(icons[key], P5)
			if spin then tw(icons[key], 0.4, { Rotation = 0 }, Enum.EasingStyle.Back) end
		end)
		btn.MouseButton1Down:Connect(function() tw(icons[key], 0.1, { Size = UDim2.fromOffset(11, 11) }) end)
		btn.MouseButton1Up:Connect(function() tw(icons[key], 0.3, { Size = UDim2.fromOffset(14, 14) }, Enum.EasingStyle.Back) end)
	end
	hover(minBtn, "min", P2, P6, false)
	hover(closeBtn, "close", RED, P6, true)

	local div = Instance.new("Frame")
	div.Position = UDim2.fromOffset(18, HEAD)
	div.Size = UDim2.new(1, -36, 0, 1)
	div.BackgroundColor3 = P2
	div.BackgroundTransparency = 0.5
	div.BorderSizePixel = 0
	div.Parent = main

	-- ---------------- body ----------------
	local body = Instance.new("CanvasGroup")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(0, HEAD + 1)
	body.Size = UDim2.new(1, 0, 1, -(HEAD + 1))
	body.GroupTransparency = 1
	body.Parent = main

	local side = Instance.new("Frame")
	side.BackgroundTransparency = 1
	side.Size = UDim2.new(0, SIDE, 1, 0)
	side.Parent = body
	local sdiv = Instance.new("Frame")
	sdiv.AnchorPoint = Vector2.new(1, 0)
	sdiv.Position = UDim2.new(1, 0, 0, 10)
	sdiv.Size = UDim2.new(0, 1, 1, -20)
	sdiv.BackgroundColor3 = P2
	sdiv.BackgroundTransparency = 0.5
	sdiv.BorderSizePixel = 0
	sdiv.Parent = side

	local indicator = Instance.new("Frame")
	indicator.Position = UDim2.fromOffset(10, TAB_Y0)
	indicator.Size = UDim2.new(1, -20, 0, TAB_H)
	indicator.BackgroundColor3 = P2
	indicator.BorderSizePixel = 0
	indicator.Parent = side
	corner(indicator, UDim.new(0, 12))
	stroke(indicator, P3, 1, 0.5)
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0, 0.5)
	bar.Position = UDim2.new(0, 0, 0.5, 0)
	bar.Size = UDim2.fromOffset(3, 18)
	bar.BackgroundColor3 = P6
	bar.BorderSizePixel = 0
	bar.Parent = indicator
	corner(bar, UDim.new(0.5, 0))

	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromOffset(SIDE, 0)
	content.Size = UDim2.new(1, -SIDE, 1, 0)
	content.ClipsDescendants = true
	content.Parent = body

	-- ---------------- tabs & pages ----------------
	local pages, tabBtns = {}, {}
	local current, switching = 1, false

	local function tabY(i) return TAB_Y0 + (i - 1) * (TAB_H + TAB_GAP) end

	local function paint(i, instant)
		for k, b in ipairs(tabBtns) do
			local on = k == i
			tintIcon(b.icon, on and P6 or P4, instant and 0 or 0.25)
			tw(b.label, instant and 0 or 0.25, { TextColor3 = on and P6 or P4 })
		end
	end

	local function goTab(i)
		if i == current or switching then return end
		switching = true
		local old, new = pages[current], pages[i]
		tw(indicator, 0.5, { Position = UDim2.fromOffset(10, tabY(i)) }, Enum.EasingStyle.Back)
		paint(i)
		-- subtitle swap
		tw(subL, 0.12, { TextTransparency = 1 })
		task.delay(0.12, function()
			subL.Text = TABS[i].name
			tw(subL, 0.25, { TextTransparency = 0 })
		end)
		current = i
		tw(old, 0.16, { GroupTransparency = 1, Position = UDim2.fromOffset(0, -10) }, Enum.EasingStyle.Quad)
		task.wait(0.16)
		old.Visible = false
		new.Position = UDim2.fromOffset(0, 18)
		new.GroupTransparency = 1
		new.Visible = true
		tw(new, 0.5, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
		switching = false
	end

	for i, tab in ipairs(TABS) do
		-- page
		local pg = Instance.new("CanvasGroup")
		pg.BackgroundTransparency = 1
		pg.Size = UDim2.fromScale(1, 1)
		pg.Visible = (i == 1)
		pg.Parent = content
		local pad = Instance.new("Frame")
		pad.BackgroundTransparency = 1
		pad.Position = UDim2.fromOffset(14, 14)
		pad.Size = UDim2.new(1, -28, 1, -28)
		pad.Parent = pg
		local target = pad
		if tab.scroll then target = makeScroller(pad, 8) end
		local ok, err = pcall(tab.build, target)
		if not ok then
			warn("[Rynq Hub] tab '" .. tab.name .. "' failed: " .. tostring(err))
			label(pad, "This tab failed to load:\n" .. tostring(err), 12, Enum.Font.Code, RED, nil, nil, Enum.TextXAlignment.Left).TextWrapped = true
		end
		pages[i] = pg

		-- button
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(-40, tabY(i))
		b.Size = UDim2.new(1, -20, 0, TAB_H)
		b.BackgroundTransparency = 1
		b.Text = ""
		b.AutoButtonColor = false
		b.Parent = side
		local ic = lucide(tab.icon, b, 18, i == 1 and P6 or P4, 1.8)
		ic.Position = UDim2.fromOffset(16, 8)
		local lb = label(b, tab.name, 13, Enum.Font.GothamBold, i == 1 and P6 or P4, UDim2.fromOffset(44, 0), UDim2.new(1, -50, 1, 0))
		tabBtns[i] = { btn = b, icon = ic, label = lb }
		b.MouseEnter:Connect(function()
			if current ~= i then tw(lb, 0.15, { TextColor3 = P5 }) tintIcon(ic, P5, 0.15) tw(ic, 0.3, { Position = UDim2.fromOffset(20, 8) }, Enum.EasingStyle.Back) end
		end)
		b.MouseLeave:Connect(function()
			tw(ic, 0.3, { Position = UDim2.fromOffset(16, 8) }, Enum.EasingStyle.Back)
			if current ~= i then tw(lb, 0.2, { TextColor3 = P4 }) tintIcon(ic, P4, 0.2) end
		end)
		b.MouseButton1Click:Connect(function() goTab(i) end)
	end
	indicator.Position = UDim2.fromOffset(10, tabY(1))

	-- user card
	local uc = Instance.new("Frame")
	uc.Position = UDim2.new(0, 10, 1, -58)
	uc.Size = UDim2.new(1, -20, 0, 48)
	uc.BackgroundColor3 = P1
	uc.BorderSizePixel = 0
	uc.Parent = side
	corner(uc, UDim.new(0, 14))
	stroke(uc, P2, 1)
	local av = Instance.new("ImageLabel")
	av.Position = UDim2.fromOffset(8, 8)
	av.Size = UDim2.fromOffset(32, 32)
	av.BackgroundColor3 = P2
	av.BorderSizePixel = 0
	av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
	av.Parent = uc
	corner(av, UDim.new(0.5, 0))
	local un = label(uc, player.DisplayName, 12, Enum.Font.GothamBold, P6, UDim2.fromOffset(48, 8), UDim2.new(1, -54, 0, 16))
	un.TextTruncate = Enum.TextTruncate.AtEnd
	local ut = label(uc, "@" .. player.Name, 10, Enum.Font.Gotham, P4, UDim2.fromOffset(48, 24), UDim2.new(1, -54, 0, 14))
	ut.TextTruncate = Enum.TextTruncate.AtEnd

	-- ---------------- dragging (header only) ----------------
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local start, startPos = input.Position, main.Position
			activeDrag = function(i)
				local d = i.Position - start
				tw(main, 0.1, { Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y) }, Enum.EasingStyle.Sine)
			end
		end
	end)

	-- ---------------- minimize: collapses into a floating logo orb ----------------
	local minimized, busy = false, false
	local orb
	local function makeOrb(pos)
		local o = Instance.new("Frame")
		o.Name = "RynqOrb"
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		o.Position = pos
		o.Size = UDim2.fromOffset(58, 58)
		o.BackgroundColor3 = P1
		o.BorderSizePixel = 0
		o.Active = true
		o.ZIndex = 5
		corner(o, UDim.new(1, 0))
		premiumStroke(o, 2, 5)
		local os_ = Instance.new("UIScale")
		os_.Scale = 0
		os_.Parent = o
		local lg = makeLogo(o, 34, UDim2.new(0.5, -17, 0.5, -17))
		lg.ZIndex = 6
		o.Parent = gui
		tw(os_, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
		task.spawn(function()
			while o.Parent and alive do
				local r = Instance.new("Frame")
				r.AnchorPoint = Vector2.new(0.5, 0.5)
				r.Position = UDim2.fromScale(0.5, 0.5)
				r.Size = UDim2.fromOffset(58, 58)
				r.BackgroundTransparency = 1
				r.Parent = o
				corner(r, UDim.new(1, 0))
				local rs = stroke(r, P6, 1.5, 0.4)
				tw(r, 1.4, { Size = UDim2.fromOffset(96, 96) }, Enum.EasingStyle.Quad)
				tw(rs, 1.4, { Transparency = 1 }, Enum.EasingStyle.Quad)
				task.delay(1.5, function() r:Destroy() end)
				task.wait(1.8)
			end
		end)
		local moved, start, startPos = 0, nil, nil
		o.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				moved, start, startPos = 0, input.Position, o.Position
				activeDrag = function(i)
					local d = i.Position - start
					moved = math.max(moved, d.Magnitude)
					if moved >= 6 then
						o.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
					end
				end
			end
		end)
		o.InputEnded:Connect(function(input)
			if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and start then
				start = nil
				if moved < 6 and orb == o then task.spawn(function() UI.restore() end) end
			end
		end)
		return o
	end

	function UI.collapse()
		if busy or minimized or UI.closing then return end
		busy = true
		local keep = { title = titleL.TextTransparency, sub = subL.TextTransparency, chip = chip.GroupTransparency, onl = online.BackgroundTransparency, div = div.BackgroundTransparency }
		UI.minKeep = keep
		tw(body, 0.2, { GroupTransparency = 1 })
		tw(div, 0.2, { BackgroundTransparency = 1 })
		tw(titleL, 0.2, { TextTransparency = 1 })
		tw(subL, 0.2, { TextTransparency = 1 })
		tw(chip, 0.2, { GroupTransparency = 1 })
		tw(online, 0.2, { BackgroundTransparency = 1 })
		tw(logoScale, 0.35, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.22)
		local w = main.Size.X.Offset
		tw(main, 0.4, { Size = UDim2.fromOffset(w, 4) }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut).Completed:Wait()
		tw(main, 0.35, { Size = UDim2.fromOffset(12, 12) }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut).Completed:Wait()
		minimized = true
		orb = makeOrb(main.Position)
		orb.Visible = not UI.hidden
		tw(main, 0.2, { GroupTransparency = 1 })
		task.wait(0.2)
		main.Visible = false
		busy = false
	end

	function UI.restore()
		if busy or not minimized then return end
		busy = true
		local keep = UI.minKeep or {}
		local o = orb
		if o then main.Position = o.Position end
		main.Size = UDim2.fromOffset(12, 12)
		main.GroupTransparency = 0
		main.Visible = true
		if o then
			local sc = o:FindFirstChildOfClass("UIScale")
			if sc then tw(sc, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In) end
			task.delay(0.32, function() o:Destroy() end)
		end
		orb = nil
		minimized = false
		tw(main, 0.4, { Size = UDim2.fromOffset(W, 6) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out).Completed:Wait()
		tw(main, 0.5, { Size = UDim2.fromOffset(W, H) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		tw(logoScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		task.wait(0.3)
		tw(div, 0.3, { BackgroundTransparency = keep.div or 0.5 })
		tw(titleL, 0.3, { TextTransparency = keep.title or 0 })
		tw(subL, 0.3, { TextTransparency = keep.sub or 0 })
		tw(chip, 0.3, { GroupTransparency = keep.chip or 0 })
		tw(online, 0.3, { BackgroundTransparency = keep.onl or 0 })
		tw(body, 0.5, { GroupTransparency = 0 })
		task.wait(0.5)
		busy = false
	end
	minBtn.MouseButton1Click:Connect(function() task.spawn(UI.collapse) end)

	-- ---------------- hide / show (RightShift) ----------------
	UI.hidden = false
	track(UserInputService.InputBegan:Connect(function(input, gp)
		if gp or not alive then return end
		if input.KeyCode == Enum.KeyCode.RightShift then
			UI.hidden = not UI.hidden
			if minimized then
				if orb then orb.Visible = not UI.hidden end
				return
			end
			if UI.hidden then
				tw(scale, 0.35, { Scale = targetScale() * 0.85 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
				tw(main, 0.3, { GroupTransparency = 1 }, Enum.EasingStyle.Quad).Completed:Connect(function()
					if UI.hidden then main.Visible = false end
				end)
			else
				main.Visible = true
				tw(scale, 0.6, { Scale = targetScale() }, Enum.EasingStyle.Back)
				tw(main, 0.35, { GroupTransparency = 0 }, Enum.EasingStyle.Quad)
			end
		end
	end))

	-- ---------------- close / unload ----------------
	local closing = false
	function UI.unload()
		if closing then return end
		closing = true
		UI.closing = true
		if minimized and orb then
			main.Position = orb.Position
			main.Size = UDim2.fromOffset(12, 12)
			main.GroupTransparency = 0
			main.Visible = true
			orb:Destroy()
			orb = nil
		end
		local w = main.Size.X.Offset
		-- 1. content fades, logo shrinks away
		tw(body, 0.2, { GroupTransparency = 1 })
		tw(div, 0.2, { BackgroundTransparency = 1 })
		tw(titleL, 0.2, { TextTransparency = 1 })
		tw(subL, 0.2, { TextTransparency = 1 })
		tw(chip, 0.2, { GroupTransparency = 1 })
		tw(online, 0.2, { BackgroundTransparency = 1 })
		tw(logoScale, 0.4, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tw(logoHolder, 0.4, { Rotation = 200 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		tw(oStroke, 0.3, { Thickness = 3 })
		task.wait(0.22)
		-- 2. window squashes to a line, then to a dot
		tw(main, 0.45, { Size = UDim2.fromOffset(w, 4) }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut).Completed:Wait()
		tw(main, 0.4, { Size = UDim2.fromOffset(12, 12) }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut).Completed:Wait()
		-- 3. the dot bursts into rings and vanishes
		local function ring(delay0, size)
			task.delay(delay0, function()
				local r = Instance.new("Frame")
				r.AnchorPoint = Vector2.new(0.5, 0.5)
				r.Position = main.Position
				r.Size = UDim2.fromOffset(12, 12)
				r.BackgroundTransparency = 1
				r.Parent = gui
				corner(r, UDim.new(1, 0))
				local st = stroke(r, P6, 2, 0.1)
				tw(r, 0.75, { Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Quint)
				tw(st, 0.75, { Transparency = 1 }, Enum.EasingStyle.Quad)
			end)
		end
		ring(0, 280)
		ring(0.12, 190)
		tw(main, 0.3, { GroupTransparency = 1, Size = UDim2.fromOffset(26, 26) }, Enum.EasingStyle.Back)
		tw(blur, 0.4, { Size = 0 })
		task.wait(0.9)
		destroyAll()
	end
	closeBtn.MouseButton1Click:Connect(function() task.spawn(UI.unload) end)

	-- ============ open animation (choreographed) ============
	local shine = Instance.new("Frame")
	shine.Size = UDim2.fromScale(1, 1)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BorderSizePixel = 0
	shine.ZIndex = 50
	shine.Parent = main
	local shg = Instance.new("UIGradient")
	shg.Rotation = 25
	shg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.5, 0.88),
		NumberSequenceKeypoint.new(0.58, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	shg.Offset = Vector2.new(-1, 0)
	shg.Parent = shine

	UI.opened = true
	tw(main, 0.5, { GroupTransparency = 0 }, Enum.EasingStyle.Quad)
	tw(scale, 1.0, { Scale = targetScale() }, Enum.EasingStyle.Back)
	tw(oStroke, 0.45, { Thickness = 3 }).Completed:Connect(function() tw(oStroke, 0.8, { Thickness = 1.5 }) end)
	task.delay(0.3, function()
		tw(shg, 1.2, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut).Completed:Connect(function() shine:Destroy() end)
	end)
	task.delay(0.15, function()
		tw(logoScale, 0.8, { Scale = 1 }, Enum.EasingStyle.Back)
		tw(logoHolder, 0.9, { Rotation = 0 }, Enum.EasingStyle.Back)
	end)
	task.delay(0.3, function() tw(titleL, 0.6, { TextTransparency = 0, Position = UDim2.fromOffset(68, 14) }) end)
	task.delay(0.4, function() tw(subL, 0.6, { TextTransparency = 0 }, Enum.EasingStyle.Quad) end)
	task.delay(0.5, function() tw(chip, 0.6, { GroupTransparency = 0 }, Enum.EasingStyle.Quad) end)
	task.delay(0.35, function() tw(body, 0.7, { GroupTransparency = 0 }, Enum.EasingStyle.Quad) end)
	for i, t in ipairs(tabBtns) do
		task.delay(0.45 + i * 0.06, function()
			tw(t.btn, 0.6, { Position = UDim2.fromOffset(10, tabY(i)) }, Enum.EasingStyle.Back)
		end)
	end
	pages[1].Position = UDim2.fromOffset(0, 24)
	task.delay(0.6, function() tw(pages[1], 0.7, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint) end)
end

-- =====================================================================
-- SPLASH: loading bar -> "Rynq" -> "Hub" -> game name -> hub opens
-- =====================================================================
task.spawn(function()
	local ACC = Games.accent()

	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = P0
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.Parent = gui

	local splash = Instance.new("CanvasGroup")
	splash.AnchorPoint = Vector2.new(0.5, 0.5)
	splash.Position = UDim2.fromScale(0.5, 0.5)
	splash.Size = UDim2.fromOffset(380, 220)
	splash.BackgroundColor3 = P0
	splash.BorderSizePixel = 0
	splash.GroupTransparency = 1
	corner(splash, UDim.new(0, 26))
	premiumStroke(splash, 1.5, 5)
	splash.Parent = gui

	local sbg = Instance.new("Frame")
	sbg.Size = UDim2.fromScale(1, 1)
	sbg.BackgroundColor3 = Color3.new(1, 1, 1)
	sbg.BorderSizePixel = 0
	sbg.ZIndex = 0
	sbg.Parent = splash
	local sbgg = Instance.new("UIGradient")
	sbgg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, P1), ColorSequenceKeypoint.new(0.5, P0), ColorSequenceKeypoint.new(1, ACC) })
	sbgg.Rotation = 90
	sbgg.Parent = sbg
	do
		local base = 90
		task.spawn(function()
			while sbg.Parent and alive do
				base = (base + 1.4) % 360
				sbgg.Rotation = base
				RunService.RenderStepped:Wait()
			end
		end)
		for i = 1, 3 do
			local orbF = Instance.new("Frame")
			orbF.AnchorPoint = Vector2.new(0.5, 0.5)
			orbF.Size = UDim2.fromOffset(70 + i * 22, 70 + i * 22)
			orbF.Position = UDim2.fromScale(0.15 + i * 0.3, 0.2 + (i % 2) * 0.6)
			orbF.BackgroundColor3 = ACC
			orbF.BackgroundTransparency = 0.88
			orbF.BorderSizePixel = 0
			orbF.ZIndex = 0
			orbF.Parent = splash
			corner(orbF, UDim.new(1, 0))
			TweenService:Create(orbF, TweenInfo.new(2.2 + i * 0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
				Position = UDim2.fromScale(0.85 - i * 0.28, 0.75 - (i % 2) * 0.55),
				BackgroundTransparency = 0.94,
			}):Play()
		end
	end

	local sscale = Instance.new("UIScale")
	sscale.Scale = 0.7
	sscale.Parent = splash

	local splashAlive = true
	local logo = makeLogo(splash, 64, UDim2.new(0.5, -32, 0, 28))
	local lscale = Instance.new("UIScale")
	lscale.Scale = 0
	lscale.Parent = logo

	local function pulseLoop(delay0)
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.new(0.5, 0, 0, 60)
		r.Size = UDim2.fromOffset(64, 64)
		r.BackgroundTransparency = 1
		r.Parent = splash
		corner(r, UDim.new(0.3, 0))
		local s = stroke(r, ACC, 1.5, 1)
		task.spawn(function()
			task.wait(delay0)
			while splashAlive and alive do
				r.Size = UDim2.fromOffset(64, 64)
				s.Transparency = 0.3
				tw(r, 1.4, { Size = UDim2.fromOffset(120, 120) }, Enum.EasingStyle.Quad)
				tw(s, 1.4, { Transparency = 1 }, Enum.EasingStyle.Quad)
				task.wait(1.4)
			end
			r:Destroy()
		end)
	end
	pulseLoop(0.2)
	pulseLoop(0.9)

	local loader = Instance.new("CanvasGroup")
	loader.Size = UDim2.fromScale(1, 1)
	loader.BackgroundTransparency = 1
	loader.Parent = splash

	local BAR_X, BAR_W = 70, 240
	local trackF = Instance.new("Frame")
	trackF.Position = UDim2.fromOffset(BAR_X, 134)
	trackF.Size = UDim2.fromOffset(BAR_W, 6)
	trackF.BackgroundColor3 = P1
	trackF.BorderSizePixel = 0
	trackF.Parent = loader
	corner(trackF, UDim.new(0.5, 0))
	stroke(trackF, P2, 1, 0.4)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = P6
	fill.BorderSizePixel = 0
	fill.ClipsDescendants = true
	fill.Parent = trackF
	corner(fill, UDim.new(0.5, 0))
	local fg = Instance.new("UIGradient")
	fg.Color = ColorSequence.new(P3, ACC)
	fg.Parent = fill

	local shimmer = Instance.new("Frame")
	shimmer.Size = UDim2.fromScale(1, 1)
	shimmer.BackgroundColor3 = Color3.new(1, 1, 1)
	shimmer.BorderSizePixel = 0
	shimmer.Parent = fill
	local sg = Instance.new("UIGradient")
	sg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	sg.Offset = Vector2.new(-1, 0)
	sg.Parent = shimmer
	TweenService:Create(sg, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Offset = Vector2.new(1, 0) }):Play()

	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Size = UDim2.fromOffset(22, 22)
	glow.Position = UDim2.new(0, 0, 0.5, 0)
	glow.BackgroundColor3 = ACC
	glow.BackgroundTransparency = 0.8
	glow.BorderSizePixel = 0
	glow.Parent = trackF
	corner(glow, UDim.new(0.5, 0))
	local tip = Instance.new("Frame")
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	tip.Size = UDim2.fromOffset(9, 9)
	tip.Position = UDim2.new(0, 0, 0.5, 0)
	tip.BackgroundColor3 = P6
	tip.BorderSizePixel = 0
	tip.Parent = trackF
	corner(tip, UDim.new(0.5, 0))

	local stageL = label(loader, "", 12, Enum.Font.GothamMedium, P4, UDim2.fromOffset(BAR_X, 152), UDim2.fromOffset(170, 16))
	local pct = label(loader, "0%", 12, Enum.Font.GothamBold, P6, UDim2.fromOffset(BAR_X + BAR_W - 70, 152), UDim2.fromOffset(70, 16), Enum.TextXAlignment.Right)
	stageL.TextTransparency = 1

	-- one-line words, shrunk to fit (game names can be long); utf8 safe
	local function makeWordFit(par, text, size, y, maxW)
		local font = Enum.Font.GothamBlack
		local full = TextService:GetTextSize(text, size, font, Vector2.new(2000, 200)).X
		if full > maxW then size = math.max(14, math.floor(size * maxW / full)) end
		local h = size + 10
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0.5, 0)
		holder.Position = UDim2.new(0.5, 0, 0, y + (44 - size) / 2)
		holder.Parent = par
		local letters, x = {}, 0
		for _, cp in utf8.codes(text) do
			local ch = utf8.char(cp)
			local w = TextService:GetTextSize(ch, size, font, Vector2.new(1000, 1000)).X
			if ch == " " then w = size * 0.32 end
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Text = ch
			l.Font = font
			l.TextSize = size
			l.TextColor3 = P6
			l.TextTransparency = 1
			l.Size = UDim2.fromOffset(w, h)
			l.Position = UDim2.fromOffset(x, 20)
			l.Parent = holder
			letters[#letters + 1] = { label = l, x = x }
			x = x + w
		end
		holder.Size = UDim2.fromOffset(x, h)
		return letters
	end

	local rynq  = makeWordFit(splash, "Rynq", 44, 118, 330)
	local hubW  = makeWordFit(splash, "Hub", 44, 118, 330)

	local uline = Instance.new("Frame")
	uline.AnchorPoint = Vector2.new(0.5, 0)
	uline.Position = UDim2.new(0.5, 0, 0, 184)
	uline.Size = UDim2.fromOffset(0, 2)
	uline.BackgroundColor3 = P3
	uline.BorderSizePixel = 0
	uline.Parent = splash
	corner(uline, UDim.new(0.5, 0))

	-- intro
	tw(overlay, 0.7, { BackgroundTransparency = 0.3 }, Enum.EasingStyle.Quad)
	tw(blur, 1, { Size = 20 }, Enum.EasingStyle.Quad)
	tw(splash, 0.5, { GroupTransparency = 0 }, Enum.EasingStyle.Quad)
	tw(sscale, 0.9, { Scale = 1 }, Enum.EasingStyle.Back)
	task.wait(0.3)
	tw(lscale, 0.8, { Scale = 1 }, Enum.EasingStyle.Back)
	tw(logo, 0.9, { Rotation = 360 }, Enum.EasingStyle.Quint)
	task.wait(0.7)

	local stages = {
		{ 0.15, "Initializing",      0.5  },
		{ 0.40, "Loading modules",   0.7  },
		{ 0.65, "Building tabs",     0.7  },
		{ 0.88, "Syncing game data", 0.75 },
		{ 1.00, "Ready",             0.45 },
	}
	for _, st in ipairs(stages) do
		if not alive then return end
		tw(stageL, 0.12, { TextTransparency = 1, Position = UDim2.fromOffset(BAR_X, 158) }, Enum.EasingStyle.Quad).Completed:Wait()
		stageL.Text = st[2]
		stageL.Position = UDim2.fromOffset(BAR_X, 146)
		tw(stageL, 0.25, { TextTransparency = 0, Position = UDim2.fromOffset(BAR_X, 152) }, Enum.EasingStyle.Quad)
		local t = tw(fill, st[3], { Size = UDim2.fromScale(st[1], 1) }, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
		local done = false
		t.Completed:Connect(function() done = true end)
		while not done do
			local a = fill.Size.X.Scale
			pct.Text = math.floor(a * 100 + 0.5) .. "%"
			tip.Position = UDim2.new(a, 0, 0.5, 0)
			glow.Position = tip.Position
			RunService.RenderStepped:Wait()
		end
		pct.Text = math.floor(st[1] * 100 + 0.5) .. "%"
		tip.Position = UDim2.new(st[1], 0, 0.5, 0)
		glow.Position = tip.Position
		task.wait(0.12)
	end
	task.wait(0.15)
	tw(glow, 0.4, { BackgroundTransparency = 1 })
	tw(tip, 0.4, { BackgroundTransparency = 1 })
	tw(loader, 0.45, { GroupTransparency = 1 }, Enum.EasingStyle.Quad)
	task.wait(0.5)

	-- "Rynq" in / out
	local d = wordIn(rynq)
	tw(uline, 0.9, { Size = UDim2.fromOffset(130, 2), BackgroundColor3 = ACC }, Enum.EasingStyle.Quint)
	task.wait(d + 0.6)
	d = wordOut(rynq)
	task.wait(d + 0.1)

	-- "Hub" in / out
	d = wordIn(hubW)
	task.wait(d + 0.5)
	d = wordOut(hubW)
	task.wait(d + 0.1)

	-- game name in / out (built late so the real name from the API is ready)
	local gw = makeWordFit(splash, Games.displayName(), 44, 118, 330)
	d = wordIn(gw)
	tw(uline, 0.6, { Size = UDim2.fromOffset(200, 2), BackgroundColor3 = Games.accent() }, Enum.EasingStyle.Quint)
	task.wait(d + 0.8)
	d = wordOut(gw)
	tw(uline, 0.5, { Size = UDim2.fromOffset(0, 2) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	task.wait(d + 0.1)

	-- the hub opens
	splashAlive = false
	tw(splash, 0.5, { GroupTransparency = 1 }, Enum.EasingStyle.Quad)
	tw(sscale, 0.6, { Scale = 1.2 }, Enum.EasingStyle.Quad)
	task.wait(0.2)
	if not alive then return end
	buildMain()
	tw(overlay, 0.9, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	tw(blur, 0.9, { Size = 0 }, Enum.EasingStyle.Quad)
	task.wait(1)
	splash:Destroy()
	overlay:Destroy()
	local g = Games.current
	UI.toast(g and (g.name .. " scripts ready") or "Rynq Hub loaded", g and "gamepad" or "check")
end)
