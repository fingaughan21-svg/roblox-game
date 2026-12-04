--[[
	Cosmetics
	Everything players can unlock: cube colours, faces, outlines, trails and
	music. Ids must be unique and must never change once the game is live,
	because they're stored in player saves.

	Item fields:
	  price = 0      free for everyone
	  price = N      costs N coins
	  vip = true     comes with the VIP pass
	  robux = true   bought with Robux (product id in Config.CosmeticProducts)
	  wheel = true   only won from the spin wheel
	  rainbow        colour cycles through the rainbow
	  animate        colour cycles smoothly through these colours
	  neon           cube glows
	  transparency   see-through cube
	  material       Roblox material for the cube
]]

local Cosmetics = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

Cosmetics.RainbowColors = {
	rgb(255, 60, 60),
	rgb(255, 160, 40),
	rgb(255, 240, 60),
	rgb(60, 230, 100),
	rgb(60, 200, 255),
	rgb(90, 90, 255),
	rgb(220, 80, 255),
}

Cosmetics.Colors = {
	{ id = "color_cyan", name = "Classic Cyan", color = rgb(80, 230, 255), price = 0 },
	{ id = "color_lime", name = "Lime", color = rgb(140, 255, 60), price = 60 },
	{ id = "color_pink", name = "Hot Pink", color = rgb(255, 80, 180), price = 120 },
	{ id = "color_orange", name = "Sunset", color = rgb(255, 140, 40), price = 200 },
	{ id = "color_purple", name = "Royal", color = rgb(150, 80, 255), price = 300 },
	{ id = "color_white", name = "Ice", color = rgb(235, 245, 255), price = 450 },
	{ id = "color_black", name = "Shadow", color = rgb(35, 35, 45), price = 650 },
	{ id = "color_prism", name = "Prism", color = rgb(255, 255, 255), price = 1500, rainbow = true },
	{ id = "color_gold", name = "VIP Gold", color = rgb(255, 200, 40), vip = true },
	{ id = "color_lucky", name = "Lucky Clover", color = rgb(60, 220, 90), wheel = true, animate = { rgb(60, 220, 90), rgb(255, 215, 60) } },
	{ id = "color_galaxy", name = "Galaxy", color = rgb(110, 60, 255), robux = true, animate = { rgb(110, 60, 255), rgb(40, 120, 255), rgb(230, 70, 255) } },
	{ id = "color_lava", name = "Lava", color = rgb(255, 70, 20), robux = true, animate = { rgb(255, 40, 20), rgb(255, 140, 20), rgb(255, 220, 60) }, neon = true },
	{ id = "color_toxic", name = "Toxic", color = rgb(120, 255, 40), robux = true, neon = true },
	{ id = "color_ghost", name = "Ghost", color = rgb(230, 240, 255), robux = true, transparency = 0.45 },
	{ id = "color_chrome", name = "Chrome", color = rgb(200, 205, 215), robux = true, material = Enum.Material.Foil },
}

-- Faces are drawn from rectangles on the front of the cube.
-- Each rect is { x, y, width, height, rotation } in 0..1 of the face.
Cosmetics.Faces = {
	{
		id = "face_classic",
		name = "Classic",
		price = 0,
		rects = { { 0.22, 0.26, 0.18, 0.2 }, { 0.6, 0.26, 0.18, 0.2 }, { 0.22, 0.62, 0.56, 0.1 } },
	},
	{
		id = "face_happy",
		name = "Happy",
		price = 50,
		rects = {
			{ 0.24, 0.24, 0.14, 0.22 },
			{ 0.62, 0.24, 0.14, 0.22 },
			{ 0.2, 0.58, 0.1, 0.12 },
			{ 0.7, 0.58, 0.1, 0.12 },
			{ 0.26, 0.68, 0.48, 0.1 },
		},
	},
	{
		id = "face_angry",
		name = "Angry",
		price = 100,
		rects = {
			{ 0.2, 0.2, 0.24, 0.07, 20 },
			{ 0.56, 0.2, 0.24, 0.07, -20 },
			{ 0.25, 0.32, 0.16, 0.16 },
			{ 0.59, 0.32, 0.16, 0.16 },
			{ 0.25, 0.66, 0.5, 0.08 },
		},
	},
	{
		id = "face_sleepy",
		name = "Sleepy",
		price = 150,
		rects = { { 0.2, 0.36, 0.22, 0.06 }, { 0.58, 0.36, 0.22, 0.06 }, { 0.42, 0.62, 0.16, 0.12 } },
	},
	{
		id = "face_cool",
		name = "Shades",
		robux = true,
		rects = {
			{ 0.14, 0.26, 0.72, 0.07 },
			{ 0.18, 0.26, 0.28, 0.2 },
			{ 0.54, 0.26, 0.28, 0.2 },
			{ 0.32, 0.66, 0.36, 0.07, -8 },
		},
	},
	{
		id = "face_robot",
		name = "Robot",
		robux = true,
		rects = {
			{ 0.14, 0.24, 0.72, 0.22 },
			{ 0.22, 0.64, 0.12, 0.12 },
			{ 0.44, 0.64, 0.12, 0.12 },
			{ 0.66, 0.64, 0.12, 0.12 },
		},
	},
}

