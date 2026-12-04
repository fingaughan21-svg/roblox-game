--[[
	Remotes
	The messages the server and players' devices send each other. The server
	creates them; clients wait for them. Use: Remotes.Notify:FireClient(...)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EVENT_NAMES = {
	-- server -> client
	"DataSync", -- full snapshot of the player's progress for the UI
	"Notify", -- small toast message
	"StageCompleted", -- results banner
	"CoinCollected", -- hide a coin and play the sound
	"CoinsReset", -- show a stage's coins again
	"SpinResult", -- which wheel prize was won (for the spin animation)
	"ResetModes", -- back to normal speed / gravity (after a reset or teleport)
	-- client -> server
	"RequestStage", -- teleport to an unlocked stage
	"RequestRestart", -- restart the current stage from ESC
	"BuyCosmetic",
	"EquipCosmetic",
	"ClaimDaily",
	"ReportReset", -- the client reset itself after a fall or spike
	"RequestLobby", -- go back to the lobby
	"SpinWheel", -- use a spin
}

local Remotes = {}

local folder
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in EVENT_NAMES do
		if not folder:FindFirstChild(name) then
			local event = Instance.new("RemoteEvent")
			event.Name = name
			event.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

for _, name in EVENT_NAMES do
	Remotes[name] = folder:WaitForChild(name)
end

return Remotes
