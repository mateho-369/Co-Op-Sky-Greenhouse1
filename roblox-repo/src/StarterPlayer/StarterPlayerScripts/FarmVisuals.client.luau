--!strict
-- StarterPlayer/StarterPlayerScripts/FarmVisuals.client.luau
-- Client-side farm visuals: smooth crop growth via TweenService, cheery SFX,
-- floating popups, and a bright progress ring above every plot. Reacts to
-- server PlotUpdated pushes and plays sounds for the local player's own
-- actions so every interaction feels snappy on mobile and PC.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local ClientRemotes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ClientRemotes"))
local ClientAudio = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ClientAudio"))
local FloatingPopup = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("FloatingPopup"))

local FarmVisuals = {}

local player = Players.LocalPlayer

local plotVisuals: {
	[Part]: {
		crop: Model?,
		ring: BillboardGui?,
		fill: Frame?,
		percent: TextLabel?,
		lastMutation: string?,
		lastStage: number?,
		wasWatered: boolean,
		cropTapProxy: Part?,
	},
} = {}

local connections: { RBXScriptConnection } = {}

local seedInventory: { [string]: number } = {}
local actionCooldown: { [string]: number } = {}
local ACTION_COOLDOWN = 0.35

local function plotPart(plotId: string): Part?
	local folder = Workspace:FindFirstChild("GardenPlots")
	if not folder then
		return nil
	end
	local part = folder:FindFirstChild(plotId)
	if part and part:IsA("Part") then
		return part
	end
	return nil
end

local function mutationColor(mutation: string): Color3
	if mutation == "Golden" then
		return Color3.fromRGB(255, 200, 60)
	elseif mutation == "Galaxy" then
		return Color3.fromRGB(170, 120, 255)
	end
	return Color3.new(1, 1, 1)
end

local function addCropPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	shape: Enum.PartType?,
	transparency: number?,
	isFruit: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	if shape then p.Shape = shape end
	if transparency then
		p.Transparency = transparency
		p:SetAttribute("BaseTransparency", transparency)
	end
	if isFruit then p:SetAttribute("IsFruit", true) end
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Anchored = true
	p.Parent = parent
	return p
end

local function addCropWedge(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	transparency: number?,
	isFruit: boolean?
): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = mat
	if transparency then
		w.Transparency = transparency
		w:SetAttribute("BaseTransparency", transparency)
	end
	if isFruit then w:SetAttribute("IsFruit", true) end
	w.CanCollide = false
	w.CanTouch = false
	w.CanQuery = false
	w.CastShadow = false
	w.Anchored = true
	w.Parent = parent
	return w
end

local function addOrganicCropPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	meshType: Enum.MeshType,
	transparency: number?,
	isFruit: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	if transparency then
		p.Transparency = transparency
		p:SetAttribute("BaseTransparency", transparency)
	end
	if isFruit then p:SetAttribute("IsFruit", true) end
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Anchored = true
	local m = Instance.new("SpecialMesh")
	m.MeshType = meshType
	m.Parent = p
	p.Parent = parent
	return p
end

