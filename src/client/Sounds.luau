--[[
	Sounds
	Plays the sound effects named in Config.Sounds, plus the background music.
	Sounds play straight into the player's ears (not from a spot in the world)
	so the keyboard clicks stay crisp. Effects and music can be muted
	separately from the settings buttons.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local Sounds = {
	effectsOn = true,
	musicOn = true,
}

local templates = {}
local music = nil
local currentMusicId = ""

local function template(name)
	local id = Config.Sounds[name]
	if not id or id == "" then
		return nil
	end
	local sound = templates[name]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = id
		sound.Volume = Config.SoundVolume[name] or 0.5
		sound.Parent = SoundService
		templates[name] = sound
	end
	return sound
end

-- Plays a sound with a random pitch between pitchMin and pitchMax, so
-- repeated clicks don't sound robotic.
function Sounds.Play(name, pitchMin, pitchMax)
	if not Sounds.effectsOn then
		return
	end
	local base = template(name)
	if not base then
		return
	end
	local sound = base:Clone()
	local low = pitchMin or 1
	local high = pitchMax or low
	sound.PlaybackSpeed = low + math.random() * (high - low)
	sound.Parent = SoundService
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	task.delay(6, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

-- Starts a looping song (a Roblox audio id). Does nothing if it's already playing.
function Sounds.SetMusic(soundId)
	soundId = soundId or ""
	if soundId == currentMusicId then
		return
	end
	currentMusicId = soundId
	if music then
		music:Destroy()
		music = nil
	end
	if soundId == "" then
		return
	end
	music = Instance.new("Sound")
	music.Name = "Music"
	music.SoundId = soundId
	music.Looped = true
	music.Volume = if Sounds.musicOn then Config.MusicVolume else 0
	music.Parent = SoundService
	music:Play()
end

function Sounds.SetEffects(on)
	Sounds.effectsOn = on
end

function Sounds.SetMusicOn(on)
	Sounds.musicOn = on
	if music then
		music.Volume = if on then Config.MusicVolume else 0
	end
end

return Sounds
