--[[
	Analytics
	Sends events to Roblox's Creator Analytics (Creator Dashboard > Analytics)
	so you can see where new players drop off, how far people get, and where
	coins come from and go. Every call is wrapped so a failed analytics call
	can never break the game.
]]

local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}

local function safe(fn)
	local ok, err = pcall(fn)
	if not ok then
		-- Analytics is best effort. Uncomment to debug:
		-- warn("[Analytics]", err)
		local _ = err
	end
end

-- The first-session funnel: Joined -> FirstCheckpoint -> Cleared stage 1 -> 2 -> 3
function Analytics.Onboarding(player, step, stepName)
	safe(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, stepName)
	end)
end

function Analytics.StageStart(player, stage)
	safe(function()
		AnalyticsService:LogProgressionStartEvent(player, "Stages", stage, "Stage " .. stage)
	end)
end

function Analytics.StageComplete(player, stage)
	safe(function()
		AnalyticsService:LogProgressionCompleteEvent(player, "Stages", stage, "Stage " .. stage)
	end)
end

-- flow: "source" (coins in) or "sink" (coins out)
-- transactionType: "Gameplay", "Shop", "TimedReward", "IAP", ...
function Analytics.Economy(player, flow, amount, balance, transactionType, sku)
	safe(function()
		local flowType = if flow == "sink"
			then Enum.AnalyticsEconomyFlowType.Sink
			else Enum.AnalyticsEconomyFlowType.Source
		AnalyticsService:LogEconomyEvent(player, flowType, "Coins", amount, balance, transactionType, sku)
	end)
end

function Analytics.Custom(player, eventName, value)
	safe(function()
		AnalyticsService:LogCustomEvent(player, eventName, value or 1)
	end)
end

return Analytics
