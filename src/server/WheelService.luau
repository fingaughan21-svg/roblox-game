--[[
	WheelService
	The spin wheel. Everyone gets one free spin per day (UTC); extra spins come
	from the wheel itself or from Robux. The prize is always picked here on the
	server; the client just animates the wheel landing on it.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared.Cosmetics)
local Remotes = require(Shared.Remotes)
local Util = require(Shared.Util)
local Wheel = require(Shared.Wheel)

local Server = script.Parent
local PlayerData = require(Server.PlayerData)
local Economy = require(Server.Economy)
local Analytics = require(Server.Analytics)

local WheelService = {}

local rng = Random.new()

function WheelService.HasFreeSpin(data)
	return data.spinDay ~= Util.DayNumber(os.time())
end

local function pickPrize()
	local roll = rng:NextNumber(0, Wheel.TotalWeight())
	for index, prize in Wheel.Prizes do
		roll -= prize.weight
		if roll <= 0 then
			return index, prize
		end
	end
	return #Wheel.Prizes, Wheel.Prizes[#Wheel.Prizes]
end

function WheelService.Spin(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	if WheelService.HasFreeSpin(data) then
		data.spinDay = Util.DayNumber(os.time())
	elseif data.spins > 0 then
		data.spins -= 1
	else
		Remotes.Notify:FireClient(player, "No spins left. Your free spin comes back tomorrow!", "error")
		return
	end

	local index, prize = pickPrize()
	local message
	if prize.kind == "coins" then
		Economy.Grant(player, prize.amount, "TimedReward", "Wheel")
		message = ("You won %d coins!"):format(prize.amount)
	elseif prize.kind == "spin" then
		data.spins += prize.amount
		message = "You won an extra spin!"
	elseif prize.kind == "item" then
		local item = Cosmetics.Get(prize.item)
		if data.owned[prize.item] then
			Economy.Grant(player, prize.amount, "TimedReward", "Wheel")
			message = ("You already have %s, so here's %d coins!"):format(item.name, prize.amount)
		else
			data.owned[prize.item] = true
			message = ("JACKPOT! You won the %s cube!"):format(item.name)
		end
	end
	Analytics.Custom(player, "WheelSpin", index)
	PlayerData.MarkChanged(player)
	Remotes.SpinResult:FireClient(player, index, message)
end

return WheelService
