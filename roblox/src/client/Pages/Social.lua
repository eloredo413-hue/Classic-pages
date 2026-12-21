-- Classic Hub pages: Friends, Profile, Groups, a group's page.

local Players = game:GetService("Players")
local GroupService = game:GetService("GroupService")
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local new = UI.new

local P = {}
local player = Players.LocalPlayer

local function rowCard(App, parent, image, title, sub, height)
	local T = App.T
	local c = UI.card(parent, 8)
	c:FindFirstChildOfClass("UIListLayout"):Destroy()
	c.AutomaticSize = Enum.AutomaticSize.None
	c.Size = UDim2.new(1, 0, 0, height or 60)
	new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(215, 215, 215), Image = image, Size = UDim2.fromOffset((height or 60) - 16, (height or 60) - 16), Parent = c }, { UI.corner(((height or 60) - 16) / 2) })
	new("TextLabel", { BackgroundTransparency = 1, Text = title, Font = T.fontBold, TextSize = 15, TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(height or 60, 4), Size = UDim2.new(1, -(height or 60) - 80, 0, 18), Parent = c })
	if sub then
		new("TextLabel", { BackgroundTransparency = 1, Text = sub, Font = T.font, TextSize = 13, TextColor3 = T.sub, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(height or 60, 24), Size = UDim2.new(1, -(height or 60) - 80, 0, 16), Parent = c })
	end
	return c
end
P._rowCard = rowCard

local function sideButton(c, text, color, fn)
	local b = UI.button(c, text, fn, { color = color, size = UDim2.fromOffset(70, 30), textSize = 14 })
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, 0, 0.5, 0)
	return b
end

local function clickable(gui, fn)
	local b = new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, -80, 1, 0), ZIndex = gui.ZIndex + 1, Parent = gui })
	b.Activated:Connect(fn)
	return b
end

---------------------------------------------------------------- Friends
local function allFriends(userId)
	local out = {}
	local pages = Players:GetFriendsAsync(userId)
	for _ = 1, 4 do
		for _, f in ipairs(pages:GetCurrentPage()) do table.insert(out, f) end
		if pages.IsFinished then break end
		pages:AdvanceToNextPageAsync()
	end
	return out
end

