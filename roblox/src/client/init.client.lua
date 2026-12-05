-- Classic Hub: client app shell.
-- Builds the phone-app style interface (2013-2017 site versions; iOS, Android or Xbox shell),
-- routes between pages and talks to the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("ClassicShared")
local Config = require(Shared:WaitForChild("Config"))
local Theme = require(Shared:WaitForChild("Theme"))
local UI = require(script:WaitForChild("UI"))
local new = UI.new

local Remotes = ReplicatedStorage:WaitForChild("ClassicRemotes")
local ApiRemote = Remotes:WaitForChild("Api")

---------------------------------------------------------------- Roblox UI we don't need
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
task.spawn(function()
	for _ = 1, 20 do
		if pcall(function() StarterGui:SetCore("TopbarEnabled", false) end) then break end
		task.wait(0.5)
	end
end)
task.spawn(function()
	local ok, pm = pcall(function() return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")) end)
	if ok and pm then pcall(function() pm:GetControls():Disable() end) end
end)
Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
Workspace.CurrentCamera.CFrame = CFrame.new(0, 200, 0)

---------------------------------------------------------------- app state
local App = {}
App.player = player
App.Config = Config
App.Theme = Theme
App.UI = UI
App.history = {}

function App.api(action, ...)
	local ok, res = pcall(ApiRemote.InvokeServer, ApiRemote, action, ...)
	if not ok then return nil, tostring(res) end
	if not res or not res.ok then return nil, res and res.err or "No answer" end
	return res.v, res.v2
end

local function waitForState()
	for _ = 1, 30 do
		local s = App.api("init")
		if s then return s end
		task.wait(1)
	end
	return { version = Config.DefaultVersion, shell = Config.DefaultShell, recent = {}, status = "", titles = {}, codes = {}, music = false, track = 1 }
end

function App.set(key, value)
	App.state[key] = value
	task.spawn(App.api, "save", key, value)
end

function App.ver() return App.state.version end
function App.versionInfo() return Theme.version(App.state.version) end

-- Games existing by the chosen site version (unless "show newer games" is on).
function App.visible(g)
	if App.state.showNewer then return true end
	return Theme.existedBy(g.created, App.state.version)
end
function App.filterGames(list)
	local out = {}
	for _, g in ipairs(list or {}) do
		if App.visible(g) then table.insert(out, g) end
	end
	return out
end

---------------------------------------------------------------- GUI roots
local gui = new("ScreenGui", { Name = "ClassicHub", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 10 })
gui.Parent = player:WaitForChild("PlayerGui")
App.gui = gui

local function topInset()
	local inset = GuiService:GetGuiInset()
	return math.max(inset.Y, 0)
end

local root, overlay
local Pages = {}
for _, m in ipairs(script:WaitForChild("Pages"):GetChildren()) do
	if m:IsA("ModuleScript") then
		local ok, mod = pcall(require, m)
		if ok then
			for k, v in pairs(mod) do Pages[k] = v end
		else
			warn("[ClassicHub] page module failed:", m.Name, mod)
		end
	end
end

---------------------------------------------------------------- toasts
function App.toast(msg)
	local T = App.T
	local t = new("TextLabel", {
		BackgroundColor3 = Color3.fromRGB(40, 40, 40), BackgroundTransparency = 0.05, TextColor3 = Color3.new(1, 1, 1), Font = T.font, TextSize = 15,
		Text = msg, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -76),
		Size = UDim2.new(0.9, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 90, Parent = gui,
	})
	UI.corner(4).Parent = t
	UI.pad(10).Parent = t
	task.delay(3.5, function()
		UI.tween(t, 0.3, { BackgroundTransparency = 1, TextTransparency = 1 })
		task.wait(0.3)
		t:Destroy()
	end)
end

---------------------------------------------------------------- music
local sound = new("Sound", { Name = "HubMusic", Looped = true, Volume = 0.4, Parent = SoundService })
function App.updateMusic()
	local tr = Config.Music[App.state.track or 1] or Config.Music[1]
	if App.state.music and tr then
		local id = "rbxassetid://" .. tostring(tr.id)
		if sound.SoundId ~= id then sound.SoundId = id end
		if not sound.IsPlaying then sound:Play() end
	else
		sound:Stop()
	end
end

---------------------------------------------------------------- shell pieces
local TAB_INFO = {
	home = { "home", "Home" }, games = { "games", "Games" }, avatar = { "avatar", "Avatar" },
	friends = { "friends", "Friends" }, more = { "more", "More" },
}
local DRAWER = {
	{ "home", "home", "Home" }, { "games", "games", "Games" }, { "catalog", "catalog", "Catalog" }, { "avatar", "avatar", "Character" },
	{ "friends", "friends", "Friends" }, { "profile", "profile", "Profile" }, { "inventory", "inventory", "Inventory" },
	{ "groups", "groups", "Groups" }, { "promo", "promo", "Promocodes" }, { "membership", "club", "Builders Club" }, { "settings", "settings", "Settings" },
}

local function logo(parent, size)
	local T = App.T
	if Config.LogoImage and Config.LogoImage ~= 0 then
		return new("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. Config.LogoImage, Size = UDim2.fromOffset(size, size), Parent = parent })
	end
	local f = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(size, size), Parent = parent })
	UI.corner(math.floor(size * 0.28)).Parent = f
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = Config.HubName:sub(1, 1), Font = Enum.Font.GothamBlack,
		TextScaled = true, TextColor3 = T.header, Parent = f,
	}, { UI.pad(2) })
	return f
