--[[
	StageBuilder
	Builds every stage from Stages.luau when the server starts: a path of giant
	keyboard keys from ESC to ENTER, floating over a backlit keyboard deck.

	Key types:
	  normal    a 1x1 letter key that presses down and clicks while you stand on it
	  wide      TAB / CAPS / CTRL-sized keys: easy landings
	  spikes    a long key with black spikes you must jump over (touching = reset)
	  moving    rises and falls on a loop
	  falling   crumbles a moment after you land on it, then comes back
	  bounce    SPACE key that launches you up to a higher key
	  tunnel    long key with a low roof that only mini cubes fit under
	  SHIFT     checkpoint
	  ENTER     finish

	Portal sections (see Stages.luau) change how the keys are spaced:
	  speed     faster running, so gaps are longer and flatter
	  lowgrav   floaty jumps, so gaps are long and keys climb high
	  mini      tiny cube, so the path is a row of low tunnels

	Layouts are random but seeded by stage number, so every server builds the
	same stages. CollectionService tags are how other scripts find the parts.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Stages = require(Shared.Stages)

local StageBuilder = {}

local KEY = 6 -- one keyboard unit, in studs
local KEY_THICKNESS = 1.6
local CAP_COLOR = Color3.fromRGB(24, 24, 34)
local SPIKE_COLOR = Color3.fromRGB(12, 12, 16)
local FALLING_GLOW = Color3.fromRGB(255, 170, 60)
local BOUNCE_COLOR = Color3.fromRGB(255, 230, 60)
local COIN_COLOR = Color3.fromRGB(255, 215, 50)
local WHITE = Color3.new(1, 1, 1)

local LETTERS = string.split("QWERTYUIOPASDFGHJKLZXCVBNM", "")
local WIDE_LABELS = { "TAB", "CAPS", "CTRL", "ALT", "FN", "DEL", "HOME", "END" }
local TYPE_ORDER = { "normal", "wide", "spikes", "moving", "falling", "bounce" }
local LENGTHS = {
	normal = KEY,
	wide = KEY * 2,
	spikes = KEY * 3,
	moving = KEY,
	falling = KEY,
	bounce = KEY * 1.4,
	checkpoint = KEY * 2,
	tunnel = KEY * 3.5,
	portal = KEY * 2.5,
}

-- How each portal mode changes the spacing between keys.
local MODE_RULES = {
	speed = {
		gap = { 5, 8 },
		rise = { -0.8, 0.8 },
		lateral = 2,
		weights = { normal = 6, wide = 2, spikes = 3 },
	},
	lowgrav = {
		gap = { 7, 12 },
		rise = { -2, 5 },
		lateral = 3,
		weights = { normal = 6, wide = 2, spikes = 2 },
	},
	mini = {
		gap = { 2, 3.5 },
		rise = { 0, 0 },
		lateral = 0,
	},
}

local PORTALS = {
	speed = { color = Color3.fromRGB(255, 170, 40), text = ">>", exit = "normalspeed" },
	normalspeed = { color = Color3.fromRGB(80, 200, 255), text = ">" },
	lowgrav = { color = Color3.fromRGB(90, 130, 255), text = "LOW G", exit = "normalgrav" },
	normalgrav = { color = Color3.fromRGB(255, 220, 80), text = "G" },
	mini = { color = Color3.fromRGB(255, 90, 200), text = "MINI", exit = "big" },
	big = { color = Color3.fromRGB(120, 255, 120), text = "BIG" },
}

-- The path runs along +X. Keys are turned so the letters on top face a
-- player running along the path. (So a key's length is its Size.Z.)
local FACE_PATH = CFrame.Angles(0, -math.pi / 2, 0)

local function makePart(className, props)
	local part = Instance.new(className)
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	local parent = props.Parent
	props.Parent = nil
	for key, value in props do
		part[key] = value
	end
	part.Parent = parent
	return part
end

local function decorPart(props)
	props.CanCollide = false
	props.CanTouch = false
	props.CanQuery = false
	props.CastShadow = false
	return makePart("Part", props)
end

local function addText(part, face, text, color, padding)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Label"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.MaxDistance = 300

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = gui

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(padding or 0.22, 0)
	pad.PaddingBottom = UDim.new(padding or 0.22, 0)
	pad.PaddingLeft = UDim.new(0.15, 0)
	pad.PaddingRight = UDim.new(0.15, 0)
	pad.Parent = label

	gui.Parent = part
	return gui
end

-- A key cap with a neon glow underneath. `length` runs along the path.
local function makeKey(parent, def, center, length, width, text, name)
	local cap = makePart("Part", {
		Name = name,
		Size = Vector3.new(width, KEY_THICKNESS, length),
		CFrame = CFrame.new(center) * FACE_PATH,
		Color = CAP_COLOR,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	local glow = makePart("Part", {
		Name = "Glow",
		Anchored = false,
		Massless = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
		Size = Vector3.new(width + 0.5, 0.4, length + 0.5),
		CFrame = cap.CFrame * CFrame.new(0, -KEY_THICKNESS / 2 - 0.1, 0),
		Color = def.color,
		Material = Enum.Material.Neon,
		Parent = cap,
	})
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = cap
	weld.Part1 = glow
	weld.Parent = glow
	if text and text ~= "" then
		addText(cap, Enum.NormalId.Top, text, def.accent)
	end
	cap:SetAttribute("BaseCFrame", cap.CFrame)
	return cap
end

local function topOf(cap)
	return cap.Position + Vector3.new(0, cap.Size.Y / 2, 0)
end

local function farEdgeX(cap)
	return cap.Position.X + cap.Size.Z / 2
end

-- A spawn point standing on top of a key, facing down the path.
local function standOn(cap)
	local position = topOf(cap) + Vector3.new(0, 3.2, 0)
	return CFrame.lookAt(position, position + Vector3.xAxis)
end

local function makeCoin(parent, stageIndex, coinId, position)
	local coin = makePart("Part", {
		Name = "Coin",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 2.4, 2.4),
		CFrame = CFrame.new(position),
		Color = COIN_COLOR,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = parent,
	})
	coin:SetAttribute("CoinId", coinId)
	coin:SetAttribute("Stage", stageIndex)
	CollectionService:AddTag(coin, "Coin")
	return coin
end

-- A triangular ridge of black spikes across the key at world position ridgeX.
-- The stage's Spikes model has a white Highlight, which draws the glowing outline.
local function makeSpikeRidge(spikesModel, ridgeX, baseY, z, width)
	local height, depth = 2.4, 1.3
	for _, side in { -1, 1 } do
		local wedge = makePart("WedgePart", {
			Name = "Spike",
			Size = Vector3.new(width, height, depth),
			-- side -1: slope faces the oncoming player; side 1: slope faces away
			CFrame = CFrame.new(ridgeX + side * depth / 2, baseY + height / 2, z)
				* CFrame.Angles(0, if side == -1 then math.pi / 2 else -math.pi / 2, 0),
			Color = SPIKE_COLOR,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			CanQuery = false,
			Parent = spikesModel,
		})
		CollectionService:AddTag(wedge, "Hazard")
	end
end

local function makePortal(parent, cap, mode)
	local style = PORTALS[mode]
	local top = topOf(cap)
	-- At the far end of the key, so you can't land past it: you have to go
	-- through to carry on.
	local x = farEdgeX(cap) - 2.5
	local z = cap.Position.Z
	local height = 30
	local width = cap.Size.X + 10

	local plane = makePart("Part", {
		Name = "Portal",
		Size = Vector3.new(1, height, width),
		CFrame = CFrame.new(x, top.Y - 1 + height / 2, z),
		Color = style.color,
		Material = Enum.Material.Neon,
		Transparency = 0.7,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = parent,
	})
	plane:SetAttribute("Mode", mode)
	CollectionService:AddTag(plane, "Portal")
	addText(plane, Enum.NormalId.Left, style.text, WHITE, 0.35)

	for _, side in { -1, 1 } do
		decorPart({
			Name = "PortalFrame",
			Size = Vector3.new(1.6, height, 1.6),
			CFrame = CFrame.new(x, top.Y - 1 + height / 2, z + side * width / 2),
			Color = style.color,
			Material = Enum.Material.Neon,
			Parent = parent,
		})
	end
	decorPart({
		Name = "PortalFrame",
		Size = Vector3.new(1.6, 1.6, width + 1.6),
		CFrame = CFrame.new(x, top.Y - 1 + height, z),
		Color = style.color,
		Material = Enum.Material.Neon,
		Parent = parent,
	})
	return plane
end

-- A low roof over the middle of a long key. Only a mini cube fits under it,
-- and it's too tall to jump over.
local function makeTunnelRoof(parent, def, cap)
	local top = topOf(cap)
	local clearance = 3.4
	local roofHeight = 14
	local length = cap.Size.Z - 8 -- 4 studs open at each end, so you can jump freely
	local width = cap.Size.X + 4
	makePart("Part", {
		Name = "TunnelRoof",
		Size = Vector3.new(length, roofHeight, width),
		CFrame = CFrame.new(cap.Position.X, top.Y + clearance + roofHeight / 2, cap.Position.Z),
		Color = CAP_COLOR,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	decorPart({
		Name = "TunnelGlow",
		Size = Vector3.new(length + 0.2, 0.3, width + 0.2),
		CFrame = CFrame.new(cap.Position.X, top.Y + clearance + 0.15, cap.Position.Z),
		Color = def.color,
		Material = Enum.Material.Neon,
		Parent = parent,
	})
end

local function makeDeck(parent, def, origin, length)
	-- The dark keyboard deck far below the keys. Touching it resets you.
	local deckWidth = 70
	local centerX = origin.X + length / 2
	local deckY = origin.Y - 16
	local deck = makePart("Part", {
		Name = "KeyboardDeck",
		Size = Vector3.new(length + 80, 1, deckWidth),
		CFrame = CFrame.new(centerX, deckY, origin.Z),
		Color = Color3.fromRGB(10, 10, 16),
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	CollectionService:AddTag(deck, "Hazard")

	local startX = centerX - (length + 80) / 2
	for x = startX, startX + length + 80, 16 do
		decorPart({
			Name = "GridLine",
			Size = Vector3.new(0.35, 0.1, deckWidth),
			CFrame = CFrame.new(x, deckY + 0.55, origin.Z),
			Color = def.color,
			Material = Enum.Material.Neon,
			Transparency = 0.5,
			Parent = parent,
		})
	end
	for offset = -deckWidth / 2 + 7, deckWidth / 2 - 7, 14 do
		decorPart({
			Name = "GridLine",
			Size = Vector3.new(length + 80, 0.1, 0.35),
			CFrame = CFrame.new(centerX, deckY + 0.55, origin.Z + offset),
			Color = def.color,
			Material = Enum.Material.Neon,
			Transparency = 0.5,
			Parent = parent,
		})
	end
end

local function makeDecor(parent, def, rng, origin, length)
	-- Big translucent neon cubes drifting either side of the path.
	for i = 1, 12 do
		local size = rng:NextNumber(6, 22)
		local side = if rng:NextInteger(0, 1) == 0 then -1 else 1
		local position = Vector3.new(
			origin.X + rng:NextNumber(-20, length + 20),
			origin.Y + rng:NextNumber(-8, 45),
			origin.Z + side * rng:NextNumber(55, 100)
		)
		local decor = decorPart({
			Name = "Decor",
			Size = Vector3.new(size, size, size),
			CFrame = CFrame.new(position)
				* CFrame.Angles(rng:NextNumber(0, math.pi), rng:NextNumber(0, math.pi), rng:NextNumber(0, math.pi)),
			Color = if i % 2 == 0 then def.color else def.accent,
			Material = Enum.Material.Neon,
			Transparency = 0.75,
			Parent = parent,
		})
		CollectionService:AddTag(decor, "Spin")
	end
end

local function makeSign(cap, index, def)
	local gui = Instance.new("BillboardGui")
	gui.Name = "StageSign"
	gui.Size = UDim2.fromScale(26, 7)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 11, 0)
	gui.MaxDistance = 160
	gui.LightInfluence = 0

	local number = Instance.new("TextLabel")
	number.Size = UDim2.fromScale(1, 0.4)
	number.BackgroundTransparency = 1
	number.Text = if def.boss then "STAGE " .. index .. "  ·  BOSS" else "STAGE " .. index
	number.TextColor3 = def.accent
	number.Font = Enum.Font.GothamBlack
	number.TextScaled = true
	number.Parent = gui

	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromScale(1, 0.6)
	name.Position = UDim2.fromScale(0, 0.4)
	name.BackgroundTransparency = 1
	name.Text = string.upper(def.name)
	name.TextColor3 = WHITE
	name.Font = Enum.Font.GothamBlack
	name.TextScaled = true
	name.TextStrokeTransparency = 0.3
	name.TextStrokeColor3 = def.color
	name.Parent = gui

	gui.Parent = cap
end

local function makeFinishArch(parent, cap, def)
	local top = topOf(cap)
	local halfWidth = cap.Size.X / 2
	for _, side in { -1, 1 } do
		decorPart({
			Name = "ArchPillar",
			Size = Vector3.new(1.2, 14, 1.2),
			CFrame = CFrame.new(top + Vector3.new(0, 7, side * (halfWidth - 1))),
			Color = def.accent,
			Material = Enum.Material.Neon,
			Parent = parent,
		})
	end
	decorPart({
		Name = "ArchTop",
		Size = Vector3.new(1.2, 1.2, halfWidth * 2),
		CFrame = CFrame.new(top + Vector3.new(0, 14, 0)),
		Color = def.accent,
		Material = Enum.Material.Neon,
		Parent = parent,
	})
end

local function pickType(rng, weights)
	local total = 0
	for _, kind in TYPE_ORDER do
		total += weights[kind] or 0
	end
	local roll = rng:NextNumber(0, total)
	for _, kind in TYPE_ORDER do
		roll -= weights[kind] or 0
		if roll <= 0 then
			return kind
		end
	end
	return "normal"
end

-- The movement mode a player is in after passing key `index` ("normal" outside sections).
local function modeAfter(def, index)
	local section = Stages.SectionAt(def, index)
	return if section then section.mode else "normal"
end

-- What kind of key goes at `index`, and which portal (if any) sits on it.
local function plan(def, index, rng, previous)
	for _, section in def.sections do
		if index == section.start then
			return "portal", section.mode
		elseif index == section.start + section.count then
			return "portal", PORTALS[section.mode].exit
		elseif index > section.start and index < section.start + section.count then
			if section.mode == "mini" then
				return "tunnel"
			end
			return pickType(rng, MODE_RULES[section.mode].weights)
		end
	end
	if index <= 2 then
		return "normal" -- always an easy first couple of hops
	end
	if table.find(def.checkpoints, index) then
		return "checkpoint"
	end
	local kind = pickType(rng, def.weights)
	if previous == "bounce" and (kind == "bounce" or kind == "moving") then
		kind = "normal"
	end
	-- No bounce right before a portal: you'd fly over it
	local nextSection = Stages.SectionAt(def, index + 1)
	if kind == "bounce" and (nextSection and nextSection.start == index + 1) then
		kind = "normal"
	end
	return kind
end

local function buildStage(index, def, container, infoFolder)
	local origin = Stages.Origin(index)
	local rng = Random.new(index * 7919)

	local model = Instance.new("Model")
	model.Name = string.format("Stage%02d", index)
	model:SetAttribute("Stage", index)
	pcall(function()
		-- Stream the whole stage in at once so players never land on missing keys.
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end)

	local spikes = Instance.new("Model")
	spikes.Name = "Spikes"
	spikes.Parent = model
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = WHITE
	outline.OutlineTransparency = 0
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = spikes

	local info = {
		index = index,
		checkpoints = {},
		checkpointParts = {},
		coinParts = {},
		fallingParts = {},
		scalePortals = {},
	}

	-- ESC: the start pad
	local startCap = makeKey(model, def, origin, 16, 16, "ESC", "StartKey")
	makeSign(startCap, index, def)
	info.spawn = standOn(startCap)

	local frontX = origin.X + 8 -- far edge of the last key placed
	local y = origin.Y
	local z = origin.Z
	local previous = "start"
	local letterIndex = rng:NextInteger(1, #LETTERS)
	local coinCount = 0

	local function nextLetter()
		letterIndex = letterIndex % #LETTERS + 1
		return LETTERS[letterIndex]
	end

	local function addCoin(position)
		coinCount += 1
		local coin = makeCoin(model, index, string.format("s%d_c%d", index, coinCount), position)
		table.insert(info.coinParts, coin)
	end

	for i = 1, def.keys do
		local kind, portalMode = plan(def, i, rng, previous)
		local mode = modeAfter(def, i - 1) -- how the player is moving as they jump to this key
		local rules = MODE_RULES[mode]

		local gap, rise, lateral
		if rules then
			gap = rng:NextNumber(rules.gap[1], rules.gap[2])
			rise = rng:NextNumber(rules.rise[1], rules.rise[2])
			lateral = rules.lateral
		elseif previous == "bounce" then
			-- You launch from the near edge of SPACE, so its length already
			-- counts towards the jump distance.
			gap = rng:NextNumber(1.5, 3.5)
			rise = rng:NextNumber(3, 5)
			lateral = def.lateral
		else
			gap = rng:NextNumber(def.gap[1], def.gap[2])
			rise = rng:NextNumber(-1.5, def.rise)
			if rise > 0 then
				gap -= rise * 0.6 -- jumping up covers less distance
			end
			if previous == "moving" or previous == "falling" then
				gap = math.min(gap, def.gap[1] + 1)
			end
			lateral = def.lateral
		end
		gap = math.max(gap, 1.5)
		y = math.clamp(y + rise, origin.Y - 4, origin.Y + 30)
		z = math.clamp(z + rng:NextNumber(-lateral, lateral), origin.Z - 14, origin.Z + 14)

		local length = LENGTHS[kind]
		local width = if kind == "checkpoint" or kind == "portal" then KEY * 2 else KEY
		local centerX = frontX + gap + length / 2
		local center = Vector3.new(centerX, y, z)
		local coinChance = if mode == "lowgrav" then 0.6 else 0.3
		local coinHeight = if mode == "lowgrav" then 8 else 2.5

		if kind == "normal" then
			local cap = makeKey(model, def, center, length, width, nextLetter(), "Key")
			CollectionService:AddTag(cap, "Key")
			if rng:NextNumber() < coinChance then
				addCoin(topOf(cap) + Vector3.new(0, coinHeight, 0))
			end
		elseif kind == "wide" then
			local cap = makeKey(model, def, center, length, width, WIDE_LABELS[rng:NextInteger(1, #WIDE_LABELS)], "WideKey")
			CollectionService:AddTag(cap, "Key")
			if rng:NextNumber() < coinChance + 0.1 then
				addCoin(topOf(cap) + Vector3.new(0, coinHeight, 0))
			end
		elseif kind == "spikes" then
			local cap = makeKey(model, def, center, length, width, "", "SpikeKey")
			local top = topOf(cap)
			if index >= 5 and mode == "normal" and rng:NextNumber() < 0.5 then
				makeSpikeRidge(spikes, centerX - 1.6, top.Y, z, width - 0.2)
				makeSpikeRidge(spikes, centerX + 1.6, top.Y, z, width - 0.2)
			else
				makeSpikeRidge(spikes, centerX, top.Y, z, width - 0.2)
			end
			addCoin(top + Vector3.new(0, 6, 0)) -- reward for a clean jump
		elseif kind == "moving" then
			local cap = makeKey(model, def, center, length, width, nextLetter(), "MovingKey")
			cap.Glow.Color = def.accent
			CollectionService:AddTag(cap, "MovingKey")
			local tween = TweenService:Create(
				cap,
				TweenInfo.new(rng:NextNumber(1.4, 2.2), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ CFrame = cap.CFrame + Vector3.new(0, 3.5, 0) }
			)
			task.delay(rng:NextNumber(0, 1.5), function()
				tween:Play()
			end)
		elseif kind == "falling" then
			local cap = makeKey(model, def, center, length, width, nextLetter(), "FallingKey")
			cap.Glow.Color = FALLING_GLOW
			CollectionService:AddTag(cap, "FallingKey")
			table.insert(info.fallingParts, cap)
		elseif kind == "bounce" then
			local cap = makeKey(model, def, center, length, width, "SPACE", "SpaceKey")
			local pad = makePart("Part", {
				Name = "BouncePad",
				Size = Vector3.new(width - 1, 0.3, length - 1),
				CFrame = cap.CFrame * CFrame.new(0, KEY_THICKNESS / 2 + 0.15, 0),
				Color = BOUNCE_COLOR,
				Material = Enum.Material.Neon,
				Transparency = 0.35,
				CanCollide = false,
				CanQuery = false,
				Parent = model,
			})
			CollectionService:AddTag(pad, "BouncePad")
		elseif kind == "tunnel" then
			local cap = makeKey(model, def, center, length, width, "", "TunnelKey")
			CollectionService:AddTag(cap, "Key")
			makeTunnelRoof(model, def, cap)
		elseif kind == "portal" then
			local cap = makeKey(model, def, center, length, width, "", "PortalKey")
			CollectionService:AddTag(cap, "Key")
			local portal = makePortal(model, cap, portalMode)
			if portalMode == "mini" or portalMode == "big" then
				table.insert(info.scalePortals, portal) -- size changes happen on the server
			end
		elseif kind == "checkpoint" then
			local cap = makeKey(model, def, center, length, width, "SHIFT", "CheckpointKey")
			CollectionService:AddTag(cap, "Key")
			local checkpointIndex = #info.checkpoints + 1
			cap:SetAttribute("Stage", index)
			cap:SetAttribute("Checkpoint", checkpointIndex)
			CollectionService:AddTag(cap, "Checkpoint")
			decorPart({
				Name = "CheckpointBeam",
				Size = Vector3.new(0.8, 12, 0.8),
				CFrame = CFrame.new(topOf(cap) + Vector3.new(0, 6, width / 2 - 0.6)),
				Color = def.accent,
				Material = Enum.Material.Neon,
				Transparency = 0.3,
				Parent = model,
			})
			info.checkpoints[checkpointIndex] = standOn(cap)
			info.checkpointParts[checkpointIndex] = cap
		end

		frontX = centerX + length / 2
		previous = kind
	end

	-- ENTER: the finish
	local finishGap = if previous == "bounce" then 3 else def.gap[1]
	local finishCenter = Vector3.new(frontX + finishGap + 9, y, z)
	local finishCap = makeKey(model, def, finishCenter, 18, 18, "ENTER", "FinishKey")
	finishCap:SetAttribute("Stage", index)
	CollectionService:AddTag(finishCap, "Finish")
	makeFinishArch(model, finishCap, def)
	info.finishPart = finishCap

	local length = finishCenter.X - origin.X
	makeDeck(model, def, origin, length)
	makeDecor(model, def, rng, origin, length)

	info.startX = origin.X
	info.endX = finishCenter.X
	info.killY = origin.Y - Config.KillDepth
	info.coinCount = coinCount
	info.model = model

	-- Facts the client needs (progress bar, fall detection, boss) that must be
	-- available even when the stage isn't streamed in.
	local entry = Instance.new("Configuration")
	entry.Name = tostring(index)
	entry:SetAttribute("StartX", info.startX)
	entry:SetAttribute("EndX", info.endX)
	entry:SetAttribute("KillY", info.killY)
	entry:SetAttribute("CoinCount", coinCount)
	if def.boss then
		entry:SetAttribute("BossSpeed", def.boss.speed)
		entry:SetAttribute("BossHeadStart", def.boss.headStart)
		entry:SetAttribute("BossSize", def.boss.size)
	end
	entry.Parent = infoFolder

	model.Parent = container
	return info
end

-- Builds every stage and returns a list of stage info tables.
function StageBuilder.BuildAll()
	local container = Workspace:FindFirstChild("Stages")
	if container then
		container:Destroy()
	end
	container = Instance.new("Folder")
	container.Name = "Stages"
	container.Parent = Workspace

	local infoFolder = ReplicatedStorage:FindFirstChild("StageInfo")
	if infoFolder then
		infoFolder:Destroy()
	end
	infoFolder = Instance.new("Folder")
	infoFolder.Name = "StageInfo"

	local all = {}
	for index, def in Stages.List do
		for _, section in def.sections do
			assert(section.start + section.count <= def.keys, ("Stage %d: a section runs past the last key"):format(index))
		end
		all[index] = buildStage(index, def, container, infoFolder)
	end
	infoFolder.Parent = ReplicatedStorage
	return all
end

-- Shared look for other builders (the lobby).
StageBuilder.MakeKey = makeKey
StageBuilder.MakePart = makePart
StageBuilder.DecorPart = decorPart
StageBuilder.AddText = addText
StageBuilder.TopOf = topOf

return StageBuilder
