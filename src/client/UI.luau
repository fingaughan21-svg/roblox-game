--[[
	UI
	Everything on screen, built in code so there's nothing to set up in Studio:
	  HUD      stage name (or LOBBY), progress bar (%), run timer and attempt
	           count, coins, the boss warning
	  Buttons  Lobby, Stages, Shop, Spin, Daily, Restart, Skip, Music, Sounds
	  Panels   stage select, shop (cubes / faces / outlines / trails / music /
	           Robux), the spin wheel, daily rewards
	  Popups   toasts, the stage-complete banner, the first-time hint
	The lobby booths open the matching panel through their ProximityPrompts.
	Works on phones too: buttons sit at the middle left, clear of the thumbstick
	and jump button.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local Remotes = require(Shared.Remotes)
local Stages = require(Shared.Stages)
local Util = require(Shared.Util)
local Wheel = require(Shared.Wheel)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)

local player = Players.LocalPlayer
local stageInfoFolder = ReplicatedStorage:WaitForChild("StageInfo")

local UI = {}

local FONT = Enum.Font.GothamBold
local FONT_BLACK = Enum.Font.GothamBlack
local PANEL_BG = Color3.fromRGB(16, 16, 26)
local CARD_BG = Color3.fromRGB(30, 30, 46)
local LOCKED_BG = Color3.fromRGB(60, 60, 80)
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local MUTED = Color3.fromRGB(160, 160, 190)
local COIN_COLOR = Color3.fromRGB(255, 215, 50)
local GOOD = Color3.fromRGB(60, 200, 110)
local BAD = Color3.fromRGB(255, 80, 100)
local GOLD = Color3.fromRGB(255, 190, 40)

-- Small helpers ------------------------------------------------------------
local function new(className, props, children)
	local instance = Instance.new(className)
	for key, value in props or {} do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props and props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

local function corner(radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

local function maxText(size)
	return new("UITextSizeConstraint", { MaxTextSize = size })
end

local function label(props, children)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or WHITE
	if props.TextScaled == nil then
		props.TextScaled = true
	end
	return new("TextLabel", props, children)
end

local function button(props, onClick)
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = true
	props.AutoButtonColor = true
	props.BackgroundColor3 = props.BackgroundColor3 or CARD_BG
	local b = new("TextButton", props, {
		corner(10),
		maxText(22),
		new("UIPadding", {
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		}),
	})
	b.Activated:Connect(function()
		Sounds.Play("KeyDown", 1.25, 1.35)
		onClick()
	end)
	return b
end

local function clearCards(container)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function tween(instance, seconds, props, style)
	local t = TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), props)
	t:Play()
	return t
end

-- Screen ------------------------------------------------------------------
local gui
local hud = {}
local panels = {}
local openPanel = nil
local attempt = 1
local frozenTime = nil -- shows the finishing time until the next run starts
local accent = Stages.List[1].color

local function closePanels()
	for _, panel in panels do
		panel.frame.Visible = false
	end
	openPanel = nil
end

local function togglePanel(name)
	local panel = panels[name]
	if openPanel == panel then
		closePanels()
		return
	end
	closePanels()
	panel.frame.Visible = true
	openPanel = panel
	panel.refresh()
end

local function makePanel(name, title)
	local frame = new("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.7, 0.72),
		BackgroundColor3 = PANEL_BG,
		BackgroundTransparency = 0.04,
		Visible = false,
		ZIndex = 5,
		Parent = gui,
	}, {
		corner(16),
		new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(80, 80, 120) }),
		new("UISizeConstraint", { MaxSize = Vector2.new(760, 520) }),
	})
	label({
		Text = title,
		Font = FONT_BLACK,
		Size = UDim2.new(1, -80, 0, 36),
		Position = UDim2.fromOffset(18, 12),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
		Parent = frame,
	})
	button({
		Text = "X",
		Size = UDim2.fromOffset(40, 40),
		Position = UDim2.new(1, -52, 0, 10),
		BackgroundColor3 = BAD,
		ZIndex = 5,
		Parent = frame,
	}, closePanels)
	local body = new("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 60),
		Size = UDim2.new(1, -32, 1, -74),
		ZIndex = 5,
		Parent = frame,
	})
	local panel = { frame = frame, body = body, refresh = function() end }
	panels[name] = panel
	return panel
end

local function makeGrid(parent, cellSize)
	local scroll = new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ZIndex = 5,
		Parent = parent,
	}, {
		new("UIGridLayout", {
			CellSize = cellSize,
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }),
	})
	return scroll
end

-- Toasts ------------------------------------------------------------------
local toastHolder
local toastOrder = 0

