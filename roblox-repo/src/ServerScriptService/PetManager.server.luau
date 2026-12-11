--!strict
-- ServerScriptService/PetManager.server.luau
-- Movie-grade multi-part articulated 3D Dragon & Sky Companion Pets (Lv.1..50 MAX)
-- with anatomical S-curved necks, horned skulls, fanged jaws, pectoral armor,
-- 2-joint phalanx membrane wings, 5-segment spade whip-tails, and Boss DPS.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local AssetIds = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("AssetIds"))
local AssetLoader = require(script.Parent:WaitForChild("AssetLoader"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local SculptUtil = require(script.Parent:WaitForChild("SculptUtil"))

local PetManager = {}

type ArticulatedPiece = {
	part: BasePart,
	relCF: CFrame,
}

type WingAssembly = {
	side: number, -- +1 right, -1 left
	shoulderOffset: Vector3,
	elbowOffset: Vector3,
	innerPieces: { ArticulatedPiece },
	outerPieces: { ArticulatedPiece },
}

type TailSegment = {
	distZ: number,
	heightY: number,
	parts: { ArticulatedPiece },
}

type PetRuntime = {
	owner: Player,
	petKey: string,
	model: Model,
	wings: { WingAssembly },
	tailSegs: { TailSegment },
	orbitGem: Part?,
	flapPhase: number,
	celebrateUntil: number,
	lastHappyTick: number,
}

local pets: { [Player]: PetRuntime } = {}
local initialized = false

local function notify(player: Player, message: string, kind: string)
	local event = RemoteManager.GetEvent("Notify")
	if event then
		event:FireClient(player, message, kind)
	end
end

local function computePetDps(player: Player, petKey: string?): number
	if not petKey then return 0 end
	local petType = GameConfig.GetPetType(petKey)
	if not petType then return 0 end
	local lv = math.max(1, DataManager.GetPetLevel(player, petKey))
	return math.floor((petType.bossDps or 15) * (1 + (lv - 1) * 0.14))
end

local function pushPetState(player: Player, newlyAdopted: string?)
	local data = DataManager.GetData(player)
	if not data then return end
	player:SetAttribute("ActivePetDps", computePetDps(player, data.activePet))
	local event = RemoteManager.GetEvent("PetUpdated")
	if event then
		event:FireClient(player, {
			pets = data.pets,
			activePet = data.activePet,
			petLevels = data.petLevels,
			newlyAdopted = newlyAdopted,
		})
	end
end

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	shape: Enum.PartType?,
	transparency: number?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	if shape then p.Shape = shape end
	if transparency then p.Transparency = transparency end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function makeWedge(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	transparency: number?
): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = mat
	if transparency then w.Transparency = transparency end
	w.Anchored = true
	w.CanCollide = false
	w.CanTouch = false
	w.CanQuery = false
	w.CastShadow = false
	w.Parent = parent
	return w
end

local function spawnPetSummonVfx(pos: Vector3, color: Color3)
	local ring = Instance.new("Part")
	ring.Name = "PetSummonRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.24, 1.5, 1.5)
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 0.2
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Parent = Workspace
	TweenService:Create(
		ring,
		TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.12, 9.5, 9.5), Transparency = 1 }
	):Play()
	Debris:AddItem(ring, 0.6)

	for i = 1, 6 do
		local ang = (i / 6) * math.pi * 2
		local sp = Instance.new("Part")
		sp.Name = "PetSummonSpark"
		sp.Shape = Enum.PartType.Ball
		sp.Size = Vector3.new(0.35, 0.35, 0.35)
		sp.Material = Enum.Material.Neon
		sp.Color = color
		sp.Position = pos + Vector3.new(math.cos(ang) * 1.4, 0.3, math.sin(ang) * 1.4)
		sp.Anchored = true
		sp.CanCollide = false
		sp.CanTouch = false
		sp.CanQuery = false
		sp.CastShadow = false
		sp.Parent = Workspace
		TweenService:Create(
			sp,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = sp.Position + Vector3.new(math.cos(ang) * 1.2, 3.5, math.sin(ang) * 1.2), Transparency = 1, Size = Vector3.new(0.1, 0.1, 0.1) }
		):Play()
		Debris:AddItem(sp, 0.55)
	end
end

local function addEyeCatchlight(model: Model, name: string, b: number, x: number, y: number, z: number)
	SculptUtil.makeOrganicPart(model, name, Vector3.new(b * 0.065, b * 0.065, b * 0.065),
		CFrame.new(x, y, z), GameConfig.Visual.cream, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil)
end

