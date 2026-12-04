--[[
	Monetization
	Robux purchases:
	  developer products  Skip Stage, coin packs, wheel spins, Robux cosmetics
	  game passes         VIP, Gravity Coil
	Ids come from Config; anything left at 0 is ignored.

	ProcessReceipt follows Roblox's rules: it only reports a purchase as granted
	once the reward has been applied and saved, and it records each purchase id
	so a retried receipt is never granted twice.

	Paid spins are a "paid random item": the shop shows the exact odds, and
	players in places where Roblox restricts paid random items aren't offered
	them (PolicyService).
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local Remotes = require(Shared.Remotes)

local Server = script.Parent
local PlayerData = require(Server.PlayerData)
local Economy = require(Server.Economy)
local Analytics = require(Server.Analytics)

local Monetization = {}

local MAX_RECEIPTS = 50

local deps = {}

local function setVip(player)
	if player:GetAttribute("VIP") then
		return
	end
	player:SetAttribute("VIP", true)
	PlayerData.MarkChanged(player)
end

local function setCoil(player)
	if player:GetAttribute("HasCoil") then
		return
	end
	player:SetAttribute("HasCoil", true)
	PlayerData.MarkChanged(player)
	if deps.giveCoil then
		deps.giveCoil(player)
	end
end

-- deps.skipStage(player) -> boolean: completes the player's current stage
-- deps.giveCoil(player): puts the Gravity Coil in their backpack
-- deps.equip(player, itemId): equips a cosmetic
function Monetization.Init(dependencies)
	deps = dependencies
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

	for name, amount in Config.ProductSpins do
		local productId = Config.Products[name]
		if productId and productId ~= 0 then
			handlers[productId] = function(player, data)
				data.spins += amount
				Remotes.Notify:FireClient(player, ("+%d spin%s! Open the wheel to use them."):format(amount, if amount == 1 then "" else "s"), "coins")
			end
		end
	end

	for itemId, productId in Config.CosmeticProducts do
		local item = Cosmetics.Get(itemId)
		if productId ~= 0 and item then
			handlers[productId] = function(player, data)
				data.owned[itemId] = true
				Remotes.Notify:FireClient(player, "Unlocked " .. item.name .. "!", "coins")
				task.defer(deps.equip, player, itemId)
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

		local ok, err = pcall(handler, player, data)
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
		if not purchased or passId == 0 then
			return
		end
		if passId == Config.GamePasses.VIP then
			setVip(player)
			Remotes.Notify:FireClient(player, "VIP unlocked! 2x coins and VIP cosmetics are yours.", "coins")
		elseif passId == Config.GamePasses.GravityCoil then
			setCoil(player)
			Remotes.Notify:FireClient(player, "Gravity Coil unlocked! Find it in your hotbar.", "coins")
		end
	end)
end

local function ownsPass(player, passId)
	if passId == 0 then
		return false
	end
	local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
	return ok and owns
end

function Monetization.OnPlayerReady(player)
	local studio = RunService:IsStudio()
	if (studio and Config.StudioGrantVip) or ownsPass(player, Config.GamePasses.VIP) then
		setVip(player)
	end
	if (studio and Config.StudioGrantGravityCoil) or ownsPass(player, Config.GamePasses.GravityCoil) then
		setCoil(player)
	end

	local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	-- If we can't tell, play it safe and don't offer paid spins.
	local restricted = not ok or policy.ArePaidRandomItemsRestricted
	player:SetAttribute("PaidRandomRestricted", restricted)
end

return Monetization