function UI.Toast(message, kind)
	local color = WHITE
	if kind == "checkpoint" then
		color = accent:Lerp(WHITE, 0.3)
		Sounds.Play("Checkpoint", 1.2, 1.2)
	elseif kind == "coins" then
		color = COIN_COLOR
	elseif kind == "error" then
		color = BAD
	end
	toastOrder += 1
	local toast = label({
		Text = message,
		TextColor3 = color,
		Size = UDim2.fromOffset(380, 32),
		BackgroundColor3 = PANEL_BG,
		BackgroundTransparency = 0.15,
		LayoutOrder = toastOrder,
		Parent = toastHolder,
	}, {
		corner(8),
		maxText(20),
		new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }),
	})
	task.delay(2.6, function()
		tween(toast, 0.4, { TextTransparency = 1, BackgroundTransparency = 1 })
		task.wait(0.45)
		toast:Destroy()
	end)
end

-- Floating "+2" near the coin counter
function UI.CoinPop(amount)
	local pop = label({
		Text = "+" .. amount,
		TextColor3 = COIN_COLOR,
		Font = FONT_BLACK,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 52),
		Size = UDim2.fromOffset(80, 26),
		Parent = gui,
	}, { new("UIStroke", { Thickness = 1.5, Color = BLACK }) })
	tween(pop, 0.8, { Position = UDim2.new(1, -20, 0, 90), TextTransparency = 1 })
	task.delay(0.85, function()
		pop:Destroy()
	end)
end

function UI.Flash()
	hud.flash.BackgroundTransparency = 0.55
	tween(hud.flash, 0.35, { BackgroundTransparency = 1 })
end

function UI.SetAttempt(n)
	attempt = n
end

-- HUD ---------------------------------------------------------------------
local function updateStageHeader()
	local inLobby = player:GetAttribute("InLobby") == true
	local stage = player:GetAttribute("Stage") or 1
	local def = if inLobby then Stages.Lobby else Stages.Get(stage)
	if not def then
		return
	end
	accent = def.color
	if inLobby then
		hud.stageName.Text = "LOBBY"
	else
		hud.stageName.Text = ("STAGE %d  ·  %s"):format(stage, string.upper(def.name))
	end
	hud.stageStroke.Color = def.color:Lerp(BLACK, 0.3)
	hud.barFill.BackgroundColor3 = def.color
	hud.barStroke.Color = def.accent
	hud.barBack.Visible = not inLobby
	hud.timer.Visible = not inLobby
	hud.lobbyButton.Visible = not inLobby
end

local function buildHud()
	hud.top = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(0.46, 0, 0, 76),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { new("UISizeConstraint", { MinSize = Vector2.new(260, 0), MaxSize = Vector2.new(520, 76) }) })

	hud.stageStroke = new("UIStroke", { Thickness = 2, Color = BLACK })
	hud.stageName = label({
		Text = "STAGE 1",
		Font = FONT_BLACK,
		Size = UDim2.new(1, 0, 0, 26),
		Parent = hud.top,
	}, { hud.stageStroke })

	hud.barStroke = new("UIStroke", { Thickness = 2, Color = WHITE })
	local barBack = new("Frame", {
		Name = "ProgressBar",
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundColor3 = Color3.fromRGB(14, 14, 22),
		BackgroundTransparency = 0.15,
		Parent = hud.top,
	}, { corner(9), hud.barStroke })
	hud.barBack = barBack
	hud.barFill = new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = accent,
		Parent = barBack,
	}, { corner(9) })
	hud.percent = label({
		Text = "0%",
		Font = FONT_BLACK,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = barBack,
	}, { new("UIStroke", { Thickness = 1.5, Color = BLACK }) })

	hud.timer = label({
		Text = "0:00.00",
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.new(1, 0, 0, 20),
		Parent = hud.top,
	}, { new("UIStroke", { Thickness = 1, Color = BLACK }) })

	hud.boss = label({
		Text = "",
		Font = FONT_BLACK,
		TextColor3 = BAD,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 86),
		Size = UDim2.fromOffset(420, 34),
		Visible = false,
		Parent = gui,
	}, { new("UIStroke", { Thickness = 2, Color = BLACK }) })

	-- Coins (top right)
	local coinBox = new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 6),
		Size = UDim2.fromOffset(150, 40),
		BackgroundColor3 = PANEL_BG,
		BackgroundTransparency = 0.2,
		Parent = gui,
	}, { corner(20) })
	new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = COIN_COLOR,
		Parent = coinBox,
	}, { corner(12), new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(150, 110, 0) }) })
	hud.coins = label({
		Text = "0",
		Font = FONT_BLACK,
		TextColor3 = COIN_COLOR,
		Position = UDim2.fromOffset(40, 6),
		Size = UDim2.new(1, -50, 1, -12),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = coinBox,
	})
	hud.friendBonus = label({
		Text = "Friend bonus +20%",
		TextColor3 = GOOD,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 50),
		Size = UDim2.fromOffset(150, 18),
		Visible = false,
		Parent = gui,
	}, { new("UIStroke", { Thickness = 1, Color = BLACK }) })
	hud.friendBonus.Text = ("Friend bonus +%d%%"):format(math.floor(Config.Rewards.FriendBonus * 100))

	-- Side buttons (middle left)
	local BUTTON_H = 34
	local side = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.47, 0),
		Size = UDim2.fromOffset(118, 9 * (BUTTON_H + 6)),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local function sideButton(order, text, color, onClick)
		return button({
			Text = text,
			LayoutOrder = order,
			Size = UDim2.fromOffset(118, BUTTON_H),
			BackgroundColor3 = color,
			Parent = side,
		}, onClick)
	end
	local function badge(parent)
		return label({
			Text = "!",
			Font = FONT_BLACK,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -2, 0, 2),
			Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = BAD,
			BackgroundTransparency = 0,
			Visible = false,
			ZIndex = 3,
			Parent = parent,
		}, { corner(11) })
	end

	hud.lobbyButton = sideButton(1, "Lobby", Color3.fromRGB(120, 80, 255), function()
		closePanels()
		Remotes.RequestLobby:FireServer()
	end)
	sideButton(2, "Stages", Color3.fromRGB(50, 90, 200), function()
		togglePanel("Stages")
	end)
	sideButton(3, "Shop", Color3.fromRGB(200, 60, 160), function()
		togglePanel("Shop")
	end)
	hud.spinButton = sideButton(4, "Spin", Color3.fromRGB(230, 120, 30), function()
		togglePanel("Spin")
	end)
	hud.spinBadge = badge(hud.spinButton)
	hud.dailyButton = sideButton(5, "Daily", Color3.fromRGB(40, 160, 90), function()
		togglePanel("Daily")
	end)
	hud.dailyBadge = badge(hud.dailyButton)
	sideButton(6, "Restart", Color3.fromRGB(70, 70, 100), function()
		Remotes.RequestRestart:FireServer()
	end)
	hud.skipButton = sideButton(7, "Skip Stage", GOLD, function()
		if Config.Products.SkipStage ~= 0 then
			MarketplaceService:PromptProductPurchase(player, Config.Products.SkipStage)
		end
	end)
	hud.skipButton.Visible = false
	hud.musicButton = sideButton(8, "Music: On", Color3.fromRGB(50, 50, 70), function()
		local on = not Sounds.musicOn
		Sounds.SetMusicOn(on)
		hud.musicButton.Text = if on then "Music: On" else "Music: Off"
	end)
	hud.soundButton = sideButton(9, "Sounds: On", Color3.fromRGB(50, 50, 70), function()
		local on = not Sounds.effectsOn
		Sounds.SetEffects(on)
		hud.soundButton.Text = if on then "Sounds: On" else "Sounds: Off"
	end)

	toastHolder = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 92),
		Size = UDim2.fromOffset(380, 220),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		new("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	hud.hint = label({
		Text = "",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.new(0.6, 0, 0, 34),
		BackgroundColor3 = PANEL_BG,
		BackgroundTransparency = 0.25,
		Visible = false,
		Parent = gui,
	}, { corner(10), maxText(24), new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })

	hud.flash = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		ZIndex = 20,
		Active = false,
		Parent = gui,
	})
