-- Classic Hub pages: Home, Games, a game's page, See All lists and Search.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ClassicShared")
local Theme = require(Shared:WaitForChild("Theme"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local new = UI.new

local P = {}
local player = Players.LocalPlayer

---------------------------------------------------------------- data (cached for a minute)
local sortCache = {}
local function getSort(App, id)
	local c = sortCache[id]
	if c and os.clock() - c.t < 60 then return c.v end
	local v, err = App.api(id == "all" and "allGames" or "sort", id)
	if not v then
		if c then return c.v end
		error(err or "No data", 0)
	end
	sortCache[id] = { t = os.clock(), v = v }
	return v
end
P._getSort = getSort

local function ratio(g)
	local t = (g.up or 0) + (g.down or 0)
	if t == 0 then return 0 end
	return g.up / t
end

-- Sort options. Lists marked "pool" are built from every game the hub knows (hundreds),
-- the others are Roblox's own lists.
local SORTS = {
	{ "default", "Default" }, { "popular", "Popular" }, { "featured", "Featured" }, { "rated", "Top Rated" },
	{ "visited", "Most Visited" }, { "earning", "Top Earning" }, { "upcoming", "Up-and-Coming" }, { "friends", "Fun with Friends" },
	{ "revisited", "Top Revisited" }, { "newest", "Release Date (Newest)" }, { "oldest", "Release Date (Oldest)" }, { "az", "Name (A-Z)" },
}
local SORT_SRC = {
	featured = "top-trending", earning = "top-earning", upcoming = "up-and-coming", friends = "fun-with-friends", revisited = "top-revisited",
}
local SORT_LABEL = {}
for _, s in ipairs(SORTS) do SORT_LABEL[s[1]] = s[2] end

local function sorted(list, f)
	local out = table.clone(list)
	table.sort(out, f)
	return out
end

local function listFor(App, key)
	local src = SORT_SRC[key]
	if src then
		local list = App.filterGames(getSort(App, src))
		if #list >= 6 then return list end
		-- Roblox's list has almost nothing this old: fall back to the whole pool
	end
	local pool = App.filterGames(getSort(App, "all"))
	if key == "rated" then
		local out = {}
		for _, g in ipairs(pool) do if (g.up or 0) + (g.down or 0) > 200 then table.insert(out, g) end end
		return sorted(out, function(a, b) return ratio(a) > ratio(b) end)
	elseif key == "visited" then
		return sorted(pool, function(a, b) return (a.visits or 0) > (b.visits or 0) end)
	elseif key == "featured" then
		return sorted(pool, function(a, b) return (a.favs or 0) > (b.favs or 0) end)
	elseif key == "newest" then
		return sorted(pool, function(a, b) return (a.created or "") > (b.created or "") end)
	elseif key == "oldest" then
		return sorted(pool, function(a, b) return (a.created or "") < (b.created or "") end)
	elseif key == "az" then
		return sorted(pool, function(a, b) return (a.name or ""):lower() < (b.name or ""):lower() end)
	end
	-- popular (and anything else): most players right now
	return sorted(pool, function(a, b) return (a.playing or 0) > (b.playing or 0) end)
end
P._listFor = listFor

-- A grid that shows 30 games and a "Load More" button.
local function pagedGrid(App, parent, list, per)
	per = per or 30
	local T = App.T
	local grid = UI.block(parent)
	UI.grid(UDim2.fromOffset(104, 166), 8).Parent = grid
	local shown = 0
	local more
	local function addMore()
		for i = shown + 1, math.min(shown + per, #list) do P._gameTile(App, grid, list[i]) end
		shown = math.min(shown + per, #list)
		if more then more.Visible = shown < #list more.Text = "Load More (" .. (#list - shown) .. " more)" end
	end
	more = UI.button(parent, "Load More", addMore, { ghost = true })
	addMore()
	UI.text(parent, #list .. " games", 12, { color = T.sub, align = Enum.TextXAlignment.Center })
	return grid
end
P._pagedGrid = pagedGrid

---------------------------------------------------------------- game tile
local function gameTile(App, parent, g, width)
	local T = App.T
	width = width or 104
	local card = new("TextButton", {
		BackgroundColor3 = T.card, AutoButtonColor = true, Text = "", Size = UDim2.fromOffset(width, width + 62), LayoutOrder = UI.nextOrder(), Parent = parent,
		Activated = function() App.go("game", { id = g.id, name = g.name }) end,
	})
	UI.corner(T.corner).Parent = card
	if T.cardStroke then UI.stroke(T.line).Parent = card end
	local img = new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(210, 210, 210), BorderSizePixel = 0, Image = UI.thumb("GameIcon", g.id, 150), Size = UDim2.fromOffset(width, width), Parent = card })
	UI.corner(T.corner).Parent = img
	local info = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(5, width + 3), Size = UDim2.new(1, -10, 0, 56), Parent = card })
	UI.list(1).Parent = info
	UI.text(info, g.name or "?", 13, { truncate = true, size = UDim2.new(1, 0, 0, 16) })
	UI.text(info, UI.fmt(g.playing or 0) .. " Playing", 12, { color = T.sub, size = UDim2.new(1, 0, 0, 14) })
	UI.voteBar(info, g.up, g.down)
	return card
end
P._gameTile = gameTile

-- A row of tiles with ‹ › arrows (2016+) and See All.
local function gameRow(App, parent, title, list, onSeeAll)
	if #list == 0 then return end
	local T = App.T
	UI.sectionHeader(parent, title, onSeeAll)
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 170), LayoutOrder = UI.nextOrder(), Parent = parent })
	local s = UI.hscroll(holder, 170)
	s.LayoutOrder = 0
	for i = 1, math.min(#list, 20) do gameTile(App, s, list[i]) end
	if T.family >= 2016 and onSeeAll then
		s.Position = UDim2.fromOffset(18, 0)
		s.Size = UDim2.new(1, -36, 1, 0)
		local function arrow(name, x, dir)
			local b = UI.iconButton(holder, name, 18, T.sub, function()
				s.CanvasPosition = Vector2.new(math.max(0, s.CanvasPosition.X + dir * (s.AbsoluteSize.X - 20)), 0)
			end, { Position = UDim2.new(x, x == 0 and -6 or -24, 0.5, -15) })
			return b
		end
		arrow("left", 0, -1)
		arrow("right", 1, 1)
	end
end
P._gameRow = gameRow

---------------------------------------------------------------- Home
local function feedCard(App, parent, icon, title, body, link)
	local T = App.T
	local c = UI.card(parent, 14)
	new("Frame", { BackgroundColor3 = T.play, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), LayoutOrder = 0, Parent = c })
	local head = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 1, Parent = c })
	UI.icon(head, icon, 34, T.play, { Position = UDim2.fromOffset(0, 3) })
	new("TextLabel", { BackgroundTransparency = 1, Text = title, Font = T.fontLight, TextSize = 24, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -46, 1, 0), Parent = head })
	local b = UI.text(c, body, 14, { color = T.sub, rich = true })
	b.LayoutOrder = 2
	if link then
		local l = UI.button(c, link[1], link[2], { ghost = true, size = UDim2.new(0, 160, 0, 30), textSize = 14 })
		l.LayoutOrder = 3
	end
	return c
