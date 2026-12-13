-- VantaUI.luau (Loader-Matched Obsidian & Cobalt Animated Theme)
-- Top bar (twin-wing crest + title left, sliding-indicator tabs right),
-- immediate tab selection, rounded section cards, animated pill toggles,
-- circular-knob sliders, dropdowns, HSV+Alpha color picker, keybinds & config serialization.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")

local VantaUI = {}
VantaUI.__index = VantaUI

type Theme = {
	Background: Color3,
	PanelBackground: Color3,
	SectionBackground: Color3,
	ControlBackground: Color3,
	Border: Color3,
	Divider: Color3,
	Accent: Color3,
	Text: Color3,
	MutedText: Color3,
	ActiveTab: Color3,
	InactiveTab: Color3,
	Checkmark: Color3,
}

local DEFAULT_THEME: Theme = {
	Background = Color3.fromRGB(15, 16, 20),
	PanelBackground = Color3.fromRGB(16, 17, 22),
	SectionBackground = Color3.fromRGB(21, 23, 29),
	ControlBackground = Color3.fromRGB(28, 31, 40),
	Border = Color3.fromRGB(38, 42, 54),
	Divider = Color3.fromRGB(32, 36, 48),
	Accent = Color3.fromRGB(48, 118, 255),
	Text = Color3.fromRGB(242, 244, 250),
	MutedText = Color3.fromRGB(132, 138, 156),
	ActiveTab = Color3.fromRGB(48, 118, 255),
	InactiveTab = Color3.fromRGB(128, 134, 150),
	Checkmark = Color3.fromRGB(255, 255, 255),
}

local KEY_ALIASES: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.LeftShift] = "LShift",
	[Enum.KeyCode.RightShift] = "RShift",
	[Enum.KeyCode.LeftControl] = "LCtrl",
	[Enum.KeyCode.RightControl] = "RCtrl",
	[Enum.KeyCode.LeftAlt] = "LAlt",
	[Enum.KeyCode.RightAlt] = "RAlt",
	[Enum.KeyCode.Return] = "Enter",
	[Enum.KeyCode.Backspace] = "Back",
	[Enum.KeyCode.Space] = "Space",
	[Enum.KeyCode.CapsLock] = "Caps",
	[Enum.KeyCode.Tab] = "Tab",
	[Enum.KeyCode.Insert] = "Insert",
	[Enum.KeyCode.Delete] = "Delete",
	[Enum.KeyCode.Home] = "Home",
	[Enum.KeyCode.End] = "End",
	[Enum.KeyCode.PageUp] = "PgUp",
	[Enum.KeyCode.PageDown] = "PgDn",
}

local MOUSE_ALIASES: { [Enum.UserInputType]: string } = {
	[Enum.UserInputType.MouseButton1] = "Mouse 1",
	[Enum.UserInputType.MouseButton2] = "Mouse 2",
	[Enum.UserInputType.MouseButton3] = "Mouse 3",
}

local GLOBAL_ACTIVE_KEY = "__VantaUI_ActiveWindow"

local function cloneTheme(custom: { [string]: Color3 }?): Theme
	local t: any = {}
	for k, v in pairs(DEFAULT_THEME) do
		t[k] = v
	end
	if custom then
		for k, v in pairs(custom) do
			if t[k] ~= nil then
				t[k] = v
			end
		end
	end
	return t :: Theme
end

