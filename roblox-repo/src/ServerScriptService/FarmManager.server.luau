--!strict
-- ServerScriptService/FarmManager.server.luau
-- The farming loop: garden plots on the shared island, planting, watering,
-- continuous growth, harvesting with mutation multipliers, tool upgrades,
-- and the physical crop pickups that feed the delivery cart.

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local TeamSessionManager = require(script.Parent:WaitForChild("TeamSessionManager"))
local WeatherManager = require(script.Parent:WaitForChild("WeatherManager"))

local FarmManager = {}

export type PlotState = {
	part: Part,
	crop: string?,
	growth: number,
	watered: boolean,
	mutation: string,
}

local plots: { [string]: PlotState } = {}
local lastSync: { [string]: number } = {}
local lastWeatherType = "None"
local initialized = false
local playerBuffs: { [Player]: { doublePayout: number?, luckBoost: number?, harvestFever: number? } } = {}
local consumableCooldowns: { [Player]: { [string]: number } } = {}

local function getPlayerCoinMultiplier(player: Player): number
	local b = playerBuffs[player]
	if not b then return 1 end
	local now = Workspace:GetServerTimeNow()
	local mult = 1
	if b.doublePayout and b.doublePayout > now then mult *= 2 end
	if b.harvestFever and b.harvestFever > now then mult *= 3 end
	return mult
end

local function hasLuckBoost(player: Player): boolean
	local b = playerBuffs[player]
	if not b or not b.luckBoost then return false end
	return b.luckBoost > Workspace:GetServerTimeNow()
end

local function notify(player: Player?, message: string, kind: string)
	local event = RemoteManager.GetEvent("Notify")
	if event then
		if player then
			event:FireClient(player, message, kind)
		else
			event:FireAllClients(message, kind)
		end
	end
end

local function characterRoot(player: Player): BasePart?
	local character = player.Character
	if not character then return nil end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then return root end
	return nil
end

local function withinDistance(player: Player, target: BasePart, maxDist: number): boolean
	local root = characterRoot(player)
	if not root then return false end
	return (root.Position - target.Position).Magnitude <= maxDist
end

-- force=true always sends; force=false throttles to once per 0.15s per plot
local function syncPlot(plot: PlotState, force: boolean?)
	local id = plot.part.Name
	local now = Workspace:GetServerTimeNow()
	if not force and now - (lastSync[id] or 0) < 0.15 then
		return
	end
	lastSync[id] = now
	plot.part:SetAttribute("Crop",     plot.crop)
	plot.part:SetAttribute("Growth",   plot.growth)
	plot.part:SetAttribute("Watered",  plot.watered)
	plot.part:SetAttribute("Mutation", plot.mutation)
	if plot.watered then
		plot.part.Material = Enum.Material.Mud
		plot.part.Color    = GameConfig.Visual.soilDark
	else
		plot.part.Material = Enum.Material.Ground
		plot.part.Color    = GameConfig.Visual.soil
	end
	local event = RemoteManager.GetEvent("PlotUpdated")
	if event then
		event:FireAllClients({
			plotId   = id,
			crop     = plot.crop,
			growth   = plot.growth,
			watered  = plot.watered,
			mutation = plot.mutation,
		})
	end
end

-- ── World builder ────────────────────────────────────────────────────────────

local function buildDecorPart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance,
	shape: Enum.PartType?,
	canCollide: boolean
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	if shape then p.Shape = shape end
	p.Anchored = true
	p.CanCollide = canCollide
	p.Parent = parent
	return p
end

local function buildTree(parent: Instance, x: number, z: number, topY: number, scale: number)
	local top = topY
	-- Root flare collar + tapered trunk with textured Wood material
	buildDecorPart("RootFlare", Vector3.new(2.4 * scale, 1.2 * scale, 2.4 * scale),
		CFrame.new(x, top + 0.55 * scale, z), GameConfig.Visual.bark,
		Enum.Material.Wood, parent, nil, true)
	buildDecorPart("Trunk", Vector3.new(1.5 * scale, 8.2 * scale, 1.5 * scale),
		CFrame.new(x, top + 4.1 * scale, z), GameConfig.Visual.bark,
		Enum.Material.Wood, parent, nil, true)
	-- Layered Grass foliage clusters for rich botanical silhouette
	for idx, offset in ipairs({
		Vector3.new(0, 8.2 * scale, 0),
		Vector3.new(2.2 * scale, 7.6 * scale, 0.7 * scale),
		Vector3.new(-2.2 * scale, 7.6 * scale, 0.7 * scale),
		Vector3.new(0.6 * scale, 7.3 * scale, 2.1 * scale),
		Vector3.new(-0.6 * scale, 7.3 * scale, -2.1 * scale),
		Vector3.new(0, 9.8 * scale, 0),
	}) do
		local r = (if idx == 6 then 3.1 else 3.6) * scale
		buildDecorPart("Canopy", Vector3.new(r, r * 0.92, r),
			CFrame.new(x + offset.X, top + offset.Y, z + offset.Z),
			if idx % 2 == 0 then GameConfig.Visual.leafDark else GameConfig.Visual.leaf,
			Enum.Material.Grass, parent, Enum.PartType.Ball, false)
	end
end

local function buildFlowerPatch(parent: Instance, x: number, z: number, topY: number)
	local flowerColors = { GameConfig.Visual.flowerPink, GameConfig.Visual.flowerYellow, GameConfig.Visual.flowerWhite, GameConfig.Visual.blush }
	-- Low stone bed border ring
	buildDecorPart("FlowerBedSoil", Vector3.new(0.28, 4.2, 4.2),
		CFrame.new(x, topY + 0.14, z), GameConfig.Visual.soilDark,
		Enum.Material.Ground, parent, Enum.PartType.Cylinder, false).CFrame =
		CFrame.new(x, topY + 0.14, z) * CFrame.Angles(0, 0, math.rad(90))
	for _, offset in ipairs({
		Vector3.new(0, 0, 0), Vector3.new(1.3, 0, 0.5), Vector3.new(-1.3, 0, 0.6),
		Vector3.new(0.7, 0, -1.3), Vector3.new(-0.7, 0, -1.1),
	}) do
		buildDecorPart("Stem", Vector3.new(0.18, 0.9, 0.18),
			CFrame.new(x + offset.X, topY + 0.55, z + offset.Z),
			GameConfig.Visual.leafDark, Enum.Material.Grass, parent, nil, false)
		buildDecorPart("Bloom", Vector3.new(0.75, 0.55, 0.75),
			CFrame.new(x + offset.X, topY + 1.1, z + offset.Z),
			flowerColors[math.random(1, #flowerColors)],
			Enum.Material.SmoothPlastic, parent, Enum.PartType.Ball, false)
	end
end

local function buildBush(parent: Instance, x: number, z: number, topY: number, scale: number)
	for idx, offset in ipairs({
		Vector3.new(0, 0.3 * scale, 0), Vector3.new(1.5 * scale, 0, 0.4 * scale),
		Vector3.new(-1.5 * scale, 0, 0.4 * scale), Vector3.new(0, 0, 1.5 * scale),
	}) do
		buildDecorPart("Bush", Vector3.new(2.3 * scale, 1.9 * scale, 2.3 * scale),
			CFrame.new(x + offset.X, topY + 0.9 * scale + offset.Y, z + offset.Z),
			if idx % 2 == 0 then GameConfig.Visual.leafDark else GameConfig.Visual.leaf,
			Enum.Material.Grass, parent, Enum.PartType.Ball, false)
	end
end

local function buildLanternPost(parent: Instance, x: number, z: number, topY: number)
	buildDecorPart("LanternPlinth", Vector3.new(1.1, 0.6, 1.1),
		CFrame.new(x, topY + 0.3, z), GameConfig.Visual.stoneDark,
		Enum.Material.Slate, parent, nil, true)
	buildDecorPart("LanternShaft", Vector3.new(0.32, 6.2, 0.32),
		CFrame.new(x, topY + 3.7, z), GameConfig.Visual.metalDark,
		Enum.Material.Metal, parent, nil, true)
	buildDecorPart("LanternCollar", Vector3.new(0.55, 0.35, 0.55),
		CFrame.new(x, topY + 6.7, z), GameConfig.Visual.gold,
		Enum.Material.Metal, parent, nil, false)
	local bulb = buildDecorPart("LanternGlobe", Vector3.new(0.95, 1.05, 0.95),
		CFrame.new(x, topY + 7.4, z), Color3.fromRGB(255, 226, 160),
		Enum.Material.Neon, parent, Enum.PartType.Ball, false)
	bulb.Transparency = 0.08
	buildDecorPart("LanternCap", Vector3.new(1.15, 0.3, 1.15),
		CFrame.new(x, topY + 8.0, z), GameConfig.Visual.metalDark,
		Enum.Material.Metal, parent, nil, false)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 222, 160)
	light.Brightness = 1.25
	light.Range = 24
	light.Shadows = false
	light.Parent = bulb
end

local function addFramedSign(parent: Part, title: string, subtitle: string?, faceNormal: Enum.NormalId)
	local gui = Instance.new("SurfaceGui")
	gui.Face = faceNormal
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 48
	gui.Parent = parent

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(20, 34, 26)
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local pad = Instance.new("UIPadding", bg)
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)

	local stroke = Instance.new("UIStroke", bg)
	stroke.Color = GameConfig.Visual.gold
	stroke.Thickness = 4
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local lbl = Instance.new("TextLabel")
	lbl.Size = if subtitle then UDim2.new(1, 0, 0.62, 0) else UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = title
	lbl.TextColor3 = GameConfig.Visual.cream
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = bg

	if subtitle then
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, 0, 0.36, 0)
		sub.Position = UDim2.new(0, 0, 0.64, 0)
		sub.BackgroundTransparency = 1
		sub.Text = subtitle
		sub.TextColor3 = GameConfig.Visual.gold
		sub.Font = Enum.Font.GothamMedium
		sub.TextScaled = true
		sub.Parent = bg
	end
