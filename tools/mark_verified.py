#!/usr/bin/env python3
"""Mark a history entry as fact-checked (Steven only), or undo it.

    python3 tools/mark_verified.py <entry_id> [--note "what was checked"]
    python3 tools/mark_verified.py <entry_id> --undo

Sets "verified" in data/history/<entry_id>.json, adds the note to
needs_check, and rewrites docs/fact-check-sheet.md.
"""
import argparse
import datetime
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

ap = argparse.ArgumentParser()
ap.add_argument("entry_id")
ap.add_argument("--note", default="")
ap.add_argument("--undo", action="store_true")
a = ap.parse_args()
path = ROOT / "data" / "history" / f"{a.entry_id}.json"
if not path.exists():
    sys.exit(f"no entry {a.entry_id}")
e = json.loads(path.read_text())
e["verified"] = not a.undo
if not a.undo:
    stamp = f"Verified {datetime.date.today().isoformat()}" + (f": {a.note}" if a.note else "") + "."
    e["needs_check"] = (e["needs_check"] + " " + stamp).strip()
path.write_text(json.dumps(e, indent=1, ensure_ascii=False) + "\n")
print(f"{a.entry_id}: verified = {e['verified']}")
subprocess.run([sys.executable, str(ROOT / "tools" / "fact_check_sheet.py")], check=True)
