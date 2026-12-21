-- Classic Look (client): a 2013-2014 style screen for phones and computers.
-- LocalScript in StarterPlayer > StarterPlayerScripts. Works with ClassicLook.server.lua.
-- Draws its own old-style menu bar, health bar and leaderboard (no Roblox images are used),
-- and sets the camera and chat the way they used to be.

local Settings = {
	Menu = true,         -- grey "Menu" bar at the top with Reset Character / Leave Game
	HealthBar = true,    -- green bar in the top right that turns red as you lose health
	Leaderboard = true,  -- player list with leaderstats in the top right
	ClassicCamera = true,
	ClassicChat = true,  -- Arial chat, grey box
}

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local player = Players.LocalPlayer
local FONT, BOLD = Enum.Font.Arial, Enum.Font.ArialBold

---------------------------------------------------------------- hide the new Roblox screen parts we replace
local function setCore(name, value)
	for _ = 1, 20 do
		if pcall(function() StarterGui:SetCore(name, value) end) then return end
		task.wait(0.5)
	end
end
if Settings.Leaderboard then pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end) end
if Settings.HealthBar then pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end) end
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false) end) -- no emotes in 2013

---------------------------------------------------------------- camera
if Settings.ClassicCamera then
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMaxZoomDistance = 400
	player.CameraMinZoomDistance = 0.5
	player.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Zoom
	pcall(function() player.DevComputerCameraMode = Enum.DevComputerCameraMovementMode.Classic end)
	pcall(function() player.DevTouchCameraMode = Enum.DevTouchCameraMovementMode.Classic end)
	pcall(function() player.DevTouchMovementMode = Enum.DevTouchMovementMode.Thumbstick end) -- old stick + jump button
	local function fov() local c = workspace.CurrentCamera if c then c.FieldOfView = 70 end end
	fov()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(fov)
end

---------------------------------------------------------------- chat
if Settings.ClassicChat then
	task.spawn(function()
		local win = TextChatService:WaitForChild("ChatWindowConfiguration", 10)
		local bar = TextChatService:WaitForChild("ChatInputBarConfiguration", 10)
		local face = Font.fromEnum(FONT)
		if win then pcall(function()
			win.FontFace = face
			win.TextSize = 15
			win.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
			win.BackgroundTransparency = 0.6
			win.TextColor3 = Color3.new(1, 1, 1)
			win.TextStrokeTransparency = 0.6
		end) end
		if bar then pcall(function()
			bar.FontFace = face
			bar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
			bar.BackgroundTransparency = 0.4
			bar.TextColor3 = Color3.new(1, 1, 1)
		end) end
		pcall(function() TextChatService.BubbleChatConfiguration.FontFace = face end)
	end)
end

---------------------------------------------------------------- screen
local function new(class, props, kids)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	for _, c in ipairs(kids or {}) do c.Parent = o end
	return o
end
local gui = new("ScreenGui", { Name = "ClassicLook", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 5, Parent = player:WaitForChild("PlayerGui") })
local GREY = Color3.fromRGB(60, 60, 60)

local function panel(props)
	local f = new("Frame", props)
	f.BackgroundColor3 = props.BackgroundColor3 or GREY
	f.BackgroundTransparency = props.BackgroundTransparency or 0.35
	f.BorderSizePixel = 0
	return f
end
local function label(parent, text, size, bold, props)
	local l = new("TextLabel", { BackgroundTransparency = 1, Text = text, Font = bold and BOLD or FONT, TextSize = size, TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.7, Parent = parent })
	for k, v in pairs(props or {}) do l[k] = v end
	return l
end
local function oldButton(parent, text, onClick, props)
	local b = new("TextButton", { BackgroundColor3 = Color3.fromRGB(240, 240, 240), BorderSizePixel = 1, BorderColor3 = Color3.fromRGB(110, 110, 110),
		Text = text, Font = BOLD, TextSize = 16, TextColor3 = Color3.fromRGB(30, 30, 30), AutoButtonColor = true, Parent = parent })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)), Parent = b })
	for k, v in pairs(props or {}) do b[k] = v end
	b.Activated:Connect(onClick)
	return b
end