end

local function ensureIsland()
	-- Remove any stale island from previous sessions so we always get a fresh one
	local old = Workspace:FindFirstChild("SkyIsland")
	if old then old:Destroy() end
	local oldDecor = Workspace:FindFirstChild("GreenhouseDecor")
	if oldDecor then oldDecor:Destroy() end
	local decor = Instance.new("Folder")
	decor.Name = "GreenhouseDecor"
	decor.Parent = Workspace

	local topY = GameConfig.World.islandTopY
	local half = GameConfig.World.islandSize / 2

	-- Main lush Grass island body + stepped slate/cliff under-island tiers
	local island = Instance.new("Part")
	island.Name       = "SkyIsland"
	island.Size       = Vector3.new(GameConfig.World.islandSize, 8, GameConfig.World.islandSize)
	island.Position   = Vector3.new(0, topY - 4, 0)
	island.Material   = Enum.Material.Grass
	island.Color      = GameConfig.Visual.grass
	island.Anchored   = true
	island.CanCollide = true
	island.Parent     = Workspace

	buildDecorPart("UnderCliffUpper", Vector3.new(GameConfig.World.islandSize - 12, 8, GameConfig.World.islandSize - 12),
		CFrame.new(0, topY - 12, 0), GameConfig.Visual.stoneDark,
		Enum.Material.Slate, decor, nil, false)
	buildDecorPart("UnderCliffLower", Vector3.new(GameConfig.World.islandSize - 40, 8, GameConfig.World.islandSize - 40),
		CFrame.new(0, topY - 20, 0), GameConfig.Visual.soilDark,
		Enum.Material.Slate, decor, nil, false)

	-- Botanical lawn variation patch
	local patch = Instance.new("Part")
	patch.Name = "GrassPatch"
	patch.Size = Vector3.new(54, 8.1, 54)
	patch.Position = Vector3.new(-22, topY - 3.98, 12)
	patch.Material = Enum.Material.Grass
	patch.Color = GameConfig.Visual.grassDark
	patch.Anchored = true
	patch.CanCollide = false
	patch.Transparency = 0.25
	patch.Parent = decor

	-- Architectural stone balustrade & pier ring around the island edge
	for index = 1, 56 do
		local angle = (index - 1) * (math.pi * 2 / 56)
		local radius = half - 2
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		local isPier = (index % 7 == 0)
		local sz = if isPier then 3.8 else 2.8
		local h = if isPier then 2.4 else 1.4
		buildDecorPart("BorderStone" .. tostring(index),
			Vector3.new(sz, h, sz),
			CFrame.new(x, topY + h / 2, z) * CFrame.Angles(0, -angle, 0),
			if isPier then GameConfig.Visual.stoneDark else GameConfig.Visual.stone,
			if isPier then Enum.Material.Slate else Enum.Material.Cobblestone, decor, nil, true)
		if isPier then
			buildDecorPart("PierCap" .. tostring(index),
				Vector3.new(sz + 0.4, 0.35, sz + 0.4),
				CFrame.new(x, topY + h + 0.17, z) * CFrame.Angles(0, -angle, 0),
				GameConfig.Visual.gold, Enum.Material.Metal, decor, nil, false)
		end
	end

	-- Stepped Spawn Plaza (Slate outer curb + Cobblestone courtyard + brass inlay ring)
	local plazaOuter = Instance.new("Part")
	plazaOuter.Name = "SpawnPlazaRim"
	plazaOuter.Shape = Enum.PartType.Cylinder
	plazaOuter.Size = Vector3.new(0.7, 20, 20)
	plazaOuter.CFrame = CFrame.new(0, topY + 0.25, 0) * CFrame.Angles(0, 0, math.rad(90))
	plazaOuter.Material = Enum.Material.Slate
	plazaOuter.Color = GameConfig.Visual.stoneDark
	plazaOuter.Anchored = true
	plazaOuter.CanCollide = true
	plazaOuter.Parent = decor

	local plaza = Instance.new("Part")
	plaza.Name = "SpawnPlaza"
	plaza.Shape = Enum.PartType.Cylinder
	plaza.Size = Vector3.new(0.85, 17.6, 17.6)
	plaza.CFrame = CFrame.new(0, topY + 0.3, 0) * CFrame.Angles(0, 0, math.rad(90))
	plaza.Material = Enum.Material.Cobblestone
	plaza.Color = GameConfig.Visual.stone
	plaza.Anchored = true
	plaza.CanCollide = true
	plaza.Parent = decor

	local centerRing = Instance.new("Part")
	centerRing.Name = "SpawnAccent"
	centerRing.Shape = Enum.PartType.Cylinder
	centerRing.Size = Vector3.new(0.18, 8.6, 8.6)
	centerRing.CFrame = CFrame.new(0, topY + 0.72, 0) * CFrame.Angles(0, 0, math.rad(90))
	centerRing.Material = Enum.Material.Metal
	centerRing.Color = GameConfig.Visual.gold
	centerRing.Anchored = true
	centerRing.CanCollide = false
	centerRing.Parent = decor

	local centerMedallion = Instance.new("Part")
	centerMedallion.Name = "SpawnMedallion"
	centerMedallion.Shape = Enum.PartType.Cylinder
	centerMedallion.Size = Vector3.new(0.22, 6.8, 6.8)
	centerMedallion.CFrame = CFrame.new(0, topY + 0.74, 0) * CFrame.Angles(0, 0, math.rad(90))
	centerMedallion.Material = Enum.Material.Slate
	centerMedallion.Color = GameConfig.Visual.metalDark
	centerMedallion.Anchored = true
	centerMedallion.CanCollide = false
	centerMedallion.Parent = decor

	-- Continuous cobblestone garden walkway: north entry -> twin conservatory aisles (X = ±9) -> plaza -> stalls
	buildDecorPart("NorthEntryWalkway", Vector3.new(7.2, 0.35, 30),
		CFrame.new(0, topY + 0.18, -54), GameConfig.Visual.stone,
		Enum.Material.Cobblestone, decor, nil, true)
	buildDecorPart("NorthAisleCrossbar", Vector3.new(24, 0.35, 5.2),
		CFrame.new(0, topY + 0.18, -39.5), GameConfig.Visual.stone,
		Enum.Material.Cobblestone, decor, nil, true)
	for _, aisleX in ipairs({ -9, 9 }) do
		buildDecorPart("ConservatoryAisle", Vector3.new(4.8, 0.35, 36),
			CFrame.new(aisleX, topY + 0.18, -22), GameConfig.Visual.stone,
			Enum.Material.Cobblestone, decor, nil, true)
	end
	buildDecorPart("SouthAisleCrossbar", Vector3.new(24, 0.35, 5.2),
		CFrame.new(0, topY + 0.18, -6.5), GameConfig.Visual.stone,
		Enum.Material.Cobblestone, decor, nil, true)
	for _, zPos in ipairs({ 9, 13 }) do
		buildDecorPart("PathStone" .. tostring(zPos), Vector3.new(6.2, 0.38, 3.2),
			CFrame.new(0, topY + 0.2, zPos),
			if zPos % 2 == 0 then GameConfig.Visual.stoneDark else GameConfig.Visual.stone,
			Enum.Material.Cobblestone, decor, nil, true)
	end

	-- East-West cross avenue toward Seed Stall & Upgrade Stand
	buildDecorPart("StallAvenue", Vector3.new(34, 0.32, 5.2),
		CFrame.new(0, topY + 0.16, 0), GameConfig.Visual.stone,
		Enum.Material.Cobblestone, decor, nil, true)

	-- Architectural Lantern Posts along the walkways
	for _, lp in ipairs({
		Vector3.new(-7, 0, -45), Vector3.new(7, 0, -45),
		Vector3.new(-11, 0, -6), Vector3.new(11, 0, -6),
		Vector3.new(-11, 0, 8), Vector3.new(11, 0, 8),
	}) do
		buildLanternPost(decor, lp.X, lp.Z, topY)
	end

	-- Grand Botanical Conservatory Welcome Arch at Z = -64 (north bridge entrance)
	for _, x in ipairs({ -5.2, 5.2 }) do
		buildDecorPart("WelcomePlinth", Vector3.new(1.8, 1.2, 1.8),
			CFrame.new(x, topY + 0.6, -64), GameConfig.Visual.stoneDark,
			Enum.Material.Slate, decor, nil, true)
		buildDecorPart("WelcomePillar", Vector3.new(1.0, 6.6, 1.0),
			CFrame.new(x, topY + 4.5, -64), GameConfig.Visual.woodDark,
			Enum.Material.WoodPlanks, decor, nil, true)
		buildDecorPart("WelcomeBrassCollar", Vector3.new(1.25, 0.35, 1.25),
			CFrame.new(x, topY + 7.6, -64), GameConfig.Visual.gold,
			Enum.Material.Metal, decor, nil, false)
	end
	buildDecorPart("WelcomeHeader", Vector3.new(12.4, 1.1, 1.4),
		CFrame.new(0, topY + 8.3, -64), GameConfig.Visual.woodDark,
		Enum.Material.WoodPlanks, decor, nil, true)
	buildDecorPart("WelcomeHeaderCap", Vector3.new(13.0, 0.4, 1.8),
		CFrame.new(0, topY + 9.0, -64), GameConfig.Visual.metalDark,
		Enum.Material.Metal, decor, nil, false)
	local welcomeSign = buildDecorPart("WelcomeSign", Vector3.new(9.6, 2.3, 1.55),
		CFrame.new(0, topY + 8.2, -64), Color3.fromRGB(20, 34, 26),
		Enum.Material.Slate, decor, nil, false)
	addFramedSign(welcomeSign, "CO-OP SKY GREENHOUSE", "BOTANICAL CONSERVATORY", Enum.NormalId.Front)
	addFramedSign(welcomeSign, "CO-OP SKY GREENHOUSE", "BOTANICAL CONSERVATORY", Enum.NormalId.Back)

	-- Decorative trees around the island edge
	buildTree(decor, -55, -42, topY, 1.15)
	buildTree(decor, 55, -44, topY, 1.05)
	buildTree(decor, -50, 44, topY, 1.2)
	buildTree(decor, 52, 46, topY, 1.1)
	buildTree(decor, 0, -54, topY, 0.95)

	-- Bushes, flower beds, and teak conservatory garden benches
	buildBush(decor, -30, -10, topY, 1.0)
	buildBush(decor, 32, 8, topY, 1.1)
	buildFlowerPatch(decor, -28, 20, topY)
	buildFlowerPatch(decor, 30, -18, topY)
	buildFlowerPatch(decor, -12, 34, topY)
	buildFlowerPatch(decor, 12, 34, topY)
	for _, bz in ipairs({ -11, 11 }) do
		for _, side in ipairs({ -1, 1 }) do
			local bx = side * 14
			buildDecorPart("BenchSeat", Vector3.new(4.2, 0.35, 1.6),
				CFrame.new(bx, topY + 1.35, bz), GameConfig.Visual.wood, Enum.Material.WoodPlanks, decor, nil, true)
			buildDecorPart("BenchBack", Vector3.new(4.2, 1.1, 0.28),
				CFrame.new(bx, topY + 2.0, bz + (if bz < 0 then -0.68 else 0.68)), GameConfig.Visual.woodDark, Enum.Material.Wood, decor, nil, true)
			for _, lx in ipairs({ -1.7, 1.7 }) do
				buildDecorPart("BenchLeg", Vector3.new(0.35, 1.25, 1.3),
					CFrame.new(bx + lx, topY + 0.62, bz), GameConfig.Visual.metalDark, Enum.Material.Metal, decor, nil, true)
			end
		end
	end

	-- Soft sky clouds tucked neatly beneath the rock cliffs
	local cloudPositions = {
		Vector3.new(-50, topY - 14, -44),
		Vector3.new(52, topY - 16, -46),
		Vector3.new(-52, topY - 12, 46),
		Vector3.new(54, topY - 14, 44),
		Vector3.new(-38, topY - 18, 58),
		Vector3.new(40, topY - 17, 58),
		Vector3.new(0, topY - 22, -48),
	}
	for index, position in ipairs(cloudPositions) do
		local cloud = Instance.new("Part")
		cloud.Name = "IslandCloud" .. tostring(index)
		cloud.Shape = Enum.PartType.Ball
		cloud.Size = Vector3.new(28, 12, 22)
		cloud.Position = position
		cloud.Material = Enum.Material.SmoothPlastic
		cloud.Color = if index % 2 == 0 then GameConfig.Visual.cloud else GameConfig.Visual.cream
		cloud.Transparency = 0.08
		cloud.Anchored = true
		cloud.CanCollide = false
		cloud.Parent = decor
	end

	-- ── Atmosphere: applied from ONE source of truth ─────────────────────────
	-- All numbers come from GameConfig.GetAtmosphere() so this file, the client
	-- weather visuals and any future script never fight over Lighting again.
	local sky_state = GameConfig.GetAtmosphere("DefaultSky")

	Lighting.Brightness = sky_state.brightness
	Lighting.Ambient = sky_state.ambient
	Lighting.OutdoorAmbient = sky_state.outdoorAmbient
	Lighting.ColorShift_Top = sky_state.colorShiftTop
	Lighting.ClockTime = sky_state.clockTime
	Lighting.GeographicLatitude = GameConfig.Visual.lighting.geographicLatitude
	Lighting.ShadowSoftness = sky_state.shadowSoftness
	Lighting.EnvironmentDiffuseScale = sky_state.environmentDiffuse
	Lighting.EnvironmentSpecularScale = sky_state.environmentSpecular
	Lighting.GlobalShadows = true
	Lighting.FogColor = sky_state.fogColor
	Lighting.FogStart = sky_state.fogStart
	Lighting.FogEnd = sky_state.fogEnd

	-- Helper: find-or-create a Lighting child of the given class by name.
	local function ensureEffect(name: string, className: string): Instance
		local existing = Lighting:FindFirstChild(name)
		if existing and existing.ClassName == className then
			return existing
		elseif existing then
			existing:Destroy()
		end
		local created = Instance.new(className)
		created.Name = name
		created.Parent = Lighting
		return created
	end

	local sky = ensureEffect("CozySky", "Sky") :: Sky
	sky.SunAngularSize = sky_state.sky.sunAngularSize
	sky.MoonAngularSize = sky_state.sky.moonAngularSize
	sky.StarCount = sky_state.sky.starCount

	local bloom = ensureEffect("CozyBloom", "BloomEffect") :: BloomEffect
	bloom.Intensity = sky_state.bloom.intensity
	bloom.Size = sky_state.bloom.size
	bloom.Threshold = sky_state.bloom.threshold

	local sunRays = ensureEffect("CozySunRays", "SunRaysEffect") :: SunRaysEffect
	sunRays.Intensity = sky_state.sunRays.intensity
	sunRays.Spread = sky_state.sunRays.spread

	local cc = ensureEffect("CozyColor", "ColorCorrectionEffect") :: ColorCorrectionEffect
	cc.Brightness = sky_state.colorCorrection.brightness
	cc.Contrast = sky_state.colorCorrection.contrast
	cc.Saturation = sky_state.colorCorrection.saturation
	cc.TintColor = sky_state.colorCorrection.tint

	local dof = ensureEffect("CozyDOF", "DepthOfFieldEffect") :: DepthOfFieldEffect
	dof.FarIntensity = sky_state.depthOfField.farIntensity
	dof.NearIntensity = sky_state.depthOfField.nearIntensity
	dof.FocusDistance = sky_state.depthOfField.focusDistance
	dof.InFocusRadius = sky_state.depthOfField.inFocusRadius

	local atmosphere = ensureEffect("CozyAtmosphere", "Atmosphere") :: Atmosphere
	atmosphere.Density = sky_state.atmosphere.density
	atmosphere.Offset = sky_state.atmosphere.offset
	atmosphere.Glare = sky_state.atmosphere.glare
	atmosphere.Haze = sky_state.atmosphere.haze
	atmosphere.Color = sky_state.atmosphere.color
	atmosphere.Decay = sky_state.atmosphere.decay

	-- Move or create the SpawnLocation in the World Lobby (invisible under TeamSpawn medallion)
	local spawn = Workspace:FindFirstChild("SpawnLocation")
	if spawn and spawn:IsA("SpawnLocation") then
		spawn.Position = GameConfig.World.lobbySpawn
		spawn.Anchored = true
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.Duration = 0
		for _, child in ipairs(spawn:GetChildren()) do
			if child:IsA("Decal") then child:Destroy() end
		end
	else
		local s = Instance.new("SpawnLocation")
		s.Name      = "SpawnLocation"
		s.Size      = Vector3.new(6, 1, 6)
		s.Position  = GameConfig.World.lobbySpawn
		s.Anchored  = true
		s.Neutral   = true
		s.Transparency = 1
		s.CanCollide = false
		s.Duration  = 0
		s.Parent    = Workspace
	end

	-- Keep baseplate invisible but solid (safety net for dropped items)
	local bp = Workspace:FindFirstChild("Baseplate")
	if bp and bp:IsA("BasePart") then
		bp.Transparency = 1
		bp.CanCollide = true
		bp.Anchored = true
	end
