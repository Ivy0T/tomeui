--[[
	============================================================
	TomeUI  —  a storybook / textbook themed UI library for Roblox
	============================================================
	Version: 1.0.0
	Type:    ModuleScript (run from a LocalScript)

	QUICK START
	--------------------------------------------------------------
	local TomeUI = require(path.to.TomeUI)

	local Book = TomeUI.new({
		Title    = "The Codex of Settings",
		Subtitle = "Edition I — Player Preferences",
	})

	local Chapter1 = Book:AddChapter("Display")
	local Page1    = Chapter1:AddPage("Graphics")

	Page1:AddLabel("Adjust how the world looks.")
	Page1:AddToggle({ Text = "Enable Shadows", Default = true, Callback = function(state) end })
	Page1:AddSlider({ Text = "Field of View", Min = 60, Max = 120, Default = 90, Callback = function(v) end })

	See TomeUI_Documentation.md for the full API reference.
	--------------------------------------------------------------
]]

local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players          = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer

--======================================================
-- Utilities
--======================================================

local function create(className, props, children)
	local inst = Instance.new(className)
	for prop, value in pairs(props or {}) do
		inst[prop] = value
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	return inst
end

local function tween(inst, props, duration, style, direction)
	local info = TweenInfo.new(duration or 0.25, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	local t = TweenService:Create(inst, info, props)
	t:Play()
	return t
end

local function makeDraggable(frame, handle)
	handle = handle or frame
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	handle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
end

local function round(num, increment)
	increment = increment or 1
	return math.floor(num / increment + 0.5) * increment
end

local function clamp(n, minVal, maxVal)
	return math.max(minVal, math.min(maxVal, n))
end

--======================================================
-- Default Theme  ("Antique Textbook")
--======================================================

local DefaultTheme = {
	Cover        = Color3.fromRGB(53, 31, 20),
	CoverAccent  = Color3.fromRGB(90, 56, 34),
	Gold         = Color3.fromRGB(196, 155, 74),
	GoldDim      = Color3.fromRGB(139, 111, 60),
	Page         = Color3.fromRGB(240, 228, 199),
	PageAlt      = Color3.fromRGB(228, 213, 177),
	Ink          = Color3.fromRGB(42, 30, 21),
	InkFaded     = Color3.fromRGB(105, 89, 69),
	Wax          = Color3.fromRGB(133, 33, 33),
	Sage         = Color3.fromRGB(80, 104, 68),
	Shadow       = Color3.fromRGB(18, 11, 7),
	FontHeader   = nil,
	FontBody     = nil,
	FontMono     = nil,
	CornerRadius = UDim.new(0, 8),
}

--======================================================
-- Container  (shared by Page and Section — every "Add___" component lives here)
--======================================================

local Container = {}
Container.__index = Container

function Container.new(parentFrame, book)
	local self = setmetatable({}, Container)
	self.Instance = parentFrame
	self.Book = book
	self._order = 0
	return self
end

function Container:_nextOrder()
	self._order = self._order + 1
	return self._order
end

-- ---------- Label ----------
function Container:AddLabel(text, opts)
	opts = opts or {}
	local theme = self.Book.Theme
	local label = create("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = theme.FontBody,
		RichText = true,
		Text = text or "",
		TextSize = opts.TextSize or 16,
		TextColor3 = opts.Color or theme.Ink,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = self:_nextOrder(),
	})
	label.Parent = self.Instance
	return label
end

-- ---------- Quote (blockquote, great for flavor text) ----------
function Container:AddQuote(text, author)
	local theme = self.Book.Theme
	local holder = create("Frame", {
		Name = "Quote",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = self:_nextOrder(),
	})
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2), Parent = holder })

	local mark = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 30),
		Font = theme.FontHeader,
		Text = "\"",
		TextSize = 36,
		TextColor3 = theme.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	})
	mark.Parent = holder

	local body = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -20, 0, 0),
		Position = UDim2.new(0, 20, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = theme.FontBody,
		RichText = true,
		Text = "<i>" .. (text or "") .. "</i>",
		TextSize = 16,
		TextColor3 = theme.InkFaded,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
	})
	body.Parent = holder

	if author then
		local attribution = create("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -20, 0, 20),
			Position = UDim2.new(0, 20, 0, 0),
			Font = theme.FontBody,
			Text = "— " .. author,
			TextSize = 14,
			TextColor3 = theme.Gold,
			TextXAlignment = Enum.TextXAlignment.Right,
			LayoutOrder = 3,
		})
		attribution.Parent = holder
	end

	holder.Parent = self.Instance
	return holder
end

-- ---------- Divider ----------
function Container:AddDivider()
	local theme = self.Book.Theme
	local line = create("Frame", {
		Name = "Divider",
		BackgroundColor3 = theme.Gold,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 2),
		LayoutOrder = self:_nextOrder(),
	})
	create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = line,
	})
	line.Parent = self.Instance
	return line
end

