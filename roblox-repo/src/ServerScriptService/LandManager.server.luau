--!strict
-- ServerScriptService/LandManager.server.luau
-- World land expansion. Players buy land slots with coins; each purchase
-- builds a new region (platform + connecting path + decor) attached to the
-- shared world, expanding it for everyone. Ownership is global (world data
-- store), so any purchase benefits the whole world and is saved safely.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))

local LandManager = {}

local builtSlots: { [string]: boolean } = {}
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

-- Broadcast the current owned-land list to a specific player or all clients.
local function pushLandState(target: Player?)
	local event = RemoteManager.GetEvent("LandUpdated")
	if event then
		local payload = { land = DataManager.GetOwnedLand() }
		if target then
			event:FireClient(target, payload)
		else
			event:FireAllClients(payload)
		end
	end
end

-- Helper to build a decorative anchored part (mirrors WorldManager style).
local function decorPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	if shape then p.Shape = shape end
	p.Anchored = true
	p.CanCollide = canCollide
	p.Parent = parent
	return p
end

-- Connect a path from the nearest island/market outer edge to the new region edge.
local function buildPath(region: Model, slot: any)
	local center = slot.center
	local islandTopY = GameConfig.World.islandTopY
	local halfIsland = GameConfig.World.islandSize / 2
	local start: Vector3

	if slot.id == "south1" then
		-- Connect from the south edge of the Cloud Market platform.
		start = Vector3.new(0, islandTopY, GameConfig.Delivery.marketZone.Z + GameConfig.Delivery.marketZoneSize.Z / 2 - 1)
	elseif slot.id == "far_east" then
		-- Connect from East Meadow's outer edge (or east island edge).
		start = Vector3.new(113, islandTopY, 0)
	else
		local flat = Vector3.new(center.X, 0, center.Z)
		local dir = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(1, 0, 0)
		local edgeDist = math.min(halfIsland / math.max(math.abs(dir.X), 0.001), halfIsland / math.max(math.abs(dir.Z), 0.001))
		start = Vector3.new(dir.X * (edgeDist - 2), islandTopY, dir.Z * (edgeDist - 2))
	end

	local finish = Vector3.new(center.X, islandTopY, center.Z)
	local offset = finish - start
	decorPart(
		region,
		"ConnectingPath",
		Vector3.new(6, 0.3, math.max(2, offset.Magnitude)),
		CFrame.lookAt((start + finish) / 2 + Vector3.new(0, 0.15, 0), finish),
		GameConfig.Visual.stone,
		Enum.Material.SmoothPlastic,
		true
	)
end