end

local function gridPosition(index: number): Vector3
	local cfg = GameConfig.Plots
	local offset = cfg.layout[index]
	if not offset then
		error("[CoOp] FarmManager: missing plot layout at index " .. tostring(index))
	end
	return cfg.center + offset
end

local function attachPickupTouch(part: BasePart)
	part.Touched:Connect(function(hit: BasePart)
		if not hit:IsA("BasePart") then return end
		if part:GetAttribute("Collected") then return end
		local character = hit:FindFirstAncestorOfClass("Model")
		if not character then return end
		local player = Players:GetPlayerFromCharacter(character)
		if not player then return end
		local cropName = part:GetAttribute("PickupCrop")
		if type(cropName) ~= "string" or not GameConfig.Crops[cropName] then return end
		local data = DataManager.GetData(player)
		if not data then return end
		part:SetAttribute("Collected", true)
		DataManager.AddCrate(player, cropName)
		DataManager.NotifyChanged(player)
		part:Destroy()
	end)
end

local function ensurePlots()
	local existingFolder = Workspace:FindFirstChild("GardenPlots")
	local folder: Folder
	if existingFolder and existingFolder:IsA("Folder") then
		folder = existingFolder
	else
		if existingFolder then existingFolder:Destroy() end
		folder = Instance.new("Folder")
		folder.Name = "GardenPlots"
		folder.Parent = Workspace
	end

	local desired = FarmManager.GetMaxPlotCount()
	local topY = GameConfig.World.islandTopY
	for index = 1, desired do
		local name = "Plot" .. tostring(index)
		local part = folder:FindFirstChild(name)
		if not part or not part:IsA("Part") then
			if part then part:Destroy() end
			local p = Instance.new("Part")
			p.Name       = name
			p.Size       = GameConfig.Plots.size
			p.Position   = gridPosition(index)
			p.Material   = Enum.Material.Ground
			p.Color      = GameConfig.Visual.soil
			p.Anchored   = true
			p.CanCollide = true
			p.Parent     = folder
			part = p

			-- Studio-grade billboard label above each plot
			local bb = Instance.new("BillboardGui")
			bb.Name                    = "PlotLabel"
			bb.Size                    = UDim2.fromOffset(116, 30)
			bb.StudsOffsetWorldSpace   = Vector3.new(0, 2.5, 0)
			bb.AlwaysOnTop             = false
			bb.MaxDistance             = 48
			bb.Parent                  = p

			local lbl = Instance.new("TextLabel")
			lbl.Size                 = UDim2.fromScale(1, 1)
			lbl.BackgroundColor3     = Color3.fromRGB(18, 28, 23)
			lbl.BackgroundTransparency = 0.12
			lbl.Text                 = "Plot " .. tostring(index)
			lbl.TextColor3           = GameConfig.Visual.cream
			lbl.Font                 = Enum.Font.GothamBold
			lbl.TextScaled           = true
			lbl.TextWrapped          = true
			local corner = Instance.new("UICorner", lbl)
			corner.CornerRadius = UDim.new(0, 8)
			local stroke = Instance.new("UIStroke", lbl)
			stroke.Color = GameConfig.Visual.gold
			stroke.Thickness = 1.4
			stroke.Transparency = 0.35
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			local pad = Instance.new("UIPadding", lbl)
			pad.PaddingLeft = UDim.new(0, 8)
			pad.PaddingRight = UDim.new(0, 8)
			pad.PaddingTop = UDim.new(0, 3)
			pad.PaddingBottom = UDim.new(0, 3)
			lbl.Parent = bb
		end

		local p2 = part :: Part
		p2.Position = gridPosition(index)
		p2.Size = GameConfig.Plots.size
		p2.Material = Enum.Material.Ground
		p2.Color = GameConfig.Visual.soil
		if not p2:FindFirstChild("PlanterFrame") then
			local frame = Instance.new("Model")
			frame.Name = "PlanterFrame"
			local plotCenter = p2.Position
			local railY = plotCenter.Y + p2.Size.Y / 2 - GameConfig.Plots.borderHeight / 2
			-- Textured WoodPlanks planter walls
			for _, rail in ipairs({
				{ "Front", Vector3.new(8, GameConfig.Plots.borderHeight, 0.8), Vector3.new(0, 0, -3.5) },
				{ "Back", Vector3.new(8, GameConfig.Plots.borderHeight, 0.8), Vector3.new(0, 0, 3.5) },
				{ "Left", Vector3.new(0.8, GameConfig.Plots.borderHeight, 6), Vector3.new(-3.5, 0, 0) },
				{ "Right", Vector3.new(0.8, GameConfig.Plots.borderHeight, 6), Vector3.new(3.5, 0, 0) },
			}) do
				local border = Instance.new("Part")
				border.Name = rail[1] :: string
				border.Size = rail[2] :: Vector3
				border.Position = plotCenter + Vector3.new(0, railY - plotCenter.Y, 0) + (rail[3] :: Vector3)
				border.Material = Enum.Material.WoodPlanks
				border.Color = GameConfig.Visual.wood
				border.Anchored = true
				border.CanCollide = true
				border.Parent = frame
			end
			-- Top wood trim cap around perimeter (leaves dark fertile soil exposed inside)
			for _, capRail in ipairs({
				{ "CapFront", Vector3.new(8.2, 0.25, 1.0), Vector3.new(0, 0, -3.5) },
				{ "CapBack", Vector3.new(8.2, 0.25, 1.0), Vector3.new(0, 0, 3.5) },
				{ "CapLeft", Vector3.new(1.0, 0.25, 6.2), Vector3.new(-3.5, 0, 0) },
				{ "CapRight", Vector3.new(1.0, 0.25, 6.2), Vector3.new(3.5, 0, 0) },
			}) do
				local cap = Instance.new("Part")
				cap.Name = capRail[1] :: string
				cap.Size = capRail[2] :: Vector3
				cap.Position = plotCenter + Vector3.new(0, p2.Size.Y / 2 + 0.12, 0) + (capRail[3] :: Vector3)
				cap.Material = Enum.Material.Wood
				cap.Color = GameConfig.Visual.woodDark
				cap.Anchored = true
				cap.CanCollide = true
				cap.Parent = frame
			end
			-- Corner posts with antique brass finial caps
			for _, corner in ipairs({
				Vector3.new(-3.55, 0, -3.55),
				Vector3.new(3.55, 0, -3.55),
				Vector3.new(-3.55, 0, 3.55),
				Vector3.new(3.55, 0, 3.55),
			}) do
				buildDecorPart("CornerPost", Vector3.new(0.95, 1.85, 0.95),
					CFrame.new(plotCenter + corner + Vector3.new(0, 0.25, 0)),
					GameConfig.Visual.woodDark, Enum.Material.Wood, frame, nil, true)
				buildDecorPart("BrassFinial", Vector3.new(0.6, 0.35, 0.6),
					CFrame.new(plotCenter + corner + Vector3.new(0, 1.32, 0)),
					GameConfig.Visual.gold, Enum.Material.Metal, frame, Enum.PartType.Ball, false)
			end
			-- Copper drip-irrigation valve on front edge
			buildDecorPart("IrrigationSpigot", Vector3.new(0.26, 0.45, 0.26),
				CFrame.new(plotCenter + Vector3.new(0, 0.42, 2.8)),
				GameConfig.Visual.gold, Enum.Material.Metal, frame, nil, false)
			frame.Parent = p2
		end
		if not plots[name] or plots[name].part ~= p2 then
			local crop     = p2:GetAttribute("Crop")
			local growth   = p2:GetAttribute("Growth")
			local mutation = p2:GetAttribute("Mutation")
			plots[name] = {
				part     = p2,
				crop     = if type(crop)   == "string" then crop   else nil,
				growth   = if type(growth) == "number" then growth else 0,
				watered  = false,
				mutation = if type(mutation) == "string" then mutation else "Normal",
			}
			syncPlot(plots[name], true)
		end
	end

	-- Dynamically adopt external farm plots added by LandManager or WorldVisitManager
	local function adoptPlot(child: Instance)
		if not child:IsA("Part") then return end
		if child:GetAttribute("IsGardenPlot") ~= true and not child.Name:match("^Plot") then return end
		local id = child.Name
		if plots[id] and plots[id].part == child then return end
		local crop = child:GetAttribute("Crop")
		local growth = child:GetAttribute("Growth")
		local mutation = child:GetAttribute("Mutation")
		plots[id] = {
			part = child,
			crop = if type(crop) == "string" then crop else nil,
			growth = if type(growth) == "number" then growth else 0,
			watered = child:GetAttribute("Watered") == true,
			mutation = if type(mutation) == "string" then mutation else "Normal",
		}
		syncPlot(plots[id], true)
	end
	for _, existingChild in ipairs(folder:GetChildren()) do
		adoptPlot(existingChild)
	end
	if folder:GetAttribute("ChildWatcherBound") ~= true then
		folder:SetAttribute("ChildWatcherBound", true)
		folder.ChildAdded:Connect(adoptPlot)
		folder.ChildRemoved:Connect(function(child: Instance)
			if plots[child.Name] and plots[child.Name].part == child then
				plots[child.Name] = nil
			end
		end)
	end

