--!strict
-- ServerScriptService/TradeManager.server.luau
-- Safe player-to-player trading with mutual 2-step confirmation and support
-- for trading both Coins and rare Mining Ores / Boss Cores. Trades work
-- cleanly at Trade Posts or when visiting another player's Sky Villa.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))

local TradeManager = {}

export type TradeState = {
	partner: Player,
	myOffer: number,
	partnerOffer: number,
	myOreKey: string?,
	myOreQty: number,
	partnerOreKey: string?,
	partnerOreQty: number,
	myConfirmed: boolean,
	partnerConfirmed: boolean,
}

local trades: { [Player]: TradeState } = {}
local tradeCooldown: { [Player]: number } = {}
local pendingRequests: { [Player]: { from: Player } } = {}
local requestTimeouts: { [Player]: thread } = {}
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

local function pushTrade(player: Player, payload: any)
	local event = RemoteManager.GetEvent("TradeUpdated")
	if event then
		event:FireClient(player, payload)
	end
end

local function syncActiveState(playerA: Player, kind: string)
	local tA = trades[playerA]
	if not tA then return end
	local playerB = tA.partner
	local tB = trades[playerB]
	if not tB then return end

	pushTrade(playerA, {
		type = kind,
		partnerName = playerB.Name,
		partnerUserId = playerB.UserId,
		myOffer = tA.myOffer,
		partnerOffer = tA.partnerOffer,
		myOreKey = tA.myOreKey,
		myOreQty = tA.myOreQty,
		partnerOreKey = tA.partnerOreKey,
		partnerOreQty = tA.partnerOreQty,
		myConfirmed = tA.myConfirmed,
		partnerConfirmed = tA.partnerConfirmed,
	})
	pushTrade(playerB, {
		type = kind,
		partnerName = playerA.Name,
		partnerUserId = playerA.UserId,
		myOffer = tB.myOffer,
		partnerOffer = tB.partnerOffer,
		myOreKey = tB.myOreKey,
		myOreQty = tB.myOreQty,
		partnerOreKey = tB.partnerOreKey,
		partnerOreQty = tB.partnerOreQty,
		myConfirmed = tB.myConfirmed,
		partnerConfirmed = tB.partnerConfirmed,
	})
end

local function clearTrade(player: Player)
	local t = trades[player]
	if t then
		local partner = t.partner
		trades[player] = nil
		if partner and trades[partner] and trades[partner].partner == player then
			trades[partner] = nil
		end
	end
end

local function distanceBetween(a: Player, b: Player): number
	local ra = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
	local rb = b.Character and b.Character:FindFirstChild("HumanoidRootPart")
	if not ra or not rb or not ra:IsA("BasePart") or not rb:IsA("BasePart") then
		return math.huge
	end
	return (ra.Position - rb.Position).Magnitude
end

local function canTrade(player: Player): (boolean, string?)
	if trades[player] then
		return false, "You're already in a trade."
	end
	local now = Workspace:GetServerTimeNow()
	if (tradeCooldown[player] or 0) > now then
		return false, "Wait a moment before trading again."
	end
	return true, nil
end

local function onRequestTrade(player: Player, targetUserId: number)
	if type(targetUserId) ~= "number" then return end
	local ok, reason = canTrade(player)
	if not ok then
		notify(player, reason or "Cannot trade.", "Warning")
		return
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then
		notify(player, "That player is not online.", "Warning")
		return
	end
	if target == player then
		notify(player, "You can't trade with yourself.", "Warning")
		return
	end
	local okT, reasonT = canTrade(target)
	if not okT then
		notify(player, reasonT or "That player can't trade right now.", "Warning")
		return
	end
	local dist = distanceBetween(player, target)
	if dist > 48 then
		notify(player, "Visit " .. target.Name .. "'s Sky Villa or stand near them to trade.", "Warning")
		return
	end

	pendingRequests[player] = nil
	if pendingRequests[target] then
		notify(player, target.Name .. " already has a pending trade request.", "Warning")
		return
	end

	pendingRequests[target] = { from = player }
	requestTimeouts[target] = task.delay(15, function()
		if pendingRequests[target] then
			pendingRequests[target] = nil
			pushTrade(target, { type = "request_expired" })
		end
	end)

	pushTrade(target, {
		type = "request",
		fromName = player.Name,
		fromUserId = player.UserId,
	})
	notify(player, "Trade request sent to " .. target.Name .. "!", "Info")
