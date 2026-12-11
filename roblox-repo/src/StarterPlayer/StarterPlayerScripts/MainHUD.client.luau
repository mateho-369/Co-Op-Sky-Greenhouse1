--!strict
-- StarterPlayer/StarterPlayerScripts/MainHUD.client.luau
-- Top-tier Conservatory & Sky RPG Interface with rarity-framed layered Item
-- Badges, 25-tier Pro Gear + Unlimited Sky Ascension, Mining & Blacksmith
-- Forge, Boss Citadel HUD + Arena Menu, Lv.50 Dragon/Animal Pets, Expandable
-- Tier-10 Sky Lands, Player Villa Navigator, and Coin+Ore Mutual Trading.

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local Workspace         = game:GetService("Workspace")
local SocialService     = game:GetService("SocialService")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local HttpService       = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GameConfig    = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local ClientRemotes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ClientRemotes"))
local ClientAudio   = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ClientAudio"))

-- ── Design System ────────────────────────────────────────────────────────────

local THEME = {
	slate        = GameConfig.Palette.ink,
	slateCard    = Color3.fromRGB(26, 40, 34),
	slateHover   = Color3.fromRGB(36, 54, 46),
	cream        = GameConfig.Palette.ivory,
	white        = Color3.fromRGB(255, 255, 255),
	sageTint     = Color3.fromRGB(236, 242, 234),
	mintActive   = Color3.fromRGB(222, 244, 229),
	ink          = GameConfig.Palette.ink,
	mutedInk     = Color3.fromRGB(88, 102, 94),
	emerald      = GameConfig.Palette.forestGreenDeep,
	gold         = GameConfig.Palette.warmGold,
	goldText     = Color3.fromRGB(112, 78, 18),
	crimson      = GameConfig.Palette.berry,
	sky          = Color3.fromRGB(54, 132, 192),
	purple       = Color3.fromRGB(128, 84, 194),
	amber        = GameConfig.Palette.ember,
	hairline     = Color3.fromRGB(214, 220, 210),
	disabledBg   = Color3.fromRGB(168, 174, 170),
}

local RARITY_COLORS: { [string]: Color3 } = {
	Common    = Color3.fromRGB(74, 140, 96),
	Uncommon  = Color3.fromRGB(54, 134, 196),
	Rare      = Color3.fromRGB(132, 82, 198),
	Epic      = Color3.fromRGB(186, 78, 152),
	Legendary = Color3.fromRGB(204, 140, 32),
	Mythic    = Color3.fromRGB(216, 54, 128),
}

-- ── State ────────────────────────────────────────────────────────────────────

type HUDData = {
	coins: number, gems: number, rebirths: number,
	totalHarvests: number, craftedItems: number,
	toolLevel: number, basketLevel: number,
	pickaxeLevel: number, bladeLevel: number,
	firstHarvestCompleted: boolean,
	seedInventory: { [string]: number },
	weatherTickets: { [string]: number },
	ownedWeathers: { [string]: boolean },
	ores: { [string]: number },
	equippedRelics: { [string]: boolean },
	pets: { [string]: boolean },
	petLevels: { [string]: number },
	activePet: string?,
	bossKills: number,
	oresMined: number,
	storyClaimed: { [string]: boolean },
	passFlags: { [string]: boolean },
	lastDailyDay: number,
	dailyStreak: number,
	redeemedCodes: { [string]: boolean },
	houseLevel: number,
}

local playerData: HUDData = {
	coins = 0, gems = 0, rebirths = 0,
	totalHarvests = 0, craftedItems = 0,
	toolLevel = 1, basketLevel = 1,
	pickaxeLevel = 1, bladeLevel = 1,
	firstHarvestCompleted = false,
	seedInventory = {},
	weatherTickets = {},
	ownedWeathers = { DefaultSky = true },
	ores = {},
	equippedRelics = {},
	pets = {},
	petLevels = {},
	activePet = nil,
	bossKills = 0,
	oresMined = 0,
	storyClaimed = {},
	passFlags = {},
	lastDailyDay = 0,
	dailyStreak = 0,
	redeemedCodes = {},
	houseLevel = 1,
}

local shopStock: { [string]: number } = {}
local nextRestockAt    = 0
local cartCrates       = 0
local weatherType      = "None"
local permanentWeather = "DefaultSky"
local weatherExpiresAt = 0
local comboMultiplier  = 1
local currentModal: string? = nil
local currentWorldTab: string = "store"
local currentForgeTab: string = "craft"
local currentStoreTab: string = "passes"
local hudHidden        = false
local connections: { RBXScriptConnection } = {}
local toastTween: Tween? = nil
local toastGeneration  = 0
local worldPlayers: { any } = {}
local worldVillas: { any } = {}
local worldLand: { string } = {}
local worldLandTiers: { [string]: number } = {}
local storeInfo: {
	passes: { [string]: any },
	products: { [string]: any },
	sessionJoinedAt: number,
	playtimeClaimed: { [string]: boolean },
	serverDay: number,
	inGroup: boolean,
	groupConfigured: boolean,
} = {
	passes = {},
	products = {},
	sessionJoinedAt = os.time(),
	playtimeClaimed = {},
	serverDay = math.floor(os.time() / 86400),
	inGroup = false,
	groupConfigured = false,
}
local serverBoost = { active = false, expiresAt = 0, hostName = "" }

local bossState: {
	active: boolean,
	id: string?,
	name: string?,
	icon: string?,
	rarity: string?,
	hp: number,
	maxHp: number,
	respawnIn: number,
	phase2: boolean,
	telegraph: string,
} = {
	active = false, id = nil, name = nil, icon = nil, rarity = nil, hp = 0, maxHp = 1, respawnIn = 0,
	phase2 = false, telegraph = "",
}

local tradeState: {
	partnerName: string?,
	partnerUserId: number?,
	myOffer: number,
	partnerOffer: number,
	myOreKey: string?,
	myOreQty: number,
	partnerOreKey: string?,
	partnerOreQty: number,
	myConfirmed: boolean,
	partnerConfirmed: boolean,
	hasRequest: boolean,
} = {
	partnerName = nil, partnerUserId = nil,
	myOffer = 0, partnerOffer = 0,
	myOreKey = nil, myOreQty = 0,
	partnerOreKey = nil, partnerOreQty = 0,
	myConfirmed = false, partnerConfirmed = false,
	hasRequest = false,
}

-- ── Helpers ──────────────────────────────────────────────────────────────────

local function formatNumber(n: number): string
	local whole = math.floor(n)
	if whole >= 1e9 then
		return string.format("%.2fB", whole / 1e9)
	elseif whole >= 1e6 then
		return string.format("%.2fM", whole / 1e6)
	end
	local s = tostring(whole)
	local formatted = string.reverse(string.gsub(string.reverse(s), "(%d%d%d)", "%1,"))
	if string.sub(formatted, 1, 1) == "," then
		formatted = string.sub(formatted, 2)
	end
	return formatted
end

local function getCropRarity(cropName: string): string
	for _, n in ipairs(GameConfig.LegendaryCrops) do if n == cropName then return "Legendary" end end
	for _, n in ipairs(GameConfig.EpicCrops) do if n == cropName then return "Epic" end end
	for _, n in ipairs(GameConfig.RareCrops) do if n == cropName then return "Rare" end end
	for _, n in ipairs(GameConfig.UncommonCrops) do if n == cropName then return "Uncommon" end end
	return "Common"
end

local function makeFrame(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	bg: Color3,
	alpha: number,
	radius: number,
	strokeColor: Color3?,
	strokeThickness: number?,
	strokeAlpha: number?
): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = bg
	f.BackgroundTransparency = alpha
	f.BorderSizePixel = 0
	f.Parent = parent
	if radius > 0 then
		local c = Instance.new("UICorner", f)
		c.CornerRadius = UDim.new(0, radius)
	end
	if strokeColor then
		local s = Instance.new("UIStroke", f)
		s.Color = strokeColor
		s.Thickness = strokeThickness or 1.2
		s.Transparency = strokeAlpha or 0.35
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	return f
end

local function makeLabel(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	color: Color3,
	fontSize: number,
	font: Enum.Font?,
	alignX: Enum.TextXAlignment?
): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = pos
	l.Text = text
	l.TextColor3 = color
	l.Font = font or Enum.Font.GothamBold
	l.TextSize = fontSize
	l.BackgroundTransparency = 1
	l.TextXAlignment = alignX or Enum.TextXAlignment.Center
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextWrapped = true
	l.Parent = parent
	return l
end

local function makeButton(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	bg: Color3,
	textColor: Color3?,
	fontSize: number?,
	radius: number?,
	strokeColor: Color3?
): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = bg
	b.Text = text
	b.TextColor3 = textColor or THEME.white
	b.Font = Enum.Font.GothamBold
	b.TextSize = fontSize or 14
	b.AutoButtonColor = false
	b.BorderSizePixel = 0
	b.Parent = parent

	local c = Instance.new("UICorner", b)
	c.CornerRadius = UDim.new(0, radius or 10)

	local s = Instance.new("UIStroke", b)
	s.Color = strokeColor or Color3.new(0, 0, 0)
	s.Thickness = 1.2
	s.Transparency = 0.72
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local grad = Instance.new("UIGradient", b)
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 214, 214)),
	})
	grad.Rotation = 90

	local bScale = Instance.new("UIScale", b)
	bScale.Scale = 1

	b:SetAttribute("BaseBg", bg)
	b.MouseEnter:Connect(function()
		local base = b:GetAttribute("BaseBg") or bg
		local hBg = Color3.new(math.min(1, base.R + 0.06), math.min(1, base.G + 0.06), math.min(1, base.B + 0.06))
		TweenService:Create(b, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { BackgroundColor3 = hBg }):Play()
		TweenService:Create(bScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.04 }):Play()
		s.Transparency = 0.3
	end)
	b.MouseLeave:Connect(function()
		local base = b:GetAttribute("BaseBg") or bg
		TweenService:Create(b, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { BackgroundColor3 = base }):Play()
		TweenService:Create(bScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		s.Transparency = 0.72
	end)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(bScale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.93 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(bScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.04 }):Play()
	end)
	return b
end

local function makeDivider(parent: Instance, order: number, height: number?): Frame
	local d = Instance.new("Frame")
	d.Size = UDim2.new(0, 1, 0, height or 22)
	d.BackgroundColor3 = THEME.gold
	d.BackgroundTransparency = 0.7
	d.BorderSizePixel = 0
	d.LayoutOrder = order
	d.Parent = parent
	return d
end

local function makeBadgeChip(parent: Instance, text: string, bg: Color3, fg: Color3, size: UDim2, pos: UDim2): TextLabel
	local chip = makeLabel(parent, text, size, pos, fg, 11, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
	chip.BackgroundColor3 = bg
	chip.BackgroundTransparency = 0.08
	local c = Instance.new("UICorner", chip)
	c.CornerRadius = UDim.new(0, 6)
	return chip
end

-- Stylized layered Game Item Icon Badge (rarity sheen, glowing frame, icon glyph, level/qty tag)
local function makeItemBadge(
	parent: Instance,
	icon: string,
	rarity: string,
	accentColor: Color3?,
	tagText: string?,
	pos: UDim2
): Frame
	local rCol = accentColor or RARITY_COLORS[rarity] or THEME.emerald
	local darkBg = Color3.new(rCol.R * 0.24 + 0.06, rCol.G * 0.24 + 0.06, rCol.B * 0.24 + 0.08)
	local box = makeFrame(parent, UDim2.fromOffset(52, 52), pos, darkBg, 0, 12, rCol, 1.8, 0.15)
	local grad = Instance.new("UIGradient", box)
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 165, 180)),
	})
	grad.Rotation = 135

	makeLabel(box, icon, UDim2.fromScale(1, 0.88), UDim2.fromScale(0, 0.04), THEME.white, 26, Enum.Font.GothamBold)
	if tagText and tagText ~= "" then
		local t = makeLabel(box, tagText, UDim2.new(1, -4, 0, 15), UDim2.new(0, 2, 1, -16), THEME.white, 10, Enum.Font.GothamBold)
		t.BackgroundColor3 = rCol
		t.BackgroundTransparency = 0.05
		Instance.new("UICorner", t).CornerRadius = UDim.new(0, 5)
	end
	return box
end

