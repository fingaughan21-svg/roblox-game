--[[
	StageService
	The rules of the obby, run on the server so they can't be faked:
	  * where each player spawns (their stage's ESC key or latest SHIFT)
	  * checkpoints, finishing a stage, unlocking the next one
	  * coins along the path, best times, crumbling keys
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerData)
local Economy = require(Server.Economy)
local Analytics = require(Server.Analytics)
local CubeCharacter = require(Server.CubeCharacter)

local StageService = {}

local stageInfo = {} -- from StageBuilder.BuildAll()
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

local function respawnCFrame(data)
	local info = stageInfo[data.currentStage] or stageInfo[1]
	if data.checkpoint > 0 and info.checkpoints[data.checkpoint] then
		return info.checkpoints[data.checkpoint]
	end
	return info.spawn
end

-- Attributes the player's own scripts read (HUD, fall detection, lighting).
local function updateAttributes(player, data)
	player:SetAttribute("Stage", data.currentStage)
	player:SetAttribute("RespawnPos", respawnCFrame(data).Position)
end

local function moveCharacter(player, cframe)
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
	session.runValid = fromStart -- only runs from ESC count for best times
	player:SetAttribute("RunStart", session.runStart)
	player:SetAttribute("RunValid", fromStart)
end

local function resetCoins(player, stage)
	local session = sessions[player]
	if session then
		session.coins[stage] = {}
		Remotes.CoinsReset:FireClient(player, stage)
	end
end

function StageService.TeleportToStage(player, stage)
	local data = PlayerData.Get(player)
	if not data or not sessions[player] then
		return
	end
	if stage < 1 or stage > #stageInfo or stage > data.highestStage then
		return
	end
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
	if not data or data.currentStage ~= stage or index <= data.checkpoint then
		return
	end
	data.checkpoint = index
	updateAttributes(player, data)
	PlayerData.MarkChanged(player)
	Remotes.Notify:FireClient(player, ("Checkpoint %d/%d"):format(index, #stageInfo[stage].checkpoints), "checkpoint")
	if stage == 1 and index == 1 and (data.stageClears["1"] or 0) == 0 then
		Analytics.Onboarding(player, 2, "FirstCheckpoint")
	end
end

-- Finishes a stage. `skipped` is true when bought with Skip Stage.
-- Returns true if it went ahead.
function StageService.CompleteStage(player, stage, skipped)
	local data = PlayerData.Get(player)
	local session = sessions[player]
	if not data or not session or session.completing or data.currentStage ~= stage then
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

		if session.runValid and session.runStart then
			local elapsed = Workspace:GetServerTimeNow() - session.runStart
			local best = data.bestTimes[key]
			result.time = elapsed
			if not best or elapsed < best then
				data.bestTimes[key] = elapsed
				result.newBest = true
				result.best = elapsed
			else
				result.best = best
			end
		end
		Analytics.StageComplete(player, stage)
		if firstClear and stage <= 3 then
			Analytics.Onboarding(player, 2 + stage, "ClearedStage" .. stage)
		end
	else
		Analytics.Custom(player, "SkippedStage", stage)
	end

	local nextStage = stage + 1
	if nextStage <= #stageInfo then
		data.highestStage = math.max(data.highestStage, nextStage)
		result.nextStage = nextStage
	end
	PlayerData.MarkChanged(player)
	Remotes.StageCompleted:FireClient(player, result)

	task.delay(if skipped then 0.5 else 3, function()
		if sessions[player] ~= session then
			return -- they left
		end
		session.completing = false
		StageService.TeleportToStage(player, if nextStage <= #stageInfo then nextStage else stage)
	end)
	return true
end

local function onCoin(player, coin)
	local data = PlayerData.Get(player)
	local session = sessions[player]
	local stage = coin:GetAttribute("Stage")
	local coinId = coin:GetAttribute("CoinId")
	if not data or not session or data.currentStage ~= stage then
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
	local fall = TweenService:Create(cap, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		CFrame = base * CFrame.new(0, -10, 0),
		Transparency = 1,
	})
	if glow then
		TweenService:Create(glow, TweenInfo.new(0.5), { Transparency = 1 }):Play()
	end
	if label then
		label.Enabled = false
	end
	fall:Play()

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

function StageService.Init(info)
	stageInfo = info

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
	end

	-- Backup for the client's own fall check: anyone far below their stage
	-- gets put back on their checkpoint.
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player in sessions do
				local data = PlayerData.Get(player)
				local character = player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				local stage = data and stageInfo[data.currentStage]
				if stage and hrp and hrp.Position.Y < stage.killY - 15 then
					task.spawn(moveCharacter, player, respawnCFrame(data))
				end
			end
		end
	end)
end

function StageService.OnPlayerReady(player)
	sessions[player] = { coins = {}, completing = false }
	local data = PlayerData.Get(player)
	if data then
		if data.currentStage > data.highestStage or not stageInfo[data.currentStage] then
			data.currentStage = math.min(data.highestStage, #stageInfo)
			data.checkpoint = 0
		end
		updateAttributes(player, data)
		startRun(player, data.checkpoint == 0)
	end
end

function StageService.OnCharacterAdded(player, character)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local hrp = character:WaitForChild("HumanoidRootPart", 10)
	if not hrp then
		return
	end
	CubeCharacter.Setup(player, character)
	updateAttributes(player, data)
	task.defer(moveCharacter, player, respawnCFrame(data))
end

-- The client reset itself after a spike or fall.
function StageService.OnClientReset(player)
	local data = PlayerData.Get(player)
	if data then
		data.stats.resets += 1
	end
end

function StageService.OnPlayerRemoving(player)
	sessions[player] = nil
end

function StageService.GetStageCount()
	return #stageInfo
end

function StageService.GetSpawn(stage)
	return stageInfo[stage] and stageInfo[stage].spawn
end

return StageService
