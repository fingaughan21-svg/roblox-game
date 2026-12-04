# Cube Jump

A neon ASMR keyboard escape obby for Roblox. You're a cube hopping across giant clicky keys from `ESC` to `ENTER`, through 10 colour-shifting stages.

- **Set it up in Studio:** [docs/SETUP.md](docs/SETUP.md)
- **Design and the reasoning behind it:** [docs/DESIGN.md](docs/DESIGN.md)

## Where things are

```
src/shared/            used by both the server and players' devices
  Config.luau          ← most numbers you'd want to tweak (sounds, rewards, product ids)
  Stages.luau          ← the 10 stages: names, colours, difficulty, portals, boss
  Cosmetics.luau       ← cube colours, faces, outlines, trails, music, with prices
  Wheel.luau           ← spin wheel prizes and odds
  Remotes.luau, Util.luau

src/server/            runs on Roblox's servers (can't be tampered with)
  Main.server.luau     starts everything
  StageBuilder.luau    builds every keyboard stage from Stages.luau
  LobbyBuilder.luau    builds the lobby (PLAY portal, boards, booths, VIP lounge)
  Leaderboards.luau    server and global top-stage boards
  WheelService.luau    daily free spin and paid spins
  StageService.luau    checkpoints, finishing, coins, best times, crumbling keys
  PlayerData.luau      saving and loading progress
  Economy.luau         coins in and out, VIP and friend bonuses
  Shop.luau            cosmetics and the daily reward
  Monetization.luau    Robux products, VIP and Gravity Coil passes
  CubeCharacter.luau   turns players into cubes
  Analytics.luau       events for Creator Analytics

assets/sounds/          original sound effects to upload (see docs/SETUP.md)

src/client/            runs on each player's device
  Main.client.luau     starts everything, handles instant resets
  UI.luau              HUD, menus, popups
  KeyEffects.luau      keys that hold down while stood on, bounce keys, spikes, portals, coins
  Modes.luau           speed and low-gravity portals, Gravity Coil
  Boss.luau            the stage 10 chase
  CubeVisuals.luau     cube flips in the air, animated cube colours
  Ambience.luau        per-stage lighting tint, music, beat pulse
  Sounds.luau, State.luau
```

Rojo maps these folders into Studio (see `default.project.json`).
