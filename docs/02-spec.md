# Prism Loop: Functional Spec

Status: approved, 2026-10-16

## Features

### Belt
- The belt is a closed track with a fixed number of slots.
- Each slot is empty or holds one item.
- The belt starts at the base speed defined per level and speeds up through the pressure ramp.
- Items move with the belt and never leave it except through the prism.

### Item
- Every item has one colour from the level's colour set.
- Every colour has its own shape: circle, triangle, square or hexagon.
- An item has at most one modifier: locked, bomb or mystery.

### Prism
- The prism sits at one fixed point on the belt.
- The prism has one exit per colour in the level, plus a trash exit when the level has bombs.
- One exit is active at a time.
- The active exit is drawn solid. Inactive exits are drawn as faint arcs with their colour's shape inside.
- Two ticks mark the exits a right tap and a left tap make active.
- A tap on the right half of the screen rotates the prism one exit clockwise.
- A tap on the left half rotates it one exit counter-clockwise. See decision 017.
- When an item reaches the prism and the active exit matches its colour, the item leaves the belt into that bin.
- When the active exit does not match, the item passes the prism and continues around the belt.
- A passing item causes no penalty.

### Two-prism levels
Not applicable: dropped from version 1, because left and right taps now turn the single prism both ways. See decision 018.

### Bin
- Each colour has one bin.
- Each bin has a target count defined per level, with a default of 6.
- A bin that reaches its target is full and accepts no more items.
- A full bin's exit is removed from the prism. The remaining exits share the ring evenly.
- Bins sit in an arc under the prism. Each bin shows its count as "n/target".
- A chute line joins the active exit to its bin.
- The active exit after a removal is the next open exit clockwise.

### Feeder
- The feeder inserts items into empty slots at a fixed point on the belt.
- The feeder follows the level's item sequence, or a seeded random sequence.
- The feeder inserts one item every feed interval, defined per level.
- The feeder stops when it has inserted every item the bins need.

### Pressure ramp
- Each correct sort multiplies the belt speed by `ramp_per_sort` (1.02 by default).
- The feed interval is the base feed interval divided by the same speed multiple.
- The ramp stops at `ramp_max` (1.4 by default) times the base belt speed, which puts the feed interval at 0.71 times its base.
- Levels from 2 onward hold 2 to 3 times as many items as the belt has slots.

### Modifiers
| Modifier | Rule |
|---|---|
| Locked | A chain covers the item. Its first arrival at the prism passes without sorting and breaks the chain. That pass does not reset the combo. |
| Bomb | A grey ball with a cross. It sorts only into the trash exit. When a bomb passes the prism, the empty slot behind it fills with debris until the bomb is sorted. |
| Mystery | The item shows grey until it is 25% of the belt length before the prism. Then its colour appears with a 200 ms flip. |
| Timed bin | The bin closes after a set number of seconds of play. A bin that closes before it is full loses the level with "Time's up". |

- A level with bombs adds a trash exit to the prism and a trash bin. The trash bin has no target.
- Debris counts as an occupied slot, never sorts and never resets the combo when it passes.
- A sorted bomb counts toward the combo but toward no bin.
- A timed bin shows a hairline ring that empties as its time runs out; below 5 seconds the ring pulses white.
- The timer pauses whenever the belt is held or the game is paused.
- See decision 019.

### Win and lose
- The player wins when every bin is full.
- The player loses when every belt slot is occupied.
- The player loses when a timed bin closes before it is full.
- Belt pressure is the number of occupied slots divided by total slots.

### Danger readout
- Every empty slot shows a small socket dot on the belt.
- A counter in the centre of the loop shows the number of free slots, labelled "FREE SPACES" ("FREE SPACE" at 1).
- Danger never uses red or orange, because those are ball colours. See decision 014.
- At 50% free or more the counter shows at 38% opacity.
- Below 50% free the counter shows at full white.
- At 2 free slots or fewer the counter throbs every 1000 ms, the belt edge glows white and the heartbeat haptic plays every 1000 ms.
- Danger brake: below 60% free the belt slows linearly, down to 0.45 times its speed at 2 free slots or fewer.
- The brake changes by at most 0.4 per second, so the belt never jerks. See decision 016.

