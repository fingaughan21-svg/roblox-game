--[[
	Monetization
	Robux purchases: developer products (Skip Stage, coin packs) and the VIP
	game pass. Product ids come from Config; anything left at 0 is ignored.

	ProcessReceipt follows Roblox's rules: it only reports a purchase as granted
	once the reward has been applied and saved, and it records each purchase id
	so a retried receipt is never granted twice.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerData)
local Economy = require(Server.Economy)
local Analytics = require(Server.Analytics)

local Monetization = {}

local MAX_RECEIPTS = 50

local function setVip(player)
	if player:GetAttribute("VIP") then
		return
	end
	player:SetAttribute("VIP", true)
	PlayerData.MarkChanged(player)
end

-- deps.skipStage(player) -> boolean: completes the player's current stage
function Monetization.Init(deps)
	local handlers = {}

	if Config.Products.SkipStage ~= 0 then
		handlers[Config.Products.SkipStage] = function(player)
			if not deps.skipStage(player) then
				Economy.Grant(player, Config.SkipFallbackCoins, "IAP", "SkipStageFallback")
				Remotes.Notify:FireClient(
					player,
					("Couldn't skip right now, so you got %d coins instead."):format(Config.SkipFallbackCoins),
					"coins"
				)
			end
		end
	end

	for name, amount in Config.ProductCoins do
		local productId = Config.Products[name]
		if productId and productId ~= 0 then
			handlers[productId] = function(player)
				Economy.Grant(player, amount, "IAP", name)
				Remotes.Notify:FireClient(player, ("+%d coins. Thanks for supporting Cube Jump!"):format(amount), "coins")
			end
		end
	end

	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local data = player and PlayerData.Get(player)
		if not data then
			return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox retries next time they join
		end
		if table.find(data.receipts, receipt.PurchaseId) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local handler = handlers[receipt.ProductId]
		if not handler then
			warn("[Monetization] No handler for product", receipt.ProductId)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local ok, err = pcall(handler, player)
		if not ok then
			warn("[Monetization] Handler failed:", err)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		table.insert(data.receipts, receipt.PurchaseId)
		while #data.receipts > MAX_RECEIPTS do
			table.remove(data.receipts, 1)
		end
		PlayerData.MarkChanged(player)
		Analytics.Custom(player, "RobuxPurchase", receipt.CurrencySpent)

		if not PlayerData.Save(player) and not RunService:IsStudio() then
			-- Not saved yet: let Roblox retry. The receipt id is already recorded
			-- in memory, so the retry won't grant it twice this session.
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased and passId == Config.GamePasses.VIP and passId ~= 0 then
			setVip(player)
			Remotes.Notify:FireClient(player, "VIP unlocked! 2x coins and VIP cosmetics are yours.", "coins")
		end
	end)
end

function Monetization.OnPlayerReady(player)
	if RunService:IsStudio() and Config.StudioGrantVip then
		setVip(player)
		return
	end
	if Config.GamePasses.VIP == 0 then
		return
	end
	local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, Config.GamePasses.VIP)
	if ok and owns then
		setVip(player)
	end
end

return Monetization