end
App.logo = logo

local function sectionOf(route)
	local p = Pages[route]
	return p and p.section or route
end

local function headerColor(route)
	return Theme.headerFor(App.T, sectionOf(route))
end

local function buildHeader(parent, route, title)
	local T = App.T
	local shell = App.state.shell
	local inset = topInset()
	local color = headerColor(route)
	local h = 48
	local bar = new("Frame", { Name = "Header", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, inset + h), ZIndex = 5, Parent = parent })
	if T.gloss then
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.18), T.header2 or color) }).Parent = bar
	end
	-- status/top-bar strip: a little darker
	new("Frame", { BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.25), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, inset), ZIndex = 5, Parent = bar })
	local row = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, inset), Size = UDim2.new(1, 0, 0, h), ZIndex = 6, Parent = bar })
	local left = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.5, 0, 1, 0), ZIndex = 6, Parent = row })
	UI.list(2, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center).Parent = left
	UI.pad(0, 6).Parent = left
	local right = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.5, 0, 1, 0), ZIndex = 6, Parent = row })
	UI.list(0, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center).Parent = right
	UI.pad(0, 4).Parent = right

	local canBack = #App.history > 1
	local titleText = new("TextLabel", {
		BackgroundTransparency = 1, Text = title, Font = T.family >= 2015 and T.font or T.fontBold, TextSize = 19, TextColor3 = T.headerText,
		Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 6, LayoutOrder = 10,
	})

	if T.nav == "drawer" then
		if canBack then
			UI.iconButton(left, "back", 24, T.headerText, App.back, { LayoutOrder = 1, ZIndex = 6 })
		else
			UI.iconButton(left, "menu", 24, T.headerText, App.toggleDrawer, { LayoutOrder = 1, ZIndex = 6 })
		end
		titleText.Parent = left
	elseif shell == "iOS" then
		UI.iconButton(left, "back", 24, canBack and T.headerText or T.headerText:Lerp(color, 0.6), App.back, { LayoutOrder = 1, ZIndex = 6 })
		UI.iconButton(left, "refresh", 22, T.headerText, App.refresh, { LayoutOrder = 2, ZIndex = 6 })
		titleText.Parent = row
		titleText.AnchorPoint = Vector2.new(0.5, 0)
		titleText.Position = UDim2.fromScale(0.5, 0)
		titleText.Font = T.fontBold
		titleText.TextSize = 17
	else -- Android
		if canBack then
			UI.iconButton(left, "back", 24, T.headerText, App.back, { LayoutOrder = 1, ZIndex = 6 })
		end
		local lg = logo(left, 24)
		lg.LayoutOrder = 2
		lg.ZIndex = 6
		new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(8, 1), LayoutOrder = 3, Parent = left })
		titleText.Parent = left
	end
	if route == "home" or route == "games" or route == "catalog" or route == "friends" then
		UI.iconButton(right, "search", 24, T.headerText, function() App.go("search", { from = route }) end, { LayoutOrder = 1, ZIndex = 6 })
	end
	UI.iconButton(right, "coin", 24, T.headerText, function() App.go("membership") end, { LayoutOrder = 2, ZIndex = 6 })
	if T.family >= 2015 then
		UI.iconButton(right, shell == "iOS" and "menu" or "bell", 24, T.headerText, function()
			if shell == "iOS" then App.go("more") else App.go("friends", { tab = "requests" }) end
		end, { LayoutOrder = 3, ZIndex = 6 })
	end
	return bar
end