local function addCrystalSpireParts(
	parent: Instance,
	name: string,
	cf: CFrame,
	width: number,
	height: number,
	color: Color3,
	mat: Enum.Material,
	transparency: number?,
	isFruit: boolean?
): Part
	local shaftH = height * 0.65
	local tipH = height * 0.40
	local shaft = addCropPart(parent, name, Vector3.new(shaftH, width, width),
		cf * CFrame.new(0, shaftH * 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color, mat, Enum.PartType.Cylinder, transparency, isFruit)
	for q = 0, 3 do
		local yaw = q * (math.pi * 0.5)
		local cw = Instance.new("CornerWedgePart")
		cw.Name = name .. "_Tip" .. tostring(q)
		cw.Size = Vector3.new(width * 0.54, tipH, width * 0.54)
		cw.CFrame = cf * (CFrame.Angles(0, yaw, 0) * CFrame.new(width * 0.25, shaftH + tipH * 0.45, width * 0.25)) * CFrame.Angles(0, yaw, 0)
		cw.Color = color
		cw.Material = Enum.Material.Neon
		if transparency then
			cw.Transparency = transparency
			cw:SetAttribute("BaseTransparency", transparency)
		end
		if isFruit then cw:SetAttribute("IsFruit", true) end
		cw.CanCollide = false
		cw.CanTouch = false
		cw.CanQuery = false
		cw.CastShadow = false
		cw.Anchored = true
		cw.Parent = parent
	end
	return shaft
end

local function cropFamily(cropName: string): string
	if cropName == "RainbowRose" or cropName == "Firebloom" or cropName == "Icepetal"
		or cropName == "Cosmosflower" or cropName == "Sunfire" or cropName == "Moonglow" then
		return "blossom"
	elseif cropName == "Glowmelon" or cropName == "Honeydew" or cropName == "Stardustmelon" then
		return "melon"
	elseif cropName == "Starfruit" then
		return "starfruit"
	elseif cropName == "Crystalvine" or cropName == "Shadowroot" or cropName == "Goldsnap" then
		return "crystal"
	elseif cropName == "Galaxygrape" then
		return "grape"
	elseif cropName == "Dragonpeach" or cropName == "Mintleaf" then
		return "botanical"
	end
	return "berry"
end

local function buildCropModel(cropName: string, mutation: string, stage: number): Model
	local crop = GameConfig.Crops[cropName]
	local model = Instance.new("Model")
	model.Name = "CropVisual"
	model.WorldPivot = CFrame.new(0, 0, 0)

	local stemHeight = if stage == 1 then 0.85 elseif stage == 2 then 1.65 else 2.45
	local fruitSize = if stage == 1 then 0.68 elseif stage == 2 then 1.2 else 2.05
	local stemColor = GameConfig.Visual.leafDark
	local leafCol = GameConfig.Visual.leaf
	local leafDarkCol = GameConfig.Visual.leafDark
	local baseCol = if mutation == "Normal" then (if crop then crop.color else Color3.new(1, 1, 1)) else mutationColor(mutation)
	local fruitMat = if mutation == "Normal" then Enum.Material.SmoothPlastic else Enum.Material.Glass
	local family = cropFamily(cropName)

	-- Mounded soil collar + tapered smooth cylindrical stalk
	addOrganicCropPart(model, "RootCollar", Vector3.new(1.05, 0.34, 1.05),
		CFrame.new(0, 0.12, 0), GameConfig.Palette.soil, Enum.Material.Ground, Enum.MeshType.Sphere, nil, false)
	addCropPart(model, "Stem", Vector3.new(stemHeight, 0.26, 0.26),
		CFrame.new(0, stemHeight / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		stemColor, Enum.Material.Wood, Enum.PartType.Cylinder, nil, false)

	-- Paired cotyledons make the first growth stage read as a seedling.
	if stage == 1 then
		for idx, side in ipairs({ -1, 1 }) do
			local angle = side * math.rad(28)
			addOrganicCropPart(model, "SeedLeaf" .. tostring(idx), Vector3.new(0.52, 0.12, 0.34),
				CFrame.new(side * 0.2, 0.5, 0) * CFrame.Angles(0, 0, angle),
				if idx == 1 then leafCol else leafDarkCol,
				Enum.Material.Grass, Enum.MeshType.Sphere, nil, false)
		end
	end

	-- Curved smooth botanical leaves on Stage 2+
	if stage >= 2 then
		local leafAngles = if stage == 2 then { 38, 218 } else { -8, 82, 188, 263 }
		for idx, yawDeg in ipairs(leafAngles) do
			local ang = math.rad(yawDeg)
			local dist = 0.50 + (idx % 2) * 0.07
			local leafLength = 0.88 + (idx % 3) * 0.08
			local leafCF = CFrame.new(math.cos(ang) * dist, stemHeight * (0.38 + (idx % 2) * 0.16), math.sin(ang) * dist)
				* CFrame.Angles(0, -ang + math.rad(90), 0) * CFrame.Angles(math.rad(-22 - (idx % 2) * 4), 0, 0)
			addOrganicCropPart(model, "Leaf" .. tostring(idx), Vector3.new(0.48, 0.12, leafLength),
				leafCF, if idx % 2 == 0 then leafDarkCol else leafCol,
				Enum.Material.Grass, Enum.MeshType.Sphere, nil, false)
			-- A thin midrib makes each leaf read as a formed botanical shape
			-- instead of a plain oval; kept shadowless and non-queryable for mobile.
			addOrganicCropPart(model, "LeafMidrib" .. tostring(idx), Vector3.new(0.035, 0.035, 0.62),
				leafCF * CFrame.new(0, 0.075, 0), leafDarkCol,
				Enum.Material.Grass, Enum.MeshType.Sphere, nil, false)
		end
	end

	local crownY = stemHeight + 0.18
	local primaryFruit: BasePart

	if family == "blossom" then
		-- Layered smooth curved botanical rose petals + sepal cup + golden stamen core
		addOrganicCropPart(model, "CalyxCup", Vector3.new(fruitSize * 0.72, 0.34, fruitSize * 0.72),
			CFrame.new(0, crownY, 0), leafDarkCol, Enum.Material.Grass, Enum.MeshType.Sphere, nil, false)
		local pCount = if stage == 1 then 5 else 6
		for i = 1, pCount do
			local ang = (i - 1) * (math.pi * 2 / pCount)
			addOrganicCropPart(model, "OuterPetal" .. tostring(i),
				Vector3.new(fruitSize * 0.56, fruitSize * 0.62, fruitSize * 0.14),
				CFrame.new(math.cos(ang) * fruitSize * 0.36, crownY + fruitSize * 0.24, math.sin(ang) * fruitSize * 0.36)
					* CFrame.Angles(0, -ang + math.rad(90), 0) * CFrame.Angles(math.rad(-48), 0, 0),
				baseCol, fruitMat, Enum.MeshType.Sphere, nil, true)
		end
		if stage >= 2 then
			for i = 1, 5 do
				local ang = (i - 0.5) * (math.pi * 2 / 5)
				addOrganicCropPart(model, "InnerPetal" .. tostring(i),
					Vector3.new(fruitSize * 0.38, fruitSize * 0.52, fruitSize * 0.12),
					CFrame.new(math.cos(ang) * fruitSize * 0.20, crownY + fruitSize * 0.34, math.sin(ang) * fruitSize * 0.20)
						* CFrame.Angles(0, -ang + math.rad(90), 0) * CFrame.Angles(math.rad(-22), 0, 0),
					baseCol, Enum.Material.Neon, Enum.MeshType.Sphere, 0.14, true)
			end
		end
		primaryFruit = addOrganicCropPart(model, "Fruit", Vector3.new(fruitSize * 0.38, fruitSize * 0.38, fruitSize * 0.38),
			CFrame.new(0, crownY + fruitSize * 0.30, 0), GameConfig.Palette.warmGold, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil, true)
	elseif family == "melon" then
		-- Ribbed oblong melon gourd + curled green tendril
		local gourdY = if stage >= 3 then 0.95 else crownY * 0.72
		local rCol = Color3.new(baseCol.R * 0.65, baseCol.G * 0.65, baseCol.B * 0.65)
		primaryFruit = addOrganicCropPart(model, "Fruit", Vector3.new(fruitSize * 1.0, fruitSize * 0.90, fruitSize * 1.0),
			CFrame.new(0, gourdY, 0), baseCol, fruitMat, Enum.MeshType.Sphere, nil, true)
		for r = 1, 3 do
			addOrganicCropPart(model, "MelonRib" .. tostring(r), Vector3.new(fruitSize * 1.06, fruitSize * 0.86, fruitSize * 0.36),
				CFrame.new(0, gourdY, 0) * CFrame.Angles(0, (r - 1) * math.rad(60), 0),
				rCol, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil, true)
		end
		addOrganicCropPart(model, "TendrilCurl", Vector3.new(0.18, 0.52, 0.45),
			CFrame.new(0.2, gourdY + fruitSize * 0.48, 0) * CFrame.Angles(0, 0, math.rad(-22)),
			leafCol, Enum.Material.Grass, Enum.MeshType.Sphere, nil, false)
	elseif family == "starfruit" then
		-- Smooth 5-lobed golden Starfruit
		local starY = crownY + fruitSize * 0.42
		primaryFruit = addOrganicCropPart(model, "Fruit", Vector3.new(fruitSize * 0.56, fruitSize * 0.82, fruitSize * 0.56),
			CFrame.new(0, starY, 0), baseCol, Enum.Material.Neon, Enum.MeshType.Sphere, 0.08, true)
		for p = 1, 5 do
			local ang = (p - 1) * (math.pi * 2 / 5)
			addCropWedge(model, "StarArm" .. tostring(p),
				Vector3.new(fruitSize * 0.24, fruitSize * 0.72, fruitSize * 0.36),
				CFrame.new(math.cos(ang) * fruitSize * 0.28, starY, math.sin(ang) * fruitSize * 0.28)
					* CFrame.Angles(0, -ang + math.rad(90), 0) * CFrame.Angles(math.rad(-75), 0, 0),
				baseCol, Enum.Material.Glass, 0.08, true)
		end
	elseif family == "crystal" then
		-- Faceted 4-sided crystal spires sprouting asymmetrically from basalt cradle
		local spireCount = if stage == 1 then 3 elseif stage == 2 then 5 else 7
		primaryFruit = addCrystalSpireParts(model, "Fruit",
			CFrame.new(0, crownY * 0.45, 0), fruitSize * 0.42, fruitSize * 1.45,
			baseCol, Enum.Material.Glass, 0.08, true)
		for sIdx = 2, spireCount do
			local ang = (sIdx - 2) * (math.pi * 2 / math.max(1, spireCount - 1))
			local h = fruitSize * (0.78 + (sIdx % 2) * 0.32)
			addCrystalSpireParts(model, "CrystalShard" .. tostring(sIdx),
				CFrame.new(math.cos(ang) * fruitSize * 0.34, crownY * 0.45, math.sin(ang) * fruitSize * 0.34)
					* CFrame.Angles(math.sin(ang) * 0.38, -ang, -math.cos(ang) * 0.38),
				fruitSize * 0.26, h, baseCol, Enum.Material.Glass, 0.10, true)
		end
	elseif family == "grape" then
		-- Miniature oak pergola trellis with cascading crystal-orb grape truss
		addCropPart(model, "TrellisPostL", Vector3.new(0.18, stemHeight + 1.2, 0.18),
			CFrame.new(-0.85, (stemHeight + 1.2) / 2, 0), Color3.fromRGB(96, 62, 34), Enum.Material.Wood, nil, nil, false)
		addCropPart(model, "TrellisPostR", Vector3.new(0.18, stemHeight + 1.2, 0.18),
			CFrame.new(0.85, (stemHeight + 1.2) / 2, 0), Color3.fromRGB(96, 62, 34), Enum.Material.Wood, nil, nil, false)
		addCropPart(model, "TrellisCross", Vector3.new(2.0, 0.2, 0.22),
			CFrame.new(0, stemHeight + 1.15, 0), Color3.fromRGB(96, 62, 34), Enum.Material.Wood, nil, nil, false)
		local trussCenterY = stemHeight + 0.45
		primaryFruit = addOrganicCropPart(model, "Fruit", Vector3.new(0.56, 0.56, 0.56),
			CFrame.new(0, trussCenterY + 0.35, 0.28), baseCol, fruitMat, Enum.MeshType.Sphere, nil, true)
		local grapeOffsets = {
			Vector3.new(-0.34, 0.36, 0.28), Vector3.new(0.34, 0.36, 0.28),
			Vector3.new(-0.22, 0.02, 0.34), Vector3.new(0.22, 0.02, 0.34), Vector3.new(0, 0.04, 0.16),
			Vector3.new(-0.14, -0.32, 0.28), Vector3.new(0.14, -0.32, 0.28),
			Vector3.new(0, -0.62, 0.28),
		}
		for gIdx, goff in ipairs(grapeOffsets) do
			if stage >= 2 or gIdx <= 3 then
				addOrganicCropPart(model, "GrapeOrb" .. tostring(gIdx), Vector3.new(0.44, 0.44, 0.44),
					CFrame.new(Vector3.new(0, trussCenterY, 0) + goff * (fruitSize / 1.7)),
					baseCol, if gIdx % 3 == 0 then Enum.Material.Neon else fruitMat, Enum.MeshType.Sphere, nil, true)
			end
		end
	elseif family == "botanical" then
		-- Horned Dragonpeach / Layered Herbal Rosette Whorl
		primaryFruit = addOrganicCropPart(model, "Fruit", Vector3.new(fruitSize * 0.88, fruitSize * 0.96, fruitSize * 0.88),
			CFrame.new(0, crownY + fruitSize * 0.42, 0), baseCol, fruitMat, Enum.MeshType.Sphere, nil, true)
		for b = 1, 5 do
			local ang = (b - 1) * (math.pi * 2 / 5)
			addOrganicCropPart(model, "Bract" .. tostring(b), Vector3.new(0.28, fruitSize * 0.68, 0.14),
				CFrame.new(math.cos(ang) * fruitSize * 0.42, crownY + fruitSize * 0.48, math.sin(ang) * fruitSize * 0.42)
					* CFrame.Angles(0, -ang + math.rad(90), 0) * CFrame.Angles(math.rad(-25), 0, 0),
				leafCol, Enum.Material.Grass, Enum.MeshType.Sphere, nil, false)
		end
	else
		-- Branched Berry Bush Cluster
		local bCount = if stage == 1 then 3 elseif stage == 2 then 5 else 7
		primaryFruit = addOrganicCropPart(model, "Fruit", Vector3.new(fruitSize * 0.50, fruitSize * 0.50, fruitSize * 0.50),
			CFrame.new(0, crownY + 0.35, 0), baseCol, fruitMat, Enum.MeshType.Sphere, nil, true)
		for bIdx = 2, bCount do
			local ang = (bIdx - 2) * (math.pi * 2 / math.max(1, bCount - 1))
			local rad = fruitSize * 0.38
			addOrganicCropPart(model, "Berry" .. tostring(bIdx), Vector3.new(fruitSize * 0.40, fruitSize * 0.40, fruitSize * 0.40),
				CFrame.new(math.cos(ang) * rad, crownY + 0.18 + (bIdx % 2) * 0.24, math.sin(ang) * rad),
				baseCol, fruitMat, Enum.MeshType.Sphere, nil, true)
		end
	end

	if stage == 3 then
		local sparkles = Instance.new("Sparkles")
		sparkles.Name = "RipeSparkles"
		sparkles.SparkleColor = Color3.fromRGB(255, 245, 180)
		sparkles.Parent = primaryFruit

		local pollen = Instance.new("ParticleEmitter")
		pollen.Name = "RipePollen"
		pollen.Color = ColorSequence.new(baseCol, Color3.fromRGB(255, 245, 178))
		pollen.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0) })
		pollen.Rate = 6
		pollen.Lifetime = NumberRange.new(0.8, 1.4)
		pollen.Speed = NumberRange.new(0.6, 1.5)
		pollen.LightEmission = 0.85
		pollen.Parent = primaryFruit

		local light = Instance.new("PointLight")
		light.Color = baseCol
		light.Brightness = 0.9
		light.Range = 10
		light.Shadows = false
		light.Parent = primaryFruit
	end

	return model
