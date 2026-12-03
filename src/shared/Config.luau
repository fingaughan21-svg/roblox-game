--[[
	Config
	Every number you might want to tweak lives here. Change a value, save the
	file, and Rojo copies it into Studio.
]]

local Config = {}

-- Saving -------------------------------------------------------------------
-- Changing this name gives everyone a brand-new save. Only change it on
-- purpose (for example, to wipe test progress just before launch).
Config.DataStoreName = "CubeJump_PlayerData_v1"
Config.AutosaveSeconds = 120

-- World layout -------------------------------------------------------------
Config.StageSpacing = 500 -- studs between stages (they sit side by side along Z)
Config.StageHeight = 100 -- the height every stage's ESC key sits at
Config.KillDepth = 22 -- fall this far below a stage's start height and you reset

-- Movement -----------------------------------------------------------------
Config.BouncePower = 85 -- upward launch speed from a SPACE (bounce) key

-- Cube look ----------------------------------------------------------------
Config.CubeSize = 3.6

-- Sounds -------------------------------------------------------------------
-- These are Roblox's built-in placeholder sounds so the game works straight
-- away. Swap them for proper ASMR keyboard sounds from the Creator Store
-- (Studio: Toolbox > Audio, search "keyboard click" or "mechanical key"),
-- pasting the id as "rbxassetid://123456789". Use "" for no sound.
Config.Sounds = {
	KeyClick = "rbxasset://sounds/button.wav",
	Coin = "rbxasset://sounds/electronicpingshort.wav",
	Checkpoint = "rbxasset://sounds/electronicpingshort.wav",
	StageComplete = "rbxasset://sounds/electronicpingshort.wav",
	Bounce = "rbxasset://sounds/action_jump.mp3",
	Reset = "",
}
Config.SoundVolume = {
	KeyClick = 0.7,
	Coin = 0.5,
	Checkpoint = 0.6,
	StageComplete = 0.8,
	Bounce = 0.6,
	Reset = 0.5,
}
Config.MusicVolume = 0.35

-- Rewards ------------------------------------------------------------------
Config.Rewards = {
	CoinPickup = 2, -- each floating coin
	FirstClearBase = 25, -- first time beating a stage: base + perStage * stage number
	FirstClearPerStage = 10,
	ReplayBase = 5, -- beating a stage again
	ReplayPerStage = 2,
	FriendBonus = 0.2, -- +20% coins while a friend is in the same server
	VipMultiplier = 2, -- VIP pass doubles gameplay coins
}

-- Daily reward for day 1..7 of a streak (then it loops back to day 1's slot
-- while the streak keeps counting up).
Config.DailyRewards = { 25, 35, 50, 65, 80, 100, 150 }
-- Days a player can miss without losing their streak (the catch-up rule).
Config.DailyGraceDays = 1

-- Robux products ------------------------------------------------------------
-- Create these in the Creator Dashboard (Monetization > Developer Products /
-- Passes) and paste the ids here. Anything left at 0 is hidden or shown as
-- "Coming soon" in the shop, so the game works before you set them up.
Config.Products = {
	SkipStage = 0,
	CoinsSmall = 0,
	CoinsLarge = 0,
}
Config.ProductCoins = {
	CoinsSmall = 250,
	CoinsLarge = 1500,
}
Config.GamePasses = {
	VIP = 0,
}
-- If skipping isn't possible when a Skip Stage purchase arrives (e.g. the
-- player is already on the last stage) they get this many coins instead.
Config.SkipFallbackCoins = 150

-- Testing --------------------------------------------------------------------
-- Gives you VIP in Studio playtests so you can try VIP items. Has no effect in
-- the live game.
Config.StudioGrantVip = false

return Config