P.friends = {
	title = "Friends", section = "friends",
	build = function(App, root, params)
		local T = App.T
		local tab = params.tab or "friends"
		UI.text(root, "My Friends", 26, { light = true })
		UI.tabs(root, { { "friends", "Friends" }, { "following", "Following" }, { "followers", "Followers" }, { "requests", "Requests" } }, tab, function(k)
			App.go("friends", { tab = k }, "replace")
		end)
		local body = UI.block(root)
		UI.list(8).Parent = body
		if tab == "friends" then
			App.load(body, function(alive)
				local list = allFriends(player.UserId)
				local onlineOk, online = pcall(function() return player:GetFriendsOnline(200) end)
				if not alive() then return end
				local where = {}
				for _, o in ipairs(onlineOk and online or {}) do where[o.VisitorId] = o end
				table.sort(list, function(a, b)
					local ao, bo = where[a.Id] and 1 or 0, where[b.Id] and 1 or 0
					if ao ~= bo then return ao > bo end
					return (a.DisplayName or a.Username) < (b.DisplayName or b.Username)
				end)
				UI.text(body, "Friends (" .. #list .. ")", 20, { light = true })
				if #list == 0 then
					local e = new("TextLabel", { BackgroundColor3 = Color3.fromRGB(200, 200, 200), Text = "No Results Found", Font = T.font, TextSize = 14, TextColor3 = T.sub,
						Size = UDim2.new(1, 0, 0, 40), LayoutOrder = UI.nextOrder(), Parent = body })
					UI.corner(2).Parent = e
				end
				for _, f in ipairs(list) do
					local o = where[f.Id]
					local status = "Offline"
					if o then
						status = ((o.LocationType == 4 or o.LocationType == 1) and o.LastLocation) and ("Playing " .. o.LastLocation) or "Online"
					end
					local c = rowCard(App, body, UI.thumb("AvatarHeadShot", f.Id, 150), f.DisplayName or f.Username, status)
					clickable(c, function() App.go("profile", { id = f.Id }) end)
					if o and (o.LocationType == 4 or o.LocationType == 1) and o.PlaceId and o.GameId then
						sideButton(c, "Join", T.play, function()
							App.toast("Joining " .. (f.DisplayName or f.Username) .. "...")
							local ok, err = App.api("joinFriend", o.PlaceId, o.GameId)
							if not ok then App.toast("Couldn't join: " .. tostring(err)) end
						end)
					end
					new("Frame", { BackgroundColor3 = o and Color3.fromRGB(2, 183, 87) or Color3.fromRGB(180, 180, 180), Position = UDim2.fromOffset(38, 38), Size = UDim2.fromOffset(12, 12), ZIndex = 3, Parent = c }, { UI.corner(6), UI.stroke(Color3.new(1, 1, 1), 2) })
				end
			end)
		elseif tab == "following" or tab == "followers" then
			App.load(body, function(alive)
				local u = App.api("user", player.UserId)
				if not alive() then return end
				local n = u and (tab == "following" and u.followings or u.followers)
				UI.text(body, (tab == "following" and "Following" or "Followers") .. " (" .. (n and UI.fmt(n) or "?") .. ")", 20, { light = true })
				UI.text(body, "Roblox only shares the full " .. tab .. " list with the Roblox app, so the hub shows the count.", 14, { color = T.sub })
			end)
		else -- requests: send requests to people in this server
			UI.text(body, "Incoming friend requests show up in the Roblox app. You can send requests to people here:", 14, { color = T.sub })
			UI.sectionHeader(body, "People in this server")
			local any = false
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player then
					any = true
					local c = rowCard(App, body, UI.thumb("AvatarHeadShot", p.UserId, 150), p.DisplayName, "@" .. p.Name)
					clickable(c, function() App.go("profile", { id = p.UserId }) end)
					local isFriend = false
					pcall(function() isFriend = player:IsFriendsWith(p.UserId) end)
					if isFriend then
						sideButton(c, "Friends", Color3.fromRGB(160, 160, 160), function() end)
					else
						sideButton(c, "Add", T.button, function()
							local ok = pcall(function() player:RequestFriendship(p) end)
							App.toast(ok and ("Friend request sent to " .. p.DisplayName .. ".") or "Couldn't send a request right now.")
						end)
					end
				end
			end
			if not any then UI.text(body, "Nobody else is here yet. Invite friends to the hub!", 14, { color = T.sub }) end
		end
	end,
}

---------------------------------------------------------------- Profile
P.profile = {
	title = "Profile", section = "profile", underMore = true,
	build = function(App, root, params)
		local T = App.T
		local id = tonumber(params.id) or player.UserId
		local tab = params.tab or "about"
		App.load(root, function(alive)
			local u, err = App.api("user", id)
			if not alive() then return end
			if not u then error(err or "Couldn't load this profile.", 0) end
			local top = UI.card(root, 14)
			local hs = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 110), LayoutOrder = UI.nextOrder(), Parent = top })
			new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(230, 230, 230), Image = UI.thumb("AvatarHeadShot", id, 150), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.fromOffset(100, 100), Parent = hs }, { UI.corner(50), UI.stroke(T.line, 2) })
			UI.text(top, u.displayName, 26, { light = true })
			UI.text(top, "@" .. u.name .. (u.title and ("  ·  " .. u.title) or ""), 13, { color = T.sub })
			local status = (id == player.UserId) and App.state.status or ""
			if status ~= "" then UI.text(top, "\"" .. status .. "\"", 14, { color = T.sub }) end
			local counts = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = UI.nextOrder(), Parent = top })
			UI.list(0, Enum.FillDirection.Horizontal).Parent = counts
			for i, c in ipairs({ { "Friends", u.friends }, { "Followers", u.followers }, { "Following", u.followings } }) do
				local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1 / 3, 0, 1, 0), LayoutOrder = i, Parent = counts })
				new("TextLabel", { BackgroundTransparency = 1, Text = c[1], Font = T.font, TextSize = 13, TextColor3 = T.sub, Size = UDim2.new(1, 0, 0, 16), Parent = f })
				new("TextLabel", { BackgroundTransparency = 1, Text = c[2] and UI.fmt(c[2]) or "-", Font = T.font, TextSize = 18, TextColor3 = T.link, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 20), Parent = f })
			end
			if id ~= player.UserId then
				local inServer = Players:GetPlayerByUserId(id)
				local isFriend = false
				pcall(function() isFriend = player:IsFriendsWith(id) end)
				if inServer and not isFriend then
					UI.button(top, "Add Friend", function()
						local ok = pcall(function() player:RequestFriendship(inServer) end)
						App.toast(ok and "Friend request sent." or "Couldn't send a request right now.")
					end)
				elseif isFriend then
					UI.text(top, "You're friends", 14, { color = T.play, bold = true })
				end
			else
				UI.button(top, "Edit Profile", function() App.go("settings", { tab = "profile" }) end, { ghost = true })
			end

			UI.tabs(root, { { "about", "About" }, { "creations", "Creations" }, { "groups", "Groups" } }, tab, function(k)
				App.go("profile", { id = id, tab = k }, "replace")
			end)
			if tab == "about" then
				UI.sectionHeader(root, "About")
				local a = UI.card(root, 10)
				UI.text(a, u.about ~= "" and u.about or "This player hasn't written anything yet.", 14, { color = u.about ~= "" and T.text or T.sub })
				UI.text(a, "Joined " .. require(script.Parent:WaitForChild("Games"))._dateText(u.created), 13, { color = T.sub })
				UI.sectionHeader(root, "Avatar")
				local av = UI.card(root, 6)
				local img = UI.image(av, UI.thumb("Avatar", id, 420), UDim2.new(1, 0, 0, 260), { BackgroundTransparency = 1 })
				img.ScaleType = Enum.ScaleType.Fit
				local badges = App.api("hubBadges", id) or {}
				if not alive() then return end
				if #badges > 0 then
					UI.sectionHeader(root, "Player Badges (" .. #badges .. ")")
					local g = UI.block(root)
					UI.grid(UDim2.fromOffset(80, 80), 8).Parent = g
					for _, b in ipairs(badges) do
						new("ImageLabel", { BackgroundColor3 = T.card, Image = UI.thumb("BadgeIcon", b.id, 150), LayoutOrder = UI.nextOrder(), Parent = g })
					end
				end
			elseif tab == "creations" then
				local list = UI.block(root)
				UI.grid(UDim2.fromOffset(104, 150), 8).Parent = list
				local games = App.api("creations", id) or {}
				if not alive() then return end
				local G = require(script.Parent:WaitForChild("Games"))
				local n = 0
				for _, g in ipairs(games) do
					if App.visible(g) then
						n = n + 1
						local t = G._gameTile(App, list, g)
						for _, d in ipairs(t:GetDescendants()) do
							if d:IsA("TextLabel") and d.Text:find("Playing") then d.Text = UI.fmt(g.visits) .. " Visits" end
						end
					end
				end
				if n == 0 then UI.text(root, "No public games from this period.", 14, { color = T.sub }) end
			else
				local list = UI.block(root)
				UI.list(6).Parent = list
				local ok, groups = pcall(function() return GroupService:GetGroupsAsync(id) end)
				if not alive() then return end
				if not ok or #groups == 0 then UI.text(list, "Not in any groups.", 14, { color = T.sub }) end
				for _, g in ipairs(ok and groups or {}) do
					local c = rowCard(App, list, UI.thumb("GroupIcon", g.Id, 150), g.Name, g.Rank and g.Role or "")
					clickable(c, function() App.go("group", { id = g.Id }) end)
				end
			end
		end)
	end,
}