end

local function buildRing(plot: Part): (BillboardGui, Frame, TextLabel)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ProgressRing"
	billboard.MaxDistance = 50
	billboard.Size = UDim2.fromOffset(146, 34)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(18, 28, 23)
	frame.BackgroundTransparency = 0.12
	frame.Parent = billboard

	local corner = Instance.new("UICorner", frame)
	corner.CornerRadius = UDim.new(0, 10)

	local stroke = Instance.new("UIStroke", frame)
	stroke.Color = Color3.fromRGB(214, 168, 78)
	stroke.Thickness = 1.5
	stroke.Transparency = 0.25

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0, 0)
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(54, 178, 108)
	fill.Parent = frame

	local fillCorner = Instance.new("UICorner", fill)
	fillCorner.CornerRadius = UDim.new(0, 10)

	local fillGrad = Instance.new("UIGradient", fill)
	fillGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(215, 215, 215)),
	})
	fillGrad.Rotation = 90

	local label = Instance.new("TextLabel")
	label.Name = "Percent"
	label.Text = "0%"
	label.TextScaled = true
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(250, 248, 243)
	label.BackgroundTransparency = 1
	label.ZIndex = 2
	label.Parent = frame
	local pad = Instance.new("UIPadding", label)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)

	billboard.Parent = plot
	return billboard, fill, label
end

local function setFill(state: { fill: Frame?, percent: TextLabel? }, growth: number, watered: boolean)
	if state.fill then
		state.fill.Size = UDim2.fromScale(math.clamp(growth, 0, 1), 1)
	end
	if state.percent then
		if growth >= 1 then
			state.percent.Text = "✓ READY · TAP"
		elseif watered then
			state.percent.Text = "💧 " .. math.floor(growth * 100) .. "%"
		else
			state.percent.Text = math.floor(growth * 100) .. "%"
		end
	end
end

local function spawnWaterSplash(plot: Part)
	for _ = 1, 9 do
		local droplet = Instance.new("Part")
		droplet.Name = "WaterSplash"
		droplet.Shape = Enum.PartType.Ball
		droplet.Size = Vector3.new(0.22, 0.22, 0.22)
		local startX = math.random(-2, 2)
		local startZ = math.random(-2, 2)
		droplet.Position = plot.Position + Vector3.new(startX, plot.Size.Y / 2 + 1.2, startZ)
		droplet.Material = Enum.Material.Neon
		droplet.Color = Color3.fromRGB(120, 200, 255)
		droplet.Transparency = 0.3
		droplet.Anchored = true
		droplet.CanCollide = false
		droplet.Parent = Workspace
		TweenService:Create(
			droplet,
			TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				Position = droplet.Position + Vector3.new(0, -0.8, 0),
				Transparency = 1,
				Size = Vector3.new(0.1, 0.1, 0.1),
			}
		):Play()
		Debris:AddItem(droplet, 0.5)
	end