-- Live rotating 3D ViewportFrame miniature for Pet & Boss shop cards
local function make3DPreviewBadge(
	parent: Instance,
	kind: string,
	rarity: string,
	primaryColor: Color3?,
	accentColor: Color3?,
	tagText: string?,
	pos: UDim2,
	boxSize: number?
): Frame
	local sz = boxSize or 52
	local rCol = RARITY_COLORS[rarity] or THEME.emerald
	local bodyCol = primaryColor or rCol
	local glowCol = accentColor or THEME.gold
	local darkBg = Color3.new(rCol.R * 0.20 + 0.05, rCol.G * 0.20 + 0.05, rCol.B * 0.22 + 0.07)
	local box = makeFrame(parent, UDim2.fromOffset(sz, sz), pos, darkBg, 0, 12, rCol, if sz >= 80 then 2.4 else 1.8, 0.12)

	local vp = Instance.new("ViewportFrame")
	vp.Size = UDim2.fromScale(1, if tagText and tagText ~= "" then 0.78 else 1)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(190, 200, 210)
	vp.LightColor = Color3.fromRGB(255, 248, 232)
	vp.LightDirection = Vector3.new(-0.5, -0.7, -0.5)
	vp.Parent = box

	local world = Instance.new("WorldModel")
	world.Parent = vp

	local model = Instance.new("Model")
	model.Parent = world

	local function vpPart(name: string, size: Vector3, cf: CFrame, col: Color3, mat: Enum.Material, meshType: Enum.MeshType?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = col
		p.Material = mat
		p.Anchored = true
		p.CanCollide = false
		if meshType then
			local m = Instance.new("SpecialMesh")
			m.MeshType = meshType
			m.Parent = p
		end
		p.Parent = model
		return p
	end

	if kind == "boss" then
		vpPart("Torso", Vector3.new(1.5, 1.4, 1.1), CFrame.new(0, -0.1, 0), bodyCol, Enum.Material.Basalt, Enum.MeshType.Sphere)
		vpPart("Core", Vector3.new(0.65, 0.65, 0.65), CFrame.new(0, -0.05, -0.45), glowCol, Enum.Material.Neon, Enum.MeshType.Sphere)
		vpPart("Head", Vector3.new(0.85, 0.85, 0.85), CFrame.new(0, 0.82, -0.1), bodyCol, Enum.Material.Basalt, Enum.MeshType.Head)
		for _, sx in ipairs({ -1, 1 }) do
			vpPart("Horn", Vector3.new(0.26, 0.82, 0.26),
				CFrame.new(sx * 0.42, 1.25, 0.05) * CFrame.Angles(math.rad(-18), 0, -sx * math.rad(22)),
				glowCol, Enum.Material.Neon, Enum.MeshType.Sphere)
			vpPart("Shoulder", Vector3.new(0.75, 0.65, 0.75), CFrame.new(sx * 0.95, 0.35, 0), bodyCol, Enum.Material.Slate, Enum.MeshType.Sphere)
		end
	elseif kind == "dragon" or kind == "phoenix" or kind == "owl" or kind == "griffin" then
		vpPart("Body", Vector3.new(1.0, 0.9, 1.35), CFrame.new(0, -0.15, 0.1), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
		vpPart("Head", Vector3.new(0.78, 0.68, 0.88), CFrame.new(0, 0.58, -0.58), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Head)
		vpPart("Snout", Vector3.new(0.45, 0.34, 0.65), CFrame.new(0, 0.48, -0.96), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
		for _, sx in ipairs({ -1, 1 }) do
			vpPart("Eye", Vector3.new(0.14, 0.14, 0.18), CFrame.new(sx * 0.24, 0.64, -0.92), glowCol, Enum.Material.Neon, Enum.MeshType.Sphere)
			vpPart("Horn", Vector3.new(0.14, 0.52, 0.16),
				CFrame.new(sx * 0.24, 1.0, -0.45) * CFrame.Angles(math.rad(-25), 0, -sx * math.rad(16)),
				glowCol, Enum.Material.Metal, Enum.MeshType.Sphere)
			vpPart("Wing", Vector3.new(1.15, 0.08, 0.82),
				CFrame.new(sx * 0.95, 0.28, 0.15) * CFrame.Angles(0, sx * math.rad(-14), sx * math.rad(22)),
				glowCol, Enum.Material.Glass, Enum.MeshType.Sphere)
		end
	else
		vpPart("Body", Vector3.new(1.0, 0.95, 1.25), CFrame.new(0, -0.15, 0.05), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
		vpPart("Head", Vector3.new(0.82, 0.78, 0.82), CFrame.new(0, 0.62, -0.48), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Head)
		for _, sx in ipairs({ -1, 1 }) do
			vpPart("Eye", Vector3.new(0.15, 0.15, 0.15), CFrame.new(sx * 0.22, 0.68, -0.84), glowCol, Enum.Material.Neon, Enum.MeshType.Sphere)
			vpPart("EarOrWing", Vector3.new(0.32, 0.56, 0.24),
				CFrame.new(sx * 0.34, 1.05, -0.38) * CFrame.Angles(0, 0, -sx * math.rad(16)),
				glowCol, Enum.Material.Neon, Enum.MeshType.Sphere)
		end
	end

	local cam = Instance.new("Camera")
	cam.FieldOfView = 36
	cam.Parent = vp
	vp.CurrentCamera = cam

	local angle = math.random() * math.pi * 2
	local conn = RunService.RenderStepped:Connect(function(dt: number)
		angle += dt * 1.15
		local r = 3.55
		cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(angle) * r, 0.85, math.cos(angle) * r), Vector3.new(0, 0.18, -0.1))
	end)
	vp.Destroying:Connect(function()
		conn:Disconnect()
	end)

	if tagText and tagText ~= "" then
		local t = makeLabel(box, tagText, UDim2.new(1, -4, 0, 15), UDim2.new(0, 2, 1, -16), THEME.white, 10, Enum.Font.GothamBold)
		t.BackgroundColor3 = rCol
		t.BackgroundTransparency = 0.05
		t.ZIndex = 3
		Instance.new("UICorner", t).CornerRadius = UDim.new(0, 5)
	end
	return box
end

-- ── ScreenGui ────────────────────────────────────────────────────────────────

local gui = Instance.new("ScreenGui")
gui.Name           = "CoOpSkyHUD"
gui.ResetOnSpawn   = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent         = playerGui

local uiScale = Instance.new("UIScale")
uiScale.Name = "ResponsiveScale"
uiScale.Parent = gui
local COMPACT_WIDTH = 740
local NARROW_WIDTH = 360
local SCALE_BREAKPOINT = 900
local MIN_COMPACT_SCALE = 0.76
local MIN_TABLET_SCALE = 0.84
local MAX_UI_SCALE = 1.05
local isCompact = false
local muted = false
local updateResponsiveLayout: (() -> ())? = nil
local function updateUIScale(viewport: Vector2)
	if viewport.X < COMPACT_WIDTH then
		uiScale.Scale = math.clamp(viewport.X / COMPACT_WIDTH, MIN_COMPACT_SCALE, 0.9)
	elseif viewport.X < SCALE_BREAKPOINT then
		uiScale.Scale = MIN_TABLET_SCALE
	else
		uiScale.Scale = math.clamp(math.min(viewport.X / 1100, viewport.Y / 680), MIN_TABLET_SCALE, MAX_UI_SCALE)
	end
end

-- ── Top-Left Telemetry Capsule ───────────────────────────────────────────────

local topTelemetry = makeFrame(
	gui,
	UDim2.new(0, 0, 0, 44),
	UDim2.new(0, 14, 0, 12),
	THEME.slate, 0.08, 12,
	THEME.gold, 1.3, 0.45
)
topTelemetry.AutomaticSize = Enum.AutomaticSize.X

local telLayout = Instance.new("UIListLayout", topTelemetry)
telLayout.FillDirection = Enum.FillDirection.Horizontal
telLayout.VerticalAlignment = Enum.VerticalAlignment.Center
telLayout.SortOrder = Enum.SortOrder.LayoutOrder
telLayout.Padding = UDim.new(0, 9)

local telPad = Instance.new("UIPadding", topTelemetry)
telPad.PaddingLeft = UDim.new(0, 12)
telPad.PaddingRight = UDim.new(0, 12)

local function makeMetricLabel(text: string, color: Color3, order: number): TextLabel
	local l = makeLabel(topTelemetry, text, UDim2.new(0, 0, 0, 28), UDim2.new(0, 0, 0, 0), color, 14, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	l.AutomaticSize = Enum.AutomaticSize.X
	l.TextWrapped = false
	l.LayoutOrder = order
	return l
end

local coinsLbl   = makeMetricLabel("🪙 0", Color3.fromRGB(255, 218, 108), 1)
makeDivider(topTelemetry, 2, 20)
local gemsLbl    = makeMetricLabel("💎 0", Color3.fromRGB(130, 212, 255), 3)
local beforeRebirthDivider = makeDivider(topTelemetry, 4, 20)
local rebirthLbl = makeMetricLabel("✨ x1.00", Color3.fromRGB(214, 178, 255), 5)
local afterRebirthDivider = makeDivider(topTelemetry, 6, 20)
local cratesLbl  = makeMetricLabel("📦 0/6", THEME.cream, 7)
local beforeSeedDivider = makeDivider(topTelemetry, 8, 20)
local seedChip   = makeMetricLabel("🌱 No Seed", Color3.fromRGB(168, 240, 184), 9)

local comboBadge = makeLabel(topTelemetry, "", UDim2.new(0, 0, 0, 26), UDim2.new(0, 0, 0, 0), Color3.fromRGB(255, 240, 215), 12, Enum.Font.GothamBold)
comboBadge.AutomaticSize = Enum.AutomaticSize.X
comboBadge.BackgroundColor3 = Color3.fromRGB(196, 98, 42)
comboBadge.BackgroundTransparency = 0.08
comboBadge.LayoutOrder = 10
comboBadge.Visible = false
Instance.new("UICorner", comboBadge).CornerRadius = UDim.new(0, 8)
local cbPad = Instance.new("UIPadding", comboBadge)
cbPad.PaddingLeft = UDim.new(0, 7); cbPad.PaddingRight = UDim.new(0, 7)

local weatherLbl = makeLabel(topTelemetry, "", UDim2.new(0, 0, 0, 26), UDim2.new(0, 0, 0, 0), THEME.cream, 12, Enum.Font.GothamBold)
weatherLbl.AutomaticSize = Enum.AutomaticSize.X
weatherLbl.BackgroundColor3 = Color3.fromRGB(48, 102, 146)
weatherLbl.BackgroundTransparency = 0.08
weatherLbl.LayoutOrder = 11
weatherLbl.Visible = false
Instance.new("UICorner", weatherLbl).CornerRadius = UDim.new(0, 8)
local wlPad = Instance.new("UIPadding", weatherLbl)
wlPad.PaddingLeft = UDim.new(0, 7); wlPad.PaddingRight = UDim.new(0, 7)

local partyBadge = makeLabel(topTelemetry, "", UDim2.new(0, 0, 0, 26), UDim2.new(0, 0, 0, 0), THEME.ink, 12, Enum.Font.GothamBold)
partyBadge.AutomaticSize = Enum.AutomaticSize.X
partyBadge.BackgroundColor3 = THEME.gold
partyBadge.BackgroundTransparency = 0.05
partyBadge.LayoutOrder = 12
partyBadge.Visible = false
Instance.new("UICorner", partyBadge).CornerRadius = UDim.new(0, 8)
local pbPad = Instance.new("UIPadding", partyBadge)
pbPad.PaddingLeft = UDim.new(0, 7); pbPad.PaddingRight = UDim.new(0, 7)

-- Keep the coin and gem balances visible on narrow screens; restore the full
-- capsule on wider devices without shrinking text below a readable size.
local compactTelemetryElements: { GuiObject } = {
	beforeRebirthDivider,
	rebirthLbl,
	afterRebirthDivider,
	beforeSeedDivider,
	seedChip,
}
local coinsScale = Instance.new("UIScale", coinsLbl)
coinsScale.Scale = 1
local displayedCoins = 0
local lastTargetCoins = 0

local guideBanner = makeFrame(
	gui,
	UDim2.new(0, 0, 0, 32),
	UDim2.new(0, 14, 0, 62),
	THEME.slate, 0.12, 10,
	THEME.gold, 1.2, 0.4
)
guideBanner.AutomaticSize = Enum.AutomaticSize.X
guideBanner.Visible = false
local gbPad = Instance.new("UIPadding", guideBanner)
gbPad.PaddingLeft = UDim.new(0, 12)
gbPad.PaddingRight = UDim.new(0, 12)
local guideLbl = makeLabel(
	guideBanner,
	"🌱 Cross the bridge & tap any glowing plot to plant!",
	UDim2.new(0, 0, 1, 0),
	UDim2.new(0, 0, 0, 0),
	THEME.cream, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left
)
guideLbl.AutomaticSize = Enum.AutomaticSize.X
guideLbl.TextWrapped = false

-- ── Top-Center Live Boss Arena HUD Bar ───────────────────────────────────────

local bossHudBar = makeFrame(
	gui,
	UDim2.new(0, 380, 0, 46),
	UDim2.new(0.5, 0, 0, 12),
	Color3.fromRGB(24, 16, 32), 0.08, 12,
	Color3.fromRGB(220, 82, 98), 1.5, 0.2
)
bossHudBar.AnchorPoint = Vector2.new(0.5, 0)
bossHudBar.Visible = false

local bossHpTrack = makeFrame(bossHudBar, UDim2.new(1, -100, 0, 28), UDim2.new(0, 8, 0.5, -14), Color3.fromRGB(40, 24, 48), 0, 8)
local bossHpFill = makeFrame(bossHpTrack, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(214, 58, 76), 0, 8)
local bossHpLbl = makeLabel(bossHpTrack, "🗿 Boss", UDim2.fromScale(1, 1), UDim2.new(), THEME.cream, 12, Enum.Font.GothamBold)
bossHpLbl.ZIndex = 2

local bossTelegraphBanner = makeFrame(
	gui,
	UDim2.new(0, 340, 0, 28),
	UDim2.new(0.5, 0, 0, 62),
	Color3.fromRGB(168, 28, 42), 0.08, 8,
	Color3.fromRGB(255, 206, 102), 1.3, 0.2
)
bossTelegraphBanner.AnchorPoint = Vector2.new(0.5, 0)
bossTelegraphBanner.Visible = false
local bossTelegraphLbl = makeLabel(bossTelegraphBanner, "", UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(255, 246, 224), 12, Enum.Font.GothamBold)

-- ── Combat Skill Dock ([F] Strike · [Q] Crescent · [R] Starfall · [C] Dash) ──
local skillCooldownEnds: { [string]: number } = {}
local skillBar = makeFrame(
	gui,
	UDim2.new(0, 424, 0, 46),
	UDim2.new(0.5, 0, 1, -74),
	Color3.fromRGB(20, 18, 30), 0.1, 12,
	Color3.fromRGB(224, 178, 86), 1.3, 0.3
)
skillBar.AnchorPoint = Vector2.new(0.5, 1)
skillBar.Visible = false

local skillBarLayout = Instance.new("UIListLayout", skillBar)
skillBarLayout.FillDirection = Enum.FillDirection.Horizontal
skillBarLayout.VerticalAlignment = Enum.VerticalAlignment.Center
skillBarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
skillBarLayout.SortOrder = Enum.SortOrder.LayoutOrder
skillBarLayout.Padding = UDim.new(0, 6)

local function fireLocalToolAnim(kind: string, style: string)
	local ev = player:FindFirstChild("LocalToolAnim")
	if ev and ev:IsA("BindableEvent") then
		ev:Fire(kind, style)
	end
end

local function triggerBossStrike()
	local now = os.clock()
	if (skillCooldownEnds.strike or 0) > now then return end
	skillCooldownEnds.strike = now + 0.35
	local r = ClientRemotes.Get("AttackBoss")
	if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer() end
	fireLocalToolAnim("CelestialBlade", "swing")
	ClientAudio.Play("combo")
end

local function triggerCombatSkill(skillKey: string)
	local cfg = GameConfig.CombatSkills and GameConfig.CombatSkills[skillKey]
	if not cfg then return end
	local now = os.clock()
	if (skillCooldownEnds[skillKey] or 0) > now then return end
	skillCooldownEnds[skillKey] = now + cfg.cooldown

	local r = ClientRemotes.Get("UseCombatSkill")
	if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(skillKey) end
	if skillKey == "dash" then
		fireLocalToolAnim("CelestialBlade", "dash")
		ClientAudio.Play("water")
	elseif skillKey == "starfall" then
		fireLocalToolAnim("CelestialBlade", "spin")
		ClientAudio.Play("harvest")
	else
		fireLocalToolAnim("CelestialBlade", "spin")
		ClientAudio.Play("combo")
	end
end

local skillButtons: { [string]: { btn: TextButton, baseText: string, cd: number } } = {}
local skillSpecs = {
	{ key = "strike", label = "⚔ Hit [F]", cd = 0.35, color = Color3.fromRGB(192, 52, 68), w = 88 },
	{ key = "slash", label = "🌀 Slash [Q]", cd = 4.5, color = Color3.fromRGB(48, 128, 188), w = 100 },
	{ key = "starfall", label = "🌠 Star [R]", cd = 10.0, color = Color3.fromRGB(168, 112, 34), w = 98 },
	{ key = "dash", label = "🛡 Dash [C]", cd = 6.0, color = Color3.fromRGB(46, 148, 132), w = 102 },
}
for i, sp in ipairs(skillSpecs) do
	local sb = makeButton(skillBar, sp.label, UDim2.new(0, sp.w, 0, 34), UDim2.new(), sp.color, THEME.white, 12, 8, THEME.gold)
	sb.LayoutOrder = i
	sb.MouseButton1Click:Connect(function()
		if sp.key == "strike" then
			triggerBossStrike()
		else
			triggerCombatSkill(sp.key)
		end
	end)
	skillButtons[sp.key] = { btn = sb, baseText = sp.label, cd = sp.cd }
end

task.spawn(function()
	while task.wait(0.1) do
		if skillBar.Visible then
			local now = os.clock()
			for key, info in pairs(skillButtons) do
				local rem = (skillCooldownEnds[key] or 0) - now
				if rem > 0.08 then
					info.btn.Text = string.format("%.1fs", rem)
					info.btn.BackgroundTransparency = 0.35
				else
					info.btn.Text = info.baseText
					info.btn.BackgroundTransparency = 0
				end
			end
		end
	end
end)

local bossStrikeQuickBtn = makeButton(bossHudBar, "⚔ Hit [F]", UDim2.new(0, 80, 0, 28), UDim2.new(1, -86, 0.5, -14), THEME.crimson, THEME.white, 12, 8)
bossStrikeQuickBtn.MouseButton1Click:Connect(triggerBossStrike)

-- ── Top-Right Action Capsule ─────────────────────────────────────────────────

local topActions = makeFrame(
	gui,
	UDim2.new(0, 0, 0, 44),
	UDim2.new(1, -14, 0, 12),
	THEME.slate, 0.08, 12,
	THEME.gold, 1.3, 0.45
)
topActions.AnchorPoint = Vector2.new(1, 0)
topActions.AutomaticSize = Enum.AutomaticSize.X

local actLayout = Instance.new("UIListLayout", topActions)
actLayout.FillDirection = Enum.FillDirection.Horizontal
actLayout.VerticalAlignment = Enum.VerticalAlignment.Center
actLayout.SortOrder = Enum.SortOrder.LayoutOrder
actLayout.Padding = UDim.new(0, 6)

local actPad = Instance.new("UIPadding", topActions)
actPad.PaddingLeft = UDim.new(0, 8)
actPad.PaddingRight = UDim.new(0, 8)

local storeTopBtn = makeButton(topActions, "💎 Store", UDim2.new(0, 82, 0, 32), UDim2.new(), Color3.fromRGB(196, 138, 32), THEME.white, 13, 8, THEME.gold)
storeTopBtn.LayoutOrder = 1
local giftsTopBtn = makeButton(topActions, "🎁 Gifts", UDim2.new(0, 82, 0, 32), UDim2.new(), THEME.emerald, THEME.white, 13, 8, THEME.gold)
giftsTopBtn.LayoutOrder = 2
local storyBtn = makeButton(topActions, "📖 Story", UDim2.new(0, 80, 0, 32), UDim2.new(), THEME.purple, THEME.white, 13, 8, THEME.gold)
storyBtn.LayoutOrder = 3
local hideHudBtn = makeButton(topActions, "👁 HUD", UDim2.new(0, 68, 0, 32), UDim2.new(), THEME.slateCard, THEME.cream, 13, 8, THEME.gold)
hideHudBtn.LayoutOrder = 4
local quickMuteBtn = makeButton(topActions, "🔊", UDim2.new(0, 34, 0, 32), UDim2.new(), THEME.slateCard, THEME.cream, 14, 8, THEME.gold)
quickMuteBtn.LayoutOrder = 5
local menuBtn = makeButton(topActions, "☰ Menu", UDim2.new(0, 78, 0, 32), UDim2.new(), THEME.emerald, THEME.white, 13, 8, THEME.gold)
menuBtn.LayoutOrder = 6

local restoreHudBtn = makeButton(gui, "👁 Show HUD [H]", UDim2.new(0, 134, 0, 34), UDim2.new(1, -14, 0, 12), THEME.slate, THEME.cream, 13, 10, THEME.gold)
restoreHudBtn.AnchorPoint = Vector2.new(1, 0)
restoreHudBtn.Visible = false

-- ── Centered Floating Bottom Conservatory Dock ───────────────────────────────

local botBar = makeFrame(
	gui,
	UDim2.new(0, 0, 0, 56),
	UDim2.new(0.5, 0, 1, -14),
	THEME.slate, 0.08, 16,
	THEME.gold, 1.4, 0.45
)
botBar.AnchorPoint = Vector2.new(0.5, 1)
botBar.AutomaticSize = Enum.AutomaticSize.X

local dockGrad = Instance.new("UIGradient", botBar)
dockGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(205, 215, 210)),
})
dockGrad.Rotation = 90

local dockLayout = Instance.new("UIListLayout", botBar)
dockLayout.FillDirection = Enum.FillDirection.Horizontal
dockLayout.VerticalAlignment = Enum.VerticalAlignment.Center
dockLayout.SortOrder = Enum.SortOrder.LayoutOrder
dockLayout.Padding = UDim.new(0, 6)

local dockPad = Instance.new("UIPadding", botBar)
dockPad.PaddingLeft = UDim.new(0, 8)
dockPad.PaddingRight = UDim.new(0, 8)

local dockGrid = Instance.new("UIGridLayout")
dockGrid.FillDirection = Enum.FillDirection.Horizontal
dockGrid.FillDirectionMaxCells = 4
dockGrid.SortOrder = Enum.SortOrder.LayoutOrder
dockGrid.CellSize = UDim2.fromOffset(76, 50)
dockGrid.CellPadding = UDim2.fromOffset(6, 6)

local function makeDockBtn(text: string, order: number, w: number?, accent: Color3?): TextButton
	local b = makeButton(
		botBar, text,
		UDim2.new(0, w or 86, 0, 42),
		UDim2.new(),
		accent or THEME.slateCard,
		THEME.cream, 13, 10, THEME.gold
	)
	b.LayoutOrder = order
	return b
end

local seedsBtn   = makeDockBtn("🌱 Seeds", 1, 84)
local upgradeBtn = makeDockBtn("⚒ Pro Gear", 2, 98)
local forgeBtn   = makeDockBtn("⛏ Mine/Forge", 3, 112, Color3.fromRGB(48, 72, 92))
local bossBtn    = makeDockBtn("⚔ Boss", 4, 82, Color3.fromRGB(98, 38, 48))
local petBtn     = makeDockBtn("🐉 Pets", 5, 82)
local worldBtn   = makeDockBtn("🌍 World", 6, 86, THEME.emerald)
local tradeBtn   = makeDockBtn("🤝 Trade", 7, 86)
local dockDivider = makeDivider(botBar, 8, 28)
local inviteBtn  = makeDockBtn("✉ Invite", 9, 80, Color3.fromRGB(40, 68, 54))

local dockModalMap: { [string]: TextButton } = {
	shop = seedsBtn,
	upgrades = upgradeBtn,
	forge = forgeBtn,
	boss = bossBtn,
	petshop = petBtn,
	worldstore = worldBtn,
	land = worldBtn,
	visit = worldBtn,
	home = worldBtn,
	trade = tradeBtn,
	team = worldBtn,
}

-- ── Side Dropdown Menu ───────────────────────────────────────────────────────

local sideMenu = makeFrame(
	gui,
	UDim2.new(0, 214, 0, 292),
	UDim2.new(1, -14, 0, 62),
	THEME.slate, 0.05, 14,
	THEME.gold, 1.4, 0.35
)
sideMenu.AnchorPoint = Vector2.new(1, 0)
sideMenu.Visible = false
sideMenu.ZIndex  = 20

local sideLayout = Instance.new("UIListLayout", sideMenu)
sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
sideLayout.Padding = UDim.new(0, 8)
local sidePad = Instance.new("UIPadding", sideMenu)
sidePad.PaddingTop = UDim.new(0, 10)
sidePad.PaddingBottom = UDim.new(0, 10)
sidePad.PaddingLeft = UDim.new(0, 10)
sidePad.PaddingRight = UDim.new(0, 10)

local teamMenuBtn  = makeButton(sideMenu, "👥 Team Guide",     UDim2.new(1, 0, 0, 38), UDim2.new(), THEME.slateCard, THEME.cream, 14, 9, THEME.gold)
local privatBtn    = makeButton(sideMenu, "🏝 Private Island", UDim2.new(1, 0, 0, 38), UDim2.new(), THEME.slateCard, THEME.cream, 14, 9, THEME.gold)
local muteBtn      = makeButton(sideMenu, "🔊 Sound: On",     UDim2.new(1, 0, 0, 38), UDim2.new(), THEME.slateCard, THEME.cream, 14, 9, THEME.gold)
local storyMenuBtn = makeButton(sideMenu, "📖 Sky Chronicle", UDim2.new(1, 0, 0, 38), UDim2.new(), THEME.slateCard, THEME.cream, 14, 9, THEME.gold)
local hideHudMenuBtn = makeButton(sideMenu, "👁 Hide HUD", UDim2.new(1, 0, 0, 38), UDim2.new(), THEME.slateCard, THEME.cream, 14, 9, THEME.gold)
local closeMenuBtn = makeButton(sideMenu, "✕ Close Menu",     UDim2.new(1, 0, 0, 38), UDim2.new(), THEME.crimson, THEME.white, 14, 9)
local compactInfoLbl = makeLabel(sideMenu, "", UDim2.new(1, -20, 0, 38), UDim2.new(0, 10, 0, 8), THEME.cream, 12, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
compactInfoLbl.TextWrapped = true
compactInfoLbl.TextTruncate = Enum.TextTruncate.AtEnd
local giftsMenuBtn = makeButton(sideMenu, "🎁 Daily Gifts", UDim2.new(1, 0, 0, 38), UDim2.new(), THEME.slateCard, THEME.cream, 14, 9, THEME.gold)
giftsMenuBtn.LayoutOrder = 6; giftsMenuBtn.ZIndex = 21
giftsMenuBtn.Visible = false
compactInfoLbl.LayoutOrder = 0; compactInfoLbl.ZIndex = 21
teamMenuBtn.LayoutOrder = 1; teamMenuBtn.ZIndex = 21
privatBtn.LayoutOrder = 2; privatBtn.ZIndex = 21
muteBtn.LayoutOrder   = 3; muteBtn.ZIndex   = 21
storyMenuBtn.LayoutOrder = 4; storyMenuBtn.ZIndex = 21
storyMenuBtn.Visible = false
hideHudMenuBtn.LayoutOrder = 5; hideHudMenuBtn.ZIndex = 21
hideHudMenuBtn.Visible = false
closeMenuBtn.LayoutOrder = 7; closeMenuBtn.ZIndex = 21

-- ── Modal Overlay ────────────────────────────────────────────────────────────

local overlay = makeFrame(gui, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), Color3.fromRGB(10, 16, 13), 0.42, 0)
overlay.Visible = false
overlay.ZIndex  = 9

local panel = makeFrame(
	overlay,
	UDim2.new(0.88, 0, 0.82, 0),
	UDim2.fromScale(0.5, 0.5),
	THEME.cream, 0, 18,
	THEME.gold, 1.6, 0.2
)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.ZIndex = 11

local panelScale = Instance.new("UIScale", panel)
panelScale.Scale = 1

local panelShadow = makeFrame(
	panel,
	UDim2.new(1, 14, 1, 18),
	UDim2.new(0.5, 0, 0.5, 6),
	Color3.fromRGB(8, 12, 10), 0.55, 22
)
panelShadow.AnchorPoint = Vector2.new(0.5, 0.5)
panelShadow.ZIndex = 10

local panelLimit = Instance.new("UISizeConstraint", panel)
panelLimit.MinSize = Vector2.new(500, 380)
panelLimit.MaxSize = Vector2.new(800, 580)

local modalHeader = makeFrame(panel, UDim2.new(1, 0, 0, 58), UDim2.new(0, 0, 0, 0), THEME.slate, 0, 18)
modalHeader.ZIndex = 12
local headerBottomFill = Instance.new("Frame", modalHeader)
headerBottomFill.Size = UDim2.new(1, 0, 0, 18)
headerBottomFill.Position = UDim2.new(0, 0, 1, -18)
headerBottomFill.BackgroundColor3 = THEME.slate
headerBottomFill.BorderSizePixel = 0
headerBottomFill.ZIndex = 12

