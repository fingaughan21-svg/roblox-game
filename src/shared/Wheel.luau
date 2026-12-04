--[[
	Wheel
	The spin wheel's prizes and their chances. The shop shows these exact odds
	before anyone buys a spin (Roblox requires odds to be shown for paid random
	rewards). Weights are percentages and should add up to 100.

	kind = "coins"    gives `amount` coins
	kind = "spin"     gives a free extra spin
	kind = "item"     gives cosmetic `item` (coins `amount` instead if already owned)
]]

local Wheel = {}

Wheel.Prizes = {
	{ label = "25", kind = "coins", amount = 25, weight = 28, color = Color3.fromRGB(60, 130, 255) },
	{ label = "50", kind = "coins", amount = 50, weight = 24, color = Color3.fromRGB(150, 80, 255) },
	{ label = "+1 SPIN", kind = "spin", amount = 1, weight = 10, color = Color3.fromRGB(40, 200, 120) },
	{ label = "100", kind = "coins", amount = 100, weight = 16, color = Color3.fromRGB(255, 120, 40) },
	{ label = "CLOVER", kind = "item", item = "color_lucky", amount = 250, weight = 5, color = Color3.fromRGB(60, 220, 90) },
	{ label = "250", kind = "coins", amount = 250, weight = 9, color = Color3.fromRGB(230, 60, 160) },
	{ label = "75", kind = "coins", amount = 75, weight = 6, color = Color3.fromRGB(30, 200, 220) },
	{ label = "500!", kind = "coins", amount = 500, weight = 2, color = Color3.fromRGB(255, 200, 40) },
}

function Wheel.TotalWeight()
	local total = 0
	for _, prize in Wheel.Prizes do
		total += prize.weight
	end
	return total
end

-- "28%" style odds text for a prize.
function Wheel.OddsText(prize)
	local percent = prize.weight / Wheel.TotalWeight() * 100
	return if percent == math.floor(percent) then ("%d%%"):format(percent) else ("%.1f%%"):format(percent)
end

function Wheel.Describe(prize)
	if prize.kind == "coins" then
		return ("%d coins"):format(prize.amount)
	elseif prize.kind == "spin" then
		return "1 extra spin"
	else
		return ("Lucky Clover cube (or %d coins if owned)"):format(prize.amount)
	end
end

return Wheel