end

local function spawnHarvestSparkles(plot: Part, color: Color3)
	for _ = 1, 14 do
		local spark = Instance.new("Part")
		spark.Name = "HarvestSpark"
		spark.Shape = Enum.PartType.Ball
		spark.Size = Vector3.new(0.3, 0.3, 0.3)
		local angle = math.random() * math.pi * 2
		local radius = math.random(0.5, 2)
		spark.Position = plot.Position + Vector3.new(
			math.cos(angle) * radius,
			plot.Size.Y / 2 + 1.5,
			math.sin(angle) * radius
		)
		spark.Material = Enum.Material.Neon
		spark.Color = color
		spark.Transparency = 0.2
		spark.Anchored = true
		spark.CanCollide = false
		spark.Parent = Workspace
		local target = spark.Position + Vector3.new(
			math.cos(angle) * 2,
			math.random(3, 7),
			math.sin(angle) * 2
		)
		TweenService:Create(
			spark,
			TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = target, Transparency = 1, Size = Vector3.new(0.1, 0.1, 0.1) }
		):Play()
		Debris:AddItem(spark, 0.75)
	end
	-- A burst of Sparkles on the plot
	local burst = Instance.new("Sparkles")
	burst.Name = "HarvestBurst"
	burst.SparkleColor = color
	burst.Parent = plot
	Debris:AddItem(burst, 0.6)
end

local function spawnPlantBurst(plot: Part)
	for _ = 1, 6 do
		local spark = Instance.new("Part")
		spark.Name = "PlantSpark"
		spark.Shape = Enum.PartType.Ball
		spark.Size = Vector3.new(0.2, 0.2, 0.2)
		spark.Position = plot.Position + Vector3.new(math.random(-1, 1), plot.Size.Y / 2 + 1, math.random(-1, 1))
		spark.Material = Enum.Material.Neon
		spark.Color = Color3.fromRGB(150, 255, 150)
		spark.Transparency = 0.4
		spark.Anchored = true
		spark.CanCollide = false
		spark.Parent = Workspace
		TweenService:Create(
			spark,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = spark.Position + Vector3.new(0, 3, 0), Transparency = 1 }
		):Play()
		Debris:AddItem(spark, 0.55)
	end
end

local function pulseCameraShake(intensity: number, duration: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local started = os.clock()
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local cam = Workspace.CurrentCamera
		local elapsed = os.clock() - started
		if not cam or elapsed >= duration then
			if conn then
				conn:Disconnect()
			end
			return
		end
		local decay = 1 - (elapsed / duration)
		local amp = intensity * decay
		local ox = (math.random() - 0.5) * 2 * amp
		local oy = (math.random() - 0.5) * 2 * amp
		cam.CFrame = cam.CFrame * CFrame.new(ox, oy, 0)
	end)
end

local function flashModelHit(target: Instance, color: Color3)
	local old = target:FindFirstChild("HitFlashHighlight")
	if old then
		old:Destroy()
	end
	local hl = Instance.new("Highlight")
	hl.Name = "HitFlashHighlight"
	hl.Adornee = target
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.FillColor = color
	hl.OutlineColor = Color3.fromRGB(255, 255, 255)
	hl.FillTransparency = 0.28
	hl.OutlineTransparency = 0.1
	hl.Parent = target
	TweenService:Create(
		hl,
		TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ FillTransparency = 1, OutlineTransparency = 1 }
	):Play()
	Debris:AddItem(hl, 0.2)
end

local function spawnMagnetLoot(origin: Vector3, color: Color3, count: number)
	for i = 1, count do
		local orb = Instance.new("Part")
		orb.Name = "MagnetLootOrb"
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(0.42, 0.42, 0.42)
		orb.Material = Enum.Material.Neon
		orb.Color = color
		orb.Anchored = true
		orb.CanCollide = false
		orb.CanTouch = false
		orb.CanQuery = false
		orb.CastShadow = false
		orb.Position = origin
		orb.Parent = Workspace

		local a0 = Instance.new("Attachment", orb)
		a0.Position = Vector3.new(0, 0.14, 0)
		local a1 = Instance.new("Attachment", orb)
		a1.Position = Vector3.new(0, -0.14, 0)
		local trail = Instance.new("Trail", orb)
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = ColorSequence.new(color, Color3.fromRGB(255, 255, 255))
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
		trail.Lifetime = 0.22

		local ang = (i / math.max(1, count)) * math.pi * 2 + math.random() * 0.5
		local burstTarget = origin + Vector3.new(math.cos(ang) * (1.8 + math.random()), 2.4 + math.random() * 1.4, math.sin(ang) * (1.8 + math.random()))
		local burstTime = 0.18
		local flyTime = 0.34 + (i % 3) * 0.04
		local started = os.clock()
		local conn: RBXScriptConnection? = nil
		conn = RunService.Heartbeat:Connect(function()
			if not orb.Parent then
				if conn then
					conn:Disconnect()
				end
				return
			end
			local elapsed = os.clock() - started
			local char = player.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
			local playerPos = if root and root:IsA("BasePart") then root.Position + Vector3.new(0, 1, 0) else burstTarget

			if elapsed < burstTime then
				local t = elapsed / burstTime
				local ease = 1 - (1 - t) * (1 - t)
				orb.Position = origin:Lerp(burstTarget, ease)
			elseif elapsed < (burstTime + flyTime) then
				local t = (elapsed - burstTime) / flyTime
				local ease = t * t
				local mid = burstTarget:Lerp(playerPos, ease)
				local arc = math.sin(t * math.pi) * 1.4
				orb.Position = mid + Vector3.new(0, arc, 0)
				orb.Size = Vector3.new(0.42, 0.42, 0.42) * (1 - t * 0.45)
			else
				if conn then
					conn:Disconnect()
				end
				orb:Destroy()
			end
		end)
		Debris:AddItem(orb, 0.9)
	end
end

