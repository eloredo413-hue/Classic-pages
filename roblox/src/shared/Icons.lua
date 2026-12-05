-- Classic Hub: icons.
-- With Config.IconSheet set, icons come from one uploaded sprite sheet of Material Design
-- icons (assets/icons-sheet.png, 10 x 10 cells of 96 px, white). Otherwise the same icons are drawn from IconShapes.lua.
-- The order of LIST must match tools/make-icons.js.

local Config = require(script.Parent.Config)
local Shapes = require(script.Parent.IconShapes)

local Icons = {}

Icons.CELL = 96
Icons.COLS = 10

-- { name, emoji (unused now; kept for reference) }
Icons.LIST = {
	{ "home", "🏠" }, { "games", "🎮" }, { "avatar", "🧍" }, { "friends", "👥" }, { "more", "⋯" },
	{ "search", "🔍" }, { "refresh", "⟳" }, { "back", "‹" }, { "menu", "☰" }, { "settings", "⚙" },
	{ "catalog", "🛒" }, { "inventory", "🎒" }, { "groups", "🏛" }, { "rules", "📋" }, { "promo", "📣" },
	{ "club", "🔨" }, { "star", "★" }, { "star_outline", "☆" }, { "thumb_up", "👍" }, { "thumb_down", "👎" },
	{ "play", "▶" }, { "left", "‹" }, { "right", "›" }, { "expand", "▾" }, { "coin", "🪙" },
	{ "history", "🕘" }, { "clothing", "👕" }, { "body", "🧍" }, { "face", "🙂" }, { "hat", "🎩" },
	{ "fullscreen", "⛶" }, { "bell", "🔔" }, { "chat", "💬" }, { "logout", "⎋" }, { "leaderboard", "🏆" },
	{ "mail", "✉" }, { "palette", "🎨" }, { "close", "✕" }, { "check", "✓" }, { "profile", "👤" },
	{ "gamepad", "🎮" }, { "brush", "🖌" }, { "people_add", "➕" }, { "badge", "🏅" }, { "music", "🎵" },
	{ "lock", "🔒" }, { "info", "ℹ" }, { "shirt", "👔" }, { "pants", "👖" }, { "hair", "💇" },
}

local index = {}
for i, e in ipairs(Icons.LIST) do index[e[1]] = i end

function Icons.has(name) return index[name] ~= nil end

-- Fill an ImageLabel/ImageButton (or a TextLabel fallback) with an icon.
-- Returns a GuiObject sized `size` px, coloured `color`.
function Icons.make(name, size, color)
	local i = index[name] or 1
	local own = Config.IconImages and Config.IconImages[name]
	if own and own ~= 0 then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromOffset(size, size)
		img.Image = "rbxassetid://" .. tostring(own)
		img.ScaleType = Enum.ScaleType.Fit
		img.Name = "Icon_" .. name
		return img
	end
	if Config.IconSheet and Config.IconSheet ~= 0 then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromOffset(size, size)
		img.Image = "rbxassetid://" .. tostring(Config.IconSheet)
		img.ImageRectSize = Vector2.new(Icons.CELL, Icons.CELL)
		img.ImageRectOffset = Vector2.new(((i - 1) % Icons.COLS) * Icons.CELL, math.floor((i - 1) / Icons.COLS) * Icons.CELL)
		img.ImageColor3 = color or Color3.new(1, 1, 1)
		img.ScaleType = Enum.ScaleType.Fit
		img.Name = "Icon_" .. name
		return img
	end
	-- built-in: Material icon drawn from rectangles (IconShapes.lua), no upload needed
	local data = Shapes[name]
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(size, size)
	f.Name = "Icon_" .. name
	if not data then return f end
	local g = Shapes.GRID
	for rect in data:gmatch("[^;]+") do
		local x, y, w, h, l = rect:match("(%d+),(%d+),(%d+),(%d+),(%d+)")
		local r = Instance.new("Frame")
		r.BorderSizePixel = 0
		r.BackgroundColor3 = color or Color3.new(1, 1, 1)
		r.BackgroundTransparency = (l == "2") and 0 or 0.55
		r.Position = UDim2.fromScale(tonumber(x) / g, tonumber(y) / g)
		r.Size = UDim2.fromScale(tonumber(w) / g, tonumber(h) / g)
		r.Parent = f
	end
	return f
end

return Icons
