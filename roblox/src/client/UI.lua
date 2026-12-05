-- Classic Hub: small UI toolkit (instances from tables, themed widgets).

local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ClassicShared")
local Icons = require(Shared:WaitForChild("Icons"))

local UI = {}
UI.T = nil -- current style, set by the app

-- new("Frame", { Size = ..., Activated = function() end }, { children })
function UI.new(class, props, children)
	local o = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		elseif type(v) == "function" then
			o[k]:Connect(v)
		else
			o[k] = v
		end
	end
	for _, c in ipairs(children or {}) do c.Parent = o end
	if parent then o.Parent = parent end
	return o
end
local new = UI.new

function UI.corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r or UI.T.corner) }) end
function UI.stroke(color, th) return new("UIStroke", { Color = color or UI.T.line, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
function UI.pad(t, r, b, l)
	return new("UIPadding", { PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r or t), PaddingBottom = UDim.new(0, b or t), PaddingLeft = UDim.new(0, l or r or t) })
end
function UI.list(gap, dir, halign, valign)
	return new("UIListLayout", {
		Padding = UDim.new(0, gap or 0), FillDirection = dir or Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = halign or Enum.HorizontalAlignment.Left, VerticalAlignment = valign or Enum.VerticalAlignment.Top,
	})
end
function UI.grid(cell, gap)
	return new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(gap or 8, gap or 8), SortOrder = Enum.SortOrder.LayoutOrder })
end

local order = 0
local function nextOrder() order = order + 1 return order end
UI.nextOrder = nextOrder

-- A full-width block that grows with its content.
function UI.block(parent, props)
	local f = new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(), Parent = parent,
	})
	for k, v in pairs(props or {}) do f[k] = v end
	return f
end

-- White card like the 2015-2017 pages.
function UI.card(parent, padding)
	local T = UI.T
	local f = UI.block(parent, { BackgroundTransparency = 0, BackgroundColor3 = T.card })
	UI.corner(T.corner).Parent = f
	if T.cardStroke then UI.stroke(T.line).Parent = f end
	UI.pad(padding or 10).Parent = f
	UI.list(6).Parent = f
	return f
end

function UI.text(parent, text, size, opts)
	opts = opts or {}
	local T = UI.T
	local font = T.font
	if opts.bold then font = T.fontBold elseif opts.light then font = T.fontLight end
	local l = new("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextSize = size or 16, Font = font, TextColor3 = opts.color or T.text,
		TextXAlignment = opts.align or Enum.TextXAlignment.Left, TextWrapped = opts.wrap ~= false,
		Size = opts.size or UDim2.new(1, 0, 0, 0), AutomaticSize = opts.size and Enum.AutomaticSize.None or Enum.AutomaticSize.Y,
		TextTruncate = opts.truncate and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None, RichText = opts.rich or false,
		LayoutOrder = opts.order or nextOrder(), Parent = parent,
	})
	if opts.truncate then l.TextWrapped = false end
	return l
end

function UI.button(parent, text, onClick, opts)
	opts = opts or {}
	local T = UI.T
	local color = opts.color or T.button
	local b = new("TextButton", {
		AutoButtonColor = true, BackgroundColor3 = color, Text = text, TextColor3 = opts.textColor or Color3.new(1, 1, 1),
		Font = T.fontBold, TextSize = opts.textSize or 16, Size = opts.size or UDim2.new(1, 0, 0, 36),
		LayoutOrder = opts.order or nextOrder(), Parent = parent, Activated = onClick,
	})
	UI.corner(T.corner).Parent = b
	if T.gloss then
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)) }).Parent = b
		UI.stroke(color:Lerp(Color3.new(0, 0, 0), 0.35)).Parent = b
	end
	if opts.ghost then
		b.BackgroundColor3 = T.card
		b.TextColor3 = color
		UI.stroke(color).Parent = b
	end
	return b
end

function UI.icon(parent, name, size, color, props)
	local i = Icons.make(name, size, color)
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = parent
	return i
end

-- Button holding just an icon.
function UI.iconButton(parent, name, size, color, onClick, props)
	local b = new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.fromOffset(size + 12, size + 12), Parent = parent, Activated = onClick })
	local i = Icons.make(name, size, color)
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = UDim2.fromScale(0.5, 0.5)
	i.Parent = b
	for k, v in pairs(props or {}) do b[k] = v end
	return b
end

function UI.image(parent, image, size, props)
	local i = new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(225, 225, 225), BorderSizePixel = 0, Image = image or "", Size = size, ScaleType = Enum.ScaleType.Crop, LayoutOrder = nextOrder(), Parent = parent })
	for k, v in pairs(props or {}) do i[k] = v end
	return i
end

-- Section title with an optional "See All" button on the right.
function UI.sectionHeader(parent, title, onSeeAll)
	local T = UI.T
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = nextOrder(), Parent = parent })
	new("TextLabel", {
		BackgroundTransparency = 1, Text = title, Font = T.family >= 2015 and T.fontLight or T.fontBold, TextSize = T.family >= 2015 and 22 or 18,
		TextColor3 = T.text, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -80, 1, 0), Parent = row,
	})
	if onSeeAll then
		local b = UI.button(row, "See All", onSeeAll, { size = UDim2.fromOffset(64, 24), textSize = 14 })
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, 0, 0.5, 0)
		b.Font = T.font
	end
	return row
end

-- Horizontal scrolling row.
function UI.hscroll(parent, height)
	local s = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, height), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0,
		LayoutOrder = nextOrder(), Parent = parent,
	})
	UI.list(8, Enum.FillDirection.Horizontal).Parent = s
	return s
end