-- ---------- Button ----------
function Container:AddButton(opts)
	opts = opts or {}
	local theme = self.Book.Theme
	local btn = create("TextButton", {
		Name = "Button",
		AutoButtonColor = false,
		BackgroundColor3 = theme.Cover,
		Size = UDim2.new(1, 0, 0, 38),
		Font = theme.FontHeader,
		Text = opts.Text or "Button",
		TextSize = 16,
		TextColor3 = theme.Gold,
		LayoutOrder = self:_nextOrder(),
	})
	create("UICorner", { CornerRadius = theme.CornerRadius, Parent = btn })
	create("UIStroke", { Color = theme.Gold, Thickness = 1.5, Parent = btn })

	btn.MouseEnter:Connect(function() tween(btn, { BackgroundColor3 = theme.CoverAccent }, 0.15) end)
	btn.MouseLeave:Connect(function() tween(btn, { BackgroundColor3 = theme.Cover }, 0.15) end)
	btn.MouseButton1Down:Connect(function() tween(btn, { Size = UDim2.new(1, 0, 0, 35) }, 0.08) end)
	btn.MouseButton1Up:Connect(function() tween(btn, { Size = UDim2.new(1, 0, 0, 38) }, 0.08) end)
	btn.MouseButton1Click:Connect(function()
		if opts.Callback then task.spawn(opts.Callback) end
	end)

	btn.Parent = self.Instance
	return btn
end

-- ---------- Toggle ----------
function Container:AddToggle(opts)
	opts = opts or {}
	local theme = self.Book.Theme
	local state = opts.Default or false

	local row = create("Frame", { Name = "Toggle", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = self:_nextOrder() })

	local label = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -60, 1, 0),
		Font = theme.FontBody,
		Text = opts.Text or "Toggle",
		TextSize = 16,
		TextColor3 = theme.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	label.Parent = row

	local track = create("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0, 46, 0, 24),
		BackgroundColor3 = state and theme.Sage or theme.InkFaded,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })

	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.new(0, 18, 0, 18),
		Position = state and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
		BackgroundColor3 = theme.Gold,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })
	knob.Parent = track

	local clickCatcher = create("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 1, 0) })
	clickCatcher.Parent = track
	track.Parent = row

	local api = {}
	local function setState(newState, fire)
		state = newState
		tween(knob, { Position = state and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) }, 0.15)
		tween(track, { BackgroundColor3 = state and theme.Sage or theme.InkFaded }, 0.15)
		if fire ~= false and opts.Callback then task.spawn(opts.Callback, state) end
	end
	clickCatcher.MouseButton1Click:Connect(function() setState(not state) end)

	function api:Set(v) setState(v, false) end
	function api:Get() return state end

	row.Parent = self.Instance
	return api
end

