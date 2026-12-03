--[[
	KeyEffects
	The feel of the keyboard, run on each player's own device so it's instant:
	  * keys click down with an ASMR sound when you land on them
	  * SPACE keys launch you upward
	  * spikes and the deck below reset you
	  * coins spin, and hide once you've collected them
	  * background cubes drift
	These are found by CollectionService tags set in StageBuilder.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Sounds = require(script.Parent.Sounds)

local player = Players.LocalPlayer

local KeyEffects = {}

local coins = {} -- [Part] = resting CFrame
local coinsById = {} -- [coinId] = Part
local collected = {} -- [coinId] = stage, coins hidden for this player
local spinners = {} -- [Part] = true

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

-- onHazard is called when the player touches a spike or the deck.
function KeyEffects.Start(onHazard)
	-- Clicky keys
	forEachTagged("Key", function(cap)
		local base = cap:GetAttribute("BaseCFrame") or cap.CFrame
		local busy = false
		return cap.Touched:Connect(function(hit)
			if busy or not isMine(hit) then
				return
			end
			busy = true
			Sounds.Play("KeyClick", 0.9, 1.15)
			TweenService:Create(cap, TweenInfo.new(0.05), { CFrame = base * CFrame.new(0, -0.35, 0) }):Play()
			task.delay(0.1, function()
				TweenService:Create(
					cap,
					TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ CFrame = base }
				):Play()
			end)
			task.delay(0.35, function()
				busy = false
			end)
		end)
	end)

	-- Moving and crumbling keys still click, a little lower
	for _, tag in { "MovingKey", "FallingKey" } do
		forEachTagged(tag, function(cap)
			local last = 0
			return cap.Touched:Connect(function(hit)
				if isMine(hit) and os.clock() - last > 0.5 then
					last = os.clock()
					Sounds.Play("KeyClick", 0.7, 0.85)
				end
			end)
		end)
	end

	-- SPACE keys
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

	-- Background decor
	forEachTagged("Spin", function(part)
		spinners[part] = true
		return function()
			spinners[part] = nil
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for coin, base in coins do
			coin.CFrame = base * CFrame.new(0, math.sin(t * 2 + base.X) * 0.3, 0) * CFrame.Angles(0, t * 2.5, 0)
		end
		for part in spinners do
			part.CFrame *= CFrame.Angles(dt * 0.15, dt * 0.25, 0)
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