end

-- Build a Victorian Botanical Conservatory Glass Pavilion directly over the 6 garden plots
local function ensureGreenhouseRoof()
	local old = Workspace:FindFirstChild("GreenhouseRoof")
	if old then old:Destroy() end
	local roof = Instance.new("Model")
	roof.Name = "GreenhouseRoof"
	local topY = GameConfig.World.islandTopY
	local gridCenter = Vector3.new(GameConfig.Plots.center.X, topY, GameConfig.Plots.center.Z - 24)
	local spanX = 48
	local spanZ = 24
	local eaveH = 9.5
	local pitchDeg = 18
	local pitchRad = math.rad(pitchDeg)
	local halfZ = spanZ / 2
	local slopeLen = (halfZ + 1.2) / math.cos(pitchRad)
	local ridgeY = topY + eaveH + math.tan(pitchRad) * halfZ

	-- Wrought-iron columns on stone footings (placed cleanly in aisles X = -24, -9, 9, 24)
	local colXs = { -24, -9, 9, 24 }
	for _, x in ipairs(colXs) do
		for _, sideZ in ipairs({ -1, 1 }) do
			local z = sideZ * halfZ
			buildDecorPart("ColumnPlinth", Vector3.new(1.8, 1.4, 1.8),
				CFrame.new(gridCenter.X + x, topY + 0.7, gridCenter.Z + z),
				GameConfig.Visual.stoneDark, Enum.Material.Slate, roof, nil, true)
			buildDecorPart("ConservatoryPost", Vector3.new(0.85, eaveH - 1.0, 0.85),
				CFrame.new(gridCenter.X + x, topY + 1.4 + (eaveH - 1.0) / 2, gridCenter.Z + z),
				GameConfig.Visual.metalDark, Enum.Material.Metal, roof, nil, true)
			buildDecorPart("PostBrassCollar", Vector3.new(1.08, 0.35, 1.08),
				CFrame.new(gridCenter.X + x, topY + eaveH, gridCenter.Z + z),
				GameConfig.Visual.gold, Enum.Material.Metal, roof, nil, false)
		end
		-- Transverse pitched rafters sloping upward from outer eaves to central ridge
		for _, sideZ in ipairs({ -1, 1 }) do
			local midZ = sideZ * (halfZ / 2)
			local midY = topY + eaveH + (ridgeY - (topY + eaveH)) / 2
			buildDecorPart("Rafter", Vector3.new(0.45, 0.55, slopeLen),
				CFrame.new(gridCenter.X + x, midY, gridCenter.Z + midZ)
					* CFrame.Angles(sideZ * pitchRad, 0, 0),
				GameConfig.Visual.metalDark, Enum.Material.Metal, roof, nil, false)
		end
	end

	-- Eave beams + bronze ridge beam + antique brass ridge finials
	for _, sideZ in ipairs({ -1, 1 }) do
		buildDecorPart("EaveBeam", Vector3.new(spanX + 1.4, 0.75, 0.85),
			CFrame.new(gridCenter.X, topY + eaveH + 0.2, gridCenter.Z + sideZ * halfZ),
			GameConfig.Visual.metalDark, Enum.Material.Metal, roof, nil, false)
	end
	buildDecorPart("RidgeBeam", Vector3.new(spanX + 1.8, 0.95, 1.0),
		CFrame.new(gridCenter.X, ridgeY + 0.1, gridCenter.Z),
		GameConfig.Visual.metalDark, Enum.Material.Metal, roof, nil, false)
	buildDecorPart("RidgeCrest", Vector3.new(spanX + 1.4, 0.35, 0.35),
		CFrame.new(gridCenter.X, ridgeY + 0.75, gridCenter.Z),
		GameConfig.Visual.gold, Enum.Material.Metal, roof, nil, false)
	for _, x in ipairs({ -24, 0, 24 }) do
		buildDecorPart("RidgeFinial", Vector3.new(0.75, 1.4, 0.75),
			CFrame.new(gridCenter.X + x, ridgeY + 1.35, gridCenter.Z),
			GameConfig.Visual.gold, Enum.Material.Metal, roof, Enum.PartType.Ball, false)
	end

	-- Pitched glass roof panes + horizontal purlins (3 bays x 2 gable slopes)
	local bayXs = { -16.5, 0, 16.5 }
	local bayWidths = { 14.6, 17.6, 14.6 }
	for _, sideZ in ipairs({ -1, 1 }) do
		local midZ = sideZ * (halfZ / 2)
		local midY = topY + eaveH + (ridgeY - (topY + eaveH)) / 2
		buildDecorPart("Purlin" .. tostring(sideZ), Vector3.new(spanX + 1.0, 0.32, 0.38),
			CFrame.new(gridCenter.X, midY, gridCenter.Z + midZ) * CFrame.Angles(sideZ * pitchRad, 0, 0),
			GameConfig.Visual.metalDark, Enum.Material.Metal, roof, nil, false)
	end
	for bayIndex, bx in ipairs(bayXs) do
		local bw = bayWidths[bayIndex]
		for _, sideZ in ipairs({ -1, 1 }) do
			local midZ = sideZ * (halfZ / 2)
			local midY = topY + eaveH + (ridgeY - (topY + eaveH)) / 2 + 0.25
			local pane = Instance.new("Part")
			pane.Name = "GlassSlope" .. tostring(bayIndex) .. tostring(sideZ)
			pane.Size = Vector3.new(bw, 0.22, slopeLen)
			pane.CFrame = CFrame.new(gridCenter.X + bx, midY, gridCenter.Z + midZ)
				* CFrame.Angles(sideZ * pitchRad, 0, 0)
			pane.Material = Enum.Material.Glass
			pane.Color = GameConfig.Visual.glassTint
			pane.Transparency = 0.44
			pane.Reflectance = 0.24
			pane.Anchored = true
			pane.CanCollide = false
			pane.Parent = roof
		end
	end

	-- Hanging conservatory lanterns aligned over the twin aisle entrances (X = ±9)
	for _, lx in ipairs({ -9, 9 }) do
		for _, sideZ in ipairs({ -1, 1 }) do
			local lanternZ = gridCenter.Z + sideZ * (halfZ - 0.5)
			buildDecorPart("Chain", Vector3.new(0.14, 1.4, 0.14),
				CFrame.new(gridCenter.X + lx, topY + eaveH + 2.2, lanternZ),
				GameConfig.Visual.metalDark, Enum.Material.Metal, roof, nil, false)
			local globe = buildDecorPart("ConservatoryLantern", Vector3.new(1.05, 1.15, 1.05),
				CFrame.new(gridCenter.X + lx, topY + eaveH + 1.2, lanternZ),
				Color3.fromRGB(255, 226, 160), Enum.Material.Neon, roof, Enum.PartType.Ball, false)
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 224, 165)
			light.Brightness = 1.25
			light.Range = 26
			light.Shadows = false
			light.Parent = globe
		end
	end

	-- Framed garden border fence with open twin aisle entrance gates (X = ±9)
	local fenceY = topY + 0.85
	local fenceHalfX = spanX / 2 + 1.2
	local fenceHalfZ = halfZ + 1.2
	for _, sideZ in ipairs({ -1, 1 }) do
		local fz = gridCenter.Z + sideZ * fenceHalfZ
		for _, seg in ipairs({ { cx = -18.5, w = 12 }, { cx = 0, w = 10 }, { cx = 18.5, w = 12 } }) do
			buildDecorPart("FenceRailTop", Vector3.new(seg.w, 0.26, 0.26),
				CFrame.new(gridCenter.X + seg.cx, topY + 1.45, fz),
				GameConfig.Visual.woodDark, Enum.Material.Wood, roof, nil, true)
			buildDecorPart("FenceRailLow", Vector3.new(seg.w, 0.24, 0.24),
				CFrame.new(gridCenter.X + seg.cx, topY + 0.55, fz),
				GameConfig.Visual.woodDark, Enum.Material.Wood, roof, nil, true)
		end
		for i = -12, 12 do
			local px = i * 2
			if px <= -13 or (px >= -5 and px <= 5) or px >= 13 then
				buildDecorPart("Picket", Vector3.new(0.4, 1.65, 0.35),
					CFrame.new(gridCenter.X + px, fenceY, fz),
					GameConfig.Visual.cream, Enum.Material.Wood, roof, nil, true)
			end
		end
	end
	for _, sideX in ipairs({ -1, 1 }) do
		local fx = gridCenter.X + sideX * fenceHalfX
		buildDecorPart("FenceSideTop", Vector3.new(0.26, 0.26, fenceHalfZ * 2),
			CFrame.new(fx, topY + 1.45, gridCenter.Z),
			GameConfig.Visual.woodDark, Enum.Material.Wood, roof, nil, true)
		buildDecorPart("FenceSideLow", Vector3.new(0.24, 0.24, fenceHalfZ * 2),
			CFrame.new(fx, topY + 0.55, gridCenter.Z),
			GameConfig.Visual.woodDark, Enum.Material.Wood, roof, nil, true)
		for i = -6, 6 do
			buildDecorPart("SidePicket", Vector3.new(0.35, 1.65, 0.4),
				CFrame.new(fx, fenceY, gridCenter.Z + i * 2),
				GameConfig.Visual.cream, Enum.Material.Wood, roof, nil, true)
		end
	end

	-- ── Glazed perimeter walls (Phase 1 hero pass) ───────────────────────────
	-- A Victorian conservatory reads as a conservatory because of its iron
	-- glazing grid, not its roof colour. These walls close the pavilion with
	-- 6-stud glass modules, keep the twin-aisle doorways open (X = ±9 on the
	-- long faces, centre on each gable end), and add sills, transoms, gutter
	-- and window boxes so the silhouette reads from 200+ studs away.
	local wallBottom = topY + 1.35
	local wallHeight = (topY + eaveH - 0.2) - wallBottom
	local doorHeight = 7.0
	local iron = GameConfig.Visual.iron
	local brass = GameConfig.Visual.gold

	local function buildGlazedWall(originCF: CFrame, glassRuns: { { number } }, doorRuns: { { number } })
		local function wallPart(name: string, size: Vector3, localX: number, localY: number, color: Color3, mat: Enum.Material, collide: boolean): Part
			return buildDecorPart(name, size, originCF * CFrame.new(localX, localY, 0), color, mat, roof, nil, collide)
		end

		for _, run in ipairs(glassRuns) do
			local x0, x1 = run[1], run[2]
			local len = x1 - x0
			local cx = (x0 + x1) / 2
			local modules = math.max(1, math.floor(len / 6 + 0.5))
			local module = len / modules

			-- Sill, mid transom rail and head plate give the wall 3 readable bands.
			wallPart("WallSill", Vector3.new(len, 0.45, 0.95), cx, 0.22, GameConfig.Visual.stoneLight, Enum.Material.Slate, true)
			wallPart("WallTransom", Vector3.new(len, 0.2, 0.55), cx, wallHeight * 0.52, iron, Enum.Material.Metal, false).CastShadow = false
			wallPart("WallHead", Vector3.new(len, 0.42, 0.8), cx, wallHeight + 0.2, iron, Enum.Material.Metal, true)

			-- Vertical iron mullions every module.
			for m = 0, modules do
				wallPart("Mullion", Vector3.new(0.18, wallHeight, 0.42), x0 + m * module, wallHeight / 2, iron, Enum.Material.Metal, false).CastShadow = false
			end

			-- Two rows of glass panes per module (lower band + clerestory band).
			local lowerTop = wallHeight * 0.52 - 0.12
			local lowerH = lowerTop - 0.48
			local upperBottom = wallHeight * 0.52 + 0.12
			local upperH = (wallHeight - 0.42) - upperBottom
			for m = 0, modules - 1 do
				local px = x0 + (m + 0.5) * module
				local paneW = module - 0.24
				local low = wallPart("GlassPaneLow", Vector3.new(paneW, lowerH, 0.16), px, 0.48 + lowerH / 2, GameConfig.Visual.glassTint, Enum.Material.Glass, true)
				low.Transparency = 0.55
				low.Reflectance = 0.18
				low.CastShadow = false
				if upperH > 0.4 then
					local up = wallPart("GlassPaneHigh", Vector3.new(paneW, upperH, 0.16), px, upperBottom + upperH / 2, GameConfig.Visual.glassTint, Enum.Material.Glass, true)
					up.Transparency = 0.55
					up.Reflectance = 0.18
					up.CastShadow = false
				end
			end
		end

		-- Door apertures: brass threshold, iron lintel, gold crest and a
		-- clerestory pane above so the opening does not read as a hole.
		for _, run in ipairs(doorRuns) do
			local x0, x1 = run[1], run[2]
			local w = x1 - x0
			local cx = (x0 + x1) / 2
			wallPart("DoorThreshold", Vector3.new(w, 0.14, 1.1), cx, 0.07, GameConfig.Visual.brassDark, Enum.Material.Metal, false).CastShadow = false
			wallPart("DoorLintel", Vector3.new(w + 0.5, 0.6, 0.95), cx, doorHeight, iron, Enum.Material.Metal, true)
			wallPart("DoorCrest", Vector3.new(1.15, 0.85, 0.95), cx, doorHeight + 0.75, brass, Enum.Material.Metal, false)
			local transomH = (wallHeight - 0.42) - (doorHeight + 0.4)
			if transomH > 0.4 then
				local pane = wallPart("DoorTransom", Vector3.new(w - 0.3, transomH, 0.16), cx, doorHeight + 0.4 + transomH / 2, GameConfig.Visual.glassTint, Enum.Material.Glass, false)
				pane.Transparency = 0.55
				pane.Reflectance = 0.18
				pane.CastShadow = false
			end
		end
	end

	-- Long faces (Z = ±halfZ): doors aligned to the twin aisles at X = ±9.
	for _, sideZ in ipairs({ -1, 1 }) do
		local z = gridCenter.Z + sideZ * halfZ
		buildGlazedWall(
			CFrame.new(gridCenter.X, wallBottom, z),
			{ { -spanX / 2, -12 }, { -6, 6 }, { 12, spanX / 2 } },
			{ { -12, -6 }, { 6, 12 } }
		)
	end

	-- Gable ends (X = ±spanX/2): central doorway, two glass runs each side.
	for _, sideX in ipairs({ -1, 1 }) do
		local x = gridCenter.X + sideX * (spanX / 2)
		buildGlazedWall(
			CFrame.new(x, wallBottom, gridCenter.Z) * CFrame.Angles(0, math.rad(90), 0),
			{ { -halfZ, -3 }, { 3, halfZ } },
			{ { -3, 3 } }
		)
		-- Gold roundel crowning each gable end.
		buildDecorPart("GableRoundel", Vector3.new(1.3, 1.3, 0.5),
			CFrame.new(x, wallBottom + wallHeight + 0.9, gridCenter.Z), brass, Enum.Material.Metal, roof, Enum.PartType.Ball, false).CastShadow = false
	end

	-- Rain gutter along both eaves + two downspouts per side.
	for _, sideZ in ipairs({ -1, 1 }) do
		local gz = gridCenter.Z + sideZ * (halfZ + 0.62)
		buildDecorPart("EaveGutter", Vector3.new(spanX + 2.4, 0.32, 0.55),
			CFrame.new(gridCenter.X, topY + eaveH - 0.06, gz), iron, Enum.Material.Metal, roof, nil, false).CastShadow = false
		for _, gx in ipairs({ -16, 16 }) do
			buildDecorPart("Downspout", Vector3.new(0.26, wallHeight - 0.6, 0.26),
				CFrame.new(gridCenter.X + gx, wallBottom + wallHeight / 2, gz), iron, Enum.Material.Metal, roof, nil, false).CastShadow = false
		end
	end

	-- Glazed terracotta window boxes: the "story props" that make the glass
	-- house feel lived in from close range (8 boxes, 16 parts total).
	for _, bx in ipairs({ -18, -3, 3, 18 }) do
		for _, sideZ in ipairs({ -1, 1 }) do
			local bz = gridCenter.Z + sideZ * (halfZ - 0.72)
			buildDecorPart("WindowBox", Vector3.new(3.4, 0.55, 0.8),
				CFrame.new(gridCenter.X + bx, wallBottom + 0.72, bz), GameConfig.Visual.terracotta, Enum.Material.Slate, roof, nil, false).CastShadow = false
			buildDecorPart("WindowBloom", Vector3.new(2.9, 0.48, 0.55),
				CFrame.new(gridCenter.X + bx, wallBottom + 1.06, bz),
				if bx < 0 then GameConfig.Visual.flowerPink else GameConfig.Visual.flowerYellow,
				Enum.Material.Grass, roof, nil, false).CastShadow = false
		end
	end

	roof.Parent = Workspace
