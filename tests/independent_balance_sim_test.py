"""Focused tests for the independent simulator; no Godot runtime required."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from tools.independent_balance_sim import HEROES, balance_scales, damage, run
import random


def test_catalog_and_scale() -> None:
    assert len(HEROES) == 5
    hp1, atk1, def1 = balance_scales(1, 1)
    hp10, atk10, def10 = balance_scales(10, 1)
    assert hp1 < hp10 and atk1 < atk10
    assert def1 < def10


def test_damage_is_defense_mitigated_and_reproducible() -> None:
    attacker = type("F", (), {"attack": 130.0, "crit": 0.0})()
    target = type("F", (), {"defense": 48.0})()
    assert damage(attacker, target, 1.0, random.Random(1)) == 82
    assert damage(attacker, target, 1.4, random.Random(1)) == 134


def test_small_batch_is_reproducible() -> None:
    first = [x.__dict__ for x in run(60, workers=1, seed=1234)]
    second = [x.__dict__ for x in run(60, workers=1, seed=1234)]
    assert first == second


if __name__ == "__main__":
    test_catalog_and_scale()
    test_damage_is_defense_mitigated_and_reproducible()
    test_small_batch_is_reproducible()
    print("independent_balance_sim_test: PASS")