local titleLbl = makeLabel(modalHeader, "", UDim2.new(0.56, 0, 1, 0), UDim2.new(0, 18, 0, 0), THEME.cream, 20, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
titleLbl.ZIndex = 13

local headerBalLbl = makeLabel(modalHeader, "🪙 0", UDim2.new(0, 170, 0, 32), UDim2.new(1, -58, 0.5, 0), Color3.fromRGB(255, 222, 118), 14, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
headerBalLbl.AnchorPoint = Vector2.new(1, 0.5)
headerBalLbl.ZIndex = 13

local closeBtn = makeButton(modalHeader, "✕", UDim2.fromOffset(36, 36), UDim2.new(1, -12, 0.5, 0), THEME.crimson, THEME.white, 16, 10)
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.ZIndex = 13

-- Persistent Sub-Tab Bar
local subTabBar = makeFrame(panel, UDim2.new(1, -24, 0, 42), UDim2.new(0, 12, 0, 66), THEME.sageTint, 0, 10, THEME.hairline, 1, 0)
subTabBar.Visible = false
subTabBar.ZIndex = 12
subTabBar.ClipsDescendants = true

local subTabScroll = Instance.new("ScrollingFrame")
subTabScroll.Size = UDim2.fromScale(1, 1)
subTabScroll.BackgroundTransparency = 1
subTabScroll.BorderSizePixel = 0
subTabScroll.CanvasSize = UDim2.new(0, 0, 1, 0)
subTabScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
subTabScroll.ScrollingDirection = Enum.ScrollingDirection.X
subTabScroll.ScrollBarThickness = 4
subTabScroll.ScrollBarImageColor3 = THEME.emerald
subTabScroll.VerticalScrollBarInset = Enum.ScrollBarInset.None
subTabScroll.ScrollingEnabled = true
subTabScroll.Active = true
subTabScroll.ZIndex = 12
subTabScroll.Parent = subTabBar

local subTabLayout = Instance.new("UIListLayout", subTabScroll)
subTabLayout.FillDirection = Enum.FillDirection.Horizontal
subTabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
subTabLayout.SortOrder = Enum.SortOrder.LayoutOrder
subTabLayout.Padding = UDim.new(0, 5)
local subTabPad = Instance.new("UIPadding", subTabScroll)
subTabPad.PaddingLeft = UDim.new(0, 6)
subTabPad.PaddingRight = UDim.new(0, 6)

local subTabBtns: { [string]: TextButton } = {}
subTabScroll.InputChanged:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		local maxScroll = math.max(0, subTabScroll.AbsoluteCanvasSize.X - subTabScroll.AbsoluteSize.X)
		subTabScroll.CanvasPosition = Vector2.new(math.clamp(subTabScroll.CanvasPosition.X - input.Position.Z * 42, 0, maxScroll), 0)
	end
end)

local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Size                 = UDim2.new(1, 0, 1, -64)
scrollFrame.Position             = UDim2.new(0, 0, 0, 64)
scrollFrame.BackgroundTransparency = 1
scrollFrame.ScrollBarThickness   = 6
scrollFrame.ScrollBarImageColor3 = THEME.mutedInk
scrollFrame.CanvasSize           = UDim2.new(0, 0, 0, 0)
scrollFrame.AutomaticCanvasSize  = Enum.AutomaticSize.Y
scrollFrame.BorderSizePixel      = 0
scrollFrame.Parent               = panel
scrollFrame.ZIndex               = 11

local listLayout = Instance.new("UIListLayout", scrollFrame)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding   = UDim.new(0, 8)

local scrollPad = Instance.new("UIPadding", scrollFrame)
scrollPad.PaddingLeft   = UDim.new(0, 14)
scrollPad.PaddingRight  = UDim.new(0, 14)
scrollPad.PaddingTop    = UDim.new(0, 8)
scrollPad.PaddingBottom = UDim.new(0, 14)

local function showSubTabs(activeKey: string?)
	if activeKey then
		subTabBar.Visible = true
		scrollFrame.Position = UDim2.new(0, 0, 0, 114)
		scrollFrame.Size     = UDim2.new(1, 0, 1, -114)
		for key, btn in pairs(subTabBtns) do
			local active = (key == activeKey)
			local tabBg = if active then THEME.emerald else THEME.white
			btn.BackgroundColor3 = tabBg
			btn:SetAttribute("BaseBg", tabBg)
			btn.TextColor3       = if active then THEME.white else THEME.ink
			if active then
				task.defer(function()
					local left = subTabScroll.CanvasPosition.X
					local right = left + subTabScroll.AbsoluteSize.X
					local tabLeft = btn.AbsolutePosition.X - subTabScroll.AbsolutePosition.X + left
					local tabRight = tabLeft + btn.AbsoluteSize.X
					local target = if tabLeft < left then tabLeft elseif tabRight > right then tabRight - subTabScroll.AbsoluteSize.X else left
					local maxScroll = math.max(0, subTabScroll.AbsoluteCanvasSize.X - subTabScroll.AbsoluteSize.X)
					subTabScroll.CanvasPosition = Vector2.new(math.clamp(target, 0, maxScroll), 0)
				end)
			end
		end
	else
		subTabBar.Visible = false
		scrollFrame.Position = UDim2.new(0, 0, 0, 64)
		scrollFrame.Size     = UDim2.new(1, 0, 1, -64)
	end
end

local function updateDockHighlight()
	local activeBtn = if currentModal then dockModalMap[currentModal] else nil
	for _, btn in ipairs({ seedsBtn, upgradeBtn, forgeBtn, bossBtn, petBtn, worldBtn, tradeBtn }) do
		local stroke = btn:FindFirstChildOfClass("UIStroke")
		if stroke then
			local isActive = (btn == activeBtn)
			stroke.Color = if isActive then THEME.gold else Color3.new(0, 0, 0)
			stroke.Transparency = if isActive then 0.05 else 0.72
			stroke.Thickness = if isActive then 2 else 1.2
		end
	end
end

local function openModal(title: string, kind: string, worldTab: string?)
	local wasClosed = not overlay.Visible
	titleLbl.Text   = title
	headerBalLbl.Text = "🪙 " .. formatNumber(playerData.coins)
	currentModal    = kind
	overlay.Visible = true
	if kind == "worldstore" or kind == "petshop" or kind == "land" or kind == "visit" or kind == "home" then
		showSubTabs(worldTab or currentWorldTab)
	else
		showSubTabs(nil)
	end
	updateDockHighlight()
	if wasClosed then
		panelScale.Scale = 0.92
		overlay.BackgroundTransparency = 1
		TweenService:Create(overlay, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.42 }):Play()
		TweenService:Create(panelScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end
local function closeModal()
	overlay.Visible = false
	currentModal    = nil
	updateDockHighlight()
end
closeBtn.MouseButton1Click:Connect(closeModal)

local function clearModal()
	for _, c in ipairs(scrollFrame:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

-- ── Toast ────────────────────────────────────────────────────────────────────

local toastLbl = makeLabel(gui, "", UDim2.new(0, 440, 0, 42), UDim2.new(0.5, 0, 0, 66), THEME.cream, 15, Enum.Font.GothamBold)
toastLbl.AnchorPoint = Vector2.new(0.5, 0)
toastLbl.BackgroundColor3 = THEME.slate
toastLbl.BackgroundTransparency = 0.08
Instance.new("UICorner", toastLbl).CornerRadius = UDim.new(0, 12)
local toastStroke = Instance.new("UIStroke", toastLbl)
toastStroke.Color = THEME.gold
toastStroke.Thickness = 1.5
toastStroke.Transparency = 0.3
toastStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
toastLbl.Visible = false
toastLbl.ZIndex  = 30

local storyClaimedCount = 0
local storyClaimAvailable = false
local giftClaimAvailable = false
local function computeResponsiveLabels()
	local storyText = if storyClaimAvailable then "📖 Claim!" else "📖 " .. tostring(storyClaimedCount) .. "/" .. tostring(#GameConfig.StoryChapters)
	local giftText = if giftClaimAvailable then "🎁 Claim!" else "🎁 Gifts"
	storyBtn.Text = if isCompact then (if storyClaimAvailable then "📖 •" else "📖 " .. tostring(storyClaimedCount)) else storyText
	giftsTopBtn.Text = if isCompact then (if giftClaimAvailable then "🎁 •" else "🎁") else giftText
	storyBtn.BackgroundColor3 = if storyClaimAvailable then THEME.emerald else THEME.purple
	storyBtn:SetAttribute("BaseBg", storyBtn.BackgroundColor3)
	giftsTopBtn.BackgroundColor3 = if giftClaimAvailable then THEME.emerald else THEME.slateCard
	giftsTopBtn:SetAttribute("BaseBg", giftsTopBtn.BackgroundColor3)
	quickMuteBtn.Text = if muted then "🔇" else "🔊"
	muteBtn.Text = if muted then "🔇 Sound: Off" else "🔊 Sound: On"
	menuBtn.Text = if isCompact and (storyClaimAvailable or giftClaimAvailable) then "☰•" elseif isCompact then "☰" else "☰ Menu"
	storyMenuBtn.Text = if storyClaimAvailable then "📖 Sky Chronicle •" else "📖 Sky Chronicle"
	giftsMenuBtn.Text = if giftClaimAvailable then "🎁 Daily Gifts • Claim ready" else "🎁 Daily Gifts"
	compactInfoLbl.Text = "📦 " .. tostring(cartCrates) .. "/" .. tostring(GameConfig.Delivery.cartCapacity) .. " crates   ✨ x" .. string.format("%.2f", 1 + playerData.rebirths * GameConfig.Economy.rebirthMultiplierPerLevel) .. "\n" .. (seedChip.Text or "🌱 Buy Seeds")
end

updateResponsiveLayout = function()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local viewport = camera.ViewportSize
	isCompact = viewport.X < COMPACT_WIDTH
	local compact = isCompact
	local narrow = viewport.X < NARROW_WIDTH

	for _, element in ipairs(compactTelemetryElements) do
		if compact and element.Parent == topTelemetry then
			element.Parent = nil
		elseif not compact and element.Parent == nil then
			element.Parent = topTelemetry
		end
	end

	-- Reduce the upper-right action cluster to clear, labeled-by-icon touch targets.
	storeTopBtn.Visible = true
	giftsTopBtn.Visible = true
	storyBtn.Visible = not compact
	hideHudBtn.Visible = not compact
	quickMuteBtn.Visible = not compact
	menuBtn.Visible = true
	if compact then
		local actionWidth = if narrow then 36 else 42
		local actionHeight = if narrow then 32 else 36
		for _, entry in ipairs({
			{ button = storeTopBtn, text = "💎" },
			{ button = giftsTopBtn, text = "🎁" },
			{ button = menuBtn, text = "☰" },
		}) do
			entry.button.Size = UDim2.fromOffset(actionWidth, actionHeight)
			entry.button.Text = entry.text
			entry.button.TextSize = 16
		end
		actLayout.Padding = UDim.new(0, if narrow then 4 else 5)
		actPad.PaddingLeft = UDim.new(0, if narrow then 6 else 8)
		actPad.PaddingRight = UDim.new(0, if narrow then 6 else 8)
	else
		storeTopBtn.Size = UDim2.fromOffset(82, 32); storeTopBtn.Text = "💎 Store"; storeTopBtn.TextSize = 13
		giftsTopBtn.Size = UDim2.fromOffset(82, 32); giftsTopBtn.Text = "🎁 Gifts"; giftsTopBtn.TextSize = 13
		storyBtn.Size = UDim2.fromOffset(80, 32); storyBtn.TextSize = 13
		hideHudBtn.Size = UDim2.fromOffset(68, 32); hideHudBtn.Text = "👁 HUD"; hideHudBtn.TextSize = 13
		quickMuteBtn.Size = UDim2.fromOffset(34, 32); quickMuteBtn.Text = "🔊"; quickMuteBtn.TextSize = 14
		menuBtn.Size = UDim2.fromOffset(78, 32); menuBtn.TextSize = 13
		actLayout.Padding = UDim.new(0, 6)
		actPad.PaddingLeft = UDim.new(0, 8)
		actPad.PaddingRight = UDim.new(0, 8)
	end

	storyMenuBtn.Visible = compact
	hideHudMenuBtn.Visible = compact
	sideMenu.Size = UDim2.fromOffset(214, if compact then 392 else 198)
	compactInfoLbl.Visible = compact
	giftsMenuBtn.Visible = compact

	-- A two-row dock keeps every primary action thumb-reachable on phones.
	local dockButtons = {
		{ button = seedsBtn, wideText = "🌱 Seeds", compactText = "Seed", wideWidth = 84 },
		{ button = upgradeBtn, wideText = "⚒ Pro Gear", compactText = "Gear", wideWidth = 98 },
		{ button = forgeBtn, wideText = "⛏ Mine/Forge", compactText = "Mine", wideWidth = 112 },
		{ button = bossBtn, wideText = "⚔ Boss", compactText = "Boss", wideWidth = 82 },
		{ button = petBtn, wideText = "🐉 Pets", compactText = "Pets", wideWidth = 82 },
		{ button = worldBtn, wideText = "🌍 World", compactText = "World", wideWidth = 86 },
		{ button = tradeBtn, wideText = "🤝 Trade", compactText = "Trade", wideWidth = 86 },
		{ button = inviteBtn, wideText = "✉ Invite", compactText = "Invite", wideWidth = 80 },
	}
	if compact then
		dockLayout.Parent = nil
		dockDivider.Parent = nil
		dockGrid.Parent = botBar
		botBar.AutomaticSize = Enum.AutomaticSize.None
		botBar.Size = UDim2.fromOffset(338, 106)
		for _, entry in ipairs(dockButtons) do
			entry.button.Size = UDim2.fromOffset(76, 50)
			entry.button.Text = entry.compactText
			entry.button.TextSize = 12
		end
	else
		dockGrid.Parent = nil
		dockLayout.Parent = botBar
		dockDivider.Parent = botBar
		botBar.AutomaticSize = Enum.AutomaticSize.X
		botBar.Size = UDim2.new(0, 0, 0, 56)
		for _, entry in ipairs(dockButtons) do
			entry.button.Size = UDim2.fromOffset(entry.wideWidth, 42)
			entry.button.Text = entry.wideText
			entry.button.TextSize = 13
		end
	end

	panelLimit.MinSize = if compact then Vector2.new(340, 300) elseif viewport.X < 900 then Vector2.new(420, 340) else Vector2.new(500, 380)
	panelLimit.MaxSize = Vector2.new(800, 580)
	headerBalLbl.Visible = not compact
	titleLbl.Size = if compact then UDim2.new(1, -64, 1, 0) else UDim2.new(0.56, 0, 1, 0)
	titleLbl.TextSize = if compact then 17 else 20
	bossHudBar.Size = if compact then UDim2.new(1, -28, 0, 44) else UDim2.new(0, 340, 0, 44)
	bossHudBar.Position = UDim2.new(0.5, 0, 0, if compact then 62 else 12)

	if compact then
		guideBanner.AutomaticSize = Enum.AutomaticSize.None
		guideBanner.Size = UDim2.new(1, -28, 0, 48)
		guideLbl.AutomaticSize = Enum.AutomaticSize.None
		guideLbl.Size = UDim2.new(1, -24, 1, 0)
		guideLbl.TextWrapped = true
		guideLbl.TextSize = 12
		toastLbl.Size = UDim2.new(1, -24, 0, 48)
		toastLbl.TextSize = 14
		toastLbl.Position = UDim2.new(0.5, 0, 0, 64)
	else
		guideBanner.AutomaticSize = Enum.AutomaticSize.X
		guideBanner.Size = UDim2.new(0, 0, 0, 32)
		guideLbl.AutomaticSize = Enum.AutomaticSize.X
		guideLbl.Size = UDim2.new(0, 0, 1, 0)
		guideLbl.TextWrapped = false
		guideLbl.TextSize = 13
		toastLbl.Size = UDim2.new(0, 440, 0, 42)
		toastLbl.TextSize = 15
		toastLbl.Position = UDim2.new(0.5, 0, 0, 66)
	end
	computeResponsiveLabels()
end

local viewportConnection: RBXScriptConnection? = nil
local function applyViewportLayout()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	updateUIScale(camera.ViewportSize)
	if updateResponsiveLayout then updateResponsiveLayout() end
end
local function bindViewportCamera()
	if viewportConnection then viewportConnection:Disconnect() end
	applyViewportLayout()
	local camera = Workspace.CurrentCamera
	if camera then viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyViewportLayout) end
end
bindViewportCamera()
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewportCamera)

local function showToast(msg: string, color: Color3)
	toastGeneration += 1
	local generation = toastGeneration
	toastLbl.Text = msg
	toastLbl.TextColor3 = color
	toastLbl.TextTransparency = 0
	toastLbl.BackgroundTransparency = 0.08
	toastStroke.Transparency = 0.3
	toastLbl.Visible = true
	if toastTween then toastTween:Cancel() end
	toastTween = TweenService:Create(toastLbl,
		TweenInfo.new(3.0, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ BackgroundTransparency = 1, TextTransparency = 1 })
	toastTween:Play()
	task.delay(3.1, function()
		if toastGeneration == generation then
			toastLbl.Visible = false
		end
	end)
end

local function notify(msg: string, kind: string)
	local col = THEME.cream
	if kind == "Success" then col = Color3.fromRGB(134, 242, 168)
	elseif kind == "Warning" then col = Color3.fromRGB(255, 198, 92)
	elseif kind == "Error"   then col = Color3.fromRGB(255, 120, 120)
	elseif kind == "Info"    then col = Color3.fromRGB(178, 224, 255) end
	showToast(msg, col)
end

-- ── Top HUD + Boss HUD Updates ───────────────────────────────────────────────

local function updateBossHud()
	if hudHidden or not bossState.active then
		bossHudBar.Visible = false
		bossTelegraphBanner.Visible = false
		skillBar.Visible = false
		return
	end
	bossHudBar.Visible = true
	skillBar.Visible = true
	local frac = math.clamp(bossState.hp / math.max(1, bossState.maxHp), 0, 1)
	bossHpFill.Size = UDim2.fromScale(frac, 1)
	local p2Tag = if bossState.phase2 then " [PHASE 2]" else ""
	bossHpLbl.Text = (bossState.icon or "⚔") .. " " .. (bossState.name or "Boss") .. p2Tag
		.. " · " .. formatNumber(bossState.hp) .. "/" .. formatNumber(bossState.maxHp)
	if bossState.telegraph ~= "" then
		bossTelegraphLbl.Text = bossState.telegraph
		bossTelegraphBanner.Visible = true
	else
		bossTelegraphBanner.Visible = false
	end
end

local function updateGuideBanner()
	if hudHidden or playerData.firstHarvestCompleted then
		guideBanner.Visible = false
		return
	end
	local hasReady, hasDry, hasGrowing = false, false, false
	local folder = Workspace:FindFirstChild("GardenPlots")
	if folder then
		for _, c in ipairs(folder:GetChildren()) do
			if c:IsA("BasePart") and c:GetAttribute("Crop") ~= nil then
				local gr = c:GetAttribute("Growth")
				if type(gr) == "number" and gr >= 1 then
					hasReady = true
				elseif c:GetAttribute("Watered") == true then
					hasGrowing = true
				else
					hasDry = true
				end
			end
		end
	end
	local anySeed = false
	for _, qty in pairs(playerData.seedInventory) do
		if qty > 0 then anySeed = true; break end
	end
	if cartCrates > 0 then
		guideLbl.Text = "🛒 Drive the Delivery Cart across the Rainbow Bridge to Cloud Market!"
	elseif hasReady then
		guideLbl.Text = "✨ Harvest your ripe crop, then load it into the Delivery Cart!"
	elseif hasDry then
		guideLbl.Text = "💧 Tap your planted sprout to water & boost growth!"
	elseif hasGrowing then
		guideLbl.Text = "⏳ Crop growing — explore West Quarry (⛏ Mine) or East Boss Citadel (⚔)!"
	elseif anySeed then
		guideLbl.Text = "🌱 Follow the golden trail & tap any plot to plant your seed!"
	else
		guideLbl.Text = "🌻 Open Seeds below to stock up & start growing!"
	end
	guideBanner.Visible = true
end

local function updateTopBar()
	local mult = 1 + playerData.rebirths * GameConfig.Economy.rebirthMultiplierPerLevel
	if playerData.coins ~= lastTargetCoins then
		if playerData.coins > lastTargetCoins and lastTargetCoins >= 0 then
			coinsScale.Scale = 1.18
			TweenService:Create(coinsScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		lastTargetCoins = playerData.coins
	end
	gemsLbl.Text    = "💎 " .. formatNumber(playerData.gems)
	rebirthLbl.Text = string.format("✨ x%.2f", mult)
	cratesLbl.Text  = "📦 " .. tostring(cartCrates) .. "/" .. tostring(GameConfig.Delivery.cartCapacity)
	cratesLbl.TextColor3 = if cartCrates > 0 then Color3.fromRGB(255, 222, 118) else THEME.cream
	headerBalLbl.Text = "🪙 " .. formatNumber(playerData.coins)
	updateGuideBanner()
	updateBossHud()

	local eqSeed = player:GetAttribute("SelectedSeed")
	local chosenSeed: string? = if type(eqSeed) == "string" and (playerData.seedInventory[eqSeed] or 0) > 0 then eqSeed else nil
	if not chosenSeed then
		for _, cropName in ipairs(GameConfig.CropList) do
			if (playerData.seedInventory[cropName] or 0) > 0 then
				chosenSeed = cropName
				player:SetAttribute("SelectedSeed", cropName)
				break
			end
		end
	end
	if chosenSeed then
		local count = playerData.seedInventory[chosenSeed] or 0
		seedChip.Text = "🌱 " .. chosenSeed .. " ×" .. tostring(count)
		seedChip.TextColor3 = Color3.fromRGB(168, 240, 184)
	else
		seedChip.Text = "🌱 Buy Seeds"
		seedChip.TextColor3 = Color3.fromRGB(255, 198, 120)
	end

	if comboMultiplier > 1 then
		comboBadge.Text = string.format("⚡ x%.2f", comboMultiplier)
		comboBadge.Visible = true
	else
		comboBadge.Visible = false
	end

	local wText = ""
	if weatherType == "SunnyBoost" then wText = "☀ Sunny x2"
	elseif weatherType == "SuperSun" then wText = "🔆 Super Sun x3"
	elseif weatherType == "RainbowRain" then wText = "🌈 Rainbow x3"
	elseif weatherType == "GalaxyRain" then wText = "🌌 Galaxy x3"
	elseif weatherType == "BubbleRain" then wText = "💧 Bubble Rain"
	elseif weatherType == "DoubleRain" then wText = "🌧 Double Rain"
	elseif weatherType == "Starfall" then wText = "✨ Starfall"
	elseif weatherType == "GoldenStarfall" then wText = "⭐ Golden Starfall"
	elseif weatherType == "CosmicStorm" then wText = "🌠 Cosmic Storm x4" end
	if wText ~= "" then
		weatherLbl.Text = wText
		weatherLbl.Visible = true
	else
		weatherLbl.Visible = false
	end

	-- Update Story button status indicator
	local claimedCount = 0
	local anyReady = false
	for _, ch in ipairs(GameConfig.StoryChapters) do
		local cKey = tostring(ch.id)
		if playerData.storyClaimed[cKey] then
			claimedCount += 1
		else
			local val = 0
			if ch.stat == "totalHarvests" then val = playerData.totalHarvests
			elseif ch.stat == "ownedWeathers" then
				for wk, owned in pairs(playerData.ownedWeathers) do
					if owned and wk ~= "DefaultSky" then val += 1 end
				end
			elseif ch.stat == "oresMined" then val = playerData.oresMined
			elseif ch.stat == "craftedItems" then val = playerData.craftedItems
			elseif ch.stat == "petsOwned" then
				for _, owned in pairs(playerData.pets) do
					if owned then val += 1 end
				end
			elseif ch.stat == "bossKills" then val = playerData.bossKills
			elseif ch.stat == "rebirths" then val = playerData.rebirths
			elseif ch.stat == "houseLevel" then val = playerData.houseLevel end
			if val >= ch.target then anyReady = true end
		end
	end
	storyClaimedCount = claimedCount
	storyClaimAvailable = anyReady

	-- Server 2x Party Boost Indicator
	if serverBoost.active and serverBoost.expiresAt > os.time() then
		local remMin = math.max(1, math.ceil((serverBoost.expiresAt - os.time()) / 60))
		partyBadge.Text = "🎉 2x PARTY (" .. tostring(remMin) .. "m)"
		partyBadge.Visible = true
	else
		serverBoost.active = false
		partyBadge.Visible = false
	end

	-- Daily & Playtime Gifts Ready Pulse
	local curDay = math.max(storeInfo.serverDay, math.floor(os.time() / 86400))
	local dailyReady = (playerData.lastDailyDay < curDay)
	local elapsedMin = (os.time() - storeInfo.sessionJoinedAt) / 60
	local playtimeReady = false
	for _, pr in ipairs(GameConfig.PlaytimeRewards) do
		if elapsedMin >= pr.minutes and not storeInfo.playtimeClaimed[tostring(pr.id)] then
			playtimeReady = true
			break
		end
	end
	giftClaimAvailable = dailyReady or playtimeReady
	computeResponsiveLabels()

end

-- ── Seed Shop ────────────────────────────────────────────────────────────────

local shopRowRefs: { [string]: { stock: TextLabel, btn: TextButton } } = {}
local shopCountLbl: TextLabel? = nil

local function refreshShop()
	for cropName, row in pairs(shopRowRefs) do
		local crop = GameConfig.Crops[cropName]
		if crop then
			local n = shopStock[cropName] or 0
			row.stock.Text = "Grow " .. tostring(crop.growTime) .. "s · Sells " .. formatNumber(crop.sellValue) .. "c · Stock: " .. tostring(n)
			row.btn.Text = if n <= 0 then "Sold Out" else ("Buy · " .. formatNumber(crop.seedCost) .. "c")
			local btnBg = if n <= 0 then THEME.disabledBg else THEME.emerald
			row.btn.BackgroundColor3 = btnBg
			row.btn:SetAttribute("BaseBg", btnBg)
		end
	end
end

local function buildShop()
	clearModal()
	shopRowRefs  = {}
	shopCountLbl = nil
	local selectedSeed = player:GetAttribute("SelectedSeed")
	local orderOffset = 0

	local cntLbl = makeLabel(scrollFrame, "⏱ Restock in --:--", UDim2.new(1, 0, 0, 26), UDim2.new(), THEME.mutedInk, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Right)
	cntLbl.LayoutOrder = 0
	shopCountLbl = cntLbl

	for _, cropName in ipairs(GameConfig.CropList) do
		local qty = playerData.seedInventory[cropName] or 0
		if qty > 0 then
			if type(selectedSeed) ~= "string" then
				selectedSeed = cropName
				player:SetAttribute("SelectedSeed", cropName)
			end
			orderOffset += 1
			local isEq = (selectedSeed == cropName)
			local bagRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 56), UDim2.new(),
				if isEq then THEME.mintActive else THEME.sageTint, 0, 12,
				if isEq then THEME.emerald else THEME.hairline, 1.3, 0)
			bagRow.LayoutOrder = orderOffset
			local crop = GameConfig.Crops[cropName]
			makeItemBadge(bagRow, "🌱", getCropRarity(cropName), if crop then crop.color else nil, "×" .. tostring(qty), UDim2.new(0, 8, 0.5, -26))
			makeLabel(bagRow, "Seed Bag · " .. cropName .. " (×" .. tostring(qty) .. ")",
				UDim2.new(1, -210, 1, 0), UDim2.new(0, 70, 0, 0), THEME.ink, 14, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
			local eqBtn = makeButton(bagRow, if isEq then "✓ Equipped" else "Equip",
				UDim2.new(0, 118, 0, 34), UDim2.new(1, -130, 0.5, -17),
				if isEq then THEME.emerald else THEME.sky, THEME.white, 13, 9)
			eqBtn.MouseButton1Click:Connect(function()
				player:SetAttribute("SelectedSeed", cropName)
				buildShop()
			end)
		end
	end

	for index, cropName in ipairs(GameConfig.CropList) do
		local crop = GameConfig.Crops[cropName]
		if not crop then continue end
		local rarity = getCropRarity(cropName)
		local rColor = RARITY_COLORS[rarity] or THEME.emerald
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 72), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
		row.LayoutOrder = orderOffset + index

		makeItemBadge(row, "🌿", rarity, crop.color, string.upper(string.sub(rarity, 1, 3)), UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, cropName, UDim2.new(0, 160, 0, 22), UDim2.new(0, 72, 0, 11), THEME.ink, 16, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeBadgeChip(row, rarity, rColor, THEME.white, UDim2.new(0, 78, 0, 20), UDim2.new(0, 225, 0, 12))
		local infoLbl = makeLabel(row, "Grow " .. tostring(crop.growTime) .. "s · Sells " .. formatNumber(crop.sellValue) .. "c",
			UDim2.new(1, -230, 0, 22), UDim2.new(0, 72, 0, 38), THEME.mutedInk, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		local buyB = makeButton(row, "Buy · " .. formatNumber(crop.seedCost) .. "c", UDim2.new(0, 136, 0, 42), UDim2.new(1, -148, 0.5, -21), THEME.emerald, THEME.white, 13, 10)
		shopRowRefs[cropName] = { stock = infoLbl, btn = buyB }
		buyB.MouseButton1Click:Connect(function()
			if (shopStock[cropName] or 0) <= 0 then return end
			local remote = ClientRemotes.Get("BuySeed")
			if remote and remote:IsA("RemoteEvent") then
				(remote :: RemoteEvent):FireServer(cropName)
			end
			player:SetAttribute("SelectedSeed", cropName)
			ClientAudio.Play("purchase")
		end)
	end
	refreshShop()
end

-- ── Pro Gear & Unlimited Sky Ascension ───────────────────────────────────────

local function getToolCurrentLevel(toolName: string): number
	if toolName == "wateringCan" then return playerData.toolLevel
	elseif toolName == "harvestBasket" then return playerData.basketLevel
	elseif toolName == "pickaxe" then return playerData.pickaxeLevel
	elseif toolName == "skyBlade" then return playerData.bladeLevel end
	return 1
end

local function getToolMeta(toolName: string, cur: number): (string, string, string)
	if toolName == "wateringCan" then
		local r = GameConfig.ToolEffects.waterAoeRadiusByTier[cur] or 0
		return "🚿", "Rare", if r > 0 then ("AoE Splash " .. tostring(math.floor(r)) .. " studs · +" .. tostring(50 + (cur - 1) * 8) .. "% growth") else "Single plot · +50% growth"
	elseif toolName == "harvestBasket" then
		local r = GameConfig.ToolEffects.basketAoeRadiusByTier[cur] or 4
		return "🧺", "Epic", "Harvest AoE " .. tostring(math.floor(r)) .. " studs · +" .. tostring((cur - 1) * 5) .. "% coin yield"
	elseif toolName == "pickaxe" then
		local dmg = GameConfig.GetPickaxeDamage(cur)
		return "⛏", "Legendary", "Mining Power: " .. formatNumber(dmg) .. " DMG · Unlocks Tier " .. tostring(cur) .. " Ore Veins"
	else
		local dmg = GameConfig.GetBladeDamage(cur)
		return "⚔", "Mythic", "Blade Attack: " .. formatNumber(dmg) .. " DMG per Slash against Sky Bosses"
	end
end

local function buildUpgrades()
	clearModal()
	local layoutOrder = 0

	local intro = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 50), UDim2.new(), THEME.sageTint, 0, 12, THEME.hairline, 1, 0)
	intro.LayoutOrder = 0
	makeLabel(intro, "25-Tier Omega MAX Gear & Unlimited Sky Ascension — every upgrade stacks multiplicatively!",
		UDim2.new(1, -24, 1, 0), UDim2.new(0, 12, 0, 0), THEME.ink, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	for _, toolName in ipairs({ "wateringCan", "harvestBasket", "pickaxe", "skyBlade" }) do
		local tool = GameConfig.Tools[toolName]
		if not tool then continue end
		layoutOrder += 1
		local cur = math.clamp(getToolCurrentLevel(toolName), 1, #tool.tiers)
		local tierCfg = tool.tiers[cur]
		local nextTier = tool.tiers[cur + 1]
		local icon, rarity, statDesc = getToolMeta(toolName, cur)
		local isMax = (nextTier == nil)

		local card = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 86), UDim2.new(),
			if isMax then THEME.mintActive else THEME.white, 0, 14,
			if isMax then THEME.gold else THEME.hairline, 1.5, 0)
		card.LayoutOrder = layoutOrder

		makeItemBadge(card, icon, rarity, nil, "Lv." .. tostring(cur) .. "/25", UDim2.new(0, 12, 0.5, -26))
		makeLabel(card, tool.name .. " · " .. tierCfg.name .. (if isMax then " [MAX]" else ""),
			UDim2.new(1, -240, 0, 24), UDim2.new(0, 74, 0, 12), THEME.ink, 16, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(card, statDesc,
			UDim2.new(1, -240, 0, 34), UDim2.new(0, 74, 0, 40), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

		if isMax then
			makeBadgeChip(card, "👑 OMEGA MAX", THEME.gold, THEME.ink, UDim2.new(0, 144, 0, 40), UDim2.new(1, -156, 0.5, -20))
		else
			local canAfford = playerData.coins >= nextTier.cost
			local upBtn = makeButton(card, "⬆ " .. nextTier.name .. "\n" .. formatNumber(nextTier.cost) .. "c",
				UDim2.new(0, 150, 0, 48), UDim2.new(1, -162, 0.5, -24),
				if canAfford then THEME.emerald else THEME.slateCard, THEME.white, 12, 10)
			upBtn.MouseButton1Click:Connect(function()
				local remote = ClientRemotes.Get("BuyTool")
				if remote and remote:IsA("RemoteEvent") then
					(remote :: RemoteEvent):FireServer(toolName)
				end
				ClientAudio.Play("purchase")
			end)
		end
	end

	-- Unlimited Sky Ascension
	layoutOrder += 1
	local rebirthCost = GameConfig.GetRebirthCost(playerData.rebirths)
	local canRebirth = playerData.coins >= rebirthCost
	local curMult = 1 + playerData.rebirths * GameConfig.Economy.rebirthMultiplierPerLevel
	local rebirthRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 92), UDim2.new(), THEME.slateCard, 0, 14, THEME.gold, 1.8, 0.15)
	rebirthRow.LayoutOrder = layoutOrder
	makeItemBadge(rebirthRow, "✨", "Mythic", THEME.gold, "A." .. tostring(playerData.rebirths), UDim2.new(0, 12, 0.5, -26))
	makeLabel(rebirthRow, "Unlimited Sky Ascension (Tier " .. tostring(playerData.rebirths) .. " → " .. tostring(playerData.rebirths + 1) .. ")",
		UDim2.new(1, -230, 0, 24), UDim2.new(0, 74, 0, 12), THEME.cream, 16, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	makeLabel(rebirthRow, string.format("Current Bonus: x%.2f All Coins & +%.0f%% Mining/Boss Power.\nKeep ALL Tools, Ores, Lands & Pets! Grants Gems.", curMult, playerData.rebirths * 20),
		UDim2.new(1, -230, 0, 38), UDim2.new(0, 74, 0, 40), Color3.fromRGB(208, 220, 212), 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
	local rBtn = makeButton(rebirthRow, "Ascend\n" .. formatNumber(rebirthCost) .. "c", UDim2.new(0, 140, 0, 48), UDim2.new(1, -154, 0.5, -24),
		if canRebirth then THEME.purple else THEME.disabledBg, THEME.white, 13, 10)
	rBtn.MouseButton1Click:Connect(function()
		local remote = ClientRemotes.Get("Rebirth")
		if remote and remote:IsA("RemoteEvent") then
			(remote :: RemoteEvent):FireServer()
		end
	end)
end

-- ── Mining & Blacksmith Forge Modal ──────────────────────────────────────────

local function buildForge()
	clearModal()
	local tabBar = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 46), UDim2.new(), THEME.sageTint, 0, 12, THEME.hairline, 1, 0)
	tabBar.LayoutOrder = 0
	local tbl = Instance.new("UIListLayout", tabBar)
	tbl.FillDirection = Enum.FillDirection.Horizontal
	tbl.VerticalAlignment = Enum.VerticalAlignment.Center
	tbl.Padding = UDim.new(0, 6)
	local tbp = Instance.new("UIPadding", tabBar)
	tbp.PaddingLeft = UDim.new(0, 6); tbp.PaddingRight = UDim.new(0, 6)

	for _, t in ipairs({
		{ k = "craft", l = "🔥 Blacksmith Recipes" },
		{ k = "ores", l = "💎 Ore Satchel & Sell" },
		{ k = "tp_quarry", l = "⛏ Warp to Quarry" },
	}) do
		local active = (currentForgeTab == t.k)
		local b = makeButton(tabBar, t.l, UDim2.new(0.33, -4, 0, 34), UDim2.new(),
			if active then THEME.emerald else THEME.white,
			if active then THEME.white else THEME.ink, 12, 8, THEME.hairline)
		b.MouseButton1Click:Connect(function()
			if t.k == "tp_quarry" then
				closeModal()
				local r = ClientRemotes.Get("TeleportZone")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer("quarry") end
			else
				currentForgeTab = t.k
				buildForge()
			end
		end)
	end

	if currentForgeTab == "ores" then
		local sellAllRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 58), UDim2.new(), THEME.slateCard, 0, 12, THEME.gold, 1.3, 0.25)
		sellAllRow.LayoutOrder = 1
		makeLabel(sellAllRow, "Ores Mined: " .. formatNumber(playerData.oresMined) .. " · Click Sell to cash in crystals & ores!",
			UDim2.new(1, -180, 1, 0), UDim2.new(0, 14, 0, 0), THEME.cream, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		local sellAllBtn = makeButton(sellAllRow, "💰 Sell All Ores", UDim2.new(0, 148, 0, 38), UDim2.new(1, -160, 0.5, -19), THEME.goldText, THEME.white, 13, 9)
		sellAllBtn.MouseButton1Click:Connect(function()
			local r = ClientRemotes.Get("SellOre")
			if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer("ALL", "all") end
		end)

		for idx, oreKey in ipairs(GameConfig.OreList) do
			local oreCfg = GameConfig.Ores[oreKey]
			if not oreCfg then continue end
			local qty = playerData.ores[oreKey] or 0
			local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 74), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
			row.LayoutOrder = idx + 1
			makeItemBadge(row, oreCfg.icon, oreCfg.rarity, oreCfg.color, "×" .. tostring(qty), UDim2.new(0, 10, 0.5, -26))
			makeLabel(row, oreCfg.name .. " (" .. oreCfg.rarity .. ")", UDim2.new(1, -240, 0, 22), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
			local reqNote = if oreCfg.hp == 0 then "Boss Arena Exclusive Drop" else ("Pickaxe Tier " .. tostring(oreCfg.minTier) .. "+ · Value: " .. formatNumber(oreCfg.coinValue) .. "c")
			makeLabel(row, reqNote, UDim2.new(1, -240, 0, 24), UDim2.new(0, 72, 0, 38), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

			local sellB = makeButton(row, if qty > 0 then ("Sell All · " .. formatNumber(oreCfg.coinValue * qty) .. "c") else "Empty",
				UDim2.new(0, 150, 0, 40), UDim2.new(1, -162, 0.5, -20),
				if qty > 0 then THEME.emerald else THEME.disabledBg, THEME.white, 12, 9)
			sellB.MouseButton1Click:Connect(function()
				if qty <= 0 then return end
				local r = ClientRemotes.Get("SellOre")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(oreKey, "all") end
				ClientAudio.Play("purchase")
			end)
		end
		return
	end

	-- Recipes Tab
	for idx, recipeKey in ipairs(GameConfig.CraftOrder) do
		local rec = GameConfig.CraftRecipes[recipeKey]
		if not rec then continue end
		local ownedRelic = (rec.kind == "relic") and (playerData.equippedRelics[recipeKey] == true)
		local canCraft = (not ownedRelic) and (playerData.coins >= rec.costCoins)
		local matText = "Cost: " .. formatNumber(rec.costCoins) .. "c"
		for oreKey, reqQty in pairs(rec.ingredients) do
			local oreCfg = GameConfig.Ores[oreKey]
			local have = playerData.ores[oreKey] or 0
			if have < reqQty then canCraft = false end
			local ico = if oreCfg then oreCfg.icon else oreKey
			matText ..= "  " .. ico .. " " .. tostring(have) .. "/" .. tostring(reqQty)
		end

		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 88), UDim2.new(),
			if ownedRelic then THEME.mintActive else THEME.white, 0, 12,
			if ownedRelic then THEME.emerald else THEME.hairline, 1.3, 0)
		row.LayoutOrder = idx + 1
		makeItemBadge(row, rec.icon, rec.rarity, nil, if rec.kind == "relic" then "RELIC" else "USE", UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, rec.name, UDim2.new(1, -240, 0, 22), UDim2.new(0, 72, 0, 8), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, rec.description, UDim2.new(1, -240, 0, 26), UDim2.new(0, 72, 0, 30), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		makeLabel(row, matText, UDim2.new(1, -240, 0, 20), UDim2.new(0, 72, 0, 58), if canCraft then THEME.emerald else THEME.amber, 12, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

		if ownedRelic then
			makeBadgeChip(row, "✓ Equipped", THEME.emerald, THEME.white, UDim2.new(0, 134, 0, 38), UDim2.new(1, -148, 0.5, -19))
		else
			local craftB = makeButton(row, "🔥 Craft", UDim2.new(0, 134, 0, 42), UDim2.new(1, -148, 0.5, -21),
				if canCraft then THEME.amber else THEME.disabledBg, THEME.white, 13, 10)
			craftB.MouseButton1Click:Connect(function()
				local r = ClientRemotes.Get("CraftItem")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(recipeKey) end
				ClientAudio.Play("combo")
			end)
		end
	end
end

-- ── Boss Citadel Arena Modal ─────────────────────────────────────────────────

local function buildBossModal()
	clearModal()
	local headerCard = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 84), UDim2.new(), THEME.slateCard, 0, 14, THEME.gold, 1.5, 0.2)
	headerCard.LayoutOrder = 0
	local statusTitle = if bossState.active
		then ((bossState.icon or "⚔") .. " Active Boss: " .. tostring(bossState.name) .. " (" .. formatNumber(bossState.hp) .. "/" .. formatNumber(bossState.maxHp) .. " HP)")
		else ("⏳ Arena Clear — Next Auto-Boss in " .. tostring(bossState.respawnIn) .. "s (or Summon Now!)")
	makeLabel(headerCard, statusTitle, UDim2.new(1, -200, 0, 26), UDim2.new(0, 14, 0, 12), THEME.cream, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	makeLabel(headerCard, "Bosses Slain: " .. formatNumber(playerData.bossKills) .. " · Click Boss in Arena or press [F]!",
		UDim2.new(1, -200, 0, 24), UDim2.new(0, 14, 0, 44), Color3.fromRGB(205, 220, 212), 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	local warpBtn = makeButton(headerCard, if bossState.active then "⚔ Warp & Fight" else "⛩ Warp Arena",
		UDim2.new(0, 160, 0, 44), UDim2.new(1, -174, 0.5, -22), THEME.crimson, THEME.white, 13, 10)
	warpBtn.MouseButton1Click:Connect(function()
		closeModal()
		local r = ClientRemotes.Get("TeleportZone")
		if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer("boss") end
	end)

	for idx, bossId in ipairs(GameConfig.BossOrder) do
		local bCfg = GameConfig.Bosses[bossId]
		if not bCfg then continue end
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 82), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
		row.LayoutOrder = idx
		make3DPreviewBadge(row, "boss", bCfg.rarity, bCfg.bodyColor, bCfg.coreColor, "BOSS", UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, bCfg.name .. " (" .. bCfg.rarity .. ")", UDim2.new(1, -235, 0, 24), UDim2.new(0, 72, 0, 10), THEME.ink, 16, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, "HP: " .. formatNumber(bCfg.maxHp) .. " · Reward: +" .. formatNumber(bCfg.coinReward) .. "c +" .. tostring(bCfg.gemReward) .. "💎 + Guardian Cores",
			UDim2.new(1, -235, 0, 32), UDim2.new(0, 72, 0, 38), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

		local summonB = makeButton(row, if bossState.active then "In Battle" else "🔥 Summon",
			UDim2.new(0, 140, 0, 42), UDim2.new(1, -152, 0.5, -21),
			if bossState.active then THEME.disabledBg else THEME.purple, THEME.white, 13, 10)
		summonB.MouseButton1Click:Connect(function()
			if bossState.active then return end
			local r = ClientRemotes.Get("SpawnBoss")
			if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(bossId) end
		end)
	end
end

-- ── Team Tips ────────────────────────────────────────────────────────────────

local function buildTeam()
	clearModal()
	local comboRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 72), UDim2.new(), THEME.slateCard, 0, 14, THEME.gold, 1.4, 0.25)
	comboRow.LayoutOrder = 0
	makeLabel(comboRow, string.format("⚡ Active Team Multiplier: x%.2f", comboMultiplier),
		UDim2.new(1, -28, 0, 28), UDim2.new(0, 14, 0, 10), THEME.gold, 17, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	makeLabel(comboRow, "Coordinate watering, harvesting, and boss raids with teammates!",
		UDim2.new(1, -28, 0, 26), UDim2.new(0, 14, 0, 38), THEME.cream, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	local tips = {
		{ title = "⛏ Mining Quarry & Forging", body = "Cross the West Bridge to mine 6 Crystal Ore tiers and forge permanent Stat Relics." },
		{ title = "⚔ East Boss Citadel & Pet DPS", body = "Cross the East Bridge to fight 3 Escalating Sky Bosses. Your flying Pet shoots energy bolts automatically!" },
		{ title = "🏡 Sky Villas & World Visits", body = "Visit online friends' Sky Villas or Featured Worlds (STARFARM, CRYSTAL, DRAGONS) via the White World Door!" },
		{ title = "🌦 Permanent Weather Machines", body = "Buy Growtopia-style Weather Machines in World → Weather to permanently transform the Sky World atmosphere." },
	}
	for i, tip in ipairs(tips) do
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 68), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
		row.LayoutOrder = i
		makeLabel(row, tip.title, UDim2.new(1, -28, 0, 22), UDim2.new(0, 14, 0, 10), THEME.emerald, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, tip.body, UDim2.new(1, -28, 0, 28), UDim2.new(0, 14, 0, 32), THEME.mutedInk, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
	end
end

-- ── 7-Chapter Sky Chronicle Storyline Modal ──────────────────────────────────

local function getChapterProgress(statName: string): number
	if statName == "totalHarvests" then return playerData.totalHarvests
	elseif statName == "ownedWeathers" then
		local count = 0
		for wk, owned in pairs(playerData.ownedWeathers) do
			if owned and wk ~= "DefaultSky" then count += 1 end
		end
		return count
	elseif statName == "oresMined" then return playerData.oresMined
	elseif statName == "craftedItems" then return playerData.craftedItems
	elseif statName == "petsOwned" then
		local count = 0
		for _, owned in pairs(playerData.pets) do
			if owned then count += 1 end
		end
		return count
	elseif statName == "bossKills" then return playerData.bossKills
	elseif statName == "rebirths" then return playerData.rebirths
	elseif statName == "houseLevel" then return playerData.houseLevel end
	return 0
end

local function buildStory()
	clearModal()
	local totalDone = 0
	for _, ch in ipairs(GameConfig.StoryChapters) do
		if playerData.storyClaimed[tostring(ch.id)] then
			totalDone += 1
		end
	end

	local totalChapters = #GameConfig.StoryChapters
	local hero = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 74), UDim2.new(), THEME.slateCard, 0, 14, THEME.gold, 1.5, 0.2)
	hero.LayoutOrder = 0
	makeLabel(hero, "📖 Sky Chronicle Campaign · " .. tostring(totalDone) .. "/" .. tostring(totalChapters) .. " Completed",
		UDim2.new(1, -28, 0, 26), UDim2.new(0, 14, 0, 10), THEME.gold, 16, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	makeLabel(hero, "Follow the " .. tostring(totalChapters) .. " Sky World chapters from your first Crop, Weather & House Villa to Bosses & Ascending!",
		UDim2.new(1, -28, 0, 26), UDim2.new(0, 14, 0, 38), THEME.cream, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	for idx, ch in ipairs(GameConfig.StoryChapters) do
		local claimed = playerData.storyClaimed[tostring(ch.id)] == true
		local prog = math.min(ch.target, getChapterProgress(ch.stat))
		local ready = (not claimed) and (prog >= ch.target)

		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 88), UDim2.new(),
			if claimed then THEME.mintActive else THEME.white, 0, 12,
			if ready then THEME.emerald else THEME.hairline, if ready then 1.8 else 1.2, 0)
		row.LayoutOrder = idx

		makeItemBadge(row, ch.icon, ch.rarity, nil, tostring(ch.id) .. "/" .. tostring(totalChapters), UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, ch.title, UDim2.new(1, -245, 0, 22), UDim2.new(0, 72, 0, 9), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, ch.objective, UDim2.new(1, -245, 0, 28), UDim2.new(0, 72, 0, 31), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		makeLabel(row, "Progress: " .. formatNumber(prog) .. "/" .. formatNumber(ch.target)
			.. "  ·  Reward: +" .. formatNumber(ch.rewardCoins) .. "c  +" .. tostring(ch.rewardGems) .. "💎",
			UDim2.new(1, -245, 0, 20), UDim2.new(0, 72, 0, 61),
			if ready then THEME.emerald else THEME.goldText, 12, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

		if claimed then
			makeBadgeChip(row, "✓ Claimed", THEME.emerald, THEME.white, UDim2.new(0, 140, 0, 40), UDim2.new(1, -152, 0.5, -20))
		else
			local claimBtn = makeButton(row, if ready then "✨ Claim Reward" else (formatNumber(prog) .. " / " .. formatNumber(ch.target)),
				UDim2.new(0, 140, 0, 44), UDim2.new(1, -152, 0.5, -22),
				if ready then THEME.emerald else THEME.disabledBg, THEME.white, 12, 10)
			claimBtn.MouseButton1Click:Connect(function()
				if not ready then return end
				local r = ClientRemotes.Get("ClaimStoryReward")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(ch.id) end
				ClientAudio.Play("combo")
			end)
		end
	end
end

-- ── VIP & Robux Store + Gem Shop + Creator Codes ─────────────────────────────

local function refreshStoreInfo()
	local f = ClientRemotes.Get("GetStoreInfo")
	if f and f:IsA("RemoteFunction") then
		local ok, res = pcall(function() return (f :: RemoteFunction):InvokeServer() end)
		if ok and type(res) == "table" then
			if type(res.passes) == "table" then storeInfo.passes = res.passes end
			if type(res.products) == "table" then storeInfo.products = res.products end
			if type(res.sessionJoinedAt) == "number" then storeInfo.sessionJoinedAt = res.sessionJoinedAt end
			if type(res.playtimeClaimed) == "table" then storeInfo.playtimeClaimed = res.playtimeClaimed end
			if type(res.serverDay) == "number" then storeInfo.serverDay = res.serverDay end
			if type(res.inGroup) == "boolean" then storeInfo.inGroup = res.inGroup end
			if type(res.groupConfigured) == "boolean" then storeInfo.groupConfigured = res.groupConfigured end
		end
	end
end

local function buildRobuxStore(tab: string?)
	clearModal()
	currentStoreTab = tab or currentStoreTab or "passes"

	local tabBar = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 46), UDim2.new(), THEME.sageTint, 0, 12, THEME.hairline, 1, 0)
	tabBar.LayoutOrder = 0
	local tbl = Instance.new("UIListLayout", tabBar)
	tbl.FillDirection = Enum.FillDirection.Horizontal
	tbl.VerticalAlignment = Enum.VerticalAlignment.Center
	tbl.Padding = UDim.new(0, 6)
	local tbp = Instance.new("UIPadding", tabBar)
	tbp.PaddingLeft = UDim.new(0, 6); tbp.PaddingRight = UDim.new(0, 6)

	for _, t in ipairs({
		{ k = "passes", l = "👑 VIP Passes" },
		{ k = "boosts", l = "⚡ Boosts & Packs" },
		{ k = "gems", l = "💎 Gem Shop & Codes" },
	}) do
		local active = (currentStoreTab == t.k)
		local b = makeButton(tabBar, t.l, UDim2.new(0.33, -4, 0, 34), UDim2.new(),
			if active then THEME.emerald else THEME.white,
			if active then THEME.white else THEME.ink, 12, 8, THEME.hairline)
		b.MouseButton1Click:Connect(function()
			buildRobuxStore(t.k)
		end)
	end

	local order = 1
	if currentStoreTab == "passes" then
		local hero = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 60), UDim2.new(), THEME.slateCard, 0, 12, THEME.gold, 1.4, 0.2)
		hero.LayoutOrder = order
		makeLabel(hero, "👑 Permanent VIP GamePasses — buy once & keep forever across all Worlds!",
			UDim2.new(1, -24, 0, 24), UDim2.new(0, 12, 0, 8), THEME.gold, 14, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(hero, "Auto-Water, 2x Mega Harvest, Magnet Auto-Collect, Golden VIP Cart & Celestial Crown.",
			UDim2.new(1, -24, 0, 22), UDim2.new(0, 12, 0, 32), THEME.cream, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

		for _, passKey in ipairs(GameConfig.Monetization.passOrder) do
			local cfg = GameConfig.Monetization.passes[passKey]
			if not cfg then continue end
			order += 1
			local info = storeInfo.passes[passKey]
			local owned = playerData.passFlags[passKey] == true
			local recTxt = if cfg.recommendedRobux then ("Set ID · " .. tostring(cfg.recommendedRobux) .. " R$") else "Set ID in Config"
			local priceTxt = if info and type(info.priceInRobux) == "number"
				then ("R$ " .. formatNumber(info.priceInRobux))
				elseif cfg.productId > 0 then "Buy Pass"
				else recTxt

			local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 82), UDim2.new(),
				if owned then THEME.mintActive else THEME.white, 0, 12,
				if owned then THEME.emerald elseif cfg.badge then THEME.gold else THEME.hairline,
				if cfg.badge then 1.6 else 1.2, 0)
			row.LayoutOrder = order
			makeItemBadge(row, cfg.icon or "👑", cfg.rarity or "Epic", nil, if owned then "OWN" else (cfg.badge or "VIP"), UDim2.new(0, 10, 0.5, -26))
			makeLabel(row, cfg.name, UDim2.new(1, -245, 0, 22), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
			makeLabel(row, cfg.description, UDim2.new(1, -245, 0, 34), UDim2.new(0, 72, 0, 36), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

			if owned then
				makeBadgeChip(row, "✓ Owned", THEME.emerald, THEME.white, UDim2.new(0, 140, 0, 40), UDim2.new(1, -152, 0.5, -20))
			else
				local buyP = makeButton(row, priceTxt, UDim2.new(0, 140, 0, 42), UDim2.new(1, -152, 0.5, -21),
					if cfg.productId > 0 then THEME.goldText else THEME.slateCard, THEME.white, 12, 10)
				buyP.MouseButton1Click:Connect(function()
					local r = ClientRemotes.Get("BuyGamePass")
					if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(passKey) end
				end)
			end
		end
	elseif currentStoreTab == "boosts" then
		local hero = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 60), UDim2.new(), THEME.slateCard, 0, 12, THEME.gold, 1.4, 0.2)
		hero.LayoutOrder = order
		makeLabel(hero, "⚡ Starter Pack, Server 2x Party Boosts & Gem Vaults",
			UDim2.new(1, -24, 0, 24), UDim2.new(0, 12, 0, 8), THEME.gold, 14, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(hero, "Treat the whole server to 2x Coins or Rain/Starfall Storms with your name announced!",
			UDim2.new(1, -24, 0, 22), UDim2.new(0, 12, 0, 32), THEME.cream, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

		for _, prodKey in ipairs(GameConfig.Monetization.productOrder) do
			local cfg = GameConfig.Monetization.products[prodKey]
			if not cfg then continue end
			order += 1
			local info = storeInfo.products[prodKey]
			local recTxt = if cfg.recommendedRobux then ("Set ID · " .. tostring(cfg.recommendedRobux) .. " R$") else "Set ID in Config"
			local priceTxt = if info and type(info.priceInRobux) == "number"
				then ("R$ " .. formatNumber(info.priceInRobux))
				elseif cfg.productId > 0 then "Purchase"
				else recTxt

			local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 82), UDim2.new(), THEME.white, 0, 12,
				if cfg.badge then THEME.gold else THEME.hairline, if cfg.badge then 1.6 else 1.2, 0)
			row.LayoutOrder = order
			makeItemBadge(row, cfg.icon or "⚡", cfg.rarity or "Rare", nil, cfg.badge or "PACK", UDim2.new(0, 10, 0.5, -26))
			makeLabel(row, cfg.name, UDim2.new(1, -245, 0, 22), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
			makeLabel(row, cfg.description, UDim2.new(1, -245, 0, 34), UDim2.new(0, 72, 0, 36), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
			local buyProd = makeButton(row, priceTxt, UDim2.new(0, 140, 0, 42), UDim2.new(1, -152, 0.5, -21),
				if cfg.productId > 0 then THEME.purple else THEME.slateCard, THEME.white, 12, 10)
			buyProd.MouseButton1Click:Connect(function()
				local r = ClientRemotes.Get("BuyDevProduct")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(prodKey) end
			end)
		end
	else
		-- Official Roblox Group Perks + Gem Shop + Creator Code Redeemer
		order += 1
		local grpRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 68), UDim2.new(),
			if storeInfo.inGroup then THEME.mintActive else THEME.slateCard, 0, 12, THEME.gold, 1.4, 0.15)
		grpRow.LayoutOrder = order
		local grpName = if GameConfig.Group and GameConfig.Group.name then GameConfig.Group.name else "Official Group"
		makeLabel(grpRow, "👑 " .. grpName .. " · +15% Coins Forever + 500c & 15💎 Welcome Gift!",
			UDim2.new(1, -170, 0, 22), UDim2.new(0, 12, 0, 10),
			if storeInfo.inGroup then THEME.emerald else THEME.gold, 13, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(grpRow, if GameConfig.Group then GameConfig.Group.updateCodeHint else "Join Group for Codes!",
			UDim2.new(1, -170, 0, 26), UDim2.new(0, 12, 0, 34),
			if storeInfo.inGroup then THEME.ink else THEME.cream, 11, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		makeBadgeChip(grpRow,
			if storeInfo.inGroup then "✓ +15% Active" elseif storeInfo.groupConfigured then "Join Group!" else "Set GroupId",
			if storeInfo.inGroup then THEME.emerald else THEME.goldText, THEME.white,
			UDim2.new(0, 132, 0, 34), UDim2.new(1, -144, 0.5, -17))

		order += 1
		local codeRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 78), UDim2.new(), THEME.slateCard, 0, 12, THEME.gold, 1.4, 0.2)
		codeRow.LayoutOrder = order
		makeLabel(codeRow, "🎟 Redeem Creator Promo Code (Try: SKYLAUNCH, GROWTOPIA, DRAGONS, PRO2026):",
			UDim2.new(1, -24, 0, 20), UDim2.new(0, 12, 0, 8), THEME.gold, 12, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		local codeBox = Instance.new("TextBox")
		codeBox.Size = UDim2.new(1, -172, 0, 36)
		codeBox.Position = UDim2.new(0, 12, 0, 34)
		codeBox.BackgroundColor3 = THEME.white
		codeBox.TextColor3 = THEME.ink
		codeBox.PlaceholderText = "Enter code here..."
		codeBox.Text = ""
		codeBox.Font = Enum.Font.GothamBold
		codeBox.TextSize = 13
		codeBox.ClearTextOnFocus = false
		codeBox.Parent = codeRow
		Instance.new("UICorner", codeBox).CornerRadius = UDim.new(0, 8)
		local redBtn = makeButton(codeRow, "Redeem Code", UDim2.new(0, 140, 0, 36), UDim2.new(1, -152, 0, 34), THEME.emerald, THEME.white, 13, 8)
		redBtn.MouseButton1Click:Connect(function()
			local r = ClientRemotes.Get("RedeemCode")
			if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(codeBox.Text) end
		end)

		for _, gKey in ipairs(GameConfig.GemOrder) do
			local gItem = GameConfig.GemShop[gKey]
			if not gItem then continue end
			order += 1
			local canGem = playerData.gems >= gItem.costGems
			local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 78), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
			row.LayoutOrder = order
			makeItemBadge(row, gItem.icon, gItem.rarity, nil, tostring(gItem.costGems) .. "💎", UDim2.new(0, 10, 0.5, -26))
			makeLabel(row, gItem.name, UDim2.new(1, -245, 0, 22), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
			makeLabel(row, gItem.description, UDim2.new(1, -245, 0, 34), UDim2.new(0, 72, 0, 36), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
			local gBtn = makeButton(row, "Buy · " .. tostring(gItem.costGems) .. " 💎",
				UDim2.new(0, 138, 0, 42), UDim2.new(1, -150, 0.5, -21),
				if canGem then THEME.sky else THEME.slateCard, THEME.white, 13, 10)
			gBtn.MouseButton1Click:Connect(function()
				local r = ClientRemotes.Get("BuyGemItem")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(gKey) end
				ClientAudio.Play("purchase")
			end)
		end
	end
end

-- ── 7-Day Daily Streak & Playtime Gifts Modal ────────────────────────────────

local function buildRewardsModal()
	clearModal()
	local curDay = math.max(storeInfo.serverDay, math.floor(os.time() / 86400))
	local canDaily = (playerData.lastDailyDay < curDay)
	local nextStreak = if playerData.lastDailyDay == curDay - 1
		then ((playerData.dailyStreak % #GameConfig.DailyRewards) + 1)
		elseif canDaily then 1
		else playerData.dailyStreak

	local dailyHero = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 74), UDim2.new(), THEME.slateCard, 0, 14, THEME.gold, 1.5, 0.2)
	dailyHero.LayoutOrder = 0
	makeLabel(dailyHero, "🎁 7-Day Daily Login Streak · Current Streak: Day " .. tostring(playerData.dailyStreak) .. "/7",
		UDim2.new(1, -185, 0, 24), UDim2.new(0, 14, 0, 10), THEME.gold, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	makeLabel(dailyHero, if playerData.passFlags.VIPSkyCrown then "👑 VIP Crown Active: Daily Login Rewards are 2x!" else "Log in every day for Gems & massive Day 7 Coins (VIP Crown doubles rewards!).",
		UDim2.new(1, -185, 0, 28), UDim2.new(0, 14, 0, 38), THEME.cream, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
	local claimDailyB = makeButton(dailyHero, if canDaily then ("✨ Claim Day " .. tostring(nextStreak)) else "✓ Claimed Today",
		UDim2.new(0, 154, 0, 44), UDim2.new(1, -166, 0.5, -22),
		if canDaily then THEME.emerald else THEME.disabledBg, THEME.white, 13, 10)
	claimDailyB.MouseButton1Click:Connect(function()
		if not canDaily then return end
		local r = ClientRemotes.Get("ClaimDailyReward")
		if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer() end
		ClientAudio.Play("combo")
	end)

	local order = 1
	for _, dr in ipairs(GameConfig.DailyRewards) do
		order += 1
		local isDone = (not canDaily and dr.day <= playerData.dailyStreak) or (canDaily and dr.day < nextStreak)
		local isToday = (canDaily and dr.day == nextStreak)
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 68), UDim2.new(),
			if isToday then THEME.mintActive else THEME.white, 0, 12,
			if isToday then THEME.emerald else THEME.hairline, if isToday then 1.6 else 1.2, 0)
		row.LayoutOrder = order
		makeItemBadge(row, dr.icon, dr.rarity, nil, "DAY " .. tostring(dr.day), UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, "Day " .. tostring(dr.day) .. " · " .. dr.label, UDim2.new(1, -220, 0, 22), UDim2.new(0, 72, 0, 10), THEME.ink, 14, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, "+" .. formatNumber(dr.coins) .. " Coins  &  +" .. tostring(dr.gems) .. " 💎",
			UDim2.new(1, -220, 0, 22), UDim2.new(0, 72, 0, 36), THEME.goldText, 12, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		local statusTxt = if isDone then "✓ Done" elseif isToday then "READY!" else "Locked"
		makeBadgeChip(row, statusTxt,
			if isDone then THEME.emerald elseif isToday then THEME.goldText else THEME.mutedInk,
			THEME.white, UDim2.new(0, 110, 0, 32), UDim2.new(1, -124, 0.5, -16))
	end

	order += 1
	local playHdr = makeLabel(scrollFrame, "⏱ Session Playtime Gifts (Play longer to unlock free Coins & Gems!)",
		UDim2.new(1, 0, 0, 28), UDim2.new(), THEME.mutedInk, 12, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	playHdr.LayoutOrder = order

	local elapsedMin = (os.time() - storeInfo.sessionJoinedAt) / 60
	for _, pr in ipairs(GameConfig.PlaytimeRewards) do
		order += 1
		local claimed = storeInfo.playtimeClaimed[tostring(pr.id)] == true
		local unlocked = (not claimed) and (elapsedMin >= pr.minutes)
		local remainMin = math.max(0, math.ceil(pr.minutes - elapsedMin))

		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 74), UDim2.new(),
			if unlocked then THEME.mintActive else THEME.white, 0, 12,
			if unlocked then THEME.emerald else THEME.hairline, if unlocked then 1.6 else 1.2, 0)
		row.LayoutOrder = order
		makeItemBadge(row, pr.icon, pr.rarity, nil, tostring(pr.minutes) .. "m", UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, pr.label, UDim2.new(1, -240, 0, 22), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, "Reward: +" .. formatNumber(pr.coins) .. "c  &  +" .. tostring(pr.gems) .. " 💎",
			UDim2.new(1, -240, 0, 24), UDim2.new(0, 72, 0, 38), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

		if claimed then
			makeBadgeChip(row, "✓ Claimed", THEME.emerald, THEME.white, UDim2.new(0, 134, 0, 36), UDim2.new(1, -148, 0.5, -18))
		else
			local pBtn = makeButton(row, if unlocked then "🎁 Claim" else (tostring(remainMin) .. "m left"),
				UDim2.new(0, 134, 0, 40), UDim2.new(1, -148, 0.5, -20),
				if unlocked then THEME.emerald else THEME.disabledBg, THEME.white, 13, 9)
			pBtn.MouseButton1Click:Connect(function()
				if not unlocked then return end
				local r = ClientRemotes.Get("ClaimPlaytimeReward")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(pr.id) end
				storeInfo.playtimeClaimed[tostring(pr.id)] = true
				ClientAudio.Play("combo")
				buildRewardsModal()
				updateTopBar()
			end)
		end
	end
end

-- ── World Store, Pets (Lv.50), Sky Lands (Lv.10), & Visit Worlds ─────────────

local buildPetShop: () -> ()
local buildLand: () -> ()
local buildVisitWorlds: () -> ()
local buildHomeModal: () -> ()
local buildConsumables: () -> ()
local buildWeatherShop: () -> ()

local function buildWorldStore(tab: string)
	clearModal()
	currentWorldTab = tab
	showSubTabs(tab)

	if tab == "home" then buildHomeModal(); return end
	if tab == "weather" then buildWeatherShop(); return end
	if tab == "consumables" then buildConsumables(); return end
	if tab == "petshop" then buildPetShop(); return end
	if tab == "land" then buildLand(); return end
	if tab == "visit" then buildVisitWorlds(); return end

	local intro = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 48), UDim2.new(), THEME.sageTint, 0, 12, THEME.hairline, 1, 0)
	intro.LayoutOrder = 0
	makeLabel(intro, "Direct Conservatory Catalog — purchase any seed variety directly from stock.",
		UDim2.new(1, -24, 1, 0), UDim2.new(0, 12, 0, 0), THEME.ink, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	for index, cropName in ipairs(GameConfig.CropList) do
		local crop = GameConfig.Crops[cropName]
		if not crop then continue end
		local rarity = getCropRarity(cropName)
		local rColor = RARITY_COLORS[rarity] or THEME.emerald
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 70), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
		row.LayoutOrder = index + 1

		makeItemBadge(row, "🌱", rarity, crop.color, string.upper(string.sub(rarity, 1, 3)), UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, cropName, UDim2.new(0, 155, 0, 22), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeBadgeChip(row, rarity, rColor, THEME.white, UDim2.new(0, 76, 0, 20), UDim2.new(0, 220, 0, 11))
		makeLabel(row, "Grow " .. tostring(crop.growTime) .. "s · Sells " .. formatNumber(crop.sellValue) .. "c",
			UDim2.new(1, -230, 0, 20), UDim2.new(0, 72, 0, 38), THEME.mutedInk, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		local buyB = makeButton(row, "Buy · " .. formatNumber(crop.seedCost) .. "c", UDim2.new(0, 136, 0, 40), UDim2.new(1, -148, 0.5, -20), THEME.emerald, THEME.white, 13, 10)
		buyB.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("BuySeed")
			if remote and remote:IsA("RemoteEvent") then
				(remote :: RemoteEvent):FireServer(cropName)
			end
			ClientAudio.Play("purchase")
		end)
	end
end

buildPetShop = function()
	clearModal()
	currentWorldTab = "petshop"
	showSubTabs("petshop")
	local intro = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 50), UDim2.new(), THEME.sageTint, 0, 12, THEME.hairline, 1, 0)
	intro.LayoutOrder = 0
	makeLabel(intro, "Articulated 3D Dragons & Sky Companions — boost Crop Coins & fire live Arena DPS bolts (Lv.1–50 MAX)!",
		UDim2.new(1, -24, 1, 0), UDim2.new(0, 12, 0, 0), THEME.ink, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	local activePet = playerData.activePet
	for index, petKey in ipairs(GameConfig.PetShop) do
		local petType = GameConfig.GetPetType(petKey)
		if not petType then continue end
		local owned = (playerData.pets and playerData.pets[petKey]) == true
		local isActive = (activePet == petKey)
		local pLv = if owned then math.max(1, playerData.petLevels[petKey] or 1) else 0
		local scaleBonus = if owned then (1 + (pLv - 1) * 0.06) else 1
		local dpsScale = if owned then (1 + (pLv - 1) * 0.14) else 1
		local coinPct = math.floor((petType.coinBonus or 0) * scaleBonus * 100)
		local bossDps = math.floor((petType.bossDps or 0) * dpsScale)

		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 82), UDim2.new(),
			if isActive then THEME.mintActive else THEME.white, 0, 12,
			if isActive then THEME.emerald else THEME.hairline, 1.3, 0)
		row.LayoutOrder = index + 1

		make3DPreviewBadge(row, petType.species or "dragon", petType.rarity or "Rare", petType.bodyColor, petType.accentColor or petType.wingColor,
			if owned then ("Lv." .. tostring(pLv)) else string.upper(string.sub(petType.rarity or "PET", 1, 4)),
			UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, petType.name .. (if isActive then " · Flying" else ""),
			UDim2.new(1, -290, 0, 24), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, "+" .. tostring(coinPct) .. "% Coins · " .. tostring(bossDps) .. " Boss DPS · Spd " .. tostring(petType.flightSpeed),
			UDim2.new(1, -290, 0, 28), UDim2.new(0, 72, 0, 38), if isActive then THEME.emerald else THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

		if owned then
			local canUp = pLv < GameConfig.PetMaxLevel
			local upCost = math.floor((petType.cost * 0.32) * (1.16 ^ (pLv - 1)))
			local upB = makeButton(row, if canUp then ("⬆ Lv." .. tostring(pLv + 1) .. "\n" .. formatNumber(upCost) .. "c") else "MAX Lv.50",
				UDim2.new(0, 108, 0, 44), UDim2.new(1, -220, 0.5, -22),
				if canUp then THEME.goldText else THEME.gold, THEME.white, 11, 9)
			upB.MouseButton1Click:Connect(function()
				if not canUp then return end
				local r = ClientRemotes.Get("UpgradePet")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(petKey) end
				ClientAudio.Play("purchase")
			end)

			local summonB = makeButton(row, if isActive then "Dismiss" else "Summon",
				UDim2.new(0, 96, 0, 44), UDim2.new(1, -106, 0.5, -22),
				if isActive then THEME.crimson else THEME.emerald, THEME.white, 12, 9)
			summonB.MouseButton1Click:Connect(function()
				local r = ClientRemotes.Get("TogglePet")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(petKey) end
			end)
		else
			local buyB = makeButton(row, "Adopt\n" .. formatNumber(petType.cost) .. "c",
				UDim2.new(0, 136, 0, 46), UDim2.new(1, -148, 0.5, -23), THEME.purple, THEME.white, 12, 10)
			buyB.MouseButton1Click:Connect(function()
				local r = ClientRemotes.Get("BuyPet")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(petKey) end
				ClientAudio.Play("purchase")
			end)
		end
	end
end

buildLand = function()
	clearModal()
	currentWorldTab = "land"
	showSubTabs("land")
	local intro = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 50), UDim2.new(), THEME.sageTint, 0, 12, THEME.hairline, 1, 0)
	intro.LayoutOrder = 0
	makeLabel(intro, "Expand Floating Sky Islands (+2 Soil Plots each) & Upgrade Sky Tier Lv.1–10 MAX (+15% Speed & +12% Coins per Tier)!",
		UDim2.new(1, -24, 1, 0), UDim2.new(0, 12, 0, 0), THEME.ink, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	local ownedLand = worldLand or {}
	for index, slot in ipairs(GameConfig.LandSlots) do
		local isOwned = false
		for _, id in ipairs(ownedLand) do
			if id == slot.id then isOwned = true; break end
		end
		local tier = if isOwned then (worldLandTiers[slot.id] or 1) else 0
		local isMax = tier >= GameConfig.LandMaxTier
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 82), UDim2.new(),
			if isOwned then THEME.mintActive else THEME.white, 0, 12,
			if isOwned then THEME.emerald else THEME.hairline, 1.3, 0)
		row.LayoutOrder = index + 1

		makeItemBadge(row, "🏝", if isOwned then "Rare" else "Common", nil,
			if isOwned then ("T." .. tostring(tier) .. "/10") else "+2 PLOT",
			UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, slot.label .. (if isOwned then (" · Tier " .. tostring(tier)) else ""),
			UDim2.new(1, -240, 0, 24), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, slot.description,
			UDim2.new(1, -240, 0, 32), UDim2.new(0, 72, 0, 38), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

		if not isOwned then
			local buyB = makeButton(row, "Unlock\n" .. formatNumber(slot.price) .. "c", UDim2.new(0, 142, 0, 44), UDim2.new(1, -154, 0.5, -22), THEME.emerald, THEME.white, 12, 10)
			buyB.MouseButton1Click:Connect(function()
				local r = ClientRemotes.Get("BuyLand")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(slot.id) end
				ClientAudio.Play("purchase")
			end)
		elseif isMax then
			makeBadgeChip(row, "👑 MAX TIER 10", THEME.gold, THEME.ink, UDim2.new(0, 142, 0, 40), UDim2.new(1, -154, 0.5, -20))
		else
			local upCost = math.floor(slot.price * 0.65 * (1.45 ^ (tier - 1)))
			local upB = makeButton(row, "⬆ Tier " .. tostring(tier + 1) .. "\n" .. formatNumber(upCost) .. "c",
				UDim2.new(0, 142, 0, 44), UDim2.new(1, -154, 0.5, -22), THEME.sky, THEME.white, 12, 10)
			upB.MouseButton1Click:Connect(function()
				local r = ClientRemotes.Get("UpgradeLand")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(slot.id) end
				ClientAudio.Play("purchase")
			end)
		end
	end
end

buildVisitWorlds = function()
	clearModal()
	currentWorldTab = "visit"
	showSubTabs("visit")

	-- Growtopia White World Door (Search & Enter Any World / Villa by Name)
	local doorCard = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 86), UDim2.new(), THEME.slateCard, 0, 12, THEME.gold, 1.5, 0.2)
	doorCard.LayoutOrder = 0
	makeLabel(doorCard, "🚪 White World Door · Enter any World Name or Player Name:",
		UDim2.new(1, -24, 0, 22), UDim2.new(0, 12, 0, 8), THEME.cream, 13, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

	local worldInput = Instance.new("TextBox")
	worldInput.Size = UDim2.new(1, -172, 0, 38)
	worldInput.Position = UDim2.new(0, 12, 0, 36)
	worldInput.BackgroundColor3 = THEME.slate
	worldInput.TextColor3 = THEME.cream
	worldInput.PlaceholderText = "Type STARFARM, CRYSTAL, DRAGONS, QUARRY, BOSS, or Player..."
	worldInput.PlaceholderColor3 = Color3.fromRGB(134, 150, 142)
	worldInput.Font = Enum.Font.GothamBold
	worldInput.TextSize = 13
	worldInput.ClearTextOnFocus = false
	worldInput.Text = ""
	worldInput.BorderSizePixel = 0
	worldInput.Parent = doorCard
	Instance.new("UICorner", worldInput).CornerRadius = UDim.new(0, 9)
	local wiStroke = Instance.new("UIStroke", worldInput)
	wiStroke.Color = THEME.gold
	wiStroke.Thickness = 1.1
	wiStroke.Transparency = 0.45
	local wiPad = Instance.new("UIPadding", worldInput)
	wiPad.PaddingLeft = UDim.new(0, 10)

	local enterDoorBtn = makeButton(doorCard, "🚪 Enter World",
		UDim2.new(0, 138, 0, 38), UDim2.new(1, -150, 0, 36), THEME.emerald, THEME.white, 13, 9)
	local function triggerDoor()
		local r = ClientRemotes.Get("JoinWorld")
		if r and r:IsA("RemoteEvent") then
			closeModal()
			(r :: RemoteEvent):FireServer(worldInput.Text)
		end
	end
	enterDoorBtn.MouseButton1Click:Connect(triggerDoor)
	worldInput.FocusLost:Connect(function(enterPressed: boolean)
		if enterPressed then triggerDoor() end
	end)

	-- Fast-Travel Sky Regions Strip
	local tpCard = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 72), UDim2.new(), THEME.sageTint, 0, 12, THEME.hairline, 1.2, 0)
	tpCard.LayoutOrder = 1
	makeLabel(tpCard, "🧭 Fast-Travel Sky Destinations:", UDim2.new(1, -24, 0, 22), UDim2.new(0, 12, 0, 6), THEME.ink, 13, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	local tpHolder = makeFrame(tpCard, UDim2.new(1, -24, 0, 36), UDim2.new(0, 12, 0, 30), THEME.sageTint, 1, 0)
	local tpLayout = Instance.new("UIListLayout", tpHolder)
	tpLayout.FillDirection = Enum.FillDirection.Horizontal
	tpLayout.Padding = UDim.new(0, 6)
	for _, z in ipairs({
		{ id = "villa", l = "🏡 My Villa" },
		{ id = "farm", l = "🌱 Main Plots" },
		{ id = "quarry", l = "⛏ West Quarry" },
		{ id = "boss", l = "⚔ Boss Citadel" },
		{ id = "lobby", l = "🏛 Lobby" },
	}) do
		local b = makeButton(tpHolder, z.l, UDim2.new(0.2, -5, 1, 0), UDim2.new(), THEME.emerald, THEME.white, 12, 8)
		b.MouseButton1Click:Connect(function()
			closeModal()
			local r = ClientRemotes.Get("TeleportZone")
			if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(z.id) end
		end)
	end

	-- Featured Public Worlds (Solo & Multiplayer)
	local pubHdr = makeLabel(scrollFrame, "✦ Featured Public Sky Worlds (Growtopia-style Rooms)",
		UDim2.new(1, 0, 0, 24), UDim2.new(), THEME.mutedInk, 12, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	pubHdr.LayoutOrder = 2

	for pIdx, w in ipairs(GameConfig.PublicWorlds) do
		local pRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 76), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
		pRow.LayoutOrder = 2 + pIdx
		makeItemBadge(pRow, w.icon, w.rarity, w.themeColor, w.id, UDim2.new(0, 10, 0.5, -26))
		makeLabel(pRow, w.id .. " · " .. w.name, UDim2.new(1, -240, 0, 22), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(pRow, w.description, UDim2.new(1, -240, 0, 28), UDim2.new(0, 72, 0, 36), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		local goBtn = makeButton(pRow, "🚪 Join World", UDim2.new(0, 136, 0, 40), UDim2.new(1, -148, 0.5, -20), THEME.sky, THEME.white, 12, 9)
		goBtn.MouseButton1Click:Connect(function()
			closeModal()
			local r = ClientRemotes.Get("JoinWorld")
			if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(w.id) end
		end)
	end

	local villaHdr = makeLabel(scrollFrame, "✦ Online Player Sky Villas",
		UDim2.new(1, 0, 0, 24), UDim2.new(), THEME.mutedInk, 12, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	villaHdr.LayoutOrder = 10

	for idx, v in ipairs(worldVillas) do
		if type(v) ~= "table" then continue end
		local isMe = (v.userId == player.UserId)
		local hLv = v.houseLevel or 1
		local hTier = GameConfig.GetHouseTier(hLv)
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 72), UDim2.new(),
			if isMe then THEME.mintActive else THEME.white, 0, 12,
			if isMe then THEME.emerald else THEME.hairline, 1.2, 0)
		row.LayoutOrder = 10 + idx
		makeItemBadge(row, if hTier then hTier.icon else "🏡", if hTier then hTier.rarity else "Common",
			nil, "Lv." .. tostring(hLv), UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, tostring(v.name) .. "'s " .. (if hTier then hTier.name else "Sky Villa") .. (if isMe then " (You)" else ""),
			UDim2.new(1, -240, 0, 22), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, "🏡 Lv." .. tostring(hLv) .. " · ✨ Asc: " .. tostring(v.rebirths or 0) .. " · ⚔ Boss: " .. tostring(v.bossKills or 0) .. " · 🪙 " .. formatNumber(v.coins or 0),
			UDim2.new(1, -240, 0, 24), UDim2.new(0, 72, 0, 38), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

		local visitB = makeButton(row, if isMe then "Go Home" else "🚀 Visit Island",
			UDim2.new(0, 136, 0, 40), UDim2.new(1, -148, 0.5, -20), THEME.sky, THEME.white, 12, 9)
		visitB.MouseButton1Click:Connect(function()
			closeModal()
			local r = ClientRemotes.Get("VisitPlayer")
			if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer(v.userId) end
		end)
	end
end

buildHomeModal = function()
	clearModal()
	currentWorldTab = "home"
	showSubTabs("home")

	local curLv = math.clamp(playerData.houseLevel or 1, 1, GameConfig.HouseMaxLevel)
	local curTier = GameConfig.GetHouseTier(curLv) or GameConfig.HouseTiers[1]
	local isMax = curLv >= GameConfig.HouseMaxLevel
	local nextTier = if not isMax then GameConfig.GetHouseTier(curLv + 1) else nil

	local hero = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 104), UDim2.new(), THEME.slateCard, 0, 14, THEME.gold, 1.5, 0.2)
	hero.LayoutOrder = 0
	makeItemBadge(hero, curTier.icon, curTier.rarity, nil, "Lv." .. tostring(curLv) .. "/10", UDim2.new(0, 14, 0.5, -26))
	makeLabel(hero, "🏡 My Sky Home · " .. curTier.name .. (if isMax then " [MAX]" else ""),
		UDim2.new(1, -250, 0, 26), UDim2.new(0, 78, 0, 12), THEME.gold, 16, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	makeLabel(hero, "+" .. tostring(curTier.coinBonusPct or 0) .. "% All Coins Passive · " .. tostring(curTier.plotCount) .. " Villa Plots · Floor " .. tostring(curTier.floorSize) .. "×" .. tostring(curTier.floorSize),
		UDim2.new(1, -250, 0, 22), UDim2.new(0, 78, 0, 40), THEME.cream, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
	makeLabel(hero, curTier.description,
		UDim2.new(1, -250, 0, 24), UDim2.new(0, 78, 0, 66), Color3.fromRGB(186, 214, 198), 11, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	local tpHomeBtn = makeButton(hero, "🏡 Teleport\nMy Villa",
		UDim2.new(0, 144, 0, 44), UDim2.new(1, -158, 0, 10), THEME.sky, THEME.white, 12, 10)
	tpHomeBtn.MouseButton1Click:Connect(function()
		closeModal()
		local r = ClientRemotes.Get("TeleportZone")
		if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer("villa") end
	end)

	if isMax then
		makeBadgeChip(hero, "👑 MAX PALACE", THEME.gold, THEME.ink, UDim2.new(0, 144, 0, 34), UDim2.new(1, -158, 0, 60))
	elseif nextTier then
		local canBuy = playerData.coins >= (nextTier.cost or 0)
		local upBtn = makeButton(hero, "⬆ Upgrade Lv." .. tostring(nextTier.level) .. "\n" .. formatNumber(nextTier.cost or 0) .. "c",
			UDim2.new(0, 144, 0, 40), UDim2.new(1, -158, 0, 58),
			if canBuy then THEME.emerald else THEME.disabledBg, THEME.white, 12, 10)
		upBtn.MouseButton1Click:Connect(function()
			local r = ClientRemotes.Get("UpgradeHouse")
			if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer() end
			ClientAudio.Play("purchase")
		end)
	end

	local tierHdr = makeLabel(scrollFrame, "✦ All 10 Sky House Tiers & Reusable Home Stations Inside Your Villa",
		UDim2.new(1, 0, 0, 24), UDim2.new(), THEME.mutedInk, 12, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	tierHdr.LayoutOrder = 1

	for _, tier in ipairs(GameConfig.HouseTiers) do
		local unlocked = curLv >= tier.level
		local isCurrent = curLv == tier.level
		local isNext = (curLv + 1) == tier.level
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 82), UDim2.new(),
			if isCurrent then THEME.mintActive elseif unlocked then THEME.sageTint else THEME.white,
			0, 12,
			if isCurrent then THEME.emerald elseif isNext then THEME.gold else THEME.hairline,
			if isCurrent or isNext then 1.5 else 1.2, 0)
		row.LayoutOrder = 1 + tier.level

		makeItemBadge(row, tier.icon, tier.rarity, nil, "Lv." .. tostring(tier.level), UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, tier.name .. (if isCurrent then " [CURRENT]" elseif unlocked then " [OWNED]" else ""),
			UDim2.new(1, -245, 0, 22), UDim2.new(0, 72, 0, 9), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, tier.description,
			UDim2.new(1, -245, 0, 28), UDim2.new(0, 72, 0, 32), THEME.mutedInk, 11, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		makeLabel(row, "Plots: " .. tostring(tier.plotCount) .. " · Passive: +" .. tostring(tier.coinBonusPct) .. "% Coins · Stations: " .. table.concat(tier.stations, ", "),
			UDim2.new(1, -245, 0, 18), UDim2.new(0, 72, 0, 60), THEME.emerald, 11, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

		if unlocked then
			makeBadgeChip(row, if isCurrent then "✓ Active" else "✓ Unlocked", THEME.emerald, THEME.white, UDim2.new(0, 136, 0, 36), UDim2.new(1, -148, 0.5, -18))
		elseif isNext then
			local canAfford = playerData.coins >= (tier.cost or 0)
			local b = makeButton(row, "Upgrade\n" .. formatNumber(tier.cost or 0) .. "c",
				UDim2.new(0, 136, 0, 44), UDim2.new(1, -148, 0.5, -22),
				if canAfford then THEME.emerald else THEME.slateCard, THEME.white, 12, 10)
			b.MouseButton1Click:Connect(function()
				local r = ClientRemotes.Get("UpgradeHouse")
				if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer() end
				ClientAudio.Play("purchase")
			end)
		else
			makeBadgeChip(row, "🔒 " .. formatNumber(tier.cost or 0) .. "c", THEME.disabledBg, THEME.white, UDim2.new(0, 136, 0, 36), UDim2.new(1, -148, 0.5, -18))
		end
	end
end

buildConsumables = function()
	clearModal()
	currentWorldTab = "consumables"
	showSubTabs("consumables")
	local intro = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 48), UDim2.new(), THEME.sageTint, 0, 12, THEME.hairline, 1, 0)
	intro.LayoutOrder = 0
	makeLabel(intro, "Instant Botanical Boosts — take effect immediately on purchase.",
		UDim2.new(1, -24, 1, 0), UDim2.new(0, 12, 0, 0), THEME.ink, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	for index, item in ipairs(GameConfig.Consumables.items) do
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 74), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
		row.LayoutOrder = index + 1
		makeItemBadge(row, "⚡", "Rare", THEME.gold, tostring(item.cooldownSeconds or 0) .. "s", UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, item.label, UDim2.new(1, -240, 0, 24), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, item.description, UDim2.new(1, -240, 0, 28), UDim2.new(0, 72, 0, 36), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		local useB = makeButton(row, "Use · " .. formatNumber(item.cost) .. "c", UDim2.new(0, 140, 0, 42), UDim2.new(1, -152, 0.5, -21), THEME.goldText, THEME.white, 13, 10)
		useB.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("UseConsumable")
			if remote and remote:IsA("RemoteEvent") then
				(remote :: RemoteEvent):FireServer(item.key)
			end
			ClientAudio.Play("purchase")
		end)
	end
end

buildWeatherShop = function()
	clearModal()
	currentWorldTab = "weather"
	showSubTabs("weather")

	local curMachine = GameConfig.GetWeatherMachine(permanentWeather) or GameConfig.GetWeatherMachine("DefaultSky")
	local hero = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 64), UDim2.new(), THEME.slateCard, 0, 12, THEME.gold, 1.4, 0.2)
	hero.LayoutOrder = 0
	makeLabel(hero, "🌦 Growtopia Permanent Weather Machines · Current World Sky: " .. (if curMachine then curMachine.label else "Clear Sky"),
		UDim2.new(1, -24, 0, 24), UDim2.new(0, 12, 0, 8), THEME.gold, 14, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	makeLabel(hero, "Buy once to unlock forever! Equip any owned Weather Machine to transform Lighting, Sky FX & Crop Growth.",
		UDim2.new(1, -24, 0, 24), UDim2.new(0, 12, 0, 34), THEME.cream, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	for idx, machine in ipairs(GameConfig.WeatherMachines) do
		local isOwned = (machine.key == "DefaultSky") or (playerData.ownedWeathers[machine.key] == true)
		local isEquipped = (permanentWeather == machine.key)
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 78), UDim2.new(),
			if isEquipped then THEME.mintActive else THEME.white, 0, 12,
			if isEquipped then THEME.emerald else THEME.hairline, if isEquipped then 1.6 else 1.2, 0)
		row.LayoutOrder = idx

		makeItemBadge(row, if machine.cost == 0 then "🌤" else "🌦",
			if machine.cost >= 7000 then "Mythic" elseif machine.cost >= 3000 then "Legendary" elseif machine.cost > 0 then "Epic" else "Common",
			machine.fogColor,
			if isEquipped then "ON" elseif isOwned then "OWN" else (tostring(machine.boost) .. "x"),
			UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, machine.label .. (if isEquipped then " [ACTIVE]" else ""),
			UDim2.new(1, -240, 0, 22), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, machine.description,
			UDim2.new(1, -240, 0, 32), UDim2.new(0, 72, 0, 35), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

		if isEquipped then
			makeBadgeChip(row, "✓ World Active", THEME.emerald, THEME.white, UDim2.new(0, 140, 0, 40), UDim2.new(1, -152, 0.5, -20))
		elseif isOwned then
			local eqB = makeButton(row, "🌐 Equip Sky", UDim2.new(0, 140, 0, 42), UDim2.new(1, -152, 0.5, -21), THEME.sky, THEME.white, 13, 10)
			eqB.MouseButton1Click:Connect(function()
				local remote = ClientRemotes.Get("SetWorldWeather")
				if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer(machine.key) end
				ClientAudio.Play("combo")
			end)
		else
			local buyMB = makeButton(row, "Buy Machine\n" .. formatNumber(machine.cost) .. "c",
				UDim2.new(0, 140, 0, 44), UDim2.new(1, -152, 0.5, -22),
				if playerData.coins >= machine.cost then THEME.purple else THEME.slateCard, THEME.white, 12, 10)
			buyMB.MouseButton1Click:Connect(function()
				local remote = ClientRemotes.Get("BuyWeatherMachine")
				if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer(machine.key) end
				ClientAudio.Play("purchase")
			end)
		end
	end

	local ticketHdr = makeLabel(scrollFrame, "✦ Quick Storm Tickets (Single-Use Overlays)",
		UDim2.new(1, 0, 0, 26), UDim2.new(), THEME.mutedInk, 12, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	ticketHdr.LayoutOrder = 20

	for index, item in ipairs(GameConfig.GetWeatherShopList()) do
		local held = playerData.weatherTickets[item.key] or 0
		local row = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 78), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
		row.LayoutOrder = 20 + index
		makeItemBadge(row, "⚡", "Rare", THEME.sky, "×" .. tostring(held), UDim2.new(0, 10, 0.5, -26))
		makeLabel(row, item.label, UDim2.new(1, -320, 0, 24), UDim2.new(0, 72, 0, 10), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(row, item.description, UDim2.new(1, -320, 0, 34), UDim2.new(0, 72, 0, 36), THEME.mutedInk, 12, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		local buyB = makeButton(row, "Buy\n" .. formatNumber(item.cost) .. "c", UDim2.new(0, 114, 0, 44), UDim2.new(1, -234, 0.5, -22), THEME.sky, THEME.white, 12, 9)
		buyB.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("BuyWeather")
			if remote and remote:IsA("RemoteEvent") then
				(remote :: RemoteEvent):FireServer(item.key)
			end
			ClientAudio.Play("purchase")
		end)
		local actB = makeButton(row, "Activate", UDim2.new(0, 102, 0, 44), UDim2.new(1, -112, 0.5, -22),
			if held > 0 then THEME.emerald else THEME.disabledBg, THEME.white, 13, 9)
		actB.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("ActivateWeather")
			if remote and remote:IsA("RemoteEvent") then
				(remote :: RemoteEvent):FireServer(item.key)
			end
			ClientAudio.Play("combo")
		end)
	end
end

-- Populate persistent World Store sub-tabs now that builders are declared
do
	local tabs = {
		{ key = "home", label = "🏠 House" },
		{ key = "store", label = "🌱 Seeds" },
		{ key = "weather", label = "🌦 Weather" },
		{ key = "consumables", label = "⚡ Boosts" },
		{ key = "petshop", label = "🐉 Pets" },
		{ key = "land", label = "🗺 Land" },
		{ key = "visit", label = "🚪 Visit" },
	}
	for i, t in ipairs(tabs) do
		local tb = makeButton(subTabScroll, t.label, UDim2.new(0, 94, 0, 38), UDim2.new(), THEME.white, THEME.ink, 11, 8, THEME.hairline)
		tb.LayoutOrder = i
		tb.ZIndex = 13
		tb.MouseButton1Click:Connect(function()
			if t.key == "home" then
				titleLbl.Text = "🏡 My Sky House"
				currentModal = "home"
			elseif t.key == "petshop" then
				titleLbl.Text = "🐉 Pet Sanctuary"
				currentModal = "petshop"
			elseif t.key == "land" then
				titleLbl.Text = "🗺 Sky Expansion"
				currentModal = "land"
			elseif t.key == "visit" then
				titleLbl.Text = "🏡 Player Worlds"
				currentModal = "visit"
			else
				titleLbl.Text = "🌍 World Store"
				currentModal = "worldstore"
			end
			buildWorldStore(t.key)
		end)
		subTabBtns[t.key] = tb
	end
end

-- ── Mutual Confirmation Coins + Ores Trade Modal ─────────────────────────────

local function buildTrade()
	clearModal()
	local intro = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 48), UDim2.new(), THEME.sageTint, 0, 12, THEME.hairline, 1, 0)
	intro.LayoutOrder = 0
	makeLabel(intro, "Trade Coins & Rare Mining Ores / Boss Cores safely at a Trade Post or while visiting a friend's Villa!",
		UDim2.new(1, -24, 1, 0), UDim2.new(0, 12, 0, 0), THEME.ink, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)

	if tradeState.hasRequest then
		local reqRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 74), UDim2.new(), THEME.mintActive, 0, 12, THEME.emerald, 1.4, 0)
		reqRow.LayoutOrder = 1
		makeLabel(reqRow, "🤝 " .. tostring(tradeState.partnerName or "?") .. " invited you to trade",
			UDim2.new(1, -240, 1, 0), UDim2.new(0, 14, 0, 0), THEME.ink, 15, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		local acceptB = makeButton(reqRow, "Accept", UDim2.new(0, 102, 0, 42), UDim2.new(1, -220, 0.5, -21), THEME.emerald, THEME.white, 13, 10)
		acceptB.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("RespondTrade")
			if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer(true) end
		end)
		local declineB = makeButton(reqRow, "Decline", UDim2.new(0, 102, 0, 42), UDim2.new(1, -112, 0.5, -21), THEME.crimson, THEME.white, 13, 10)
		declineB.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("RespondTrade")
			if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer(false) end
		end)
	end

	if tradeState.partnerName and not tradeState.hasRequest then
		local myStatus = if tradeState.myConfirmed then " [LOCKED ✓]" else ""
		local partnerStatus = if tradeState.partnerConfirmed then " [LOCKED ✓]" else ""
		local myOreStr = if tradeState.myOreKey and tradeState.myOreQty > 0
			then (" + " .. tostring(tradeState.myOreQty) .. "× " .. (GameConfig.Ores[tradeState.myOreKey].name or tradeState.myOreKey))
			else ""
		local partOreStr = if tradeState.partnerOreKey and tradeState.partnerOreQty > 0
			then (" + " .. tostring(tradeState.partnerOreQty) .. "× " .. (GameConfig.Ores[tradeState.partnerOreKey].name or tradeState.partnerOreKey))
			else ""

		local activeRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 82), UDim2.new(), THEME.mintActive, 0, 12, THEME.emerald, 1.4, 0)
		activeRow.LayoutOrder = 1
		makeLabel(activeRow, "Trading with " .. tradeState.partnerName, UDim2.new(1, -28, 0, 24), UDim2.new(0, 14, 0, 8), THEME.ink, 16, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		makeLabel(activeRow,
			"You: " .. formatNumber(tradeState.myOffer) .. "c" .. myOreStr .. myStatus
			.. "\nPartner: " .. formatNumber(tradeState.partnerOffer) .. "c" .. partOreStr .. partnerStatus,
			UDim2.new(1, -28, 0, 42), UDim2.new(0, 14, 0, 34), THEME.emerald, 13, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

		local offerRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 86), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
		offerRow.LayoutOrder = 2
		makeLabel(offerRow, "Coin Offer (Have: " .. formatNumber(playerData.coins) .. "c):",
			UDim2.new(1, -28, 0, 22), UDim2.new(0, 14, 0, 8), THEME.ink, 14, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
		local offerB = makeButton(offerRow, "+500c", UDim2.new(0.24, -4, 0, 38), UDim2.new(0.02, 0, 0, 38), THEME.emerald, THEME.white, 13, 9)
		offerB.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("SetTradeOffer")
			if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer(tradeState.myOffer + 500, tradeState.myOreKey, tradeState.myOreQty) end
		end)
		local offerB2 = makeButton(offerRow, "+5,000c", UDim2.new(0.24, -4, 0, 38), UDim2.new(0.26, 0, 0, 38), THEME.emerald, THEME.white, 13, 9)
		offerB2.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("SetTradeOffer")
			if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer(tradeState.myOffer + 5000, tradeState.myOreKey, tradeState.myOreQty) end
		end)
		local offerB3 = makeButton(offerRow, "Max Coins", UDim2.new(0.24, -4, 0, 38), UDim2.new(0.50, 0, 0, 38), THEME.sky, THEME.white, 13, 9)
		offerB3.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("SetTradeOffer")
			if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer(math.min(playerData.coins, GameConfig.Trade.maxTradeAmount), tradeState.myOreKey, tradeState.myOreQty) end
		end)
		local offerB4 = makeButton(offerRow, "Reset All", UDim2.new(0.24, -4, 0, 38), UDim2.new(0.74, 0, 0, 38), THEME.mutedInk, THEME.white, 13, 9)
		offerB4.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("SetTradeOffer")
			if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer(0, nil, 0) end
		end)

		-- Ore bundle selector
		local hasAnyOre = false
		for _, k in ipairs(GameConfig.OreList) do
			if (playerData.ores[k] or 0) > 0 then hasAnyOre = true; break end
		end
		if hasAnyOre then
			local oreRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 92), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
			oreRow.LayoutOrder = 3
			makeLabel(oreRow, "Attach Mining Ore / Boss Core to Offer:", UDim2.new(1, -24, 0, 22), UDim2.new(0, 12, 0, 6), THEME.ink, 13, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
			local ox = 12
			for _, oreKey in ipairs(GameConfig.OreList) do
				local qty = playerData.ores[oreKey] or 0
				if qty > 0 then
					local oreCfg = GameConfig.Ores[oreKey]
					local nextQty = if tradeState.myOreKey == oreKey then math.min(qty, tradeState.myOreQty + 1) else 1
					local ob = makeButton(oreRow, oreCfg.icon .. " " .. tostring(qty), UDim2.new(0, 74, 0, 40), UDim2.new(0, ox, 0, 36),
						if tradeState.myOreKey == oreKey then THEME.emerald else THEME.slateCard, THEME.white, 12, 8)
					ob.MouseButton1Click:Connect(function()
						local remote = ClientRemotes.Get("SetTradeOffer")
						if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer(tradeState.myOffer, oreKey, nextQty) end
					end)
					ox += 80
				end
			end
		end

		local doneRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, 66), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
		doneRow.LayoutOrder = 4
		local confirmText = if tradeState.myConfirmed then "⏳ Waiting for partner..." else "✓ Lock & Confirm Trade"
		local completeB = makeButton(doneRow, confirmText, UDim2.new(0.58, 0, 0, 44), UDim2.new(0.03, 0, 0.5, -22),
			if tradeState.myConfirmed then THEME.mutedInk else THEME.emerald, THEME.white, 14, 10)
		completeB.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("CompleteTrade")
			if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer() end
		end)
		local cancelB = makeButton(doneRow, "✕ Cancel", UDim2.new(0.34, 0, 0, 44), UDim2.new(0.63, 0, 0.5, -22), THEME.crimson, THEME.white, 14, 10)
		cancelB.MouseButton1Click:Connect(function()
			local remote = ClientRemotes.Get("CancelTrade")
			if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer() end
		end)
	end

	if not tradeState.partnerName then
		local char = player.Character
		local myPos = char and char:FindFirstChild("HumanoidRootPart")
		local nearbyList: { { name: string, userId: number, dist: number } } = {}
		for _, p in ipairs(worldPlayers) do
			if p and p.name and p.name ~= player.Name and p.position and myPos and myPos:IsA("BasePart") then
				local d = (p.position - myPos.Position).Magnitude
				if d < 48 then
					table.insert(nearbyList, { name = p.name, userId = p.userId, dist = d })
				end
			end
		end

		local rowHeight = if #nearbyList > 0 then (48 + #nearbyList * 54) else 78
		local nearbyRow = makeFrame(scrollFrame, UDim2.new(1, 0, 0, rowHeight), UDim2.new(), THEME.white, 0, 12, THEME.hairline, 1.2, 0)
		nearbyRow.LayoutOrder = if tradeState.hasRequest then 5 else 2
		makeLabel(nearbyRow, "👥 Nearby Traders (Visit a Villa or Meet in Lobby)", UDim2.new(1, -28, 0, 26), UDim2.new(0, 14, 0, 8), THEME.ink, 14, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

		if #nearbyList > 0 then
			for idx, entry in ipairs(nearbyList) do
				local b = makeButton(nearbyRow, "🤝 Trade with " .. entry.name .. " (" .. tostring(math.floor(entry.dist)) .. " studs)",
					UDim2.new(1, -28, 0, 42), UDim2.new(0, 14, 0, 40 + (idx - 1) * 50), THEME.emerald, THEME.white, 14, 9)
				b.MouseButton1Click:Connect(function()
					local remote = ClientRemotes.Get("RequestTrade")
					if remote and remote:IsA("RemoteEvent") then (remote :: RemoteEvent):FireServer(entry.userId) end
				end)
			end
		else
			makeLabel(nearbyRow, "No players within 48 studs — open World → Visit to warp to a player's Villa!",
				UDim2.new(1, -28, 0, 28), UDim2.new(0, 14, 0, 38), THEME.mutedInk, 13, Enum.Font.GothamMedium, Enum.TextXAlignment.Left)
		end
	end
end

-- ── Onboarding Beam ──────────────────────────────────────────────────────────

local beam = Instance.new("Beam")
beam.Color  = ColorSequence.new(THEME.gold)
beam.Width0 = 0.45
beam.Width1 = 0.45
beam.Parent = Workspace
local beamA0 = Instance.new("Attachment")
local beamA1 = Instance.new("Attachment")
local beamOn = false

local function stopBeam()
	if beamOn then
		beam.Enabled = false
		beamA0.Parent = nil
		beamA1.Parent = nil
		beamOn = false
	end
end

local function updateBeam()
	if playerData.firstHarvestCompleted then stopBeam(); return end
	local char = player.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local folder = Workspace:FindFirstChild("GardenPlots")
	if not folder then return end
	local best: BasePart? = nil
	local bestD = math.huge
	for _, c in ipairs(folder:GetChildren()) do
		if c:IsA("BasePart") and c:GetAttribute("Crop") == nil then
			local d = (c.Position - (root :: BasePart).Position).Magnitude
			if d < bestD then bestD = d; best = c end
		end
	end
	if best then
		beamA0.Parent = root
		beamA1.Parent = best
		beam.Attachment0 = beamA0
		beam.Attachment1 = beamA1
		beam.Enabled = true
		beamOn = true
	else
		stopBeam()
	end
end

-- ── Remote Bindings ──────────────────────────────────────────────────────────

local function applyPlayerPayload(d: any)
	if type(d.coins)                 == "number"  then playerData.coins                 = d.coins end
	if type(d.gems)                  == "number"  then playerData.gems                  = d.gems end
	if type(d.rebirths)              == "number"  then playerData.rebirths              = d.rebirths end
	if type(d.totalHarvests)         == "number"  then playerData.totalHarvests         = d.totalHarvests end
	if type(d.craftedItems)          == "number"  then playerData.craftedItems          = d.craftedItems end
	if type(d.toolLevel)             == "number"  then playerData.toolLevel             = d.toolLevel end
	if type(d.basketLevel)           == "number"  then playerData.basketLevel           = d.basketLevel end
	if type(d.pickaxeLevel)          == "number"  then playerData.pickaxeLevel          = d.pickaxeLevel end
	if type(d.bladeLevel)            == "number"  then playerData.bladeLevel            = d.bladeLevel end
	if type(d.bossKills)             == "number"  then playerData.bossKills             = d.bossKills end
	if type(d.oresMined)             == "number"  then playerData.oresMined             = d.oresMined end
	if type(d.firstHarvestCompleted) == "boolean" then playerData.firstHarvestCompleted = d.firstHarvestCompleted end
	if type(d.seedInventory)         == "table"   then playerData.seedInventory         = d.seedInventory end
	if type(d.weatherTickets)        == "table"   then playerData.weatherTickets        = d.weatherTickets end
	if type(d.ownedWeathers)         == "table"   then playerData.ownedWeathers         = d.ownedWeathers end
	if type(d.storyClaimed)          == "table"   then playerData.storyClaimed          = d.storyClaimed end
	if type(d.ores)                  == "table"   then playerData.ores                  = d.ores end
	if type(d.equippedRelics)        == "table"   then playerData.equippedRelics        = d.equippedRelics end
	if type(d.pets)                  == "table"   then playerData.pets                  = d.pets end
	if type(d.petLevels)             == "table"   then playerData.petLevels             = d.petLevels end
	if type(d.activePet) == "string" or d.activePet == nil then playerData.activePet   = d.activePet end
	if type(d.passFlags)             == "table"   then playerData.passFlags             = d.passFlags end
	if type(d.lastDailyDay)          == "number"  then playerData.lastDailyDay          = d.lastDailyDay end
	if type(d.dailyStreak)           == "number"  then playerData.dailyStreak           = d.dailyStreak end
	if type(d.redeemedCodes)         == "table"   then playerData.redeemedCodes         = d.redeemedCodes end
	if type(d.houseLevel)            == "number"  then playerData.houseLevel            = d.houseLevel end
end

local function bind(name: string, fn: (any) -> ())
	local r = ClientRemotes.Get(name)
	if r and r:IsA("RemoteEvent") then
		table.insert(connections, (r :: RemoteEvent).OnClientEvent:Connect(fn))
	end
end

bind("PlayerDataUpdated", function(payload: any)
	if type(payload) ~= "table" or type(payload.data) ~= "table" then return end
	applyPlayerPayload(payload.data)
	updateTopBar()
	if currentModal == "shop" then buildShop() end
	if currentModal == "upgrades" then buildUpgrades() end
	if currentModal == "forge" then buildForge() end
	if currentModal == "boss" then buildBossModal() end
	if currentModal == "story" then buildStory() end
	if currentModal == "robux" then buildRobuxStore(currentStoreTab) end
	if currentModal == "gifts" then buildRewardsModal() end
	if currentModal == "worldstore" then buildWorldStore(currentWorldTab) end
	if currentModal == "petshop" then buildPetShop() end
	if currentModal == "land" then buildLand() end
	if currentModal == "visit" then buildVisitWorlds() end
	if currentModal == "home" then buildHomeModal() end
end)

bind("ComboUpdated", function(payload: any)
	if type(payload) ~= "table" then return end
	if type(payload.multiplier) == "number" then comboMultiplier = payload.multiplier end
	updateTopBar()
end)

bind("WeatherUpdated", function(payload: any)
	if type(payload) ~= "table" then return end
	if type(payload.type)             == "string" then weatherType      = payload.type end
	if type(payload.permanentWeather) == "string" then permanentWeather = payload.permanentWeather end
	if type(payload.expiresAt)        == "number" then weatherExpiresAt = payload.expiresAt end
	updateTopBar()
	if currentModal == "worldstore" and currentWorldTab == "weather" then
		buildWeatherShop()
	end
end)

bind("ShopRestocked", function(payload: any)
	if type(payload) ~= "table" then return end
	if type(payload.stock)         == "table"  then shopStock     = payload.stock end
	if type(payload.nextRestockAt) == "number" then nextRestockAt = payload.nextRestockAt end
	if currentModal == "shop" then refreshShop() end
end)

bind("CartUpdated", function(payload: any)
	if type(payload) ~= "table" then return end
	if type(payload.crates) == "number" then cartCrates = payload.crates end
	if payload.celebrate == true then
		local tot = payload.total
		showToast("☁ Cloud Market Payout: +" .. (if type(tot) == "number" then formatNumber(tot) else "?") .. " coins!", Color3.fromRGB(255, 222, 118))
	end
	updateTopBar()
end)

bind("PlotUpdated", function(_: any) updateBeam() end)

bind("BossUpdated", function(payload: any)
	if type(payload) ~= "table" then return end
	bossState.active = payload.active == true
	bossState.id = if type(payload.id) == "string" then payload.id else nil
	bossState.name = if type(payload.name) == "string" then payload.name else nil
	bossState.icon = if type(payload.icon) == "string" then payload.icon else nil
	bossState.rarity = if type(payload.rarity) == "string" then payload.rarity else nil
	bossState.hp = if type(payload.hp) == "number" then payload.hp else 0
	bossState.maxHp = if type(payload.maxHp) == "number" then payload.maxHp else 1
	bossState.respawnIn = if type(payload.respawnIn) == "number" then payload.respawnIn else 0
	bossState.phase2 = payload.phase2 == true
	bossState.telegraph = if type(payload.telegraph) == "string" then payload.telegraph else ""
	updateBossHud()
	if currentModal == "boss" then buildBossModal() end
end)

bind("VillasUpdated", function(payload: any)
	if type(payload) ~= "table" then return end
	if type(payload.villas) == "table" then
		worldVillas = payload.villas
		if currentModal == "visit" then buildVisitWorlds() end
	end
end)

bind("Notify", function(msg: any, kind: any)
	if type(msg) ~= "string" then return end
	notify(msg, if type(kind) == "string" then kind else "Info")
end)

-- ── Button Wiring & Hotkeys ──────────────────────────────────────────────────

local function toggleHudVisibility()
	hudHidden = not hudHidden
	topTelemetry.Visible  = not hudHidden
	topActions.Visible    = not hudHidden
	botBar.Visible        = not hudHidden
	restoreHudBtn.Visible = hudHidden
	if hudHidden then
		sideMenu.Visible = false
		guideBanner.Visible = false
		bossHudBar.Visible = false
		bossTelegraphBanner.Visible = false
		skillBar.Visible = false
	else
		updateGuideBanner()
		updateBossHud()
	end
end

hideHudBtn.MouseButton1Click:Connect(toggleHudVisibility)
hideHudMenuBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	toggleHudVisibility()
end)
restoreHudBtn.MouseButton1Click:Connect(toggleHudVisibility)

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.H then
		toggleHudVisibility()
	elseif input.KeyCode == Enum.KeyCode.F then
		triggerBossStrike()
	elseif input.KeyCode == Enum.KeyCode.Q then
		triggerCombatSkill("slash")
	elseif input.KeyCode == Enum.KeyCode.R then
		triggerCombatSkill("starfall")
	elseif input.KeyCode == Enum.KeyCode.C then
		triggerCombatSkill("dash")
	end
