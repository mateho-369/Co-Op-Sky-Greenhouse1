--!strict
-- ServerScriptService/WorldVisitManager.server.luau
-- Personal Upgradable Floating Sky Villas (Lv.1 .. MAX Lv.10 Celestial Palace)
-- around the Sky Perimeter Ring, complete with progressive architecture, up to
-- 5 persistent Villa Farm Plots, reusable interactive stations inside each
-- player's home (Seeds, Pro Gear, Forge Anvil, World Door, Weather Console,
-- Pet Sanctuary, Boss Shrine, Architect Console), and Featured Public Worlds.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local SculptUtil = require(script.Parent:WaitForChild("SculptUtil"))

local WorldVisitManager = {}

type VillaRecord = {
	slot: number,
	center: Vector3,
	houseLevel: number,
	model: Model,
	plots: { Part },
	signLabels: { TextLabel },
}

local MAX_VILLA_SLOTS = 12
local villas: { [Player]: VillaRecord } = {}
local usedSlots: { [number]: boolean } = {}
local villaFolder: Folder?
local initialized = false

local function notify(player: Player, message: string, kind: string)
	local ev = RemoteManager.GetEvent("Notify")
	if ev then
		ev:FireClient(player, message, kind)
	end
end

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	shape: Enum.PartType?,
	transparency: number?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = canCollide
	if shape then
		p.Shape = shape
	end
	if transparency then
		p.Transparency = transparency
	end
	p.Parent = parent
	return p
end

local function addFramedSign(
	parent: BasePart,
	text: string,
	strokeColor: Color3,
	textColor: Color3,
	pixelsPerStud: number
): { TextLabel }
	local labels: { TextLabel } = {}
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = pixelsPerStud
		sg.Parent = parent

		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = Color3.fromRGB(18, 28, 34)
		f.BorderSizePixel = 0
		f.Parent = sg

		local pad = Instance.new("UIPadding", f)
		pad.PaddingLeft = UDim.new(0.05, 0)
		pad.PaddingRight = UDim.new(0.05, 0)
		pad.PaddingTop = UDim.new(0.08, 0)
		pad.PaddingBottom = UDim.new(0.08, 0)

		local s = Instance.new("UIStroke", f)
		s.Color = strokeColor
		s.Thickness = 3.5
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.TextColor3 = textColor
		l.Font = Enum.Font.GothamBold
		l.TextScaled = true
		l.TextWrapped = true
		l.Text = text
		l.Parent = f
		table.insert(labels, l)
	end
	return labels
end

local function addBillboardTag(parent: Instance, text: string, accentColor: Color3, yOffset: number)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(164, 32)
	bb.MaxDistance = 38
	bb.StudsOffsetWorldSpace = Vector3.new(0, yOffset, 0)
	bb.AlwaysOnTop = false
	bb.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(16, 26, 23)
	lbl.BackgroundTransparency = 0.12
	lbl.Text = text
	lbl.TextColor3 = accentColor
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 12
	lbl.Parent = bb
	Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 8)
	local stroke = Instance.new("UIStroke", lbl)
	stroke.Color = accentColor
	stroke.Thickness = 1.4
	stroke.Transparency = 0.35
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
end

local function attachPrompt(
	parent: Instance,
	actionText: string,
	objectText: string,
	callback: (Player) -> ()
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.MaxActivationDistance = 11
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	prompt.Triggered:Connect(callback)
	return prompt
end

local function buildHomeStation(
	model: Model,
	pos: Vector3,
	stationName: string,
	accentColor: Color3,
	badgeText: string,
	actionText: string,
	objectText: string,
	onUse: (Player) -> ()
): Part
	makePart(model, stationName .. "_Plinth", Vector3.new(3.2, 0.8, 3.2),
		CFrame.new(pos + Vector3.new(0, 0.4, 0)),
		GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
	local pillar = makePart(model, stationName .. "_Body", Vector3.new(2.0, 2.2, 2.0),
		CFrame.new(pos + Vector3.new(0, 1.9, 0)),
		Color3.fromRGB(238, 234, 224), Enum.Material.Marble, true)
	local orb = makePart(model, stationName .. "_Core", Vector3.new(1.3, 1.3, 1.3),
		CFrame.new(pos + Vector3.new(0, 3.85, 0)) * CFrame.Angles(0, math.rad(45), 0),
		accentColor, Enum.Material.Neon, false, Enum.PartType.Ball)
	local light = Instance.new("PointLight")
	light.Color = accentColor
	light.Brightness = 0.9
	light.Range = 14
	light.Shadows = false
	light.Parent = orb

	addBillboardTag(orb, badgeText, accentColor, 1.8)
	attachPrompt(pillar, actionText, objectText, onUse)
	return pillar
end

local function slotPosition(slotIndex: number): Vector3
	-- Offset angle by +15 deg so villas never block the West Quarry (-X) or East Boss (+X) bridges
	local angle = ((slotIndex - 1) * (math.pi * 2 / MAX_VILLA_SLOTS)) + (math.pi / 12)
	local r = GameConfig.World.villaRingRadius
	local centerY = GameConfig.World.islandTopY - 3
	return Vector3.new(math.cos(angle) * r, centerY, math.sin(angle) * r)
end

local function buildVillaPlot(plotName: string, pos: Vector3, ownerUserId: number, landTier: number): Part
	local folder = Workspace:FindFirstChild("GardenPlots")
	if not folder then
		local f = Instance.new("Folder")
		f.Name = "GardenPlots"
		f.Parent = Workspace
		folder = f
	end

	-- Preserve existing planted Villa plots safely when upgrading House Level
	local existing = folder:FindFirstChild(plotName)
	if existing and existing:IsA("Part") then
		existing:SetAttribute("OwnerUserId", ownerUserId)
		existing:SetAttribute("LandTier", landTier)
		local lbl = existing:FindFirstChild("PlotLabel")
		if lbl then
			local txt = lbl:FindFirstChildOfClass("TextLabel")
			if txt then
				txt.Text = if existing:GetAttribute("Crop") == nil
					then ("✨ VILLA PLOT (T" .. tostring(landTier) .. ")")
					else txt.Text
			end
		end
		return existing
	end

	local p = Instance.new("Part")
	p.Name = plotName
	p.Size = GameConfig.Plots.size
	p.Position = pos
	p.Anchored = true
	p.CanCollide = true
	p.Material = Enum.Material.Ground
	p.Color = GameConfig.Visual.soilDark
	p:SetAttribute("IsGardenPlot", true)
	p:SetAttribute("OwnerUserId", ownerUserId)
	p:SetAttribute("LandTier", landTier)
	p:SetAttribute("Growth", 0)
	p:SetAttribute("Watered", false)
	p:SetAttribute("Mutation", "Normal")

	local frame = Instance.new("Model")
	frame.Name = "PlanterFrame"
	local halfX = p.Size.X / 2 + 0.35
	local halfZ = p.Size.Z / 2 + 0.35
	for _, rail in ipairs({
		{ s = Vector3.new(p.Size.X + 1.2, 0.75, 0.55), p = Vector3.new(0, 0.25, -halfZ) },
		{ s = Vector3.new(p.Size.X + 1.2, 0.75, 0.55), p = Vector3.new(0, 0.25, halfZ) },
		{ s = Vector3.new(0.55, 0.75, p.Size.Z), p = Vector3.new(-halfX, 0.25, 0) },
		{ s = Vector3.new(0.55, 0.75, p.Size.Z), p = Vector3.new(halfX, 0.25, 0) },
	}) do
		makePart(frame, "Rail", rail.s, CFrame.new(pos + rail.p),
			Color3.fromRGB(230, 224, 210), Enum.Material.Marble, false)
	end
	for _, corner in ipairs({
		Vector3.new(-halfX, 0.65, -halfZ), Vector3.new(halfX, 0.65, -halfZ),
		Vector3.new(-halfX, 0.65, halfZ), Vector3.new(halfX, 0.65, halfZ),
	}) do
		makePart(frame, "Finial", Vector3.new(0.6, 0.6, 0.6), CFrame.new(pos + corner),
			GameConfig.Visual.gold, Enum.Material.Neon, false, Enum.PartType.Ball)
	end
	frame.Parent = p

	local bb = Instance.new("BillboardGui")
	bb.Name = "PlotLabel"
	bb.MaxDistance = 42
	bb.Size = UDim2.fromOffset(150, 34)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0)
	bb.Parent = p
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(20, 32, 42)
	lbl.BackgroundTransparency = 0.14
	lbl.Text = "✨ VILLA PLOT (T" .. tostring(landTier) .. ")"
	lbl.TextColor3 = Color3.fromRGB(255, 226, 130)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.Parent = bb
	Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 8)

	p.Parent = folder
	return p
