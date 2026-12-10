#!/usr/bin/env python3
"""Static guards for the SUN RUNNER codebase.

Catches mistakes that only surface at runtime in Godot:
  1. A script uses a preload-only helper class (ChapterTheme, EnvironmentBuilder)
     without preloading it.
  2. A .tscn declares the wrong `load_steps` count.
  3. A .tscn references a res:// path that does not exist.

Exit code 1 on any finding, so CI fails loudly.
"""
from __future__ import annotations

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PRELOAD_ONLY = {
    "ChapterTheme": "res://scripts/core/chapter_theme.gd",
    "EnvironmentBuilder": "res://scripts/world/environment_builder.gd",
}

problems: list[str] = []


def check_preloads() -> None:
    for path in ROOT.rglob("*.gd"):
        if ".godot" in path.parts:
            continue
        text = path.read_text(encoding="utf-8", errors="ignore")
        for name, res in PRELOAD_ONLY.items():
            if re.search(rf"\b{name}\.", text) and res not in text:
                problems.append(f"{path.relative_to(ROOT)}: uses {name} without preload({res})")


def check_scenes() -> None:
    for path in list(ROOT.rglob("*.tscn")):
        if ".godot" in path.parts:
            continue
        text = path.read_text(encoding="utf-8", errors="ignore")
        rel = path.relative_to(ROOT)
        m = re.search(r"load_steps=(\d+)", text)
        if m:
            declared = int(m.group(1))
            actual = (
                len(re.findall(r"^\[ext_resource", text, re.M))
                + len(re.findall(r"^\[sub_resource", text, re.M))
                + 1
            )
            if declared != actual:
                problems.append(f"{rel}: load_steps={declared}, expected {actual}")
        for res in re.findall(r'path="res://([^"]+)"', text):
            if not (ROOT / res).exists():
                problems.append(f"{rel}: missing resource res://{res}")
        for res in re.findall(r'(?<!")res://([\w./-]+\.(?:gd|tscn|glb|png|ogg|ttf|gdshader))', text):
            if not (ROOT / res).exists():
                problems.append(f"{rel}: missing resource res://{res}")


def main() -> int:
    check_preloads()
    check_scenes()
    if problems:
        print("static checks FAILED:")
        for p in problems:
            print("  -", p)
            if "--github" in sys.argv:
                print(f"::error title=static check::{p}")
        return 1
    print("static checks passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
