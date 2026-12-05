-- Classic Hub pages: More, Settings, Rules, Promocodes, Builders Club, and the Xbox shell.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ClassicShared")
local Theme = require(Shared:WaitForChild("Theme"))
local Config = require(Shared:WaitForChild("Config"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local new = UI.new

local P = {}
local player = Players.LocalPlayer

---------------------------------------------------------------- More
local function moreItems(App)
	local T = App.T
	local third = { "friends", "friends", "Friends" }
	-- when Friends is a bottom tab (2015, Early 2016), More links to the avatar page instead
	if T.tabs and table.find(T.tabs, "friends") then third = { "avatar", "avatar", T.avatarTab } end
	return {
		{ "catalog", "catalog", "Catalog" }, { "profile", "profile", "Profile" }, third,
		{ "groups", "groups", "Groups" }, { "inventory", "inventory", "Inventory" }, { "rules", "rules", "Rules" },
		{ "promo", "promo", "Promocodes" }, { "settings", "settings", "Settings" }, { "membership", "club", "Builders Club" },
	}
end

P.more = {
	title = "More", section = "more",
	build = function(App, root)
		local T = App.T
		local grid = UI.block(root)
		UI.pad(6, 14).Parent = grid
		UI.grid(UDim2.fromOffset(80, 80), 18).Parent = grid
		for _, it in ipairs(moreItems(App)) do
			local b = new("TextButton", { BackgroundColor3 = T.card, AutoButtonColor = true, Text = "", LayoutOrder = UI.nextOrder(), Parent = grid,
				Activated = function() App.go(it[1]) end })
			UI.corner(T.corner).Parent = b
			UI.stroke(T.line).Parent = b
			UI.icon(b, it[2], 26, T.text, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16) })
			new("TextLabel", { BackgroundTransparency = 1, Text = it[3], Font = T.font, TextSize = 12, TextColor3 = T.text, Position = UDim2.new(0, 0, 0, 50), Size = UDim2.new(1, 0, 0, 16), Parent = b })
		end
	end,
}

---------------------------------------------------------------- Settings
local function optionList(list)
	local out = {}
	for _, v in ipairs(list) do table.insert(out, { v.key, v.label }) end
	return out
end

P.settings = {
	title = "Settings", section = "settings", underMore = true,
	build = function(App, root, params)
		local T = App.T
		local tab = params.tab or "style"
		UI.text(root, "My Settings", 26, { light = true })
		UI.tabs(root, { { "style", "Style" }, { "profile", "Profile" }, { "game", "Game" }, { "music", "Hub Music" } }, tab, function(k)
			App.go("settings", { tab = k }, "replace")
		end)
		if tab == "style" then
			UI.text(root, T.family >= 2016 and "STYLE SETTINGS" or "Style Settings", 20, { light = true })
			local c = UI.card(root, 10)
			UI.text(c, "Site Version:", 13, { color = T.sub })
			UI.dropdown(c, App.overlay, optionList(Theme.Versions), App.state.version, function(k) App.setVersion(k) end)
			UI.text(c, "This setting changes the year the hub looks like, from Early 2013 to Late 2017. Games that didn't exist yet in that version are hidden, and older versions use the older page layouts (like the side menu and Character Customizer).", 13, { color = T.text })
			UI.text(c, "UI Shell:", 13, { color = T.sub })
			UI.dropdown(c, App.overlay, optionList(Theme.Shells), App.state.shell, function(k) App.setShell(k) end)
			UI.text(c, "This setting changes the shell the hub is shown in. Mobile (iOS) puts back and refresh buttons in the header with a centered title; Mobile (Android) shows the logo with the page name; Xbox uses big tiles made for TVs and controllers. The shell's look also follows the site version you picked.", 13, { color = T.text })
		elseif tab == "profile" then
			local c = UI.card(root, 10)
			new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(230, 230, 230), Image = UI.thumb("AvatarHeadShot", player.UserId, 150), Size = UDim2.fromOffset(72, 72), LayoutOrder = UI.nextOrder(), Parent = c }, { UI.corner(36) })
			UI.text(c, player.DisplayName, 20, { bold = true })
			UI.text(c, "@" .. player.Name, 13, { color = T.sub })
			UI.text(c, "Status (shown on your profile in this hub):", 13, { color = T.sub })
			local box = UI.textbox(c, "What are you up to?", App.state.status or "")
			UI.button(c, "Save", function()
				App.set("status", box.Text:sub(1, 120))
				App.toast("Saved!")
			end)
			if App.state.titles and #App.state.titles > 0 then
				UI.text(c, "Titles: " .. table.concat(App.state.titles, ", "), 13, { color = T.sub })
			end
			UI.button(root, "View My Profile", function() App.go("profile", { id = player.UserId }) end, { ghost = true })
		elseif tab == "game" then
			local c = UI.card(root, 10)
			UI.text(c, "Game Settings", 18, { light = true })
			local on = App.state.showNewer
			UI.button(c, on and "Showing newer games: ON" or "Showing newer games: OFF", function()
				App.set("showNewer", not App.state.showNewer)
				App.render()
			end, { ghost = not on })
			UI.text(c, "When on, games and creations made after the chosen site version are shown too.", 13, { color = T.sub })
			UI.button(c, "Reset avatar to my Roblox avatar", function()
				local ok = App.api("resetAvatar")
				App.toast(ok and "Done!" or "Couldn't reset right now.")
			end, { ghost = true })
		else -- Hub Music
			local c = UI.card(root, 10)
			UI.text(c, "Hub Music", 18, { light = true })
			if #Config.Music == 0 then
				UI.text(c, "No music has been added to this hub yet. (Owner: add audio ids to Config.Music.)", 13, { color = T.sub })
			else
				UI.button(c, App.state.music and "Music: ON" or "Music: OFF", function()
					App.set("music", not App.state.music)
					App.updateMusic()
					App.render()
				end, { ghost = not App.state.music })
				local opts = {}
				for i, m in ipairs(Config.Music) do table.insert(opts, { i, m.name or ("Track " .. i) }) end
				UI.dropdown(c, App.overlay, opts, App.state.track or 1, function(k)
					App.set("track", k)
					App.updateMusic()
					App.render()
				end)
			end
		end
	end,
}