-- ---------- Slider ----------
function Container:AddSlider(opts)
	opts = opts or {}
	local theme = self.Book.Theme
	local minVal = opts.Min or 0
	local maxVal = opts.Max or 100
	local increment = opts.Increment or 1
	local value = clamp(opts.Default or minVal, minVal, maxVal)
	local suffix = opts.Suffix or ""

	local row = create("Frame", { Name = "Slider", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = self:_nextOrder() })

	local label = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -50, 0, 20),
		Font = theme.FontBody,
		Text = opts.Text or "Slider",
		TextSize = 15,
		TextColor3 = theme.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	label.Parent = row

	local valueLabel = create("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 60, 0, 20),
		Font = theme.FontMono,
		Text = tostring(value) .. suffix,
		TextSize = 14,
		TextColor3 = theme.Gold,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	valueLabel.Parent = row

	local track = create("Frame", {
		Name = "Track",
		Position = UDim2.new(0, 0, 0, 30),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = theme.PageAlt,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
	create("UIStroke", { Color = theme.GoldDim, Thickness = 1, Parent = track })

	local fill = create("Frame", { Name = "Fill", Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = theme.Wax })
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })
	fill.Parent = track

	local handle = create("Frame", {
		Name = "Handle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(0, 16, 0, 16),
		Position = UDim2.new(0, 0, 0.5, 0),
		BackgroundColor3 = theme.Gold,
		ZIndex = 2,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = handle })
	create("UIStroke", { Color = theme.Cover, Thickness = 1.5, Parent = handle })
	handle.Parent = track
	track.Parent = row

	local function updateVisual()
		local alpha = (value - minVal) / (maxVal - minVal)
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		handle.Position = UDim2.new(alpha, 0, 0.5, 0)
		valueLabel.Text = tostring(value) .. suffix
	end
	updateVisual()

	local dragging = false
	local function setFromX(xPos)
		local rel = clamp((xPos - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local raw = minVal + rel * (maxVal - minVal)
		value = clamp(round(raw, increment), minVal, maxVal)
		updateVisual()
		if opts.Callback then task.spawn(opts.Callback, value) end
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	local api = {}
	function api:Set(v)
		value = clamp(round(v, increment), minVal, maxVal)
		updateVisual()
	end
	function api:Get() return value end

	row.Parent = self.Instance
	return api
end

-- ---------- Dropdown ----------
function Container:AddDropdown(opts)
	opts = opts or {}
	local theme = self.Book.Theme
	local overlay = self.Book.Overlay
	local options = opts.Options or {}
	local selected = opts.Default or options[1]
	local open = false
	local list = nil
	local shade = nil

	local row = create("Frame", { Name = "Dropdown", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 54), LayoutOrder = self:_nextOrder() })

	local label = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 18),
		Font = theme.FontBody,
		Text = opts.Text or "Dropdown",
		TextSize = 14,
		TextColor3 = theme.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	label.Parent = row

	local box = create("TextButton", {
		Name = "Box",
		Position = UDim2.new(0, 0, 0, 22),
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = theme.PageAlt,
		AutoButtonColor = false,
		Font = theme.FontBody,
		Text = "  " .. tostring(selected) .. "   \226\150\190",
		TextSize = 14,
		TextColor3 = theme.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	create("UICorner", { CornerRadius = theme.CornerRadius, Parent = box })
	create("UIStroke", { Color = theme.GoldDim, Thickness = 1, Parent = box })
	box.Parent = row

	local function close()
		open = false
		if list then
			local l = list
			list = nil
			tween(l, { Size = UDim2.new(0, l.Size.X.Offset, 0, 0) }, 0.15)
			task.delay(0.16, function() l:Destroy() end)
		end
		if shade then
			local s = shade
			shade = nil
			s:Destroy()
		end
	end

	local function openList()
		open = true
		shade = create("TextButton", { Name = "Shade", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Text = "", ZIndex = 99 })
		shade.Parent = overlay
		shade.MouseButton1Click:Connect(close)

		local h = math.min(#options, 6) * 28
		list = create("Frame", {
			Name = "List",
			BackgroundColor3 = theme.Page,
			ZIndex = 100,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(box.AbsolutePosition.X, box.AbsolutePosition.Y + box.AbsoluteSize.Y + 4),
			Size = UDim2.fromOffset(box.AbsoluteSize.X, 0),
		})
		create("UICorner", { CornerRadius = theme.CornerRadius, Parent = list })
		create("UIStroke", { Color = theme.Gold, Thickness = 1.5, Parent = list })
		create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
		list.Parent = overlay

		for i, option in ipairs(options) do
			local optBtn = create("TextButton", {
				Name = "Option",
				BackgroundColor3 = theme.Page,
				AutoButtonColor = false,
				Size = UDim2.new(1, 0, 0, 28),
				Font = theme.FontBody,
				Text = tostring(option),
				TextSize = 14,
				TextColor3 = theme.Ink,
				ZIndex = 101,
				LayoutOrder = i,
			})
			optBtn.MouseEnter:Connect(function() tween(optBtn, { BackgroundColor3 = theme.PageAlt }, 0.1) end)
			optBtn.MouseLeave:Connect(function() tween(optBtn, { BackgroundColor3 = theme.Page }, 0.1) end)
			optBtn.MouseButton1Click:Connect(function()
				selected = option
				box.Text = "  " .. tostring(selected) .. "   \226\150\190"
				close()
				if opts.Callback then task.spawn(opts.Callback, selected) end
			end)
			optBtn.Parent = list
		end

		tween(list, { Size = UDim2.fromOffset(box.AbsoluteSize.X, h) }, 0.15)
	end

	box.MouseButton1Click:Connect(function()
		if open then close() else openList() end
	end)

	local api = {}
	function api:Set(v) selected = v; box.Text = "  " .. tostring(selected) .. "   \226\150\190" end
	function api:Get() return selected end
	function api:Refresh(newOptions) options = newOptions end

	row.Parent = self.Instance
	return api
end

-- ---------- Textbox ----------
function Container:AddTextbox(opts)
	opts = opts or {}
	local theme = self.Book.Theme

	local row = create("Frame", { Name = "Textbox", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 54), LayoutOrder = self:_nextOrder() })

	local label = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 18),
		Font = theme.FontBody,
		Text = opts.Text or "Input",
		TextSize = 14,
		TextColor3 = theme.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	label.Parent = row

	local box = create("TextBox", {
		Name = "Box",
		Position = UDim2.new(0, 0, 0, 22),
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = theme.PageAlt,
		Font = theme.FontBody,
		PlaceholderText = opts.Placeholder or "",
		Text = opts.Default or "",
		TextSize = 14,
		TextColor3 = theme.Ink,
		PlaceholderColor3 = theme.InkFaded,
		ClearTextOnFocus = opts.ClearOnFocus or false,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	create("UICorner", { CornerRadius = theme.CornerRadius, Parent = box })
	create("UIStroke", { Color = theme.GoldDim, Thickness = 1, Parent = box })
	create("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = box })
	box.Parent = row

	box.FocusLost:Connect(function(enterPressed)
		if opts.Callback then task.spawn(opts.Callback, box.Text, enterPressed) end
	end)

	local api = {}
	function api:Set(v) box.Text = v end
	function api:Get() return box.Text end

	row.Parent = self.Instance
	return api
end

-- ---------- Keybind ----------
function Container:AddKeybind(opts)
	opts = opts or {}
	local theme = self.Book.Theme
	local currentKey = opts.Default or Enum.KeyCode.Unknown
	local listening = false

	local row = create("Frame", { Name = "Keybind", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = self:_nextOrder() })

	local label = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -90, 1, 0),
		Font = theme.FontBody,
		Text = opts.Text or "Keybind",
		TextSize = 15,
		TextColor3 = theme.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	label.Parent = row

	local keyBtn = create("TextButton", {
		Name = "Key",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0, 84, 0, 28),
		BackgroundColor3 = theme.Cover,
		AutoButtonColor = false,
		Font = theme.FontMono,
		Text = currentKey.Name,
		TextSize = 13,
		TextColor3 = theme.Gold,
	})
	create("UICorner", { CornerRadius = theme.CornerRadius, Parent = keyBtn })
	create("UIStroke", { Color = theme.Gold, Thickness = 1, Parent = keyBtn })
	keyBtn.Parent = row

	keyBtn.MouseButton1Click:Connect(function()
		listening = true
		keyBtn.Text = "..."
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if listening and input.UserInputType == Enum.UserInputType.Keyboard then
			currentKey = input.KeyCode
			keyBtn.Text = currentKey.Name
			listening = false
			if opts.Callback then task.spawn(opts.Callback, currentKey, "changed") end
			return
		end
		if not processed and not listening and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == currentKey then
			if opts.Callback then task.spawn(opts.Callback, currentKey, "pressed") end
		end
	end)

	local api = {}
	function api:Set(keycode) currentKey = keycode; keyBtn.Text = keycode.Name end
	function api:Get() return currentKey end

	row.Parent = self.Instance
	return api
end

-- ---------- Color Picker ----------
function Container:AddColorPicker(opts)
	opts = opts or {}
	local theme = self.Book.Theme
	local overlay = self.Book.Overlay
	local color = opts.Default or Color3.fromRGB(255, 255, 255)
	local open = false
	local panel = nil

	local row = create("Frame", { Name = "ColorPicker", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = self:_nextOrder() })

	local label = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -50, 1, 0),
		Font = theme.FontBody,
		Text = opts.Text or "Color",
		TextSize = 15,
		TextColor3 = theme.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	label.Parent = row

	local swatch = create("TextButton", {
		Name = "Swatch",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0, 34, 0, 24),
		BackgroundColor3 = color,
		AutoButtonColor = false,
		Text = "",
	})
	create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = swatch })
	create("UIStroke", { Color = theme.Gold, Thickness = 1.5, Parent = swatch })
	swatch.Parent = row

	local function close()
		open = false
		if panel then
			local p = panel
			panel = nil
			p:Destroy()
		end
	end

	local function makeChannelSlider(parent, order, channelName, initial, onChange)
		local holder = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = order })
		local lbl = create("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 20, 0, 16),
			Font = theme.FontMono,
			Text = channelName,
			TextSize = 13,
			TextColor3 = theme.Ink,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		lbl.Parent = holder

		local track = create("Frame", { Position = UDim2.new(0, 24, 0, 6), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = theme.Page })
		create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })

		local fill = create("Frame", { Size = UDim2.new(initial / 255, 0, 1, 0), BackgroundColor3 = theme.Wax })
		create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })
		fill.Parent = track

		local handle = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, 14, 0, 14),
			Position = UDim2.new(initial / 255, 0, 0.5, 0),
			BackgroundColor3 = theme.Gold,
			ZIndex = 3,
		})
		create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = handle })
		handle.Parent = track
		track.Parent = holder

		local value = initial
		local dragging = false
		local function setFromX(x)
			local rel = clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
			value = math.floor(rel * 255 + 0.5)
			fill.Size = UDim2.new(rel, 0, 1, 0)
			handle.Position = UDim2.new(rel, 0, 0.5, 0)
			return value
		end
		track.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				setFromX(input.Position.X)
				if onChange then onChange(value) end
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				setFromX(input.Position.X)
				if onChange then onChange(value) end
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)

		holder.Parent = parent
		return holder
	end

	local function openPanel()
		open = true
		panel = create("Frame", {
			Name = "ColorPanel",
			BackgroundColor3 = theme.Page,
			ZIndex = 100,
			AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.fromOffset(swatch.AbsolutePosition.X - 186, swatch.AbsolutePosition.Y + swatch.AbsoluteSize.Y + 4),
			Size = UDim2.fromOffset(220, 0),
		})
		create("UICorner", { CornerRadius = theme.CornerRadius, Parent = panel })
		create("UIStroke", { Color = theme.Gold, Thickness = 1.5, Parent = panel })
		create("UIPadding", {
			PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
			Parent = panel,
		})
		create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6), Parent = panel })

		local preview = create("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = color, LayoutOrder = 0 })
		create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = preview })
		preview.Parent = panel

		local r = math.floor(color.R * 255)
		local g = math.floor(color.G * 255)
		local b = math.floor(color.B * 255)
		local function update(nr, ng, nb)
			r = nr or r
			g = ng or g
			b = nb or b
			color = Color3.fromRGB(r, g, b)
			preview.BackgroundColor3 = color
			swatch.BackgroundColor3 = color
			if opts.Callback then task.spawn(opts.Callback, color) end
		end

		makeChannelSlider(panel, 1, "R", r, function(v) update(v, nil, nil) end)
		makeChannelSlider(panel, 2, "G", g, function(v) update(nil, v, nil) end)
		makeChannelSlider(panel, 3, "B", b, function(v) update(nil, nil, v) end)

		local closeBtn = create("TextButton", {
			Size = UDim2.new(1, 0, 0, 26),
			BackgroundColor3 = theme.Cover,
			AutoButtonColor = false,
			Font = theme.FontHeader,
			Text = "Done",
			TextSize = 14,
			TextColor3 = theme.Gold,
			LayoutOrder = 4,
		})
		create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = closeBtn })
		closeBtn.MouseButton1Click:Connect(close)
		closeBtn.Parent = panel

		panel.Parent = overlay
	end

	swatch.MouseButton1Click:Connect(function()
		if open then close() else openPanel() end
	end)

	local api = {}
	function api:Set(c) color = c; swatch.BackgroundColor3 = c end
	function api:Get() return color end

	row.Parent = self.Instance
	return api
