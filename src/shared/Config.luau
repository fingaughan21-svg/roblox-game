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
Config.LeaderboardStoreName = "CubeJump_TopStage_v1"
Config.AutosaveSeconds = 120

-- World layout -------------------------------------------------------------
Config.StageSpacing = 500 -- studs between stages (they sit side by side along Z)
Config.StageHeight = 100 -- the height every stage's ESC key sits at
Config.KillDepth = 22 -- fall this far below a stage's start height and you reset
Config.LobbyOrigin = Vector3.new(0, 100, -320)

-- Movement -----------------------------------------------------------------
Config.WalkSpeed = 16 -- Roblox default
Config.BouncePower = 85 -- upward launch speed from a SPACE (bounce) key

-- Portals
Config.SpeedPortalWalkSpeed = 24 -- walk speed after a speed portal
Config.LowGravityFactor = 0.45 -- gravity after a low-gravity portal (1 = normal)
Config.MiniScale = 0.5 -- character size after a mini portal

-- Gravity coil (Robux pass). Gravity is multiplied by this while it's held.
Config.GravityCoilFactor = 0.6

-- Cube look ----------------------------------------------------------------
Config.CubeSize = 3.6

-- Sounds -------------------------------------------------------------------
-- The original sound effects for these live in assets/sounds. Upload them
-- (see docs/SETUP.md) and paste each id here as "rbxassetid://123456789".
Config.Sounds = {
	KeyDown = "rbxassetid://99800970189032", -- assets/sounds/key_down.ogg
	KeyUp = "rbxassetid://121722455243679", -- assets/sounds/key_up.ogg
	Coin = "rbxassetid://73456741706813", -- assets/sounds/coin.ogg
	Checkpoint = "rbxassetid://97829270167804", -- assets/sounds/checkpoint.ogg
	StageComplete = "rbxassetid://87728532747353", -- assets/sounds/stage_complete.ogg
	Bounce = "rbxassetid://121022926879495", -- assets/sounds/bounce.ogg
	Portal = "rbxassetid://120159782112140", -- assets/sounds/portal.ogg
	Reset = "rbxassetid://104959080058462", -- assets/sounds/reset.ogg
	WheelTick = "rbxassetid://137431733265042", -- assets/sounds/wheel_tick.ogg
}
Config.SoundVolume = {
	KeyDown = 0.8,
	KeyUp = 0.5,
	Coin = 0.5,
	Checkpoint = 0.6,
	StageComplete = 0.8,
	Bounce = 0.6,
	Portal = 0.6,
	Reset = 0.5,
	WheelTick = 0.5,
}
Config.MusicVolume = 0.35
-- Songs are listed in Cosmetics.luau (Cosmetics.Music).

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
-- "Coming soon", so the game works before you set them up.
Config.Products = {
	SkipStage = 0,
	CoinsSmall = 0,
	CoinsLarge = 0,
	Spins1 = 0, -- 1 extra wheel spin
	Spins5 = 0, -- 5 extra wheel spins
}
Config.ProductCoins = {
	CoinsSmall = 250,
	CoinsLarge = 1500,
}
Config.ProductSpins = {
	Spins1 = 1,
	Spins5 = 5,
}
Config.GamePasses = {
	VIP = 0,
	GravityCoil = 0,
}
-- Robux-only cosmetics: one developer product per item (item id = product id).
-- The items themselves are in Cosmetics.luau (marked robux = true).
Config.CosmeticProducts = {
	color_galaxy = 0,
	color_lava = 0,
	color_toxic = 0,
	color_ghost = 0,
	color_chrome = 0,
	face_cool = 0,
	face_robot = 0,
	outline_gold = 0,
	trail_galaxy = 0,
}
-- If skipping isn't possible when a Skip Stage purchase arrives (e.g. the
-- player is in the lobby or on the last stage) they get this many coins instead.
Config.SkipFallbackCoins = 150

-- Testing --------------------------------------------------------------------
-- These only work in Studio playtests and do nothing in the live game.
Config.StudioGrantVip = false
Config.StudioGrantGravityCoil = false
Config.StudioUnlockAllStages = false

return Config
