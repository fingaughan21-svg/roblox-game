--[[
	Leaderboards
	The two boards in the lobby:
	  THIS SERVER   everyone in the server, by highest stage, then coins
	  TOP PLAYERS   all-time highest stage across every server (OrderedDataStore)
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local PlayerData = require(script.Parent.PlayerData)

local Leaderboards = {}

local store = nil
pcall(function()
	store = DataStoreService:GetOrderedDataStore(Config.LeaderboardStoreName)
end)

local submitted = {} -- [userId] = highest value already sent this session
local names = {} -- [userId] = display name cache

local function setRows(board, lines)
	for i = 1, 10 do
		local row = board:FindFirstChild("Row" .. i)
		if row then
			row.Text = lines[i] or ""
		end
	end
end

local function nameFor(userId)
	if names[userId] then
		return names[userId]
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = if ok then name else "Player"
	return names[userId]
end

-- Call when a player's highest stage goes up.
function Leaderboards.Submit(player, highestStage)
	if not store or (submitted[player.UserId] or 0) >= highestStage then
		return
	end
	submitted[player.UserId] = highestStage
	task.spawn(function()
		pcall(function()
			store:SetAsync(tostring(player.UserId), highestStage)
		end)
	end)
end

local function refreshServer(board)
	local entries = {}
	for _, player in Players:GetPlayers() do
		local data = PlayerData.Get(player)
		if data then
			table.insert(entries, { name = player.DisplayName, stage = data.highestStage, coins = data.coins })
		end
	end
	table.sort(entries, function(a, b)
		if a.stage ~= b.stage then
			return a.stage > b.stage
		end
		return a.coins > b.coins
	end)
	local lines = {}
	for i, entry in entries do
		if i > 10 then
			break
		end
		lines[i] = ("%d. %s  ·  Stage %d  ·  %d coins"):format(i, entry.name, entry.stage, entry.coins)
	end
	if #lines == 0 then
		lines[1] = "Waiting for players..."
	end
	setRows(board, lines)
end

local function refreshGlobal(board)
	if not store then
		setRows(board, { "Leaderboard unavailable" })
		return
	end
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, 10):GetCurrentPage()
	end)
	if not ok then
		setRows(board, { "Publish the game and turn on", "API access to see top players." })
		return
	end
	local lines = {}
	for i, entry in page do
		local userId = tonumber(entry.key)
		local name = if userId then nameFor(userId) else "Player"
		lines[i] = ("%d. %s  ·  Stage %d"):format(i, name, entry.value)
	end
	if #lines == 0 then
		lines[1] = "Be the first on the board!"
	end
	setRows(board, lines)
end

function Leaderboards.Start(serverBoard, globalBoard)
	task.spawn(function()
		while true do
			refreshServer(serverBoard)
			task.wait(3)
		end
	end)
	task.spawn(function()
		while true do
			refreshGlobal(globalBoard)
			task.wait(90)
		end
	end)
end

return Leaderboards
