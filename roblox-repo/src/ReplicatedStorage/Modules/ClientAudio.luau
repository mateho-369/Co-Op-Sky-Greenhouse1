--!strict
-- ReplicatedStorage/Modules/ClientAudio.luau
-- Tiny SFX + ambient music helper. SoundIds default to the invalid
-- placeholder "rbxassetid://0"; until real audio assets are configured,
-- Play() is a silent no-op so the game never errors.
--
-- To enable sound, replace the SOUND_IDS / MUSIC_IDS placeholders with real
-- Roblox audio asset IDs (upload audio in the Creator Dashboard, then paste
-- the rbxassetid://... URL here).

local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local okIds, AssetIds = pcall(function()
	return require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("AssetIds"))
end)

local ClientAudio = {}

-- Built-in Roblox SFX + slots for your Creator Store SoundIds:
local SOUND_IDS: { [string]: string } = {
	plant = "rbxassetid://0",
	water = "rbxasset://sounds/impact_water.mp3",
	harvest = "rbxassetid://0",
	coin = "rbxassetid://0",
	combo = "rbxassetid://0",
	purchase = "rbxassetid://0",
	cashout = "rbxassetid://0",
	error = "rbxassetid://0",
	weather = "rbxassetid://0", -- optional owner-selected, licensed weather cue
}

-- Ambient background music. Leave "rbxassetid://0" to stay silent.
local MUSIC_IDS: { [string]: string } = {
	menu = "rbxassetid://0",
	world = "rbxassetid://0",
}

local sounds: { [string]: Sound } = {}
local music: { [string]: Sound } = {}
local muted = false
local currentMusic: string? = nil

local function isValidSoundId(id: string): boolean
	return id ~= "" and id ~= "rbxassetid://0"
end

local function normalizeSoundId(raw: any): string
	if type(raw) == "number" and raw > 0 then
		return "rbxassetid://" .. tostring(math.floor(raw))
	end
	if type(raw) == "string" and isValidSoundId(raw) then
		if string.match(raw, "^%d+$") then
			return "rbxassetid://" .. raw
		end
		return raw
	end
	return ""
end

local function resolveSoundId(name: string): string
	if okIds and type(AssetIds) == "table" and type(AssetIds.Audio) == "table" then
		local override = normalizeSoundId(AssetIds.Audio[name])
		if override ~= "" then
			return override
		end
	end
	return SOUND_IDS[name] or ""
end

local function resolveMusicId(name: string): string
	if okIds and type(AssetIds) == "table" and type(AssetIds.Audio) == "table" then
		local override = normalizeSoundId(AssetIds.Audio["music_" .. name])
		if override ~= "" then
			return override
		end
	end
	return MUSIC_IDS[name] or ""
end

local function getSound(name: string): Sound
	local sound = sounds[name]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "Sfx_" .. name
		sound.Parent = SoundService
		sounds[name] = sound
	end
	return sound
end

local comboTimers: { [string]: { count: number, lastTime: number } } = {}

function ClientAudio.Play(name: string, volume: number?, playbackSpeed: number?)
	if muted then
		return
	end
	local id = resolveSoundId(name)
	if not isValidSoundId(id) then
		return
	end
	local sound = getSound(name)
	sound.SoundId = id
	sound.Volume = if volume ~= nil then volume else 0.7
	sound.PlaybackSpeed = if playbackSpeed ~= nil then playbackSpeed else 1
	sound:Play()
end

function ClientAudio.PlayCombo(name: string, volume: number?, basePitch: number?, maxSteps: number?)
	local now = os.clock()
	local entry = comboTimers[name]
	if entry and (now - entry.lastTime) <= 2.4 then
		entry.count = math.min(maxSteps or 8, entry.count + 1)
		entry.lastTime = now
	else
		entry = { count = 0, lastTime = now }
		comboTimers[name] = entry
	end
	local pitch = (basePitch or 1) + entry.count * 0.06
	ClientAudio.Play(name, volume, pitch)
end

-- Play ambient background music. Stops any currently playing music.
function ClientAudio.PlayMusic(name: string, loop: boolean?)
	local id = resolveMusicId(name)
	if not isValidSoundId(id) then
		return
	end
	if currentMusic == name then
		return
	end
	if currentMusic then
		local old = music[currentMusic]
		if old then
			old:Stop()
		end
	end
	local track = music[name]
	if not track then
		track = Instance.new("Sound")
		track.Name = "Music_" .. name
		track.Parent = SoundService
		music[name] = track
	end
	track.SoundId = id
	track.Looped = loop ~= false
	track.Volume = 0.5
	track:Play()
	currentMusic = name
end

function ClientAudio.StopMusic()
	if currentMusic then
		local track = music[currentMusic]
		if track then
			track:Stop()
		end
		currentMusic = nil
	end
end

function ClientAudio.SetMuted(flag: boolean)
	muted = flag
	if flag then
		ClientAudio.StopMusic()
	end
end

function ClientAudio.IsMuted(): boolean
	return muted
end

return ClientAudio
