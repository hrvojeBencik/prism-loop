# 028: Raised surfaces, icons and a streak explainer

Status: approved, 2026-10-17

## Context
Playtest 2: the pause menu, settings, map header and result screens looked plain, and a player could not tell what the map's flame (which read as a drop) and "1 freeze" meant.

## Options considered
1. Keep flat text buttons on the background and only tidy spacing.
2. Add one raised surface colour for cards and sheets, hairline vector icons, and a sheet that explains the streak and freezes.

## Choice
Option 2. Surfaces are #151518 with a #26262B hairline edge and 40 px corners. Still no shadows and no gradients.

## Reason
Grouping into cards gives the screens depth while colour stays reserved for balls, the prism and rewards. The explainer answers "what is this?" where the question comes up.

## Consequences
New components: InkIcon, IconButton, InkRow (settings rows with switches), SkinSwatch, StreakChip, StarChip, DailyCard and StreakSheet. The map header holds the streak chip (flame and freezes), the star total and a gear; the daily challenge is a card under it. The pause menu is a bottom sheet with quick Sound and Haptics toggles. The win screen shows best combo, time and misses in a stats card. On the lose screen "Clear 3 spaces" is the primary button when the continue is available.
