#!/usr/bin/env bash
# Scaffold a new scenario from _template.
#   ./tools/new-scenario.sh exercises 32-my-new-thing 2
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
COURSE="${1:?usage: new-scenario.sh <course-dir> <scenario-name> [num-steps]}"
NAME="${2:?usage: new-scenario.sh <course-dir> <scenario-name> [num-steps]}"
STEPS="${3:-1}"
DEST="$ROOT/$COURSE/$NAME"

[ -e "$DEST" ] && { echo "$DEST already exists"; exit 1; }
mkdir -p "$DEST"
cp "$ROOT/_template/"*.md "$ROOT/_template/"*.sh "$ROOT/_template/index.json" "$DEST/"

for i in $(seq 2 "$STEPS"); do
  cp "$ROOT/_template/step1.md" "$DEST/step${i}.md"
  cp "$ROOT/_template/step1-verify.sh" "$DEST/step${i}-verify.sh"
done

python3 - "$DEST" "$STEPS" "$NAME" <<'PY'
import json, sys, pathlib
dest, steps, name = pathlib.Path(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
cfg = json.loads((dest / "index.json").read_text())
cfg["title"] = name.replace("-", " ").title()
cfg["details"]["steps"] = [
    {"title": f"Step {i}", "text": f"step{i}.md", "verify": f"step{i}-verify.sh"}
    for i in range(1, steps + 1)
]
(dest / "index.json").write_text(json.dumps(cfg, indent=2) + "\n")
PY

chmod +x "$DEST"/*.sh

ST="$ROOT/$COURSE/structure.json"
if [ -f "$ST" ]; then
  python3 - "$ST" "$NAME" <<'PY'
import json, sys, pathlib
p, name = pathlib.Path(sys.argv[1]), sys.argv[2]
cfg = json.loads(p.read_text())
if not any(i["path"] == name for i in cfg["items"]):
    cfg["items"].append({"path": name})
p.write_text(json.dumps(cfg, indent=2) + "\n")
PY
  echo "registered in $COURSE/structure.json"
fi

echo "created $DEST with $STEPS step(s)"