local function createInstance(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = inst
		end
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function addStroke(parent: Instance, color: Color3, thickness: number?, transparency: number?): UIStroke
	return createInstance("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

local function addCorner(parent: Instance, radius: number)
	return createInstance("UICorner", {
		CornerRadius = UDim.new(0, radius),
		Parent = parent,
	})
end

local function addPadding(parent: Instance, top: number, right: number, bottom: number, left: number): UIPadding
	return createInstance("UIPadding", {
		PaddingTop = UDim.new(0, top),
		PaddingRight = UDim.new(0, right),
		PaddingBottom = UDim.new(0, bottom),
		PaddingLeft = UDim.new(0, left),
		Parent = parent,
	})
end

local function tweenObj(
	obj: Instance,
	duration: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
): Tween
	local info = TweenInfo.new(
		duration,
		style or Enum.EasingStyle.Quart,
		dir or Enum.EasingDirection.Out
	)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

-- Sharp geometric twin-wing crest matching loader.luau
local function createBrandMark(parent: Instance, sizePx: number, position: UDim2, zIndex: number?): Frame
	local container: Frame = createInstance("Frame", {
		Name = "BrandMark",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(sizePx, sizePx),
		BackgroundTransparency = 1,
		ZIndex = zIndex or 7,
		Parent = parent,
	})

	local function wing(name: string, pos: UDim2, size: UDim2, rot: number)
		local bar: Frame = createInstance("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = pos,
			Size = size,
			Rotation = rot,
			BackgroundColor3 = Color3.fromRGB(245, 247, 252),
			BorderSizePixel = 0,
			ZIndex = (zIndex or 7) + 1,
			Parent = container,
		})
		addCorner(bar, 1)
	end

	wing("LeftUpper", UDim2.fromScale(0.27, 0.34), UDim2.fromScale(0.46, 0.14), 24)
	wing("RightUpper", UDim2.fromScale(0.73, 0.34), UDim2.fromScale(0.46, 0.14), -24)
	wing("LeftMid", UDim2.fromScale(0.32, 0.52), UDim2.fromScale(0.36, 0.11), 22)
	wing("RightMid", UDim2.fromScale(0.68, 0.52), UDim2.fromScale(0.36, 0.11), -22)
	wing("CenterBridge", UDim2.fromScale(0.50, 0.53), UDim2.fromScale(0.32, 0.11), 0)
	wing("LeftLeg", UDim2.fromScale(0.42, 0.72), UDim2.fromScale(0.13, 0.34), -12)
	wing("RightLeg", UDim2.fromScale(0.58, 0.72), UDim2.fromScale(0.13, 0.34), 12)

	return container
end

local function resolveGuiParent(): Instance
	local okGethui, hui = pcall(function()
		local fn = (getfenv() :: any).gethui
		if type(fn) == "function" then
			return fn()
		end
		return nil
	end)
	if okGethui and typeof(hui) == "Instance" then
		return hui
	end

	local okCore = pcall(function()
		local probe = Instance.new("Folder")
		probe.Parent = CoreGui
		probe:Destroy()
	end)
	if okCore then
		return CoreGui
	end

	local localPlayer = Players.LocalPlayer
	if not localPlayer then
		Players.PlayerAdded:Wait()
		localPlayer = Players.LocalPlayer
	end
	return localPlayer:WaitForChild("PlayerGui")
end

local function formatKeyName(input: Enum.KeyCode | Enum.UserInputType | string | nil): string
	if input == nil or input == "None" or input == "NONE" then
		return "None"
	end
	if typeof(input) == "EnumItem" then
		if input.EnumType == Enum.KeyCode then
			local kc = input :: Enum.KeyCode
			if kc == Enum.KeyCode.Unknown then
				return "None"
			end
			return KEY_ALIASES[kc] or kc.Name
		elseif input.EnumType == Enum.UserInputType then
			local ut = input :: Enum.UserInputType
			return MOUSE_ALIASES[ut] or ut.Name
		end
	end
	if type(input) == "string" then
		return input
	end
	return "None"
end

local function parseKeyName(name: string?): (Enum.KeyCode | Enum.UserInputType | nil)
	if not name or name == "" or string.lower(name) == "none" then
		return nil
	end
	local lower = string.lower(name)
	for kc, alias in pairs(KEY_ALIASES) do
		if string.lower(alias) == lower or string.lower(kc.Name) == lower then
			return kc
		end
	end
	for ut, alias in pairs(MOUSE_ALIASES) do
		if string.lower(alias) == lower or string.lower(ut.Name) == lower then
			return ut
		end
	end
	for _, kc in ipairs(Enum.KeyCode:GetEnumItems()) do
		if string.lower(kc.Name) == lower then
			return kc
		end
	end
	return nil
end

local function roundStep(value: number, step: number, decimals: number?): number
	local snapped = math.round(value / step) * step
	local dec = decimals
	if dec == nil then
		local s = tostring(step)
		local dot = string.find(s, "%.")
		dec = if dot then (#s - dot) else 0
	end
	local mult = 10 ^ (dec :: number)
	return math.round(snapped * mult) / mult
end

local function formatNumber(value: number, decimals: number?, fixedDecimals: boolean?): string
	local dec = decimals or 0
	if dec <= 0 then
		return tostring(math.round(value))
	end
	local str = string.format("%." .. tostring(dec) .. "f", value)
	if not fixedDecimals then
		str = string.gsub(str, "(%..-)0+$", "%1")
		str = string.gsub(str, "%.$", "")
	end
	return str
end

function VantaUI.new(options: {
	Title: string?,
	Size: UDim2?,
	ToggleKey: Enum.KeyCode?,
	Font: Enum.Font?,
	MediumFont: Enum.Font?,
	Theme: { [string]: Color3 }?,
}?)
	local opts = options or {}

	local env = getfenv() :: any
	local gTable = if type(_G) == "table" then _G else env
	local prev = gTable[GLOBAL_ACTIVE_KEY]
	if type(prev) == "table" and type(prev.Unload) == "function" then
		pcall(prev.Unload, prev)
	end

	local self = setmetatable({}, VantaUI)
	self.Theme = cloneTheme(opts.Theme)
	self.Font = opts.Font or Enum.Font.Gotham
	self.MediumFont = opts.MediumFont or Enum.Font.GothamMedium
	self.BoldFont = Enum.Font.GothamBold
	self.ToggleKey = opts.ToggleKey or Enum.KeyCode.RightShift
	self.Visible = true
	self.IsOpen = true
	self.Unloaded = false

	self._connections = {} :: { RBXScriptConnection }
	self._themeBindings = {} :: { { Object: Instance, Property: string, Key: string } }
	self._unloadCallbacks = {} :: { () -> () }
	self._tabs = {} :: { any }
	self._activeTab = nil :: any
	self._flags = {} :: { [string]: any }
	self._setFlags = {} :: { [string]: (any) -> () }
	self.Flags = self._flags
	self.SetFlags = self._setFlags
	self._controls = {} :: { [string]: any }
	self._keybinds = {} :: { any }
	self._listeningKeybind = nil :: any
	self._activePopupClose = nil :: (() -> ())?
	self._toggling = false

	local guiParent = resolveGuiParent()
	local screenGui: ScreenGui = createInstance("ScreenGui", {
		Name = "AstraUI_ScreenGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100,
		Parent = guiParent,
	})
	self.ScreenGui = screenGui

	local windowSize = opts.Size or UDim2.fromOffset(860, 820)
	local baseW = windowSize.X.Offset
	local baseH = windowSize.Y.Offset

	local mainFrame: Frame = createInstance("Frame", {
		Name = "MainFrame",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = windowSize,
		BackgroundColor3 = self.Theme.Background,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 3,
		Parent = screenGui,
	})
	self.MainFrame = mainFrame
	self.RootHolder = mainFrame
	addCorner(mainFrame, 14)
	self:_bindTheme(mainFrame, "BackgroundColor3", "Background")
	local mainStroke = addStroke(mainFrame, self.Theme.Border, 1, 1)
	self._mainStroke = mainStroke
	self:_bindTheme(mainStroke, "Color", "Border")

	-- Subtle ambient corner tint matching loader window
	createInstance("UIGradient", {
		Rotation = 35,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 27, 40)),
			ColorSequenceKeypoint.new(0.45, self.Theme.Background),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 18, 24)),
		}),
		Parent = mainFrame,
	})

	-- Responsive scale + pop-in animation
	local uiScale: UIScale = createInstance("UIScale", {
		Parent = mainFrame,
	})
	self._uiScale = uiScale

	local function computeBaseScale(): number
		local cam = workspace.CurrentCamera
		if not cam then
			return 1
		end
		local vp = cam.ViewportSize
		local scaleX = (vp.X - 40) / math.max(baseW, 1)
		local scaleY = (vp.Y - 40) / math.max(baseH, 1)
		return math.clamp(math.min(1, scaleX, scaleY), 0.55, 1)
	end

	self._baseScale = computeBaseScale()
	uiScale.Scale = self._baseScale * 0.92
	if workspace.CurrentCamera then
		self:_trackConnection(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			self._baseScale = computeBaseScale()
			if self.Visible and not self.Unloaded then
				uiScale.Scale = self._baseScale
			end
		end))
	end

	-- Direct frame avoids full-window offscreen compositing
	local windowCanvas: Frame = createInstance("Frame", {
		Name = "WindowCanvas",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 4,
		Parent = mainFrame,
	})
	self._windowCanvas = windowCanvas

	-- Top Header Bar (Brand mark + Title left, Sliding Tabs right)
	local headerBar: Frame = createInstance("Frame", {
		Name = "HeaderBar",
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = self.Theme.PanelBackground,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = windowCanvas,
	})
	self:_bindTheme(headerBar, "BackgroundColor3", "PanelBackground")
	-- ClipsDescendants does not clip to UICorner, so the header follows the window's
	-- curve itself: round it, then square off its bottom edge with a filler strip.
	addCorner(headerBar, 14)
	local headerFill: Frame = createInstance("Frame", {
		Name = "HeaderSquareFill",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundColor3 = self.Theme.PanelBackground,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = headerBar,
	})
	self:_bindTheme(headerFill, "BackgroundColor3", "PanelBackground")

	local headerDivider: Frame = createInstance("Frame", {
		Name = "HeaderDivider",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = self.Theme.Divider,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = headerBar,
	})
	self:_bindTheme(headerDivider, "BackgroundColor3", "Divider")

	local brandMark = createBrandMark(headerBar, 22, UDim2.fromOffset(25, 25), 7)
	local brandScale: UIScale = createInstance("UIScale", { Parent = brandMark })
	local titleLabel: TextLabel = createInstance("TextLabel", {
		Name = "TitleLabel",
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(0, 74, 1, 0),
		BackgroundTransparency = 1,
		Font = self.BoldFont,
		Text = opts.Title or "Astra.WTF",
		TextColor3 = self.Theme.Text,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 7,
		Parent = headerBar,
	})
	self.TitleLabel = titleLabel
	self:_bindTheme(titleLabel, "TextColor3", "Text")

	-- Live status pill matching loader aesthetic
	local statusPill: Frame = createInstance("Frame", {
		Name = "StatusPill",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(122, 25),
		Size = UDim2.fromOffset(56, 18),
		BackgroundColor3 = self.Theme.SectionBackground,
		BorderSizePixel = 0,
		ZIndex = 7,
		Parent = headerBar,
	})
	addCorner(statusPill, 9)
	addStroke(statusPill, self.Theme.Border, 1, 0.25)
	self:_bindTheme(statusPill, "BackgroundColor3", "SectionBackground")

	local liveDot: Frame = createInstance("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 7, 0.5, 0),
		Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = Color3.fromRGB(72, 199, 142),
		BorderSizePixel = 0,
		ZIndex = 8,
		Parent = statusPill,
	})
	addCorner(liveDot, 3)
	createInstance("TextLabel", {
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -18, 1, 0),
		BackgroundTransparency = 1,
		Font = self.BoldFont,
		Text = "LIVE",
		TextColor3 = self.Theme.MutedText,
		TextSize = 10,
		ZIndex = 8,
		Parent = statusPill,
	})

	-- Tab bar container + shared sliding underline overlay
	local tabArea: Frame = createInstance("Frame", {
		Name = "TabArea",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 0),
		Size = UDim2.new(1, -230, 1, 0),
		BackgroundTransparency = 1,
		ZIndex = 6,
		Parent = headerBar,
	})

	local tabBar: Frame = createInstance("Frame", {
		Name = "TabBar",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 6,
		Parent = tabArea,
	})
	self.TabBar = tabBar
	createInstance("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 20),
		Parent = tabBar,
	})

	local tabIndicator: Frame = createInstance("Frame", {
		Name = "SlidingTabIndicator",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(1, -24, 1, -2),
		Size = UDim2.fromOffset(0, 2),
		BackgroundColor3 = self.Theme.Accent,
		BorderSizePixel = 0,
		ZIndex = 9,
		Parent = tabArea,
	})
	addCorner(tabIndicator, 1)
	self:_bindTheme(tabIndicator, "BackgroundColor3", "Accent")
	self._tabIndicator = tabIndicator
	self._tabArea = tabArea

	-- Content Body (Clipped viewport for direct tab pages)
	local contentShell: Frame = createInstance("Frame", {
		Name = "ContentShell",
		Position = UDim2.fromOffset(0, 50),
		Size = UDim2.new(1, 0, 1, -50),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 4,
		Parent = windowCanvas,
	})
	self.ContentShell = contentShell

	-- Floating Popup Layer
	local popupLayer: Frame = createInstance("Frame", {
		Name = "PopupLayer",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 50,
		Parent = screenGui,
	})
	self.PopupLayer = popupLayer

	-- Toast Notification Stack (top-left, rounded obsidian + cobalt bar)
	local notifHolder: Frame = createInstance("Frame", {
		Name = "NotifHolder",
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.fromOffset(320, 420),
		BackgroundTransparency = 1,
		ZIndex = 60,
		Parent = screenGui,
	})
	self.NotifHolder = notifHolder
	createInstance("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
		Parent = notifHolder,
	})

	-- Drag from header
	self:_attachDrag(headerBar, mainFrame)

	-- Animate initial boot pop-in
	mainFrame.BackgroundTransparency = 0
	tweenObj(uiScale, 0.45, { Scale = self._baseScale }, Enum.EasingStyle.Back)
	tweenObj(mainStroke, 0.45, { Transparency = 0.15 })

	-- Global Input Handling
	self:_trackConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if self.Unloaded then
			return
		end

		if self._listeningKeybind then
			local target = self._listeningKeybind
			self._listeningKeybind = nil
			if input.UserInputType == Enum.UserInputType.Keyboard then
				if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
					target:Set(nil)
				elseif input.KeyCode ~= Enum.KeyCode.Unknown then
					target:Set(input.KeyCode)
				end
			elseif MOUSE_ALIASES[input.UserInputType] then
				target:Set(input.UserInputType)
			end
			return
		end

		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == self.ToggleKey then
			self:SetVisible(not self.Visible)
			return
		end

		if self._activePopupClose and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2) then
			if not self:_isPointerInsidePopup(input.Position) then
				self:_closePopups()
			end
		end

		if gameProcessed then
			return
		end

		for _, kb in ipairs(self._keybinds) do
			kb:_handleInputBegan(input)
		end
	end))

	self:_trackConnection(UserInputService.InputEnded:Connect(function(input)
		if self.Unloaded then
			return
		end
		for _, kb in ipairs(self._keybinds) do
			kb:_handleInputEnded(input)
		end
	end))

    self:_trackConnection(UserInputService.WindowFocusReleased:Connect(function()
        for _, kb in ipairs(self._keybinds) do
            if type(kb._release) == "function" then pcall(kb._release, kb, false) end
        end
    end))
	self:_trackConnection(screenGui.Destroying:Connect(function()
		if not self.Unloaded then
			self:Unload()
		end
	end))

	gTable[GLOBAL_ACTIVE_KEY] = self
	return self
end

function VantaUI:_trackConnection(conn: RBXScriptConnection): RBXScriptConnection
	table.insert(self._connections, conn)
	return conn
end

function VantaUI:_bindTheme(object: Instance, property: string, key: string)
	table.insert(self._themeBindings, {
		Object = object,
		Property = property,
		Key = key,
	})
end

function VantaUI:_rebindTheme(object: Instance, property: string, newKey: string)
	for _, binding in ipairs(self._themeBindings) do
		if binding.Object == object and binding.Property == property then
			binding.Key = newKey
			return
		end
	end
	self:_bindTheme(object, property, newKey)
end

function VantaUI:_closePopups()
	if self._activePopupClose then
		local closeFn = self._activePopupClose
		self._activePopupClose = nil
		closeFn()
	end
end

function VantaUI:_isPointerInsidePopup(pos: Vector3): boolean
	for _, child in ipairs(self.PopupLayer:GetChildren()) do
		if child:IsA("GuiObject") and child.Visible then
			local absPos = child.AbsolutePosition
			local absSize = child.AbsoluteSize
			if pos.X >= absPos.X and pos.X <= absPos.X + absSize.X and pos.Y >= absPos.Y and pos.Y <= absPos.Y + absSize.Y then
				return true
			end
		end
	end
	return false
end

function VantaUI:_attachDrag(handle: GuiObject, target: GuiObject)
	local dragging = false
	local dragStart = Vector2.zero
	local startPos = target.Position

	self:_trackConnection(handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = target.Position
			self:_closePopups()
		end
	end))

	self:_trackConnection(UserInputService.InputChanged:Connect(function(input)
		if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
			target.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))

	self:_trackConnection(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end))
end