end

local function friendActivity(App, parent)
	App.load(parent, function(alive)
		local ok, list = pcall(function() return player:GetFriendsOnline(50) end)
		if not alive() then return end
		local playing = {}
		if ok then
			for _, f in ipairs(list) do
				if f.PlaceId and f.GameId and (f.LocationType == 4 or f.LocationType == 1) then table.insert(playing, f) end
			end
		end
		if #playing == 0 then return end
		UI.sectionHeader(parent, "Friend Activity")
		for _, f in ipairs(playing) do
			local c = UI.card(parent, 8)
			c:FindFirstChildOfClass("UIListLayout"):Destroy()
			c.AutomaticSize = Enum.AutomaticSize.None
			c.Size = UDim2.new(1, 0, 0, 56)
			new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(210, 210, 210), Image = UI.thumb("AvatarHeadShot", f.VisitorId, 150), Size = UDim2.fromOffset(40, 40), Parent = c }, { UI.corner(20) })
			new("TextLabel", { BackgroundTransparency = 1, RichText = true, Text = "<b>" .. (f.DisplayName or f.UserName) .. "</b> is playing\n" .. (f.LastLocation or "a game"),
				Font = App.T.font, TextSize = 14, TextColor3 = App.T.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -120, 1, 0), Parent = c })
			local j = UI.button(c, "Join", function()
				App.toast("Joining " .. (f.DisplayName or f.UserName) .. "...")
				local okJ, err = App.api("joinFriend", f.PlaceId, f.GameId)
				if not okJ then App.toast("Couldn't join: " .. tostring(err)) end
			end, { color = App.T.play, size = UDim2.fromOffset(60, 30) })
			j.AnchorPoint = Vector2.new(1, 0.5)
			j.Position = UDim2.new(1, 0, 0.5, 0)
		end
	end)
