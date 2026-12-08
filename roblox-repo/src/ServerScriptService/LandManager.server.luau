--!strict
-- ServerScriptService/LandManager.server.luau
-- Floating Sky Land Expansion + Land Upgrade System (Lv.1 .. MAX Lv.10).
-- Every purchased island spawns +2 real farmable Soil Planter Plots inside
-- Workspace.GardenPlots, an enchanted crystal spire beneath the island,
-- connecting cobblestone sky bridges, and upgradable crystal pylons.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))

local LandManager = {}

local builtSlots: { [string]: Model } = {}
local slotSignLabels: { [string]: { TextLabel } } = {}
local slotPlots: { [string]: { Part } } = {}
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

local function pushLandState(target: Player?)
	local event = RemoteManager.GetEvent("LandUpdated")
	if event then
		local land = DataManager.GetOwnedLand()
		local tiers = DataManager.GetLandTiers()
		event:SetAttribute("LandJson", HttpService:JSONEncode(land))
		event:SetAttribute("TiersJson", HttpService:JSONEncode(tiers))
		local payload = {
			land = land,
			tiers = tiers,
			landTiers = tiers,
		}
		if target then
			event:FireClient(target, payload)
		else
			event:FireAllClients(payload)
		end
	end
end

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

local function ensureGardenPlotsFolder(): Folder
	local existing = Workspace:FindFirstChild("GardenPlots")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "GardenPlots"
	f.Parent = Workspace
	return f
end

local function buildSkyPlot(plotName: string, pos: Vector3, landId: string, tier: number): Part
	local folder = ensureGardenPlotsFolder()
	local existing = folder:FindFirstChild(plotName)
	if existing and existing:IsA("Part") then
		existing:SetAttribute("LandTier", tier)
		return existing
	end

	local p = Instance.new("Part")
	p.Name = plotName
	p.Size = GameConfig.Plots.size
	p.Position = pos
	p.Material = Enum.Material.Ground
	p.Color = GameConfig.Visual.soil
	p.Anchored = true
	p.CanCollide = true
	p:SetAttribute("IsGardenPlot", true)
	p:SetAttribute("LandId", landId)
	p:SetAttribute("LandTier", tier)
	p.Parent = folder

	local bb = Instance.new("BillboardGui")
	bb.Name = "PlotLabel"
	bb.Size = UDim2.fromOffset(122, 30)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 48
	bb.Parent = p

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(18, 28, 23)
	lbl.BackgroundTransparency = 0.12
	lbl.Text = "Sky Plot"
	lbl.TextColor3 = GameConfig.Visual.cream
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = bb
	Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 8)
	local stroke = Instance.new("UIStroke", lbl)
	stroke.Color = GameConfig.Visual.gold
	stroke.Thickness = 1.4
	stroke.Transparency = 0.35
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local frame = Instance.new("Model")
	frame.Name = "PlanterFrame"
	local railY = pos.Y + p.Size.Y / 2 - GameConfig.Plots.borderHeight / 2
	for _, rail in ipairs({
		{ "Front", Vector3.new(8, GameConfig.Plots.borderHeight, 0.8), Vector3.new(0, 0, -3.5) },
		{ "Back", Vector3.new(8, GameConfig.Plots.borderHeight, 0.8), Vector3.new(0, 0, 3.5) },
		{ "Left", Vector3.new(0.8, GameConfig.Plots.borderHeight, 6), Vector3.new(-3.5, 0, 0) },
		{ "Right", Vector3.new(0.8, GameConfig.Plots.borderHeight, 6), Vector3.new(3.5, 0, 0) },
	}) do
		decorPart(frame, rail[1] :: string, rail[2] :: Vector3,
			CFrame.new(pos + Vector3.new(0, railY - pos.Y, 0) + (rail[3] :: Vector3)),
			GameConfig.Visual.wood, Enum.Material.WoodPlanks, true)
	end
	for _, corner in ipairs({
		Vector3.new(-3.55, 0, -3.55), Vector3.new(3.55, 0, -3.55),
		Vector3.new(-3.55, 0, 3.55), Vector3.new(3.55, 0, 3.55),
	}) do
		decorPart(frame, "CornerPost", Vector3.new(0.95, 1.85, 0.95),
			CFrame.new(pos + corner + Vector3.new(0, 0.25, 0)),
			GameConfig.Visual.woodDark, Enum.Material.Wood, true)
		decorPart(frame, "BrassFinial", Vector3.new(0.6, 0.35, 0.6),
			CFrame.new(pos + corner + Vector3.new(0, 1.32, 0)),
			GameConfig.Visual.gold, Enum.Material.Metal, false, Enum.PartType.Ball)
	end
	frame.Parent = p
	return p
end

