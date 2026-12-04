--[[
	Ambience
	Tints the sky and lighting to the current stage's colour (or the lobby's),
	plays the equipped song, and pulses the brightness on the beat.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Stages = require(Shared.Stages)
local Cosmetics = require(Shared.Cosmetics)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)

local player = Players.LocalPlayer
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

local Ambience = {}

function Ambience.Start()
	local colorFx = Lighting:WaitForChild("CubeJumpColor", 10)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local bpm = 120

	local function apply()
		local def
		if player:GetAttribute("InLobby") then
			def = Stages.Lobby
		else
			def = Stages.Get(player:GetAttribute("Stage") or 1)
		end
		if not def then
			return
		end
		bpm = def.bpm or 120
		local fade = TweenInfo.new(1.2)
		if colorFx then
			TweenService:Create(colorFx, fade, { TintColor = WHITE:Lerp(def.color, 0.12) }):Play()
		end
		if atmosphere then
			TweenService:Create(atmosphere, fade, {
				Color = def.color:Lerp(BLACK, 0.5),
				Decay = def.color:Lerp(BLACK, 0.8),
			}):Play()
		end
		TweenService:Create(Lighting, fade, {
			Ambient = def.color:Lerp(BLACK, 0.55),
			OutdoorAmbient = def.color:Lerp(BLACK, 0.6),
		}):Play()
	end

	local function applyMusic()
		local data = State.data
		local song = Cosmetics.Equipped(data and data.equipped, "music")
		Sounds.SetMusic(song and song.soundId or "")
	end

	player:GetAttributeChangedSignal("Stage"):Connect(apply)
	player:GetAttributeChangedSignal("InLobby"):Connect(apply)
	State.Changed:Connect(applyMusic)
	apply()
	applyMusic()

	local sinceBeat = 0
	RunService.Heartbeat:Connect(function(dt)
		sinceBeat += dt
		local beat = 60 / bpm
		if sinceBeat >= beat then
			sinceBeat %= beat
			if colorFx then
				colorFx.Brightness = 0.07
				TweenService:Create(
					colorFx,
					TweenInfo.new(beat * 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Brightness = 0 }
				):Play()
			end
		end
	end)
end

return Ambience
