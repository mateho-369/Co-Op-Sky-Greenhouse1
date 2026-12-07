--!strict
-- ServerScriptService/TeamSessionManager.luau
-- Shared team session: spawn, combo multiplier x1.5→x3.0.

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace  = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig     = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager  = require(script.Parent:WaitForChild("RemoteManager"))

local TeamSessionManager = {}

local onlinePlayers: { [Player]: true } = {}
local comboHits          = 0
local lastBumpServerTime = 0
local currentMultiplier  = 1.0
local initialized        = false

local cfg        = GameConfig.Combo
local spawnPart: Part?

local function tierForHits(hits: number): number
	if hits <= 0 then return 1.0 end
	return cfg.tiers[math.min(math.floor(hits), #cfg.tiers)]
end

local function effectiveHits(now: number): number
	local idleSeconds = now - lastBumpServerTime
	if comboHits <= 0 or idleSeconds <= cfg.windowSeconds then
		return comboHits
	end
	local tiersLost = math.floor((idleSeconds - cfg.windowSeconds) / cfg.decayIntervalSeconds)
	return math.max(0, comboHits - tiersLost)
end

local function broadcast()
	local now = Workspace:GetServerTimeNow()
	local ev = RemoteManager.GetEvent("ComboUpdated")
	if ev then
		ev:FireAllClients({
			multiplier = currentMultiplier,
			hits       = effectiveHits(now),
			expiresIn  = math.max(0, cfg.windowSeconds - (now - lastBumpServerTime)),
		})
	end
end

local function ensureSpawn()
	-- Always destroy stale spawn from .rbxlx and recreate at the lobby
	-- (Growtopia-style: players gather in the shared World Lobby first).
	local existing = Workspace:FindFirstChild("TeamSpawn")
	if existing then existing:Destroy() end
	local spawnPos = GameConfig.World.lobbySpawn
	local padY = spawnPos.Y - 0.85

	local p = Instance.new("Part")
	p.Name       = "TeamSpawn"
	p.Shape      = Enum.PartType.Cylinder
	p.Size       = Vector3.new(0.45, 11, 11)
	p.CFrame     = CFrame.new(spawnPos.X, padY, spawnPos.Z) * CFrame.Angles(0, 0, math.rad(90))
	p.Anchored   = true
	p.CanCollide = true
	p.Color      = GameConfig.Visual.stoneDark
	p.Material   = Enum.Material.Slate
	p.Parent     = Workspace

	local brassRing = Instance.new("Part")
	brassRing.Name       = "SpawnBrassRing"
	brassRing.Shape      = Enum.PartType.Cylinder
	brassRing.Size       = Vector3.new(0.18, 8.6, 8.6)
	brassRing.CFrame     = CFrame.new(spawnPos.X, padY + 0.18, spawnPos.Z) * CFrame.Angles(0, 0, math.rad(90))
	brassRing.Anchored   = true
	brassRing.CanCollide = false
	brassRing.Color      = GameConfig.Visual.gold
	brassRing.Material   = Enum.Material.Metal
	brassRing.Parent     = p

	local bb = Instance.new("BillboardGui")
	bb.Size                  = UDim2.fromOffset(230, 38)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4.8, 0)
	bb.AlwaysOnTop           = false
	bb.MaxDistance           = 55
	bb.Parent                = p

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(18, 28, 23)
	bg.BackgroundTransparency = 0.1
	bg.BorderSizePixel = 0
	bg.Parent = bb
	Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 10)
	local stroke = Instance.new("UIStroke", bg)
	stroke.Color = GameConfig.Visual.gold
	stroke.Thickness = 1.6
	stroke.Transparency = 0.25
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local lbl = Instance.new("TextLabel")
	lbl.Size                   = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text                   = "WORLD LOBBY  ·  GATHERING PLAZA"
	lbl.TextColor3             = GameConfig.Visual.cream
	lbl.Font                   = Enum.Font.GothamBold
	lbl.TextScaled             = true
	lbl.Parent                 = bg
	local pad = Instance.new("UIPadding", bg)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)

	spawnPart = p
end

-- Teleport a single character to the spawn pad safely
local function doTeleport(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and spawnPart then
		root.CFrame = CFrame.new(spawnPart.Position + Vector3.new(0, 4, 0))
	end
end

local function teleportPlayer(player: Player)
	if not spawnPart then return end
	player.CharacterAdded:Connect(function(character: Model)
		task.delay(0.2, function()
			if character.Parent then
				doTeleport(character)
			end
		end)
	end)
	task.spawn(function()
		local character = player.Character
		if character then
			task.wait(0.2)
			if character.Parent then
				doTeleport(character)
			end
		end
	end)
end

function TeamSessionManager.Init()
	if initialized then return end
	initialized = true
	RemoteManager.Init()
	ensureSpawn()

	-- Teleport everyone already in the server (covers Studio solo-play start)
	for _, player in ipairs(Players:GetPlayers()) do
		onlinePlayers[player] = true
		teleportPlayer(player)
	end

	Players.PlayerAdded:Connect(function(player: Player)
		onlinePlayers[player] = true
		teleportPlayer(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		onlinePlayers[player] = nil
	end)

	RunService.Heartbeat:Connect(function(_: number)
		if comboHits <= 0 then
			return
		end
		local now = Workspace:GetServerTimeNow()
		local mult = tierForHits(effectiveHits(now))
		if mult ~= currentMultiplier then
			currentMultiplier = mult
			broadcast()
		end
	end)
end

function TeamSessionManager.BumpCombo(_player: Player, _kind: string?)
	local now = Workspace:GetServerTimeNow()
	if now - lastBumpServerTime <= cfg.windowSeconds then
		comboHits = math.min(comboHits + 1, #cfg.tiers)
	else
		comboHits = 1
	end
	lastBumpServerTime  = now
	currentMultiplier   = tierForHits(comboHits)
	broadcast()
end

function TeamSessionManager.GetMultiplier(): number
	return currentMultiplier
end

function TeamSessionManager.GetOnlinePlayers(): { Player }
	local list: { Player } = {}
	for p in pairs(onlinePlayers) do table.insert(list, p) end
	return list
end

return TeamSessionManager