end

local function onRespondTrade(player: Player, accept: boolean)
	if type(accept) ~= "boolean" then accept = false end
	local req = pendingRequests[player]
	if not req then
		return
	end
	local requester = req.from
	pendingRequests[player] = nil
	if requestTimeouts[player] then
		task.cancel(requestTimeouts[player])
		requestTimeouts[player] = nil
	end

	if accept then
		local okA, reasonA = canTrade(requester)
		if not okA then
			notify(player, reasonA or "The requester can no longer trade.", "Warning")
			pushTrade(requester, { type = "cancelled" })
			return
		end
		trades[requester] = {
			partner = player,
			myOffer = 0, partnerOffer = 0,
			myOreKey = nil, myOreQty = 0,
			partnerOreKey = nil, partnerOreQty = 0,
			myConfirmed = false, partnerConfirmed = false,
		}
		trades[player] = {
			partner = requester,
			myOffer = 0, partnerOffer = 0,
			myOreKey = nil, myOreQty = 0,
			partnerOreKey = nil, partnerOreQty = 0,
			myConfirmed = false, partnerConfirmed = false,
		}
		syncActiveState(player, "active")
		notify(player, "Trade opened! Set your Coins/Ores and Confirm.", "Success")
	else
		pushTrade(player, { type = "cancelled" })
		pushTrade(requester, { type = "cancelled" })
		notify(player, "Trade declined.", "Info")
	end
end

local function onSetOffer(player: Player, amount: number, oreKey: any, oreQty: any)
	local t = trades[player]
	if not t then return end
	local partner = t.partner
	local tPartner = trades[partner]
	if not tPartner then return end

	local offer = math.max(0, math.floor(tonumber(amount) or 0))
	if offer > GameConfig.Trade.maxTradeAmount then
		notify(player, "Offer is too large (max " .. tostring(GameConfig.Trade.maxTradeAmount) .. "c).", "Warning")
		return
	end
	local data = DataManager.GetData(player)
	if not data then return end
	if offer > data.coins then
		notify(player, "You only have " .. tostring(data.coins) .. " coins.", "Warning")
		return
	end

	local validOreKey: string? = nil
	local validOreQty = 0
	if type(oreKey) == "string" and GameConfig.Ores[oreKey] then
		local reqQty = math.max(0, math.floor(tonumber(oreQty) or 0))
		if reqQty > 0 then
			local have = data.ores[oreKey] or 0
			if reqQty > have then
				notify(player, "You only own " .. tostring(have) .. " " .. GameConfig.Ores[oreKey].name .. ".", "Warning")
				return
			end
			validOreKey = oreKey
			validOreQty = reqQty
		end
	end

	t.myOffer = offer
	t.myOreKey = validOreKey
	t.myOreQty = validOreQty
	t.myConfirmed = false
	t.partnerConfirmed = false

	tPartner.partnerOffer = offer
	tPartner.partnerOreKey = validOreKey
	tPartner.partnerOreQty = validOreQty
	tPartner.myConfirmed = false
	tPartner.partnerConfirmed = false

	syncActiveState(player, "offer")
end

