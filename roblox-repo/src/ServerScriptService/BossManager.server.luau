--!strict
-- ServerScriptService/BossManager.server.luau
-- Builds the 3D East Obsidian Boss Citadel Island and 3 bespoke movie-grade
-- articulated 3D Raid Bosses: Elder Crystal Golem, Ignis Sky Wyrm, and
-- Void Aether Overlord, with dynamic limb/wing/halo animation and AoE telegraphs.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local AssetIds = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("AssetIds"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local SculptUtil = require(script.Parent:WaitForChild("SculptUtil"))
local AssetLoader = require(script.Parent:WaitForChild("AssetLoader"))

local BossManager = {}

type ArticulatedPiece = {
	part: BasePart,
	relCF: CFrame,
}

type WingJoint = {
	side: number,
	shoulderOffset: Vector3,
	elbowOffset: Vector3,
	innerPieces: { ArticulatedPiece },
	outerPieces: { ArticulatedPiece },
}

type ActiveBossState = {
	id: string,
	cfg: any,
	model: Model,
	root: BasePart,
	baseHeight: number,
	posX: number,
	posZ: number,
	velX: number,
	velZ: number,
	leftArmPieces: { ArticulatedPiece },
	rightArmPieces: { ArticulatedPiece },
	leftArmPivot: Vector3,
	rightArmPivot: Vector3,
	leftLegPieces: { ArticulatedPiece },
	rightLegPieces: { ArticulatedPiece },
	leftLegPivot: Vector3,
	rightLegPivot: Vector3,
	wings: { WingJoint },
	tailSegs: { { distZ: number, heightY: number, pieces: { ArticulatedPiece } } },
	haloRings: { { pieces: { ArticulatedPiece }, relOffset: Vector3, speedX: number, speedZ: number } },
	hpBarFill: Frame,
	hpLabel: TextLabel,
	hp: number,
	maxHp: number,
	phase: number,
	phase2: boolean,
	attackTimer: number,
	attackCycle: number,
	slamWindup: number,
	slamFollowThrough: number,
	stunnedUntil: number,
	telegraphText: string,
	petDpsTimer: number,
	contributors: { [Player]: number },
}

local arenaFolder: Folder?
local activeBoss: ActiveBossState? = nil
local swingCooldown: { [Player]: number } = {}
local skillCooldowns: { [Player]: { [string]: number } } = {}
local respawnTimer = 4
local lastAutoIndex = 1
local initialized = false

local function notify(player: Player?, message: string, kind: string)
	local ev = RemoteManager.GetEvent("Notify")
	if ev then
		if player then
			ev:FireClient(player, message, kind)
		else
			ev:FireAllClients(message, kind)
		end
	end
end

local function pushBossState(targetPlayer: Player?)
	local ev = RemoteManager.GetEvent("BossUpdated")
	if not ev then return end
	local payload: any
	if activeBoss then
		payload = {
			active = true,
			id = activeBoss.id,
			name = activeBoss.cfg.name,
			icon = activeBoss.cfg.icon,
			rarity = activeBoss.cfg.rarity,
			hp = activeBoss.hp,
			maxHp = activeBoss.maxHp,
			phase2 = activeBoss.phase2,
			telegraph = activeBoss.telegraphText,
		}
	else
		payload = {
			active = false,
			respawnIn = math.max(0, math.ceil(respawnTimer)),
		}
	end
	if not targetPlayer then
		ev:SetAttribute("BossJson", HttpService:JSONEncode(payload))
		ev:FireAllClients(payload)
	else
		ev:SetAttribute("BossJson", HttpService:JSONEncode(payload))
		ev:FireClient(targetPlayer, payload)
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
	if shape then p.Shape = shape end
	if transparency then p.Transparency = transparency end
	p.Parent = parent
	return p
end

local function makeWedge(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	transparency: number?
): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material
	w.Anchored = true
	w.CanCollide = canCollide
	if transparency then w.Transparency = transparency end
	w.Parent = parent
	return w
end

local function buildArenaWorld()
	local existing = Workspace:FindFirstChild("BossArena")
	if existing then existing:Destroy() end

	local folder = Instance.new("Folder")
	folder.Name = "BossArena"
	folder.Parent = Workspace
	arenaFolder = folder

	local bc = GameConfig.World.bossArenaCenter
	local topY = bc.Y + 3 -- 51
	local islandTopY = GameConfig.World.islandTopY

	-- Connecting Obsidian Citadel Bridge
	local bridgeLen = 70
	local bridgeCenter = Vector3.new(94, islandTopY - 0.15, -42)
	makePart(folder, "ArenaBridgeDeck", Vector3.new(bridgeLen, 0.7, 7.6),
		CFrame.new(bridgeCenter), GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
	for _, zOff in ipairs({ -3.6, 3.6 }) do
		makePart(folder, "ArenaBridgeCurb", Vector3.new(bridgeLen, 1.0, 0.55),
			CFrame.new(bridgeCenter + Vector3.new(0, 0.65, zOff)), GameConfig.Palette.ink, Enum.Material.Basalt, true)
	end
	for x = 66, 122, 14 do
		for _, zOff in ipairs({ -3.6, 3.6 }) do
			makePart(folder, "BrazierPost", Vector3.new(0.6, 3.0, 0.6),
				CFrame.new(x, islandTopY + 1.5, -42 + zOff), GameConfig.Palette.ink, Enum.Material.Slate, true)
			makePart(folder, "BrazierFlame", Vector3.new(0.85, 0.85, 0.85),
				CFrame.new(x, islandTopY + 3.2, -42 + zOff), GameConfig.Palette.crystalViolet, Enum.Material.Neon, false, Enum.PartType.Ball)
		end
	end

	-- Main Boss Citadel Platform & Obsidian Under-Spire
	makePart(folder, "CitadelPlatform", Vector3.new(54, 6, 54),
		CFrame.new(bc), GameConfig.Palette.ink, Enum.Material.Slate, true)
	makePart(folder, "CitadelArenaRing", Vector3.new(0.35, 36, 36),
		CFrame.new(bc.X, topY + 0.18, bc.Z) * CFrame.Angles(0, 0, math.rad(90)),
		GameConfig.Palette.ink, Enum.Material.Basalt, false, Enum.PartType.Cylinder)
	makePart(folder, "CitadelUnderRock", Vector3.new(44, 6, 44),
		CFrame.new(bc - Vector3.new(0, 5.5, 0)), GameConfig.Palette.ink, Enum.Material.Basalt, false)
	makePart(folder, "CitadelVoidCore", Vector3.new(7.5, 14, 7.5),
		CFrame.new(bc - Vector3.new(0, 14, 0)) * CFrame.Angles(0, math.rad(45), 0),
		GameConfig.Palette.crystalViolet, Enum.Material.Neon, false)

	-- 6 Obsidian Rune Pillars on perimeter crowned with faceted crystal spires
	for i = 1, 6 do
		local ang = (i - 1) * (math.pi * 2 / 6) + math.pi / 6
		local r = 22
		local px, pz = bc.X + math.cos(ang) * r, bc.Z + math.sin(ang) * r
		makePart(folder, "RunePillar" .. tostring(i), Vector3.new(2.8, 10, 2.8),
			CFrame.new(px, topY + 5, pz), GameConfig.Palette.ink, Enum.Material.Basalt, true)
		makePart(folder, "RuneCap" .. tostring(i), Vector3.new(3.4, 0.8, 3.4),
			CFrame.new(px, topY + 10.2, pz), GameConfig.Visual.stoneDark, Enum.Material.Slate, false)
		SculptUtil.buildCrystalSpire(folder, "PillarCrystal" .. tostring(i),
			CFrame.new(px, topY + 10.6, pz) * CFrame.Angles(0, ang, 0),
			1.6, 3.8, GameConfig.Palette.crystalViolet, Enum.Material.Neon, 0.08)
	end

	-- Summoning Shrine Altar
	local shrine = makePart(folder, "SummonAltar", Vector3.new(3.8, 2.4, 3.8),
		CFrame.new(bc.X - 21, topY + 1.2, bc.Z + 12), GameConfig.Palette.ink, Enum.Material.Slate, true)
	SculptUtil.makeOrganicPart(folder, "AltarOrb", Vector3.new(1.5, 1.5, 1.5),
		CFrame.new(bc.X - 21, topY + 3.5, bc.Z + 12), GameConfig.Palette.crystalViolet, Enum.Material.Neon, Enum.MeshType.Sphere, nil)

	local shrinePrompt = Instance.new("ProximityPrompt")
	shrinePrompt.ActionText = "Boss Arena Menu"
	shrinePrompt.ObjectText = "Summon & Fight Sky Bosses"
	shrinePrompt.MaxActivationDistance = 14
	shrinePrompt.HoldDuration = 0
	shrinePrompt.Parent = shrine
	shrinePrompt.Triggered:Connect(function(player: Player)
		local openEv = RemoteManager.GetEvent("OpenShop")
		if openEv then
			openEv:FireClient(player, "Boss")
		end
	end)
end

local function spawnBossVfx(pos: Vector3, color: Color3, count: number)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(0.55, 0.55, 0.55)
		p.Position = pos + Vector3.new((math.random() - 0.5) * 5, math.random() * 5, (math.random() - 0.5) * 5)
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Parent = Workspace
		Debris:AddItem(p, 0.45)
	end
end

local function spawnShockwaveRing(pos: Vector3, color: Color3, startRadius: number, endRadius: number, duration: number)
	local ring = Instance.new("Part")
	ring.Name = "BossShockwave"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.32, startRadius, startRadius)
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 0.25
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Parent = Workspace
	TweenService:Create(
		ring,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.14, endRadius, endRadius), Transparency = 1 }
	):Play()
	Debris:AddItem(ring, duration + 0.05)