end)

bind("ServerBoostUpdated", function(payload: any)
	if type(payload) ~= "table" then return end
	serverBoost.active = payload.active == true
	if type(payload.expiresAt) == "number" then serverBoost.expiresAt = payload.expiresAt end
	if type(payload.hostName) == "string" then serverBoost.hostName = payload.hostName end
	updateTopBar()
end)

storyBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	openModal("📖 Sky Chronicle Storyline", "story")
	buildStory()
end)
storyMenuBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	openModal("📖 Sky Chronicle Storyline", "story")
	buildStory()
end)
storeTopBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	task.spawn(refreshStoreInfo)
	openModal("💎 VIP & Robux Store", "robux")
	buildRobuxStore(currentStoreTab)
end)
giftsTopBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	refreshStoreInfo()
	openModal("🎁 Daily & Playtime Gifts", "gifts")
	buildRewardsModal()
end)
giftsMenuBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	refreshStoreInfo()
	openModal("🎁 Daily & Playtime Gifts", "gifts")
	buildRewardsModal()
end)
seedsBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	openModal("🌻 Seed Shop", "shop")
	buildShop()
end)
upgradeBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	openModal("⚒ Pro Gear & Ascension", "upgrades")
	buildUpgrades()
end)
forgeBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	openModal("⛏ Sky Quarry & Forge", "forge")
	buildForge()
