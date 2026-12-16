"""Summarize paired, held-out neural_compare.gd JSONL batches."""
import argparse
from collections import Counter
import json
from pathlib import Path


def score(run, seat):
    if not run["complete"]:
        return None
    return 0.5 if run["winner"] == 2 else float(run["winner"] == seat)


def summarize(rows):
    counts = Counter()
    role = {0: Counter(), 1: Counter()}
    telemetry = Counter()
    total_us = [0, 0]
    total_steps = [0, 0]
    max_us = [0, 0]
    deltas = []
    for row in rows:
        base, trials = row["baseline"], row["trials"]
        if row["starter"] not in (0, 1) or base["neural_seat"] != -1 or len(trials) != 2 or {g["neural_seat"] for g in trials} != {0, 1}:
            raise ValueError("Each seed requires a control, two different neural seats and a valid starter.")
        counts["seeds"] += 1
        counts["incomplete_controls"] += not base["complete"]
        for run in trials:
            seat = run["neural_seat"]
            if run.get("neural_metrics"):
                telemetry.update(run["neural_metrics"])
                telemetry["recorded_trials"] += 1
            actual = score(run, seat)
            label = "incomplete" if actual is None else {1.0: "wins", 0.5: "draws", 0.0: "losses"}[actual]
            counts[label] += 1
            role[int(seat != row["starter"])][label] += 1
        # Keep both seats or neither when measuring lift; don't reward aborted games.
        if base["complete"] and all(run["complete"] for run in trials):
            counts["complete_seeds"] += 1
            seed_delta = 0.0
            for run in trials:
                seat = run["neural_seat"]
                difference = score(run, seat) - score(base, seat)
                counts["improved"] += difference > 0
                counts["worsened"] += difference < 0
                counts["unchanged"] += difference == 0
                seed_delta += difference
                for i, game in enumerate((base, run)):
                    total_us[i] += game["step_us_by_seat"][seat]
                    total_steps[i] += game["steps_by_seat"][seat]
                    max_us[i] = max(max_us[i], game["max_step_us_by_seat"][seat])
            deltas.append(seed_delta)
    n = 2 * counts["complete_seeds"]
    return {"counts": dict(counts), "neural_first": dict(role[0]), "neural_second": dict(role[1]),
            "neural_metrics": dict(telemetry),
            "paired_lift_pp": round(100 * sum(deltas) / n, 2) if n else None,
            "mean_ms_per_step_control_then_neural": [round(us / steps / 1000, 3) if steps else None for us, steps in zip(total_us, total_steps)],
            "max_ms_per_step_control_then_neural": [round(us / 1000, 3) for us in max_us]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("batches", nargs="+", type=Path)
    args = parser.parse_args()
    rows = []
    seen = set()
    for path in args.batches:
        with path.open(encoding="utf-8") as source:
            for line in source:
                row = json.loads(line)
                key = tuple(row["decks"]), row["seed"]
                if key in seen:
                    raise SystemExit(f"Duplicate matchup and seed: {key}")
                seen.add(key)
                rows.append(row)
    if not rows:
        raise SystemExit("No completed seed records.")
    if len({row["model"] for row in rows}) != 1:
        raise SystemExit("Compare one checkpoint at a time.")
    policies = {row.get("policy", "plain") for row in rows}
    if len(policies) != 1:
        raise SystemExit("Summarize one neural policy at a time.")
    pairs = sorted({tuple(row["decks"]) for row in rows})
    report = {"model": rows[0]["model"], "policy": policies.pop(), "overall": summarize(rows),
              "matchups": {" vs ".join(decks): summarize([r for r in rows if tuple(r["decks"]) == decks]) for decks in pairs}}
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