end

-- ---------- Image ----------
function Container:AddImage(assetId, opts)
	opts = opts or {}
	local theme = self.Book.Theme
	local img = create("ImageLabel", {
		Name = "Image",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, opts.Height or 160),
		Image = assetId or "",
		ScaleType = Enum.ScaleType.Fit,
		LayoutOrder = self:_nextOrder(),
	})
	create("UICorner", { CornerRadius = theme.CornerRadius, Parent = img })
	img.Parent = self.Instance
	return img
end

-- ---------- Section (a nested, bordered callout box — itself a Container) ----------
function Container:AddSection(title)
	local theme = self.Book.Theme
	local wrap = create("Frame", {
		Name = "Section",
		BackgroundColor3 = theme.PageAlt,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = self:_nextOrder(),
	})
	create("UICorner", { CornerRadius = theme.CornerRadius, Parent = wrap })
	create("UIStroke", { Color = theme.GoldDim, Thickness = 1, Parent = wrap })
	create("UIPadding", {
		PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
		Parent = wrap,
	})
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = wrap })

	if title then
		local titleLbl = create("TextLabel", {
			Name = "SectionTitle",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 20),
			Font = theme.FontHeader,
			Text = title,
			TextSize = 16,
			TextColor3 = theme.Wax,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 0,
		})
		titleLbl.Parent = wrap
	end

	wrap.Parent = self.Instance
	local section = Container.new(wrap, self.Book)
	section._order = title and 1 or 0
	return section
