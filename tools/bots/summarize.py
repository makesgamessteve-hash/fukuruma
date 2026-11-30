#!/usr/bin/env python3
"""Summarises playtest bot logs (tools/bots/run.sh): one row per run with the game time of the key milestones."""
import re
import sys
from pathlib import Path

KEYS = [("taken", "contract_1_taken"), ("launch", "launched"), ("c1 done", "contract_1_complete"),
        ("c1 paid", "contract_1_handed_in"), ("log1", "search_log_1"), ("log4", "search_log_4"),
        ("log6", "search_log_6"), ("carving", "carving_open"), ("ending", "ending_chosen")]

def main(folder):
    print("| run | strategy | " + " | ".join(k for k, _ in KEYS) + " | contracts paid | outcome | game time | wall |")
    print("|" + "---|" * (len(KEYS) + 6))
    for log in sorted(Path(folder).glob("run*.log"), key=lambda p: int(re.sub(r"\D", "", p.stem))):
        text = log.read_text(errors="replace")
        ms = {k: v for v, k in re.findall(r"t=(\d+:\d\d:\d\d) MILESTONE (\S+)", text)[::-1]}
        start = re.search(r"START seed=(\d+) strategy=(\w+)", text)
        end = re.search(r"END outcome=(.+?) t=(\S+)", text)
        wall = re.search(r"WALL ([\d.]+) s", text)
        paid = len(set(re.findall(r"MILESTONE contract_(\d+)_handed_in", text)))
        cells = [ms.get(m, "-") for _, m in KEYS]
        print(f"| {start.group(1) if start else '?'} | {start.group(2) if start else '?'} | " + " | ".join(cells)
              + f" | {paid} | {end.group(1) if end else 'crash'} | {end.group(2) if end else '?'} | {wall.group(1) if wall else '?'} s |")

if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "build/bots")
