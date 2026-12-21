-- Classic Hub pages: Avatar editor, Catalog, catalog item, Inventory.
-- Uses Roblox's AvatarEditorService: real catalog search, your real inventory (after you allow it),
-- try-on in the hub, and "Save" through Roblox's own confirmation prompt.

local Players = game:GetService("Players")
local AvatarEditorService = game:GetService("AvatarEditorService")
local MarketplaceService = game:GetService("MarketplaceService")
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local new = UI.new

local P = {}
local player = Players.LocalPlayer

---------------------------------------------------------------- item kinds
-- key, label, icon, Enum.AvatarAssetType name, HumanoidDescription field, multi (comma list)
local KINDS = {
	{ "hats", "Hats", "hat", "Hat", "HatAccessory", true },
	{ "hair", "Hair", "hair", "HairAccessory", "HairAccessory", true },
	{ "faceacc", "Face Accessories", "face", "FaceAccessory", "FaceAccessory", true },
	{ "neck", "Neck", "hat", "NeckAccessory", "NeckAccessory", true },
	{ "shoulder", "Shoulder", "hat", "ShoulderAccessory", "ShouldersAccessory", true },
	{ "front", "Front", "hat", "FrontAccessory", "FrontAccessory", true },
	{ "back", "Back", "hat", "BackAccessory", "BackAccessory", true },
	{ "waist", "Waist", "hat", "WaistAccessory", "WaistAccessory", true },
	{ "shirts", "Shirts", "shirt", "Shirt", "Shirt", false },
	{ "pants", "Pants", "pants", "Pants", "Pants", false },
	{ "tshirts", "T-Shirts", "clothing", "TShirt", "GraphicTShirt", false },
	{ "faces", "Faces", "face", "Face", "Face", false },
	{ "heads", "Heads", "body", "Head", "Head", false },
}
local KIND = {}
for _, k in ipairs(KINDS) do KIND[k[1]] = { key = k[1], label = k[2], icon = k[3], assetType = k[4], field = k[5], multi = k[6] } end
P._KINDS = KINDS

local BODY = { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }
local BODY_LABEL = { HeadColor = "Head", TorsoColor = "Torso", LeftArmColor = "Left Arm", RightArmColor = "Right Arm", LeftLegColor = "Left Leg", RightLegColor = "Right Leg" }
local SKIN = {
	"#5a3c2b", "#7c5133", "#a0785a", "#cc8e69", "#eab89d", "#4a3b31", "#69472e", "#b08e3e", "#c6a46c", "#d7c59a",
	"#8f6a63", "#a34b4b", "#da867a", "#ffc9c9", "#ff98dc", "#3c5aa8", "#6d9ed9", "#b4d2e4", "#84b6c2", "#5b9a5a",
	"#a1c48c", "#f2f3f3", "#a3a2a5", "#636262", "#1b2a35", "#f5cd30", "#fdea8d", "#e29b40", "#c4281c", "#6b327c",
}

---------------------------------------------------------------- avatar state shared by pages
local A = { desc = nil, recent = {}, invAllowed = nil }
P._A = A

local function hasId(list, id)
	for x in tostring(list or ""):gmatch("%d+") do if tonumber(x) == id then return true end end
	return false
end
local function wearing(id, kind)
	if not A.desc or not kind then return false end
	local v = A.desc[kind.field]
	if kind.multi then return hasId(v, id) end
	return v == id
end

local function ensureDesc(App)
	if not A.desc then
		A.desc = App.api("getAvatar")
	end
	return A.desc
end

