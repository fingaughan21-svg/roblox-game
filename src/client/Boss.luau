--[[
	Boss
	The final stage's chase: an evil cube rolls along the keyboard behind you,
	and if it catches you, you go back to your checkpoint. It starts moving once
	you step off the first key, and gets a fresh head start after every reset.

	It's drawn on each player's own device, so everyone gets their own chase
	and it never lags. The numbers (speed, head start, size) are in Stages.luau.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local stageInfoFolder = ReplicatedStorage:WaitForChild("StageInfo")

local Boss = {}

local cube = nil
local bossX = nil -- nil = waiting for the player to start running
local roll = 0
local onCatch = nil
local onStatus = nil -- onStatus(text or nil)

local RED = Color3.fromRGB(255, 30, 50)

local function makeCube(size)
	local model = Instance.new("Model")
	model.Name = "EvilCube"

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(size, size, size)
	body.Color = Color3.fromRGB(20, 0, 5)
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.Parent = model
	model.PrimaryPart = body

	local glow = Instance.new("Highlight")
	glow.FillTransparency = 1
	glow.OutlineColor = RED
	glow.OutlineTransparency = 0
	glow.Parent = model

	-- Angry face: two slanted eyes and a mouth, on the side facing the player.
	local function feature(x, y, w, h, angle)
		local part = Instance.new("Part")
		part.Size = Vector3.new(0.2, h * size, w * size)
		part.Color = RED
		part.Material = Enum.Material.Neon
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = model
		part:SetAttribute("Offset", CFrame.new(size / 2 + 0.1, y * size, x * size) * CFrame.Angles(angle, 0, 0))
	end
	feature(-0.22, 0.15, 0.24, 0.1, math.rad(-20))
	feature(0.22, 0.15, 0.24, 0.1, math.rad(20))
	feature(0, -0.2, 0.5, 0.08, 0)

	local light = Instance.new("PointLight")
	light.Color = RED
	light.Range = size * 2
	light.Brightness = 3
	light.Parent = body

	model.Parent = Workspace
	return model
end

local function destroyCube()
	if cube then
		cube:Destroy()
		cube = nil
	end
	bossX = nil
	if onStatus then
		onStatus(nil)
	end
end

local function place(position)
	local body = cube.PrimaryPart
	local base = CFrame.new(position)
	-- Rolls about Z as it moves along X
	body.CFrame = base * CFrame.Angles(0, 0, -roll)
	for _, part in cube:GetChildren() do
		local offset = part:IsA("BasePart") and part:GetAttribute("Offset")
		if offset then
			part.CFrame = body.CFrame * offset
		end
	end
end

local function bossStageInfo()
	if player:GetAttribute("InLobby") then
		return nil
	end
	local info = stageInfoFolder:FindFirstChild(tostring(player:GetAttribute("Stage") or 0))
	if info and info:GetAttribute("BossSpeed") then
		return info
	end
	return nil
end

-- Called after a reset: the boss backs off and waits for you to run again.
function Boss.OnReset()
	bossX = nil
end

function Boss.Start(catchCallback, statusCallback)
	onCatch = catchCallback
	onStatus = statusCallback

	RunService.Heartbeat:Connect(function(dt)
		local info = bossStageInfo()
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not info or not hrp or player:GetAttribute("RunStart") == nil then
			if cube then
				destroyCube()
			end
			return
		end

		local speed = info:GetAttribute("BossSpeed")
		local headStart = info:GetAttribute("BossHeadStart")
		local size = info:GetAttribute("BossSize")
		local startX = info:GetAttribute("StartX")
		local endX = info:GetAttribute("EndX")
		local respawn = player:GetAttribute("RespawnPos") or hrp.Position

		if not cube then
			cube = makeCube(size)
		end

		local playerPos = hrp.Position
		if bossX == nil then
			-- Waiting: sit behind the checkpoint until the player moves off it
			local waitX = respawn.X - headStart
			place(Vector3.new(waitX, respawn.Y + size / 2 - 2, respawn.Z))
			if onStatus then
				onStatus("Get ready... it's coming!")
			end
			if playerPos.X > respawn.X + 6 then
				bossX = waitX
			end
			return
		end

		bossX += speed * dt
		roll += speed * dt / (size / 2)

		local current = cube.PrimaryPart.Position
		local y = current.Y + (playerPos.Y + size / 2 - 2 - current.Y) * math.min(1, dt * 3)
		local z = current.Z + (playerPos.Z - current.Z) * math.min(1, dt * 3)
		place(Vector3.new(bossX, y, z))

		local gap = playerPos.X - (bossX + size / 2)
		if onStatus then
			if playerPos.X >= endX - 4 then
				onStatus(nil)
			else
				onStatus(("RUN!  %d studs ahead"):format(math.max(0, math.floor(gap))))
			end
		end

		if gap <= 0 and playerPos.X < endX - 2 and playerPos.X > startX - 10 then
			bossX = nil
			if onCatch then
				onCatch()
			end
		end
	end)
end

return Boss
