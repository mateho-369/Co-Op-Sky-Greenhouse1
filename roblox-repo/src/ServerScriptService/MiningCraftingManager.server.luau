--!strict
-- ServerScriptService/MiningCraftingManager.server.luau
-- Builds the 3D West Sky Mining Quarry & Blacksmith Forge Island, manages
-- tiered multi-part Crystal/Ore nodes with real-time HP bars and respawns,
-- and handles Mining, Ore Selling, and Blacksmith Crafting (Consumables + Relics).

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local SculptUtil = require(script.Parent:WaitForChild("SculptUtil"))

local MiningCraftingManager = {}

type OreNodeRecord = {
	id: string,
	oreKey: string,
	model: Model,
	boulder: Part,
	crystals: { BasePart },
	hpBarFill: Frame,
	hpText: TextLabel,
	prompt: ProximityPrompt,
	hp: number,
	maxHp: number,
	active: boolean,
}

local nodes: { [string]: OreNodeRecord } = {}
local mineCooldown: { [Player]: number } = {}
local quarryFolder: Folder?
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

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	shape: Enum.PartType?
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
	p.Parent = parent
	return p
end

local function updateNodeVisual(node: OreNodeRecord)
	local oreCfg = GameConfig.Ores[node.oreKey]
	local frac = math.clamp(node.hp / math.max(1, node.maxHp), 0, 1)
	node.hpBarFill.Size = UDim2.fromScale(frac, 1)
	node.hpText.Text = if node.active
		then (oreCfg.icon .. " " .. oreCfg.name .. " (" .. tostring(math.ceil(node.hp)) .. "/" .. tostring(node.maxHp) .. ")")
		else (oreCfg.name .. " · Respawning...")
	node.boulder.Transparency = if node.active then 0 else 0.75
	node.boulder.CanCollide = node.active
	node.prompt.Enabled = node.active
	node.model:SetAttribute("Active", node.active)
	node.model:SetAttribute("HP", node.hp)
	for _, cr in ipairs(node.crystals) do
		cr.Transparency = if node.active then 0.08 else 1
	end
end

local function spawnHitSparks(pos: Vector3, color: Color3)
	for i = 1, 5 do
		local spark = Instance.new("Part")
		spark.Name = "MineSpark"
		spark.Shape = Enum.PartType.Ball
		spark.Size = Vector3.new(0.35, 0.35, 0.35)
		spark.Position = pos + Vector3.new((math.random() - 0.5) * 2.5, math.random() * 2 + 1, (math.random() - 0.5) * 2.5)
		spark.Material = Enum.Material.Neon
		spark.Color = color
		spark.Anchored = true
		spark.CanCollide = false
		spark.Parent = Workspace
		Debris:AddItem(spark, 0.35)
	end
end

