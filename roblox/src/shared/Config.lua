-- Classic Hub: settings you can change.
-- Everything here is optional; the hub works with the defaults.

local Config = {}

-- Name shown in the header and the launch screen.
Config.HubName = "Classic Hub"

-- Shown on the launch screen and in Settings so you can tell which update you are playing.
Config.Build = "Update 9"

-- Your own logo (an uploaded image's asset id, e.g. 1234567890). 0 = the built-in "C" mark.
Config.LogoImage = 0

-- Icon sheet: upload assets/icons-sheet.png (Material Design icons, Apache 2.0) to Roblox
-- once, then paste its image asset id here. 0 = draw the built-in icons from shapes.
Config.IconSheet = 0

-- Your own uploaded images for single icons, by icon name (see Icons.lua LIST for names).
-- Images listed here are shown in their own colours (not tinted). Any icon not listed
-- uses the sheet above or the built-in shapes.
-- Example: home = 1234567890, games = 1234567891,
Config.IconImages = {
}

-- Settings a new player starts with.
Config.DefaultVersion = "L2017"   -- see Theme.lua for the list (E2013 ... L2017)
Config.DefaultShell = "Android"   -- "iOS", "Android" or "Xbox"

-- Hub Music (Settings > Hub Music). Add audio you uploaded or are allowed to use.
-- Example: { name = "Lobby", id = 1234567890 }
Config.Music = {
}

-- Promo codes for this hub (Settings > More > Promocodes). Codes are not case-sensitive.
-- title:   a title shown on the player's profile in this hub
-- badgeId: (optional) a badge from YOUR experience to award
Config.PromoCodes = {
	CLASSIC = { title = "Classic Fan", message = "You unlocked the \"Classic Fan\" title!" },
	THROWBACK2016 = { title = "Time Traveler", message = "You unlocked the \"Time Traveler\" title!" },
}

-- Badges from YOUR experience to show under "Player Badges" on profiles (badge ids).
Config.HubBadges = {
}

-- Community mirror used for public web APIs that games can't call on roblox.com directly.
Config.ApiHost = "roproxy.com"

return Config
