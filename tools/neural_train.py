"""Train a small position evaluator. Inputs must be split by entire game, never by position."""
import argparse
import json
from pathlib import Path

import numpy as np


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("data", type=Path, nargs="+")
    parser.add_argument("--output", type=Path, default=Path("build/neural/candidate.json"))
    parser.add_argument("--epochs", type=int, default=200)
    parser.add_argument("--seed", type=int, default=17)
    args = parser.parse_args()
    rows = []
    for path in args.data:
        with path.open(encoding="utf-8") as source:
            for line in source:
                row = json.loads(line)
                row["group"] = (tuple(row["decks"]), row["match"])
                rows.append(row)
    groups = sorted({row["group"] for row in rows})
    if len(groups) < 10:
        raise SystemExit("São necessárias pelo menos 10 partidas completas para separar treinamento e validação.")
    rng = np.random.default_rng(args.seed)
    rng.shuffle(groups)
    held_out = set(groups[:max(1, len(groups) // 5)])
    x = np.asarray([row["features"] for row in rows], dtype=np.float64)
    y = np.asarray([row["result"] for row in rows], dtype=np.float64)
    if x.ndim != 2 or x.shape[1] != 16 or not np.isfinite(x).all():
        raise SystemExit("Dados inválidos: eram esperadas 16 características finitas por posição.")
    valid = np.asarray([row["group"] in held_out for row in rows])
    w = rng.normal(0, 0.12, (16, 16))
    b = np.zeros(16)
    v = rng.normal(0, 0.12, 16)
    c = 0.0
    train_x, train_y = x[~valid], y[~valid]
    for _ in range(args.epochs):
        hidden = np.maximum(0, train_x @ w + b)
        prob = 1 / (1 + np.exp(-np.clip(hidden @ v + c, -30, 30)))
        grad = (prob - train_y) / len(train_y)
        dv = hidden.T @ grad
        dh = grad[:, None] * v[None, :] * (hidden > 0)
        dw = train_x.T @ dh
        db = dh.sum(axis=0)
        dc = grad.sum()
        w -= 0.12 * dw
        b -= 0.12 * db
        v -= 0.12 * dv
        c -= 0.12 * dc
    pred = 1 / (1 + np.exp(-np.clip(np.maximum(0, x[valid] @ w + b) @ v + c, -30, 30)))
    score = np.mean((pred - y[valid]) ** 2)
    candidate = {"version": 1, "input_size": 16, "output_bias": c,
                 "hidden": [{"weights": w[:, i].tolist(), "bias": b[i], "output_weight": v[i]} for i in range(16)],
                 "validation": {"games": len(held_out), "positions": int(valid.sum()), "brier": float(score),
                                "baseline_brier": float(np.mean((0.5 - y[valid]) ** 2))}}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(candidate, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Modelo candidato: {args.output}; partidas de validação: {len(held_out)}; Brier: {score:.4f}; referência 0,5: {candidate['validation']['baseline_brier']:.4f}")


if __name__ == "__main__":
    main()
