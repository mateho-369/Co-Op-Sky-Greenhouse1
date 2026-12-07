--!strict
-- ReplicatedStorage/Config/GameConfig.luau
-- Co-Op Sky Greenhouse — central tunables.
-- Every system (farming, shop, cart, weather, monetization) reads from this
-- single table so the whole game can be rebalanced without touching logic.

local GameConfig = {}

export type MutationMultipliers = { [string]: number }

export type CropData = {
	name: string,
	seedCost: number, -- coins to buy one seed of this crop
	growTime: number, -- seconds from plant to mature (10..90)
	sellValue: number, -- base coins awarded when harvested
	color: Color3, -- base color used by client-side visuals
	mutation: MutationMultipliers,
}

export type ToolTier = {
	name: string,
	cost: number,
}

export type ToolData = {
	name: string,
	tiers: { ToolTier },
}

export type PassEntry = {
	name: string,
	icon: string?,
	rarity: string?,
	badge: string?,
	recommendedRobux: number?,
	description: string,
	productId: number, -- set in Studio; 0 = not configured
}

export type ProductEntry = {
	name: string,
	icon: string?,
	rarity: string?,
	badge: string?,
	recommendedRobux: number?,
	description: string,
	productId: number,
	coins: number?,
	gems: number?,
	bundle: boolean?,
	partyMinutes: number?,
}

export type TreatProduct = {
	displayName: string,
	valueMultiplier: number,
}

-- Mutation sell-value multipliers (Normal 1x, Golden 3x, Galaxy 5x).
local mutationMultipliers: MutationMultipliers = {
	normal = 1,
	golden = 3,
	galaxy = 5,
}
GameConfig.Mutation = mutationMultipliers

-- Shared world anchor: the y of the island's walking surface. Every part of
-- the sky-island assembly (island, plots, cart, bridge, market, spawn) is
-- built relative to this so the play area clearly floats above the default
-- Studio Baseplate instead of being buried inside it.
GameConfig.World = {
	islandTopY = 50,
	islandSize = 140,
	seedStall = Vector3.new(22, 50.5, 0),
	upgradeStand = Vector3.new(-22, 50.5, 0),
	-- World Lobby: a shared gathering room (Growtopia-style) where players
	-- meet, access the World Store, Weather Shop, and Trade Posts.
	-- The island spans Z from -70 to +70; the lobby sits north of it (Z < -70).
	lobbyTopY = 50,
	lobbyCenter = Vector3.new(0, 48, -110),
	lobbySize = Vector3.new(80, 6, 56),
	-- Bridge connecting the lobby to the farm island (shared world room).
	lobbyBridge = Vector3.new(0, 50, -90),
	lobbyBridgeSize = Vector3.new(14, 1, 44),
	-- World Store building position (in the lobby, west side).
	worldStore = Vector3.new(-26, 51, -116),
	-- Weather Shop kiosk (west side of lobby, south of World Store with clear walkway).
	weatherShop = Vector3.new(-26, 51, -99),
	-- Trade Posts: where players initiate trades (east side of the lobby).
	tradePost1 = Vector3.new(22, 51, -104),
	tradePost2 = Vector3.new(22, 51, -116),
	-- Spawn in the lobby (so players gather in the shared room first).
	lobbySpawn = Vector3.new(0, 52, -92),
	-- Floating Mining Quarry Island (West) and Boss Citadel Island (East)
	quarryCenter = Vector3.new(-155, 48, -42),
	quarrySize = Vector3.new(54, 6, 54),
	bossArenaCenter = Vector3.new(155, 48, -42),
	bossArenaSize = Vector3.new(62, 6, 62),
	villaRingRadius = 220,
}

GameConfig.Visual = {
	-- Studio Botanical Conservatory Palette (rich, cohesive, front-page finish)
	grass = Color3.fromRGB(78, 168, 93),
	grassDark = Color3.fromRGB(58, 134, 72),
	soil = Color3.fromRGB(82, 54, 34),
	soilDark = Color3.fromRGB(48, 30, 18),
	wood = Color3.fromRGB(142, 92, 52),
	woodDark = Color3.fromRGB(92, 56, 30),
	cream = Color3.fromRGB(250, 248, 243),
	cloud = Color3.fromRGB(246, 249, 253),
	blush = Color3.fromRGB(156, 76, 99),
	gold = Color3.fromRGB(214, 168, 78),
	-- Glass / greenhouse
	glass = Color3.fromRGB(195, 236, 252),
	glassTint = Color3.fromRGB(165, 222, 246),
	-- Stone / path
	stone = Color3.fromRGB(205, 210, 214),
	stoneDark = Color3.fromRGB(130, 138, 146),
	-- Nature decor
	leaf = Color3.fromRGB(68, 156, 84),
	leafDark = Color3.fromRGB(44, 114, 62),
	bark = Color3.fromRGB(102, 68, 42),
	flowerPink = Color3.fromRGB(242, 136, 169),
	flowerYellow = Color3.fromRGB(246, 210, 101),
	flowerWhite = Color3.fromRGB(252, 250, 244),
	-- Metal / architectural ironwork
	metal = Color3.fromRGB(172, 182, 190),
	metalDark = Color3.fromRGB(41, 54, 46),
	-- ── Phase 1 shared palette tokens (single source of truth) ──────────────
	-- These are the ONLY colours new geometry should use, so every builder in
	-- every manager speaks the same art direction: forest green, slate, berry,
	-- ivory with brass metalwork. Keep names stable; nothing here changes logic.
	moss = Color3.fromRGB(74, 92, 58), -- weathered moss on stone / timber
	dew = Color3.fromRGB(206, 232, 240), -- wet soil, condensation, inner glass
	slateDeep = Color3.fromRGB(26, 32, 34), -- deep shadow interior / iron core
	iron = Color3.fromRGB(58, 68, 66), -- painted wrought iron (lighter than metalDark)
	terracotta = Color3.fromRGB(176, 106, 74), -- glazed ceramic planters
	brassDark = Color3.fromRGB(128, 96, 44), -- aged brass trim / rivets
	stoneLight = Color3.fromRGB(226, 228, 226), -- pale limestone highlights
	leafBright = Color3.fromRGB(96, 178, 104), -- sunlit leaf highlights
	-- Rainbow bridge stripes (refined conservatory spectrum)
	bridge = {
		Color3.fromRGB(232, 110, 138),
		Color3.fromRGB(238, 162, 98),
		Color3.fromRGB(242, 212, 108),
		Color3.fromRGB(98, 204, 136),
		Color3.fromRGB(98, 188, 236),
		Color3.fromRGB(122, 148, 234),
		Color3.fromRGB(178, 132, 228),
	},
	-- Lighting (warm sunlit botanical midday). SINGLE SOURCE OF TRUTH:
	-- FarmManager applies this once, WeatherVisuals tweens between weather
	-- machines via GameConfig.GetAtmosphere(), and nothing else sets Lighting.
	lighting = {
		clockTime = 9.8,
		brightness = 2.35,
		ambient = Color3.fromRGB(132, 146, 162),
		outdoorAmbient = Color3.fromRGB(124, 142, 162),
		colorShiftTop = Color3.fromRGB(255, 238, 205),
		shadowSoftness = 0.25,
		environmentDiffuse = 0.72,
		environmentSpecular = 0.85,
		geographicLatitude = 38,
		fogEnd = 1400,
		fogStart = 0,
		-- Post-processing stack (kept deliberately gentle for mid-range phones)
		bloom = { intensity = 0.22, size = 22, threshold = 1.05 },
		sunRays = { intensity = 0.09, spread = 0.25 },
		colorCorrection = {
			brightness = 0.02,
			contrast = 0.09,
			saturation = 0.06,
			tint = Color3.fromRGB(255, 248, 238),
		},
		depthOfField = {
			farIntensity = 0.06,
			nearIntensity = 0,
			focusDistance = 70,
			inFocusRadius = 80,
		},
		atmosphere = {
			density = 0.22,
			offset = 0.22,
			glare = 0.22,
			haze = 1.35,
			color = Color3.fromRGB(205, 228, 252),
			decay = Color3.fromRGB(255, 234, 212),
		},
		sky = { sunAngularSize = 14, moonAngularSize = 8, starCount = 2400 },
	},
	-- Sky gradient colors
	sky = {
		top = Color3.fromRGB(115, 186, 248),
		bottom = Color3.fromRGB(208, 232, 252),
	},
}

