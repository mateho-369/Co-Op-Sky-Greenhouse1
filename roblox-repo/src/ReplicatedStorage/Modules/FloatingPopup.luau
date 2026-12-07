--!strict
-- ReplicatedStorage/Modules/FloatingPopup.luau
-- World-space floating text popups ("+Coins!", "Splash!", ...) built from
-- BillboardGuis, tweened upward and faded out, then destroyed.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local FloatingPopup = {}

local POPUP_DURATION = 1.2

local function spawnPopup(worldPosition: Vector3, text: string, color: Color3, scale: number)
	local player = Players.LocalPlayer
	local character = player.Character
	if not character then
		return
	end

	-- Anchor the billboard to a temporary Attachment on Workspace.Terrain (a valid BasePart)
	-- so world coordinates position reliably in Roblox Studio.
	local adornee = Instance.new("Attachment")
	adornee.WorldCFrame = CFrame.new(worldPosition)
	adornee.Parent = Workspace.Terrain

	local width = math.floor(136 * (scale / 0.28))
	local height = math.floor(38 * (scale / 0.28))
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "FloatingPopup"
	billboard.MaxDistance = 70
	billboard.Size = UDim2.fromOffset(width, height)
	billboard.AlwaysOnTop = true
	billboard.Adornee = adornee
	billboard.StudsOffsetWorldSpace = Vector3.zero
	billboard.Parent = Workspace

	-- Sleek botanical slate capsule for crisp readability against any sky backdrop
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(18, 28, 23)
	frame.BackgroundTransparency = 0.08
	frame.BorderSizePixel = 0
	frame.Parent = billboard
	local corner = Instance.new("UICorner", frame)
	corner.CornerRadius = UDim.new(0, 12)
	local stroke = Instance.new("UIStroke", frame)
	stroke.Color = color
	stroke.Thickness = 1.6
	stroke.Transparency = 0.25
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding", frame)
	pad.PaddingLeft = UDim.new(0.08, 0)
	pad.PaddingRight = UDim.new(0.08, 0)
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)

	local label = Instance.new("TextLabel")
	label.Text = text
	label.TextScaled = true
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.BackgroundTransparency = 1
	label.Parent = frame

	local riseTween = TweenService:Create(
		billboard,
		TweenInfo.new(POPUP_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0) }
	)
	local fadeBackgroundTween = TweenService:Create(
		frame,
		TweenInfo.new(POPUP_DURATION * 0.5, Enum.EasingStyle.Quad),
		{ BackgroundTransparency = 0.7 }
	)
	local fadeTextTween = TweenService:Create(
		label,
		TweenInfo.new(POPUP_DURATION * 0.5, Enum.EasingStyle.Quad),
		{ TextTransparency = 1 }
	)
	local fadeStrokeTween = TweenService:Create(
		stroke,
		TweenInfo.new(POPUP_DURATION * 0.5, Enum.EasingStyle.Quad),
		{ Transparency = 1 }
	)
	riseTween:Play()
	fadeBackgroundTween:Play()
	fadeTextTween:Play()
	fadeStrokeTween:Play()
	task.delay(POPUP_DURATION + 0.1, function()
		riseTween:Cancel()
		fadeBackgroundTween:Cancel()
		fadeTextTween:Cancel()
		fadeStrokeTween:Cancel()
		adornee:Destroy()
		billboard:Destroy()
	end)
end

function FloatingPopup.SpawnText(worldPosition: Vector3, text: string, color: Color3, scale: number?)
	spawnPopup(worldPosition, text, color, scale or 0.28)
end

function FloatingPopup.SpawnCoins(worldPosition: Vector3, amount: number?)
	local text = if amount then "+" .. tostring(amount) .. " Coins!" else "+Coins!"
	spawnPopup(worldPosition, text, Color3.fromRGB(255, 215, 0), 0.3)
end

return FloatingPopup