### Near miss
- A near miss is an item passing the prism while 1 slot or fewer is free.
- A near miss plays slow motion at 0.5x for 300 ms, shows "SO CLOSE" under the counter for 1000 ms and plays the heartbeat haptic.
- Near misses do not repeat within 2000 ms.

### Goal bar
- The top bar shows sorted items out of total items as a thin bar and the text "sorted/total".

### Faster marker
- When the speed multiple first passes 1.1, 1.2, 1.3 and 1.4, a "FASTER" hairline streak runs once along the belt.

### Light drawing
- Each sorted item records the path it travelled, from the feeder to the prism.
- Each colour has its own lane inside the belt, and each extra lap moves the line further in.
- Nothing draws during play, so the board stays clean.
- The win screen paints the drawing in sort order over 1200 ms, captioned "EVERY SORT DRAWS A LINE".
- Overlapping lines add up, so colours sorted often glow brighter.

### Stars
A miss is a ball that reaches the prism and goes past it. A locked ball's forced first pass and debris are not misses (decision 025).

| Misses during the level | Stars |
|---|---|
| 0 or 1 | 3 |
| 2 to a quarter of the level's balls, rounded down | 2 |
| More | 1 |

- The Win screen shows the best combo as its main stat, with the level time beside it.
- The Lose screen title is "So close" when 75% or more of the items were sorted, otherwise "Belt full".
- The Lose screen shows "n sorts from clear" and a small bar per bin.

### Continue
- After a loss, the player can watch a rewarded ad once per level attempt.
- The continue removes the 3 items nearest to the feeder from the belt and resumes play.
- Removed items go back to the end of the feeder queue, so every bin can still fill.

### Combo
- Each consecutive correct sort increases the combo counter by 1.
- An item that passes the prism resets the combo counter to 0.
- The combo counter raises the pitch of the sort sound and the strength of the sort haptic, up to step 8.
- From combo 2, "×n" pops above the prism in the colour of the sorted item.

### Level progression
- The game has 60 levels in 4 worlds of 15 levels.
- Level 1 is unlocked at install.
- Winning a level unlocks the next level.
- The player can replay any unlocked level to improve its stars.

| Levels | Content introduced |
|---|---|
| 1 | 2 colours, 3 items per bin, fewer items than slots, tutorial |
| 2 to 5 | 2 colours, pressure ramp active |
| 6 to 15 | 3 colours |
| 16 to 25 | Locked items |
| 26 to 35 | 4 colours and bombs |
| 36 to 45 | Mystery items |
| 46 to 60 | Timed bins and combinations of every modifier |

- Levels are grouped in 4 worlds of 15: levels 1 to 15, 16 to 30, 31 to 45 and 46 to 60.
- The level that introduces a modifier is easier than the level before it, so difficulty rises in a saw-tooth.
- Level numbers are tuned with the difficulty simulator; see decision 020.

### Level map
- The level map is a vertical path of 60 nodes, bottom to top, with a header at the start of each world.
- Each node shows its number and its best stars. Locked nodes are dim; the next level to play pulses.
- Tapping an unlocked node starts that level.
- The map scrolls to the next level to play when it opens.


### Level 1
- Level 1 has 2 colours and 3 items per bin.
- Level 1 holds fewer items than belt slots, so it cannot be lost.
- The first item reaches the prism within 2 seconds of the tutorial's first tap.
- A typical player finishes level 1 in 20 seconds.

### Tutorial
- The tutorial runs on the first play of level 1.
- Each step ends when the player performs the step's action. No step has a button.

| Step | Trigger | Shows | Ends when |
|---|---|---|---|
| 1 | Level start; the belt waits | Dim overlay with a spotlight on the prism, a tap ripple on each side and "Tap left or right to turn the prism" | The player taps |
| 2 | The first item is 1.5 slots from the prism; time scale 0.4 | Spotlight on the item and the active exit, "Match the bottom colour to the ball" | That item is sorted |
| 3 | The first sort lands | Arrow to the bins, "Fill every bin to win" | 2 seconds pass |
| 4 | The third sort lands | Arrow to the free counter, "Don't let the belt fill up" | 2 seconds pass |

