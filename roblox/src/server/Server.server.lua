-- Classic Hub: server.
-- Loads real game, user and group data from Roblox's public web APIs, saves each player's
-- settings, applies avatar changes and teleports players to real games.
-- Needs: Game Settings > Security > "Allow HTTP Requests" and "Allow Third Party Teleports".

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BadgeService = game:GetService("BadgeService")

local Shared = ReplicatedStorage:WaitForChild("ClassicShared")
local Config = require(Shared:WaitForChild("Config"))

local remotes = Instance.new("Folder")
remotes.Name = "ClassicRemotes"
local Api = Instance.new("RemoteFunction")
Api.Name = "Api"
Api.Parent = remotes
local Push = Instance.new("RemoteEvent")
Push.Name = "Push"
Push.Parent = remotes
remotes.Parent = ReplicatedStorage

---------------------------------------------------------------- web requests
local cache = {}
local function api(host, path, ttl)
	local url = "https://" .. host .. "." .. Config.ApiHost .. path
	local hit = cache[url]
	if hit and os.clock() - hit.t < (ttl or 60) then return hit.v end
	local ok, res = pcall(HttpService.GetAsync, HttpService, url)
	if not ok then
		warn("[ClassicHub] request failed:", url, res)
		if hit then return hit.v end
		error("Couldn't reach Roblox (" .. host .. "). Is \"Allow HTTP Requests\" on?", 0)
	end
	local v = HttpService:JSONDecode(res)
	cache[url] = { t = os.clock(), v = v }
	return v
end

local function chunks(list, n)
	local out, cur = {}, {}
	for _, x in ipairs(list) do
		table.insert(cur, x)
		if #cur == n then table.insert(out, cur) cur = {} end
	end
	if #cur > 0 then table.insert(out, cur) end
	return out
end

---------------------------------------------------------------- games
local games = {}      -- universeId -> game table
local sorts = {}      -- sortId -> { t, ids }
local sessionId = HttpService:GenerateGUID(false)

local function loadDetails(ids)
	local need = {}
	for _, id in ipairs(ids) do
		local g = games[id]
		if not g or not g.created then table.insert(need, id) end
	end
	local parts = chunks(need, 50)
	local left = #parts
	for _, part in ipairs(parts) do task.spawn(function()
		local list = table.concat(part, ",")
		local okD, d = pcall(api, "games", "/v1/games?universeIds=" .. list, 600)
		if okD and d.data then
			for _, x in ipairs(d.data) do
				local g = games[x.id] or { id = x.id }
				g.placeId = x.rootPlaceId
				g.name = x.name
				g.desc = x.description or ""
				g.created = x.created
				g.visits = x.visits or 0
				g.favs = x.favoritedCount or 0
				g.maxPlayers = x.maxPlayers or 0
				g.genre = x.genre_l1 or x.genre or "All"
				g.playing = x.playing or g.playing or 0
				if x.creator then
					g.creator = x.creator.name
					g.creatorType = x.creator.type
					g.creatorId = x.creator.id
				end
				games[x.id] = g
			end
		end
		local okV, v = pcall(api, "games", "/v1/games/votes?universeIds=" .. list, 600)
		if okV and v.data then
			for _, x in ipairs(v.data) do
				local g = games[x.id]
				if g then g.up = x.upVotes or 0 g.down = x.downVotes or 0 end
			end
		end
		left = left - 1
	end) end
	local waited = 0
	while left > 0 and waited < 60 do task.wait(0.2) waited = waited + 0.2 end
end

-- Remember what a list/search entry tells us about a game.
local function noteGame(x)
	local id = x.universeId
	if not id then return nil end
	local g = games[id] or { id = id }
	g.placeId = x.rootPlaceId or g.placeId
	g.name = x.name or g.name
	g.playing = x.playerCount or g.playing or 0
	g.up = x.totalUpVotes or g.up or 0
	g.down = x.totalDownVotes or g.down or 0
	games[id] = g
	return id
end