local baseToolGrips: { [Tool]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local activeSwingCancel: { [Tool]: number } = setmetatable({}, { __mode = "k" }) :: any

local function playCharacterArmSwing(style: string)
	local char = player.Character
	if not char then return end

	-- Tween equipped Tool.Grip for crisp tactile strike/pour feel
	local tool = char:FindFirstChildWhichIsA("Tool")
	if tool then
		if not baseToolGrips[tool] then
			baseToolGrips[tool] = tool.Grip
		end
		local origGrip = baseToolGrips[tool]
		local token = (activeSwingCancel[tool] or 0) + 1
		activeSwingCancel[tool] = token

		local windCF = origGrip * CFrame.Angles(math.rad(38), 0, math.rad(-14))
		local hitCF = origGrip * CFrame.Angles(math.rad(-72), math.rad(16), math.rad(18))
		if style == "pour" then
			windCF = origGrip * CFrame.Angles(math.rad(14), 0, 0)
			hitCF = origGrip * CFrame.Angles(math.rad(-42), 0, math.rad(-10))
		elseif style == "spin" then
			windCF = origGrip * CFrame.Angles(math.rad(45), math.rad(-45), math.rad(-25))
			hitCF = origGrip * CFrame.Angles(math.rad(-85), math.rad(75), math.rad(32))
		elseif style == "dash" then
			windCF = origGrip * CFrame.Angles(math.rad(-25), math.rad(40), math.rad(-30))
			hitCF = origGrip * CFrame.Angles(math.rad(-25), math.rad(40), math.rad(-30))
		end

		local t1 = TweenService:Create(tool, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Grip = windCF })
		t1:Play()
		t1.Completed:Connect(function()
			if activeSwingCancel[tool] ~= token or not tool.Parent then return end
			local t2 = TweenService:Create(tool, TweenInfo.new(0.11, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Grip = hitCF })
			t2:Play()
			t2.Completed:Connect(function()
				if activeSwingCancel[tool] ~= token or not tool.Parent then return end
				TweenService:Create(tool, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Grip = origGrip }):Play()
			end)
		end)
	end

	-- Tween Character Right Shoulder Motor6D (R15 or R6)
	local upperArm = char:FindFirstChild("RightUpperArm")
	local r15Motor = if upperArm then upperArm:FindFirstChild("RightShoulder") else nil
	local torso = char:FindFirstChild("Torso")
	local r6Motor = if torso then torso:FindFirstChild("Right Shoulder") else nil
	local motor = (if r15Motor and r15Motor:IsA("Motor6D") then r15Motor elseif r6Motor and r6Motor:IsA("Motor6D") then r6Motor else nil) :: Motor6D?
	if motor then
		local baseC0 = motor:GetAttribute("OrigC0")
		if typeof(baseC0) ~= "CFrame" then
			baseC0 = motor.C0
			motor:SetAttribute("OrigC0", baseC0)
		end
		local swingAngle = if style == "pour" then math.rad(35) elseif style == "spin" then math.rad(108) else math.rad(88)
		local origC0 = baseC0 :: CFrame
		local raise = TweenService:Create(motor, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			C0 = origC0 * CFrame.Angles(swingAngle, 0, 0),
		})
		raise:Play()
		raise.Completed:Connect(function()
			if not motor.Parent then return end
			local slash = TweenService:Create(motor, TweenInfo.new(0.11, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				C0 = origC0 * CFrame.Angles(math.rad(-28), 0, math.rad(-12)),
			})
			slash:Play()
			slash.Completed:Connect(function()
				if not motor.Parent then return end
				TweenService:Create(motor, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = origC0 }):Play()
			end)
		end)
	end
end

local function spawnHeldToolActionFx(expectedKind: string, targetPos: Vector3, fallbackColor: Color3, customStyle: string?)
	local animStyle = customStyle or (if expectedKind == "WateringCan" then "pour" else "swing")
	playCharacterArmSwing(animStyle)

	local char = player.Character
	local equippedTool: Tool? = nil
	local originPos = targetPos + Vector3.new(0, 2, 0)
	if char then
		for _, ch in ipairs(char:GetChildren()) do
			if ch:IsA("Tool") then
				equippedTool = ch
				break
			end
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			originPos = root.Position + Vector3.new(0, 1.2, 0)
		end
	end

	local fxColor = fallbackColor
	if equippedTool then
		local glowAttr = equippedTool:GetAttribute("ToolGlow")
		if typeof(glowAttr) == "Color3" then
			fxColor = glowAttr
		end
		local handle = equippedTool:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			originPos = handle.Position
		end
	end

	if expectedKind == "WateringCan" then
		-- Stream glowing water droplets from spout/hand straight to crop soil
		for i = 1, 6 do
			local drop = Instance.new("Part")
			drop.Name = "WaterStreamDrop"
			drop.Shape = Enum.PartType.Ball
			drop.Size = Vector3.new(0.28, 0.28, 0.28)
			drop.Material = Enum.Material.Neon
			drop.Color = fxColor
			drop.Transparency = 0.15
			drop.Anchored = true
			drop.CanCollide = false
			drop.CanTouch = false
			drop.CanQuery = false
			drop.CastShadow = false
			drop.Position = originPos
			drop.Parent = Workspace
			local endPos = targetPos + Vector3.new((math.random() - 0.5) * 2.2, 0.3, (math.random() - 0.5) * 2.2)
			local t = TweenService:Create(
				drop,
				TweenInfo.new(0.24 + i * 0.025, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = endPos, Size = Vector3.new(0.08, 0.08, 0.08), Transparency = 0.9 }
			)
			t:Play()
			Debris:AddItem(drop, 0.42)
		end
	elseif expectedKind == "SkyPickaxe" then
		-- Sharp crystal shards + shock ring bursting out of the ore vein
		local flash = Instance.new("Part")
		flash.Name = "PickImpactRing"
		flash.Shape = Enum.PartType.Cylinder
		flash.Size = Vector3.new(0.18, 0.8, 0.8)
		flash.CFrame = CFrame.new(targetPos) * CFrame.Angles(0, 0, math.rad(90))
		flash.Material = Enum.Material.Neon
		flash.Color = fxColor
		flash.Transparency = 0.2
		flash.Anchored = true
		flash.CanCollide = false
		flash.CanTouch = false
		flash.CanQuery = false
		flash.CastShadow = false
		flash.Parent = Workspace
		TweenService:Create(
			flash,
			TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = Vector3.new(0.08, 5.2, 5.2), Transparency = 1 }
		):Play()
		Debris:AddItem(flash, 0.3)

		for i = 1, 5 do
			local shard = Instance.new("Part")
			shard.Name = "PickImpactShard"
			shard.Size = Vector3.new(0.22, 0.46, 0.22)
			shard.Material = Enum.Material.Neon
			shard.Color = fxColor
			shard.Anchored = true
			shard.CanCollide = false
			shard.CanTouch = false
			shard.CanQuery = false
			shard.CastShadow = false
			shard.CFrame = CFrame.new(targetPos) * CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3)
			shard.Parent = Workspace
			local ang = (i / 5) * math.pi * 2 + math.random() * 0.4
			local outPos = targetPos + Vector3.new(math.cos(ang) * 2.6, 1.4 + math.random() * 1.2, math.sin(ang) * 2.6)
			TweenService:Create(
				shard,
				TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = outPos, Transparency = 1, Size = Vector3.new(0.06, 0.14, 0.06) }
			):Play()
			Debris:AddItem(shard, 0.32)
		end
	elseif expectedKind == "CelestialBlade" then
		-- Sweeping 3D Neon Blade Slash Arc across the Boss hit point
		local dir = (targetPos - originPos)
		local yaw = if dir.Magnitude > 0.1 then math.atan2(-dir.X, -dir.Z) else 0
		local tilt = (math.random() - 0.5) * math.rad(72)
		local slashCF = CFrame.new(targetPos) * CFrame.Angles(0, yaw, tilt)

		local arc = Instance.new("Part")
		arc.Name = "BladeSlashArc"
		arc.Shape = Enum.PartType.Cylinder
		arc.Size = Vector3.new(0.18, 2.2, 2.2)
		arc.CFrame = slashCF * CFrame.Angles(0, 0, math.rad(90))
		arc.Material = Enum.Material.Neon
		arc.Color = fxColor
		arc.Transparency = 0.15
		arc.Anchored = true
		arc.CanCollide = false
		arc.CanTouch = false
		arc.CanQuery = false
		arc.CastShadow = false
		arc.Parent = Workspace
		TweenService:Create(
			arc,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				Size = Vector3.new(0.06, 8.6, 8.6),
				CFrame = slashCF * CFrame.Angles(0, math.rad(38), math.rad(90)),
				Transparency = 1,
			}
		):Play()
		Debris:AddItem(arc, 0.25)
	end
end