-- Rebuild the 3D preview from your character.
local previews = {}
local function refreshPreviews()
	for vp, cam in pairs(previews) do
		if not vp.Parent then
			previews[vp] = nil
		else
			local wm = vp:FindFirstChildOfClass("WorldModel")
			wm:ClearAllChildren()
			local char = player.Character
			if char then pcall(function() char.Archivable = true end) end
			if char then
				local ok, clone = pcall(function() return char:Clone() end)
				if ok and clone then
					for _, d in ipairs(clone:GetDescendants()) do
						if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") then d:Destroy() end
					end
					local hrp = clone:FindFirstChild("HumanoidRootPart")
					if hrp then
						for _, p in ipairs(clone:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true end end
						clone:PivotTo(CFrame.new(0, 3, 0) * CFrame.Angles(0, math.rad(180) + (vp:GetAttribute("Yaw") or 0), 0))
					end
					clone.Parent = wm
					cam.CFrame = CFrame.lookAt(Vector3.new(0, 4, -10.5), Vector3.new(0, 3, 0))
				end
			end
		end
	end
end
P._refreshPreviews = refreshPreviews

local function preview(App, parent, height)
	local T = App.T
	local vp = new("ViewportFrame", {
		BackgroundColor3 = Color3.fromRGB(242, 242, 242), Size = UDim2.new(1, 0, 0, height), LayoutOrder = UI.nextOrder(), Parent = parent,
		Ambient = Color3.fromRGB(170, 170, 170), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1, 1),
	})
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(205, 205, 205)), Parent = vp })
	-- floor disc like the recording's stage
	new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86),
		Size = UDim2.new(0.55, 0, 0, 34), ZIndex = 0, Parent = vp }, { UI.corner(200) })
	new("WorldModel", { Parent = vp })
	local cam = new("Camera", { FieldOfView = 40, Parent = vp })
	vp.CurrentCamera = cam
	previews[vp] = cam
	-- drag to turn
	local drag
	vp.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = i.Position.X end
	end)
	vp.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			vp:SetAttribute("Yaw", (vp:GetAttribute("Yaw") or 0) + (i.Position.X - drag) * 0.015)
			drag = i.Position.X
			local m = vp:FindFirstChildOfClass("WorldModel"):FindFirstChildOfClass("Model")
			if m then m:PivotTo(CFrame.new(0, 3, 0) * CFrame.Angles(0, math.rad(180) + vp:GetAttribute("Yaw"), 0)) end
		end
	end)
	vp.InputEnded:Connect(function() drag = nil end)
	vp.Active = true
	refreshPreviews()
	return vp
end
P._preview = preview

local busy = false
local function apply(App, changes, after)
	if busy then return end
	busy = true
	local t = table.clone(ensureDesc(App) or {})
	for k, v in pairs(changes) do t[k] = v end
	local ok, newDesc = App.api("applyAvatar", t)
	busy = false
	if ok then
		A.desc = newDesc or t
		task.delay(0.35, refreshPreviews)
		task.delay(1.2, refreshPreviews)
	else
		App.toast("Couldn't change your avatar: " .. tostring(newDesc))
	end
	if after then after() end
end

local function toggleItem(App, id, kind, name, after)
	ensureDesc(App)
	if not A.desc then App.toast("Your character hasn't loaded yet.") return end
	local changes = {}
	if kind.multi then
		local ids = {}
		local on = hasId(A.desc[kind.field], id)
		for x in tostring(A.desc[kind.field] or ""):gmatch("%d+") do
			if tonumber(x) ~= id then table.insert(ids, x) end
		end
		if not on then table.insert(ids, tostring(id)) end
		changes[kind.field] = table.concat(ids, ",")
	else
		changes[kind.field] = (A.desc[kind.field] == id) and 0 or id
	end
	table.insert(A.recent, 1, { id = id, kind = kind.key, name = name })
	if #A.recent > 30 then table.remove(A.recent) end
	apply(App, changes, after)
end
P._toggleItem = toggleItem
P._KIND = KIND

local function saveToRoblox(App)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local d = hum:FindFirstChildOfClass("HumanoidDescription")
	d = d and d:Clone() or Instance.new("HumanoidDescription")
	for k, v in pairs(A.desc or {}) do pcall(function() d[k] = v end) end
	local ok, err = pcall(function() AvatarEditorService:PromptSaveAvatar(d, hum.RigType) end)
	if not ok then App.toast("Couldn't open the save prompt: " .. tostring(err)) return end
	task.spawn(function()
		local result = AvatarEditorService.PromptSaveAvatarCompleted:Wait()
		if result == Enum.AvatarPromptResult.Success then App.toast("Saved to your Roblox avatar!")
		elseif result == Enum.AvatarPromptResult.PermissionDenied then App.toast("Save cancelled.")
		else App.toast("Roblox couldn't save that look. Items you don't own can't be saved.") end
	end)
end

---------------------------------------------------------------- loading item lists
local function searchCatalog(kind, keyword, sort)
	local params = CatalogSearchParams.new()
	params.SearchKeyword = keyword or ""
	params.AssetTypes = { Enum.AvatarAssetType[kind.assetType] }
	pcall(function() params.SortType = sort or Enum.CatalogSortType.Relevance end)
	pcall(function() params.IncludeOffSale = false end)
	local pages = AvatarEditorService:SearchCatalog(params)
	return pages:GetCurrentPage(), pages