local function buildPath(region: Model, slot: any)
	local center = slot.center
	local islandTopY = GameConfig.World.islandTopY
	local halfIsland = GameConfig.World.islandSize / 2
	local start: Vector3

	if slot.id == "south1" then
		start = Vector3.new(0, islandTopY, GameConfig.Delivery.marketZone.Z + GameConfig.Delivery.marketZoneSize.Z / 2 - 1)
	elseif slot.id == "far_east" then
		start = Vector3.new(113, islandTopY, 0)
	else
		local flat = Vector3.new(center.X, 0, center.Z)
		local dir = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(1, 0, 0)
		local edgeDist = math.min(halfIsland / math.max(math.abs(dir.X), 0.001), halfIsland / math.max(math.abs(dir.Z), 0.001))
		start = Vector3.new(dir.X * (edgeDist - 2), islandTopY, dir.Z * (edgeDist - 2))
	end

	local finish = Vector3.new(center.X, islandTopY, center.Z)
	local offset = finish - start
	local bridgeCF = CFrame.lookAt((start + finish) / 2 + Vector3.new(0, 0.16, 0), finish)
	local len = math.max(2, offset.Magnitude)
	decorPart(region, "ConnectingPath", Vector3.new(6.8, 0.4, len), bridgeCF,
		GameConfig.Visual.stone, Enum.Material.Cobblestone, true)
	for _, side in ipairs({ -3.3, 3.3 }) do
		decorPart(region, "BridgeCurb", Vector3.new(0.45, 0.85, len),
			bridgeCF * CFrame.new(side, 0.4, 0), GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
	end
end

local function applyTierVisuals(region: Model, slot: any, tier: number)
	local topY = slot.center.Y + slot.size.Y / 2
	local labels = slotSignLabels[slot.id]
	if labels then
		local suffix = if tier >= GameConfig.LandMaxTier then " · MAX LV.10" else (" · Lv." .. tostring(tier))
		for _, lbl in ipairs(labels) do
			lbl.Text = slot.label .. suffix
		end
	end
	if slotPlots[slot.id] then
		for _, p in ipairs(slotPlots[slot.id]) do
			p:SetAttribute("LandTier", tier)
		end
	end
	local pylonFolder = region:FindFirstChild("TierPylons")
	if pylonFolder then pylonFolder:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "TierPylons"
	folder.Parent = region

	local halfX = slot.size.X / 2 - 4
	local halfZ = slot.size.Z / 2 - 4
	local corners = {
		Vector3.new(-halfX, 0, -halfZ), Vector3.new(halfX, 0, -halfZ),
		Vector3.new(-halfX, 0, halfZ), Vector3.new(halfX, 0, halfZ),
	}
	for idx, c in ipairs(corners) do
		if idx <= math.min(4, tier) then
			local crystalCol = if tier >= 8 then Color3.fromRGB(255, 210, 90)
				elseif tier >= 4 then Color3.fromRGB(115, 232, 255)
				else Color3.fromRGB(130, 240, 172)
			decorPart(folder, "PylonBase", Vector3.new(1.8, 1.0, 1.8),
				CFrame.new(slot.center.X + c.X, topY + 0.5, slot.center.Z + c.Z),
				GameConfig.Visual.stoneDark, Enum.Material.Slate, true)
			decorPart(folder, "PylonCrystal", Vector3.new(0.95, 2.2 + tier * 0.18, 0.95),
				CFrame.new(slot.center.X + c.X, topY + 2.1 + tier * 0.09, slot.center.Z + c.Z) * CFrame.Angles(0, math.rad(45), 0),
				crystalCol, Enum.Material.Neon, false)
		end
	end
end

local function buildRegion(slot: any)
	if builtSlots[slot.id] then
		return
	end
	local region = Instance.new("Model")
	region.Name = "LandRegion_" .. slot.id
	local topY = slot.center.Y + slot.size.Y / 2
	local tier = DataManager.GetLandTier(slot.id)

	-- Stepped floating sky platform + crystalline underside spire
	local platform = Instance.new("Part")
	platform.Name = "Platform"
	platform.Size = slot.size
	platform.Position = slot.center
	platform.Material = Enum.Material.Grass
	platform.Color = GameConfig.Visual.grass
	platform.Anchored = true
	platform.CanCollide = true
	platform.Parent = region

	decorPart(region, "UnderCliff",
		Vector3.new(slot.size.X - 6, 5, slot.size.Z - 6),
		CFrame.new(slot.center.X, slot.center.Y - 4.5, slot.center.Z),
		GameConfig.Visual.stoneDark, Enum.Material.Basalt, false)
	decorPart(region, "UnderSpire",
		Vector3.new(slot.size.X * 0.42, 11, slot.size.Z * 0.42),
		CFrame.new(slot.center.X, slot.center.Y - 11.5, slot.center.Z) * CFrame.Angles(0, math.rad(45), 0),
		GameConfig.Visual.soilDark, Enum.Material.Slate, false)
	decorPart(region, "CrystalCore",
		Vector3.new(4.2, 6.5, 4.2),
		CFrame.new(slot.center.X, slot.center.Y - 16.5, slot.center.Z),
		GameConfig.Palette.crystalCyan, Enum.Material.Neon, false)

	local halfX = slot.size.X / 2
	local halfZ = slot.size.Z / 2

	-- A thin basalt ledge around each expansion island adds a visible cliff seam.
	local ledgeY = slot.center.Y - 4.5
	local ledgeOffsetX = halfX - 1
	local ledgeOffsetZ = halfZ - 1
	local ledgeSpanX = math.max(8, slot.size.X - 14)
	local ledgeSpanZ = math.max(8, slot.size.Z - 14)
	for _, side in ipairs({ -1, 1 }) do
		local ledgeColor = if side == 1 then GameConfig.Visual.stoneDark else GameConfig.Palette.slate
		local stagger = side * 0.8
		local xLedge = decorPart(region, "BasaltCliffLedge", Vector3.new(4, 0.65, ledgeSpanZ),
			CFrame.new(slot.center.X + side * ledgeOffsetX, ledgeY + side * 0.06, slot.center.Z + stagger),
			ledgeColor, Enum.Material.Basalt, false)
		xLedge.CanTouch = false
		xLedge.CanQuery = false
		xLedge.CastShadow = false
		local zLedge = decorPart(region, "BasaltCliffLedge", Vector3.new(ledgeSpanX, 0.65, 4),
			CFrame.new(slot.center.X - stagger, ledgeY - side * 0.06, slot.center.Z + side * ledgeOffsetZ),
			ledgeColor, Enum.Material.Basalt, false)
		zLedge.CanTouch = false
		zLedge.CanQuery = false
		zLedge.CastShadow = false
	end

	for index = 1, 28 do
		local angle = (index - 1) * (math.pi * 2 / 28)
		local radius = math.min(halfX, halfZ) - 2
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		local isPier = (index % 7 == 0)
		decorPart(region, "Border" .. tostring(index),
			Vector3.new(3, if isPier then 2.0 else 1.2, 3),
			CFrame.new(slot.center.X + x, topY + (if isPier then 1.0 else 0.6), slot.center.Z + z),
			if isPier then GameConfig.Visual.stoneDark else GameConfig.Visual.stone,
			if isPier then Enum.Material.Slate else Enum.Material.Cobblestone, true)
	end

	buildPath(region, slot)

	-- Spawn +2 real farmable Soil Planter Plots on this Sky Island!
	slotPlots[slot.id] = {}
	for pIdx = 1, (slot.plotCount or 2) do
		local xOff = if pIdx == 1 then -6.5 else 6.5
		local plotPos = Vector3.new(slot.center.X + xOff, topY + 1.25, slot.center.Z)
		local p = buildSkyPlot("Plot_" .. slot.id .. "_" .. tostring(pIdx), plotPos, slot.id, tier)
		table.insert(slotPlots[slot.id], p)
	end

	-- Trees pushed outside the farm plot footprint
	for index, treeOff in ipairs({
		Vector3.new(-halfX + 6, 0, -halfZ + 7),
		Vector3.new(halfX - 6, 0, -halfZ + 7),
		Vector3.new(-halfX + 6, 0, halfZ - 7),
		Vector3.new(halfX - 6, 0, halfZ - 7),
	}) do
		local tx, tz = treeOff.X, treeOff.Z
		decorPart(region, "TreeTrunk" .. tostring(index), Vector3.new(1.4, 6.2, 1.4),
			CFrame.new(slot.center.X + tx, topY + 3.1, slot.center.Z + tz),
			GameConfig.Visual.bark, Enum.Material.Wood, true)
		for idx, off in ipairs({ Vector3.new(0, 4.2, 0), Vector3.new(2, 3.6, 0), Vector3.new(-2, 3.6, 0) }) do
			decorPart(region, "Canopy" .. tostring(index), Vector3.new(3.2, 3.0, 3.2),
				CFrame.new(slot.center.X + tx + off.X, topY + 5 + off.Y, slot.center.Z + tz),
				if idx % 2 == 0 then GameConfig.Visual.leafDark else GameConfig.Visual.leaf,
				Enum.Material.Grass, false, Enum.PartType.Ball)
		end
	end

	-- Framed region plaque
	decorPart(region, "SignPost", Vector3.new(0.45, 3.6, 0.45),
		CFrame.new(slot.center.X, topY + 1.8, slot.center.Z + halfZ - 2),
		GameConfig.Visual.woodDark, Enum.Material.Wood, true)
	local signTop = decorPart(region, "SignTop", Vector3.new(7.4, 1.8, 0.45),
		CFrame.new(slot.center.X, topY + 4.1, slot.center.Z + halfZ - 2),
		Color3.fromRGB(20, 34, 26), Enum.Material.Slate, false)
	slotSignLabels[slot.id] = {}
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local sGui = Instance.new("SurfaceGui")
		sGui.Face = face
		sGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sGui.PixelsPerStud = 48
		sGui.Parent = signTop
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(20, 34, 26)
		bg.BorderSizePixel = 0
		bg.Parent = sGui
		local stroke = Instance.new("UIStroke", bg)
		stroke.Color = GameConfig.Visual.gold
		stroke.Thickness = 3
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local sText = Instance.new("TextLabel")
		sText.Size = UDim2.fromScale(1, 1)
		sText.BackgroundTransparency = 1
		sText.Text = slot.label
		sText.TextColor3 = GameConfig.Visual.cream
		sText.Font = Enum.Font.GothamBold
		sText.TextScaled = true
		sText.Parent = bg
		table.insert(slotSignLabels[slot.id], sText)
	end

	region.Parent = Workspace
	builtSlots[slot.id] = region
	applyTierVisuals(region, slot, tier)
end

local function buildAllOwned()
	for _, id in ipairs(DataManager.GetOwnedLand()) do
		local slot = GameConfig.GetLandSlot(id)
		if slot then
			buildRegion(slot)
		end
	end
end

local function onBuyLand(player: Player, slotId: string)
	if type(slotId) ~= "string" then return end
	local slot = GameConfig.GetLandSlot(slotId)
	if not slot then
		notify(player, "That land is not available.", "Warning")
		return
	end
	for _, owned in ipairs(DataManager.GetOwnedLand()) do
		if owned == slotId then
			notify(player, slot.label .. " is already unlocked!", "Info")
			return
		end
	end
	local data = DataManager.GetData(player)
	if not data then return end
	if data.coins < slot.price then
		notify(player, "Need " .. tostring(slot.price) .. " coins for " .. slot.label .. ".", "Warning")
		return
	end
	data.coins -= slot.price
	DataManager.OwnLand(slotId)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	buildRegion(slot)
	pushLandState()
	notify(nil, slot.label .. " (+2 Sky Farm Plots) added to the sky!", "Success")
end

local function onUpgradeLand(player: Player, slotId: string)
	if type(slotId) ~= "string" then return end
	local slot = GameConfig.GetLandSlot(slotId)
	if not slot then return end
	local isOwned = false
	for _, id in ipairs(DataManager.GetOwnedLand()) do
		if id == slotId then isOwned = true break end
	end
	if not isOwned then
		notify(player, "Unlock " .. slot.label .. " first!", "Warning")
		return
	end
	local curTier = DataManager.GetLandTier(slotId)
	if curTier >= GameConfig.LandMaxTier then
		notify(player, slot.label .. " is already MAX Lv." .. tostring(GameConfig.LandMaxTier) .. "!", "Info")
		return
	end
	local upgradeCost = math.floor(slot.price * 0.65 * (1.45 ^ (curTier - 1)))
	local data = DataManager.GetData(player)
	if not data then return end
	if data.coins < upgradeCost then
		notify(player, "Need " .. tostring(upgradeCost) .. " coins to upgrade " .. slot.label .. ".", "Warning")
		return
	end
	data.coins -= upgradeCost
	local nextTier = DataManager.UpgradeLandTier(slotId)
	DataManager.NotifyChanged(player)
	DataManager.SavePlayer(player)
	if nextTier and builtSlots[slotId] then
		applyTierVisuals(builtSlots[slotId], slot, nextTier)
	end
	pushLandState()
	notify(nil, slot.label .. " upgraded to Sky Tier " .. tostring(nextTier or curTier + 1) .. "!", "Success")
end

function LandManager.Init()
	if initialized then return end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()
	DataManager.LoadWorldLand()

	buildAllOwned()
	pushLandState()

	Players.PlayerAdded:Connect(function(player: Player)
		task.defer(function()
			if player.Parent == Players then
				pushLandState(player)
			end
		end)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		pushLandState(player)
	end

	local buyEvent = RemoteManager.GetEvent("BuyLand")
	if buyEvent then buyEvent.OnServerEvent:Connect(onBuyLand) end
	local upEvent = RemoteManager.GetEvent("UpgradeLand")
	if upEvent then upEvent.OnServerEvent:Connect(onUpgradeLand) end

	print("[CoOp] LandManager: expandable sky farms ready (" .. tostring(#DataManager.GetOwnedLand()) .. " regions)")
end

local ok, e = pcall(LandManager.Init)
if not ok then
	warn("[CoOp] LandManager.Init threw: " .. tostring(e))
end
return LandManager
