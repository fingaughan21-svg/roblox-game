# Cube Jump

A neon ASMR keyboard escape obby for Roblox. You're a cube hopping across giant clicky keys from `ESC` to `ENTER`, through 10 colour-shifting stages.

- **Set it up in Studio:** [docs/SETUP.md](docs/SETUP.md)
- **Design and the reasoning behind it:** [docs/DESIGN.md](docs/DESIGN.md)

## Where things are

```
src/shared/            used by both the server and players' devices
  Config.luau          ← most numbers you'd want to tweak (sounds, rewards, product ids)
  Stages.luau          ← the 10 stages: names, colours, difficulty
  Cosmetics.luau       ← cube colours and trails, with prices
  Remotes.luau, Util.luau

src/server/            runs on Roblox's servers (can't be tampered with)
  Main.server.luau     starts everything
  StageBuilder.luau    builds every keyboard stage from Stages.luau
  StageService.luau    checkpoints, finishing, coins, best times, crumbling keys
  PlayerData.luau      saving and loading progress
  Economy.luau         coins in and out, VIP and friend bonuses
  Shop.luau            cosmetics and the daily reward
  Monetization.luau    Robux products and the VIP pass
  CubeCharacter.luau   turns players into cubes
  Analytics.luau       events for Creator Analytics

src/client/            runs on each player's device
  Main.client.luau     starts everything, handles instant resets
  UI.luau              HUD, menus, popups
  KeyEffects.luau      key clicks, bounce keys, spikes, coin spin
  CubeVisuals.luau     cube flips in the air, rainbow cubes
  Ambience.luau        per-stage lighting tint, music, beat pulse
  Sounds.luau, State.luau
```

Rojo maps these folders into Studio (see `default.project.json`).
