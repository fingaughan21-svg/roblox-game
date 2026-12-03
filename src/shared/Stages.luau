--[[
	Stages
	One entry per stage, in play order. The stage builder turns each entry into
	a giant keyboard path when the server starts, so adding a stage is just
	adding an entry here.

	Colours loosely follow a classic rhythm-platformer's level run (blue,
	magenta, green, orange ...). Names and layouts are original.

	Fields:
	  name        shown on the HUD and stage list
	  color       main neon colour (key glow, lighting tint)
	  accent      lighter colour for key letters and highlights
	  bpm         speed of the lighting beat pulse
	  keys        number of keys between ESC and ENTER
	  gap         {min, max} empty space between keys, in studs
	  rise        how much higher a key can be than the one before
	  lateral     how far keys can drift sideways
	  checkpoints number of SHIFT checkpoint keys
	  weights     how often each key type appears (bigger = more often)
	              normal / wide / spikes / moving / falling / bounce
	  musicId     optional looping track, "rbxassetid://..." ("" = none)
]]

local Config = require(script.Parent.Config)

local Stages = {}

Stages.List = {
	{
		name = "Neon Start",
		color = Color3.fromRGB(40, 120, 255),
		accent = Color3.fromRGB(150, 220, 255),
		bpm = 120,
		keys = 16,
		gap = { 2, 3.5 },
		rise = 0.8,
		lateral = 2,
		checkpoints = 1,
		weights = { normal = 10, wide = 4, spikes = 1, moving = 0, falling = 0, bounce = 1 },
		musicId = "",
	},
	{
		name = "Bassline",
		color = Color3.fromRGB(200, 50, 255),
		accent = Color3.fromRGB(245, 160, 255),
		bpm = 124,
		keys = 20,
		gap = { 2.5, 4 },
		rise = 1,
		lateral = 2.5,
		checkpoints = 1,
		weights = { normal = 9, wide = 3, spikes = 2, moving = 1, falling = 0, bounce = 1 },
		musicId = "",
	},
	{
		name = "Frostbyte",
		color = Color3.fromRGB(40, 220, 110),
		accent = Color3.fromRGB(170, 255, 200),
		bpm = 128,
		keys = 22,
		gap = { 2.5, 4.5 },
		rise = 1.2,
		lateral = 3,
		checkpoints = 2,
		weights = { normal = 8, wide = 3, spikes = 2, moving = 2, falling = 1, bounce = 1 },
		musicId = "",
	},
	{
		name = "Heatwave",
		color = Color3.fromRGB(255, 120, 30),
		accent = Color3.fromRGB(255, 210, 130),
		bpm = 130,
		keys = 24,
		gap = { 3, 5 },
		rise = 1.3,
		lateral = 3,
		checkpoints = 2,
		weights = { normal = 8, wide = 2, spikes = 3, moving = 2, falling = 2, bounce = 1 },
		musicId = "",
	},
	{
		name = "Skyline",
		color = Color3.fromRGB(150, 70, 255),
		accent = Color3.fromRGB(210, 175, 255),
		bpm = 132,
		keys = 26,
		gap = { 3, 5 },
		rise = 1.5,
		lateral = 3.5,
		checkpoints = 2,
		weights = { normal = 7, wide = 2, spikes = 3, moving = 2, falling = 2, bounce = 2 },
		musicId = "",
	},
	{
		name = "Grip Shift",
		color = Color3.fromRGB(0, 210, 200),
		accent = Color3.fromRGB(160, 255, 245),
		bpm = 136,
		keys = 28,
		gap = { 3, 5.5 },
		rise = 1.5,
		lateral = 3.5,
		checkpoints = 2,
		weights = { normal = 7, wide = 2, spikes = 3, moving = 3, falling = 3, bounce = 2 },
		musicId = "",
	},
	{
		name = "Spring Loaded",
		color = Color3.fromRGB(255, 50, 70),
		accent = Color3.fromRGB(255, 175, 175),
		bpm = 140,
		keys = 30,
		gap = { 3.5, 5.5 },
		rise = 1.6,
		lateral = 4,
		checkpoints = 3,
		weights = { normal = 6, wide = 2, spikes = 4, moving = 3, falling = 3, bounce = 3 },
		musicId = "",
	},
	{
		name = "Afterglow",
		color = Color3.fromRGB(255, 90, 190),
		accent = Color3.fromRGB(255, 195, 235),
		bpm = 140,
		keys = 32,
		gap = { 3.5, 6 },
		rise = 1.8,
		lateral = 4,
		checkpoints = 3,
		weights = { normal = 6, wide = 2, spikes = 4, moving = 3, falling = 4, bounce = 3 },
		musicId = "",
	},
	{
		name = "Orbit",
		color = Color3.fromRGB(90, 90, 255),
		accent = Color3.fromRGB(185, 185, 255),
		bpm = 145,
		keys = 34,
		gap = { 4, 6 },
		rise = 1.8,
		lateral = 4,
		checkpoints = 3,
		weights = { normal = 5, wide = 2, spikes = 4, moving = 4, falling = 4, bounce = 3 },
		musicId = "",
	},
	{
		name = "Overclock",
		color = Color3.fromRGB(190, 255, 40),
		accent = Color3.fromRGB(240, 255, 175),
		bpm = 150,
		keys = 36,
		gap = { 4, 6.5 },
		rise = 2,
		lateral = 4,
		checkpoints = 3,
		weights = { normal = 5, wide = 1, spikes = 5, moving = 4, falling = 4, bounce = 3 },
		musicId = "",
	},
}

Stages.Count = #Stages.List

function Stages.Get(index)
	return Stages.List[index]
end

-- Where a stage's ESC key sits in the world.
function Stages.Origin(index)
	return Vector3.new(0, Config.StageHeight, (index - 1) * Config.StageSpacing)
end

return Stages