- A missed item in step 2 repeats step 2 when it next approaches the prism.
- The tutorial is not shown again after it completes.

### New element banner
- A one-line banner appears at the top of the play area the first time a level introduces a new colour or modifier.
- The banner shows for 2500 ms and never blocks input.
- Each banner shows once.

### Pause
- The pause button sits in the top-right corner.
- The pause sheet holds Resume, Restart and Level map.
- Debug builds also hold Replay tutorial.

### Daily streak
- The streak counts consecutive local calendar days on which the player won at least one level or the daily challenge.
- A day without a win consumes one streak freeze if the player has one.
- A day without a win and without a freeze resets the streak to 0.
- The player receives 1 free streak freeze every Monday, with a maximum of 2 held.
- The player can earn 1 extra streak freeze by watching a rewarded ad, once per day.
- A device clock moved backwards never changes the streak.
- Streak milestones at 3, 7, 14 and 30 days each unlock one prism skin.

### Daily challenge
- One daily challenge level exists per local calendar date.
- The level is generated from a seed derived from the date.
- The same date produces the same level on every device.
- Winning the daily challenge counts as a win for the streak.
- The daily challenge unlocks after the player wins level 5.

### Prism skins
- A prism skin changes the prism's colour treatment and particle style.
- Skins have no effect on gameplay.
- The player selects the active skin in Settings.
- The skins are Ink (default), Ember (3 days), Tide (7 days), Aurora (14 days) and Gold (30 days) (decision 022).

### Reminder notification
- The game schedules one local notification at 19:00 local time.
- The notification fires only when the player has no win that day and has a streak of 1 or more.
- The notification text names the current streak length.
- The player can turn the reminder off in Settings.

### Ads
- An interstitial ad shows after a won level, starting from level 8.
- At most one interstitial shows every 2 levels and every 90 seconds.
- An interstitial never shows after a loss.
- Rewarded ads serve the continue and the extra streak freeze.

### Remove ads purchase
- A single non-consumable purchase removes interstitial ads permanently.
- Rewarded ads stay available after the purchase.
- Settings contains a "Restore purchases" button.

### Settings
- Haptics on or off. Default on.
- Sound on or off. Default on.
- Music on or off. Default on.
- Reminder on or off. Default on.
- Active prism skin.
- Restore purchases.

## User flows

### First launch
1. The player opens the game.
2. The game shows the Game screen with level 1 and a tutorial prompt.
3. The player wins level 1.
4. The Win screen shows stars and a "Next" button.
5. The player taps "Next" and level 2 starts.

### Returning player
1. The player opens the game.
2. The Level map screen shows the next unlocked level highlighted and the streak counter.
3. The player taps the highlighted level.
4. The Game screen starts that level.

### Losing and continuing
1. The belt fills and the player loses.
2. The Lose screen offers "Continue (ad)" and "Retry".
3. The player taps "Continue (ad)" and a rewarded ad plays.
4. The game removes 3 items and resumes play.

### Daily challenge
1. The player taps the daily challenge node on the Level map screen.
2. The Game screen starts the daily level.
3. The player wins.
4. The streak increases and the Streak popup shows the new count.

### Streak milestone
1. The player's streak reaches 3, 7, 14 or 30 days.
2. The Streak popup shows the unlocked prism skin.
3. The player taps "Equip" or "Later".

## Data model

### SaveData
| Field | Type | Required | Meaning |
|---|---|---|---|
| version | int | yes | Save format version, starting at 1 |
| highest_unlocked_level | int | yes | Highest playable level number |
| stars | Dictionary[int, int] | yes | Level number to best stars, 0 to 3 |
| streak | StreakState | yes | Streak data |
| settings | Settings | yes | Player settings |
| unlocked_skins | Array[String] | yes | Skin ids the player owns |
| ads_removed | bool | yes | True after the Remove ads purchase |
| tutorial_done | bool | yes | True after the level 1 tutorial completes |
| seen_banners | Array[String] | yes | Ids of new element banners already shown |
| levels_since_interstitial | int | yes | Won levels since the last interstitial |
| last_interstitial_unix | int | yes | Time of the last interstitial |

