--[[
	KeyEffects
	The feel of the keyboard, run on each player's own device so it's instant:
	  * the key you're standing on stays pressed down: a click when you land,
	    a softer click when you step off (like a real mechanical keyboard)
	  * SPACE keys and trampolines launch you upward
	  * spikes and the deck below reset you
	  * portals switch speed / gravity (see Modes.luau) with a whoosh
	  * coins spin, and hide once you've collected them
	  * background cubes drift, the lobby wheel turns, VIPs can open the VIP door
	These are found by CollectionService tags set by the builders.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Sounds = require(script.Parent.Sounds)

local player = Players.LocalPlayer

local KeyEffects = {}

local PRESS_DEPTH = 0.4

local coins = {} -- [Part] = resting CFrame
local coinsById = {} -- [coinId] = Part
local collected = {} -- [coinId] = stage, coins hidden for this player
local spinners = {} -- [Part] = true
local wheels = {} -- [Model] = true
local vipDoors = {} -- [Part] = true

local pressedKey = nil -- the key cap currently held down

local function isMine(hit)
	local character = player.Character
	return character ~= nil and hit:IsDescendantOf(character)
end

-- Runs setup(instance) for every tagged instance, now and as they stream in.
-- setup can return a connection or function to clean up when it streams out.
local function forEachTagged(tag, setup)
	local cleanups = {}
	local function added(instance)
		if cleanups[instance] then
			return
		end
		cleanups[instance] = setup(instance) or true
	end
	local function removed(instance)
		local cleanup = cleanups[instance]
		cleanups[instance] = nil
		if typeof(cleanup) == "RBXScriptConnection" then
			cleanup:Disconnect()
		elseif type(cleanup) == "function" then
			cleanup()
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(added)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(removed)
	for _, instance in CollectionService:GetTagged(tag) do
		task.spawn(added, instance)
	end
end

local function setCoinVisible(coin, visible)
	coin.Transparency = if visible then 0 else 1
end

-- Key pressing --------------------------------------------------------------
local function press(cap)
	local base = cap:GetAttribute("BaseCFrame")
	if base then
		TweenService:Create(cap, TweenInfo.new(0.05), { CFrame = base * CFrame.new(0, -PRESS_DEPTH, 0) }):Play()
	end
	Sounds.Play("KeyDown", 0.92, 1.12)
end

local function release(cap)
	local base = cap:GetAttribute("BaseCFrame")
	if base and cap.Parent then
		TweenService:Create(
			cap,
			TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ CFrame = base }
		):Play()
	end
	Sounds.Play("KeyUp", 0.95, 1.1)
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

-- Finds the key (if any) directly under the player each frame.
local function updatePressedKey()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local standingOn = nil
	if hrp and humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
		local filter = {}
		for _, name in { "Stages", "Lobby" } do
			local folder = Workspace:FindFirstChild(name)
			if folder then
				table.insert(filter, folder)
			end
		end
		rayParams.FilterDescendantsInstances = filter
		local reach = humanoid.HipHeight + hrp.Size.Y / 2 + 2
		local result = Workspace:Raycast(hrp.Position, Vector3.new(0, -reach, 0), rayParams)
		local part = result and result.Instance
		if part then
			if CollectionService:HasTag(part, "Key") then
				standingOn = part
			elseif CollectionService:HasTag(part, "MovingKey") or CollectionService:HasTag(part, "FallingKey") then
				standingOn = part -- clicks, but doesn't move (the server moves these)
			end
		end
	end

	if standingOn ~= pressedKey then
		if pressedKey then
			if CollectionService:HasTag(pressedKey, "Key") then
				release(pressedKey)
			else
				Sounds.Play("KeyUp", 0.75, 0.85)
			end
		end
		if standingOn then
			if CollectionService:HasTag(standingOn, "Key") then
				press(standingOn)
			else
				Sounds.Play("KeyDown", 0.7, 0.85)
			end
		end
		pressedKey = standingOn
	end
end

-- Start ----------------------------------------------------------------------
-- onHazard() is called when the player touches a spike or the deck.
-- onPortal(mode) is called when the player goes through a portal.
function KeyEffects.Start(onHazard, onPortal)
	-- SPACE keys and trampolines
	forEachTagged("BouncePad", function(pad)
		local last = 0
		return pad.Touched:Connect(function(hit)
			if not isMine(hit) or os.clock() - last < 0.4 then
				return
			end
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not hrp or not humanoid then
				return
			end
			last = os.clock()
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			local velocity = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = Vector3.new(velocity.X, Config.BouncePower, velocity.Z)
			Sounds.Play("Bounce", 1.1, 1.3)
		end)
	end)

	-- Spikes and the deck
	forEachTagged("Hazard", function(part)
		return part.Touched:Connect(function(hit)
			if isMine(hit) then
				onHazard()
			end
		end)
	end)

	-- Portals (the mini portal's resize is done by the server)
	forEachTagged("Portal", function(portal)
		local last = 0
		return portal.Touched:Connect(function(hit)
			if not isMine(hit) or os.clock() - last < 0.5 then
				return
			end
			last = os.clock()
			Sounds.Play("Portal", 0.95, 1.05)
			onPortal(portal:GetAttribute("Mode"))
		end)
	end)

	-- Coins
	forEachTagged("Coin", function(coin)
		local coinId = coin:GetAttribute("CoinId")
		coins[coin] = coin.CFrame
		coinsById[coinId] = coin
		setCoinVisible(coin, collected[coinId] == nil)
		return function()
			coins[coin] = nil
			if coinsById[coinId] == coin then
				coinsById[coinId] = nil
			end
		end
	end)

	-- Decor
	forEachTagged("Spin", function(part)
		spinners[part] = true
		return function()
			spinners[part] = nil
		end
	end)
	forEachTagged("LobbyWheel", function(model)
		wheels[model] = true
		return function()
			wheels[model] = nil
		end
	end)

	-- VIP door: solid for everyone except VIPs, on their own device only
	local function refreshVipDoors()
		local isVip = player:GetAttribute("VIP") == true
		for door in vipDoors do
			door.CanCollide = not isVip
			door.Transparency = if isVip then 0.75 else 0.4
		end
	end
	forEachTagged("VipDoor", function(door)
		vipDoors[door] = true
		refreshVipDoors()
		return function()
			vipDoors[door] = nil
		end
	end)
	player:GetAttributeChangedSignal("VIP"):Connect(refreshVipDoors)

	RunService.RenderStepped:Connect(function(dt)
		updatePressedKey()
		local t = os.clock()
		for coin, base in coins do
			coin.CFrame = base * CFrame.new(0, math.sin(t * 2 + base.X) * 0.3, 0) * CFrame.Angles(0, t * 2.5, 0)
		end
		for part in spinners do
			part.CFrame *= CFrame.Angles(dt * 0.15, dt * 0.25, 0)
		end
		for model in wheels do
			if model.PrimaryPart then
				model:PivotTo(model:GetPivot() * CFrame.Angles(dt * 0.6, 0, 0))
			end
		end
	end)
end

function KeyEffects.CoinCollected(coinId, stage)
	collected[coinId] = stage
	local coin = coinsById[coinId]
	if coin then
		setCoinVisible(coin, false)
	end
	Sounds.Play("Coin", 1, 1.2)
end

function KeyEffects.ResetCoins(stage)
	for coinId, coinStage in collected do
		if coinStage == stage then
			collected[coinId] = nil
			local coin = coinsById[coinId]
			if coin then
				setCoinVisible(coin, true)
			end
		end
	end
end

return KeyEffects
