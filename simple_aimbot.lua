-- Simple camera aimbot with GUI for Roblox executors.
-- Universal: gethui/CoreGui/PlayerGui fallback, Drawing/ScreenGui fallback, touch + desktop input.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = workspace

local LocalPlayer = Players.LocalPlayer

local function sharedEnv()
	if type(getgenv) == "function" then
		local ok, env = pcall(getgenv)
		if ok and type(env) == "table" then
			return env
		end
	end
	return _G
end

local ENV = sharedEnv()

if type(ENV.SimpleAimbot) == "table" and ENV.SimpleAimbot.Unload then
	pcall(ENV.SimpleAimbot.Unload)
end

local RENDER_NAME = "SimpleAimbot_Render"
local connections = {}

local function connect(signal, fn)
	local conn = signal:Connect(fn)
	connections[#connections + 1] = conn
	return conn
end

local settings = {
	enabled = true,
	fov = 120,
	speed = 65,
	teamCheck = true,
	visibleCheck = false,
	showFov = true,
	rmbAim = true,
	aimPart = "Head",
	holdKey = Enum.KeyCode.E,
}

local AIM_PARTS = { "Head", "UpperTorso", "HumanoidRootPart" }

local function guiParent()
	local ok, hui = pcall(function()
		return gethui and gethui()
	end)
	if ok and hui then
		return hui
	end
	ok, hui = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and hui then
		return hui
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local COL_BG = Color3.fromRGB(22, 22, 26)
local COL_PANEL = Color3.fromRGB(40, 40, 48)
local COL_TITLE = Color3.fromRGB(30, 30, 36)
local COL_LINE = Color3.fromRGB(66, 66, 78)
local COL_TEXT = Color3.fromRGB(235, 235, 241)
local COL_MUTED = Color3.fromRGB(148, 148, 162)
local COL_ACCENT = Color3.fromRGB(86, 156, 255)

local FONT = Enum.Font.Gotham
local FONT_BOLD = Enum.Font.GothamBold

local gui = Instance.new("ScreenGui")
gui.Name = "SimpleAimbotUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = guiParent()

local MENU_W = 280
local PAD = 14
local ROW_W = MENU_W - PAD * 2

local menu = Instance.new("Frame")
menu.Name = "Menu"
menu.BackgroundColor3 = COL_BG
menu.BorderSizePixel = 0
menu.ClipsDescendants = true
menu.Size = UDim2.fromOffset(MENU_W, 0)
menu.AnchorPoint = Vector2.new(0.5, 0.5)
menu.Position = UDim2.new(0.5, 0, 0.5, 0)
menu.ZIndex = 10
menu.Parent = gui

local menuCorner = Instance.new("UICorner")
menuCorner.CornerRadius = UDim.new(0, 10)
menuCorner.Parent = menu

local menuStroke = Instance.new("UIStroke")
menuStroke.Color = COL_LINE
menuStroke.Thickness = 1
menuStroke.Parent = menu

local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.BackgroundColor3 = COL_TITLE
titleBar.BorderSizePixel = 0
titleBar.Size = UDim2.new(1, 0, 0, 36)
titleBar.Parent = menu

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(12, 0)
title.Size = UDim2.new(1, -60, 1, 0)
title.Text = "Simple Aimbot"
title.Font = FONT_BOLD
title.TextSize = 15
title.TextColor3 = COL_TEXT
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Text = "X"
closeBtn.Font = FONT_BOLD
closeBtn.TextSize = 13
closeBtn.TextColor3 = COL_MUTED
closeBtn.BackgroundTransparency = 1
closeBtn.AutoButtonColor = false
closeBtn.Size = UDim2.fromOffset(32, 32)
closeBtn.Position = UDim2.new(1, -36, 0, 2)
closeBtn.Parent = titleBar

closeBtn.Activated:Connect(function()
	menu.Visible = false
end)

local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "Toggle"
toggleBtn.Text = "AIM"
toggleBtn.Font = FONT_BOLD
toggleBtn.TextSize = 12
toggleBtn.TextColor3 = COL_TEXT
toggleBtn.BackgroundColor3 = COL_ACCENT
toggleBtn.AutoButtonColor = false
toggleBtn.BorderSizePixel = 0
toggleBtn.Size = UDim2.fromOffset(50, 28)
toggleBtn.Position = UDim2.new(0, 14, 0, 90)
toggleBtn.ZIndex = 11
toggleBtn.Parent = gui

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 7)
toggleCorner.Parent = toggleBtn