local function makeCrop(
	name: string,
	seedCost: number,
	growTime: number,
	sellValue: number,
	r: number,
	g: number,
	b: number
): CropData
	return {
		name = name,
		seedCost = seedCost,
		growTime = growTime,
		sellValue = sellValue,
		color = Color3.fromRGB(r, g, b),
		mutation = {
			normal = GameConfig.Mutation.normal,
			golden = GameConfig.Mutation.golden,
			galaxy = GameConfig.Mutation.galaxy,
		},
	}
end

-- 20 crops, ordered from common to legendary. More items = more things to
-- plant, harvest, mutate, sell, and trade. Every system (shop, plant, grow,
-- harvest, mutation, cart, crate, data) keys off the crop name, so new
-- crops are picked up automatically with no data-loss risk.
local crops: { [string]: CropData } = {
	-- ── Common ──────────────────────────────────────────────────────────────
	Sunberry = makeCrop("Sunberry", 10, 15, 40, 255, 215, 0),
	Glowmelon = makeCrop("Glowmelon", 20, 25, 90, 120, 255, 140),
	Cloudpuff = makeCrop("Cloudpuff", 25, 30, 110, 200, 180, 255),
	Honeydew = makeCrop("Honeydew", 35, 40, 160, 180, 255, 170),
	-- ── Uncommon ─────────────────────────────────────────────────────────────
	Moonbean = makeCrop("Moonbean", 50, 55, 240, 190, 220, 255),
	Starberry = makeCrop("Starberry", 55, 60, 280, 255, 230, 110),
	Mintleaf = makeCrop("Mintleaf", 65, 70, 340, 110, 230, 160),
	-- ── Rare ────────────────────────────────────────────────────────────────
	Starfruit = makeCrop("Starfruit", 80, 75, 420, 255, 255, 120),
	RainbowRose = makeCrop("RainbowRose", 100, 90, 600, 255, 120, 200),
	Dragonpeach = makeCrop("Dragonpeach", 120, 100, 720, 255, 120, 90),
	Firebloom = makeCrop("Firebloom", 140, 110, 850, 255, 140, 60),
	Icepetal = makeCrop("Icepetal", 160, 120, 980, 170, 230, 255),
	-- ── Epic ─────────────────────────────────────────────────────────────────
	Crystalvine = makeCrop("Crystalvine", 200, 140, 1200, 150, 240, 255),
	Goldsnap = makeCrop("Goldsnap", 240, 160, 1500, 255, 215, 90),
	Shadowroot = makeCrop("Shadowroot", 280, 180, 1800, 110, 90, 160),
	-- ── Legendary ────────────────────────────────────────────────────────────
	Stardustmelon = makeCrop("Stardustmelon", 340, 210, 2400, 200, 170, 255),
	Moonglow = makeCrop("Moonglow", 400, 240, 2900, 220, 240, 255),
	Sunfire = makeCrop("Sunfire", 480, 270, 3500, 255, 180, 60),
	Cosmosflower = makeCrop("Cosmosflower", 560, 300, 4200, 190, 120, 255),
	Galaxygrape = makeCrop("Galaxygrape", 680, 350, 5200, 160, 100, 220),
}
GameConfig.Crops = crops

-- Ordered shop list used by the seed shop UI.
local cropList: { string } = {
	"Sunberry", "Glowmelon", "Cloudpuff", "Honeydew",
	"Moonbean", "Starberry", "Mintleaf",
	"Starfruit", "RainbowRose", "Dragonpeach", "Firebloom", "Icepetal",
	"Crystalvine", "Goldsnap", "Shadowroot",
	"Stardustmelon", "Moonglow", "Sunfire", "Cosmosflower", "Galaxygrape",
}
GameConfig.CropList = cropList

-- Rarity tiers. Common always restocks; rarer tiers restock on a chance.
local commonCrops: { string } = { "Sunberry", "Glowmelon", "Cloudpuff", "Honeydew" }
local uncommonCrops: { string } = { "Moonbean", "Starberry", "Mintleaf" }
local rareCrops: { string } = { "Starfruit", "RainbowRose", "Dragonpeach", "Firebloom", "Icepetal" }
local epicCrops: { string } = { "Crystalvine", "Goldsnap", "Shadowroot" }
local legendaryCrops: { string } = { "Stardustmelon", "Moonglow", "Sunfire", "Cosmosflower", "Galaxygrape" }
GameConfig.CommonCrops = commonCrops
GameConfig.UncommonCrops = uncommonCrops
GameConfig.RareCrops = rareCrops
GameConfig.EpicCrops = epicCrops
GameConfig.LegendaryCrops = legendaryCrops

-- Teamwork combo multiplier (x1.5 -> x3.0).
GameConfig.Combo = {
	tiers = { 1.5, 2.25, 3.0 },
	windowSeconds = 10, -- bumps within this window stack
	decayIntervalSeconds = 2, -- one tier lost every 2s without a bump
}

-- Garden plots on the shared team island.
GameConfig.Plots = {
	baseCount = 6,
	maxCount = 8, -- ExtraPlotSlot passes add 1 each (capped)
	center = Vector3.new(0, GameConfig.World.islandTopY + 1.25, 0),
	layout = {
		Vector3.new(-18, 0, -32),
		Vector3.new(0, 0, -32),
		Vector3.new(18, 0, -32),
		Vector3.new(-18, 0, -16),
		Vector3.new(0, 0, -16),
		Vector3.new(18, 0, -16),
		Vector3.new(-36, 0, -24),
		Vector3.new(36, 0, -24),
	},
	size = Vector3.new(6, 0.5, 6),
	borderHeight = 1.5,
	maxInteractionDistance = 32,
	pickupElasticity = 0.9,
}

-- Seed shop restock behavior.
GameConfig.Shop = {
	restockIntervalSeconds = 180, -- 3 minutes
	commonStockPerRestock = 12,
	uncommonStockPerRestock = 8,
	rareStockMax = 5,
	rareStockChance = 0.65,
	epicStockMax = 3,
	epicStockChance = 0.4,
	legendaryStockMax = 2,
	legendaryStockChance = 0.2,
}

-- Server-wide weather events.
GameConfig.Weather = {
	intervalSeconds = 600, -- a new random event every 10 minutes
	durations = {
		sunny = 300,
		bubbleRain = 60,
		starfall = 180,
		rainbowRain = 120,
	},
	starfallGoldenChance = 0.4,
	starfallGalaxyChance = 0.1,
}

