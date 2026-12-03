# Cube Jump: design notes

**Pitch:** an ASMR keyboard escape obby with a neon rhythm-platformer look. You're a cube hopping across giant clicky keyboard keys, from `ESC` to `ENTER`, through 10 stages that get harder and change colour as you go.

**Originality rule:** the look follows the *vibe* of rhythm platformers: neon, geometric cubes, spikes, beat-pulsing lighting, and a colour run from stage to stage. There are **no** borrowed names, level titles, icons, characters, logos or music. Stage names are our own. Keep it that way to avoid IP takedowns.

## Stages

| # | Name | Colour | Notes |
|---|------|--------|-------|
| 1 | Neon Start | Blue | Very easy. Mostly normal keys and one SHIFT checkpoint. |
| 2 | Bassline | Magenta | Introduces moving keys. |
| 3 | Frostbyte | Green | Introduces crumbling keys. |
| 4 | Heatwave | Orange | More spikes. |
| 5 | Skyline | Purple | Double spike ridges start. |
| 6 | Grip Shift | Teal | |
| 7 | Spring Loaded | Red | More SPACE bounce keys. |
| 8 | Afterglow | Pink | |
| 9 | Orbit | Indigo | |
| 10 | Overclock | Lime | Hardest: widest gaps, most hazards. |

All tuning lives in `src/shared/Stages.luau`. To add a stage, add an entry there.

## How the profitability briefing shaped the build

The briefing (Dec 2026) says to build in this order: core loop → persistent progression and return hooks → co-play → analytics → a balanced store. Here's how each part maps.

### 1. Fast first-session payoff
- No lobby and no tutorial wall. You spawn on stage 1 and are hopping keys within seconds.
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
- Leaderboard (Stage, Coins) on the player list.

### 5. Ethical purchase architecture
| Type | Item | Guardrail |
|---|---|---|
| Low-price entry | 250 coins | Optional. Everything can be earned in play. |
| Repeatable consumable | Skip Stage | Only shown on your newest stage, never needed |
| Value bundle | 1,500 coins | Clear amount shown |
| Durable pass | VIP: 2x coins, VIP Gold cube, VIP trail | Cosmetic plus convenience, no exclusive levels |
| Cosmetics | Cube colours, trails | Bought with coins |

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
- Global best-time leaderboards (OrderedDataStore)
- Weekly challenge / rotating stage modifiers
- Co-op events, trading, more Robux items
- More stages (the system makes this cheap; add them once stages 1–10 retain)

## Roadmap ideas, in rough priority
1. Playtest and tune stages 1–3 until a brand-new player clears stage 1 in about 60–90 seconds.
2. Real ASMR sound set and per-stage music from the licensed library.
3. Global and friends best-time leaderboards per stage.
4. Weekly "Remix" stage with a leaderboard reset (the weekly live-ops beat).
5. Stages 11–15 as the first content update.
