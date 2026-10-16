# Prism Loop: Idea

Status: approved, 2026-10-16

## Problem
Players who want a short, satisfying game between tasks pick from two kinds of game today.
One-tap reflex games such as Color Switch and Flappy Bird feel great for minutes, then punish players with instant death and lose them quickly.
Colour sort puzzles such as water sort and ball sort are calm and long-lived, but the category is crowded with near-identical clones.
The 2026 sort puzzles that retain best are the ones that add motion to sorting, such as Pixel Flow, Sand Loop, Marble Sort and Yarn Loop.
No game yet combines a one-tap rotating colour wheel with a looping conveyor sort.

## Target user
A phone owner with 2 to 10 spare minutes, such as on a commute, in a queue or before sleep.
They want one more satisfying level and a reason to come back tomorrow.

## Value
- Each tap gives an immediate, tactile reward through animation, sound and haptics.
- A missed item comes around again, so failure feels fair and builds slowly.
- Each level takes 1 to 3 minutes and fits a short break.
- A daily streak and a daily challenge give a reason to open the game every day.

## Scope in
- Core mechanic: a looping belt, a tap-to-rotate prism and colour bins.
- 60 hand-tuned levels in 4 worlds.
- Level modifiers: locked items, bombs, two prisms, mystery items and timed bins.
- Star rating per level.
- Pressure ramp and a visible free-space counter.
- Action-gated tutorial on level 1.
- Minimal Ink visual style.
- Level map.
- Daily streak with streak freezes and prism skin rewards.
- Daily challenge level generated from the date.
- One local evening reminder notification.
- Haptics, sound and juice on every player action.
- GameAnalytics events for retention and level funnel.
- Interstitial and rewarded ads through AdMob.
- One "Remove ads" in-app purchase.
- iOS and Android store builds.

## Scope out
- Accounts and cloud save. Version 1 is a market test and device-local save is enough.
- Coin economy and shop. Version 1 measures retention before monetisation depth.
- Leaderboards and live events. These need a backend that is not justified before retention is proven.
- More than 60 levels. Content scales only after the retention targets are met.
- Localisation beyond English. Version 1 tests one market first.

## Success criteria
- Day 1 retention is 35% or higher.
- Day 7 retention is 12% or higher.
- No single level loses more than 15% of the players who start it.
- The game holds 60 fps on a mid-range Android device during the busiest level.
- Version 1 ships to both stores.

## Open questions
- Which mid-range Android device is the 60 fps reference device? Owner: Hrvoje. Decide by: 2026-10-23.
- Is "Prism Loop" the store name, or only a working name? Owner: Hrvoje. Decide by: 2026-11-30.