end)
bossBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	openModal("⚔ East Boss Citadel", "boss")
	buildBossModal()
end)
teamMenuBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	openModal("👥 Team Conservatory", "team")
	buildTeam()
end)
inviteBtn.MouseButton1Click:Connect(function()
	pcall(function() SocialService:PromptGameInvite(player) end)
end)
worldBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	openModal("🌍 World & Sky Villas", "visit", "visit")
	buildWorldStore("visit")
end)
tradeBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	openModal("🤝 Trade Post", "trade")
	buildTrade()
end)
petBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = false
	openModal("🐉 Pet Sanctuary (Lv.1–50)", "petshop", "petshop")
	buildPetShop()
end)
menuBtn.MouseButton1Click:Connect(function()
	sideMenu.Visible = not sideMenu.Visible
	if sideMenu.Visible then closeModal() end
end)
closeMenuBtn.MouseButton1Click:Connect(function() sideMenu.Visible = false end)

local openShopRemote = ClientRemotes.Get("OpenShop")
if openShopRemote and openShopRemote:IsA("RemoteEvent") then
	(openShopRemote :: RemoteEvent).OnClientEvent:Connect(function(shopKind: any)
		sideMenu.Visible = false
		if shopKind == "Seeds" then
			openModal("🌻 Seed Shop", "shop")
			buildShop()
		elseif shopKind == "Upgrades" then
			openModal("⚒ Pro Gear & Ascension", "upgrades")
			buildUpgrades()
		elseif shopKind == "Forge" then
			openModal("⛏ Sky Quarry & Forge", "forge")
			buildForge()
		elseif shopKind == "Boss" then
			openModal("⚔ East Boss Citadel", "boss")
			buildBossModal()
		elseif shopKind == "Story" then
			openModal("📖 Sky Chronicle Storyline", "story")
			buildStory()
		elseif shopKind == "Visit" then
			openModal("🚪 World Door & Public Worlds", "visit", "visit")
			buildWorldStore("visit")
		elseif shopKind == "Home" then
			openModal("🏡 My Sky House", "home", "home")
			buildWorldStore("home")
		elseif shopKind == "PetShop" then
			openModal("🐉 Pet Sanctuary (Lv.1–50)", "petshop", "petshop")
			buildPetShop()
		end
	end)