---------------------------------------------------------------- menu bar and menu
if Settings.Menu then
	setCore("ResetButtonCallback", true)
	local bar = panel({ Name = "MenuBar", Position = UDim2.fromOffset(0, 0), Size = UDim2.new(0, 260, 0, 24), Parent = gui })
	local dim = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5,
		Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 20, Parent = gui })
	local box = panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 230),
		BackgroundColor3 = Color3.fromRGB(40, 40, 40), BackgroundTransparency = 0.1, ZIndex = 21, Parent = dim })
	new("UIStroke", { Color = Color3.fromRGB(150, 150, 150), Thickness = 1, Parent = box })
	label(box, "Game Menu", 22, true, { Size = UDim2.new(1, 0, 0, 44), ZIndex = 22 })
	local function close() dim.Visible = false end
	local items = {
		{ "Reset Character", function()
			close()
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if h then h.Health = 0 end
		end },
		{ "Leave Game", function() close() player:Kick("You left the game.") end },
		{ "Resume Game", close },
	}
	for i, it in ipairs(items) do
		oldButton(box, it[1], it[2], { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10 + i * 50), Size = UDim2.fromOffset(240, 40), ZIndex = 22 })
	end
	local menuBtn = new("TextButton", { BackgroundTransparency = 1, Text = "Menu", Font = BOLD, TextSize = 15, TextColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(0, 70, 1, 0), Parent = bar })
	menuBtn.Activated:Connect(function() dim.Visible = not dim.Visible end)
	dim.Activated:Connect(close)
	new("Frame", { BackgroundColor3 = Color3.fromRGB(120, 120, 120), BorderSizePixel = 0, Position = UDim2.fromOffset(70, 4), Size = UDim2.new(0, 1, 1, -8), Parent = bar })
	label(bar, game.Name ~= "Game" and game.Name or "", 13, false, { Position = UDim2.fromOffset(78, 0), Size = UDim2.new(1, -84, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
	task.spawn(function()
		local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
		if ok and info and info.Name then bar:FindFirstChildOfClass("TextLabel").Text = info.Name end
	end)
end

---------------------------------------------------------------- health bar
if Settings.HealthBar then
	local holder = panel({ Name = "Health", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(170, 18), Parent = gui })
	label(holder, "Health", 13, true, { Size = UDim2.new(0, 48, 1, 0) })
	local track = new("Frame", { BackgroundColor3 = Color3.fromRGB(120, 0, 0), BorderSizePixel = 0, Position = UDim2.fromOffset(50, 4), Size = UDim2.new(1, -56, 1, -8), Parent = holder })
	local fill = new("Frame", { BackgroundColor3 = Color3.fromRGB(40, 220, 40), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = track })
	local function watch(char)
		local h = char:WaitForChild("Humanoid", 10)
		if not h then return end
		local function upd()
			local r = math.clamp(h.Health / math.max(h.MaxHealth, 1), 0, 1)
			fill.Size = UDim2.fromScale(r, 1)
			-- green when healthy, yellow then red as it drops, like the old bar
			fill.BackgroundColor3 = r > 0.5 and Color3.fromRGB(40, 220, 40):Lerp(Color3.fromRGB(240, 220, 30), (1 - r) * 2)
				or Color3.fromRGB(240, 220, 30):Lerp(Color3.fromRGB(230, 30, 30), (0.5 - r) * 2)
		end
		upd()
		h.HealthChanged:Connect(upd)
		h:GetPropertyChangedSignal("MaxHealth"):Connect(upd)
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then task.spawn(watch, player.Character) end
end

---------------------------------------------------------------- leaderboard
if Settings.Leaderboard then
	local W = 190
	local board = panel({ Name = "Leaderboard", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, Settings.HealthBar and 26 or 4),
		Size = UDim2.fromOffset(W, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = gui })
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = board })
	local open = true
	local function stats(p)
		local out = {}
		local ls = p:FindFirstChild("leaderstats")
		if ls then
			for _, v in ipairs(ls:GetChildren()) do
				if v:IsA("ValueBase") then table.insert(out, v) end
			end
		end
		return out
	end
	local function row(order, cells, bold, color)
		local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = order, Parent = board })
		local n = #cells
		local nameW = n > 1 and 0.55 or 1
		for i, c in ipairs(cells) do
			local x, w = 0, nameW
			if i > 1 then w = (1 - nameW) / (n - 1) x = nameW + (i - 2) * w end
			label(f, tostring(c), 14, bold, { Position = UDim2.new(x, i == 1 and 6 or 0, 0, 0), Size = UDim2.new(w, i == 1 and -6 or 0, 1, 0),
				TextXAlignment = i == 1 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
				TextColor3 = color or Color3.new(1, 1, 1) })
		end
		return f
	end
	local function draw()
		for _, c in ipairs(board:GetChildren()) do if c:IsA("Frame") or c:IsA("TextButton") then c:Destroy() end end
		local mine = stats(player)
		local head = { open and "Players" or ("Players (" .. #Players:GetPlayers() .. ")") }
		if open then for _, v in ipairs(mine) do table.insert(head, v.Name) end end
		local h = row(0, head, true)
		new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), Parent = h })
			.Activated:Connect(function() open = not open draw() end)
		if not open then return end
		local list = Players:GetPlayers()
		local key = mine[1] and mine[1].Name
		table.sort(list, function(a, b)
			if key then
				local va, vb = a:FindFirstChild("leaderstats"), b:FindFirstChild("leaderstats")
				va = va and va:FindFirstChild(key) vb = vb and vb:FindFirstChild(key)
				local na, nb = tonumber(va and va.Value) or 0, tonumber(vb and vb.Value) or 0
				if na ~= nb then return na > nb end
			end
			return a.Name:lower() < b.Name:lower()
		end)
		for i, p in ipairs(list) do
			local cells = { p.Name }
			local ls = p:FindFirstChild("leaderstats")
			for _, v in ipairs(mine) do
				local s = ls and ls:FindFirstChild(v.Name)
				table.insert(cells, s and s.Value or "")
			end
			row(i, cells, p == player, p == player and Color3.fromRGB(255, 255, 160) or nil)
		end
	end
	draw()
	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t = t + dt
		if t >= 1 then t = 0 draw() end
	end)
end