local function bouncePlotCrop(plot: Part)
	local state = plotVisuals[plot]
	local cropModel = if state then state.crop else nil
	local scaleValue = if cropModel then cropModel:FindFirstChild("ScaleFactor") else nil
	if scaleValue and scaleValue:IsA("NumberValue") then
		local baseScale = scaleValue.Value
		local up = TweenService:Create(
			scaleValue,
			TweenInfo.new(0.11, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Value = baseScale * 1.14 }
		)
		up.Completed:Connect(function(playbackState: Enum.PlaybackState)
			if playbackState == Enum.PlaybackState.Completed and scaleValue.Parent then
				TweenService:Create(
					scaleValue,
					TweenInfo.new(0.16, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out),
					{ Value = baseScale }
				):Play()
			end
		end)
		up:Play()
	end
end

local function updateVisual(plot: Part, cropName: string?, growth: number, watered: boolean, mutation: string)
	local state = plotVisuals[plot]
	if not state then
		local ring, fill, percent = buildRing(plot)
		state = {
			crop = nil,
			ring = ring,
			fill = fill,
			percent = percent,
			lastMutation = nil,
			lastStage = nil,
			wasWatered = false,
			cropTapProxy = nil,
		}
		plotVisuals[plot] = state
		plot.Destroying:Connect(function()
			local current = plotVisuals[plot]
			if current then
				if current.cropTapProxy then current.cropTapProxy:Destroy() end
				if current.crop then current.crop:Destroy() end
				if current.ring then current.ring:Destroy() end
				plotVisuals[plot] = nil
			end
		end)
	end

	local plotLabel = plot:FindFirstChild("PlotLabel")
	if not cropName then
		if state.crop then
			state.crop:Destroy()
			state.crop = nil
		end
		if state.cropTapProxy then
			state.cropTapProxy:Destroy()
			state.cropTapProxy = nil
		end
		if state.ring then state.ring.Enabled = false end
		if plotLabel and plotLabel:IsA("BillboardGui") then
			plotLabel.Enabled = true
		end
		state.lastStage = nil
		state.lastMutation = nil
		state.wasWatered = false
		setFill(state, 0, false)
		return
	end

	if plotLabel and plotLabel:IsA("BillboardGui") then
		plotLabel.Enabled = false
	end
	if state.ring then state.ring.Enabled = true end
	if watered and not state.wasWatered then
		spawnWaterSplash(plot)
	end
	state.wasWatered = watered

	local targetScale = 0.35 + growth * 0.75
	local stage = if growth < 0.34 then 1 elseif growth < 0.7 then 2 else 3
	local cropModel = state.crop
	local rebuilt = not cropModel or state.lastStage ~= stage
	if rebuilt then
		if cropModel then cropModel:Destroy() end
		if state.cropTapProxy then state.cropTapProxy:Destroy() end
		cropModel = buildCropModel(cropName, mutation, stage)
		cropModel.Parent = plot
		-- Parts are authored around the world origin, so move the whole model up
		-- onto the plot surface before scaling around its pivot.
		cropModel:PivotTo(CFrame.new(plot.Position + Vector3.new(0, plot.Size.Y / 2, 0)))
		local scaleValue = Instance.new("NumberValue")
		scaleValue.Name = "ScaleFactor"
		scaleValue.Value = 0.1
		scaleValue.Changed:Connect(function(value: number)
			if cropModel and cropModel.Parent then
				cropModel:ScaleTo(value)
			end
		end)
		scaleValue.Parent = cropModel
		cropModel:ScaleTo(0.1)
		state.crop = cropModel
		local proxy = Instance.new("Part")
		proxy.Name = "CropTapProxy"
		local tapHeight = if stage == 1 then 1.4 elseif stage == 2 then 2.6 else 4.2
		proxy.Size = Vector3.new(2.2, tapHeight, 2.2)
		proxy.CFrame = plot.CFrame * CFrame.new(0, plot.Size.Y / 2 + tapHeight / 2, 0)
		proxy.Transparency = 1
		proxy.Anchored = true
		proxy.CanCollide = false
		proxy.CanTouch = false
		proxy.CastShadow = false
		proxy.CanQuery = true
		proxy.Parent = plot
		state.cropTapProxy = proxy
		state.lastStage = stage
		local pop = TweenService:Create(
			scaleValue,
			TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Value = targetScale * 1.15 }
		)
		pop.Completed:Connect(function(playbackState: Enum.PlaybackState)
			if playbackState == Enum.PlaybackState.Completed and scaleValue.Parent then
				TweenService:Create(
					scaleValue,
					TweenInfo.new(0.16, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out),
					{ Value = targetScale }
				):Play()
			end
		end)
		pop:Play()
	end

	cropModel = state.crop
	if cropModel then
		local cropCfg = GameConfig.Crops[cropName]
		local fruitColor = if mutation == "Normal"
			then (if cropCfg then cropCfg.color else Color3.new(1, 1, 1))
			else mutationColor(mutation)
		local showFruit = growth >= 0.25
		local mutationChanged = state.lastMutation ~= mutation
		for _, desc in ipairs(cropModel:GetDescendants()) do
			if desc:GetAttribute("IsFruit") == true and desc:IsA("BasePart") then
				desc.Transparency = if not showFruit
					then 1
					elseif desc:GetAttribute("BaseTransparency") ~= nil then (desc:GetAttribute("BaseTransparency") :: number)
					else 0
				if mutationChanged then
					desc.Color = fruitColor
					if mutation == "Galaxy" or mutation == "Golden" then
						desc.Material = Enum.Material.Neon
					end
				end
			elseif mutationChanged and (desc:IsA("PointLight") or desc:IsA("Sparkles")) then
				if desc:IsA("PointLight") then
					desc.Color = fruitColor
				elseif desc:IsA("Sparkles") then
					desc.SparkleColor = fruitColor
				end
			end
		end
		if mutationChanged then
			state.lastMutation = mutation
		end
	end

	local scaleValue = cropModel and cropModel:FindFirstChild("ScaleFactor")
	if not rebuilt and scaleValue and scaleValue:IsA("NumberValue") then
		TweenService:Create(
			scaleValue,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Value = targetScale }
		):Play()
	end

	if state.fill then
		if growth >= 1 then
			state.fill.BackgroundColor3 = Color3.fromRGB(214, 168, 78)
		elseif watered then
			state.fill.BackgroundColor3 = Color3.fromRGB(78, 174, 232)
		else
			state.fill.BackgroundColor3 = Color3.fromRGB(54, 178, 108)
		end
	end
	setFill(state, growth, watered)
end

local function isLocalPlayer(sender: Player?): boolean
	return sender == player
end

local function plotPosition(plotId: any): Vector3?
	if type(plotId) ~= "string" then
		return nil
	end
	local plot = plotPart(plotId)
	if plot then
		return plot.Position
	end
	return nil
end

