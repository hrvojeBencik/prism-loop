#!/usr/bin/env python3
"""Minimal App Store Connect API client (no third-party libraries). The key lives outside the repo.
Usage: asc.py <path-with-query>   (GET); publish.py uses call() for writes."""
import base64, json, subprocess, sys, time, urllib.request, urllib.error, os

KEY_ID = "T2V3J7QQ55"
ISSUER = "028e8d4a-76cc-4ad8-a78a-a72977173731"
KEY = os.path.expanduser("~/.appfactory/AuthKey_T2V3J7QQ55.p8")


def b64(b):
    return base64.urlsafe_b64encode(b).rstrip(b"=").decode()


def der_to_raw(der):
    # SEQUENCE { INTEGER r, INTEGER s }
    i = 2 if der[1] < 0x80 else 2 + (der[1] & 0x7F)
    out = b""
    for _ in range(2):
        assert der[i] == 0x02
        ln = der[i + 1]
        v = der[i + 2:i + 2 + ln].lstrip(b"\x00")
        out += v.rjust(32, b"\x00")
        i += 2 + ln
    return out


def token():
    now = int(time.time())
    h = b64(json.dumps({"alg": "ES256", "kid": KEY_ID, "typ": "JWT"}).encode())
    p = b64(json.dumps({"iss": ISSUER, "iat": now, "exp": now + 1000,
                        "aud": "appstoreconnect-v1"}).encode())
    msg = f"{h}.{p}".encode()
    der = subprocess.run(["openssl", "dgst", "-sha256", "-sign", KEY],
                         input=msg, capture_output=True, check=True).stdout
    return f"{h}.{p}.{b64(der_to_raw(der))}"


def call(method, path, body=None):
    url = path if path.startswith("http") else "https://api.appstoreconnect.apple.com" + path
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method,
                                 headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            text = r.read()
            return json.loads(text) if text else {}
    except urllib.error.HTTPError as e:
        return {"http_error": e.code, "body": e.read().decode()[:3000]}


def get(path):
    return call("GET", path)


if __name__ == "__main__":
    print(json.dumps(get(sys.argv[1]), indent=1))