Cosmetics.Outlines = {
	{ id = "outline_black", name = "Black", color = rgb(0, 0, 0), price = 0 },
	{ id = "outline_white", name = "White", color = rgb(255, 255, 255), price = 80 },
	{ id = "outline_navy", name = "Navy", color = rgb(20, 30, 90), price = 120 },
	{ id = "outline_pink", name = "Bubblegum", color = rgb(255, 110, 200), price = 180 },
	{ id = "outline_gold", name = "Gold", color = rgb(255, 200, 40), robux = true },
}

Cosmetics.Trails = {
	{ id = "trail_none", name = "No Trail", price = 0 },
	{ id = "trail_streak", name = "Neon Streak", price = 80, matchCube = true },
	{ id = "trail_spark", name = "Spark", price = 220, colors = { rgb(255, 240, 80), rgb(255, 120, 30) } },
	{ id = "trail_comet", name = "Comet", price = 500, colors = { rgb(255, 255, 255), rgb(60, 200, 255) } },
	{ id = "trail_prism", name = "Prism Trail", price = 1000, rainbow = true },
	{ id = "trail_vip", name = "VIP Glow", vip = true, colors = { rgb(255, 210, 60), rgb(255, 255, 255) } },
	{ id = "trail_galaxy", name = "Galaxy Trail", robux = true, colors = { rgb(230, 70, 255), rgb(110, 60, 255), rgb(40, 120, 255) } },
}

-- Background music. Paste each song's Roblox audio id into soundId after
-- uploading it (see docs/SETUP.md). Songs cost coins only, never Robux.
-- `credit` is shown in-game; most royalty-free licences require it.
Cosmetics.Music = {
	{
		id = "music_geometry",
		name = "Geometry",
		credit = "Tobu & Diviners - Geometry [NCS Release]",
		soundId = "", -- e.g. "rbxassetid://123456789"
		price = 0,
	},
}

Cosmetics.Slots = {
	{ slot = "color", label = "Cubes", list = Cosmetics.Colors },
	{ slot = "face", label = "Faces", list = Cosmetics.Faces },
	{ slot = "outline", label = "Outlines", list = Cosmetics.Outlines },
	{ slot = "trail", label = "Trails", list = Cosmetics.Trails },
	{ slot = "music", label = "Music", list = Cosmetics.Music },
}

Cosmetics.Defaults = {
	color = "color_cyan",
	face = "face_classic",
	outline = "outline_black",
	trail = "trail_none",
	music = "music_geometry",
}

Cosmetics.ById = {}
for _, slotInfo in Cosmetics.Slots do
	for _, item in slotInfo.list do
		item.slot = slotInfo.slot
		Cosmetics.ById[item.id] = item
	end
end

function Cosmetics.Get(id)
	return Cosmetics.ById[id]
end

-- Get the equipped item for a slot, falling back to the default.
function Cosmetics.Equipped(equipped, slot)
	return Cosmetics.Get(equipped and equipped[slot]) or Cosmetics.Get(Cosmetics.Defaults[slot])
end

function Cosmetics.IsFree(item)
	return not item.vip and not item.robux and not item.wheel and (item.price or 0) == 0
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

-- Colour of an animated item at time t (seconds).
function Cosmetics.ColorAt(item, t)
	if item.rainbow then
		return Color3.fromHSV((t * 0.25) % 1, 0.75, 1)
	end
	local colors = item.animate
	if not colors or #colors < 2 then
		return item.color
	end
	local position = (t * 0.5) % #colors
	local index = math.floor(position)
	local a = colors[index + 1]
	local b = colors[(index + 1) % #colors + 1]
	return a:Lerp(b, position - index)
end

-- The cheapest coin item the player doesn't own yet (for "next unlock" hints).
function Cosmetics.NextUnlock(owned)
	local best = nil
	for _, item in Cosmetics.ById do
		if not item.vip and not item.robux and not item.wheel and (item.price or 0) > 0 and not owned[item.id] then
			if not best or item.price < best.price then
				best = item
			end
		end
	end
	return best
end

return Cosmetics
