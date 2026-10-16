# Prism Loop: Architecture

Status: approved, 2026-10-16

## Stack
| Layer | Choice | Version |
|---|---|---|
| Engine | Godot, Mobile renderer, 2D | 4.7.2 |
| Language | GDScript with static types | 4.7.2 |
| Tests | gdUnit4, run through headless Godot | Latest release compatible with 4.7 |
| Analytics | GameAnalytics Godot SDK | Chosen by 2026-11-15, see Open questions |
| Ads | AdMob through a Godot plugin | Chosen by 2026-11-15, see Open questions |
| Purchases | Google Play Billing and StoreKit through Godot plugins | Chosen by 2026-11-15, see Open questions |
| Notifications | Local notifications through a Godot plugin | Chosen by 2026-11-15, see Open questions |
| Editor tooling | godot-mcp server, gdscript-toolkit plugin | Installed 2026-10-16 |

## Layers and folder structure
```
prism-loop/
  project.godot          Project settings, autoload list, input map
  autoload/              Global services, one script per service
    haptics.gd           Maps game events to vibration patterns
    audio.gd             Pooled sound players, combo pitch, music low-pass filter
    save.gd              Loads and writes SaveData to user://save.json
    streak.gd            Streak, freezes and milestones; reads time from Clock
    clock.gd             Returns the local date; replaced by a fixed clock in tests
    analytics.gd         Wraps GameAnalytics; game code never calls the SDK
    ads.gd               Wraps AdMob; uses a fake in the editor and tests
    iap.gd               Wraps store billing; uses a fake in the editor and tests
    notifications.gd     Schedules and cancels the evening reminder
    router.gd            Changes scenes with a 200 ms fade
  game/                  Scenes and scripts for one level
    level.gd/.tscn       Loads LevelData, runs win and lose, scores stars
    belt.gd/.tscn        Path2D track, slot positions, per-frame motion
    belt_item.gd/.tscn   One item: colour, modifier, animations; pooled
    feeder.gd            Inserts items into empty slots
    prism.gd/.tscn       Rotation, tap queue, sort-or-pass decision
    bin.gd/.tscn         Fill count, wobble, full burst
    juice.gd             Screen shake, slow motion, particles
    logic/               Pure rules: BeltModel, PrismModel, FeederModel, GameSim (with pressure ramp)
  ui/                    Screens and popups
    level_map/           Level map screen
    hud/                 In-game HUD and pressure meter
    screens/             Pause, Win, Lose, Settings
    popups/              Streak popup
    tutorial/            Tutorial controller, spotlight overlay, banner
    theme/               Minimal Ink palette, Inter font resources, shared theme
  data/
    levels/              level_001.tres to level_060.tres (LevelData)
    skins/               Prism skin resources
    daily_generator.gd   Builds LevelData from a date seed
  shaders/               Glow, bin liquid, belt pulse, prism trail
  audio/                 Sound effects and the music loop
  tools/                 Level editor scene, autoplay bot, difficulty simulator
  assets/fonts/          Inter font files
  tests/                 gdUnit4 test suites
```

## Data storage
| Entity | Location | Sync |
|---|---|---|
| SaveData | user://save.json | None. Device only. |
| SaveData backup | user://save.json.bak, written before each save | None |
| LevelData | res://data/levels/*.tres, shipped in the build | None |
| Daily LevelData | Generated in memory at runtime | None |
| Prism skins | res://data/skins/*.tres | None |

Save writes go to a temporary file first, then replace save.json in one rename.

## External services and APIs
| Service | Used for | Auth | Failure behaviour |
|---|---|---|---|
| GameAnalytics | Retention, level funnel, ad and purchase events | Game key and secret key in project settings | Events queue offline and send later. Failure never blocks play. |
| AdMob | Interstitial and rewarded ads | App id and ad unit ids | No ad loaded means no interstitial. A failed rewarded ad grants the reward. |
| App Store and Google Play billing | Remove ads purchase | Store account on device | A failed purchase leaves ads on and shows a short message. |
| Local notifications | Evening reminder | OS notification permission | A denied permission disables the reminder silently. |

## State management
- Global state lives only in autoload services.
- SaveData is owned by the Save service. Other services read and change it through Save methods.
- Level state lives only in the Level scene and is discarded when the scene exits.
- Game nodes communicate through signals: item_sorted(color), item_passed, bin_filled(color), belt_pressure_changed(value), combo_changed(step), level_won(stars) and level_lost(reason).
- Haptics, Audio, Juice and Analytics subscribe to those signals.
- Game rules contain no calls to haptics, audio or effects.

## Navigation
| Route | Screen | Parameters | Guards |
|---|---|---|---|
| res://ui/level_map/level_map.tscn | Level map | None | None |
| res://game/level.tscn | Game | LevelData | Level number is at most highest_unlocked_level, or is the daily challenge |
| res://ui/screens/settings.tscn | Settings | Return screen | None |

Pause, Win, Lose and the Streak popup are overlays inside the current scene.
A Router autoload performs scene changes with a 200 ms fade.

## Security
- The game has no accounts and no server.
- Ad and analytics keys live in project settings and are not secret.
- The Remove ads purchase is verified by the store plugin's local receipt check.
- Save data is not encrypted. Tampering only affects the tamperer's own device.
- The streak ignores dates earlier than last_win_date.

## Testing strategy
| Area | Test type | Reason |
|---|---|---|
| Streak, freezes and milestones | gdUnit4 unit tests with a fixed Clock | Date logic is easy to break and hard to test by hand |
| Star scoring | gdUnit4 unit tests | Pure function of peak pressure |
| Prism sort-or-pass decision | gdUnit4 unit tests | Core rule of the game |
| Modifiers | gdUnit4 unit tests | Each modifier changes the core rule |
| Daily generator | gdUnit4 unit tests | The same date must give the same level |
| Pressure ramp and free counter states | gdUnit4 unit tests | They decide when the player loses |
| Tutorial step transitions | gdUnit4 unit tests with a scripted GameSim | Each step must end on its action |
| Level difficulty | Difficulty simulator: a human-like bot plays each level 200 times headless | Level numbers come from measured win rates, not guesses |
| Save round-trip and corrupt save fallback | gdUnit4 unit tests | Data loss ends a streak |
| Ad pacing rules | gdUnit4 unit tests | Wrong pacing hurts retention |
| Level scene | Run through godot-mcp, logs checked | Confirms levels load and finish without errors |
| Game feel and haptics | Manual play on iPhone and Android | Feel cannot be measured in a test |

Tests run with headless Godot through the gdUnit4 command-line script.
The gdunit4-test-runner binary is not used because it does not support macOS.

## Open questions
- Which GameAnalytics Godot SDK version supports Godot 4.7? Owner: Claude. Decide by: 2026-11-15.
- Which Godot AdMob plugin and version is used? Owner: Claude. Decide by: 2026-11-15.
- Which Godot billing plugins are used for iOS and Android? Owner: Claude. Decide by: 2026-11-15.
- Which Godot local notification plugin is used? Owner: Claude. Decide by: 2026-11-15.
- Does Input.vibrate_handheld feel crisp enough on iPhone, or is a native Core Haptics plugin needed? Owner: Hrvoje. Decide by: 2026-10-23.
