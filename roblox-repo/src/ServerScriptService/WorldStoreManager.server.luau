--!strict
-- ServerScriptService/WorldStoreManager.server.luau
-- The World Store's Weather Shop, Permanent Weather Machines, Storyline Rewards,
-- Live Player Roster, and 3D Weather Machine Console in the Lobby.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local WeatherManager = require(script.Parent:WaitForChild("WeatherManager"))

local WorldStoreManager = {}

local lastPlayerListBroadcast = 0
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

-- ── Buy a timed weather ticket from the World Store ─────────────────────────
local function onBuyWeather(player: Player, key: any)
	if type(key) ~= "string" then
		return
	end
	local item = GameConfig.GetWeatherItem(key)
	if not item then
		notify(player, "That weather ticket is not available in the shop.", "Warning")
		return
	end
	local data = DataManager.GetData(player)
	if not data then
		return
	end
	if data.coins < item.cost then
		notify(player, "Not enough coins for " .. item.label .. ".", "Warning")
		return
	end
	data.coins -= item.cost
	DataManager.AddWeatherTicket(player, key, 1)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	notify(player, item.label .. " ticket purchased! Activate it from the Weather tab.", "Success")
end

-- ── Activate a purchased timed weather ticket ───────────────────────────────
local function onActivateWeather(player: Player, key: any)
	if type(key) ~= "string" then
		return
	end
	local item = GameConfig.GetWeatherItem(key)
	if not item then
		notify(player, "That weather is not available.", "Warning")
		return
	end
	if not DataManager.RemoveWeatherTicket(player, key) then
		notify(player, "You don't have a " .. item.label .. " ticket. Buy one first.", "Warning")
		return
	end
	if not WeatherManager.ActivatePlayerWeather(key, item.duration, item.boost) then
		DataManager.AddWeatherTicket(player, key, 1)
		DataManager.NotifyChanged(player)
		notify(player, "Could not activate " .. item.label .. ". Ticket refunded.", "Error")
		return
	end
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	notify(nil, player.Name .. " activated " .. item.label .. " across the world!", "Success")
end

-- ── Buy or equip a permanent Growtopia-style Weather Machine ────────────────
local function onBuyWeatherMachine(player: Player, key: any)
	if type(key) ~= "string" then
		return
	end
	local machine = GameConfig.GetWeatherMachine(key)
	if not machine then
		notify(player, "Unknown Weather Machine.", "Warning")
		return
	end
	local data = DataManager.GetData(player)
	if not data then
		return
	end
	if data.ownedWeathers[key] then
		if WeatherManager.SetPermanentWeather(key) then
			notify(nil, player.Name .. " tuned the Weather Machine to " .. machine.label .. "!", "Success")
		end
		return
	end
	if data.coins < machine.cost then
		notify(player, "Need " .. tostring(machine.cost) .. " Coins for " .. machine.label .. ".", "Warning")
		return
	end
	data.coins -= machine.cost
	data.ownedWeathers[key] = true
	WeatherManager.SetPermanentWeather(key)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	notify(nil, player.Name .. " installed " .. machine.label .. " across the Sky World!", "Success")
end

local function onSetWorldWeather(player: Player, key: any)
	if type(key) ~= "string" then
		return
	end
	local machine = GameConfig.GetWeatherMachine(key)
	if not machine then
		return
	end
	local data = DataManager.GetData(player)
	if not data then
		return
	end
	if key ~= "DefaultSky" and not data.ownedWeathers[key] then
		notify(player, "Buy " .. machine.label .. " first!", "Warning")
		return
	end
	if WeatherManager.SetPermanentWeather(key) then
		notify(nil, player.Name .. " set the Sky Weather to " .. machine.label .. "!", "Success")
	end
end

-- ── Claim Sky Chronicle Storyline Chapter Reward ────────────────────────────
local function getStoryStat(data: DataManager.PlayerData, statName: string): number
	if statName == "totalHarvests" then
		return data.totalHarvests
	elseif statName == "ownedWeathers" then
		local count = 0
		for key, owned in pairs(data.ownedWeathers) do
			if owned and key ~= "DefaultSky" then
				count += 1
			end
		end
		return count
	elseif statName == "oresMined" then
		return data.oresMined
	elseif statName == "craftedItems" then
		return data.craftedItems
	elseif statName == "petsOwned" then
		local count = 0
		for _, owned in pairs(data.pets) do
			if owned then
				count += 1
			end
		end
		return count
	elseif statName == "bossKills" then
		return data.bossKills
	elseif statName == "rebirths" then
		return data.rebirths
	elseif statName == "houseLevel" then
		return data.houseLevel
	end
	return 0
end

local function onClaimStoryReward(player: Player, chapterId: any)
	local targetChapter: any = nil
	for _, ch in ipairs(GameConfig.StoryChapters) do
		if tostring(ch.id) == tostring(chapterId) then
			targetChapter = ch
			break
		end
	end
	if not targetChapter then
		notify(player, "Story chapter not found.", "Warning")
		return
	end
	local data = DataManager.GetData(player)
	if not data then
		return
	end
	local key = tostring(targetChapter.id)
	if data.storyClaimed[key] then
		notify(player, "Chapter reward already claimed!", "Info")
		return
	end
	local progress = getStoryStat(data, targetChapter.stat)
	if progress < targetChapter.target then
		notify(player, "Complete \"" .. targetChapter.objective .. "\" first!", "Warning")
		return
	end
	data.storyClaimed[key] = true
	data.coins += targetChapter.rewardCoins
	data.gems += targetChapter.rewardGems
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	notify(
		player,
		"📖 " .. targetChapter.title .. " completed! +"
			.. tostring(targetChapter.rewardCoins) .. " Coins & +"
			.. tostring(targetChapter.rewardGems) .. " Gems!",
		"Success"
	)
