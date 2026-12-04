--[[
	Main (server)
	Starts everything: lighting, builds the stages, loads players, wires up the
	messages from players' devices, and saves on the way out.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerData)
local Analytics = require(Server.Analytics)
local Economy = require(Server.Economy)
local StageBuilder = require(Server.StageBuilder)
local LobbyBuilder = require(Server.LobbyBuilder)
local Leaderboards = require(Server.Leaderboards)
local StageService = require(Server.StageService)
local Shop = require(Server.Shop)
local Monetization = require(Server.Monetization)
local WheelService = require(Server.WheelService)

-- Players -----------------------------------------------------------------
Players.CharacterAutoLoads = false -- we spawn players once their save has loaded
Players.RespawnTime = 1
pcall(function()
	StarterPlayer.LoadCharacterAppearance = false -- everyone is a cube
end)

-- Lighting: a dark night sky so the neon pops. Each player's device then tints
-- it to match the stage they're on.
Lighting.ClockTime = 0
Lighting.Brightness = 1
Lighting.Ambient = Color3.fromRGB(70, 70, 95)
Lighting.OutdoorAmbient = Color3.fromRGB(60, 60, 85)

local function ensureEffect(className, name)
	local effect = Lighting:FindFirstChild(name)
	if not effect then
		effect = Instance.new(className)
		effect.Name = name
		effect.Parent = Lighting
	end
	return effect
end

local bloom = ensureEffect("BloomEffect", "CubeJumpBloom")
bloom.Intensity = 0.7
bloom.Size = 28
bloom.Threshold = 0.9

local color = ensureEffect("ColorCorrectionEffect", "CubeJumpColor")
color.Saturation = 0.15
color.Contrast = 0.05

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Density = 0.3
atmosphere.Haze = 1
atmosphere.Glare = 0
atmosphere.Color = Color3.fromRGB(30, 50, 120)
atmosphere.Decay = Color3.fromRGB(15, 15, 50)
atmosphere.Parent = Lighting

-- World -------------------------------------------------------------------
local stageInfo = StageBuilder.BuildAll()
local lobbyInfo = LobbyBuilder.Build()
StageService.Init(stageInfo, lobbyInfo)
Leaderboards.Start(lobbyInfo.serverBoard, lobbyInfo.globalBoard)

-- Other spawn points (like the template's baseplate spawn) would put players
-- in the wrong place for a moment, so the lobby spawn is the only one.
for _, descendant in Workspace:GetDescendants() do
	if descendant:IsA("SpawnLocation") and descendant.Name ~= "LobbySpawn" then
		descendant.Enabled = false
	end
end

Monetization.Init({
	skipStage = function(player)
		local data = PlayerData.Get(player)
		if not data or StageService.IsInLobby(player) or data.currentStage >= StageService.GetStageCount() then
			return false
		end
		return StageService.CompleteStage(player, data.currentStage, true)
	end,
	giveCoil = StageService.GiveGravityCoil,
	equip = Shop.Equip,
})

-- Syncing data to each player's screen ------------------------------------
local function buildSync(player, data)
	local reward, nextStreak, slot = Shop.NextDaily(data)
	local now = os.time()
	return {
		coins = data.coins,
		highestStage = data.highestStage,
		currentStage = data.currentStage,
		bestTimes = data.bestTimes,
		stageClears = data.stageClears,
		owned = data.owned,
		equipped = data.equipped,
		vip = player:GetAttribute("VIP") == true,
		hasCoil = player:GetAttribute("HasCoil") == true,
		spins = data.spins,
		freeSpin = WheelService.HasFreeSpin(data),
		daily = {
			streak = data.daily.streak,
			canClaim = Shop.CanClaimDaily(data),
			nextReward = reward,
			nextStreak = nextStreak,
			nextSlot = slot,
			secondsToReset = (math.floor(now / 86400) + 1) * 86400 - now,
		},
	}
end

local function setupLeaderstats(player, data)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local stage = Instance.new("IntValue")
	stage.Name = "Stage"
	stage.Value = data.highestStage
	stage.Parent = folder
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = data.coins
	coins.Parent = folder
	folder.Parent = player
end

local function updateLeaderstats(player, data)
	local folder = player:FindFirstChild("leaderstats")
	if folder then
		folder.Stage.Value = data.highestStage
		folder.Coins.Value = data.coins
	end
end

local pendingSync = {}
PlayerData.Changed:Connect(function(player)
	if pendingSync[player] then
		return
	end
	pendingSync[player] = true
	task.defer(function()
		pendingSync[player] = nil
		local data = PlayerData.Get(player)
		if data and player.Parent then
			Remotes.DataSync:FireClient(player, buildSync(player, data))
			updateLeaderstats(player, data)
		end
	end)
end)

-- Joining and leaving -----------------------------------------------------
local function onCharacterAdded(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		humanoid.Died:Once(function()
			task.wait(Players.RespawnTime)
			if player.Parent then
				player:LoadCharacter()
			end
		end)
	end
	StageService.OnCharacterAdded(player, character)
end

local function onPlayerAdded(player)
	pcall(function()
		player.CanLoadCharacterAppearance = false
	end)
	local data = PlayerData.Load(player)
	if not data or not player.Parent then
		return
	end

	setupLeaderstats(player, data)
	Economy.TrackFriends(player)
	Monetization.OnPlayerReady(player)
	StageService.OnPlayerReady(player)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)

	if data.stats.joins == 1 then
		Analytics.Onboarding(player, 1, "Joined")
	end
	PlayerData.MarkChanged(player)
	player:LoadCharacter()
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	StageService.OnPlayerRemoving(player)
	Economy.Untrack(player)
	PlayerData.Release(player)
	pendingSync[player] = nil
end)

game:BindToClose(function()
	PlayerData.SaveAll()
end)

task.spawn(function()
	while true do
		task.wait(Config.AutosaveSeconds)
		for _, player in Players:GetPlayers() do
			task.spawn(PlayerData.Save, player)
		end
	end
end)

-- Requests from players' devices ------------------------------------------
-- Each request type has a short cooldown so nobody can spam the server.
local lastRequest = {}
local function allowed(player, name, cooldown)
	local times = lastRequest[player]
	if not times then
		times = {}
		lastRequest[player] = times
	end
	local now = os.clock()
	if times[name] and now - times[name] < cooldown then
		return false
	end
	times[name] = now
	return true
end
Players.PlayerRemoving:Connect(function(player)
	lastRequest[player] = nil
end)

Remotes.RequestStage.OnServerEvent:Connect(function(player, stage)
	if typeof(stage) == "number" and stage == stage and allowed(player, "stage", 1) then
		StageService.TeleportToStage(player, math.floor(stage))
	end
end)

Remotes.RequestRestart.OnServerEvent:Connect(function(player)
	if allowed(player, "restart", 1) then
		StageService.RestartStage(player)
	end
end)

Remotes.BuyCosmetic.OnServerEvent:Connect(function(player, itemId)
	if typeof(itemId) == "string" and allowed(player, "buy", 0.3) then
		Shop.Buy(player, itemId)
	end
end)

Remotes.EquipCosmetic.OnServerEvent:Connect(function(player, itemId)
	if typeof(itemId) == "string" and allowed(player, "equip", 0.3) then
		Shop.Equip(player, itemId)
	end
end)

Remotes.ClaimDaily.OnServerEvent:Connect(function(player)
	if allowed(player, "daily", 1) then
		Shop.ClaimDaily(player)
	end
end)

Remotes.ReportReset.OnServerEvent:Connect(function(player)
	if allowed(player, "reset", 0.25) then
		StageService.OnClientReset(player)
	end
end)

Remotes.RequestLobby.OnServerEvent:Connect(function(player)
	if allowed(player, "lobby", 1) then
		StageService.GoToLobby(player)
	end
end)

Remotes.SpinWheel.OnServerEvent:Connect(function(player)
	-- The cooldown matches the length of the spin animation.
	if allowed(player, "spin", 4.5) then
		WheelService.Spin(player)
	end
end)