end

local function updateVillaSigns(player: Player)
	local rec = villas[player]
	if not rec then
		return
	end
	local data = DataManager.GetData(player)
	local asc = if data then data.rebirths else 0
	local bosses = if data then data.bossKills else 0
	local lv = if data then data.houseLevel else rec.houseLevel
	local tier = GameConfig.GetHouseTier(lv)
	local tierTitle = if tier then ("Lv." .. tostring(lv) .. " " .. tier.name) else ("Lv." .. tostring(lv) .. " Sky Villa")
	local text = player.Name .. "'s " .. tierTitle .. "\n✨ Ascensions: " .. tostring(asc) .. "  |  ⚔ Bosses: " .. tostring(bosses)
	for _, lbl in ipairs(rec.signLabels) do
		lbl.Text = text
	end
end

local function pushVillas(targetPlayer: Player?)
	local ev = RemoteManager.GetEvent("VillasUpdated")
	if not ev then
		return
	end
	local list: { any } = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local rec = villas[plr]
		if rec then
			local data = DataManager.GetData(plr)
			table.insert(list, {
				userId = plr.UserId,
				name = plr.Name,
				slot = rec.slot,
				houseLevel = if data then data.houseLevel else rec.houseLevel,
				rebirths = if data then data.rebirths else 0,
				bossKills = if data then data.bossKills else 0,
				activePet = if data then data.activePet else nil,
				coins = if data then data.coins else 0,
			})
		end
	end
	table.sort(list, function(a, b)
		if a.houseLevel ~= b.houseLevel then
			return a.houseLevel > b.houseLevel
		end
		return a.rebirths > b.rebirths or (a.rebirths == b.rebirths and a.coins > b.coins)
	end)
	local payload = { villas = list }
	ev:SetAttribute("VillasJson", HttpService:JSONEncode(payload))
	if targetPlayer then
		ev:FireClient(targetPlayer, payload)
	else
		ev:FireAllClients(payload)
	end
end

local VILLA_PLOT_OFFSETS: { Vector3 } = {
	Vector3.new(-11, 1.25, 9),  -- Plot 1 (Lv.1+)
	Vector3.new(11, 1.25, 9),   -- Plot 2 (Lv.1+)
	Vector3.new(-18, 1.25, 1),  -- Plot 3 (Lv.4+)
	Vector3.new(18, 1.25, 1),   -- Plot 4 (Lv.7+)
	Vector3.new(0, 1.25, 15),   -- Plot 5 (Lv.10 Celestial Sky Palace)
}

