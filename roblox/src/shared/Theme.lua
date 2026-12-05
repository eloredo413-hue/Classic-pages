-- Classic Hub: site versions (Early 2013 ... Late 2017), UI shells and their looks.

local Theme = {}

local function hex(h)
	return Color3.fromRGB(tonumber(h:sub(2, 3), 16), tonumber(h:sub(4, 5), 16), tonumber(h:sub(6, 7), 16))
end
Theme.hex = hex

-- part: 1 = Early (Jan-Apr), 2 = Mid (May-Aug), 3 = Late (Sep-Dec)
Theme.Versions = {
	{ key = "E2013", label = "Early 2013", year = 2013, part = 1 },
	{ key = "L2013", label = "Late 2013", year = 2013, part = 3 },
	{ key = "E2014", label = "Early 2014", year = 2014, part = 1 },
	{ key = "L2014", label = "Late 2014", year = 2014, part = 3 },
	{ key = "M2015", label = "Mid 2015", year = 2015, part = 2 },
	{ key = "L2015", label = "Late 2015", year = 2015, part = 3 },
	{ key = "E2016", label = "Early 2016", year = 2016, part = 1 },
	{ key = "M2016", label = "Mid 2016", year = 2016, part = 2 },
	{ key = "L2016", label = "Late 2016", year = 2016, part = 3 },
	{ key = "E2017", label = "Early 2017", year = 2017, part = 1 },
	{ key = "L2017", label = "Late 2017", year = 2017, part = 3 },
}
-- Only the Android shell is used (like the recording).
Theme.Shells = { { key = "Android", label = "Mobile (Android)" } }

function Theme.version(key)
	for _, v in ipairs(Theme.Versions) do
		if v.key == key then return v end
	end
	return Theme.Versions[#Theme.Versions]
end

-- "2016-05-12T..." -> year, month
function Theme.parseDate(iso)
	if type(iso) ~= "string" then return nil end
	local y, m = iso:match("^(%d%d%d%d)%-(%d%d)")
	if not y then return nil end
	return tonumber(y), tonumber(m)
end

local function partOfMonth(m)
	if m <= 4 then return 1 elseif m <= 8 then return 2 end
	return 3
end

-- Label like "Early 2016" for a date, used on game thumbnails.
function Theme.periodLabel(iso)
	local y, m = Theme.parseDate(iso)
	if not y then return "" end
	return ({ "Early ", "Mid ", "Late " })[partOfMonth(m)] .. y
end

-- Was something created on or before the end of this site version?
function Theme.existedBy(iso, versionKey)
	local y, m = Theme.parseDate(iso)
	if not y then return true end
	local v = Theme.version(versionKey)
	if y ~= v.year then return y < v.year end
	return partOfMonth(m) <= v.part
end

-- Is a date inside one version's period (used by the Games "Version" filter)?
function Theme.inPeriod(iso, versionKey)
	local y, m = Theme.parseDate(iso)
	if not y then return false end
	local v = Theme.version(versionKey)
	if y ~= v.year then return false end
	local p = partOfMonth(m)
	if v.year <= 2014 then -- 2013/2014 only have Early and Late: Early covers Jan-Aug
		return (v.part == 1 and p <= 2) or (v.part == 3 and p == 3)
	end
	return p == v.part
end

-- Look of each version. Colours measured from the recording (Mid 2015 - Late 2017, Android).
local base = {
	font = Enum.Font.SourceSans, fontBold = Enum.Font.SourceSansBold, fontLight = Enum.Font.SourceSansLight,
	bg = hex("#e3e3e3"), card = hex("#ffffff"), text = hex("#191919"), sub = hex("#757575"), line = hex("#dcdcdc"),
	link = hex("#00a2ff"), play = hex("#00c06d"), playText = hex("#ffffff"), button = hex("#04b3e6"),
	tabBg = hex("#f9f9f9"), tabIdle = hex("#b8b8b8"), tabActive = hex("#0071be"), headerText = hex("#ffffff"),
	header = hex("#0072bc"), corner = 3, cardStroke = false, gloss = false, uppercaseTabs = true, logo = true,
}
local function style(over)
	local s = {}
	for k, v in pairs(base) do s[k] = v end
	for k, v in pairs(over) do s[k] = v end
	return s
end

-- 2015 (and Early 2016) colour each section's header; tab icons are black with a coloured underline.
local SECTION_2015 = {
	home = hex("#0072bc"), games = hex("#51b362"), catalog = hex("#51b362"), avatar = hex("#e79b50"),
	friends = hex("#4a99eb"), profile = hex("#4a99eb"), more = hex("#000000"), settings = hex("#0072bc"),
	groups = hex("#000000"), inventory = hex("#000000"),
}

function Theme.style(versionKey)
	local v = Theme.version(versionKey)
	if v.year == 2013 then
		return style({
			family = 2013, nav = "tabs", tabs = { "home", "games", "friends", "more" }, header = hex("#1d4f8c"), header2 = hex("#123864"), gloss = true,
			font = Enum.Font.Arimo, fontBold = Enum.Font.ArimoBold, fontLight = Enum.Font.Arimo, bg = hex("#d4d4d4"), cardStroke = true,
			line = hex("#b5b5b5"), link = hex("#1b5fae"), button = hex("#2a6cbc"), play = hex("#3c9c32"), corner = 4,
			avatarTab = "Character", tabActive = hex("#1d4f8c"),
		})
	elseif v.year == 2014 then
		return style({
			family = 2014, nav = "tabs", tabs = { "home", "games", "friends", "more" }, header = hex("#2b72c2"), bg = hex("#ebebeb"),
			cardStroke = true, line = hex("#d0d0d0"), link = hex("#2b72c2"), button = hex("#2b72c2"), avatarTab = "Character",
			tabActive = hex("#2b72c2"),
		})
	elseif v.year == 2015 or (v.year == 2016 and v.part == 1) then
		return style({
			family = (v.year == 2015) and 2015 or 2016, colorTabs = true, nav = "tabs", sectionColors = SECTION_2015,
			tabs = { "home", "games", "friends", "more" }, avatarTab = "Character", tabIdle = hex("#000000"), bg = hex("#f2f2f2"),
		})
	elseif v.year == 2016 then
		return style({ family = 2016, nav = "tabs", tabs = { "home", "games", "avatar", "more" }, avatarTab = "Avatar" })
	end
	-- 2017: same blue, no logo in the header
	return style({ family = 2017, nav = "tabs", tabs = { "home", "games", "avatar", "more" }, avatarTab = "Avatar", logo = false, bg = hex("#e1e1e1") })
end

-- Header colour for a page (2015 colours each section).
function Theme.headerFor(st, section)
	if st.sectionColors and st.sectionColors[section] then return st.sectionColors[section] end
	return st.header
end

-- Xbox shell palette
Theme.Xbox = {
	bg = hex("#0c2a52"), bg2 = hex("#123c72"), tile = hex("#1b4f8f"), tileHi = hex("#2f78c8"),
	text = hex("#ffffff"), sub = hex("#a9c2e3"), header = hex("#0a2140"),
}

return Theme
