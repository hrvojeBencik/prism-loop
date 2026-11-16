# Prism Loop

A one-tap colour sort puzzle for iPhone and Android. Coloured light travels around a looping belt;
tap to turn the prism and send each colour into its bin. A missed item comes around again, so a
level gets harder slowly instead of ending on one mistake.

[App Store](https://apps.apple.com/app/id6825379464) ·
[Google Play](https://play.google.com/store/apps/details?id=dev.hrvojebencik.prismloop) ·
[Website](https://hrvojebencik.github.io/prism-loop/)

<p>
  <img src="store/appstore/01-sort-6.3in.png" width="200" alt="Sorting light into bins">
  <img src="store/appstore/02-master-6.3in.png" width="200" alt="Level modifiers">
  <img src="store/appstore/03-earn-6.3in.png" width="200" alt="Earning stars">
  <img src="store/appstore/05-play-6.3in.png" width="200" alt="Daily challenge">
</p>

## What is in the game

- 60 levels in 4 worlds, with locked items, bombs, two prisms, mystery items and timed bins
- A daily challenge and a daily streak
- Up to 3 stars per level, and a drawing of the light you sorted on the win screen
- Sharing a win as a picture, a native rating prompt, and a "More games" list
- Ads (AdMob) with a one-time "Remove ads" purchase; analytics through GameAnalytics

## Tech

Godot 4.7.2, GDScript, Mobile renderer. The game rules are plain classes with no engine
dependencies beyond the standard library, so they are tested headless with gdUnit4.

| Folder | Contents |
|---|---|
| `game/` | Rules and the level scene: belt, prism, bins, scoring, save data, review and cross-promotion rules |
| `autoload/` | Services: save, audio, ads, purchases, analytics, review, sharing, more games |
| `ui/` | The "Minimal Ink" UI kit, HUD, win screen, settings, level select |
| `data/` | Level definitions |
| `tests/` | gdUnit4 tests |
| `tools/` | Test runner, build scripts, level and difficulty tools, store publishing |
| `store/` | Icons, screenshots, listing text and its 16 translations (`store/locales/`) |
| `docs/` | Idea, spec, architecture, design, decisions, tasks and session notes |

## Running it

Open `project.godot` in Godot 4.7.2 and press Play, or from a terminal:

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

Set `GODOT` if the editor is somewhere else; every script in `tools/` reads it.

## Tests

```sh
tools/run_tests.sh                        # everything
tools/run_tests.sh res://tests/game       # one folder
```

## Building

A fresh clone needs two one-time steps, because both folders are too large for git:

```sh
tools/install_android_template.sh   # Android Gradle build template into android/
tools/install_gameanalytics.sh      # GameAnalytics iOS libraries
```

Then:

```sh
tools/build_release.sh    # signed build/prism-loop.aab for Google Play
tools/build_ios.sh        # export, archive and upload to App Store Connect (--no-upload to skip)
```

Signing keys and store credentials are not in this repository. The Android build reads the upload
keystore from `~/.keys/prism-loop-upload.txt`; the iOS upload and the store tooling read the App
Store Connect and Google Play keys from `~/.appfactory/`.

Before each upload, raise `version/code` in both Android presets of `export_presets.cfg` and the
version in `project.godot`.

## Publishing

`tools/store/publish.py` pushes the listings in `store/locales/` and submits a build for review:

```sh
python3 tools/store/publish.py check                               # validate listing lengths
python3 tools/store/publish.py appstore 1.1.0                      # listings + build + submit
python3 tools/store/publish.py play build/prism-loop.aab 1.1.0     # upload + listings + release
```

Add `--dry-run` to see what would change without sending anything.

## Cross-promotion

The "More games" list is not part of the build. The game reads
`https://hrvojebencik.github.io/games.json` at launch and caches it, so adding a game to that file
shows it in Prism Loop without an update. The rules for what the game accepts from that file are in
`game/cross_promo.gd`.

## Documentation

`docs/` is the source of truth for why things are the way they are. Start with
`docs/02-spec.md` and `docs/03-architecture.md`; each non-obvious choice has a short note in
`docs/decisions/`.

## License

Copyright 2026 Hrvoje Bencik. All rights reserved. Third-party addons in `addons/` keep their own
licenses.