-- The big pool: every game list Roblox's explore pages offer, plus searches that also find
-- older games. Refreshed every 15 minutes.
local KEYWORDS = {
	"classic", "obby", "tycoon", "roleplay", "simulator", "hangout", "horror", "fighting", "racing", "town and city",
	"adventure", "survival", "sword fight", "building", "natural disaster", "murder mystery", "prison", "hide and seek",
	"pizza", "theme park", "zombie", "military", "parkour", "cafe", "school", "superhero", "pirate", "space",
	"fps", "minigames", "escape", "work at", "elevator", "disaster", "ninja", "wild west", "island", "battle",
	-- older styles of game, so the early site versions have more to show
	"paintball", "capture the flag", "brickbattle", "laser tag", "sword", "crossroads", "happy home", "build to survive",
	"speed run", "plane crazy", "car crushers", "lumber", "mining", "base wars", "rocket", "trade", "1x1x1x1", "gun",
	"glass bridge", "cops and robbers", "hotel", "restaurant", "ski", "airport", "zombie rush", "doomspire", "retro",
}
local pool = { ids = {}, t = -1e9, busy = false }
local sortList = {}

local function refreshPool()
	if pool.busy then
		while pool.busy do task.wait(0.5) end
		return
	end
	pool.busy = true
	local ok, err = pcall(function()
		local ids, seen = {}, {}
		local function add(id) if id and not seen[id] then seen[id] = true table.insert(ids, id) end end
		local token, newSorts = nil, {}
		for _ = 1, 6 do
			local path = "/explore-api/v1/get-sorts?sessionId=" .. sessionId .. "&device=phone&country=all"
			if token then path = path .. "&sortsPageToken=" .. HttpService:UrlEncode(token) end
			local okS, d = pcall(api, "apis", path, 900)
			if not okS then break end
			for _, srt in ipairs(d.sorts or {}) do
				if srt.contentType == "Games" and srt.games and #srt.games > 0 then
					local list = {}
					for _, x in ipairs(srt.games) do
						local id = noteGame(x)
						if id then table.insert(list, id) add(id) end
					end
					sorts[srt.sortId] = { t = os.clock(), ids = list }
					table.insert(newSorts, { id = srt.sortId, name = srt.sortDisplayName or srt.sortId })
				end
			end
			token = d.nextSortsPageToken
			if not token or token == "" then break end
		end
		if #newSorts > 0 then sortList = newSorts end
		local left = #KEYWORDS
		for _, kw in ipairs(KEYWORDS) do
			task.spawn(function()
				local tok
				for _ = 1, 2 do -- two pages per word: older games are often further down
					local path = "/search-api/omni-search?searchQuery=" .. HttpService:UrlEncode(kw) .. "&sessionId=" .. sessionId .. "&pageType=all"
					if tok then path = path .. "&pageToken=" .. HttpService:UrlEncode(tok) end
					local okQ, d = pcall(api, "apis", path, 3600)
					if not okQ then break end
					for _, grp in ipairs(d.searchResults or {}) do
						for _, x in ipairs(grp.contents or {}) do add(noteGame(x)) end
					end
					tok = d.nextPageToken
					if type(tok) ~= "string" or tok == "" then break end
				end
				left = left - 1
			end)
		end
		local waited = 0
		while left > 0 and waited < 60 do task.wait(0.25) waited = waited + 0.25 end
		loadDetails(ids)
		pool.ids = ids
		pool.t = os.clock()
	end)
	pool.busy = false
	if not ok then warn("[ClassicHub] pool:", err) end
end

local function ensurePool()
	if os.clock() - pool.t > 900 or #pool.ids == 0 then refreshPool() end
end

local function getSort(sortId)
	ensurePool()
	local s = sorts[sortId]
	if s then return s.ids end
	local ok, d = pcall(api, "apis", "/explore-api/v1/get-sort-content?sessionId=" .. sessionId .. "&sortId=" .. HttpService:UrlEncode(sortId) .. "&device=phone&country=all", 300)
	local ids = {}
	if ok and d.games then
		for _, x in ipairs(d.games) do table.insert(ids, noteGame(x)) end
	end
	loadDetails(ids)
	sorts[sortId] = { t = os.clock(), ids = ids }
	return ids
