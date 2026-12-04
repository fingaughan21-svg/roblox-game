--[[
	LobbyBuilder
	The neon hub everyone spawns in. Laid out so a new player sees the PLAY
	portal straight ahead, with the fun extras around the edges:

	        [Server board]   [Global board]      [Stage select]
	  [Music              (trampolines)                    PLAY
	   credits]  SPAWN  ───────────────────────────────►  portal
	  [VIP lounge]        (trampolines)
	        [Spin wheel]   [Shop]   [Daily chest]

	Booths use ProximityPrompts with a "Panel" attribute; the client opens that
	menu when the prompt is triggered.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local Stages = require(Shared.Stages)
local Wheel = require(Shared.Wheel)

local StageBuilder = require(script.Parent.StageBuilder)
local makePart = StageBuilder.MakePart
local decorPart = StageBuilder.DecorPart
local addText = StageBuilder.AddText

local LobbyBuilder = {}

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(24, 24, 34)
local GOLD = Color3.fromRGB(255, 200, 40)
local FLOOR_LENGTH = 130 -- along X
local FLOOR_WIDTH = 100 -- along Z

local function prompt(part, actionText, objectText, panel)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = actionText
	p.ObjectText = objectText
	p.HoldDuration = 0
	p.MaxActivationDistance = 14
	p.RequiresLineOfSight = false
	p:SetAttribute("Panel", panel)
	p.Parent = part
	return p
end

-- A board facing the middle of the lobby with a title and 10 text rows.
local function makeBoard(parent, position, face, title, color)
	local board = makePart("Part", {
		Name = title .. "Board",
		Size = Vector3.new(26, 16, 1),
		CFrame = CFrame.new(position),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	decorPart({
		Name = "BoardGlow",
		Size = Vector3.new(27, 17, 0.6),
		CFrame = CFrame.new(position),
		Color = color,
		Material = Enum.Material.Neon,
		Parent = parent,
	})

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Board"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = board

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = gui
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 16)
	padding.PaddingLeft = UDim.new(0, 24)
	padding.PaddingRight = UDim.new(0, 24)
	padding.Parent = gui

	local heading = Instance.new("TextLabel")
	heading.Name = "Title"
	heading.LayoutOrder = 0
	heading.Size = UDim2.new(1, 0, 0, 60)
	heading.BackgroundTransparency = 1
	heading.Font = Enum.Font.GothamBlack
	heading.TextScaled = true
	heading.TextColor3 = color
	heading.Text = title
	heading.Parent = gui

	for i = 1, 10 do
		local row = Instance.new("TextLabel")
		row.Name = "Row" .. i
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0, 36)
		row.BackgroundTransparency = 1
		row.Font = Enum.Font.GothamBold
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = if i <= 3 then GOLD else WHITE
		row.Text = ""
		row.Parent = gui
	end
	return gui
end

local function makeSign(parent, position, face, size, text, color)
	local sign = makePart("Part", {
		Name = "Sign",
		Size = size,
		CFrame = CFrame.new(position),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	addText(sign, face, text, color, 0.15)
	return sign
end

local function makeTrampoline(parent, position, color)
	makePart("Part", {
		Name = "TrampolineBase",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 10, 10),
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
		Parent = parent,
	})
	local pad = makePart("Part", {
		Name = "Trampoline",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 8.6, 8.6),
		CFrame = CFrame.new(position + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanQuery = false,
		Parent = parent,
	})
	CollectionService:AddTag(pad, "BouncePad")
end

local function makeSpinWheel(parent, center)
	-- Decorative wheel; the client spins it slowly. The real spin happens in the menu.
	local model = Instance.new("Model")
	model.Name = "LobbyWheel"
	local hub = makePart("Part", {
		Name = "Hub",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 15, 15),
		CFrame = CFrame.new(center) * CFrame.Angles(0, math.pi / 2, 0),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	for i, prize in Wheel.Prizes do
		local angle = (i - 1) / #Wheel.Prizes * math.pi * 2
		decorPart({
			Name = "Segment",
			Size = Vector3.new(2.2, 6.2, 0.4),
			CFrame = CFrame.new(center + Vector3.new(0, 0, 0.6)) * CFrame.Angles(0, 0, angle) * CFrame.new(0, 3.8, 0),
			Color = prize.color,
			Material = Enum.Material.Neon,
			Parent = model,
		})
	end
	model.PrimaryPart = hub
	model.Parent = parent
	CollectionService:AddTag(model, "LobbyWheel")

	-- Pointer at the top
	makePart("WedgePart", {
		Name = "Pointer",
		Size = Vector3.new(1, 2, 2),
		CFrame = CFrame.new(center + Vector3.new(0, 8.6, 0.8)) * CFrame.Angles(math.pi, 0, 0),
		Color = WHITE,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = parent,
	})
end

-- Returns { spawn, playPortal, killY, serverBoard, globalBoard }
function LobbyBuilder.Build()
	local origin = Config.LobbyOrigin
	local def = Stages.Lobby

	local old = Workspace:FindFirstChild("Lobby")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "Lobby"
	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end)

	-- Floor: one giant key cap
	local floor = makePart("Part", {
		Name = "LobbyFloor",
		Size = Vector3.new(FLOOR_LENGTH, 2, FLOOR_WIDTH),
		CFrame = CFrame.new(origin),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	decorPart({
		Name = "FloorGlow",
		Size = Vector3.new(FLOOR_LENGTH + 1, 0.6, FLOOR_WIDTH + 1),
		CFrame = CFrame.new(origin - Vector3.new(0, 1, 0)),
		Color = def.color,
		Material = Enum.Material.Neon,
		Parent = model,
	})
	local topY = origin.Y + floor.Size.Y / 2
	for x = -FLOOR_LENGTH / 2 + 10, FLOOR_LENGTH / 2 - 10, 20 do
		decorPart({
			Name = "FloorLine",
			Size = Vector3.new(0.3, 0.1, FLOOR_WIDTH - 4),
			CFrame = CFrame.new(origin.X + x, topY + 0.05, origin.Z),
			Color = def.color,
			Material = Enum.Material.Neon,
			Transparency = 0.6,
			Parent = model,
		})
	end
	local function at(x, z, up)
		return Vector3.new(origin.X + x, topY + (up or 0), origin.Z + z)
	end

	-- Spawn
	local spawnPosition = at(-45, 0, 3.2)
	local spawnCFrame = CFrame.lookAt(spawnPosition, spawnPosition + Vector3.xAxis)
	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "LobbySpawn"
	spawnLocation.Anchored = true
	spawnLocation.Size = Vector3.new(8, 1, 8)
	spawnLocation.CFrame = CFrame.new(at(-45, 0, 0.5))
	spawnLocation.Transparency = 1
	spawnLocation.CanCollide = false
	spawnLocation.Neutral = true
	spawnLocation.Duration = 0
	spawnLocation.Parent = model

	-- PLAY portal
	local portalHeight, portalWidth = 22, 18
	local playPortal = makePart("Part", {
		Name = "PlayPortal",
		Size = Vector3.new(1.5, portalHeight, portalWidth),
		CFrame = CFrame.new(at(45, 0, portalHeight / 2)),
		Color = Color3.fromRGB(120, 255, 160),
		Material = Enum.Material.Neon,
		Transparency = 0.5,
		CanCollide = false,
		CanQuery = false,
		Parent = model,
	})
	addText(playPortal, Enum.NormalId.Left, "PLAY  ▶", WHITE, 0.38)
	for _, side in { -1, 1 } do
		decorPart({
			Name = "PortalFrame",
			Size = Vector3.new(2, portalHeight, 2),
			CFrame = CFrame.new(at(45, side * portalWidth / 2, portalHeight / 2)),
			Color = def.accent,
			Material = Enum.Material.Neon,
			Parent = model,
		})
	end
	decorPart({
		Name = "PortalFrame",
		Size = Vector3.new(2, 2, portalWidth + 2),
		CFrame = CFrame.new(at(45, 0, portalHeight)),
		Color = def.accent,
		Material = Enum.Material.Neon,
		Parent = model,
	})

	local title = Instance.new("BillboardGui")
	title.Name = "Title"
	title.Size = UDim2.fromScale(40, 10)
	title.StudsOffsetWorldSpace = Vector3.new(0, portalHeight / 2 + 8, 0)
	title.LightInfluence = 0
	title.MaxDistance = 250
	local titleText = Instance.new("TextLabel")
	titleText.Size = UDim2.fromScale(1, 1)
	titleText.BackgroundTransparency = 1
	titleText.Font = Enum.Font.GothamBlack
	titleText.TextScaled = true
	titleText.Text = "CUBE JUMP"
	titleText.TextColor3 = WHITE
	titleText.TextStrokeColor3 = def.color
	titleText.TextStrokeTransparency = 0
	titleText.Parent = title
	title.Parent = playPortal

	-- Trampolines either side of the walk to the portal
	makeTrampoline(model, at(-15, -24, 0.7), Color3.fromRGB(255, 230, 60))
	makeTrampoline(model, at(5, 26, 0.7), Color3.fromRGB(60, 230, 255))
	makeTrampoline(model, at(20, -22, 0.7), Color3.fromRGB(255, 90, 200))

	-- Leaderboards (right side, facing the middle)
	local serverBoard = makeBoard(model, at(-18, 46, 9), Enum.NormalId.Front, "THIS SERVER", def.accent)
	local globalBoard = makeBoard(model, at(14, 46, 9), Enum.NormalId.Front, "TOP PLAYERS", GOLD)

	-- Stage select terminal
	local terminal = makePart("Part", {
		Name = "StageTerminal",
		Size = Vector3.new(5, 5, 5),
		CFrame = CFrame.new(at(36, 30, 2.5)),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	addText(terminal, Enum.NormalId.Top, "STAGES", def.accent, 0.3)
	prompt(terminal, "Choose a stage", "Stage Select", "Stages")

	-- Booths (left side, facing the middle)
	makeSpinWheel(model, at(-18, -44, 10))
	local wheelStand = makePart("Part", {
		Name = "WheelStand",
		Size = Vector3.new(8, 2.5, 5),
		CFrame = CFrame.new(at(-18, -40, 1.25)),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	addText(wheelStand, Enum.NormalId.Back, "SPIN!", GOLD, 0.2)
	prompt(wheelStand, "Spin the wheel", "Daily Spin", "Spin")

	local shopCounter = makePart("Part", {
		Name = "ShopCounter",
		Size = Vector3.new(14, 4, 4),
		CFrame = CFrame.new(at(6, -42, 2)),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	makeSign(model, at(6, -44, 10), Enum.NormalId.Back, Vector3.new(14, 4, 0.6), "SHOP", Color3.fromRGB(255, 120, 220))
	prompt(shopCounter, "Open shop", "Cube Shop", "Shop")

	local chest = makePart("Part", {
		Name = "DailyChest",
		Size = Vector3.new(6, 4, 4),
		CFrame = CFrame.new(at(26, -40, 2)),
		Color = Color3.fromRGB(120, 70, 30),
		Material = Enum.Material.Wood,
		Parent = model,
	})
	decorPart({
		Name = "ChestTrim",
		Size = Vector3.new(6.2, 0.6, 4.2),
		CFrame = CFrame.new(at(26, -40, 3)),
		Color = GOLD,
		Material = Enum.Material.Neon,
		Parent = model,
	})
	prompt(chest, "Claim reward", "Daily Reward", "Daily")

	-- VIP lounge: glass room only VIPs can walk into (the door is opened on
	-- VIP players' own devices)
	local vipCenter = at(-50, -36, 0)
	for _, wall in {
		{ Vector3.new(0, 6, -10), Vector3.new(20, 12, 0.5) },
		{ Vector3.new(-10, 6, 0), Vector3.new(0.5, 12, 20) },
		{ Vector3.new(10, 6, 0), Vector3.new(0.5, 12, 20) },
		{ Vector3.new(-6, 6, 10), Vector3.new(8, 12, 0.5) },
		{ Vector3.new(6, 6, 10), Vector3.new(8, 12, 0.5) },
		{ Vector3.new(0, 12.25, 0), Vector3.new(20.5, 0.5, 20.5) },
	} do
		makePart("Part", {
			Name = "VipWall",
			Size = wall[2],
			CFrame = CFrame.new(vipCenter + wall[1]),
			Color = GOLD,
			Material = Enum.Material.Glass,
			Transparency = 0.6,
			Parent = model,
		})
	end
	local door = makePart("Part", {
		Name = "VipDoor",
		Size = Vector3.new(4, 12, 0.5),
		CFrame = CFrame.new(vipCenter + Vector3.new(0, 6, 10)),
		Color = GOLD,
		Material = Enum.Material.Neon,
		Transparency = 0.4,
		Parent = model,
	})
	addText(door, Enum.NormalId.Back, "VIP", Color3.new(0, 0, 0), 0.35)
	CollectionService:AddTag(door, "VipDoor")
	makeTrampoline(model, vipCenter + Vector3.new(0, 0.7, -2), GOLD)
	makeSign(model, vipCenter + Vector3.new(0, 14.5, 10.3), Enum.NormalId.Back, Vector3.new(16, 3.5, 0.4), "VIP LOUNGE", GOLD)

	-- Music credits and a reminder to like/favourite
	local credits = { "MUSIC" }
	for _, song in Cosmetics.Music do
		table.insert(credits, song.credit)
	end
	local creditSign = makePart("Part", {
		Name = "MusicCredits",
		Size = Vector3.new(0.6, 8, 26),
		CFrame = CFrame.new(at(-63, 0, 8)),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	addText(creditSign, Enum.NormalId.Right, table.concat(credits, "\n"), def.accent, 0.2)
	makeSign(model, at(45, 20, 4), Enum.NormalId.Left, Vector3.new(0.6, 6, 14), "LIKE + FAVOURITE\nfor new stages!", WHITE)

	-- Corner pillars and floating decor
	for _, corner in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
		decorPart({
			Name = "Pillar",
			Size = Vector3.new(2, 30, 2),
			CFrame = CFrame.new(at(corner[1] * (FLOOR_LENGTH / 2 - 1), corner[2] * (FLOOR_WIDTH / 2 - 1), 15)),
			Color = def.color,
			Material = Enum.Material.Neon,
			Parent = model,
		})
	end
	local rng = Random.new(42)
	for i = 1, 14 do
		local size = rng:NextNumber(8, 24)
		local decor = decorPart({
			Name = "Decor",
			Size = Vector3.new(size, size, size),
			CFrame = CFrame.new(at(rng:NextNumber(-90, 90), (if i % 2 == 0 then 1 else -1) * rng:NextNumber(70, 120), rng:NextNumber(-10, 50)))
				* CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0),
			Color = if i % 2 == 0 then def.color else def.accent,
			Material = Enum.Material.Neon,
			Transparency = 0.75,
			Parent = model,
		})
		CollectionService:AddTag(decor, "Spin")
	end

	model.Parent = Workspace

	local killY = origin.Y - 25
	local infoFolder = ReplicatedStorage:WaitForChild("StageInfo")
	local entry = Instance.new("Configuration")
	entry.Name = "Lobby"
	entry:SetAttribute("KillY", killY)
	entry.Parent = infoFolder

	return {
		spawn = spawnCFrame,
		playPortal = playPortal,
		killY = killY,
		serverBoard = serverBoard,
		globalBoard = globalBoard,
	}
end

return LobbyBuilder