local function createOreNode(parent: Instance, id: string, oreKey: string, pos: Vector3)
	local oreCfg = GameConfig.Ores[oreKey]
	if not oreCfg then return end

	local model = Instance.new("Model")
	model.Name = id
	model:SetAttribute("IsOreNode", true)
	model:SetAttribute("OreKey", oreKey)
	model:SetAttribute("NodeId", id)
	model:SetAttribute("MaxHP", oreCfg.hp)
	model:SetAttribute("HP", oreCfg.hp)
	model:SetAttribute("Active", true)

	local baseYaw = math.rad(math.random(0, 360))
	local boulder = makePart(model, "Boulder", Vector3.new(4.8, 2.2, 4.8),
		CFrame.new(pos + Vector3.new(0, 1.1, 0)) * CFrame.Angles(0, baseYaw, 0),
		Color3.fromRGB(58, 64, 78), Enum.Material.Basalt, true)
	-- Sloped rock buttresses framing the crystal vein seam
	for b = 1, 3 do
		local bAng = baseYaw + (b - 1) * (math.pi * 2 / 3)
		local buttress = Instance.new("WedgePart")
		buttress.Name = "RockButtress" .. tostring(b)
		buttress.Size = Vector3.new(2.2, 1.8, 2.2)
		buttress.CFrame = CFrame.new(pos + Vector3.new(math.cos(bAng) * 1.75, 1.4, math.sin(bAng) * 1.75))
			* CFrame.Angles(0, -bAng + math.rad(90), 0)
		buttress.Color = Color3.fromRGB(48, 54, 68)
		buttress.Material = Enum.Material.Slate
		buttress.Anchored = true
		buttress.CanCollide = false
		buttress.Parent = model
	end

	local crystals: { BasePart } = {}
	-- 6 pointed cylindrical + CornerWedgePart pyramidal crystal spires
	for i = 1, 6 do
		local ang = baseYaw + (i - 1) * (math.pi / 3) + 0.25
		local isCenter = (i == 1)
		local radius = if isCenter then 0.22 else 1.25
		local height = if isCenter then 3.8 else (1.9 + (i % 3) * 0.65)
		local width = if isCenter then 1.22 else 0.84
		local tilt = if isCenter then 0.08 else math.rad(20 + (i % 2) * 12)
		local crCF = CFrame.new(pos + Vector3.new(math.cos(ang) * radius, 1.85, math.sin(ang) * radius))
			* CFrame.Angles(tilt * math.cos(ang), ang, tilt * math.sin(ang))
		SculptUtil.buildCrystalSpire(model, "Crystal" .. tostring(i),
			crCF, width, height, oreCfg.color, if i % 2 == 0 then Enum.Material.Neon else Enum.Material.Glass, 0.08)
	end
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") and string.sub(desc.Name, 1, 7) == "Crystal" then
			table.insert(crystals, desc)
		end
	end

	local mist = Instance.new("ParticleEmitter", boulder)
	mist.Color = ColorSequence.new(oreCfg.color, Color3.new(1, 1, 1))
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
	mist.Rate = 5
	mist.Lifetime = NumberRange.new(0.8, 1.5)
	mist.Speed = NumberRange.new(0.6, 1.6)
	mist.LightEmission = 0.85

	local seamLight = Instance.new("PointLight")
	seamLight.Color = oreCfg.color
	seamLight.Brightness = 1.2
	seamLight.Range = 13
	seamLight.Shadows = false
	seamLight.Parent = boulder
	SculptUtil.addRimHighlight(model, oreCfg.color, 0.45)

	local bb = Instance.new("BillboardGui")
	bb.Name = "OreHUD"
	bb.MaxDistance = 42
	bb.Size = UDim2.fromOffset(170, 42)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 5.6, 0)
	bb.Parent = boulder

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(16, 22, 30)
	bg.BackgroundTransparency = 0.14
	bg.Parent = bb
	Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 9)
	local stroke = Instance.new("UIStroke", bg)
	stroke.Color = oreCfg.color
	stroke.Thickness = 1.6

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = oreCfg.color
	fill.BackgroundTransparency = 0.35
	fill.Parent = bg
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 9)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = Color3.fromRGB(252, 250, 245)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 12
	lbl.ZIndex = 2
	lbl.Parent = bg

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Mine " .. oreCfg.name
	prompt.ObjectText = "Pickaxe Tier " .. tostring(oreCfg.minTier) .. "+"
	prompt.MaxActivationDistance = 14
	prompt.HoldDuration = 0
	prompt.Parent = boulder

	model.PrimaryPart = boulder
	model.Parent = parent

	local record: OreNodeRecord = {
		id = id,
		oreKey = oreKey,
		model = model,
		boulder = boulder,
		crystals = crystals,
		hpBarFill = fill,
		hpText = lbl,
		prompt = prompt,
		hp = oreCfg.hp,
		maxHp = oreCfg.hp,
		active = true,
	}
	nodes[id] = record
	updateNodeVisual(record)

	prompt.Triggered:Connect(function(player: Player)
		MiningCraftingManager.MineOre(player, id)
	end)
end

