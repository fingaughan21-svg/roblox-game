--[[
	Modes
	What the speed and low-gravity portals do, plus the Gravity Coil. These run
	on the player's own device because Roblox lets each player control their
	own character's movement (so it feels instant, with no lag).

	The mini portal is different: it changes the character's size, which the
	server does so everyone sees it.

	Low gravity works by pushing the character upward with a force equal to
	part of their weight, so they fall more slowly and jump higher.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local player = Players.LocalPlayer

local Modes = {}

local fast = false
local lowGravity = false

local function parts()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	return character, humanoid, hrp
end

local function holdingCoil(character)
	local tool = character and character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool.Name == "GravityCoil"
end

-- The upward force that cancels part of the character's weight.
local function gravityForce(hrp)
	local force = hrp:FindFirstChild("ModeLift")
	if not force then
		local attachment = hrp:FindFirstChild("ModeLiftAttachment") or Instance.new("Attachment")
		attachment.Name = "ModeLiftAttachment"
		attachment.Parent = hrp
		force = Instance.new("VectorForce")
		force.Name = "ModeLift"
		force.Attachment0 = attachment
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ApplyAtCenterOfMass = true
		force.Parent = hrp
	end
	return force
end

local function update()
	local character, humanoid, hrp = parts()
	if not humanoid or not hrp then
		return
	end
	humanoid.WalkSpeed = if fast then Config.SpeedPortalWalkSpeed else Config.WalkSpeed

	local factor = 1
	if lowGravity then
		factor *= Config.LowGravityFactor
	end
	if holdingCoil(character) then
		factor *= Config.GravityCoilFactor
	end
	local force = gravityForce(hrp)
	if factor < 1 then
		local mass = hrp.AssemblyMass
		force.Force = Vector3.new(0, mass * Workspace.Gravity * (1 - factor), 0)
		force.Enabled = true
	else
		force.Enabled = false
	end
end

-- mode is the portal's Mode attribute.
function Modes.Portal(mode)
	if mode == "speed" then
		fast = true
	elseif mode == "normalspeed" then
		fast = false
	elseif mode == "lowgrav" then
		lowGravity = true
	elseif mode == "normalgrav" then
		lowGravity = false
	end
	update()
end

function Modes.Reset()
	fast = false
	lowGravity = false
	update()
end

function Modes.IsLowGravity()
	return lowGravity
end

function Modes.Start()
	-- Mass changes with the mini portal and tools, so keep the force up to date.
	RunService.Heartbeat:Connect(update)
	player.CharacterAdded:Connect(function()
		fast = false
		lowGravity = false
	end)
end

return Modes
