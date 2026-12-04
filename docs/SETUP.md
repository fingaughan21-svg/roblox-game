# Getting Cube Jump into Roblox Studio

You do steps 1–4 **once**. After that, each update is a two-click job (see "Every time there's an update").

How it fits together:

```
GitHub (code lives here)
   │  GitHub Desktop downloads it to your computer
   ▼
A folder on your computer
   │  Rojo watches that folder…
   ▼
Roblox Studio   …and copies the scripts in live
```

You never paste scripts by hand. You build and playtest in Studio as normal.

---

## 1. Get the code onto your computer (GitHub Desktop)

1. Install **GitHub Desktop**: https://desktop.github.com and sign in with your GitHub account.
2. **File → Clone repository**, pick `roblox-game`, and note the folder it saves to (for example `Documents\GitHub\roblox-game`).
3. At the top, click **Current branch** and choose `claude/stoic-archimedes-o9dei4`. That's the branch where I put my work.

## 2. Install Rojo

Rojo is the tool that syncs the folder into Studio.

1. Go to https://github.com/rojo-rbx/rojo/releases and find the newest **7.x** release.
2. Under **Assets**, download:
   - Windows: `rojo-7.x.x-windows-x86_64.zip`
   - Mac (Apple chip): `rojo-7.x.x-macos-aarch64.zip`
   - Mac (Intel): `rojo-7.x.x-macos-x86_64.zip`
3. Unzip it and move `rojo.exe` (Mac: `rojo`) **into your `roblox-game` folder**. It's already set to be ignored by Git.
4. Open a terminal in that folder: in GitHub Desktop, **Repository → Open in Command Prompt** (Mac: **Open in Terminal**).
5. With Studio **closed**, run:

   Windows:
   ```bash
   .\rojo.exe plugin install
   ```
   Mac:
   ```bash
   ./rojo plugin install
   ```
   That puts the Rojo plugin into Studio.

   **Mac: if you get "rojo can't be opened" with only *Done* / *Move to Bin*:** click **Done**. macOS blocks downloaded tools that aren't Apple-signed. In the same terminal, run these once, then try again:
   ```bash
   xattr -d com.apple.quarantine rojo
   ```
   ```bash
   chmod +x rojo
   ```
   (Or go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to the "rojo" message.)

## 3. Make the place in Studio

1. Open Studio → **New → Baseplate**.
2. Delete `Baseplate` from the Explorer (the game builds its own world high above it; deleting it just looks cleaner).
3. **File → Publish to Roblox**, name it **Cube Jump**. Publishing is needed for saving to work.
4. **Home → Game Settings → Security** → turn on **Enable Studio Access to API Services** → Save.
   This lets progress save while you test in Studio.

## 4. Connect Rojo

1. In the terminal from step 2, run:

   Windows:
   ```bash
   .\rojo.exe serve
   ```
   Mac:
   ```bash
   ./rojo serve
   ```
   Leave this window open. It should say it's listening on port 34872.
2. In Studio: **Plugins** tab → **Rojo** → **Connect**.
3. In the Explorer you should now see:
   - `ReplicatedStorage → Shared`
   - `ServerScriptService → Server`
   - `StarterPlayer → StarterPlayerScripts → Client`
4. Press **Play**. You should spawn as a cube on a giant `ESC` key. 🎉
5. **File → Save to Roblox** to keep the scripts in your place.

---

## Every time there's an update

1. GitHub Desktop → **Fetch origin** → **Pull origin**.
2. If `rojo serve` is still running and connected, Studio updates by itself. If not, repeat step 4.
3. Playtest and tell me what happened (see below).

## Telling me what happened

The most useful thing you can send me is the **Output** window (**View → Output**):

- Red lines are errors. Copy and paste them to me exactly, including the script name and line number.
- Orange lines are warnings. Send those too if something's acting up.

Also tell me what you saw versus what you expected. For example: "the jump after the third SPACE key is too far" or "the coin counter didn't go up".

## Testing shortcuts (Studio only)

These flags at the bottom of `src/shared/Config.luau` only work in Studio playtests. They do nothing in the live game.

| Flag | What it does |
|---|---|
| `Config.StudioUnlockAllStages = true` | Every stage is unlocked, so you can jump straight to stage 10 from the **Stages** menu |
| `Config.StudioGrantGravityCoil = true` | You get the Gravity Coil without buying it |
| `Config.StudioGrantVip = true` | You get VIP (2x coins, VIP cosmetics, VIP lounge door) |

Turn them back to `false` before publishing. They're harmless live, but it keeps your tests honest.

## Uploading the sounds and the song

The game works without this step, using Roblox placeholder sounds and no music. To use the real ones:

1. In Studio: **View → Asset Manager → Bulk Import**, or the Creator Hub: **Creations → Development Items → Audio → Upload Asset**.
2. Upload every file in `assets/sounds/` (original clicks made for this game) and your song file.
3. Right-click each one → **Copy Asset ID**.
4. Paste them into the code:
   - Sound effects go in `Config.Sounds` in `src/shared/Config.luau`. Each line says which file it's for. Write each as `"rbxassetid://123456789"`.
   - The song goes in `soundId` of `music_geometry` in `src/shared/Cosmetics.luau` (`Cosmetics.Music`).
5. Audio has to pass Roblox moderation and be allowed for your experience. If it's private, open the asset's settings and give your game permission to use it.

**Adding more songs later:** add another entry to `Cosmetics.Music` with a new `id`, a `name`, a `credit`, its `soundId` and a coin `price`. It shows up in **Shop → Music**, where players unlock it with coins and switch between songs. Songs are never sold for Robux.

## Things that are normal for now

- **Placeholder sounds** until you do the upload step above. Some sounds, like the key release and portal whoosh, are silent until then.
- **No music** until the song's id is pasted in.
- **The Robux buttons say "Coming soon"** until you create the products (see below).
- **The global leaderboard is empty in Studio.** It only fills in the live game, and it refreshes every 90 seconds.

## Turning on Robux products (when you're ready)

1. Creator Dashboard → your game → **Monetization → Developer Products**. Create these:
   - **Skip Stage** (suggested 15–25 Robux)
   - **250 Coins** (suggested ~25 Robux) and **1,500 Coins** (suggested ~99 Robux)
   - **1 Wheel Spin** (suggested ~15 Robux) and **5 Wheel Spins** (suggested ~59 Robux)
   - One product for each Robux cosmetic in `Config.CosmeticProducts`: Galaxy, Lava, Toxic, Ghost and Chrome cubes, Shades and Robot faces, Gold outline, Galaxy trail (suggested 49–149 Robux each)
2. **Monetization → Passes**: create **VIP** (suggested ~199 Robux) and **Gravity Coil** (suggested ~99 Robux).
3. Copy each id into `Config.Products`, `Config.CosmeticProducts` and `Config.GamePasses` in `src/shared/Config.luau`.

The wheel's chances are shown in the Spin menu, which Roblox requires for paid random rewards. In countries where Roblox restricts paid random items, players aren't offered paid spins; they still get the free daily spin.
