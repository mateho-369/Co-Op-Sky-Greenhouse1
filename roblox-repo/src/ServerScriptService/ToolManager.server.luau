--!strict
-- ServerScriptService/ToolManager.server.luau
-- Equippable, rank-sculpted 3D Backpack Tools for all 4 lines:
--   1) Watering Can   2) Harvest Basket   3) Sky Pickaxe   4) Celestial Blade
-- Visually scales material, Neon core runes, PointLight, and Sparkles across Ranks 1..25.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local AssetIds = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("AssetIds"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local AssetLoader = require(script.Parent:WaitForChild("AssetLoader"))

DataManager.Init()

type TierStyle = {
	primary: Color3,
	accent: Color3,
	glow: Color3,
	mat: Enum.Material,
}

local RANK_STYLES: { TierStyle } = {
	{ primary = Color3.fromRGB(134, 92, 54), accent = Color3.fromRGB(178, 128, 76), glow = Color3.fromRGB(120, 210, 255), mat = Enum.Material.Wood }, -- 1 Wood
	{ primary = Color3.fromRGB(196, 114, 68), accent = Color3.fromRGB(238, 166, 108), glow = Color3.fromRGB(255, 178, 96), mat = Enum.Material.Metal }, -- 2 Copper
	{ primary = Color3.fromRGB(174, 128, 66), accent = Color3.fromRGB(224, 182, 104), glow = Color3.fromRGB(255, 206, 112), mat = Enum.Material.Metal }, -- 3 Bronze
	{ primary = Color3.fromRGB(148, 156, 168), accent = Color3.fromRGB(204, 212, 224), glow = Color3.fromRGB(180, 218, 255), mat = Enum.Material.Metal }, -- 4 Iron
	{ primary = Color3.fromRGB(112, 124, 142), accent = Color3.fromRGB(192, 206, 226), glow = Color3.fromRGB(140, 214, 255), mat = Enum.Material.Metal }, -- 5 Steel
	{ primary = Color3.fromRGB(208, 218, 232), accent = Color3.fromRGB(246, 250, 255), glow = Color3.fromRGB(188, 238, 255), mat = Enum.Material.Metal }, -- 6 Silver
	{ primary = Color3.fromRGB(232, 184, 58), accent = Color3.fromRGB(255, 228, 128), glow = Color3.fromRGB(255, 216, 92), mat = Enum.Material.Metal }, -- 7 Gold
	{ primary = Color3.fromRGB(218, 232, 246), accent = Color3.fromRGB(152, 216, 255), glow = Color3.fromRGB(172, 236, 255), mat = Enum.Material.Metal }, -- 8 Platinum
	{ primary = Color3.fromRGB(54, 110, 216), accent = Color3.fromRGB(132, 198, 255), glow = Color3.fromRGB(98, 192, 255), mat = Enum.Material.Metal }, -- 9 Cobalt
	{ primary = Color3.fromRGB(42, 92, 212), accent = Color3.fromRGB(118, 216, 255), glow = Color3.fromRGB(92, 228, 255), mat = Enum.Material.Glass }, -- 10 Sapphire
	{ primary = Color3.fromRGB(42, 168, 92), accent = Color3.fromRGB(144, 246, 174), glow = Color3.fromRGB(108, 255, 164), mat = Enum.Material.Glass }, -- 11 Emerald
	{ primary = Color3.fromRGB(198, 42, 62), accent = Color3.fromRGB(255, 138, 152), glow = Color3.fromRGB(255, 92, 118), mat = Enum.Material.Glass }, -- 12 Ruby
	{ primary = Color3.fromRGB(36, 30, 52), accent = Color3.fromRGB(158, 92, 248), glow = Color3.fromRGB(184, 118, 255), mat = Enum.Material.Slate }, -- 13 Obsidian
	{ primary = Color3.fromRGB(84, 176, 236), accent = Color3.fromRGB(212, 246, 255), glow = Color3.fromRGB(136, 242, 255), mat = Enum.Material.Metal }, -- 14 Mithril
	{ primary = Color3.fromRGB(246, 224, 112), accent = Color3.fromRGB(255, 250, 210), glow = Color3.fromRGB(255, 236, 128), mat = Enum.Material.Metal }, -- 15 Starlight
	{ primary = Color3.fromRGB(248, 146, 42), accent = Color3.fromRGB(255, 226, 98), glow = Color3.fromRGB(255, 178, 64), mat = Enum.Material.Metal }, -- 16 Solar
	{ primary = Color3.fromRGB(142, 178, 248), accent = Color3.fromRGB(232, 242, 255), glow = Color3.fromRGB(182, 222, 255), mat = Enum.Material.Glass }, -- 17 Lunar
	{ primary = Color3.fromRGB(48, 34, 68), accent = Color3.fromRGB(255, 168, 72), glow = Color3.fromRGB(255, 142, 54), mat = Enum.Material.Metal }, -- 18 Eclipse
	{ primary = Color3.fromRGB(122, 232, 255), accent = Color3.fromRGB(238, 252, 255), glow = Color3.fromRGB(140, 248, 255), mat = Enum.Material.Glass }, -- 19 Crystal
	{ primary = Color3.fromRGB(168, 28, 42), accent = Color3.fromRGB(255, 198, 76), glow = Color3.fromRGB(255, 118, 44), mat = Enum.Material.Metal }, -- 20 Dragonic
	{ primary = Color3.fromRGB(228, 206, 128), accent = Color3.fromRGB(148, 238, 255), glow = Color3.fromRGB(168, 246, 255), mat = Enum.Material.Metal }, -- 21 Celestial
	{ primary = Color3.fromRGB(98, 126, 252), accent = Color3.fromRGB(232, 168, 255), glow = Color3.fromRGB(186, 148, 255), mat = Enum.Material.Glass }, -- 22 Astral
	{ primary = Color3.fromRGB(28, 22, 48), accent = Color3.fromRGB(168, 76, 255), glow = Color3.fromRGB(120, 248, 255), mat = Enum.Material.Metal }, -- 23 Void
	{ primary = Color3.fromRGB(188, 108, 255), accent = Color3.fromRGB(122, 252, 255), glow = Color3.fromRGB(255, 142, 224), mat = Enum.Material.Glass }, -- 24 Aether
	{ primary = Color3.fromRGB(255, 214, 88), accent = Color3.fromRGB(255, 252, 238), glow = Color3.fromRGB(128, 252, 255), mat = Enum.Material.Metal }, -- 25 Omega MAX
}

local function styleForTier(tier: number): TierStyle
	local idx = math.clamp(math.floor(tier), 1, #RANK_STYLES)
	return RANK_STYLES[idx]
end

local function makeSubPart(
	parent: Instance,
	handle: Part,
	name: string,
	size: Vector3,
	offsetCF: CFrame,
	color: Color3,
	mat: Enum.Material,
	shape: Enum.PartType?,
	transparency: number?,
	meshType: Enum.MeshType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat
	if shape then p.Shape = shape end
	if transparency then p.Transparency = transparency end
	p.CanCollide = false
	p.Massless = true
	p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if meshType then
		local m = Instance.new("SpecialMesh")
		m.MeshType = meshType
		m.Parent = p
	end
	p.CFrame = handle.CFrame * offsetCF
	p.Parent = parent
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = p
	w.Parent = p
	return p
end

local function makeSubWedge(
	parent: Instance,
	handle: Part,
	name: string,
	size: Vector3,
	offsetCF: CFrame,
	color: Color3,
	mat: Enum.Material,
	transparency: number?
): WedgePart
	local wPart = Instance.new("WedgePart")
	wPart.Name = name
	wPart.Size = size
	wPart.Color = color
	wPart.Material = mat
	if transparency then wPart.Transparency = transparency end
	wPart.CanCollide = false
	wPart.Massless = true
	wPart.Anchored = false
	wPart.TopSurface = Enum.SurfaceType.Smooth
	wPart.BottomSurface = Enum.SurfaceType.Smooth
	wPart.CFrame = handle.CFrame * offsetCF
	wPart.Parent = parent
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = wPart
	w.Parent = wPart
	return wPart
end

local function makeSubCornerWedge(
	parent: Instance,
	handle: Part,
	name: string,
	size: Vector3,
	offsetCF: CFrame,
	color: Color3,
	mat: Enum.Material
): CornerWedgePart
	local cw = Instance.new("CornerWedgePart")
	cw.Name = name
	cw.Size = size
	cw.Color = color
	cw.Material = mat
	cw.CanCollide = false
	cw.Massless = true
	cw.Anchored = false
	cw.CFrame = handle.CFrame * offsetCF
	cw.Parent = parent
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = cw
	w.Parent = cw
	return cw
end

local function addToolTrail(part: BasePart, offsetA: Vector3, offsetB: Vector3, color: Color3)
	local a0 = Instance.new("Attachment")
	a0.Position = offsetA
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = offsetB
	a1.Parent = part
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	trail.Lifetime = 0.28
	trail.LightEmission = 0.85
	trail.Parent = part
end

local function addTierAura(tool: Tool, target: BasePart, tier: number, glow: Color3)
	if tier >= 10 then
		local light = Instance.new("PointLight")
		light.Color = glow
		light.Brightness = if tier >= 20 then 1.45 else 0.75
		light.Range = if tier >= 20 then 9.5 else 6.5
		light.Shadows = false
		light.Parent = target
	end
	if tier >= 18 then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = glow
		sparkles.Parent = target
		local h = Instance.new("Highlight")
		h.OutlineColor = glow
		h.OutlineTransparency = 0.4
		h.FillTransparency = 1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = tool
	end
end

local function tryBuildCustomTool(toolName: string, kind: string, assetKey: string, tier: number, grip: CFrame, glow: Color3): Tool?
	local customModel = AssetLoader.TrySpawnModel("Tool_" .. kind, AssetIds.Tools[assetKey])
	if not customModel then
		return nil
	end

	local handle: BasePart? = customModel:FindFirstChild("Handle", true) :: BasePart?
	if not handle or not handle:IsA("BasePart") then
		handle = customModel.PrimaryPart or customModel:FindFirstChildWhichIsA("BasePart", true)
	end
	if not handle then
		customModel:Destroy()
		return nil
	end

	local tool = Instance.new("Tool")
	tool.Name = toolName
	tool:SetAttribute("ToolKind", kind)
	tool.RequiresHandle = true
	tool.Grip = grip

	handle.Name = "Handle"
	handle.Anchored = false
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Massless = true
	handle.Parent = tool

	for _, desc in ipairs(customModel:GetDescendants()) do
		if desc:IsA("BasePart") and desc ~= handle then
			desc.Anchored = false
			desc.CanCollide = false
			desc.CanQuery = false
			desc.Massless = true
			desc.Parent = tool
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = desc
			w.Parent = desc
		end
	end
	customModel:Destroy()

	addTierAura(tool, handle, tier, glow)
	return tool
end

local function buildWateringCan(tier: number): Tool
	local st = styleForTier(tier)
	local rankName = (GameConfig.Tools.wateringCan.tiers[tier] and GameConfig.Tools.wateringCan.tiers[tier].name) or "Wood"
	local customTool = tryBuildCustomTool("WateringCan (" .. rankName .. ")", "WateringCan", "WateringCan", tier,
		CFrame.new(0, 0.35, 0.15) * CFrame.Angles(math.rad(-15), 0, 0), st.glow)
	if customTool then return customTool end

	local tool = Instance.new("Tool")
	tool.Name = "WateringCan (" .. rankName .. ")"
	tool:SetAttribute("ToolKind", "WateringCan")
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, 0.35, 0.15) * CFrame.Angles(math.rad(-15), 0, 0)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.24, 0.9, 0.24)
	handle.Color = Color3.fromRGB(68, 46, 30)
	handle.Material = Enum.Material.Fabric
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	-- Smooth Contoured Amphora Tank Vessel + Tiered Metallic Hoops
	local body = makeSubPart(tool, handle, "TankBody", Vector3.new(1.12, 1.32, 1.12),
		CFrame.new(0, -0.15, -0.76), st.primary, st.mat, nil, nil, Enum.MeshType.Sphere)
	makeSubPart(tool, handle, "TankRimTop", Vector3.new(0.16, 1.05, 1.05),
		CFrame.new(0, 0.44, -0.76) * CFrame.Angles(0, 0, math.rad(90)), st.accent, Enum.Material.Metal, Enum.PartType.Cylinder, nil, nil)
	makeSubPart(tool, handle, "TankRimBot", Vector3.new(0.16, 1.05, 1.05),
		CFrame.new(0, -0.72, -0.76) * CFrame.Angles(0, 0, math.rad(90)), st.accent, Enum.Material.Metal, Enum.PartType.Cylinder, nil, nil)
	local sight = makeSubPart(tool, handle, "WaterGauge", Vector3.new(1.16, 0.56, 0.26),
		CFrame.new(0, -0.14, -0.76), Color3.fromRGB(92, 220, 255), Enum.Material.Neon, nil, 0.1, Enum.MeshType.Sphere)
	makeSubPart(tool, handle, "ArchTop", Vector3.new(0.22, 0.22, 0.96),
		CFrame.new(0, 0.64, -0.4), st.accent, Enum.Material.Metal, nil, nil, Enum.MeshType.Sphere)
	makeSubPart(tool, handle, "Spout", Vector3.new(1.28, 0.22, 0.22),
		CFrame.new(0, 0.08, -1.62) * CFrame.Angles(0, math.rad(90), math.rad(35)), st.accent, st.mat, Enum.PartType.Cylinder, nil, nil)
	makeSubPart(tool, handle, "SpoutFlare", Vector3.new(0.48, 0.48, 0.34),
		CFrame.new(0, 0.48, -2.16) * CFrame.Angles(math.rad(-35), 0, 0), st.glow, if tier >= 8 then Enum.Material.Neon else Enum.Material.Metal, nil, nil, Enum.MeshType.Sphere)

	addTierAura(tool, body, tier, st.glow)
	addTierAura(tool, sight, tier, st.glow)
	return tool
end

local function buildHarvestBasket(tier: number): Tool
	local st = styleForTier(tier)
	local rankName = (GameConfig.Tools.harvestBasket.tiers[tier] and GameConfig.Tools.harvestBasket.tiers[tier].name) or "Wood"
	local customTool = tryBuildCustomTool("HarvestBasket (" .. rankName .. ")", "HarvestBasket", "HarvestBasket", tier,
		CFrame.new(0, 0.68, 0), st.glow)
	if customTool then return customTool end

	local tool = Instance.new("Tool")
	tool.Name = "HarvestBasket (" .. rankName .. ")"
	tool:SetAttribute("ToolKind", "HarvestBasket")
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, 0.68, 0)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.22, 0.24, 1.35)
	handle.Color = st.accent
	handle.Material = st.mat
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	makeSubPart(tool, handle, "StrutF", Vector3.new(0.2, 0.68, 0.18),
		CFrame.new(0, -0.34, -0.64), st.accent, Enum.Material.Metal, nil, nil, Enum.MeshType.Sphere)
	makeSubPart(tool, handle, "StrutB", Vector3.new(0.2, 0.68, 0.18),
		CFrame.new(0, -0.34, 0.64), st.accent, Enum.Material.Metal, nil, nil, Enum.MeshType.Sphere)
	local base = makeSubPart(tool, handle, "BasketBowl", Vector3.new(1.38, 0.85, 1.38),
		CFrame.new(0, -0.96, 0), st.primary, st.mat, nil, nil, Enum.MeshType.Sphere)
	makeSubPart(tool, handle, "Rim", Vector3.new(0.18, 1.46, 1.46),
		CFrame.new(0, -0.64, 0) * CFrame.Angles(0, 0, math.rad(90)), st.accent, Enum.Material.Metal, Enum.PartType.Cylinder, nil, nil)
	makeSubPart(tool, handle, "CrestGem", Vector3.new(0.34, 0.34, 0.16),
		CFrame.new(0, -0.88, -0.72), st.glow, Enum.Material.Neon, nil, nil, Enum.MeshType.Sphere)

	addTierAura(tool, base, tier, st.glow)
	return tool
