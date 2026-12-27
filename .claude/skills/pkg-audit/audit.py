#!/usr/bin/env python3
"""Review the ad-hoc packages collected at http://nix-strays.ronove.

    audit.py                      packages to decide on, and those chosen but not added yet
    audit.py --all                also the configured and ignored ones
    audit.py choose <pkg> <place> record where a package goes
    audit.py ignore <pkg>         never suggest it again
    audit.py undo <pkg>           back to undecided

Only records choices in the collector; never edits the repo.
Run from the repo root. Standard library only.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

URL = os.environ.get("NIX_STRAYS_URL", "http://nix-strays.ronove")
ATTR = re.compile(r"[A-Za-z_][\w'+-]*(\.[A-Za-z_][\w'+-]*)*")
TITLES = {
    "decided": "CHOSEN, NOT ADDED YET",
    "open": "TO DECIDE",
    "configured": "CONFIGURED",
    "ignored": "IGNORED",
}


def call(method: str, path: str, body: dict | None = None) -> dict:
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(URL + path, data=data, method=method, headers={"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            return json.load(resp)
    except urllib.error.HTTPError as e:
        sys.exit(f"error: {e.code}: {e.read(500).decode(errors='replace')}")
    except OSError as e:
        sys.exit(f"error: cannot reach {URL}: {e}")


def attribute(package: str, host: str) -> str:
    """What `package` is in that host's nixpkgs, or a warning."""
    # Names come from other machines, so nothing but an attribute path gets in.
    if not ATTR.fullmatch(package):
        return "NOT AN ATTRIBUTE NAME"
    ref = f".#nixosConfigurations.{host}.pkgs.{package}.name"
    r = subprocess.run(["nix", "eval", "--raw", ref], capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else "NO SUCH ATTRIBUTE, find the right one"


def show(everything: bool) -> None:
    view = call("GET", "/api/packages")
    for h in view["hosts"]:
        print(f"{h['name']:14} last report {h['pushed_at'] or 'never'}")
    for state, title in TITLES.items():
        found = [p for p in view["packages"] if p["state"] == state]
        if not found or (state in ("configured", "ignored") and not everything):
            continue
        print(f"\n{title}")
        for p in found:
            where = p["place"] or (f"suggested {p['suggested']}" if p["suggested"] else "")
            hosts = ", ".join(h["name"] + (" (has it)" if h["configured"] else "") for h in p["hosts"])
            print(f"  {p['package']}  ->  {where or '-'}")
            print(f"      {p['days']} days, {p['requests']} requests, {p['uses']} uses, last {p['last']}, on {hosts}")
            if state in ("decided", "open"):
                note = "  (seen running, never requested by name)" if p["kinds"] == ["other"] else ""
                print(f"      nixpkgs: {attribute(p['package'], p['hosts'][0]['name'])}{note}")
    print("\nplaces:")
    for place in view["places"]:
        print(f"  {place['name']}: {', '.join(place['hosts'])}")


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--all", action="store_true")
    sub = p.add_subparsers(dest="cmd")
    choose = sub.add_parser("choose")
    choose.add_argument("package")
    choose.add_argument("place")
    for name in ("ignore", "undo"):
        sub.add_parser(name).add_argument("package")
    args = p.parse_args()
    if not args.cmd:
        show(args.all)
        return
    path = "/api/decisions/" + urllib.parse.quote(args.package, safe="")
    if args.cmd == "undo":
        call("DELETE", path)
    else:
        call("PUT", path, {"place": args.place if args.cmd == "choose" else None})
    print(f"{args.package}: {args.cmd} {getattr(args, 'place', '')}".rstrip())


if __name__ == "__main__":
    main()