end

local openWorldStoreRemote = ClientRemotes.Get("OpenWorldStore")
if openWorldStoreRemote and openWorldStoreRemote:IsA("RemoteEvent") then
	(openWorldStoreRemote :: RemoteEvent).OnClientEvent:Connect(function(tab: any)
		sideMenu.Visible = false
		local targetTab = if tab == "weather" then "weather" else "store"
		openModal("🌍 World Store", "worldstore", targetTab)
		buildWorldStore(targetTab)
	end)
end

local openTradeRemote = ClientRemotes.Get("OpenTradeUI")
if openTradeRemote and openTradeRemote:IsA("RemoteEvent") then
	(openTradeRemote :: RemoteEvent).OnClientEvent:Connect(function()
		sideMenu.Visible = false
		openModal("🤝 Trade Post", "trade")
		buildTrade()
	end)
end

local tradeUpdatedRemote = ClientRemotes.Get("TradeUpdated")
if tradeUpdatedRemote and tradeUpdatedRemote:IsA("RemoteEvent") then
	(tradeUpdatedRemote :: RemoteEvent).OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then return end
		local kind = payload.type
		if kind == "request" then
			tradeState.hasRequest = true
			tradeState.partnerName = payload.fromName
			tradeState.partnerUserId = payload.fromUserId
			tradeState.myOffer = 0; tradeState.partnerOffer = 0
			tradeState.myOreKey = nil; tradeState.myOreQty = 0
			tradeState.partnerOreKey = nil; tradeState.partnerOreQty = 0
			tradeState.myConfirmed = false; tradeState.partnerConfirmed = false
			if currentModal == "trade" then buildTrade() end
			notify("🤝 " .. tostring(payload.fromName) .. " wants to trade with you!", "Info")
		elseif kind == "request_expired" then
			notify("The trade request timed out.", "Info")
			tradeState.hasRequest = false
			tradeState.partnerName = nil; tradeState.partnerUserId = nil
			if currentModal == "trade" then buildTrade() end
		elseif kind == "active" or kind == "offer" or kind == "confirm" then
			tradeState.hasRequest = false
			if type(payload.partnerName) == "string" then tradeState.partnerName = payload.partnerName end
			if type(payload.partnerUserId) == "number" then tradeState.partnerUserId = payload.partnerUserId end
			tradeState.myOffer = payload.myOffer or tradeState.myOffer
			tradeState.partnerOffer = payload.partnerOffer or tradeState.partnerOffer
			tradeState.myOreKey = payload.myOreKey
			tradeState.myOreQty = payload.myOreQty or 0
			tradeState.partnerOreKey = payload.partnerOreKey
			tradeState.partnerOreQty = payload.partnerOreQty or 0
			tradeState.myConfirmed = payload.myConfirmed == true
			tradeState.partnerConfirmed = payload.partnerConfirmed == true
			if currentModal == "trade" then buildTrade() end
		elseif kind == "completed" then
			notify("Trade complete! Swapped " .. formatNumber(payload.gave or 0) .. "c for " .. formatNumber(payload.received or 0) .. "c.", "Success")
			tradeState.partnerName = nil; tradeState.partnerUserId = nil
			tradeState.myOffer = 0; tradeState.partnerOffer = 0
			tradeState.myOreKey = nil; tradeState.myOreQty = 0
			tradeState.partnerOreKey = nil; tradeState.partnerOreQty = 0
			tradeState.myConfirmed = false; tradeState.partnerConfirmed = false
			tradeState.hasRequest = false
			if currentModal == "trade" then buildTrade() end
		elseif kind == "cancelled" then
			notify("Trade cancelled.", "Info")
			tradeState.partnerName = nil; tradeState.partnerUserId = nil
			tradeState.myOffer = 0; tradeState.partnerOffer = 0
			tradeState.myOreKey = nil; tradeState.myOreQty = 0
			tradeState.partnerOreKey = nil; tradeState.partnerOreQty = 0
			tradeState.myConfirmed = false; tradeState.partnerConfirmed = false
			tradeState.hasRequest = false
			if currentModal == "trade" then buildTrade() end
		end
	end)
