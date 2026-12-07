--!strict
-- ServerScriptService/WeatherManager.luau
-- Server-wide weather system supporting both automatic random cycles AND
-- persistent Growtopia-style Weather Machines (saved to DataStore so the world's
-- sky and atmosphere remain even across server restarts).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("GameConfig"))
local RemoteManager = require(script.Parent:WaitForChild("RemoteManager"))
local DataManager = require(script.Parent:WaitForChild("DataManager"))

local WeatherManager = {}

local currentType = "None"
local permanentWeather = "DefaultSky"
local growthBoost = 1
local expiresAt = 0
local nextEventAt = 0
local temporaryWeatherActive = false
local initialized = false

local function applyPermanentState()
	if permanentWeather == "DefaultSky" or permanentWeather == "" then
		currentType = "None"
		growthBoost = 1
		expiresAt = 0
	else
		local machine = GameConfig.GetWeatherMachine(permanentWeather)
		if machine then
			currentType = machine.key
			growthBoost = machine.boost or 1
			expiresAt = 0
		else
			permanentWeather = "DefaultSky"
			currentType = "None"
			growthBoost = 1
			expiresAt = 0
		end
	end
end

local function buildPayload()
	return {
		type = currentType,
		permanentWeather = permanentWeather,
		boost = growthBoost,
		expiresAt = expiresAt,
		nextEventIn = math.max(0, nextEventAt - Workspace:GetServerTimeNow()),
	}
end

local function broadcast()
	local event = RemoteManager.GetEvent("WeatherUpdated")
	if event then
		event:SetAttribute("WeatherType", currentType)
		event:SetAttribute("PermanentWeather", permanentWeather)
		event:SetAttribute("GrowthBoost", growthBoost)
		event:SetAttribute("ExpiresAt", expiresAt)
		event:FireAllClients(buildPayload())
	end
end

local function broadcastTo(player: Player)
	local event = RemoteManager.GetEvent("WeatherUpdated")
	if event then
		event:FireClient(player, buildPayload())
	end
end

local function setTemporaryWeather(newType: string, duration: number, newBoost: number)
	currentType = newType
	growthBoost = newBoost
	expiresAt = Workspace:GetServerTimeNow() + duration
	temporaryWeatherActive = true
	broadcast()
end

local function triggerRandomEvent()
	local choice = math.random(1, 3)
	if choice == 1 then
		setTemporaryWeather("SunnyBoost", GameConfig.Weather.durations.sunny, 2)
	elseif choice == 2 then
		setTemporaryWeather("BubbleRain", GameConfig.Weather.durations.bubbleRain, 1)
	else
		setTemporaryWeather("Starfall", GameConfig.Weather.durations.starfall, 1)
	end
end

function WeatherManager.Init()
	if initialized then
		return
	end
	initialized = true
	RemoteManager.Init()
	DataManager.Init()

	permanentWeather = DataManager.LoadWorldWeather()
	applyPermanentState()
	nextEventAt = Workspace:GetServerTimeNow() + GameConfig.Weather.intervalSeconds
	broadcast()

	Players.PlayerAdded:Connect(function(player: Player)
		task.defer(function()
			if player.Parent == Players then
				broadcastTo(player)
			end
		end)
	end)

	RunService.Heartbeat:Connect(function(_: number)
		local now = Workspace:GetServerTimeNow()
		if temporaryWeatherActive and now >= expiresAt then
			temporaryWeatherActive = false
			applyPermanentState()
			broadcast()
		end
		if now >= nextEventAt then
			nextEventAt = now + GameConfig.Weather.intervalSeconds
			-- Only fire random cycles if no custom permanent Weather Machine is installed
			if permanentWeather == "DefaultSky" and not temporaryWeatherActive then
				triggerRandomEvent()
			end
		end
	end)
end

function WeatherManager.GetCurrentType(): string
	return currentType
end

function WeatherManager.GetPermanentWeather(): string
	return permanentWeather
end

function WeatherManager.GetGrowthBoost(): number
	return growthBoost
end

function WeatherManager.IsStarfall(): boolean
	return currentType == "Starfall"
		or currentType == "GoldenStarfall"
		or currentType == "CosmicStorm"
end

function WeatherManager.IsBubbleRain(): boolean
	return currentType == "BubbleRain"
		or currentType == "RainbowRain"
		or currentType == "DoubleRain"
		or currentType == "GalaxyRain"
		or currentType == "CosmicStorm"
end

function WeatherManager.TriggerRainbowRain()
	setTemporaryWeather("RainbowRain", GameConfig.Weather.durations.rainbowRain, 3)
	nextEventAt = Workspace:GetServerTimeNow() + GameConfig.Weather.intervalSeconds
end

function WeatherManager.TriggerStarfall()
	setTemporaryWeather("Starfall", GameConfig.Weather.durations.starfall, 1)
	nextEventAt = Workspace:GetServerTimeNow() + GameConfig.Weather.intervalSeconds
end

-- Activate a timed weather ticket a player purchased from the Weather Shop.
function WeatherManager.ActivatePlayerWeather(key: string, duration: number, boost: number): boolean
	local item = GameConfig.GetWeatherItem(key)
	if not item then
		return false
	end
	setTemporaryWeather(key, duration, boost)
	nextEventAt = Workspace:GetServerTimeNow() + duration + GameConfig.Weather.intervalSeconds
	return true
end

-- Install a permanent Growtopia-style Weather Machine in the world.
function WeatherManager.SetPermanentWeather(key: string): boolean
	local machine = GameConfig.GetWeatherMachine(key)
	if not machine then
		return false
	end
	DataManager.SetWorldWeather(key)
	permanentWeather = key
	temporaryWeatherActive = false
	applyPermanentState()
	nextEventAt = Workspace:GetServerTimeNow() + GameConfig.Weather.intervalSeconds
	broadcast()
	return true
end

return WeatherManager