end

local function firePetBolt(fromPos: Vector3, toPos: Vector3, color: Color3)
	local dist = (toPos - fromPos).Magnitude
	if dist < 1 then return end
	local beam = Instance.new("Part")
	beam.Name = "PetAttackBolt"
	beam.Size = Vector3.new(0.32, 0.32, dist)
	beam.CFrame = CFrame.lookAt((fromPos + toPos) / 2, toPos)
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanTouch = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Parent = Workspace
	Debris:AddItem(beam, 0.16)
end

local function updateBossBar()
	if not activeBoss then return end
	local frac = math.clamp(activeBoss.hp / math.max(1, activeBoss.maxHp), 0, 1)
	activeBoss.hpBarFill.Size = UDim2.fromScale(frac, 1)
	activeBoss.hpLabel.Text = activeBoss.cfg.icon .. " " .. activeBoss.cfg.name
		.. " [" .. tostring(math.ceil(activeBoss.hp)) .. " / " .. tostring(activeBoss.maxHp) .. "]"
end

-- Build Sculpted Boss #1: Elder Crystal Golem (Crystal-Studded Basalt Titan)
local function buildCrystalGolem(model: Model, origin: CFrame, s: number, bodyCol: Color3, coreCol: Color3): (Part, Vector3, Vector3, { ArticulatedPiece }, { ArticulatedPiece }, { WingJoint }, { any }, { any })
	local slateDark = Color3.fromRGB(44, 52, 74)
	local root = makePart(model, "Torso", Vector3.new(6.8 * s, 5.4 * s, 4.4 * s),
		origin, slateDark, Enum.Material.Basalt, true)
	model.PrimaryPart = root
	model.WorldPivot = origin

	-- Contoured Basalt Chest Cuirass + Fractured Glowing Crystal Fissure Core
	SculptUtil.makeOrganicPart(model, "ChestCuirass", Vector3.new(7.4 * s, 4.4 * s, 5.0 * s),
		origin * CFrame.new(0, 0.5 * s, -0.3 * s), slateDark, Enum.Material.Basalt, Enum.MeshType.Sphere, nil)
	local heart = SculptUtil.makeOrganicPart(model, "CoreCrystal", Vector3.new(2.8 * s, 3.2 * s, 2.4 * s),
		origin * CFrame.new(0, 0.3 * s, -1.9 * s), coreCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
	SculptUtil.buildCrystalSpire(model, "ChestShardL", origin * CFrame.new(-1.1 * s, 0.5 * s, -2.0 * s) * CFrame.Angles(0.5, 0, 0.55),
		0.9 * s, 2.2 * s, coreCol, Enum.Material.Neon, 0.1)
	SculptUtil.buildCrystalSpire(model, "ChestShardR", origin * CFrame.new(1.1 * s, 0.5 * s, -2.0 * s) * CFrame.Angles(0.5, 0, -0.55),
		0.9 * s, 2.2 * s, coreCol, Enum.Material.Neon, 0.1)

	local lgt = Instance.new("PointLight", heart)
	lgt.Color = coreCol
	lgt.Brightness = 1.8
	lgt.Range = 22

	local frostEm = Instance.new("ParticleEmitter", heart)
	frostEm.Color = ColorSequence.new(coreCol, Color3.fromRGB(220, 245, 255))
	frostEm.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.65 * s), NumberSequenceKeypoint.new(1, 0) })
	frostEm.Rate = 16
	frostEm.Lifetime = NumberRange.new(0.8, 1.4)
	frostEm.Speed = NumberRange.new(2, 5)
	frostEm.LightEmission = 0.85

	-- Armored Waist & Sculpted Monolith Legs + Jagged Shoulder Crystal Clusters
	SculptUtil.makeOrganicPart(model, "Pelvis", Vector3.new(4.8 * s, 2.2 * s, 3.4 * s),
		origin * CFrame.new(0, -3.1 * s, 0), bodyCol, Enum.Material.Slate, Enum.MeshType.Sphere, nil)
	for _, side in ipairs({ -1, 1 }) do
		SculptUtil.makeOrganicPart(model, "Thigh", Vector3.new(2.5 * s, 3.4 * s, 2.6 * s),
			origin * CFrame.new(side * 1.9 * s, -4.9 * s, 0), slateDark, Enum.Material.Basalt, Enum.MeshType.Sphere, nil)
		makeWedge(model, "Greave", Vector3.new(2.4 * s, 3.0 * s, 2.8 * s),
			origin * CFrame.new(side * 1.9 * s, -7.2 * s, -0.2 * s), bodyCol, Enum.Material.Slate, true)
		SculptUtil.makeOrganicPart(model, "PauldronBase", Vector3.new(3.6 * s, 2.8 * s, 4.0 * s),
			origin * CFrame.new(side * 4.4 * s, 2.4 * s, 0) * CFrame.Angles(0, 0, -side * 0.28),
			slateDark, Enum.Material.Basalt, Enum.MeshType.Sphere, nil)
		for k = 1, 4 do
			local spreadZ = (k - 2.5) * 0.9 * s
			local tiltZ = -side * (0.28 + k * 0.16)
			local tiltX = (k - 2.5) * 0.24
			SculptUtil.buildCrystalSpire(model, "ShoulderCrystal_" .. tostring(side) .. "_" .. tostring(k),
				origin * CFrame.new(side * (4.3 + (k % 2) * 0.6) * s, 3.2 * s, spreadZ)
					* CFrame.Angles(tiltX, k * 0.5, tiltZ),
				(1.2 - k * 0.12) * s, (4.2 - k * 0.45) * s, coreCol, Enum.Material.Neon, 0.08)
		end
	end

	-- Monolith Horned Head with Glowing Rune Visor & Twin Crystal Horns
	SculptUtil.makeOrganicPart(model, "Head", Vector3.new(3.4 * s, 3.2 * s, 3.2 * s),
		origin * CFrame.new(0, 4.2 * s, -0.3 * s), slateDark, Enum.Material.Basalt, Enum.MeshType.Head, nil)
	makePart(model, "Visor", Vector3.new(2.4 * s, 0.52 * s, 0.45 * s),
		origin * CFrame.new(0, 4.35 * s, -1.78 * s), coreCol, Enum.Material.Neon, false)
	SculptUtil.buildCrystalSpire(model, "CrownShard", origin * CFrame.new(0, 5.4 * s, -0.1 * s),
		1.15 * s, 3.0 * s, coreCol, Enum.Material.Neon, 0.06)
	for _, side in ipairs({ -1, 1 }) do
		SculptUtil.buildCrystalSpire(model, "CrownHorn" .. tostring(side),
			origin * CFrame.new(side * 1.15 * s, 5.2 * s, 0.1 * s) * CFrame.Angles(-0.2, 0, -side * 0.45),
			0.75 * s, 2.2 * s, coreCol, Enum.Material.Neon, 0.06)
	end

	-- Articulated Stone Gauntlet Arms + Twin-Spire Crystal Warhammer
	local lPivot = Vector3.new(-4.8 * s, 1.2 * s, 0)
	local rPivot = Vector3.new(4.8 * s, 1.2 * s, 0)
	local lPieces: { ArticulatedPiece } = {}
	local rPieces: { ArticulatedPiece } = {}

	for idx, list in ipairs({ lPieces, rPieces }) do
		local upper = SculptUtil.makeOrganicPart(model, "ArmUpper" .. tostring(idx), Vector3.new(2.2 * s, 3.8 * s, 2.2 * s),
			CFrame.new(0, 0, 0), bodyCol, Enum.Material.Slate, Enum.MeshType.Sphere, nil)
		local gaunt = SculptUtil.makeOrganicPart(model, "Gauntlet" .. tostring(idx), Vector3.new(2.7 * s, 3.6 * s, 2.7 * s),
			CFrame.new(0, 0, 0), slateDark, Enum.Material.Basalt, Enum.MeshType.Sphere, nil)
		local knuckle = makeWedge(model, "KnuckleCrystal" .. tostring(idx), Vector3.new(2.4 * s, 1.4 * s, 1.4 * s),
			CFrame.new(0, 0, 0), coreCol, Enum.Material.Neon, false)
		table.insert(list, { part = upper, relCF = CFrame.new(0, -1.6 * s, 0) })
		table.insert(list, { part = gaunt, relCF = CFrame.new(0, -4.6 * s, -0.4 * s) * CFrame.Angles(-0.22, 0, 0) })
		table.insert(list, { part = knuckle, relCF = CFrame.new(0, -6.2 * s, -0.9 * s) })
		if idx == 2 then
			local haft = makePart(model, "MaceHaft", Vector3.new(0.65 * s, 0.65 * s, 8.2 * s),
				CFrame.new(0, 0, 0), slateDark, Enum.Material.Metal, false, Enum.PartType.Cylinder)
			local headCore = SculptUtil.makeOrganicPart(model, "MaceCore", Vector3.new(2.4 * s, 2.4 * s, 2.4 * s),
				CFrame.new(0, 0, 0), slateDark, Enum.Material.Basalt, Enum.MeshType.Sphere, nil)
			local spireUp = makeWedge(model, "MaceSpireA", Vector3.new(1.8 * s, 2.8 * s, 1.8 * s),
				CFrame.new(0, 0, 0), coreCol, Enum.Material.Neon, false)
			local spireDn = makeWedge(model, "MaceSpireB", Vector3.new(1.8 * s, 2.8 * s, 1.8 * s),
				CFrame.new(0, 0, 0), coreCol, Enum.Material.Neon, false)
			table.insert(list, { part = haft, relCF = CFrame.new(0, -5.8 * s, -3.2 * s) * CFrame.Angles(0, math.rad(90), 0) })
			table.insert(list, { part = headCore, relCF = CFrame.new(0, -5.8 * s, -7.2 * s) })
			table.insert(list, { part = spireUp, relCF = CFrame.new(0, -3.9 * s, -7.2 * s) })
			table.insert(list, { part = spireDn, relCF = CFrame.new(0, -7.7 * s, -7.2 * s) * CFrame.Angles(math.rad(180), 0, 0) })
		end
	end

	SculptUtil.addRimHighlight(model, coreCol, 0.30)
	return root, lPivot, rPivot, lPieces, rPieces, {}, {}, {}