end

-- Stage select --------------------------------------------------------------
local function buildStagesPanel()
	local panel = makePanel("Stages", "STAGES")
	local grid = makeGrid(panel.body, UDim2.fromOffset(160, 96))
	panel.refresh = function()
		local data = State.data
		if not data then
			return
		end
		clearCards(grid)
		for i, def in Stages.List do
			local unlocked = i <= data.highestStage
			local key = tostring(i)
			local best = data.bestTimes[key]
			local status
			if not unlocked then
				status = "LOCKED"
			elseif best then
				status = "Best " .. Util.FormatTime(best)
			elseif (data.stageClears[key] or 0) > 0 then
				status = "Cleared"
			else
				status = "Not cleared yet"
			end

			local card = new("TextButton", {
				LayoutOrder = i,
				Text = "",
				AutoButtonColor = unlocked,
				BackgroundColor3 = if i == data.currentStage then def.color:Lerp(CARD_BG, 0.7) else CARD_BG,
				ZIndex = 5,
				Parent = grid,
			}, {
				corner(12),
				new("UIStroke", { Thickness = 2, Color = if unlocked then def.color else LOCKED_BG }),
			})
			label({
				Text = "STAGE " .. i,
				TextColor3 = if unlocked then def.accent else MUTED,
				Position = UDim2.new(0, 10, 0, 8),
				Size = UDim2.new(1, -20, 0, 20),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
				Parent = card,
			})
			label({
				Text = string.upper(def.name),
				Font = FONT_BLACK,
				TextColor3 = if unlocked then WHITE else MUTED,
				Position = UDim2.new(0, 10, 0, 30),
				Size = UDim2.new(1, -20, 0, 28),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
				Parent = card,
			})
			label({
				Text = status,
				TextColor3 = MUTED,
				Position = UDim2.new(0, 10, 0, 64),
				Size = UDim2.new(1, -20, 0, 20),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
				Parent = card,
			})
			if unlocked then
				card.Activated:Connect(function()
					Sounds.Play("KeyDown", 1.25, 1.35)
					Remotes.RequestStage:FireServer(i)
					closePanels()
				end)
			end
		end
	end
end

-- Shop ----------------------------------------------------------------------
local prices = {} -- [id] = Robux price text, filled in as they load

