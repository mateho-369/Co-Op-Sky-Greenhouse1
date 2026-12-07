--!strict
-- ServerScriptService/MonetizationManager.server.luau
-- Complete Revenue & Retention Engine:
--   1. Dynamic GamePass catalog + UserOwnsGamePassAsync join verification + PromptGamePassPurchase
--   2. Atomic Developer Products (StarterBundle, Server 2x Party Boost, Rainbow Rain, Starfall, Gem Packs, Coins)
--   3. Gem Shop (Elixirs, Pet Candy, Royal Ore Chest)
--   4. 7-Day Daily Login Streak & 5m..60m Live Playtime Gift Track (drives retention & Premium Payouts)
--   5. Creator / Community Promo Code Redemption
-- Policy: ZERO paid random loot boxes / eggs — 100% transparent, globally compliant.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local WeatherManager = require(script.Parent:WaitForChild("WeatherManager"))

local MonetizationManager = {}

export type ProductInfo = {
	id: number,
	name: string,
	priceInRobux: number?,
	recommendedRobux: number?,
	description: string,
	configured: boolean,
}

local passInfos: { [string]: ProductInfo } = {}
local productInfos: { [string]: ProductInfo } = {}
local sessionJoinTimes: { [Player]: number } = {}
local sessionPlaytimeClaimed: { [Player]: { [number]: boolean } } = {}
local initialized = false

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

local function grantPlayerBuff(player: Player, effect: string, duration: number)
	local bindable = script.Parent:FindFirstChild("BuffPlayerBindable")
	if bindable and bindable:IsA("BindableEvent") then
		bindable:Fire(player, effect, duration)
	end
end

local function fetchInfo(id: number, infoType: Enum.InfoType, fallbackName: string, fallbackDesc: string, recommendedRobux: number?): ProductInfo
	if id <= 0 then
		return {
			id = 0,
			name = fallbackName,
			priceInRobux = nil,
			recommendedRobux = recommendedRobux,
			description = fallbackDesc,
			configured = false,
		}
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(id, infoType)
	end)
	if not ok or type(info) ~= "table" then
		warn("[CoOp] MonetizationManager: failed to resolve product " .. tostring(id) .. ": " .. tostring(info))
		return {
			id = id,
			name = fallbackName,
			priceInRobux = nil,
			recommendedRobux = recommendedRobux,
			description = fallbackDesc,
			configured = false,
		}
	end
	local raw: any = info
	return {
		id = id,
		name = tostring(raw.Name or fallbackName),
		priceInRobux = if type(raw.PriceInRobux) == "number" then raw.PriceInRobux else nil,
		recommendedRobux = recommendedRobux,
		description = tostring(raw.Description or fallbackDesc),
		configured = true,
	}
end

local function buildCatalog()
	for name, entry in pairs(GameConfig.Monetization.passes) do
		passInfos[name] = fetchInfo(entry.productId, Enum.InfoType.GamePass, entry.name, entry.description, entry.recommendedRobux)
	end
	for name, entry in pairs(GameConfig.Monetization.products) do
		productInfos[name] = fetchInfo(entry.productId, Enum.InfoType.Product, entry.name, entry.description, entry.recommendedRobux)
	end
end

local function syncPlayerOwnedPasses(player: Player)
	task.spawn(function()
		-- Wait briefly for DataManager session load
		for _ = 1, 20 do
			if DataManager.GetData(player) or player.Parent ~= Players then break end
			task.wait(0.25)
		end
		local data = DataManager.GetData(player)
		if not data or player.Parent ~= Players then return end

		local changed = false
		for passKey, entry in pairs(GameConfig.Monetization.passes) do
			if entry.productId > 0 and not data.passFlags[passKey] then
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, entry.productId)
				end)
				if ok and owns == true then
					data.passFlags[passKey] = true
					if passKey == "ExtraPlotSlot" then
						data.unlockedPlots = (data.unlockedPlots or 0) + 1
					end
					changed = true
				end
			end
		end
		if changed then
			DataManager.NotifyChanged(player)
			DataManager.SavePlayer(player)
		end
	end)
end