toggleBtn.Activated:Connect(function()
	menu.Visible = not menu.Visible
end)

local touchAiming = false

local aimButton = Instance.new("TextButton")
aimButton.Name = "TouchAim"
aimButton.Text = "AIM"
aimButton.Font = FONT_BOLD
aimButton.TextSize = 14
aimButton.TextColor3 = COL_TEXT
aimButton.BackgroundColor3 = COL_PANEL
aimButton.BackgroundTransparency = 0.15
aimButton.AutoButtonColor = false
aimButton.BorderSizePixel = 0
aimButton.AnchorPoint = Vector2.new(0.5, 0.5)
aimButton.Position = UDim2.new(1, -64, 1, -92)
aimButton.Size = UDim2.fromOffset(76, 76)
aimButton.ZIndex = 12
aimButton.Visible = UserInputService.TouchEnabled
aimButton.Parent = gui

local aimButtonCorner = Instance.new("UICorner")
aimButtonCorner.CornerRadius = UDim.new(0.5, 0)
aimButtonCorner.Parent = aimButton

local aimButtonStroke = Instance.new("UIStroke")
aimButtonStroke.Color = COL_LINE
aimButtonStroke.Thickness = 2
aimButtonStroke.Parent = aimButton

local function setTouchButtonActive(active)
	touchAiming = active
	aimButton.BackgroundColor3 = active and COL_ACCENT or COL_PANEL
end

aimButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		setTouchButtonActive(true)
	end
end)

aimButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		setTouchButtonActive(false)
	end
end)

local function refreshToggleButton()
	toggleBtn.BackgroundColor3 = settings.enabled and COL_ACCENT or Color3.fromRGB(52, 52, 62)
end

local function makeDraggable(frame, handle)
	local dragging = false
	local dragStart
	local startPos

	connect(handle.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
		end
	end)

	connect(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)

	connect(UserInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local y = 44

local function newRow(height)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Size = UDim2.fromOffset(ROW_W, height)
	row.Position = UDim2.fromOffset(PAD, y)
	row.Parent = menu
	y = y + height + 6
	return row
end

local function makeLabel(parent, text, widthOffset)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(0, 0)
	label.Size = UDim2.new(1, widthOffset, 1, 0)
	label.Text = text
	label.Font = FONT
	label.TextSize = 14
	label.TextColor3 = COL_TEXT
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function makeCheckbox(text, default, onChanged)
	local row = newRow(28)

	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(18, 18)
	box.Position = UDim2.new(0, 0, 0.5, -9)
	box.BackgroundColor3 = COL_PANEL
	box.BorderSizePixel = 0
	box.Parent = row

	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 4)
	boxCorner.Parent = box

	local boxStroke = Instance.new("UIStroke")
	boxStroke.Color = COL_LINE
	boxStroke.Thickness = 1
	boxStroke.Parent = box

	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(8, 8)
	dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	dot.BorderSizePixel = 0
	dot.Parent = box

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(0, 2)
	dotCorner.Parent = dot

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(26, 0)
	label.Size = UDim2.new(1, -26, 1, 0)
	label.Text = text
	label.Font = FONT
	label.TextSize = 14
	label.TextColor3 = COL_TEXT
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local state = default
	local function apply()
		box.BackgroundColor3 = state and COL_ACCENT or COL_PANEL
		boxStroke.Color = state and COL_ACCENT or COL_LINE
		dot.Visible = state
	end

	local button = Instance.new("TextButton")
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Size = UDim2.fromScale(1, 1)
	button.Parent = row
	button.Activated:Connect(function()
		state = not state
		apply()
		if onChanged then
			onChanged(state)
		end
	end)

	apply()
	return row