local function constructVillaModel(player: Player, center: Vector3, houseLevel: number): (Model, { Part }, { TextLabel })
	local tier = GameConfig.GetHouseTier(houseLevel)
	local floorSize = if tier then tier.floorSize else 38
	local plotCount = if tier then tier.plotCount else 2
	local halfFloor = floorSize / 2
	local topY = center.Y + 3

	local model = Instance.new("Model")
	model.Name = "Villa_" .. tostring(player.UserId)

	-- Floating Sky Island Base + Sloped Craggy Under-cliff + Pointed Crystal Anchor Spire
	makePart(model, "BaseGrass", Vector3.new(floorSize, 6, floorSize), CFrame.new(center),
		Color3.fromRGB(98, 174, 108), Enum.Material.Grass, true)
	makePart(model, "UnderStone", Vector3.new(floorSize - 8, 5, floorSize - 8),
		CFrame.new(center - Vector3.new(0, 5, 0)),
		GameConfig.Visual.stoneDark, Enum.Material.Basalt, false)

	local anchorColor = if houseLevel >= 10 then Color3.fromRGB(255, 218, 92)
		elseif houseLevel >= 7 then Color3.fromRGB(186, 114, 255)
		elseif houseLevel >= 4 then Color3.fromRGB(98, 232, 168)
		else Color3.fromRGB(122, 232, 255)
	SculptUtil.buildCrystalSpire(model, "CrystalAnchor",
		CFrame.new(center - Vector3.new(0, 7.2, 0)) * CFrame.Angles(math.rad(180), math.rad(45), 0),
		5.2 + houseLevel * 0.35, 11 + houseLevel * 0.45, anchorColor, Enum.Material.Neon, 0.08)

	-- Perimeter Stone Balustrade Posts (Lv.2+)
	if houseLevel >= 2 then
		local postSpan = halfFloor - 2
		for _, signX in ipairs({ -1, 1 }) do
			for _, signZ in ipairs({ -1, 1 }) do
				makePart(model, "CornerPier", Vector3.new(2.2, 2.4, 2.2),
					CFrame.new(center.X + signX * postSpan, topY + 1.2, center.Z + signZ * postSpan),
					GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
				makePart(model, "CornerCap", Vector3.new(2.6, 0.4, 2.6),
					CFrame.new(center.X + signX * postSpan, topY + 2.5, center.Z + signZ * postSpan),
					GameConfig.Visual.gold, Enum.Material.Metal, false)
				local lantern = SculptUtil.makeOrganicPart(model, "CornerLantern", Vector3.new(1.15, 1.25, 1.15),
					CFrame.new(center.X + signX * postSpan, topY + 3.15, center.Z + signZ * postSpan),
					anchorColor, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
				local lgt = Instance.new("PointLight", lantern)
				lgt.Color = anchorColor
				lgt.Brightness = 0.95
				lgt.Range = 16
				lgt.Shadows = false
			end
		end
	end

	-- Evolving Marble Residence Floor Terrace
	local houseWidth = if houseLevel >= 7 then 26 elseif houseLevel >= 4 then 22 else 18
	local houseDepth = if houseLevel >= 7 then 20 else 18
	local houseZ = -6
	local roofHeight = if houseLevel >= 7 then 11.2 elseif houseLevel >= 4 then 10.2 else 9.0

	makePart(model, "MarblePlaza", Vector3.new(houseWidth, 0.55, houseDepth),
		CFrame.new(center.X, topY + 0.28, center.Z + houseZ),
		Color3.fromRGB(240, 238, 232), Enum.Material.Marble, true)

	-- Fluted Cylindrical Marble Columns, Stepped Bases & Golden Capitals
	local colX = houseWidth / 2 - 2.2
	local colFrontZ = houseZ + houseDepth / 2 - 1.8
	local colBackZ = houseZ - houseDepth / 2 + 1.8
	local colCoords = {
		Vector3.new(-colX, 0, colBackZ), Vector3.new(colX, 0, colBackZ),
		Vector3.new(-colX, 0, colFrontZ), Vector3.new(colX, 0, colFrontZ),
	}
	if houseLevel >= 4 then
		table.insert(colCoords, Vector3.new(-colX, 0, houseZ))
		table.insert(colCoords, Vector3.new(colX, 0, houseZ))
	end
	if houseLevel >= 7 then
		table.insert(colCoords, Vector3.new(-4.2, 0, colFrontZ))
		table.insert(colCoords, Vector3.new(4.2, 0, colFrontZ))
	end

	for _, colOff in ipairs(colCoords) do
		makePart(model, "ColumnPlinth", Vector3.new(0.55, 1.75, 1.75),
			CFrame.new(center.X + colOff.X, topY + 0.82, center.Z + colOff.Z) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(228, 224, 214), Enum.Material.Marble, true, Enum.PartType.Cylinder)
		makePart(model, "Column", Vector3.new(roofHeight, 1.18, 1.18),
			CFrame.new(center.X + colOff.X, topY + 0.55 + roofHeight / 2, center.Z + colOff.Z) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(244, 240, 232), Enum.Material.Marble, true, Enum.PartType.Cylinder)
		makePart(model, "ColumnCap", Vector3.new(0.65, 1.85, 1.85),
			CFrame.new(center.X + colOff.X, topY + 0.55 + roofHeight, center.Z + colOff.Z) * CFrame.Angles(0, 0, math.rad(90)),
			GameConfig.Visual.gold, Enum.Material.Metal, true, Enum.PartType.Cylinder)
	end

	-- Lv.2+: Conservatory Timber & Marble Back Wall + Cozy Hearth Fireplace
	if houseLevel >= 2 then
		makePart(model, "HouseBackWall", Vector3.new(houseWidth - 3.6, roofHeight - 0.6, 0.8),
			CFrame.new(center.X, topY + 0.55 + (roofHeight - 0.6) / 2, center.Z + colBackZ),
			GameConfig.Visual.wood, Enum.Material.WoodPlanks, true)
		makePart(model, "HearthStone", Vector3.new(5.2, 4.0, 1.6),
			CFrame.new(center.X, topY + 2.5, center.Z + colBackZ + 0.8),
			GameConfig.Visual.stoneDark, Enum.Material.Cobblestone, true)
		makePart(model, "HearthMantel", Vector3.new(5.8, 0.45, 2.0),
			CFrame.new(center.X, topY + 4.6, center.Z + colBackZ + 0.9),
			GameConfig.Visual.woodDark, Enum.Material.Wood, true)
		local embers = makePart(model, "HearthEmbers", Vector3.new(2.6, 1.5, 0.9),
			CFrame.new(center.X, topY + 1.5, center.Z + colBackZ + 1.3),
			Color3.fromRGB(255, 148, 48), Enum.Material.Neon, false)
		local fireEm = Instance.new("ParticleEmitter", embers)
		fireEm.Color = ColorSequence.new(Color3.fromRGB(255, 214, 96), Color3.fromRGB(255, 86, 28))
		fireEm.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		fireEm.Rate = 12
		fireEm.Lifetime = NumberRange.new(0.4, 0.9)
		fireEm.Speed = NumberRange.new(1.5, 3.2)
		fireEm.LightEmission = 0.9
		local hLight = Instance.new("PointLight")
		hLight.Color = Color3.fromRGB(255, 178, 92)
		hLight.Brightness = 1.4
		hLight.Range = 26
		hLight.Shadows = false
		hLight.Parent = embers
	end

	-- Lv.3+: Botanical Glass Atrium Side Windows (leaves doorways completely open)
	if houseLevel >= 3 then
		for _, side in ipairs({ -1, 1 }) do
			makePart(model, "GlassAtriumPane", Vector3.new(0.28, roofHeight - 2.4, houseDepth - 6.2),
				CFrame.new(center.X + side * (colX), topY + 0.55 + (roofHeight - 1.2) / 2, center.Z + houseZ),
				GameConfig.Visual.glassTint, Enum.Material.Glass, true, nil, 0.42)
			makePart(model, "WindowSill", Vector3.new(0.95, 1.4, houseDepth - 5.2),
				CFrame.new(center.X + side * (colX), topY + 1.2, center.Z + houseZ),
				Color3.fromRGB(232, 228, 218), Enum.Material.Marble, true)
		end
	end

	-- Pitched Conservatory Roof Progression: Slate Gazebo (1-3) -> Glass & Timber Manor (4-8) -> Observatory Dome + Halo (9-10)
	local roofColor = if houseLevel >= 10 then Color3.fromRGB(48, 38, 86)
		elseif houseLevel >= 7 then Color3.fromRGB(46, 86, 68)
		elseif houseLevel >= 4 then Color3.fromRGB(96, 48, 56)
		else Color3.fromRGB(54, 114, 156)

	local roofY = topY + 0.8 + roofHeight
	-- Carved Cornice Frieze Frame
	makePart(model, "VillaCornice", Vector3.new(houseWidth + 2.2, 0.95, houseDepth + 2.2),
		CFrame.new(center.X, roofY, center.Z + houseZ),
		GameConfig.Visual.woodDark, Enum.Material.Wood, true)

	local roofPitchH = if houseLevel >= 4 then 4.6 else 3.8
	local roofHalfD = (houseDepth + 2.4) * 0.5
	local roofSlopeMat = if houseLevel >= 4 then GameConfig.Visual.glassTint else roofColor
	local slopeMaterial = if houseLevel >= 4 then Enum.Material.Glass else Enum.Material.Slate
	local slopeTrans = if houseLevel >= 4 then 0.28 else 0

	for _, slopeDir in ipairs({ -1, 1 }) do
		local wRoof = Instance.new("WedgePart")
		wRoof.Name = if slopeDir == 1 then "RoofSlopeFront" else "RoofSlopeBack"
		wRoof.Size = Vector3.new(houseWidth + 2.4, roofPitchH, roofHalfD)
		wRoof.CFrame = CFrame.new(center.X, roofY + 0.45 + roofPitchH * 0.5, center.Z + houseZ + slopeDir * roofHalfD * 0.5)
			* CFrame.Angles(0, if slopeDir == 1 then math.rad(180) else 0, 0)
		wRoof.Color = roofSlopeMat
		wRoof.Material = slopeMaterial
		wRoof.Transparency = slopeTrans
		wRoof.Anchored = true
		wRoof.CanCollide = false
		wRoof.Parent = model
	end
	-- Ridge Beam & Side Gable Finials
	makePart(model, "RoofRidgeBeam", Vector3.new(houseWidth + 2.8, 0.55, 0.95),
		CFrame.new(center.X, roofY + 0.45 + roofPitchH, center.Z + houseZ),
		GameConfig.Visual.gold, Enum.Material.Metal, false)
	SculptUtil.buildCrystalSpire(model, "VillaSpire",
		CFrame.new(center.X, roofY + 0.65 + roofPitchH, center.Z + houseZ),
		2.2, 4.6, GameConfig.Visual.gold, Enum.Material.Neon, 0.06)

	-- Lv.6+: Multi-Arm Hanging Crystal Chandelier inside living hall
	if houseLevel >= 6 then
		makePart(model, "ChandelierChain", Vector3.new(0.24, 2.4, 0.24),
			CFrame.new(center.X, topY + roofHeight - 0.8, center.Z + houseZ),
			GameConfig.Visual.gold, Enum.Material.Metal, false)
		local chCore = makePart(model, "ChandelierOrb", Vector3.new(0.9, 2.8, 2.8),
			CFrame.new(center.X, topY + roofHeight - 2.1, center.Z + houseZ) * CFrame.Angles(0, 0, math.rad(90)),
			GameConfig.Visual.gold, Enum.Material.Metal, false, Enum.PartType.Cylinder)
		for bulbIdx = 1, 4 do
			local bAng = (bulbIdx - 1) * (math.pi * 0.5)
			SculptUtil.makeOrganicPart(model, "ChandelierBulb" .. tostring(bulbIdx),
				Vector3.new(0.75, 0.95, 0.75),
				CFrame.new(center.X + math.cos(bAng) * 1.45, topY + roofHeight - 2.3, center.Z + houseZ + math.sin(bAng) * 1.45),
				Color3.fromRGB(255, 232, 165), Enum.Material.Neon, Enum.MeshType.Sphere, nil)
		end
		local chLight = Instance.new("PointLight")
		chLight.Color = Color3.fromRGB(255, 228, 165)
		chLight.Brightness = 1.65
		chLight.Range = 36
		chLight.Shadows = false
		chLight.Parent = chCore
	end

	-- Lv.8+: Dragonstone Banners on Front Columns
	if houseLevel >= 8 then
		for _, bx in ipairs({ -4.2, 4.2 }) do
			makePart(model, "DragonBanner", Vector3.new(1.5, 4.8, 0.25),
				CFrame.new(center.X + bx, topY + roofHeight - 2.8, center.Z + colFrontZ + 0.75),
				Color3.fromRGB(186, 46, 56), Enum.Material.Fabric, false)
			makePart(model, "BannerCrest", Vector3.new(1.7, 0.45, 0.35),
				CFrame.new(center.X + bx, topY + roofHeight - 0.5, center.Z + colFrontZ + 0.75),
				GameConfig.Visual.gold, Enum.Material.Metal, false)
		end
	end

	-- Lv.9+: Aether Courtyard Fountain with Rising Water Spray & Ribbed Sky Observatory Dome
	if houseLevel >= 9 then
		SculptUtil.makeOrganicPart(model, "ObservatoryDome", Vector3.new(9.6, 6.8, 9.6),
			CFrame.new(center.X, roofY + 3.2 + roofPitchH * 0.55, center.Z + houseZ),
			Color3.fromRGB(132, 224, 255), Enum.Material.Glass, Enum.MeshType.Sphere, 0.32)
		local fPos = Vector3.new(center.X, topY, center.Z + colFrontZ + 2.8)
		makePart(model, "FountainBasin", Vector3.new(0.85, 4.8, 4.8),
			CFrame.new(fPos + Vector3.new(0, 0.42, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(238, 236, 232), Enum.Material.Marble, true, Enum.PartType.Cylinder)
		local fWater = makePart(model, "FountainWater", Vector3.new(0.4, 3.9, 3.9),
			CFrame.new(fPos + Vector3.new(0, 0.80, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(115, 225, 255), Enum.Material.Neon, false, Enum.PartType.Cylinder)
		SculptUtil.makeOrganicPart(model, "FountainSpout", Vector3.new(1.1, 1.8, 1.1),
			CFrame.new(fPos + Vector3.new(0, 1.4, 0)),
			Color3.fromRGB(238, 236, 232), Enum.Material.Marble, Enum.MeshType.Sphere, nil)
		local waterSpray = Instance.new("ParticleEmitter", fWater)
		waterSpray.Color = ColorSequence.new(Color3.fromRGB(178, 240, 255), Color3.new(1, 1, 1))
		waterSpray.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.05) })
		waterSpray.Rate = 22
		waterSpray.Lifetime = NumberRange.new(0.6, 1.0)
		waterSpray.Speed = NumberRange.new(4, 6.5)
		waterSpray.Acceleration = Vector3.new(0, -14, 0)
	end

	-- Lv.10 MAX: Smooth 20-Segment Floating Celestial Palace Golden Halo Ring
	if houseLevel >= 10 then
		local haloY = roofY + 6.4 + roofPitchH * 0.55
		local rHalo = 13.5
		local segCount = 20
		local segLen = (2 * math.pi * rHalo) / segCount
		for idx = 1, segCount do
			local ang = (idx - 1) * (math.pi * 2 / segCount)
			SculptUtil.makeOrganicPart(model, "CelestialHaloNode" .. tostring(idx),
				Vector3.new(segLen * 1.08, 0.55, 0.72),
				CFrame.new(center.X + math.cos(ang) * rHalo, haloY, center.Z + houseZ + math.sin(ang) * rHalo)
					* CFrame.Angles(0, -ang + math.pi / 2, 0),
				Color3.fromRGB(255, 220, 96), Enum.Material.Neon, Enum.MeshType.Sphere, nil)
		end
	end

	-- Central Trophy Showcase Pedestal
	makePart(model, "TrophyPedestal", Vector3.new(4, 2.0, 4),
		CFrame.new(center.X, topY + 1.0, center.Z + houseZ),
		Color3.fromRGB(36, 44, 58), Enum.Material.Slate, true)
	local gemColor = if houseLevel >= 10 then Color3.fromRGB(255, 218, 92)
		elseif houseLevel >= 6 then Color3.fromRGB(168, 114, 255)
		else Color3.fromRGB(112, 214, 255)
	makePart(model, "TrophyGem", Vector3.new(1.8 + houseLevel * 0.08, 1.8 + houseLevel * 0.08, 1.8 + houseLevel * 0.08),
		CFrame.new(center.X, topY + 3.4, center.Z + houseZ) * CFrame.Angles(0.5, 0.8, 0.3),
		gemColor, Enum.Material.Neon, false)

	-- ── Reusable Interactive Home Stations inside your Sky Villa ──────────────
	-- 1. Lv.1+ Architect House Upgrade Console (front-west veranda)
	buildHomeStation(
		model,
		Vector3.new(center.X - 6.0, topY, center.Z + colFrontZ + 1.8),
		"ArchitectConsole",
		Color3.fromRGB(255, 216, 102),
		"🏡 HOUSE LV." .. tostring(houseLevel) .. "/" .. tostring(GameConfig.HouseMaxLevel),
		"Upgrade / Inspect Sky House",
		"Sky Architect Console",
		function(visitor: Player)
			if visitor ~= player then
				notify(visitor, player.Name .. "'s " .. (if tier then tier.name else "Sky Villa") .. " (Lv." .. tostring(houseLevel) .. ")", "Info")
				return
			end
			local ev = RemoteManager.GetEvent("OpenShop")
			if ev then ev:FireClient(visitor, "Home") end
		end
	)

	-- 2. Lv.2+ Home Seed Terminal (west interior)
	if houseLevel >= 2 then
		buildHomeStation(
			model,
			Vector3.new(center.X - 6.8, topY + 0.55, center.Z + houseZ - 2.8),
			"HomeSeedStation",
			Color3.fromRGB(98, 232, 134),
			"🌱 HOME SEEDS",
			"Open Seed Shop",
			"Home Seed Terminal",
			function(visitor: Player)
				local ev = RemoteManager.GetEvent("OpenShop")
				if ev then ev:FireClient(visitor, "Seeds") end
			end
		)
	end

	-- 3. Lv.3+ Home Pro Gear & Ascension Workbench (east interior)
	if houseLevel >= 3 then
		buildHomeStation(
			model,
			Vector3.new(center.X + 6.8, topY + 0.55, center.Z + houseZ - 2.8),
			"HomeGearStation",
			Color3.fromRGB(110, 206, 255),
			"⚒ PRO GEAR",
			"Upgrade Tools & Ascend",
			"Home Pro Gear Stand",
			function(visitor: Player)
				local ev = RemoteManager.GetEvent("OpenShop")
				if ev then ev:FireClient(visitor, "Upgrades") end
			end
		)
	end

	-- 4. Lv.4+ Personal Blacksmith Anvil (east wing)
	if houseLevel >= 4 then
		buildHomeStation(
			model,
			Vector3.new(center.X + 7.2, topY + 0.55, center.Z + houseZ + 3.2),
			"HomeForgeStation",
			Color3.fromRGB(255, 136, 76),
			"🔥 HOME FORGE",
			"Open Mining & Forge",
			"Personal Blacksmith Anvil",
			function(visitor: Player)
				local ev = RemoteManager.GetEvent("OpenShop")
				if ev then ev:FireClient(visitor, "Forge") end
			end
		)
	end

	-- 5. Lv.5+ Indoor White World Door & Weather Console (west wing)
	if houseLevel >= 5 then
		buildHomeStation(
			model,
			Vector3.new(center.X - 7.2, topY + 0.55, center.Z + houseZ + 3.2),
			"HomeWeatherStation",
			Color3.fromRGB(145, 224, 255),
			"🌦 SKY WEATHER",
			"Control World Weather",
			"Home Weather Machine",
			function(visitor: Player)
				local ev = RemoteManager.GetEvent("OpenWorldStore")
				if ev then ev:FireClient(visitor, "weather") end
			end
		)
		buildHomeStation(
			model,
			Vector3.new(center.X - 3.6, topY + 0.55, center.Z + colBackZ + 2.5),
			"HomeWorldDoorStation",
			Color3.fromRGB(246, 250, 255),
			"🚪 WORLD DOOR",
			"Enter World Door",
			"Home White World Door",
			function(visitor: Player)
				local ev = RemoteManager.GetEvent("OpenShop")
				if ev then ev:FireClient(visitor, "Visit") end
			end
		)
	end

	-- 6. Lv.6+ Indoor Pet Sanctuary Cushion
	if houseLevel >= 6 then
		buildHomeStation(
			model,
			Vector3.new(center.X + 3.6, topY + 0.55, center.Z + colBackZ + 2.5),
			"HomePetStation",
			Color3.fromRGB(224, 128, 255),
			"🐉 PET SANCTUARY",
			"Manage Dragon & Sky Pets",
			"Home Pet Cushion",
			function(visitor: Player)
				local ev = RemoteManager.GetEvent("OpenShop")
				if ev then ev:FireClient(visitor, "PetShop") end
			end
		)
	end

	-- 7. Lv.8+ Dragonstone Citadel Boss Shrine (front-east veranda)
	if houseLevel >= 8 then
		buildHomeStation(
			model,
			Vector3.new(center.X + 6.0, topY, center.Z + colFrontZ + 1.8),
			"HomeBossStation",
			Color3.fromRGB(238, 76, 92),
			"⚔ BOSS CITADEL",
			"Open Boss Citadel",
			"Dragonstone War Shrine",
			function(visitor: Player)
				local ev = RemoteManager.GetEvent("OpenShop")
				if ev then ev:FireClient(visitor, "Boss") end
			end
		)
	end

	-- Return Sky Portal (south arrival plaza, scales cleanly with island edge)
	local southZ = halfFloor - 4.2
	local returnPad = makePart(model, "ReturnPortal", Vector3.new(0.5, 6.2, 6.2),
		CFrame.new(center.X, topY + 0.35, center.Z + southZ) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(76, 198, 255), Enum.Material.Neon, false, Enum.PartType.Cylinder)
	attachPrompt(returnPad, "Return to Main Island", "Sky Portal", function(visitor: Player)
		local char = visitor.Character
		if char then
			char:PivotTo(CFrame.new(GameConfig.World.lobbySpawn + Vector3.new(0, 4, 0)))
		end
	end)

	-- Welcome Signboard
	local signX = math.min(11, halfFloor - 6)
	makePart(model, "SignPost", Vector3.new(0.6, 4.2, 0.6),
		CFrame.new(center.X + signX, topY + 2.1, center.Z + southZ - 1.5),
		GameConfig.Visual.woodDark, Enum.Material.Wood, true)
	local signBoard = makePart(model, "SignBoard", Vector3.new(10.5, 3.0, 0.5),
		CFrame.new(center.X + signX, topY + 5.0, center.Z + southZ - 1.5),
		Color3.fromRGB(18, 28, 34), Enum.Material.Slate, false)
	local signLabels = addFramedSign(signBoard, player.Name .. "'s Sky Villa", GameConfig.Visual.gold, GameConfig.Visual.cream, 40)

	-- Build 2..5 Persistent Villa Farm Plots (preserves existing planted crops on House Upgrade!)
	local plotsList: { Part } = {}
	local plotLandTier = math.max(2, houseLevel + 1)
	for i = 1, math.min(plotCount, #VILLA_PLOT_OFFSETS) do
		local off = VILLA_PLOT_OFFSETS[i]
		local p = buildVillaPlot(
			"Plot_Villa_" .. tostring(player.UserId) .. "_" .. tostring(i),
			Vector3.new(center.X + off.X, topY + off.Y, center.Z + off.Z),
			player.UserId,
			plotLandTier
		)
		table.insert(plotsList, p)
	end

	model.Parent = villaFolder
	return model, plotsList, signLabels
end

local function buildPlayerVilla(player: Player)
	if villas[player] or not villaFolder then
		return
	end
	local chosenSlot: number? = nil
	for s = 1, MAX_VILLA_SLOTS do
		if not usedSlots[s] then
			chosenSlot = s
			break
		end
	end
	if not chosenSlot then
		return
	end
	usedSlots[chosenSlot] = true
	player:SetAttribute("VillaSlot", chosenSlot)

	local center = slotPosition(chosenSlot)
	local data = DataManager.GetData(player)
	local houseLevel = if data then data.houseLevel else 1
	local model, plotsList, signLabels = constructVillaModel(player, center, houseLevel)

	villas[player] = {
		slot = chosenSlot,
		center = center,
		houseLevel = houseLevel,
		model = model,
		plots = plotsList,
		signLabels = signLabels,
	}
	updateVillaSigns(player)
	pushVillas()
end

local function rebuildPlayerVilla(player: Player)
	local rec = villas[player]
	if not rec or not villaFolder then
		buildPlayerVilla(player)
		return
	end
	local data = DataManager.GetData(player)
	local houseLevel = if data then data.houseLevel else 1
	if rec.model.Parent then
		rec.model:Destroy()
	end
	local model, plotsList, signLabels = constructVillaModel(player, rec.center, houseLevel)
	rec.houseLevel = houseLevel
	rec.model = model
	rec.plots = plotsList
	rec.signLabels = signLabels
	updateVillaSigns(player)
	pushVillas()
end

local function destroyPlayerVilla(player: Player)
	local rec = villas[player]
	if not rec then
		return
	end
	usedSlots[rec.slot] = nil
	for _, p in ipairs(rec.plots) do
		if p.Parent then
			p:Destroy()
		end
	end
	if rec.model.Parent then
		rec.model:Destroy()
	end
	villas[player] = nil
	pushVillas()
end

local function teleportPlayerTo(player: Player, targetCF: CFrame)
	local char = player.Character
	if not char then
		return
	end
	char:PivotTo(targetCF)
end

local function buildPublicWorlds()
	local old = Workspace:FindFirstChild("PublicSkyWorlds")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "PublicSkyWorlds"

	for _, worldCfg in ipairs(GameConfig.PublicWorlds) do
		local c = worldCfg.center
		local topY = c.Y + 3
		local m = Instance.new("Model")
		m.Name = "PublicWorld_" .. worldCfg.id

		makePart(m, "BaseGrass", Vector3.new(44, 6, 44), CFrame.new(c),
			Color3.fromRGB(98, 174, 108), Enum.Material.Grass, true)
		makePart(m, "UnderStone", Vector3.new(36, 5, 36), CFrame.new(c - Vector3.new(0, 5, 0)),
			GameConfig.Visual.stoneDark, Enum.Material.Slate, false)
		makePart(m, "AnchorCrystal", Vector3.new(6, 10, 6),
			CFrame.new(c - Vector3.new(0, 12, 0)) * CFrame.Angles(0, math.rad(45), 0),
			worldCfg.themeColor, Enum.Material.Neon, false)
		makePart(m, "MarblePlaza", Vector3.new(20, 0.5, 18), CFrame.new(c.X, topY + 0.25, c.Z - 4),
			Color3.fromRGB(240, 238, 232), Enum.Material.Marble, true)

		-- Themed Corner Obelisks
		for _, off in ipairs({
			Vector3.new(-15, 0, -15), Vector3.new(15, 0, -15),
			Vector3.new(-15, 0, 15), Vector3.new(15, 0, 15),
		}) do
			makePart(m, "ObeliskBase", Vector3.new(2.8, 5.5, 2.8),
				CFrame.new(c.X + off.X, topY + 2.75, c.Z + off.Z),
				GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
			makePart(m, "ObeliskGem", Vector3.new(1.8, 2.4, 1.8),
				CFrame.new(c.X + off.X, topY + 7.2, c.Z + off.Z) * CFrame.Angles(0, math.rad(45), 0),
				worldCfg.themeColor, Enum.Material.Neon, false)
		end

		-- Dedicated Dragon Sanctuary landmark on the DRAGONS public island.
		-- Keep the 13-piece native build compact and north of the crop approach:
		-- 8 architectural parts plus the 5-piece crystal spire; no lights/emitters.
		if worldCfg.id == "DRAGONS" then
			local monumentCenter = Vector3.new(c.X, topY, c.Z - 5.5)
			makePart(m, "SanctuaryMonumentBase", Vector3.new(11, 0.9, 9),
				CFrame.new(monumentCenter + Vector3.new(0, 0.45, 0)),
				GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
			makePart(m, "SanctuaryMonumentStep", Vector3.new(8.6, 0.5, 6.8),
				CFrame.new(monumentCenter + Vector3.new(0, 1.15, 0)),
				GameConfig.Visual.cream, Enum.Material.Marble, true)
			for _, side in ipairs({ -1, 1 }) do
				makePart(m, "SanctuaryPillar", Vector3.new(1.15, 5, 1.15),
					CFrame.new(monumentCenter + Vector3.new(side * 3.1, 3.8, 0)),
					GameConfig.Visual.cream, Enum.Material.Marble, false)
				local wing = Instance.new("WedgePart")
				wing.Name = "SanctuaryWing"
				wing.Size = Vector3.new(1.1, 3.6, 1.2)
				wing.CFrame = CFrame.new(monumentCenter + Vector3.new(side * 4.65, 4.25, 0))
					* CFrame.Angles(0, 0, math.rad(side * -28))
				wing.Color = GameConfig.Visual.gold
				wing.Material = Enum.Material.Metal
				wing.Anchored = true
				wing.CanCollide = false
				wing.Parent = m
			end
			makePart(m, "SanctuaryLintel", Vector3.new(8.2, 1, 1.1),
				CFrame.new(monumentCenter + Vector3.new(0, 6.1, 0)),
				GameConfig.Visual.stoneDark, Enum.Material.Slate, false)
			makePart(m, "SanctuaryGoldInlay", Vector3.new(8.4, 0.16, 1.18),
				CFrame.new(monumentCenter + Vector3.new(0, 6.68, 0)),
				GameConfig.Visual.gold, Enum.Material.Metal, false)
			SculptUtil.buildCrystalSpire(m, "SanctuaryHeart",
				CFrame.new(monumentCenter + Vector3.new(0, 1.45, 0)),
				1.45, 3.7, GameConfig.Palette.crystalCyan, Enum.Material.Glass, 0.12)
		end

		-- Featured Signboard
		local sign = makePart(m, "WorldSign", Vector3.new(14, 3.6, 0.7),
			CFrame.new(c.X, topY + 6.5, c.Z - 14),
			Color3.fromRGB(18, 26, 36), Enum.Material.Slate, false)
		addFramedSign(sign, worldCfg.icon .. " " .. worldCfg.id .. "\n" .. worldCfg.name,
			worldCfg.themeColor, GameConfig.Visual.cream, 42)

		-- White World Door Return Portal
		makePart(m, "ReturnArch", Vector3.new(6.8, 8.2, 1.2),
			CFrame.new(c.X, topY + 4.1, c.Z + 17),
			GameConfig.Visual.cream, Enum.Material.Marble, true)
		local doorCore = makePart(m, "ReturnDoorCore", Vector3.new(4.4, 6.6, 0.8),
			CFrame.new(c.X, topY + 3.5, c.Z + 16.75),
			Color3.fromRGB(245, 250, 255), Enum.Material.Neon, false)
		attachPrompt(doorCore, "Return to Main World", "White World Door", function(visitor: Player)
			teleportPlayerTo(visitor, CFrame.new(GameConfig.World.lobbySpawn + Vector3.new(0, 4, 0)))
		end)

		-- Bonus Shared Public World Farm Plots
		local plotCount = worldCfg.plotCount or 2
		for idx = 1, plotCount do
			local xOff = -((plotCount - 1) * 5.5) + (idx - 1) * 11
			buildVillaPlot("Plot_World_" .. worldCfg.id .. "_" .. tostring(idx),
				Vector3.new(c.X + xOff, topY + 1.25, c.Z + 5), 0, 3)
		end

		m.Parent = folder
	end
	folder.Parent = Workspace
end

local function onUpgradeHouse(player: Player)
	local data = DataManager.GetData(player)
	if not data then
		return
	end
	local curLv = data.houseLevel or 1
	if curLv >= GameConfig.HouseMaxLevel then
		notify(player, "Your Celestial Sky Palace is already MAX Lv." .. tostring(GameConfig.HouseMaxLevel) .. "!", "Info")
		return
	end
	local nextLv = curLv + 1
	local nextTier = GameConfig.GetHouseTier(nextLv)
	if not nextTier then
		return
	end
	local cost = nextTier.cost or 0
	if data.coins < cost then
		notify(player, "Need " .. tostring(cost) .. " Coins to upgrade to Lv." .. tostring(nextLv) .. " (" .. nextTier.name .. ").", "Warning")
		return
	end
	data.coins -= cost
	data.houseLevel = nextLv
	rebuildPlayerVilla(player)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	notify(player, nextTier.icon .. " Sky Home upgraded to Lv." .. tostring(nextLv) .. ": " .. nextTier.name .. "!", "Success")
end

local function getVillaSpawnCFrame(rec: VillaRecord): CFrame
	local tier = GameConfig.GetHouseTier(rec.houseLevel)
	local floorSize = if tier then tier.floorSize else 38
	local topY = rec.center.Y + 3
	return CFrame.new(rec.center.X, topY + 4, rec.center.Z + floorSize / 2 - 7)
end

local function onVisitPlayer(player: Player, targetUserId: any)
	if type(targetUserId) ~= "number" then
		return
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or not villas[target] then
		notify(player, "That player's Sky Villa is offline.", "Warning")
		return
	end
	local rec = villas[target]
	teleportPlayerTo(player, getVillaSpawnCFrame(rec))
	notify(player, "Visited " .. target.Name .. "'s Sky House!", "Success")
end

local function onTeleportZone(player: Player, zoneId: any)
	if type(zoneId) ~= "string" then
		return
	end
	local topY = GameConfig.World.islandTopY
	if zoneId == "lobby" then
		teleportPlayerTo(player, CFrame.new(GameConfig.World.lobbySpawn + Vector3.new(0, 4, 0)))
	elseif zoneId == "farm" then
		teleportPlayerTo(player, CFrame.new(0, topY + 4, -24))
	elseif zoneId == "quarry" then
		teleportPlayerTo(player, CFrame.new(GameConfig.World.quarryCenter + Vector3.new(20, 7, 10)))
	elseif zoneId == "boss" then
		teleportPlayerTo(player, CFrame.new(GameConfig.World.bossArenaCenter + Vector3.new(-22, 7, 10)))
	elseif zoneId == "villa" or zoneId == "home" then
		local rec = villas[player]
		if rec then
			teleportPlayerTo(player, getVillaSpawnCFrame(rec))
		else
			notify(player, "Your Sky House is still initializing.", "Info")
		end
	end
end

local function onJoinWorld(player: Player, rawQuery: any)
	if type(rawQuery) ~= "string" then
		return
	end
	local trimmed = string.match(rawQuery, "^%s*(.-)%s*$") or ""
	local q = string.upper(trimmed)
	if q == "" then
		notify(player, "Enter a World Name (e.g. STARFARM, CRYSTAL, DRAGONS, MYHOUSE, or Player Name)!", "Warning")
		return
	end
	local topY = GameConfig.World.islandTopY
	if q == "START" or q == "LOBBY" or q == "MAIN" then
		teleportPlayerTo(player, CFrame.new(GameConfig.World.lobbySpawn + Vector3.new(0, 4, 0)))
		notify(player, "🚪 Entered START · Main Sky Lobby!", "Success")
		return
	elseif q == "FARM" or q == "GREENHOUSE" or q == "GARDEN" then
		teleportPlayerTo(player, CFrame.new(0, topY + 4, -24))
		notify(player, "🚪 Entered FARM · Conservatory Plots!", "Success")
		return
	elseif q == "QUARRY" or q == "MINE" or q == "MINING" then
		teleportPlayerTo(player, CFrame.new(GameConfig.World.quarryCenter + Vector3.new(20, 7, 10)))
		notify(player, "🚪 Entered QUARRY · Crystal Mining Island!", "Success")
		return
	elseif q == "BOSS" or q == "CITADEL" or q == "ARENA" then
		teleportPlayerTo(player, CFrame.new(GameConfig.World.bossArenaCenter + Vector3.new(-22, 7, 10)))
		notify(player, "🚪 Entered BOSS · East Citadel Arena!", "Success")
		return
	elseif q == "VILLA" or q == "MYVILLA" or q == "HOUSE" or q == "MYHOUSE" or q == "HOME" then
		onTeleportZone(player, "villa")
		return
	end

	for _, w in ipairs(GameConfig.PublicWorlds) do
		if w.id == q or string.find(string.upper(w.name), q, 1, true) then
			teleportPlayerTo(player, CFrame.new(w.center.X, w.center.Y + 7, w.center.Z + 11))
			notify(player, "🚪 Entered " .. w.id .. " · " .. w.name .. "!", "Success")
			return
		end
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		local upperName = string.upper(plr.Name)
		if upperName == q or string.sub(upperName, 1, #q) == q then
			local rec = villas[plr]
			if rec then
				teleportPlayerTo(player, getVillaSpawnCFrame(rec))
				notify(player, "🚪 Entered " .. plr.Name .. "'s Sky House!", "Success")
				return
			end
		end
	end

	notify(player, "World '" .. q .. "' not found! Try STARFARM, CRYSTAL, DRAGONS, MYHOUSE, or QUARRY.", "Warning")
end

function WorldVisitManager.Init()
	if initialized then
		return
	end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()

	local existing = Workspace:FindFirstChild("PlayerVillas")
	if existing and existing:IsA("Folder") then
		villaFolder = existing
	else
		local f = Instance.new("Folder")
		f.Name = "PlayerVillas"
		f.Parent = Workspace
		villaFolder = f
	end

	buildPublicWorlds()

	local visitEv = RemoteManager.GetEvent("VisitPlayer")
	if visitEv then visitEv.OnServerEvent:Connect(onVisitPlayer) end
	local tpEv = RemoteManager.GetEvent("TeleportZone")
	if tpEv then tpEv.OnServerEvent:Connect(onTeleportZone) end
	local joinEv = RemoteManager.GetEvent("JoinWorld")
	if joinEv then joinEv.OnServerEvent:Connect(onJoinWorld) end
	local upgHouseEv = RemoteManager.GetEvent("UpgradeHouse")
	if upgHouseEv then upgHouseEv.OnServerEvent:Connect(onUpgradeHouse) end

	Players.PlayerAdded:Connect(function(plr: Player)
		task.spawn(function()
			local deadline = os.clock() + 10
			while os.clock() < deadline and plr.Parent == Players do
				if DataManager.GetData(plr) then
					buildPlayerVilla(plr)
					pushVillas(plr)
					return
				end
				task.wait(0.25)
			end
			if plr.Parent == Players then
				buildPlayerVilla(plr)
				pushVillas(plr)
			end
		end)
	end)

	Players.PlayerRemoving:Connect(destroyPlayerVilla)
	for _, plr in ipairs(Players:GetPlayers()) do
		task.spawn(buildPlayerVilla, plr)
	end

	task.spawn(function()
		while true do
			task.wait(8)
			for _, plr in ipairs(Players:GetPlayers()) do
				updateVillaSigns(plr)
			end
			pushVillas()
		end
	end)

	print("[CoOp] WorldVisitManager: upgradable Lv.1–10 sky houses, villa stations & world travel ready")
end

local ok, e = pcall(WorldVisitManager.Init)
if not ok then
	warn("[CoOp] WorldVisitManager.Init threw: " .. tostring(e))
end
return WorldVisitManager
