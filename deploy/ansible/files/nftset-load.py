#!/usr/bin/python3
"""Load the country allow list (table inet geo) or the threat blocklist
(table inet block) into nftables. Run as root.

Installed twice by deploy/ansible/site.yml; the name picks the kind:
  /usr/local/sbin/geo-load              table inet geo, files in /var/lib/xmpp-geo
  /usr/local/sbin/xmpp-blocklist-load   table inet block, files in /var/lib/xmpp-blocklist

  load [DIR] [--deadman SEC]  check DIR (default current/), build the other
                              generation beside the live one, swap. Without
                              --deadman: commit at once. With it: a timer runs
                              `rollback` after SEC seconds unless `commit` runs.
  commit                      drop the old generation, copy DIR to current/
  rollback                    back to the old generation, or no table if none
  check [DIR]                 files, floor, ceiling and `nft -c`; changes nothing
  verify [DIR]                files, floor and ceiling only (no root, no nft)
  status                      the status file and the live table
  off                         delete the table (no filter)
  watchdog                    geo: live set under the floor deletes the table;
                              both: last good refresh over 3 days logs `err`

Fails open on purpose: any fault refuses, keeps the old rules or deletes the
table. An empty allow set would drop every visitor.

Memory: at most CHUNK kernel elements per transaction, and at least
MIN_AVAIL_KB available before each.
"""
import fcntl
import hashlib
import ipaddress
import json
import os
import shutil
import subprocess
import sys
import time

ROOT = os.environ.get("NFTSET_ROOT", "")
NFT = "/usr/sbin/nft"
CHUNK = int(os.environ.get("NFTSET_CHUNK", "25000"))
MIN_AVAIL_KB = 2 * 1024 * 1024
MEMINFO = os.environ.get("NFTSET_MEMINFO", "/proc/meminfo")
STALE_S = 3 * 86400
TCP = "3478, 5222, 5269, 5349"
UDP = "3478, 49152-65535"

KINDS = {
    "geo-load": {
        "kind": "geo", "table": "geo", "prio": -150,
        "dir": "/var/lib/xmpp-geo", "conf": "/etc/default/xmpp-geo",
        "files": {"allow": ("geo_allow.txt", True)},
        "extra": ["allow.conf", "counts.json"],
    },
    "xmpp-blocklist-load": {
        "kind": "block", "table": "block", "prio": -140,
        "dir": "/var/lib/xmpp-blocklist", "conf": "/etc/default/xmpp-blocklist",
        "files": {"single": ("bl_single.txt", False), "range": ("bl_range.txt", True)},
        "extra": ["meta.json"],
    },
}

class Refused(Exception):
    pass

def log(prio, msg):
    """One line to stderr and, on a box, to the journal (`logger`)."""
    print(msg, file=sys.stderr)
    if not ROOT and shutil.which("logger"):
        subprocess.run(["logger", "-p", "daemon." + prio, "-t", NAME, msg], check=False)

def conf():
    c = {}
    try:
        with open(ROOT + K["conf"]) as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith("#") and "=" in line:
                    k, v = line.split("=", 1)
                    c[k.strip()] = v.strip().strip('"')
    except FileNotFoundError:
        pass
    c.update({k: v for k, v in os.environ.items() if k in ("WAN", "CAP")})
    return c

def base(*p):
    return os.path.join(ROOT + K["dir"], *p)

def readjson(path, default):
    try:
        with open(path) as f:
            return json.load(f)
    except (FileNotFoundError, ValueError):
        return default

def writefile(path, text):
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        f.write(text)
    os.chmod(tmp, 0o644)
    os.replace(tmp, path)

def parse_line(line, interval):
    """One element: 'a.b.c.d' (single set) or 'a.b.c.d-e.f.g.h' (interval).
    Returns (first, last) as ints; raises ValueError."""
    if interval:
        a, sep, b = line.partition("-")
        if not sep:
            raise ValueError(line)
        lo, hi = int(ipaddress.IPv4Address(a)), int(ipaddress.IPv4Address(b))
        if lo > hi:
            raise ValueError(line)
        return lo, hi
    x = int(ipaddress.IPv4Address(line))
    return x, x

def read_sums(d):
    sums = {}
    with open(os.path.join(d, "SHA256SUMS")) as f:
        for line in f:
            h, _, name = line.strip().partition("  ")
            sums[name] = h
    return sums

def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()