---------------------------------------------------------------- Groups
P.groups = {
	title = "Groups", section = "groups", underMore = true,
	build = function(App, root, params)
		local T = App.T
		local q = params.q or ""
		local bar = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = UI.nextOrder(), Parent = root })
		local box = UI.textbox(bar, "Search all groups", q, { size = UDim2.new(1, -80, 1, 0) })
		local go = UI.button(bar, "Search", function() App.go("groups", { q = box.Text }, "replace") end, { size = UDim2.fromOffset(72, 32), textSize = 14 })
		go.Position = UDim2.new(1, -72, 0, 0)
		box.FocusLost:Connect(function(enter) if enter then App.go("groups", { q = box.Text }, "replace") end end)
		local list = UI.block(root)
		UI.list(6).Parent = list
		if q ~= "" then
			UI.sectionHeader(list, "Results for \"" .. q .. "\"")
			App.load(list, function(alive)
				local res = App.api("groupSearch", q) or {}
				if not alive() then return end
				if #res == 0 then UI.text(list, "No groups found.", 14, { color = T.sub }) end
				for _, g in ipairs(res) do
					local c = rowCard(App, list, UI.thumb("GroupIcon", g.id, 150), g.name, UI.fmt(g.members) .. " Members")
					clickable(c, function() App.go("group", { id = g.id }) end)
				end
			end)
		else
			UI.sectionHeader(list, "My Groups")
			App.load(list, function(alive)
				local ok, groups = pcall(function() return GroupService:GetGroupsAsync(player.UserId) end)
				if not alive() then return end
				if not ok or #groups == 0 then UI.text(list, "You aren't in any groups yet. Search above to find one.", 14, { color = T.sub }) end
				for _, g in ipairs(ok and groups or {}) do
					local c = rowCard(App, list, UI.thumb("GroupIcon", g.Id, 150), g.Name, g.Role)
					clickable(c, function() App.go("group", { id = g.Id }) end)
				end
				local cr = UI.card(list, 12)
				UI.text(cr, "Want your own group?", 16, { bold = true })
				UI.text(cr, "Groups are created on Roblox. Open the Roblox app or website and go to Groups > Create.", 14, { color = T.sub })
			end)
		end
	end,
}