end
P._searchCatalog = searchCatalog

local function askInventory()
	if A.invAllowed then return true end
	local ok = pcall(function() AvatarEditorService:PromptAllowInventoryReadAccess() end)
	if not ok then return false end
	local result = AvatarEditorService.PromptAllowInventoryReadAccessCompleted:Wait()
	A.invAllowed = result == Enum.AvatarPromptResult.Success
	return A.invAllowed
end
P._askInventory = askInventory

local function inventory(kind)
	local pages = AvatarEditorService:GetInventory({ Enum.AvatarAssetType[kind.assetType] })
	return pages:GetCurrentPage(), pages
end
P._inventory = inventory

---------------------------------------------------------------- item tile (green corner = wearing)
local function itemTile(App, parent, id, name, kind, onTap, size)
	local T = App.T
	size = size or 76
	local on = wearing(id, kind)
	local b = new("TextButton", { BackgroundColor3 = T.card, Text = "", AutoButtonColor = true, Size = UDim2.fromOffset(size, size), LayoutOrder = UI.nextOrder(), Parent = parent,
		Activated = onTap })
	UI.corner(2).Parent = b
	UI.stroke(on and Color3.fromRGB(2, 183, 87) or T.line, on and 2 or 1).Parent = b
	new("ImageLabel", { BackgroundTransparency = 1, Image = UI.thumb("Asset", id, 150), Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), Parent = b })
	if on then
		local corner = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(22, 22), ClipsDescendants = true, Parent = b })
		new("Frame", { BackgroundColor3 = Color3.fromRGB(2, 183, 87), BorderSizePixel = 0, Rotation = 45, Position = UDim2.fromOffset(4, -15), Size = UDim2.fromOffset(30, 30), Parent = corner })
	end
	return b
end

---------------------------------------------------------------- Avatar page
local function categoryBar(App, parent, current, onPick)
	local T = App.T
	local s = UI.hscroll(parent, 44)
	s.BackgroundTransparency = 0
	s.BackgroundColor3 = T.card
	UI.pad(4, 6).Parent = s
	local cats = { { "recent", "Recent", "history" } }
	for _, k in ipairs(KINDS) do table.insert(cats, { k[1], k[2], k[3] }) end
	table.insert(cats, { "skin", "Skin Tone", "palette" })
	for i, c in ipairs(cats) do
		local on = c[1] == current
		local b = UI.iconButton(s, c[3], 24, on and Color3.new(1, 1, 1) or T.sub, function() onPick(c[1]) end, { LayoutOrder = i })
		b.Size = UDim2.fromOffset(36, 36)
		if on then b.BackgroundTransparency = 0 b.BackgroundColor3 = Color3.fromRGB(246, 136, 6) UI.corner(18).Parent = b end
	end
	return s
end