def verify(d):
    """Files, checksums, every line by value, floor, ceiling. Returns the
    parsed sets {name: [lines]} and a summary dict."""
    try:
        sums = read_sums(d)
    except FileNotFoundError:
        raise Refused(f"{d}: no SHA256SUMS")
    names = [fn for fn, _ in K["files"].values()] + K["extra"]
    for fn in names:
        p = os.path.join(d, fn)
        if not os.path.exists(p):
            raise Refused(f"{d}: {fn} missing")
        if sums.get(fn) != sha(p):
            raise Refused(f"{d}: {fn} does not match SHA256SUMS")
    sets, covered, total = {}, 0, 0
    for key, (fn, interval) in K["files"].items():
        lines, last = [], -1
        with open(os.path.join(d, fn)) as f:
            for n, line in enumerate(f, 1):
                line = line.strip()
                try:
                    lo, hi = parse_line(line, interval)
                except ValueError:
                    raise Refused(f"{fn} line {n}: not an address: {line[:60]!r}")
                if lo <= last:
                    raise Refused(f"{fn} line {n}: not ascending or overlapping")
                last = hi
                covered += hi - lo + 1
                lines.append(line)
        sets[key] = lines
        total += len(lines)
    last_good = readjson(base("last.json"), {})
    if K["kind"] == "geo":
        counts = readjson(os.path.join(d, "counts.json"), None)
        if not counts:
            raise Refused("counts.json: no country codes")
        empty = [c for c, v in counts.items() if v < 1]
        if empty:
            raise Refused(f"code without a range: {','.join(empty)}")
        codes = ",".join(sorted(counts))
        if last_good.get("codes") == codes and total < last_good.get("count", 0) / 2:
            raise Refused(f"{total} ranges, under half the last good {last_good['count']}")
        summary = {"codes": codes, "count": total, "covered": covered}
    else:
        meta = readjson(os.path.join(d, "meta.json"), None)
        if not meta:
            raise Refused("meta.json unreadable")
        if total < 1:
            raise Refused("empty blocklist")
        if total < last_good.get("count", 0) / 2:
            raise Refused(f"{total} entries, under half the last good {last_good['count']}")
        if last_good.get("covered") and covered > 2 * last_good["covered"]:
            raise Refused(f"{covered} addresses, over twice the last good {last_good['covered']}")
        cap = int(CONF.get("CAP", "0") or 0)
        if cap and covered > cap:
            raise Refused(f"{covered} addresses, over the cap {cap}")
        summary = {"codes": meta.get("codes", ""), "count": total, "covered": covered,
                   "tor_cut": meta.get("tor_cut", 0), "sources": meta.get("sources", {})}
    return sets, summary

def nft(script, check=False):
    args = [NFT, "-c", "-f", "-"] if check else [NFT, "-f", "-"]
    r = subprocess.run(args, input=script, text=True, capture_output=True)
    if r.returncode:
        raise Refused("nft: " + r.stderr.strip()[:400])

def nft_json(*args):
    r = subprocess.run([NFT, "-j", *args], text=True, capture_output=True)
    if r.returncode:
        return None
    return json.loads(r.stdout)["nftables"]

def live_gen():
    """'a', 'b' or None: which generation the chain's rules name."""
    j = nft_json("list", "chain", "inet", K["table"], "pre")
    if not j:
        return None
    text = json.dumps(j)
    for g in "ab":
        if f'"@{first_set()}_{g}"' in text:
            return g
    return None

def first_set():
    return next(iter(K["files"]))

def existing_sets():
    j = nft_json("list", "sets", "inet") or []
    return {x["set"]["name"] for x in j if "set" in x and x["set"].get("table") == K["table"]}

def set_decl(key, gen, t=None):
    interval = K["files"][key][1]
    flags = " flags interval;" if interval else ""
    return f"add set inet {t or K['table']} {key}_{gen} {{ type ipv4_addr;{flags} }}\n"

def rules(gen, t=None):
    t, wan = t or K["table"], CONF.get("WAN", "")
    if not wan:
        raise Refused(f"WAN not set in {K['conf']}")
    r = [f'iifname != "{wan}" accept', "ct state established,related accept"]
    if K["kind"] == "geo":
        r += ["ip saddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 } accept"]
        r += [f"meta nfproto ipv6 tcp dport {{ 443, {TCP} }} counter drop",
              f"meta nfproto ipv6 udp dport {{ {UDP} }} counter drop",
              f"ip saddr != @allow_{gen} tcp dport {{ {TCP} }} counter drop",
              f"ip saddr != @allow_{gen} udp dport {{ {UDP} }} counter drop"]
    else:
        for key in K["files"]:
            r += [f"ip saddr @{key}_{gen} tcp dport {{ {TCP} }} counter drop",
                  f"ip saddr @{key}_{gen} udp dport {{ {UDP} }} counter drop"]
    s = (f"add table inet {t}\n"
         f"add chain inet {t} pre {{ type filter hook prerouting priority {K['prio']}; policy accept; }}\n"
         f"flush chain inet {t} pre\n")
    return s + "".join(f"add rule inet {t} pre {x}\n" for x in r)