end

local function makeSlider(text, min, max, default, format, onChanged)
	local row = newRow(46)

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(0, 0)
	label.Size = UDim2.new(0.6, 0, 0, 20)
	label.Text = text
	label.Font = FONT
	label.TextSize = 14
	label.TextColor3 = COL_TEXT
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local valueLabel = Instance.new("TextLabel")
	valueLabel.BackgroundTransparency = 1
	valueLabel.Position = UDim2.new(0.6, 0, 0, 0)
	valueLabel.Size = UDim2.new(0.4, 0, 0, 20)
	valueLabel.Text = format(default)
	valueLabel.Font = FONT
	valueLabel.TextSize = 14
	valueLabel.TextColor3 = COL_MUTED
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.Parent = row

	local track = Instance.new("TextButton")
	track.Text = ""
	track.AutoButtonColor = false
	track.BackgroundTransparency = 1
	track.Position = UDim2.new(0, 0, 0, 22)
	track.Size = UDim2.new(1, 0, 0, 24)
	track.Parent = row

	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0, 0.5)
	bar.Position = UDim2.new(0, 0, 0.5, 0)
	bar.Size = UDim2.new(1, 0, 0, 6)
	bar.BackgroundColor3 = COL_PANEL
	bar.BorderSizePixel = 0
	bar.Parent = track

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, 3)
	barCorner.Parent = bar

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = COL_ACCENT
	fill.BorderSizePixel = 0
	fill.Parent = bar

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 3)
	fillCorner.Parent = fill

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.new(0, 0, 0.5, 0)
	knob.Size = UDim2.fromOffset(16, 16)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.Parent = bar

	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(0, 8)
	knobCorner.Parent = knob

	local function setValue(v)
		v = math.clamp(math.floor(v + 0.5), min, max)
		local frac = (v - min) / (max - min)
		fill.Size = UDim2.new(frac, 0, 1, 0)
		knob.Position = UDim2.new(frac, 0, 0.5, 0)
		valueLabel.Text = format(v)
		if onChanged then
			onChanged(v)
		end
	end

	local dragging = false
	local function update(input)
		local rel = (input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
		rel = math.clamp(rel, 0, 1)
		setValue(min + (max - min) * rel)
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			update(input)
		end
	end)

	connect(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			update(input)
		end
	end)

	connect(UserInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	setValue(default)
	return row
end

local pendingKeybind = nil

local function makeKeybind(text, defaultKey, onChanged)
	local row = newRow(28)
	makeLabel(row, text, -150)

	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.BackgroundColor3 = COL_PANEL
	button.BorderSizePixel = 0
	button.Font = FONT
	button.TextSize = 13
	button.TextColor3 = COL_TEXT
	button.Size = UDim2.fromOffset(140, 26)
	button.Position = UDim2.new(1, -140, 0.5, -13)
	button.Parent = row

	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 5)
	buttonCorner.Parent = button

	local key = defaultKey
	local function refresh()
		button.Text = key.Name
	end

	button.Activated:Connect(function()
		if pendingKeybind ~= nil then
			return
		end
		button.Text = "..."
		pendingKeybind = {
			apply = function(newKey)
				key = newKey
				refresh()
				onChanged(newKey)
			end,
			cancel = refresh,
		}
	end)

	refresh()
	return row
end

local function makeChoiceRow(text, options, defaultIndex, onChanged)
	local row = newRow(28)
	makeLabel(row, text, -150)

	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.BackgroundColor3 = COL_PANEL
	button.BorderSizePixel = 0
	button.Font = FONT
	button.TextSize = 13
	button.TextColor3 = COL_TEXT
	button.Size = UDim2.fromOffset(140, 26)
	button.Position = UDim2.new(1, -140, 0.5, -13)
	button.Parent = row

	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 5)
	buttonCorner.Parent = button

	local index = defaultIndex
	local function refresh()
		button.Text = options[index]
	end

	button.Activated:Connect(function()
		index = index % #options + 1
		refresh()
		onChanged(options[index])
	end)

	refresh()
	return row