local function avatarModern(App, root, params)
	local T = App.T
	local cat = params.cat or "recent"
	local src = params.src or "mine"
	preview(App, root, 230)
	local tools = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = UI.nextOrder(), Parent = root })
	UI.list(6, Enum.FillDirection.Horizontal).Parent = tools
	UI.button(tools, "Save to Roblox", function() saveToRoblox(App) end, { color = T.play, size = UDim2.new(0.5, -3, 1, 0), textSize = 14 })
	UI.button(tools, "Reset", function()
		local ok, d = App.api("resetAvatar")
		if ok then A.desc = d task.delay(0.4, refreshPreviews) App.toast("Back to your saved Roblox avatar.") end
	end, { ghost = true, size = UDim2.new(0.5, -3, 1, 0), textSize = 14 })
	categoryBar(App, root, cat, function(k) App.go("avatar", { cat = k, src = src }, "replace") end)

	if cat == "skin" then
		UI.text(root, "SKIN TONE", 13, { color = T.sub })
		local grid = UI.block(root)
		UI.grid(UDim2.fromOffset(52, 52), 10).Parent = grid
		local cur = A.desc and A.desc.HeadColor
		for _, h in ipairs(SKIN) do
			local c = App.Theme.hex(h)
			local b = new("TextButton", { BackgroundColor3 = c, Text = "", AutoButtonColor = true, LayoutOrder = UI.nextOrder(), Parent = grid,
				Activated = function()
					local ch = {}
					for _, p in ipairs(BODY) do ch[p] = c end
					apply(App, ch, function() App.render() end)
				end }, { UI.corner(26) })
			if cur and (cur.R - c.R) ^ 2 + (cur.G - c.G) ^ 2 + (cur.B - c.B) ^ 2 < 0.0005 then UI.stroke(T.link, 3).Parent = b end
		end
		return
	end

	if cat == "recent" then
		UI.text(root, "RECENT", 13, { color = T.sub })
		local grid = UI.block(root)
		UI.grid(UDim2.fromOffset(76, 76), 8).Parent = grid
		ensureDesc(App)
		-- what you're wearing now, then what you tried this visit
		local seen, n = {}, 0
		local function add(id, kind)
			if seen[id] or id == 0 then return end
			seen[id] = true
			n = n + 1
			itemTile(App, grid, id, "", kind, function() toggleItem(App, id, kind, "", App.render) end)
		end
		for _, k in ipairs(KINDS) do
			local kind = KIND[k[1]]
			local v = A.desc and A.desc[kind.field]
			if kind.multi then
				for x in tostring(v or ""):gmatch("%d+") do add(tonumber(x), kind) end
			elseif type(v) == "number" and v > 0 then add(v, kind) end
		end
		for _, r in ipairs(A.recent) do add(r.id, KIND[r.kind]) end
		if n == 0 then UI.text(root, "Pick a category above to start dressing up.", 14, { color = T.sub }) end
		return
	end

	local kind = KIND[cat]
	UI.tabs(root, { { "mine", "My " .. kind.label }, { "shop", "Try from Catalog" } }, src, function(k) App.go("avatar", { cat = cat, src = k }, "replace") end)
	local grid = UI.block(root)
	UI.grid(UDim2.fromOffset(76, 76), 8).Parent = grid
	App.load(root, function(alive)
		ensureDesc(App)
		local items
		if src == "mine" then
			if not askInventory() then
				if alive() then UI.text(root, "Allow the hub to see your inventory to list your items here. You can still try items from the catalog.", 14, { color = T.sub }) end
				return
			end
			items = inventory(kind)
		else
			items = searchCatalog(kind, "", Enum.CatalogSortType.MostFavorited)
		end
		if not alive() then return end
		for _, it in ipairs(items or {}) do
			local id = it.AssetId or it.Id
			if id then itemTile(App, grid, id, it.Name, kind, function() toggleItem(App, id, kind, it.Name, App.render) end) end
		end
		if #(items or {}) == 0 then UI.text(root, "Nothing here yet.", 14, { color = T.sub }) end
	end)
end

