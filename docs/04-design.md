# Prism Loop: Design

Status: approved, 2026-10-16

## Design system

The visual direction is Minimal Ink: matte black, hairline geometry, light type, and colour only on balls, the prism and rewards.
See decision 010.

### Colours
| Role | Hex |
|---|---|
| Background | #0B0B0D |
| Belt track | #1D1D21 |
| Hairlines and outlines | #3A3A40 |
| Empty socket and inactive segment | #2C2C30 |
| Text secondary | #8E8E93 |
| Text primary and primary button | #F5F5F7 |
| Danger glow (2 free slots or fewer) | #F5F5F7 at 35% |
| Item colour 0, circle | #FF375F |
| Item colour 1, triangle | #FFD60A |
| Item colour 2, square | #30D158 |
| Item colour 3, hexagon | #0A84FF |

Glow uses HDR copies of the item colours, and white for danger. Nothing else glows.
Red and orange never signal danger, because they are ball colours (decision 014).

### Typography
- Family: Inter, bundled in the build.
- Big numbers and titles: Inter ExtraLight 200.
- Labels: Inter SemiBold 600, uppercase, letter spacing 16 px at 1080 px width.
- Scale in px at 1080 px width: 288 free counter, 152 result title, 60 button, 52 body, 40 label.

### Spacing and shape
- Spacing scale in px at 1080 px width: 8, 16, 24, 32, 48, 64, 96.
- Lines are 4 px at 1080 px width.
- Corner radii: full for buttons, 24 for bins, 280 for the belt loop.
- No drop shadows and no gradients.

## Screen list
| Screen | States | Notes |
|---|---|---|
| Game | Tutorial, playing, warning, danger, slow-motion win | Level number top-left, pause top-right, free counter in the loop centre |
| Pause sheet | Default | Resume, Restart, Previous level and Next level in the prototype |
| Win | 1, 2 or 3 stars | "Cleared", stars land one by one, 3 stats, "Next level" pill and "Replay" text button |
| Lose | Continue available, continue used | "Belt full", sorted progress, "Try again" pill and "Clear 3 spaces" outline button |
| Tutorial overlay | Steps 1 to 4 | Dim layer at 72% black with a spotlight cutout, one line of text, step dots |
| Banner | Shown, hidden | One line at the top of the play area |

## Component inventory
| Component | Variants | Used on |
|---|---|---|
| BeltItem | 4 colours | Game |
| Socket | Small dot, 10 px | Game |
| Prism | 1 to 4 open exits | Game |
| Bin | 4 colours, filling, full; 30% larger, in an arc, with "n/target" | Game |
| FreeCounter | Calm (38% opacity), warning (white), danger (white, throbbing) | Game |
| GoalBar | Sorted out of total | Game |
| ComboPop | ×2 and up, in the sorted colour | Game |
| Chute | Active exit colour | Game |
| NextTick | One per prism | Game |
| LightTrail | 4 colours | Game, Win |
| FasterStreak | 4 thresholds | Game |
| NearMissLabel | "SO CLOSE" | Game |
| MiniBins | One bar per bin | Lose |
| PillButton | Primary filled, secondary outline, text | Win, Lose, Pause sheet |
| StarRow | 0 to 3 earned | Win |
| StatRow | Label and value | Win |
| Spotlight | Circle cutout | Tutorial overlay |
| TapRipple | Pulsing | Tutorial overlay |
| StepDots | 4 dots, 1 active | Tutorial overlay |

## Interaction rules
- Input: a tap anywhere in the play area rotates the prism on touch-down.
- Taps during a rotation queue and play in order.
- The active exit is drawn filled with glow. Inactive exits are drawn as outlines.
- When a bin fills, its exit shrinks to nothing over 200 ms and the other exits widen to share the ring.

### Animation timings
| Moment | Animation | Duration |
|---|---|---|
| Prism rotation | 8 degree overshoot, active exit fills and glows | 90 ms |
| Item sort | Pull to exit, squash and stretch, pop into bin, colour sparks | 180 ms |
| Bin fill | Liquid wobble | 400 ms |
| Bin full | Burst, exit removal from the prism | 300 ms |
| Item pass | Gentle wobble | 150 ms |
| Socket appears or disappears | Fade | 120 ms |
| Free counter change | Number scales from 1.15 to 1.0 | 160 ms |
| Danger throb | Counter scales 1.0 → 1.08 → 1.0 with the heartbeat | 1000 ms loop |
| Combo pop | Rises 40 px, scales 0.6 → 1.0, fades | 600 ms |
| Faster streak | A short white segment runs once around the belt | 600 ms |
| Near miss | Slow motion at 0.5x, "SO CLOSE" fades | 300 ms, label 1000 ms |
| Light trail | New trail fades in | 200 ms |
| Star fill | Outline fills with a colour sweep | 250 ms each |
| Danger state | White belt glow pulse and heartbeat | 1000 ms loop |
| Level win | Slow motion at 0.3x on the last sort | 600 ms |
| Win stars | Each star lands with a glow and a screen shake of 6 px | 250 ms each |
| Result screen | Fade in, content rises 24 px | 300 ms |
| Tutorial step | Overlay and text fade | 250 ms |
| Tap ripple | Ring grows and fades | 900 ms loop |
| Banner | Slide down, hold, fade | 2500 ms total |
| Scene change | Fade | 200 ms |

### Haptics map
| Event | Pattern |
|---|---|
| Prism tap | 10 ms at 0.3 strength |
| Correct sort | 15 ms at 0.5 strength, plus 0.05 per combo step up to 0.9 |
| Bin full | 20 ms, 60 ms gap, 20 ms, at 0.7 strength |
| Danger heartbeat | 12 ms at 0.4 strength every 1000 ms |
| Win | 15, 20 and 30 ms pulses at 0.4, 0.6 and 0.9 strength, 50 ms apart |
| Star lands | 15 ms at 0.6 strength |
| Lose | 250 ms at 0.5 strength |

## Assets
| Asset | Source |
|---|---|
| Items, prism, bins, belt, sockets | Godot drawing and shaders, made by Claude |
| Particles | Godot CPUParticles2D, made by Claude |
| Level map background | Gemini image generation, one per world, in the Minimal Ink palette |
| App icon and store art | Gemini image generation in the Minimal Ink palette |
| Font | Inter, Google Fonts, SIL Open Font License |
| Sound effects | Generated in code by ToneSynth |
| Music loop | One royalty-free loop, licence checked before use |

## Open questions
- Which royalty-free music loop is used? Owner: Hrvoje. Decide by: 2026-11-30.