local function buildQuarryWorld()
	local existing = Workspace:FindFirstChild("MiningQuarry")
	if existing then existing:Destroy() end

	local folder = Instance.new("Folder")
	folder.Name = "MiningQuarry"
	folder.Parent = Workspace
	quarryFolder = folder

	local qc = GameConfig.World.quarryCenter
	local topY = qc.Y + 3 -- qc.Y = 48 -> topY = 51 (matches main island top)
	local islandTopY = GameConfig.World.islandTopY

	-- Connecting Stone Quarry Bridge from Main Island West Edge (-60, Z=-42) to Quarry (-129, Z=-42)
	local bridgeLen = 72
	local bridgeCenter = Vector3.new(-94.5, islandTopY - 0.15, -42)
	makePart(folder, "QuarryBridgeDeck", Vector3.new(bridgeLen, 0.7, 7.6),
		CFrame.new(bridgeCenter), Color3.fromRGB(98, 102, 114), Enum.Material.Cobblestone, true)
	for _, zOff in ipairs({ -3.6, 3.6 }) do
		makePart(folder, "QuarryBridgeCurb", Vector3.new(bridgeLen, 1.0, 0.55),
			CFrame.new(bridgeCenter + Vector3.new(0, 0.65, zOff)), GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
	end
	for x = -122, -66, 14 do
		for _, zOff in ipairs({ -3.6, 3.6 }) do
			makePart(folder, "BridgePost", Vector3.new(0.55, 2.8, 0.55),
				CFrame.new(x, islandTopY + 1.4, -42 + zOff), GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
			makePart(folder, "BridgeLantern", Vector3.new(0.7, 0.7, 0.7),
				CFrame.new(x, islandTopY + 3.0, -42 + zOff), Color3.fromRGB(255, 198, 96), Enum.Material.Neon, false, Enum.PartType.Ball)
		end
	end

	-- Main Quarry Floating Island
	makePart(folder, "QuarryPlatform", Vector3.new(52, 6, 52),
		CFrame.new(qc), Color3.fromRGB(84, 88, 98), Enum.Material.Slate, true)
	makePart(folder, "QuarryUnderRock", Vector3.new(42, 6, 42),
		CFrame.new(qc - Vector3.new(0, 5.5, 0)), Color3.fromRGB(56, 58, 66), Enum.Material.Basalt, false)
	SculptUtil.buildCrystalSpire(folder, "QuarryCrystalSpire",
		CFrame.new(qc - Vector3.new(0, 7.5, 0)) * CFrame.Angles(math.rad(180), math.rad(45), 0),
		6.5, 13.5, Color3.fromRGB(118, 224, 255), Enum.Material.Neon, 0.08)

	-- Blacksmith Crafting Forge & Sculpted Horn Anvil at North-East corner of Quarry
	local forgePos = Vector3.new(qc.X + 14, topY, qc.Z - 15)
	makePart(folder, "ForgeFloor", Vector3.new(12, 0.4, 10), CFrame.new(forgePos + Vector3.new(0, 0.2, 0)),
		Color3.fromRGB(62, 62, 68), Enum.Material.Cobblestone, true)
	makePart(folder, "ForgeHearth", Vector3.new(4.2, 3.4, 3.2), CFrame.new(forgePos + Vector3.new(-2.8, 1.7, -2.5)),
		Color3.fromRGB(92, 54, 48), Enum.Material.Brick, true)
	local hood = Instance.new("WedgePart")
	hood.Name = "ForgeHood"
	hood.Size = Vector3.new(4.0, 2.0, 3.0)
	hood.CFrame = CFrame.new(forgePos + Vector3.new(-2.8, 4.4, -2.5))
	hood.Color = Color3.fromRGB(54, 44, 46)
	hood.Material = Enum.Material.Metal
	hood.Anchored = true
	hood.CanCollide = false
	hood.Parent = folder
	makePart(folder, "ForgeChimney", Vector3.new(2.0, 4.4, 2.0), CFrame.new(forgePos + Vector3.new(-2.8, 6.2, -2.5)),
		Color3.fromRGB(68, 44, 42), Enum.Material.Brick, true)
	local embers = makePart(folder, "ForgeEmbers", Vector3.new(2.4, 1.1, 1.4), CFrame.new(forgePos + Vector3.new(-2.8, 1.0, -1.2)),
		Color3.fromRGB(255, 132, 42), Enum.Material.Neon, false)
	local forgeSparks = Instance.new("ParticleEmitter", embers)
	forgeSparks.Color = ColorSequence.new(Color3.fromRGB(255, 224, 98), Color3.fromRGB(255, 76, 28))
	forgeSparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0) })
	forgeSparks.Rate = 18
	forgeSparks.Lifetime = NumberRange.new(0.5, 1.1)
	forgeSparks.Speed = NumberRange.new(2.2, 4.6)
	forgeSparks.LightEmission = 0.92
	local forgeLight = Instance.new("PointLight", embers)
	forgeLight.Color = Color3.fromRGB(255, 148, 64)
	forgeLight.Brightness = 1.7
	forgeLight.Range = 22
	local anvil = makePart(folder, "BlacksmithAnvil", Vector3.new(2.4, 1.2, 1.4),
		CFrame.new(forgePos + Vector3.new(2.2, 0.6, 0.4)), Color3.fromRGB(40, 44, 52), Enum.Material.Metal, true)
	makePart(folder, "AnvilFace", Vector3.new(2.8, 0.65, 1.3),
		CFrame.new(forgePos + Vector3.new(2.2, 1.45, 0.4)), Color3.fromRGB(72, 78, 92), Enum.Material.Metal, true)
	local horn = Instance.new("WedgePart")
	horn.Name = "AnvilHorn"
	horn.Size = Vector3.new(1.1, 0.6, 1.4)
	horn.CFrame = CFrame.new(forgePos + Vector3.new(4.1, 1.45, 0.4)) * CFrame.Angles(0, math.rad(-90), 0)
	horn.Color = Color3.fromRGB(72, 78, 92)
	horn.Material = Enum.Material.Metal
	horn.Anchored = true
	horn.CanCollide = false
	horn.Parent = folder
	-- Water Quench Barrel
	makePart(folder, "QuenchBarrel", Vector3.new(1.8, 2.0, 1.8),
		CFrame.new(forgePos + Vector3.new(4.5, 1.0, -2.2)) * CFrame.Angles(0, 0, math.rad(90)),
		GameConfig.Visual.woodDark, Enum.Material.WoodPlanks, true, Enum.PartType.Cylinder)
	makePart(folder, "QuenchWater", Vector3.new(0.2, 1.5, 1.5),
		CFrame.new(forgePos + Vector3.new(4.5, 1.85, -2.2)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(96, 198, 255), Enum.Material.Glass, false, Enum.PartType.Cylinder)

	local forgePrompt = Instance.new("ProximityPrompt")
	forgePrompt.ActionText = "Blacksmith Forge"
	forgePrompt.ObjectText = "Sell Ores & Craft Relics"
	forgePrompt.MaxActivationDistance = 14
	forgePrompt.HoldDuration = 0
	forgePrompt.Parent = anvil
	forgePrompt.Triggered:Connect(function(player: Player)
		local openEv = RemoteManager.GetEvent("OpenShop")
		if openEv then
			openEv:FireClient(player, "Forge")
		end
	end)

	-- Quarry Signboard
	makePart(folder, "QuarrySignPost", Vector3.new(0.6, 4.2, 0.6),
		CFrame.new(qc.X + 20, topY + 2.1, qc.Z + 8), GameConfig.Visual.woodDark, Enum.Material.Wood, true)
	local signPart = makePart(folder, "QuarrySignBoard", Vector3.new(9, 2.5, 0.5),
		CFrame.new(qc.X + 20, topY + 4.8, qc.Z + 8), Color3.fromRGB(20, 26, 36), Enum.Material.Slate, false)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local sg = Instance.new("SurfaceGui", signPart)
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 42
		local l = Instance.new("TextLabel", sg)
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundColor3 = Color3.fromRGB(20, 26, 36)
		l.Text = "⛏ SKY QUARRY & FORGE\nMine Crystals · Craft Pro Relics"
		l.TextColor3 = Color3.fromRGB(255, 224, 128)
		l.Font = Enum.Font.GothamBold
		l.TextScaled = true
	end

	-- 12 Tiered Ore Nodes placed across the Quarry plateau
	local placements = {
		{ id = "Node_Copper1", key = "SkyCopper", off = Vector3.new(12, 0, 14) },
		{ id = "Node_Copper2", key = "SkyCopper", off = Vector3.new(4, 0, 17) },
		{ id = "Node_Sun1", key = "Sunstone", off = Vector3.new(-6, 0, 15) },
		{ id = "Node_Sun2", key = "Sunstone", off = Vector3.new(-16, 0, 12) },
		{ id = "Node_Star1", key = "StarCrystal", off = Vector3.new(0, 0, 4) },
		{ id = "Node_Star2", key = "StarCrystal", off = Vector3.new(-10, 0, 2) },
		{ id = "Node_Mith1", key = "AzureMithril", off = Vector3.new(-18, 0, -4) },
		{ id = "Node_Mith2", key = "AzureMithril", off = Vector3.new(-6, 0, -10) },
		{ id = "Node_Void1", key = "VoidObsidian", off = Vector3.new(-18, 0, -16) },
		{ id = "Node_Void2", key = "VoidObsidian", off = Vector3.new(-4, 0, -18) },
		{ id = "Node_Aeth1", key = "Aetherium", off = Vector3.new(-14, 0, -20) },
		{ id = "Node_Aeth2", key = "Aetherium", off = Vector3.new(2, 0, -18) },
	}
	for _, p in ipairs(placements) do
		createOreNode(folder, p.id, p.key, Vector3.new(qc.X + p.off.X, topY, qc.Z + p.off.Z))
	end
end

function MiningCraftingManager.MineOre(player: Player, nodeId: any)
	if type(nodeId) ~= "string" then return end
	local node = nodes[nodeId]
	if not node or not node.active then return end

	local now = Workspace:GetServerTimeNow()
	if (mineCooldown[player] or 0) > now then return end
	mineCooldown[player] = now + 0.3

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return end
	if (root.Position - node.boulder.Position).Magnitude > 22 then
		notify(player, "Move closer to the ore vein to mine it!", "Warning")
		return
	end

	local data = DataManager.GetData(player)
	if not data then return end
	local oreCfg = GameConfig.Ores[node.oreKey]
	if not oreCfg then return end

	if data.pickaxeLevel < oreCfg.minTier then
		notify(player, "Requires Pickaxe Tier " .. tostring(oreCfg.minTier) .. "+ (" .. oreCfg.name .. ")!", "Warning")
		return
	end

	local bonuses = DataManager.GetPlayerPowerBonuses(player)
	local pickDmg = GameConfig.GetPickaxeDamage(data.pickaxeLevel) * bonuses.miningMult
	local isCrit = math.random() < (0.15 + bonuses.luckBonus * 0.5)
	local dmg = math.max(1, math.floor(pickDmg * (if isCrit then 1.8 else 1)))

	node.hp = math.max(0, node.hp - dmg)
	spawnHitSparks(node.boulder.Position, oreCfg.color)

	if node.hp <= 0 then
		node.active = false
		updateNodeVisual(node)

		local yield = if isCrit then 2 else 1
		local rebirthMult = DataManager.GetRebirthMultiplier(data)
		local coinGain = math.floor(oreCfg.coinValue * bonuses.coinMult * rebirthMult)
		DataManager.AddCoins(player, coinGain)
		DataManager.AddOre(player, node.oreKey, yield)
		data.oresMined += 1
		DataManager.NotifyChanged(player)
		DataManager.SavePlayer(player)

		notify(player, oreCfg.icon .. " Mined +" .. tostring(yield) .. " " .. oreCfg.name .. " & +" .. tostring(coinGain) .. "c!", "Success")

		task.delay(oreCfg.respawnSeconds, function()
			if node.model.Parent then
				node.hp = node.maxHp
				node.active = true
				updateNodeVisual(node)
			end
		end)
	else
		updateNodeVisual(node)
	end
end

local function onSellOre(player: Player, oreKey: any, amount: any)
	local data = DataManager.GetData(player)
	if not data then return end
	local bonuses = DataManager.GetPlayerPowerBonuses(player)
	local rebirthMult = DataManager.GetRebirthMultiplier(data)

	if oreKey == "ALL" then
		local totalCoins = 0
		local totalQty = 0
		for _, k in ipairs(GameConfig.OreList) do
			local qty = data.ores[k] or 0
			local oreCfg = GameConfig.Ores[k]
			if qty > 0 and oreCfg then
				totalCoins += math.floor(oreCfg.coinValue * qty * bonuses.coinMult * rebirthMult)
				totalQty += qty
				data.ores[k] = nil
			end
		end
		if totalQty <= 0 then
			notify(player, "Your Ore Satchel is empty.", "Info")
			return
		end
		DataManager.AddCoins(player, totalCoins)
		DataManager.NotifyChanged(player)
		DataManager.SavePlayer(player)
		notify(player, "Sold " .. tostring(totalQty) .. " ores for +" .. tostring(totalCoins) .. "c!", "Success")
		return
	end

	if type(oreKey) ~= "string" or not GameConfig.Ores[oreKey] then return end
	local oreCfg = GameConfig.Ores[oreKey]
	local have = data.ores[oreKey] or 0
	if have <= 0 then
		notify(player, "You don't have any " .. oreCfg.name .. ".", "Warning")
		return
	end
	local qty = if amount == "all" then have else math.clamp(math.floor(tonumber(amount) or 1), 1, have)
	if not DataManager.RemoveOre(player, oreKey, qty) then return end

	local payout = math.floor(oreCfg.coinValue * qty * bonuses.coinMult * rebirthMult)
	DataManager.AddCoins(player, payout)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	notify(player, "Sold " .. tostring(qty) .. "× " .. oreCfg.name .. " for +" .. tostring(payout) .. "c!", "Success")
end

local function onCraftItem(player: Player, recipeKey: any)
	if type(recipeKey) ~= "string" then return end
	local recipe = GameConfig.CraftRecipes[recipeKey]
	if not recipe then return end
	local data = DataManager.GetData(player)
	if not data then return end

	if recipe.kind == "relic" and data.equippedRelics[recipeKey] then
		notify(player, recipe.name .. " is already crafted & permanently equipped!", "Info")
		return
	end

	if recipeKey == "PetFeastCore" then
		local petKey = data.activePet
		if not petKey or not data.pets[petKey] then
			notify(player, "Summon a Pet before crafting a Mythic Pet Core!", "Warning")
			return
		end
		if DataManager.GetPetLevel(player, petKey) >= GameConfig.PetMaxLevel then
			notify(player, "Your active Pet is already MAX Lv." .. tostring(GameConfig.PetMaxLevel) .. "!", "Info")
			return
		end
	end

	if data.coins < recipe.costCoins then
		notify(player, "Need " .. tostring(recipe.costCoins) .. " coins to craft " .. recipe.name .. ".", "Warning")
		return
	end

	for oreKey, reqQty in pairs(recipe.ingredients) do
		if (data.ores[oreKey] or 0) < reqQty then
			local oreCfg = GameConfig.Ores[oreKey]
			local name = if oreCfg then oreCfg.name else oreKey
			notify(player, "Need " .. tostring(reqQty) .. "× " .. name .. "!", "Warning")
			return
		end
	end

	-- Deduct coins + ingredients
	data.coins -= recipe.costCoins
	data.craftedItems += 1
	for oreKey, reqQty in pairs(recipe.ingredients) do
		DataManager.RemoveOre(player, oreKey, reqQty)
	end

	if recipe.kind == "relic" then
		data.equippedRelics[recipeKey] = true
		DataManager.NotifyChanged(player)
		DataManager.SavePlayer(player)
		notify(player, recipe.icon .. " Forged & Equipped " .. recipe.name .. "!", "Success")
	elseif recipeKey == "GrowthElixir" then
		local surgeEv = script.Parent:FindFirstChild("SurgeCropsBindable")
		if surgeEv and surgeEv:IsA("BindableEvent") then
			surgeEv:Fire(0.60)
		end
		DataManager.NotifyChanged(player)
		DataManager.SavePlayer(player)
		notify(player, "🧪 Botanical Growth Elixir surged every Sky Plot by +60%!", "Success")
	elseif recipeKey == "PetFeastCore" then
		local petKey = data.activePet
		if petKey then
			local nextLv = DataManager.UpgradePetLevel(player, petKey)
			DataManager.NotifyChanged(player)
			DataManager.SavePlayer(player)
			notify(player, "🍖 Mythic Pet Core raised your Pet to Lv." .. tostring(nextLv or 1) .. "!", "Success")
		end
	end
end

function MiningCraftingManager.Init()
	if initialized then return end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()

	buildQuarryWorld()

	local mineEv = RemoteManager.GetEvent("MineOre")
	if mineEv then
		mineEv.OnServerEvent:Connect(function(player: Player, nodeId: any)
			MiningCraftingManager.MineOre(player, nodeId)
		end)
	end
	local sellEv = RemoteManager.GetEvent("SellOre")
	if sellEv then sellEv.OnServerEvent:Connect(onSellOre) end
	local craftEv = RemoteManager.GetEvent("CraftItem")
	if craftEv then craftEv.OnServerEvent:Connect(onCraftItem) end

	print("[CoOp] MiningCraftingManager: Sky Quarry & Blacksmith Forge ready")
end

local ok, e = pcall(MiningCraftingManager.Init)
if not ok then
	warn("[CoOp] MiningCraftingManager.Init threw: " .. tostring(e))
end
return MiningCraftingManager