end

-- ── 3D Growtopia Weather Machine Console Monument in Lobby ──────────────────
local function buildWeatherConsole()
	local old = Workspace:FindFirstChild("WeatherMachineConsole")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "WeatherMachineConsole"

	local pos = Vector3.new(-12, GameConfig.World.lobbyTopY, -108)
	local base = Instance.new("Part")
	base.Name = "Pedestal"
	base.Size = Vector3.new(4.8, 1.4, 4.8)
	base.Position = pos + Vector3.new(0, 0.7, 0)
	base.Material = Enum.Material.Slate
	base.Color = Color3.fromRGB(32, 42, 58)
	base.Anchored = true
	base.CanCollide = true
	base.Parent = model

	local pillar = Instance.new("Part")
	pillar.Name = "ConsoleBody"
	pillar.Size = Vector3.new(2.4, 3.2, 2.4)
	pillar.Position = pos + Vector3.new(0, 3.0, 0)
	pillar.Material = Enum.Material.Metal
	pillar.Color = Color3.fromRGB(78, 98, 128)
	pillar.Anchored = true
	pillar.CanCollide = true
	pillar.Parent = model

	local orb = Instance.new("Part")
	orb.Name = "WeatherPrism"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(2.2, 2.2, 2.2)
	orb.Position = pos + Vector3.new(0, 5.6, 0)
	orb.Material = Enum.Material.Neon
	orb.Color = Color3.fromRGB(110, 214, 255)
	orb.Anchored = true
	orb.CanCollide = false
	orb.Parent = model

	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(110, 214, 255)
	pl.Brightness = 1.4
	pl.Range = 16
	pl.Parent = orb

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(176, 36)
	bb.MaxDistance = 46
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
	bb.Parent = orb
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(16, 26, 38)
	lbl.BackgroundTransparency = 0.14
	lbl.Text = "🌦 WEATHER MACHINE"
	lbl.TextColor3 = Color3.fromRGB(145, 232, 255)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.Parent = bb
	Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 8)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Weather Machines"
	prompt.ObjectText = "Sky Weather Console"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = pillar
	prompt.Triggered:Connect(function(player: Player)
		local ev = RemoteManager.GetEvent("OpenWorldStore")
		if ev then
			ev:FireClient(player, "weather")
		end
	end)

	model.Parent = Workspace
end

-- ── Broadcast the live world player roster ────────────────────────────────────
local function buildPlayerList(): { any }
	local list: { any } = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		table.insert(list, {
			userId = p.UserId,
			name = p.Name,
			position = if root and root:IsA("BasePart") then root.Position else nil,
		})
	end
	return list
end

local function broadcastPlayerList()
	local event = RemoteManager.GetEvent("WorldPlayers")
	if event then
		event:FireAllClients({ players = buildPlayerList() })
	end
end

function WorldStoreManager.Init()
	if initialized then
		return
	end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()
	WeatherManager.Init()

	buildWeatherConsole()

	local buyEvent = RemoteManager.GetEvent("BuyWeather")
	if buyEvent then
		buyEvent.OnServerEvent:Connect(onBuyWeather)
	end
	local activateEvent = RemoteManager.GetEvent("ActivateWeather")
	if activateEvent then
		activateEvent.OnServerEvent:Connect(onActivateWeather)
	end
	local buyMachineEvent = RemoteManager.GetEvent("BuyWeatherMachine")
	if buyMachineEvent then
		buyMachineEvent.OnServerEvent:Connect(onBuyWeatherMachine)
	end
	local setWeatherEvent = RemoteManager.GetEvent("SetWorldWeather")
	if setWeatherEvent then
		setWeatherEvent.OnServerEvent:Connect(onSetWorldWeather)
	end
	local storyEvent = RemoteManager.GetEvent("ClaimStoryReward")
	if storyEvent then
		storyEvent.OnServerEvent:Connect(onClaimStoryReward)
	end

	Players.PlayerAdded:Connect(function()
		broadcastPlayerList()
	end)
	Players.PlayerRemoving:Connect(function()
		broadcastPlayerList()
	end)
	for _, _ in ipairs(Players:GetPlayers()) do
		broadcastPlayerList()
	end

	RunService.Heartbeat:Connect(function()
		local now = Workspace:GetServerTimeNow()
		if now - lastPlayerListBroadcast >= 1 then
			lastPlayerListBroadcast = now
			broadcastPlayerList()
		end
	end)

	print("[CoOp] WorldStoreManager: weather machines, tickets, story & player roster ready")
end

local ok, e = pcall(WorldStoreManager.Init)
if not ok then
	warn("[CoOp] WorldStoreManager.Init threw: " .. tostring(e))
end
return WorldStoreManager