end

P.home = {
	title = "Home", section = "home",
	build = function(App, root)
		local T = App.T
		if T.family >= 2015 then
			UI.text(root, "Hello,\n" .. player.DisplayName .. "!", 30, { light = true })
		else
			local c = UI.card(root, 10)
			c:FindFirstChildOfClass("UIListLayout"):Destroy()
			c.AutomaticSize = Enum.AutomaticSize.None
			c.Size = UDim2.new(1, 0, 0, 120)
			new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(235, 235, 235), Image = UI.thumb("Avatar", player.UserId, 150), Size = UDim2.fromOffset(100, 100), Parent = c }, { UI.corner(4) })
			new("TextLabel", { BackgroundTransparency = 1, Text = "Welcome back,\n" .. player.DisplayName, Font = T.fontBold, TextSize = 20, TextColor3 = T.text,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(112, 4), Size = UDim2.new(1, -112, 0, 50), Parent = c })
			local b1 = UI.button(c, "Edit " .. T.avatarTab, function() App.go("avatar") end, { size = UDim2.fromOffset(120, 30), textSize = 14 })
			b1.Position = UDim2.fromOffset(112, 66)
		end

		local rows = UI.block(root)
		UI.list(6).Parent = rows
		App.load(rows, function(alive)
			local popular = listFor(App, "popular")
			if not alive() then return end
			-- Recently played: what you joined from this hub, newest first
			local recent = {}
			local byId = {}
			for _, g in ipairs(getSort(App, "all")) do byId[g.id] = g end
			for _, r in ipairs(App.state.recent or {}) do
				local g = byId[r.id] or { id = r.id, name = r.name, placeId = r.placeId }
				if App.visible(g) then table.insert(recent, g) end
			end
			if not alive() then return end
			if #recent > 0 then gameRow(App, rows, "Recently Played", recent, function() App.go("gamelist", { recent = true }) end) end
			gameRow(App, rows, "Popular", popular, function() App.go("gamelist", { sort = "popular" }) end)
			if T.family <= 2014 then
				gameRow(App, rows, "Featured", listFor(App, "featured"), function() App.go("gamelist", { sort = "featured" }) end)
			end
			if #popular == 0 then
				UI.text(rows, "None of today's popular games existed yet in " .. App.versionInfo().label .. ". Turn on \"Show newer games\" in Settings > Game to see them anyway.", 14, { color = T.sub })
			end
		end)

		if T.family >= 2015 then
			UI.sectionHeader(root, "My Feed")
			friendActivity(App, UI.block(root, {}))
			feedCard(App, root, "gamepad", "Play Games", "Nearly all games here are built by players like you. Here are some of our favorites:",
				{ "Browse Games", function() App.go("games", nil, "root") end })
			feedCard(App, root, "brush", "Customize Your Avatar", "Visit the <b>" .. T.avatarTab .. "</b> page to change your look. Find new clothing in the <b>Catalog</b>.",
				{ "Go to " .. T.avatarTab, function() App.go("avatar", nil, "root") end })
			feedCard(App, root, "friends", "Make Friends", "Meet other players in-game and send them a friend request. Search for people you know to see their profile.",
				{ "Find Friends", function() App.go("friends", nil, "root") end })
		else
			local box = UI.block(root)
			UI.list(6).Parent = box
			friendActivity(App, box)
		end
	end,
}

