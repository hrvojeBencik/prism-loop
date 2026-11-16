#!/usr/bin/env python3
"""Minimal Google Play Developer API client (service account, no third-party libraries)."""
import base64, json, os, subprocess, sys, tempfile, time, urllib.request, urllib.error, urllib.parse

SA = os.path.expanduser(os.environ.get("PLAY_SERVICE_ACCOUNT", "~/.appfactory/play-service-account.json"))
PACKAGE = os.environ.get("PLAY_PACKAGE", "dev.hrvojebencik.prismloop")
API = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/" + PACKAGE
UPLOAD = "https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/" + PACKAGE
_tok = None


def b64(b):
    return base64.urlsafe_b64encode(b).rstrip(b"=").decode()


def token():
    global _tok
    if _tok:
        return _tok
    sa = json.load(open(SA))
    now = int(time.time())
    h = b64(json.dumps({"alg": "RS256", "typ": "JWT"}).encode())
    p = b64(json.dumps({"iss": sa["client_email"], "scope": "https://www.googleapis.com/auth/androidpublisher",
                        "aud": sa["token_uri"], "iat": now, "exp": now + 3000}).encode())
    with tempfile.NamedTemporaryFile("w", suffix=".pem") as f:
        f.write(sa["private_key"]); f.flush()
        sig = subprocess.run(["openssl", "dgst", "-sha256", "-sign", f.name], input=f"{h}.{p}".encode(),
                             capture_output=True, check=True).stdout
    body = urllib.parse.urlencode({"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
                                   "assertion": f"{h}.{p}.{b64(sig)}"}).encode()
    _tok = json.load(urllib.request.urlopen(urllib.request.Request(sa["token_uri"], data=body)))["access_token"]
    return _tok


def call(method, path, body=None, raw=None, ctype="application/json", base=API):
    data = raw if raw is not None else (json.dumps(body).encode() if body is not None else None)
    req = urllib.request.Request(base + path, data=data, method=method,
                                 headers={"Authorization": "Bearer " + token(), "Content-Type": ctype})
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            t = r.read()
            return json.loads(t) if t else {}
    except urllib.error.HTTPError as e:
        return {"http_error": e.code, "body": e.read().decode()[:3000]}


if __name__ == "__main__":
    m, p = sys.argv[1], sys.argv[2]
    b = json.loads(sys.argv[3]) if len(sys.argv) > 3 else None
    print(json.dumps(call(m, p, b), indent=1, ensure_ascii=False))