local function robuxPrice(id, infoType, onLoaded)
	if prices[id] then
		return prices[id]
	end
	prices[id] = "..."
	task.spawn(function()
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, infoType)
		prices[id] = if ok and info and info.PriceInRobux then ("R$ %d"):format(info.PriceInRobux) else "Buy"
		onLoaded()
	end)
	return prices[id]
end

local function promptPass(passId, name)
	if passId ~= 0 then
		MarketplaceService:PromptGamePassPurchase(player, passId)
	else
		UI.Toast(name .. " isn't available yet.", "error")
	end
end

local function promptVip()
	promptPass(Config.GamePasses.VIP, "VIP")
end

-- The Robux tab. `pass` entries are game passes, the rest developer products.
-- `spins` entries are hidden where Roblox restricts paid random items.
local ROBUX_ITEMS = {
	{ key = "SkipStage", title = "Skip Stage", desc = "Stuck? Go straight to the next stage." },
	{ key = "Spins1", title = "1 Wheel Spin", desc = "One extra spin of the prize wheel. Odds are in the Spin menu.", spins = true },
	{ key = "Spins5", title = "5 Wheel Spins", desc = "Five extra spins of the prize wheel. Odds are in the Spin menu.", spins = true },
	{ key = "CoinsSmall", title = "250 Coins", desc = "Enough for a new cube colour." },
	{ key = "CoinsLarge", title = "1,500 Coins", desc = "Best value. Unlocks the Prism cube." },
	{ key = "GravityCoil", title = "Gravity Coil", desc = "Float higher while it's held. Coil runs don't count for best times.", pass = true, owned = "hasCoil" },
	{ key = "VIP", title = "VIP Pass", desc = "2x coins forever, plus VIP Gold cube and VIP trail.", pass = true, owned = "vip" },
}

-- Draws a cosmetic's preview into a card.
local function drawPreview(item, data, parent)
	local cubeItem = Cosmetics.Equipped(data.equipped, "color")
	local preview = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(60, 60),
		BackgroundColor3 = item.color or WHITE,
		ZIndex = 5,
		Parent = parent,
	}, { corner(8) })
	local stroke = new("UIStroke", { Thickness = 3, Color = BLACK, Parent = preview })

	if item.slot == "trail" then
		stroke:Destroy()
		preview.Size = UDim2.fromOffset(100, 22)
		preview.Position = UDim2.new(0.5, 0, 0, 30)
		if item.rainbow then
			new("UIGradient", { Color = Cosmetics.Sequence(Cosmetics.RainbowColors), Parent = preview })
		elseif item.colors then
			new("UIGradient", { Color = Cosmetics.Sequence(item.colors), Parent = preview })
		elseif item.matchCube then
			preview.BackgroundColor3 = cubeItem.color
		else
			preview.BackgroundTransparency = 0.85
		end
	elseif item.slot == "face" or item.slot == "outline" then
		-- Shown on the player's current cube colour
		preview.BackgroundColor3 = cubeItem.color
		if item.slot == "outline" then
			stroke.Color = item.color
		end
		local face = if item.slot == "face" then item else Cosmetics.Equipped(data.equipped, "face")
		for _, rect in face.rects do
			new("Frame", {
				Position = UDim2.fromScale(rect[1], rect[2]),
				Size = UDim2.fromScale(rect[3], rect[4]),
				Rotation = rect[5] or 0,
				BackgroundColor3 = BLACK,
				BorderSizePixel = 0,
				ZIndex = 6,
				Parent = preview,
			})
		end
	elseif item.slot == "music" then
		stroke:Destroy()
		preview.BackgroundColor3 = accent
		label({ Text = "♪", Font = FONT_BLACK, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = preview })
	else
		if item.rainbow then
			new("UIGradient", { Color = Cosmetics.Sequence(Cosmetics.RainbowColors), Parent = preview })
		elseif item.animate then
			new("UIGradient", { Color = Cosmetics.Sequence(item.animate), Rotation = 45, Parent = preview })
		end
		preview.BackgroundTransparency = item.transparency or 0
	end
	return preview
end

