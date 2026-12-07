--!strict
-- ServerScriptService/DataManager.luau
-- Player persistence layer. Saves Coins, Gems, TotalHarvests, Rebirths,
-- ToolLevel, UnlockedSeeds (plus a few extended fields) to a DataStore with
-- pcall retries, normalization for schema changes, and an auto-save every
-- 60 seconds.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))

local DataManager = {}

export type PassFlags = { [string]: boolean }

export type PlayerData = {
	coins: number,
	gems: number,
	totalHarvests: number,
	rebirths: number,
	toolLevel: number, -- watering can tier (1..25)
	basketLevel: number, -- harvest basket tier (1..25)
	pickaxeLevel: number, -- sky pickaxe tier (1..25)
	bladeLevel: number, -- celestial blade tier (1..25)
	unlockedSeeds: { [string]: boolean },
	seedInventory: { [string]: number },
	crates: { [string]: number },
	ores: { [string]: number },
	equippedRelics: { [string]: boolean },
	passFlags: PassFlags,
	processedReceipts: { [string]: boolean },
	unlockedPlots: number,
	firstHarvestCompleted: boolean,
	weatherTickets: { [string]: number },
	ownedWeathers: { [string]: boolean },
	pets: { [string]: boolean },
	petLevels: { [string]: number },
	activePet: string?,
	bossKills: number,
	oresMined: number,
	craftedItems: number,
	storyClaimed: { [string]: boolean },
	lastDailyDay: number,
	dailyStreak: number,
	redeemedCodes: { [string]: boolean },
	groupGiftClaimed: boolean,
	houseLevel: number,
}

local DATASTORE_NAME = "CoOpSkyGreenhouseData"
local SAVE_INTERVAL_SECONDS = 60
local MAX_SAVE_RETRIES = 3

local sessions: { [Player]: PlayerData } = {}
local loadingPlayers: { [Player]: boolean } = {}
local dataStore: DataStore?
local autosaveAccumulator = 0
local initialized = false

local function defaultData(): PlayerData
	local starterSeed = GameConfig.Economy.freeStarterSeed
	return {
		coins = GameConfig.Economy.startCoins,
		gems = 0,
		totalHarvests = 0,
		rebirths = 0,
		toolLevel = 1,
		basketLevel = 1,
		pickaxeLevel = 1,
		bladeLevel = 1,
		unlockedSeeds = { [starterSeed] = true },
		seedInventory = { [starterSeed] = GameConfig.Economy.freeStarterSeedCount },
		crates = {},
		ores = {},
		equippedRelics = {},
		passFlags = {},
		processedReceipts = {},
		unlockedPlots = 0,
		firstHarvestCompleted = false,
		weatherTickets = {},
		ownedWeathers = { DefaultSky = true },
		pets = {},
		petLevels = {},
		activePet = nil,
		bossKills = 0,
		oresMined = 0,
		craftedItems = 0,
		storyClaimed = {},
		lastDailyDay = 0,
		dailyStreak = 0,
		redeemedCodes = {},
		groupGiftClaimed = false,
		houseLevel = 1,
	}
end

