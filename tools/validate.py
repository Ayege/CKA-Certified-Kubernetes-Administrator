#!/usr/bin/env python3
"""Validate every Killercoda scenario in this repo before pushing.

Checks that index.json parses, that every referenced file exists and is
executable where it needs to be, that imageids are known, and that every
structure.json points at real directories.
"""
import json, os, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
KNOWN_IMAGES = {"ubuntu", "kubernetes-kubeadm-1node", "kubernetes-kubeadm-2nodes"}
errors, count = [], 0

for index in sorted(ROOT.rglob("index.json")):
    d = index.parent
    rel = d.relative_to(ROOT)
    count += 1
    try:
        cfg = json.loads(index.read_text())
    except json.JSONDecodeError as e:
        errors.append(f"{rel}/index.json: invalid JSON: {e}")
        continue

    if not cfg.get("title"):
        errors.append(f"{rel}: missing 'title'")
    img = cfg.get("backend", {}).get("imageid")
    if not img:
        errors.append(f"{rel}: missing backend.imageid")
    elif img not in KNOWN_IMAGES:
        errors.append(f"{rel}: unknown imageid '{img}'")

    details = cfg.get("details", {})
    blocks = [(k, details[k]) for k in ("intro", "finish") if k in details]
    blocks += [(f"step{i}", s) for i, s in enumerate(details.get("steps", []), 1)]
    if not details.get("steps"):
        errors.append(f"{rel}: no steps defined")
    intro = details.get("intro", {})
    if intro.get("background") and intro.get("foreground") != "foreground.sh":
        errors.append(f"{rel}: intro has a background script but no foreground.sh to wait for it "
                      "(the learner gets a terminal before setup finishes) — run tools/sync.py")
    bgp = d / intro.get("background", "")
    if intro.get("background") and bgp.is_file() and "/tmp/scenario-ready" not in bgp.read_text():
        errors.append(f"{rel}: background.sh never writes /tmp/scenario-ready — run tools/sync.py")

    for name, block in blocks:
        for field in ("text", "background", "foreground", "verify"):
            ref = block.get(field)
            if not ref:
                continue
            p = d / ref
            if not p.exists():
                errors.append(f"{rel}: {name}.{field} -> missing file '{ref}'")
                continue
            if ref.endswith(".sh"):
                if not os.access(p, os.X_OK):
                    errors.append(f"{rel}: {ref} is not executable (chmod +x)")
                if not p.read_text().startswith("#!"):
                    errors.append(f"{rel}: {ref} has no shebang")

    for _host, files in details.get("assets", {}).items():
        for entry in files:
            f = entry.get("file", "")
            if "*" in f:
                continue
            if not (d / "assets" / f).exists():
                errors.append(f"{rel}: asset '{f}' not found under assets/")

for structure in sorted(ROOT.rglob("structure.json")):
    rel = structure.relative_to(ROOT)
    try:
        cfg = json.loads(structure.read_text())
    except json.JSONDecodeError as e:
        errors.append(f"{rel}: invalid JSON: {e}")
        continue
    for item in cfg.get("items", []):
        if ".." in pathlib.PurePosixPath(item["path"]).parts:
            errors.append(f"{rel}: item path '{item['path']}' leaves the course directory; "
                          "Killercoda will not build it — run tools/sync.py")
            continue
        target = (structure.parent / item["path"]).resolve()
        if not target.is_dir():
            errors.append(f"{rel}: item path '{item['path']}' does not exist")

# domain copies must match their exercise exactly
import filecmp
for dom_struct in sorted((ROOT / "domains").glob("*/structure.json")):
    for item in json.loads(dom_struct.read_text()).get("items", []):
        copy, src = dom_struct.parent / item["path"], ROOT / "exercises" / pathlib.Path(item["path"]).name
        if not (copy.is_dir() and src.is_dir()):
            continue
        cmp = filecmp.dircmp(src, copy)
        if cmp.left_only or cmp.right_only or cmp.diff_files:
            errors.append(f"{copy.relative_to(ROOT)}: out of sync with exercises/{src.name} — run tools/sync.py")

print(f"Checked {count} scenarios.")
if errors:
    print("\nFAILED:")
    for e in errors:
        print("  -", e)
    sys.exit(1)
print("All good.")