-- 2013-2015: the older "Character Customizer" layout with Wear / Remove buttons and body colours.
local function avatarClassic(App, root, params)
	local T = App.T
	local cat = params.cat or "hats"
	UI.text(root, "Character Customizer", 24, { light = T.family >= 2015, bold = T.family < 2015 })
	preview(App, root, 220)
	local tools = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = UI.nextOrder(), Parent = root })
	UI.list(6, Enum.FillDirection.Horizontal).Parent = tools
	UI.button(tools, "Save to Roblox", function() saveToRoblox(App) end, { color = T.play, size = UDim2.new(0.5, -3, 1, 0), textSize = 14 })
	UI.button(tools, "Reset", function()
		local ok, d = App.api("resetAvatar")
		if ok then A.desc = d task.delay(0.4, refreshPreviews) end
	end, { ghost = true, size = UDim2.new(0.5, -3, 1, 0), textSize = 14 })

	-- category links like the old site: Hats  T-Shirts  Shirts  Pants ...
	local links = UI.block(root)
	UI.grid(UDim2.fromOffset(84, 22), 4).Parent = links
	for _, k in ipairs(KINDS) do
		local on = k[1] == cat
		local b = new("TextButton", { BackgroundColor3 = on and T.link or T.card, Text = k[2], Font = T.font, TextSize = 13, TextColor3 = on and Color3.new(1, 1, 1) or T.link,
			LayoutOrder = UI.nextOrder(), Parent = links, Activated = function() App.go("avatar", { cat = k[1] }, "replace") end })
		UI.corner(2).Parent = b
	end
	local kind = KIND[cat]

	local function list(title)
		UI.sectionHeader(root, title)
		local g = UI.block(root)
		UI.grid(UDim2.fromOffset(96, 132), 8).Parent = g
		return g
	end
	local function entry(grid, id, name, label, color)
		local f = new("Frame", { BackgroundColor3 = T.card, LayoutOrder = UI.nextOrder(), Parent = grid }, { UI.corner(2), UI.stroke(T.line) })
		new("ImageLabel", { BackgroundTransparency = 1, Image = UI.thumb("Asset", id, 150), Position = UDim2.fromOffset(13, 4), Size = UDim2.fromOffset(70, 70), Parent = f })
		local b = new("TextButton", { BackgroundColor3 = color, Text = label, Font = T.fontBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(4, 78), Size = UDim2.new(1, -8, 0, 20), Parent = f,
			Activated = function() toggleItem(App, id, kind, name, App.render) end })
		UI.corner(2).Parent = b
		new("TextLabel", { BackgroundTransparency = 1, Text = name or "", Font = T.font, TextSize = 12, TextColor3 = T.link, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(4, 100), Size = UDim2.new(1, -8, 0, 30), Parent = f })
	end

	local wearingGrid = list("Wearing")
	local wardrobe = list("Wardrobe")
	App.load(root, function(alive)
		ensureDesc(App)
		local v = A.desc and A.desc[kind.field]
		local any = false
		if kind.multi then
			for x in tostring(v or ""):gmatch("%d+") do entry(wearingGrid, tonumber(x), "", "Remove", Color3.fromRGB(0, 116, 189)) any = true end
		elseif type(v) == "number" and v > 0 then entry(wearingGrid, v, "", "Remove", Color3.fromRGB(0, 116, 189)) any = true end
		if not any then UI.text(wearingGrid, "Nothing", 13, { color = T.sub }) end
		local items = {}
		if askInventory() then items = inventory(kind) end
		if #items == 0 then items = searchCatalog(kind, "", Enum.CatalogSortType.MostFavorited) end
		if not alive() then return end
		for _, it in ipairs(items) do
			local id = it.AssetId or it.Id
			if id and not wearing(id, kind) then entry(wardrobe, id, it.Name, "Wear", Color3.fromRGB(2, 160, 80)) end
		end
	end)

	-- Colors: tap a body part, then a colour
	UI.sectionHeader(root, "Colors")
	UI.text(root, "Click a body part to change its color:", 13, { color = T.sub })
	local partPick = params.part or "TorsoColor"
	local parts = UI.block(root)
	UI.grid(UDim2.fromOffset(104, 28), 4).Parent = parts
	for _, p in ipairs(BODY) do
		local c = A.desc and A.desc[p] or Color3.fromRGB(200, 200, 200)
		local on = p == partPick
		local b = new("TextButton", { BackgroundColor3 = c, Text = BODY_LABEL[p], Font = on and T.fontBold or T.font, TextSize = 13,
			TextColor3 = (c.R + c.G + c.B > 1.6) and Color3.new(0, 0, 0) or Color3.new(1, 1, 1), LayoutOrder = UI.nextOrder(), Parent = parts,
			Activated = function() App.go("avatar", { cat = cat, part = p }, "replace") end })
		UI.stroke(on and T.link or T.line, on and 3 or 1).Parent = b
	end
	local pal = UI.block(root)
	UI.grid(UDim2.fromOffset(30, 30), 4).Parent = pal
	for _, h in ipairs(SKIN) do
		local c = App.Theme.hex(h)
		new("TextButton", { BackgroundColor3 = c, Text = "", LayoutOrder = UI.nextOrder(), Parent = pal,
			Activated = function() apply(App, { [partPick] = c }, App.render) end }, { UI.stroke(T.line) })
	end
end

P.avatar = {
	title = "Avatar", section = "avatar",
	build = function(App, root, params)
		if App.T.family <= 2015 then avatarClassic(App, root, params) else avatarModern(App, root, params) end
	end,
}

---------------------------------------------------------------- Catalog
local CAT_OPTIONS = {
	{ "featured", "Featured" }, { "allacc", "All Accessories" }, { "hats", "Hats" }, { "hair", "Hair" }, { "faces", "Faces" },
	{ "faceacc", "Face Accessories" }, { "neck", "Neck" }, { "shoulder", "Shoulder" }, { "front", "Front" }, { "back", "Back" },
	{ "waist", "Waist" }, { "shirts", "Shirts" }, { "pants", "Pants" }, { "tshirts", "T-Shirts" }, { "heads", "Heads" },
	{ "gear", "Gear" }, { "packages", "Packages" },
}
local SORT_OPTIONS = {}
for _, o in ipairs({ { "Relevance", "Relevance" }, { "MostFavorited", "Most Favorited" }, { "Bestselling", "Bestselling" },
	{ "RecentlyCreated", "Recently Created" }, { "RecentlyUpdated", "Recently Updated" }, { "PriceLowToHigh", "Price (Low to High)" },
	{ "PriceHighToLow", "Price (High to Low)" } }) do
	if pcall(function() return Enum.CatalogSortType[o[1]] end) then table.insert(SORT_OPTIONS, o) end