local function buildShopPanel()
	local panel = makePanel("Shop", "SHOP")
	local tab = "color"

	local tabs = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 38),
		ZIndex = 5,
		Parent = panel.body,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local holder = new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 46),
		Size = UDim2.new(1, 0, 1, -46),
		ZIndex = 5,
		Parent = panel.body,
	})
	local grid = makeGrid(holder, UDim2.fromOffset(140, 160))
	local layout = grid:FindFirstChildOfClass("UIGridLayout")

	local tabList = {}
	for _, slotInfo in Cosmetics.Slots do
		table.insert(tabList, { slotInfo.slot, slotInfo.label, slotInfo.list })
	end
	table.insert(tabList, { "robux", "Robux" })

	local tabButtons = {}
	for order, entry in tabList do
		tabButtons[entry[1]] = button({
			Text = entry[2],
			LayoutOrder = order,
			Size = UDim2.new(1 / #tabList, -6, 1, 0),
			ZIndex = 5,
			Parent = tabs,
		}, function()
			tab = entry[1]
			panel.refresh()
		end)
	end

	local function card(order)
		return new("Frame", { LayoutOrder = order, BackgroundColor3 = CARD_BG, ZIndex = 5, Parent = grid }, { corner(12) })
	end

	local function refreshIfOpen()
		if openPanel == panel then
			panel.refresh()
		end
	end

	local function cosmeticCard(item, data, order)
		local owned = if item.vip then data.vip else (Cosmetics.IsFree(item) or data.owned[item.id] == true)
		local equipped = Cosmetics.Equipped(data.equipped, item.slot).id == item.id
		local c = card(order)
		drawPreview(item, data, c)

		label({
			Text = item.name,
			Position = UDim2.new(0, 6, 0, 80),
			Size = UDim2.new(1, -12, 0, 24),
			ZIndex = 5,
			Parent = c,
		}, { maxText(18) })
		if item.slot == "music" and item.credit then
			label({
				Text = item.credit,
				TextColor3 = MUTED,
				TextWrapped = true,
				Position = UDim2.new(0, 6, 0, 102),
				Size = UDim2.new(1, -12, 0, 14),
				ZIndex = 5,
				Parent = c,
			}, { maxText(11) })
		end

		local text, color, action
		if equipped then
			text, color, action = "Equipped", LOCKED_BG, nil
		elseif owned then
			text, color = "Equip", GOOD
			action = function()
				Remotes.EquipCosmetic:FireServer(item.id)
			end
		elseif item.vip then
			text, color, action = "VIP only", GOLD, promptVip
		elseif item.wheel then
			text, color, action = "Spin wheel prize", Color3.fromRGB(230, 120, 30), function()
				togglePanel("Spin")
			end
		elseif item.robux then
			local productId = Config.CosmeticProducts[item.id] or 0
			if productId == 0 then
				text, color, action = "Coming soon", LOCKED_BG, nil
			else
				text = robuxPrice(productId, Enum.InfoType.Product, refreshIfOpen)
				color = GOOD
				action = function()
					MarketplaceService:PromptProductPurchase(player, productId)
				end
			end
		else
			text = ("%d coins"):format(item.price)
			color = if data.coins >= item.price then Color3.fromRGB(230, 140, 30) else LOCKED_BG
			action = function()
				Remotes.BuyCosmetic:FireServer(item.id)
			end
		end
		button({
			Text = text,
			BackgroundColor3 = color,
			Position = UDim2.new(0, 8, 1, -44),
			Size = UDim2.new(1, -16, 0, 36),
			ZIndex = 5,
			Parent = c,
		}, action or function() end)
		if item.robux and not owned then
			label({
				Text = "R$",
				Font = FONT_BLACK,
				TextColor3 = GOOD,
				Position = UDim2.fromOffset(6, 6),
				Size = UDim2.fromOffset(28, 18),
				ZIndex = 6,
				Parent = c,
			})
		end
	end

	local function robuxCard(entry, data, order)
		local id = if entry.pass then Config.GamePasses[entry.key] else Config.Products[entry.key]
		local c = card(order)
		label({
			Text = entry.title,
			Font = FONT_BLACK,
			TextColor3 = if entry.pass then GOLD else WHITE,
			Position = UDim2.new(0, 8, 0, 10),
			Size = UDim2.new(1, -16, 0, 26),
			ZIndex = 5,
			Parent = c,
		})
		label({
			Text = entry.desc,
			TextColor3 = MUTED,
			TextWrapped = true,
			Position = UDim2.new(0, 8, 0, 40),
			Size = UDim2.new(1, -16, 0, 62),
			ZIndex = 5,
			Parent = c,
		}, { maxText(15) })

		local text, action = "Coming soon", nil
		if entry.owned and data[entry.owned] then
			text = "Owned"
		elseif id ~= 0 then
			if entry.key == "SkipStage" and (data.currentStage >= Stages.Count or player:GetAttribute("InLobby")) then
				text = "Play a stage first"
			else
				text = robuxPrice(id, if entry.pass then Enum.InfoType.GamePass else Enum.InfoType.Product, refreshIfOpen)
				action = function()
					if entry.pass then
						promptPass(id, entry.title)
					else
						MarketplaceService:PromptProductPurchase(player, id)
					end
				end
			end
		end
		button({
			Text = text,
			BackgroundColor3 = if action then GOOD else LOCKED_BG,
			Position = UDim2.new(0, 8, 1, -44),
			Size = UDim2.new(1, -16, 0, 36),
			ZIndex = 5,
			Parent = c,
		}, action or function() end)
	end

	panel.refresh = function()
		local data = State.data
		if not data then
			return
		end
		for key, b in tabButtons do
			b.BackgroundColor3 = if key == tab then accent else CARD_BG
		end
		clearCards(grid)
		if tab == "robux" then
			layout.CellSize = UDim2.fromOffset(170, 170)
			local restricted = player:GetAttribute("PaidRandomRestricted") ~= false
			for order, entry in ROBUX_ITEMS do
				if not (entry.spins and restricted) then
					robuxCard(entry, data, order)
				end
			end
		else
			layout.CellSize = UDim2.fromOffset(140, 160)
			for _, entry in tabList do
				if entry[1] == tab then
					for order, item in entry[3] do
						cosmeticCard(item, data, order)
					end
				end
			end
		end
	end
end

-- Spin wheel ----------------------------------------------------------------
local function buildSpinPanel()
	local panel = makePanel("Spin", "PRIZE WHEEL")
	local prizes = Wheel.Prizes
	local count = #prizes
	local segmentAngle = 360 / count
	local spinning = false
	local rotation = 0

	-- The wheel (left half)
	local wheelHolder = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0.55, 0, 1, 0),
		ZIndex = 5,
		Parent = panel.body,
	})
	local wheel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.92, 0.92),
		BackgroundColor3 = Color3.fromRGB(10, 10, 18),
		ZIndex = 5,
		Parent = wheelHolder,
	}, {
		new("UIAspectRatioConstraint", { AspectRatio = 1 }),
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		new("UIStroke", { Thickness = 4, Color = WHITE }),
	})
	-- Each prize is a coloured spoke with its label, pointing out from the centre.
	for i, prize in prizes do
		local angle = (i - 1) * segmentAngle
		-- A full-size frame rotated about the wheel's centre; the coloured
		-- segment hangs from its top edge, so it points outward at `angle`.
		local spoke = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Rotation = angle,
			ZIndex = 5,
			Parent = wheel,
		})
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.04),
			Size = UDim2.fromScale(0.2, 0.4),
			BackgroundColor3 = prize.color,
			ZIndex = 5,
			Parent = spoke,
		}, {
			corner(8),
			label({
				Text = prize.label,
				Font = FONT_BLACK,
				Position = UDim2.fromScale(0.05, 0.06),
				Size = UDim2.fromScale(0.9, 0.3),
				ZIndex = 6,
			}, { new("UIStroke", { Thickness = 1.5, Color = BLACK }) }),
		})
	end
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.16, 0.16),
		BackgroundColor3 = WHITE,
		ZIndex = 7,
		Parent = wheel,
	}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	-- Pointer at the top
	label({
		Text = "▼",
		Font = FONT_BLACK,
		TextColor3 = WHITE,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(40, 34),
		ZIndex = 8,
		Parent = wheelHolder,
	}, { new("UIStroke", { Thickness = 2, Color = BLACK }) })

	-- Info (right half)
	local info = new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.57, 0),
		Size = UDim2.fromScale(0.43, 1),
		ZIndex = 5,
		Parent = panel.body,
	})
	local spinsText = label({
		Text = "",
		Font = FONT_BLACK,
		Size = UDim2.new(1, 0, 0, 28),
		ZIndex = 5,
		Parent = info,
	}, { maxText(22) })
	local spinButton = button({
		Text = "SPIN!",
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = GOOD,
		ZIndex = 5,
		Parent = info,
	}, function()
		local data = State.data
		if spinning or not data then
			return
		end
		if data.freeSpin or data.spins > 0 then
			spinning = true
			Remotes.SpinWheel:FireServer()
			-- If the server doesn't answer, let them try again.
			task.delay(6, function()
				spinning = false
			end)
		elseif player:GetAttribute("PaidRandomRestricted") == false and Config.Products.Spins1 ~= 0 then
			MarketplaceService:PromptProductPurchase(player, Config.Products.Spins1)
		else
			UI.Toast("Your free spin comes back tomorrow!", "error")
		end
	end)
	label({
		Text = "Chances:",
		TextColor3 = MUTED,
		Position = UDim2.fromOffset(0, 88),
		Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
		Parent = info,
	}, { maxText(16) })
	local odds = new("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 110),
		Size = UDim2.new(1, 0, 1, -110),
		ZIndex = 5,
		Parent = info,
	}, { new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }) })
	for i, prize in prizes do
		label({
			Text = ("%s  ·  %s"):format(Wheel.Describe(prize), Wheel.OddsText(prize)),
			TextColor3 = prize.color:Lerp(WHITE, 0.35),
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 18),
			ZIndex = 5,
			Parent = odds,
		}, { maxText(15) })
	end

	panel.refresh = function()
		local data = State.data
		if not data then
			return
		end
		local parts = {}
		if data.freeSpin then
			table.insert(parts, "Free spin ready!")
		end
		if data.spins > 0 then
			table.insert(parts, ("%d spin%s"):format(data.spins, if data.spins == 1 then "" else "s"))
		end
		if #parts == 0 then
			spinsText.Text = "Next free spin tomorrow"
			local canBuy = player:GetAttribute("PaidRandomRestricted") == false and Config.Products.Spins1 ~= 0
			spinButton.Text = if canBuy then "Buy a spin" else "Come back tomorrow"
			spinButton.BackgroundColor3 = if canBuy then GOLD else LOCKED_BG
		else
			spinsText.Text = table.concat(parts, "  +  ")
			spinButton.Text = if spinning then "Spinning..." else "SPIN!"
			spinButton.BackgroundColor3 = GOOD
		end
	end

	-- The server picks the prize; this just animates the wheel to land on it.
	function UI.PlaySpin(index, message)
		spinning = true
		if openPanel ~= panel then
			togglePanel("Spin")
		end
		panel.refresh()
		-- Prize i sits at (i-1)*segmentAngle clockwise from the top, so turn the
		-- wheel back by that much, plus several full turns.
		local target = -((index - 1) * segmentAngle) + (math.random() - 0.5) * segmentAngle * 0.6
		local current = rotation % 360
		local turn = (target - current) % 360
		local finalRotation = rotation + 360 * 5 + turn
		local value = new("NumberValue", { Value = rotation })
		local lastTick = math.floor((rotation + segmentAngle / 2) / segmentAngle)
		value.Changed:Connect(function(r)
			wheel.Rotation = r
			local tick = math.floor((r + segmentAngle / 2) / segmentAngle)
			if tick ~= lastTick then
				lastTick = tick
				Sounds.Play("WheelTick", 1.1, 1.2)
			end
		end)
		local t = TweenService:Create(value, TweenInfo.new(4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Value = finalRotation })
		t:Play()
		t.Completed:Once(function()
			value:Destroy()
			rotation = finalRotation
			spinning = false
			Sounds.Play("StageComplete", 1.1, 1.1)
			UI.Toast(message, "coins")
			if openPanel == panel then
				panel.refresh()
			end
		end)
	end