end

-- ── Public ───────────────────────────────────────────────────────────────────

function FarmManager.GetMaxPlotCount(): number
	local extra = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if DataManager.GetPassFlag(player, "ExtraPlotSlot") then
			extra += 1
		end
	end
	return math.min(GameConfig.Plots.maxCount, GameConfig.Plots.baseCount + extra)
end

-- ── Remotes ──────────────────────────────────────────────────────────────────

local function onPlantSeed(player: Player, plotId: string, cropName: string)
	if type(plotId) ~= "string" or type(cropName) ~= "string" then return end
	local plot = plots[plotId]
	if not plot or plot.crop then return end
	local crop = GameConfig.Crops[cropName]
	if not crop then return end
	local data = DataManager.GetData(player)
	if not data then return end
	if (data.seedInventory[cropName] or 0) <= 0 then
		notify(player, "Buy " .. cropName .. " seeds first (press Seeds button).", "Warning")
		return
	end
	if not withinDistance(player, plot.part, GameConfig.Plots.maxInteractionDistance) then
		notify(player, "Move closer to the plot!", "Warning")
		return
	end
	if not DataManager.RemoveSeed(player, cropName) then return end
	DataManager.SetUnlockedSeed(player, cropName, true)
	plot.crop     = cropName
	plot.growth   = 0
	plot.watered  = false
	plot.mutation = "Normal"
	syncPlot(plot, true)
	DataManager.NotifyChanged(player)