end

-- What the client needs for lists (no long descriptions).
local function slim(g)
	return { id = g.id, placeId = g.placeId, name = g.name, playing = g.playing, up = g.up, down = g.down, created = g.created,
		creator = g.creator, creatorType = g.creatorType, creatorId = g.creatorId, visits = g.visits, favs = g.favs, genre = g.genre }
end

local function pack(ids)
	local out = {}
	for _, id in ipairs(ids) do
		local g = games[id]
		if g and g.created then table.insert(out, slim(g)) end
	end
	return out
end

---------------------------------------------------------------- saved settings
local store
pcall(function() store = DataStoreService:GetDataStore("ClassicHub_v1") end)
local profiles = {}
local dirty = {}

local function defaults()
	return {
		version = Config.DefaultVersion, shell = Config.DefaultShell, recent = {}, status = "",
		titles = {}, codes = {}, music = false, track = 1, showNewer = false,
	}
end

local function loadProfile(plr)
	local data
	if store then
		local ok, v = pcall(store.GetAsync, store, "u" .. plr.UserId)
		if ok then data = v end
	end
	local p = defaults()
	if type(data) == "table" then
		for k, v in pairs(data) do p[k] = v end
	end
	profiles[plr] = p
	return p
end

local function saveProfile(plr)
	local p = profiles[plr]
	if not (store and p and dirty[plr]) then return end
	dirty[plr] = nil
	pcall(store.SetAsync, store, "u" .. plr.UserId, p)
end

Players.PlayerAdded:Connect(function(plr)
	loadProfile(plr)
	plr.CharacterAdded:Connect(function(char)
		char.Archivable = true -- lets the client copy it into the avatar preview
	end)
end)
for _, plr in ipairs(Players:GetPlayers()) do
	loadProfile(plr)
	if plr.Character then plr.Character.Archivable = true end
end
Players.PlayerRemoving:Connect(function(plr)
	saveProfile(plr)
	profiles[plr] = nil
end)
task.spawn(function()
	while true do
		task.wait(60)
		for plr in pairs(dirty) do saveProfile(plr) end
	end
end)
game:BindToClose(function()
	for plr in pairs(profiles) do saveProfile(plr) end
end)

local SAVE_KEYS = { bottomLift = "string", version = "string", shell = "string", status = "string", music = "boolean", track = "number", showNewer = "boolean" }

