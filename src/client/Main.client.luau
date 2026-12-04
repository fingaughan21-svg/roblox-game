--[[
	Main (client)
	Runs on each player's device. Starts the UI and effects, listens to the
	server, and handles instant resets when the player falls or hits spikes.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Client = script.Parent
local State = require(Client.State)
local Sounds = require(Client.Sounds)
local UI = require(Client.UI)
local KeyEffects = require(Client.KeyEffects)
local CubeVisuals = require(Client.CubeVisuals)
local Ambience = require(Client.Ambience)
local Modes = require(Client.Modes)
local Boss = require(Client.Boss)

local player = Players.LocalPlayer
local stageInfoFolder = ReplicatedStorage:WaitForChild("StageInfo")

-- Resetting -----------------------------------------------------------------
local attempt = 1
local resetting = false

local function reset()
	if resetting then
		return
	end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local position = player:GetAttribute("RespawnPos")
	if not hrp or not position then
		return
	end
	resetting = true
	hrp.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(CFrame.lookAt(position, position + Vector3.xAxis))
	attempt += 1
	UI.SetAttempt(attempt)
	UI.Flash()
	Sounds.Play("Reset", 1, 1)
	Modes.Reset()
	Boss.OnReset()
	Remotes.ReportReset:FireServer()
	task.delay(0.3, function()
		resetting = false
	end)
end

local function checkFall()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local name = if player:GetAttribute("InLobby") then "Lobby" else tostring(player:GetAttribute("Stage") or "")
	local info = stageInfoFolder:FindFirstChild(name)
	if hrp and info and hrp.Position.Y < info:GetAttribute("KillY") then
		reset()
	end
end

-- Start everything ------------------------------------------------------------
UI.Start()
KeyEffects.Start(reset, Modes.Portal)
CubeVisuals.Start()
Ambience.Start()
Modes.Start()
Boss.Start(function()
	UI.Toast("The evil cube caught you!", "error")
	reset()
end, UI.SetBossStatus)
RunService.Heartbeat:Connect(checkFall)

-- A new stage (or a restart) starts the attempt counter again
player:GetAttributeChangedSignal("RunStart"):Connect(function()
	attempt = 1
	UI.SetAttempt(attempt)
end)

-- Messages from the server -----------------------------------------------------
local firstSync = true
Remotes.DataSync.OnClientEvent:Connect(function(data)
	State.Set(data)
	if firstSync then
		firstSync = false
		local isNewPlayer = next(data.stageClears) == nil
		if isNewPlayer then
			UI.ShowHint("Walk into the PLAY portal to start!", 10)
			local connection
			connection = player:GetAttributeChangedSignal("InLobby"):Connect(function()
				if not player:GetAttribute("InLobby") then
					connection:Disconnect()
					UI.ShowHint("Hop across the keys and reach the ENTER key!", 8)
				end
			end)
		elseif data.daily.canClaim then
			UI.Toast("Your daily reward is ready! Tap Daily.", "coins")
		end
	end
end)

Remotes.Notify.OnClientEvent:Connect(function(message, kind)
	UI.Toast(message, kind)
end)

Remotes.CoinCollected.OnClientEvent:Connect(function(coinId, amount, stage)
	KeyEffects.CoinCollected(coinId, stage)
	UI.CoinPop(amount)
end)

Remotes.CoinsReset.OnClientEvent:Connect(function(stage)
	KeyEffects.ResetCoins(stage)
end)

Remotes.StageCompleted.OnClientEvent:Connect(function(result)
	UI.ShowStageComplete(result)
end)

Remotes.SpinResult.OnClientEvent:Connect(function(index, message)
	UI.PlaySpin(index, message)
end)

Remotes.ResetModes.OnClientEvent:Connect(function()
	Modes.Reset()
	Boss.OnReset()
end)