end

local function onWaterPlant(player: Player, plotId: string)
	if type(plotId) ~= "string" then return end
	local plot = plots[plotId]
	if not plot or not plot.crop or plot.growth >= 1 then return end
	if not withinDistance(player, plot.part, GameConfig.Plots.maxInteractionDistance) then return end
	local data = DataManager.GetData(player)
	local tier  = if data then data.toolLevel else 1
	local boost = GameConfig.ToolEffects.waterBaseGrowth
		+ GameConfig.ToolEffects.waterTierGrowthBonus * (tier - 1)
	plot.growth  = math.min(1, plot.growth + boost)
	plot.watered = true
	TeamSessionManager.BumpCombo(player, "water")

	local aoe = GameConfig.ToolEffects.waterAoeRadiusByTier[tier] or 0
	if aoe > 0 then
		for _, other in pairs(plots) do
			if other ~= plot and other.crop and other.growth < 1 then
				if (other.part.Position - plot.part.Position).Magnitude <= aoe then
					other.growth  = math.min(1, other.growth + boost * 0.5)
					other.watered = true
				end
			end
		end
	end
	syncPlot(plot, true)
end

local function spawnCropPickup(plot: PlotState, cropName: string, mutation: string)
	local crop = GameConfig.Crops[cropName]
	if not crop then return end
	local part = Instance.new("Part")
	part.Name         = "CropPickup_" .. cropName
	part.Size         = Vector3.new(2, 2, 2)
	part.Position     = plot.part.Position + Vector3.new(0, 4, 0)
	part.Material     = Enum.Material.WoodPlanks
	part.Color        = GameConfig.Visual.woodDark
	part.CanCollide   = true
	part.Anchored     = false
	local physicalProperties = part.CurrentPhysicalProperties
	part.CustomPhysicalProperties = PhysicalProperties.new(
		physicalProperties.Density,
		physicalProperties.Friction,
		GameConfig.Plots.pickupElasticity,
		physicalProperties.FrictionWeight,
		physicalProperties.ElasticityWeight
	)
	part:SetAttribute("PickupCrop",     cropName)
	part:SetAttribute("PickupMutation", mutation)
	part:SetAttribute("NoDespawn",      true)
	part.AssemblyLinearVelocity = Vector3.new(0, 10, 0)
	part.Parent = Workspace

	-- Wooden crate frame (visual, welded to the physics part)
	local crateFrame = Instance.new("Part")
	crateFrame.Name = "CrateFrame"
	crateFrame.Size = Vector3.new(2, 2, 2)
	crateFrame.CFrame = part.CFrame
	crateFrame.Material = Enum.Material.WoodPlanks
	crateFrame.Color = GameConfig.Visual.wood
	crateFrame.CanCollide = false
	crateFrame.Anchored = false
	crateFrame.Massless = true
	crateFrame.Parent = part
	local frameWeld = Instance.new("WeldConstraint")
	frameWeld.Part0 = part
	frameWeld.Part1 = crateFrame
	frameWeld.Parent = part

	-- Colored fruit crate insert (the visible fruit)
	local crateInsert = Instance.new("Part")
	crateInsert.Name = "CrateInsert"
	crateInsert.Size = Vector3.new(1.6, 1.6, 1.6)
	crateInsert.CFrame = part.CFrame
	crateInsert.Material = Enum.Material.SmoothPlastic
	crateInsert.Color = crop.color
	crateInsert.CanCollide = false
	crateInsert.Anchored = false
	crateInsert.Massless = true
	crateInsert.Parent = part
	local insertWeld = Instance.new("WeldConstraint")
	insertWeld.Part0 = part
	insertWeld.Part1 = crateInsert
	insertWeld.Parent = part

	attachPickupTouch(part)
	task.delay(0.65, function()
		if not part.Parent or part:GetAttribute("Collected") then return end
		for _, plr in ipairs(Players:GetPlayers()) do
			if DataManager.GetPassFlag(plr, "AutoCollectMagnet") and DataManager.GetData(plr) then
				part:SetAttribute("Collected", true)
				DataManager.AddCrate(plr, cropName)
				DataManager.NotifyChanged(plr)
				part:Destroy()
				return
			end
		end
	end)