---------------------------------------------------------------- avatar
local DESC_STRINGS = { "HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShouldersAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory" }
local DESC_NUMBERS = { "Shirt", "Pants", "GraphicTShirt", "Face", "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }
local DESC_COLORS = { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }

local function descToTable(d)
	local t = {}
	for _, k in ipairs(DESC_STRINGS) do t[k] = d[k] end
	for _, k in ipairs(DESC_NUMBERS) do t[k] = d[k] end
	for _, k in ipairs(DESC_COLORS) do t[k] = d[k] end
	return t
end

local function tableToDesc(t, base)
	local d = base and base:Clone() or Instance.new("HumanoidDescription")
	for _, k in ipairs(DESC_STRINGS) do
		local v = t[k]
		if type(v) == "string" and v:match("^[%d,]*$") and #v < 400 then d[k] = v end
	end
	for _, k in ipairs(DESC_NUMBERS) do
		local v = t[k]
		if type(v) == "number" and v >= 0 then d[k] = math.floor(v) end
	end
	for _, k in ipairs(DESC_COLORS) do
		if typeof(t[k]) == "Color3" then d[k] = t[k] end
	end
	return d
end

---------------------------------------------------------------- actions
local A = {}
local lastCall = {}

function A.init(plr)
	local p = profiles[plr] or loadProfile(plr)
	return p
end

function A.save(plr, key, value)
	local p = profiles[plr]
	if not p or SAVE_KEYS[key] ~= typeof(value) then return false end
	if key == "status" then value = value:sub(1, 120) end
	p[key] = value
	dirty[plr] = true
	return true
end

function A.sort(plr, sortId)
	return pack(getSort(tostring(sortId or "top-playing-now")))
end

-- Every game in the pool, for the Games filters, sorting and "Most Visited" / "Newest" / "Oldest".
function A.allGames(plr)
	ensurePool()
	return pack(pool.ids)
end

function A.sortList(plr)
	ensurePool()
	return sortList
end

-- Search all of Roblox (one page per call; pass back the token for more).
function A.searchGames(plr, query, token)
	query = tostring(query or ""):sub(1, 60)
	local path = "/search-api/omni-search?searchQuery=" .. HttpService:UrlEncode(query) .. "&sessionId=" .. sessionId .. "&pageType=all"
	if type(token) == "string" and token ~= "" then path = path .. "&pageToken=" .. HttpService:UrlEncode(token) end
	local d = api("apis", path, 300)
	local ids = {}
	for _, grp in ipairs(d.searchResults or {}) do
		for _, x in ipairs(grp.contents or {}) do
			local id = noteGame(x)
			if id then table.insert(ids, id) end
		end
	end
	loadDetails(ids)
	return pack(ids), d.nextPageToken
end

function A.game(plr, universeId)
	universeId = tonumber(universeId)
	if not universeId then return nil end
	if not games[universeId] then games[universeId] = { id = universeId } end
	loadDetails({ universeId })
	local okV, v = pcall(api, "games", "/v1/games?universeIds=" .. universeId, 30)
	if okV and v.data and v.data[1] then games[universeId].playing = v.data[1].playing or 0 end
	return games[universeId]
end

function A.badges(plr, universeId)
	local d = api("badges", "/v1/universes/" .. tonumber(universeId) .. "/badges?limit=50&sortOrder=Asc", 600)
	local out = {}
	for _, b in ipairs(d.data or {}) do
		local st = b.statistics or {}
		table.insert(out, { id = b.id, name = b.displayName or b.name, desc = b.displayDescription or b.description or "",
			awarded = st.awardedCount or 0, yesterday = st.pastDayAwardedCount or 0, rate = st.winRatePercentage or 0, enabled = b.enabled })
	end
	return out
end

function A.passes(plr, universeId)
	local d = api("apis", "/game-passes/v1/universes/" .. tonumber(universeId) .. "/game-passes?passView=Full&pageSize=50", 600)
	local out = {}
	for _, x in ipairs(d.gamePasses or {}) do
		table.insert(out, { id = x.id, name = x.displayName or x.name, price = x.price, forSale = x.isForSale, desc = x.displayDescription or x.description or "" })
	end
	return out
end

function A.user(plr, userId)
	userId = tonumber(userId)
	local u = api("users", "/v1/users/" .. userId, 600)
	local function count(path)
		local ok, d = pcall(api, "friends", "/v1/users/" .. userId .. path, 600)
		return ok and d.count or nil
	end
	return {
		id = u.id, name = u.name, displayName = u.displayName, about = u.description or "", created = u.created,
		friends = count("/friends/count"), followers = count("/followers/count"), followings = count("/followings/count"),
		title = (function()
			for _, p in ipairs(Players:GetPlayers()) do
				if p.UserId == userId and profiles[p] then return profiles[p].titles[1] end
			end
			return nil
		end)(),
	}
end

function A.creations(plr, userId)
	local d = api("games", "/v2/users/" .. tonumber(userId) .. "/games?limit=25&sortOrder=Desc", 600)
	local out = {}
	for _, x in ipairs(d.data or {}) do
		table.insert(out, { id = x.id, name = x.name, created = x.created, visits = x.placeVisits or 0, placeId = x.rootPlace and x.rootPlace.id })
	end
	return out
end

function A.hubBadges(plr, userId)
	local out = {}
	for _, id in ipairs(Config.HubBadges) do
		local okI, info = pcall(BadgeService.GetBadgeInfoAsync, BadgeService, id)
		local okH, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, tonumber(userId), id)
		if okI and okH and has then table.insert(out, { id = id, name = info.Name, desc = info.Description }) end
	end
	return out