function VantaUI:SetVisible(visible: boolean)
	if self.Unloaded or self.Visible == visible then
		return
	end
	self.Visible, self.IsOpen = visible, visible
	self._visibilityToken = (self._visibilityToken or 0) + 1
	local token = self._visibilityToken
	local scale, stroke = self._uiScale, self._mainStroke
	local base = self._baseScale

	if not visible then
		self:_closePopups()
		tweenObj(scale, 0.16, { Scale = base * 0.94 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tweenObj(stroke, 0.16, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.16, function()
			-- A quick re-open bumps the token, so a stale close never hides the window.
			if not self.Unloaded and self._visibilityToken == token then
				self.MainFrame.Visible = false
			end
		end)
		return
	end

	self.MainFrame.Visible = true
	self.MainFrame.BackgroundTransparency = 0
	scale.Scale = base * 0.94
	stroke.Transparency = 1
	tweenObj(scale, 0.3, { Scale = base }, Enum.EasingStyle.Back)
	tweenObj(stroke, 0.3, { Transparency = 0.15 })
end

function VantaUI:OnUnload(fn: () -> ())
	table.insert(self._unloadCallbacks, fn)
end

function VantaUI:Notify(text: string, duration: number?, accentColor: Color3?)
	if self.Unloaded or not self.NotifHolder then
		return
	end
	local dur = duration or 3
	local barColor = accentColor or self.Theme.Accent

	local holder: Frame = createInstance("Frame", {
		Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ZIndex = 61,
		Parent = self.NotifHolder,
	})

	local card: Frame = createInstance("Frame", {
		Position = UDim2.fromOffset(-24, 0),
		Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = self.Theme.SectionBackground,
		BorderSizePixel = 0,
		ZIndex = 61,
		Parent = holder,
	})
	addCorner(card, 8)
	addStroke(card, self.Theme.Border, 1, 0.2)

	local bar: Frame = createInstance("Frame", {
		Size = UDim2.new(0, 3, 1, 0),
		BackgroundColor3 = barColor,
		BorderSizePixel = 0,
		ZIndex = 62,
		Parent = card,
	})
	addCorner(bar, 2)

	local lbl: TextLabel = createInstance("TextLabel", {
		Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = self.MediumFont,
		Text = text,
		TextColor3 = self.Theme.Text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 62,
		Parent = card,
	})
	addPadding(lbl, 0, 14, 0, 14)

	tweenObj(card, 0.28, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)

	task.delay(dur, function()
		if card and card.Parent then
			local outT = tweenObj(card, 0.22, { Position = UDim2.fromOffset(-18, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			outT.Completed:Wait()
			if holder and holder.Parent then
				holder:Destroy()
			end
		end
	end)
end

function VantaUI:SetTitle(text: string)
	self.TitleLabel.Text = text
end

function VantaUI:SetThemeColor(key: string, color: Color3)
	if (self.Theme :: any)[key] == nil then
		return
	end
	(self.Theme :: any)[key] = color
	if key == "Accent" then
		self.Theme.ActiveTab = color
	end
	for _, binding in ipairs(self._themeBindings) do
		if binding.Key == key and binding.Object.Parent ~= nil then
			(binding.Object :: any)[binding.Property] = color
		end
	end
	for _, tab in ipairs(self._tabs) do
		tab:_refreshStyle(true)
	end
end

function VantaUI:ExportConfig(): string
	local payload: { [string]: any } = {}
	for flag, control in pairs(self._controls) do
		if type(control.Serialize) == "function" then
			payload[flag] = control:Serialize()
		end
	end
	return HttpService:JSONEncode(payload)
end

function VantaUI:ImportConfig(jsonText: string): (boolean, string?)
    if self.Unloaded then return false, "Menu is unloaded" end
    local ok, decoded = pcall(function() return HttpService:JSONDecode(jsonText) end)
    if not ok or type(decoded) ~= "table" then return false, "Invalid JSON config" end
    local plan = {}
    for flag, value in pairs(decoded) do
        local control = self._controls[flag]
        if control and type(control.Deserialize) == "function" then
            if type(control.Serialize) ~= "function" then return false, "Cannot snapshot " .. tostring(flag) end
            local saved, original = pcall(control.Serialize, control)
            if not saved then return false, "Cannot snapshot " .. tostring(flag) .. ": " .. tostring(original) end
            if type(value) ~= type(original) then return false, "Invalid config value type for " .. tostring(flag) end
            if type(value) == "number" and (value ~= value or math.abs(value) == math.huge) then
                return false, "Non-finite config value for " .. tostring(flag)
            end
            plan[#plan + 1] = { flag = flag, control = control, value = value, original = original }
        end
    end
    table.sort(plan, function(a, b) return tostring(a.flag) < tostring(b.flag) end)
    for i, item in ipairs(plan) do
        local applied, err = pcall(item.control.Deserialize, item.control, item.value)
        if not applied then
            local rollback_errors = {}
            for j = i, 1, -1 do
                local prior = plan[j]
                local restored, restore_err = pcall(prior.control.Deserialize, prior.control, prior.original)
                if not restored then rollback_errors[#rollback_errors + 1] = tostring(prior.flag) .. ": " .. tostring(restore_err) end
            end
            local message = "Failed config control " .. tostring(item.flag) .. ": " .. tostring(err)
            if #rollback_errors > 0 then message = message .. "; rollback failed: " .. table.concat(rollback_errors, "; ") end
            return false, message
        end
    end
    return true, nil
end

function VantaUI:Unload()
	if self.Unloaded then
		return
	end
	self.Unloaded = true
	self.IsOpen = false
    for _, kb in ipairs(self._keybinds) do
        if type(kb._release) == "function" then pcall(kb._release, kb, true) end
    end
	self:_closePopups()

	for _, fn in ipairs(self._unloadCallbacks) do
		pcall(fn)
	end
	table.clear(self._unloadCallbacks)

	for _, conn in ipairs(self._connections) do
		if conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(self._connections)
	table.clear(self._themeBindings)
	table.clear(self._keybinds)
	table.clear(self._controls)
	table.clear(self._setFlags)

	local env = getfenv() :: any
	local gTable = if type(_G) == "table" then _G else env
	if gTable[GLOBAL_ACTIVE_KEY] == self then
		gTable[GLOBAL_ACTIVE_KEY] = nil
	end

	if self.ScreenGui and self.ScreenGui.Parent then
		self.ScreenGui:Destroy()
	end
end

function VantaUI:_moveTabIndicator(button: TextButton, instant: boolean?)
	local areaPos = self._tabArea.AbsolutePosition
	local btnPos = button.AbsolutePosition
	local btnSize = button.AbsoluteSize
	if btnSize.X <= 0 then
		return
	end
	local relCenter = (btnPos.X - areaPos.X) + btnSize.X * 0.5
	local targetPos = UDim2.new(0, relCenter, 1, -2)
	local targetSize = UDim2.fromOffset(btnSize.X + 8, 2)

	if instant then
		self._tabIndicator.Position = targetPos
		self._tabIndicator.Size = targetSize
	else
		tweenObj(self._tabIndicator, 0.28, {
			Position = targetPos,
			Size = targetSize,
		}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	end
end

-- Tabs
function VantaUI:AddTab(name: string)
	local window = self
	local tab = {}
	tab.Name = name
	tab.Window = window
	tab.Index = #window._tabs + 1

	local button: TextButton = createInstance("TextButton", {
		Name = "Tab_" .. name,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Font = window.MediumFont,
		Text = name,
		TextColor3 = window.Theme.InactiveTab,
		TextSize = 13,
		LayoutOrder = tab.Index,
		ZIndex = 7,
		Parent = window.TabBar,
	})

	local page: Frame = createInstance("Frame", {
		Name = "Page_" .. name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 5,
		Parent = window.ContentShell,
	})

	local function createColumn(parentInst: Instance, colName: string, posX: UDim, anchorX: number, padLeft: number, padRight: number): ScrollingFrame
		local col: ScrollingFrame = createInstance("ScrollingFrame", {
			Name = colName,
			AnchorPoint = Vector2.new(anchorX, 0),
			Position = UDim2.new(posX.Scale, posX.Offset, 0, 0),
			Size = UDim2.new(0.5, 0, 1, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = window.Theme.Accent,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			BottomImage = "",
			TopImage = "",
			ZIndex = 5,
			Parent = parentInst,
		})
		window:_bindTheme(col, "ScrollBarImageColor3", "Accent")
		addPadding(col, 12, padRight, 14, padLeft)
		createInstance("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
			Parent = col,
		})
		return col
	end

	local leftCol = createColumn(page, "LeftColumn", UDim.new(0, 0), 0, 14, 7)
	local rightCol = createColumn(page, "RightColumn", UDim.new(1, 0), 1, 7, 14)

	tab.Button = button
	tab.Page = page
	tab.LeftColumn = leftCol
	tab.RightColumn = rightCol
	tab._sectionCount = { Left = 0, Right = 0 }
	tab._subTabs = {} :: { any }
	tab._activeSubTab = nil :: any
	tab._subSidebar = nil :: Frame?
	tab._subViewport = nil :: Frame?

	function tab:_refreshStyle(instant: boolean?)
		local active = (window._activeTab == tab)
		local targetColor = if active then window.Theme.ActiveTab else window.Theme.InactiveTab
		if instant then
			button.TextColor3 = targetColor
			page.Visible = active
			page.Position = UDim2.fromOffset(0, 0)
		else
			tweenObj(button, 0.18, { TextColor3 = targetColor })
		end
		for _, sub in ipairs(tab._subTabs) do
			if type(sub._refreshStyle) == "function" then
				sub:_refreshStyle(instant)
			end
		end
		if active then
			task.defer(function()
				if not window.Unloaded and window._activeTab == tab then
					window:_moveTabIndicator(button, instant)
				end
			end)
		end
	end

	function tab:Select()
		if window.Unloaded or window._activeTab == tab then
			return
		end
		window:_closePopups()
		local previous = window._activeTab
		window._activeTab = tab
		for _, other in ipairs(window._tabs) do
			local active = other == tab
			other.Page.Visible = active
			other.Page.Position = UDim2.fromOffset(0, 0)
			tweenObj(other.Button, 0.18, { TextColor3 = if active then window.Theme.ActiveTab else window.Theme.InactiveTab })
		end
		if tab._activeSubTab then
			tab._activeSubTab:_refreshStyle(true)
		end
		window:_moveTabIndicator(button, false)
		-- Slide the incoming page in from the direction of travel.
		local fromX = if previous and previous.Index < tab.Index then 24 else -24
		page.Position = UDim2.fromOffset(fromX, 0)
		tweenObj(page, 0.3, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
	end

	window:_trackConnection(button.MouseEnter:Connect(function()
		if window._activeTab ~= tab then
			tweenObj(button, 0.14, { TextColor3 = window.Theme.Text })
		end
	end))
	window:_trackConnection(button.MouseLeave:Connect(function()
		if window._activeTab ~= tab then
			tweenObj(button, 0.14, { TextColor3 = window.Theme.InactiveTab })
		end
	end))
	window:_trackConnection(button.MouseButton1Click:Connect(function()
		tab:Select()
	end))

	table.insert(window._tabs, tab)
	if #window._tabs == 1 then
		window._activeTab = tab
		tab:_refreshStyle(true)
	else
		tab:_refreshStyle(true)
	end

	local function createContainerMethods(containerApi: any, bodyFrame: Frame)
		local controlOrder = 0
		local function nextOrder(): number
			controlOrder += 1
			return controlOrder
		end

		function containerApi:AddLabel(text: string, color: Color3?)
			local row: Frame = createInstance("Frame", {
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundTransparency = 1,
				LayoutOrder = nextOrder(),
				ZIndex = 7,
				Parent = bodyFrame,
			})

			local lbl: TextLabel = createInstance("TextLabel", {
				Size = UDim2.new(1, -38, 1, 0),
				BackgroundTransparency = 1,
				Font = window.Font,
				Text = text,
				TextColor3 = color or window.Theme.MutedText,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 7,
				Parent = row,
			})
			if not color then
				window:_bindTheme(lbl, "TextColor3", "MutedText")
			end

			local rightExtras: Frame = createInstance("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(0, 18),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				ZIndex = 10,
				Parent = row,
			})
			createInstance("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 8),
				Parent = rightExtras,
			})

			window:_trackConnection(rightExtras:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				local extraW = rightExtras.AbsoluteSize.X
				lbl.Size = UDim2.new(1, -(if extraW > 0 then (extraW + 8) else 0), 1, 0)
			end))

			local api = {}
			function api:SetText(newText: string)
				lbl.Text = newText
			end
			function api:AddColorPicker(cpOptions: {
				Flag: string?,
				Default: Color3?,
				Alpha: number?,
				Callback: ((Color3, number) -> ())?,
			})
				local cpFlag = cpOptions.Flag or (text .. "_Color")
				local color = cpOptions.Default or Color3.fromRGB(255, 255, 255)
				local alpha = if cpOptions.Alpha == nil then 1 else cpOptions.Alpha
				window._flags[cpFlag] = { Color = color, Alpha = alpha }

				local swatch: TextButton = createInstance("TextButton", {
					Size = UDim2.fromOffset(26, 13),
					BackgroundColor3 = color,
					BorderSizePixel = 0,
					Text = "",
					AutoButtonColor = false,
					LayoutOrder = 1,
					ZIndex = 11,
					Parent = rightExtras,
				})
				addCorner(swatch, 4)
				addStroke(swatch, window.Theme.Border, 1, 0)

				local cpApi = {}
				function cpApi:Set(newColor: Color3, newAlpha: number?)
					color = newColor
					if newAlpha ~= nil then
						alpha = newAlpha
					end
					swatch.BackgroundColor3 = newColor
					window._flags[cpFlag] = { Color = newColor, Alpha = alpha }
					if cpOptions.Callback then
						task.spawn(cpOptions.Callback, newColor, alpha)
					end
				end
				function cpApi:Get(): (Color3, number)
					return color, alpha
				end
				function cpApi:Serialize(): { any }
					return { math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255), alpha }
				end
				function cpApi:Deserialize(v: any)
					if type(v) == "table" and #v >= 3 then
						cpApi:Set(
							Color3.fromRGB(tonumber(v[1]) or 255, tonumber(v[2]) or 255, tonumber(v[3]) or 255),
							tonumber(v[4])
						)
					end
				end

				window:_trackConnection(swatch.MouseButton1Click:Connect(function()
					window:_openColorPicker(swatch, color, alpha, function(picked: Color3, pickedAlpha: number)
						cpApi:Set(picked, pickedAlpha)
					end)
				end))

				window._controls[cpFlag] = cpApi
				window._setFlags[cpFlag] = function(v: any, a: number?)
					if typeof(v) == "Color3" then
						cpApi:Set(v, a)
					elseif type(v) == "table" and v.Color then
						cpApi:Set(v.Color, v.Alpha)
					end
				end
				return cpApi
			end
			return api
		end

		function containerApi:AddDivider()
			local div: Frame = createInstance("Frame", {
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = window.Theme.Divider,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
				ZIndex = 7,
				Parent = bodyFrame,
			})
			window:_bindTheme(div, "BackgroundColor3", "Divider")
			return div
		end

		function containerApi:AddButton(text: string, callback: (() -> ())?)
			local btn: TextButton = createInstance("TextButton", {
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundColor3 = window.Theme.ControlBackground,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				ClipsDescendants = true,
				Font = window.MediumFont,
				Text = text,
				TextColor3 = window.Theme.Text,
				TextSize = 12,
				LayoutOrder = nextOrder(),
				ZIndex = 7,
				Parent = bodyFrame,
			})
			addCorner(btn, 7)
			window:_bindTheme(btn, "BackgroundColor3", "ControlBackground")
			window:_bindTheme(btn, "TextColor3", "Text")
			local stroke = addStroke(btn, window.Theme.Border, 1, 0.2)
			window:_bindTheme(stroke, "Color", "Border")

			local shimmer: Frame = createInstance("Frame", {
				Name = "Shimmer",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(-0.35, 0.5),
				Size = UDim2.new(0.28, 0, 1.9, 0),
				Rotation = 20,
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.88,
				BorderSizePixel = 0,
				ZIndex = 8,
				Parent = btn,
			})
			createInstance("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0.2),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Parent = shimmer,
			})

			local btnScale: UIScale = createInstance("UIScale", { Parent = btn })
			local hovering = false

			window:_trackConnection(btn.MouseEnter:Connect(function()
				hovering = true
				tweenObj(stroke, 0.14, { Color = window.Theme.Accent, Transparency = 0 })
				tweenObj(btnScale, 0.18, { Scale = 1.015 }, Enum.EasingStyle.Back)
				shimmer.Position = UDim2.fromScale(-0.35, 0.5)
				tweenObj(shimmer, 0.42, { Position = UDim2.fromScale(1.35, 0.5) }, Enum.EasingStyle.Quad)
			end))
			window:_trackConnection(btn.MouseLeave:Connect(function()
				hovering = false
				tweenObj(stroke, 0.16, { Color = window.Theme.Border, Transparency = 0.2 })
				tweenObj(btnScale, 0.16, { Scale = 1 })
			end))
			window:_trackConnection(btn.MouseButton1Down:Connect(function()
				tweenObj(btnScale, 0.08, { Scale = 0.97 })
			end))
			window:_trackConnection(btn.MouseButton1Up:Connect(function()
				tweenObj(btnScale, 0.16, { Scale = if hovering then 1.015 else 1 }, Enum.EasingStyle.Back)
			end))
			window:_trackConnection(btn.MouseButton1Click:Connect(function()
				window:_closePopups()
				if callback then
					task.spawn(callback)
				end
			end))

			local api = {}
			function api:SetText(newText: string)
				btn.Text = newText
			end
			return api
		end

		function containerApi:AddTextbox(options: {
			Flag: string?,
			Title: string?,
			Default: string?,
			Placeholder: string?,
			ClearOnFocus: boolean?,
			Callback: ((string) -> ())?,
		})
			local flag = options.Flag or (options.Title or ("Textbox_" .. tostring(controlOrder + 1)))
			local hasTitle = options.Title ~= nil and options.Title ~= ""

			local holder: Frame = createInstance("Frame", {
				Size = UDim2.new(1, 0, 0, if hasTitle then 48 else 28),
				BackgroundTransparency = 1,
				LayoutOrder = nextOrder(),
				ZIndex = 7,
				Parent = bodyFrame,
			})

			if hasTitle then
				local titleLbl: TextLabel = createInstance("TextLabel", {
					Size = UDim2.new(1, 0, 0, 16),
					BackgroundTransparency = 1,
					Font = window.Font,
					Text = options.Title :: string,
					TextColor3 = window.Theme.MutedText,
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 7,
					Parent = holder,
				})
				window:_bindTheme(titleLbl, "TextColor3", "MutedText")
			end

			local box: TextBox = createInstance("TextBox", {
				Position = UDim2.fromOffset(0, if hasTitle then 20 else 0),
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundColor3 = window.Theme.ControlBackground,
				BorderSizePixel = 0,
				Font = window.Font,
				Text = options.Default or "",
				PlaceholderText = options.Placeholder or "",
				PlaceholderColor3 = window.Theme.MutedText,
				TextColor3 = window.Theme.Text,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				ClipsDescendants = true,
				ClearTextOnFocus = if options.ClearOnFocus == nil then false else options.ClearOnFocus,
				ZIndex = 7,
				Parent = holder,
			})
			addCorner(box, 7)
			addPadding(box, 0, 10, 0, 10)
			window:_bindTheme(box, "BackgroundColor3", "ControlBackground")
			window:_bindTheme(box, "TextColor3", "Text")
			window:_bindTheme(box, "PlaceholderColor3", "MutedText")
			local stroke = addStroke(box, window.Theme.Border, 1, 0.2)
			window:_bindTheme(stroke, "Color", "Border")

			window._flags[flag] = box.Text

			local api = {}
			function api:Set(val: string)
				box.Text = val
				window._flags[flag] = val
				if options.Callback then
					task.spawn(options.Callback, val)
				end
			end
			function api:Get(): string
				return window._flags[flag]
			end
			function api:Serialize(): string
				return window._flags[flag]
			end
			function api:Deserialize(v: any)
				if type(v) == "string" then
					api:Set(v)
				end
			end

			window:_trackConnection(box.Focused:Connect(function()
				tweenObj(stroke, 0.14, { Color = window.Theme.Accent, Transparency = 0 })
			end))
			window:_trackConnection(box.FocusLost:Connect(function()
				tweenObj(stroke, 0.16, { Color = window.Theme.Border, Transparency = 0.2 })
				window._flags[flag] = box.Text
				if options.Callback then
					task.spawn(options.Callback, box.Text)
				end
			end))

			window._controls[flag] = api
			window._setFlags[flag] = function(v: any)
				if type(v) == "string" then
					api:Set(v)
				end
			end
			return api
		end

		function containerApi:AddToggle(options: {
			Flag: string?,
			Title: string,
			Default: boolean?,
			LabelColor: Color3?,
			Callback: ((boolean) -> ())?,
		})
			local flag = options.Flag or options.Title
			local state = options.Default == true
			window._flags[flag] = state

			local row: Frame = createInstance("Frame", {
				Size = UDim2.new(1, 0, 0, 22),
				BackgroundTransparency = 1,
				LayoutOrder = nextOrder(),
				ZIndex = 7,
				Parent = bodyFrame,
			})

			local clickArea: TextButton = createInstance("TextButton", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 8,
				Parent = row,
			})

			local label: TextLabel = createInstance("TextLabel", {
				Position = UDim2.fromOffset(0, 0),
				Size = UDim2.new(1, -40, 1, 0),
				BackgroundTransparency = 1,
				Font = if state then window.MediumFont else window.Font,
				Text = options.Title,
				TextColor3 = options.LabelColor or (if state then window.Theme.Text else window.Theme.MutedText),
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 7,
				Parent = row,
			})

			-- Animated pill switch (matches reference Image 2 Drawing panel)
			local pill: Frame = createInstance("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(30, 15),
				BackgroundColor3 = if state then window.Theme.Accent else window.Theme.ControlBackground,
				BorderSizePixel = 0,
				ZIndex = 7,
				Parent = row,
			})
			addCorner(pill, 8)
			local pillStroke = addStroke(pill, if state then window.Theme.Accent else window.Theme.Border, 1, 0.25)

			local knob: Frame = createInstance("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(if state then 0.72 else 0.28, 0, 0.5, 0),
				Size = UDim2.fromOffset(11, 11),
				BackgroundColor3 = window.Theme.Checkmark,
				BorderSizePixel = 0,
				ZIndex = 8,
				Parent = pill,
			})
			addCorner(knob, 6)
			window:_bindTheme(knob, "BackgroundColor3", "Checkmark")

			-- Colorpicker / Keybind extras neatly positioned left of the pill switch
			local rightExtras: Frame = createInstance("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -38, 0.5, 0),
				Size = UDim2.fromOffset(0, 18),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				ZIndex = 10,
				Parent = row,
			})
			createInstance("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 8),
				Parent = rightExtras,
			})

			window:_trackConnection(rightExtras:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				local extraW = rightExtras.AbsoluteSize.X
				label.Size = UDim2.new(1, -(42 + if extraW > 0 then (extraW + 6) else 0), 1, 0)
			end))

			local toggleApi = {}

			local function syncBindings()
				window:_rebindTheme(pill, "BackgroundColor3", if state then "Accent" else "ControlBackground")
				window:_rebindTheme(pillStroke, "Color", if state then "Accent" else "Border")
				if not options.LabelColor then
					window:_rebindTheme(label, "TextColor3", if state then "Text" else "MutedText")
				end
			end
			syncBindings()

			local function refreshVisual(instant: boolean?)
				local targetBg = if state then window.Theme.Accent else window.Theme.ControlBackground
				local targetStroke = if state then window.Theme.Accent else window.Theme.Border
				local targetKnobPos = UDim2.new(if state then 0.72 else 0.28, 0, 0.5, 0)
				local targetText = options.LabelColor or (if state then window.Theme.Text else window.Theme.MutedText)
				label.Font = if state then window.MediumFont else window.Font

				if instant then
					pill.BackgroundColor3 = targetBg
					pillStroke.Color = targetStroke
					knob.Position = targetKnobPos
					label.TextColor3 = targetText
				else
					tweenObj(pill, 0.18, { BackgroundColor3 = targetBg })
					tweenObj(pillStroke, 0.18, { Color = targetStroke })
					tweenObj(knob, 0.22, { Position = targetKnobPos }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
					if not options.LabelColor then
						tweenObj(label, 0.16, { TextColor3 = targetText })
					end
				end
			end

			function toggleApi:Set(value: boolean)
				local nextState = value == true
				if state == nextState then
					return
				end
				state = nextState
				window._flags[flag] = state
				syncBindings()
				refreshVisual(false)
				if options.Callback then
					task.spawn(options.Callback, state)
				end
			end

			function toggleApi:Get(): boolean
				return state
			end

			function toggleApi:Serialize(): boolean
				return state
			end

			function toggleApi:Deserialize(v: any)
				if type(v) == "boolean" then
					toggleApi:Set(v)
				end
			end

			window:_trackConnection(clickArea.MouseEnter:Connect(function()
				if not state and not options.LabelColor then
					tweenObj(label, 0.12, { TextColor3 = window.Theme.Text })
				end
			end))
			window:_trackConnection(clickArea.MouseLeave:Connect(function()
				if not state and not options.LabelColor then
					tweenObj(label, 0.12, { TextColor3 = window.Theme.MutedText })
				end
			end))
			window:_trackConnection(clickArea.MouseButton1Click:Connect(function()
				window:_closePopups()
				toggleApi:Set(not state)
			end))

			function toggleApi:AddColorPicker(cpOptions: {
				Flag: string?,
				Default: Color3?,
				Alpha: number?,
				Callback: ((Color3, number) -> ())?,
			})
				local cpFlag = cpOptions.Flag or (flag .. "_Color")
				local color = cpOptions.Default or Color3.fromRGB(255, 255, 255)
				local alpha = if cpOptions.Alpha == nil then 1 else cpOptions.Alpha
				window._flags[cpFlag] = { Color = color, Alpha = alpha }

				local swatch: TextButton = createInstance("TextButton", {
					Size = UDim2.fromOffset(24, 13),
					BackgroundColor3 = color,
					BorderSizePixel = 0,
					Text = "",
					AutoButtonColor = false,
					LayoutOrder = 2,
					ZIndex = 11,
					Parent = rightExtras,
				})
				addCorner(swatch, 4)
				addStroke(swatch, window.Theme.Border, 1, 0)

				local cpApi = {}
				function cpApi:Set(newColor: Color3, newAlpha: number?)
					color = newColor
					if newAlpha ~= nil then
						alpha = newAlpha
					end
					swatch.BackgroundColor3 = newColor
					window._flags[cpFlag] = { Color = newColor, Alpha = alpha }
					if cpOptions.Callback then
						task.spawn(cpOptions.Callback, newColor, alpha)
					end
				end
				function cpApi:Get(): (Color3, number)
					return color, alpha
				end
				function cpApi:Serialize(): { any }
					return { math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255), alpha }
				end
				function cpApi:Deserialize(v: any)
					if type(v) == "table" and #v >= 3 then
						cpApi:Set(
							Color3.fromRGB(tonumber(v[1]) or 255, tonumber(v[2]) or 255, tonumber(v[3]) or 255),
							tonumber(v[4])
						)
					end
				end

				window:_trackConnection(swatch.MouseButton1Click:Connect(function()
					window:_openColorPicker(swatch, color, alpha, function(picked: Color3, pickedAlpha: number)
						cpApi:Set(picked, pickedAlpha)
					end)
				end))

				window._controls[cpFlag] = cpApi
				window._setFlags[cpFlag] = function(v: any, a: number?)
					if typeof(v) == "Color3" then
						cpApi:Set(v, a)
					elseif type(v) == "table" and v.Color then
						cpApi:Set(v.Color, v.Alpha)
					end
				end
				return cpApi
			end

			function toggleApi:AddKeybind(kbOptions: {
				Flag: string?,
				Default: Enum.KeyCode | Enum.UserInputType | string | nil,
				Mode: string?,
				SyncToggle: boolean?,
				Callback: ((boolean) -> ())?,
				ChangedCallback: ((Enum.KeyCode | Enum.UserInputType | nil) -> ())?,
			}?)
				local kopts = kbOptions or {}
				local kbFlag = kopts.Flag or (flag .. "_Keybind")
				local boundKey: (Enum.KeyCode | Enum.UserInputType | nil) = if typeof(kopts.Default) == "EnumItem"
					then kopts.Default :: any
					elseif type(kopts.Default) == "string" then parseKeyName(kopts.Default)
					else nil
				local mode = kopts.Mode or "Toggle"
				local active = (mode == "Always")
				local syncToggle = if kopts.SyncToggle == nil then true else kopts.SyncToggle

				window._flags[kbFlag] = { Key = formatKeyName(boundKey), Mode = mode, Active = active }

				local kbBtn: TextButton = createInstance("TextButton", {
					Size = UDim2.fromOffset(0, 16),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = window.Theme.ControlBackground,
					BackgroundTransparency = 0.25,
					Font = window.Font,
					Text = formatKeyName(boundKey),
					TextColor3 = if boundKey then window.Theme.Text else window.Theme.MutedText,
					TextSize = 11,
					AutoButtonColor = false,
					LayoutOrder = 1,
					ZIndex = 11,
					Parent = rightExtras,
				})
				addCorner(kbBtn, 4)
				addPadding(kbBtn, 0, 5, 0, 5)
				window:_bindTheme(kbBtn, "BackgroundColor3", "ControlBackground")

				local function refreshKbColor()
					local key = if boundKey then "Text" else "MutedText"
					window:_rebindTheme(kbBtn, "TextColor3", key)
					kbBtn.TextColor3 = (window.Theme :: any)[key]
				end
				refreshKbColor()

				local kbApi = {}

                function kbApi:_setActive(nextState, notify)
                    nextState = nextState == true
                    local changed = active ~= nextState
                    active = nextState
                    if syncToggle then toggleApi:Set(active) end
                    window._flags[kbFlag] = { Key = formatKeyName(boundKey), Mode = mode, Active = active }
                    if (changed or notify) and kopts.Callback then
                        task.spawn(function()
                            if window.Unloaded and nextState then return end
                            local ok, err = pcall(kopts.Callback, nextState)
                            if not ok then warn("[VantaUI] Keybind " .. kbFlag .. ": " .. tostring(err)) end
                        end)
                    end
                end
                function kbApi:_release(force)
                    if force or mode == "Hold" then kbApi:_setActive(false) end
                end
                function kbApi:Set(newKey: Enum.KeyCode | Enum.UserInputType | string | nil)
                    if mode == "Hold" then kbApi:_setActive(false) end
                    if type(newKey) == "string" then newKey = parseKeyName(newKey) end
                    if newKey ~= nil and (typeof(newKey) ~= "EnumItem" or
                        ((newKey :: EnumItem).EnumType ~= Enum.KeyCode and (newKey :: EnumItem).EnumType ~= Enum.UserInputType)) then
                        error("Invalid keybind key")
                    end
                    boundKey = newKey :: any
                    if not boundKey and mode ~= "Always" then kbApi:_setActive(false) end
                    kbBtn.Text = formatKeyName(boundKey)
                    refreshKbColor()
                    window._flags[kbFlag] = { Key = formatKeyName(boundKey), Mode = mode, Active = active }
                    if kopts.ChangedCallback then
                        task.spawn(function()
                            if window.Unloaded then return end
                            local ok, err = pcall(kopts.ChangedCallback, boundKey)
                            if not ok then warn("[VantaUI] Keybind change " .. kbFlag .. ": " .. tostring(err)) end
                        end)
                    end
                end
                function kbApi:SetMode(newMode: string)
                    if newMode ~= "Toggle" and newMode ~= "Hold" and newMode ~= "Always" then error("Invalid keybind mode") end
                    if mode == newMode then return end
                    mode = newMode
                    kbApi:_setActive(mode == "Always")
                end
                function kbApi:GetState(): boolean return active end
                function kbApi:_matches(input)
                    if not boundKey or typeof(boundKey) ~= "EnumItem" then return false end
                    return ((boundKey :: EnumItem).EnumType == Enum.KeyCode and input.KeyCode == boundKey)
                        or ((boundKey :: EnumItem).EnumType == Enum.UserInputType and input.UserInputType == boundKey)
                end
                function kbApi:_handleInputBegan(input: InputObject)
                    if window.Unloaded or not kbApi:_matches(input) then return end
                    if mode == "Toggle" then kbApi:_setActive(not active)
                    elseif mode == "Hold" or mode == "Always" then kbApi:_setActive(true) end
                end
                function kbApi:_handleInputEnded(input: InputObject)
                    if mode == "Hold" and kbApi:_matches(input) then kbApi:_setActive(false) end
                end

				function kbApi:Serialize(): { Key: string, Mode: string }
					return { Key = formatKeyName(boundKey), Mode = mode }
				end

				function kbApi:Deserialize(v: any)
					if type(v) == "table" then
						if v.Mode then
							kbApi:SetMode(tostring(v.Mode))
						end
						if v.Key then
							kbApi:Set(tostring(v.Key))
						end
					end
				end

				window:_trackConnection(kbBtn.MouseButton1Click:Connect(function()
					window:_closePopups()
					kbBtn.Text = "..."
					window._listeningKeybind = kbApi
				end))

				window:_trackConnection(kbBtn.MouseButton2Click:Connect(function()
					window:_openKeybindModeMenu(kbBtn, mode, function(chosenMode: string)
						kbApi:SetMode(chosenMode)
					end)
				end))

				if mode == "Always" then kbApi:_setActive(true, true) end
				table.insert(window._keybinds, kbApi)
				window._controls[kbFlag] = kbApi
				window._setFlags[kbFlag] = function(v: any)
					kbApi:Set(v)
				end
				return kbApi
			end

			window._controls[flag] = toggleApi
			window._setFlags[flag] = function(v: any)
				toggleApi:Set(v == true)
			end
			return toggleApi
		end

		function containerApi:AddSlider(options: {
			Flag: string?,
			Title: string,
			Min: number,
			Max: number,
			Default: number?,
			Step: number?,
			Increment: number?,
			Decimals: number?,
			FixedDecimals: boolean?,
			Suffix: string?,
			Callback: ((number) -> ())?,
		})
			local flag = options.Flag or options.Title
			local minVal = options.Min
			local maxVal = options.Max
			local step = options.Step or options.Increment or 1
			local decimals = options.Decimals
			if decimals == nil then
				local s = tostring(step)
				local dot = string.find(s, "%.")
				decimals = if dot then (#s - dot) else 0
			end
			local fixedDec = if options.FixedDecimals == nil then ((decimals :: number) > 0) else options.FixedDecimals
			local suffix = options.Suffix or ""
			local fallbackDefault = if options.Default ~= nil then options.Default elseif minVal <= 0 and maxVal >= 0 then 0 else minVal
			local current = math.clamp(roundStep(fallbackDefault, step, decimals), minVal, maxVal)
			window._flags[flag] = current

			local holder: Frame = createInstance("Frame", {
				Size = UDim2.new(1, 0, 0, 34),
				BackgroundTransparency = 1,
				LayoutOrder = nextOrder(),
				ZIndex = 7,
				Parent = bodyFrame,
			})

			local topRow: Frame = createInstance("Frame", {
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				ZIndex = 7,
				Parent = holder,
			})

			local titleLbl: TextLabel = createInstance("TextLabel", {
				Size = UDim2.new(0.65, 0, 1, 0),
				BackgroundTransparency = 1,
				Font = window.Font,
				Text = options.Title,
				TextColor3 = window.Theme.MutedText,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 7,
				Parent = topRow,
			})
			window:_bindTheme(titleLbl, "TextColor3", "MutedText")

			local valueLbl: TextLabel = createInstance("TextLabel", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0.35, 0, 1, 0),
				BackgroundTransparency = 1,
				Font = window.MediumFont,
				Text = "",
				TextColor3 = window.Theme.MutedText,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Right,
				ZIndex = 7,
				Parent = topRow,
			})
			window:_bindTheme(valueLbl, "TextColor3", "MutedText")

			local hitArea: TextButton = createInstance("TextButton", {
				Position = UDim2.fromOffset(0, 18),
				Size = UDim2.new(1, 0, 0, 14),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 8,
				Parent = holder,
			})

			local track: Frame = createInstance("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.new(1, 0, 0, 4),
				BackgroundColor3 = window.Theme.ControlBackground,
				BorderSizePixel = 0,
				ZIndex = 7,
				Parent = hitArea,
			})
			addCorner(track, 2)
			window:_bindTheme(track, "BackgroundColor3", "ControlBackground")

			local fill: Frame = createInstance("Frame", {
				Size = UDim2.fromScale(0, 1),
				BackgroundColor3 = window.Theme.Accent,
				BorderSizePixel = 0,
				ZIndex = 8,
				Parent = track,
			})
			addCorner(fill, 2)
			window:_bindTheme(fill, "BackgroundColor3", "Accent")

			local knob: Frame = createInstance("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.fromOffset(10, 10),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				ZIndex = 9,
				Parent = track,
			})
			addCorner(knob, 8)
			local knobStroke = addStroke(knob, window.Theme.Accent, 1.5, 0)
			window:_bindTheme(knobStroke, "Color", "Accent")

			local sliderApi = {}

			local function refreshVisual()
				local denom = maxVal - minVal
				local pct = if denom > 0 then math.clamp((current - minVal) / denom, 0, 1) else 0
				fill.Size = UDim2.fromScale(pct, 1)
				knob.Position = UDim2.fromScale(pct, 0.5)
				valueLbl.Text = formatNumber(current, decimals, fixedDec) .. suffix
			end

			function sliderApi:Set(value: number)
				local clamped = math.clamp(roundStep(value, step, decimals), minVal, maxVal)
				current = clamped
				window._flags[flag] = current
				refreshVisual()
				if options.Callback then
					task.spawn(options.Callback, current)
				end
			end

			function sliderApi:Get(): number
				return current
			end

			function sliderApi:Serialize(): number
				return current
			end

			function sliderApi:Deserialize(v: any)
				local num = tonumber(v)
				if num then
					sliderApi:Set(num)
				end
			end

			refreshVisual()

			local sliding = false
			local function updateFromMouseX(mouseX: number)
				local absPos = track.AbsolutePosition.X
				local absWidth = math.max(track.AbsoluteSize.X, 1)
				local alpha = math.clamp((mouseX - absPos) / absWidth, 0, 1)
				local raw = minVal + (maxVal - minVal) * alpha
				sliderApi:Set(raw)
			end

			window:_trackConnection(hitArea.MouseEnter:Connect(function()
				tweenObj(knob, 0.14, { Size = UDim2.fromOffset(12, 12) }, Enum.EasingStyle.Back)
			end))
			window:_trackConnection(hitArea.MouseLeave:Connect(function()
				if not sliding then
					tweenObj(knob, 0.14, { Size = UDim2.fromOffset(10, 10) })
				end
			end))
			window:_trackConnection(hitArea.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					window:_closePopups()
					sliding = true
					tweenObj(knob, 0.12, { Size = UDim2.fromOffset(13, 13) }, Enum.EasingStyle.Back)
					tweenObj(valueLbl, 0.12, { TextColor3 = window.Theme.Text })
					updateFromMouseX(input.Position.X)
				end
			end))

			window:_trackConnection(UserInputService.InputChanged:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
					updateFromMouseX(input.Position.X)
				end
			end))

			window:_trackConnection(UserInputService.InputEnded:Connect(function(input)
				if sliding and input.UserInputType == Enum.UserInputType.MouseButton1 then
					sliding = false
					tweenObj(knob, 0.14, { Size = UDim2.fromOffset(10, 10) })
					tweenObj(valueLbl, 0.14, { TextColor3 = window.Theme.MutedText })
				end
			end))

			window._controls[flag] = sliderApi
			window._setFlags[flag] = function(v: any)
				local num = tonumber(v)
				if num then
					sliderApi:Set(num)
				end
			end
			return sliderApi
		end

		function containerApi:AddDropdown(options: {
			Flag: string?,
			Title: string?,
			Values: { string }?,
			Options: { string }?,
			Default: string | { string } | nil,
			Multi: boolean?,
			Callback: ((any) -> ())?,
		})
			local flag = options.Flag or (options.Title or ("Dropdown_" .. tostring(controlOrder + 1)))
			local multi = options.Multi == true
			local values = options.Values or options.Options or {}
			local hasTitle = options.Title ~= nil and options.Title ~= ""

			local selectedSingle: string = if type(options.Default) == "string"
				then options.Default
				else (values[1] or "")
			local selectedMulti: { [string]: boolean } = {}
			if multi and type(options.Default) == "table" then
				for _, item in ipairs(options.Default :: { string }) do
					selectedMulti[item] = true
				end
			end

			local holder: Frame = createInstance("Frame", {
				Size = UDim2.new(1, 0, 0, if hasTitle then 48 else 28),
				BackgroundTransparency = 1,
				LayoutOrder = nextOrder(),
				ZIndex = 7,
				Parent = bodyFrame,
			})

			if hasTitle then
				local titleLbl: TextLabel = createInstance("TextLabel", {
					Size = UDim2.new(1, 0, 0, 16),
					BackgroundTransparency = 1,
					Font = window.Font,
					Text = options.Title :: string,
					TextColor3 = window.Theme.MutedText,
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 7,
					Parent = holder,
				})
				window:_bindTheme(titleLbl, "TextColor3", "MutedText")
			end

			local box: TextButton = createInstance("TextButton", {
				Position = UDim2.fromOffset(0, if hasTitle then 20 else 0),
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundColor3 = window.Theme.ControlBackground,
				BorderSizePixel = 0,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 7,
				Parent = holder,
			})
			addCorner(box, 7)
			window:_bindTheme(box, "BackgroundColor3", "ControlBackground")
			local stroke = addStroke(box, window.Theme.Border, 1, 0.2)
			window:_bindTheme(stroke, "Color", "Border")

			local valueLbl: TextLabel = createInstance("TextLabel", {
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(1, -28, 1, 0),
				BackgroundTransparency = 1,
				Font = window.Font,
				Text = "",
				TextColor3 = window.Theme.Text,
				TextSize = 12,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 8,
				Parent = box,
			})
			window:_bindTheme(valueLbl, "TextColor3", "Text")

			local arrowLbl: TextLabel = createInstance("TextLabel", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.fromOffset(12, 14),
				BackgroundTransparency = 1,
				Font = window.Font,
				Text = "▾",
				TextColor3 = window.Theme.MutedText,
				TextSize = 12,
				ZIndex = 8,
				Parent = box,
			})
			window:_bindTheme(arrowLbl, "TextColor3", "MutedText")

			local ddApi = {}

			local function formatDisplay(): string
				if not multi then
					return selectedSingle
				end
				local list = {}
				for _, v in ipairs(values) do
					if selectedMulti[v] then
						table.insert(list, v)
					end
				end
				if #list == 0 then
					return "None"
				end
				return table.concat(list, ", ")
			end

			local function commitState(fireCallback: boolean)
				valueLbl.Text = formatDisplay()
				if multi then
					local out = {}
					for _, v in ipairs(values) do
						if selectedMulti[v] then
							table.insert(out, v)
						end
					end
					window._flags[flag] = out
					if fireCallback and options.Callback then
						task.spawn(options.Callback, out)
					end
				else
					window._flags[flag] = selectedSingle
					if fireCallback and options.Callback then
						task.spawn(options.Callback, selectedSingle)
					end
				end
			end

			function ddApi:Set(val: any)
				if multi then
					table.clear(selectedMulti)
					if type(val) == "table" then
						for _, item in ipairs(val) do
							selectedMulti[tostring(item)] = true
						end
					end
				else
					selectedSingle = tostring(val)
				end
				commitState(true)
			end

			function ddApi:SetValues(newValues: { string })
				values = newValues
				if not multi and not table.find(values, selectedSingle) then
					selectedSingle = values[1] or ""
				end
				commitState(false)
			end

			function ddApi:Get(): any
				return window._flags[flag]
			end

			function ddApi:Serialize(): any
				return window._flags[flag]
			end

			function ddApi:Deserialize(v: any)
				ddApi:Set(v)
			end

			commitState(false)

			window:_trackConnection(box.MouseEnter:Connect(function()
				tweenObj(stroke, 0.14, { Color = window.Theme.Accent, Transparency = 0 })
			end))
			window:_trackConnection(box.MouseLeave:Connect(function()
				tweenObj(stroke, 0.16, { Color = window.Theme.Border, Transparency = 0.2 })
			end))
			window:_trackConnection(box.MouseButton1Click:Connect(function()
				window:_openDropdownMenu(box, values, multi, selectedSingle, selectedMulti, arrowLbl, function(choice: string)
					if multi then
						selectedMulti[choice] = not selectedMulti[choice]
					else
						selectedSingle = choice
					end
					commitState(true)
				end)
			end))

			window._controls[flag] = ddApi
			window._setFlags[flag] = function(v: any)
				ddApi:Set(v)
			end
			return ddApi
		end
	end

	local function buildSection(colLeft: ScrollingFrame, colRight: ScrollingFrame, counts: { Left: number, Right: number }, side: "Left" | "Right", title: string)
		local targetCol = if side == "Right" then colRight else colLeft
		local colKey = if side == "Right" then "Right" else "Left"
		counts[colKey] += 1

		local section: Frame = createInstance("Frame", {
			Name = "Section_" .. title,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = window.Theme.SectionBackground,
			BorderSizePixel = 0,
			LayoutOrder = counts[colKey],
			ZIndex = 6,
			Parent = targetCol,
		})
		addCorner(section, 10)
			window:_bindTheme(section, "BackgroundColor3", "SectionBackground")
		local secStroke = addStroke(section, window.Theme.Border, 1, 0.28)
		window:_bindTheme(secStroke, "Color", "Border")

		window:_trackConnection(section.MouseEnter:Connect(function()
			tweenObj(secStroke, 0.16, { Transparency = 0.05 })
		end))
		window:_trackConnection(section.MouseLeave:Connect(function()
			tweenObj(secStroke, 0.20, { Transparency = 0.28 })
		end))

		local header: Frame = createInstance("Frame", {
			Size = UDim2.new(1, 0, 0, 34),
			BackgroundTransparency = 1,
			ZIndex = 6,
			Parent = section,
		})

		local titleLbl: TextLabel = createInstance("TextLabel", {
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(1, -28, 1, -1),
			BackgroundTransparency = 1,
			Font = window.BoldFont,
			Text = title,
			TextColor3 = window.Theme.Accent,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 7,
			Parent = header,
		})
		window:_bindTheme(titleLbl, "TextColor3", "Accent")

		local headerLine: Frame = createInstance("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = window.Theme.Divider,
			BorderSizePixel = 0,
			ZIndex = 7,
			Parent = header,
		})
		window:_bindTheme(headerLine, "BackgroundColor3", "Divider")

		local body: Frame = createInstance("Frame", {
			Position = UDim2.fromOffset(0, 34),
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 6,
			Parent = section,
		})
		addPadding(body, 10, 14, 12, 14)
		createInstance("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 9),
			Parent = body,
		})

		local sectionApi = {}
		createContainerMethods(sectionApi, body)
		return sectionApi
	end

	function tab:AddSection(side: "Left" | "Right", title: string)
		return buildSection(leftCol, rightCol, tab._sectionCount, side, title)
	end

	local function ensureSubTabLayout()
		if tab._subSidebar and tab._subViewport then
			return
		end
		leftCol.Visible = false
		rightCol.Visible = false

		local sidebar: Frame = createInstance("Frame", {
			Name = "SubTabSidebar",
			Size = UDim2.new(0, 134, 1, 0),
			BackgroundColor3 = window.Theme.PanelBackground,
			BorderSizePixel = 0,
			ZIndex = 6,
			Parent = page,
		})
		window:_bindTheme(sidebar, "BackgroundColor3", "PanelBackground")
		-- Only the bottom-left corner touches the window's rounded corner. Round the sidebar,
		-- then square the other three corners with a top strip and a right strip.
		addCorner(sidebar, 14)
		for _, fill in ipairs({
			{ Name = "SquareTop", Anchor = Vector2.new(0, 0), Pos = UDim2.fromScale(0, 0), Size = UDim2.new(1, 0, 0, 14) },
			{ Name = "SquareRight", Anchor = Vector2.new(1, 0), Pos = UDim2.fromScale(1, 0), Size = UDim2.new(0, 14, 1, 0) },
		}) do
			local strip: Frame = createInstance("Frame", {
				Name = fill.Name,
				AnchorPoint = fill.Anchor,
				Position = fill.Pos,
				Size = fill.Size,
				BackgroundColor3 = window.Theme.PanelBackground,
				BorderSizePixel = 0,
				ZIndex = 6,
				Parent = sidebar,
			})
			window:_bindTheme(strip, "BackgroundColor3", "PanelBackground")
		end

		local sideDiv: Frame = createInstance("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(0, 1, 1, 0),
			BackgroundColor3 = window.Theme.Divider,
			BorderSizePixel = 0,
			ZIndex = 7,
			Parent = sidebar,
		})
		window:_bindTheme(sideDiv, "BackgroundColor3", "Divider")

		local sideList: Frame = createInstance("Frame", {
			Name = "List",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 7,
			Parent = sidebar,
		})
		addPadding(sideList, 14, 10, 14, 10)
		createInstance("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 5),
			Parent = sideList,
		})

		local viewport: Frame = createInstance("Frame", {
			Name = "SubTabViewport",
			Position = UDim2.fromOffset(134, 0),
			Size = UDim2.new(1, -134, 1, 0),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 5,
			Parent = page,
		})

		tab._subSidebar = sideList
		tab._subViewport = viewport
	end

	function tab:AddSubTab(subName: string)
		ensureSubTabLayout()

		local subTab = {}
		subTab.Name = subName
		subTab.Index = #tab._subTabs + 1
		subTab._sectionCount = { Left = 0, Right = 0 }

		local subBtn: TextButton = createInstance("TextButton", {
			Name = "SubTab_" .. subName,
			Size = UDim2.new(1, 0, 0, 30),
			BackgroundColor3 = window.Theme.ControlBackground,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = window.MediumFont,
			Text = subName,
			TextColor3 = window.Theme.InactiveTab,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = subTab.Index,
			ZIndex = 8,
			Parent = tab._subSidebar :: Frame,
		})
		addCorner(subBtn, 7)
		addPadding(subBtn, 0, 8, 0, 14)
		window:_bindTheme(subBtn, "BackgroundColor3", "ControlBackground")

		local accentBar: Frame = createInstance("Frame", {
			Name = "AccentBar",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -10, 0.5, 0),
			Size = UDim2.fromOffset(3, 0),
			BackgroundColor3 = window.Theme.Accent,
			BorderSizePixel = 0,
			ZIndex = 9,
			Parent = subBtn,
		})
		addCorner(accentBar, 2)
		window:_bindTheme(accentBar, "BackgroundColor3", "Accent")

		local subPage: Frame = createInstance("Frame", {
			Name = "SubPage_" .. subName,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 5,
			Parent = tab._subViewport :: Frame,
		})

		local subLeftCol = createColumn(subPage, "LeftColumn", UDim.new(0, 0), 0, 12, 6)
		local subRightCol = createColumn(subPage, "RightColumn", UDim.new(1, 0), 1, 6, 12)

		subTab.Button = subBtn
		subTab.Page = subPage
		subTab.LeftColumn = subLeftCol
		subTab.RightColumn = subRightCol

		function subTab:_refreshStyle(instant: boolean?)
			local active = (tab._activeSubTab == subTab)
			local targetText = if active then window.Theme.ActiveTab else window.Theme.InactiveTab
			local targetBg = if active then 0.2 else 1
			local targetBarSize = if active then UDim2.fromOffset(3, 14) else UDim2.fromOffset(3, 0)
			if instant then
				subBtn.TextColor3 = targetText
				subBtn.BackgroundTransparency = targetBg
				accentBar.Size = targetBarSize
				subPage.Visible = active
				subPage.Position = UDim2.fromOffset(0, 0)
			else
				tweenObj(subBtn, 0.16, { TextColor3 = targetText, BackgroundTransparency = targetBg })
				tweenObj(accentBar, 0.22, { Size = targetBarSize }, Enum.EasingStyle.Back)
			end
		end

		function subTab:Select()
			if window.Unloaded or tab._activeSubTab == subTab then
				return
			end
			window:_closePopups()
			local previous = tab._activeSubTab
			tab._activeSubTab = subTab
			for _, other in ipairs(tab._subTabs) do
				other.Page.Visible = other == subTab
				other.Page.Position = UDim2.fromOffset(0, 0)
				other:_refreshStyle(false)
			end
			local fromY = if previous and previous.Index < subTab.Index then 16 else -16
			subPage.Position = UDim2.fromOffset(0, fromY)
			tweenObj(subPage, 0.28, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
		end

		window:_trackConnection(subBtn.MouseEnter:Connect(function()
			if tab._activeSubTab ~= subTab then
				tweenObj(subBtn, 0.12, { TextColor3 = window.Theme.Text, BackgroundTransparency = 0.65 })
			end
		end))
		window:_trackConnection(subBtn.MouseLeave:Connect(function()
			if tab._activeSubTab ~= subTab then
				tweenObj(subBtn, 0.12, { TextColor3 = window.Theme.InactiveTab, BackgroundTransparency = 1 })
			end
		end))
		window:_trackConnection(subBtn.MouseButton1Click:Connect(function()
			subTab:Select()
		end))

		function subTab:AddSection(side: "Left" | "Right", title: string)
			return buildSection(subLeftCol, subRightCol, subTab._sectionCount, side, title)
		end

		table.insert(tab._subTabs, subTab)
		if #tab._subTabs == 1 then
			tab._activeSubTab = subTab
			subTab:_refreshStyle(true)
		else
			subTab:_refreshStyle(true)
		end

		return subTab
	end

	return tab
end

-- Floating Dropdown Menu
function VantaUI:_openDropdownMenu(
	anchor: GuiObject,
	values: { string },
	multi: boolean,
	selectedSingle: string,
	selectedMulti: { [string]: boolean },
	arrowLbl: TextLabel,
	onSelect: (string) -> ()
)
	local alreadyOpenFor = self._openDropdownAnchor == anchor
	self:_closePopups()
	if alreadyOpenFor then
		return
	end
	self._openDropdownAnchor = anchor
	arrowLbl.Text = "▴"

	local absPos = anchor.AbsolutePosition
	local absSize = anchor.AbsoluteSize
	local itemH = 24
	local maxH = math.min(#values * (itemH + 2) + 8, 184)
	local viewSize = self.ScreenGui.AbsoluteSize
	local posY = absPos.Y + absSize.Y + 4
	if posY + maxH > viewSize.Y - 8 then
		posY = math.max(8, absPos.Y - maxH - 4)
	end
	local posX = math.clamp(absPos.X, 8, math.max(8, viewSize.X - absSize.X - 8))

	local menu: ScrollingFrame = createInstance("ScrollingFrame", {
		Name = "DropdownMenu",
		Position = UDim2.fromOffset(posX, posY),
		Size = UDim2.fromOffset(absSize.X, maxH),
		BackgroundColor3 = self.Theme.PanelBackground,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = self.Theme.Accent,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 55,
		Parent = self.PopupLayer,
	})
	addCorner(menu, 8)
	addStroke(menu, self.Theme.Border, 1, 0.15)
	addPadding(menu, 4, 4, 4, 4)
	createInstance("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
		Parent = menu,
	})

	local popScale: UIScale = createInstance("UIScale", { Scale = 0.94, Parent = menu })
	tweenObj(popScale, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)

	local function buildItems()
		for _, child in ipairs(menu:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		for i, item in ipairs(values) do
			local isSelected = if multi then (selectedMulti[item] == true) else (selectedSingle == item)
			local optBtn: TextButton = createInstance("TextButton", {
				Size = UDim2.new(1, 0, 0, itemH),
				BackgroundColor3 = if isSelected then self.Theme.ControlBackground else self.Theme.PanelBackground,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Font = if isSelected then self.MediumFont else self.Font,
				Text = item,
				TextColor3 = if isSelected then self.Theme.Accent else self.Theme.Text,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = i,
				ZIndex = 56,
				Parent = menu,
			})
			addCorner(optBtn, 5)
			addPadding(optBtn, 0, 8, 0, 8)

			optBtn.MouseEnter:Connect(function()
				if not isSelected then
					tweenObj(optBtn, 0.10, { BackgroundColor3 = self.Theme.ControlBackground })
				end
			end)
			optBtn.MouseLeave:Connect(function()
				if not isSelected then
					tweenObj(optBtn, 0.10, { BackgroundColor3 = self.Theme.PanelBackground })
				end
			end)
			optBtn.MouseButton1Click:Connect(function()
				onSelect(item)
				if multi then
					buildItems()
				else
					self:_closePopups()
				end
			end)
		end
	end
	buildItems()

	self._activePopupClose = function()
		self._openDropdownAnchor = nil
		arrowLbl.Text = "▾"
		if menu.Parent then
			tweenObj(popScale, 0.1, { Scale = 0.94 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.1, function()
				if menu.Parent then
					menu:Destroy()
				end
			end)
		end
	end
end

-- Floating Keybind Mode Menu
function VantaUI:_openKeybindModeMenu(anchor: GuiObject, currentMode: string, onChoose: (string) -> ())
	self:_closePopups()
	local absPos = anchor.AbsolutePosition
	local absSize = anchor.AbsoluteSize

	local menu: Frame = createInstance("Frame", {
		Name = "KeybindModeMenu",
		Position = UDim2.fromOffset(absPos.X - 30, absPos.Y + absSize.Y + 4),
		Size = UDim2.fromOffset(78, 72),
		BackgroundColor3 = self.Theme.PanelBackground,
		BorderSizePixel = 0,
		ZIndex = 55,
		Parent = self.PopupLayer,
	})
	addCorner(menu, 8)
	addStroke(menu, self.Theme.Border, 1, 0.15)
	addPadding(menu, 4, 4, 4, 4)
	createInstance("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
		Parent = menu,
	})

	local popScale: UIScale = createInstance("UIScale", { Scale = 0.94, Parent = menu })
	tweenObj(popScale, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)

	for i, modeName in ipairs({ "Toggle", "Hold", "Always" }) do
		local active = (modeName == currentMode)
		local btn: TextButton = createInstance("TextButton", {
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundColor3 = if active then self.Theme.ControlBackground else self.Theme.PanelBackground,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = self.Font,
			Text = modeName,
			TextColor3 = if active then self.Theme.Accent else self.Theme.Text,
			TextSize = 11,
			LayoutOrder = i,
			ZIndex = 56,
			Parent = menu,
		})
		addCorner(btn, 5)
		btn.MouseButton1Click:Connect(function()
			onChoose(modeName)
			self:_closePopups()
		end)
	end

	self._activePopupClose = function()
		if menu.Parent then
			menu:Destroy()
		end
	end
end

-- Floating HSV + Alpha Color Picker
function VantaUI:_openColorPicker(anchor: GuiObject, initial: Color3, initialAlpha: number?, onChanged: (Color3, number) -> ())
	local alreadyOpenFor = self._openPickerAnchor == anchor
	self:_closePopups()
	if alreadyOpenFor then
		return
	end
	self._openPickerAnchor = anchor

	local h, s, v = initial:ToHSV()
	local a = math.clamp(if initialAlpha == nil then 1 else initialAlpha, 0, 1)
	local absPos = anchor.AbsolutePosition
	local absSize = anchor.AbsoluteSize
	local viewSize = self.ScreenGui.AbsoluteSize
	local panelW, panelH = 180, 204
	local posX = math.clamp(absPos.X - panelW + absSize.X, 8, math.max(8, viewSize.X - panelW - 8))
	local posY = absPos.Y + absSize.Y + 4
	if posY + panelH > viewSize.Y - 8 then
		posY = math.max(8, absPos.Y - panelH - 4)
	end

	local panel: Frame = createInstance("Frame", {
		Name = "ColorPickerPopup",
		Position = UDim2.fromOffset(posX, posY),
		Size = UDim2.fromOffset(panelW, panelH),
		BackgroundColor3 = self.Theme.PanelBackground,
		BorderSizePixel = 0,
		ZIndex = 55,
		Parent = self.PopupLayer,
	})
	addCorner(panel, 8)
	addStroke(panel, self.Theme.Border, 1, 0.15)
	addPadding(panel, 8, 8, 8, 8)

	local popScale: UIScale = createInstance("UIScale", { Scale = 0.94, Parent = panel })
	tweenObj(popScale, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)

	local svBox: TextButton = createInstance("TextButton", {
		Size = UDim2.fromOffset(140, 140),
		BackgroundColor3 = Color3.fromHSV(h, 1, 1),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 56,
		Parent = panel,
	})
	addCorner(svBox, 4)
	addStroke(svBox, self.Theme.Border, 1, 0)

	local satOverlay: Frame = createInstance("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 57,
		Parent = svBox,
	})
	addCorner(satOverlay, 4)
	createInstance("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = satOverlay,
	})

	local valOverlay: Frame = createInstance("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ZIndex = 58,
		Parent = svBox,
	})
	addCorner(valOverlay, 4)
	createInstance("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Parent = valOverlay,
	})

	local svCursor: Frame = createInstance("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(s, 1 - v),
		Size = UDim2.fromOffset(7, 7),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 59,
		Parent = svBox,
	})
	addCorner(svCursor, 6)
	addStroke(svCursor, Color3.new(0, 0, 0), 1, 0)

	local hueBar: TextButton = createInstance("TextButton", {
		Position = UDim2.fromOffset(146, 0),
		Size = UDim2.fromOffset(16, 140),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 56,
		Parent = panel,
	})
	addCorner(hueBar, 4)
	addStroke(hueBar, self.Theme.Border, 1, 0)
	createInstance("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
			ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
			ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
			ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
		}),
		Parent = hueBar,
	})

	local hueMarker: Frame = createInstance("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -1, h, 0),
		Size = UDim2.new(1, 2, 0, 3),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 58,
		Parent = hueBar,
	})
	addStroke(hueMarker, Color3.new(0, 0, 0), 1, 0)

	local alphaBar: TextButton = createInstance("TextButton", {
		Position = UDim2.fromOffset(0, 146),
		Size = UDim2.new(1, 0, 0, 12),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 56,
		Parent = panel,
	})
	addCorner(alphaBar, 4)
	addStroke(alphaBar, self.Theme.Border, 1, 0)
	local alphaGrad = createInstance("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 17, 22)),
			ColorSequenceKeypoint.new(1, initial),
		}),
		Parent = alphaBar,
	})
	local alphaMarker: Frame = createInstance("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(a, 0, 0, -1),
		Size = UDim2.new(0, 3, 1, 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 58,
		Parent = alphaBar,
	})
	addStroke(alphaMarker, Color3.new(0, 0, 0), 1, 0)

	local hexLabel: TextLabel = createInstance("TextLabel", {
		Position = UDim2.fromOffset(0, 164),
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = self.Theme.ControlBackground,
		BorderSizePixel = 0,
		Font = self.Font,
		Text = string.format("#%s  A:%.2f", string.upper(initial:ToHex()), a),
		TextColor3 = self.Theme.Text,
		TextSize = 11,
		ZIndex = 56,
		Parent = panel,
	})
	addCorner(hexLabel, 5)
	addStroke(hexLabel, self.Theme.Border, 1, 0)

	local function applyHSV()
		local c = Color3.fromHSV(h, s, v)
		svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		svCursor.Position = UDim2.fromScale(s, 1 - v)
		hueMarker.Position = UDim2.new(0, -1, h, 0)
		alphaGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 17, 22)),
			ColorSequenceKeypoint.new(1, c),
		})
		alphaMarker.Position = UDim2.new(a, 0, 0, -1)
		hexLabel.Text = string.format("#%s  A:%.2f", string.upper(c:ToHex()), a)
		onChanged(c, a)
	end

	local draggingSV = false
	local draggingHue = false
	local draggingAlpha = false

	local function updateSV(pos: Vector3)
		local p = svBox.AbsolutePosition
		local sz = svBox.AbsoluteSize
		s = math.clamp((pos.X - p.X) / math.max(sz.X, 1), 0, 1)
		v = 1 - math.clamp((pos.Y - p.Y) / math.max(sz.Y, 1), 0, 1)
		applyHSV()
	end

	local function updateHue(pos: Vector3)
		local p = hueBar.AbsolutePosition
		local sz = hueBar.AbsoluteSize
		h = math.clamp((pos.Y - p.Y) / math.max(sz.Y, 1), 0, 1)
		applyHSV()
	end

	local function updateAlpha(pos: Vector3)
		local p = alphaBar.AbsolutePosition
		local sz = alphaBar.AbsoluteSize
		a = math.round(math.clamp((pos.X - p.X) / math.max(sz.X, 1), 0, 1) * 100) / 100
		applyHSV()
	end

	local c1 = svBox.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			draggingSV = true
			updateSV(input.Position)
		end
	end)
	local c2 = hueBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			draggingHue = true
			updateHue(input.Position)
		end
	end)
	local c2a = alphaBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			draggingAlpha = true
			updateAlpha(input.Position)
		end
	end)
	local c3 = UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if draggingSV then
				updateSV(input.Position)
			elseif draggingHue then
				updateHue(input.Position)
			elseif draggingAlpha then
				updateAlpha(input.Position)
			end
		end
	end)
	local c4 = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			draggingSV = false
			draggingHue = false
			draggingAlpha = false
		end
	end)

	self._activePopupClose = function()
		self._openPickerAnchor = nil
		c1:Disconnect()
		c2:Disconnect()
		c2a:Disconnect()
		c3:Disconnect()
		c4:Disconnect()
		if panel.Parent then
			panel:Destroy()
		end
	end
end

return VantaUI