-- Build anatomically proportioned 3D Western Dragon (Night Drake, Crimson Sky Dragon, Void Wyrm)
local function buildDragonRig(model: Model, petKey: string, b: number, w: number, bodyCol: Color3, wingCol: Color3, accentCol: Color3, isAscended: boolean): ({ WingAssembly }, { TailSegment })
	local scaleMat = if petKey == "void_dragon" then Enum.Material.Basalt else Enum.Material.SmoothPlastic
	local bellyMat = if petKey == "dragon" then Enum.Material.Metal else Enum.Material.SmoothPlastic
	local veinMat = Enum.Material.Neon
	local darkShade = Color3.new(math.max(0, bodyCol.R * 0.52), math.max(0, bodyCol.G * 0.52), math.max(0, bodyCol.B * 0.52))
	local membraneShade = Color3.new(math.max(0, wingCol.R * 0.88), math.max(0, wingCol.G * 0.88), math.max(0, wingCol.B * 0.88))
	local ivory = Color3.fromRGB(246, 240, 224)

	-- 1. Sculpted Organic Barrel Ribcage, Narrowed Waist & Muscular Pelvis
	local ribcage = SculptUtil.makeOrganicPart(model, "Body", Vector3.new(b * 1.16, b * 1.04, b * 1.54),
		CFrame.new(0, b * 0.08, -b * 0.25),
		bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
	model.PrimaryPart = ribcage
	model.WorldPivot = CFrame.new(0, 0, 0)

	SculptUtil.makeOrganicPart(model, "Abdomen", Vector3.new(b * 0.86, b * 0.78, b * 1.24),
		CFrame.new(0, -b * 0.02, b * 0.68) * CFrame.Angles(math.rad(-6), 0, 0),
		bodyCol, scaleMat, Enum.MeshType.Sphere, nil)

	-- Forward Pectoral Sternum Keel & Overlapping Ventral Belly Scutes
	SculptUtil.makeOrganicPart(model, "ChestKeel", Vector3.new(b * 0.84, b * 0.62, b * 1.15),
		CFrame.new(0, -b * 0.2, -b * 0.42) * CFrame.Angles(math.rad(14), 0, 0),
		accentCol, bellyMat, Enum.MeshType.Sphere, nil)

	for i = 1, 5 do
		local t = (i - 1) / 4
		SculptUtil.makeOrganicPart(model, "BellyScute" .. tostring(i),
			Vector3.new(b * (0.76 - t * 0.26), b * 0.2, b * 0.4),
			CFrame.new(0, -b * (0.36 - t * 0.14), -b * 0.56 + t * b * 1.32) * CFrame.Angles(math.rad(-8), 0, 0),
			accentCol, bellyMat, Enum.MeshType.Sphere, nil)
	end

	-- 2. Smooth 5-Vertebrae S-Curved Articulated Neck + Throat Scutes + Dorsal Crest Spines
	local neckNodes = {
		{ y = b * 0.30, z = -b * 0.86, tilt = -22, rad = 0.44 },
		{ y = b * 0.56, z = -b * 1.12, tilt = -36, rad = 0.39 },
		{ y = b * 0.84, z = -b * 1.30, tilt = -40, rad = 0.35 },
		{ y = b * 1.14, z = -b * 1.42, tilt = -26, rad = 0.31 },
		{ y = b * 1.40, z = -b * 1.50, tilt = -12, rad = 0.28 },
	}
	for idx, n in ipairs(neckNodes) do
		SculptUtil.makeOrganicPart(model, "NeckSeg" .. tostring(idx),
			Vector3.new(b * (n.rad * 1.85), b * 0.46, b * (n.rad * 2.05)),
			CFrame.new(0, n.y, n.z) * CFrame.Angles(math.rad(n.tilt), 0, 0),
			bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
		SculptUtil.makeOrganicPart(model, "ThroatPlate" .. tostring(idx),
			Vector3.new(b * (n.rad * 1.28), b * 0.34, b * 0.16),
			CFrame.new(0, n.y - b * 0.04, n.z - b * n.rad * 0.92) * CFrame.Angles(math.rad(n.tilt), 0, 0),
			accentCol, bellyMat, Enum.MeshType.Sphere, nil)
		makeWedge(model, "NapeSpine" .. tostring(idx), Vector3.new(b * 0.11, b * 0.38, b * 0.26),
			CFrame.new(0, n.y + b * 0.18, n.z + b * n.rad * 0.98) * CFrame.Angles(math.rad(n.tilt - 16), 0, 0),
			accentCol, veinMat)
	end

	-- 3. Ferocious Sculpted Dragon Skull, Zygomatic Cheeks, Nasal Horn, Fanged Jaw & Multi-Segment Curved Horns
	local hY, hZ = b * 1.60, -b * 1.66
	SculptUtil.makeOrganicPart(model, "Cranium", Vector3.new(b * 0.84, b * 0.66, b * 0.92),
		CFrame.new(0, hY, hZ), bodyCol, scaleMat, Enum.MeshType.Head, nil)
	-- Tapered Snout Bridge (Sphere muzzle core + sculpted snout crest)
	SculptUtil.makeOrganicPart(model, "SnoutCore", Vector3.new(b * 0.56, b * 0.44, b * 0.92),
		CFrame.new(0, hY - b * 0.06, hZ - b * 0.68) * CFrame.Angles(math.rad(4), 0, 0),
		bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
	makeWedge(model, "SnoutCrest", Vector3.new(b * 0.36, b * 0.26, b * 0.72),
		CFrame.new(0, hY + b * 0.06, hZ - b * 0.74), bodyCol, scaleMat)
	-- Sharp Nasal Horn
	local nasalTip = Instance.new("CornerWedgePart")
	nasalTip.Name = "NasalHorn"
	nasalTip.Size = Vector3.new(b * 0.16, b * 0.36, b * 0.22)
	nasalTip.CFrame = CFrame.new(0, hY + b * 0.18, hZ - b * 1.06) * CFrame.Angles(math.rad(-22), 0, 0)
	nasalTip.Color = ivory
	nasalTip.Material = Enum.Material.Metal
	nasalTip.Anchored = true
	nasalTip.CanCollide = false
	nasalTip.CastShadow = false
	nasalTip.Parent = model

	-- Hinged Snarling Lower Jaw + Static Throat Accent
	SculptUtil.makeOrganicPart(model, "LowerJaw", Vector3.new(b * 0.46, b * 0.22, b * 0.84),
		CFrame.new(0, hY - b * 0.30, hZ - b * 0.66) * CFrame.Angles(math.rad(16), 0, 0),
		darkShade, scaleMat, Enum.MeshType.Sphere, nil)
	SculptUtil.makeOrganicPart(model, "MawEmber", Vector3.new(b * 0.36, b * 0.16, b * 0.42),
		CFrame.new(0, hY - b * 0.18, hZ - b * 0.58), accentCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)

	for _, sx in ipairs({ -1, 1 }) do
		-- Zygomatic Cheek Armor & Side Ear Frills
		SculptUtil.makeOrganicPart(model, "CheekPlate", Vector3.new(b * 0.22, b * 0.28, b * 0.56),
			CFrame.new(sx * b * 0.36, hY - b * 0.06, hZ - b * 0.08) * CFrame.Angles(0, sx * math.rad(14), 0),
			darkShade, bellyMat, Enum.MeshType.Sphere, nil)
		SculptUtil.buildCurvedHorn(model, "CheekSpur" .. tostring(sx),
			CFrame.new(sx * b * 0.38, hY - b * 0.04, hZ + b * 0.16) * CFrame.Angles(math.rad(-68), sx * math.rad(28), sx * math.rad(-25)),
			3, b * 0.07, b * 0.02, b * 0.18, -12, sx * 8, darkShade, accentCol, Enum.Material.Metal)

		-- Corner Fangs (Upper & Lower)
		makeWedge(model, "UpperFang", Vector3.new(b * 0.07, b * 0.2, b * 0.08),
			CFrame.new(sx * b * 0.18, hY - b * 0.24, hZ - b * 1.0) * CFrame.Angles(math.rad(180), 0, 0),
			ivory, Enum.Material.SmoothPlastic)
		makeWedge(model, "LowerFang", Vector3.new(b * 0.06, b * 0.16, b * 0.07),
			CFrame.new(sx * b * 0.15, hY - b * 0.25, hZ - b * 0.9),
			ivory, Enum.Material.SmoothPlastic)

		-- Armored Brow Ridge & Glowing Slit Eye
		SculptUtil.makeOrganicPart(model, "BrowRidge", Vector3.new(b * 0.18, b * 0.18, b * 0.50),
			CFrame.new(sx * b * 0.34, hY + b * 0.16, hZ - b * 0.24) * CFrame.Angles(math.rad(10), sx * math.rad(-12), 0),
			darkShade, bellyMat, Enum.MeshType.Sphere, nil)
		SculptUtil.makeOrganicPart(model, "DragonEye", Vector3.new(b * 0.13, b * 0.12, b * 0.24),
			CFrame.new(sx * b * 0.34, hY + b * 0.04, hZ - b * 0.38) * CFrame.Angles(0, sx * math.rad(-15), 0),
			accentCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
		addEyeCatchlight(model, "DragonEyeGlint", b, sx * b * 0.31, hY + b * 0.075, hZ - b * 0.50)

		-- 4-Segment Swept S-Curved Dragon Horns
		local hornBaseCF = CFrame.new(sx * b * 0.26, hY + b * 0.28, hZ + b * 0.14)
			* CFrame.Angles(math.rad(-32), sx * math.rad(-12), sx * math.rad(-18))
		SculptUtil.buildCurvedHorn(model, "DragonHorn" .. tostring(sx),
			hornBaseCF, 4, b * 0.12, b * 0.03, b * 0.32,
			-14, sx * -5, darkShade, accentCol,
			if petKey == "void_dragon" then veinMat else Enum.Material.Metal)
	end

	-- 4. Continuous Dorsal Ridge Spines Along Back
	for i = 1, 6 do
		makeWedge(model, "BackSpine" .. tostring(i), Vector3.new(b * 0.11, b * (0.48 - i * 0.03), b * 0.32),
			CFrame.new(0, b * 0.62 - i * b * 0.04, -b * 0.78 + (i - 1) * b * 0.38),
			accentCol, veinMat)
	end

	-- 5. Four Muscular Clawed Limbs & Shoulder Pauldrons
	for _, sx in ipairs({ -1, 1 }) do
		SculptUtil.makeOrganicPart(model, "ShoulderPauldron", Vector3.new(b * 0.48, b * 0.46, b * 0.62),
			CFrame.new(sx * b * 0.56, b * 0.22, -b * 0.52) * CFrame.Angles(math.rad(15), 0, -sx * math.rad(22)),
			if bellyMat == Enum.Material.Metal then accentCol else darkShade, bellyMat, Enum.MeshType.Sphere, nil)
		SculptUtil.makeOrganicPart(model, "ForeLeg", Vector3.new(b * 0.28, b * 0.72, b * 0.32),
			CFrame.new(sx * b * 0.60, -b * 0.26, -b * 0.62) * CFrame.Angles(math.rad(-14), 0, -sx * math.rad(8)),
			bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
		for _, toeAng in ipairs({ -22, 0, 22 }) do
			makeWedge(model, "ForeTalon", Vector3.new(b * 0.08, b * 0.12, b * 0.30),
				CFrame.new(sx * b * 0.60, -b * 0.58, -b * 0.76) * CFrame.Angles(0, math.rad(toeAng), 0),
				ivory, Enum.Material.Metal)
		end

		SculptUtil.makeOrganicPart(model, "HindThigh", Vector3.new(b * 0.40, b * 0.72, b * 0.48),
			CFrame.new(sx * b * 0.56, -b * 0.04, b * 0.62) * CFrame.Angles(math.rad(25), 0, -sx * math.rad(10)),
			darkShade, scaleMat, Enum.MeshType.Sphere, nil)
		SculptUtil.makeOrganicPart(model, "HindShin", Vector3.new(b * 0.24, b * 0.60, b * 0.26),
			CFrame.new(sx * b * 0.56, -b * 0.44, b * 0.74) * CFrame.Angles(math.rad(-18), 0, 0),
			bodyCol, scaleMat, Enum.MeshType.Sphere, nil)
		for _, toeAng in ipairs({ -20, 0, 20 }) do
			makeWedge(model, "HindTalon", Vector3.new(b * 0.08, b * 0.12, b * 0.30),
				CFrame.new(sx * b * 0.56, -b * 0.7, b * 0.56) * CFrame.Angles(0, math.rad(toeAng), 0),
				ivory, Enum.Material.Metal)
		end
	end

	-- 6. Ascended Hollow Halo Crown (Segmented Arc) + Static Rim Highlight
	if isAscended then
		for hIdx = 1, 10 do
			local ang = (hIdx - 1) * (math.pi * 2 / 10)
			local rHalo = b * 0.58
			SculptUtil.makeOrganicPart(model, "AscendedHalo_" .. tostring(hIdx),
				Vector3.new(b * 0.38, b * 0.08, b * 0.08),
				CFrame.new(math.cos(ang) * rHalo, hY + b * 0.88, hZ + b * 0.14 + math.sin(ang) * rHalo)
					* CFrame.Angles(math.rad(10), -ang + math.rad(90), 0),
				accentCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
		end
	end

	-- 7. Articulated 2-Joint Phalanx Wings with True Watertight 3D Bat-Webbing Triangles
	local wings: { WingAssembly } = {}
	local shoulderOff = Vector3.new(b * 0.44, b * 0.40, -b * 0.32)
	local elbowLen = w * 0.44
	local handLen = w * 0.80
	local memMat = if petKey == "void_dragon" or petKey == "dragon" then Enum.Material.Glass else Enum.Material.SmoothPlastic
	local memTrans = if petKey == "void_dragon" then 0.24 elseif petKey == "dragon" then 0.18 else 0.10

	for idx, side in ipairs({ 1, -1 }) do
		local innerPieces: { ArticulatedPiece } = {}
		local outerPieces: { ArticulatedPiece } = {}

		-- Humerus bone + Inner shoulder-to-elbow muscle spar
		local armSpar = SculptUtil.makeOrganicPart(model, "WingArm" .. tostring(idx),
			Vector3.new(elbowLen * 1.06, b * 0.20, b * 0.22),
			CFrame.new(0, 0, 0), bodyCol, Enum.Material.Metal, Enum.MeshType.Sphere, nil)
		table.insert(innerPieces, { part = armSpar, relCF = CFrame.new(side * elbowLen * 0.5, 0, 0) })

		-- Inner Patagium Membrane (exact triangle spanning shoulder -> elbow -> trailing rib edge)
		local pShoulder = Vector3.new(0, 0, 0)
		local pElbow = Vector3.new(side * elbowLen, 0, 0)
		local pFlank = Vector3.new(side * b * 0.05, -b * 0.22, w * 0.56)
		local pElbowTrail = Vector3.new(side * elbowLen * 0.72, -b * 0.08, w * 0.60)
		SculptUtil.addTriangleParts(model, "InnerWebA" .. tostring(idx),
			pShoulder, pElbow, pElbowTrail,
			membraneShade, memMat, memTrans, b * 0.05, innerPieces, CFrame.new())
		SculptUtil.addTriangleParts(model, "InnerWebB" .. tostring(idx),
			pShoulder, pElbowTrail, pFlank,
			wingCol, memMat, memTrans, b * 0.05, innerPieces, CFrame.new())

		-- Wrist Knuckle Sphere + Razor Wing Thumb Claw
		local wristJoint = SculptUtil.makeOrganicPart(model, "WristKnuckle" .. tostring(idx),
			Vector3.new(b * 0.24, b * 0.24, b * 0.26), CFrame.new(0, 0, 0),
			darkShade, Enum.Material.Metal, Enum.MeshType.Sphere, nil)
		table.insert(outerPieces, { part = wristJoint, relCF = CFrame.new(0, 0, 0) })
		local wristClaw = makeWedge(model, "WingClaw" .. tostring(idx), Vector3.new(b * 0.11, b * 0.16, b * 0.36),
			CFrame.new(0, 0, 0), ivory, Enum.Material.Metal)
		table.insert(outerPieces, { part = wristClaw, relCF = CFrame.new(0, b * 0.08, -b * 0.24) * CFrame.Angles(math.rad(-24), 0, 0) })

		-- 4 Radiating Bone Spars from Wrist + Stretched Inter-Phalanx Webbing Triangles
		local wristOrigin = Vector3.new(0, 0, 0)
		local tip1 = Vector3.new(side * handLen * 1.04, b * 0.14, -handLen * 0.10)
		local tip2 = Vector3.new(side * handLen * 0.90, b * 0.04, handLen * 0.34)
		local tip3 = Vector3.new(side * handLen * 0.68, -b * 0.04, handLen * 0.62)
		local tipRoot = Vector3.new(-side * elbowLen * 0.28, -b * 0.08, w * 0.60)
		local sparTips = { tip1, tip2, tip3 }

		for fIdx, tipPos in ipairs(sparTips) do
			local len = tipPos.Magnitude
			local mid = tipPos * 0.5
			local spar = SculptUtil.makeOrganicPart(model, "WingFinger" .. tostring(idx) .. "_" .. tostring(fIdx),
				Vector3.new(b * (0.15 - fIdx * 0.02), b * (0.15 - fIdx * 0.02), len),
				CFrame.new(0, 0, 0), darkShade, Enum.Material.Metal, Enum.MeshType.Sphere, nil)
			table.insert(outerPieces, { part = spar, relCF = CFrame.lookAt(mid, tipPos) })

			if fIdx == 1 or (petKey == "void_dragon" and fIdx == 2) then
				local vein = SculptUtil.makeOrganicPart(model, "WingVein" .. tostring(idx) .. "_" .. tostring(fIdx),
					Vector3.new(b * 0.06, b * 0.07, len * 0.90),
					CFrame.new(0, 0, 0), accentCol, veinMat, Enum.MeshType.Sphere, nil)
				table.insert(outerPieces, { part = vein, relCF = CFrame.lookAt(mid + Vector3.new(0, b * 0.04, 0), tipPos + Vector3.new(0, b * 0.04, 0)) })
			end
		end

		SculptUtil.addTriangleParts(model, "OuterWeb1_" .. tostring(idx),
			wristOrigin, tip1, tip2, wingCol, memMat, memTrans, b * 0.045, outerPieces, CFrame.new())
		SculptUtil.addTriangleParts(model, "OuterWeb2_" .. tostring(idx),
			wristOrigin, tip2, tip3, membraneShade, memMat, memTrans, b * 0.045, outerPieces, CFrame.new())
		SculptUtil.addTriangleParts(model, "OuterWeb3_" .. tostring(idx),
			wristOrigin, tip3, tipRoot, wingCol, memMat, memTrans, b * 0.045, outerPieces, CFrame.new())

		table.insert(wings, {
			side = side,
			shoulderOffset = Vector3.new(side * shoulderOff.X, shoulderOff.Y, shoulderOff.Z),
			elbowOffset = Vector3.new(side * elbowLen, 0, 0),
			innerPieces = innerPieces,
			outerPieces = outerPieces,
		})
	end

	-- 8. Five-Segment Smooth Tapered Whip Tail Ending in Twin-Barbed Spade Blade + Luminous Ribbon Trail
	local tailSegs: { TailSegment } = {}
	for tIdx = 1, 5 do
		local ratio = 1 - (tIdx - 1) * 0.14
		local segParts: { ArticulatedPiece } = {}
		local segBody = SculptUtil.makeOrganicPart(model, "TailSeg" .. tostring(tIdx),
			Vector3.new(b * 0.50 * ratio, b * 0.46 * ratio, b * 0.72),
			CFrame.new(0, 0, 0),
			if tIdx == 5 then darkShade else bodyCol,
			scaleMat, Enum.MeshType.Sphere, nil)
		table.insert(segParts, { part = segBody, relCF = CFrame.new(0, 0, 0) })

		local fin = makeWedge(model, "TailSpine" .. tostring(tIdx),
			Vector3.new(b * 0.09, b * 0.30 * ratio, b * 0.36),
			CFrame.new(0, 0, 0), accentCol, veinMat)
		table.insert(segParts, { part = fin, relCF = CFrame.new(0, b * 0.25 * ratio, 0) })

		if tIdx == 5 then
			local spadeL = makeWedge(model, "TailSpadeL", Vector3.new(b * 0.08, b * 0.48, b * 0.78),
				CFrame.new(0, 0, 0), accentCol, Enum.Material.Metal)
			local spadeR = makeWedge(model, "TailSpadeR", Vector3.new(b * 0.08, b * 0.48, b * 0.78),
				CFrame.new(0, 0, 0), accentCol, Enum.Material.Metal)
			local core = SculptUtil.makeOrganicPart(model, "TailGem", Vector3.new(b * 0.24, b * 0.24, b * 0.24),
				CFrame.new(0, 0, 0), accentCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
			SculptUtil.attachTrail(core, Vector3.new(0, b * 0.09, 0), Vector3.new(0, -b * 0.09, 0), accentCol, 0.42)
			table.insert(segParts, {
				part = spadeL,
				relCF = CFrame.new(-b * 0.19, 0, b * 0.48) * CFrame.Angles(0, math.rad(160), math.rad(90)),
			})
			table.insert(segParts, {
				part = spadeR,
				relCF = CFrame.new(b * 0.19, 0, b * 0.48) * CFrame.Angles(0, math.rad(200), math.rad(-90)),
			})
			table.insert(segParts, { part = core, relCF = CFrame.new(0, 0, b * 0.36) })
		end

		table.insert(tailSegs, {
			distZ = b * (0.95 + (tIdx - 1) * 0.56),
			heightY = b * (0.04 + (tIdx - 1) * 0.03),
			parts = segParts,
		})
	end

	SculptUtil.addRimHighlight(model, accentCol, 0.45)
	return wings, tailSegs
end

-- Build bespoke non-dragon companions: Wolf (glacial frost wolf), Owl (armored raptor),
-- Griffin (lion-eagle hybrid), Phoenix (ember bird), Fairy (4-winged woodland sprite)
local function buildCompanionRig(model: Model, petKey: string, species: string, b: number, w: number, bodyCol: Color3, wingCol: Color3, accentCol: Color3, isAscended: boolean): ({ WingAssembly }, { TailSegment })
	local gold = GameConfig.Visual.gold
	local ivory = Color3.fromRGB(246, 240, 224)

	local torso = SculptUtil.makeOrganicPart(model, "Body", Vector3.new(b * 1.02, b * 0.96, b * 1.48),
		CFrame.new(0, b * 0.05, 0),
		bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil)
	model.PrimaryPart = torso
	model.WorldPivot = CFrame.new(0, 0, 0)

	if species == "fairy" then
		SculptUtil.makeOrganicPart(model, "BodyWaist", Vector3.new(b * 0.58, b * 0.78, b * 0.54),
			CFrame.new(0, b * 0.22, 0), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil)
		for pIdx = 1, 7 do
			local ang = (pIdx - 1) * (math.pi * 2 / 7)
			SculptUtil.makeOrganicPart(model, "PetalSkirt" .. tostring(pIdx), Vector3.new(b * 0.52, b * 0.76, b * 0.14),
				CFrame.new(math.cos(ang) * b * 0.34, -b * 0.30, math.sin(ang) * b * 0.34)
					* CFrame.Angles(math.rad(-26), -ang + math.rad(90), 0),
				if pIdx % 2 == 0 then wingCol else accentCol, Enum.Material.Glass, Enum.MeshType.Sphere, 0.18)
		end
		SculptUtil.makeOrganicPart(model, "Head", Vector3.new(b * 0.66, b * 0.68, b * 0.66),
			CFrame.new(0, b * 0.86, -b * 0.15), Color3.fromRGB(218, 236, 255), Enum.Material.SmoothPlastic, Enum.MeshType.Head, nil)
		for cIdx = 1, 8 do
			local ang = (cIdx - 1) * (math.pi * 2 / 8)
			local cr = b * 0.36
			SculptUtil.makeOrganicPart(model, "FaeCrown_" .. tostring(cIdx), Vector3.new(b * 0.28, b * 0.07, b * 0.07),
				CFrame.new(math.cos(ang) * cr, b * 1.32, -b * 0.15 + math.sin(ang) * cr) * CFrame.Angles(math.rad(10), -ang + math.rad(90), 0),
				accentCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
		end
		SculptUtil.attachTrail(torso, Vector3.new(0, b * 0.18, 0), Vector3.new(0, -b * 0.18, 0), accentCol, 0.38)
		for _, sx in ipairs({ -1, 1 }) do
			SculptUtil.makeOrganicPart(model, "FaeEye", Vector3.new(b * 0.13, b * 0.13, b * 0.13),
				CFrame.new(sx * b * 0.16, b * 0.88, -b * 0.44), accentCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
			addEyeCatchlight(model, "FaeEyeGlint", b, sx * b * 0.14, b * 0.91, -b * 0.50)
		end
	elseif species == "wolf" then
		-- Crystal Frost Fur Ruff via SculptUtil.buildCrystalSpire
		for rIdx = -2, 2 do
			SculptUtil.buildCrystalSpire(model, "FrostRuff" .. tostring(rIdx),
				CFrame.new(rIdx * b * 0.22, b * 0.24, -b * 0.72) * CFrame.Angles(math.rad(-35), rIdx * math.rad(16), rIdx * math.rad(-14)),
				b * 0.24, b * 0.62, wingCol, Enum.Material.Ice, 0.12)
		end
		SculptUtil.makeOrganicPart(model, "Head", Vector3.new(b * 0.82, b * 0.76, b * 0.90),
			CFrame.new(0, b * 0.65, -b * 1.05), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Head, nil)
		SculptUtil.makeOrganicPart(model, "WolfMuzzle", Vector3.new(b * 0.44, b * 0.36, b * 0.70),
			CFrame.new(0, b * 0.56, -b * 1.62), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil)
		SculptUtil.makeOrganicPart(model, "WolfNose", Vector3.new(b * 0.18, b * 0.13, b * 0.16),
			CFrame.new(0, b * 0.54, -b * 1.98), Color3.fromRGB(24, 34, 48), Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil)
		for _, sx in ipairs({ -1, 1 }) do
			makeWedge(model, "WolfEarOuter", Vector3.new(b * 0.2, b * 0.58, b * 0.26),
				CFrame.new(sx * b * 0.26, b * 1.15, -b * 0.92) * CFrame.Angles(math.rad(12), 0, -sx * math.rad(14)),
				bodyCol, Enum.Material.SmoothPlastic)
			makeWedge(model, "WolfEarInner", Vector3.new(b * 0.1, b * 0.40, b * 0.16),
				CFrame.new(sx * b * 0.26, b * 1.12, -b * 0.98) * CFrame.Angles(math.rad(12), 0, -sx * math.rad(14)),
				accentCol, Enum.Material.Neon)
			SculptUtil.makeOrganicPart(model, "WolfEye", Vector3.new(b * 0.14, b * 0.14, b * 0.18),
				CFrame.new(sx * b * 0.24, b * 0.72, -b * 1.44), accentCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
			addEyeCatchlight(model, "WolfEyeGlint", b, sx * b * 0.22, b * 0.75, -b * 1.52)
		end
	else
		-- Owl, Griffin, Phoenix: Contoured Breast Shield + Hooked Raptor Beak + Curved Horns/Crest
		SculptUtil.makeOrganicPart(model, "BreastPlume", Vector3.new(b * 0.86, b * 0.76, b * 0.62),
			CFrame.new(0, b * 0.08, -b * 0.60) * CFrame.Angles(math.rad(16), 0, 0),
			if species == "griffin" then gold else wingCol, Enum.Material.Fabric, Enum.MeshType.Sphere, nil)
		local headY, headZ = b * 0.78, -b * 1.05
		SculptUtil.makeOrganicPart(model, "Head", Vector3.new(b * 0.80, b * 0.78, b * 0.80),
			CFrame.new(0, headY, headZ), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Head, nil)
		makeWedge(model, "RaptorBeakUpper", Vector3.new(b * 0.24, b * 0.24, b * 0.46),
			CFrame.new(0, headY - b * 0.02, headZ - b * 0.54), gold, Enum.Material.Metal)
		makeWedge(model, "RaptorBeakHook", Vector3.new(b * 0.18, b * 0.18, b * 0.22),
			CFrame.new(0, headY - b * 0.14, headZ - b * 0.70) * CFrame.Angles(math.rad(110), 0, 0),
			gold, Enum.Material.Metal)
		SculptUtil.buildCurvedHorn(model, "CrestFeather",
			CFrame.new(0, headY + b * 0.36, headZ + b * 0.06) * CFrame.Angles(math.rad(-25), 0, 0),
			3, b * 0.14, b * 0.03, b * 0.34, -18, 0, accentCol, wingCol,
			if species == "phoenix" then Enum.Material.Neon else Enum.Material.Metal)
		for _, sx in ipairs({ -1, 1 }) do
			SculptUtil.makeOrganicPart(model, "RaptorEye", Vector3.new(b * 0.18, b * 0.18, b * 0.15),
				CFrame.new(sx * b * 0.24, headY + b * 0.08, headZ - b * 0.34),
				accentCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
			addEyeCatchlight(model, "RaptorEyeGlint", b,
				sx * b * 0.21, headY + b * 0.11, headZ - b * 0.42)
			if species == "owl" then
				makePart(model, "FacialDisc", Vector3.new(b * 0.36, b * 0.36, b * 0.10),
					CFrame.new(sx * b * 0.22, headY + b * 0.06, headZ - b * 0.29),
					wingCol, Enum.Material.Fabric, Enum.PartType.Cylinder)
				SculptUtil.buildCurvedHorn(model, "OwlHornTuft" .. tostring(sx),
					CFrame.new(sx * b * 0.30, headY + b * 0.34, headZ - b * 0.04) * CFrame.Angles(math.rad(-14), 0, sx * math.rad(-24)),
					3, b * 0.09, b * 0.02, b * 0.22, -16, sx * 8, bodyCol, accentCol, Enum.Material.Metal)
			end
		end
	end

	-- Four Articulated Legs on Wolf / Griffin (or Perched Raptor Talons on Owl/Phoenix)
	if species == "wolf" or species == "griffin" then
		for _, sx in ipairs({ -1, 1 }) do
			SculptUtil.makeOrganicPart(model, "FrontUpper", Vector3.new(b * 0.28, b * 0.62, b * 0.30),
				CFrame.new(sx * b * 0.40, -b * 0.34, -b * 0.48), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil)
			SculptUtil.makeOrganicPart(model, "FrontPaw", Vector3.new(b * 0.26, b * 0.18, b * 0.36),
				CFrame.new(sx * b * 0.40, -b * 0.64, -b * 0.58), ivory, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil)
			SculptUtil.makeOrganicPart(model, "BackUpper", Vector3.new(b * 0.32, b * 0.62, b * 0.36),
				CFrame.new(sx * b * 0.40, -b * 0.32, b * 0.48) * CFrame.Angles(math.rad(16), 0, 0), bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil)
			SculptUtil.makeOrganicPart(model, "BackPaw", Vector3.new(b * 0.26, b * 0.18, b * 0.36),
				CFrame.new(sx * b * 0.40, -b * 0.62, b * 0.42), ivory, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil)
		end
	elseif species == "owl" or species == "phoenix" then
		for _, sx in ipairs({ -1, 1 }) do
			SculptUtil.makeOrganicPart(model, "Leg", Vector3.new(b * 0.17, b * 0.48, b * 0.18),
				CFrame.new(sx * b * 0.24, -b * 0.44, 0), gold, Enum.Material.Metal, Enum.MeshType.Sphere, nil)
			makeWedge(model, "Talon", Vector3.new(b * 0.22, b * 0.12, b * 0.36),
				CFrame.new(sx * b * 0.24, -b * 0.66, -b * 0.08), gold, Enum.Material.Metal)
		end
	end

	if isAscended then
		for hIdx = 1, 8 do
			local ang = (hIdx - 1) * (math.pi * 2 / 8)
			local cr = b * 0.48
			SculptUtil.makeOrganicPart(model, "AscendedCrown_" .. tostring(hIdx), Vector3.new(b * 0.32, b * 0.07, b * 0.07),
				CFrame.new(math.cos(ang) * cr, b * 1.48, -b * 0.95 + math.sin(ang) * cr) * CFrame.Angles(0, -ang + math.rad(90), 0),
				accentCol, Enum.Material.Neon, Enum.MeshType.Sphere, nil)
		end
	end

	-- Watertight Triangular Butterfly Wings (Fairy) or Swept Layered Feather Pinions
	local wings: { WingAssembly } = {}
	local shoulderX = b * 0.42
	for idx, side in ipairs({ 1, -1 }) do
		local innerPieces: { ArticulatedPiece } = {}
		local outerPieces: { ArticulatedPiece } = {}

		if species == "fairy" then
			local o0 = Vector3.new(0, 0, 0)
			local uTop = Vector3.new(side * w * 0.82, b * 0.56, -b * 0.05)
			local uMid = Vector3.new(side * w * 0.92, b * 0.14, b * 0.46)
			local uLow = Vector3.new(side * w * 0.24, -b * 0.04, b * 0.42)
			SculptUtil.addTriangleParts(model, "FaeUpperA" .. tostring(idx), o0, uTop, uMid,
				wingCol, Enum.Material.Glass, 0.2, b * 0.04, innerPieces, CFrame.new())
			SculptUtil.addTriangleParts(model, "FaeUpperB" .. tostring(idx), o0, uMid, uLow,
				accentCol, Enum.Material.Neon, 0.34, b * 0.04, innerPieces, CFrame.new())

			local lOuter = Vector3.new(side * w * 0.36, -b * 0.36, b * 0.62)
			local lInner = Vector3.new(-side * w * 0.06, -b * 0.48, b * 0.50)
			SculptUtil.addTriangleParts(model, "FaeLower" .. tostring(idx), Vector3.new(-side * w * 0.22, 0, b * 0.14), lOuter, lInner,
				accentCol, Enum.Material.Glass, 0.24, b * 0.04, outerPieces, CFrame.new())
		else
			local primaryArm = SculptUtil.makeOrganicPart(model, "WingArm" .. tostring(idx),
				Vector3.new(w * 0.48, b * 0.20, b * 0.24), CFrame.new(0, 0, 0),
				bodyCol, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere, nil)
			table.insert(innerPieces, { part = primaryArm, relCF = CFrame.new(side * w * 0.22, 0, 0) })
			for f = 1, 4 do
				local fMat = if species == "wolf" then Enum.Material.Ice else Enum.Material.Fabric
				local feather = makeWedge(model, "InnerFeather" .. tostring(idx) .. "_" .. tostring(f),
					Vector3.new(b * 0.07, w * 0.38, w * 0.18), CFrame.new(0, 0, 0),
					if f == 1 then accentCol else wingCol, fMat)
				table.insert(innerPieces, {
					part = feather,
					relCF = CFrame.new(side * (w * 0.10 * f), -b * 0.02, w * 0.18)
						* CFrame.Angles(math.rad(90), side * math.rad(-8 - f * 5), side * math.rad(90)),
				})
			end
			for p = 1, 5 do
				local pLen = w * (0.76 - p * 0.08)
				local pinion = makeWedge(model, "Pinion" .. tostring(idx) .. "_" .. tostring(p),
					Vector3.new(b * 0.07, pLen, w * 0.14), CFrame.new(0, 0, 0),
					if p == 1 then accentCol else wingCol,
					if species == "phoenix" and p <= 2 then Enum.Material.Neon
						elseif species == "wolf" then Enum.Material.Ice
						else Enum.Material.Fabric)
				table.insert(outerPieces, {
					part = pinion,
					relCF = CFrame.new(side * pLen * 0.46, 0, (p - 1) * w * 0.09)
						* CFrame.Angles(math.rad(90), side * math.rad(-(p - 1) * 13), side * math.rad(90)),
				})
			end
		end

		table.insert(wings, {
			side = side,
			shoulderOffset = Vector3.new(side * shoulderX, b * 0.34, -b * 0.12),
			elbowOffset = Vector3.new(side * w * 0.42, 0, 0),
			innerPieces = innerPieces,
			outerPieces = outerPieces,
		})
	end

	-- Flowing Multi-Segment Tail / Phoenix Plumes / Wolf Crystal Brush
	local tailSegs: { TailSegment } = {}
	for tIdx = 1, 3 do
		local ratio = 1 - (tIdx - 1) * 0.16
		local segParts: { ArticulatedPiece } = {}
		if species == "phoenix" or species == "owl" then
			for _, fAng in ipairs({ -20, 0, 20 }) do
				local plume = makeWedge(model, "TailPlume" .. tostring(tIdx) .. "_" .. tostring(fAng),
					Vector3.new(b * 0.07, b * 0.78, b * 0.24), CFrame.new(0, 0, 0),
					if tIdx == 3 then accentCol else wingCol,
					if species == "phoenix" then Enum.Material.Neon else Enum.Material.Fabric)
				if species == "phoenix" and tIdx == 3 and fAng == 0 then
					SculptUtil.attachTrail(plume, Vector3.new(0, b * 0.25, 0), Vector3.new(0, -b * 0.25, 0), accentCol, 0.46)
				end
				table.insert(segParts, {
					part = plume,
					relCF = CFrame.Angles(math.rad(82), math.rad(fAng), 0),
				})
			end
		else
			local brush = SculptUtil.makeOrganicPart(model, "TailTuft" .. tostring(tIdx),
				Vector3.new(b * 0.40 * ratio, b * 0.44 * ratio, b * 0.68),
				CFrame.new(0, 0, 0),
				if tIdx == 3 then wingCol else bodyCol,
				if species == "wolf" then Enum.Material.Ice else Enum.Material.SmoothPlastic,
				Enum.MeshType.Sphere, nil)
			table.insert(segParts, { part = brush, relCF = CFrame.new(0, 0, 0) })
		end
		table.insert(tailSegs, {
			distZ = b * (0.72 + (tIdx - 1) * 0.55),
			heightY = b * (0.04 + (tIdx - 1) * 0.05),
			parts = segParts,
		})
	end

	SculptUtil.addRimHighlight(model, accentCol, 0.5)
	return wings, tailSegs
end

local function buildPetModel(ownerName: string, petKey: string, petLevel: number): (Model, { WingAssembly }, { TailSegment }, Part?)
	local petType = GameConfig.GetPetType(petKey)
	local scale = 1 + math.min(0.45, (petLevel - 1) * 0.009)
	local accentCol = petType.accentColor or GameConfig.Visual.gold

	local customPet = AssetLoader.TrySpawnModel("Pet_" .. petKey, AssetIds.Pets[petKey])
	local model: Model
	local wings: { WingAssembly } = {}
	local tailSegs: { TailSegment } = {}
	if customPet then
		model = customPet
		model.Name = "Pet_" .. ownerName
		model:SetAttribute("PetKey", petKey)
		for _, desc in ipairs(model:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Anchored = true
				desc.CanCollide = false
				desc.CanTouch = false
				desc.CanQuery = false
				desc.CastShadow = false
			end
		end
		model:ScaleTo(scale)
		local origin = CFrame.new(0, 0, 0)
		model:PivotTo(origin)

		-- Auto-rig named Wing_L / Wing_R and Tail / Tail_Spade nodes from exported .glb models
		for _, spec in ipairs({ { side = -1, name = "Wing_L" }, { side = 1, name = "Wing_R" } }) do
			local wp = model:FindFirstChild(spec.name, true)
			if wp and wp:IsA("BasePart") then
				local shoulderPos = Vector3.new(spec.side * wp.Size.X * 0.18, wp.Position.Y, wp.Position.Z)
				local shoulderCF = origin * CFrame.new(shoulderPos)
				table.insert(wings, {
					side = spec.side,
					shoulderOffset = shoulderPos,
					elbowOffset = Vector3.new(spec.side * wp.Size.X * 0.35, 0, 0),
					innerPieces = { { part = wp, relCF = shoulderCF:ToObjectSpace(wp.CFrame) } },
					outerPieces = {},
				})
			end
		end
		for idx, tailName in ipairs({ "Tail", "Tail_Spade" }) do
			local tp = model:FindFirstChild(tailName, true)
			if tp and tp:IsA("BasePart") then
				local segBase = origin * CFrame.new(0, tp.Position.Y, tp.Position.Z)
				table.insert(tailSegs, {
					distZ = tp.Position.Z,
					heightY = tp.Position.Y,
					parts = { { part = tp, relCF = segBase:ToObjectSpace(tp.CFrame) } },
				})
			end
		end
	else
		model = Instance.new("Model")
		model.Name = "Pet_" .. ownerName
		model:SetAttribute("PetKey", petKey)
		local b = petType.bodySize * scale
		local w = petType.wingSize * scale
		local species = petType.species or "dragon"
		local bodyCol = petType.bodyColor
		local wingCol = petType.wingColor
		local isAscended = (petKey == "void_dragon" or petLevel >= 15)

		if species == "dragon" then
			wings, tailSegs = buildDragonRig(model, petKey, b, w, bodyCol, wingCol, accentCol, isAscended)
		else
			wings, tailSegs = buildCompanionRig(model, petKey, species, b, w, bodyCol, wingCol, accentCol, isAscended)
		end
	end

	local orbitGem: Part? = nil
	if petLevel >= 5 or (petType.rarity ~= "Common" and petType.rarity ~= "Uncommon") then
		local gem = Instance.new("Part")
		gem.Name = "OrbitStarGem"
		gem.Size = Vector3.new(0.32, 0.32, 0.32)
		gem.Color = accentCol
		gem.Material = Enum.Material.Neon
		gem.Anchored = true
		gem.CanCollide = false
		gem.CanTouch = false
		gem.CanQuery = false
		gem.CastShadow = false
		gem.Parent = model
		orbitGem = gem
	end

	model.Parent = Workspace
	return model, wings, tailSegs, orbitGem
end

local function spawnPet(player: Player, petKey: string, newlyAdopted: string?)
	local old = pets[player]
	if old then
		old.model:Destroy()
		pets[player] = nil
	end
	local petType = GameConfig.GetPetType(petKey)
	if not petType then return end
	local lv = math.max(1, DataManager.GetPetLevel(player, petKey))
	local model, wings, tailSegs, orbitGem = buildPetModel(player.Name, petKey, lv)
	local happyAttr = player:GetAttribute("PetHappyTick")
	local happyNum = if type(happyAttr) == "number" then happyAttr else 0
	pets[player] = {
		owner = player,
		petKey = petKey,
		model = model,
		wings = wings,
		tailSegs = tailSegs,
		orbitGem = orbitGem,
		flapPhase = 0,
		celebrateUntil = os.clock() + 1.0,
		lastHappyTick = happyNum,
	}
	local rootPos = (function(): Vector3?
		local c = player.Character
		local r = if c then c:FindFirstChild("HumanoidRootPart") else nil
		return if r and r:IsA("BasePart") then r.Position else nil
	end)()
	if rootPos then
		spawnPetSummonVfx(rootPos + Vector3.new(0, 3.2, 0), petType.accentColor or petType.bodyColor)
	end
	pushPetState(player, newlyAdopted)
	notify(player, petType.name .. " (Lv." .. tostring(lv) .. ") is flying with you!", "Success")
end

local function despawnPet(player: Player)
	local pet = pets[player]
	if not pet then return end
	pet.model:Destroy()
	pets[player] = nil
end

local function getOwnerRoot(player: Player): Vector3?
	local char = player.Character
	if not char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return nil end
	return root.Position
end

local function onHeartbeat(dt: number)
	local now = os.clock()
	for player, pet in pairs(pets) do
		local rootPos = getOwnerRoot(player)
		if rootPos then
			local happyAttr = player:GetAttribute("PetHappyTick")
			if type(happyAttr) == "number" and happyAttr > pet.lastHappyTick then
				pet.lastHappyTick = happyAttr
				pet.celebrateUntil = now + 0.85
			end

			local celebrating = now < pet.celebrateUntil
			pet.flapPhase += dt * (if celebrating then 15.0 else 9.5)
			local petType = GameConfig.GetPetType(pet.petKey)
			local flap = math.sin(pet.flapPhase) * 0.55

			local angle = pet.flapPhase * 0.42
			local targetX = rootPos.X + math.cos(angle) * petType.orbitRadius
			local targetZ = rootPos.Z + math.sin(angle) * petType.orbitRadius
			local celebrateHop = if celebrating then math.abs(math.sin((pet.celebrateUntil - now) * math.pi * 2.2)) * 1.4 else 0
			local targetY = rootPos.Y + petType.flightHeight + math.sin(pet.flapPhase * 0.85) * 1.1 + celebrateHop
			local target = Vector3.new(targetX, targetY, targetZ)

			local currentPos = pet.model:GetPivot().Position
			local newPos = currentPos:Lerp(target, math.clamp(dt * petType.flightSpeed * 0.14, 0, 1))
			local heading = Vector3.new(-math.sin(angle), math.cos(pet.flapPhase * 0.85) * 0.08, math.cos(angle))
			local spinY = if celebrating then ((pet.celebrateUntil - now) * math.pi * 4) else 0
			local pivotCF = CFrame.lookAt(newPos, newPos + heading) * CFrame.Angles(0, spinY, 0)
			pet.model:PivotTo(pivotCF)

			-- Animate 2-joint wings smoothly (shoulder stroke + outer phalanx lag)
			for _, wing in ipairs(pet.wings) do
				local side = wing.side
				local innerAng = side * (math.rad(16) + flap * math.rad(36))
				local shoulderCF = pivotCF * CFrame.new(wing.shoulderOffset) * CFrame.Angles(0, 0, innerAng)
				for _, piece in ipairs(wing.innerPieces) do
					piece.part.CFrame = shoulderCF * piece.relCF
				end
				local outerLag = math.sin(pet.flapPhase - 0.55) * 0.55
				local outerAng = side * (outerLag * math.rad(34) - math.rad(10))
				local elbowCF = shoulderCF * CFrame.new(wing.elbowOffset) * CFrame.Angles(0, 0, outerAng)
				for _, piece in ipairs(wing.outerPieces) do
					piece.part.CFrame = elbowCF * piece.relCF
				end
			end

			-- Animate traveling S-wave across tail segments
			for tIdx, seg in ipairs(pet.tailSegs) do
				local sway = math.sin(pet.flapPhase * 0.9 - tIdx * 0.65) * 0.26 * tIdx
				local pitch = math.cos(pet.flapPhase * 0.9 - tIdx * 0.55) * 0.12
				local segCF = pivotCF
					* CFrame.new(sway, seg.heightY, seg.distZ)
					* CFrame.Angles(pitch, sway * 0.35, 0)
				for _, pRec in ipairs(seg.parts) do
					pRec.part.CFrame = segCF * pRec.relCF
				end
			end

			-- Animate orbiting starlight crystal around high-tier/Lv.5+ companions
			if pet.orbitGem then
				local oAng = now * 3.1
				local oR = math.max(2.0, petType.bodySize * 1.15)
				pet.orbitGem.CFrame = CFrame.new(newPos + Vector3.new(math.cos(oAng) * oR, math.sin(oAng * 1.7) * 0.45, math.sin(oAng) * oR))
					* CFrame.Angles(now * 2.2, now * 2.8, 0.78)
			end
		end
	end
end

local function onBuyPet(player: Player, petKey: string)
	local petType = GameConfig.GetPetType(petKey)
	if not petType then
		notify(player, "That pet is not available.", "Warning")
		return
	end
	if DataManager.HasPet(player, petKey) then
		notify(player, "You already own " .. petType.name .. ".", "Info")
		return
	end
	local data = DataManager.GetData(player)
	if not data then return end
	if data.coins < petType.cost then
		notify(player, "Need " .. tostring(petType.cost) .. " coins for " .. petType.name .. ".", "Warning")
		return
	end
	data.coins -= petType.cost
	DataManager.AddPet(player, petKey)
	DataManager.SetActivePet(player, petKey)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	spawnPet(player, petKey, petKey)
end

local function onUpgradePet(player: Player, requestedKey: any)
	local data = DataManager.GetData(player)
	if not data then return end
	local petKey = if type(requestedKey) == "string" then requestedKey else data.activePet
	if not petKey or not DataManager.HasPet(player, petKey) then
		notify(player, "Summon or select an owned pet first.", "Warning")
		return
	end
	local petType = GameConfig.GetPetType(petKey)
	if not petType then return end
	local curLv = DataManager.GetPetLevel(player, petKey)
	if curLv >= GameConfig.PetMaxLevel then
		notify(player, petType.name .. " is already MAX Lv." .. tostring(GameConfig.PetMaxLevel) .. "!", "Info")
		return
	end
	local upCost = math.floor((petType.cost * 0.32) * (1.16 ^ (curLv - 1)))
	if data.coins < upCost then
		notify(player, "Need " .. tostring(upCost) .. " coins to level up " .. petType.name .. ".", "Warning")
		return
	end
	data.coins -= upCost
	local nextLv = DataManager.UpgradePetLevel(player, petKey)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	if data.activePet == petKey then
		spawnPet(player, petKey)
	else
		pushPetState(player)
	end
	notify(player, petType.name .. " leveled up to Lv." .. tostring(nextLv or curLv + 1) .. "!", "Success")
end

local function onTogglePet(player: Player, requestedKey: any)
	local data = DataManager.GetData(player)
	if not data then return end
	local owned: { string } = {}
	for _, key in ipairs(GameConfig.PetShop) do
		if data.pets[key] then
			table.insert(owned, key)
		end
	end
	if #owned == 0 then
		notify(player, "Buy a Dragon or Animal companion from Pet Sanctuary!", "Warning")
		return
	end

	local nextKey: string? = nil
	if type(requestedKey) == "string" and requestedKey ~= "" then
		if DataManager.HasPet(player, requestedKey) then
			if data.activePet == requestedKey then
				nextKey = nil
			else
				nextKey = requestedKey
			end
		end
	else
		if data.activePet == nil then
			nextKey = owned[1]
		else
			local idx = table.find(owned, data.activePet)
			if not idx then
				nextKey = owned[1]
			elseif idx < #owned then
				nextKey = owned[idx + 1]
			else
				nextKey = nil
			end
		end
	end

	despawnPet(player)
	DataManager.SetActivePet(player, nextKey)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	if nextKey then
		spawnPet(player, nextKey)
	else
		pushPetState(player)
		notify(player, "Pet dismissed.", "Info")
	end
end

local function onPlayerAdded(player: Player)
	task.spawn(function()
		local deadline = os.clock() + 10
		while os.clock() < deadline and player.Parent == Players do
			local data = DataManager.GetData(player)
			if data then
				pushPetState(player)
				local active = DataManager.GetActivePet(player)
				if active then
					spawnPet(player, active)
				end
				return
			end
			task.wait(0.25)
		end
	end)
end

local function onPlayerRemoving(player: Player)
	despawnPet(player)
end

function PetManager.Init()
	if initialized then return end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()

	local buyEvent = RemoteManager.GetEvent("BuyPet")
	if buyEvent then buyEvent.OnServerEvent:Connect(onBuyPet) end
	local toggleEvent = RemoteManager.GetEvent("TogglePet")
	if toggleEvent then toggleEvent.OnServerEvent:Connect(onTogglePet) end
	local upgradeEvent = RemoteManager.GetEvent("UpgradePet")
	if upgradeEvent then upgradeEvent.OnServerEvent:Connect(onUpgradePet) end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end

	RunService.Heartbeat:Connect(onHeartbeat)
	print("[CoOp] PetManager: sculpted 3D Dragons & Companions ready (Lv.1..50 MAX)")
end

local ok, e = pcall(PetManager.Init)
if not ok then
	warn("[CoOp] PetManager.Init threw: " .. tostring(e))
end
return PetManager
