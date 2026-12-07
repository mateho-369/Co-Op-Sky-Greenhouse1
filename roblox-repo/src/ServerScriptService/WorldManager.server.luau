--!strict
-- ServerScriptService/WorldManager.server.luau
-- Growtopia-style shared world room. Builds the World Lobby (a gathering
-- room where players meet), a bridge to the farm island, the World Store
-- (which hosts both the item shop and the Weather Shop), and Trade Posts
-- where players initiate player-to-player trades. Fires OpenWorldStore /
-- OpenTradeUI proximity prompts so the client opens the right UI.

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))

local WorldManager = {}

local lobbyPart: Part?
local worldStorePrompt: ProximityPrompt?
local weatherShopPrompt: ProximityPrompt?
local tradePrompts: { ProximityPrompt } = {}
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

-- Helper to build a decorative part (mirrors FarmManager.buildDecorPart style)
local function decorPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame | Vector3,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = if typeof(cframe) == "Vector3" then CFrame.new(cframe) else cframe
	p.Color = color
	p.Material = material
	if shape then p.Shape = shape end
	p.Anchored = true
	p.CanCollide = canCollide
	p.Parent = parent
	return p
end

local function addSign(parent: Part, text: string, _color: Color3, _textColor: Color3, pixelsPerStud: number)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = pixelsPerStud
		gui.Parent = parent

		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(20, 34, 26)
		bg.BorderSizePixel = 0
		bg.Parent = gui

		local pad = Instance.new("UIPadding", bg)
		pad.PaddingLeft = UDim.new(0.05, 0)
		pad.PaddingRight = UDim.new(0.05, 0)
		pad.PaddingTop = UDim.new(0.1, 0)
		pad.PaddingBottom = UDim.new(0.1, 0)

		local stroke = Instance.new("UIStroke", bg)
		stroke.Color = GameConfig.Visual.gold
		stroke.Thickness = 4
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = text
		label.TextColor3 = GameConfig.Visual.cream
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextWrapped = true
		label.Parent = bg
	end
end