### StreakState
| Field | Type | Required | Meaning |
|---|---|---|---|
| count | int | yes | Current streak length in days |
| best | int | yes | Longest streak reached |
| last_win_date | String | no | Local date of the last counted win, ISO format |
| freezes | int | yes | Streak freezes held, 0 to 2 |
| last_free_freeze_date | String | no | Monday on which the last free freeze was granted |
| last_ad_freeze_date | String | no | Date on which an ad freeze was last earned |

### Settings
| Field | Type | Required | Meaning |
|---|---|---|---|
| haptics | bool | yes | Haptics enabled |
| sound | bool | yes | Sound effects enabled |
| music | bool | yes | Music enabled |
| reminder | bool | yes | Evening reminder enabled |
| skin_id | String | yes | Active prism skin id |

### LevelData
| Field | Type | Required | Meaning |
|---|---|---|---|
| number | int | yes | Level number, 1 to 60, or 0 for the daily challenge |
| track | Curve2D | yes | Belt path |
| slot_count | int | yes | Number of belt slots |
| belt_speed | float | yes | Belt speed in slots per second |
| feed_interval | float | yes | Seconds between feeder inserts |
| colors | Array[int] | yes | Colour ids used in the level |
| bin_target | int | yes | Items needed per bin |
| prisms | Array[PrismData] | yes | One or two prisms with position and exits |
| feeder_position | float | yes | Feeder position along the belt in slot units |
| sequence | Array[int] | no | Fixed colour order; empty means a seeded random order |
| rng_seed | int | yes | Random seed used when sequence is empty |
| ramp_per_sort | float | yes | Speed multiplier per correct sort, default 1.02 |
| ramp_max | float | yes | Maximum belt speed multiple, default 1.4 |
| locked_share | float | yes | Share of items that start locked, 0 to 1 |
| mystery_share | float | yes | Share of items that start as mystery items, 0 to 1 |
| bomb_count | int | yes | Bombs mixed into the item sequence |
| timed_bins | Dictionary | yes | Colour to seconds of play before that bin closes |

## Screens
| Screen | Purpose | Entry from | Leads to |
|---|---|---|---|
| Level map | Choose a level, see streak and daily challenge | App launch, Win, Lose, Pause | Game, Settings, Streak popup |
| Game | Play a level | Level map, Win "Next", First launch | Pause, Win, Lose |
| Pause | Pause play; prototype level switcher | Game | Game, Level map, Settings |
| Win | Show the light drawing, stars, best combo and time | Game | Game (next level), Level map, Streak popup |
| Lose | Show sorts left to clear and bin progress, offer retry or continue | Game | Game, Level map |
| Settings | Change settings and skin | Level map, Pause | Previous screen |
| Streak popup | Show streak gain or milestone | Win, Level map | Previous screen |

## Non-functional requirements
- Frame rate is a steady 60 fps on the reference Android device.
- Frame rate is 120 fps on 120 Hz iPhones and Android devices.
- No frame takes longer than 25 ms during play on the reference device.
- A tap changes the prism on the same frame as the touch-down event.
- The prism rotation animation lasts 90 ms.
- Taps during a rotation queue up and never drop.
- The game is fully playable offline. Ads and analytics need a network.
- Every colour has a distinct shape for colourblind players.
- Touch targets are at least 48 by 48 dp.
- Minimum platforms are iOS 15 and Android 7 (API 24).
- Install size is below 80 MB.
- The language is English only.
- The orientation is portrait only.

## Type-specific
- Monetisation: interstitial and rewarded ads through AdMob, and one Remove ads purchase at 3.99 USD.
- Progression: 60 levels with stars, a daily challenge and a daily streak with skin rewards.
- Session length: 1 to 3 minutes per level, with a target session of 3 to 8 minutes.

## Open questions
- What is the exact text of the reminder notification? Owner: Hrvoje. Decide by: 2026-11-30.
- How do two-prism levels (36 to 45) take input, now that the screen halves turn one prism both ways? Owner: Claude. Decide by: 2026-11-30.