end

-- Build Sculpted Boss #2: Ignis Sky Wyrm (Colossal Movie-Grade Dragon Boss)
local function buildIgnisWyrmBoss(model: Model, origin: CFrame, s: number, bodyCol: Color3, coreCol: Color3): (Part, Vector3, Vector3, { ArticulatedPiece }, { ArticulatedPiece }, { WingJoint }, { any }, { any })
	local scaleMat = Enum.Material.Basalt
	local lavaCol = coreCol
	local memCol = Color3.fromRGB(168, 34, 28)
	local ivory = Color3.fromRGB(252, 240, 212)
	local darkChar = Color3.fromRGB(48, 18, 18)

	local root = SculptUtil.makeOrganicPart(model, "Torso", Vector3.new(5.8 * s, 5.4 * s, 8.2 * s),
		origin, bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
	model.PrimaryPart = root
	model.WorldPivot = origin

	-- Molten Magma Chest Core & Articulated Keel Armor
	local chestCore = SculptUtil.makeOrganicPart(model, "CoreCrystal", Vector3.new(3.4 * s, 3.2 * s, 3.6 * s),
		origin * CFrame.new(0, -0.4 * s, -2.8 * s), lavaCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
	local lgt = Instance.new("PointLight", chestCore)
	lgt.Color = lavaCol
	lgt.Brightness = 2.2
	lgt.Range = 30

	SculptUtil.makeOrganicPart(model, "ChestKeel", Vector3.new(4.2 * s, 2.8 * s, 5.6 * s),
		origin * CFrame.new(0, -1.7 * s, -1.4 * s) * CFrame.Angles(math.rad(14), 0, 0),
		Color3.fromRGB(58, 22, 22), Enum.Material.Metal, Enum.MeshType.Sphere, nil)

	-- 4-Segment S-Curved Organic Dragon Neck & Spined Crest
	for n = 1, 4 do
		local t = (n - 1) / 3
		SculptUtil.makeOrganicPart(model, "WyrmNeck" .. tostring(n),
			Vector3.new((3.4 - t * 0.9) * s, 2.7 * s, (3.6 - t * 0.9) * s),
			origin * CFrame.new(0, (1.2 + n * 1.65) * s, -(3.0 + n * 1.05) * s) * CFrame.Angles(math.rad(-26), 0, 0),
			bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
		makeWedge(model, "NeckSpine" .. tostring(n), Vector3.new(0.65 * s, 2.1 * s, 1.5 * s),
			origin * CFrame.new(0, (2.2 + n * 1.65) * s, -(1.8 + n * 1.0) * s),
			lavaCol, Enum.Material.Neon, false)
	end

	local skullCF = origin * CFrame.new(0, 7.8 * s, -7.2 * s)
	SculptUtil.makeOrganicPart(model, "Head", Vector3.new(4.4 * s, 3.4 * s, 4.8 * s),
		skullCF, bodyCol, scaleMat, Enum.MeshType.Head, nil)
	SculptUtil.makeOrganicPart(model, "SnoutCore", Vector3.new(3.0 * s, 2.3 * s, 4.4 * s),
		skullCF * CFrame.new(0, -0.3 * s, -3.6 * s), bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
	makeWedge(model, "Snout", Vector3.new(2.4 * s, 1.5 * s, 3.8 * s),
		skullCF * CFrame.new(0, 0.1 * s, -3.9 * s), bodyCol, scaleMat, false)
	SculptUtil.makeOrganicPart(model, "LowerJaw", Vector3.new(2.5 * s, 1.2 * s, 4.0 * s),
		skullCF * CFrame.new(0, -1.7 * s, -3.4 * s) * CFrame.Angles(math.rad(16), 0, 0),
		darkChar, scaleMat, Enum.MeshType.Sphere, nil)
	SculptUtil.makeOrganicPart(model, "FireMaw", Vector3.new(1.8 * s, 1.2 * s, 2.2 * s),
		skullCF * CFrame.new(0, -1.0 * s, -2.8 * s), lavaCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)

	local breath = Instance.new("ParticleEmitter", chestCore)
	breath.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 65, 25))
	breath.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5 * s), NumberSequenceKeypoint.new(1, 0) })
	breath.Rate = 24
	breath.Lifetime = NumberRange.new(0.7, 1.4)
	breath.Speed = NumberRange.new(4, 9)
	breath.LightEmission = 0.9

	for _, side in ipairs({ -1, 1 }) do
		SculptUtil.makeOrganicPart(model, "Eye" .. tostring(side), Vector3.new(0.75 * s, 0.58 * s, 1.2 * s),
			skullCF * CFrame.new(side * 1.65 * s, 0.35 * s, -1.8 * s), lavaCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
		makeWedge(model, "UpperFang", Vector3.new(0.42 * s, 1.15 * s, 0.42 * s),
			skullCF * CFrame.new(side * 0.95 * s, -1.2 * s, -5.2 * s) * CFrame.Angles(math.rad(180), 0, 0),
			ivory, Enum.Material.SmoothPlastic, false)
		-- 5-Segment Swept S-Curved Elder Wyrm Horns
		SculptUtil.buildCurvedHorn(model, "BossHorn_" .. tostring(side),
			skullCF * CFrame.new(side * 1.35 * s, 1.45 * s, 0.85 * s) * CFrame.Angles(math.rad(-32), side * math.rad(-14), side * math.rad(-20)),
			5, 0.58 * s, 0.14 * s, 1.45 * s, -15, side * -6, darkChar, lavaCol, Enum.Material.Metal)

		SculptUtil.makeOrganicPart(model, "DragonThigh", Vector3.new(2.4 * s, 3.8 * s, 3.0 * s),
			origin * CFrame.new(side * 3.4 * s, -2.4 * s, 1.6 * s) * CFrame.Angles(0.3, 0, -side * 0.15),
			bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
		SculptUtil.makeOrganicPart(model, "DragonShin", Vector3.new(1.7 * s, 3.5 * s, 2.0 * s),
			origin * CFrame.new(side * 3.5 * s, -5.2 * s, 2.1 * s) * CFrame.Angles(-0.25, 0, 0),
			bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
		for _, ta in ipairs({ -22, 0, 22 }) do
			makeWedge(model, "DragonTalon", Vector3.new(0.55 * s, 0.85 * s, 1.9 * s),
				origin * CFrame.new(side * 3.5 * s, -6.8 * s, 1.0 * s) * CFrame.Angles(0, math.rad(ta), 0),
				ivory, Enum.Material.Metal, false)
		end
	end

	-- Articulated Clawed Forelimbs
	local lPivot = Vector3.new(-3.6 * s, -1.2 * s, -2.4 * s)
	local rPivot = Vector3.new(3.6 * s, -1.2 * s, -2.4 * s)
	local lPieces: { ArticulatedPiece } = {}
	local rPieces: { ArticulatedPiece } = {}
	for _, pair in ipairs({ { -1, lPieces }, { 1, rPieces } }) do
		local sx = pair[1] :: number
		local list = pair[2] :: { ArticulatedPiece }
		local upper = SculptUtil.makeOrganicPart(model, "ForeArm", Vector3.new(1.7 * s, 3.9 * s, 1.9 * s),
			CFrame.new(0, 0, 0), bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
		local claw = makeWedge(model, "ForeClaw", Vector3.new(1.9 * s, 0.9 * s, 2.2 * s),
			CFrame.new(0, 0, 0), ivory, Enum.Material.Metal, false)
		table.insert(list, { part = upper, relCF = CFrame.new(0, -1.8 * s, 0) * CFrame.Angles(-0.2, 0, -sx * 0.1) })
		table.insert(list, { part = claw, relCF = CFrame.new(0, -3.7 * s, -0.7 * s) })
	end

	-- Giant Watertight Triangular Stretched Ember Bat Wings
	local wings: { WingJoint } = {}
	local wingSpan = 17 * s
	local elbowLen = wingSpan * 0.42
	local handLen = wingSpan * 0.68
	for idx, side in ipairs({ -1, 1 }) do
		local innerPieces: { ArticulatedPiece } = {}
		local outerPieces: { ArticulatedPiece } = {}

		local arm = SculptUtil.makeOrganicPart(model, "WyrmWingArm" .. tostring(idx),
			Vector3.new(elbowLen * 1.06, 0.95 * s, 1.05 * s),
			CFrame.new(0, 0, 0), bodyCol, Enum.Material.Metal, Enum.MeshType.Sphere, nil)
		table.insert(innerPieces, { part = arm, relCF = CFrame.new(side * elbowLen * 0.5, 0, 0) })

		local pShoulder = Vector3.new(0, 0, 0)
		local pElbow = Vector3.new(side * elbowLen, 0, 0)
		local pFlank = Vector3.new(side * 0.4 * s, -1.4 * s, wingSpan * 0.46)
		local pElbowTrail = Vector3.new(side * elbowLen * 0.72, -0.5 * s, wingSpan * 0.48)
		SculptUtil.addTriangleParts(model, "WyrmInnerA_" .. tostring(idx), pShoulder, pElbow, pElbowTrail,
			memCol, Enum.Material.SmoothPlastic, 0.14, 0.22 * s, innerPieces, CFrame.new())
		SculptUtil.addTriangleParts(model, "WyrmInnerB_" .. tostring(idx), pShoulder, pElbowTrail, pFlank,
			Color3.fromRGB(192, 46, 26), Enum.Material.SmoothPlastic, 0.16, 0.22 * s, innerPieces, CFrame.new())

		local clawHook = makeWedge(model, "WyrmWingClaw" .. tostring(idx), Vector3.new(0.65 * s, 0.95 * s, 1.85 * s),
			CFrame.new(0, 0, 0), ivory, Enum.Material.Metal, false)
		table.insert(outerPieces, { part = clawHook, relCF = CFrame.new(0, 0.5 * s, -1.0 * s) * CFrame.Angles(-0.35, 0, 0) })

		local tip1 = Vector3.new(side * handLen * 1.05, 0.9 * s, -handLen * 0.08)
		local tip2 = Vector3.new(side * handLen * 0.88, 0.25 * s, handLen * 0.34)
		local tip3 = Vector3.new(side * handLen * 0.66, -0.25 * s, handLen * 0.62)
		local tipRoot = Vector3.new(-side * elbowLen * 0.26, -0.5 * s, wingSpan * 0.48)
		for fIdx, tipPos in ipairs({ tip1, tip2, tip3 }) do
			local len = tipPos.Magnitude
			local mid = tipPos * 0.5
			local spar = SculptUtil.makeOrganicPart(model, "WyrmSpar" .. tostring(idx) .. "_" .. tostring(fIdx),
				Vector3.new(0.54 * s, 0.54 * s, len), CFrame.new(0, 0, 0),
				Color3.fromRGB(64, 24, 24), Enum.Material.Metal, Enum.MeshType.Sphere, nil)
			table.insert(outerPieces, { part = spar, relCF = CFrame.lookAt(mid, tipPos) })
			if fIdx == 1 then
				local vein = SculptUtil.makeOrganicPart(model, "WyrmVein" .. tostring(idx),
					Vector3.new(0.28 * s, 0.28 * s, len * 0.92), CFrame.new(0, 0, 0),
					lavaCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
				table.insert(outerPieces, { part = vein, relCF = CFrame.lookAt(mid + Vector3.new(0, 0.22 * s, 0), tipPos + Vector3.new(0, 0.22 * s, 0)) })
			end
		end

		SculptUtil.addTriangleParts(model, "WyrmOuter1_" .. tostring(idx), Vector3.new(0, 0, 0), tip1, tip2,
			Color3.fromRGB(246, 98, 36), Enum.Material.Neon, 0.28, 0.18 * s, outerPieces, CFrame.new())
		SculptUtil.addTriangleParts(model, "WyrmOuter2_" .. tostring(idx), Vector3.new(0, 0, 0), tip2, tip3,
			memCol, Enum.Material.SmoothPlastic, 0.18, 0.18 * s, outerPieces, CFrame.new())
		SculptUtil.addTriangleParts(model, "WyrmOuter3_" .. tostring(idx), Vector3.new(0, 0, 0), tip3, tipRoot,
			Color3.fromRGB(196, 48, 28), Enum.Material.SmoothPlastic, 0.18, 0.18 * s, outerPieces, CFrame.new())

		table.insert(wings, {
			side = side,
			shoulderOffset = Vector3.new(side * 2.8 * s, 2.2 * s, -1.2 * s),
			elbowOffset = Vector3.new(side * elbowLen, 0, 0),
			innerPieces = innerPieces,
			outerPieces = outerPieces,
		})
	end

	-- 4-Segment Articulated Fiery Organic Tail + Flame Trail
	local tailSegs = {}
	for t = 1, 4 do
		local r = 1 - (t - 1) * 0.18
		local pieces: { ArticulatedPiece } = {}
		local seg = SculptUtil.makeOrganicPart(model, "WyrmTail" .. tostring(t),
			Vector3.new(2.9 * r * s, 2.5 * r * s, 3.8 * s),
			CFrame.new(0, 0, 0), bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
		local sp = makeWedge(model, "WyrmTailSpike" .. tostring(t), Vector3.new(0.55 * s, 2.0 * r * s, 1.8 * s),
			CFrame.new(0, 0, 0), lavaCol, Enum.Material.Neon, false)
		table.insert(pieces, { part = seg, relCF = CFrame.new(0, 0, 0) })
		table.insert(pieces, { part = sp, relCF = CFrame.new(0, 1.5 * r * s, 0) })
		if t == 4 then
			SculptUtil.attachTrail(seg, Vector3.new(0, 0.8 * s, 0), Vector3.new(0, -0.8 * s, 0), lavaCol, 0.55)
		end
		table.insert(tailSegs, {
			distZ = (4.8 + (t - 1) * 3.1) * s,
			heightY = (-0.6 + (t - 1) * 0.35) * s,
			pieces = pieces,
		})
	end

	SculptUtil.addRimHighlight(model, lavaCol, 0.28)
	return root, lPivot, rPivot, lPieces, rPieces, wings, tailSegs, {}
end

-- Build Sculpted Boss #3: Void Aether Overlord (Cosmic Sorcerer with Hollow Astrolabe Rings)
local function buildVoidOverlord(model: Model, origin: CFrame, s: number, bodyCol: Color3, coreCol: Color3): (Part, Vector3, Vector3, { ArticulatedPiece }, { ArticulatedPiece }, { WingJoint }, { any }, { any })
	local goldTrim = Color3.fromRGB(238, 198, 96)
	local darkArm = Color3.fromRGB(28, 22, 46)

	local root = SculptUtil.makeOrganicPart(model, "Torso", Vector3.new(5.6 * s, 6.6 * s, 3.8 * s),
		origin, darkArm, Enum.Material.Basalt, Enum.MeshType.Sphere, nil)
	model.PrimaryPart = root
	model.WorldPivot = origin

	-- Glowing Void Singularity Chest Core + Swirling Vortex Emitter
	local core = SculptUtil.makeOrganicPart(model, "CoreCrystal", Vector3.new(2.7 * s, 2.7 * s, 2.7 * s),
		origin * CFrame.new(0, 0.6 * s, -1.6 * s), coreCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
	local lgt = Instance.new("PointLight", core)
	lgt.Color = coreCol
	lgt.Brightness = 2.4
	lgt.Range = 32

	local voidEm = Instance.new("ParticleEmitter", core)
	voidEm.Color = ColorSequence.new(coreCol, goldTrim)
	voidEm.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9 * s), NumberSequenceKeypoint.new(1, 0) })
	voidEm.Rate = 22
	voidEm.Lifetime = NumberRange.new(0.8, 1.5)
	voidEm.Speed = NumberRange.new(2, 5.5)
	voidEm.LightEmission = 0.92

	-- Gold-Trimmed Obsidian Collar + Curved Archdemon Sorcerer Horns + Tri-Eye Helm
	SculptUtil.makeOrganicPart(model, "MantleL", Vector3.new(3.6 * s, 2.6 * s, 4.0 * s),
		origin * CFrame.new(-3.8 * s, 2.8 * s, 0.2 * s) * CFrame.Angles(0, 0, 0.35),
		goldTrim, Enum.Material.Metal, Enum.MeshType.Sphere, nil)
	SculptUtil.makeOrganicPart(model, "MantleR", Vector3.new(3.6 * s, 2.6 * s, 4.0 * s),
		origin * CFrame.new(3.8 * s, 2.8 * s, 0.2 * s) * CFrame.Angles(0, 0, -0.35),
		goldTrim, Enum.Material.Metal, Enum.MeshType.Sphere, nil)
	SculptUtil.makeOrganicPart(model, "Head", Vector3.new(3.4 * s, 3.6 * s, 3.4 * s),
		origin * CFrame.new(0, 4.8 * s, -0.2 * s), darkArm, Enum.Material.Basalt, Enum.MeshType.Head, nil)
	for _, ex in ipairs({ -0.85, 0, 0.85 }) do
		SculptUtil.makeOrganicPart(model, "TriEye", Vector3.new(0.60 * s, 0.48 * s, 0.45 * s),
			origin * CFrame.new(ex * s, 4.9 * s + (if ex == 0 then 0.55 * s else 0), -1.80 * s),
			coreCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
	end
	for _, side in ipairs({ -1, 1 }) do
		SculptUtil.buildCurvedHorn(model, "OverlordHorn_" .. tostring(side),
			origin * CFrame.new(side * 1.35 * s, 6.1 * s, 0.15 * s) * CFrame.Angles(-0.22, 0, -side * 0.32),
			4, 0.45 * s, 0.12 * s, 1.05 * s, -16, side * 12, goldTrim, coreCol, Enum.Material.Metal)
	end
	-- Sculpted Triangulated Flowing Void Cloak Panels
	local shoulderBack = origin * CFrame.new(0, 2.4 * s, 1.9 * s)
	local cloakTips = {
		Vector3.new(-4.8 * s, -9.2 * s, 4.2 * s),
		Vector3.new(-2.4 * s, -10.5 * s, 3.6 * s),
		Vector3.new(0, -11.2 * s, 3.4 * s),
		Vector3.new(2.4 * s, -10.5 * s, 3.6 * s),
		Vector3.new(4.8 * s, -9.2 * s, 4.2 * s),
	}
	for cIdx = 1, #cloakTips - 1 do
		local topAnchor = (shoulderBack * CFrame.new(((cIdx - 2.5) * 1.4) * s, 0, 0)).Position
		local pLeft = (origin * CFrame.new(cloakTips[cIdx])).Position
		local pRight = (origin * CFrame.new(cloakTips[cIdx + 1])).Position
		SculptUtil.addTriangleParts(model, "VoidCloak_" .. tostring(cIdx),
			topAnchor, pLeft, pRight, bodyCol, Enum.Material.Fabric, 0.08, 0.24 * s, nil, nil)
	end

	-- Twin Hollow 16-Segment Counter-Rotating Celestial Astrolabe Rune Rings Behind Back
	local haloRings = {}
	for rIdx, spec in ipairs({
		{ rad = 5.9 * s, col = goldTrim, spdX = 0.65, spdZ = 1.1 },
		{ rad = 4.3 * s, col = coreCol, spdX = -0.95, spdZ = -1.6 },
	}) do
		local ringPieces: { ArticulatedPiece } = {}
		local numSegs = 16
		local arcLen = (2 * math.pi * spec.rad) / numSegs
		for segI = 1, numSegs do
			local a = (segI - 1) * (math.pi * 2 / numSegs)
			local arc = SculptUtil.makeOrganicPart(model, "AstrolabeArc_" .. tostring(rIdx) .. "_" .. tostring(segI),
				Vector3.new(0.28 * s, 0.28 * s, arcLen * 1.06),
				CFrame.new(0, 0, 0), spec.col, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
			table.insert(ringPieces, {
				part = arc,
				relCF = CFrame.new(math.cos(a) * spec.rad, math.sin(a) * spec.rad, 0)
					* CFrame.Angles(0, math.rad(90), a),
			})
			if segI % 4 == 1 then
				local gem = makePart(model, "AstrolabeNode_" .. tostring(rIdx) .. "_" .. tostring(segI),
					Vector3.new(0.65 * s, 0.65 * s, 0.65 * s), CFrame.new(0, 0, 0),
					if rIdx == 1 then coreCol else goldTrim, Enum.Material.Neon, false)
				table.insert(ringPieces, {
					part = gem,
					relCF = CFrame.new(math.cos(a) * spec.rad, math.sin(a) * spec.rad, 0)
						* CFrame.Angles(0.78, 0.78, a),
				})
			end
		end
		table.insert(haloRings, {
			pieces = ringPieces,
			relOffset = Vector3.new(0, 3.4 * s, 2.9 * s),
			speedX = spec.spdX,
			speedZ = spec.spdZ,
		})
	end

	-- Sorcerer Arms + Void Scepter Staff on Right Hand
	local lPivot = Vector3.new(-4.4 * s, 1.6 * s, 0)
	local rPivot = Vector3.new(4.4 * s, 1.6 * s, 0)
	local lPieces: { ArticulatedPiece } = {}
	local rPieces: { ArticulatedPiece } = {}
	for idx, list in ipairs({ lPieces, rPieces }) do
		local arm = SculptUtil.makeOrganicPart(model, "OverlordArm" .. tostring(idx), Vector3.new(1.7 * s, 4.8 * s, 1.9 * s),
			CFrame.new(0, 0, 0), darkArm, Enum.Material.Basalt, Enum.MeshType.Sphere, nil)
		local fist = SculptUtil.makeOrganicPart(model, "VoidGauntlet" .. tostring(idx), Vector3.new(1.9 * s, 1.9 * s, 1.9 * s),
			CFrame.new(0, 0, 0), coreCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
		table.insert(list, { part = arm, relCF = CFrame.new(0, -2.2 * s, -0.4 * s) * CFrame.Angles(-0.2, 0, 0) })
		table.insert(list, { part = fist, relCF = CFrame.new(0, -4.8 * s, -0.9 * s) })
		if idx == 2 then
			local shaft = makePart(model, "VoidStaff", Vector3.new(0.42 * s, 0.42 * s, 10.5 * s),
				CFrame.new(0, 0, 0), goldTrim, Enum.Material.Metal, false, Enum.PartType.Cylinder)
			local orb = SculptUtil.makeOrganicPart(model, "VoidStaffOrb", Vector3.new(1.9 * s, 1.9 * s, 1.9 * s),
				CFrame.new(0, 0, 0), coreCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
			table.insert(list, { part = shaft, relCF = CFrame.new(0, -4.5 * s, -3.5 * s) * CFrame.Angles(0, math.rad(90), 0) })
			table.insert(list, { part = orb, relCF = CFrame.new(0, -4.5 * s, -9.2 * s) })
		end
	end

	SculptUtil.addRimHighlight(model, coreCol, 0.28)
	return root, lPivot, rPivot, lPieces, rPieces, {}, {}, haloRings
end

local function spawnBoss(bossId: string)
	if activeBoss or not arenaFolder then return end
	local cfg = GameConfig.Bosses[bossId]
	if not cfg then return end

	local bc = GameConfig.World.bossArenaCenter
	local topY = bc.Y + 3
	local s = cfg.scale or 1
	local baseHeight = topY + 8.6 * s
	local model: Model
	local root: BasePart
	local lPivot = Vector3.zero
	local rPivot = Vector3.zero
	local lPieces: { ArticulatedPiece } = {}
	local rPieces: { ArticulatedPiece } = {}
	local wings: { WingJoint } = {}
	local tailSegs: { any } = {}
	local haloRings: { any } = {}

	local lLegPivot = Vector3.zero
	local rLegPivot = Vector3.zero
	local lLegPieces: { ArticulatedPiece } = {}
	local rLegPieces: { ArticulatedPiece } = {}

	local bossAssetId = if AssetIds.Bosses then AssetIds.Bosses[bossId] else nil
	local customBoss = AssetLoader.TrySpawnModel("Boss_" .. bossId, bossAssetId)
	local bbOffsetY = 10.5 * s
	if customBoss then
		model = customBoss
		model.Name = "SkyBoss"
		model:SetAttribute("IsBoss", true)
		model:SetAttribute("BossId", bossId)
		for _, desc in ipairs(model:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Anchored = true
				desc.CanCollide = (desc.Name == "TorsoArmor" or desc.Name == "Torso" or desc.Name == "LowerVoidRobe")
			end
		end
		local bboxCF, bboxSize = model:GetBoundingBox()
		model.WorldPivot = CFrame.new(bboxCF.Position)
		baseHeight = topY + bboxSize.Y * 0.5
		bbOffsetY = bboxSize.Y * 0.55 + 1.5
		local origin = CFrame.new(bc.X, baseHeight, bc.Z)
		model:PivotTo(origin)

		local primary = model.PrimaryPart
			or model:FindFirstChild("TorsoArmor", true)
			or model:FindFirstChild("Torso", true)
			or model:FindFirstChildWhichIsA("BasePart", true)
		assert(primary and primary:IsA("BasePart"), "Custom boss model has no BasePart")
		root = primary
		model.PrimaryPart = root

		-- Auto-rig articulated arms, hammer, and legs from named GLB sub-parts
		local function bindLimbGroup(names: { string }, anchorName: string, defaultPivot: Vector3): (Vector3, { ArticulatedPiece })
			local pieces: { ArticulatedPiece } = {}
			local anchorPart = model:FindFirstChild(anchorName, true)
			local pivotLocal = defaultPivot
			if anchorPart and anchorPart:IsA("BasePart") then
				pivotLocal = origin:PointToObjectSpace(anchorPart.Position + Vector3.new(0, anchorPart.Size.Y * 0.35, 0))
			end
			local jointCF = origin * CFrame.new(pivotLocal)
			for _, partName in ipairs(names) do
				local p = model:FindFirstChild(partName, true)
				if p and p:IsA("BasePart") then
					table.insert(pieces, { part = p, relCF = jointCF:ToObjectSpace(p.CFrame) })
				end
			end
			return pivotLocal, pieces
		end

		lPivot, lPieces = bindLimbGroup(
			{ "Pauldron_L", "CrystalCluster_L", "UpperArm_L", "Forearm_L", "Fist_L" },
			"UpperArm_L",
			Vector3.new(-3.2 * s, 2.2 * s, 0)
		)
		rPivot, rPieces = bindLimbGroup(
			{ "Pauldron_R", "CrystalCluster_R", "UpperArm_R", "Forearm_R", "Fist_R", "HammerHandle", "HammerHead" },
			"UpperArm_R",
			Vector3.new(3.2 * s, 2.2 * s, 0)
		)
		lLegPivot, lLegPieces = bindLimbGroup(
			{ "Thigh_L", "Knee_L", "Shin_L", "Foot_L" },
			"Thigh_L",
			Vector3.new(-1.3 * s, -1.6 * s, 0)
		)
		rLegPivot, rLegPieces = bindLimbGroup(
			{ "Thigh_R", "Knee_R", "Shin_R", "Foot_R" },
			"Thigh_R",
			Vector3.new(1.3 * s, -1.6 * s, 0)
		)

		local lgt = Instance.new("PointLight", root)
		lgt.Color = cfg.coreColor
		lgt.Brightness = 2.2
		lgt.Range = 30
		SculptUtil.addRimHighlight(model, cfg.coreColor, 0.25)

		for _, ringSpec in ipairs({
			{ name = "HaloOuter", spdX = 0.22, spdZ = 0.95 },
			{ name = "HaloInner", spdX = -0.35, spdZ = -1.35 },
		}) do
			local ringPart = model:FindFirstChild(ringSpec.name, true)
			if ringPart and ringPart:IsA("BasePart") then
				local relPos = origin:PointToObjectSpace(ringPart.Position)
				local relRot = origin.Rotation:Inverse() * ringPart.CFrame.Rotation
				table.insert(haloRings, {
					pieces = { { part = ringPart, relCF = relRot } },
					relOffset = relPos,
					speedX = ringSpec.spdX,
					speedZ = ringSpec.spdZ,
				})
			end
		end
	else
		model = Instance.new("Model")
		model.Name = "SkyBoss"
		model:SetAttribute("IsBoss", true)
		model:SetAttribute("BossId", bossId)

		local origin = CFrame.new(bc.X, baseHeight, bc.Z)
		if bossId == "ignis_wyrm" then
			root, lPivot, rPivot, lPieces, rPieces, wings, tailSegs, haloRings =
				buildIgnisWyrmBoss(model, origin, s, cfg.bodyColor, cfg.coreColor)
		elseif bossId == "void_overlord" then
			root, lPivot, rPivot, lPieces, rPieces, wings, tailSegs, haloRings =
				buildVoidOverlord(model, origin, s, cfg.bodyColor, cfg.coreColor)
		else
			root, lPivot, rPivot, lPieces, rPieces, wings, tailSegs, haloRings =
				buildCrystalGolem(model, origin, s, cfg.bodyColor, cfg.coreColor)
		end
	end

	-- Overhead Boss HP Bar
	local bb = Instance.new("BillboardGui")
	bb.Name = "BossHPBar"
	bb.MaxDistance = 120
	bb.Size = UDim2.fromOffset(290, 52)
	bb.StudsOffsetWorldSpace = Vector3.new(0, bbOffsetY, 0)
	bb.Parent = root

	local bg = Instance.new("Frame", bb)
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(16, 12, 22)
	bg.BackgroundTransparency = 0.1
	Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke", bg)
	st.Color = cfg.coreColor
	st.Thickness = 2

	local fill = Instance.new("Frame", bg)
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(214, 58, 72)
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 10)

	local lbl = Instance.new("TextLabel", bg)
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = Color3.fromRGB(255, 248, 240)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 14
	lbl.ZIndex = 2

	local attackPrompt = Instance.new("ProximityPrompt")
	attackPrompt.ActionText = "Strike " .. cfg.name
	attackPrompt.ObjectText = "Click Boss or Press [F] / [Q] / [R]"
	attackPrompt.MaxActivationDistance = 28
	attackPrompt.HoldDuration = 0
	attackPrompt.Parent = root
	attackPrompt.Triggered:Connect(function(player: Player)
		BossManager.AttackBoss(player)
	end)

	model.Parent = arenaFolder

	activeBoss = {
		id = bossId,
		cfg = cfg,
		model = model,
		root = root,
		baseHeight = baseHeight,
		posX = bc.X,
		posZ = bc.Z,
		velX = 0,
		velZ = 0,
		leftArmPieces = lPieces,
		rightArmPieces = rPieces,
		leftArmPivot = lPivot,
		rightArmPivot = rPivot,
		leftLegPieces = lLegPieces,
		rightLegPieces = rLegPieces,
		leftLegPivot = lLegPivot,
		rightLegPivot = rLegPivot,
		wings = wings,
		tailSegs = tailSegs,
		haloRings = haloRings,
		hpBarFill = fill,
		hpLabel = lbl,
		hp = cfg.maxHp,
		maxHp = cfg.maxHp,
		phase = 0,
		phase2 = false,
		attackTimer = 1.8,
		attackCycle = 0,
		slamWindup = 0,
		slamFollowThrough = 0,
		stunnedUntil = 0,
		telegraphText = "",
		petDpsTimer = 0,
		contributors = {},
	}
	updateBossBar()
	pushBossState()
	spawnShockwaveRing(Vector3.new(bc.X, topY + 0.35, bc.Z), cfg.coreColor, 3, 28, 0.7)
	notify(nil, cfg.icon .. " " .. cfg.name .. " has awakened in the East Boss Citadel!", "Warning")
end

local function defeatBoss()
	local b = activeBoss
	if not b then return end
	activeBoss = nil

	local cfg = b.cfg
	spawnBossVfx(b.root.Position, cfg.coreColor, 20)
	spawnShockwaveRing(Vector3.new(b.root.Position.X, GameConfig.World.islandTopY + 0.5, b.root.Position.Z), cfg.coreColor, 4, 34, 0.85)

	for plr, dealt in pairs(b.contributors) do
		if plr.Parent == Players and dealt > 0 then
			local data = DataManager.GetData(plr)
			if data then
				local bonuses = DataManager.GetPlayerPowerBonuses(plr)
				local rebirthMult = DataManager.GetRebirthMultiplier(data)
				local coins = math.floor(cfg.coinReward * bonuses.coinMult * rebirthMult)
				DataManager.AddCoins(plr, coins)
				DataManager.AddGems(plr, cfg.gemReward)
				data.bossKills += 1
				plr:SetAttribute("PetHappyTick", os.clock())

				local dropStr = ""
				for oreKey, qty in pairs(cfg.oreDrops) do
					DataManager.AddOre(plr, oreKey, qty)
					local oreCfg = GameConfig.Ores[oreKey]
					if oreCfg then
						dropStr ..= " +" .. tostring(qty) .. oreCfg.icon
					end
				end
				DataManager.NotifyChanged(plr)
				DataManager.SavePlayer(plr)
				notify(plr, "🏆 Defeated " .. cfg.name .. "! +" .. tostring(coins) .. "c +" .. tostring(cfg.gemReward) .. "💎" .. dropStr, "Success")
			end
		end
	end

	if b.model.Parent then
		b.model:Destroy()
	end
	respawnTimer = 14
	pushBossState()
end

local function damageBoss(attacker: Player?, dmg: number, showVfx: boolean, staggerSec: number?)
	local b = activeBoss
	if not b or dmg <= 0 then return end
	b.hp = math.max(0, b.hp - dmg)
	if staggerSec and staggerSec > 0 then
		b.stunnedUntil = math.max(b.stunnedUntil, os.clock() + staggerSec)
	end
	if not b.phase2 and b.hp > 0 and b.hp <= b.maxHp * 0.5 then
		b.phase2 = true
		spawnShockwaveRing(Vector3.new(b.posX, GameConfig.World.bossArenaCenter.Y + 3.4, b.posZ), b.cfg.coreColor, 4, 32, 0.65)
		notify(nil, "🔥 " .. b.cfg.name .. " entered PHASE 2 ENRAGE! Faster attacks & chase!", "Warning")
	end
	if attacker then
		b.contributors[attacker] = (b.contributors[attacker] or 0) + dmg
	end
	if showVfx then
		spawnBossVfx(b.root.Position, b.cfg.coreColor, 5)
	end
	if b.hp <= 0 then
		defeatBoss()
	else
		updateBossBar()
		pushBossState()
	end
end

local function applyBossAoEDamage(hitCenter: Vector3, radius: number, damage: number, jumpDodgeY: number?)
	local now = os.clock()
	for _, plr in ipairs(Players:GetPlayers()) do
		local c = plr.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if h and r and r:IsA("BasePart") then
			local offset = Vector3.new(r.Position.X - hitCenter.X, 0, r.Position.Z - hitCenter.Z)
			if offset.Magnitude <= radius then
				if jumpDodgeY and r.Position.Y >= jumpDodgeY then
					continue
				end
				local shieldedUntil = plr:GetAttribute("ShieldedUntil")
				if type(shieldedUntil) == "number" and shieldedUntil > now then
					spawnBossVfx(r.Position, Color3.fromRGB(120, 240, 255), 5)
					notify(plr, "🛡 Aegis Barrier blocked the Boss shockwave!", "Info")
				else
					h:TakeDamage(damage)
					local pushDir = if offset.Magnitude > 0.1 then offset.Unit else Vector3.new(0, 0, 1)
					r.AssemblyLinearVelocity = pushDir * 36 + Vector3.new(0, 18, 0)
				end
			end
		end
	end
end

function BossManager.AttackBoss(player: Player)
	local b = activeBoss
	if not b then
		notify(player, "No Boss active! Summon one at the East Citadel Altar.", "Info")
		return
	end
	local now = Workspace:GetServerTimeNow()
	if (swingCooldown[player] or 0) > now then return end
	swingCooldown[player] = now + 0.35

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return end
	if (root.Position - b.root.Position).Magnitude > 38 then
		notify(player, "Move inside the East Boss Citadel to strike!", "Warning")
		return
	end

	local data = DataManager.GetData(player)
	if not data then return end
	local bonuses = DataManager.GetPlayerPowerBonuses(player)
	local isCrit = math.random() < (0.18 + bonuses.luckBonus * 0.4)
	local dmg = math.max(1, math.floor(GameConfig.GetBladeDamage(data.bladeLevel) * bonuses.bossMult * (if isCrit then 1.75 else 1)))
	damageBoss(player, dmg, true, 0)
end

local function spawnStarfallMeteors(targetPos: Vector3, color: Color3)
	for i = 1, 3 do
		local meteor = Instance.new("Part")
		meteor.Name = "StarfallMeteor"
		meteor.Shape = Enum.PartType.Ball
		meteor.Size = Vector3.new(2.2, 2.2, 2.2)
		meteor.Material = Enum.Material.Neon
		meteor.Color = color
		meteor.Anchored = true
		meteor.CanCollide = false
		meteor.CanQuery = false
		meteor.CastShadow = false
		local offset = Vector3.new((i - 2) * 3.2, 0, ((i % 2) * 2 - 1) * 2.4)
		meteor.Position = targetPos + offset + Vector3.new(0, 26, 0)
		meteor.Parent = Workspace
		TweenService:Create(
			meteor,
			TweenInfo.new(0.32 + i * 0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = targetPos + offset, Size = Vector3.new(3.4, 3.4, 3.4) }
		):Play()
		Debris:AddItem(meteor, 0.55)
	end
end

local function onUseCombatSkill(player: Player, skillKey: any)
	if type(skillKey) ~= "string" then return end
	local skillCfg = GameConfig.CombatSkills and GameConfig.CombatSkills[skillKey]
	if not skillCfg then return end

	local now = Workspace:GetServerTimeNow()
	skillCooldowns[player] = skillCooldowns[player] or {}
	if (skillCooldowns[player][skillKey] or 0) > now then
		return
	end

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not hum then return end

	if skillKey == "dash" then
		skillCooldowns[player][skillKey] = now + skillCfg.cooldown
		player:SetAttribute("ShieldedUntil", os.clock() + (skillCfg.shieldDuration or 1.8))
		spawnShockwaveRing(root.Position - Vector3.new(0, 2, 0), Color3.fromRGB(110, 240, 255), 1.5, 9, 0.35)
		local origSpeed = hum.WalkSpeed
		hum.WalkSpeed = origSpeed + (skillCfg.speedBoost or 14)
		local look = root.CFrame.LookVector
		root.AssemblyLinearVelocity = Vector3.new(look.X * 56, math.max(root.AssemblyLinearVelocity.Y, 6), look.Z * 56)
		task.delay(0.45, function()
			if hum and hum.Parent then
				hum.WalkSpeed = math.max(16, hum.WalkSpeed - (skillCfg.speedBoost or 14))
			end
		end)
		notify(player, "🛡 Aegis Sky Dash! Immune to Boss AoE for 1.8s", "Info")
		return
	end

	local b = activeBoss
	if not b then
		notify(player, "No active Boss in the East Citadel!", "Info")
		return
	end
	if (root.Position - b.root.Position).Magnitude > 44 then
		notify(player, "Move closer to the Boss Citadel to land " .. skillCfg.name .. "!", "Warning")
		return
	end

	skillCooldowns[player][skillKey] = now + skillCfg.cooldown
	local data = DataManager.GetData(player)
	if not data then return end
	local bonuses = DataManager.GetPlayerPowerBonuses(player)
	local baseDmg = GameConfig.GetBladeDamage(data.bladeLevel) * bonuses.bossMult
	local dmg = math.max(1, math.floor(baseDmg * (skillCfg.damageMult or 2.5)))

	if skillKey == "slash" then
		spawnShockwaveRing(Vector3.new(b.posX, b.root.Position.Y, b.posZ), Color3.fromRGB(120, 240, 255), 3, 18, 0.35)
		spawnBossVfx(b.root.Position, Color3.fromRGB(120, 240, 255), 10)
	elseif skillKey == "starfall" then
		spawnStarfallMeteors(b.root.Position, Color3.fromRGB(255, 212, 92))
		task.delay(0.32, function()
			if activeBoss then
				spawnShockwaveRing(Vector3.new(activeBoss.posX, GameConfig.World.bossArenaCenter.Y + 3.4, activeBoss.posZ), Color3.fromRGB(255, 212, 92), 4, 24, 0.45)
			end
		end)
	end
	damageBoss(player, dmg, true, skillCfg.staggerSeconds)
end

local function onSpawnBoss(player: Player, requestedId: any)
	if activeBoss then
		notify(player, activeBoss.cfg.name .. " is already fighting in the Arena!", "Info")
		return
	end
	if type(requestedId) ~= "string" or not GameConfig.Bosses[requestedId] then
		return
	end
	spawnBoss(requestedId)
end

local function onHeartbeat(dt: number)
	if not activeBoss then
		respawnTimer -= dt
		if respawnTimer <= 0 then
			lastAutoIndex = (lastAutoIndex % #GameConfig.BossOrder) + 1
			spawnBoss(GameConfig.BossOrder[lastAutoIndex])
		end
		return
	end

	local b = activeBoss
	local now = os.clock()
	b.phase += dt * (if b.phase2 then 3.1 else 2.4)
	local bc = GameConfig.World.bossArenaCenter
	local topY = bc.Y + 3

	-- Find nearest arena fighter
	local targetPos = Vector3.new(bc.X - 10, b.baseHeight, bc.Z)
	local bestDist = 46
	local arenaPlayers: { Vector3 } = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local pRoot = char and char:FindFirstChild("HumanoidRootPart")
		if pRoot and pRoot:IsA("BasePart") then
			local d = (pRoot.Position - bc).Magnitude
			if d < bestDist then
				bestDist = d
				targetPos = pRoot.Position
				table.insert(arenaPlayers, pRoot.Position)
			end
		end
	end

	-- Active chase movement inside East Boss Citadel (clamped to 20-stud arena radius)
	local isStunned = now < b.stunnedUntil
	local isWindingSlam = b.slamWindup > 0
	local moveFactor = 0
	if bestDist < 42 and not isStunned and not isWindingSlam then
		local toX = targetPos.X - b.posX
		local toZ = targetPos.Z - b.posZ
		local flatDist = math.hypot(toX, toZ)
		if flatDist > 7.5 then
			local chaseSpeed = if b.phase2 then 10.5 else 7.2
			local step = math.min(chaseSpeed * dt, flatDist - 7.0)
			local nextX = b.posX + (toX / flatDist) * step
			local nextZ = b.posZ + (toZ / flatDist) * step
			local fromCenter = Vector3.new(nextX - bc.X, 0, nextZ - bc.Z)
			if fromCenter.Magnitude > 19.5 then
				local clamped = fromCenter.Unit * 19.5
				nextX = bc.X + clamped.X
				nextZ = bc.Z + clamped.Z
			end
			b.velX = (nextX - b.posX) / math.max(dt, 0.001)
			b.velZ = (nextZ - b.posZ) / math.max(dt, 0.001)
			b.posX = nextX
			b.posZ = nextZ
			moveFactor = 1
		end
	end

	if b.slamWindup > 0 then
		b.slamWindup = math.max(0, b.slamWindup - dt)
		if b.slamWindup == 0 then
			b.slamFollowThrough = 0.32
		end
	elseif b.slamFollowThrough > 0 then
		b.slamFollowThrough = math.max(0, b.slamFollowThrough - dt)
	end

	local walkBob = if moveFactor > 0 then math.abs(math.sin(b.phase * 2.2)) * 0.45 else 0
	local hoverBob = math.sin(b.phase) * (if b.id == "crystal_golem" then 0.22 else 1.1)
	local centerPos = Vector3.new(b.posX, b.baseHeight + hoverBob + walkBob, b.posZ)
	local lookFlat = Vector3.new(targetPos.X, centerPos.Y, targetPos.Z)
	local pivotCF = if (lookFlat - centerPos).Magnitude > 0.5
		then CFrame.lookAt(centerPos, lookFlat)
		else CFrame.new(centerPos)
	b.model:PivotTo(pivotCF)

	-- Animate Articulated Arms / Hammer + Slam Windup / Follow-Through
	local armSwing = math.sin(b.phase * (if moveFactor > 0 then 2.2 else 1.4)) * (if moveFactor > 0 then 0.58 else 0.38)
	local leftPitch = armSwing
	local rightPitch = -armSwing
	if b.slamWindup > 0 then
		local raise = math.clamp(1 - b.slamWindup, 0, 1) * math.rad(-115)
		leftPitch = raise
		rightPitch = raise
	elseif b.slamFollowThrough > 0 then
		local smash = math.rad(68) * (b.slamFollowThrough / 0.32)
		leftPitch = smash
		rightPitch = smash
	elseif isStunned then
		leftPitch = math.rad(25)
		rightPitch = math.rad(25)
	end

	local leftShoulder = pivotCF * CFrame.new(b.leftArmPivot) * CFrame.Angles(leftPitch, 0, -0.14)
	local rightShoulder = pivotCF * CFrame.new(b.rightArmPivot) * CFrame.Angles(rightPitch, 0, 0.14)
	for _, piece in ipairs(b.leftArmPieces) do
		piece.part.CFrame = leftShoulder * piece.relCF
	end
	for _, piece in ipairs(b.rightArmPieces) do
		piece.part.CFrame = rightShoulder * piece.relCF
	end

	-- Animate Articulated Legs when striding
	local legStride = if moveFactor > 0 then math.sin(b.phase * 2.2) * 0.48 else math.sin(b.phase) * 0.05
	local leftHip = pivotCF * CFrame.new(b.leftLegPivot) * CFrame.Angles(-legStride, 0, 0)
	local rightHip = pivotCF * CFrame.new(b.rightLegPivot) * CFrame.Angles(legStride, 0, 0)
	for _, piece in ipairs(b.leftLegPieces) do
		piece.part.CFrame = leftHip * piece.relCF
	end
	for _, piece in ipairs(b.rightLegPieces) do
		piece.part.CFrame = rightHip * piece.relCF
	end

	-- Animate 2-Joint Boss Wings (Ignis Wyrm)
	local flap = math.sin(b.phase * 2.1) * 0.45
	for _, wJoint in ipairs(b.wings) do
		local side = wJoint.side
		local shCF = pivotCF * CFrame.new(wJoint.shoulderOffset) * CFrame.Angles(0, 0, side * (0.22 + flap))
		for _, piece in ipairs(wJoint.innerPieces) do
			piece.part.CFrame = shCF * piece.relCF
		end
		local outerLag = math.sin(b.phase * 2.1 - 0.5) * 0.42
		local elCF = shCF * CFrame.new(wJoint.elbowOffset) * CFrame.Angles(0, 0, side * (outerLag - 0.18))
		for _, piece in ipairs(wJoint.outerPieces) do
			piece.part.CFrame = elCF * piece.relCF
		end
	end

	-- Animate Sweeping Wyrm Tail
	for idx, tSeg in ipairs(b.tailSegs) do
		local sway = math.sin(b.phase * 1.6 - idx * 0.65) * 0.6 * idx
		local segCF = pivotCF * CFrame.new(sway, tSeg.heightY, tSeg.distZ) * CFrame.Angles(0, sway * 0.25, 0)
		for _, piece in ipairs(tSeg.pieces) do
			piece.part.CFrame = segCF * piece.relCF
		end
	end

	-- Animate Counter-Rotating Hollow Celestial Astrolabe Rings (Void Overlord)
	for _, ring in ipairs(b.haloRings) do
		local ringCF = pivotCF
			* CFrame.new(ring.relOffset)
			* CFrame.Angles(b.phase * ring.speedX, b.phase * ring.speedZ, math.rad(14))
		for _, piece in ipairs(ring.pieces) do
			piece.part.CFrame = ringCF * piece.relCF
		end
	end

	-- Active Pet Companion DPS bolts every 1.2s
	b.petDpsTimer += dt
	if b.petDpsTimer >= 1.2 then
		b.petDpsTimer = 0
		for _, plr in ipairs(Players:GetPlayers()) do
			local petDps = plr:GetAttribute("ActivePetDps")
			local char = plr.Character
			local pRoot = char and char:FindFirstChild("HumanoidRootPart")
			if type(petDps) == "number" and petDps > 0 and pRoot and pRoot:IsA("BasePart") then
				if (pRoot.Position - b.root.Position).Magnitude <= 48 then
					local petObj = Workspace:FindFirstChild("Pet_" .. plr.Name)
					local petPos = if petObj and petObj:IsA("Model")
						then petObj:GetPivot().Position
						else pRoot.Position + Vector3.new(0, 8, 0)
					firePetBolt(petPos, b.root.Position, b.cfg.coreColor)
					damageBoss(plr, math.floor(petDps * 1.2), false, 0)
					if not activeBoss then return end
				end
			end
		end
	end

	-- Telegraph & Execute 3 Distinct Boss Attacks (faster in Phase 2)
	local attackInterval = if b.phase2 then 3.9 else 5.2
	b.attackTimer += dt
	if b.attackTimer >= attackInterval then
		b.attackTimer = 0
		if bestDist < 38 then
			b.attackCycle = (b.attackCycle % 3) + 1
			local capturedDmg = math.floor(b.cfg.attackDamage * (if b.phase2 then 1.25 else 1.0))
			local capturedCore = b.cfg.coreColor

			if b.attackCycle == 1 then
				-- Attack 1: Overhead Hammer / Shockwave Slam at Boss Pos
				b.slamWindup = 1.05
				b.telegraphText = "⚠ SHOCKWAVE SLAM! Dodge [C] or step back!"
				pushBossState()
				local strikeCenter = Vector3.new(b.posX, topY + 0.25, b.posZ)
				local outerRing = makePart(Workspace, "BossTelegraphOuter", Vector3.new(0.22, 26, 26),
					CFrame.new(strikeCenter) * CFrame.Angles(0, 0, math.rad(90)),
					Color3.fromRGB(255, 68, 86), Enum.Material.Neon, false, Enum.PartType.Cylinder, 0.65)
				outerRing.CanQuery = false; outerRing.CanTouch = false; outerRing.CastShadow = false
				Debris:AddItem(outerRing, 1.12)

				local chargeDisc = makePart(Workspace, "BossTelegraphCharge", Vector3.new(0.26, 2, 2),
					CFrame.new(strikeCenter + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.rad(90)),
					Color3.fromRGB(255, 118, 92), Enum.Material.Neon, false, Enum.PartType.Cylinder, 0.42)
				chargeDisc.CanQuery = false; chargeDisc.CanTouch = false; chargeDisc.CastShadow = false
				TweenService:Create(chargeDisc, TweenInfo.new(1.05, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Size = Vector3.new(0.26, 26, 26), Transparency = 0.2 }):Play()
				Debris:AddItem(chargeDisc, 1.12)

				task.delay(1.05, function()
					if not activeBoss then return end
					activeBoss.telegraphText = ""
					pushBossState()
					spawnShockwaveRing(strikeCenter, Color3.fromRGB(255, 86, 86), 5, 30, 0.45)
					spawnBossVfx(strikeCenter + Vector3.new(0, 1.5, 0), capturedCore, 12)
					applyBossAoEDamage(strikeCenter, 13.5, capturedDmg, nil)
				end)
			elseif b.attackCycle == 2 then
				-- Attack 2: 3 Targeted Crystal/Magma Eruption Pillars
				b.telegraphText = "⚠ CRYSTAL ERUPTIONS! Keep moving!"
				pushBossState()
				for k = 1, 3 do
					local anchor = arenaPlayers[((k - 1) % math.max(1, #arenaPlayers)) + 1] or bc
					local spot = Vector3.new(
						math.clamp(anchor.X + (math.random() - 0.5) * 6, bc.X - 18, bc.X + 18),
						topY + 0.25,
						math.clamp(anchor.Z + (math.random() - 0.5) * 6, bc.Z - 18, bc.Z + 18)
					)
					local warnRing = makePart(Workspace, "EruptionWarn", Vector3.new(0.2, 12, 12),
						CFrame.new(spot) * CFrame.Angles(0, 0, math.rad(90)),
						Color3.fromRGB(255, 152, 56), Enum.Material.Neon, false, Enum.PartType.Cylinder, 0.5)
					warnRing.CanQuery = false; warnRing.CanTouch = false; warnRing.CastShadow = false
					Debris:AddItem(warnRing, 1.2)

					task.delay(1.1, function()
						if not activeBoss then return end
						if k == 3 then
							activeBoss.telegraphText = ""
							pushBossState()
						end
						local spire = SculptUtil.buildCrystalSpire(Workspace, "BossEruptionSpire", CFrame.new(spot), 2.4, 9.5, capturedCore, Enum.Material.Neon, 0.1)
						Debris:AddItem(spire, 0.65)
						spawnBossVfx(spot + Vector3.new(0, 3, 0), capturedCore, 6)
						applyBossAoEDamage(spot, 6.8, math.floor(capturedDmg * 0.85), nil)
					end)
				end
			else
				-- Attack 3: Wide Aether Nova Pulse Ring (Jump or Dash [C])
				b.telegraphText = "⚠ AETHER NOVA! Jump or Dash [C]!"
				pushBossState()
				local novaOrigin = Vector3.new(b.posX, topY + 0.3, b.posZ)
				local novaRing = makePart(Workspace, "NovaTelegraph", Vector3.new(0.22, 40, 40),
					CFrame.new(novaOrigin) * CFrame.Angles(0, 0, math.rad(90)),
					Color3.fromRGB(190, 92, 255), Enum.Material.Neon, false, Enum.PartType.Cylinder, 0.72)
				novaRing.CanQuery = false; novaRing.CanTouch = false; novaRing.CastShadow = false
				Debris:AddItem(novaRing, 1.3)

				task.delay(1.22, function()
					if not activeBoss then return end
					activeBoss.telegraphText = ""
					pushBossState()
					spawnShockwaveRing(novaOrigin, capturedCore, 4, 42, 0.6)
					applyBossAoEDamage(novaOrigin, 21, math.floor(capturedDmg * 0.9), topY + 6.2)
				end)
			end
		end
	end
end

function BossManager.Init()
	if initialized then return end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()

	buildArenaWorld()

	local atkEv = RemoteManager.GetEvent("AttackBoss")
	if atkEv then
		atkEv.OnServerEvent:Connect(function(player: Player)
			BossManager.AttackBoss(player)
		end)
	end
	local skillEv = RemoteManager.GetEvent("UseCombatSkill")
	if skillEv then
		skillEv.OnServerEvent:Connect(onUseCombatSkill)
	end
	local spawnEv = RemoteManager.GetEvent("SpawnBoss")
	if spawnEv then spawnEv.OnServerEvent:Connect(onSpawnBoss) end

	Players.PlayerAdded:Connect(function(plr: Player)
		task.defer(function()
			pushBossState(plr)
		end)
	end)

	RunService.Heartbeat:Connect(onHeartbeat)
	print("[CoOp] BossManager: articulated GLB + 3-attack Citadel Bosses & Skills ready")
end

local ok, e = pcall(BossManager.Init)
if not ok then
	warn("[CoOp] BossManager.Init threw: " .. tostring(e))
end
return BossManager