end

--======================================================
-- Chapter and Book (TomeUI)
--======================================================

local TomeUI = {}
TomeUI.__index = TomeUI

local Chapter = {}
Chapter.__index = Chapter

function TomeUI.new(config)
	config = config or {}
	local self = setmetatable({}, TomeUI)

	self.Theme = {}
	for k, v in pairs(DefaultTheme) do self.Theme[k] = v end
	if config.Theme then
		for k, v in pairs(config.Theme) do self.Theme[k] = v end
	end
	local theme = self.Theme

	self.Chapters = {}
	self.CurrentChapter = nil
	self.CurrentPage = nil
	self.ToggleKey = config.ToggleKey or Enum.KeyCode.RightControl
	self.Visible = true
	self._notifyOrder = 0

	local screenGui = create("ScreenGui", {
		Name = config.Name or "TomeUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100,
	})
	local playerGui = LocalPlayer:WaitForChild("PlayerGui")
	screenGui.Parent = playerGui
	self.ScreenGui = screenGui

	self.Overlay = create("Frame", { Name = "Overlay", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 1000 })
	self.Overlay.Parent = screenGui

	local size = config.Size or UDim2.new(0, 860, 0, 540)

	local shadow = create("Frame", {
		Name = "Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 6, 0.5, 8),
		Size = size,
		BackgroundColor3 = theme.Shadow,
		BackgroundTransparency = 0.5,
		ZIndex = 0,
	})
	create("UICorner", { CornerRadius = UDim.new(0, 14), Parent = shadow })
	shadow.Parent = screenGui
	self.Shadow = shadow

	local main = create("Frame", {
		Name = "Book",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = size,
		BackgroundColor3 = theme.Cover,
		ZIndex = 1,
	})
	create("UICorner", { CornerRadius = UDim.new(0, 14), Parent = main })
	create("UIStroke", { Color = theme.Gold, Thickness = 2, Parent = main })
	main.Parent = screenGui
	self.Main = main

	-- decorative bookmark ribbon sticking out the top
	local ribbon = create("Frame", {
		Name = "Ribbon",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.85, 0, 0, -14),
		Size = UDim2.new(0, 20, 0, 24),
		BackgroundColor3 = theme.Wax,
		ZIndex = 0,
	})
	ribbon.Parent = main

	local titleBar = create("Frame", { Name = "TitleBar", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50) })
	titleBar.Parent = main

	local titleLbl = create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 20, 0, 4),
		Size = UDim2.new(1, -100, 0, 28),
		Font = theme.FontHeader,
		Text = config.Title or "The Tome",
		TextSize = 24,
		TextColor3 = theme.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	titleLbl.Parent = titleBar

	if config.Subtitle then
		local sub = create("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 22, 0, 30),
			Size = UDim2.new(1, -100, 0, 16),
			Font = theme.FontBody,
			Text = config.Subtitle,
			TextSize = 12,
			TextColor3 = theme.GoldDim,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		sub.Parent = titleBar
	end

	local closeBtn = create("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.new(0, 26, 0, 26),
		BackgroundColor3 = theme.Wax,
		AutoButtonColor = false,
		Text = "\226\156\149",
		Font = theme.FontHeader,
		TextSize = 14,
		TextColor3 = theme.Page,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = closeBtn })
	closeBtn.Parent = titleBar
	closeBtn.MouseButton1Click:Connect(function() self:Hide() end)

	makeDraggable(main, titleBar)

	local body = create("Frame", { Name = "Body", Position = UDim2.new(0, 14, 0, 58), Size = UDim2.new(1, -28, 1, -72), BackgroundTransparency = 1 })
	body.Parent = main

	local spine = create("ScrollingFrame", {
		Name = "Spine",
		Size = UDim2.new(0, 150, 1, 0),
		BackgroundColor3 = theme.CoverAccent,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = theme.Gold,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	})
	create("UICorner", { CornerRadius = UDim.new(0, 10), Parent = spine })
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = spine })
	create("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = spine })
	spine.Parent = body
	self.Spine = spine

	local mainPage = create("Frame", { Name = "Pages", Position = UDim2.new(0, 160, 0, 0), Size = UDim2.new(1, -160, 1, 0), BackgroundColor3 = theme.Page })
	create("UICorner", { CornerRadius = UDim.new(0, 10), Parent = mainPage })
	mainPage.Parent = body

	local tabBar = create("ScrollingFrame", {
		Name = "Tabs",
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
	})
	create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Parent = tabBar,
	})
	create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), Parent = tabBar })
	tabBar.Parent = mainPage
	self.TabBar = tabBar

	local contentArea = create("Frame", {
		Name = "Content",
		Position = UDim2.new(0, 0, 0, 40),
		Size = UDim2.new(1, 0, 1, -40),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	})
	contentArea.Parent = mainPage
	self.ContentArea = contentArea

	local footer = create("TextLabel", {
		Name = "Footer",
		Position = UDim2.new(0, 0, 1, -18),
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		Font = theme.FontBody,
		Text = "",
		TextSize = 12,
		TextColor3 = theme.CoverAccent,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	footer.Parent = main
	self.Footer = footer

	local notifs = create("Frame", {
		Name = "Notifications",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 20),
		Size = UDim2.new(0, 280, 1, -40),
		BackgroundTransparency = 1,
		ZIndex = 500,
	})
	create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Parent = notifs,
	})
	notifs.Parent = screenGui
	self.Notifications = notifs

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == self.ToggleKey then
			self:Toggle()
		end
	end)

	return self