end

local worldPlayersRemote = ClientRemotes.Get("WorldPlayers")
if worldPlayersRemote and worldPlayersRemote:IsA("RemoteEvent") then
	(worldPlayersRemote :: RemoteEvent).OnClientEvent:Connect(function(payload: any)
		if type(payload) == "table" and type(payload.players) == "table" then
			worldPlayers = payload.players
		end
	end)
end

local landUpdatedRemote = ClientRemotes.Get("LandUpdated")
if landUpdatedRemote and landUpdatedRemote:IsA("RemoteEvent") then
	(landUpdatedRemote :: RemoteEvent).OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then return end
		if type(payload.land) == "table" then worldLand = payload.land end
		local incomingTiers = if type(payload.tiers) == "table" then payload.tiers
			elseif type(payload.landTiers) == "table" then payload.landTiers
			else nil
		if incomingTiers then worldLandTiers = incomingTiers end
		if currentModal == "land" then buildLand() end
	end)
end

local activeAdoptCard: Frame? = nil
local function showPetAdoptionBanner(petKey: string)
	local petType = GameConfig.GetPetType(petKey)
	if not petType then return end
	if activeAdoptCard and activeAdoptCard.Parent then
		activeAdoptCard:Destroy()
	end

	local rCol = RARITY_COLORS[petType.rarity or "Rare"] or THEME.gold
	local card = makeFrame(gui, UDim2.fromOffset(380, 138), UDim2.new(0.5, -190, 0, 84), THEME.slateCard, 0.04, 18, rCol, 2.5, 0.05)
	card.ZIndex = 40
	activeAdoptCard = card

	local scale = Instance.new("UIScale", card)
	scale.Scale = 0.72
	TweenService:Create(scale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	make3DPreviewBadge(
		card,
		petType.species or "dragon",
		petType.rarity or "Rare",
		petType.bodyColor,
		petType.accentColor or petType.wingColor,
		string.upper(petType.rarity or "PET"),
		UDim2.new(0, 14, 0.5, -52),
		104
	)

	makeLabel(card, "✨ COMPANION ADOPTED!", UDim2.new(1, -138, 0, 20), UDim2.new(0, 130, 0, 12), rCol, 11, Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
	makeLabel(card, petType.name, UDim2.new(1, -138, 0, 26), UDim2.new(0, 130, 0, 32), THEME.cream, 18, Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
	local statsText = string.format("+%d%% All Coins  •  %d Boss DPS", math.floor((petType.coinBonus or 0) * 100), petType.bossDps or 0)
	makeLabel(card, statsText, UDim2.new(1, -138, 0, 20), UDim2.new(0, 130, 0, 60), Color3.fromRGB(162, 236, 188), 12, Enum.Font.GothamSemibold, Enum.TextXAlignment.Left)

	local okBtn = makeButton(card, "AWESOME! ✓", UDim2.new(0, 134, 0, 34), UDim2.new(0, 130, 0, 90), THEME.emerald, THEME.white, 13, 10, rCol)
	okBtn.ZIndex = 41
	okBtn.MouseButton1Click:Connect(function()
		if card.Parent then card:Destroy() end
	end)

	ClientAudio.PlayCombo("cashout", 0.9, 1.05, 4)

	task.delay(5.5, function()
		if card.Parent and card == activeAdoptCard then
			local fadeOut = TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 })
			fadeOut:Play()
			fadeOut.Completed:Wait()
			if card.Parent then card:Destroy() end
		end
	end)
end

local petUpdatedRemote = ClientRemotes.Get("PetUpdated")
if petUpdatedRemote and petUpdatedRemote:IsA("RemoteEvent") then
	(petUpdatedRemote :: RemoteEvent).OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then return end
		local newlyKey: string? = if type(payload.newlyAdopted) == "string" then payload.newlyAdopted else nil
		if not newlyKey and type(payload.pets) == "table" then
			for k, owned in pairs(payload.pets) do
				if owned == true and not playerData.pets[k] then
					newlyKey = k
					break
				end
			end
		end
		if type(payload.pets) == "table" then playerData.pets = payload.pets end
		if type(payload.petLevels) == "table" then playerData.petLevels = payload.petLevels end
		if type(payload.activePet) == "string" or payload.activePet == nil then
			playerData.activePet = payload.activePet
		end
		if newlyKey then
			showPetAdoptionBanner(newlyKey)
		end
		if currentModal == "petshop" then buildPetShop() end
	end)
