# 031: Free growth loops in the 1.1 update

Status: approved, 2026-11-15

## Context
Hrvoje asked for promotion that costs nothing and needs no ongoing work, for Prism Loop only (the one game live on both stores). Three things were chosen: cross-promotion between his games, localized store listings, and in-game loops that feed store ranking (rating prompt, sharing).

## Options considered
1. Native store sheets through the godot-mobile-plugins plugins (in-app review 5.3, share 6.0, MIT, both built for Godot 4.7), plus a list of games fetched from the website.
2. A custom "Enjoying the game?" dialog that links to the store. No plugin, but Apple's guideline 5.6.1 disallows custom review prompts.
3. Cross-promotion through AdMob house ads. No code, but it spends ad slots and cannot be shown in Settings.

## Choice
Option 1.
- `Review` asks for the native rating sheet after a 3-star win from level 6 on, at most 3 times and 30 days apart (`ReviewRule`). Settings has a "Rate Prism Loop" row that opens the store page.
- `Sharing` opens the system share sheet with a 1080x1350 picture of the win (`ShareCard`) and the link to the game page. Settings has "Share with a friend".
- `MoreGames` reads `https://hrvojebencik.github.io/games.json`, caches it, and shows the other games in Settings and, every fifth win from level 10 on, as one line on the win screen (`CrossPromo`).
- Store listings are translated into 15 languages in `store/locales/`; `tools/store/publish.py` pushes them and the builds to both stores through their APIs.

## Reason
The native sheets are the only rating prompt Apple allows, and they let a player rate without leaving the game. A list on the website means a newly launched game appears in the others without an app update.

## Consequences
- Nothing about other games shows until `games.json` lists a game other than Prism Loop. Add Orbit Drift and Echo Path there when they go live.
- The list can change without review, so `CrossPromo` only accepts links to apps.apple.com and play.google.com and icons from the website.
- A win that asks for a rating never also suggests another game.
- The share plugin's incoming-share activity is removed in `addons/SharePlugin/SharePlugin.gd`; reapply that edit when updating the plugin.
- The iOS plugins live in `ios/plugins/` and are switched on in the iOS preset. They have no simulator build.
- The game's own texts stay English; every translated listing says so in its last line.
- Uploads use the App Store Connect API key and the Play service account in `~/.appfactory/`, never stored in the repo.
