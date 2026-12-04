--[[
	PlayerData
	Loads, holds and saves each player's progress with DataStores.

	Safety rules it follows:
	  * If a save can't be loaded in the live game, the player is asked to
	    rejoin rather than being given a blank save that would overwrite theirs.
	  * Saves retry a few times, happen every few minutes, when a player leaves,
	    and when the server shuts down.
	  * In Studio without API access it runs on a temporary, unsaved profile.
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)

local PlayerData = {}

local profiles = {} -- [Player] = { data = table, canSave = boolean }

local changedEvent = Instance.new("BindableEvent")
-- Fires with (player) whenever their data changes. Main uses it to update
-- the player's screen and leaderboard.
PlayerData.Changed = changedEvent.Event

local store = nil
do
	local ok, err = pcall(function()
		store = DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if not ok then
		warn("[PlayerData] DataStore unavailable:", err)
	end
end

local function template()
	return {
		version = 1,
		coins = 0,
		highestStage = 1, -- highest stage unlocked
		currentStage = 1, -- stage they're playing now
		checkpoint = 0, -- 0 = ESC key, 1+ = SHIFT checkpoints
		bestTimes = {}, -- ["3"] = 41.27
		stageClears = {}, -- ["3"] = 2
		owned = {}, -- ["color_lime"] = true
		equipped = table.clone(Cosmetics.Defaults),
		daily = { lastDay = -1, streak = 0 },
		spins = 0, -- bought or won spins waiting to be used
		spinDay = -1, -- the last day the free daily spin was used
		stats = { resets = 0, coinsEarned = 0, joins = 0 },
		receipts = {}, -- recent Robux purchase ids, so a purchase is never granted twice
	}
end

-- Adds any fields that are missing from an older save.
local function reconcile(data, defaults)
	for key, value in defaults do
		if data[key] == nil then
			data[key] = value
		elseif type(value) == "table" and type(data[key]) == "table" and next(value) ~= nil then
			reconcile(data[key], value)
		end
	end
	return data
end

local function keyFor(player)
	return "player_" .. player.UserId
end

local function tryAsync(label, attempts, fn)
	for attempt = 1, attempts do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(("[PlayerData] %s failed (attempt %d/%d): %s"):format(label, attempt, attempts, tostring(result)))
		if attempt < attempts then
			task.wait(attempt * 2)
		end
	end
	return false, nil
end

-- Returns the player's data, or nil if they were kicked / left while loading.
function PlayerData.Load(player)
	local ok, stored = false, nil
	if store then
		local attempts = if RunService:IsStudio() then 1 else 3
		ok, stored = tryAsync("Load " .. player.UserId, attempts, function()
			return store:GetAsync(keyFor(player))
		end)
	end

	if not player.Parent then
		return nil
	end

	local canSave = true
	if not ok then
		if RunService:IsStudio() then
			warn(
				"[PlayerData] Couldn't reach DataStores. To test saving in Studio, publish the place and turn on "
					.. "Game Settings > Security > Enable Studio Access to API Services. Using a temporary profile."
			)
			stored = nil
			canSave = false
		else
			player:Kick("Cube Jump couldn't load your progress just now. Your save is safe - please rejoin in a minute.")
			return nil
		end
	end

	local data = reconcile(if type(stored) == "table" then stored else template(), template())
	data.stats.joins += 1
	profiles[player] = { data = data, canSave = canSave }
	return data
end

function PlayerData.Get(player)
	local profile = profiles[player]
	return profile and profile.data
end

function PlayerData.MarkChanged(player)
	changedEvent:Fire(player)
end

function PlayerData.Save(player)
	local profile = profiles[player]
	if not profile or not profile.canSave or not store then
		return false
	end
	local data = profile.data
	local ok = tryAsync("Save " .. player.UserId, 3, function()
		store:UpdateAsync(keyFor(player), function()
			return data
		end)
	end)
	return ok
end

-- Saves and forgets a player who is leaving.
function PlayerData.Release(player)
	PlayerData.Save(player)
	profiles[player] = nil
end

function PlayerData.SaveAll()
	local pending = 0
	for player in profiles do
		pending += 1
		task.spawn(function()
			PlayerData.Save(player)
			pending -= 1
		end)
	end
	local started = os.clock()
	while pending > 0 and os.clock() - started < 25 do
		task.wait(0.1)
	end
end

return PlayerData
