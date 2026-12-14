#!/usr/bin/python3
"""Daily threat blocklist refresh, run by xmpp-blocklist-refresh.service.

Downloads SOURCES and the Tor exit list, keeps IPv4 inside the country list,
drops Tor exits, writes /var/lib/xmpp-blocklist/new/, then runs
`xmpp-blocklist-load load new/` unless nothing changed.
Config: /etc/default/xmpp-blocklist (BLOCKLIST=off turns it off).
"""
import bisect
import fcntl
import hashlib
import ipaddress
import json
import os
import shutil
import subprocess
import sys
import urllib.request

ROOT = os.environ.get("NFTSET_ROOT", "")
DIR = ROOT + "/var/lib/xmpp-blocklist"
GEO = ROOT + "/var/lib/xmpp-geo/current"
LOADER = os.environ.get("BLOCKLIST_LOADER", "/usr/local/sbin/xmpp-blocklist-load")
SOURCES = {
    "firehol_level1": "https://raw.githubusercontent.com/firehol/blocklist-ipsets/master/firehol_level1.netset",
    "ipsum_3": "https://raw.githubusercontent.com/stamparm/ipsum/master/levels/3.txt",
    "cins": "https://cinsscore.com/list/ci-badguys.txt",
    "abuseipdb_s100": "https://raw.githubusercontent.com/borestad/blocklist-abuseipdb/main/abuseipdb-s100-30d.ipv4",
}
TOR = {"tor_exits": "https://check.torproject.org/torbulkexitlist"}

def err(msg):
    print("REFUSED: " + msg, file=sys.stderr)
    if not ROOT and shutil.which("logger"):
        subprocess.run(["logger", "-p", "daemon.err", "-t", "xmpp-blocklist-refresh", msg], check=False)
    if not ROOT and os.path.exists(LOADER):
        subprocess.run([LOADER, "watchdog"], capture_output=True)
    sys.exit(1)

def conf(key):
    try:
        with open(ROOT + "/etc/default/xmpp-blocklist") as f:
            for line in f:
                if line.startswith(key + "="):
                    return line.split("=", 1)[1].strip().strip('"')
    except FileNotFoundError:
        pass
    return ""