---------------------------------------------------------------- Rules
local RULES = {
	{ "Be kind", "Treat everyone with respect. No bullying, harassment or hate." },
	{ "Keep it safe", "Never share your password or personal information like your address, phone number or school." },
	{ "Keep it clean", "No inappropriate content, swearing around filters or scams." },
	{ "Play fair", "No exploits, cheats or abusing bugs. Report problems instead." },
	{ "Respect creations", "Don't steal or copy other people's games and items." },
	{ "Follow Roblox's rules", "Everything here follows the Roblox Community Standards and Terms of Use." },
}
P.rules = {
	title = "Rules", section = "more", underMore = true,
	build = function(App, root)
		local T = App.T
		UI.text(root, "Community Rules", 26, { light = true })
		for i, r in ipairs(RULES) do
			local c = UI.card(root, 10)
			UI.text(c, i .. ". " .. r[1], 17, { bold = true })
			UI.text(c, r[2], 14, { color = T.sub })
		end
	end,
}

---------------------------------------------------------------- Promocodes
P.promo = {
	title = "Promocodes", section = "more", underMore = true,
	build = function(App, root)
		local T = App.T
		UI.text(root, "Redeem " .. Config.HubName .. " Promotions", 24, { light = true })
		local c = UI.card(root, 12)
		UI.text(c, "How to Use", 16, { bold = true })
		UI.text(c, "Have you received a promotional code from one of our give-aways? This is the place to claim your goods. Enter the promotional code below.", 14)
		UI.text(c, "Promotional codes may expire, or only be active for a short period.", 13, { color = T.sub })
		local box = UI.textbox(c, "Enter Code", "", { size = UDim2.new(1, 0, 0, 36) })
		local result = UI.text(c, "", 14, { bold = true })
		UI.button(c, "Redeem", function()
			local ok, msg = App.api("redeem", box.Text)
			if ok then
				result.TextColor3 = T.play
				result.Text = tostring(msg)
				local s = App.api("init")
				if s then App.state = s end
			else
				result.TextColor3 = Color3.fromRGB(210, 40, 30)
				result.Text = tostring(msg or "That code isn't valid.")
			end
		end, { color = T.play })
		UI.text(root, "Codes here unlock things in this hub. Roblox's own promo codes are redeemed on the Roblox website.", 13, { color = T.sub })
	end,
}