---------------------------------------------------------------- Games
local function versionOptions(App)
	local opts = { { "all", "All Versions" } }
	for _, v in ipairs(Theme.Versions) do
		table.insert(opts, { v.key, "Made by " .. v.label })
		if v.key == App.state.version then break end
	end
	return opts
end

P.games = {
	title = "Games", section = "games",
	build = function(App, root, params)
		local T = App.T
		local sortKey = params.sort or "default"
		local genre = params.genre or "All"
		local ver = params.ver or "all"
		local function reopen(changes)
			local p = { sort = sortKey, genre = genre, ver = ver }
			for k, v in pairs(changes) do p[k] = v end
			App.go("games", p, "replace")
		end
		local filters = UI.block(root)
		UI.list(6).Parent = filters
		UI.dropdown(filters, App.overlay, SORTS, sortKey, function(k) reopen({ sort = k }) end)
		local genreBox = UI.block(filters)
		UI.list(0).Parent = genreBox
		UI.dropdown(filters, App.overlay, versionOptions(App), ver, function(k) reopen({ ver = k }) end)
		local chk = new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 0, 22), LayoutOrder = UI.nextOrder(), Parent = filters,
			Activated = function() App.set("showNewer", not App.state.showNewer) App.render() end })
		local box = new("Frame", { BackgroundColor3 = App.state.showNewer and T.link or T.card, Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(2, 3), Parent = chk }, { UI.stroke(T.line), UI.corner(2) })
		if App.state.showNewer then UI.icon(box, "check", 14, Color3.new(1, 1, 1), { Position = UDim2.fromOffset(1, 1) }) end
		new("TextLabel", { BackgroundTransparency = 1, Text = "Show games newer than " .. App.versionInfo().label, Font = T.font, TextSize = 13, TextColor3 = T.text,
			TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -26, 1, 0), Parent = chk })

		local body = UI.block(root)
		UI.list(6).Parent = body
		App.load(body, function(alive)
			-- genre list from everything we know
			local all = getSort(App, "all")
			if not alive() then return end
			local genres, seen = { { "All", "All Genres" } }, {}
			for _, g in ipairs(all) do
				if g.genre and g.genre ~= "" and g.genre ~= "All" and not seen[g.genre] then
					seen[g.genre] = true
					table.insert(genres, { g.genre, g.genre })
				end
			end
			UI.dropdown(genreBox, App.overlay, genres, genre, function(k) reopen({ genre = k }) end)
			local function keep(list)
				local out = {}
				for _, g in ipairs(list) do
					if (genre == "All" or g.genre == genre) and (ver == "all" or Theme.existedBy(g.created, ver)) then table.insert(out, g) end
				end
				return out
			end
			if sortKey == "default" then
				local any = false
				for _, k in ipairs({ "featured", "popular", "rated", "visited", "earning", "upcoming", "friends", "oldest" }) do
					local list = keep(listFor(App, k))
					if not alive() then return end
					if #list > 0 then any = true end
					gameRow(App, body, k == "oldest" and "Classics" or SORT_LABEL[k], list, function() App.go("gamelist", { sort = k, genre = genre, ver = ver }) end)
				end
				if not any then UI.text(body, "No games match these filters.", 15, { color = T.sub }) end
			else
				local list = keep(listFor(App, sortKey))
				if not alive() then return end
				UI.sectionHeader(body, SORT_LABEL[sortKey])
				if #list == 0 then UI.text(body, "No games match these filters.", 15, { color = T.sub }) end
				pagedGrid(App, body, list)
			end
		end)
	end,
}

P.gamelist = {
	title = function(App, p) return p.recent and "Recently Played" or (p.sort == "oldest" and "Classics" or SORT_LABEL[p.sort] or "Games") end, section = "games",
	build = function(App, root, params)
		App.load(root, function(alive)
			local list
			if params.recent then
				local byId = {}
				for _, g in ipairs(getSort(App, "all")) do byId[g.id] = g end
				list = {}
				for _, r in ipairs(App.state.recent or {}) do table.insert(list, byId[r.id] or { id = r.id, name = r.name }) end
			else
				list = {}
				for _, g in ipairs(listFor(App, params.sort or "popular")) do
					if (not params.genre or params.genre == "All" or g.genre == params.genre) and (not params.ver or params.ver == "all" or Theme.existedBy(g.created, params.ver)) then
						table.insert(list, g)
					end
				end
			end
			if not alive() then return end
			pagedGrid(App, root, list)
		end)
	end,
}