local function buildLobby()
	local old = Workspace:FindFirstChild("WorldLobby")
	if old then old:Destroy() end
	local lobby = Instance.new("Model")
	lobby.Name = "WorldLobby"

	local cfg = GameConfig.World
	-- LobbyPlatform top surface is lobbyCenter.Y + lobbySize.Y / 2 (51)
	local topY = cfg.lobbyCenter.Y + cfg.lobbySize.Y / 2

	-- Grass-topped lobby platform + under-cliff rock tier
	local platform = Instance.new("Part")
	platform.Name = "LobbyPlatform"
	platform.Size = cfg.lobbySize
	platform.Position = cfg.lobbyCenter
	platform.Material = Enum.Material.Grass
	platform.Color = GameConfig.Visual.grass
	platform.Anchored = true
	platform.CanCollide = true
	platform.Parent = lobby
	lobbyPart = platform

	decorPart(lobby, "LobbyCliff",
		Vector3.new(cfg.lobbySize.X - 10, 6, cfg.lobbySize.Z - 10),
		CFrame.new(cfg.lobbyCenter.X, topY - 9, cfg.lobbyCenter.Z),
		GameConfig.Visual.stoneDark, Enum.Material.Slate, false)

	-- Stone balustrade piers around lobby perimeter
	local halfX = cfg.lobbySize.X / 2
	local halfZ = cfg.lobbySize.Z / 2
	for index = 1, 40 do
		local angle = (index - 1) * (math.pi * 2 / 40)
		local radius = math.min(halfX, halfZ) - 2
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		local isPier = (index % 5 == 0)
		decorPart(lobby, "LobbyStone" .. tostring(index),
			Vector3.new(if isPier then 3.2 else 2.5, if isPier then 2.0 else 1.2, if isPier then 3.2 else 2.5),
			CFrame.new(cfg.lobbyCenter.X + x, topY + (if isPier then 1.0 else 0.6), cfg.lobbyCenter.Z + z),
			if isPier then GameConfig.Visual.stoneDark else GameConfig.Visual.stone,
			if isPier then Enum.Material.Slate else Enum.Material.Cobblestone, true)
		if isPier then
			decorPart(lobby, "LobbyPierCap" .. tostring(index),
				Vector3.new(3.5, 0.3, 3.5),
				CFrame.new(cfg.lobbyCenter.X + x, topY + 2.15, cfg.lobbyCenter.Z + z),
				GameConfig.Visual.gold, Enum.Material.Metal, false)
		end
	end

	-- Continuous cobblestone courtyard & bridge avenue sitting flush on topY = 51
	decorPart(lobby, "LobbyAvenue",
		Vector3.new(6.8, 0.3, 44),
		CFrame.new(cfg.lobbyCenter.X, topY + 0.15, cfg.lobbyCenter.Z + 6),
		GameConfig.Visual.stone, Enum.Material.Cobblestone, true)
	decorPart(lobby, "LobbyCrossAvenue",
		Vector3.new(44, 0.28, 5.2),
		CFrame.new(cfg.lobbyCenter.X, topY + 0.14, cfg.lobbyCenter.Z),
		GameConfig.Visual.stone, Enum.Material.Cobblestone, true)

	-- Decorative Wood & Grass conservatory trees in the lobby corners
	for _, treePos in ipairs({
		Vector3.new(-32, 0, 0), Vector3.new(32, 0, 0),
		Vector3.new(-32, 0, -10), Vector3.new(32, 0, -10),
	}) do
		decorPart(lobby, "LobbyTreeTrunk", Vector3.new(1.4, 6.5, 1.4),
			CFrame.new(cfg.lobbyCenter.X + treePos.X, topY + 3.25, cfg.lobbyCenter.Z + treePos.Z),
			GameConfig.Visual.bark, Enum.Material.Wood, true)
		for idx, off in ipairs({ Vector3.new(0, 4.2, 0), Vector3.new(2, 3.6, 0.4), Vector3.new(-2, 3.6, -0.4) }) do
			decorPart(lobby, "LobbyCanopy", Vector3.new(3.3, 3.1, 3.3),
				CFrame.new(cfg.lobbyCenter.X + treePos.X + off.X, topY + 5 + off.Y, cfg.lobbyCenter.Z + treePos.Z + off.Z),
				if idx % 2 == 0 then GameConfig.Visual.leafDark else GameConfig.Visual.leaf,
				Enum.Material.Grass, false, Enum.PartType.Ball)
		end
	end

	-- Grass shrubs around lobby edges
	for index, pos in ipairs({
		Vector3.new(-30, 0, 14), Vector3.new(30, 0, 14),
		Vector3.new(-34, 0, 0), Vector3.new(34, 0, 0),
		Vector3.new(-30, 0, -14), Vector3.new(30, 0, -14),
	}) do
		decorPart(lobby, "LobbyBush" .. tostring(index), Vector3.new(2.6, 1.8, 2.6),
			CFrame.new(cfg.lobbyCenter.X + pos.X, topY + 0.85, cfg.lobbyCenter.Z + pos.Z),
			if index % 2 == 0 then GameConfig.Visual.leafDark else GameConfig.Visual.leaf,
			Enum.Material.Grass, false, Enum.PartType.Ball)
	end

	-- Botanical flower borders
	local flowerColors = {
		GameConfig.Visual.flowerPink, GameConfig.Visual.flowerYellow,
		GameConfig.Visual.flowerWhite, GameConfig.Visual.blush,
	}
	for index = 1, 16 do
		local fx = math.random(-28, 28)
		local fz = math.random(-12, 12)
		decorPart(lobby, "LobbyFlower" .. tostring(index), Vector3.new(0.55, 0.45, 0.55),
			CFrame.new(cfg.lobbyCenter.X + fx, topY + 0.35, cfg.lobbyCenter.Z + fz),
			flowerColors[math.random(1, #flowerColors)], Enum.Material.SmoothPlastic, false, Enum.PartType.Ball)
	end

	-- Wrought-iron lantern posts with warm PointLights
	for index, pos in ipairs({
		Vector3.new(-16, 0, 10), Vector3.new(16, 0, 10),
		Vector3.new(-16, 0, -10), Vector3.new(16, 0, -10),
	}) do
		decorPart(lobby, "LobbyPostPlinth" .. tostring(index), Vector3.new(1.0, 0.5, 1.0),
			CFrame.new(cfg.lobbyCenter.X + pos.X, topY + 0.25, cfg.lobbyCenter.Z + pos.Z),
			GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
		decorPart(lobby, "LobbyPost" .. tostring(index), Vector3.new(0.32, 5.2, 0.32),
			CFrame.new(cfg.lobbyCenter.X + pos.X, topY + 3.1, cfg.lobbyCenter.Z + pos.Z),
			GameConfig.Visual.metalDark, Enum.Material.Metal, true)
		local lantern = decorPart(lobby, "LobbyLantern" .. tostring(index), Vector3.new(0.95, 1.0, 0.95),
			CFrame.new(cfg.lobbyCenter.X + pos.X, topY + 5.9, cfg.lobbyCenter.Z + pos.Z),
			Color3.fromRGB(255, 224, 155), Enum.Material.Neon, false, Enum.PartType.Ball)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 222, 160)
		light.Brightness = 1.15
		light.Range = 22
		light.Shadows = false
		light.Parent = lantern
	end

	-- Cloud cushions under lobby
	for index, pos in ipairs({
		Vector3.new(-30, 0, 0), Vector3.new(30, 0, 0),
		Vector3.new(-30, 0, -10), Vector3.new(30, 0, -10), Vector3.new(0, 0, -20),
	}) do
		decorPart(lobby, "LobbyCloud" .. tostring(index), Vector3.new(22, 10, 18),
			CFrame.new(cfg.lobbyCenter.X + pos.X, topY - 10, cfg.lobbyCenter.Z + pos.Z),
			if index % 2 == 0 then GameConfig.Visual.cloud else GameConfig.Visual.cream,
			Enum.Material.SmoothPlastic, false, Enum.PartType.Ball)
	end

	-- Growtopia Golden World Lock Monument (opens 7-Chapter Storyline)
	local lockPos = Vector3.new(12, topY, -108)
	decorPart(lobby, "WorldLockPlinth", Vector3.new(3.8, 1.0, 3.8),
		CFrame.new(lockPos + Vector3.new(0, 0.5, 0)),
		GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
	local lockBody = decorPart(lobby, "WorldLockBody", Vector3.new(2.8, 2.6, 1.8),
		CFrame.new(lockPos + Vector3.new(0, 2.3, 0)),
		GameConfig.Visual.gold, Enum.Material.Metal, true)
	decorPart(lobby, "WorldLockPlate", Vector3.new(0.8, 1.1, 1.9),
		CFrame.new(lockPos + Vector3.new(0, 2.2, 0)),
		Color3.fromRGB(28, 34, 46), Enum.Material.Slate, false)
	decorPart(lobby, "WorldLockKeyhole", Vector3.new(0.45, 0.75, 1.96),
		CFrame.new(lockPos + Vector3.new(0, 2.2, 0)),
		Color3.fromRGB(255, 224, 96), Enum.Material.Neon, false)
	decorPart(lobby, "WorldLockShackleL", Vector3.new(0.48, 1.5, 0.48),
		CFrame.new(lockPos + Vector3.new(-0.85, 4.2, 0)),
		GameConfig.Visual.gold, Enum.Material.Metal, false)
	decorPart(lobby, "WorldLockShackleR", Vector3.new(0.48, 1.5, 0.48),
		CFrame.new(lockPos + Vector3.new(0.85, 4.2, 0)),
		GameConfig.Visual.gold, Enum.Material.Metal, false)
	decorPart(lobby, "WorldLockShackleTop", Vector3.new(2.18, 0.48, 0.48),
		CFrame.new(lockPos + Vector3.new(0, 4.95, 0)),
		GameConfig.Visual.gold, Enum.Material.Metal, false)
	local lockBb = Instance.new("BillboardGui")
	lockBb.Size = UDim2.fromOffset(176, 36)
	lockBb.MaxDistance = 46
	lockBb.StudsOffsetWorldSpace = Vector3.new(0, 4.1, 0)
	lockBb.Parent = lockBody
	local lockLbl = Instance.new("TextLabel")
	lockLbl.Size = UDim2.fromScale(1, 1)
	lockLbl.BackgroundColor3 = Color3.fromRGB(24, 30, 40)
	lockLbl.BackgroundTransparency = 0.12
	lockLbl.Text = "🔒 WORLD LOCK · STORY"
	lockLbl.TextColor3 = Color3.fromRGB(255, 224, 110)
	lockLbl.Font = Enum.Font.GothamBold
	lockLbl.TextSize = 13
	lockLbl.Parent = lockBb
	Instance.new("UICorner", lockLbl).CornerRadius = UDim.new(0, 8)
	local lockPrompt = Instance.new("ProximityPrompt")
	lockPrompt.ActionText = "Open Sky Chronicle"
	lockPrompt.ObjectText = "Golden World Lock"
	lockPrompt.HoldDuration = 0
	lockPrompt.MaxActivationDistance = 12
	lockPrompt.RequiresLineOfSight = false
	lockPrompt.Parent = lockBody
	lockPrompt.Triggered:Connect(function(plr: Player)
		local ev = RemoteManager.GetEvent("OpenShop")
		if ev then ev:FireClient(plr, "Story") end
	end)

	-- Growtopia White World Door Portal (North Plaza)
	local doorPos = Vector3.new(0, topY, -130)
	decorPart(lobby, "WorldDoorPlinth", Vector3.new(9.2, 0.7, 4.4),
		CFrame.new(doorPos + Vector3.new(0, 0.35, 0)),
		GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
	decorPart(lobby, "WorldDoorFrame", Vector3.new(7.2, 8.8, 1.3),
		CFrame.new(doorPos + Vector3.new(0, 5.1, 0)),
		GameConfig.Visual.cream, Enum.Material.Marble, true)
	local doorGlow = decorPart(lobby, "WorldDoorCore", Vector3.new(4.8, 7.2, 0.9),
		CFrame.new(doorPos + Vector3.new(0, 4.3, 0.28)),
		Color3.fromRGB(246, 250, 255), Enum.Material.Neon, false)
	local doorLight = Instance.new("PointLight")
	doorLight.Color = Color3.fromRGB(220, 240, 255)
	doorLight.Brightness = 1.4
	doorLight.Range = 22
	doorLight.Parent = doorGlow
	local doorSign = decorPart(lobby, "WorldDoorSign", Vector3.new(8.2, 1.9, 0.5),
		CFrame.new(doorPos + Vector3.new(0, 10.6, 0.45)),
		Color3.fromRGB(20, 34, 26), Enum.Material.Slate, false)
	addSign(doorSign, "WHITE WORLD DOOR", GameConfig.Visual.woodDark, GameConfig.Visual.cream, 48)
	local doorPrompt = Instance.new("ProximityPrompt")
	doorPrompt.ActionText = "Enter World Door"
	doorPrompt.ObjectText = "Travel to Worlds"
	doorPrompt.HoldDuration = 0
	doorPrompt.MaxActivationDistance = 14
	doorPrompt.RequiresLineOfSight = false
	doorPrompt.Parent = doorGlow
	doorPrompt.Triggered:Connect(function(plr: Player)
		local ev = RemoteManager.GetEvent("OpenShop")
		if ev then ev:FireClient(plr, "Visit") end
	end)

	lobbyPart = platform
	lobby.Parent = Workspace
end

local function buildBridge()
	local old = Workspace:FindFirstChild("LobbyBridge")
	if old then old:Destroy() end
	local bridge = Instance.new("Model")
	bridge.Name = "LobbyBridge"
	local cfg = GameConfig.World
	local deck = Instance.new("Part")
	deck.Name = "Deck"
	deck.Size = cfg.lobbyBridgeSize
	deck.Position = cfg.lobbyBridge
	deck.Material = Enum.Material.Slate
	deck.Color = GameConfig.Visual.stoneDark
	deck.Anchored = true
	deck.CanCollide = true
	deck.Parent = bridge

	for _, side in ipairs({ -1, 1 }) do
		local curbX = cfg.lobbyBridge.X + side * (cfg.lobbyBridgeSize.X / 2 - 0.45)
		decorPart(bridge, "LobbyBridgeCurb",
			Vector3.new(0.9, 0.85, cfg.lobbyBridgeSize.Z),
			CFrame.new(curbX, cfg.lobbyBridge.Y + 0.45, cfg.lobbyBridge.Z),
			GameConfig.Visual.stone, Enum.Material.Cobblestone, true)
		for _, bz in ipairs({ -80, -72 }) do
			decorPart(bridge, "BridgeBollard",
				Vector3.new(0.55, 2.8, 0.55),
				CFrame.new(curbX, cfg.lobbyBridge.Y + 2.1, bz),
				GameConfig.Visual.metalDark, Enum.Material.Metal, true)
			decorPart(bridge, "BollardGlobe",
				Vector3.new(0.8, 0.8, 0.8),
				CFrame.new(curbX, cfg.lobbyBridge.Y + 3.75, bz),
				Color3.fromRGB(255, 224, 155), Enum.Material.Neon, false, Enum.PartType.Ball)
		end
	end

	local stripeWidth = (cfg.lobbyBridgeSize.X - 2.0) / #GameConfig.Visual.bridge
	for index, color in ipairs(GameConfig.Visual.bridge) do
		local stripe = Instance.new("Part")
		stripe.Name = "Stripe" .. tostring(index)
		stripe.Size = Vector3.new(stripeWidth + 0.04, 0.1, cfg.lobbyBridgeSize.Z - 1.2)
		stripe.Position = Vector3.new(
			cfg.lobbyBridge.X - (cfg.lobbyBridgeSize.X - 2.0) / 2 + stripeWidth * (index - 0.5),
			cfg.lobbyBridge.Y + 0.54,
			cfg.lobbyBridge.Z
		)
		stripe.Material = Enum.Material.Glass
		stripe.Color = color
		stripe.Transparency = 0.25
		stripe.Anchored = true
		stripe.CanCollide = false
		stripe.Parent = bridge
	end
	bridge.Parent = Workspace
end

local function buildWorldStore()
	local old = Workspace:FindFirstChild("WorldStoreBuilding")
	if old then old:Destroy() end
	local store = Instance.new("Model")
	store.Name = "WorldStoreBuilding"
	local cfg = GameConfig.World
	local wood = GameConfig.Visual.wood
	local woodDark = GameConfig.Visual.woodDark
	local metalDark = GameConfig.Visual.metalDark
	local gold = GameConfig.Visual.gold

	local storeCenter = cfg.worldStore

	-- Stepped Slate & Cobblestone base
	decorPart(store, "Plinth", Vector3.new(19.2, 0.6, 13.2), storeCenter + Vector3.new(0, 0.3, 0),
		GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
	decorPart(store, "Base", Vector3.new(18, 0.8, 12), storeCenter + Vector3.new(0, 0.8, 0),
		GameConfig.Visual.stone, Enum.Material.Cobblestone, true)
	-- Oak plank counter & top
	local counter = decorPart(store, "Counter", Vector3.new(14, 1.3, 4.6), storeCenter + Vector3.new(0, 1.85, 0),
		wood, Enum.Material.WoodPlanks, true)
	decorPart(store, "CounterTop", Vector3.new(14.6, 0.3, 5.2), storeCenter + Vector3.new(0, 2.65, 0),
		woodDark, Enum.Material.Wood, true)
	-- Back & side slatted paneling meeting awning flush
	decorPart(store, "BackPanel", Vector3.new(14.4, 6.1, 0.45), storeCenter + Vector3.new(0, 4.25, -2.6),
		wood, Enum.Material.WoodPlanks, true)
	for _, x in ipairs({ -6.8, 6.8 }) do
		decorPart(store, "SidePanel", Vector3.new(0.45, 4.8, 5.4), storeCenter + Vector3.new(x, 3.6, 0),
			wood, Enum.Material.WoodPlanks, true)
	end
	-- Timber columns + brass caps flush under sloped striped Fabric awning
	for _, x in ipairs({ -6.6, 6.6 }) do
		decorPart(store, "Post", Vector3.new(0.7, 5.2, 0.7), storeCenter + Vector3.new(x, 3.7, 2.4),
			woodDark, Enum.Material.Wood, true)
		decorPart(store, "PostCollar", Vector3.new(0.9, 0.3, 0.9), storeCenter + Vector3.new(x, 6.2, 2.4),
			gold, Enum.Material.Metal, false)
	end
	local awningColors = { Color3.fromRGB(29, 99, 66), GameConfig.Visual.cream, GameConfig.Visual.gold }
	for i, col in ipairs(awningColors) do
		decorPart(store, "AwningStripe" .. tostring(i),
			Vector3.new(16 / #awningColors, 0.38, 10.6),
			CFrame.new(storeCenter + Vector3.new(-8 + (i - 0.5) * (16 / #awningColors), 6.9, 0))
				* CFrame.Angles(math.rad(10), 0, 0),
			col, Enum.Material.Fabric, false)
	end
	-- Warm store lantern
	local storeLantern = decorPart(store, "StoreLantern", Vector3.new(0.85, 0.85, 0.85),
		storeCenter + Vector3.new(0, 5.6, 2.2), Color3.fromRGB(255, 224, 155), Enum.Material.Neon, false, Enum.PartType.Ball)
	local sLight = Instance.new("PointLight")
	sLight.Color = Color3.fromRGB(255, 222, 160)
	sLight.Brightness = 1.15
	sLight.Range = 20
	sLight.Shadows = false
	sLight.Parent = storeLantern

	-- Framed sign board
	local sign = decorPart(store, "Sign", Vector3.new(14, 2.4, 0.55), storeCenter + Vector3.new(0, 8.6, 2.7),
		Color3.fromRGB(20, 34, 26), Enum.Material.Slate, false)
	addSign(sign, "WORLD STORE", woodDark, gold, 48)
	-- Specimen display orbs
	for index, color in ipairs(GameConfig.Visual.bridge) do
		decorPart(store, "DisplayOrb" .. tostring(index), Vector3.new(0.9, 0.9, 0.9),
			storeCenter + Vector3.new(-4.5 + (index - 1) * 1.5, 3.25, -1.6),
			color, Enum.Material.SmoothPlastic, false, Enum.PartType.Ball)
	end

	worldStorePrompt = Instance.new("ProximityPrompt")
	worldStorePrompt.Name = "WorldStorePrompt"
	worldStorePrompt.ActionText = "Visit World Store"
	worldStorePrompt.ObjectText = "World Store"
	worldStorePrompt.HoldDuration = 0
	worldStorePrompt.MaxActivationDistance = 12
	worldStorePrompt.RequiresLineOfSight = false
	worldStorePrompt.Parent = counter
	worldStorePrompt.Triggered:Connect(function(player: Player)
		local event = RemoteManager.GetEvent("OpenWorldStore")
		if event then event:FireClient(player, "store") end
	end)

	-- Weather Shop kiosk section with timber columns and framed sign
	decorPart(store, "WeatherPlinth", Vector3.new(9.2, 0.6, 5.2), cfg.weatherShop + Vector3.new(0, 0.3, 0),
		GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
	local weatherCounter = decorPart(store, "WeatherCounter", Vector3.new(8.2, 1.3, 4.2), cfg.weatherShop + Vector3.new(0, 1.85, 0),
		wood, Enum.Material.WoodPlanks, true)
	decorPart(store, "WeatherTop", Vector3.new(8.6, 0.3, 4.6), cfg.weatherShop + Vector3.new(0, 2.65, 0),
		woodDark, Enum.Material.Wood, true)
	for _, wx in ipairs({ -3.8, 3.8 }) do
		decorPart(store, "WeatherPost", Vector3.new(0.45, 4.2, 0.45), cfg.weatherShop + Vector3.new(wx, 2.7, 1.9),
			woodDark, Enum.Material.Wood, true)
		decorPart(store, "WeatherBackPost", Vector3.new(0.45, 4.9, 0.45), cfg.weatherShop + Vector3.new(wx, 3.05, -1.9),
			woodDark, Enum.Material.Wood, true)
	end
	decorPart(store, "WeatherCanopy", Vector3.new(8.8, 0.35, 4.8),
		CFrame.new(cfg.weatherShop + Vector3.new(0, 5.3, 0)) * CFrame.Angles(math.rad(10), 0, 0),
		Color3.fromRGB(58, 128, 182), Enum.Material.Fabric, false)
	local weatherSign = decorPart(store, "WeatherSign", Vector3.new(8.2, 2.0, 0.45), cfg.weatherShop + Vector3.new(0, 6.4, 2.2),
		Color3.fromRGB(20, 34, 26), Enum.Material.Slate, false)
	addSign(weatherSign, "WEATHER SHOP", woodDark, GameConfig.Visual.cream, 48)
	weatherShopPrompt = Instance.new("ProximityPrompt")
	weatherShopPrompt.Name = "WeatherShopPrompt"
	weatherShopPrompt.ActionText = "Open Weather Shop"
	weatherShopPrompt.ObjectText = "Weather Shop"
	weatherShopPrompt.HoldDuration = 0
	weatherShopPrompt.MaxActivationDistance = 12
	weatherShopPrompt.RequiresLineOfSight = false
	weatherShopPrompt.Parent = weatherCounter
	weatherShopPrompt.Triggered:Connect(function(player: Player)
		local event = RemoteManager.GetEvent("OpenWorldStore")
		if event then event:FireClient(player, "weather") end
	end)

	store.Parent = Workspace
end

local function buildTradePosts()
	local old = Workspace:FindFirstChild("TradePosts")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "TradePosts"
	tradePrompts = {}

	for index, pos in ipairs({ GameConfig.World.tradePost1, GameConfig.World.tradePost2 }) do
		local post = Instance.new("Model")
		post.Name = "TradePost" .. tostring(index)
		local base = decorPart(post, "Base", Vector3.new(8.6, 1.1, 8.6), pos + Vector3.new(0, 0.55, 0),
			GameConfig.Visual.stone, Enum.Material.Cobblestone, true)
		for _, side in ipairs({ -1, 1 }) do
			decorPart(post, "Pillar", Vector3.new(2.0, 4.2, 2.0), pos + Vector3.new(side * 2.6, 2.7, 0),
				GameConfig.Visual.wood, Enum.Material.WoodPlanks, true)
			decorPart(post, "PillarTop", Vector3.new(2.4, 0.3, 2.4), pos + Vector3.new(side * 2.6, 4.95, 0),
				GameConfig.Visual.woodDark, Enum.Material.Wood, true)
		end
		-- Brass merchant balance scale centerpiece
		decorPart(post, "ScaleStem", Vector3.new(0.25, 1.4, 0.25), pos + Vector3.new(0, 1.8, 0),
			GameConfig.Visual.gold, Enum.Material.Metal, false)
		decorPart(post, "ScaleBeam", Vector3.new(2.0, 0.16, 0.16), pos + Vector3.new(0, 2.4, 0),
			GameConfig.Visual.gold, Enum.Material.Metal, false)
		-- Fabric canopy + framed sign
		decorPart(post, "Roof", Vector3.new(10.2, 0.45, 4.4), pos + Vector3.new(0, 5.65, 0),
			if index == 1 then GameConfig.Visual.blush else Color3.fromRGB(54, 128, 118),
			Enum.Material.Fabric, false)
		local sign = decorPart(post, "Sign", Vector3.new(6.8, 1.7, 0.45), pos + Vector3.new(0, 6.7, 2.2),
			Color3.fromRGB(20, 34, 26), Enum.Material.Slate, false)
		addSign(sign, "TRADE POST", GameConfig.Visual.wood, GameConfig.Visual.gold, 48)

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "TradePrompt"
		prompt.ActionText = "Trade"
		prompt.ObjectText = "Trade Post"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = base
		prompt.Triggered:Connect(function(player: Player)
			local event = RemoteManager.GetEvent("OpenTradeUI")
			if event then event:FireClient(player) end
		end)
		table.insert(tradePrompts, prompt)
		post.Parent = folder
	end
	folder.Parent = Workspace
end

function WorldManager.Init()
	if initialized then
		return
	end
	initialized = true
	RemoteManager.Init()

	buildLobby()
	buildBridge()
	buildWorldStore()
	buildTradePosts()

	print("[CoOp] WorldManager: lobby + world store + trade posts built")
end

function WorldManager.GetLobbySpawn(): Vector3
	return GameConfig.World.lobbySpawn
end

local ok, e = pcall(WorldManager.Init)
if not ok then
	warn("[CoOp] WorldManager.Init threw: " .. tostring(e))
end
return WorldManager
