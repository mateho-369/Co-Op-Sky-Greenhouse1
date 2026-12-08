--!strict
-- StarterPlayer/StarterPlayerScripts/WeatherVisuals.client.luau
-- Client-side weather visual effects. Reacts to the server's WeatherUpdated
-- push and spawns a small, budgeted set of atmospheric Parts so weather
-- remains readable without a high rate of transient instances:
--   BubbleRain  -> sparse, thin rain streaks
--   Starfall    -> a few drifting points of light
--   RainbowRain -> rotating colors from the approved soft bridge palette
--   SunnyBoost  -> restrained sun glow and static rays above the island

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local ClientRemotes = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ClientRemotes"))
local ClientAudio = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ClientAudio"))

local WeatherVisuals = {}

local currentEffect: string? = nil
local effectTasks: { thread } = {}
local sunModel: Model?
local lightingTween: Tween?

local RAIN_COLOR = GameConfig.Palette.crystalCyan
local STAR_COLORS = {
	GameConfig.Palette.warmGlow,
	GameConfig.Palette.berry,
	GameConfig.Palette.cloudIvory,
}
local RAINBOW_COLORS = {
	GameConfig.Palette.bridge[1],
	GameConfig.Palette.bridge[3],
	GameConfig.Palette.bridge[5],
	GameConfig.Palette.bridge[7],
}
local GALAXY_COLORS = {
	GameConfig.Palette.crystalViolet,
	GameConfig.Palette.crystalCyan,
	Color3.fromRGB(72, 58, 128),
}

local function isLowVfxDevice(): boolean
	local camera = Workspace.CurrentCamera
	return UserInputService.TouchEnabled or (camera ~= nil and camera.ViewportSize.X < 700)
end

local function spawnEffectTask(callback: () -> ()): thread
	local thread = task.spawn(callback)
	table.insert(effectTasks, thread)
	return thread
end

-- ── Ambient butterflies (always active, wander the island) ────────────────────
local butterflies: { [string]: { model: Model, t: number, dir: number } } = {}

local BUTTERFLY_COLORS = {
	GameConfig.Palette.berry,
	GameConfig.Palette.warmGold,
	GameConfig.Palette.crystalCyan,
	GameConfig.Palette.crystalViolet,
}

local function buildButterfly(color: Color3): Model
	local model = Instance.new("Model")
	model.Name = "Butterfly"
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(0.15, 0.5, 0.15)
	body.Material = Enum.Material.SmoothPlastic
	body.Color = Color3.fromRGB(60, 40, 30)
	body.CanCollide = false
	body.CanTouch = false
	body.CanQuery = false
	body.Anchored = true
	body.Parent = model
	model.PrimaryPart = body
	-- Two wings
	for _, side in ipairs({ -1, 1 }) do
		local wing = Instance.new("Part")
		wing.Name = "Wing"
		wing:SetAttribute("Side", side)
		wing.Shape = Enum.PartType.Cylinder
		wing.Size = Vector3.new(0.05, 0.85, 0.85)
		wing.CFrame = CFrame.new(side * 0.44, 0, 0) * CFrame.Angles(0, 0, side * math.rad(24)) * CFrame.Angles(0, 0, math.rad(90))
		wing.Material = Enum.Material.SmoothPlastic
		wing.Color = color
		wing.CanCollide = false
		wing.CanTouch = false
		wing.CanQuery = false
		wing.Anchored = true
		wing.Parent = model
	end
	return model
end

local function flapWings(model: Model, phase: number)
	-- Wing flap: rotate flat wings cleanly up and down around local Z
	local flapAngle = math.sin(phase * 8) * 0.55
	local pivot = model:GetPivot()
	for _, part in ipairs(model:GetChildren()) do
		if part.Name == "Wing" and part:IsA("Part") then
			local sideAttr = part:GetAttribute("Side")
			local side = if type(sideAttr) == "number" then sideAttr else 1
			part.CFrame = pivot * CFrame.new(side * 0.44, 0, 0)
				* CFrame.Angles(0, 0, side * (math.rad(24) + flapAngle))
				* CFrame.Angles(0, 0, math.rad(90))
		end
	end
end