---------------------------------------------------------------- Builders Club
local BC = {
	{ "", "Free", "Classic", "Turbo", "Outrageous" },
	{ "Daily Robux", "No", "15", "35", "60" },
	{ "Join Groups", "5", "10", "20", "100" },
	{ "Create Groups", "No", "10", "20", "100" },
	{ "Sell Items", "No", "Yes", "Yes", "Yes" },
	{ "No Ads", "No", "Yes", "Yes", "Yes" },
	{ "Monthly", "Free", "$5.95", "$11.95", "$19.95" },
}
local BC_COLORS = { Color3.fromRGB(160, 160, 160), Color3.fromRGB(20, 170, 220), Color3.fromRGB(240, 140, 20), Color3.fromRGB(220, 30, 40) }

P.membership = {
	title = "Builders Club", section = "more", underMore = true,
	build = function(App, root)
		local T = App.T
		UI.text(root, "Upgrade to Builders Club", 22, { bold = true })
		local c = UI.card(root, 8)
		local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), LayoutOrder = UI.nextOrder(), Parent = c })
		for i = 1, 4 do
			local x = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.28 + (i - 1) * 0.18, 0), Size = UDim2.new(0.18, 0, 1, 0), Parent = head })
			new("Frame", { BackgroundColor3 = BC_COLORS[i], AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(34, 34), Parent = x }, { UI.corner(17) })
			UI.icon(x, "club", 20, Color3.new(1, 1, 1), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 7) })
		end
		for r, row in ipairs(BC) do
			local f = new("Frame", { BackgroundColor3 = (r % 2 == 0) and Color3.fromRGB(245, 245, 245) or T.card, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = UI.nextOrder(), Parent = c })
			for i, cell in ipairs(row) do
				local w = (i == 1) and 0.28 or 0.18
				local x = (i == 1) and 0 or 0.28 + (i - 2) * 0.18
				new("TextLabel", { BackgroundTransparency = 1, Text = cell, Font = (r == 1 or i == 1) and T.fontBold or T.font, TextSize = 12,
					TextColor3 = (cell == "Yes" or (r == 2 and i > 2) or (r == 7 and i > 2)) and Color3.fromRGB(2, 160, 80) or T.text,
					TextXAlignment = (i == 1) and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center, Position = UDim2.fromScale(x, 0), Size = UDim2.new(w, 0, 1, 0), Parent = f })
			end
		end
		local n = UI.card(root, 12)
		UI.text(n, "Builders Club became Roblox Premium in 2019.", 16, { bold = true })
		UI.text(n, "Premium gives you monthly Robux, trading and more. You can get it right here:", 14, { color = T.sub })
		UI.button(n, "Get Premium", function()
			local ok, err = pcall(function() MarketplaceService:PromptPremiumPurchase(player) end)
			if not ok then App.toast(tostring(err)) end
		end, { color = T.play })
	end,
}

---------------------------------------------------------------- Xbox shell
-- Landscape tile dashboard; other pages open in a dark frame with a Back bar.
local XTILES = {
	{ "games", "games", "Games", 2 }, { "catalog", "catalog", "Catalog", 1 }, { "avatar", "avatar", "Avatar", 1 },
	{ "profile", "profile", "Profile", 1 }, { "friends", "mail", "Friends", 1 }, { "groups", "groups", "Groups", 1 },
	{ "game_lb", "leaderboard", "Leaderboards", 1 }, { "inventory", "inventory", "Inventory", 1 }, { "membership", "club", "Builders Club", 1 },
	{ "settings", "settings", "Settings", 1 },
}