end

local function priceText(it)
	local p = it.Price or it.LowestPrice
	if p == nil then return "Off sale" end
	if p == 0 then return "Free" end
	return UI.fmt(p)
end

local function catalogParams(cat, q, sort)
	local params = CatalogSearchParams.new()
	params.SearchKeyword = q or ""
	pcall(function() params.SortType = Enum.CatalogSortType[sort] end)
	pcall(function() params.IncludeOffSale = false end)
	local acc = { Enum.AvatarAssetType.Hat, Enum.AvatarAssetType.HairAccessory, Enum.AvatarAssetType.FaceAccessory, Enum.AvatarAssetType.NeckAccessory,
		Enum.AvatarAssetType.ShoulderAccessory, Enum.AvatarAssetType.FrontAccessory, Enum.AvatarAssetType.BackAccessory, Enum.AvatarAssetType.WaistAccessory }
	if cat == "featured" then
		pcall(function() params.CategoryFilter = Enum.CatalogCategoryFilter.Featured end)
		params.AssetTypes = acc
	elseif cat == "allacc" then
		params.AssetTypes = acc
	elseif cat == "gear" then
		params.AssetTypes = { Enum.AvatarAssetType.Gear }
	elseif cat == "packages" then
		params.BundleTypes = { Enum.BundleType.BodyParts }
	else
		params.AssetTypes = { Enum.AvatarAssetType[KIND[cat].assetType] }
	end
	return params
end

local function catalogRow(App, list, it)
	local T = App.T
	local bundle = it.ItemType == "Bundle"
	local row = new("TextButton", { BackgroundColor3 = T.card, AutoButtonColor = true, Text = "", Size = UDim2.new(1, 0, 0, 90), LayoutOrder = UI.nextOrder(), Parent = list,
		Activated = function() App.go("item", { id = it.Id, bundle = bundle }) end })
	new("Frame", { BackgroundColor3 = T.line, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), Parent = row })
	new("ImageLabel", { BackgroundTransparency = 1, Image = UI.thumb(bundle and "BundleThumbnail" or "Asset", it.Id, 150), Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(80, 80), Parent = row })
	new("TextLabel", { BackgroundTransparency = 1, Text = it.Name or "?", Font = T.fontBold, TextSize = 15, TextColor3 = T.link, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(100, 12), Size = UDim2.new(1, -110, 0, 18), Parent = row })
	new("TextLabel", { BackgroundTransparency = 1, Text = (it.Description and it.Description ~= "") and it.Description or ("By " .. tostring(it.CreatorName or "?")), Font = T.font, TextSize = 13,
		TextColor3 = T.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(100, 32), Size = UDim2.new(1, -110, 0, 16), Parent = row })
	local pr = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(100, 54), Size = UDim2.fromOffset(150, 18), Parent = row })
	UI.list(3, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center).Parent = pr
	UI.icon(pr, "coin", 15, Color3.fromRGB(2, 160, 80), { LayoutOrder = 1 })
	new("TextLabel", { BackgroundTransparency = 1, Text = priceText(it), Font = T.fontBold, TextSize = 14, TextColor3 = Color3.fromRGB(2, 160, 80), Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = pr })
end

