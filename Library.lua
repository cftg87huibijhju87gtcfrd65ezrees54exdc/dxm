--[[
    Dextromethorphan | Library
    \ Designed by @milujukratom
    / Remade by @oxyhax
]]--

local UserInput = game:GetService("UserInputService")
local Tweens = game:GetService("TweenService")
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local LocalPlayer = Players.LocalPlayer
local offset, scale, clamp = UDim2.fromOffset, UDim2.fromScale, math.clamp

local Theme = {
	Accent = Color3.fromRGB(255, 255, 255),
	Outline = Color3.fromRGB(7, 7, 7),
	Frame = Color3.fromRGB(37, 39, 42),
	Background = Color3.fromRGB(21, 22, 25),
	Inline = Color3.fromRGB(22, 23, 25),
	Element = Color3.fromRGB(21, 24, 25),
	HoveredElement = Color3.fromRGB(31, 35, 37),
	TextInactive = Color3.fromRGB(200, 200, 200),
	Text = Color3.fromRGB(255, 255, 255),
	Knob = Color3.fromRGB(164, 164, 164),
	TextStroke = Color3.fromRGB(0, 0, 0),
	Risky = Color3.fromRGB(220, 68, 85),
}

local Library = {
	Theme = Theme,
	Flags = {},
	Controls = {},
	Keybinds = {},
	ToggleKey = Enum.KeyCode.RightShift,
	Shown = true,
}
local Window, Page, Section = {}, {}, {}
Window.__index, Page.__index, Section.__index = Window, Page, Section

local Gui, Regular, Bold
local connections, themed, popups = {}, {}, {}

local function connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(connections, connection)
	return connection
end

local function resolve(object, props)
	props = props or {}
	for prop, value in props do
		if type(value) == "string" and prop:find("Color") then
			themed[object] = themed[object] or {}
			themed[object][prop] = value
			props[prop] = Theme[value]
		end
	end
	return props
end

local function tween(object, props, time)
	local motion = Tweens:Create(object, TweenInfo.new(time or 0.25, Enum.EasingStyle.Cubic), resolve(object, props))
	motion:Play()
	return motion
end

local function new(class, parent, props)
	props = props or {}
	local object = Instance.new(class)
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
	end
	if object:IsA("GuiButton") then
		object.AutoButtonColor = false
	end
	if class == "TextButton" then
		object.Text = ""
	end
	for prop, value in resolve(object, props) do
		object[prop] = value
	end
	object.Parent = parent
	return object
end