P.group = {
	title = "Group", section = "groups", underMore = true,
	build = function(App, root, params)
		local T = App.T
		local id = tonumber(params.id)
		App.load(root, function(alive)
			local info = GroupService:GetGroupInfoAsync(id)
			local inGroup, role = false, nil
			pcall(function() inGroup = player:IsInGroup(id) role = player:GetRoleInGroup(id) end)
			if not alive() then return end
			local c = UI.card(root, 12)
			local emb = UI.image(c, UI.thumb("GroupIcon", id, 420), UDim2.fromOffset(150, 150), { BackgroundTransparency = 1 })
			emb.ScaleType = Enum.ScaleType.Fit
			UI.text(c, info.Name, 24, { light = true })
			if info.Owner then
				local o = UI.text(c, "Owned by <font color=\"#" .. T.link:ToHex() .. "\">" .. info.Owner.Name .. "</font>", 14, { rich = true, color = T.sub })
				o.Active = true
				o.InputBegan:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then App.go("profile", { id = info.Owner.Id }) end
				end)
			end
			if inGroup then
				UI.text(c, "You're a member: " .. tostring(role), 14, { color = T.play, bold = true })
			else
				UI.button(c, "Join Group", function()
					local ok, err = pcall(function() GroupService:PromptJoinAsync(id) end)
					if ok then App.render() else App.toast("Join this group on Roblox: " .. tostring(err)) end
				end, { color = T.play })
			end
			UI.sectionHeader(root, "Description")
			local d = UI.card(root, 10)
			UI.text(d, (info.Description and info.Description ~= "") and info.Description or "No description.", 14)
			if info.Roles then
				UI.sectionHeader(root, "Ranks")
				local r = UI.card(root, 10)
				for _, role2 in ipairs(info.Roles) do
					require(script.Parent:WaitForChild("Games"))._statRow(App, r, role2.Name, "Rank " .. tostring(role2.Rank))
				end
			end
		end)
	end,
}

return P
