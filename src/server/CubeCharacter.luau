--[[
	CubeCharacter
	Turns every player into a cube: the normal avatar body is hidden (it still
	does the walking and jumping) and a cube with a face, outline and optional
	trail is welded on top. Clients spin the cube while it's in the air.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local PlayerData = require(script.Parent.PlayerData)

local CubeCharacter = {}

local BLACK = Color3.new(0, 0, 0)
local FACES = {
	Enum.NormalId.Front,
	Enum.NormalId.Back,
	Enum.NormalId.Left,
	Enum.NormalId.Right,
	Enum.NormalId.Top,
	Enum.NormalId.Bottom,
}

local function block(parent, position, size)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = BLACK
	frame.Position = position
	frame.Size = size
	frame.Parent = parent
	return frame
end

-- Black outline on every face, a little square in the middle of the sides,
-- and a simple face on the front.
local function decorateFace(cube, face)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face" .. face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = cube

	local edge = 0.07
	block(gui, UDim2.fromScale(0, 0), UDim2.fromScale(1, edge))
	block(gui, UDim2.fromScale(0, 1 - edge), UDim2.fromScale(1, edge))
	block(gui, UDim2.fromScale(0, 0), UDim2.fromScale(edge, 1))
	block(gui, UDim2.fromScale(1 - edge, 0), UDim2.fromScale(edge, 1))

	if face == Enum.NormalId.Front then
		block(gui, UDim2.fromScale(0.22, 0.26), UDim2.fromScale(0.18, 0.2))
		block(gui, UDim2.fromScale(0.6, 0.26), UDim2.fromScale(0.18, 0.2))
		block(gui, UDim2.fromScale(0.22, 0.62), UDim2.fromScale(0.56, 0.1))
	else
		local inner = Instance.new("Frame")
		inner.BackgroundTransparency = 1
		inner.Position = UDim2.fromScale(0.3, 0.3)
		inner.Size = UDim2.fromScale(0.4, 0.4)
		inner.Parent = gui
		local thin = 0.12
		block(inner, UDim2.fromScale(0, 0), UDim2.fromScale(1, thin))
		block(inner, UDim2.fromScale(0, 1 - thin), UDim2.fromScale(1, thin))
		block(inner, UDim2.fromScale(0, 0), UDim2.fromScale(thin, 1))
		block(inner, UDim2.fromScale(1 - thin, 0), UDim2.fromScale(thin, 1))
	end
end

local function hideAvatarPiece(instance)
	if instance:IsA("BasePart") then
		if instance.Name ~= "Cube" then
			instance.Transparency = 1
		end
	elseif instance:IsA("Decal") then
		instance.Transparency = 1
	elseif
		instance:IsA("Accessory")
		or instance:IsA("Shirt")
		or instance:IsA("Pants")
		or instance:IsA("ShirtGraphic")
	then
		task.defer(instance.Destroy, instance)
	end
end

-- (Re)builds the cube on the player's current character from their equipped
-- cosmetics. Call again after they equip something.
function CubeCharacter.Apply(player)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not hrp or not humanoid then
		return
	end

	local data = PlayerData.Get(player)
	local equipped = data and data.equipped or Cosmetics.Defaults
	local colorItem = Cosmetics.Get(equipped.color) or Cosmetics.Get(Cosmetics.Defaults.color)
	local trailItem = Cosmetics.Get(equipped.trail) or Cosmetics.Get(Cosmetics.Defaults.trail)

	local old = character:FindFirstChild("Cube")
	if old then
		old:Destroy()
	end
	for _, name in { "TrailTop", "TrailBottom" } do
		local attachment = hrp:FindFirstChild(name)
		if attachment then
			attachment:Destroy()
		end
	end

	local size = Config.CubeSize
	-- Distance from the ground to the middle of the root part, so the cube sits
	-- on the floor for both R15 and R6 avatars.
	local groundToRoot = if humanoid.RigType == Enum.HumanoidRigType.R15
		then humanoid.HipHeight + hrp.Size.Y / 2
		else 3
	local offset = CFrame.new(0, size / 2 - groundToRoot, 0)

	local cube = Instance.new("Part")
	cube.Name = "Cube"
	cube.Size = Vector3.new(size, size, size)
	cube.Color = colorItem.color
	cube.Material = Enum.Material.SmoothPlastic
	cube.TopSurface = Enum.SurfaceType.Smooth
	cube.BottomSurface = Enum.SurfaceType.Smooth
	cube.CanCollide = false
	cube.CanTouch = false
	cube.CanQuery = false
	cube.Massless = true
	cube.CFrame = hrp.CFrame * offset
	cube:SetAttribute("OffsetY", offset.Y)
	cube:SetAttribute("Rainbow", colorItem.rainbow == true)

	for _, face in FACES do
		decorateFace(cube, face)
	end

	local weld = Instance.new("Weld")
	weld.Name = "CubeWeld"
	weld.Part0 = hrp
	weld.Part1 = cube
	weld.C0 = offset
	weld.Parent = cube

	if trailItem and trailItem.id ~= "trail_none" then
		local top = Instance.new("Attachment")
		top.Name = "TrailTop"
		top.Position = Vector3.new(0, offset.Y + size * 0.35, 0)
		top.Parent = hrp
		local bottom = Instance.new("Attachment")
		bottom.Name = "TrailBottom"
		bottom.Position = Vector3.new(0, offset.Y - size * 0.35, 0)
		bottom.Parent = hrp

		local trail = Instance.new("Trail")
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Lifetime = 0.35
		trail.LightEmission = 1
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.WidthScale = NumberSequence.new(1, 0.3)
		if trailItem.rainbow then
			trail.Color = Cosmetics.Sequence(Cosmetics.RainbowColors)
		elseif trailItem.matchCube then
			trail.Color = ColorSequence.new(colorItem.color)
		else
			trail.Color = Cosmetics.Sequence(trailItem.colors)
		end
		trail.Parent = cube
	end

	cube.Parent = character
end

-- Call once per new character.
function CubeCharacter.Setup(player, character)
	for _, descendant in character:GetDescendants() do
		hideAvatarPiece(descendant)
	end
	character.DescendantAdded:Connect(hideAvatarPiece)
	CubeCharacter.Apply(player)
end

return CubeCharacter