end

function TomeUI:AddChapter(name)
	local chapter = setmetatable({}, Chapter)
	chapter.Book = self
	chapter.Name = name
	chapter.Pages = {}
	chapter.LastPage = nil

	local theme = self.Theme
	local btn = create("TextButton", {
		Name = "ChapterTab",
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = theme.CoverAccent,
		AutoButtonColor = false,
		Font = theme.FontHeader,
		Text = name,
		TextSize = 15,
		TextColor3 = theme.Gold,
		LayoutOrder = #self.Chapters + 1,
	})
	create("UICorner", { CornerRadius = UDim.new(0, 6), Parent = btn })

	local indicator = create("Frame", {
		Name = "Indicator",
		Size = UDim2.new(0, 4, 1, -8),
		Position = UDim2.new(0, 0, 0, 4),
		BackgroundColor3 = theme.Gold,
		Visible = false,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = indicator })
	indicator.Parent = btn
	btn.Parent = self.Spine
	chapter.TabButton = btn
	chapter.Indicator = indicator

	btn.MouseButton1Click:Connect(function()
		self:SelectChapter(chapter)
	end)

	table.insert(self.Chapters, chapter)
	if not self.CurrentChapter then
		self:SelectChapter(chapter)
	end
	return chapter
end

function Chapter:AddPage(name)
	local book = self.Book
	local theme = book.Theme

	local scroller = create("ScrollingFrame", {
		Name = "Page_" .. name,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = theme.GoldDim,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	})
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12), Parent = scroller })
	create("UIPadding", {
		PaddingTop = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 20), PaddingBottom = UDim.new(0, 20),
		Parent = scroller,
	})
	scroller.Parent = book.ContentArea

	local page = Container.new(scroller, book)
	page.Name = name
	page.Chapter = self

	local tabBtn = create("TextButton", {
		Name = "PageTab",
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Font = theme.FontBody,
		Text = name,
		TextSize = 14,
		TextColor3 = theme.InkFaded,
		LayoutOrder = #self.Pages + 1,
	})
	create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = tabBtn })

	local underline = create("Frame", {
		Name = "Underline",
		Position = UDim2.new(0, 0, 1, -2),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = theme.Wax,
		Visible = false,
	})
	underline.Parent = tabBtn
	page.TabButton = tabBtn
	page.Underline = underline

	tabBtn.MouseButton1Click:Connect(function()
		book:SelectPage(self, page)
	end)

	table.insert(self.Pages, page)
	if self == book.CurrentChapter and not book.CurrentPage then
		book:SelectPage(self, page)
	end
	return page
end

function TomeUI:SelectChapter(chapter)
	local theme = self.Theme

	if self.CurrentChapter then
		self.CurrentChapter.TabButton.BackgroundColor3 = theme.CoverAccent
		self.CurrentChapter.Indicator.Visible = false
		for _, pg in ipairs(self.CurrentChapter.Pages) do
			pg.TabButton.Parent = nil
		end
	end

	self.CurrentChapter = chapter
	chapter.TabButton.BackgroundColor3 = theme.Cover
	chapter.Indicator.Visible = true

	for _, pg in ipairs(chapter.Pages) do
		pg.TabButton.Parent = self.TabBar
	end

	local targetPage = chapter.LastPage or chapter.Pages[1]
	if targetPage then
		self:SelectPage(chapter, targetPage)
	end
end

function TomeUI:SelectPage(chapter, page)
	local theme = self.Theme

	if self.CurrentPage then
		self.CurrentPage.Instance.Visible = false
		self.CurrentPage.TabButton.TextColor3 = theme.InkFaded
		self.CurrentPage.Underline.Visible = false
	end

	self.CurrentPage = page
	chapter.LastPage = page
	page.Instance.Visible = true
	page.TabButton.TextColor3 = theme.Ink
	page.Underline.Visible = true

	page.Instance.Position = UDim2.new(0.02, 0, 0, 0)
	tween(page.Instance, { Position = UDim2.new(0, 0, 0, 0) }, 0.2)

	local pageIndex = 1
	for i, pg in ipairs(chapter.Pages) do
		if pg == page then
			pageIndex = i
			break
		end
	end
	self.Footer.Text = chapter.Name .. " \226\128\148 Page " .. pageIndex .. " of " .. #chapter.Pages
end