---------------------------------------------------------------- one game
local function statRow(App, parent, label, value)
	local T = App.T
	local r = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = UI.nextOrder(), Parent = parent })
	new("TextLabel", { BackgroundTransparency = 1, Text = label, Font = T.font, TextSize = 14, TextColor3 = T.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.45, 0, 1, 0), Parent = r })
	new("TextLabel", { BackgroundTransparency = 1, Text = value, Font = T.fontBold, TextSize = 14, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromScale(0.45, 0), Size = UDim2.new(0.55, 0, 1, 0), Parent = r })
end
P._statRow = statRow

local function dateText(iso)
	local y, m, d = tostring(iso or ""):match("^(%d+)%-(%d+)%-(%d+)")
	if not y then return "?" end
	return tonumber(m) .. "/" .. tonumber(d) .. "/" .. y
end
P._dateText = dateText

P.game = {
	title = "Games", section = "games",
	build = function(App, root, params)
		local T = App.T
		local tab = params.tab or "about"
		App.load(root, function(alive)
			local g = App.api("game", params.id)
			if not alive() then return end
			if not g then error("Couldn't load this game.", 0) end
			if not App.visible(g) then
				local c = UI.card(root, 14)
				UI.text(c, g.name .. " wasn't made until " .. Theme.periodLabel(g.created) .. ".", 18, { bold = true })
				UI.text(c, "Switch to a later Site Version in Settings to view it.", 14, { color = T.sub })
				return
			end
			local top = UI.card(root, 10)
			local img = UI.image(top, UI.thumb("GameIcon", g.id, 512), UDim2.new(1, 0, 0, 0))
			new("UIAspectRatioConstraint", { AspectRatio = 1.6, Parent = img })
			img.ScaleType = Enum.ScaleType.Crop
			UI.text(top, (T.family >= 2015) and g.name:upper() or g.name, 22, { light = T.family >= 2015, bold = T.family < 2015 })
			local by = UI.text(top, "By <font color=\"#" .. T.link:ToHex() .. "\">" .. (g.creator or "?") .. "</font>", 13, { rich = true, color = T.sub })
			by.Active = true
			by.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					if g.creatorType == "Group" then App.go("group", { id = g.creatorId }) else App.go("profile", { id = g.creatorId }) end
				end
			end)
			local play = UI.button(top, "Play", function(btn)
				App.toast("Joining " .. g.name .. "...")
				local ok, err = App.api("play", g.id)
				if not ok then App.toast(tostring(err or "Couldn't join this game.")) end
			end, { color = T.play, size = UDim2.new(0.8, 0, 0, 40), textSize = 20 })
			play.Font = T.font
			local votes = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = UI.nextOrder(), Parent = top })
			UI.list(14, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center).Parent = votes
			local function stat(icon, color, value, i)
				local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = i, Parent = votes })
				UI.list(3, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center).Parent = f
				UI.icon(f, icon, 20, color, { LayoutOrder = 1 })
				new("TextLabel", { BackgroundTransparency = 1, Text = UI.fmt(value), Font = T.font, TextSize = 14, TextColor3 = color, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = f })
			end
			stat("star_outline", Color3.fromRGB(240, 180, 20), g.favs, 1)
			stat("thumb_up", T.play, g.up, 2)
			stat("thumb_down", Color3.fromRGB(226, 35, 26), g.down, 3)

			UI.tabs(root, { { "about", "About" }, { "store", "Store" }, { "leaderboards", "Leaderboards" }, { "servers", "Servers" } }, tab, function(k)
				local p = table.clone(params)
				p.tab = k
				App.go("game", p, "replace")
			end)

			if tab == "about" then
				UI.sectionHeader(root, "Description")
				local d = UI.card(root, 10)
				UI.text(d, g.desc ~= "" and g.desc or "No description.", 14, { color = T.text })
				local s = UI.card(root, 10)
				statRow(App, s, "Playing", UI.fmt(g.playing))
				statRow(App, s, "Visits", UI.fmt(g.visits))
				statRow(App, s, "Created", dateText(g.created))
				statRow(App, s, "Max Players", tostring(g.maxPlayers or "?"))
				statRow(App, s, "Genre", tostring(g.genre or "All"))
				statRow(App, s, "Favorites", UI.fmt(g.favs))
				UI.sectionHeader(root, "Game Badges")
				local list = UI.block(root)
				UI.list(8).Parent = list
				App.load(list, function(alive2)
					local badges = App.api("badges", g.id) or {}
					if not alive2() then return end
					if #badges == 0 then UI.text(list, "This game has no badges.", 14, { color = T.sub }) end
					for _, b in ipairs(badges) do
						local c = UI.card(list, 10)
						local icon = UI.image(c, UI.thumb("BadgeIcon", b.id, 150), UDim2.fromOffset(110, 110), { BackgroundTransparency = 1 })
						icon.ScaleType = Enum.ScaleType.Fit
						UI.text(c, b.name, 16, { bold = true })
						if b.desc ~= "" then UI.text(c, b.desc, 13, { color = T.sub }) end
						statRow(App, c, "Rarity", string.format("%.1f%%", (b.rate or 0) * 100))
						statRow(App, c, "Won Yesterday", UI.fmt(b.yesterday))
						statRow(App, c, "Won Ever", UI.fmt(b.awarded))
					end
				end)
			elseif tab == "store" then
				UI.sectionHeader(root, "Passes for this game")
				local list = UI.block(root)
				UI.list(8).Parent = list
				App.load(list, function(alive2)
					local passes = App.api("passes", g.id) or {}
					if not alive2() then return end
					if #passes == 0 then UI.text(list, "This game doesn't sell any passes.", 14, { color = T.sub }) end
					for _, p in ipairs(passes) do
						local c = UI.card(list, 8)
						c:FindFirstChildOfClass("UIListLayout"):Destroy()
						c.AutomaticSize = Enum.AutomaticSize.None
						c.Size = UDim2.new(1, 0, 0, 76)
						new("ImageLabel", { BackgroundTransparency = 1, Image = UI.thumb("GamePass", p.id, 150), Size = UDim2.fromOffset(60, 60), Parent = c })
						new("TextLabel", { BackgroundTransparency = 1, Text = p.name, Font = T.fontBold, TextSize = 15, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(70, 4), Size = UDim2.new(1, -150, 0, 20), Parent = c })
						new("TextLabel", { BackgroundTransparency = 1, Text = p.forSale and p.price and (UI.fmt(p.price) .. " Robux") or "Off sale", Font = T.font, TextSize = 14,
							TextColor3 = Color3.fromRGB(2, 160, 80), TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(70, 28), Size = UDim2.new(1, -150, 0, 18), Parent = c })
						if p.forSale then
							local buy = UI.button(c, "Buy", function()
								local ok = pcall(function() MarketplaceService:PromptGamePassPurchase(player, p.id) end)
								if not ok then App.toast("Buy this pass inside its game.") end
							end, { color = T.play, size = UDim2.fromOffset(64, 30) })
							buy.AnchorPoint = Vector2.new(1, 0.5)
							buy.Position = UDim2.new(1, 0, 0.5, 0)
						end
					end
				end)
			elseif tab == "leaderboards" then
				UI.sectionHeader(root, "Most-Won Badges")
				local list = UI.card(root, 10)
				App.load(list, function(alive2)
					local badges = App.api("badges", g.id) or {}
					if not alive2() then return end
					table.sort(badges, function(a, b) return (a.awarded or 0) > (b.awarded or 0) end)
					if #badges == 0 then UI.text(list, "No leaderboard for this game yet.", 14, { color = T.sub }) end
					for i, b in ipairs(badges) do
						if i > 25 then break end
						statRow(App, list, i .. ".  " .. b.name, UI.fmt(b.awarded))
					end
				end)
			else -- servers
				UI.text(root, "Roblox doesn't let one game list another game's servers. You can join the best open server, or a friend who's playing.", 14, { color = T.sub })
				UI.button(root, "Join a Server", function()
					App.toast("Joining " .. g.name .. "...")
					local ok, err = App.api("play", g.id)
					if not ok then App.toast(tostring(err)) end
				end, { color = T.play })
				UI.sectionHeader(root, "Friends in this game")
				local list = UI.block(root)
				UI.list(6).Parent = list
				App.load(list, function(alive2)
					local ok, friends = pcall(function() return player:GetFriendsOnline(200) end)
					if not alive2() then return end
					local n = 0
					for _, f in ipairs(ok and friends or {}) do
						if f.PlaceId == g.placeId and f.GameId then
							n = n + 1
							local c = UI.card(list, 8)
							c:FindFirstChildOfClass("UIListLayout"):Destroy()
							c.AutomaticSize = Enum.AutomaticSize.None
							c.Size = UDim2.new(1, 0, 0, 56)
							new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(210, 210, 210), Image = UI.thumb("AvatarHeadShot", f.VisitorId, 150), Size = UDim2.fromOffset(40, 40), Parent = c }, { UI.corner(20) })
							new("TextLabel", { BackgroundTransparency = 1, Text = f.DisplayName or f.UserName, Font = T.fontBold, TextSize = 15, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left,
								Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -120, 1, 0), Parent = c })
							local j = UI.button(c, "Join", function() App.api("joinFriend", f.PlaceId, f.GameId, g.id) end, { color = T.play, size = UDim2.fromOffset(60, 30) })
							j.AnchorPoint = Vector2.new(1, 0.5)
							j.Position = UDim2.new(1, 0, 0.5, 0)
						end
					end
					if n == 0 then UI.text(list, "None of your friends are in this game right now.", 14, { color = T.sub }) end
				end)
			end
		end)
	end,
}