end

local function toggleMute()
	muted = not muted
	ClientAudio.SetMuted(muted)
	computeResponsiveLabels()
end
muteBtn.MouseButton1Click:Connect(toggleMute)
quickMuteBtn.MouseButton1Click:Connect(toggleMute)

privatBtn.MouseButton1Click:Connect(function()
	local r = ClientRemotes.Get("PromptPrivateServer")
	if r and r:IsA("RemoteEvent") then (r :: RemoteEvent):FireServer() end
end)

-- ── Heartbeat ────────────────────────────────────────────────────────────────

local acc = 0
RunService.Heartbeat:Connect(function(dt: number)
	if displayedCoins ~= playerData.coins then
		local diff = playerData.coins - displayedCoins
		if math.abs(diff) <= 1 then
			displayedCoins = playerData.coins
		else
			local step = math.round(diff * math.clamp(dt * 12, 0.12, 1))
			if step == 0 then
				step = if diff > 0 then 1 else -1
			end
			displayedCoins += step
		end
		coinsLbl.Text = "🪙 " .. formatNumber(displayedCoins)
	end
	acc += dt
	if acc < 1 then return end
	acc = 0
	if currentModal == "shop" and shopCountLbl then
		local rem = math.max(0, nextRestockAt - Workspace:GetServerTimeNow())
		local remaining = math.ceil(rem)
		shopCountLbl.Text = string.format("⏱ Restocks in %02d:%02d", math.floor(remaining / 60), remaining % 60)
	end
	if weatherType ~= "None" and weatherExpiresAt > 0 and Workspace:GetServerTimeNow() >= weatherExpiresAt then
		weatherType = "None"
		updateTopBar()
	end
	if not playerData.firstHarvestCompleted then
		updateBeam()
		updateGuideBanner()
	end
end)

-- ── Init ─────────────────────────────────────────────────────────────────────

local function fetchData()
	local r = ClientRemotes.Get("GetPlayerData")
	if r and r:IsA("RemoteFunction") then
		local ok, d = pcall(function() return (r :: RemoteFunction):InvokeServer() end)
		if ok and type(d) == "table" then
			applyPlayerPayload(d)
		end
	end
	local shopRemote = ClientRemotes.Get("ShopRestocked")
	if shopRemote then
		local ts = shopRemote:GetAttribute("NextRestockAt")
		if type(ts) == "number" then nextRestockAt = ts end
		for _, cropName in ipairs(GameConfig.CropList) do
			local cnt = shopRemote:GetAttribute("Stock_" .. cropName)
			if type(cnt) == "number" then shopStock[cropName] = cnt end
		end
	end
	local wRemote = ClientRemotes.Get("WeatherUpdated")
	if wRemote then
		local wt = wRemote:GetAttribute("WeatherType")
		if type(wt) == "string" then weatherType = wt end
		local pw = wRemote:GetAttribute("PermanentWeather")
		if type(pw) == "string" then permanentWeather = pw end
		local exp = wRemote:GetAttribute("ExpiresAt")
		if type(exp) == "number" then weatherExpiresAt = exp end
	end
	local lRemote = ClientRemotes.Get("LandUpdated")
	if lRemote then
		local lj = lRemote:GetAttribute("LandJson")
		if type(lj) == "string" then
			local okL, parsedL = pcall(function() return HttpService:JSONDecode(lj) end)
			if okL and type(parsedL) == "table" then worldLand = parsedL end
		end
		local tj = lRemote:GetAttribute("TiersJson")
		if type(tj) == "string" then
			local okT, parsedT = pcall(function() return HttpService:JSONDecode(tj) end)
			if okT and type(parsedT) == "table" then worldLandTiers = parsedT end
		end
	end
	local bRemote = ClientRemotes.Get("BossUpdated")
	if bRemote then
		local bj = bRemote:GetAttribute("BossJson")
		if type(bj) == "string" then
			local okB, pb = pcall(function() return HttpService:JSONDecode(bj) end)
			if okB and type(pb) == "table" then
				bossState.active = pb.active == true
				bossState.id = if type(pb.id) == "string" then pb.id else nil
				bossState.name = if type(pb.name) == "string" then pb.name else nil
				bossState.icon = if type(pb.icon) == "string" then pb.icon else nil
				bossState.rarity = if type(pb.rarity) == "string" then pb.rarity else nil
				bossState.hp = if type(pb.hp) == "number" then pb.hp else 0
				bossState.maxHp = if type(pb.maxHp) == "number" then pb.maxHp else 1
				bossState.respawnIn = if type(pb.respawnIn) == "number" then pb.respawnIn else 0
				bossState.phase2 = pb.phase2 == true
				bossState.telegraph = if type(pb.telegraph) == "string" then pb.telegraph else ""
			end
		end
	end
	local vRemote = ClientRemotes.Get("VillasUpdated")
	if vRemote then
		local vj = vRemote:GetAttribute("VillasJson")
		if type(vj) == "string" then
			local okV, pv = pcall(function() return HttpService:JSONDecode(vj) end)
			if okV and type(pv) == "table" and type(pv.villas) == "table" then
				worldVillas = pv.villas
			end
		end
	end
	local sbRemote = ClientRemotes.Get("ServerBoostUpdated")
	if sbRemote then
		local exp = sbRemote:GetAttribute("ExpiresAt")
		local host = sbRemote:GetAttribute("HostName")
		if type(exp) == "number" and exp > os.time() then
			serverBoost.active = true
			serverBoost.expiresAt = exp
			serverBoost.hostName = if type(host) == "string" then host else ""
		end
	end
	refreshStoreInfo()
end

fetchData()
displayedCoins = playerData.coins
lastTargetCoins = playerData.coins
coinsLbl.Text = "🪙 " .. formatNumber(displayedCoins)
updateTopBar()
updateBossHud()
