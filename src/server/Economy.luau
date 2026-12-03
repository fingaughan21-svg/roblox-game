--[[
	Economy
	The only place coins are added or removed, so multipliers and analytics
	stay consistent. Also tracks friends playing together for the co-play bonus.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local PlayerData = require(script.Parent.PlayerData)
local Analytics = require(script.Parent.Analytics)

local Economy = {}

local friendsInServer = {} -- [Player] = { [Player] = true }

local function friendCount(player)
	local count = 0
	for _ in friendsInServer[player] or {} do
		count += 1
	end
	return count
end

local function refreshFriendAttribute(player)
	if player.Parent then
		player:SetAttribute("FriendBonus", friendCount(player) > 0)
	end
end

function Economy.Multiplier(player)
	local multiplier = 1
	if player:GetAttribute("VIP") then
		multiplier *= Config.Rewards.VipMultiplier
	end
	if friendCount(player) > 0 then
		multiplier *= 1 + Config.Rewards.FriendBonus
	end
	return multiplier
end

-- Gameplay coins: VIP and friend bonuses apply. Returns the amount given.
function Economy.Award(player, base, transactionType, logIt)
	local data = PlayerData.Get(player)
	if not data then
		return 0
	end
	local amount = math.max(1, math.floor(base * Economy.Multiplier(player) + 0.5))
	data.coins += amount
	data.stats.coinsEarned += amount
	if logIt ~= false then
		Analytics.Economy(player, "source", amount, data.coins, transactionType or "Gameplay")
	end
	PlayerData.MarkChanged(player)
	return amount
end

-- Fixed coins with no multiplier (daily rewards, coin packs).
function Economy.Grant(player, amount, transactionType, sku)
	local data = PlayerData.Get(player)
	if not data then
		return 0
	end
	data.coins += amount
	data.stats.coinsEarned += amount
	Analytics.Economy(player, "source", amount, data.coins, transactionType or "Gameplay", sku)
	PlayerData.MarkChanged(player)
	return amount
end

-- Returns true if the player could afford it.
function Economy.Spend(player, amount, transactionType, sku)
	local data = PlayerData.Get(player)
	if not data or data.coins < amount then
		return false
	end
	data.coins -= amount
	Analytics.Economy(player, "sink", amount, data.coins, transactionType or "Shop", sku)
	PlayerData.MarkChanged(player)
	return true
end

function Economy.TrackFriends(player)
	friendsInServer[player] = friendsInServer[player] or {}
	for _, other in Players:GetPlayers() do
		if other ~= player then
			task.spawn(function()
				local ok, isFriend = pcall(player.IsFriendsWith, player, other.UserId)
				if ok and isFriend and player.Parent and other.Parent and friendsInServer[other] then
					friendsInServer[player][other] = true
					friendsInServer[other][player] = true
					refreshFriendAttribute(player)
					refreshFriendAttribute(other)
				end
			end)
		end
	end
end

function Economy.Untrack(player)
	for other in friendsInServer[player] or {} do
		if friendsInServer[other] then
			friendsInServer[other][player] = nil
			refreshFriendAttribute(other)
		end
	end
	friendsInServer[player] = nil
end

return Economy