end

function A.groupSearch(plr, keyword)
	keyword = tostring(keyword or ""):sub(1, 50)
	if #keyword < 2 then return {} end
	local d = api("groups", "/v1/groups/search?keyword=" .. HttpService:UrlEncode(keyword) .. "&limit=25", 300)
	local out = {}
	for _, x in ipairs(d.data or {}) do
		table.insert(out, { id = x.id, name = x.name, members = x.memberCount or 0, desc = x.description or "" })
	end
	return out
end

function A.userId(plr, name)
	local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, tostring(name):sub(1, 30))
	if ok then return id end
	return nil
end

local function remember(plr, g)
	local p = profiles[plr]
	if not p or not g then return end
	local r = {}
	table.insert(r, { id = g.id, placeId = g.placeId, name = g.name })
	for _, x in ipairs(p.recent) do
		if x.id ~= g.id and #r < 12 then table.insert(r, x) end
	end
	p.recent = r
	dirty[plr] = true
	saveProfile(plr) -- save now: the player is about to leave
end

function A.play(plr, universeId)
	local g = A.game(plr, universeId)
	if not g or not g.placeId then return false, "Couldn't find that game." end
	remember(plr, g)
	local ok, err = pcall(function() TeleportService:TeleportAsync(g.placeId, { plr }) end)
	if not ok then return false, "Teleport failed: " .. tostring(err) end
	return true
end

function A.joinFriend(plr, placeId, jobId, universeId)
	placeId = tonumber(placeId)
	if not placeId or type(jobId) ~= "string" then return false end
	if universeId then pcall(function() remember(plr, A.game(plr, universeId)) end) end
	local ok, err = pcall(function() TeleportService:TeleportToPlaceInstance(placeId, jobId, plr) end)
	if not ok then return false, tostring(err) end
	return true
end

function A.getAvatar(plr)
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	return descToTable(hum:GetAppliedDescription())
end

function A.applyAvatar(plr, t)
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if not hum or type(t) ~= "table" then return false end
	local now = os.clock()
	if lastCall[plr] and now - lastCall[plr] < 0.4 then task.wait(0.4) end
	lastCall[plr] = os.clock()
	local d = tableToDesc(t, hum:GetAppliedDescription())
	local ok, err = pcall(function() hum:ApplyDescription(d) end)
	if not ok then return false, tostring(err) end
	return true, descToTable(hum:GetAppliedDescription())
end

function A.resetAvatar(plr)
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	local ok, d = pcall(Players.GetHumanoidDescriptionFromUserId, Players, plr.UserId)
	if not ok then return false end
	pcall(function() hum:ApplyDescription(d) end)
	return true, descToTable(hum:GetAppliedDescription())
end

function A.redeem(plr, code)
	code = tostring(code or ""):upper():gsub("%s", "")
	local p = profiles[plr]
	local c = Config.PromoCodes[code]
	if not c then return false, "That code isn't valid." end
	if p.codes[code] then return false, "You already redeemed this code." end
	p.codes[code] = true
	if c.title then table.insert(p.titles, 1, c.title) end
	if c.badgeId then pcall(BadgeService.AwardBadge, BadgeService, plr.UserId, c.badgeId) end
	dirty[plr] = true
	return true, c.message or "Code redeemed!"
end

Api.OnServerInvoke = function(plr, action, ...)
	local f = A[action]
	if not f then return { ok = false, err = "Unknown action" } end
	local res = table.pack(pcall(f, plr, ...))
	if not res[1] then
		warn("[ClassicHub]", action, res[2])
		return { ok = false, err = tostring(res[2]) }
	end
	return { ok = true, v = res[2], v2 = res[3] }
end

-- Warm up the game pool so the first Home page is quick.
task.spawn(ensurePool)