-- Weather Shop: weather effects players can buy from the World Store and
-- activate themselves (Growtopia-style control over the world's weather).
-- Each entry: cost in coins, the weather type it activates, duration (s),
-- growth boost multiplier, and a display label.
GameConfig.WeatherShop = {
	-- Ordered list of purchasable weather, common -> premium.
	items = {
		{
			key = "SunnyBoost",
			label = "☀️ Sunny Boost",
			description = "2x crop growth for 5 minutes.",
			cost = 150,
			duration = 300,
			boost = 2,
		},
		{
			key = "BubbleRain",
			label = "💧 Bubble Rain",
			description = "Gentle rain that auto-waters all crops for 2 min.",
			cost = 250,
			duration = 120,
			boost = 1,
		},
		{
			key = "RainbowRain",
			label = "🌈 Rainbow Rain",
			description = "3x growth + colorful rain for 4 min.",
			cost = 500,
			duration = 240,
			boost = 3,
		},
		{
			key = "Starfall",
			label = "✨ Starfall",
			description = "Stars fall and may mutate mature crops. 6 min.",
			cost = 800,
			duration = 360,
			boost = 1,
		},
		{
			key = "DoubleRain",
			label = "🌧 Double Rain",
			description = "Heavy rain, auto-waters crops twice. 4 min.",
			cost = 700,
			duration = 240,
			boost = 1,
		},
		{
			key = "SuperSun",
			label = "🔆 Super Sun",
			description = "3x crop growth for 5 minutes.",
			cost = 600,
			duration = 300,
			boost = 3,
		},
		{
			key = "GalaxyRain",
			label = "🌌 Galaxy Rain",
			description = "3x growth + deep space rain for 5 min.",
			cost = 1200,
			duration = 300,
			boost = 3,
		},
		{
			key = "GoldenStarfall",
			label = "⭐ Golden Starfall",
			description = "Golden stars fall, big mutations + 2x growth. 7 min.",
			cost = 1800,
			duration = 420,
			boost = 2,
		},
		{
			key = "CosmicStorm",
			label = "🌠 Cosmic Storm",
			description = "4x growth + stars + rain all at once. 6 min.",
			cost = 3000,
			duration = 360,
			boost = 4,
		},
	},
}

-- Permanent Growtopia-style Weather Machines: buy once per player, equip
-- permanently to transform the world's sky lighting, weather FX & growth!
GameConfig.WeatherMachines = {
	{
		key = "DefaultSky",
		label = "🌤 Clear Morning Sky",
		description = "Restore peaceful sunlit conservatory sky anytime (Free).",
		cost = 0,
		boost = 1,
		clockTime = 14,
		brightness = 2.75,
		ambient = Color3.fromRGB(132, 146, 162),
		outdoor = Color3.fromRGB(124, 142, 162),
		fogColor = Color3.fromRGB(190, 224, 248),
	},
	{
		key = "SunnyBoost",
		label = "☀ Sunny Weather Machine",
		description = "Permanent golden sun & +2x crop growth across the world.",
		cost = 750,
		boost = 2,
		clockTime = 13.5,
		brightness = 3.2,
		ambient = Color3.fromRGB(164, 156, 128),
		outdoor = Color3.fromRGB(168, 162, 134),
		fogColor = Color3.fromRGB(255, 234, 186),
	},
	{
		key = "BubbleRain",
		label = "💧 Rainy Weather Machine",
		description = "Gentle permanent sky rain that keeps every planted crop watered.",
		cost = 1200,
		boost = 1,
		clockTime = 11,
		brightness = 2.1,
		ambient = Color3.fromRGB(112, 132, 158),
		outdoor = Color3.fromRGB(108, 128, 156),
		fogColor = Color3.fromRGB(162, 192, 222),
	},
	{
		key = "RainbowRain",
		label = "🌈 Rainbow Weather Machine",
		description = "Prism sky colors + rainbow showers + permanent 3x crop growth.",
		cost = 2400,
		boost = 3,
		clockTime = 16.5,
		brightness = 2.8,
		ambient = Color3.fromRGB(154, 136, 168),
		outdoor = Color3.fromRGB(148, 136, 168),
		fogColor = Color3.fromRGB(224, 188, 228),
	},
	{
		key = "Starfall",
		label = "✨ Starlight Night Machine",
		description = "Magical starry night sky that mutates ripe crops into Golden/Galaxy.",
		cost = 3500,
		boost = 1,
		clockTime = 21.5,
		brightness = 1.65,
		ambient = Color3.fromRGB(84, 96, 146),
		outdoor = Color3.fromRGB(74, 88, 138),
		fogColor = Color3.fromRGB(36, 44, 82),
	},
	{
		key = "GalaxyRain",
		label = "🌌 Galaxy Nebula Machine",
		description = "Deep cosmic nebula twilight + space rain + permanent 3x growth.",
		cost = 5200,
		boost = 3,
		clockTime = 22.8,
		brightness = 1.75,
		ambient = Color3.fromRGB(108, 86, 156),
		outdoor = Color3.fromRGB(98, 78, 148),
		fogColor = Color3.fromRGB(58, 42, 98),
	},
	{
		key = "GoldenStarfall",
		label = "⭐ Midas Sunset Machine",
		description = "Radiant amber sunset + golden shooting stars + 2x growth.",
		cost = 7800,
		boost = 2,
		clockTime = 17.8,
		brightness = 2.55,
		ambient = Color3.fromRGB(168, 132, 92),
		outdoor = Color3.fromRGB(164, 124, 86),
		fogColor = Color3.fromRGB(246, 192, 128),
	},
	{
		key = "CosmicStorm",
		label = "🌠 Cosmic Storm Machine",
		description = "Ultimate Growtopia sky: Sun + Shooting Stars + Cosmic Rain + 4x growth!",
		cost = 14000,
		boost = 4,
		clockTime = 20.5,
		brightness = 2.15,
		ambient = Color3.fromRGB(128, 96, 168),
		outdoor = Color3.fromRGB(118, 92, 164),
		fogColor = Color3.fromRGB(82, 56, 126),
	},
}

function GameConfig.GetWeatherMachine(key: string): (table?)
	for _, m in ipairs(GameConfig.WeatherMachines) do
		if m.key == key then
			return m
		end
	end
	return nil
end

-- ── Single source of truth for atmosphere ────────────────────────────────────
-- Every system that touches sky colour, fog, sun angle or brightness asks this
-- function instead of hard-coding numbers. It merges the shared conservatory
-- lighting tokens (GameConfig.Visual.lighting) with the chosen Weather Machine.
-- Returns a plain table; nothing here changes gameplay values.
export type AtmosphereState = {
	clockTime: number,
	brightness: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	colorShiftTop: Color3,
	fogColor: Color3,
	fogStart: number,
	fogEnd: number,
	shadowSoftness: number,
	environmentDiffuse: number,
	environmentSpecular: number,
	bloom: { intensity: number, size: number, threshold: number },
	sunRays: { intensity: number, spread: number },
	colorCorrection: { brightness: number, contrast: number, saturation: number, tint: Color3 },
	depthOfField: { farIntensity: number, nearIntensity: number, focusDistance: number, inFocusRadius: number },
	atmosphere: { density: number, offset: number, glare: number, haze: number, color: Color3, decay: Color3 },
	sky: { sunAngularSize: number, moonAngularSize: number, starCount: number },
}

function GameConfig.GetAtmosphere(key: string?): AtmosphereState
	local base = GameConfig.Visual.lighting
	local machine = GameConfig.GetWeatherMachine(key or "DefaultSky") or GameConfig.GetWeatherMachine("DefaultSky")
	local isDefault = (key == nil) or (key == "DefaultSky") or (key == "")
	local fogEnd = if isDefault then base.fogEnd else math.min(base.fogEnd, 920)
	return {
		clockTime = if machine then machine.clockTime else base.clockTime,
		brightness = if machine then machine.brightness else base.brightness,
		ambient = if machine then machine.ambient else base.ambient,
		outdoorAmbient = if machine then machine.outdoor else base.outdoorAmbient,
		colorShiftTop = base.colorShiftTop,
		fogColor = if machine then machine.fogColor else Color3.fromRGB(190, 224, 248),
		fogStart = base.fogStart,
		fogEnd = fogEnd,
		shadowSoftness = base.shadowSoftness,
		environmentDiffuse = base.environmentDiffuse,
		environmentSpecular = base.environmentSpecular,
		bloom = base.bloom,
		sunRays = base.sunRays,
		colorCorrection = base.colorCorrection,
		depthOfField = base.depthOfField,
		atmosphere = base.atmosphere,
		sky = base.sky,
	}
end

-- Featured Public Sky Worlds (Growtopia-style named rooms accessible solo or multiplayer).
GameConfig.PublicWorlds = {
	{
		id = "STARFARM",
		name = "Royal Starlight Gardens",
		description = "A serene golden terrace world with +3 bonus Starfall Farm Plots.",
		icon = "🌟",
		rarity = "Rare",
		center = Vector3.new(0, 48, 285),
		themeColor = Color3.fromRGB(224, 178, 76),
		plotCount = 3,
	},
	{
		id = "CRYSTAL",
		name = "Sapphire Crystal Haven",
		description = "Floating sky crystal observatory with shimmering sapphire spires.",
		icon = "💎",
		rarity = "Epic",
		center = Vector3.new(-260, 48, 220),
		themeColor = Color3.fromRGB(98, 206, 255),
		plotCount = 2,
	},
	{
		id = "DRAGONS",
		name = "Elder Dragon Oasis",
		description = "Dragonstone sanctuary world with dragon monuments & +2 sanctuary plots.",
		icon = "🐉",
		rarity = "Legendary",
		center = Vector3.new(260, 48, 220),
		themeColor = Color3.fromRGB(216, 84, 72),
		plotCount = 2,
	},
}

-- 7-Chapter Sky Chronicle Storyline guiding players through every major feature.
GameConfig.StoryChapters = {
	{
		id = 1,
		title = "Chapter I · Seeds of the Sky",
		objective = "Plant and harvest your first Sky Crop on the Conservatory Island.",
		icon = "🌱",
		rarity = "Common",
		stat = "totalHarvests",
		target = 1,
		rewardCoins = 200,
		rewardGems = 8,
	},
	{
		id = 2,
		title = "Chapter II · Master of Weather",
		objective = "Own any permanent Weather Machine in the World Store (Growtopia style!).",
		icon = "🌦",
		rarity = "Uncommon",
		stat = "ownedWeathers",
		target = 1,
		rewardCoins = 600,
		rewardGems = 12,
	},
	{
		id = 3,
		title = "Chapter III · Crystal Quarry Miner",
		objective = "Cross the West Bridge and mine 5 Crystal Ore veins in Sky Quarry.",
		icon = "⛏",
		rarity = "Rare",
		stat = "oresMined",
		target = 5,
		rewardCoins = 1200,
		rewardGems = 18,
	},
	{
		id = 4,
		title = "Chapter IV · Forged in Starlight",
		objective = "Craft an Elixir, Pet Core, or Permanent Relic at the Blacksmith Forge.",
		icon = "🔥",
		rarity = "Rare",
		stat = "craftedItems",
		target = 1,
		rewardCoins = 1800,
		rewardGems = 24,
	},
	{
		id = 5,
		title = "Chapter V · Dragon Companion",
		objective = "Adopt and bond with a Dragon or Sky Pet from Pet Sanctuary.",
		icon = "🐉",
		rarity = "Epic",
		stat = "petsOwned",
		target = 1,
		rewardCoins = 3000,
		rewardGems = 35,
	},
	{
		id = 6,
		title = "Chapter VI · Citadel Slayer",
		objective = "Cross the East Obsidian Bridge and defeat a Sky Boss in the Citadel.",
		icon = "⚔",
		rarity = "Legendary",
		stat = "bossKills",
		target = 1,
		rewardCoins = 6500,
		rewardGems = 60,
	},
	{
		id = 7,
		title = "Chapter VII · Eternal Ascendant",
		objective = "Reach 250,000+ Coins and complete your first Sky Ascension!",
		icon = "✨",
		rarity = "Mythic",
		stat = "rebirths",
		target = 1,
		rewardCoins = 25000,
		rewardGems = 150,
	},
	{
		id = 8,
		title = "Chapter VIII · Sky Home Architect",
		objective = "Upgrade your personal Sky Villa House to Lv.5 (Growtopia Sky Hall)!",
		icon = "🏡",
		rarity = "Epic",
		stat = "houseLevel",
		target = 5,
		rewardCoins = 8500,
		rewardGems = 70,
	},
}

-- Upgradable Personal Sky Villa Houses (Lv.1 .. MAX Lv.10).
-- Every level expands your floating home island, unlocks reusable indoor
-- stations (Seeds, Forge, World Door, Weather, Pets), adds up to 5 personal
-- Villa Plots, and grants a permanent passive Coin Multiplier!
GameConfig.HouseMaxLevel = 10
GameConfig.HouseTiers = {
	{
		level = 1,
		name = "Sky Garden Gazebo",
		icon = "⛺",
		rarity = "Common",
		cost = 0,
		floorSize = 38,
		plotCount = 2,
		coinBonusPct = 0,
		stations = { "Architect Console", "Return Portal", "Trophy Pedestal" },
		description = "Cozy floating starter villa with 2 Villa Plots, Return Portal & Architect Console.",
	},
	{
		level = 2,
		name = "Botanist Oak Cottage",
		icon = "🏡",
		rarity = "Common",
		cost = 450,
		floorSize = 42,
		plotCount = 2,
		coinBonusPct = 8,
		stations = { "Home Seed Terminal", "Warm Lantern Hearth" },
		description = "Adds Oak Conservatory walls, glowing Hearth & Home Seed Shop (+8% All Coins).",
	},
	{
		level = 3,
		name = "Sunroom Glass Villa",
		icon = "🪟",
		rarity = "Uncommon",
		cost = 1100,
		floorSize = 44,
		plotCount = 2,
		coinBonusPct = 16,
		stations = { "Home Pro Gear Stand", "Glass Atrium Panes" },
		description = "Glass atrium walls & Pro Gear upgrade workbench right inside (+16% All Coins).",
	},
	{
		level = 4,
		name = "Conservatory Forge Manor",
		icon = "⚒",
		rarity = "Rare",
		cost = 2400,
		floorSize = 48,
		plotCount = 3,
		coinBonusPct = 24,
		stations = { "Personal Blacksmith Anvil", "+3rd Villa Plot" },
		description = "Unlocks 3rd Villa Plot + Personal Forging Anvil on the marble wing (+24% Coins).",
	},
	{
		level = 5,
		name = "Growtopia Sky Hall",
		icon = "🚪",
		rarity = "Rare",
		cost = 4800,
		floorSize = 50,
		plotCount = 3,
		coinBonusPct = 32,
		stations = { "Indoor White World Door", "Home Weather Console" },
		description = "Adds White World Door & Weather Machine controller inside your home (+32% Coins).",
	},
	{
		level = 6,
		name = "Emerald Pet Sanctuary",
		icon = "🐉",
		rarity = "Epic",
		cost = 9000,
		floorSize = 52,
		plotCount = 3,
		coinBonusPct = 40,
		stations = { "Pet Sanctuary Perch", "Crystal Chandelier" },
		description = "Hanging chandelier & Pet Sanctuary station to adopt/level companions (+40% Coins).",
	},
	{
		level = 7,
		name = "Starlight Grand Estate",
		icon = "🌟",
		rarity = "Epic",
		cost = 16500,
		floorSize = 54,
		plotCount = 4,
		coinBonusPct = 48,
		stations = { "+4th Villa Plot", "Grand Entry Pillars" },
		description = "Expands terrace with a 4th Villa Plot & carved starlight portico (+48% Coins).",
	},
	{
		level = 8,
		name = "Dragonstone Keep",
		icon = "🏰",
		rarity = "Legendary",
		cost = 30000,
		floorSize = 56,
		plotCount = 4,
		coinBonusPct = 56,
		stations = { "Citadel Boss Portal", "Dragon Banners" },
		description = "Dragonstone buttresses & direct Boss Citadel Shrine right at home (+56% Coins).",
	},
	{
		level = 9,
		name = "Aether Observatory Villa",
		icon = "🔮",
		rarity = "Legendary",
		cost = 55000,
		floorSize = 58,
		plotCount = 4,
		coinBonusPct = 64,
		stations = { "Starlit Observatory Dome", "Aether Fountain" },
		description = "Crowned with a glowing Starlight Dome & Courtyard Aether Fountain (+64% Coins).",
	},
	{
		level = 10,
		name = "Celestial Sky Palace",
		icon = "👑",
		rarity = "Mythic",
		cost = 100000,
		floorSize = 60,
		plotCount = 5,
		coinBonusPct = 75,
		stations = { "+5th Celestial Plot", "Golden Palace Halo" },
		description = "MAX Tier Sky Palace! 5 Villa Plots, floating Golden Halo & +75% All Coins!",
	},
}

function GameConfig.GetHouseTier(level: number): (table?)
	local clamped = math.clamp(math.floor(level), 1, GameConfig.HouseMaxLevel)
	return GameConfig.HouseTiers[clamped]
end

-- Player-to-player trading (Growtopia-style). Players meet at a Trade Post
-- and exchange coins. Trades are distance-checked and peer-reviewed.
GameConfig.Trade = {
	maxDistance = 18, -- both traders must be within this to trade
	tradeCooldownSeconds = 2, -- min gap between trades per player
	maxTradeAmount = 100000, -- safety cap per single trade
}

-- Consumable boosts purchasable at the World Store. These are instant-use:
-- buy, activate immediately, and the effect lasts for its duration. Cooldowns
-- are tracked server-side per player (no inventory field = no data-loss risk).
-- Each: key, label, description, cost, and effect type + parameters.
GameConfig.Consumables = {
	items = {
		{
			key = "instantGrow",
			label = "🌱 Instant Grow",
			description = "Instantly matures every planted crop.",
			cost = 300,
			cooldownSeconds = 30,
			effect = "instantGrow",
		},
		{
			key = "superWater",
			label = "💧 Super Water",
			description = "Waters every planted crop to full.",
			cost = 200,
			cooldownSeconds = 20,
			effect = "superWater",
		},
		{
			key = "doublePayout",
			label = "💰 Double Payout",
			description = "2x harvest coins for 5 minutes.",
			cost = 500,
			cooldownSeconds = 60,
			effect = "doublePayout",
			duration = 300,
		},
		{
			key = "luckBoost",
			label = "🍀 Luck Boost",
			description = "Higher mutation chances for 10 minutes.",
			cost = 600,
			cooldownSeconds = 60,
			effect = "luckBoost",
			duration = 600,
		},
		{
			key = "harvestFever",
			label = "🔥 Harvest Fever",
			description = "3x harvest coins for 4 minutes.",
			cost = 1000,
			cooldownSeconds = 90,
			effect = "harvestFever",
			duration = 240,
		},
	},
}

-- Look up a consumable by key.
function GameConfig.GetConsumable(key: string): (table?)
	for _, item in ipairs(GameConfig.Consumables.items) do
		if item.key == key then
			return item
		end
	end
	return nil
end

-- ── Pets ────────────────────────────────────────────────────────────────────
-- Flying companion pets. Each pet is a server-owned model in Workspace, so
-- every client sees it (multiplayer). Pets fly around the world following
-- their owner — they can soar across the lobby, over the bridge, and around
-- the whole island (fly to any part of the world).
GameConfig.PetTypes = {
	fairy = {
		name = "Sky Fairy",
		species = "fairy",
		rarity = "Common",
		icon = "🧚",
		bodyColor = Color3.fromRGB(220, 150, 240),
		wingColor = Color3.fromRGB(170, 110, 210),
		accentColor = Color3.fromRGB(255, 224, 155),
		wingSize = 5,
		bodySize = 2,
		flightSpeed = 30,
		flightHeight = 12,
		orbitRadius = 7,
		cost = 900,
		coinBonus = 0.08,
		bossDps = 14,
	},
	wolf = {
		name = "Crystal Sky Wolf",
		species = "wolf",
		rarity = "Uncommon",
		icon = "🐺",
		bodyColor = Color3.fromRGB(122, 186, 238),
		wingColor = Color3.fromRGB(225, 244, 255),
		accentColor = Color3.fromRGB(90, 232, 255),
		wingSize = 4,
		bodySize = 2.6,
		flightSpeed = 28,
		flightHeight = 6.5,
		orbitRadius = 7.5,
		cost = 1500,
		coinBonus = 0.14,
		bossDps = 28,
	},
	owl = {
		name = "Emerald Star Owl",
		species = "owl",
		rarity = "Uncommon",
		icon = "🦉",
		bodyColor = Color3.fromRGB(68, 166, 108),
		wingColor = Color3.fromRGB(238, 226, 182),
		accentColor = Color3.fromRGB(255, 212, 92),
		wingSize = 6.2,
		bodySize = 2.4,
		flightSpeed = 29,
		flightHeight = 13,
		orbitRadius = 8,
		cost = 2100,
		coinBonus = 0.2,
		bossDps = 40,
	},
	drake = {
		name = "Night Drake",
		species = "dragon",
		rarity = "Rare",
		icon = "🐲",
		bodyColor = Color3.fromRGB(92, 68, 152),
		wingColor = Color3.fromRGB(52, 34, 88),
		accentColor = Color3.fromRGB(190, 118, 255),
		wingSize = 6.6,
		bodySize = 2.7,
		flightSpeed = 26,
		flightHeight = 14,
		orbitRadius = 8.5,
		cost = 3200,
		coinBonus = 0.28,
		bossDps = 68,
	},
	dragon = {
		name = "Crimson Sky Dragon",
		species = "dragon",
		rarity = "Epic",
		icon = "🐉",
		bodyColor = Color3.fromRGB(216, 62, 54),
		wingColor = Color3.fromRGB(128, 32, 28),
		accentColor = Color3.fromRGB(255, 198, 72),
		wingSize = 7.6,
		bodySize = 3.1,
		flightSpeed = 24,
		flightHeight = 15.5,
		orbitRadius = 9.5,
		cost = 5500,
		coinBonus = 0.4,
		bossDps = 115,
	},
	griffin = {
		name = "Golden Griffin",
		species = "griffin",
		rarity = "Epic",
		icon = "🦅",
		bodyColor = Color3.fromRGB(228, 182, 76),
		wingColor = Color3.fromRGB(250, 238, 198),
		accentColor = Color3.fromRGB(255, 224, 110),
		wingSize = 8.0,
		bodySize = 3.0,
		flightSpeed = 25,
		flightHeight = 15,
		orbitRadius = 10,
		cost = 8000,
		coinBonus = 0.55,
		bossDps = 155,
	},
	phoenix = {
		name = "Solar Phoenix",
		species = "phoenix",
		rarity = "Legendary",
		icon = "🔥",
		bodyColor = Color3.fromRGB(255, 122, 38),
		wingColor = Color3.fromRGB(255, 206, 68),
		accentColor = Color3.fromRGB(255, 245, 160),
		wingSize = 8.2,
		bodySize = 3.0,
		flightSpeed = 30,
		flightHeight = 17,
		orbitRadius = 9.5,
		cost = 14000,
		coinBonus = 0.8,
		bossDps = 230,
	},
	void_dragon = {
		name = "Aether Void Wyrm",
		species = "dragon",
		rarity = "Mythic",
		icon = "🌌",
		bodyColor = Color3.fromRGB(48, 36, 94),
		wingColor = Color3.fromRGB(142, 74, 248),
		accentColor = Color3.fromRGB(110, 245, 255),
		wingSize = 9.2,
		bodySize = 3.5,
		flightSpeed = 27,
		flightHeight = 18,
		orbitRadius = 11,
		cost = 30000,
		coinBonus = 1.25,
		bossDps = 420,
	},
}

-- Ordered list of pets for the shop UI (cheapest -> most expensive).
GameConfig.PetShop = { "fairy", "wolf", "owl", "drake", "dragon", "griffin", "phoenix", "void_dragon" }
GameConfig.PetMaxLevel = 50

-- Look up a pet type by key.
function GameConfig.GetPetType(key: string): (table?)
	return GameConfig.PetTypes[key]
end

-- ── Land expansion ─────────────────────────────────────────────────────────
-- Buyable sky land slots. Each purchase adds a new floating island + 2 extra
-- farmable garden plots + a connecting bridge/path, and can be upgraded Lv1..10.
GameConfig.LandMaxTier = 10
GameConfig.LandSlots = {
	{
		id = "east1",
		label = "East Meadow",
		description = "Floating east meadow adding +2 Sky Farm Plots & crystal cliffs.",
		center = Vector3.new(95, 48, 0),
		size = Vector3.new(40, 6, 40),
		price = 800,
		plotCount = 2,
	},
	{
		id = "west1",
		label = "West Meadow",
		description = "Floating west meadow adding +2 Sky Farm Plots & timber groves.",
		center = Vector3.new(-95, 48, 0),
		size = Vector3.new(40, 6, 40),
		price = 800,
		plotCount = 2,
	},
	{
		id = "south1",
		label = "South Grove",
		description = "Wooded sky grove south of Cloud Market adding +2 Sky Farm Plots.",
		center = Vector3.new(0, 48, 108),
		size = Vector3.new(44, 6, 40),
		price = 1200,
		plotCount = 2,
	},
	{
		id = "se1",
		label = "Southeast Highlands",
		description = "Highlands plateau to the southeast adding +2 Sky Farm Plots.",
		center = Vector3.new(74, 48, 74),
		size = Vector3.new(38, 6, 38),
		price = 1800,
		plotCount = 2,
	},
	{
		id = "sw1",
		label = "Southwest Highlands",
		description = "Highlands plateau to the southwest adding +2 Sky Farm Plots.",
		center = Vector3.new(-74, 48, 74),
		size = Vector3.new(38, 6, 38),
		price = 1800,
		plotCount = 2,
	},
	{
		id = "nw_orchard",
		label = "Northwest Star Orchard",
		description = "Starlit northern sky terrace adding +2 Sky Farm Plots.",
		center = Vector3.new(-76, 48, -72),
		size = Vector3.new(38, 6, 38),
		price = 3200,
		plotCount = 2,
	},
	{
		id = "ne_aether",
		label = "Northeast Aether Terraces",
		description = "High-altitude crystal terrace adding +2 Sky Farm Plots.",
		center = Vector3.new(76, 48, -72),
		size = Vector3.new(38, 6, 38),
		price = 3200,
		plotCount = 2,
	},
	{
		id = "far_east",
		label = "Far East Sanctuary",
		description = "Grand sanctuary past the eastern bridge adding +2 Mythic Plots.",
		center = Vector3.new(146, 48, 8),
		size = Vector3.new(38, 6, 38),
		price = 5000,
		plotCount = 2,
	},
}

-- Look up a land slot by id.
function GameConfig.GetLandSlot(id: string): (table?)
	for _, slot in ipairs(GameConfig.LandSlots) do
		if slot.id == id then
			return slot
		end
	end
	return nil
end

-- Economy and progression.
GameConfig.Economy = {
	startCoins = 50, -- every new player's starting balance
	freeStarterSeed = "Sunberry", -- the free seed given in the first 30 seconds
	freeStarterSeedCount = 1,
	rebirthCost = 250_000, -- Sky Ascension base threshold (scales cleanly by ascension level, unlimited!)
	rebirthMultiplierPerLevel = 0.35, -- +35% all coins, mining & boss power per Ascension
	deliveryBonusMultiplier = 1.5, -- delivering a crate pays a bonus vs. harvesting in place
}

function GameConfig.GetRebirthCost(currentRebirths: number): number
	return math.floor(GameConfig.Economy.rebirthCost * (1.35 ^ math.max(0, currentRebirths)))
end

-- Pro-MAX 25-tier progression system across all 4 core tools.
local RANK_NAMES = {
	"Wood", "Copper", "Bronze", "Iron", "Steel",
	"Silver", "Gold", "Platinum", "Cobalt", "Sapphire",
	"Emerald", "Ruby", "Obsidian", "Mithril", "Starlight",
	"Solar", "Lunar", "Eclipse", "Crystal", "Dragonic",
	"Celestial", "Astral", "Void", "Aether", "Omega MAX",
}

local function buildToolTiers(baseCost: number, factor: number): { ToolTier }
	local list: { ToolTier } = {}
	for i, rankName in ipairs(RANK_NAMES) do
		local cost = if i == 1 then baseCost else math.floor(baseCost * (factor ^ (i - 1)) / 10) * 10
		table.insert(list, { name = rankName, cost = cost })
	end
	return list
end

local tools: { [string]: ToolData } = {
	wateringCan = {
		name = "Watering Can",
		tiers = buildToolTiers(120, 1.52),
	},
	harvestBasket = {
		name = "Harvest Basket",
		tiers = buildToolTiers(150, 1.52),
	},
	pickaxe = {
		name = "Sky Pickaxe",
		tiers = buildToolTiers(180, 1.54),
	},
	skyBlade = {
		name = "Celestial Blade",
		tiers = buildToolTiers(220, 1.55),
	},
}
GameConfig.Tools = tools
GameConfig.MaxToolTier = #RANK_NAMES

local waterAoe = {}
local basketAoe = {}
for i = 1, #RANK_NAMES do
	waterAoe[i] = if i == 1 then 0 else (7 + i * 1.4)
	basketAoe[i] = 4 + (i - 1) * 1.6
end

GameConfig.ToolEffects = {
	waterBaseGrowth = 0.5,
	waterTierGrowthBonus = 0.08,
	waterAoeRadiusByTier = waterAoe,
	basketAoeRadiusByTier = basketAoe,
}

function GameConfig.GetPickaxeDamage(tier: number): number
	return math.floor(15 * (1.30 ^ math.max(0, tier - 1)))
end

function GameConfig.GetBladeDamage(tier: number): number
	return math.floor(24 * (1.32 ^ math.max(0, tier - 1)))
end

-- ── Mining Ores ────────────────────────────────────────────────────────────
GameConfig.OreList = { "SkyCopper", "Sunstone", "StarCrystal", "AzureMithril", "VoidObsidian", "Aetherium", "BossCore" }
GameConfig.Ores = {
	SkyCopper = {
		name = "Sky Copper",
		icon = "🪨",
		rarity = "Common",
		hp = 45,
		coinValue = 28,
		color = Color3.fromRGB(214, 132, 74),
		minTier = 1,
		respawnSeconds = 7,
	},
	Sunstone = {
		name = "Sunstone Amber",
		icon = "🔶",
		rarity = "Uncommon",
		hp = 140,
		coinValue = 85,
		color = Color3.fromRGB(255, 198, 72),
		minTier = 2,
		respawnSeconds = 9,
	},
	StarCrystal = {
		name = "Star Crystal",
		icon = "💠",
		rarity = "Rare",
		hp = 420,
		coinValue = 240,
		color = Color3.fromRGB(118, 224, 255),
		minTier = 4,
		respawnSeconds = 11,
	},
	AzureMithril = {
		name = "Azure Mithril",
		icon = "🔷",
		rarity = "Epic",
		hp = 1200,
		coinValue = 680,
		color = Color3.fromRGB(96, 152, 255),
		minTier = 7,
		respawnSeconds = 13,
	},
	VoidObsidian = {
		name = "Void Obsidian",
		icon = "🟣",
		rarity = "Legendary",
		hp = 3600,
		coinValue = 1900,
		color = Color3.fromRGB(172, 92, 255),
		minTier = 10,
		respawnSeconds = 15,
	},
	Aetherium = {
		name = "Aetherium Core",
		icon = "✨",
		rarity = "Mythic",
		hp = 10000,
		coinValue = 5400,
		color = Color3.fromRGB(255, 110, 196),
		minTier = 13,
		respawnSeconds = 18,
	},
	BossCore = {
		name = "Guardian Core",
		icon = "🔮",
		rarity = "Mythic",
		hp = 0, -- Boss Arena exclusive drop
		coinValue = 9000,
		color = Color3.fromRGB(255, 224, 96),
		minTier = 99,
		respawnSeconds = 999,
	},
}

-- ── Crafting Forge Recipes ─────────────────────────────────────────────────
GameConfig.CraftOrder = {
	"GrowthElixir",
	"PetFeastCore",
	"StarlightPickCharm",
	"EmeraldHarvestRelic",
	"DragonbaneCharm",
	"CelestialCrown",
}
GameConfig.CraftRecipes = {
	GrowthElixir = {
		key = "GrowthElixir",
		name = "Botanical Growth Elixir",
		icon = "🧪",
		rarity = "Uncommon",
		kind = "consumable",
		description = "Surges all planted Sky Plots by +60% growth & waters them.",
		costCoins = 120,
		ingredients = { SkyCopper = 3, Sunstone = 2 },
	},
	PetFeastCore = {
		key = "PetFeastCore",
		name = "Mythic Pet Core",
		icon = "🍖",
		rarity = "Rare",
		kind = "consumable",
		description = "Immediately levels up your active Pet by +1 Level (up to MAX Lv.50).",
		costCoins = 350,
		ingredients = { Sunstone = 3, StarCrystal = 2 },
	},
	StarlightPickCharm = {
		key = "StarlightPickCharm",
		name = "Starlight Pick Charm",
		icon = "⛏",
		rarity = "Rare",
		kind = "relic",
		description = "Permanent Gear: +70% Pickaxe Mining Damage on all Quarry veins.",
		costCoins = 800,
		ingredients = { SkyCopper = 5, StarCrystal = 4 },
	},
	EmeraldHarvestRelic = {
		key = "EmeraldHarvestRelic",
		name = "Emerald Harvest Relic",
		icon = "🍀",
		rarity = "Epic",
		kind = "relic",
		description = "Permanent Gear: +65% Crop Coins & +20% Golden/Galaxy Mutation luck.",
		costCoins = 1800,
		ingredients = { Sunstone = 5, AzureMithril = 3 },
	},
	DragonbaneCharm = {
		key = "DragonbaneCharm",
		name = "Dragonbane Charm",
		icon = "⚔",
		rarity = "Legendary",
		kind = "relic",
		description = "Permanent Gear: +85% Blade Damage against all Sky Citadel Bosses.",
		costCoins = 4200,
		ingredients = { AzureMithril = 4, VoidObsidian = 3 },
	},
	CelestialCrown = {
		key = "CelestialCrown",
		name = "Celestial Pro Crown",
		icon = "👑",
		rarity = "Mythic",
		kind = "relic",
		description = "Ultimate Relic: +125% Coins, +125% Mining Power & +125% Boss Damage!",
		costCoins = 15000,
		ingredients = { VoidObsidian = 5, Aetherium = 3, BossCore = 2 },
	},
}

-- ── Boss Citadel Arena ─────────────────────────────────────────────────────
GameConfig.BossOrder = { "crystal_golem", "ignis_wyrm", "void_overlord" }
GameConfig.Bosses = {
	crystal_golem = {
		id = "crystal_golem",
		name = "Elder Crystal Golem",
		icon = "🗿",
		rarity = "Rare",
		maxHp = 1800,
		attackDamage = 18,
		coinReward = 1600,
		gemReward = 15,
		oreDrops = { StarCrystal = 3, AzureMithril = 1, BossCore = 1 },
		bodyColor = Color3.fromRGB(98, 128, 178),
		coreColor = Color3.fromRGB(118, 228, 255),
		scale = 1.0,
	},
	ignis_wyrm = {
		id = "ignis_wyrm",
		name = "Ignis Sky Wyrm",
		icon = "🐉",
		rarity = "Legendary",
		maxHp = 8500,
		attackDamage = 26,
		coinReward = 6500,
		gemReward = 45,
		oreDrops = { AzureMithril = 3, VoidObsidian = 2, BossCore = 1 },
		bodyColor = Color3.fromRGB(194, 52, 46),
		coreColor = Color3.fromRGB(255, 198, 64),
		scale = 1.25,
	},
	void_overlord = {
		id = "void_overlord",
		name = "Void Aether Overlord",
		icon = "👁",
		rarity = "Mythic",
		maxHp = 35000,
		attackDamage = 35,
		coinReward = 22000,
		gemReward = 140,
		oreDrops = { VoidObsidian = 4, Aetherium = 3, BossCore = 2 },
		bodyColor = Color3.fromRGB(48, 32, 82),
		coreColor = Color3.fromRGB(214, 96, 255),
		scale = 1.5,
	},
}

-- Delivery cart and Cloud Market.
GameConfig.Delivery = {
	cartCapacity = 6,
	treatValueMultiplier = 2.5,
	mixerPosition = Vector3.new(0, GameConfig.World.islandTopY + 1, 18),
	marketZone = Vector3.new(0, GameConfig.World.islandTopY + 1, 60),
	marketZoneSize = Vector3.new(44, 2, 44),
	bridge = Vector3.new(0, GameConfig.World.islandTopY - 0.5, 35),
	bridgeSize = Vector3.new(24, 1, 50),
	-- Solid floor under the Cloud Market so the cart has somewhere to drive
	-- once it leaves the bridge (the Baseplate is now far below the island).
	marketPlatform = Vector3.new(0, GameConfig.World.islandTopY - 1, 60),
	cartSpawn = Vector3.new(-16, GameConfig.World.islandTopY + 1, 14),
	cartCrateMaxDistance = 14, -- a crate farther than this from the cart is "dropped"
	cartCrateDropYOffset = 12, -- a crate this far below the cart is "dropped"
	cartDriveSpeed = 28,
	cartTurnSpeed = 1.5,
	cashoutCooldownSeconds = 2,
	vipGoldenCartMultiplier = 2, -- team-wide delivery bonus while a VIP is online
}

local treatProducts: { [string]: TreatProduct } = {
	SkyJam = { displayName = "Sky Jam Crate", valueMultiplier = GameConfig.Delivery.treatValueMultiplier },
	StarCake = { displayName = "Star Cake", valueMultiplier = GameConfig.Delivery.treatValueMultiplier },
}
GameConfig.TreatProducts = treatProducts

function GameConfig.GetCrateCropName(crateName: string): string?
	if GameConfig.Crops[crateName] then
		return crateName
	end
	for productName in pairs(GameConfig.TreatProducts) do
		local prefix = productName .. "_"
		if string.sub(crateName, 1, #prefix) == prefix then
			local cropName = string.sub(crateName, #prefix + 1)
			if GameConfig.Crops[cropName] then
				return cropName
			end
		end
	end
	return nil
end

function GameConfig.GetCrateValueMultiplier(crateName: string): number
	for productName, product in pairs(GameConfig.TreatProducts) do
		local prefix = productName .. "_"
		if string.sub(crateName, 1, #prefix) == prefix
			and GameConfig.Crops[string.sub(crateName, #prefix + 1)]
		then
			return product.valueMultiplier
		end
	end
	return 1
end

function GameConfig.GetTreatProduct(crateName: string): string?
	for productName in pairs(GameConfig.TreatProducts) do
		local prefix = productName .. "_"
		if string.sub(crateName, 1, #prefix) == prefix
			and GameConfig.Crops[string.sub(crateName, #prefix + 1)]
		then
			return productName
		end
	end
	return nil
end

-- Look up a purchasable weather item by its key.
function GameConfig.GetWeatherItem(key: string): (table?)
	for _, item in ipairs(GameConfig.WeatherShop.items) do
		if item.key == key then
			return item
		end
	end
	return nil
end

-- Build the list of weather shop items for the UI.
function GameConfig.GetWeatherShopList(): { table }
	local list: { table } = {}
	for _, item in ipairs(GameConfig.WeatherShop.items) do
		table.insert(list, item)
	end
	return list
end

-- Monetization catalog. Prices are never hardcoded: IDs are resolved at
-- runtime through MarketplaceService:GetProductInfoAsync so Roblox Plus
-- subscriber discounts display accurately.
local passes: { [string]: PassEntry } = {
	AutoWaterCan = {
		name = "Auto-Water Can",
		icon = "💧",
		rarity = "Uncommon",
		recommendedRobux = 149,
		description = "Plots automatically water themselves while you play on the sky island.",
		productId = 0,
	},
	MegaHarvestBasket = {
		name = "Mega Harvest Basket",
		icon = "🧺",
		rarity = "Rare",
		recommendedRobux = 249,
		description = "2x Harvest AoE radius & permanent +25% Crop Coin Payout!",
		productId = 0,
	},
	AutoCollectMagnet = {
		name = "Magnet Harvest Aura",
		icon = "🧲",
		rarity = "Rare",
		recommendedRobux = 299,
		description = "Automatically collects dropped Crop Crates across your sky farms!",
		productId = 0,
	},
	VIPGoldenCart = {
		name = "VIP Golden Cart (2x Team)",
		icon = "🛒",
		rarity = "Epic",
		recommendedRobux = 349,
		description = "Golden delivery cart + 2x Cloud Market payout for the whole server!",
		productId = 0,
	},
	ExtraPlotSlot = {
		name = "+1 Sky Plot Slot",
		icon = "🌱",
		rarity = "Epic",
		recommendedRobux = 399,
		description = "Unlocks an extra conservatory plot for everyone on the server.",
		productId = 0,
	},
	VIPSkyCrown = {
		name = "VIP Celestial Crown",
		icon = "👑",
		rarity = "Mythic",
		badge = "BEST VALUE",
		recommendedRobux = 699,
		description = "[VIP] tag + permanent +50% All Coins, Mining & Boss Damage + 2x Daily Rewards!",
		productId = 0,
	},
}

local products: { [string]: ProductEntry } = {
	StarterBundle = {
		name = "Pro Sky Starter Pack",
		icon = "🚀",
		rarity = "Mythic",
		badge = "STARTER DEAL",
		recommendedRobux = 79,
		description = "+2,500 Coins, +50 Gems & instant 5m 2x Payout + Luck Boost!",
		productId = 0,
		coins = 2500,
		gems = 50,
		bundle = true,
	},
	ServerPartyBoost = {
		name = "Server 2x Party Boost (15m)",
		icon = "🎉",
		rarity = "Legendary",
		badge = "SERVER x2",
		recommendedRobux = 199,
		description = "Triggers 2x All Coins & Boss Loot for EVERY player for 15 minutes!",
		productId = 0,
		partyMinutes = 15,
	},
	TriggerRainbowRain = {
		name = "Server 3x Rainbow Rain",
		icon = "🌈",
		rarity = "Epic",
		recommendedRobux = 49,
		description = "Triggers a server-wide 3x growth Rainbow Rain with global shoutout.",
		productId = 0,
	},
	TriggerStarfallEvent = {
		name = "Server Starfall Storm",
		icon = "🌠",
		rarity = "Epic",
		recommendedRobux = 149,
		description = "Triggers a server-wide Golden/Galaxy Starfall mutation storm!",
		productId = 0,
	},
	GemPouchSmall = {
		name = "Emerald Gem Pouch (+120 Gems)",
		icon = "💎",
		rarity = "Rare",
		recommendedRobux = 69,
		description = "Instantly receive 120 Sky Gems for Pet boosts, Elixirs & Ore Packs.",
		productId = 0,
		gems = 120,
	},
	GemVaultLarge = {
		name = "Royal Gem Vault (+550 Gems)",
		icon = "👑",
		rarity = "Mythic",
		badge = "BEST VALUE",
		recommendedRobux = 299,
		description = "Best value Gem Vault! Instantly receive 550 Sky Gems.",
		productId = 0,
		gems = 550,
	},
	StarterCoinPack = {
		name = "Royal Coin Chest (+5,000 Coins)",
		icon = "🪙",
		rarity = "Uncommon",
		recommendedRobux = 99,
		description = "Instant 5,000 Coins to buy seeds, tools, or unlock Sky Islands.",
		productId = 0,
		coins = 5000,
	},
}

GameConfig.Monetization = {
	passes = passes,
	products = products,
	passOrder = { "AutoWaterCan", "MegaHarvestBasket", "AutoCollectMagnet", "VIPGoldenCart", "ExtraPlotSlot", "VIPSkyCrown" },
	productOrder = { "StarterBundle", "TriggerRainbowRain", "GemPouchSmall", "StarterCoinPack", "TriggerStarfallEvent", "ServerPartyBoost", "GemVaultLarge" },
	-- Optional paid "private island" pass. When 0 the game politely guides
	-- players to Roblox's built-in private server UI instead.
	privateServerPassId = 0,
}

-- Official Roblox Group Perks (paste your Group ID after creating your Roblox Group)
GameConfig.Group = {
	groupId = 0,
	name = "Sky Greenhouse Official",
	coinBonus = 0.15, -- +15% All Coins forever for Group Members
	joinGiftCoins = 500,
	joinGiftGems = 15,
	updateCodeHint = "Join our Roblox Group for +15% Coins Forever & weekly update Promo Codes!",
}

-- ── Gem Shop (gives earned & purchased Gems real progression value) ──────────
GameConfig.GemOrder = { "GemDoubleBoost", "GemLuckCharm", "GemPetLevelUp", "GemOreBundle" }
GameConfig.GemShop = {
	GemDoubleBoost = {
		key = "GemDoubleBoost",
		name = "30m Golden Harvest Elixir",
		icon = "💰",
		rarity = "Rare",
		description = "2x Harvest Coins for 30 minutes (stacks with VIP & Party Boost!).",
		costGems = 35,
	},
	GemLuckCharm = {
		key = "GemLuckCharm",
		name = "30m Starlight Luck Elixir",
		icon = "🍀",
		rarity = "Epic",
		description = "Massively boosts Golden & Galaxy crop mutation chance for 30m.",
		costGems = 40,
	},
	GemPetLevelUp = {
		key = "GemPetLevelUp",
		name = "Dragonic Pet Candy (+1 Lv)",
		icon = "🐉",
		rarity = "Legendary",
		description = "Instantly levels up your equipped Dragon/Sky Pet by +1 Lv (Max Lv.50).",
		costGems = 50,
	},
	GemOreBundle = {
		key = "GemOreBundle",
		name = "Royal Forge Ore Chest",
		icon = "🔮",
		rarity = "Mythic",
		description = "+5 Star Crystals, +3 Azure Mithril, and +1 Guardian Boss Core!",
		costGems = 85,
	},
}

-- ── 7-Day Daily Login Streak (boosts D1/D7 player return rate) ───────────────
GameConfig.DailyRewards = {
	{ day = 1, coins = 350, gems = 8, icon = "🪙", rarity = "Common", label = "Welcome Gift" },
	{ day = 2, coins = 750, gems = 12, icon = "🌱", rarity = "Uncommon", label = "Sky Sprout" },
	{ day = 3, coins = 1400, gems = 18, icon = "💎", rarity = "Rare", label = "Crystal Bonus" },
	{ day = 4, coins = 2500, gems = 25, icon = "🌦", rarity = "Rare", label = "Storm Gift" },
	{ day = 5, coins = 4500, gems = 35, icon = "🐉", rarity = "Epic", label = "Dragon Cache" },
	{ day = 6, coins = 8000, gems = 50, icon = "⚔", rarity = "Legendary", label = "Citadel Spoils" },
	{ day = 7, coins = 20000, gems = 120, icon = "👑", rarity = "Mythic", label = "Royal Jackpot!" },
}

-- ── Session Playtime Gift Track (boosts session length & Premium Payouts) ──
GameConfig.PlaytimeRewards = {
	{ id = 1, minutes = 5, coins = 400, gems = 6, icon = "🎁", rarity = "Common", label = "5 Min Welcome" },
	{ id = 2, minutes = 10, coins = 900, gems = 12, icon = "🌟", rarity = "Uncommon", label = "10 Min Spark" },
	{ id = 3, minutes = 20, coins = 2000, gems = 20, icon = "💎", rarity = "Rare", label = "20 Min Explorer" },
	{ id = 4, minutes = 35, coins = 4500, gems = 35, icon = "🔥", rarity = "Epic", label = "35 Min Champion" },
	{ id = 5, minutes = 60, coins = 12000, gems = 75, icon = "👑", rarity = "Mythic", label = "60 Min Legend!" },
}

-- ── Creator & Community Promo Codes (share on Group/Discord/YouTube) ───────
GameConfig.PromoCodes = {
	SKYLAUNCH = { coins = 500, gems = 15, label = "Sky Launch Gift" },
	GROWTOPIA = { coins = 800, gems = 20, label = "World Door Tribute" },
	DRAGONS = { coins = 1200, gems = 25, label = "Dragon Tamer Bonus" },
	PRO2026 = { coins = 2000, gems = 35, label = "Pro Farmer Pack" },
}

return GameConfig
