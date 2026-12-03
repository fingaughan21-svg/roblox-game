--[[
	Cosmetics
	Everything players can unlock for their cube. Prices are in coins.
	  price = 0     free for everyone
	  vip = true    only for owners of the VIP pass
	  rainbow       colour cycles through the rainbow
	Ids must be unique and must never change once the game is live, because
	they're stored in player saves.
]]

local Cosmetics = {}

Cosmetics.RainbowColors = {
	Color3.fromRGB(255, 60, 60),
	Color3.fromRGB(255, 160, 40),
	Color3.fromRGB(255, 240, 60),
	Color3.fromRGB(60, 230, 100),
	Color3.fromRGB(60, 200, 255),
	Color3.fromRGB(90, 90, 255),
	Color3.fromRGB(220, 80, 255),
}

Cosmetics.Colors = {
	{ id = "color_cyan", name = "Classic Cyan", color = Color3.fromRGB(80, 230, 255), price = 0 },
	{ id = "color_lime", name = "Lime", color = Color3.fromRGB(140, 255, 60), price = 60 },
	{ id = "color_pink", name = "Hot Pink", color = Color3.fromRGB(255, 80, 180), price = 120 },
	{ id = "color_orange", name = "Sunset", color = Color3.fromRGB(255, 140, 40), price = 200 },
	{ id = "color_purple", name = "Royal", color = Color3.fromRGB(150, 80, 255), price = 300 },
	{ id = "color_white", name = "Ice", color = Color3.fromRGB(235, 245, 255), price = 450 },
	{ id = "color_black", name = "Shadow", color = Color3.fromRGB(35, 35, 45), price = 650 },
	{ id = "color_prism", name = "Prism", color = Color3.fromRGB(255, 255, 255), price = 1500, rainbow = true },
	{ id = "color_gold", name = "VIP Gold", color = Color3.fromRGB(255, 200, 40), vip = true },
}

Cosmetics.Trails = {
	{ id = "trail_none", name = "No Trail", price = 0 },
	{ id = "trail_streak", name = "Neon Streak", price = 80, matchCube = true },
	{
		id = "trail_spark",
		name = "Spark",
		price = 220,
		colors = { Color3.fromRGB(255, 240, 80), Color3.fromRGB(255, 120, 30) },
	},
	{
		id = "trail_comet",
		name = "Comet",
		price = 500,
		colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(60, 200, 255) },
	},
	{ id = "trail_prism", name = "Prism Trail", price = 1000, rainbow = true },
	{
		id = "trail_vip",
		name = "VIP Glow",
		vip = true,
		colors = { Color3.fromRGB(255, 210, 60), Color3.fromRGB(255, 255, 255) },
	},
}

Cosmetics.Defaults = {
	color = "color_cyan",
	trail = "trail_none",
}

Cosmetics.ById = {}
for _, item in Cosmetics.Colors do
	item.slot = "color"
	Cosmetics.ById[item.id] = item
end
for _, item in Cosmetics.Trails do
	item.slot = "trail"
	Cosmetics.ById[item.id] = item
end

function Cosmetics.Get(id)
	return Cosmetics.ById[id]
end

function Cosmetics.IsFree(item)
	return not item.vip and (item.price or 0) == 0
end

-- Builds a smooth ColorSequence from a list of colours.
function Cosmetics.Sequence(colors)
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local points = {}
	for i, color in colors do
		points[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color)
	end
	return ColorSequence.new(points)
end

-- The cheapest coin item the player doesn't own yet (for "next unlock" hints).
function Cosmetics.NextUnlock(owned)
	local best = nil
	for _, list in { Cosmetics.Colors, Cosmetics.Trails } do
		for _, item in list do
			if not item.vip and (item.price or 0) > 0 and not owned[item.id] then
				if not best or item.price < best.price then
					best = item
				end
			end
		end
	end
	return best
end

return Cosmetics