end

makeCheckbox("Enabled", settings.enabled, function(v)
	settings.enabled = v
	refreshToggleButton()
end)

makeKeybind("Aim Key", settings.holdKey, function(key)
	settings.holdKey = key
end)

makeCheckbox("Hold RMB to aim", settings.rmbAim, function(v)
	settings.rmbAim = v
end)

makeCheckbox("Team check", settings.teamCheck, function(v)
	settings.teamCheck = v
end)

makeCheckbox("Visible check (raycast)", settings.visibleCheck, function(v)
	settings.visibleCheck = v
end)

makeCheckbox("Show FOV circle", settings.showFov, function(v)
	settings.showFov = v
end)

makeSlider("FOV radius", 30, 600, settings.fov, function(v)
	return v .. " px"
end, function(v)
	settings.fov = v
end)

makeSlider("Aim speed", 0, 100, settings.speed, function(v)
	return v .. "%"
end, function(v)
	settings.speed = v
end)

makeChoiceRow("Aim part", AIM_PARTS, 1, function(part)
	settings.aimPart = part
end)

local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.Position = UDim2.fromOffset(PAD, y)
hint.Size = UDim2.new(1, -PAD * 2, 0, 30)
hint.Text = "RightShift toggles menu. Hold E / RMB or mobile AIM button to aim."
hint.Font = FONT
hint.TextSize = 11
hint.TextColor3 = COL_MUTED
hint.TextWrapped = true
hint.TextXAlignment = Enum.TextXAlignment.Center
hint.Parent = menu
y = y + 30

menu.Size = UDim2.fromOffset(MENU_W, y + 8)
makeDraggable(menu, titleBar)
refreshToggleButton()

local DrawingLib
do
	local ok, lib = pcall(function()
		local candidate = Drawing or ENV.Drawing
		if candidate and candidate.new then
			return candidate
		end
	end)
	if ok then
		DrawingLib = lib
	end
end

local circle, fovFrame, fovCorner

if DrawingLib then
	local ok, c = pcall(function()
		return DrawingLib.new("Circle")
	end)
	if ok and c then
		local function setProp(key, value)
			pcall(function()
				c[key] = value
			end)
		end
		setProp("Thickness", 1.5)
		setProp("NumSides", 64)
		setProp("Filled", false)
		setProp("Color", Color3.fromRGB(255, 255, 255))
		setProp("Transparency", 0.55)
		setProp("Radius", settings.fov)
		setProp("Visible", false)
		setProp("Position", Vector2.new(960, 540))
		circle = c
	end
end

if not circle then
	fovFrame = Instance.new("Frame")
	fovFrame.Name = "FovCircle"
	fovFrame.BackgroundTransparency = 1
	fovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	fovFrame.Position = UDim2.fromScale(0.5, 0.5)
	fovFrame.Size = UDim2.fromOffset(settings.fov * 2, settings.fov * 2)
	fovFrame.Visible = settings.showFov
	fovFrame.ZIndex = 2
	fovFrame.Parent = gui

	fovCorner = Instance.new("UICorner")
	fovCorner.CornerRadius = UDim.new(0, settings.fov)
	fovCorner.Parent = fovFrame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Thickness = 1
	stroke.Transparency = 0.55
	stroke.Parent = fovFrame
end

local function updateOverlay()
	local camera = Workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
	local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)

	if circle then
		circle.Visible = settings.showFov
		circle.Position = center
		circle.Radius = settings.fov
	elseif fovFrame then
		fovFrame.Visible = settings.showFov
		fovFrame.Position = UDim2.fromOffset(center.X, center.Y)
		fovFrame.Size = UDim2.fromOffset(settings.fov * 2, settings.fov * 2)
		fovCorner.CornerRadius = UDim.new(0, settings.fov)
	end
end

local rayParams = RaycastParams.new()
do
	local ok, excludeType = pcall(function()
		return Enum.RaycastFilterType.Exclude
	end)
	rayParams.FilterType = (ok and excludeType) or Enum.RaycastFilterType.Blacklist