P.catalog = {
	title = "Catalog", section = "catalog", underMore = true, gap = 0, noPad = true,
	build = function(App, root, params)
		local T = App.T
		local cat = params.cat or "featured"
		local q = params.q or ""
		local sort = params.sort or "Relevance"
		local function reopen(ch)
			local p = { cat = cat, q = q, sort = sort }
			for k, v in pairs(ch) do p[k] = v end
			App.go("catalog", p, "replace")
		end
		local bar = new("Frame", { BackgroundColor3 = T.card, Size = UDim2.new(1, 0, 0, 84), LayoutOrder = UI.nextOrder(), Parent = root })
		UI.pad(8).Parent = bar
		UI.list(6).Parent = bar
		local top = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1, Parent = bar })
		UI.list(8, Enum.FillDirection.Horizontal).Parent = top
		UI.dropdown(top, App.overlay, CAT_OPTIONS, cat, function(k) reopen({ cat = k }) end, { size = UDim2.new(0.45, 0, 1, 0) })
		local box = UI.textbox(top, "Search", q, { size = UDim2.new(0.55, -8, 1, 0) })
		box.FocusLost:Connect(function(enter) if enter then reopen({ q = box.Text }) end end)
		local sd = UI.dropdown(bar, App.overlay, SORT_OPTIONS, sort, function(k) reopen({ sort = k }) end)
		sd.LayoutOrder = 2
		local list = UI.block(root)
		UI.list(0).Parent = list
		local pages, more
		local function showPage(alive)
			local items = pages:GetCurrentPage()
			if alive and not alive() then return end
			for _, it in ipairs(items) do catalogRow(App, list, it) end
			if more then more:Destroy() more = nil end
			if not pages.IsFinished then
				more = UI.button(root, "Load More", function()
					more.Text = "Loading..."
					App.load(list, function(alive2)
						pages:AdvanceToNextPageAsync()
						showPage(alive2)
					end)
				end, { ghost = true })
			elseif #items == 0 then
				UI.text(list, "No items found.", 14, { color = T.sub })
			end
		end
		App.load(list, function(alive)
			pages = AvatarEditorService:SearchCatalog(catalogParams(cat, q, sort))
			showPage(alive)
		end)
	end,
}

local TYPE_TO_KIND = {}
for _, k in ipairs(KINDS) do TYPE_TO_KIND[k[4]] = KIND[k[1]] end
local TYPE_ID = { [8] = "Hat", [41] = "HairAccessory", [42] = "FaceAccessory", [43] = "NeckAccessory", [44] = "ShoulderAccessory", [45] = "FrontAccessory",
	[46] = "BackAccessory", [47] = "WaistAccessory", [11] = "Shirt", [12] = "Pants", [2] = "TShirt", [18] = "Face", [17] = "Head" }

P.item = {
	title = "Catalog", section = "catalog", underMore = true,
	build = function(App, root, params)
		local T = App.T
		local id = tonumber(params.id)
		App.load(root, function(alive)
			local bundle = params.bundle == true
			local itemType = bundle and Enum.AvatarItemType.Bundle or Enum.AvatarItemType.Asset
			local d = AvatarEditorService:GetItemDetails(id, itemType)
			local owned = false
			if not params.bundle then pcall(function() owned = MarketplaceService:PlayerOwnsAsset(player, id) end) end
			local fav = false
			pcall(function() fav = AvatarEditorService:GetFavorite(id, params.bundle and Enum.AvatarItemType.Bundle or Enum.AvatarItemType.Asset) end)
			if not alive() then return end
			local c = UI.card(root, 12)
			UI.text(c, d.Name or "?", 24, { light = true })
			UI.text(c, "By <font color=\"#" .. T.link:ToHex() .. "\">" .. tostring(d.CreatorName or "?") .. "</font>", 13, { rich = true, color = T.sub })
			local img = UI.image(c, UI.thumb(bundle and "BundleThumbnail" or "Asset", id, 420), UDim2.new(1, 0, 0, 220), { BackgroundTransparency = 1 })
			img.ScaleType = Enum.ScaleType.Fit
			local pr = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = UI.nextOrder(), Parent = c })
			UI.list(4, Enum.FillDirection.Horizontal, nil, Enum.VerticalAlignment.Center).Parent = pr
			UI.icon(pr, "coin", 20, Color3.fromRGB(2, 160, 80), { LayoutOrder = 1 })
			new("TextLabel", { BackgroundTransparency = 1, Text = priceText(d), Font = T.font, TextSize = 20, TextColor3 = Color3.fromRGB(2, 160, 80), Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = pr })
			if owned then
				UI.button(c, "Owned", function() end, { color = Color3.fromRGB(160, 160, 160) })
			else
				UI.button(c, "Buy", function()
					local ok, err = pcall(function()
						if bundle then MarketplaceService:PromptBundlePurchase(player, id) else MarketplaceService:PromptPurchase(player, id) end
					end)
					if not ok then App.toast(tostring(err)) end
				end, { color = T.play })
			end
			local typeName = d.AssetType
			if type(typeName) == "number" then typeName = TYPE_ID[typeName] end
			local kind = TYPE_TO_KIND[typeName or ""]
			if kind then
				UI.button(c, wearing(id, kind) and "Take Off" or "Try On", function()
					toggleItem(App, id, kind, d.Name, function() App.toast("Changed your avatar in the hub.") App.render() end)
				end, { ghost = true })
			end
			local G = require(script.Parent:WaitForChild("Games"))
			G._statRow(App, c, "Type", tostring(typeName or "?"))
			if d.Genres then G._statRow(App, c, "Genres", table.concat(d.Genres, ", ")) end
			if d.FavoriteCount then G._statRow(App, c, "Favorites", UI.fmt(d.FavoriteCount)) end
			if d.Description and d.Description ~= "" then UI.text(c, "\"" .. d.Description .. "\"", 14, { color = T.sub }) end
			UI.button(c, (fav and "★ Favorited" or "☆ Favorite"), function()
				pcall(function() AvatarEditorService:PromptSetFavorite(id, itemType, not fav) end)
				task.spawn(function()
					AvatarEditorService.PromptSetFavoriteCompleted:Wait()
					App.render()
				end)
			end, { ghost = true, color = Color3.fromRGB(230, 160, 10), size = UDim2.new(0, 140, 0, 30), textSize = 14 })
		end)
	end,
}