local function onPassBought(player: Player, passId: number, wasPurchased: boolean)
	if not wasPurchased then
		return
	end
	for name, info in pairs(passInfos) do
		if info.id == passId and passId > 0 then
			local data = DataManager.GetData(player)
			if data and not data.passFlags[name] then
				data.passFlags[name] = true
				if name == "ExtraPlotSlot" then
					data.unlockedPlots = (data.unlockedPlots or 0) + 1
				end
				DataManager.NotifyChanged(player)
				DataManager.SavePlayer(player)
			end
			notify(player, "👑 Unlocked " .. info.name .. "! Thank you for supporting the game!", "Success")
			return
		end
	end
end

local function onBuyGamePass(player: Player, passKey: any)
	if type(passKey) ~= "string" then return end
	local entry = GameConfig.Monetization.passes[passKey]
	if not entry then return end
	local data = DataManager.GetData(player)
	if data and data.passFlags[passKey] then
		notify(player, "You already own " .. entry.name .. "!", "Info")
		return
	end
	if entry.productId <= 0 then
		notify(player, entry.name .. " needs a GamePass ID in GameConfig (see PUBLISH_GUIDE.md).", "Info")
		return
	end
	local ok, err = pcall(function()
		MarketplaceService:PromptGamePassPurchase(player, entry.productId)
	end)
	if not ok then
		warn("[CoOp] MonetizationManager: GamePass prompt failed: " .. tostring(err))
	end
end

local function onBuyDevProduct(player: Player, productName: any)
	if type(productName) ~= "string" then return end
	local info = productInfos[productName]
	if not info or info.id <= 0 then
		local entry = GameConfig.Monetization.products[productName]
		local label = if entry then entry.name else productName
		notify(player, label .. " needs a Developer Product ID in GameConfig (see PUBLISH_GUIDE.md).", "Info")
		return
	end
	local ok, err = pcall(function()
		MarketplaceService:PromptProductPurchase(player, info.id)
	end)
	if not ok then
		warn("[CoOp] MonetizationManager: product prompt failed: " .. tostring(err))
	end
end

local processingReceipts: { [string]: boolean } = {}