end
rayParams.IgnoreWater = true

local function findTarget(camera)
	local viewport = camera.ViewportSize
	local cx = viewport.X * 0.5
	local cy = viewport.Y * 0.5
	local bestDistSq = settings.fov * settings.fov
	local bestPart = nil

	local localChar = LocalPlayer.Character
	local localTeam = LocalPlayer.Team

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local char = player.Character
			if char and char.Parent ~= nil then
				local humanoid = char:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					local skip = settings.teamCheck and localTeam ~= nil and player.Team == localTeam
					if not skip then
						local part = char:FindFirstChild(settings.aimPart) or char:FindFirstChild("HumanoidRootPart")
						if part then
							local pos, onScreen = camera:WorldToViewportPoint(part.Position)
							if onScreen and pos.Z > 0 then
								local dx = pos.X - cx
								local dy = pos.Y - cy
								local distSq = dx * dx + dy * dy
								if distSq <= bestDistSq then
									local visible = true
									if settings.visibleCheck then
										local filter = { char }
										if localChar then
											filter[#filter + 1] = localChar
										end
										rayParams.FilterDescendantsInstances = filter
										local origin = camera.CFrame.Position
										local result = Workspace:Raycast(origin, part.Position - origin, rayParams)
										visible = result == nil
									end
									if visible then
										bestPart = part
										bestDistSq = distSq
									end
								end
							end
						end
					end
				end
			end
		end
	end

	return bestPart
end

local function isAiming()
	if not settings.enabled then
		return false
	end
	if UserInputService:GetFocusedTextBox() ~= nil then
		return false
	end
	if touchAiming then
		return true
	end
	if settings.rmbAim and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		return true
	end
	return UserInputService:IsKeyDown(settings.holdKey)
end

local function makeLookCFrame(origin, targetPos)
	local dir = targetPos - origin
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.001 then
		return CFrame.lookAt(origin, targetPos, Vector3.new(0, 0, dir.Y > 0 and -1 or 1))
	end
	return CFrame.lookAt(origin, targetPos)
end

local function onRender(dt)
	updateOverlay()

	if not isAiming() then
		return
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	local target = findTarget(camera)
	if not target then
		return
	end

	local origin = camera.CFrame.Position
	local dir = target.Position - origin
	if dir.Magnitude < 0.5 then
		return
	end

	local desired = makeLookCFrame(origin, target.Position)
	local t = math.clamp(settings.speed / 100, 0, 1)
	if t >= 0.999 then
		camera.CFrame = desired
	else
		local tau = 0.002 + 0.35 * (1 - t) * (1 - t)
		local alpha = 1 - math.exp(-dt / tau)
		camera.CFrame = camera.CFrame:Lerp(desired, alpha)
	end
end

connect(UserInputService.InputBegan, function(input, gameProcessed)
	if pendingKeybind then
		local pending = pendingKeybind
		if input.UserInputType == Enum.UserInputType.Keyboard then
			pendingKeybind = nil
			if input.KeyCode == Enum.KeyCode.Escape then
				pending.cancel()
			else
				pending.apply(input.KeyCode)
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pendingKeybind = nil
			pending.cancel()
		end
		return
	end

	if input.KeyCode == Enum.KeyCode.RightShift and not gameProcessed then
		menu.Visible = not menu.Visible
	end
end)

pcall(function()
	RunService:UnbindFromRenderStep(RENDER_NAME)
end)
RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, onRender)

local api = {}

function api.Unload()
	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
	for _, conn in ipairs(connections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	for i = #connections, 1, -1 do
		connections[i] = nil
	end
	if circle then
		pcall(function()
			circle:Destroy()
		end)
		pcall(function()
			circle:Remove()
		end)
	end
	if gui then
		pcall(function()
			gui:Destroy()
		end)
	end
	if ENV.SimpleAimbot == api then
		ENV.SimpleAimbot = nil
	end
end

ENV.SimpleAimbot = api