end

local function buildSkyPickaxe(tier: number): Tool
	local st = styleForTier(tier)
	local rankName = (GameConfig.Tools.pickaxe.tiers[tier] and GameConfig.Tools.pickaxe.tiers[tier].name) or "Wood"
	local customTool = tryBuildCustomTool("SkyPickaxe (" .. rankName .. ")", "SkyPickaxe", "CrystalPickaxe", tier,
		CFrame.new(0, -0.8, 0), st.glow)
	if customTool then return customTool end

	local tool = Instance.new("Tool")
	tool.Name = "SkyPickaxe (" .. rankName .. ")"
	tool:SetAttribute("ToolKind", "SkyPickaxe")
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, -0.8, 0)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.24, 2.75, 0.24)
	handle.Color = Color3.fromRGB(78, 52, 34)
	handle.Material = Enum.Material.Wood
	handle.Shape = Enum.PartType.Cylinder
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	makeSubPart(tool, handle, "Pommel", Vector3.new(0.42, 0.34, 0.42),
		CFrame.new(0, -1.42, 0), st.accent, Enum.Material.Metal, nil, nil, Enum.MeshType.Sphere)
	local socket = makeSubPart(tool, handle, "HeadSocket", Vector3.new(0.58, 0.58, 0.72),
		CFrame.new(0, 1.32, 0), st.accent, Enum.Material.Metal, nil, nil, Enum.MeshType.Sphere)
	makeSubPart(tool, handle, "CoreGem", Vector3.new(0.42, 0.42, 0.78),
		CFrame.new(0, 1.32, 0), st.glow, Enum.Material.Neon, nil, nil, Enum.MeshType.Sphere)
	makeSubWedge(tool, handle, "PickBladeF", Vector3.new(0.24, 0.38, 1.38),
		CFrame.new(0, 1.32, -0.82) * CFrame.Angles(math.rad(-14), 0, 0), st.primary, st.mat, nil)
	local pickEdge = makeSubWedge(tool, handle, "PickEdgeF", Vector3.new(0.14, 0.24, 0.96),
		CFrame.new(0, 1.16, -1.38) * CFrame.Angles(math.rad(-22), 0, 0), st.glow, if tier >= 8 then Enum.Material.Neon else st.mat, nil)
	makeSubWedge(tool, handle, "PickButtB", Vector3.new(0.28, 0.36, 0.95),
		CFrame.new(0, 1.34, 0.68) * CFrame.Angles(math.rad(-14), math.rad(180), 0), st.primary, st.mat, nil)

	if tier >= 10 then
		addToolTrail(pickEdge, Vector3.new(0, 0.12, -0.35), Vector3.new(0, -0.12, 0.2), st.glow)
	end
	addTierAura(tool, socket, tier, st.glow)
	return tool
