--[[
	Shop
	Buying and equipping cube cosmetics with coins, and the daily reward.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local Remotes = require(Shared.Remotes)
local Util = require(Shared.Util)

local Server = script.Parent
local PlayerData = require(Server.PlayerData)
local Economy = require(Server.Economy)
local CubeCharacter = require(Server.CubeCharacter)

local Shop = {}

function Shop.Owns(player, data, item)
	if item.vip then
		return player:GetAttribute("VIP") == true
	end
	return Cosmetics.IsFree(item) or data.owned[item.id] == true
end

local CUBE_SLOTS = { color = true, face = true, outline = true, trail = true }

function Shop.Equip(player, itemId)
	local data = PlayerData.Get(player)
	local item = Cosmetics.Get(itemId)
	if not data or not item or not Shop.Owns(player, data, item) then
		return
	end
	data.equipped[item.slot] = item.id
	PlayerData.MarkChanged(player)
	if CUBE_SLOTS[item.slot] then
		CubeCharacter.Apply(player)
	end
end

function Shop.Buy(player, itemId)
	local data = PlayerData.Get(player)
	local item = Cosmetics.Get(itemId)
	if not data or not item then
		return
	end
	if Shop.Owns(player, data, item) then
		Shop.Equip(player, itemId)
		return
	end
	if item.vip then
		Remotes.Notify:FireClient(player, "That one comes with the VIP pass.", "error")
		return
	elseif item.robux then
		return -- bought with Robux through Monetization, never with coins
	elseif item.wheel then
		Remotes.Notify:FireClient(player, "That one can only be won on the spin wheel!", "error")
		return
	end
	if not Economy.Spend(player, item.price, "Shop", item.id) then
		Remotes.Notify:FireClient(player, ("You need %d more coins."):format(item.price - data.coins), "error")
		return
	end
	data.owned[item.id] = true
	Remotes.Notify:FireClient(player, "Unlocked " .. item.name .. "!", "coins")
	Shop.Equip(player, itemId)
end

-- What the next daily claim would give, and the streak it would make.
function Shop.NextDaily(data)
	local today = Util.DayNumber(os.time())
	local continues = data.daily.lastDay >= today - 1 - Config.DailyGraceDays
	local nextStreak = if continues then data.daily.streak + 1 else 1
	local slot = (nextStreak - 1) % #Config.DailyRewards + 1
	return Config.DailyRewards[slot], nextStreak, slot
end

function Shop.CanClaimDaily(data)
	return data.daily.lastDay ~= Util.DayNumber(os.time())
end

function Shop.ClaimDaily(player)
	local data = PlayerData.Get(player)
	if not data or not Shop.CanClaimDaily(data) then
		return
	end
	local reward, nextStreak = Shop.NextDaily(data)
	data.daily.lastDay = Util.DayNumber(os.time())
	data.daily.streak = nextStreak
	Economy.Grant(player, reward, "TimedReward", "DailyReward")
	Remotes.Notify:FireClient(player, ("Day %d reward: +%d coins!"):format(nextStreak, reward), "coins")
end

return Shop
