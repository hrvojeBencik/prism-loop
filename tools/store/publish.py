#!/usr/bin/env python3
"""Pushes the store listings in store/locales/*.json and a new build to both stores, and sends
the release for review. Credentials: ~/.appfactory (App Store Connect API key, Play service account).

  publish.py check                 validate every locale file against the store limits
  publish.py appstore <version>    create/update the version, its texts, attach the newest build, submit
  publish.py play <aab> <version>  upload the bundle, update the listings, release to production
Add --dry-run to stop before anything is submitted (App Store) or committed (Play)."""
import glob, json, os, sys, time

sys.path.insert(0, os.path.dirname(__file__))
import asc, play

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
APP_ID = "6825379464"
LIMITS = dict(name=30, subtitle=30, keywords=100, short=80, promo=170, whats_new=500, description=4000)
URLS = dict(supportUrl="https://hrvojebencik.github.io/prism-loop/support/",
            marketingUrl="https://hrvojebencik.github.io/prism-loop/")
PRIVACY = "https://hrvojebencik.github.io/prism-loop/privacy/"


def locales():
    out = {}
    for path in sorted(glob.glob(os.path.join(ROOT, "store", "locales", "*.json"))):
        out[os.path.basename(path)[:-5]] = json.load(open(path, encoding="utf-8"))
    return out


def check():
    bad = 0
    for code, d in locales().items():
        for key, limit in LIMITS.items():
            if not d.get(key) or len(d[key]) > limit:
                bad += 1
                print("BAD", code, key, len(d.get(key, "")), "limit", limit)
    print("%d locales, %d problems" % (len(locales()), bad))
    return bad == 0


def ok(result, what):
    if "http_error" in result or "errors" in result:
        sys.exit("FAILED %s: %s" % (what, json.dumps(result, ensure_ascii=False)[:1500]))
    return result