end

local function buildCelestialBlade(tier: number): Tool
	local st = styleForTier(tier)
	local rankName = (GameConfig.Tools.skyBlade.tiers[tier] and GameConfig.Tools.skyBlade.tiers[tier].name) or "Wood"
	local customTool = tryBuildCustomTool("CelestialBlade (" .. rankName .. ")", "CelestialBlade", "CelestialBlade", tier,
		CFrame.new(0, -0.45, 0) * CFrame.Angles(math.rad(-15), 0, 0), st.glow)
	if customTool then return customTool end

	local tool = Instance.new("Tool")
	tool.Name = "CelestialBlade (" .. rankName .. ")"
	tool:SetAttribute("ToolKind", "CelestialBlade")
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, -0.45, 0) * CFrame.Angles(math.rad(-15), 0, 0)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.22, 1.15, 0.26)
	handle.Color = Color3.fromRGB(48, 34, 42)
	handle.Material = Enum.Material.Fabric
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	makeSubPart(tool, handle, "Pommel", Vector3.new(0.42, 0.38, 0.42),
		CFrame.new(0, -0.68, 0), st.accent, Enum.Material.Metal, nil, nil, Enum.MeshType.Sphere)
	makeSubPart(tool, handle, "GuardCore", Vector3.new(0.44, 0.30, 1.38),
		CFrame.new(0, 0.64, 0), st.accent, Enum.Material.Metal, nil, nil, Enum.MeshType.Sphere)
	makeSubWedge(tool, handle, "GuardWingF", Vector3.new(0.26, 0.38, 0.66),
		CFrame.new(0, 0.82, -0.78) * CFrame.Angles(math.rad(18), 0, 0), st.accent, Enum.Material.Metal, nil)
	makeSubWedge(tool, handle, "GuardWingB", Vector3.new(0.26, 0.38, 0.66),
		CFrame.new(0, 0.82, 0.78) * CFrame.Angles(math.rad(18), math.rad(180), 0), st.accent, Enum.Material.Metal, nil)
	makeSubPart(tool, handle, "GuardJewel", Vector3.new(0.48, 0.28, 0.28),
		CFrame.new(0, 0.64, 0), st.glow, Enum.Material.Neon, nil, nil, Enum.MeshType.Sphere)

	local blade = makeSubPart(tool, handle, "BladeBody", Vector3.new(0.14, 2.85, 0.56),
		CFrame.new(0, 2.18, 0), st.primary, st.mat, nil, nil, nil)
	makeSubPart(tool, handle, "BladeFuller", Vector3.new(0.18, 2.55, 0.18),
		CFrame.new(0, 2.12, 0), st.glow, Enum.Material.Neon, nil, nil, Enum.MeshType.Sphere)
	-- 4-Faceted Pyramidal Spear Tip
	for q = 0, 3 do
		local yaw = q * (math.pi * 0.5)
		makeSubCornerWedge(tool, handle, "BladeTip" .. tostring(q), Vector3.new(0.14, 0.96, 0.28),
			CFrame.new(0, 4.06, 0) * CFrame.Angles(0, yaw, 0) * CFrame.new(0.07, 0, 0.14),
			st.primary, st.mat)
	end

	if tier >= 10 then
		addToolTrail(blade, Vector3.new(0, 1.4, 0), Vector3.new(0, -1.2, 0), st.glow)
	end
	addTierAura(tool, blade, tier, st.glow)
	return tool