def chunks(key, gen, lines, t=None):
    per = CHUNK // 2 if K["files"][key][1] else CHUNK
    for i in range(0, len(lines), per):
        yield (f"add element inet {t or K['table']} {key}_{gen} {{ "
               + ", ".join(lines[i:i + per]) + " }\n")

def mem_ok():
    with open(MEMINFO) as f:
        for line in f:
            if line.startswith("MemAvailable:"):
                kb = int(line.split()[1])
                return kb, kb >= MIN_AVAIL_KB
    return 0, False

def status_write(**kv):
    st = readjson(base("status.json"), {})
    st.update(kv)
    writefile(base("status.json"), json.dumps(st, indent=1, sort_keys=True) + "\n")
    writefile(base("status"), "".join(f"{k}={v if not isinstance(v, (dict, list)) else json.dumps(v, sort_keys=True)}\n"
                                      for k, v in sorted(st.items())))

def lock():
    os.makedirs(ROOT + "/run", exist_ok=True)
    fd = open(ROOT + f"/run/{NAME}.lock", "w")
    try:
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        raise Refused("another run holds the lock")
    return fd

def disarm():
    if shutil.which("systemctl"):
        units = [f"{NAME}-deadman.timer", f"{NAME}-deadman.service"]
        subprocess.run(["systemctl", "stop", units[0]], capture_output=True, check=False)
        subprocess.run(["systemctl", "reset-failed", *units], capture_output=True, check=False)

def promote(src):
    """Copy src/ files into current/ (data first, SHA256SUMS last)."""
    cur = base("current")
    os.makedirs(cur, exist_ok=True)
    if os.path.realpath(src) == os.path.realpath(cur):
        return
    names = [fn for fn, _ in K["files"].values()] + K["extra"] + ["SHA256SUMS"]
    for fn in names:
        shutil.copyfile(os.path.join(src, fn), os.path.join(cur, fn + ".tmp"))
        os.chmod(os.path.join(cur, fn + ".tmp"), 0o644)
        os.replace(os.path.join(cur, fn + ".tmp"), os.path.join(cur, fn))

def cmd_verify(d):
    _, s = verify(d)
    print(json.dumps(s, sort_keys=True))

def cmd_check(d):
    sets, s = verify(d)
    t = f"{K['table']}_check"  # never committed: `nft -c`
    script = f"add table inet {t}\n"
    for key, lines in sets.items():
        script += set_decl(key, "a", t) + "".join(chunks(key, "a", lines, t))
    nft(script + rules("a", t), check=True)
    print("OK " + json.dumps(s, sort_keys=True))

def cmd_load(d, deadman):
    if os.path.exists(base("pending.json")):
        raise Refused("a load waits for commit or rollback")
    sets, s = verify(d)
    old = live_gen()
    new = "b" if old == "a" else "a"
    t = K["table"]
    have = existing_sets()
    stale = "".join(f"delete set inet {t} {k}_{new}\n" for k in K["files"] if f"{k}_{new}" in have)
    if stale:
        nft(stale)
    nft(f"add table inet {t}\n" + "".join(set_decl(k, new) for k in K["files"]))
    try:
        for key, lines in sets.items():
            for c in chunks(key, new, lines):
                kb, ok = mem_ok()
                if not ok:
                    raise Refused(f"MemAvailable {kb} kB under {MIN_AVAIL_KB} kB")
                nft(c)
        nft(rules(new), check=True)
        nft(rules(new))
    except Refused:
        drop = "".join(f"delete set inet {t} {k}_{new}\n" for k in K["files"])
        subprocess.run([NFT, "-f", "-"], input=drop, text=True, capture_output=True)
        if old is None:
            subprocess.run([NFT, "delete", "table", "inet", t], capture_output=True)
        raise
    pend = {"old": old, "new": new, "dir": os.path.abspath(d), "summary": s}
    writefile(base("pending.json"), json.dumps(pend))
    if deadman:
        if not shutil.which("systemd-run"):
            cmd_rollback()
            raise Refused("deadman needs systemd-run")
        disarm()
        r = subprocess.run(["systemd-run", f"--unit={NAME}-deadman", f"--on-active={deadman}",
                            "/usr/local/sbin/" + NAME, "rollback"], capture_output=True, text=True)
        if r.returncode:
            cmd_rollback()
            raise Refused("deadman not armed: " + r.stderr.strip())
        print(f"LOADED generation {new}, deadman {deadman} s: run `{NAME} commit` or `{NAME} rollback`")
        return
    cmd_commit()

