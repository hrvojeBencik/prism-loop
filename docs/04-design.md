# Prism Loop: Design

Status: approved, 2026-10-16

## Design system

### Colours
| Role | Hex |
|---|---|
| Background | #0E0F1A |
| Surface | #1A1C2E |
| Belt | #2A2D45 |
| Text primary | #F4F5FA |
| Text secondary | #9A9DB8 |
| Danger pulse | #FF3B5C |
| Item colour 1, circle | #FF4D6D |
| Item colour 2, triangle | #FFC23D |
| Item colour 3, square | #3DDC97 |
| Item colour 4, hexagon | #4D9DFF |
| Bomb | #2B2B2B with #FF7A1A fuse |
| Mystery | #7A7D95 |

Each world shifts the background hue. The item colours stay the same in every world.

### Typography
- Family: Nunito, from Google Fonts, bundled in the build.
- Scale in px at 1080 px width: 96 level number, 56 title, 40 button, 32 body, 24 caption.

### Spacing and shape
- Spacing scale in px at 1080 px width: 8, 16, 24, 32, 48, 64.
- Corner radii: 16 for buttons, 24 for panels, full for items.
- No drop shadows. Depth comes from glow and value contrast.

## Screen list
| Screen | States | Notes |
|---|---|---|
| Level map | Default, daily available, daily done | Next level node pulses |
| Game | Tutorial, playing, high pressure, slow-motion win | Pressure above 80% turns the belt edge red |
| Pause | Default | Blurs the game behind it |
| Win | 1, 2 or 3 stars | Stars land one by one |
| Lose | Continue available, continue used | Continue hides after one use |
| Settings | Default | Toggles and skin picker |
| Streak popup | Increase, milestone, freeze used, reset | Flame grows at 3, 7, 14 and 30 days |

## Component inventory
| Component | Variants | Used on |
|---|---|---|
| BeltItem | 4 colours, locked, bomb, mystery | Game |
| Prism | 2 to 5 exits, skins | Game |
| Bin | 4 colours, trash, timed | Game |
| PressureMeter | Normal, warning, danger | Game |
| LevelNode | Locked, unlocked, current, 0 to 3 stars | Level map |
| StreakFlame | 5 sizes | Level map, Streak popup |
| PrimaryButton | Default, pressed, disabled | All screens |
| Toggle | On, off | Settings |

## Interaction rules
- Input: a tap anywhere rotates the prism on touch-down.
- In two-prism levels the left and right screen halves map to the two prisms.
- Taps during a rotation queue and play in order.

### Animation timings
| Moment | Animation | Duration |
|---|---|---|
| Prism rotation | Elastic overshoot of 8 degrees, active exit glows | 90 ms |
| Item sort | Pull to exit, squash and stretch, pop into bin, colour sparks | 180 ms |
| Bin fill | Liquid wobble | 400 ms |
| Bin full | Burst | 300 ms |
| Item pass | Gentle wobble | 150 ms |
| High pressure, above 80% | Belt edge pulse, music low-pass filter | 1000 ms loop |
| Combo step | Sort pitch rises one note per step up to step 8, trail on prism | Same as item sort |
| Level win | Slow motion at 0.3x on the last sort | 600 ms |
| Win stars | Each star lands with a screen shake of 6 px | 250 ms each |
| Scene change | Fade | 200 ms |

### Haptics map
| Event | Pattern |
|---|---|
| Prism tap | 10 ms at 0.3 strength |
| Correct sort | 15 ms at 0.5 strength, plus 0.05 per combo step up to 0.9 |
| Bin full | 20 ms, 60 ms gap, 20 ms, at 0.7 strength |
| Bomb into trash | 40 ms at 0.8 strength |
| High pressure | 12 ms at 0.4 strength every 1000 ms |
| Win | 15, 20 and 30 ms pulses at 0.4, 0.6 and 0.9 strength, 50 ms apart |
| Lose | 250 ms at 0.5 strength |

## Assets
| Asset | Source |
|---|---|
| Items, prism, bins, belt | Godot shapes and shaders, made by Claude |
| Particles | Godot GPUParticles2D, made by Claude |
| Level map background | Gemini image generation, one per world |
| App icon and store art | Gemini image generation |
| Font | Nunito, Google Fonts, SIL Open Font License |
| Sound effects | Generated with jsfxr and tuned by Claude |
| Music loop | One royalty-free loop, licence checked before use |

## Open questions
- Which royalty-free music loop is used? Owner: Hrvoje. Decide by: 2026-11-30.
