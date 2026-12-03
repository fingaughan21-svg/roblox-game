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

## Things that are normal for now

- **Sounds are placeholders.** These are Roblox's built-in clicks and pings. Pick proper ASMR keyboard sounds in **Toolbox → Audio** and paste their ids into `src/shared/Config.luau` (`Config.Sounds`), or send me the ids and I'll do it.
- **No music yet.** Add a track id per stage in `src/shared/Stages.luau` (`musicId`). Only use audio you have the rights to, such as Roblox's licensed library in the Toolbox.
- **The Robux buttons say "Coming soon"** until you create the products (see below).

## Turning on Robux products (when you're ready)

1. Creator Dashboard → your game → **Monetization → Developer Products**. Create:
   - **Skip Stage** (suggested 15–25 Robux)
   - **250 Coins** (suggested ~25 Robux)
   - **1,500 Coins** (suggested ~99 Robux)
2. **Monetization → Passes**: create **VIP** (suggested ~199 Robux).
3. Copy each id into `Config.Products` / `Config.GamePasses` in `src/shared/Config.luau`.

To try VIP items in Studio without buying the pass, set `Config.StudioGrantVip = true` (it does nothing in the live game).