local function onPlotUpdated(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local plotId = payload.plotId
	if type(plotId) ~= "string" then
		return
	end
	local plot = plotPart(plotId)
	if not plot then
		return
	end
	local cropName = payload.crop
	local growth = payload.growth
	local watered = payload.watered
	local mutation = payload.mutation
	updateVisual(
		plot,
		if type(cropName) == "string" then cropName else nil,
		if type(growth) == "number" then growth else 0,
		watered == true,
		if type(mutation) == "string" then mutation else "Normal"
	)
end

local function bindActionSound(remoteName: string, soundName: string, popupText: string?, popupColor: Color3?)
	local remote = ClientRemotes.Get(remoteName)
	if not remote or not remote:IsA("RemoteEvent") then
		return
	end
	local remoteEvent = remote :: RemoteEvent
	local connection = remoteEvent.OnClientEvent:Connect(function(sender: Player?, plotId: any)
		if not isLocalPlayer(sender) then
			return
		end
		ClientAudio.Play(soundName)
		if popupText and popupColor then
			local position = plotPosition(plotId)
			if position then
				FloatingPopup.SpawnText(position, popupText, popupColor)
			end
		end
	end)
	table.insert(connections, connection)
end

local function pickSeed(): string?
	local selected = player:GetAttribute("SelectedSeed")
	if type(selected) == "string" and (seedInventory[selected] or 0) > 0 then
		return selected
	end
	for _, name in ipairs(GameConfig.CropList) do
		if (seedInventory[name] or 0) > 0 then
			return name
		end
	end
	return nil
end

local function plotFromHit(instance: Instance?): Part?
	local folder = Workspace:FindFirstChild("GardenPlots")
	if not folder or not instance then
		return nil
	end
	local candidate = instance
	while candidate and candidate ~= folder do
		if candidate:IsA("BasePart")
			and (candidate:GetAttribute("IsGardenPlot") == true or candidate.Name:match("^Plot"))
			and candidate.Parent == folder
		then
			return candidate :: Part
		end
		candidate = candidate.Parent
	end
	return nil
end

local function oreNodeFromHit(instance: Instance?): Model?
	local folder = Workspace:FindFirstChild("MiningQuarry")
	if not folder or not instance then
		return nil
	end
	local candidate: Instance? = instance
	while candidate and candidate ~= folder do
		if candidate:IsA("Model") and candidate:GetAttribute("IsOreNode") == true and candidate.Parent == folder then
			return candidate
		end
		candidate = candidate.Parent
	end
	return nil
end

local function bossFromHit(instance: Instance?): Model?
	local folder = Workspace:FindFirstChild("BossArena")
	if not folder or not instance then
		return nil
	end
	local candidate: Instance? = instance
	while candidate and candidate ~= folder do
		if candidate:IsA("Model") and candidate:GetAttribute("IsBoss") == true and candidate.Parent == folder then
			return candidate
		end
		candidate = candidate.Parent
	end
	return nil
end

local function onPlotClick(plot: Part)
	local now = os.clock()
	if (actionCooldown[plot.Name] or 0) > now then
		return
	end
	actionCooldown[plot.Name] = now + ACTION_COOLDOWN

	local crop = plot:GetAttribute("Crop")
	local growth = plot:GetAttribute("Growth") or 0
	local popupPos = plot.Position + Vector3.new(0, 4, 0)

	if crop == nil then
		local seed = pickSeed()
		if not seed then
			ClientAudio.Play("error")
			FloatingPopup.SpawnText(popupPos, "Buy seeds!", Color3.fromRGB(255, 120, 120))
			return
		end
		local remote = ClientRemotes.Get("PlantSeed")
		if remote and remote:IsA("RemoteEvent") then
			(remote :: RemoteEvent):FireServer(plot.Name, seed)
		end
		ClientAudio.PlayCombo("plant", 0.72, 0.98, 6)
		spawnPlantBurst(plot)
		FloatingPopup.SpawnText(popupPos, "Planted!", Color3.fromRGB(150, 255, 150))
	elseif growth < 1 then
		local remote = ClientRemotes.Get("WaterPlant")
		if remote and remote:IsA("RemoteEvent") then
			(remote :: RemoteEvent):FireServer(plot.Name)
		end
		ClientAudio.PlayCombo("water", 0.75, 1.05, 8)
		spawnWaterSplash(plot)
		spawnHeldToolActionFx("WateringCan", plot.Position + Vector3.new(0, 0.8, 0), Color3.fromRGB(92, 220, 255))
		bouncePlotCrop(plot)
		FloatingPopup.SpawnText(popupPos, "+Speed!", Color3.fromRGB(120, 180, 255))
	else
		local remote = ClientRemotes.Get("HarvestPlant")
		if remote and remote:IsA("RemoteEvent") then
			(remote :: RemoteEvent):FireServer(plot.Name)
		end
		ClientAudio.PlayCombo("harvest", 0.8, 0.96, 8)
		spawnHarvestSparkles(plot, Color3.fromRGB(255, 215, 0))
		spawnMagnetLoot(popupPos, Color3.fromRGB(255, 218, 92), 5)
		bouncePlotCrop(plot)
		pulseCameraShake(0.11, 0.11)
		FloatingPopup.SpawnText(popupPos, "+Coins!", Color3.fromRGB(255, 215, 0))
	end
end

local function onInputBegan(input: InputObject, processed: boolean)
	if processed then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local screenPos = if input.UserInputType == Enum.UserInputType.Touch then input.Position else UserInputService:GetMouseLocation()
	local ray = camera:ScreenPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Blacklist
	params.FilterDescendantsInstances = if player.Character then { player.Character } else {}
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 250, params)
	if result then
		local plot = plotFromHit(result.Instance)
		if plot then
			onPlotClick(plot)
			return
		end
		local oreNode = oreNodeFromHit(result.Instance)
		if oreNode and oreNode:GetAttribute("Active") == true then
			local now = os.clock()
			if (actionCooldown["mine_" .. oreNode.Name] or 0) <= now then
				actionCooldown["mine_" .. oreNode.Name] = now + 0.32
				local remote = ClientRemotes.Get("MineOre")
				if remote and remote:IsA("RemoteEvent") then
					(remote :: RemoteEvent):FireServer(oreNode.Name)
				end
				ClientAudio.PlayCombo("harvest", 0.78, 1.05, 6)
				flashModelHit(oreNode, Color3.fromRGB(160, 238, 255))
				spawnHeldToolActionFx("SkyPickaxe", result.Position, Color3.fromRGB(122, 232, 255))
				spawnMagnetLoot(result.Position + Vector3.new(0, 1.2, 0), Color3.fromRGB(130, 232, 255), 3)
				pulseCameraShake(0.16, 0.12)
				FloatingPopup.SpawnText(result.Position + Vector3.new(0, 2.5, 0), "⛏ Hit!", Color3.fromRGB(140, 232, 255))
			end
			return
		end
		local bossModel = bossFromHit(result.Instance)
		if bossModel then
			local now = os.clock()
			if (actionCooldown["boss_atk"] or 0) <= now then
				actionCooldown["boss_atk"] = now + 0.35
				local remote = ClientRemotes.Get("AttackBoss")
				if remote and remote:IsA("RemoteEvent") then
					(remote :: RemoteEvent):FireServer()
				end
				ClientAudio.PlayCombo("combo", 0.85, 1.0, 6)
				flashModelHit(bossModel, Color3.fromRGB(255, 196, 120))
				spawnHeldToolActionFx("CelestialBlade", result.Position, Color3.fromRGB(255, 198, 92))
				pulseCameraShake(0.22, 0.14)
				FloatingPopup.SpawnText(result.Position + Vector3.new(0, 3, 0), "⚔ Slash!", Color3.fromRGB(255, 198, 92))
			end
			return
		end
	end
end