function TomeUI:Notify(title, text, duration)
	duration = duration or 4
	local theme = self.Theme
	self._notifyOrder = self._notifyOrder + 1

	local card = create("Frame", {
		Name = "Notification",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = theme.Page,
		LayoutOrder = self._notifyOrder,
	})
	create("UICorner", { CornerRadius = UDim.new(0, 8), Parent = card })
	create("UIStroke", { Color = theme.Gold, Thickness = 1.5, Parent = card })
	create("UIPadding", {
		PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
		Parent = card,
	})
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2), Parent = card })

	local titleLbl = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 18),
		Font = theme.FontHeader,
		Text = title or "Notice",
		TextSize = 15,
		TextColor3 = theme.Wax,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	})
	titleLbl.Parent = card

	local bodyLbl = create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = theme.FontBody,
		Text = text or "",
		TextSize = 13,
		TextColor3 = theme.Ink,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
	})
	bodyLbl.Parent = card

	card.Parent = self.Notifications
	card.Position = UDim2.new(1, 0, 0, 0)
	tween(card, { Position = UDim2.new(0, 0, 0, 0) }, 0.25)

	task.delay(duration, function()
		if card and card.Parent then
			local t = tween(card, { Position = UDim2.new(1, 50, 0, 0) }, 0.2)
			t.Completed:Wait()
			card:Destroy()
		end
	end)
end

function TomeUI:Show()
	self.Visible = true
	self.Main.Visible = true
	self.Shadow.Visible = true
end

function TomeUI:Hide()
	self.Visible = false
	self.Main.Visible = false
	self.Shadow.Visible = false
end

function TomeUI:Toggle()
	if self.Visible then self:Hide() else self:Show() end
end

function TomeUI:Destroy()
	self.ScreenGui:Destroy()
end

function TomeUI:SetTheme(overrides)
	-- NOTE: this updates the theme table for anything created AFTER this call.
	-- Existing instances are not retroactively recolored — call SetTheme before
	-- adding chapters/pages for a full re-theme.
	for k, v in pairs(overrides) do
		self.Theme[k] = v
	end
end

-- ---------- Remote theme loading ----------
-- Roblox disables loadstring() in live games, so you cannot fetch and execute
-- Lua code from GitHub at runtime. What DOES work is fetching data: this pulls
-- a JSON theme file from a raw GitHub URL and applies it via SetTheme.
--
-- JSON format — each key matches a Theme field (see docs §6), values are
-- either a hex string ("#C49B4A") or an {R=,G=,B=} table (0-255 each):
--   { "Cover": "#3B2314", "Gold": {"R":196,"G":155,"B":74}, "Wax": "#852121" }
--
-- Font/CornerRadius keys are ignored if present (Enum/UDim values can't be
-- safely expressed in generic JSON), so remote themes only affect colors.
function TomeUI:LoadRemoteTheme(url, callback)
	task.spawn(function()
		local HttpService = game:GetService("HttpService")

		local ok, body = pcall(function()
			return HttpService:GetAsync(url)
		end)
		if not ok then
			warn("[TomeUI] Failed to fetch remote theme: " .. tostring(body))
			if callback then callback(false, body) end
			return
		end

		local decodeOk, data = pcall(function()
			return HttpService:JSONDecode(body)
		end)
		if not decodeOk then
			warn("[TomeUI] Failed to decode remote theme JSON: " .. tostring(data))
			if callback then callback(false, data) end
			return
		end

		local overrides = {}
		for key, value in pairs(data) do
			if type(value) == "string" and string.match(value, "^#%x%x%x%x%x%x$") then
				overrides[key] = Color3.fromHex(value)
			elseif type(value) == "table" and value.R and value.G and value.B then
				overrides[key] = Color3.fromRGB(value.R, value.G, value.B)
			end
		end

		self:SetTheme(overrides)
		if callback then callback(true, overrides) end
	end)
end


TomeUI.Container = Container

--======================================================
-- INS-ui style compatibility API
-- Lets existing scripts use TomeUI exactly like:
-- local UI_Library = loadstring(game:HttpGet(URL))()
-- local Window = UI_Library:CreateWindow(...)
-- local Tab = Window:Tab(...)
-- local Section = Tab:Section(...)
--======================================================
local LegacyActiveBook = nil
local LegacyHttpService = game:GetService("HttpService")
local LegacyConfigRegistry = {}
local LegacyConfigIds = {}