local function onCompleteTrade(player: Player)
	local t = trades[player]
	if not t then return end
	local partner = t.partner
	local tPartner = trades[partner]
	if not tPartner then return end

	local dist = distanceBetween(player, partner)
	if dist > 48 then
		notify(player, "Move closer to " .. partner.Name .. " to confirm.", "Warning")
		return
	end

	t.myConfirmed = true
	tPartner.partnerConfirmed = true

	if not tPartner.myConfirmed then
		syncActiveState(player, "confirm")
		notify(partner, player.Name .. " confirmed the trade! Click Confirm to swap.", "Info")
		return
	end

	local dataA = DataManager.GetData(player)
	local dataB = DataManager.GetData(partner)
	if not dataA or not dataB then
		notify(player, "A player's data isn't ready. Try again.", "Error")
		return
	end

	if t.myOffer > dataA.coins or t.partnerOffer > dataB.coins then
		notify(player, "Coins changed! Both offers unlocked.", "Warning")
		t.myConfirmed = false; t.partnerConfirmed = false
		tPartner.myConfirmed = false; tPartner.partnerConfirmed = false
		syncActiveState(player, "confirm")
		return
	end
	if t.myOreKey and t.myOreQty > 0 and (dataA.ores[t.myOreKey] or 0) < t.myOreQty then
		notify(player, "Ores changed! Offers unlocked.", "Warning")
		t.myConfirmed = false; t.partnerConfirmed = false
		tPartner.myConfirmed = false; tPartner.partnerConfirmed = false
		syncActiveState(player, "confirm")
		return
	end
	if t.partnerOreKey and t.partnerOreQty > 0 and (dataB.ores[t.partnerOreKey] or 0) < t.partnerOreQty then
		notify(player, "Partner ores changed! Offers unlocked.", "Warning")
		t.myConfirmed = false; t.partnerConfirmed = false
		tPartner.myConfirmed = false; tPartner.partnerConfirmed = false
		syncActiveState(player, "confirm")
		return
	end

	-- Atomic coin + ore swap
	dataA.coins = dataA.coins - t.myOffer + t.partnerOffer
	dataB.coins = dataB.coins - t.partnerOffer + t.myOffer

	if t.myOreKey and t.myOreQty > 0 then
		DataManager.RemoveOre(player, t.myOreKey, t.myOreQty)
		DataManager.AddOre(partner, t.myOreKey, t.myOreQty)
	end
	if t.partnerOreKey and t.partnerOreQty > 0 then
		DataManager.RemoveOre(partner, t.partnerOreKey, t.partnerOreQty)
		DataManager.AddOre(player, t.partnerOreKey, t.partnerOreQty)
	end

	DataManager.NotifyChanged(player)
	DataManager.NotifyChanged(partner)
	DataManager.SavePlayer(player)
	DataManager.SavePlayer(partner)

	tradeCooldown[player] = Workspace:GetServerTimeNow() + GameConfig.Trade.tradeCooldownSeconds
	tradeCooldown[partner] = Workspace:GetServerTimeNow() + GameConfig.Trade.tradeCooldownSeconds

	pushTrade(player, {
		type = "completed",
		gave = t.myOffer,
		received = t.partnerOffer,
		gaveOre = t.myOreKey,
		gaveOreQty = t.myOreQty,
		receivedOre = t.partnerOreKey,
		receivedOreQty = t.partnerOreQty,
	})
	pushTrade(partner, {
		type = "completed",
		gave = t.partnerOffer,
		received = t.myOffer,
		gaveOre = t.partnerOreKey,
		gaveOreQty = t.partnerOreQty,
		receivedOre = t.myOreKey,
		receivedOreQty = t.myOreQty,
	})
	clearTrade(player)
end

local function onCancelTrade(player: Player)
	local t = trades[player]
	if not t then return end
	local partner = t.partner
	clearTrade(player)
	pushTrade(player, { type = "cancelled" })
	if partner then
		pushTrade(partner, { type = "cancelled" })
	end
end

local function onPlayerRemoving(player: Player)
	local t = trades[player]
	if t then
		local partner = t.partner
		clearTrade(player)
		if partner then
			pushTrade(partner, { type = "cancelled" })
		end
	end
	if pendingRequests[player] then
		local requester = pendingRequests[player].from
		pendingRequests[player] = nil
		if requestTimeouts[player] then
			task.cancel(requestTimeouts[player])
			requestTimeouts[player] = nil
		end
		if requester and requester.Parent then
			pushTrade(requester, { type = "cancelled" })
		end
	end
end

function TradeManager.Init()
	if initialized then return end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()

	local reqEvent = RemoteManager.GetEvent("RequestTrade")
	if reqEvent then reqEvent.OnServerEvent:Connect(onRequestTrade) end
	local respEvent = RemoteManager.GetEvent("RespondTrade")
	if respEvent then respEvent.OnServerEvent:Connect(onRespondTrade) end
	local offerEvent = RemoteManager.GetEvent("SetTradeOffer")
	if offerEvent then offerEvent.OnServerEvent:Connect(onSetOffer) end
	local completeEvent = RemoteManager.GetEvent("CompleteTrade")
	if completeEvent then completeEvent.OnServerEvent:Connect(onCompleteTrade) end
	local cancelEvent = RemoteManager.GetEvent("CancelTrade")
	if cancelEvent then cancelEvent.OnServerEvent:Connect(onCancelTrade) end

	Players.PlayerRemoving:Connect(onPlayerRemoving)
	print("[CoOp] TradeManager: mutual confirmation + Coin/Ore trading ready")
end

local ok, e = pcall(TradeManager.Init)
if not ok then
	warn("[CoOp] TradeManager.Init threw: " .. tostring(e))
end
return TradeManager