local function processReceipt(receiptInfo: any): Enum.ProductPurchaseDecision
	local productName: string? = nil
	for name, info in pairs(productInfos) do
		if info.id > 0 and info.id == receiptInfo.ProductId then
			productName = name
			break
		end
	end
	if not productName then
		warn("[CoOp] MonetizationManager: unconfigured product ID " .. tostring(receiptInfo.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = DataManager.GetData(player)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receiptInfo.PurchaseId)
	if data.processedReceipts[purchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if processingReceipts[purchaseId] then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	processingReceipts[purchaseId] = true

	local originalCoins = data.coins
	local originalGems = data.gems
	local entry = GameConfig.Monetization.products[productName]
	if entry then
		if entry.coins and entry.coins > 0 then
			data.coins += entry.coins
		end
		if entry.gems and entry.gems > 0 then
			data.gems += entry.gems
		end
	end

	data.processedReceipts[purchaseId] = true
	if not DataManager.SavePlayer(player) then
		data.coins = originalCoins
		data.gems = originalGems
		data.processedReceipts[purchaseId] = nil
		processingReceipts[purchaseId] = nil
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if productName == "StarterBundle" then
		grantPlayerBuff(player, "doublePayout", 300)
		grantPlayerBuff(player, "luckBoost", 300)
		notify(player, "🚀 Pro Sky Starter Pack activated (+2,500c +50💎 +5m 2x Boosts)!", "Success")
	elseif productName == "ServerPartyBoost" then
		DataManager.ActivateServerPartyBoost(player.Name, 900)
		notify(nil, "🎉 " .. player.Name .. " activated a SERVER 2x PARTY BOOST for 15 minutes!", "Success")
	elseif productName == "TriggerRainbowRain" then
		WeatherManager.TriggerRainbowRain()
		notify(nil, "🌈 " .. player.Name .. " blessed the server with 3x Rainbow Rain!", "Success")
	elseif productName == "TriggerStarfallEvent" then
		WeatherManager.TriggerStarfall()
		notify(nil, "🌠 " .. player.Name .. " summoned a Golden/Galaxy Starfall Storm!", "Success")
	else
		notify(player, "Purchase complete — thank you for supporting the game!", "Success")
	end

	DataManager.NotifyChanged(player)
	processingReceipts[purchaseId] = nil
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- ── Gem Shop Handler ────────────────────────────────────────────────────────
local function onBuyGemItem(player: Player, key: any)
	if type(key) ~= "string" then return end
	local item = GameConfig.GemShop[key]
	if not item then return end
	local data = DataManager.GetData(player)
	if not data then return end
	if data.gems < item.costGems then
		notify(player, "Need " .. tostring(item.costGems) .. " 💎 Gems for " .. item.name .. ".", "Warning")
		return
	end

	if key == "GemPetLevelUp" then
		if not data.activePet or not data.pets[data.activePet] then
			notify(player, "Equip a Dragon or Sky Pet first!", "Warning")
			return
		end
		local curLv = DataManager.GetPetLevel(player, data.activePet)
		if curLv >= GameConfig.PetMaxLevel then
			notify(player, "Your active Pet is already MAX Lv." .. tostring(GameConfig.PetMaxLevel) .. "!", "Info")
			return
		end
		data.gems -= item.costGems
		local newLv = DataManager.UpgradePetLevel(player, data.activePet)
		local pEv = RemoteManager.GetEvent("PetUpdated")
		if pEv then
			pEv:FireClient(player, { pets = data.pets, petLevels = data.petLevels, activePet = data.activePet })
		end
		notify(player, "🐉 Active Pet leveled up to Lv." .. tostring(newLv or curLv + 1) .. "!", "Success")
	elseif key == "GemDoubleBoost" then
		data.gems -= item.costGems
		grantPlayerBuff(player, "doublePayout", 1800)
		notify(player, "💰 30m 2x Harvest Elixir activated!", "Success")
	elseif key == "GemLuckCharm" then
		data.gems -= item.costGems
		grantPlayerBuff(player, "luckBoost", 1800)
		notify(player, "🍀 30m Starlight Luck Elixir activated!", "Success")
	elseif key == "GemOreBundle" then
		data.gems -= item.costGems
		DataManager.AddOre(player, "StarCrystal", 5)
		DataManager.AddOre(player, "AzureMithril", 3)
		DataManager.AddOre(player, "BossCore", 1)
		notify(player, "🔮 Opened Royal Ore Chest: +5💠 +3🔷 +1🔮!", "Success")
	end

	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
end

-- ── 7-Day Daily Login Streak ────────────────────────────────────────────────
local function onClaimDailyReward(player: Player)
	local data = DataManager.GetData(player)
	if not data then return end
	local today = math.floor(os.time() / 86400)
	if data.lastDailyDay >= today then
		notify(player, "Today's Daily Gift is already claimed! Come back tomorrow.", "Info")
		return
	end

	local nextStreak = if data.lastDailyDay == today - 1
		then ((data.dailyStreak % #GameConfig.DailyRewards) + 1)
		else 1
	local reward = GameConfig.DailyRewards[nextStreak] or GameConfig.DailyRewards[1]
	local vipMult = if data.passFlags.VIPSkyCrown then 2 else 1
	local coins = reward.coins * vipMult
	local gems = reward.gems * vipMult

	data.lastDailyDay = today
	data.dailyStreak = nextStreak
	data.coins += coins
	data.gems += gems
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	notify(player, "🎁 Day " .. tostring(nextStreak) .. " Login Bonus! +" .. tostring(coins) .. "c & +" .. tostring(gems) .. "💎!", "Success")
end

-- ── Session Playtime Gift Track ─────────────────────────────────────────────
local function onClaimPlaytimeReward(player: Player, rewardId: any)
	local targetId = tonumber(rewardId)
	if not targetId then return end
	local cfg: any = nil
	for _, r in ipairs(GameConfig.PlaytimeRewards) do
		if r.id == targetId then cfg = r; break end
	end
	if not cfg then return end

	local data = DataManager.GetData(player)
	if not data then return end
	local claimedMap = sessionPlaytimeClaimed[player]
	if not claimedMap then
		claimedMap = {}
		sessionPlaytimeClaimed[player] = claimedMap
	end
	if claimedMap[targetId] then
		notify(player, "Already claimed " .. cfg.label .. " this session!", "Info")
		return
	end

	local joinedAt = sessionJoinTimes[player] or os.time()
	local elapsedMin = (os.time() - joinedAt) / 60
	if elapsedMin < cfg.minutes then
		local remain = math.ceil(cfg.minutes - elapsedMin)
		notify(player, "Play " .. tostring(remain) .. " more minute(s) to unlock " .. cfg.label .. "!", "Warning")
		return
	end

	claimedMap[targetId] = true
	data.coins += cfg.coins
	data.gems += cfg.gems
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	notify(player, cfg.icon .. " " .. cfg.label .. " claimed! +" .. tostring(cfg.coins) .. "c & +" .. tostring(cfg.gems) .. "💎!", "Success")
end

-- ── Creator & Community Promo Codes ─────────────────────────────────────────
local function onRedeemCode(player: Player, rawCode: any)
	if type(rawCode) ~= "string" then return end
	local code = string.upper(string.gsub(rawCode, "%s+", ""))
	if code == "" then return end
	local cfg = GameConfig.PromoCodes[code]
	if not cfg then
		notify(player, "Invalid or expired code '" .. code .. "'. Try SKYLAUNCH or DRAGONS!", "Warning")
		return
	end
	local data = DataManager.GetData(player)
	if not data then return end
	if data.redeemedCodes[code] then
		notify(player, "You already redeemed code '" .. code .. "'!", "Info")
		return
	end
	data.redeemedCodes[code] = true
	data.coins += cfg.coins
	data.gems += cfg.gems
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	notify(player, "🎟 Code " .. code .. " redeemed (" .. cfg.label .. "): +" .. tostring(cfg.coins) .. "c & +" .. tostring(cfg.gems) .. "💎!", "Success")
end

local function onPromptPrivateServer(player: Player)
	local passId = GameConfig.Monetization.privateServerPassId
	if passId > 0 then
		local ok = pcall(function()
			MarketplaceService:PromptGamePassPurchase(player, passId)
		end)
		if ok then
			return
		end
		warn("[CoOp] MonetizationManager: private-server pass prompt failed")
	end
	notify(
		player,
		'Open the server menu (...) and choose "Create Private Server" — Roblox Plus subscribers playing with friends earn bonus payouts!',
		"Info"
	)
end

local function onGetStoreInfo(player: Player): any
	local joinedAt = sessionJoinTimes[player] or os.time()
	local claimedList: { [string]: boolean } = {}
	for k, v in pairs(sessionPlaytimeClaimed[player] or {}) do
		claimedList[tostring(k)] = v
	end
	return {
		passes = passInfos,
		products = productInfos,
		sessionJoinedAt = joinedAt,
		playtimeClaimed = claimedList,
		serverDay = math.floor(os.time() / 86400),
		inGroup = player:GetAttribute("InOfficialGroup") == true,
		groupConfigured = (GameConfig.Group and (GameConfig.Group.groupId or 0) > 0) == true,
		policy = "100% transparent upgrades — NO paid random loot boxes globally.",
	}
end

function MonetizationManager.Init()
	if initialized then
		return
	end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()
	WeatherManager.Init()

	buildCatalog()

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPassBought)
	MarketplaceService.ProcessReceipt = processReceipt

	local function bind(name: string, fn: (Player, ...any) -> ())
		local ev = RemoteManager.GetEvent(name)
		if ev then ev.OnServerEvent:Connect(fn) end
	end
	bind("BuyDevProduct", onBuyDevProduct)
	bind("BuyGamePass", onBuyGamePass)
	bind("BuyGemItem", onBuyGemItem)
	bind("ClaimDailyReward", onClaimDailyReward)
	bind("ClaimPlaytimeReward", onClaimPlaytimeReward)
	bind("RedeemCode", onRedeemCode)
	bind("PromptPrivateServer", onPromptPrivateServer)

	local storeFunction = RemoteManager.GetFunction("GetStoreInfo")
	if storeFunction then
		storeFunction.OnServerInvoke = onGetStoreInfo
	end

	local function onJoin(plr: Player)
		sessionJoinTimes[plr] = os.time()
		sessionPlaytimeClaimed[plr] = {}
		syncPlayerOwnedPasses(plr)
	end
	Players.PlayerAdded:Connect(onJoin)
	Players.PlayerRemoving:Connect(function(plr: Player)
		sessionJoinTimes[plr] = nil
		sessionPlaytimeClaimed[plr] = nil
	end)
	for _, plr in ipairs(Players:GetPlayers()) do
		onJoin(plr)
	end

	print("[CoOp] MonetizationManager: GamePasses, DevProducts, Gem Shop, Daily Streak & Playtime Track ready")
end

local ok, e = pcall(MonetizationManager.Init)
if not ok then
	warn("[CoOp] MonetizationManager.Init threw: " .. tostring(e))
end
return MonetizationManager