-- Build a single land region: platform + path + decor.
local function buildRegion(slot: any)
	if builtSlots[slot.id] then
		return
	end
	local region = Instance.new("Model")
	region.Name = "LandRegion_" .. slot.id
	local topY = slot.center.Y + slot.size.Y / 2

	-- Main platform.
	local platform = Instance.new("Part")
	platform.Name = "Platform"
	platform.Size = slot.size
	platform.Position = slot.center
	platform.Material = Enum.Material.SmoothPlastic
	platform.Color = GameConfig.Visual.grass
	platform.Anchored = true
	platform.CanCollide = true
	platform.Parent = region

	-- Stone border ring.
	local halfX = slot.size.X / 2
	local halfZ = slot.size.Z / 2
	for index = 1, 28 do
		local angle = (index - 1) * (math.pi * 2 / 28)
		local radius = math.min(halfX, halfZ) - 2
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		decorPart(region, "Border" .. tostring(index),
			Vector3.new(3, 1.4, 3),
			CFrame.new(slot.center.X + x, topY + 0.7, slot.center.Z + z),
			if index % 3 == 0 then GameConfig.Visual.stoneDark else GameConfig.Visual.stone,
			Enum.Material.SmoothPlastic, true)
	end

	-- Connecting path to the island.
	buildPath(region, slot)

	-- Trees and bushes for a lived-in region.
	local treeCount = 4
	local minTreeX = math.floor(-halfX + 6)
	local maxTreeX = math.floor(halfX - 6)
	local minTreeZ = math.floor(-halfZ + 6)
	local maxTreeZ = math.floor(halfZ - 6)
	for index = 1, treeCount do
		local tx = math.random(minTreeX, maxTreeX)
		local tz = math.random(minTreeZ, maxTreeZ)
		decorPart(region, "TreeTrunk" .. tostring(index), Vector3.new(1.4, 6, 1.4),
			CFrame.new(slot.center.X + tx, topY + 3, slot.center.Z + tz),
			GameConfig.Visual.bark, Enum.Material.SmoothPlastic, true)
		for _, off in ipairs({ Vector3.new(0, 4, 0), Vector3.new(2, 3.5, 0), Vector3.new(-2, 3.5, 0) }) do
			decorPart(region, "Canopy" .. tostring(index), Vector3.new(3, 3, 3),
				CFrame.new(slot.center.X + tx + off.X, topY + 5 + off.Y, slot.center.Z + tz),
				GameConfig.Visual.leaf, Enum.Material.SmoothPlastic, false, Enum.PartType.Ball)
		end
	end

	-- Bushes.
	local minBushX = math.floor(-halfX + 5)
	local maxBushX = math.floor(halfX - 5)
	local minBushZ = math.floor(-halfZ + 5)
	local maxBushZ = math.floor(halfZ - 5)
	for index = 1, 6 do
		local bx = math.random(minBushX, maxBushX)
		local bz = math.random(minBushZ, maxBushZ)
		decorPart(region, "Bush" .. tostring(index), Vector3.new(2.4, 1.6, 2.4),
			CFrame.new(slot.center.X + bx, topY + 0.8, slot.center.Z + bz),
			GameConfig.Visual.leaf, Enum.Material.SmoothPlastic, false, Enum.PartType.Ball)
	end

	-- A small sign so players know the region name.
	decorPart(region, "SignPost", Vector3.new(0.4, 3, 0.4),
		CFrame.new(slot.center.X, topY + 1.5, slot.center.Z + halfZ - 1),
		GameConfig.Visual.woodDark, Enum.Material.SmoothPlastic, true)
	local signTop = decorPart(region, "SignTop", Vector3.new(4, 1.4, 0.4),
		CFrame.new(slot.center.X, topY + 3.4, slot.center.Z + halfZ - 1),
		GameConfig.Visual.wood, Enum.Material.SmoothPlastic, false)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local sGui = Instance.new("SurfaceGui")
		sGui.Face = face
		sGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sGui.PixelsPerStud = 40
		sGui.Parent = signTop
		local sText = Instance.new("TextLabel")
		sText.Size = UDim2.fromScale(1, 1)
		sText.BackgroundTransparency = 1
		sText.Text = slot.label
		sText.TextColor3 = GameConfig.Visual.cream
		sText.Font = Enum.Font.GothamBold
		sText.TextScaled = true
		sText.Parent = sGui
	end

	region.Parent = Workspace
	builtSlots[slot.id] = true
end

-- Build all regions that are already owned (on load / restart).
local function buildAllOwned()
	for _, id in ipairs(DataManager.GetOwnedLand()) do
		local slot = GameConfig.GetLandSlot(id)
		if slot then
			buildRegion(slot)
		end
	end
end

-- ── Buy land ───────────────────────────────────────────────────────────────
local function onBuyLand(player: Player, slotId: string)
	local slot = GameConfig.GetLandSlot(slotId)
	if not slot then
		notify(player, "That land is not available.", "Warning")
		return
	end
	-- Already owned (globally)?
	for _, owned in ipairs(DataManager.GetOwnedLand()) do
		if owned == slotId then
			notify(player, slot.label .. " is already part of the world.", "Info")
			return
		end
	end
	local data = DataManager.GetData(player)
	if not data then return end
	if data.coins < slot.price then
		notify(player, "Not enough coins to buy " .. slot.label .. ".", "Warning")
		return
	end
	data.coins -= slot.price
	DataManager.OwnLand(slotId)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	buildRegion(slot)
	pushLandState()
	notify(nil, slot.label .. " has been added to the world!", "Success")
	notify(player, "Thank you! " .. slot.label .. " now belongs to the world.", "Success")
end

function LandManager.Init()
	if initialized then
		return
	end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()
	DataManager.LoadWorldLand()

	buildAllOwned()
	pushLandState()

	Players.PlayerAdded:Connect(function(player: Player)
		pushLandState(player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		pushLandState(player)
	end

	local buyEvent = RemoteManager.GetEvent("BuyLand")
	if buyEvent then
		buyEvent.OnServerEvent:Connect(onBuyLand)
	end

	print("[CoOp] LandManager: land expansion ready (" .. tostring(#DataManager.GetOwnedLand()) .. " regions built)")
end

local ok, e = pcall(LandManager.Init)
if not ok then
	warn("[CoOp] LandManager.Init threw: " .. tostring(e))
end
return LandManager
