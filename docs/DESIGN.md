# Cube Jump: design notes

**Pitch:** an ASMR keyboard escape obby with a neon rhythm-platformer look. You're a cube hopping across giant clicky keyboard keys, from `ESC` to `ENTER`, through 10 stages that get harder and change colour as you go.

**Originality rule:** the look follows the *vibe* of rhythm platformers: neon, geometric cubes, spikes, beat-pulsing lighting, and a colour run from stage to stage. There are **no** borrowed names, level titles, icons, characters, logos or music. Stage names are our own. Keep it that way to avoid IP takedowns.

## Stages

| # | Name | Colour | New thing |
|---|------|--------|-------|
| 1 | Neon Start | Blue | Very easy. Normal keys and one SHIFT checkpoint. |
| 2 | Bassline | Magenta | Moving keys |
| 3 | Frostbyte | Green | Crumbling keys |
| 4 | Heatwave | Red | **Low-gravity portal**: floaty, longer jumps |
| 5 | Skyline | Orange | **Speed portal**: faster running, wider gaps |
| 6 | Grip Shift | Yellow | **Mini portal**: tiny cube, tunnel roofs, short hops |
| 7 | Spring Loaded | Green | Speed and low gravity together |
| 8 | Afterglow | Light blue | All three portal types |
| 9 | Orbit | Dark blue | All three, longer sections |
| 10 | Overclock | Turquoise | **Boss stage**: an evil cube chases you |

Each portal has an exit portal that sets things back to normal. Key spacing inside a portal section is tuned for that mode, so every jump stays makeable. All tuning lives in `src/shared/Stages.luau` (the `sections` and `boss` fields).

**Gravity portal:** this is *low* gravity, not upside-down. Upside-down walking would need a custom character controller. That's possible later, but it's a big job and easy to make buggy on mobile.

## The lobby

Players join into a lobby and walk into the **PLAY** portal to go to their current stage. Finishing stage 10, or pressing **Lobby**, brings them back. In the lobby:
- **THIS SERVER** board: everyone in the server, ranked by highest stage.
- **TOP PLAYERS** board: the global top 10 (OrderedDataStore).
- Booths with walk-up prompts: Stages terminal, Prize Wheel, Shop counter, Daily chest.
- Trampolines, a VIP lounge (only VIPs can walk through its door), and a music credit sign.

## Spin wheel

- One free spin a day. Extra spins are a Robux product, or won from the wheel itself.
- Prizes are coins, an extra spin, or the wheel-only **Lucky Clover** cube.
- The exact odds are listed next to the wheel. The server picks the prize; the wheel animation just shows it.
- Players in places where Roblox restricts paid random items (PolicyService) aren't offered paid spins.

## How the profitability briefing shaped the build

The briefing (Dec 2026) says to build in this order: core loop → persistent progression and return hooks → co-play → analytics → a balanced store. Here's how each part maps.

### 1. Fast first-session payoff
- A small lobby with the PLAY portal in front of you when you spawn, and a hint pointing to it. You're on stage 1 within seconds. There's no tutorial wall.
- The first two keys of every stage are always easy normal keys.
- A single hint for new players: "Hop across the keys and reach the ENTER key!"
- Constant feedback: every key clicks down with a sound, there's a live **progress %** bar, a run timer and an attempt counter.

### 2. Layered progression
| Horizon | What it is |
|---|---|
| Moment to moment | Key clicks, coins, SHIFT checkpoints, progress % |
| Session (10–15 min) | Clearing the next stage or two, first-clear coin bonus |
| Multi-session | Unlocking all 10 stages, buying cube colours and trails |
| Long term / mastery | Personal **best times** on every stage (only full runs from ESC count), Prism cube (1,500 coins) |

After each clear, the banner previews the next stage and how many coins until your next unlock. That's the briefing's "preview the next unlock before exit".

### 3. Daily reasons to return
- **Daily reward** with a 7-day ladder (25 → 150 coins).
- Streaks have a **catch-up rule**: you can miss one day without losing your streak. No punishing countdowns.
- Returning players get a toast when the reward is ready. New players aren't interrupted by it.

### 4. Social gravity
- **Friend bonus:** +20% coins while a friend is in the same server. Shown on the HUD.
- Leaderboard (Stage, Coins) on the player list, plus the server and global boards in the lobby.

### 5. Ethical purchase architecture
| Type | Item | Guardrail |
|---|---|---|
| Low-price entry | 250 coins | Optional. Everything can be earned in play. |
| Repeatable consumable | Skip Stage | Only shown on your newest stage, never needed |
| Value bundle | 1,500 coins | Clear amount shown |
| Durable pass | VIP: 2x coins, VIP Gold cube, VIP trail, lounge | Cosmetic plus convenience, no exclusive levels |
| Durable pass | Gravity Coil | Fun, but coil runs don't count for best times or leaderboards |
| Paid random | Wheel spins | Odds shown; one free spin a day; hidden where restricted |
| Cosmetics | Cube colours, faces, outlines, trails | Most are bought with coins; a premium set is Robux-only |
| Music | Songs | Coins only, never Robux |

All 10 stages, every gameplay feature and almost all cosmetics are free. Nothing is pay-to-win.

### 6. Measurement
Analytics events go to Creator Dashboard → Analytics:
- **Onboarding funnel:** Joined → First checkpoint → Cleared stage 1 → 2 → 3
- **Progression:** start and complete per stage
- **Economy:** coins in by source (gameplay, daily, Robux) and coins out (shop)
- **Custom:** skips, Robux purchases

Watch first-play bounce, D1/D7 and where the onboarding funnel drops. Fix the biggest drop first.

### 7. Technical quality
- Progress saves on a timer, on leave and on shutdown, with retries. If a save can't load, the player is asked to rejoin instead of being given a blank save that would overwrite theirs.
- Robux receipts are only marked granted after the reward is applied and saved, and each purchase id is recorded so nobody is ever charged without getting their item, or granted twice.
- Requests from players' devices are rate-limited and checked on the server.
- Works on mobile: touch-sized buttons placed clear of the thumbstick and jump button.

## Deliberately deferred (per the briefing's "defer until retention is proven")
- Per-stage best-time leaderboards
- Weekly challenge / rotating stage modifiers
- Co-op events, trading, more Robux items
- More stages (the system makes this cheap; add them once stages 1–10 retain)

## Roadmap ideas, in rough priority
1. Playtest and tune stages 1–3 until a brand-new player clears stage 1 in about 60–90 seconds.
2. More songs for the music shop.
3. Per-stage best-time leaderboards.
4. Weekly "Remix" stage with a leaderboard reset (the weekly live-ops beat).
5. Stages 11–15 as the first content update.