end

local function clearManagedTools(container: Instance)
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("Tool") and child:GetAttribute("ToolKind") ~= nil then
			child:Destroy()
		end
	end
end

local function rebuildPlayerTools(player: Player)
	local data = DataManager.GetData(player)
	if not data then return end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then return end

	local equippedKind: string? = nil
	local char = player.Character
	if char then
		for _, ch in ipairs(char:GetChildren()) do
			if ch:IsA("Tool") and ch:GetAttribute("ToolKind") ~= nil then
				equippedKind = tostring(ch:GetAttribute("ToolKind"))
			end
		end
		clearManagedTools(char)
	end
	clearManagedTools(backpack)

	local built: { Tool } = {
		buildWateringCan(data.toolLevel),
		buildHarvestBasket(data.basketLevel),
		buildSkyPickaxe(data.pickaxeLevel),
		buildCelestialBlade(data.bladeLevel),
	}

	for _, tool in ipairs(built) do
		local kind = tostring(tool:GetAttribute("ToolKind") or "")
		local tier = if kind == "WateringCan" then data.toolLevel
			elseif kind == "HarvestBasket" then data.basketLevel
			elseif kind == "SkyPickaxe" then data.pickaxeLevel
			else data.bladeLevel
		local st = styleForTier(tier)
		tool:SetAttribute("ToolGlow", st.glow)
		tool:SetAttribute("ToolTier", tier)
		if equippedKind and tool:GetAttribute("ToolKind") == equippedKind and char then
			tool.Parent = char
		else
			tool.Parent = backpack
		end
	end
end

local function attachPlayer(player: Player)
	local function onLevelAttr()
		rebuildPlayerTools(player)
	end
	player:GetAttributeChangedSignal("ToolLevel"):Connect(onLevelAttr)
	player:GetAttributeChangedSignal("BasketLevel"):Connect(onLevelAttr)
	player:GetAttributeChangedSignal("PickaxeLevel"):Connect(onLevelAttr)
	player:GetAttributeChangedSignal("BladeLevel"):Connect(onLevelAttr)

	player.CharacterAdded:Connect(function()
		task.wait(0.2)
		if player.Parent == Players then
			rebuildPlayerTools(player)
		end
	end)

	task.spawn(function()
		for _ = 1, 20 do
			if DataManager.GetData(player) and player:FindFirstChildOfClass("Backpack") then
				rebuildPlayerTools(player)
				break
			end
			task.wait(0.25)
		end
	end)
end

Players.PlayerAdded:Connect(attachPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(attachPlayer, p)
end
