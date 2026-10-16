# 024: Ads, purchases and analytics plugins

Status: approved, 2026-10-16

## Context
The architecture left three open questions due by 2026-11-15: which AdMob plugin, which billing plugins and which GameAnalytics SDK version support Godot 4.7.

## Options considered
1. Poing Studios godot-admob-plugin v5, MIT, Android and iOS, the most used Godot AdMob plugin.
2. A paid repackage of the Poing Studios plugin. Same code with a setup guide.
3. Godot's separate Google Play Billing plugin plus the iOS in-app store plugin. Two APIs.
4. OpenIAP godot-iap 3.5, MIT, one API over StoreKit 2 and Google Play Billing 8.
5. GameAnalytics GA-SDK-GODOT 3.0.1, MIT, the official SDK, targets Godot 4.5.

## Choice
Options 1, 4 and 5. Each sits behind its own autoload (Ads, Iap, Analytics) with a fake backend, so the game runs and tests without accounts or plugins.

## Reason
These are free and MIT-licensed, and each is the maintained option for its job. Fakes keep development unblocked until Hrvoje creates the AdMob, store and GameAnalytics accounts.

## Consequences
Android builds move to the Gradle build template for AdMob. Google test ad ids are used until real ids exist. Billing and GameAnalytics are wired when their accounts and keys exist; until then the fakes log events. Release builds without a store plugin report "Purchase failed" instead of granting Remove ads for free.

## Revision, 2026-10-17
GameAnalytics uses SDK 3.1.2 instead of 3.0.1: 3.1.2 builds the Android library with 16 KB page alignment, which Google Play requires. Debug builds always load Google's test ad units; release builds load the real units. The iOS libraries (101 MB) stay out of git and come from `tools/install_gameanalytics.sh`.
