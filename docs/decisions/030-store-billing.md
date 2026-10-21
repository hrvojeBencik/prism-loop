# 030: Store billing through godot-iap 4

Status: approved, 2026-10-21

## Context
Remove ads (`remove_ads`, non-consumable, 3.99 USD) was sold through a fake backend. Hrvoje asked for real billing in the first store release, on both Google Play and the App Store.

## Options considered
1. godot-iap 4.0.3 from the OpenIAP monorepo, MIT, one API over Play Billing 8 and StoreKit 2. Decision 024 picked godot-iap; the old repository moved here.
2. godot-iap 3.6.3, the last 3.x release, two weeks older and 32 MB against 6.8 MB.
3. Godot's separate Play Billing plugin plus an iOS in-app store plugin. Two APIs to wire.

## Choice
Option 1. `StoreIapBackend` wraps the plugin's `GodotIapPlugin` autoload behind the same interface as `FakeStoreBackend`, and `Iap` picks it whenever the native plugin is present.

## Reason
One code path for both stores, and the newest release carries the latest Play Billing library that Google requires for new apps.

## Consequences
- Every purchase the store reports as bought is granted, then finished (acknowledged on Play). Granting is safe to repeat, because stores replay unfinished purchases.
- At start the game reads the local price and grants what the store already holds, so a reinstall restores Remove ads on its own.
- Purchase outcomes are ok, pending, cancelled or failed. A cancel shows no message; a pending payment says so and grants when the store reports it later.
- The Android export bumps the Gradle template to AGP 8.9.1, and the presets name the Play store explicitly. Version code 2 is the first billing build.
- On every platform except iOS the engine logs that the plugin's iOS-only GDExtension has no library. The message is harmless.
- iOS exports must run the plugin's `scripts/fix_ios_embed.sh` so its frameworks keep their Info.plist.