def appstore(version, dry):
    versions = ok(asc.get("/v1/apps/%s/appStoreVersions?filter[platform]=IOS&limit=20" % APP_ID), "versions")["data"]
    mine = [v for v in versions if v["attributes"]["versionString"] == version]
    if mine:
        vid = mine[0]["id"]
        print("version", version, "exists:", mine[0]["attributes"]["appStoreState"])
    else:
        vid = ok(asc.call("POST", "/v1/appStoreVersions", {"data": {"type": "appStoreVersions",
            "attributes": {"platform": "IOS", "versionString": version, "releaseType": "AFTER_APPROVAL"},
            "relationships": {"app": {"data": {"type": "apps", "id": APP_ID}}}}}), "create version")["data"]["id"]
        print("created version", version)
    existing = {x["attributes"]["locale"]: x["id"] for x in ok(asc.get(
        "/v1/appStoreVersions/%s/appStoreVersionLocalizations?limit=200" % vid), "localizations")["data"]}
    infos = ok(asc.get("/v1/apps/%s/appInfos" % APP_ID), "appInfos")["data"]
    editable = [i for i in infos if i["attributes"].get("state") not in ("READY_FOR_DISTRIBUTION", "READY_FOR_SALE")]
    info_id = (editable or infos)[0]["id"]
    info_locs = {x["attributes"]["locale"]: x["id"] for x in ok(asc.get(
        "/v1/appInfos/%s/appInfoLocalizations?limit=200" % info_id), "info localizations")["data"]}
    for code, d in locales().items():
        loc = d["asc"]
        attrs = dict(description=d["description"], keywords=d["keywords"], promotionalText=d["promo"],
                     whatsNew=d["whats_new"], **URLS)
        if loc in existing:
            ok(asc.call("PATCH", "/v1/appStoreVersionLocalizations/" + existing[loc], {"data": {
                "type": "appStoreVersionLocalizations", "id": existing[loc], "attributes": attrs}}), "text " + loc)
        else:
            ok(asc.call("POST", "/v1/appStoreVersionLocalizations", {"data": {"type": "appStoreVersionLocalizations",
                "attributes": dict(locale=loc, **attrs),
                "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": vid}}}}}), "text " + loc)
        names = dict(name=d["name"], subtitle=d["subtitle"], privacyPolicyUrl=PRIVACY)
        if loc not in info_locs:
            # Adding a version localization makes App Store Connect create the matching name entry.
            info_locs = {x["attributes"]["locale"]: x["id"] for x in ok(asc.get(
                "/v1/appInfos/%s/appInfoLocalizations?limit=200" % info_id), "info localizations")["data"]}
        if loc in info_locs:
            ok(asc.call("PATCH", "/v1/appInfoLocalizations/" + info_locs[loc], {"data": {
                "type": "appInfoLocalizations", "id": info_locs[loc], "attributes": names}}), "name " + loc)
        else:
            ok(asc.call("POST", "/v1/appInfoLocalizations", {"data": {"type": "appInfoLocalizations",
                "attributes": dict(locale=loc, **names),
                "relationships": {"appInfo": {"data": {"type": "appInfos", "id": info_id}}}}}), "name " + loc)
        print("  listing", loc)
    build = None
    for _ in range(90):
        builds = ok(asc.get("/v1/builds?filter[app]=%s&filter[preReleaseVersion.version]=%s&sort=-uploadedDate&limit=1"
                            % (APP_ID, version)), "builds")["data"]
        if builds and builds[0]["attributes"]["processingState"] == "VALID":
            build = builds[0]
            break
        print("  waiting for the build to finish processing...")
        time.sleep(30)
    if build is None:
        sys.exit("no processed build for %s yet; run again later" % version)
    ok(asc.call("PATCH", "/v1/appStoreVersions/%s/relationships/build" % vid,
                {"data": {"type": "builds", "id": build["id"]}}), "attach build")
    print("attached build", build["attributes"]["version"])
    if dry:
        print("dry run: not submitted")
        return
    subs = ok(asc.get("/v1/reviewSubmissions?filter[app]=%s&filter[state]=READY_FOR_REVIEW&filter[platform]=IOS" % APP_ID), "submissions")["data"]
    sid = subs[0]["id"] if subs else ok(asc.call("POST", "/v1/reviewSubmissions", {"data": {"type": "reviewSubmissions",
        "attributes": {"platform": "IOS"}, "relationships": {"app": {"data": {"type": "apps", "id": APP_ID}}}}}), "submission")["data"]["id"]
    items = ok(asc.get("/v1/reviewSubmissions/%s/items" % sid), "items")["data"]
    if not items:
        ok(asc.call("POST", "/v1/reviewSubmissionItems", {"data": {"type": "reviewSubmissionItems", "relationships": {
            "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sid}},
            "appStoreVersion": {"data": {"type": "appStoreVersions", "id": vid}}}}}), "submission item")
    done = ok(asc.call("PATCH", "/v1/reviewSubmissions/" + sid, {"data": {"type": "reviewSubmissions", "id": sid,
        "attributes": {"submitted": True}}}), "submit")
    print("App Store submission state:", done["data"]["attributes"]["state"])


def play_release(aab, version, dry):
    edit = ok(play.call("POST", "/edits", {}), "edit")["id"]
    bundle = ok(play.call("POST", "/edits/%s/bundles?uploadType=media" % edit, raw=open(aab, "rb").read(),
                          ctype="application/octet-stream", base=play.UPLOAD), "upload bundle")
    code = bundle["versionCode"]
    print("uploaded version code", code)
    notes = []
    for d in locales().values():
        ok(play.call("PUT", "/edits/%s/listings/%s" % (edit, d["play"]), {"language": d["play"], "title": d["name"],
            "shortDescription": d["short"], "fullDescription": d["description"]}), "listing " + d["play"])
        notes.append({"language": d["play"], "text": d["whats_new"]})
        print("  listing", d["play"])
    ok(play.call("PUT", "/edits/%s/tracks/production" % edit, {"track": "production", "releases": [{
        "name": "%d (%s)" % (code, version), "versionCodes": [str(code)], "status": "completed", "releaseNotes": notes}]}), "track")
    if dry:
        print("dry run:", play.call("POST", "/edits/%s:validate" % edit))
        play.call("DELETE", "/edits/" + edit)
        return
    print("Play commit:", ok(play.call("POST", "/edits/%s:commit" % edit), "commit"))


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "--dry-run"]
    dry = "--dry-run" in sys.argv
    if not check() or not args or args[0] == "check":
        sys.exit(0 if args and args[0] == "check" and check() else 1)
    if args[0] == "appstore":
        appstore(args[1], dry)
    elif args[0] == "play":
        play_release(args[1], args[2], dry)