local function buildTabs(parent, route)
	local T = App.T
	local bar = new("Frame", { Name = "Tabs", BackgroundColor3 = T.tabBg, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 54), ZIndex = 5, Parent = parent })
	new("Frame", { BackgroundColor3 = T.line, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), ZIndex = 5, Parent = bar })
	UI.list(0, Enum.FillDirection.Horizontal).Parent = bar
	local sec = sectionOf(route)
	for i, key in ipairs(T.tabs) do
		local info = TAB_INFO[key]
		local label = info[2]
		if key == "avatar" then label = T.avatarTab end
		local on = (sec == key) or (key == "more" and (Pages[route] and Pages[route].underMore))
		local activeColor = T.tabActive or Theme.headerFor(T, key)
		local col = on and activeColor or T.tabIdle
		local b = new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1 / #T.tabs, 0, 1, 0), LayoutOrder = i, ZIndex = 5, Parent = bar,
			Activated = function() App.go(key, nil, "root") end })
		UI.icon(b, info[1], 26, col, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), ZIndex = 6 })
		new("TextLabel", {
			BackgroundTransparency = 1, Text = T.uppercaseTabs and label:upper() or label, Font = T.fontBold, TextSize = 10, TextColor3 = col,
			Position = UDim2.new(0, 0, 0, 35), Size = UDim2.new(1, 0, 0, 12), ZIndex = 6, Parent = b,
		})
		if on and T.family == 2015 then
			new("Frame", { BackgroundColor3 = activeColor, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), ZIndex = 6, Parent = b })
		end
	end
	return bar
end

local drawer
function App.toggleDrawer()
	if drawer then drawer:Destroy() drawer = nil return end
	local T = App.T
	local route = App.history[#App.history] and App.history[#App.history].route
	drawer = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = root })
	drawer.Activated:Connect(App.toggleDrawer)
	local panel = new("ScrollingFrame", {
		BackgroundColor3 = T.family == 2013 and Color3.fromRGB(37, 41, 48) or Color3.fromRGB(250, 250, 250), BorderSizePixel = 0,
		Size = UDim2.new(0.75, 0, 1, 0), Position = UDim2.new(-0.75, 0, 0, 0), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 0, ZIndex = 41, Parent = drawer,
	})
	UI.list(0).Parent = panel
	UI.tween(panel, 0.2, { Position = UDim2.new(0, 0, 0, 0) })
	local dark = T.family == 2013
	local txt = dark and Color3.fromRGB(230, 230, 230) or T.text
	local me = new("Frame", { BackgroundColor3 = T.header, Size = UDim2.new(1, 0, 0, 96 + topInset()), LayoutOrder = 0, ZIndex = 42, Parent = panel })
	new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(210, 210, 210), Image = UI.thumb("AvatarHeadShot", player.UserId, 150), Position = UDim2.fromOffset(12, topInset() + 16), Size = UDim2.fromOffset(60, 60), ZIndex = 43, Parent = me }, { UI.corner(30) })
	new("TextLabel", { BackgroundTransparency = 1, Text = player.DisplayName, Font = T.fontBold, TextSize = 18, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(84, topInset() + 26), Size = UDim2.new(1, -90, 0, 20), ZIndex = 43, Parent = me })
	new("TextLabel", { BackgroundTransparency = 1, Text = "@" .. player.Name, Font = T.font, TextSize = 14, TextColor3 = Color3.fromRGB(220, 230, 245), TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(84, topInset() + 48), Size = UDim2.new(1, -90, 0, 18), ZIndex = 43, Parent = me })
	for i, d in ipairs(DRAWER) do
		local on = route == d[1]
		local label = d[3]
		if d[1] == "avatar" then label = T.avatarTab end
		local b = new("TextButton", {
			BackgroundColor3 = on and (dark and Color3.fromRGB(55, 62, 74) or Color3.fromRGB(228, 238, 250)) or panel.BackgroundColor3, AutoButtonColor = true,
			Text = "", Size = UDim2.new(1, 0, 0, 46), LayoutOrder = i, ZIndex = 42, Parent = panel,
			Activated = function() App.toggleDrawer() App.go(d[1], nil, "root") end,
		})
		UI.icon(b, d[2], 24, on and T.link or (dark and Color3.fromRGB(180, 186, 196) or T.sub), { Position = UDim2.fromOffset(16, 11), ZIndex = 43 })
		new("TextLabel", { BackgroundTransparency = 1, Text = label, Font = on and T.fontBold or T.font, TextSize = 17, TextColor3 = txt, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -60, 1, 0), ZIndex = 43, Parent = b })
		new("Frame", { BackgroundColor3 = dark and Color3.fromRGB(50, 54, 62) or T.line, BorderSizePixel = 0, Position = UDim2.new(0, 56, 1, -1), Size = UDim2.new(1, -56, 0, 1), ZIndex = 43, Parent = b })
	end
end

---------------------------------------------------------------- rendering
local renderToken = 0
function App.token() return renderToken end
function App.alive(tok) return tok == renderToken end