local function onPlayerData(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local data = payload.data
	if type(data) == "table" and type(data.seedInventory) == "table" then
		seedInventory = data.seedInventory
	end
end

local observedPlotFolders: { [Instance]: boolean } = {}

local function watchPlotFolder(plotFolder: Instance)
	if observedPlotFolders[plotFolder] then
		return
	end
	observedPlotFolders[plotFolder] = true

	local function initializePlot(child: Instance)
		if not child:IsA("Part") then
			return
		end
		local cropName = child:GetAttribute("Crop")
		local growth = child:GetAttribute("Growth")
		local mutation = child:GetAttribute("Mutation")
		updateVisual(
			child,
			if type(cropName) == "string" then cropName else nil,
			if type(growth) == "number" then growth else 0,
			child:GetAttribute("Watered") == true,
			if type(mutation) == "string" then mutation else "Normal"
		)
	end

	for _, child in ipairs(plotFolder:GetChildren()) do
		initializePlot(child)
	end
	table.insert(connections, plotFolder.ChildAdded:Connect(initializePlot))
end

function FarmVisuals.Init()
	local plotFolder = Workspace:FindFirstChild("GardenPlots")
	if plotFolder then
		watchPlotFolder(plotFolder)
	end
	table.insert(connections, Workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == "GardenPlots" and child:IsA("Folder") then
			watchPlotFolder(child)
		end
	end))

	local plotRemote = ClientRemotes.Get("PlotUpdated")
	if plotRemote and plotRemote:IsA("RemoteEvent") then
		local connection = (plotRemote :: RemoteEvent).OnClientEvent:Connect(onPlotUpdated)
		table.insert(connections, connection)
	end

	-- Keep the local player's seed inventory current so click-to-plant can
	-- choose which seed to drop into an empty plot.
	local dataRemote = ClientRemotes.Get("PlayerDataUpdated")
	if dataRemote and dataRemote:IsA("RemoteEvent") then
		local connection = (dataRemote :: RemoteEvent).OnClientEvent:Connect(onPlayerData)
		table.insert(connections, connection)
	end

	local getFn = ClientRemotes.Get("GetPlayerData")
	if getFn and getFn:IsA("RemoteFunction") then
		local ok, data = pcall(function()
			return (getFn :: RemoteFunction):InvokeServer()
		end)
		if ok and type(data) == "table" and type(data.seedInventory) == "table" then
			seedInventory = data.seedInventory
		end
	end

	-- Click / tap a plot to plant, water, or harvest (action auto-chosen by plot state).
	table.insert(connections, UserInputService.InputBegan:Connect(onInputBegan))

	-- Bind LocalToolAnim signal so HUD hotkeys ([F]/[Q]/[R]/[C]) trigger tool swing + slash VFX
	local animSignal = Instance.new("BindableEvent")
	animSignal.Name = "LocalToolAnim"
	animSignal.Parent = player
	table.insert(connections, animSignal.Event:Connect(function(kind: string, style: string?)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local forward = if root and root:IsA("BasePart") then (root.Position + root.CFrame.LookVector * 7) else Vector3.zero
		local color = if style == "spin" then Color3.fromRGB(120, 240, 255) elseif style == "dash" then Color3.fromRGB(140, 245, 255) else Color3.fromRGB(255, 198, 92)
		if style == "dash" then
			playCharacterArmSwing("dash")
			return
		end
		spawnHeldToolActionFx(kind or "CelestialBlade", forward, color, style or "swing")
	end))

	-- Swing equipped tools cleanly whenever activated in Roblox
	local hookedTools: { [Tool]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local function watchCharacterTools(char: Model)
		local function hookTool(inst: Instance)
			if not inst:IsA("Tool") or hookedTools[inst] then return end
			hookedTools[inst] = true
			inst.Activated:Connect(function()
				local kind = tostring(inst:GetAttribute("ToolKind") or "CelestialBlade")
				local style = if kind == "WateringCan" then "pour" else "swing"
				playCharacterArmSwing(style)
				if kind == "CelestialBlade" then
					local bossFolder = Workspace:FindFirstChild("BossArena")
					local boss = if bossFolder then bossFolder:FindFirstChild("SkyBoss") else nil
					local bRoot = if boss then boss.PrimaryPart else nil
					local pRoot = char:FindFirstChild("HumanoidRootPart")
					if bRoot and pRoot and pRoot:IsA("BasePart") and (bRoot.Position - pRoot.Position).Magnitude <= 38 then
						local now = os.clock()
						if (actionCooldown["boss_atk"] or 0) <= now then
							actionCooldown["boss_atk"] = now + 0.35
							local remote = ClientRemotes.Get("AttackBoss")
							if remote and remote:IsA("RemoteEvent") then
								(remote :: RemoteEvent):FireServer()
							end
							ClientAudio.PlayCombo("combo", 0.85, 1.0, 6)
							spawnHeldToolActionFx("CelestialBlade", bRoot.Position, Color3.fromRGB(255, 198, 92), "swing")
						end
					end
				end
			end)
		end
		for _, ch in ipairs(char:GetChildren()) do
			hookTool(ch)
		end
		table.insert(connections, char.ChildAdded:Connect(hookTool))
	end
	if player.Character then
		watchCharacterTools(player.Character)
	end
	table.insert(connections, player.CharacterAdded:Connect(watchCharacterTools))

	-- Tactile hover highlight on PC/mouse for plots, crystal ore veins, and bosses.
	if UserInputService.MouseEnabled then
		local hoverHighlight = Instance.new("Highlight")
		hoverHighlight.Name = "TargetHoverHighlight"
		hoverHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
		hoverHighlight.FillTransparency = 0.8
		hoverHighlight.OutlineTransparency = 0.15
		hoverHighlight.Enabled = false
		hoverHighlight.Parent = Workspace

		local lastHoverCheck = 0
		table.insert(connections, RunService.RenderStepped:Connect(function()
			local now = os.clock()
			if (now - lastHoverCheck) < 0.06 then
				return
			end
			lastHoverCheck = now

			local camera = Workspace.CurrentCamera
			if not camera then
				hoverHighlight.Enabled = false
				hoverHighlight.Adornee = nil
				return
			end
			local mousePos = UserInputService:GetMouseLocation()
			local ray = camera:ScreenPointToRay(mousePos.X, mousePos.Y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Blacklist
			params.FilterDescendantsInstances = if player.Character then { player.Character } else {}
			local result = Workspace:Raycast(ray.Origin, ray.Direction * 180, params)
			if result then
				local plot = plotFromHit(result.Instance)
				if plot then
					local growth = plot:GetAttribute("Growth")
					local isRipe = type(growth) == "number" and growth >= 1
					hoverHighlight.OutlineColor = if isRipe then Color3.fromRGB(255, 218, 92) else Color3.fromRGB(130, 238, 165)
					hoverHighlight.FillColor = hoverHighlight.OutlineColor
					hoverHighlight.Adornee = plot
					hoverHighlight.Enabled = true
					return
				end
				local oreNode = oreNodeFromHit(result.Instance)
				if oreNode and oreNode:GetAttribute("Active") == true then
					hoverHighlight.OutlineColor = Color3.fromRGB(120, 228, 255)
					hoverHighlight.FillColor = hoverHighlight.OutlineColor
					hoverHighlight.Adornee = oreNode
					hoverHighlight.Enabled = true
					return
				end
				local bossModel = bossFromHit(result.Instance)
				if bossModel then
					hoverHighlight.OutlineColor = Color3.fromRGB(255, 145, 92)
					hoverHighlight.FillColor = hoverHighlight.OutlineColor
					hoverHighlight.Adornee = bossModel
					hoverHighlight.Enabled = true
					return
				end
			end
			hoverHighlight.Enabled = false
			hoverHighlight.Adornee = nil
		end))
	end
end

FarmVisuals.Init()