local function spawnButterfly(id: string)
	local color = BUTTERFLY_COLORS[math.random(1, #BUTTERFLY_COLORS)]
	local model = buildButterfly(color)
	local x = math.random(-45, 45)
	local z = math.random(-45, 45)
	local y = GameConfig.World.islandTopY + math.random(2, 8)
	model:PivotTo(CFrame.new(x, y, z))
	model.Parent = Workspace
	local state = {
		model = model,
		t = math.random() * 10,
		dir = math.random() * math.pi * 2,
	}
	task.spawn(function()
		local radius = 20 + math.random(0, 15)
		local centerX = math.random(-30, 30)
		local centerZ = math.random(-30, 30)
		while model.Parent do
			state.t += 0.04
			state.dir += math.sin(state.t) * 0.06
			-- Circular wander with drift, clamped to the island
			local targetX = centerX + math.cos(state.dir) * radius
			local targetZ = centerZ + math.sin(state.dir * 0.7) * radius
			local bobY = y + math.sin(state.t * 3) * 1.5
			model:PivotTo(CFrame.new(
				math.clamp(targetX, -52, 52),
				bobY,
				math.clamp(targetZ, -52, 52)
			) * CFrame.Angles(0, state.dir + math.pi / 2, 0))
			flapWings(model, state.t)
			task.wait(if isLowVfxDevice() then 0.12 else 0.08)
		end
	end)
	butterflies[id] = state
end

local function startAmbientButterflies()
	local count = if isLowVfxDevice() then 2 else 4
	for index = 1, count do
		spawnButterfly("Butterfly" .. tostring(index))
	end
end

-- Build a thin falling droplet part
local function spawnDroplet(x: number, y: number, z: number, color: Color3)
	local droplet = Instance.new("Part")
	droplet.Name = "RainDrop"
	droplet.Shape = Enum.PartType.Cylinder
	droplet.Size = Vector3.new(1.6, 0.16, 0.16)
	droplet.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
	droplet.Material = Enum.Material.Glass
	droplet.Color = color
	droplet.Transparency = 0.18
	droplet.CanCollide = false
	droplet.CanTouch = false
	droplet.CanQuery = false
	droplet.Anchored = true
	droplet.Parent = Workspace
	local targetY = GameConfig.World.islandTopY - 2
	TweenService:Create(
		droplet,
		TweenInfo.new(0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.In),
		{ Transparency = 1, Position = Vector3.new(x, targetY, z) }
	):Play()
	Debris:AddItem(droplet, 0.9)
end

-- Low-rate streaks keep rain readable without creating a constant stream of Parts.
local function startRain(color: Color3)
	return spawnEffectTask(function()
		while true do
			local x = math.random(-60, 60)
			local z = math.random(-60, 60)
			spawnDroplet(x, GameConfig.World.islandTopY + 40, z, color)
			task.wait(if isLowVfxDevice() then 0.24 else 0.14)
		end
	end)
end

-- Starfall: glowing stars drifting down with sparkle bursts
local function spawnStar(x: number, z: number, color: Color3?)
	local star = Instance.new("Part")
	star.Name = "Star"
	star.Shape = Enum.PartType.Ball
	star.Size = Vector3.new(0.72, 0.72, 0.72)
	star.Position = Vector3.new(x, GameConfig.World.islandTopY + 45, z)
	star.Material = Enum.Material.Neon
	star.Color = color or STAR_COLORS[math.random(1, #STAR_COLORS)]
	star.CanCollide = false
	star.CanTouch = false
	star.CanQuery = false
	star.Anchored = true
	star.Parent = Workspace
	local targetY = GameConfig.World.islandTopY + 1
	TweenService:Create(
		star,
		TweenInfo.new(2.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = Vector3.new(x, targetY, z), Transparency = 1, Size = Vector3.new(0.3, 0.3, 0.3) }
	):Play()
	Debris:AddItem(star, 2.6)
end

local function startStarfall(color: Color3?)
	return spawnEffectTask(function()
		while true do
			local count = if isLowVfxDevice() then 1 else 2
			for _ = 1, count do
				spawnStar(math.random(-55, 55), math.random(-55, 55), color)
			end
			task.wait(if isLowVfxDevice() then 0.5 else 0.65)
		end
	end)
end

-- Sunny boost: a small warm orb with a few static, low-contrast rays.
local function startSun(): Model
	local topY = GameConfig.World.islandTopY
	local sun = Instance.new("Model")
	sun.Name = "WeatherSun"
	local glow = Instance.new("Part")
	glow.Name = "SunGlow"
	glow.Shape = Enum.PartType.Ball
	glow.Size = Vector3.new(9, 9, 9)
	glow.Position = Vector3.new(0, topY + 45, 0)
	glow.Material = Enum.Material.Neon
	glow.Color = GameConfig.Palette.warmGlow
	glow.Transparency = 0.34
	glow.CanCollide = false
	glow.CanTouch = false
	glow.CanQuery = false
	glow.Anchored = true
	glow.Parent = sun

	local rayFolder = Instance.new("Folder")
	rayFolder.Name = "SunRays"
	rayFolder.Parent = sun
	for index = 1, 8 do
		local ray = Instance.new("WedgePart")
		ray.Name = "Ray" .. tostring(index)
		ray.Size = Vector3.new(0.3, 0.15, 18)
		ray.CFrame = CFrame.new(0, topY + 45, 0)
			* CFrame.Angles(0, math.rad(index * 45), 0)
		ray.Material = Enum.Material.Neon
		ray.Color = GameConfig.Palette.warmGlow
		ray.Transparency = 0.68
		ray.CanCollide = false
		ray.CanTouch = false
		ray.CanQuery = false
		ray.Anchored = true
		ray.Parent = rayFolder
	end
	sun.Parent = Workspace
	return sun
end

local function clearEffect()
	for _, thread in ipairs(effectTasks) do
		task.cancel(thread)
	end
	table.clear(effectTasks)
	if sunModel then
		sunModel:Destroy()
		sunModel = nil
	end
end

local function applyLightingAtmosphere(weatherType: string)
	local lookupKey = weatherType
	if lookupKey == "None" or lookupKey == "" then
		lookupKey = "DefaultSky"
	elseif lookupKey == "DoubleRain" then
		lookupKey = "BubbleRain"
	elseif lookupKey == "SuperSun" then
		lookupKey = "SunnyBoost"
	end
	local machine = GameConfig.GetWeatherMachine(lookupKey) or GameConfig.GetWeatherMachine("DefaultSky")
	if not machine then
		return
	end
	if lightingTween then
		lightingTween:Cancel()
	end
	lightingTween = TweenService:Create(
		Lighting,
		TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			ClockTime = machine.clockTime,
			Brightness = machine.brightness,
			Ambient = machine.ambient,
			OutdoorAmbient = machine.outdoor,
			FogColor = machine.fogColor,
			FogEnd = machine.fogEnd,
		}
	)
	lightingTween:Play()
end

local function applyEffect(weatherType: string)
	clearEffect()
	currentEffect = weatherType
	applyLightingAtmosphere(weatherType)

	if weatherType == "BubbleRain" then
		startRain(RAIN_COLOR)
	elseif weatherType == "DoubleRain" then
		-- Heavy double rain: two rain layers for a denser effect.
		startRain(RAIN_COLOR)
		spawnEffectTask(function()
			while currentEffect == "DoubleRain" do
				local x = math.random(-60, 60)
				local z = math.random(-60, 60)
				spawnDroplet(x, GameConfig.World.islandTopY + 40, z, RAIN_COLOR)
				task.wait(if isLowVfxDevice() then 0.5 else 0.32)
			end
		end)
	elseif weatherType == "RainbowRain" then
		startRain(RAINBOW_COLORS[1])
		spawnEffectTask(function()
			local colorIndex = 1
			while currentEffect == "RainbowRain" do
				local x = math.random(-60, 60)
				local z = math.random(-60, 60)
				spawnDroplet(x, GameConfig.World.islandTopY + 40, z, RAINBOW_COLORS[colorIndex])
				colorIndex = colorIndex % #RAINBOW_COLORS + 1
				task.wait(if isLowVfxDevice() then 0.4 else 0.24)
			end
		end)
	elseif weatherType == "GalaxyRain" then
		startRain(GALAXY_COLORS[1])
		spawnEffectTask(function()
			local colorIndex = 1
			while currentEffect == "GalaxyRain" do
				local x = math.random(-60, 60)
				local z = math.random(-60, 60)
				spawnDroplet(x, GameConfig.World.islandTopY + 40, z, GALAXY_COLORS[colorIndex])
				colorIndex = colorIndex % #GALAXY_COLORS + 1
				task.wait(if isLowVfxDevice() then 0.48 else 0.3)
			end
		end)
	elseif weatherType == "Starfall" then
		startStarfall()
	elseif weatherType == "GoldenStarfall" then
		startStarfall(GameConfig.Palette.warmGlow)
	elseif weatherType == "SunnyBoost" then
		sunModel = startSun()
	elseif weatherType == "SuperSun" then
		sunModel = startSun()
	elseif weatherType == "CosmicStorm" then
		sunModel = startSun()
		startStarfall(GameConfig.Palette.crystalViolet)
		startRain(GameConfig.Palette.crystalViolet)
	end
end

local function onWeatherUpdated(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local weatherType = payload.type
	if type(weatherType) ~= "string" then
		return
	end
	if weatherType == currentEffect then
		return
	end
	if weatherType ~= "None" then
		-- Silent until the owner supplies an approved weather sound ID.
		ClientAudio.Play("weather", 0.22)
	end
	if weatherType == "None" then
		clearEffect()
		currentEffect = "None"
		applyLightingAtmosphere("DefaultSky")
	else
		applyEffect(weatherType)
	end
end

function WeatherVisuals.Init()
	local remote = ClientRemotes.Get("WeatherUpdated")
	if remote and remote:IsA("RemoteEvent") then
		(remote :: RemoteEvent).OnClientEvent:Connect(onWeatherUpdated)
		local initialWeather = remote:GetAttribute("WeatherType")
		if type(initialWeather) == "string" and initialWeather ~= "" then
			onWeatherUpdated({ type = initialWeather })
		end
	end
	-- Always-on ambient butterflies for a lively, lived-in world
	startAmbientButterflies()
	-- Ambient world music (silent no-op until real audio IDs are configured)
	ClientAudio.PlayMusic("world", true)
end

WeatherVisuals.Init()
