#!/usr/bin/env python3
"""Write user://net_config.json for the in-game Supabase leaderboard.

Usage:
    python3 tools/configure_backend.py --url https://<ref>.supabase.co --key <anon-key>
    python3 tools/configure_backend.py --discover      # find config from env, print guidance

The config file is written to Godot's user data directory so no secret ever
lands in the repository. Environment variables NET_URL / NET_KEY override it.
"""
from __future__ import annotations

import argparse
import json
import os
import platform
import pathlib
import sys

APP_NAME = "SUN RUNNER"


def godot_user_dir(app_name: str = APP_NAME) -> pathlib.Path:
    system = platform.system()
    home = pathlib.Path.home()
    if system == "Linux":
        return home / ".local" / "share" / "godot" / "app_userdata" / app_name
    if system == "Darwin":
        return home / "Library" / "Application Support" / "Godot" / "app_userdata" / app_name
    if system == "Windows":
        return pathlib.Path(os.environ.get("APPDATA", home)) / "Godot" / "app_userdata" / app_name
    raise RuntimeError(f"unsupported platform: {system}")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--url", help="Supabase project URL, e.g. https://abcd.supabase.co")
    ap.add_argument("--key", help="Supabase anon/publishable key (never the service key)")
    ap.add_argument("--app-name", default=APP_NAME)
    ap.add_argument("--print-path", action="store_true")
    args = ap.parse_args()

    target = godot_user_dir(args.app_name)
    if args.print_path:
        print(target)
        return 0

    url = args.url or os.environ.get("NET_URL", "")
    key = args.key or os.environ.get("NET_KEY", "")
    if not url or not key:
        print("error: pass --url and --key (or set NET_URL / NET_KEY)", file=sys.stderr)
        return 2
    if "service_role" in key:
        print("error: refusing to write a service_role key into a client build", file=sys.stderr)
        return 2

    target.mkdir(parents=True, exist_ok=True)
    cfg = target / "net_config.json"
    cfg.write_text(json.dumps({"url": url.rstrip("/"), "anon_key": key}, indent=2))
    cfg.chmod(0o600)
    print(f"wrote {cfg}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