local function outline(object)
	new("UIStroke", object, {
		Color = "Outline",
		LineJoinMode = Enum.LineJoinMode.Miter,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	return object
end

local function shade(object)
	new("UIGradient", object, {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(188, 188, 188)),
	})
	return object
end

local function box(parent, position, size, class)
	return shade(outline(new(class or "Frame", parent, { Position = position, Size = size, BackgroundColor3 = "Element" })))
end

local function panel(parent, position, size, color)
	local frame = outline(new("Frame", parent, { Position = position, Size = size, BackgroundColor3 = "Frame" }))
	local inner = { Position = offset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundColor3 = color or "Background" }
	return frame, new("Frame", frame, inner)
end

local function text(parent, value, props, class)
	props.FontFace = props.FontFace or Regular
	props.TextColor3 = props.TextColor3 or "TextInactive"
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextSize = 11
	props.BackgroundTransparency = 1
	local label = new(class or "TextLabel", parent, props)
	label.Text = value
	new("UIStroke", label, { Color = "TextStroke", LineJoinMode = Enum.LineJoinMode.Miter })
	return label
end

local function scroll(parent, position, size, gap, pad)
	local frame = new("ScrollingFrame", parent, {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	})
	local layout = new("UIListLayout", frame, { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder })
	local side = UDim.new(0, pad)
	local padding = { PaddingTop = side, PaddingBottom = side, PaddingLeft = side, PaddingRight = side }
	return frame, layout, new("UIPadding", frame, padding)
end

local function measure(value, font, width)
	local params = Instance.new("GetTextBoundsParams")
	params.Text, params.Font, params.Size, params.Width = value, font, 11, width or 0
	local ok, size = pcall(TextService.GetTextBoundsAsync, TextService, params)
	return ok and size or Vector2.new(#value * 6, 12)
end

local function inside(object, point)
	local from, size = object.AbsolutePosition, object.AbsoluteSize
	return point.X >= from.X and point.X <= from.X + size.X and point.Y >= from.Y and point.Y <= from.Y + size.Y
end

local function drag(object, callback)
	object.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		callback(input.Position, true)
		local moved = connect(UserInput.InputChanged, function(change)
			if change.UserInputType == Enum.UserInputType.MouseMovement then
				callback(change.Position)
			end
		end)
		local ended
		ended = connect(UserInput.InputEnded, function(change)
			if change.UserInputType == Enum.UserInputType.MouseButton1 then
				moved:Disconnect()
				ended:Disconnect()
			end
		end)
	end)
end

local function draggable(handle, frame, extra)
	handle.Active = true
	local grab, start
	drag(handle, function(mouse, began)
		if began then
			grab, start = mouse, frame.AbsolutePosition - Gui.AbsolutePosition
		end
		local room = Gui.AbsoluteSize - frame.AbsoluteSize
		local x = clamp(start.X + mouse.X - grab.X, 0, math.max(room.X - (extra and extra() or 0), 0))
		local y = clamp(start.Y + mouse.Y - grab.Y, 0, math.max(room.Y, 0))
		tween(frame, { Position = offset(math.round(x), math.round(y)) })
	end)
end

local function fader(root, visible)
	local amount, saved = Instance.new("NumberValue"), {}
	amount.Value = visible and 0 or 1
	root.Visible = visible == true

	local function save(object, prop)
		table.insert(saved, { object, prop, object[prop] })
	end
	local function apply()
		for _, entry in saved do
			entry[1][entry[2]] = entry[3] + (1 - entry[3]) * amount.Value
		end
	end
	amount.Changed:Connect(apply)

	return function(on, done)
		if #saved == 0 then
			local objects = root:GetDescendants()
			table.insert(objects, root)
			for _, object in objects do
				if object:IsA("GuiObject") then
					save(object, "BackgroundTransparency")
				end
				if object:IsA("UIStroke") then
					save(object, "Transparency")
				elseif object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
					save(object, "TextTransparency")
				elseif object:IsA("ImageLabel") or object:IsA("ImageButton") then
					save(object, "ImageTransparency")
				end
			end
			apply()
		end
		if on then
			root.Visible = true
		end
		tween(amount, { Value = on and 0 or 1 }).Completed:Connect(function(state)
			if state ~= Enum.PlaybackState.Completed then
				return
			end
			if on then
				table.clear(saved)
			else
				root.Visible = false
			end
			if done then
				done()
			end
		end)
	end
end

local function popup(anchor, width, height, parent)
	local frame, body = panel(Gui, nil, nil, "Inline")
	frame.ZIndex = parent and 200 or 100
	local self = { Frame = frame, Body = body, Anchor = anchor, Parent = parent, Height = height }
	local fade, x, y = fader(frame), 0, 0

	function self.Show(on)
		if (popups[self] or false) == on then
			return
		end
		popups[self] = on or nil
		for other in popups do
			if on and other ~= self and other ~= parent or not on and other.Parent == self then
				other.Show(false)
			end
		end
		if on then
			local at, view = anchor.AbsolutePosition - Gui.AbsolutePosition, Gui.AbsoluteSize
			local wide = width or anchor.AbsoluteSize.X
			x = clamp(at.X, 0, math.max(view.X - wide, 0))
			y = clamp(at.Y + anchor.AbsoluteSize.Y + 4, 0, math.max(view.Y - self.Height, 0))
			frame.Size = offset(wide, self.Height)
			frame.Position = offset(x, y - 8)
		end
		tween(frame, { Position = offset(x, on and y or y - 8) })
		fade(on)
	end

	function self.Toggle()
		self.Show(not popups[self])
	end
	return self
end

local function closePopups()
	for open in popups do
		open.Show(false)
	end
end

local function commit(args, value, ...)
	if args.Flag then
		Library.Flags[args.Flag] = value
	end
	if args.Callback then
		task.spawn(args.Callback, value, ...)
	end
end

local function register(args, control)
	if args.Flag then
		Library.Controls[args.Flag] = control
	end
	return control
end

local function button(parent, y, height, name, callback, props)
	props = props or {}
	local body = box(parent, offset(0, y), UDim2.new(1, 0, 0, height), "TextButton")
	local label = text(body, name, {
		Size = scale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = props.Font,
	})
	local function paint(color, textColor)
		return function()
			tween(body, { BackgroundColor3 = color })
			tween(label, { TextColor3 = textColor })
		end
	end
	local hover = paint(props.Hover or "HoveredElement", "Text")
	body.MouseEnter:Connect(hover)
	body.MouseLeave:Connect(paint("Element", "TextInactive"))
	body.MouseButton1Down:Connect(paint("Accent", "Text"))
	body.MouseButton1Up:Connect(hover)
	body.MouseButton1Click:Connect(callback)
end

local function dropdown(parent, args, from)
	local self = { Value = args.Multi and {} or nil }
	local items, rows = {}, {}
	local top = args.Name and 17 or 0
	if args.Name then
		text(parent, args.Name, { Size = UDim2.new(1, 0, 0, 17) })
	end
	local bar = box(parent, offset(0, top), UDim2.new(1, 0, 0, 22), "TextButton")
	local shown = text(bar, "None", {
		Position = offset(6, 0),
		Size = UDim2.new(1, -13, 0, 21),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local list = popup(bar, nil, 0, from)
	local holder = scroll(list.Body, nil, scale(1, 1), 0, 0)
	bar.MouseButton1Click:Connect(list.Toggle)

	function self:Get()
		return args.Multi and table.clone(self.Value) or self.Value
	end

	function self:Set(value, silent)
		if args.Multi then
			local picked = type(value) == "table" and value or { value }
			self.Value = {}
			for _, item in items do
				if table.find(picked, item) then
					table.insert(self.Value, item)
				end
			end
			shown.Text = #self.Value > 0 and table.concat(self.Value, ", ") or "None"
		else
			self.Value = value
			shown.Text = value or "None"
		end
		for item, label in rows do
			local on = item == value or args.Multi and table.find(self.Value, item)
			label.FontFace = on and Bold or Regular
			tween(label, { TextColor3 = on and "Accent" or "TextInactive" })
		end
		if not silent then
			commit(args, self:Get())
		end
	end

	function self:Toggle(item, on)
		local value = self:Get()
		local index = table.find(value, item)
		if index and not on then
			table.remove(value, index)
		elseif not index and on ~= false then
			table.insert(value, item)
		end
		self:Set(value)
	end

	function self:Add(item)
		self:Toggle(item, true)
	end

	function self:Remove(item)
		self:Toggle(item, false)
	end

	function self:SetItems(values)
		for _, label in rows do
			label.Parent:Destroy()
		end
		table.clear(rows)
		items = values
		list.Height = math.min(#items * 20, 160) + 2
		for index, item in items do
			local row = new("TextButton", holder, {
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundColor3 = "Inline",
				LayoutOrder = index,
			})
			rows[item] = text(row, item, { Position = offset(6, 0), Size = UDim2.new(1, -6, 1, 0) })
			row.MouseEnter:Connect(function()
				tween(row, { BackgroundColor3 = "HoveredElement" })
			end)
			row.MouseLeave:Connect(function()
				tween(row, { BackgroundColor3 = "Inline" })
			end)
			row.MouseButton1Click:Connect(function()
				if args.Multi then
					self:Toggle(item)
				else
					self:Set(item)
					list.Show(false)
				end
			end)
		end
	end

	self:SetItems(args.Items)
	self:Set(args.Default or args.Multi and {} or items[1])
	return register(args, self)
end

local function side(row)
	local holder = row:FindFirstChild("Side")
	if not holder then
		holder = new("Frame", row, {
			Name = "Side",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -1, 0, 3),
			Size = offset(0, 12),
			AutomaticSize = Enum.AutomaticSize.X,
		})
		new("UIListLayout", holder, {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		})
	end
	return holder
end

local function keyName(key)
	return key and key.Name:gsub("MouseButton", "MB") or "None"
end

local function keypicker(row, args, toggle)
	local self = { Name = args.Name, Mode = args.Mode or (toggle and "Toggle" or "Hold"), Active = false }
	local listening, down = false, false
	local holder = side(row)
	local label = text(holder, "", {
		LayoutOrder = #holder:GetChildren(),
		Size = offset(0, 12),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Bold,
		TextColor3 = "Text",
	}, "TextButton")
	table.insert(Library.Keybinds, self)

	local function activate(on)
		if toggle then
			toggle:Set(on)
			self.Active = toggle.Value
		else
			self.Active = on
		end
		Library.RefreshKeybinds()
	end

	function self:Get()
		return self.Key
	end

	function self:Set(key)
		self.Key, listening, down = key, false, false
		label.Text = keyName(key)
		commit(args, key)
		Library.RefreshKeybinds()
	end

	local modes = popup(label, 204, 58)
	local modeRow = new("Frame", modes.Body, {
		Position = offset(12, 7),
		Size = UDim2.new(1, -24, 0, 40),
		BackgroundTransparency = 1,
	})
	local modeList = dropdown(modeRow, {
		Name = "Mode",
		Items = { "Toggle", "Always", "Hold" },
		Default = self.Mode,
		Callback = function(mode)
			if mode ~= self.Mode then
				self:SetMode(mode)
			end
		end,
	}, modes)

	function self:SetMode(mode)
		self.Mode, down = mode, false
		modeList:Set(mode, true)
		if toggle then
			toggle.Always = mode == "Always"
		end
		if mode == "Always" then
			activate(true)
		elseif mode == "Hold" then
			activate(false)
		elseif toggle then
			activate(toggle.Value)
		else
			activate(self.Active)
		end
	end

	label.MouseButton1Click:Connect(function()
		listening = not listening
		label.Text = listening and "-" or keyName(self.Key)
	end)
	label.MouseButton2Click:Connect(modes.Toggle)

	local function matches(input)
		return self.Key and (input.KeyCode == self.Key or input.UserInputType == self.Key)
	end
	connect(UserInput.InputBegan, function(input, processed)
		local kind = input.UserInputType
		local mouse = kind == Enum.UserInputType.MouseButton2 or kind == Enum.UserInputType.MouseButton3
		if listening then
			if mouse then
				self:Set(kind)
			elseif kind == Enum.UserInputType.Keyboard then
				self:Set(input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode or nil)
			end
		elseif not processed and not down and matches(input) and not (mouse and inside(label, input.Position)) then
			down = true
			if self.Mode ~= "Always" then
				activate(self.Mode == "Hold" or not self.Active)
			end
			if args.Callback then
				task.spawn(args.Callback, true)
			end
		end
	end)
	connect(UserInput.InputEnded, function(input)
		if down and matches(input) then
			down = false
			if self.Mode == "Hold" then
				activate(false)
			end
			if args.Callback then
				task.spawn(args.Callback, false)
			end
		end
	end)

	if toggle then
		toggle.Keybind = self
		self.Active = toggle.Value
	end
	self:Set(args.Default)
	if self.Mode == "Always" then
		self:SetMode("Always")
	end
	return register(args, self)
end

local function colorpicker(row, args)
	local self = {}
	local default = args.Default or Theme.Text
	local hue, sat, val = default:ToHSV()
	local alpha = args.Alpha or 1
	local baseVal, baseAlpha, animation = val, alpha, nil

	local checker = { Image = "rbxassetid://18274452449", ScaleType = Enum.ScaleType.Tile, TileSize = offset(4, 4) }
	local holder = side(row)
	local swatch = outline(new("ImageButton", holder, checker))
	swatch.Size, swatch.LayoutOrder = offset(24, 12), #holder:GetChildren()
	local fill = new("Frame", swatch, { Size = scale(1, 1) })
	local picker = popup(swatch, 222, 246)
	local menu = popup(swatch, 78, 47)

	local function bar(x, y, width, height, color, cursorSize)
		local frame = outline(new("TextButton", picker.Body, {
			Position = offset(x, y),
			Size = offset(width, height),
			BackgroundColor3 = color,
		}))
		local cursor = outline(new("Frame", frame, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = cursorSize,
			BackgroundColor3 = "Knob",
			ZIndex = 2,
		}))
		return frame, cursor
	end
	local field, fieldCursor = bar(7, 7, 175, 161, nil, offset(2, 2))
	local hues, hueCursor = bar(198, 7, 15, 161, Color3.new(1, 1, 1), UDim2.new(1, 0, 0, 3))
	local alphas, alphaCursor = bar(7, 176, 206, 15, nil, UDim2.new(0, 3, 1, 0))

	local white = new("Frame", field, { Size = scale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
	new("UIGradient", white, { Transparency = NumberSequence.new(0, 1) })
	local black = new("Frame", field, { Size = scale(1, 1), BackgroundColor3 = Color3.new() })
	new("UIGradient", black, { Rotation = 90, Transparency = NumberSequence.new(1, 0) })
	local rainbow = {}
	for step = 0, 6 do
		table.insert(rainbow, ColorSequenceKeypoint.new(step / 6, Color3.fromHSV(step / 6, 1, 1)))
	end
	new("UIGradient", hues, { Rotation = 90, Color = ColorSequence.new(rainbow) })
	local tiles = new("ImageLabel", alphas, checker)
	tiles.Size, tiles.BackgroundTransparency = scale(1, 1), 1
	new("UIGradient", tiles, { Transparency = NumberSequence.new(1, 0) })

	local function update(smooth)
		self.Value = Color3.fromHSV(hue, sat, val)
		if args.Flag then Library.ColorAlpha[args.Flag] = alpha end
		fill.BackgroundColor3, fill.BackgroundTransparency = self.Value, 1 - alpha
		field.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
		alphas.BackgroundColor3 = self.Value
		local spots = {
			[fieldCursor] = scale(sat, 1 - val),
			[hueCursor] = scale(0.5, hue),
			[alphaCursor] = scale(1 - alpha, 0.5),
		}
		for cursor, position in spots do
			if smooth then
				tween(cursor, { Position = position }, 0.06)
			else
				cursor.Position = position
			end
		end
		commit(args, self.Value, alpha)
	end

	local function slide(frame, callback)
		drag(frame, function(mouse)
			local at = (Vector2.new(mouse.X, mouse.Y) - frame.AbsolutePosition) / frame.AbsoluteSize
			callback(clamp(at.X, 0, 1), clamp(at.Y, 0, 1))
			update(true)
		end)
	end
	slide(field, function(x, y)
		sat, val, baseVal = x, 1 - y, 1 - y
	end)
	slide(hues, function(_, y)
		hue = y
	end)
	slide(alphas, function(x)
		alpha, baseAlpha = 1 - x, 1 - x
	end)

	function self:Get()
		return self.Value
	end

	function self:GetAlpha()
		return alpha
	end

	function self:Set(color, transparency)
		if type(color) == "table" then
			transparency = transparency or color.Transparency
			color = color.Color or color
		end
		if typeof(color) == "string" then
			local ok, parsed = pcall(Color3.fromHex, color)
			if ok then
				color = parsed
			else
				local red, green, blue = color:match("(%d+)%D+(%d+)%D+(%d+)")
				if red then color = Color3.fromRGB(tonumber(red), tonumber(green), tonumber(blue)) end
			end
		elseif type(color) == "table" then
			if color.R ~= nil and color.G ~= nil and color.B ~= nil then
				color = Color3.new(color.R, color.G, color.B)
			elseif type(color[1]) == "number" and type(color[2]) == "number" and type(color[3]) == "number" then
				color = Color3.new(color[1], color[2], color[3])
			end
		end
		if typeof(color) ~= "Color3" then color = self.Value or default end
		hue, sat, val = color:ToHSV()
		if transparency ~= nil then alpha = clamp(tonumber(transparency) or alpha, 0, 1) end
		baseVal, baseAlpha = val, alpha
		update()
	end
	update()

	local modeRow = new("Frame", picker.Body, {
		Position = offset(7, 198),
		Size = offset(206, 40),
		BackgroundTransparency = 1,
	})
	dropdown(modeRow, {
		Name = "Animations",
		Items = { "Fade", "FadeAlpha", "Rainbow" },
		Multi = true,
		Callback = function(modes)
			if animation then
				animation:Disconnect()
				animation = nil
				val, alpha = baseVal, baseAlpha
				update()
			end
			if #modes == 0 then
				return
			end
			animation = connect(Run.Heartbeat, function(step)
				local wave = math.sin(os.clock() * 4)
				hue = table.find(modes, "Rainbow") and (hue + step * 0.25) % 1 or hue
				val = table.find(modes, "Fade") and baseVal * (0.65 + 0.35 * wave) or baseVal
				alpha = table.find(modes, "FadeAlpha") and (wave + 1) / 2 or baseAlpha
				update()
			end)
		end,
	}, picker)

	local function option(index, name, callback)
		button(menu.Body, index * 15, 15, name, function()
			menu.Show(false)
			callback()
		end)
	end
	option(0, "Paste", function()
		local copied = tostring(getclipboard and getclipboard() or Library.Clipboard)
		local red, green, blue = copied:match("(%d+)%D+(%d+)%D+(%d+)")
		local ok, color = pcall(Color3.fromHex, copied)
		if ok then
			self:Set(color)
		elseif red then
			self:Set(Color3.fromRGB(tonumber(red), tonumber(green), tonumber(blue)))
		end
	end)
	option(1, "Copy", function()
		Library.Clipboard = "#" .. self.Value:ToHex():upper()
		if setclipboard then
			setclipboard(Library.Clipboard)
		end
	end)
	option(2, "Default", function()
		self:Set(default, args.Alpha or 1)
	end)

	swatch.MouseButton1Click:Connect(picker.Toggle)
	swatch.MouseButton2Click:Connect(menu.Toggle)
	return register(args, self)
end

function Window:Page(args)
	local page = setmetatable({ Window = self }, Page)
	local tab, inner = panel(self.Tabs, nil, nil, "Element")
	shade(inner)
	tab.LayoutOrder = #self.Pages
	page.Tab = tab
	page.Label = text(inner, args.Name, { Size = scale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	page.Bar = new("CanvasGroup", inner, {
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = "Accent",
		GroupTransparency = 1,
	})
	page.Frame = new("Frame", self.Content, { Size = scale(1, 1), BackgroundTransparency = 1, Visible = false })
	for name, x in { Left = offset(6, 6), Center = UDim2.new(1 / 3, 2, 0, 6), Right = UDim2.new(2 / 3, -2, 0, 6) } do
		local column, _, padding = scroll(page.Frame, x, UDim2.new(1 / 3, -8, 1, -12), 12, 1)
		padding.PaddingTop = UDim.new(0, 8)
		page[name] = column
	end

	local hit = new("TextButton", tab, { Size = scale(1, 1), BackgroundTransparency = 1 })
	hit.MouseEnter:Connect(function()
		tween(page.Label, { TextColor3 = "Text" })
	end)
	hit.MouseLeave:Connect(function()
		tween(page.Label, { TextColor3 = self.Selected == page and "Text" or "TextInactive" })
	end)
	hit.MouseButton1Click:Connect(function()
		self:Select(page)
	end)

	table.insert(self.Pages, page)
	local space = self.Tabs.AbsoluteSize.X - (#self.Pages - 1)
	for index, other in self.Pages do
		other.Tab.Size = offset(space // #self.Pages + (index <= space % #self.Pages and 1 or 0), 27)
	end
	if #self.Pages == 1 then
		self:Select(page)
	end
	return page
end

function Window:Select(page)
	closePopups()
	if self.Selected == page then
		return
	end
	local before = table.find(self.Pages, self.Selected) or 0
	local right = table.find(self.Pages, page) > before
	self.Selected = page
	for _, other in self.Pages do
		local on = other == page
		other.Frame.Visible = on
		other.Label.FontFace = on and Bold or Regular
		tween(other.Label, { TextColor3 = on and "Text" or "TextInactive" })
		tween(other.Bar, { GroupTransparency = on and 0 or 1 }, 0.3)
	end
	page.Frame.Position = offset(right and 380 or -380, 0)
	tween(page.Frame, { Position = offset(0, 0) }, 0.85)
end

local function title(frame, name)
	local gap = new("Frame", frame, { Position = offset(10, -1), BackgroundColor3 = "Inline" })
	local label = text(frame, name, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = offset(17, 0),
		Size = UDim2.new(1, -34, 0, 14),
		TextColor3 = "Text",
		ZIndex = 2,
	})
	local function fit()
		gap.Size = offset(math.ceil(label.TextBounds.X) + 13, 2)
	end
	label:GetPropertyChangedSignal("TextBounds"):Connect(fit)
	fit()
end

function Page:Section(args)
	local Column = args.Side == "Right" and self.Right or args.Side == "Center" and self.Center or self.Left
	local parent = args.Position and self.Frame or Column
	local frame, inner = panel(parent, args.Position, args.Size, "Inline")
	title(frame, args.Name)
	local list = new("Frame", inner, {
		Position = offset(10, 10),
		Size = UDim2.new(1, -20, 1, -20),
		BackgroundTransparency = 1,
	})
	local layout = new("UIListLayout", list, { SortOrder = Enum.SortOrder.LayoutOrder })
	if not args.Position then
		local function resize()
			frame.Size = UDim2.new(1, 0, 0, layout.AbsoluteContentSize.Y + 20)
		end
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resize)
		resize()
	end
	return setmetatable({ Body = list, Rows = 0, Frame = frame }, Section)
end

function Section:Row(height, class)
	self.Rows += 1
	return new(class or "Frame", self.Body, {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		LayoutOrder = self.Rows,
	})
end

function Section:Toggle(args)
	local row = self:Row(18, "TextButton")
	local fill = shade(new("Frame", box(row, offset(0, 3), offset(12, 12)), {
		Size = scale(1, 0),
		BackgroundColor3 = "Accent",
	}))
	local label = text(row, args.Name, { Position = offset(21, 2), Size = UDim2.new(1, -21, 0, 15) })
	local toggle = {}

	function toggle:Get()
		return self.Value
	end

	function toggle:Set(value)
		self.Value = value or self.Always or false
		tween(label, { TextColor3 = self.Value and "Text" or "TextInactive" })
		tween(fill, { Size = scale(1, self.Value and 1 or 0) }, 0.2)
		commit(args, self.Value)
		if self.Keybind then
			self.Keybind.Active = self.Value
			Library.RefreshKeybinds()
		end
	end

	function toggle:Keypicker(options)
		options.Name = options.Name or args.Name
		return keypicker(row, options, self)
	end

	function toggle:Colorpicker(options)
		return colorpicker(row, options)
	end

	row.MouseEnter:Connect(function()
		tween(label, { TextColor3 = "Text" })
	end)
	row.MouseLeave:Connect(function()
		tween(label, { TextColor3 = toggle.Value and "Text" or "TextInactive" })
	end)
	row.MouseButton1Click:Connect(function()
		toggle:Set(not toggle.Value)
	end)
	toggle.Row = row
	toggle:Set(args.Default)
	return register(args, toggle)
end

function Section:Label(args)
	local row = self:Row(18)
	local label = text(row, args.Name, { Position = offset(-1, 2), Size = UDim2.new(1, 0, 0, 15) })
	return {
		SetText = function(_, value)
			label.Text = value
		end,
		Keypicker = function(_, options)
			options.Name = options.Name or args.Name
			return keypicker(row, options)
		end,
		Colorpicker = function(_, options)
			return colorpicker(row, options)
		end,
	}
end

function Section:Button(args)
	button(self:Row(32), 5, 20, args.Name, args.Callback or function() end)
end

function Section:Dropdown(args)
	return dropdown(self:Row(40), args)
end

function Section:List(args)
	local fill = args.fill or args.Fill
	local height = args.height or args.Height or 366
	local flag = args.flag or args.Flag
	local callback = args.callback or args.Callback
	local items, rows = {}, {}
	local row = self:Row(fill and 0 or height)
	if fill then row.Size = scale(1, 1) end
	local frame, body = panel(row, offset(0, 0), scale(1, 1), "Inline")
	local holder = scroll(body, nil, scale(1, 1), 0, 0)
	local list = { Value = nil }

	local function paint()
		for item, entry in rows do
			local on = item == list.Value
			entry.Label.FontFace = on and Bold or Regular
			entry.Label.TextColor3 = on and Theme.Accent or Theme.TextInactive
			entry.Row.BackgroundColor3 = Theme.Inline
		end
	end

	function list:Get()
		return self.Value
	end

	function list:Set(value, silent)
		self.Value = value
		paint()
		if not silent then
			commit({ Flag = flag, Callback = callback }, value)
		end
	end

	function list:SetItems(values)
		for _, entry in rows do
			entry.Row:Destroy()
		end
		table.clear(rows)
		items = values or {}
		for index, item in items do
			local entry = new("TextButton", holder, {
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundColor3 = "Inline",
				LayoutOrder = index,
			})
			local label = text(entry, tostring(item), {
				Position = offset(6, 0),
				Size = UDim2.new(1, -6, 1, 0),
			})
			entry.MouseEnter:Connect(function()
				tween(entry, { BackgroundColor3 = "HoveredElement" })
			end)
			entry.MouseLeave:Connect(function()
				tween(entry, { BackgroundColor3 = "Inline" })
			end)
			entry.MouseButton1Click:Connect(function()
				list:Set(item)
			end)
			rows[item] = { Row = entry, Label = label }
		end
		paint()
	end

	local initial = args.value
	if initial == nil then initial = args.default end
	if initial == nil then initial = args.Default end
	list:SetItems(args.values or args.Values or args.items or args.Items or {})
	if initial == nil then initial = items[1] end
	if initial ~= nil then
		list:Set(initial, true)
		if flag then Library.Flags[flag] = initial end
	end
	if flag then
		Library.options[flag] = { type = "list", changeState = function(value) list:Set(value) end, args = args }
	end
	return list
end

function Section:Preview(args)
	local fill = args.fill or args.Fill
	local height = args.height or args.Height or 366
	local row = self:Row(fill and 0 or height)
	if fill then row.Size = scale(1, 1) end
	local frame, body = panel(row, offset(0, 0), scale(1, 1), "Inline")
	local viewport = new("ViewportFrame", body, {
		Position = offset(0, 0),
		Size = scale(1, 1),
		BackgroundTransparency = 1,
		Active = true,
		Ambient = Color3.fromRGB(190, 190, 190),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(-0.6, -1, -0.4),
		ZIndex = 1,
	})
	local camera = new("Camera", viewport, { FieldOfView = 40 })
	viewport.CurrentCamera = camera
	local world = new("WorldModel", viewport)
	local label = text(body, args.text or args.Text or "", {
		Position = UDim2.new(0, 4, 1, -24),
		Size = UDim2.new(1, -8, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = "Text",
		ZIndex = 2,
	})
	local input = new("TextButton", body, {
		Position = offset(0, 0),
		Size = scale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 3,
	})
	input.Active = true

	local model, model_size
	local zoom, yaw, pitch = 1, math.rad(45), math.rad(17)

	local function update_camera()
		if not model then return end
		local radius = math.max(model_size.Magnitude * 0.5, 0.1)
		local distance = radius / math.tan(math.rad(camera.FieldOfView) * 0.5) * 1.25 * zoom
		local orbit = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)) * distance
		camera.CFrame = CFrame.lookAt(orbit, Vector3.new(), Vector3.new(0, 1, 0))
	end

	local dragging, last_x, last_y
	input.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, last_x, last_y = true, i.Position.X, i.Position.Y
		end
	end)
	connect(UserInput.InputChanged, function(i)
		if not dragging then return end
		if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local dx, dy = i.Position.X - last_x, i.Position.Y - last_y
		last_x, last_y = i.Position.X, i.Position.Y
		yaw -= dx * 0.01
		pitch = clamp(pitch - dy * 0.01, -math.rad(85), math.rad(85))
		update_camera()
	end)
	connect(UserInput.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	input.MouseWheelForward:Connect(function()
		zoom = clamp(zoom * 0.9, 0.25, 4)
		update_camera()
	end)
	input.MouseWheelBackward:Connect(function()
		zoom = clamp(zoom / 0.9, 0.25, 4)
		update_camera()
	end)

	local preview = {}
	function preview:SetModel(value)
		if model then model:Destroy() end
		model = value
		if not model then return end
		for _, part in model:GetDescendants() do
			local class = part.ClassName
			if class == "Script" or class == "LocalScript" or class == "ModuleScript" or class == "Sound" or class == "ParticleEmitter" or class == "Trail" or class == "Beam" or class == "PointLight" or class == "SpotLight" or class == "SurfaceLight" or class == "Smoke" or class == "Fire" or class == "Sparkles" or class == "ClickDetector" or class == "ProximityPrompt" or class == "BillboardGui" or class == "SurfaceGui" then
				part:Destroy()
			elseif part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
				part.Massless = true
				part.CastShadow = false
			end
		end
		model.Parent = world
		local center, size = model:GetBoundingBox()
		if size.Magnitude < 0.1 then size = Vector3.new(2, 2, 2) end
		model:PivotTo(model:GetPivot() - center.Position)
		model_size = size
		update_camera()
		task.defer(update_camera)
	end
	function preview:SetText(value)
		label.Text = value or ""
	end
	function preview:ResetView()
		zoom, yaw, pitch = 1, math.rad(45), math.rad(17)
		update_camera()
	end
	return preview
end

function Section:Slider(args)
	local min, max, step = args.Min or 0, args.Max or 100, args.Step or 1
	local format = "%." .. #(tostring(step):match("%.(%d+)") or "") .. "f"
	local row = self:Row(33)
	text(row, args.Name, { Position = offset(-1, 0), Size = UDim2.new(1, 0, 0, 15) })
	local bar = box(row, offset(0, 19), UDim2.new(1, 0, 0, 7), "TextButton")
	local fill = shade(new("Frame", bar, { Size = scale(0, 1), BackgroundColor3 = "Accent" }))
	local readout = text(bar, "", { Size = offset(0, 13) })
	local slider = {}

	local function place()
		local width, size = bar.AbsoluteSize.X, readout.TextBounds.X
		local x = clamp(fill.Size.X.Scale * width - size / 2, 0, math.max(width - size, 0))
		readout.Position = offset(math.round(x), 0)
	end
	fill:GetPropertyChangedSignal("Size"):Connect(place)
	bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	readout:GetPropertyChangedSignal("TextBounds"):Connect(place)

	function slider:Get()
		return self.Value
	end

	function slider:Set(value)
		value = format:format(clamp(math.round((value - min) / step) * step + min, min, max))
		self.Value = tonumber(value)
		readout.Text = value .. (args.Suffix or "")
		tween(fill, { Size = scale((self.Value - min) / (max - min), 1) }, 0.15)
		commit(args, self.Value)
	end

	drag(bar, function(mouse)
		slider:Set(min + (max - min) * clamp((mouse.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
	end)
	slider:Set(args.Default or min)
	return register(args, slider)
end

function Section:PlayerList(args)
	local colors = {
		You = Theme.Text,
		Neutral = Color3.fromRGB(200, 200, 200),
		Friendly = Color3.fromRGB(120, 220, 140),
		Enemy = Color3.fromRGB(240, 110, 110),
		Priority = Color3.fromRGB(255, 200, 80),
	}
	local fill = args and (args.fill or args.Fill)
	local row = self:Row(fill and 0 or (args and (args.height or args.Height) or 240))
	if fill then row.Size = scale(1, 1) end
	local frame = box(row, nil, scale(1, 1))
	local holder, layout = scroll(frame, offset(1, 1), UDim2.new(1, -2, 1, -26), 2, 3)
	layout.SortOrder = Enum.SortOrder.Name
	local list, relations, rows = {}, {}, {}

	function list:GetRelation(player)
		return player == LocalPlayer and "You" or relations[player] or "Neutral"
	end

	local function paint()
		for player, row in rows do
			local relation = list:GetRelation(player)
			row.Status.Text, row.Status.TextColor3 = relation, colors[relation]
			tween(row.Label, { TextColor3 = list.Selected == player and "Accent" or "TextInactive" })
		end
	end

	local relationRow = new("Frame", frame, {
		Position = UDim2.new(0, 3, 1, -25),
		Size = UDim2.new(1, -6, 0, 24),
		BackgroundTransparency = 1,
	})
	local relation = dropdown(relationRow, {
		Items = { "Neutral", "Friendly", "Enemy", "Priority" },
		Callback = function(value)
			if list.Selected then
				list:SetRelation(list.Selected, value)
			end
		end,
	})

	function list:SetRelation(player, value)
		relations[player] = value
		if self.Selected == player then
			relation:Set(value, true)
		end
		paint()
	end

	local function add(player)
		if player == LocalPlayer and not args.IncludeSelf then
			return
		end
		local row = new("TextButton", holder, {
			Name = player.Name:lower(),
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
		})
		local icon = new("ImageLabel", row, {
			Position = offset(4, 4),
			Size = offset(20, 20),
			BackgroundTransparency = 1,
			Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"):format(player.UserId),
		})
		new("UICorner", icon, { CornerRadius = UDim.new(1, 0) })
		rows[player] = {
			Row = row,
			Label = text(row, ("%s (@%s)"):format(player.DisplayName, player.Name), {
				Position = offset(30, 7),
				Size = UDim2.new(1, -86, 0, 14),
				TextTruncate = Enum.TextTruncate.AtEnd,
			}),
			Status = text(row, "", {
				Position = UDim2.new(1, -70, 0, 7),
				Size = offset(66, 14),
				FontFace = Bold,
				TextXAlignment = Enum.TextXAlignment.Right,
			}),
		}
		row.MouseEnter:Connect(function()
			tween(rows[player].Label, { TextColor3 = "Text" })
		end)
		row.MouseLeave:Connect(paint)
		row.MouseButton1Click:Connect(function()
			list.Selected = player
			relation:Set(relations[player] or "Neutral", true)
			paint()
			commit(args, player)
		end)
		paint()
	end

	for _, player in Players:GetPlayers() do
		add(player)
	end
	connect(Players.PlayerAdded, add)
	connect(Players.PlayerRemoving, function(player)
		if rows[player] then
			rows[player].Row:Destroy()
			rows[player], relations[player] = nil, nil
		end
		if list.Selected == player then
			list.Selected = nil
		end
	end)
	return list
end

function Window:Preview(args)
	local frame, body = panel(self.Frame, UDim2.new(1, 10, 0, 0), offset(231, 339))
	text(body, args and args.Name or "ESP Preview", { Position = offset(6, 3), Size = offset(219, 12), TextColor3 = "Text" })
	local _, view = panel(body, offset(4, 17), offset(221, 315), "Inline")
	self.Extra = 242

	local function part(x, y, width, height, color)
		return outline(new("Frame", view, {
			Position = offset(x, y),
			Size = offset(width, height),
			BackgroundColor3 = color or Color3.new(1, 1, 1),
		}))
	end
	local function label(value, y)
		return text(view, value, {
			Position = offset(0, y),
			Size = UDim2.new(1, 0, 0, 12),
			TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			Visible = false,
		})
	end

	local chams = { part(87, 60, 45, 39), part(36, 100, 147, 77), part(73, 178, 73, 78) }
	local border = part(12, 39, 195, 236)
	border.BackgroundTransparency = 1
	local line = new("Frame", border, {
		Position = offset(1, 1),
		Size = UDim2.new(1, -2, 1, -2),
		BackgroundTransparency = 1,
	})
	line = new("UIStroke", line, { LineJoinMode = Enum.LineJoinMode.Miter })
	local health = part(6, 39, 2, 236, Color3.fromRGB(0, 255, 42))
	border.Visible, health.Visible = false, false
	local labels = {
		Name = label(LocalPlayer.Name, 24),
		Distance = label("0 meters", 277),
		Weapon = label("Weapon", 289),
	}

	local preview = { Window = self }

	function preview:SetVisible(on)
		frame.Visible = on
		self.Window.Extra = on and 242 or 0
	end

	function preview:Chams(on, color, alpha)
		for _, limb in chams do
			limb.Visible = on
			limb.BackgroundColor3 = color or limb.BackgroundColor3
			limb.BackgroundTransparency = alpha and 1 - alpha or limb.BackgroundTransparency
		end
	end

	function preview:Box(on, color)
		border.Visible = on
		line.Color = color or line.Color
	end

	function preview:Health(on, color, side)
		health.Visible = on
		health.BackgroundColor3 = color or health.BackgroundColor3
		side = side or "left"
		if side == "right" then
			health.Position = offset(211, 39)
			health.Size = offset(2, 236)
		elseif side == "top" then
			health.Position = offset(12, 33)
			health.Size = offset(195, 2)
		elseif side == "bottom" then
			health.Position = offset(12, 279)
			health.Size = offset(195, 2)
		else
			health.Position = offset(6, 39)
			health.Size = offset(2, 236)
		end
		labels.Name.Position = offset(0, side == "top" and 12 or 24)
		labels.Distance.Position = offset(0, side == "bottom" and 291 or 277)
		labels.Weapon.Position = offset(0, side == "bottom" and 303 or 289)
	end

	function preview:Text(name, on, color, value)
		local target = labels[name]
		target.Visible = on
		target.TextColor3 = color or target.TextColor3
		target.Text = value or target.Text
	end

	preview:Chams(true, nil, 0.3)
	preview:Box(false, Color3.new(1, 1, 1))
	return preview
end

local themeFields = {
	{ "Outline", "outline", "Outline" },
	{ "Text", "white", "Text" },
	{ "Hovered Element", "hover", "HoveredElement" },
	{ "Inline", "section", "Inline" },
	{ "Text Stroke", "textStroke", "TextStroke" },
	{ "Border", "frame", "Frame" },
	{ "Text Inactive", "text", "TextInactive" },
	{ "Element", "element", "Element" },
	{ "Background", "background", "Background" },
	{ "Risky", "risky", "Risky" },
	{ "Accent", "accent", "Accent" },
}

local function encode(value)
	local kind = typeof(value)
	if kind == "Color3" then
		return { Kind = "Color3", R = value.R, G = value.G, B = value.B }
	elseif kind == "EnumItem" then
		return { Kind = "Enum", Type = tostring(value.EnumType), Name = value.Name }
	elseif kind == "table" then
		return { Kind = "Array", Items = value }
	elseif kind == "boolean" or kind == "string" or kind == "number" then
		return value
	end
end

local function decode(value)
	if type(value) ~= "table" then
		return value
	elseif value.Kind == "Color3" then
		return Color3.new(value.R, value.G, value.B)
	elseif value.Kind == "Enum" then
		return Enum[value.Type:gsub("^Enum%.", "")][value.Name]
	end
	return value.Items
end

local function read(path)
	local ok, data = pcall(function()
		return Http:JSONDecode(readfile(path))
	end)
	return ok and type(data) == "table" and data or {}
end

local function save(path, data, message)
	local ok = pcall(function()
		writefile(path, Http:JSONEncode(data))
	end)
	Library.Notify(ok and message or "Could not write " .. path, 3)
end

local function input(parent, y, placeholder)
	return text(box(parent, offset(0, y), UDim2.new(1, 0, 0, 22)), "", {
		Position = offset(7, 0),
		Size = UDim2.new(1, -14, 1, 0),
		TextColor3 = "Text",
		PlaceholderColor3 = "TextInactive",
		PlaceholderText = placeholder,
		ClearTextOnFocus = false,
	}, "TextBox")
end

local function cleanName(value)
	value = value:match("^%s*(.-)%s*$")
	return #value > 0 and #value <= 48 and not value:find("[^%w _%-]") and value or nil
end

local function configs(section)
	local path = "pegasus_configs.json"
	local saved, rows, selected = read(path), {}, nil
	local row = section:Row(345)
	local search = input(row, 0, "Search..")
	local list, layout = scroll(box(row, offset(0, 28), UDim2.new(1, 0, 0, 174)), offset(1, 1), UDim2.new(1, -2, 1, -2), 2, 0)
	local name = input(row, 209, "Config name")
	layout.SortOrder = Enum.SortOrder.Name

	local function select(value)
		selected = value
		name.Text = value or ""
		for config, entry in rows do
			tween(entry, { BackgroundTransparency = config == value and 0 or 1 }, 0.18)
			tween(entry.Mark, { BackgroundTransparency = config == value and 0 or 1 }, 0.18)
		end
	end
	local function render()
		for _, entry in rows do
			entry:Destroy()
		end
		table.clear(rows)
		for config in saved do
			if config:lower():find(search.Text:lower(), 1, true) then
				local entry = new("TextButton", list, {
					Name = config,
					Size = UDim2.new(1, 0, 0, 21),
					BackgroundColor3 = "HoveredElement",
					BackgroundTransparency = config == selected and 0 or 1,
				})
				new("Frame", entry, {
					Name = "Mark",
					Size = offset(2, 21),
					BackgroundColor3 = "Accent",
					BackgroundTransparency = config == selected and 0 or 1,
				})
				text(entry, config, {
					Position = offset(8, 0),
					Size = UDim2.new(1, -12, 1, 0),
					TextTruncate = Enum.TextTruncate.AtEnd,
				})
				entry.MouseButton1Click:Connect(function()
					select(config)
				end)
				rows[config] = entry
			end
		end
	end
	search:GetPropertyChangedSignal("Text"):Connect(render)
	render()

	local function store(config, message)
		local values = {}
		for flag, value in Library.Flags do
			values[flag] = encode(value)
		end
		saved[config] = values
		save(path, saved, message .. config)
	end
	local function action(y, caption, callback)
		button(row, y, 22, caption, function()
			callback(selected or cleanName(name.Text))
		end, { Font = Bold, Hover = caption == "Delete" and "Risky" })
	end
	action(238, "Create", function()
		local config = cleanName(name.Text)
		if not config or saved[config] then
			return Library.Notify("Enter a new config name", 3)
		end
		store(config, "Created ")
		render()
		select(config)
	end)
	action(264, "Delete", function(config)
		if saved[config or ""] then
			saved[config] = nil
			save(path, saved, "Deleted " .. config)
			select(nil)
			render()
		end
	end)
	action(290, "Load", function(config)
		for flag, value in saved[config or ""] or {} do
			value = decode(value)
			if Library.Controls[flag] then
				Library.Controls[flag]:Set(value)
			else
				Library.Flags[flag] = value
			end
		end
		Library.Notify(saved[config or ""] and "Loaded " .. config or "Select a config to load", 3)
	end)
	action(316, "Save", function(config)
		if saved[config or ""] then
			store(config, "Saved ")
		else
			Library.Notify("Select a config to save", 3)
		end
	end)
end

local function themes(section)
	local path = "pegasus_themes.json"
	local saved, pickers = read(path), {}
	for _, field in themeFields do
		pickers[field[2]] = section:Label({ Name = field[1] }):Colorpicker({
			Default = Theme[field[3]],
			Callback = function(color)
				Library.SetThemeColor(field[3], color)
			end,
		})
	end
	local function current()
		local values = {}
		for _, field in themeFields do
			values[field[2]] = "#" .. Theme[field[3]]:ToHex():upper()
		end
		return values
	end
	saved.Default = current()
	saved.Lavender = saved.Lavender or {
		outline = "#15121D", white = "#F1EDF9", hover = "#393349", section = "#292536",
		textStroke = "#08060D", frame = "#302B3E", text = "#B7B0C6", element = "#242130",
		background = "#1D1A28", risky = "#D44A70", accent = "#9B82E8",
	}
	local function names()
		local list = {}
		for theme in saved do
			table.insert(list, theme)
		end
		table.sort(list)
		return list
	end

	local list = section:Dropdown({ Name = "Themes", Items = names(), Default = "Default" })
	local row = section:Row(103)
	local name = input(row, 5, "Theme name")
	button(row, 34, 22, "Save Theme", function()
		local theme = cleanName(name.Text) or list.Value
		saved[theme] = current()
		save(path, saved, "Saved theme " .. theme)
		list:SetItems(names())
		list:Set(theme)
	end, { Font = Bold })
	button(row, 61, 22, "Load Theme", function()
		for key, hex in saved[list.Value] do
			local ok, color = pcall(Color3.fromHex, hex)
			if ok and pickers[key] then
				pickers[key]:Set(color)
			end
		end
		Library.Notify("Loaded theme " .. list.Value, 3)
	end, { Font = Bold })
end

function Window:Settings(args)
	local page = self:Page({ Name = args and args.Name or "Settings" })
	configs(page:Section({ Name = "Configs", Side = "Left" }))
	themes(page:Section({ Name = "Theming", Side = "Right" }))
	return page
end

function Library.SetThemeColor(name, color)
	Theme[name] = color
	for object, props in themed do
		if not object.Parent then
			themed[object] = nil
			continue
		end
		for prop, value in props do
			if value == name then
				object[prop] = color
			end
		end
	end
end

local notices = {}
function Library.Notify(message, duration)
	message = tostring(message)
	local size = measure(message, Bold, 296)
	local width, height = clamp(math.ceil(size.X) + 20, 80, 320), math.max(32, math.ceil(size.Y) + 16)
	local frame, inner = panel(Gui, nil, offset(width, height))
	frame.ZIndex = 300
	frame.AnchorPoint = Vector2.new(1, 1)
	frame.Position = UDim2.new(1, width + 16, 1, -8)
	text(inner, message, {
		Position = offset(9, 4),
		Size = UDim2.new(1, -18, 1, -8),
		FontFace = Bold,
		TextColor3 = "Text",
		TextWrapped = true,
	})
	new("Frame", frame, { Position = UDim2.new(1, -2, 0, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = "Accent" })

	local function arrange()
		local bottom = 8
		for _, notice in notices do
			tween(notice, { Position = UDim2.new(1, -8, 1, -bottom) }, 0.3)
			bottom += notice.Size.Y.Offset + 4
		end
	end
	local fade = fader(frame)
	table.insert(notices, 1, frame)
	arrange()
	fade(true)
	task.delay(duration or 4, function()
		table.remove(notices, table.find(notices, frame))
		tween(frame, { Position = UDim2.new(1, width + 16, 1, frame.Position.Y.Offset) }, 0.3)
		fade(false, function()
			frame:Destroy()
		end)
		arrange()
	end)
end

local function keybindList()
	local frame, inner = panel(Gui, offset(20, workspace.CurrentCamera.ViewportSize.Y * 0.55 // 1), offset(86, 28))
	frame.ZIndex = 50
	frame.ClipsDescendants = true
	text(inner, "Keybinds", { Position = offset(9, 0), Size = UDim2.new(1, -16, 0, 26) })
	draggable(inner, frame)

	local rows = {}
	function Library.RefreshKeybinds()
		local count, width = 0, 86
		for _, bind in Library.Keybinds do
			local on = bind.Active and bind.Key ~= nil and (bind.Name or "") ~= ""
			local row = rows[bind]
			if on and not row then
				row = { Frame = new("Frame", inner, { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1 }) }
				row.Frame.Position = offset(-16, 27 + count * 24)
				row.Label = text(row.Frame, "", {
					Position = offset(16, 0),
					Size = UDim2.new(1, -16, 1, 0),
					FontFace = Bold,
					TextColor3 = "Text",
				})
				new("Frame", row.Frame, { Position = offset(0, 2), Size = offset(2, 20), BackgroundColor3 = "Accent" })
				row.Fade = fader(row.Frame)
				row.Label:GetPropertyChangedSignal("TextBounds"):Connect(Library.RefreshKeybinds)
				rows[bind] = row
			end
			if on then
				row.Label.Text = ("%s - %s - %s"):format(keyName(bind.Key), bind.Name, bind.Mode)
				width = math.max(width, math.ceil(row.Label.TextBounds.X) + 27)
				tween(row.Frame, { Position = offset(0, 27 + count * 24) }, 0.42)
				count += 1
			end
			if row and (row.Shown or false) ~= on then
				row.Shown = on
				row.Fade(on)
				if not on then
					tween(row.Frame, { Position = offset(-16, row.Frame.Position.Y.Offset) }, 0.42)
				end
			end
		end
		tween(frame, { Size = offset(width, 28 + count * 24) }, 0.42)
	end
end

function Library.SetShown(on)
	if Library.Shown ~= on then
		Library.Shown = on
		closePopups()
		Library.Window.Fade(on)
	end
end

function Library.Unload()
	for _, connection in connections do
		connection:Disconnect()
	end
	Gui:Destroy()
	getgenv().DXM = nil
end

function Library:Load(args)
	args = args or {}
	if getgenv().DXM then
		getgenv().DXM.Unload()
	end
	getgenv().DXM = self

	local function font(name, weight)
		if not isfile(name .. ".ttf") then
			writefile(name .. ".ttf", game:HttpGet("https://raw.githubusercontent.com/dacces/HolyFonts/main/" .. name .. ".ttf"))
		end
		writefile(name .. ".font", Http:JSONEncode({
			name = name,
			faces = {
				{ name = "Regular", weight = weight.Value, style = "Normal", assetId = getcustomasset(name .. ".ttf") },
			},
		}))
		return Font.new(getcustomasset(name .. ".font"), weight)
	end
	Regular = font("MSSansSerifBitmap", Enum.FontWeight.Regular)
	Bold = font("MSSansSerifBitmapBold", Enum.FontWeight.Bold)

	Gui = new("ScreenGui", gethui(), {
		Name = "DXM",
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 1000,
	})

	local view = workspace.CurrentCamera.ViewportSize
	local position = args.Center == false and offset(80, 60)
		or offset(math.max((view.X - 600) // 2, 0), math.max((view.Y - 498) // 2, 0))
	local frame, inner = panel(Gui, position, offset(600, 498))
	text(inner, args.Title or "dextromethorphan", { Position = offset(9, 0), Size = offset(464, 40) })

	local window = setmetatable({ Frame = frame, Pages = {}, Extra = 0 }, Window)
	self.Window = window
	draggable(new("TextButton", inner, { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }), frame, function()
		return window.Extra
	end)
	window.Content = shade(outline(new("Frame", inner, {
		Position = offset(8, 44),
		Size = UDim2.new(1, -18, 1, -82),
		BackgroundColor3 = "Background",
		ClipsDescendants = true,
	})))
	window.Tabs = outline(new("Frame", inner, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -10),
		Size = UDim2.new(1, -18, 0, 27),
		BackgroundColor3 = "Outline",
	}))
	new("UIListLayout", window.Tabs, {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 1),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	self.Shown = args.AutoShow ~= false
	window.Fade = fader(frame, self.Shown)
	keybindList()

	connect(UserInput.InputBegan, function(input, processed)
		if not processed and input.KeyCode == self.ToggleKey then
			self.SetShown(not self.Shown)
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.MouseButton2 then
			return
		end
		local keep = {}
		for open in popups do
			if inside(open.Frame, input.Position) or inside(open.Anchor, input.Position) then
				keep[open] = true
				if open.Parent then
					keep[open.Parent] = true
				end
			end
		end
		for open in popups do
			if not keep[open] then
				open.Show(false)
			end
		end
	end)
	return self
end

Library.scrolling = false
Library.colorpicking = false
Library.toInvis = {}
Library.options = {}
Library.ColorAlpha = {}
Library.flags = Library.Flags

setmetatable(Library, {
	__index = function(_, key)
		if key == "libColor" then return Theme.Accent end
		if key == "Enabled" then return Library.Shown end
	end,
	__newindex = function(_, key, value)
		if key == "libColor" then
			Library.SetThemeColor("Accent", value)
		elseif key == "Enabled" then
			Library.SetShown(value == true)
		else
			rawset(_, key, value)
		end
	end,
})

function Library:notify(message)
	return Library.Notify(tostring(message), 3)
end

local ConfigFolder = "dxm_configs"
if not isfolder(ConfigFolder) then makefolder(ConfigFolder) end

local function encodeFlag(value)
	local kind = typeof(value)
	if kind == "Color3" then
		return { R = value.R, G = value.G, B = value.B }
	elseif kind == "EnumItem" then
		return { EnumType = tostring(value.EnumType):gsub("^Enum%.", ""), Name = value.Name }
	end
	return value
end

local function decodeFlag(value)
	if type(value) ~= "table" then return value end
	if value.R ~= nil and value.G ~= nil and value.B ~= nil then
		return Color3.new(value.R, value.G, value.B)
	end
	if value.EnumType and value.Name then
		local kind = Enum[value.EnumType]
		return kind and kind[value.Name] or value
	end
	if #value == 3 and type(value[1]) == "number" and type(value[2]) == "number" and type(value[3]) == "number" then
		return Color3.new(value[1], value[2], value[3])
	end
	if #value == 2 and type(value[1]) == "string" and type(value[2]) == "string" and Enum[value[1]] then
		local item = Enum[value[1]][value[2]]
		if item then return item end
	end
	return value
end

local function collectConfig()
	local data = {}
	for flag, value in next, Library.Flags do
		local option = Library.options[flag]
		if not (option and option.args and option.args.skipflag) then
			if option and option.type == "colorpicker" and typeof(value) == "Color3" then
				data[flag] = { Color = "#" .. value:ToHex():upper(), Transparency = Library.ColorAlpha[flag] or 1 }
			else
				data[flag] = encodeFlag(value)
			end
		end
	end
	return data
end

function Library.createConfig()
	local name = tostring(Library.Flags.config_name or "")
	if name == "" then return Library.Notify("Put a name", 3) end
	local path = ConfigFolder .. "/" .. name .. ".cfg"
	if isfile(path) then return Library.Notify(name .. ".cfg already exists!", 3) end
	local ok = pcall(writefile, path, Http:JSONEncode(collectConfig()))
	Library.Notify(ok and ("Created " .. name .. ".cfg") or "Could not write config", 3)
	Library.refreshConfigs()
end

function Library.saveConfig()
	local path = tostring(Library.Flags.selected_config or "")
	if path == "" or not isfile(path) then return Library.Notify("Invalid/No Config Selected", 3) end
	local ok = pcall(writefile, path, Http:JSONEncode(collectConfig()))
	Library.Notify(ok and ("Saved " .. path) or "Could not write config", 3)
end

function Library.loadConfig()
	local path = tostring(Library.Flags.selected_config or "")
	if path == "" or not isfile(path) then return Library.Notify("Config file not found!", 3) end
	local ok, raw = pcall(function() return Http:JSONDecode(readfile(path)) end)
	if not ok or type(raw) ~= "table" then return Library.Notify("Invalid config file!", 3) end
	for flag, value in next, raw do
		local option = Library.options[flag]
		if option and option.type == "colorpicker" and type(value) == "table" and value.Color ~= nil then
			pcall(option.changeState, value.Color, value.Transparency)
		else
			value = decodeFlag(value)
			if option and option.changeState then
				pcall(option.changeState, value)
			else
				Library.Flags[flag] = value
			end
		end
	end
	Library.Notify("Loaded " .. path, 3)
end

function Library.deleteConfig()
	local path = tostring(Library.Flags.selected_config or "")
	if path ~= "" and isfile(path) then
		pcall(delfile, path)
		Library.refreshConfigs()
	end
end

function Library.refreshConfigs()
	local files = {}
	for _, path in next, listfiles(ConfigFolder) do
		if type(path) == "string" then table.insert(files, path) end
	end
	table.sort(files)
	for _, option in next, Library.options do
		if option.type == "cfg" and option.refresh then option.refresh(files) end
	end
end

local function oldColorArgs(args)
	return {
		Default = args.default or args.value or args.color or Theme.Accent,
		Alpha = args.alpha,
		Flag = args.flag,
		Callback = args.callback,
	}
end

local function oldKeyArgs(args)
	return {
		Name = args.text or args.name,
		Default = args.key or args.default,
		Mode = args.mode or args.Mode,
		Flag = args.flag,
	}
end

local function oldKeybind(row, args, toggle)
	local options = oldKeyArgs(args)
	local control = keypicker(row, options, toggle)
	if args.callback then
		options.Callback = function(active)
			if active == true then args.callback() end
		end
	end
	if options.Flag then
		Library.options[options.Flag] = { type = "keybind", changeState = function(value) control:Set(value) end, args = args }
	end
	return control
end

local function oldColorpicker(row, args)
	local control = colorpicker(row, oldColorArgs(args))
	if args.flag then
		local option = Library.options[args.flag]
		if option and option.type == "colorpicker" then
			table.insert(option.controls, control)
		else
			local controls = {control}
			Library.options[args.flag] = {
				type = "colorpicker",
				controls = controls,
				changeState = function(value, alpha)
					for _, color_control in next, controls do
						color_control:Set(value, alpha)
					end
				end,
				args = args,
			}
		end
	end
	return control
end

function Page:new_section(side, name)
	local pos = type(side) == "string" and side:lower() or "left"
	local Side = pos == "right" and "Right" or pos == "center" and "Center" or "Left"
	return self:Section({ Name = name or "", Side = Side })
end

function Page:new_fixed_section(name, position, size)
	return self:Section({ Name = name or "", Position = position, Size = size })
end

function Page:new_editor(args)
	self.Left.Visible = false
	self.Center.Visible = false

	local luas_editor = Instance.new("Frame")
	luas_editor.BackgroundColor3 = Theme.Frame
	luas_editor.BorderSizePixel = 0
	luas_editor.Position = UDim2.fromOffset(6, 14)
	luas_editor.Size = UDim2.new(2 / 3, -12, 1, -20)
	luas_editor.Parent = self.Frame

	local luas_editor_stroke = Instance.new("UIStroke")
	luas_editor_stroke.Color = Theme.Outline
	luas_editor_stroke.LineJoinMode = Enum.LineJoinMode.Miter
	luas_editor_stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	luas_editor_stroke.Parent = luas_editor

	local luas_inner = Instance.new("Frame")
	luas_inner.BackgroundColor3 = Theme.Background
	luas_inner.BorderSizePixel = 0
	luas_inner.Position = UDim2.fromOffset(1, 1)
	luas_inner.Size = UDim2.new(1, -2, 1, -2)
	luas_inner.Parent = luas_editor

	local luas_gutter = Instance.new("Frame")
	luas_gutter.BackgroundColor3 = Theme.Frame
	luas_gutter.BorderSizePixel = 0
	luas_gutter.Position = UDim2.fromOffset(6, 8)
	luas_gutter.Size = UDim2.new(0, 30, 1, -16)
	luas_gutter.ClipsDescendants = true
	luas_gutter.ZIndex = 4
	luas_gutter.Parent = luas_inner

	local luas_gutter_stroke = Instance.new("UIStroke")
	luas_gutter_stroke.Color = Theme.Outline
	luas_gutter_stroke.LineJoinMode = Enum.LineJoinMode.Miter
	luas_gutter_stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	luas_gutter_stroke.Parent = luas_gutter

	local luas_gutter_line = Instance.new("Frame")
	luas_gutter_line.BackgroundColor3 = Theme.Inline
	luas_gutter_line.BorderSizePixel = 0
	luas_gutter_line.Position = UDim2.new(1, -1, 0, 0)
	luas_gutter_line.Size = UDim2.new(0, 1, 1, 0)
	luas_gutter_line.Parent = luas_gutter

	local luas_numbers = Instance.new("TextBox")
	luas_numbers.BackgroundTransparency = 1
	luas_numbers.BorderSizePixel = 0
	luas_numbers.Position = UDim2.fromOffset(0, 2)
	luas_numbers.Size = UDim2.new(1, -4, 0, 20)
	luas_numbers.Text = "1"
	luas_numbers.MultiLine = true
	luas_numbers.TextEditable = false
	luas_numbers.TextWrapped = false
	luas_numbers.ClearTextOnFocus = false
	luas_numbers.TextSize = 11
	luas_numbers.LineHeight = 1.33
	luas_numbers.FontFace = Regular
	luas_numbers.TextColor3 = Theme.TextInactive
	luas_numbers.TextXAlignment = Enum.TextXAlignment.Right
	luas_numbers.TextYAlignment = Enum.TextYAlignment.Top
	luas_numbers.ZIndex = 5
	luas_numbers.Parent = luas_gutter

	local luas_scroll = Instance.new("ScrollingFrame")
	luas_scroll.BackgroundColor3 = Theme.Inline
	luas_scroll.BorderSizePixel = 0
	luas_scroll.Position = UDim2.fromOffset(36, 8)
	luas_scroll.Size = UDim2.new(1, -44, 1, -16)
	luas_scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	luas_scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
	luas_scroll.CanvasSize = UDim2.fromOffset(0, 0)
	luas_scroll.ScrollBarThickness = 0
	luas_scroll.ClipsDescendants = true
	luas_scroll.Parent = luas_inner
	luas_scroll.ScrollBarThickness = 0

	local luas_scroll_stroke = Instance.new("UIStroke")
	luas_scroll_stroke.Color = Theme.Outline
	luas_scroll_stroke.LineJoinMode = Enum.LineJoinMode.Miter
	luas_scroll_stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	luas_scroll_stroke.Parent = luas_scroll

	local luas_syntax = Instance.new("TextLabel")
	luas_syntax.BackgroundColor3 = Theme.Inline
	luas_syntax.BackgroundTransparency = 1
	luas_syntax.BorderSizePixel = 0
	luas_syntax.Position = UDim2.fromOffset(4, 2)
	luas_syntax.Size = UDim2.fromOffset(320, 360)
	luas_syntax.Text = ""
	luas_syntax.RichText = true
	luas_syntax.TextWrapped = false
	luas_syntax.TextSize = 11
	luas_syntax.LineHeight = 1.33
	luas_syntax.FontFace = Regular
	luas_syntax.TextColor3 = Theme.Text
	luas_syntax.TextXAlignment = Enum.TextXAlignment.Left
	luas_syntax.TextYAlignment = Enum.TextYAlignment.Top
	luas_syntax.Active = false
	luas_syntax.ZIndex = 5
	luas_syntax.Parent = luas_scroll

	local luas_input = Instance.new("TextBox")
	luas_input.BackgroundTransparency = 1
	luas_input.BorderSizePixel = 0
	luas_input.Position = UDim2.fromOffset(-10000, -10000)
	luas_input.Size = UDim2.fromOffset(200, 20)
	luas_input.Text = ""
	luas_input.MultiLine = true
	luas_input.ClearTextOnFocus = false
	luas_input.TextWrapped = false
	luas_input.TextSize = 11
	luas_input.LineHeight = 1.33
	luas_input.FontFace = Regular
	luas_input.TextColor3 = Theme.Inline
	luas_input.TextTransparency = 1
	luas_input.TextXAlignment = Enum.TextXAlignment.Left
	luas_input.TextYAlignment = Enum.TextYAlignment.Top
	luas_input.ZIndex = 4
	luas_input.Parent = luas_inner

	local luas_caret = Instance.new("Frame")
	luas_caret.BackgroundColor3 = Theme.Text
	luas_caret.BorderSizePixel = 0
	luas_caret.Position = UDim2.fromOffset(4, 2)
	luas_caret.Size = UDim2.fromOffset(1, 13)
	luas_caret.Visible = false
	luas_caret.ZIndex = 6
	luas_caret.Parent = luas_scroll

	local luas_measure = Instance.new("TextBox")
	luas_measure.BackgroundTransparency = 1
	luas_measure.BorderSizePixel = 0
	luas_measure.Position = UDim2.fromOffset(4, -1000)
	luas_measure.Size = UDim2.fromOffset(100000, 20)
	luas_measure.Text = ""
	luas_measure.MultiLine = true
	luas_measure.TextEditable = false
	luas_measure.TextWrapped = false
	luas_measure.ClearTextOnFocus = false
	luas_measure.TextSize = 11
	luas_measure.LineHeight = 1.33
	luas_measure.FontFace = Regular
	luas_measure.TextTransparency = 1
	luas_measure.TextXAlignment = Enum.TextXAlignment.Left
	luas_measure.TextYAlignment = Enum.TextYAlignment.Top
	luas_measure.Parent = luas_inner

	local luas_glyph = Instance.new("TextBox")
	luas_glyph.BackgroundTransparency = 1
	luas_glyph.BorderSizePixel = 0
	luas_glyph.Position = UDim2.fromOffset(-1000, -1000)
	luas_glyph.Size = UDim2.fromOffset(100, 100)
	luas_glyph.Text = "X"
	luas_glyph.MultiLine = true
	luas_glyph.TextEditable = false
	luas_glyph.TextWrapped = false
	luas_glyph.ClearTextOnFocus = false
	luas_glyph.TextSize = 11
	luas_glyph.LineHeight = 1.33
	luas_glyph.FontFace = Regular
	luas_glyph.TextTransparency = 1
	luas_glyph.TextXAlignment = Enum.TextXAlignment.Left
	luas_glyph.TextYAlignment = Enum.TextYAlignment.Top
	luas_glyph.Parent = luas_inner

	local luas_lines_measure = Instance.new("TextBox")
	luas_lines_measure.BackgroundTransparency = 1
	luas_lines_measure.BorderSizePixel = 0
	luas_lines_measure.Position = UDim2.fromOffset(-1000, -1000)
	luas_lines_measure.Size = UDim2.fromOffset(100, 100)
	luas_lines_measure.Text = "X\nX"
	luas_lines_measure.MultiLine = true
	luas_lines_measure.TextEditable = false
	luas_lines_measure.TextWrapped = false
	luas_lines_measure.ClearTextOnFocus = false
	luas_lines_measure.TextSize = 11
	luas_lines_measure.LineHeight = 1.33
	luas_lines_measure.FontFace = Regular
	luas_lines_measure.TextTransparency = 1
	luas_lines_measure.TextXAlignment = Enum.TextXAlignment.Left
	luas_lines_measure.TextYAlignment = Enum.TextYAlignment.Top
	luas_lines_measure.Parent = luas_inner

	local luas_keywords = {
		["and"] = true,
		["break"] = true,
		["continue"] = true,
		["do"] = true,
		["else"] = true,
		["elseif"] = true,
		["end"] = true,
		["false"] = true,
		["for"] = true,
		["function"] = true,
		["if"] = true,
		["in"] = true,
		["local"] = true,
		["nil"] = true,
		["not"] = true,
		["or"] = true,
		["repeat"] = true,
		["return"] = true,
		["then"] = true,
		["true"] = true,
		["until"] = true,
		["while"] = true,
	}
	local luas_line_step = 15
	local luas_sel_anchor, luas_sel_cursor
	local luas_sel_frames = {}
	local luas_prev_text = ""
	local luas_expected_text
	local luas_dragging = false

	local function luas_clear_selection()
		luas_sel_anchor, luas_sel_cursor = nil, nil
		for _, frame in luas_sel_frames do frame:Destroy() end
		table.clear(luas_sel_frames)
	end

	local function luas_draw_selection()
		for _, frame in luas_sel_frames do frame:Destroy() end
		table.clear(luas_sel_frames)
		local source = luas_input.Text
		local anchor, cursor = luas_sel_anchor, luas_sel_cursor
		if not anchor or not cursor or anchor == cursor then return end
		local sel_start = math.clamp(math.min(anchor, cursor), 1, #source + 1)
		local sel_end = math.clamp(math.max(anchor, cursor), 1, #source + 1)
		if sel_start >= sel_end then return end
		local before = source:sub(1, sel_start - 1)
		local line = select(2, before:gsub("\n", ""))
		local line_start = sel_start - #(before:match("([^\n]*)$") or "")
		local pos = sel_start
		while pos < sel_end do
			local nl = source:find("\n", pos, true)
			local seg_end = nl and math.min(nl, sel_end) or sel_end
			local line_end = source:find("\n", line_start, true) or #source + 1
			local line_text = source:sub(line_start, line_end - 1)
			local col_start = pos - line_start
			local col_end = seg_end - line_start
			luas_measure.Text = line_text:sub(1, col_start)
			local x1 = col_start == 0 and 0 or luas_measure.TextBounds.X
			luas_measure.Text = line_text:sub(1, col_end)
			local x2 = col_end == 0 and 0 or luas_measure.TextBounds.X
			local width = x2 - x1
			if nl and seg_end == nl then width += 4 end
			local frame = Instance.new("Frame")
			frame.BackgroundColor3 = Theme.Accent
			frame.BackgroundTransparency = 0.6
			frame.BorderSizePixel = 0
			frame.Position = UDim2.fromOffset(4 + x1, 2 + line * luas_line_step)
			frame.Size = UDim2.fromOffset(math.max(width, 2), luas_line_step - 1)
			frame.ZIndex = 4
			frame.Active = false
			frame.Parent = luas_scroll
			table.insert(luas_sel_frames, frame)
			if not nl or nl >= sel_end then break end
			pos = nl + 1
			line += 1
			line_start = pos
		end
	end

	local function luas_position_at(position)
		local source = luas_input.Text
		local x = position.X - luas_scroll.AbsolutePosition.X + luas_scroll.CanvasPosition.X - 4
		local y = position.Y - luas_scroll.AbsolutePosition.Y + luas_scroll.CanvasPosition.Y - 2
		local lines = {}
		for line in (source .. "\n"):gmatch("(.-)\n") do table.insert(lines, line) end
		local target_line = math.clamp(math.floor(y / luas_line_step) + 1, 1, #lines)
		local line_text = lines[target_line] or ""
		local start = 1
		for i = 1, target_line - 1 do
			start += #(lines[i] or "") + 1
		end
		local column = 0
		for i = 1, #line_text do
			luas_measure.Text = line_text:sub(1, i)
			if luas_measure.TextBounds.X > x then
				break
			end
			column = i
		end
		return math.clamp(start + column, 1, #source + 1)
	end

	luas_input:GetPropertyChangedSignal("Text"):Connect(function()
		local source = luas_input.Text
		local from_self = luas_expected_text ~= nil and luas_expected_text == source
		luas_expected_text = nil
		local clean = source:gsub("\r\n", "\n"):gsub("\r", "\n"):gsub("\t", "    "):gsub("[%z\1-\8\11-\31]", "")
		if clean ~= source then
			local cursor = math.max(1, luas_input.CursorPosition)
			local before = source:sub(1, cursor - 1):gsub("\r\n", "\n"):gsub("\r", "\n"):gsub("\t", "    "):gsub("[%z\1-\8\11-\31]", "")
			luas_clear_selection()
			luas_expected_text = clean
			luas_prev_text = clean
			luas_input.Text = clean
			luas_input.CursorPosition = math.clamp(#before + 1, 1, #clean + 1)
			return
		end
		if not from_self and luas_sel_anchor and luas_sel_cursor and luas_sel_anchor ~= luas_sel_cursor and source ~= luas_prev_text then
			local old = luas_prev_text
			local prefix = 0
			local limit = math.min(#old, #source)
			while prefix < limit and old:byte(prefix + 1) == source:byte(prefix + 1) do prefix += 1 end
			local suffix = 0
			limit = math.min(#old - prefix, #source - prefix)
			while suffix < limit and old:byte(#old - suffix) == source:byte(#source - suffix) do suffix += 1 end
			local inserted = source:sub(prefix + 1, #source - suffix)
			local sel_start = math.clamp(math.min(luas_sel_anchor, luas_sel_cursor), 1, #old + 1)
			local sel_end = math.clamp(math.max(luas_sel_anchor, luas_sel_cursor), 1, #old + 1)
			local new_text = old:sub(1, sel_start - 1) .. inserted .. old:sub(sel_end)
			local new_cursor = math.clamp(sel_start + #inserted, 1, #new_text + 1)
			luas_clear_selection()
			luas_input.CursorPosition = new_cursor
			if new_text ~= source then
				luas_expected_text = new_text
				luas_prev_text = new_text
				luas_input.Text = new_text
				return
			end
		end
		local result = {}
		local index = 1
		while index <= #source do
			local char = source:sub(index, index)
			local rest = source:sub(index)
			if char == "\n" or char == " " or char == "\t" then
				local stop = index + 1
				while stop <= #source do
					local c = source:sub(stop, stop)
					if c ~= "\n" and c ~= " " and c ~= "\t" then break end
					stop += 1
				end
				result[#result + 1] = source:sub(index, stop - 1)
				index = stop
				continue
			end
			local token, shade
			if rest:sub(1, 2) == "--" then
				token = rest:match("^[^\n]*") or rest
				shade = Theme.TextInactive
			elseif char == '"' or char == "'" then
				local stop = index + 1
				while stop <= #source do
					local next_char = source:sub(stop, stop)
					if next_char == "\\" then
						stop += 2
					elseif next_char == char then
						stop += 1
						break
					else
						stop += 1
					end
				end
				token = source:sub(index, stop - 1)
				shade = Color3.fromRGB(142, 201, 142)
			elseif char:match("[%a_]") then
				token = rest:match("^[%a_][%w_]*") or char
				shade = luas_keywords[token] and Theme.Accent or Theme.Text
			elseif char:match("%d") then
				token = rest:match("^%d[%w%.]*") or char
				shade = Color3.fromRGB(144, 174, 232)
			else
				token = char
				shade = Theme.Text
			end
			local escaped = token:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
			result[#result + 1] = '<font color="#' .. shade:ToHex() .. '">' .. escaped .. '</font>'
			index += #token
		end
		luas_syntax.Text = table.concat(result)

		local line_count, longest = 0, 0
		for text_line in (source .. "\n"):gmatch("(.-)\n") do
			line_count += 1
			if #text_line > longest then longest = #text_line end
		end
		local line_numbers = {}
		for i = 1, line_count do line_numbers[i] = tostring(i) end
		luas_numbers.Text = table.concat(line_numbers, "\n")

		luas_line_step = luas_lines_measure.TextBounds.Y - luas_glyph.TextBounds.Y
		if luas_line_step < 15 then luas_line_step = 15 end
		local width = math.max(330, luas_scroll.AbsoluteSize.X - 8, luas_input.TextBounds.X + 20, longest * 8 + 20)
		local height = math.max(376, luas_scroll.AbsoluteSize.Y - 6, luas_input.TextBounds.Y + 10, line_count * luas_line_step + 14)
		luas_input.TextColor3 = Theme.Inline
		luas_input.TextTransparency = 1
		luas_syntax.Size = UDim2.fromOffset(width, height)
		luas_numbers.Size = UDim2.new(1, -4, 0, height)
		luas_scroll.CanvasSize = UDim2.fromOffset(width + 8, height + 6)
		luas_scroll.ScrollBarThickness = 0
		luas_numbers.Position = UDim2.fromOffset(0, 2 - luas_scroll.CanvasPosition.Y)
		local cursor = math.max(1, luas_input.CursorPosition)
		local before = source:sub(1, cursor - 1)
		local line = select(2, before:gsub("\n", ""))
		local last_line = before:match("([^\n]*)$") or ""
		luas_measure.Text = last_line
		local caret_x = last_line == "" and 0 or luas_measure.TextBounds.X
		luas_caret.Position = UDim2.fromOffset(4 + caret_x, 2 + line * luas_line_step)
		luas_caret.Size = UDim2.fromOffset(1, luas_line_step - 2)
		luas_caret.Visible = luas_input:IsFocused()
		luas_prev_text = source
		luas_draw_selection()
	end)

	luas_input:GetPropertyChangedSignal("CursorPosition"):Connect(function()
		local source = luas_input.Text
		local cursor = math.max(1, luas_input.CursorPosition)
		local before = source:sub(1, cursor - 1)
		local line = select(2, before:gsub("\n", ""))
		local last_line = before:match("([^\n]*)$") or ""
		luas_measure.Text = last_line
		local caret_x = last_line == "" and 0 or luas_measure.TextBounds.X
		luas_caret.Position = UDim2.fromOffset(4 + caret_x, 2 + line * luas_line_step)
		luas_caret.Size = UDim2.fromOffset(1, luas_line_step - 2)
		luas_caret.Visible = luas_input:IsFocused()
	end)

	luas_input.Focused:Connect(function()
		luas_caret.Visible = true
	end)
	luas_input.FocusLost:Connect(function(enter_pressed)
		luas_caret.Visible = false
		luas_dragging = false
		if not enter_pressed then
			luas_clear_selection()
		end
		if enter_pressed then
			task.defer(function()
				if luas_editor.Parent then
					luas_input:CaptureFocus()
				end
			end)
		end
	end)

	luas_scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		luas_numbers.Position = UDim2.fromOffset(0, 2 - luas_scroll.CanvasPosition.Y)
	end)

	luas_scroll.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		luas_input:CaptureFocus()
		local position = luas_position_at(input.Position)
		local shift = UserInput:IsKeyDown(Enum.KeyCode.LeftShift) or UserInput:IsKeyDown(Enum.KeyCode.RightShift)
		if shift then
			if not luas_sel_anchor then
				luas_sel_anchor = math.clamp(luas_input.CursorPosition, 1, #luas_input.Text + 1)
			end
			luas_sel_cursor = position
		else
			luas_sel_anchor, luas_sel_cursor = position, position
		end
		luas_dragging = true
		luas_input.CursorPosition = position
		luas_draw_selection()
	end)

	UserInput.InputChanged:Connect(function(input)
		if not luas_dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local position = luas_position_at(input.Position)
		luas_sel_cursor = position
		luas_input.CursorPosition = position
		luas_draw_selection()
	end)

	UserInput.InputEnded:Connect(function(input)
		if not luas_dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		luas_dragging = false
		if not luas_sel_anchor or not luas_sel_cursor or luas_sel_anchor == luas_sel_cursor then
			luas_clear_selection()
		end
	end)

	UserInput.InputBegan:Connect(function(input)
		if not luas_input:IsFocused() then return end
		local ctrl = UserInput:IsKeyDown(Enum.KeyCode.LeftControl) or UserInput:IsKeyDown(Enum.KeyCode.RightControl)
		if ctrl and input.UserInputType == Enum.UserInputType.Keyboard then
			local source = luas_input.Text
			local anchor, cursor = luas_sel_anchor, luas_sel_cursor
			local selected = anchor and cursor and anchor ~= cursor
			local sel_start = selected and math.clamp(math.min(anchor, cursor), 1, #source + 1) or math.clamp(luas_input.CursorPosition, 1, #source + 1)
			local sel_end = selected and math.clamp(math.max(anchor, cursor), 1, #source + 1) or sel_start
			if input.KeyCode == Enum.KeyCode.A then
				luas_sel_anchor, luas_sel_cursor = 1, #source + 1
				luas_input.CursorPosition = #source + 1
				luas_draw_selection()
				return
			elseif input.KeyCode == Enum.KeyCode.C then
				if selected and setclipboard then pcall(setclipboard, source:sub(sel_start, sel_end - 1)) end
				return
			elseif input.KeyCode == Enum.KeyCode.X then
				if selected then
					if setclipboard then pcall(setclipboard, source:sub(sel_start, sel_end - 1)) end
					local new_text = source:sub(1, sel_start - 1) .. source:sub(sel_end)
					luas_clear_selection()
					if new_text ~= source then
						luas_expected_text = new_text
						luas_prev_text = new_text
						luas_input.Text = new_text
					end
					luas_input.CursorPosition = math.clamp(sel_start, 1, #new_text + 1)
				end
				return
			elseif input.KeyCode == Enum.KeyCode.V then
				local clip = ""
				if getclipboard then
					local ok, value = pcall(getclipboard)
					if ok and value ~= nil then clip = tostring(value) end
				end
				clip = clip:gsub("\r\n", "\n"):gsub("\r", "\n"):gsub("\t", "    "):gsub("[%z\1-\8\11-\31]", "")
				if clip ~= "" or selected then
					local new_text = source:sub(1, sel_start - 1) .. clip .. source:sub(sel_end)
					local new_cursor = sel_start + #clip
					luas_clear_selection()
					if new_text ~= source then
						luas_expected_text = new_text
						luas_prev_text = new_text
						luas_input.Text = new_text
					end
					luas_input.CursorPosition = math.clamp(new_cursor, 1, #new_text + 1)
				end
				return
			end
		end
		if input.KeyCode == Enum.KeyCode.Tab then
			local source = luas_input.Text
			local anchor, cursor = luas_sel_anchor, luas_sel_cursor
			local selected = anchor and cursor and anchor ~= cursor
			local sel_start = selected and math.clamp(math.min(anchor, cursor), 1, #source + 1) or math.clamp(luas_input.CursorPosition, 1, #source + 1)
			local sel_end = selected and math.clamp(math.max(anchor, cursor), 1, #source + 1) or sel_start
			local new_text = source:sub(1, sel_start - 1) .. "    " .. source:sub(sel_end)
			local new_cursor = sel_start + 4
			luas_clear_selection()
			if new_text ~= source then
				luas_expected_text = new_text
				luas_prev_text = new_text
				luas_input.Text = new_text
			end
			luas_input.CursorPosition = math.clamp(new_cursor, 1, #new_text + 1)
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local code = input.KeyCode
			if code == Enum.KeyCode.Left or code == Enum.KeyCode.Right or code == Enum.KeyCode.Up or code == Enum.KeyCode.Down or code == Enum.KeyCode.Home or code == Enum.KeyCode.End or code == Enum.KeyCode.PageUp or code == Enum.KeyCode.PageDown then
				luas_clear_selection()
			end
		end
	end)

	task.spawn(function()
		while luas_editor.Parent do
			task.wait(0.5)
			if luas_input:IsFocused() then
				luas_caret.Visible = not luas_caret.Visible
			else
				luas_caret.Visible = false
			end
		end
	end)

	luas_input.Text = tostring(args and args.text or ""):gsub("\r\n", "\n"):gsub("\r", "\n")
	return {
		Get = function()
			return luas_input.Text
		end,
		Set = function(_, value)
			luas_input.Text = tostring(value or ""):gsub("\r\n", "\n"):gsub("\r", "\n")
		end,
	}
end

function Library:create_page(name)
	return self.Window:Page({ Name = name })
end

function Section:addToggle(args)
	local flag = args.flag or args.text
	local value = args.value
	if value == nil then value = args.default end
	if value == nil then value = args.state end
	local controlArgs = {
		Name = args.text or args.name or flag or "",
		Default = value == true,
		Flag = flag,
	}
	local toggle = self:Toggle(controlArgs)
	controlArgs.Callback = function(state)
		if args.callback then task.spawn(args.callback, state) end
	end
	function toggle:addKeybind(keyArgs)
		return oldKeybind(toggle.Row, keyArgs, toggle)
	end
	function toggle:addColorpicker(colorArgs)
		return oldColorpicker(toggle.Row, colorArgs)
	end
	if flag then
		Library.options[flag] = { type = "toggle", changeState = function(value) toggle:Set(value) end, args = args }
	end
	return toggle
end

function Section:addColorpicker(args)
	local row = self:Row(18)
	text(row, args.text or args.name or args.flag or "", {
		Position = offset(-1, 2),
		Size = UDim2.new(1, -30, 0, 15),
	})
	return oldColorpicker(row, args)
end

function Section:addKeybind(args)
	local row = self:Row(18)
	text(row, args.text or args.name or args.flag or "", {
		Position = offset(-1, 2),
		Size = UDim2.new(1, -70, 0, 15),
	})
	return oldKeybind(row, args)
end

function Section:addButton(args)
	self:Button({
		Name = args.text or args.name or "",
		Callback = function()
			if args.callback then args.callback() end
		end,
	})
end

function Section:addSlider(args)
	local value = args.value
	if value == nil then value = args.default end
	if value == nil then value = args.min or 0 end
	local step = args.float or args.step
	if not step then
		step = math.abs(value - math.floor(value)) > 1e-6 and 0.1 or 1
	end
	local control = self:Slider({
		Name = args.text or args.name or args.flag or "",
		Min = args.min or 0,
		Max = args.max or 100,
		Default = value,
		Step = step,
		Suffix = args.suffix or "",
		Flag = args.flag,
		Callback = args.callback,
	})
	if args.flag then
		Library.options[args.flag] = { type = "slider", changeState = function(v) control:Set(v) end, args = args }
	end
	return control
end

function Section:addDivider()
	local row = self:Row(9)
	new("Frame", row, {
		Position = offset(0, 4),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = "Outline",
	})
end

function Section:addList(args)
	local items = args.values or args.options or {}
	local default = args.value
	if default == nil then default = args.default end
	local multi = args.multiselect == true or args.multi == true
	if multi and type(default) ~= "table" then
		default = default ~= nil and { default } or {}
	end
	local control = self:Dropdown({
		Name = args.text or args.name,
		Items = items,
		Default = default,
		Multi = multi,
		Flag = args.flag,
		Callback = args.callback,
	})
	if args.flag then
		Library.options[args.flag] = { type = "list", changeState = function(value) control:Set(value) end, args = args }
	end
	return control
end

function Section:addTextbox(args)
	local flag = args.flag or args.text
	local row = self:Row(38)
	text(row, args.text or args.name or flag or "", {
		Position = offset(-1, 0),
		Size = UDim2.new(1, 0, 0, 14),
	})
	local box = input(row, 16, args.placeholder or "")
	local value = args.value
	if value == nil then value = args.default end
	box.Text = value ~= nil and tostring(value) or ""
	if flag then Library.Flags[flag] = box.Text end
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if flag then Library.Flags[flag] = box.Text end
		if args.callback then task.spawn(args.callback) end
	end)
	local control = {
		Get = function() return box.Text end,
		Set = function(_, v) box.Text = tostring(v or "") end,
	}
	if flag then
		Library.Controls[flag] = control
		Library.options[flag] = { type = "textbox", changeState = function(v) box.Text = tostring(v or "") end, args = args }
	end
	return control
end

function Section:addConfigbox(args)
	local files = {}
	for _, path in next, listfiles(ConfigFolder) do
		if type(path) == "string" then table.insert(files, path) end
	end
	table.sort(files)
	local control = self:Dropdown({
		Name = args.text,
		Items = files,
		Default = args.value,
		Flag = args.flag,
	})
	if args.flag then
		Library.options[args.flag] = {
			type = "cfg",
			control = control,
			args = args,
			changeState = function(value) control:Set(value) end,
			refresh = function(values)
				control:SetItems(values)
				local current = Library.Flags[args.flag]
				if current and table.find(values, current) then
					control:Set(current, true)
				elseif values[1] then
					control:Set(values[1])
				else
					Library.Flags[args.flag] = nil
					control:Set(nil, true)
				end
			end,
		}
	end
	return control
end

local Menu = Library:Load({
	Title = "dextromethorphan",
	Center = true,
	AutoShow = true,
})
Menu.ToggleKey = nil

return Library, Library
