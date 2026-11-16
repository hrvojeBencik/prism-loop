# Prism Loop: store listing

Copy-paste ready. US English (store search is mostly "color", not "colour").

Since 1.1.0 the live texts for all 16 languages are in `store/locales/<language>.json` and are pushed with `tools/store/publish.py` (decision 031). Edit those files, not this page, to change a listing.

## Both stores

| Field | Text | Limit |
|---|---|---|
| App name | Prism Loop: Color Sort Puzzle | 30 |
| Category | Games › Puzzle | |
| Content rating | Everyone (Play), 4+ (App Store) | |
| Price | Free, contains ads | |
| Support / contact email | hrvojebencik1@gmail.com | |
| Privacy policy URL | https://hrvojebencik.github.io/prism-loop/privacy/ | |
| Support URL (App Store) | https://hrvojebencik.github.io/prism-loop/support/ | |
| Marketing URL / Website | https://hrvojebencik.github.io/prism-loop/ | |
| Developer website (Play contact details, AdMob app-ads.txt) | https://hrvojebencik.github.io | |

## App Store only

| Field | Text | Limit |
|---|---|---|
| Subtitle | One tap. Sort the light. | 30 |
| Keywords | ball,brain,colour,relaxing,match,logic,reflex,arcade,zen,belt,offline,casual,daily,streak,minimal (words in the name and subtitle are already indexed, so they are not repeated) | 100 |
| Promotional text | New: a daily challenge and streaks that unlock glowing prisms. Can you clear all 60 levels with 3 stars? | 170 |

## Google Play only

| Field | Text | Limit |
|---|---|---|
| Short description | Turn the prism, sort every ball, keep the belt moving. A one-tap color puzzle. | 80 |

## Full description (both stores)

Balls of light ride a looping belt. Tap left or right to turn the prism, and every ball that meets its color drops into its bin. Miss one and it loops around again, while new balls keep arriving. Fill every bin before the belt fills up.

Easy to learn in ten seconds, hard to master at level 60.

ONE TAP, PURE FLOW
• Tap the left or right half of the screen to turn the prism
• Match the prism's color to the ball and watch it drop into its bin
• Chain sorts for combos and feel the belt speed up
• Every win paints a picture from the lines your sorts drew

60 HAND-MADE LEVELS IN 4 WORLDS
• First Light: learn the loop with two and three colors
• Chain Reaction: locked balls and bombs that drop shards
• Hidden Colours: mystery balls that reveal their color at the last moment
• Against the Clock: bins that close when their timer runs out
• Earn up to 3 stars per level: play clean and miss at most one ball

COME BACK EVERY DAY
• A fresh daily challenge, the same puzzle for everyone that day
• Daily streaks with freezes that save a missed day
• Unlock glowing prism skins at 3, 7, 14 and 30 days

DESIGNED TO FEEL GOOD
• Minimal, calm visuals with bright colors that glow
• Satisfying sounds and haptics on every sort
• Shapes on every color, so it plays well with color blindness
• Plays offline, no account needed

Prism Loop is free to play and shows ads. No sign-up, no energy timers: play as long as you like.

## Screenshot captions (in order)

1. SORT · THE LIGHT WITH ONE TAP
2. MASTER · BOMBS, CHAINS & MYSTERIES
3. EARN · 3 STARS ON 60 LEVELS
4. KEEP · YOUR DAILY STREAK ALIVE
5. PLAY · A NEW CHALLENGE DAILY
6. UNLOCK · GLOWING PRISM SKINS

## Files

| Store | Asset | File |
|---|---|---|
| Google Play | App icon 512×512 | store/icon-512.png |
| Google Play | Feature graphic 1024×500 | store/play/feature-graphic.png |
| Google Play | Phone screenshots 1080×1920 | store/play/01-sort.png … 06-unlock.png |
| Google Play | remove_ads product icon 512×512 (tools/store/make_iap_icon.py) | store/play/iap-remove-ads-512.png |
| App Store | App icon 1024×1024 (in the build) | icon.png (same as store/icon-1024.png) |
| App Store | iPhone 6.9" 1320×2868 | store/appstore/*-6.9in.png |
| App Store | iPhone 6.3" 1206×2622 (the 6.1"/6.3" slot) | store/appstore/*-6.3in.png |
| App Store | iPhone 6.7" 1290×2796 (spare) | store/appstore/*-6.7in.png |
| App Store | Product page header 3840×1646, iOS 27+ (tools/store/make_creative_assets.py) | store/appstore/header-3840x1646.png |
| App Store | Search results 3840×2560, iOS 27+ (same script) | store/appstore/search-results-3840x2560.png |

## Google Play: Data safety answers

- Does the app collect or share user data? **Yes.**
- Is all collected data encrypted in transit? **Yes.**
- Can users request deletion? **Yes**, by email to the support address (GameAnalytics deletes by device id).
- Data types:
  - **Device or other IDs** (advertising ID, GameAnalytics device id). Collected and shared. Purposes: Advertising or marketing (AdMob), Analytics (GameAnalytics). Collection is required (not optional).
  - **App activity › App interactions** (levels started, won, lost; ads shown). Collected. Purpose: Analytics.
  - **App info and performance › Diagnostics**. Collected. Purpose: Analytics.
  - **Location › Approximate location** (derived from IP by AdMob for ads). Collected and shared. Purpose: Advertising.
- Advertising ID declaration (Policy › App content): **Yes, the app uses an advertising ID** (for advertising and analytics).
- Ads declaration: **Yes, the app contains ads.**
- Target audience: **13 and over** (not designed for children; ads are capped at PG content).

## App Store: App Privacy answers

- Data used to track you: **None** (the app does not show the App Tracking Transparency prompt, so no IDFA is read).
- Data linked to you: **None** (no account, no name or email).
- Data not linked to you:
  - **Identifiers › Device ID**: Third-Party Advertising, Analytics
  - **Usage Data › Product Interaction**: Analytics
  - **Usage Data › Advertising Data**: Third-Party Advertising
  - **Diagnostics › Performance Data**: Analytics
  - **Location › Coarse Location**: Third-Party Advertising (derived from IP)
- Age rating questionnaire: no objectionable content → **4+**. Answer "Unrestricted web access: No", "Gambling: No".