end

local function awardHarvest(player: Player, plot: PlotState)
	local data = DataManager.GetData(player)
	if not data then return end
	local cropName = plot.crop
	if not cropName then return end
	local crop = GameConfig.Crops[cropName]
	if not crop then return end
	local mutMult = crop.mutation[string.lower(plot.mutation)] or 1
	local combo   = TeamSessionManager.GetMultiplier()
	local rebirth = DataManager.GetRebirthMultiplier(data)
	local coinMult = getPlayerCoinMultiplier(player)
	local bonuses = DataManager.GetPlayerPowerBonuses(player)
	local landTierAttr = plot.part:GetAttribute("LandTier")
	local landMult = if type(landTierAttr) == "number" then (1 + (landTierAttr - 1) * 0.2) else 1

	-- Luck Boost or Emerald Relic: upgrade Normal -> Golden before payout.
	local extraLuck = bonuses.luckBonus + (if hasLuckBoost(player) then 0.5 else 0)
	if extraLuck > 0 and plot.mutation == "Normal" then
		if math.random() < math.min(0.85, extraLuck) then
			plot.mutation = "Golden"
			mutMult = crop.mutation.golden
			syncPlot(plot, true)
		end
	end

	local reward = math.floor(crop.sellValue * mutMult * combo * rebirth * coinMult * bonuses.coinMult * landMult)

	DataManager.AddCoins(player, reward)
	DataManager.AddHarvest(player)
	DataManager.SetFirstHarvest(player)
	TeamSessionManager.BumpCombo(player, "harvest")
	spawnCropPickup(plot, cropName, plot.mutation)

	plot.crop     = nil
	plot.growth   = 0
	plot.watered  = false
	plot.mutation = "Normal"
	syncPlot(plot, true)
	DataManager.NotifyChanged(player)
end