function App.render()
	renderToken = renderToken + 1
	if drawer then drawer:Destroy() drawer = nil end
	App.T = Theme.style(App.state.version)
	UI.T = App.T
	local entry = App.history[#App.history] or { route = "home", params = {} }
	local route, params = entry.route, entry.params or {}
	local page = Pages[route] or Pages.home
	if root then root:Destroy() end

	if App.state.shell == "Xbox" and Pages.xbox then
		root = new("Frame", { Name = "Root", BackgroundColor3 = Theme.Xbox.bg, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })
		overlay = root
		App.overlay = root
		Pages.xbox.build(App, root, route, params, page)
		return
	end

	local T = App.T
	root = new("Frame", { Name = "Root", BackgroundColor3 = T.bg, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })
	overlay = root
	App.overlay = root
	local title = page.title
	if type(title) == "function" then title = title(App, params) end
	if route == "avatar" then title = T.avatarTab end
	local header = buildHeader(root, route, title or "")
	local tabsH = 0
	if T.nav == "tabs" then
		buildTabs(root, route)
		tabsH = 54
	end
	local top = header.Size.Y.Offset
	local scroll = new("ScrollingFrame", {
		Name = "Page", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -(top + tabsH)),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.fromRGB(150, 150, 150),
		Parent = root,
	})
	App.scroll = scroll
	local content = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll })
	UI.list(page.gap or 10).Parent = content
	if not page.noPad then UI.pad(10, 8, 16, 8).Parent = content end
	local ok, err = pcall(page.build, App, content, params)
	if not ok then
		warn("[ClassicHub] page error:", route, err)
		UI.text(content, "Something went wrong on this page.", 16, { bold = true })
		UI.text(content, tostring(err), 13, { color = T.sub })
	end
end

-- Run something that loads data; shows the spinner until it finishes, unless the page changed.
function App.load(parent, fn)
	local tok = renderToken
	local sp = UI.spinner(parent)
	task.spawn(function()
		local ok, err = pcall(fn, function() return tok == renderToken end)
		if tok ~= renderToken then return end
		if sp.Parent then sp:Destroy() end
		if not ok then
			warn("[ClassicHub]", err)
			UI.text(parent, "Couldn't load this right now.", 15, { bold = true })
			UI.text(parent, tostring(err), 13, { color = App.T.sub })
		end
	end)
end

function App.go(route, params, mode)
	if mode == "root" then
		App.history = { { route = route, params = params or {} } }
	elseif mode == "replace" and #App.history > 0 then
		App.history[#App.history] = { route = route, params = params or {} }
	else
		table.insert(App.history, { route = route, params = params or {} })
	end
	App.render()
end

function App.back()
	if #App.history > 1 then table.remove(App.history) end
	App.render()
end

function App.refresh() App.render() end

-- Settings changes that affect the whole look.
function App.setVersion(key)
	App.set("version", key)
	App.render()
	App.toast("Site version: " .. Theme.version(key).label)
end
function App.setShell(key)
	App.set("shell", key)
	App.render()
end

---------------------------------------------------------------- boot
App.state = waitForState()
App.T = Theme.style(App.state.version)
UI.T = App.T

-- launch screen
local splash = new("Frame", { BackgroundColor3 = App.T.header, Size = UDim2.fromScale(1, 1), ZIndex = 100, Parent = gui })
local sl = logo(splash, 96)
sl.AnchorPoint = Vector2.new(0.5, 0.5)
sl.Position = UDim2.fromScale(0.5, 0.45)
sl.ZIndex = 101
for _, d in ipairs(sl:GetDescendants()) do if d:IsA("GuiObject") then d.ZIndex = 102 end end
new("TextLabel", { BackgroundTransparency = 1, Text = Config.HubName, Font = Enum.Font.GothamBold, TextSize = 26, TextColor3 = Color3.new(1, 1, 1),
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.45, 64), Size = UDim2.fromOffset(300, 30), ZIndex = 101, Parent = splash })

App.history = { { route = "home", params = {} } }
App.render()
App.updateMusic()
task.delay(1.2, function()
	UI.tween(splash, 0.35, { BackgroundTransparency = 1 })
	for _, d in ipairs(splash:GetDescendants()) do
		if d:IsA("TextLabel") then UI.tween(d, 0.35, { TextTransparency = 1, BackgroundTransparency = 1 }) end
		if d:IsA("Frame") or d:IsA("ImageLabel") then UI.tween(d, 0.35, { BackgroundTransparency = 1 }) end
	end
	task.wait(0.4)
	splash:Destroy()
end)

-- Rebuild when the screen turns (phones) so layouts fit.
local lastSize = Workspace.CurrentCamera.ViewportSize
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	local s = Workspace.CurrentCamera.ViewportSize
	if math.abs(s.X - lastSize.X) > 40 then lastSize = s App.render() end
end)

_G.ClassicHub = App
