#!/usr/bin/python3
"""Daily country list refresh, run by geo-refresh.service.

Exports CODES from the `location` database as merged ranges into
/var/lib/xmpp-geo/new/, then runs `geo-load load new/` unless nothing changed.
Config: /etc/default/xmpp-geo (CODES=US,CA, WAN=...).
"""
import fcntl
import hashlib
import ipaddress
import json
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.environ.get("NFTSET_ROOT", "")
DIR = ROOT + "/var/lib/xmpp-geo"
LOADER = os.environ.get("GEO_LOADER", "/usr/local/sbin/geo-load")

def err(msg):
    print("REFUSED: " + msg, file=sys.stderr)
    if not ROOT and shutil.which("logger"):
        subprocess.run(["logger", "-p", "daemon.err", "-t", "geo-refresh", msg], check=False)
    sys.exit(1)

def codes():
    c = os.environ.get("CODES")
    if c is None:
        try:
            with open(ROOT + "/etc/default/xmpp-geo") as f:
                for line in f:
                    if line.startswith("CODES="):
                        c = line.split("=", 1)[1].strip().strip('"')
        except FileNotFoundError:
            pass
    out = [x.strip().upper() for x in (c or "").split(",") if x.strip()]
    for x in out:
        if len(x) != 2 or not x.isalpha():
            err(f"country code {x!r}: two letters expected")
    return out

def merge(nets):
    """CIDR networks -> ascending, merged (first, last) int ranges."""
    iv = sorted((int(n.network_address), int(n.broadcast_address)) for n in nets)
    out = []
    for lo, hi in iv:
        if out and lo <= out[-1][1] + 1:
            if hi > out[-1][1]:
                out[-1][1] = hi
        else:
            out.append([lo, hi])
    return out

def fmt(lo, hi):
    return f"{ipaddress.IPv4Address(lo)}-{ipaddress.IPv4Address(hi)}"

def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()

def main():
    cc = codes()
    if not cc:
        err("CODES empty: no country filter, nothing to refresh")
    os.makedirs(ROOT + "/run", exist_ok=True)
    lk = open(ROOT + "/run/geo-refresh.lock", "w")
    try:
        fcntl.flock(lk, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        err("another refresh is running")
    if os.environ.get("GEO_NO_UPDATE") != "1":
        cmd = ["location", "--quiet"]
        if os.environ.get("GEO_PUBLIC_KEY"):
            cmd += ["--database", ROOT + "/run/geo-refresh-test.db",
                    "--public-key", os.environ["GEO_PUBLIC_KEY"]]
        r = subprocess.run(cmd + ["update"], capture_output=True, text=True)
        if r.returncode != 0:
            err(f"location update rc {r.returncode}; last list kept")
    with tempfile.TemporaryDirectory() as tmp:
        r = subprocess.run(["location", "--quiet", "export", "--directory", tmp,
                            "--family=ipv4", "--format=list", *cc], capture_output=True, text=True)
        if r.returncode != 0:
            err(f"location export rc {r.returncode}")
        per, allnets = {}, []
        for c in cc:
            p = os.path.join(tmp, f"{c}v4.networks")
            nets = []
            try:
                with open(p) as f:
                    for n, line in enumerate(f, 1):
                        line = line.strip()
                        if line:
                            try:
                                nets.append(ipaddress.IPv4Network(line))
                            except ValueError:
                                err(f"{c} export line {n}: {line[:60]!r}")
            except FileNotFoundError:
                pass
            per[c] = len(merge(nets))
            allnets += nets
    ranges = merge(allnets)
    new = os.path.join(DIR, "new")
    os.makedirs(new, exist_ok=True)
    body = "".join(fmt(lo, hi) + "\n" for lo, hi in ranges)
    files = {
        "geo_allow.txt": body,
        "allow.conf": "".join(fmt(lo, hi) + " 1;\n" for lo, hi in ranges),
        "counts.json": json.dumps(per, sort_keys=True) + "\n",
    }
    for name, text in files.items():
        with open(os.path.join(new, name), "w") as f:
            f.write(text)
    with open(os.path.join(new, "SHA256SUMS"), "w") as f:
        for name in files:
            f.write(f"{sha(os.path.join(new, name))}  {name}\n")
    for name in list(files) + ["SHA256SUMS"]:
        os.chmod(os.path.join(new, name), 0o644)
    cur = os.path.join(DIR, "current")
    same = all(os.path.exists(os.path.join(cur, n)) and sha(os.path.join(cur, n)) == sha(os.path.join(new, n))
               for n in ("geo_allow.txt", "counts.json", "allow.conf"))
    print(f"{len(ranges)} ranges ({json.dumps(per, sort_keys=True)})")
    if same:
        print("unchanged: current/ kept")
        return subprocess.run([LOADER, "refreshed"]).returncode
    return subprocess.run([LOADER, "load", new, *sys.argv[1:]]).returncode

if __name__ == "__main__":
    sys.exit(main())
