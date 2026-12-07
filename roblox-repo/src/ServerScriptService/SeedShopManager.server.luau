--!strict
-- ServerScriptService/SeedShopManager.luau
-- Global seed shop: restocks every 180 seconds with guaranteed common seeds
-- and random rare seeds, broadcasts the live stock + next restock time via
-- ReplicatedStorage.Remotes.ShopRestocked, and validates one-tap seed
-- purchases.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))

local SeedShopManager = {}

local stock: { [string]: number } = {}
local nextRestockAt = 0
local initialized = false
local shopTimerLabels: { TextLabel } = {}
local timerAccumulator = 0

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

local function copyStock(): { [string]: number }
	local copy: { [string]: number } = {}
	for name, count in pairs(stock) do
		copy[name] = count
	end
	return copy
end

local function broadcast()
	local event = RemoteManager.GetEvent("ShopRestocked")
	if event then
		for _, cropName in ipairs(GameConfig.CropList) do
			event:SetAttribute("Stock_" .. cropName, stock[cropName] or 0)
		end
		event:SetAttribute("NextRestockAt", nextRestockAt)
		event:FireAllClients({
			stock = copyStock(),
			nextRestockAt = nextRestockAt,
		})
	end
end

local function createOrientedPart(
	parent: Instance,
	name: string,
	size: Vector3,
	originCF: CFrame,
	localCF: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = originCF * localCF
	part.Material = material or Enum.Material.SmoothPlastic
	part.Color = color
	if shape then part.Shape = shape end
	part.Anchored = true
	part.CanCollide = true
	part.Parent = parent
	return part
end

local function addSurfaceSign(parent: Part, text: string): { TextLabel }
	local labels: { TextLabel } = {}
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 48
		gui.Parent = parent

		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(20, 34, 26)
		bg.BorderSizePixel = 0
		bg.Parent = gui

		local pad = Instance.new("UIPadding", bg)
		pad.PaddingLeft = UDim.new(0.06, 0)
		pad.PaddingRight = UDim.new(0.06, 0)
		pad.PaddingTop = UDim.new(0.1, 0)
		pad.PaddingBottom = UDim.new(0.1, 0)

		local stroke = Instance.new("UIStroke", bg)
		stroke.Color = GameConfig.Visual.gold
		stroke.Thickness = 4
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

		local label = Instance.new("TextLabel")
		label.Name = "SignText"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = text
		label.TextColor3 = GameConfig.Visual.cream
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextWrapped = true
		label.Parent = bg
		table.insert(labels, label)
	end
	return labels
end

local function buildStand(
	parent: Instance,
	name: string,
	center: Vector3,
	title: string,
	promptText: string,
	shopKind: string,
	colors: { Color3 }
): { TextLabel }
	local wood = GameConfig.Visual.wood
	local woodDark = GameConfig.Visual.woodDark
	local metalDark = GameConfig.Visual.metalDark
	local gold = GameConfig.Visual.gold
	-- Face inward toward island center (X=0): Front (-Z) points to plaza
	local yaw = if center.X >= 0 then math.rad(90) else math.rad(-90)
	local originCF = CFrame.new(center) * CFrame.Angles(0, yaw, 0)

	-- Stepped Slate & Cobblestone base platform
	createOrientedPart(parent, name .. "Plinth", Vector3.new(13.2, 0.55, 9.2), originCF, CFrame.new(0, 0.25, 0), GameConfig.Visual.stoneDark, Enum.Material.Slate)
	createOrientedPart(parent, name .. "Base", Vector3.new(12, 0.7, 8), originCF, CFrame.new(0, 0.75, 0), GameConfig.Visual.stone, Enum.Material.Cobblestone)

	-- Oak plank counter & overhang countertop
	local counter = createOrientedPart(parent, name .. "Counter", Vector3.new(10.2, 1.3, 3.4), originCF, CFrame.new(0, 1.75, -1.2), wood, Enum.Material.WoodPlanks)
	createOrientedPart(parent, name .. "CounterTop", Vector3.new(10.8, 0.3, 4.0), originCF, CFrame.new(0, 2.55, -1.2), woodDark, Enum.Material.Wood)
	createOrientedPart(parent, name .. "CounterTrim", Vector3.new(10.9, 0.14, 0.14), originCF, CFrame.new(0, 2.55, -3.22), gold, Enum.Material.Metal).CanCollide = false

	-- Back & side slatted paneling
	createOrientedPart(parent, name .. "BackPanel", Vector3.new(10.4, 4.6, 0.45), originCF, CFrame.new(0, 3.4, 2.8), wood, Enum.Material.WoodPlanks)
	for _, x in ipairs({ -5.0, 5.0 }) do
		createOrientedPart(parent, name .. "SidePanel", Vector3.new(0.45, 4.6, 5.6), originCF, CFrame.new(x, 3.4, 0.2), wood, Enum.Material.WoodPlanks)
	end

	-- Timber corner columns + brass collars
	for _, x in ipairs({ -4.8, 4.8 }) do
		createOrientedPart(parent, name .. "Post", Vector3.new(0.65, 5.45, 0.65), originCF, CFrame.new(x, 3.82, -2.6), woodDark, Enum.Material.Wood)
		createOrientedPart(parent, name .. "PostBack", Vector3.new(0.65, 6.8, 0.65), originCF, CFrame.new(x, 4.5, 2.7), woodDark, Enum.Material.Wood)
		createOrientedPart(parent, name .. "PostCollar", Vector3.new(0.82, 0.28, 0.82), originCF, CFrame.new(x, 6.45, -2.6), gold, Enum.Material.Metal).CanCollide = false
	end

	-- Pitched striped canvas Fabric awning (-12 deg downward slope toward plaza front)
	local awningCF = CFrame.new(0, 7.15, -0.1) * CFrame.Angles(math.rad(-12), 0, 0)
	createOrientedPart(parent, name .. "AwningUnder", Vector3.new(12.2, 0.25, 6.8), originCF, awningCF * CFrame.new(0, -0.1, 0), woodDark, Enum.Material.Wood).CanCollide = false
	for index, color in ipairs(colors) do
		local stripe = createOrientedPart(
			parent,
			name .. "AwningStripe" .. tostring(index),
			Vector3.new(12.2 / #colors, 0.35, 6.9),
			originCF,
			awningCF * CFrame.new(-6.1 + (index - 0.5) * (12.2 / #colors), 0.14, 0),
			color,
			Enum.Material.Fabric
		)
		stripe.CanCollide = false
	end
	-- Front awning valance fascia trim
	createOrientedPart(parent, name .. "Valance", Vector3.new(12.3, 0.55, 0.22), originCF, CFrame.new(0, 6.35, -3.4), metalDark, Enum.Material.Metal).CanCollide = false

	-- Hanging brass lantern under awning
	local bulb = createOrientedPart(parent, name .. "Lantern", Vector3.new(0.75, 0.85, 0.75), originCF, CFrame.new(0, 5.75, -2.5), Color3.fromRGB(255, 224, 155), Enum.Material.Neon, Enum.PartType.Ball)
	bulb.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 224, 160)
	light.Brightness = 1.1
	light.Range = 18
	light.Shadows = false
	light.Parent = bulb

	-- Framed signboard above awning fascia
	local signFrame = createOrientedPart(parent, name .. "SignFrame", Vector3.new(10.4, 2.5, 0.65), originCF, CFrame.new(0, 8.8, -2.4), metalDark, Enum.Material.Metal)
	signFrame.CanCollide = false
	local sign = createOrientedPart(parent, name .. "Sign", Vector3.new(10.0, 2.2, 0.75), originCF, CFrame.new(0, 8.8, -2.4), Color3.fromRGB(20, 34, 26), Enum.Material.Slate)
	sign.CanCollide = false
	local signLabels = addSurfaceSign(sign, title)

	-- Wooden display trays + botanical orb specimens on counter
	for index, color in ipairs(colors) do
		local cx = -3.0 + (index - 1) * 3.0
		local tray = createOrientedPart(
			parent,
			name .. "DisplayTray" .. tostring(index),
			Vector3.new(1.7, 0.35, 1.5),
			originCF,
			CFrame.new(cx, 2.88, -1.2),
			wood,
			Enum.Material.WoodPlanks
		)
		tray.CanCollide = false
		local orb = createOrientedPart(
			parent,
			name .. "DisplaySpecimen" .. tostring(index),
			Vector3.new(0.95, 0.95, 0.95),
			originCF,
			CFrame.new(cx, 3.45, -1.2),
			color,
			Enum.Material.SmoothPlastic,
			Enum.PartType.Ball
		)
		orb.CanCollide = false
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenPrompt"
	prompt.ActionText = promptText
	prompt.ObjectText = if shopKind == "Seeds" then "Seed Shop" else "Tool Upgrades"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	prompt.Triggered:Connect(function(player: Player)
		local event = RemoteManager.GetEvent("OpenShop")
		if event then event:FireClient(player, shopKind) end
	end)
	return if shopKind == "Seeds" then signLabels else {}
end

local function ensureStalls()
	local existing = Workspace:FindFirstChild("ServiceStands")
	if existing then existing:Destroy() end
	local stands = Instance.new("Folder")
	stands.Name = "ServiceStands"
	stands.Parent = Workspace
	shopTimerLabels = buildStand(
		stands,
		"SeedStall",
		GameConfig.World.seedStall,
		"SEED SHOP\nRestocks in 03:00",
		"Browse seeds",
		"Seeds",
		{ Color3.fromRGB(224, 108, 134), GameConfig.Visual.cream, Color3.fromRGB(76, 158, 98) }
	)
	buildStand(
		stands,
		"UpgradeStand",
		GameConfig.World.upgradeStand,
		"TOOL UPGRADES\nCopper · Gold · Rainbow",
		"View upgrades",
		"Upgrades",
		{ GameConfig.Visual.metal, GameConfig.Visual.gold, Color3.fromRGB(132, 114, 198) }
	)
end

local function restock()
	stock = {}
	for _, cropName in ipairs(GameConfig.CommonCrops) do
		stock[cropName] = GameConfig.Shop.commonStockPerRestock
	end
	for _, cropName in ipairs(GameConfig.UncommonCrops) do
		stock[cropName] = GameConfig.Shop.uncommonStockPerRestock
	end
	for _, cropName in ipairs(GameConfig.RareCrops) do
		if math.random() < GameConfig.Shop.rareStockChance then
			stock[cropName] = math.random(1, GameConfig.Shop.rareStockMax)
		end
	end
	for _, cropName in ipairs(GameConfig.EpicCrops) do
		if math.random() < GameConfig.Shop.epicStockChance then
			stock[cropName] = math.random(1, GameConfig.Shop.epicStockMax)
		end
	end
	for _, cropName in ipairs(GameConfig.LegendaryCrops) do
		if math.random() < GameConfig.Shop.legendaryStockChance then
			stock[cropName] = math.random(1, GameConfig.Shop.legendaryStockMax)
		end
	end
	nextRestockAt = Workspace:GetServerTimeNow() + GameConfig.Shop.restockIntervalSeconds
	for _, lbl in ipairs(shopTimerLabels) do
		lbl.Text = "SEED SHOP\nRestocks in 03:00"
	end
	broadcast()
end

local function onBuySeed(player: Player, cropName: string)
	if type(cropName) ~= "string" then
		return
	end
	local crop = GameConfig.Crops[cropName]
	if not crop then
		return
	end
	if (stock[cropName] or 0) <= 0 then
		notify(player, cropName .. " is sold out. Wait for the next restock.", "Warning")
		return
	end
	local data = DataManager.GetData(player)
	if not data then
		return
	end
	if data.coins < crop.seedCost then
		notify(player, "Not enough coins for " .. cropName .. " seeds.", "Warning")
		return
	end
	data.coins -= crop.seedCost
	DataManager.AddSeed(player, cropName, 1)
	DataManager.SetUnlockedSeed(player, cropName, true)
	stock[cropName] = (stock[cropName] or 0) - 1
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	broadcast()
end

function SeedShopManager.Init()
	if initialized then
		return
	end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()

	ensureStalls()
	restock()
	-- late joiners need the current stock, not just the startup broadcast
	Players.PlayerAdded:Connect(function(_: Player)
		broadcast()
	end)

	local buyEvent = RemoteManager.GetEvent("BuySeed")
	if buyEvent then
		buyEvent.OnServerEvent:Connect(onBuySeed)
	end

	RunService.Heartbeat:Connect(function(dt: number)
		timerAccumulator += dt
		if timerAccumulator >= 1 then
			timerAccumulator = 0
			if #shopTimerLabels > 0 then
				local remaining = math.max(0, math.ceil(nextRestockAt - Workspace:GetServerTimeNow()))
				local txt = string.format("SEED SHOP\nRestocks in %02d:%02d", math.floor(remaining / 60), remaining % 60)
				for _, lbl in ipairs(shopTimerLabels) do
					lbl.Text = txt
				end
			end
		end
		if Workspace:GetServerTimeNow() >= nextRestockAt then
			restock()
		end
	end)
end

local ok, e = pcall(SeedShopManager.Init)
if not ok then
	warn("[CoOp] SeedShopManager.Init threw: " .. tostring(e))
end
return SeedShopManager
