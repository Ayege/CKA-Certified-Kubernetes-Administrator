#!/usr/bin/env python3
"""Keep generated scenario files in sync. Run before every push, then run validate.py.

1. Rewrites the shared prelude at the top of every background.sh from tools/lib/prelude.sh.
2. Copies tools/lib/foreground.sh into every scenario and wires it into index.json, so the
   terminal waits until background.sh has finished seeding the cluster.
3. Rebuilds domains/<domain>/<scenario>/ as copies of exercises/<scenario>/.
   Killercoda only builds scenarios that live inside the course directory, so the domain
   courses cannot point at ../../exercises — they need real copies. Edit the exercise,
   never the copy.
"""
import json, os, pathlib, shutil, stat

ROOT = pathlib.Path(__file__).resolve().parent.parent
LIB = ROOT / "tools" / "lib"
PRELUDE = (LIB / "prelude.sh").read_text()
FOREGROUND = (LIB / "foreground.sh").read_text()
END_MARKERS = ("# ---- end prelude ----", "untaint_cp() {")


def make_exec(p: pathlib.Path):
    p.chmod(p.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


def sync_scenario(d: pathlib.Path):
    bg = d / "background.sh"
    if bg.exists():
        lines = bg.read_text().splitlines(keepends=True)
        ends = [i for i, l in enumerate(lines) if l.startswith(END_MARKERS[0])]
        cut = ends[-1] if ends else next(
            (i for i, l in enumerate(lines) if l.startswith(END_MARKERS[1])), None)
        if cut is None:
            raise SystemExit(f"{bg}: no prelude end marker found")
        bg.write_text(PRELUDE + "".join(lines[cut + 1:]))
        make_exec(bg)

    fg = d / "foreground.sh"
    fg.write_text(FOREGROUND)
    make_exec(fg)

    idx = d / "index.json"
    cfg = json.loads(idx.read_text())
    cfg["details"].setdefault("intro", {})["foreground"] = "foreground.sh"
    idx.write_text(json.dumps(cfg, indent=2, ensure_ascii=False) + "\n")


def scenario_dirs(course: pathlib.Path):
    st = json.loads((course / "structure.json").read_text())
    return [course / i["path"] for i in st["items"]]


for course in ("exercises", "mock-exams"):
    for d in scenario_dirs(ROOT / course):
        sync_scenario(d)
sync_scenario(ROOT / "_template")

domains = ROOT / "domains"
for dom in scenario_dirs(domains):
    st = json.loads((dom / "structure.json").read_text())
    wanted = set()
    for item in st["items"]:
        name = pathlib.Path(item["path"]).name
        item["path"] = name
        wanted.add(name)
        dst = dom / name
        if dst.exists():
            shutil.rmtree(dst)
        shutil.copytree(ROOT / "exercises" / name, dst)
    for child in dom.iterdir():  # drop copies of scenarios no longer listed
        if child.is_dir() and child.name not in wanted:
            shutil.rmtree(child)
    (dom / "structure.json").write_text(json.dumps(st, indent=2, ensure_ascii=False) + "\n")

print("synced")
