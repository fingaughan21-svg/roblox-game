--[[
	StageService
	The rules of the obby, run on the server so they can't be faked:
	  * the lobby, and going from it into your stage
	  * where each player respawns (lobby, ESC key or latest SHIFT)
	  * checkpoints, finishing a stage, unlocking the next one
	  * coins along the path, best times, crumbling keys
	  * mini / big portals (size changes must happen on the server)
	  * the Gravity Coil tool for pass owners
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Stages = require(Shared.Stages)

local Server = script.Parent
local PlayerData = require(Server.PlayerData)
local Economy = require(Server.Economy)
local Analytics = require(Server.Analytics)
local CubeCharacter = require(Server.CubeCharacter)
local Leaderboards = require(Server.Leaderboards)

local StageService = {}

local stageInfo = {} -- from StageBuilder.BuildAll()
local lobby = nil -- from LobbyBuilder.Build()
local sessions = {} -- [Player] = per-visit state that isn't saved

local function playerFromHit(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return player
end

local function respawnCFrame(player, data)
	local session = sessions[player]
	if not session or session.inLobby then
		return lobby.spawn
	end
	local info = stageInfo[data.currentStage] or stageInfo[1]
	if data.checkpoint > 0 and info.checkpoints[data.checkpoint] then
		return info.checkpoints[data.checkpoint]
	end
	return info.spawn
end

-- Attributes the player's own scripts read (HUD, fall detection, lighting).
local function updateAttributes(player, data)
	local session = sessions[player]
	player:SetAttribute("InLobby", session ~= nil and session.inLobby)
	player:SetAttribute("Stage", data.currentStage)
	player:SetAttribute("RespawnPos", respawnCFrame(player, data).Position)
end

-- Back to normal size, speed and gravity.
local function resetModes(player)
	local session = sessions[player]
	if session and session.mini then
		session.mini = false
		CubeCharacter.SetScale(player, 1)
	end
	Remotes.ResetModes:FireClient(player)
end

local function moveCharacter(player, cframe)
	resetModes(player)
	pcall(function()
		player:RequestStreamAroundAsync(cframe.Position, 3)
	end)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	hrp.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(cframe)
end

local function startRun(player, fromStart)
	local session = sessions[player]
	if not session then
		return
	end
	session.runStart = Workspace:GetServerTimeNow()
	session.runValid = fromStart -- only full runs without the coil count for best times
	player:SetAttribute("RunStart", session.runStart)
	player:SetAttribute("RunValid", fromStart)
end

local function invalidateRun(player)
	local session = sessions[player]
	if session and session.runValid then
		session.runValid = false
		player:SetAttribute("RunValid", false)
	end
end

local function resetCoins(player, stage)
	local session = sessions[player]
	if session then
		session.coins[stage] = {}
		Remotes.CoinsReset:FireClient(player, stage)
	end
end

function StageService.GoToLobby(player)
	local data = PlayerData.Get(player)
	local session = sessions[player]
	if not data or not session then
		return
	end
	session.inLobby = true
	player:SetAttribute("RunStart", nil)
	updateAttributes(player, data)
	moveCharacter(player, lobby.spawn)
end

-- From the lobby into the stage they were on (at their checkpoint).
function StageService.EnterStage(player)
	local data = PlayerData.Get(player)
	local session = sessions[player]
	if not data or not session or not session.inLobby then
		return
	end
	session.inLobby = false
	resetCoins(player, data.currentStage)
	startRun(player, data.checkpoint == 0)
	updateAttributes(player, data)
	PlayerData.MarkChanged(player)
	moveCharacter(player, respawnCFrame(player, data))
	Analytics.StageStart(player, data.currentStage)
	if data.stats.joins == 1 and (data.stageClears["1"] or 0) == 0 then
		Analytics.Onboarding(player, 2, "EnteredStage")
	end
end

function StageService.TeleportToStage(player, stage)
	local data = PlayerData.Get(player)
	local session = sessions[player]
	if not data or not session then
		return
	end
	if stage < 1 or stage > #stageInfo or stage > data.highestStage then
		return
	end
	session.inLobby = false
	data.currentStage = stage
	data.checkpoint = 0
	resetCoins(player, stage)
	startRun(player, true)
	updateAttributes(player, data)
	PlayerData.MarkChanged(player)
	moveCharacter(player, stageInfo[stage].spawn)
	Analytics.StageStart(player, stage)
end

function StageService.RestartStage(player)
	local data = PlayerData.Get(player)
	if data then
		StageService.TeleportToStage(player, data.currentStage)
	end
end

local function onCheckpoint(player, stage, index)
	local data = PlayerData.Get(player)
	local session = sessions[player]
	if not data or not session or session.inLobby or data.currentStage ~= stage or index <= data.checkpoint then
		return
	end
	data.checkpoint = index
	updateAttributes(player, data)
	PlayerData.MarkChanged(player)
	Remotes.Notify:FireClient(player, ("Checkpoint %d/%d"):format(index, #stageInfo[stage].checkpoints), "checkpoint")
	if stage == 1 and index == 1 and (data.stageClears["1"] or 0) == 0 then
		Analytics.Onboarding(player, 3, "FirstCheckpoint")
	end
end

-- Finishes a stage. `skipped` is true when bought with Skip Stage.
-- Returns true if it went ahead.
function StageService.CompleteStage(player, stage, skipped)
	local data = PlayerData.Get(player)
	local session = sessions[player]
	if not data or not session or session.completing or session.inLobby or data.currentStage ~= stage then
		return false
	end
	session.completing = true

	local R = Config.Rewards
	local key = tostring(stage)
	local firstClear = (data.stageClears[key] or 0) == 0
	local result = { stage = stage, skipped = skipped, firstClear = firstClear }

	if not skipped then
		data.stageClears[key] = (data.stageClears[key] or 0) + 1
		local base = if firstClear
			then R.FirstClearBase + R.FirstClearPerStage * stage
			else R.ReplayBase + R.ReplayPerStage * stage
		result.reward = Economy.Award(player, base, "Gameplay")

		if session.runStart then
			local elapsed = Workspace:GetServerTimeNow() - session.runStart
			result.time = elapsed
			if session.runValid then
				local best = data.bestTimes[key]
				if not best or elapsed < best then
					data.bestTimes[key] = elapsed
					result.newBest = true
					result.best = elapsed
				else
					result.best = best
				end
			end
		end
		Analytics.StageComplete(player, stage)
		if firstClear and stage <= 3 then
			Analytics.Onboarding(player, 3 + stage, "ClearedStage" .. stage)
		end
	else
		Analytics.Custom(player, "SkippedStage", stage)
	end

	local nextStage = stage + 1
	if nextStage <= #stageInfo then
		data.highestStage = math.max(data.highestStage, nextStage)
		result.nextStage = nextStage
		Leaderboards.Submit(player, data.highestStage)
	else
		result.allDone = true
		Leaderboards.Submit(player, #stageInfo + 1) -- beating the last stage ranks above reaching it
	end
	PlayerData.MarkChanged(player)
	Remotes.StageCompleted:FireClient(player, result)

	task.delay(if skipped then 0.5 else 3, function()
		if sessions[player] ~= session then
			return -- they left
		end
		session.completing = false
		if result.allDone then
			StageService.GoToLobby(player)
		else
			StageService.TeleportToStage(player, nextStage)
		end
	end)
	return true
end

local function onCoin(player, coin)
	local data = PlayerData.Get(player)
	local session = sessions[player]
	local stage = coin:GetAttribute("Stage")
	local coinId = coin:GetAttribute("CoinId")
	if not data or not session or session.inLobby or data.currentStage ~= stage then
		return
	end
	session.coins[stage] = session.coins[stage] or {}
	if session.coins[stage][coinId] then
		return
	end
	session.coins[stage][coinId] = true
	local amount = Economy.Award(player, Config.Rewards.CoinPickup, "Gameplay", false)
	Remotes.CoinCollected:FireClient(player, coinId, amount, stage)
end

local function onScalePortal(player, mode)
	local session = sessions[player]
	if not session then
		return
	end
	if mode == "mini" and not session.mini then
		session.mini = true
		CubeCharacter.SetScale(player, Config.MiniScale)
	elseif mode == "big" and session.mini then
		session.mini = false
		CubeCharacter.SetScale(player, 1)
	end
end

local crumbling = {}
local function crumble(cap)
	if crumbling[cap] then
		return
	end
	crumbling[cap] = true
	local base = cap:GetAttribute("BaseCFrame") or cap.CFrame
	local glow = cap:FindFirstChild("Glow")
	local label = cap:FindFirstChild("Label")

	-- Wobble as a warning, then drop away
	for _ = 1, 6 do
		cap.CFrame = base * CFrame.new((math.random() - 0.5) * 0.4, 0, (math.random() - 0.5) * 0.4)
		task.wait(0.07)
	end
	cap.CanCollide = false
	TweenService:Create(cap, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		CFrame = base * CFrame.new(0, -10, 0),
		Transparency = 1,
	}):Play()
	if glow then
		TweenService:Create(glow, TweenInfo.new(0.5), { Transparency = 1 }):Play()
	end
	if label then
		label.Enabled = false
	end

	task.wait(2.5)
	cap.CFrame = base
	cap.Transparency = 0
	cap.CanCollide = true
	if glow then
		glow.Transparency = 0
	end
	if label then
		label.Enabled = true
	end
	crumbling[cap] = nil
end

local function giveGravityCoil(player)
	if not player:GetAttribute("HasCoil") then
		return
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	if not backpack or backpack:FindFirstChild("GravityCoil") or (character and character:FindFirstChild("GravityCoil")) then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = "GravityCoil"
	tool.ToolTip = "Lower gravity: jump higher and further"
	tool.CanBeDropped = false
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Shape = Enum.PartType.Cylinder
	handle.Size = Vector3.new(1.8, 1.1, 1.1)
	handle.Color = Color3.fromRGB(160, 80, 255)
	handle.Material = Enum.Material.Neon
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	tool.Parent = backpack
end

StageService.GiveGravityCoil = giveGravityCoil

function StageService.Init(info, lobbyInfo)
	stageInfo = info
	lobby = lobbyInfo

	local entering = {}
	lobby.playPortal.Touched:Connect(function(hit)
		local player = playerFromHit(hit)
		if player and not entering[player] then
			entering[player] = true
			StageService.EnterStage(player)
			task.delay(1, function()
				entering[player] = nil
			end)
		end
	end)

	for _, stage in stageInfo do
		for index, cap in stage.checkpointParts do
			cap.Touched:Connect(function(hit)
				local player = playerFromHit(hit)
				if player then
					onCheckpoint(player, stage.index, index)
				end
			end)
		end

		stage.finishPart.Touched:Connect(function(hit)
			local player = playerFromHit(hit)
			if player then
				StageService.CompleteStage(player, stage.index, false)
			end
		end)

		for _, coin in stage.coinParts do
			coin.Touched:Connect(function(hit)
				local player = playerFromHit(hit)
				if player then
					onCoin(player, coin)
				end
			end)
		end

		for _, cap in stage.fallingParts do
			cap.Touched:Connect(function(hit)
				if playerFromHit(hit) then
					task.spawn(crumble, cap)
				end
			end)
		end

		for _, portal in stage.scalePortals do
			local mode = portal:GetAttribute("Mode")
			portal.Touched:Connect(function(hit)
				local player = playerFromHit(hit)
				if player then
					onScalePortal(player, mode)
				end
			end)
		end
	end

	-- Every half second: catch anyone the client's fall check missed, and stop
	-- runs with the gravity coil out from counting as best times.
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player, session in sessions do
				local data = PlayerData.Get(player)
				local character = player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				if data and hrp then
					local killY = if session.inLobby then lobby.killY else stageInfo[data.currentStage].killY
					if hrp.Position.Y < killY - 15 then
						task.spawn(moveCharacter, player, respawnCFrame(player, data))
					end
					if not session.inLobby and character:FindFirstChild("GravityCoil") then
						invalidateRun(player)
					end
				end
			end
		end
	end)
end

function StageService.OnPlayerReady(player)
	sessions[player] = { coins = {}, completing = false, inLobby = true, mini = false }
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	if RunService:IsStudio() and Config.StudioUnlockAllStages then
		data.highestStage = Stages.Count
	end
	if data.currentStage > data.highestStage or not stageInfo[data.currentStage] then
		data.currentStage = math.min(data.highestStage, #stageInfo)
		data.checkpoint = 0
	end
	updateAttributes(player, data)
end

function StageService.OnCharacterAdded(player, character)
	local data = PlayerData.Get(player)
	local session = sessions[player]
	if not data or not session then
		return
	end
	local hrp = character:WaitForChild("HumanoidRootPart", 10)
	if not hrp then
		return
	end
	session.mini = false -- new characters are always full size
	CubeCharacter.Setup(player, character)
	giveGravityCoil(player)
	updateAttributes(player, data)
	task.defer(moveCharacter, player, respawnCFrame(player, data))
end

-- The client reset itself after a spike, fall or the boss catching it.
function StageService.OnClientReset(player)
	local data = PlayerData.Get(player)
	if data then
		data.stats.resets += 1
	end
	local session = sessions[player]
	if session and session.mini then
		session.mini = false
		CubeCharacter.SetScale(player, 1)
	end
end

function StageService.OnPlayerRemoving(player)
	sessions[player] = nil
end

function StageService.GetStageCount()
	return #stageInfo
end

function StageService.IsInLobby(player)
	local session = sessions[player]
	return session == nil or session.inLobby
end

return StageService
