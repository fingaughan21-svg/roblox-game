--[[
	Stages
	One entry per stage, in play order. The stage builder turns each entry into
	a giant keyboard path when the server starts.

	Fields:
	  name        shown on the HUD and stage list
	  color       main neon colour (key glow, lighting tint)
	  accent      lighter colour for key letters and highlights
	  bpm         speed of the lighting beat pulse
	  keys        number of keys between ESC and ENTER
	  gap         {min, max} empty space between keys, in studs (normal mode)
	  rise        how much higher a key can be than the one before
	  lateral     how far keys can drift sideways
	  checkpoints key numbers that become SHIFT checkpoints
	  weights     how often each key type appears in normal sections
	              normal / wide / spikes / moving / falling / bounce
	  sections    portal sections: { mode = "speed" | "lowgrav" | "mini",
	              start = key number, count = keys in the section }
	              The portal is on key `start`; the exit portal is on key
	              `start + count`. Keep checkpoints outside sections.
	  boss        optional evil cube chase: { speed, headStart, size }
]]

local Config = require(script.Parent.Config)

local Stages = {}

Stages.List = {
	{
		name = "Neon Start",
		color = Color3.fromRGB(40, 110, 255), -- blue
		accent = Color3.fromRGB(150, 210, 255),
		bpm = 120,
		keys = 16,
		gap = { 2, 3.5 },
		rise = 0.8,
		lateral = 2,
		checkpoints = { 8 },
		weights = { normal = 10, wide = 4, spikes = 1, moving = 0, falling = 0, bounce = 1 },
		sections = {},
	},
	{
		name = "Bassline",
		color = Color3.fromRGB(230, 40, 220), -- magenta
		accent = Color3.fromRGB(255, 165, 250),
		bpm = 124,
		keys = 20,
		gap = { 2.5, 4 },
		rise = 1,
		lateral = 2.5,
		checkpoints = { 10 },
		weights = { normal = 9, wide = 3, spikes = 2, moving = 1, falling = 0, bounce = 1 },
		sections = {},
	},
	{
		name = "Frostbyte",
		color = Color3.fromRGB(40, 220, 90), -- green
		accent = Color3.fromRGB(170, 255, 190),
		bpm = 128,
		keys = 22,
		gap = { 2.5, 4.5 },
		rise = 1.2,
		lateral = 3,
		checkpoints = { 8, 16 },
		weights = { normal = 8, wide = 3, spikes = 2, moving = 2, falling = 1, bounce = 1 },
		sections = {},
	},
	{
		name = "Heatwave",
		color = Color3.fromRGB(255, 45, 55), -- red
		accent = Color3.fromRGB(255, 170, 170),
		bpm = 130,
		keys = 24,
		gap = { 3, 5 },
		rise = 1.3,
		lateral = 3,
		checkpoints = { 8, 19 },
		weights = { normal = 8, wide = 2, spikes = 3, moving = 2, falling = 2, bounce = 1 },
		sections = {
			{ mode = "lowgrav", start = 11, count = 5 },
		},
	},
	{
		name = "Skyline",
		color = Color3.fromRGB(255, 130, 20), -- orange
		accent = Color3.fromRGB(255, 205, 140),
		bpm = 132,
		keys = 26,
		gap = { 3, 5 },
		rise = 1.5,
		lateral = 3.5,
		checkpoints = { 7, 20 },
		weights = { normal = 7, wide = 2, spikes = 3, moving = 2, falling = 2, bounce = 2 },
		sections = {
			{ mode = "speed", start = 10, count = 6 },
		},
	},
	{
		name = "Grip Shift",
		color = Color3.fromRGB(255, 225, 30), -- yellow
		accent = Color3.fromRGB(255, 245, 170),
		bpm = 136,
		keys = 28,
		gap = { 3, 5.5 },
		rise = 1.5,
		lateral = 3.5,
		checkpoints = { 7, 21 },
		weights = { normal = 7, wide = 2, spikes = 3, moving = 3, falling = 3, bounce = 2 },
		sections = {
			{ mode = "mini", start = 10, count = 5 },
			{ mode = "speed", start = 23, count = 4 },
		},
	},
	{
		name = "Spring Loaded",
		color = Color3.fromRGB(120, 255, 60), -- green (brighter, lime-leaning)
		accent = Color3.fromRGB(205, 255, 170),
		bpm = 140,
		keys = 30,
		gap = { 3.5, 5.5 },
		rise = 1.6,
		lateral = 4,
		checkpoints = { 9, 22 },
		weights = { normal = 6, wide = 2, spikes = 4, moving = 3, falling = 3, bounce = 3 },
		sections = {
			{ mode = "speed", start = 11, count = 6 },
			{ mode = "lowgrav", start = 24, count = 4 },
		},
	},
	{
		name = "Afterglow",
		color = Color3.fromRGB(90, 200, 255), -- light blue
		accent = Color3.fromRGB(190, 235, 255),
		bpm = 140,
		keys = 32,
		gap = { 3.5, 6 },
		rise = 1.8,
		lateral = 4,
		checkpoints = { 8, 17, 26 },
		weights = { normal = 6, wide = 2, spikes = 4, moving = 3, falling = 4, bounce = 3 },
		sections = {
			{ mode = "mini", start = 10, count = 5 },
			{ mode = "speed", start = 19, count = 5 },
			{ mode = "lowgrav", start = 28, count = 3 },
		},
	},
	{
		name = "Orbit",
		color = Color3.fromRGB(30, 40, 200), -- dark blue
		accent = Color3.fromRGB(150, 160, 255),
		bpm = 145,
		keys = 34,
		gap = { 4, 6 },
		rise = 1.8,
		lateral = 4,
		checkpoints = { 8, 18, 27 },
		weights = { normal = 5, wide = 2, spikes = 4, moving = 4, falling = 4, bounce = 3 },
		sections = {
			{ mode = "lowgrav", start = 10, count = 5 },
			{ mode = "mini", start = 20, count = 5 },
			{ mode = "speed", start = 29, count = 4 },
		},
	},
	{
		name = "Overclock",
		color = Color3.fromRGB(20, 225, 200), -- turquoise
		accent = Color3.fromRGB(160, 255, 240),
		bpm = 150,
		keys = 30,
		-- Boss stage: the keys are kinder so the challenge is keeping pace.
		gap = { 3, 4.5 },
		rise = 1,
		lateral = 3,
		checkpoints = { 10, 20 },
		weights = { normal = 8, wide = 3, spikes = 3, moving = 0, falling = 2, bounce = 1 },
		sections = {
			{ mode = "speed", start = 12, count = 5 },
		},
		boss = {
			speed = 12, -- studs per second (you walk at 16)
			headStart = 35, -- studs behind you when the chase starts or you reset
			size = 14,
		},
	},
}

Stages.Count = #Stages.List

-- The lobby's colours, used for lighting and the HUD while you're there.
Stages.Lobby = {
	name = "Lobby",
	color = Color3.fromRGB(120, 80, 255),
	accent = Color3.fromRGB(200, 180, 255),
	bpm = 110,
}

function Stages.Get(index)
	return Stages.List[index]
end

-- Where a stage's ESC key sits in the world.
function Stages.Origin(index)
	return Vector3.new(0, Config.StageHeight, (index - 1) * Config.StageSpacing)
end

-- Which portal section (if any) a key number is part of.
function Stages.SectionAt(def, keyIndex)
	for _, section in def.sections do
		if keyIndex >= section.start and keyIndex < section.start + section.count then
			return section
		end
	end
	return nil
end

return Stages