---------------------------------------------------------------- Search
P.search = {
	title = "Search", section = "games",
	build = function(App, root, params)
		local T = App.T
		local kind = params.kind or ((params.from == "catalog" and "catalog") or (params.from == "friends" and "people") or "games")
		local q = params.q or ""
		UI.tabs(root, { { "games", "Games" }, { "people", "People" }, { "catalog", "Catalog" }, { "groups", "Groups" } }, kind, function(k)
			App.go("search", { kind = k, q = q }, "replace")
		end)
		local box = UI.textbox(root, "Search " .. kind, q, { size = UDim2.new(1, 0, 0, 36) })
		box.FocusLost:Connect(function(enter)
			if enter and box.Text ~= "" then
				if kind == "catalog" then App.go("catalog", { q = box.Text }, "replace")
				elseif kind == "groups" then App.go("groups", { q = box.Text }, "replace")
				else App.go("search", { kind = kind, q = box.Text }, "replace") end
			end
		end)
		if q == "" then
			UI.text(root, "Type and press Enter.", 14, { color = T.sub })
			return
		end
		local out = UI.block(root)
		if kind == "people" then
			UI.list(6).Parent = out
			App.load(out, function(alive)
				local id = App.api("userId", q)
				if not alive() then return end
				if not id then UI.text(out, "No player is named \"" .. q .. "\". Use their exact username.", 14, { color = T.sub }) return end
				App.go("profile", { id = id }, "replace")
			end)
		else
			UI.list(8).Parent = out
			local grid = UI.block(out)
			UI.grid(UDim2.fromOffset(104, 166), 8).Parent = grid
			local token, count, more = nil, 0, nil
			local function loadPage()
				if more then more.Visible = false end
				App.load(out, function(alive)
					local list, nextToken = App.api("searchGames", q, token)
					if not alive() then return end
					for _, g in ipairs(App.filterGames(list or {})) do count = count + 1 gameTile(App, grid, g) end
					token = nextToken
					if count == 0 and not token then UI.text(out, "No games found" .. (App.state.showNewer and "." or " from " .. App.versionInfo().label .. " or earlier."), 14, { color = T.sub }) end
					if token then
						more = UI.button(out, "Load More", loadPage, { ghost = true })
					end
				end)
			end
			loadPage()
		end
	end,
}

return P