---------------------------------------------------------------- Inventory
P.inventory = {
	title = "Inventory", section = "inventory", underMore = true,
	build = function(App, root, params)
		local T = App.T
		local cat = params.cat or "hats"
		local page = params.page or 1
		UI.text(root, "My Inventory", 24, { light = true })
		UI.text(root, "Category", 18, { light = true, color = T.sub })
		local opts = {}
		for _, k in ipairs(KINDS) do table.insert(opts, { k[1], k[2] }) end
		UI.dropdown(root, App.overlay, opts, cat, function(k) App.go("inventory", { cat = k }, "replace") end)
		UI.text(root, KIND[cat].label, 18, { light = true })
		local grid = UI.block(root)
		UI.grid(UDim2.fromOffset(104, 150), 8).Parent = grid
		App.load(root, function(alive)
			if not askInventory() then
				if alive() then UI.text(root, "Allow the hub to see your inventory to list your items.", 14, { color = T.sub }) end
				return
			end
			local pages = AvatarEditorService:GetInventory({ Enum.AvatarAssetType[KIND[cat].assetType] })
			for _ = 2, page do
				if pages.IsFinished then break end
				pages:AdvanceToNextPageAsync()
			end
			local items = pages:GetCurrentPage()
			if not alive() then return end
			for _, it in ipairs(items) do
				local f = new("TextButton", { BackgroundColor3 = T.card, Text = "", LayoutOrder = UI.nextOrder(), Parent = grid,
					Activated = function() App.go("item", { id = it.AssetId }) end }, { UI.corner(2), UI.stroke(T.line) })
				new("ImageLabel", { BackgroundTransparency = 1, Image = UI.thumb("Asset", it.AssetId, 150), Position = UDim2.fromOffset(7, 6), Size = UDim2.fromOffset(90, 90), Parent = f })
				new("TextLabel", { BackgroundTransparency = 1, Text = it.Name or "", Font = T.font, TextSize = 13, TextColor3 = T.text, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(6, 100), Size = UDim2.new(1, -12, 0, 32), Parent = f })
			end
			if #items == 0 then UI.text(root, "You don't have any " .. KIND[cat].label:lower() .. ".", 14, { color = T.sub }) end
			local nav = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = UI.nextOrder(), Parent = root })
			UI.list(8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center).Parent = nav
			if page > 1 then UI.button(nav, "‹", function() App.go("inventory", { cat = cat, page = page - 1 }, "replace") end, { ghost = true, size = UDim2.fromOffset(34, 28) }) end
			new("TextLabel", { BackgroundTransparency = 1, Text = "Page " .. page, Font = T.font, TextSize = 14, TextColor3 = T.sub, Size = UDim2.fromOffset(70, 28), LayoutOrder = UI.nextOrder(), Parent = nav })
			if not pages.IsFinished then UI.button(nav, "›", function() App.go("inventory", { cat = cat, page = page + 1 }, "replace") end, { ghost = true, size = UDim2.fromOffset(34, 28) }) end
		end)
	end,
}

return P
