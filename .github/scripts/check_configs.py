#!/usr/bin/env python3
"""Repo checks run by CI (and runnable locally: python3 .github/scripts/check_configs.py).

- Every tracked .json / .jsonc / .toml / .yaml file parses
- packages.txt is sorted, with no duplicates, blank lines or stray whitespace
- shares.txt lines are "//server/share /mount/point", with no repeated mount points
- The README's "Repository structure" tree lists exactly the stow packages
- The `keybinds` list in .zshrc, the README keybinding table and the custom
  bindkey calls all name the same keys
"""

import json
import re
import subprocess
import sys
import tomllib
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[2]
errors: list[str] = []


def error(msg: str) -> None:
    errors.append(msg)
    print(f"  FAIL {msg}")


def strip_jsonc(text: str) -> str:
    """Remove // and /* */ comments and trailing commas, leaving strings alone."""
    out, i, n = [], 0, len(text)
    in_str = False
    while i < n:
        c = text[i]
        if in_str:
            out.append(c)
            if c == "\\" and i + 1 < n:
                out.append(text[i + 1])
                i += 1
            elif c == '"':
                in_str = False
        elif c == '"':
            in_str = True
            out.append(c)
        elif text.startswith("//", i):
            while i < n and text[i] != "\n":
                i += 1
            continue
        elif text.startswith("/*", i):
            end = text.find("*/", i + 2)
            i = n if end == -1 else end + 2
            continue
        else:
            out.append(c)
        i += 1
    return re.sub(r",(\s*[}\]])", r"\1", "".join(out))


PARSERS = {
    ".json": json.loads,
    ".jsonc": lambda t: json.loads(strip_jsonc(t)),
    ".toml": tomllib.loads,
    ".yaml": yaml.safe_load,
    ".yml": yaml.safe_load,
}


def check_config_files() -> None:
    print("Config files:")
    tracked = subprocess.run(
        ["git", "ls-files"], cwd=ROOT, capture_output=True, text=True, check=True
    ).stdout.splitlines()
    for rel in tracked:
        parse = PARSERS.get(Path(rel).suffix)
        if not parse:
            continue
        try:
            parse((ROOT / rel).read_text(encoding="utf-8"))
            print(f"  ok   {rel}")
        except Exception as e:  # noqa: BLE001 - report any parse failure
            error(f"{rel}: {e}")


def check_packages() -> None:
    print("packages.txt:")
    before = len(errors)
    lines = (ROOT / "packages.txt").read_text(encoding="utf-8").split("\n")
    if lines and lines[-1] == "":
        lines.pop()  # final newline
    for n, line in enumerate(lines, 1):
        if not line:
            error(f"packages.txt:{n}: blank line")
        elif line != line.strip() or " " in line:
            error(f"packages.txt:{n}: whitespace in {line!r}")
    pkgs = [l for l in lines if l.strip()]
    dupes = sorted({p for p in pkgs if pkgs.count(p) > 1})
    if dupes:
        error(f"packages.txt: duplicates: {', '.join(dupes)}")
    if pkgs != sorted(pkgs):
        first = next(a for a, b in zip(pkgs, sorted(pkgs)) if a != b)
        error(f"packages.txt: not sorted (first out of place: {first})")
    if len(errors) == before:
        print(f"  ok   {len(pkgs)} packages, sorted, no duplicates")


def check_shares() -> None:
    print("shares.txt:")
    before = len(errors)
    mounts: list[str] = []
    for n, raw in enumerate((ROOT / "shares.txt").read_text(encoding="utf-8").splitlines(), 1):
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        fields = line.split()
        if len(fields) != 2:
            error(f"shares.txt:{n}: expected '<//server/share> <mount point>', got {line!r}")
            continue
        share, mnt = fields
        if not re.fullmatch(r"//[^/\s]+/[^\s]+", share):
            error(f"shares.txt:{n}: share {share!r} should look like //server/name")
        if not mnt.startswith("/") or mnt == "/":
            error(f"shares.txt:{n}: mount point {mnt!r} should be an absolute path like /mnt/name")
        mounts.append(mnt)
    dupes = sorted({m for m in mounts if mounts.count(m) > 1})
    if dupes:
        error(f"shares.txt: mount point used more than once: {', '.join(dupes)}")
    if len(errors) == before:
        print(f"  ok   {len(mounts)} shares")


def check_keybinds() -> None:
    print("Keybindings:")
    before = len(errors)
    zshrc = (ROOT / "zsh/.zshrc").read_text(encoding="utf-8")
    readme = (ROOT / "README.md").read_text(encoding="utf-8")

    block = re.search(r"^_KEYBINDS=\((.*?)^\)", zshrc, re.S | re.M)
    if not block:
        error("zsh/.zshrc: _KEYBINDS list not found")
        return
    listed = set(re.findall(r'"([^"|]+)\|', block.group(1)))

    section = re.search(r"^### Keybindings\n(.*?)^(?:---|#)", readme, re.S | re.M)
    if not section:
        error("README.md: '### Keybindings' table not found")
        return
    documented = set(re.findall(r"^\| \*\*([^*]+)\*\* +\|", section.group(1), re.M))

    # Custom widgets bound in .zshrc: bindkey '^f' __widget / '^[i' __widget
    bound = set()
    for prefix, key in re.findall(r"bindkey '(\^\[?|\^)([a-z])' +__\w+", zshrc):
        bound.add(("Alt+" if prefix == "^[" else "Ctrl+") + key)

    for key in sorted(listed - documented):
        error(f"README.md: {key} is in the keybinds list but not the README table")
    for key in sorted(documented - listed):
        error(f"zsh/.zshrc: {key} is in the README table but not the keybinds list")
    for key in sorted(bound - listed):
        error(f"zsh/.zshrc: {key} is bound with bindkey but missing from the keybinds list")
    if len(errors) == before:
        print(f"  ok   {len(listed)} keys, README and .zshrc agree")


def check_readme_tree() -> None:
    print("README structure:")
    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    listed = set(re.findall(r"^[├└]── ([^/\s]+)/", readme, re.M)) - {".github"}
    # Same rule as install.sh: every non-hidden top-level directory is a package
    packages = {p.name for p in ROOT.iterdir() if p.is_dir() and not p.name.startswith(".")}
    for name in sorted(packages - listed):
        error(f"README.md: package {name}/ missing from the structure tree")
    for name in sorted(listed - packages):
        error(f"README.md: structure tree lists {name}/, which doesn't exist")
    if packages == listed:
        print(f"  ok   all {len(packages)} packages listed")


check_config_files()
check_packages()
check_shares()
check_readme_tree()
check_keybinds()

if errors:
    print(f"\n{len(errors)} problem(s) found")
    sys.exit(1)
print("\nAll checks passed")