-- Three blinking squares, the loading animation from the recording.
function UI.spinner(parent)
	local T = UI.T
	local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), LayoutOrder = nextOrder(), Parent = parent, Name = "Spinner" })
	local row = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(64, 14), Parent = f })
	UI.list(10, Enum.FillDirection.Horizontal).Parent = row
	local dots = {}
	for i = 1, 3 do
		dots[i] = new("Frame", { BackgroundColor3 = T.link, Size = UDim2.fromOffset(14, 14), BorderSizePixel = 0, LayoutOrder = i, Parent = row })
	end
	task.spawn(function()
		local k = 0
		while f.Parent do
			k = k % 3 + 1
			for i, d in ipairs(dots) do d.BackgroundTransparency = (i == k) and 0 or 0.65 end
			task.wait(0.25)
		end
	end)
	return f
end

-- Underlined tab strip: tabs = { {key, label}, ... }
function UI.tabs(parent, tabs, current, onPick)
	local T = UI.T
	local bar = new("Frame", { BackgroundColor3 = T.card, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = nextOrder(), Parent = parent })
	if T.cardStroke then UI.stroke(T.line).Parent = bar end
	UI.list(0, Enum.FillDirection.Horizontal).Parent = bar
	for i, t in ipairs(tabs) do
		local on = t[1] == current
		local b = new("TextButton", {
			BackgroundTransparency = 1, Text = t[2], Font = on and T.fontBold or T.font, TextSize = 15, TextColor3 = on and T.text or T.sub,
			Size = UDim2.new(1 / #tabs, 0, 1, 0), LayoutOrder = i, Parent = bar, Activated = function() onPick(t[1]) end,
		})
		if on then
			new("Frame", { BackgroundColor3 = T.link, BorderSizePixel = 0, Size = UDim2.new(1, -16, 0, 3), Position = UDim2.new(0, 8, 1, -3), Parent = b })
		end
	end
	return bar
end

-- Dropdown like the recording: a white box with ▾; opens a list with the current item in blue.
function UI.dropdown(parent, overlayRoot, options, current, onPick, opts)
	opts = opts or {}
	local T = UI.T
	local label = ""
	for _, o in ipairs(options) do if o[1] == current then label = o[2] end end
	local b = new("TextButton", {
		BackgroundColor3 = T.card, Text = "  " .. label, TextXAlignment = Enum.TextXAlignment.Left, Font = T.font, TextSize = 15,
		TextColor3 = T.text, Size = opts.size or UDim2.new(1, 0, 0, 30), LayoutOrder = nextOrder(), Parent = parent, AutoButtonColor = true,
	})
	UI.corner(2).Parent = b
	UI.stroke(T.line).Parent = b
	local arrow = UI.icon(b, "expand", 18, T.sub, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0) })
	arrow.Name = "Arrow"
	b.Activated:Connect(function()
		local shade = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6, Size = UDim2.fromScale(1, 1), ZIndex = 50, Parent = overlayRoot })
		local panel = new("ScrollingFrame", {
			BackgroundColor3 = T.card, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.86, 0, 0, math.min(#options * 34 + 2, 360)), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 4, ZIndex = 51, Parent = shade,
		})
		UI.corner(3).Parent = panel
		UI.list(0).Parent = panel
		local function close() shade:Destroy() end
		shade.Activated:Connect(close)
		for i, o in ipairs(options) do
			local on = o[1] == current
			local it = new("TextButton", {
				BackgroundColor3 = on and T.link or T.card, Text = "   " .. o[2], TextXAlignment = Enum.TextXAlignment.Left, Font = T.font, TextSize = 15,
				TextColor3 = on and Color3.new(1, 1, 1) or T.text, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = i, ZIndex = 52, Parent = panel,
			})
			it.Activated:Connect(function() close() onPick(o[1]) end)
		end
	end)
	return b
end

function UI.textbox(parent, placeholder, text, opts)
	opts = opts or {}
	local T = UI.T
	local b = new("TextBox", {
		BackgroundColor3 = T.card, PlaceholderText = placeholder or "", Text = text or "", ClearTextOnFocus = false, Font = T.font, TextSize = 15,
		TextColor3 = T.text, PlaceholderColor3 = T.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = opts.size or UDim2.new(1, 0, 0, 30),
		LayoutOrder = nextOrder(), Parent = parent,
	})
	UI.corner(2).Parent = b
	UI.stroke(T.line).Parent = b
	UI.pad(0, 8).Parent = b
	return b
end

-- Thin green/red like bar from the game tiles.
function UI.voteBar(parent, up, down, width)
	local T = UI.T
	local total = (up or 0) + (down or 0)
	local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(width or 1, 0, 0, 12), LayoutOrder = nextOrder(), Parent = parent })
	UI.icon(f, "thumb_up", 11, T.sub, { Position = UDim2.fromOffset(0, 0) })
	local track = new("Frame", { BackgroundColor3 = T.line, BorderSizePixel = 0, Position = UDim2.new(0, 15, 0.5, -2), Size = UDim2.new(1, -15, 0, 4), Parent = f })
	local ratio = total > 0 and up / total or 0
	new("Frame", { BackgroundColor3 = T.sub, BorderSizePixel = 0, Size = UDim2.new(ratio, 0, 1, 0), Parent = track })
	return f
end

function UI.fmt(n)
	n = tonumber(n) or 0
	if n >= 1e9 then return string.format("%.1fB", n / 1e9) end
	if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
	if n >= 1e4 then return string.format("%.1fK", n / 1e3) end
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function UI.tween(o, t, props)
	local tw = TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Thumbnail content ids (rbxthumb) for real Roblox images.
function UI.thumb(kind, id, size)
	return string.format("rbxthumb://type=%s&id=%s&w=%d&h=%d", kind, tostring(id), size, size)
end

return UI