def fetch(name, url):
    files = os.environ.get("BLOCKLIST_FILES")
    if files:
        with open(os.path.join(files, name), errors="replace") as f:
            return f.read()
    if not url.startswith("https://"):
        err(f"{name}: not https")
    req = urllib.request.Request(url, headers={"User-Agent": "xmpp-blocklist-refresh"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            if r.status != 200:
                err(f"{name}: HTTP {r.status}")
            return r.read().decode("utf-8", "replace")
    except Exception as e:  # noqa: BLE001 - any failure refuses the refresh
        err(f"{name}: {e}")

def parse(text):
    """IPv4 address or CIDR per line; comments (#, ;) and other lines skipped.
    Returns (first, last) int pairs."""
    out = []
    for line in text.splitlines():
        line = line.split("#", 1)[0].split(";", 1)[0].strip()
        if not line:
            continue
        tok = line.split()[0]
        try:
            n = ipaddress.ip_network(tok, strict=False)
        except ValueError:
            continue
        if n.version == 4:
            out.append((int(n.network_address), int(n.broadcast_address)))
    return out

def merge(iv):
    out = []
    for lo, hi in sorted(iv):
        if out and lo <= out[-1][1] + 1:
            out[-1][1] = max(out[-1][1], hi)
        else:
            out.append([lo, hi])
    return out

def intersect(a, b):
    """Two ascending, merged range lists -> their intersection."""
    out, i, j = [], 0, 0
    while i < len(a) and j < len(b):
        lo, hi = max(a[i][0], b[j][0]), min(a[i][1], b[j][1])
        if lo <= hi:
            out.append([lo, hi])
        if a[i][1] < b[j][1]:
            i += 1
        else:
            j += 1
    return out

def cut(ranges, points):
    """Take single addresses out of ascending ranges (a range is split)."""
    out = []
    for lo, hi in ranges:
        i = bisect.bisect_left(points, lo)
        while i < len(points) and points[i] <= hi:
            p = points[i]
            if p > lo:
                out.append([lo, p - 1])
            lo = p + 1
            i += 1
        if lo <= hi:
            out.append([lo, hi])
    return out

def ip(x):
    return str(ipaddress.IPv4Address(x))

def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()

def readjson(path, default):
    try:
        with open(path) as f:
            return json.load(f)
    except (FileNotFoundError, ValueError):
        return default

def main():
    if conf("BLOCKLIST") == "off":
        print("BLOCKLIST=off: nothing to do")
        return 0
    os.makedirs(ROOT + "/run", exist_ok=True)
    lk = open(ROOT + "/run/xmpp-blocklist-refresh.lock", "w")
    try:
        fcntl.flock(lk, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        err("another refresh is running")
    try:
        with open(os.path.join(GEO, "geo_allow.txt")) as f:
            geo = [[int(ipaddress.IPv4Address(a)), int(ipaddress.IPv4Address(b))]
                   for a, b in (line.strip().split("-") for line in f if line.strip())]
        codes = ",".join(sorted(readjson(os.path.join(GEO, "counts.json"), {})))
    except (FileNotFoundError, ValueError) as e:
        err(f"no country list in {GEO}: {e}")
    if not geo:
        err("country list empty")
    urls = json.loads(os.environ["BLOCKLIST_URLS"]) if os.environ.get("BLOCKLIST_URLS") else {**SOURCES, **TOR}
    feeds = {}
    for name, url in urls.items():
        entries = parse(fetch(name, url))
        if not entries:
            err(f"{name}: no IPv4 entry (format changed?)")
        feeds[name] = entries
    tor = sorted({lo for name in TOR for lo, hi in feeds.pop(name, []) if lo == hi})
    tor_last = readjson(os.path.join(DIR, "tor_last.json"), {}).get("count", 0)
    if len(tor) < max(1, tor_last / 2):
        err(f"Tor exit list {len(tor)} addresses, under half the last good {tor_last}")
    allv = merge([e for v in feeds.values() for e in v])
    inside = intersect(allv, geo)
    starts = [r[0] for r in inside]

    def listed(p):
        i = bisect.bisect_right(starts, p) - 1
        return i >= 0 and p <= inside[i][1]

    before = sum(1 for p in tor if listed(p))
    final = merge(cut(inside, tor))
    singles = [lo for lo, hi in final if lo == hi]
    ranges = [(lo, hi) for lo, hi in final if lo != hi]
    new = os.path.join(DIR, "new")
    os.makedirs(new, exist_ok=True)
    meta = {"codes": codes, "tor_exits": len(tor), "tor_cut": before,
            "sources": {k: len(v) for k, v in sorted(feeds.items())}}
    files = {
        "bl_single.txt": "".join(ip(x) + "\n" for x in singles),
        "bl_range.txt": "".join(f"{ip(lo)}-{ip(hi)}\n" for lo, hi in ranges),
        "meta.json": json.dumps(meta, sort_keys=True) + "\n",
    }
    for name, text in files.items():
        with open(os.path.join(new, name), "w") as f:
            f.write(text)
    with open(os.path.join(new, "SHA256SUMS"), "w") as f:
        for name in files:
            f.write(f"{sha(os.path.join(new, name))}  {name}\n")
    for name in list(files) + ["SHA256SUMS"]:
        os.chmod(os.path.join(new, name), 0o644)
    covered = sum(hi - lo + 1 for lo, hi in final)
    print(f"{len(singles)} addresses, {len(ranges)} ranges, {covered} covered; "
          f"{before} Tor exits taken out; {json.dumps(meta['sources'], sort_keys=True)}")
    cur = os.path.join(DIR, "current")
    same = all(os.path.exists(os.path.join(cur, n)) and sha(os.path.join(cur, n)) == sha(os.path.join(new, n))
               for n in ("bl_single.txt", "bl_range.txt"))
    if same:
        print("unchanged: current/ kept")
        rc = subprocess.run([LOADER, "refreshed"]).returncode
    else:
        rc = subprocess.run([LOADER, "load", new, *sys.argv[1:]]).returncode
    if rc == 0:
        with open(os.path.join(DIR, "tor_last.json"), "w") as f:
            json.dump({"count": len(tor)}, f)
    return rc

if __name__ == "__main__":
    sys.exit(main())