local function normalize(raw: any): PlayerData
	local data = defaultData()
	if type(raw) == "table" then
		local function integer(value: any, default: number): number
			if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
				return default
			end
			return math.max(0, math.floor(value))
		end

		data.coins = integer(raw.coins, data.coins)
		data.gems = integer(raw.gems, data.gems)
		data.totalHarvests = integer(raw.totalHarvests, data.totalHarvests)
		data.rebirths = integer(raw.rebirths, data.rebirths)
		data.toolLevel = math.clamp(integer(raw.toolLevel, data.toolLevel), 1, #GameConfig.Tools.wateringCan.tiers)
		data.basketLevel = math.clamp(integer(raw.basketLevel, data.basketLevel), 1, #GameConfig.Tools.harvestBasket.tiers)
		data.pickaxeLevel = math.clamp(integer(raw.pickaxeLevel, data.pickaxeLevel), 1, #GameConfig.Tools.pickaxe.tiers)
		data.bladeLevel = math.clamp(integer(raw.bladeLevel, data.bladeLevel), 1, #GameConfig.Tools.skyBlade.tiers)
		data.unlockedPlots = integer(raw.unlockedPlots, data.unlockedPlots)
		data.firstHarvestCompleted = raw.firstHarvestCompleted == true
		data.bossKills = integer(raw.bossKills, 0)
		data.oresMined = integer(raw.oresMined, 0)
		data.craftedItems = integer(raw.craftedItems, 0)
		data.lastDailyDay = integer(raw.lastDailyDay, 0)
		data.dailyStreak = math.clamp(integer(raw.dailyStreak, 0), 0, 7)
		data.groupGiftClaimed = raw.groupGiftClaimed == true
		data.houseLevel = math.clamp(integer(raw.houseLevel, 1), 1, GameConfig.HouseMaxLevel)

		if type(raw.passFlags) == "table" then
			for name, enabled in pairs(raw.passFlags) do
				if type(name) == "string" and type(enabled) == "boolean"
					and GameConfig.Monetization.passes[name] ~= nil
				then
					data.passFlags[name] = enabled
				end
			end
		end
		if type(raw.seedInventory) == "table" then
			if data.firstHarvestCompleted then
				data.seedInventory = {}
			end
			for name, count in pairs(raw.seedInventory) do
				if type(name) == "string" and GameConfig.Crops[name] ~= nil then
					local normalizedCount = integer(count, 0)
					if normalizedCount > 0 then
						data.seedInventory[name] = normalizedCount
					end
				end
			end
		end
		if type(raw.unlockedSeeds) == "table" then
			for name, unlocked in pairs(raw.unlockedSeeds) do
				if type(name) == "string" and type(unlocked) == "boolean"
					and GameConfig.Crops[name] ~= nil
				then
					data.unlockedSeeds[name] = unlocked
				end
			end
		end
		if type(raw.crates) == "table" then
			for name, count in pairs(raw.crates) do
				if type(name) == "string" and GameConfig.GetCrateCropName(name) ~= nil then
					local normalizedCount = integer(count, 0)
					if normalizedCount > 0 then
						data.crates[name] = normalizedCount
					end
				end
			end
		end
		if type(raw.ores) == "table" then
			for oreKey, count in pairs(raw.ores) do
				if type(oreKey) == "string" and GameConfig.Ores[oreKey] ~= nil then
					local n = integer(count, 0)
					if n > 0 then
						data.ores[oreKey] = n
					end
				end
			end
		end
		if type(raw.equippedRelics) == "table" then
			for relicKey, owned in pairs(raw.equippedRelics) do
				if type(relicKey) == "string" and owned == true and GameConfig.CraftRecipes[relicKey] ~= nil then
					data.equippedRelics[relicKey] = true
				end
			end
		end
		if type(raw.processedReceipts) == "table" then
			for receiptId, processed in pairs(raw.processedReceipts) do
				if type(receiptId) == "string" and processed == true then
					data.processedReceipts[receiptId] = true
				end
			end
		end
		if type(raw.weatherTickets) == "table" then
			for key, count in pairs(raw.weatherTickets) do
				if type(key) == "string" and GameConfig.GetWeatherItem(key) ~= nil then
					local normalizedCount = integer(count, 0)
					if normalizedCount > 0 then
						data.weatherTickets[key] = normalizedCount
					end
				end
			end
		end
		if type(raw.ownedWeathers) == "table" then
			for key, owned in pairs(raw.ownedWeathers) do
				if type(key) == "string" and owned == true and GameConfig.GetWeatherMachine(key) ~= nil then
					data.ownedWeathers[key] = true
				end
			end
		end
		data.ownedWeathers.DefaultSky = true
		if type(raw.storyClaimed) == "table" then
			for key, claimed in pairs(raw.storyClaimed) do
				if claimed == true then
					data.storyClaimed[tostring(key)] = true
				end
			end
		end
		if type(raw.redeemedCodes) == "table" then
			for codeKey, used in pairs(raw.redeemedCodes) do
				if type(codeKey) == "string" and used == true then
					data.redeemedCodes[codeKey] = true
				end
			end
		end
		if type(raw.pets) == "table" then
			for key, owned in pairs(raw.pets) do
				if type(key) == "string" and GameConfig.GetPetType(key) ~= nil
					and owned == true then
					data.pets[key] = true
					data.petLevels[key] = 1
				end
			end
		end
		if type(raw.petLevels) == "table" then
			for key, lvl in pairs(raw.petLevels) do
				if type(key) == "string" and data.pets[key] then
					data.petLevels[key] = math.clamp(integer(lvl, 1), 1, GameConfig.PetMaxLevel)
				end
			end
		end
		if type(raw.activePet) == "string" and GameConfig.GetPetType(raw.activePet) ~= nil then
			if data.pets[raw.activePet] then
				data.activePet = raw.activePet
			end
		end
	end
	return data
end

local function saveWithRetry(player: Player, data: PlayerData): boolean
	if not dataStore then
		return false
	end
	local key = "player_" .. tostring(player.UserId)
	local lastError: any = nil
	for attempt = 1, MAX_SAVE_RETRIES do
		local ok, err = pcall(function()
			dataStore:SetAsync(key, data)
		end)
		if ok then
			return true
		end
		lastError = err
		task.wait(0.5 * attempt)
	end
	warn("[CoOp] DataManager: save failed for " .. player.Name .. " after "
		.. tostring(MAX_SAVE_RETRIES) .. " attempts: " .. tostring(lastError))
	return false
end

function DataManager.SavePlayer(player: Player): boolean
	local data = sessions[player]
	if not data or not dataStore then
		return false
	end
	return saveWithRetry(player, data)
end

function DataManager.SaveAll()
	for player in pairs(sessions) do
		DataManager.SavePlayer(player)
	end
end

local function syncLeaderstats(player: Player, data: PlayerData)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		local folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
		ls = folder
	end
	local function setStat(statName: string, val: number)
		local v = ls:FindFirstChild(statName)
		if not v or not v:IsA("IntValue") then
			local nv = Instance.new("IntValue")
			nv.Name = statName
			nv.Value = val
			nv.Parent = ls
		else
			(v :: IntValue).Value = val
		end
	end
	setStat("Coins", math.floor(data.coins))
	setStat("Gems", math.floor(data.gems))
	setStat("Ascensions", math.floor(data.rebirths))
	setStat("Bosses", math.floor(data.bossKills))
	player:SetAttribute("ToolLevel", data.toolLevel)
	player:SetAttribute("BasketLevel", data.basketLevel)
	player:SetAttribute("PickaxeLevel", data.pickaxeLevel)
	player:SetAttribute("BladeLevel", data.bladeLevel)
end

-- Broadcasts the player's own data to their client only (never other
-- players' data). Coins earned in loop are persisted by the 60s auto-save
-- and the leave-time save; purchases additionally call SavePlayer directly.
function DataManager.NotifyChanged(player: Player)
	local data = sessions[player]
	if data then
		syncLeaderstats(player, data)
	end
	local event = RemoteManager.GetEvent("PlayerDataUpdated")
	if event then
		event:FireClient(player, { data = data })
	end
end

local function onPlayerAdded(player: Player)
	if sessions[player] or loadingPlayers[player] then
		return
	end
	print("[CoOp] DataManager: loading " .. player.Name)
	loadingPlayers[player] = true
	local raw: any
	if dataStore then
		local ok, result = pcall(function()
			return dataStore:GetAsync("player_" .. tostring(player.UserId))
		end)
		if ok then
			raw = result
		else
			warn("[CoOp] DataManager: load failed for " .. player.Name
				.. "; using session defaults: " .. tostring(result))
		end
	end
	local data = normalize(raw)
	loadingPlayers[player] = nil
	if player.Parent ~= Players then
		return
	end
	sessions[player] = data
	print("[CoOp] DataManager: loaded " .. player.Name)
	local groupCfg = GameConfig.Group
	if groupCfg and groupCfg.groupId and groupCfg.groupId > 0 then
		task.spawn(function()
			local okGrp, inGrp = pcall(function()
				return player:IsInGroup(groupCfg.groupId)
			end)
			if okGrp and inGrp == true and player.Parent == Players then
				player:SetAttribute("InOfficialGroup", true)
				if not data.groupGiftClaimed then
					data.groupGiftClaimed = true
					data.coins += (groupCfg.joinGiftCoins or 500)
					data.gems += (groupCfg.joinGiftGems or 15)
					DataManager.NotifyChanged(player)
					DataManager.SavePlayer(player)
					local notifyEv = RemoteManager.GetEvent("Notify")
					if notifyEv then
						notifyEv:FireClient(player, "👑 Group Member Perk Active (+15% Coins & +500c +15💎 Gift)!", "Success")
					end
				end
			end
		end)
	end
	if dataStore and raw then
		DataManager.SavePlayer(player)
	end
	task.defer(function()
		if player.Parent == Players then
			DataManager.NotifyChanged(player)
		end
	end)
end

local function onPlayerRemoving(player: Player)
	DataManager.SavePlayer(player)
	sessions[player] = nil
	loadingPlayers[player] = nil
end

local function onGetPlayerData(player: Player): any
	local data = sessions[player]
	if data then
		return data
	end
	return defaultData()
end

-- ── World data (shared land ownership) ─────────────────────────────────────
-- Land purchases are global world upgrades (any player's purchase expands
-- the world for everyone), so they are stored under a single world key,
-- not per-player. This keeps land ownership safe across saves.
local WORLD_DATA_KEY = "world_land"
local WORLD_TIER_KEY = "world_land_tiers"
local WORLD_WEATHER_KEY = "world_weather"
local worldLand: { string } = {}
local worldLandTiers: { [string]: number } = {}
local worldWeather: string = "DefaultSky"

function DataManager.LoadWorldWeather(): string
	if not dataStore then
		return worldWeather
	end
	local ok, raw = pcall(function()
		return dataStore:GetAsync(WORLD_WEATHER_KEY)
	end)
	if ok and type(raw) == "string" and GameConfig.GetWeatherMachine(raw) ~= nil then
		worldWeather = raw
	end
	return worldWeather
end

function DataManager.GetWorldWeather(): string
	return worldWeather
end

function DataManager.SetWorldWeather(key: string): boolean
	if not GameConfig.GetWeatherMachine(key) then
		return false
	end
	worldWeather = key
	if dataStore then
		pcall(function()
			dataStore:SetAsync(WORLD_WEATHER_KEY, worldWeather)
		end)
	end
	return true
end

function DataManager.LoadWorldLand(): { string }
	if not dataStore then
		return {}
	end
	local ok, raw = pcall(function()
		return dataStore:GetAsync(WORLD_DATA_KEY)
	end)
	if ok and type(raw) == "table" then
		local result: { string } = {}
		for _, id in ipairs(raw) do
			if type(id) == "string" and GameConfig.GetLandSlot(id) ~= nil then
				table.insert(result, id)
				worldLandTiers[id] = 1
			end
		end
		worldLand = result
		local tok, traw = pcall(function()
			return dataStore:GetAsync(WORLD_TIER_KEY)
		end)
		if tok and type(traw) == "table" then
			for id, tier in pairs(traw) do
				if type(id) == "string" and type(tier) == "number" and GameConfig.GetLandSlot(id) ~= nil then
					worldLandTiers[id] = math.clamp(math.floor(tier), 1, GameConfig.LandMaxTier)
				end
			end
		end
		return result
	end
	return {}
end

function DataManager.SaveWorldLand(): boolean
	if not dataStore then
		return false
	end
	local ok = pcall(function()
		dataStore:SetAsync(WORLD_DATA_KEY, worldLand)
		dataStore:SetAsync(WORLD_TIER_KEY, worldLandTiers)
	end)
	if not ok then
		warn("[CoOp] DataManager: failed to save world land data")
	end
	return ok
end

function DataManager.GetOwnedLand(): { string }
	local result: { string } = {}
	for _, id in ipairs(worldLand) do
		table.insert(result, id)
	end
	return result
end

function DataManager.GetLandTiers(): { [string]: number }
	local copy: { [string]: number } = {}
	for _, id in ipairs(worldLand) do
		copy[id] = worldLandTiers[id] or 1
	end
	return copy
end

function DataManager.GetLandTier(id: string): number
	return worldLandTiers[id] or 1
end

function DataManager.OwnLand(id: string): boolean
	if not GameConfig.GetLandSlot(id) then
		return false
	end
	for _, owned in ipairs(worldLand) do
		if owned == id then
			return false
		end
	end
	table.insert(worldLand, id)
	worldLandTiers[id] = 1
	DataManager.SaveWorldLand()
	return true
end

function DataManager.UpgradeLandTier(id: string): number?
	local cur = worldLandTiers[id]
	if not cur then
		for _, owned in ipairs(worldLand) do
			if owned == id then cur = 1 break end
		end
	end
	if not cur or cur >= GameConfig.LandMaxTier then
		return nil
	end
	local nextTier = cur + 1
	worldLandTiers[id] = nextTier
	DataManager.SaveWorldLand()
	return nextTier
end

function DataManager.Init()
	if initialized then
		return
	end
	initialized = true
	RemoteManager.Init()
	local storeOk, storeResult = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if storeOk then
		dataStore = storeResult
	else
		warn("[CoOp] DataManager: DataStore unavailable; this server will use session-only data: "
			.. tostring(storeResult))
	end

	local getPlayerData = RemoteManager.GetFunction("GetPlayerData")
	if getPlayerData then
		getPlayerData.OnServerInvoke = onGetPlayerData
	end

	Players.PlayerAdded:Connect(function(player: Player)
		task.spawn(onPlayerAdded, player)
	end)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end

	RunService.Heartbeat:Connect(function(dt: number)
		autosaveAccumulator += dt
		if autosaveAccumulator >= SAVE_INTERVAL_SECONDS then
			autosaveAccumulator = 0
			DataManager.SaveAll()
		end
	end)

	game:BindToClose(function()
		DataManager.SaveAll()
	end)
end

function DataManager.GetData(player: Player): PlayerData?
	local data = sessions[player]
	if not data and initialized and player.Parent == Players and not loadingPlayers[player] then
		task.spawn(onPlayerAdded, player)
	end
	return data
end

function DataManager.AddCoins(player: Player, amount: number): number?
	local data = sessions[player]
	if not data then
		return nil
	end
	data.coins = math.max(0, data.coins + math.floor(amount))
	return data.coins
end

function DataManager.AddGems(player: Player, amount: number): number?
	local data = sessions[player]
	if not data then
		return nil
	end
	data.gems = math.max(0, data.gems + math.floor(amount))
	return data.gems
end

function DataManager.AddHarvest(player: Player)
	local data = sessions[player]
	if data then
		data.totalHarvests += 1
	end
end

function DataManager.SetFirstHarvest(player: Player)
	local data = sessions[player]
	if data and not data.firstHarvestCompleted then
		data.firstHarvestCompleted = true
	end
end

function DataManager.AddSeed(player: Player, cropName: string, count: number)
	local data = sessions[player]
	if not data then
		return
	end
	data.seedInventory[cropName] = (data.seedInventory[cropName] or 0) + count
end

function DataManager.RemoveSeed(player: Player, cropName: string): boolean
	local data = sessions[player]
	if not data then
		return false
	end
	local count = data.seedInventory[cropName] or 0
	if count <= 0 then
		return false
	end
	data.seedInventory[cropName] = count - 1
	if data.seedInventory[cropName] <= 0 then
		data.seedInventory[cropName] = nil
	end
	return true
end

function DataManager.SetUnlockedSeed(player: Player, cropName: string, unlocked: boolean)
	local data = sessions[player]
	if not data then
		return
	end
	data.unlockedSeeds[cropName] = unlocked
end

function DataManager.AddCrate(player: Player, cropName: string)
	local data = sessions[player]
	if not data then
		return
	end
	data.crates[cropName] = (data.crates[cropName] or 0) + 1
end

function DataManager.RemoveCrate(player: Player, cropName: string): boolean
	local data = sessions[player]
	if not data then
		return false
	end
	local count = data.crates[cropName] or 0
	if count <= 0 then
		return false
	end
	data.crates[cropName] = count - 1
	if data.crates[cropName] <= 0 then
		data.crates[cropName] = nil
	end
	return true
end

function DataManager.ConvertCrate(player: Player, cropName: string, productName: string): boolean
	local data = sessions[player]
	if not data or not GameConfig.Crops[cropName] or not GameConfig.TreatProducts[productName] then
		return false
	end
	local count = data.crates[cropName] or 0
	if count <= 0 then
		return false
	end
	data.crates[cropName] = count - 1
	if data.crates[cropName] <= 0 then
		data.crates[cropName] = nil
	end
	local treatCrate = productName .. "_" .. cropName
	data.crates[treatCrate] = (data.crates[treatCrate] or 0) + 1
	return true
end

function DataManager.SetPassFlag(player: Player, flagName: string, enabled: boolean)
	local data = sessions[player]
	if not data then
		return
	end
	data.passFlags[flagName] = enabled
end

function DataManager.AddWeatherTicket(player: Player, key: string, count: number)
	local data = sessions[player]
	if not data then
		return
	end
	if not GameConfig.GetWeatherItem(key) then
		return
	end
	data.weatherTickets[key] = (data.weatherTickets[key] or 0) + math.max(0, math.floor(count))
end

function DataManager.RemoveWeatherTicket(player: Player, key: string): boolean
	local data = sessions[player]
	if not data then
		return false
	end
	local count = data.weatherTickets[key] or 0
	if count <= 0 then
		return false
	end
	data.weatherTickets[key] = count - 1
	if data.weatherTickets[key] <= 0 then
		data.weatherTickets[key] = nil
	end
	return true
end

function DataManager.GetWeatherTicketCount(player: Player, key: string): number
	local data = sessions[player]
	if not data then
		return 0
	end
	return data.weatherTickets[key] or 0
end

function DataManager.AddPet(player: Player, key: string): boolean
	local data = sessions[player]
	if not data then return false end
	if not GameConfig.GetPetType(key) then return false end
	data.pets[key] = true
	if not data.petLevels[key] then
		data.petLevels[key] = 1
	end
	return true
end

function DataManager.GetPetLevel(player: Player, key: string): number
	local data = sessions[player]
	if not data or not data.pets[key] then return 0 end
	return data.petLevels[key] or 1
end

function DataManager.UpgradePetLevel(player: Player, key: string): number?
	local data = sessions[player]
	if not data or not data.pets[key] then return nil end
	local cur = data.petLevels[key] or 1
	if cur >= GameConfig.PetMaxLevel then return nil end
	data.petLevels[key] = cur + 1
	return data.petLevels[key]
end

function DataManager.HasPet(player: Player, key: string): boolean
	local data = sessions[player]
	if not data then return false end
	return data.pets[key] == true
end

function DataManager.SetActivePet(player: Player, key: string?): boolean
	local data = sessions[player]
	if not data then return false end
	if key == nil then
		data.activePet = nil
		return true
	end
	if not GameConfig.GetPetType(key) or not data.pets[key] then return false end
	data.activePet = key
	return true
end

function DataManager.GetActivePet(player: Player): string?
	local data = sessions[player]
	if not data then return nil end
	return data.activePet
end

function DataManager.AddOre(player: Player, oreKey: string, count: number)
	local data = sessions[player]
	if not data or not GameConfig.Ores[oreKey] then return end
	data.ores[oreKey] = (data.ores[oreKey] or 0) + math.max(0, math.floor(count))
end

function DataManager.RemoveOre(player: Player, oreKey: string, count: number): boolean
	local data = sessions[player]
	if not data then return false end
	local have = data.ores[oreKey] or 0
	if have < count then return false end
	local rem = have - count
	data.ores[oreKey] = if rem > 0 then rem else nil
	return true
end

local serverPartyExpiresAt = 0
local serverPartyHost = ""

function DataManager.ActivateServerPartyBoost(hostName: string, durationSeconds: number)
	local now = os.time()
	local base = math.max(now, serverPartyExpiresAt)
	serverPartyExpiresAt = base + math.max(60, math.floor(durationSeconds))
	serverPartyHost = hostName
	local ev = RemoteManager.GetEvent("ServerBoostUpdated")
	if ev then
		ev:SetAttribute("ExpiresAt", serverPartyExpiresAt)
		ev:SetAttribute("HostName", serverPartyHost)
		ev:FireAllClients({
			active = true,
			expiresAt = serverPartyExpiresAt,
			hostName = serverPartyHost,
			multiplier = 2,
		})
	end
end

function DataManager.GetServerPartyMultiplier(): number
	if serverPartyExpiresAt > os.time() then
		return 2
	end
	return 1
end

function DataManager.GetPlayerPowerBonuses(player: Player): { coinMult: number, miningMult: number, bossMult: number, luckBonus: number }
	local data = sessions[player]
	if not data then
		return { coinMult = 1, miningMult = 1, bossMult = 1, luckBonus = 0 }
	end
	local coinMult = 1 + (data.basketLevel - 1) * 0.05
	local miningMult = 1
	local bossMult = 1
	local luckBonus = 0

	local ascensionBonus = 1 + data.rebirths * 0.2
	miningMult *= ascensionBonus
	bossMult *= ascensionBonus

	if data.activePet and data.pets[data.activePet] then
		local petCfg = GameConfig.GetPetType(data.activePet)
		local pLv = data.petLevels[data.activePet] or 1
		if petCfg then
			local levelScale = 1 + (pLv - 1) * 0.06
			coinMult += (petCfg.coinBonus or 0) * levelScale
		end
	end

	if data.equippedRelics.StarlightPickCharm then miningMult += 0.70 end
	if data.equippedRelics.EmeraldHarvestRelic then
		coinMult += 0.65
		luckBonus += 0.20
	end
	if data.equippedRelics.DragonbaneCharm then bossMult += 0.85 end
	if data.equippedRelics.CelestialCrown then
		coinMult += 1.25
		miningMult += 1.25
		bossMult += 1.25
	end
	if data.passFlags.MegaHarvestBasket then
		coinMult += 0.25
	end
	if data.passFlags.VIPSkyCrown then
		coinMult += 0.50
		miningMult += 0.50
		bossMult += 0.50
	end
	if player:GetAttribute("InOfficialGroup") == true then
		coinMult += (GameConfig.Group and GameConfig.Group.coinBonus or 0.15)
	end
	local houseTier = GameConfig.GetHouseTier(data.houseLevel)
	if houseTier and (houseTier.coinBonusPct or 0) > 0 then
		coinMult += (houseTier.coinBonusPct or 0) / 100
	end
	if DataManager.GetServerPartyMultiplier() > 1 then
		coinMult *= 2
	end
	return {
		coinMult = coinMult,
		miningMult = miningMult,
		bossMult = bossMult,
		luckBonus = luckBonus,
	}
end

function DataManager.GetPassFlag(player: Player, flagName: string): boolean
	local data = sessions[player]
	return data ~= nil and data.passFlags[flagName] == true
end

function DataManager.GetRebirthMultiplier(data: PlayerData): number
	return 1 + data.rebirths * GameConfig.Economy.rebirthMultiplierPerLevel
end

function DataManager.CanRebirth(data: PlayerData): boolean
	return data.coins >= GameConfig.GetRebirthCost(data.rebirths)
end

function DataManager.Rebirth(player: Player): boolean
	local data = sessions[player]
	if not data then return false end
	local cost = GameConfig.GetRebirthCost(data.rebirths)
	if data.coins < cost then
		return false
	end
	data.coins -= cost
	data.rebirths += 1
	data.gems += 25 + data.rebirths * 10
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	return true
end

return DataManager