local function legacyKeyCode(value)
    if typeof(value) == "EnumItem" then return value end
    if type(value) == "string" then
        local name = (#value == 1) and string.upper(value) or value
        local ok, result = pcall(function() return Enum.KeyCode[name] end)
        if ok and result then return result end
    end
    return Enum.KeyCode.Unknown
end

local function legacyConfigId(prefix, kind, text)
    local base = string.format("%s/%s/%s", tostring(prefix or "UI"), tostring(kind or "Control"), tostring(text or "Unnamed"))
    LegacyConfigIds[base] = (LegacyConfigIds[base] or 0) + 1
    return LegacyConfigIds[base] > 1 and (base .. "#" .. LegacyConfigIds[base]) or base
end

local function legacyRegister(id, getter, setter)
    LegacyConfigRegistry[id] = {Get = getter, Set = setter}
end

local function legacyWrap(container, prefix)
    local legacy = {}

    function legacy:Label(text)
        local label = container:AddLabel(tostring(text or ""))
        local h = {Instance = label}
        function h:SetText(v) label.Text = tostring(v or "") end
        function h:Set(v) label.Text = tostring(v or "") end
        function h:Get() return label.Text end
        return h
    end

    function legacy:Info(text)
        return self:Label("<b>" .. tostring(text or "") .. "</b>")
    end

    function legacy:Divider(title)
        if title and tostring(title) ~= "" then
            container:AddLabel("<b>" .. tostring(title) .. "</b>", {TextSize = 14})
        end
        return container:AddDivider()
    end

    function legacy:Button(text, callback)
        return container:AddButton({Text = tostring(text or "Button"), Callback = callback})
    end

    function legacy:Toggle(text, default, callback)
        local inner = container:AddToggle({Text = tostring(text or "Toggle"), Default = default == true, Callback = callback})
        local h = {}
        local cid = legacyConfigId(prefix, "Toggle", text)
        function h:Set(v) inner:Set(v == true) end
        function h:Get() return inner:Get() end
        function h:AddKeybind(key, mode)
            local kh
            local kid = legacyConfigId(prefix, "Keybind", text)
            kh = container:AddKeybind({
                Text = tostring(text or "Toggle") .. " Keybind",
                Default = legacyKeyCode(key),
                Callback = function(_, event)
                    if event == "pressed" then
                        local state = not h:Get()
                        h:Set(state)
                        if callback then task.spawn(callback, state) end
                    end
                end,
            })
            legacyRegister(kid,
                function() local k = kh:Get(); return k and k.Name or "Unknown" end,
                function(v) kh:Set(legacyKeyCode(v)) end)
            return h
        end
        legacyRegister(cid, function() return h:Get() end, function(v)
            h:Set(v == true)
            if callback then task.spawn(callback, v == true) end
        end)
        return h
    end

    function legacy:Slider(text, default, increment, minValue, maxValue, suffix, callback)
        local inner = container:AddSlider({
            Text = tostring(text or "Slider"), Min = minValue or 0, Max = maxValue or 100,
            Default = default or minValue or 0, Increment = increment or 1, Suffix = suffix or "", Callback = callback,
        })
        local h = {}
        local cid = legacyConfigId(prefix, "Slider", text)
        function h:Set(v) inner:Set(v) end
        function h:Get() return inner:Get() end
        legacyRegister(cid, function() return h:Get() end, function(v) h:Set(v); if callback then task.spawn(callback, h:Get()) end end)
        return h
    end

    function legacy:Dropdown(text, default, options, multi, callback)
        local selectedDefault = type(default) == "table" and default[1] or default
        local inner = container:AddDropdown({
            Text = tostring(text or "Dropdown"), Options = options or {}, Default = selectedDefault,
            Callback = function(v) if callback then task.spawn(callback, {v}) end end,
        })
        local h = {}
        local cid = legacyConfigId(prefix, "Dropdown", text)
        function h:Set(v)
            local selected = type(v) == "table" and v[1] or v
            inner:Set(selected)
            if callback then task.spawn(callback, {selected}) end
        end
        function h:Get() return {inner:Get()} end
        function h:Refresh(v) inner:Refresh(v or {}) end
        legacyRegister(cid, function() return inner:Get() end, function(v) h:Set(v) end)
        return h
    end

    return legacy
end

function TomeUI:CreateWindow(options)
    options = options or {}
    local width, height = 860, 560
    if options.size and typeof(options.size) == "Vector2" then
        width, height = math.max(options.size.X, 860), math.max(options.size.Y, 560)
    end
    LegacyActiveBook = TomeUI.new({
        Title = options.title or options.Title or "TomeUI",
        Subtitle = options.subtitle or options.Subtitle or "",
        Name = "TomeUI_Legacy",
        Size = UDim2.new(0, width, 0, height),
        ToggleKey = Enum.KeyCode.RightControl,
    })
    local window = {}
    function window:Tab(name, icon)
        local chapter = LegacyActiveBook:AddChapter(tostring(name or "Tab"))
        local page = chapter:AddPage("Overview")
        local tab = {}
        function tab:Section(title, side)
            return legacyWrap(page:AddSection(tostring(title or "Section")), tostring(name) .. "/" .. tostring(title))
        end
        return tab
    end
    return window
end

function TomeUI:Notify(title, text, duration)
    if LegacyActiveBook then
        return LegacyActiveBook:Notify(tostring(title or "Notice"), tostring(text or ""), duration or 4)
    end
    warn(string.format("[%s] %s", tostring(title or "Notice"), tostring(text or "")))
end

local function legacyConfigPath(name)
    return "TomeUI_" .. tostring(name or "default"):gsub("[^%w_%-]", "_") .. ".json"
end

function TomeUI:SaveConfig(name)
    if type(writefile) ~= "function" then return false end
    local data = {}
    for id, control in pairs(LegacyConfigRegistry) do
        local ok, value = pcall(control.Get)
        if ok then data[id] = value end
    end
    local ok, encoded = pcall(function() return LegacyHttpService:JSONEncode(data) end)
    if not ok then return false end
    return pcall(writefile, legacyConfigPath(name), encoded)
end

function TomeUI:LoadConfig(name)
    if type(readfile) ~= "function" then return false end
    local ok, body = pcall(readfile, legacyConfigPath(name))
    if not ok then return false end
    local decodedOk, data = pcall(function() return LegacyHttpService:JSONDecode(body) end)
    if not decodedOk or type(data) ~= "table" then return false end
    for id, value in pairs(data) do
        local control = LegacyConfigRegistry[id]
        if control then pcall(control.Set, value) end
    end
    return true
end

return TomeUI
