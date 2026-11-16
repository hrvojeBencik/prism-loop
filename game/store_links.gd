class_name StoreLinks
extends RefCounted
## Where Prism Loop lives in the stores, and the link players share (decision 031).

const APPLE_ID := "6825379464"
const PACKAGE := "dev.hrvojebencik.prismloop"
## The game page has both store buttons, so one link works for every friend's phone.
const SHARE_URL := "https://hrvojebencik.github.io/prism-loop/"
const APP_STORE := "https://apps.apple.com/app/id%s" % APPLE_ID
const PLAY_STORE := "https://play.google.com/store/apps/details?id=%s" % PACKAGE


## The store page for `platform` (an OS.get_name() value); Google Play anywhere but iOS.
static func page_url(platform: String) -> String:
	return APP_STORE if platform == "iOS" else PLAY_STORE


## The page where a player writes a review: the App Store opens its review sheet directly.
static func review_url(platform: String) -> String:
	return APP_STORE + "?action=write-review" if platform == "iOS" else PLAY_STORE