P.xbox = {
	build = function(App, root, route, params, page)
		local X = Theme.Xbox
		local T = App.T
		local inset = game:GetService("GuiService"):GetGuiInset().Y
		new("UIGradient", { Rotation = 30, Color = ColorSequence.new(X.bg2, X.bg), Parent = root })
		if route ~= "home" then
			-- sub page: dark bar with Back, light content below
			local bar = new("Frame", { BackgroundColor3 = X.header, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, inset + 46), Parent = root })
			local back = new("TextButton", { BackgroundTransparency = 1, Text = "", Position = UDim2.fromOffset(10, inset + 4), Size = UDim2.fromOffset(110, 38), Parent = bar, Activated = App.back })
			new("TextLabel", { BackgroundColor3 = Color3.fromRGB(225, 40, 40), Text = "B", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.new(1, 1, 1),
				Position = UDim2.fromOffset(0, 7), Size = UDim2.fromOffset(24, 24), Parent = back }, { UI.corner(12) })
			new("TextLabel", { BackgroundTransparency = 1, Text = "Back", Font = Enum.Font.Gotham, TextSize = 18, TextColor3 = X.text, TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -32, 1, 0), Parent = back })
			local title = page.title
			if type(title) == "function" then title = title(App, params) end
			new("TextLabel", { BackgroundTransparency = 1, Text = title or "", Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = X.text,
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, inset), Size = UDim2.new(0.5, 0, 0, 46), Parent = bar })
			local scroll = new("ScrollingFrame", { BackgroundColor3 = T.bg, BorderSizePixel = 0, Position = UDim2.fromOffset(0, inset + 46), Size = UDim2.new(1, 0, 1, -(inset + 46)),
				CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, Parent = root })
			local content = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll })
			new("UISizeConstraint", { MaxSize = Vector2.new(900, math.huge), Parent = content })
			UI.list(page.gap or 10).Parent = content
			if not page.noPad then UI.pad(12, 16).Parent = content end
			local ok, err = pcall(page.build, App, content, params)
			if not ok then UI.text(content, tostring(err), 14) end
			return
		end

		-- dashboard
		local left = new("Frame", { BackgroundColor3 = X.header, BackgroundTransparency = 0.2, BorderSizePixel = 0, Position = UDim2.fromOffset(0, inset), Size = UDim2.new(0.26, 0, 1, -inset), Parent = root })
		UI.pad(14).Parent = left
		UI.list(8).Parent = left
		new("ImageLabel", { BackgroundTransparency = 1, Image = UI.thumb("Avatar", player.UserId, 150), Size = UDim2.new(1, 0, 0, 120), ScaleType = Enum.ScaleType.Fit, LayoutOrder = 1, Parent = left })
		new("TextLabel", { BackgroundTransparency = 1, Text = player.DisplayName, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = X.text, TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 2, Parent = left })
		new("TextLabel", { BackgroundTransparency = 1, Text = "@" .. player.Name, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = X.sub, TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 3, Parent = left })
		local search = new("TextBox", { BackgroundColor3 = Color3.new(1, 1, 1), PlaceholderText = "Search games", Text = "", Font = Enum.Font.Gotham, TextSize = 14,
			TextColor3 = Color3.new(0, 0, 0), Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 4, ClearTextOnFocus = false, Parent = left }, { UI.pad(0, 6) })
		search.FocusLost:Connect(function(enter) if enter and search.Text ~= "" then App.go("search", { kind = "games", q = search.Text }) end end)
		local logoRow = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 5, Parent = left })
		App.logo(logoRow, 26)
		new("TextLabel", { BackgroundTransparency = 1, Text = Config.HubName, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = X.text, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -34, 1, 0), Parent = logoRow })

		local tiles = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0.26, 14, 0, inset + 14), Size = UDim2.new(0.74, -28, 1, -(inset + 28)),
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, Parent = root })
		local cam = workspace.CurrentCamera.ViewportSize
		local cols = (cam.X > cam.Y) and 4 or 2
		local cellW = math.floor(((cam.X * 0.74) - 28 - (cols - 1) * 10) / cols)
		UI.grid(UDim2.fromOffset(cellW, math.floor(cellW * 0.62)), 10).Parent = tiles
		for i, t in ipairs(XTILES) do
			local b = new("TextButton", { BackgroundColor3 = X.tile, AutoButtonColor = true, Text = "", LayoutOrder = i, Parent = tiles,
				Activated = function()
					if t[1] == "game_lb" then App.go("games", { sort = "rated" }) else App.go(t[1]) end
				end })
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(X.tileHi, X.tile), Parent = b })
			UI.icon(b, t[2], 40, Color3.new(1, 1, 1), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42) })
			new("TextLabel", { BackgroundTransparency = 1, Text = t[3], Font = Enum.Font.Gotham, TextSize = 15, TextColor3 = X.text, AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, 0, 0, 18), Parent = b })
			local sel = new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 0, Parent = b })
			b.SelectionGained:Connect(function() sel.Thickness = 3 end)
			b.SelectionLost:Connect(function() sel.Thickness = 0 end)
			b.MouseEnter:Connect(function() sel.Thickness = 2 end)
			b.MouseLeave:Connect(function() sel.Thickness = 0 end)
		end
	end,
}

return P