end

-- Daily rewards ------------------------------------------------------------
local function buildDailyPanel()
	local panel = makePanel("Daily", "DAILY REWARDS")
	local row = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 110),
		ZIndex = 5,
		Parent = panel.body,
	}, {
		new("UIGridLayout", {
			CellSize = UDim2.new(1 / 7, -8, 1, 0),
			CellPadding = UDim2.fromOffset(8, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local streakText = label({
		Text = "",
		Position = UDim2.fromOffset(0, 124),
		Size = UDim2.new(1, 0, 0, 26),
		ZIndex = 5,
		Parent = panel.body,
	}, { maxText(22) })
	label({
		Text = ("Come back each day for bigger rewards. You can miss %d day without losing your streak."):format(
			Config.DailyGraceDays
		),
		TextColor3 = MUTED,
		TextWrapped = true,
		Position = UDim2.fromOffset(0, 154),
		Size = UDim2.new(1, 0, 0, 40),
		ZIndex = 5,
		Parent = panel.body,
	}, { maxText(16) })
	local claim = button({
		Text = "Claim",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 206),
		Size = UDim2.fromOffset(260, 48),
		BackgroundColor3 = GOOD,
		ZIndex = 5,
		Parent = panel.body,
	}, function()
		local data = State.data
		if data and data.daily.canClaim then
			Remotes.ClaimDaily:FireServer()
		end
	end)

	local syncedAt = os.clock()
	State.Changed:Connect(function()
		syncedAt = os.clock()
	end)

	panel.refresh = function()
		local data = State.data
		if not data then
			return
		end
		local daily = data.daily
		clearCards(row)
		for day, reward in Config.DailyRewards do
			local isNext = day == daily.nextSlot
			local tile = new("Frame", {
				LayoutOrder = day,
				BackgroundColor3 = if isNext and daily.canClaim then GOOD:Lerp(CARD_BG, 0.4) else CARD_BG,
				ZIndex = 5,
				Parent = row,
			}, {
				corner(10),
				new("UIStroke", { Thickness = 2, Color = if isNext then GOOD else LOCKED_BG }),
			})
			label({
				Text = "Day " .. day,
				TextColor3 = MUTED,
				Position = UDim2.new(0, 4, 0, 8),
				Size = UDim2.new(1, -8, 0, 20),
				ZIndex = 5,
				Parent = tile,
			})
			label({
				Text = tostring(reward),
				Font = FONT_BLACK,
				TextColor3 = COIN_COLOR,
				Position = UDim2.new(0, 4, 0, 38),
				Size = UDim2.new(1, -8, 0, 36),
				ZIndex = 5,
				Parent = tile,
			})
		end
		streakText.Text = if daily.streak > 0 then ("Streak: %d day%s"):format(daily.streak, if daily.streak == 1 then "" else "s") else "Start your streak today!"
		if daily.canClaim then
			claim.Text = ("Claim %d coins"):format(daily.nextReward)
			claim.BackgroundColor3 = GOOD
		else
			local left = daily.secondsToReset - (os.clock() - syncedAt)
			claim.Text = "Next reward in " .. Util.FormatCountdown(left)
			claim.BackgroundColor3 = LOCKED_BG
		end
	end

	-- Keep the countdown ticking while the panel is open
	task.spawn(function()
		while true do
			task.wait(1)
			if openPanel == panel then
				panel.refresh()
			end
		end
	end)
end

-- Stage complete banner ------------------------------------------------------
function UI.ShowStageComplete(result)
	local def = Stages.Get(result.stage)
	if result.time then
		frozenTime = result.time
	end
	Sounds.Play("StageComplete", 0.9, 0.9)

	local banner = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(460, 210),
		BackgroundColor3 = PANEL_BG,
		BackgroundTransparency = 0.08,
		ZIndex = 10,
		Parent = gui,
	}, {
		corner(18),
		new("UIStroke", { Thickness = 3, Color = def.color }),
		new("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local scale = new("UIScale", { Scale = 0.6, Parent = banner })
	tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)

	local function line(order, text, color, height, font)
		label({
			Text = text,
			TextColor3 = color or WHITE,
			Font = font or FONT,
			LayoutOrder = order,
			Size = UDim2.new(1, -30, 0, height),
			ZIndex = 10,
			Parent = banner,
		})
	end

	line(1, if result.skipped then "STAGE SKIPPED" else "STAGE COMPLETE!", def.accent, 40, FONT_BLACK)
	if result.time then
		local timeText = "Time " .. Util.FormatTime(result.time)
		if result.newBest then
			timeText ..= "   NEW BEST!"
		elseif result.best then
			timeText ..= "   (best " .. Util.FormatTime(result.best) .. ")"
		end
		line(2, timeText, if result.newBest then GOOD else WHITE, 24)
	end
	if result.reward then
		line(3, ("+%d coins"):format(result.reward), COIN_COLOR, 26, FONT_BLACK)
	end
	if result.nextStage then
		line(4, "Next up: " .. Stages.Get(result.nextStage).name, MUTED, 22)
	else
		line(4, "You've beaten every stage! More are on the way.", MUTED, 22)
	end
	local data = State.data
	if data then
		local nextItem = Cosmetics.NextUnlock(data.owned)
		if nextItem and nextItem.price > data.coins then
			line(5, ("%d more coins to unlock %s"):format(nextItem.price - data.coins, nextItem.name), MUTED, 18)
		elseif nextItem then
			line(5, ("You can afford %s in the Shop!"):format(nextItem.name), GOOD, 18)
		end
	end

	task.delay(2.8, function()
		tween(scale, 0.25, { Scale = 0 })
		task.wait(0.3)
		banner:Destroy()
	end)
end

function UI.SetBossStatus(text)
	hud.boss.Visible = text ~= nil
	hud.boss.Text = text or ""
end

function UI.ShowHint(text, seconds)
	hud.hint.Text = text
	hud.hint.Visible = true
	task.delay(seconds or 8, function()
		if hud.hint.Text == text then
			hud.hint.Visible = false
		end
	end)
end

-- Updates ------------------------------------------------------------------
local function onStateChanged()
	local data = State.data
	if not data then
		return
	end
	hud.coins.Text = tostring(data.coins)
	hud.dailyBadge.Visible = data.daily.canClaim
	hud.spinBadge.Visible = data.freeSpin
	hud.skipButton.Visible = Config.Products.SkipStage ~= 0
		and data.currentStage == data.highestStage
		and data.currentStage < Stages.Count
		and not player:GetAttribute("InLobby")
	if openPanel then
		openPanel.refresh()
	end
end

local function everyFrame()
	local stage = player:GetAttribute("Stage")
	local info = stage and stageInfoFolder:FindFirstChild(tostring(stage))
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if info and hrp and not player:GetAttribute("InLobby") then
		local startX, endX = info:GetAttribute("StartX"), info:GetAttribute("EndX")
		local progress = math.clamp((hrp.Position.X - startX) / (endX - startX), 0, 1)
		hud.barFill.Size = UDim2.fromScale(progress, 1)
		hud.percent.Text = ("%d%%"):format(math.floor(progress * 100))
	end

	local runStart = player:GetAttribute("RunStart")
	if runStart then
		local elapsed = frozenTime or (Workspace:GetServerTimeNow() - runStart)
		hud.timer.Text = ("%s    Attempt %d"):format(Util.FormatTime(elapsed), attempt)
		hud.timer.TextColor3 = if player:GetAttribute("RunValid") then WHITE else MUTED
	end
	hud.friendBonus.Visible = player:GetAttribute("FriendBonus") == true
end

function UI.Start()
	gui = new("ScreenGui", {
		Name = "CubeJumpUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})
	buildHud()
	buildStagesPanel()
	buildShopPanel()
	buildDailyPanel()
	buildSpinPanel()

	-- Lobby booths: walk up and press the prompt to open that menu
	ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
		local name = prompt:GetAttribute("Panel")
		if who == player and name and panels[name] and openPanel ~= panels[name] then
			togglePanel(name)
		end
	end)

	updateStageHeader()
	player:GetAttributeChangedSignal("Stage"):Connect(updateStageHeader)
	player:GetAttributeChangedSignal("InLobby"):Connect(function()
		updateStageHeader()
		onStateChanged()
	end)
	player:GetAttributeChangedSignal("RunStart"):Connect(function()
		frozenTime = nil
	end)
	State.Changed:Connect(onStateChanged)
	onStateChanged()
	RunService.RenderStepped:Connect(everyFrame)
end

return UI
