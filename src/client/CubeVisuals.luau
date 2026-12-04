--[[
	CubeVisuals
	Spins every player's cube while it's in the air and snaps it flat when it
	lands, plus the colour animation for animated cubes (Prism, Galaxy...).
	This only changes what this player sees, so it costs the server nothing.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cosmetics = require(ReplicatedStorage:WaitForChild("Shared").Cosmetics)

local player = Players.LocalPlayer

local CubeVisuals = {}

local SPIN_SPEED = math.rad(420) -- degrees per second while airborne
local QUARTER = math.pi / 2

local angles = {} -- [cube Part] = current spin angle

function CubeVisuals.Start()
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		local seen = {}
		for _, other in Players:GetPlayers() do
			local character = other.Character
			local cube = character and character:FindFirstChild("Cube")
			local weld = cube and cube:FindFirstChild("CubeWeld")
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			if weld and hrp then
				seen[cube] = true
				local airborne
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				if other == player and humanoid then
					airborne = humanoid.FloorMaterial == Enum.Material.Air
				else
					airborne = math.abs(hrp.AssemblyLinearVelocity.Y) > 3
				end

				local angle = angles[cube] or 0
				if airborne then
					angle += dt * SPIN_SPEED
				else
					local target = math.floor(angle / QUARTER + 0.5) * QUARTER
					angle += (target - angle) * math.min(1, dt * 18)
					if math.abs(target - angle) < 0.01 then
						angle = target % (math.pi * 2)
					end
				end
				angles[cube] = angle

				-- OffsetY is stored at normal size, so scale it for mini cubes.
				local scale = 1
				pcall(function()
					scale = character:GetScale()
				end)
				local offset = (cube:GetAttribute("OffsetY") or 0) * scale
				-- Negative angle = forward flip
				weld.C0 = CFrame.new(0, offset, 0) * CFrame.Angles(-angle, 0, 0)

				local item = Cosmetics.Get(cube:GetAttribute("ColorId"))
				if item and (item.rainbow or item.animate) then
					cube.Color = Cosmetics.ColorAt(item, t)
				end
			end
		end
		for cube in angles do
			if not seen[cube] then
				angles[cube] = nil
			end
		end
	end)
end

return CubeVisuals