local function onHarvestPlant(player: Player, plotId: string)
	if type(plotId) ~= "string" then return end
	local plot = plots[plotId]
	if not plot or not plot.crop or plot.growth < 1 then return end
	if not withinDistance(player, plot.part, GameConfig.Plots.maxInteractionDistance) then return end
	local data = DataManager.GetData(player)
	if not data then return end
	local root   = characterRoot(player)
	local radius = GameConfig.ToolEffects.basketAoeRadiusByTier[data.basketLevel] or 0
	if DataManager.GetPassFlag(player, "MegaHarvestBasket") then
		radius = math.max(18, radius * 2)
	end
	local targets: { PlotState } = { plot }
	if root then
		for _, other in pairs(plots) do
			if other ~= plot and other.crop and other.growth >= 1 then
				if (other.part.Position - root.Position).Magnitude <= radius then
					table.insert(targets, other)
				end
			end
		end
	end
	for _, target in ipairs(targets) do awardHarvest(player, target) end
	if #targets > 1 then
		notify(player, "Mega harvest!  " .. tostring(#targets) .. " crops!", "Success")
	end
end

local function onBuyTool(player: Player, toolName: string)
	if type(toolName) ~= "string" then return end
	local data = DataManager.GetData(player)
	if not data then return end
	local tool = GameConfig.Tools[toolName]
	if not tool then return end
	local cur = 1
	if toolName == "wateringCan" then cur = data.toolLevel
	elseif toolName == "harvestBasket" then cur = data.basketLevel
	elseif toolName == "pickaxe" then cur = data.pickaxeLevel
	elseif toolName == "skyBlade" then cur = data.bladeLevel
	else return end

	if cur >= #tool.tiers then
		notify(player, tool.name .. " is already MAX!", "Info")
		return
	end
	local nextTier = tool.tiers[cur + 1]
	if not nextTier then return end
	if data.coins < nextTier.cost then
		notify(player, "Need " .. tostring(nextTier.cost) .. " coins for " .. nextTier.name .. ".", "Warning")
		return
	end
	data.coins -= nextTier.cost
	if toolName == "wateringCan" then data.toolLevel = cur + 1
	elseif toolName == "harvestBasket" then data.basketLevel = cur + 1
	elseif toolName == "pickaxe" then data.pickaxeLevel = cur + 1
	elseif toolName == "skyBlade" then data.bladeLevel = cur + 1 end
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	notify(player, tool.name .. " → Lv." .. tostring(cur + 1) .. " (" .. nextTier.name .. ")!", "Success")
end

local function onRebirth(player: Player)
	local data = DataManager.GetData(player)
	if not data then return end
	local cost = GameConfig.GetRebirthCost(data.rebirths)
	if data.coins < cost then
		notify(player, "Need " .. tostring(cost) .. " coins for Sky Ascension!", "Warning")
		return
	end
	if DataManager.Rebirth(player) then
		notify(player, "Sky Ascension " .. tostring(data.rebirths) .. "! Power multiplier is now x"
			.. string.format("%.2f", DataManager.GetRebirthMultiplier(data)) .. "!", "Success")
	end
end

-- ── Consumables (buy + instant-use) ────────────────────────────────────────
local function onUseConsumable(player: Player, key: string)
	if type(key) ~= "string" then return end
	local consumable = GameConfig.GetConsumable(key)
	if not consumable then
		notify(player, "That item is not available.", "Warning")
		return
	end
	local data = DataManager.GetData(player)
	if not data then return end

	-- Cooldown check.
	local cds = consumableCooldowns[player]
	if cds and (cds[key] or 0) > Workspace:GetServerTimeNow() then
		notify(player, "Wait a moment before using this again.", "Warning")
		return
	end
	-- Coin check.
	if data.coins < consumable.cost then
		notify(player, "Not enough coins for " .. consumable.label .. ".", "Warning")
		return
	end

	-- Deduct coins, set cooldown, apply the effect.
	data.coins -= consumable.cost
	local cds2 = consumableCooldowns[player]
	if not cds2 then
		cds2 = {}
		consumableCooldowns[player] = cds2
	end
	cds2[key] = Workspace:GetServerTimeNow() + (consumable.cooldownSeconds or 0)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)

	local duration = consumable.duration or 0
	FarmManager.ApplyConsumableEffect(player, consumable.effect, duration)
	notify(player, consumable.label .. " used!", "Success")
end

-- ── Weather reactions ─────────────────────────────────────────────────────────

local function applyBubbleRain(isDouble: boolean)
	local growthAdd = if isDouble then 0.8 else 0.5
	for _, plot in pairs(plots) do
		if plot.crop and plot.growth < 1 and plot.part.Parent then
			plot.growth  = math.min(1, plot.growth + growthAdd)
			plot.watered = true
			syncPlot(plot, true)
		end
	end
	notify(nil, if isDouble then "Double Rain soaked every plant!" else "Bubble Rain auto-watered all plants!", "Info")
end

local function applyStarfall(isGolden: boolean)
	local galaxyChance = if isGolden then 0.25 else GameConfig.Weather.starfallGalaxyChance
	local goldenChance = if isGolden then 0.55 else GameConfig.Weather.starfallGoldenChance
	for _, plot in pairs(plots) do
		if plot.crop and plot.growth >= 1 and plot.mutation == "Normal" and plot.part.Parent then
			local roll = math.random()
			if roll < galaxyChance then
				plot.mutation = "Galaxy"
			elseif roll < galaxyChance + goldenChance then
				plot.mutation = "Golden"
			end
			syncPlot(plot, true)
		end
	end
	notify(nil, if isGolden then "Golden Starfall! High mutation chance!" else "Starfall! Mature crops may have mutated.", "Info")
end

-- ── Consumable effects ──────────────────────────────────────────────────────
local function applyInstantGrow()
	for _, plot in pairs(plots) do
		if plot.crop and plot.growth < 1 and plot.part.Parent then
			plot.growth = 1
			syncPlot(plot, true)
		end
	end
	notify(nil, "Instant Grow! All planted crops are now mature.", "Success")
end

local function applySuperWater()
	for _, plot in pairs(plots) do
		if plot.crop and plot.growth < 1 and plot.part.Parent then
			plot.growth  = math.min(1, plot.growth + 0.8)
			plot.watered = true
			syncPlot(plot, true)
		end
	end
	notify(nil, "Super Water! All crops have been watered.", "Success")
end

local function applyPlayerBuff(player: Player, effect: string, duration: number)
	local b = playerBuffs[player]
	if not b then
		b = {}
		playerBuffs[player] = b
	end
	if effect == "doublePayout" then b.doublePayout = Workspace:GetServerTimeNow() + duration
	elseif effect == "luckBoost" then b.luckBoost = Workspace:GetServerTimeNow() + duration
	elseif effect == "harvestFever" then b.harvestFever = Workspace:GetServerTimeNow() + duration end
end

local function clearExpiredBuffs()
	local now = Workspace:GetServerTimeNow()
	for player, b in pairs(playerBuffs) do
		if b.doublePayout and b.doublePayout <= now then b.doublePayout = nil end
		if b.luckBoost and b.luckBoost <= now then b.luckBoost = nil end
		if b.harvestFever and b.harvestFever <= now then b.harvestFever = nil end
		if not b.doublePayout and not b.luckBoost and not b.harvestFever then
			playerBuffs[player] = nil
		end
	end
end

-- Public API used by the World Store's UseConsumable handler.
function FarmManager.ApplyConsumableEffect(player: Player, effect: string, duration: number): boolean
	if effect == "instantGrow" then applyInstantGrow(); return true
	elseif effect == "superWater" then applySuperWater(); return true
	elseif effect == "doublePayout" or effect == "luckBoost" or effect == "harvestFever" then
		applyPlayerBuff(player, effect, duration); return true
	end
	return false
end

-- ── Heartbeat ────────────────────────────────────────────────────────────────

local function hasAutoWaterPassActive(): boolean
	for _, player in ipairs(Players:GetPlayers()) do
		if DataManager.GetPassFlag(player, "AutoWaterCan") and player.Character then
			return true
		end
	end
	return false
end

local function onHeartbeat(dt: number)
	local autoWater = hasAutoWaterPassActive()
	for _, plot in pairs(plots) do
		if plot.crop and plot.part.Parent then
			if autoWater and not plot.watered and plot.growth < 1 then
				plot.watered = true
			end
			local crop = GameConfig.Crops[plot.crop]
			if crop then
				local wateredMult = if plot.watered then 1.5 else 1
				local landTierAttr = plot.part:GetAttribute("LandTier")
				local landTier = if type(landTierAttr) == "number" then landTierAttr else 1
				local landSpeedMult = 1 + math.max(0, landTier - 1) * 0.15
				plot.growth = math.min(1,
					plot.growth + (dt / crop.growTime) * WeatherManager.GetGrowthBoost() * wateredMult * landSpeedMult)
				syncPlot(plot) -- throttled (force=nil → false)
			end
		end
	end

	local wt = WeatherManager.GetCurrentType()
	if wt ~= lastWeatherType then
		-- Rain-type weather auto-waters crops; star-type weather mutates.
		local waters = (wt == "BubbleRain" or wt == "DoubleRain" or wt == "RainbowRain" or wt == "GalaxyRain" or wt == "CosmicStorm")
		local stars = (wt == "Starfall" or wt == "GoldenStarfall" or wt == "CosmicStorm")
		if waters then applyBubbleRain(wt == "DoubleRain" or wt == "CosmicStorm") end
		if stars then applyStarfall(wt == "GoldenStarfall" or wt == "CosmicStorm") end
		lastWeatherType = wt
	end
	clearExpiredBuffs()
end

-- ── Init ─────────────────────────────────────────────────────────────────────

local function bindEvent(name: string, handler: (Player, ...any) -> ())
	local ev = RemoteManager.GetEvent(name)
	if ev then ev.OnServerEvent:Connect(handler) end
end

function FarmManager.Init()
	if initialized then return end
	initialized = true
	RemoteManager.Init()

	ensureIsland()
	ensurePlots()
	ensureGreenhouseRoof()
	print("[CoOp] FarmManager: island + " .. tostring(FarmManager.GetMaxPlotCount()) .. " plots created")

	local function safe(label: string, fn: () -> ())
		local ok, err = pcall(fn)
		if not ok then warn("[CoOp] " .. label .. " failed: " .. tostring(err)) end
	end
	safe("DataManager", DataManager.Init)
	safe("TeamSessionManager", TeamSessionManager.Init)
	safe("WeatherManager",     WeatherManager.Init)

	bindEvent("PlantSeed",    onPlantSeed)
	bindEvent("WaterPlant",   onWaterPlant)
	bindEvent("HarvestPlant", onHarvestPlant)
	bindEvent("BuyTool",      onBuyTool)
	bindEvent("Rebirth",      onRebirth)
	bindEvent("UseConsumable", onUseConsumable)

	local existingSurge = script.Parent:FindFirstChild("SurgeCropsBindable")
	local surgeBindable = if existingSurge and existingSurge:IsA("BindableEvent")
		then existingSurge :: BindableEvent
		else Instance.new("BindableEvent")
	surgeBindable.Name = "SurgeCropsBindable"
	surgeBindable.Parent = script.Parent
	surgeBindable.Event:Connect(function(boostAmount: any)
		local boost = if type(boostAmount) == "number" then boostAmount else 0.6
		for _, plot in pairs(plots) do
			if plot.crop and plot.part.Parent then
				plot.growth = math.min(1, plot.growth + boost)
				plot.watered = true
				syncPlot(plot, true)
			end
		end
	end)

	local existingBuff = script.Parent:FindFirstChild("BuffPlayerBindable")
	local buffBindable = if existingBuff and existingBuff:IsA("BindableEvent")
		then existingBuff :: BindableEvent
		else Instance.new("BindableEvent")
	buffBindable.Name = "BuffPlayerBindable"
	buffBindable.Parent = script.Parent
	buffBindable.Event:Connect(function(plr: any, effect: any, duration: any)
		if typeof(plr) == "Instance" and plr:IsA("Player") and type(effect) == "string" then
			FarmManager.ApplyConsumableEffect(plr, effect, if type(duration) == "number" then duration else 300)
		end
	end)

	Players.PlayerAdded:Connect(function()
		ensurePlots() -- re-run if ExtraPlotSlot pass holder joins
	end)

	RunService.Heartbeat:Connect(onHeartbeat)
	print("[CoOp] FarmManager: boot complete")
end

local ok, err = pcall(FarmManager.Init)
if not ok then warn("[CoOp] FarmManager.Init threw: " .. tostring(err)) end
return FarmManager
