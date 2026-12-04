--[[
	CubeCharacter
	Turns every player into a cube: the normal avatar body is hidden (it still
	does the walking and jumping) and a cube with a face, outline and optional
	trail is welded on top. Clients spin the cube while it's in the air and
	animate special colours.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local PlayerData = require(script.Parent.PlayerData)

local CubeCharacter = {}

local FACES = {
	Enum.NormalId.Front,
	Enum.NormalId.Back,
	Enum.NormalId.Left,
	Enum.NormalId.Right,
	Enum.NormalId.Top,
	Enum.NormalId.Bottom,
}

local function block(parent, x, y, width, height, color, rotation)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(width, height)
	frame.Rotation = rotation or 0
	frame.Parent = parent
	return frame
end

-- Outline on every face, a small square on the sides, the face on the front.
local function decorateFace(cube, face, faceItem, lineColor)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face" .. face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = cube

	local edge = 0.07
	block(gui, 0, 0, 1, edge, lineColor)
	block(gui, 0, 1 - edge, 1, edge, lineColor)
	block(gui, 0, 0, edge, 1, lineColor)
	block(gui, 1 - edge, 0, edge, 1, lineColor)

	if face == Enum.NormalId.Front then
		for _, rect in faceItem.rects do
			block(gui, rect[1], rect[2], rect[3], rect[4], lineColor, rect[5])
		end
	else
		local inner = Instance.new("Frame")
		inner.BackgroundTransparency = 1
		inner.Position = UDim2.fromScale(0.3, 0.3)
		inner.Size = UDim2.fromScale(0.4, 0.4)
		inner.Parent = gui
		local thin = 0.12
		block(inner, 0, 0, 1, thin, lineColor)
		block(inner, 0, 1 - thin, 1, thin, lineColor)
		block(inner, 0, 0, thin, 1, lineColor)
		block(inner, 1 - thin, 0, thin, 1, lineColor)
	end
end

local function hideAvatarPiece(instance)
	if instance:IsA("BasePart") then
		if instance.Name ~= "Cube" and not (instance.Parent and instance.Parent:IsA("Tool")) then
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
	local equipped = data and data.equipped
	local colorItem = Cosmetics.Equipped(equipped, "color")
	local faceItem = Cosmetics.Equipped(equipped, "face")
	local outlineItem = Cosmetics.Equipped(equipped, "outline")
	local trailItem = Cosmetics.Equipped(equipped, "trail")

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

	-- Mini portals shrink the whole character, so build at the current scale.
	local scale = character:GetScale()
	local size = Config.CubeSize * scale
	-- Distance from the ground to the middle of the root part, so the cube sits
	-- on the floor for both R15 and R6 avatars.
	local groundToRoot = if humanoid.RigType == Enum.HumanoidRigType.R15
		then humanoid.HipHeight + hrp.Size.Y / 2
		else 3 * scale
	local offset = CFrame.new(0, size / 2 - groundToRoot, 0)

	local cube = Instance.new("Part")
	cube.Name = "Cube"
	cube.Size = Vector3.new(size, size, size)
	cube.Color = colorItem.color
	cube.Material = colorItem.material or (if colorItem.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic)
	cube.Transparency = colorItem.transparency or 0
	cube.TopSurface = Enum.SurfaceType.Smooth
	cube.BottomSurface = Enum.SurfaceType.Smooth
	cube.CanCollide = false
	cube.CanTouch = false
	cube.CanQuery = false
	cube.Massless = true
	cube.CFrame = hrp.CFrame * offset
	-- Stored at full size; clients multiply by the character's scale.
	cube:SetAttribute("OffsetY", offset.Y / scale)
	cube:SetAttribute("ColorId", colorItem.id)

	for _, face in FACES do
		decorateFace(cube, face, faceItem, outlineItem.color)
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

-- Shrinks or restores the character (mini portals). Returns true if it worked.
function CubeCharacter.SetScale(player, scale)
	local character = player.Character
	if not character or math.abs(character:GetScale() - scale) < 0.01 then
		return true
	end
	local ok, err = pcall(function()
		character:ScaleTo(scale)
	end)
	if not ok then
		warn("[CubeCharacter] Couldn't rescale character:", err)
		return false
	end
	CubeCharacter.Apply(player)
	return true
end

return CubeCharacter