def cmd_commit():
    pend = readjson(base("pending.json"), None)
    if not pend:
        raise Refused("nothing to commit")
    disarm()
    t = K["table"]
    if pend["old"]:
        nft("".join(f"delete set inet {t} {k}_{pend['old']}\n" for k in K["files"]
                    if f"{k}_{pend['old']}" in existing_sets()))
    fresh = os.path.realpath(pend["dir"]) != os.path.realpath(base("current"))
    promote(pend["dir"])
    s = pend["summary"]
    writefile(base("last.json"), json.dumps({k: s[k] for k in ("codes", "count", "covered")}))
    now = int(time.time())
    extra = {"last_good_refresh": now} if fresh else {}
    status_write(generation=pend["new"], loaded_at=now, **extra, **s)
    os.replace(base("pending.json"), base("pending.done"))
    print(f"COMMITTED generation {pend['new']}: {s['count']} entries, {s['covered']} addresses")

def cmd_rollback():
    pend = readjson(base("pending.json"), None)
    disarm()
    t = K["table"]
    if not pend:
        raise Refused("nothing to roll back")
    if pend["old"]:
        nft(rules(pend["old"]))
        nft("".join(f"delete set inet {t} {k}_{pend['new']}\n" for k in K["files"]))
        msg = f"ROLLED BACK to generation {pend['old']}"
    else:
        subprocess.run([NFT, "delete", "table", "inet", t], capture_output=True)
        msg = "ROLLED BACK: no earlier generation, table deleted"
    os.replace(base("pending.json"), base("pending.done"))
    log("warning", msg)

def cmd_off():
    disarm()
    subprocess.run([NFT, "delete", "table", "inet", K["table"]], capture_output=True)
    if os.path.exists(base("pending.json")):
        os.replace(base("pending.json"), base("pending.done"))
    status_write(generation="off", loaded_at=int(time.time()))
    print(f"OFF: table inet {K['table']} deleted")

def live_count(gen):
    n = 0
    for key in K["files"]:
        j = nft_json("list", "set", "inet", K["table"], f"{key}_{gen}") or []
        for x in j:
            if "set" in x:
                n += len(x["set"].get("elem", []))
    return n

def cmd_status():
    try:
        with open(base("status")) as f:
            sys.stdout.write(f.read())
    except FileNotFoundError:
        print("no status file")
    g = live_gen()
    print(f"live_generation={g or 'none'}")
    if g:
        print(f"live_elements={live_count(g)}")
        r = subprocess.run([NFT, "list", "chain", "inet", K["table"], "pre"], capture_output=True, text=True)
        for line in r.stdout.splitlines():
            if "counter" in line or "drop" in line:
                print("rule: " + line.strip())

def cmd_refreshed():
    """The refresh found the list equal to current/: it is still good."""
    status_write(last_good_refresh=int(time.time()))

def cmd_watchdog():
    rc = 0
    st = readjson(base("status.json"), {})
    age = time.time() - st.get("last_good_refresh", 0)
    if st.get("generation") not in (None, "off") and age > STALE_S:
        log("err", f"last good refresh {int(age // 3600)} h ago (over 72 h)")
        rc = 1
    if K["kind"] == "geo":
        g = live_gen()
        floor = readjson(base("last.json"), {}).get("count", 0) / 2
        if g and live_count(g) < floor:
            subprocess.run([NFT, "delete", "table", "inet", K["table"]], capture_output=True)
            log("err", f"live set under the floor {int(floor)}: table deleted")
            rc = 1
    return rc

def main():
    a = sys.argv[1:]
    if not a:
        print(__doc__)
        return 2
    cmd, rest = a[0], a[1:]
    d = base("current")
    deadman = 0
    while rest:
        x = rest.pop(0)
        if x == "--deadman":
            deadman = int(rest.pop(0))
            if not 30 <= deadman <= 3600:
                raise Refused("deadman must be 30-3600 s")
        else:
            d = x
    if cmd == "verify":
        return cmd_verify(d) or 0
    if os.geteuid() != 0 and not ROOT:
        raise Refused("run as root")
    if cmd == "status":
        return cmd_status() or 0
    fd = lock()
    try:
        f = {"check": lambda: cmd_check(d), "load": lambda: cmd_load(d, deadman),
             "commit": cmd_commit, "rollback": cmd_rollback, "off": cmd_off,
             "watchdog": cmd_watchdog, "refreshed": cmd_refreshed}.get(cmd)
        if not f:
            print(__doc__)
            return 2
        return f() or 0
    finally:
        fd.close()

NAME = os.environ.get("NFTSET_NAME") or os.path.basename(sys.argv[0])
if NAME not in KINDS:
    sys.exit(f"called as {NAME}: install as geo-load or xmpp-blocklist-load")
K = KINDS[NAME]
CONF = conf()
if __name__ == "__main__":
    try:
        sys.exit(main())
    except Refused as e:
        log("err", "REFUSED: " + str(e))
        sys.exit(1)
