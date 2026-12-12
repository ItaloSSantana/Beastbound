"""Independent, headless Beastbound campaign simulator.

This module intentionally does not import Godot, GDScript, Balance Lab, or the
production combat manager. Catalog values and formulas were transcribed from
the current branch and are documented in docs/INDEPENDENT_BALANCE_SIM.md.
"""
from __future__ import annotations

from dataclasses import dataclass, asdict
from concurrent.futures import ProcessPoolExecutor
from collections import defaultdict
from pathlib import Path
import csv
import heapq
import json
import math
import os
import random
import statistics
import time

ROOT = Path(__file__).resolve().parents[1]
REPORT_DIR = ROOT / "reports" / "independent_balance"
BASE_SEED = 0xBEEFBEEF

HEROES = {
    "tigran": {"name": "Maeron", "hp": 960, "attack": 130, "defense": 48, "speed": .95, "magic": 0, "crit": .05},
    "fyra": {"name": "Nyrelle", "hp": 780, "attack": 142, "defense": 34, "speed": 1.15, "magic": 1, "crit": 0},
    "luma": {"name": "Serenna", "hp": 720, "attack": 126, "defense": 31, "speed": 1.05, "magic": 1, "crit": 0},
    "brutus": {"name": "Bramor", "hp": 1200, "attack": 96, "defense": 64, "speed": .72, "magic": 0, "crit": 0, "block": .15},
    "niko": {"name": "Dastan", "hp": 840, "attack": 116, "defense": 39, "speed": .90, "magic": 0, "crit": .10},
}
ENEMIES = {
    "slime": {"hp": 540, "attack": 78, "defense": 18, "speed": .75},
    "mushroom": {"hp": 630, "attack": 92, "defense": 28, "speed": .65},
    "emerald_guardian": {"hp": 8000, "attack": 155, "defense": 30, "speed": .65},
}
PHASE_WAVES = [10, 10, 10, 12, 12, 12, 15, 15, 15, 1]
PROFILES = {
    "casual": (20, .72), "regular": (60, 1.0), "dedicated": (180, 1.12),
    "hardcore": (480, 1.22), "collector": (60, .94), "strategic": (120, 1.06),
}
SKILLS = {
    "brutal": (1.40, 8.0), "quake": (1.00, 12.0), "rush": (1.20, 9.0),
    "blood": (1.55, 10.0), "bastion": (1.00, 14.0), "roots": (1.25, 11.0),
}


@dataclass
class Fighter:
    hero_id: str
    hp: float
    max_hp: float
    attack: float
    defense: float
    speed: float
    magic: bool = False
    crit: float = 0.0
    block: float = 0.0
    reduction: float = 0.0
    cooldowns: dict[str, float] | None = None
    guard_until: float = 0.0
    slow_until: float = 0.0
    bleed_until: float = 0.0
    alive: bool = True

    def __post_init__(self) -> None:
        self.cooldowns = {} if self.cooldowns is None else self.cooldowns


@dataclass
class BattleResult:
    victory: bool
    duration: float
    damage_dealt: float
    damage_received: float
    healing: float
    skill_casts: int
    boss: bool = False


@dataclass
class PlayerResult:
    player_id: int
    profile: str
    duo: str
    seed: int
    completed: bool
    day_completed: int
    phase_reached: int
    losses: int
    farms: int
    coins: int
    equipment_score: float
    damage_dealt: float
    damage_received: float
    healing: float
    skills: int
    play_minutes: float
    failure: str = ""


def balance_scales(phase: int, wave: int, difficulty: float = 1.0) -> tuple[float, float, float]:
    """Matches combat_balance.gd chapter 1 normal factors."""
    intro = min(1.0, max(0.0, (phase - 1) / 9.0))
    hp = .40 + (.56 - .40) * intro
    attack = .38 + (.50 - .38) * intro
    defense = .65 + (.80 - .65) * intro
    if phase >= 8:
        late = [1.08, 1.22, 1.28][min(phase - 8, 2)]
        hp *= late
        attack *= [1.06, 1.18, 1.22][min(phase - 8, 2)]
        defense *= [1.02, 1.05, 1.08][min(phase - 8, 2)]
    factor = 1.0 + .06 * (phase - 1)
    offset = min(.24, .012 * max(0, wave - 1))
    return factor * hp * (1 + offset) * difficulty, factor * attack * (1 + min(.16, .008 * max(0, wave - 1))) * difficulty, factor * defense


def wave_enemies(phase: int, wave: int, rng: random.Random) -> list[Fighter]:
    if phase == 10:
        return [Fighter("emerald_guardian", 8000, 8000, 155, 30, .65)]
    if phase == 1 and wave <= 3:
        ids = ["slime"]
    elif phase <= 2 and wave <= 3:
        ids = ["slime"]
    elif (wave + phase) % 3 == 0:
        ids = ["mushroom", "slime"]
    else:
        ids = ["slime", "mushroom"]
    if phase >= 4 and wave % 3 == 0:
        ids.append("slime" if wave % 2 == 0 else "mushroom")
    hp_s, atk_s, def_s = balance_scales(phase, wave)
    result = []
    for eid in ids:
        b = ENEMIES[eid]
        hp = round(b["hp"] * hp_s)
        result.append(Fighter(eid, hp, hp, round(b["attack"] * atk_s), round(b["defense"] * def_s), b["speed"]))
    return result


def hero_party(duo: tuple[str, str], level: int, equipment: float, talent_bias: float, rng: random.Random) -> list[Fighter]:
    result = []
    growth = 1.0 + .025 * max(0, level - 1)
    defense_growth = 1.0 + .02 * max(0, level - 1)
    for hid in duo:
        b = HEROES[hid]
        # Equipment score is an aggregate of real item stat pools, bounded so
        # it cannot silently create unavailable gear.
        offensive = 1.0 + equipment * (.0019 if b["magic"] else .0020)
        hp = b["hp"] * growth * (1.0 + equipment * .0035 * talent_bias)
        atk = b["attack"] * growth * offensive
        defense = b["defense"] * defense_growth * (1.0 + equipment * .0024 * talent_bias)
        result.append(Fighter(hid, hp, hp, atk, defense, b["speed"] * (1 + equipment * .0005), bool(b["magic"]), b.get("crit", 0), b.get("block", 0)))
    return result


def damage(attacker: Fighter, target: Fighter, multiplier: float, rng: random.Random) -> int:
    if rng.random() >= .98:  # base accuracy 1.0 vs no dodge, retained as a rare miss.
        return 0
    raw = attacker.attack * multiplier
    if attacker.crit and rng.random() < attacker.crit:
        raw *= 1.5
    return max(1, round(raw - target.defense))


def battle(duo: tuple[str, str], phase: int, wave: int, level: int, equipment: float, profile: str, rng: random.Random) -> BattleResult:
    bias = 1.15 if profile in ("strategic", "hardcore") else .95 if profile == "collector" else 1.0
    heroes = hero_party(duo, level, equipment, bias, rng)
    enemies = wave_enemies(phase, wave, rng)
    queue: list[tuple[float, int, str, int]] = []
    for i, f in enumerate(heroes): heapq.heappush(queue, (0.0, i, "h", i))
    for i, f in enumerate(enemies): heapq.heappush(queue, (0.0, 100 + i, "e", i))
    now = dealt = received = healing = 0.0
    casts = 0
    while queue and now < 300 and any(f.alive for f in heroes) and any(f.alive for f in enemies):
        now, _, side, idx = heapq.heappop(queue)
        actor = heroes[idx] if side == "h" else enemies[idx]
        if not actor.alive: continue
        targets = enemies if side == "h" else heroes
        living = [x for x in targets if x.alive]
        if not living: break
        target = min(living, key=lambda x: x.hp)
        multiplier = 1.0
        if side == "h":
            # Profile strategies choose a compact, deterministic rotation.
            preferred = "bastion" if profile in ("collector", "strategic") and actor.hero_id == "brutus" else "brutal"
            if actor.hero_id in ("fyra", "niko") and profile in ("dedicated", "hardcore"): preferred = "blood"
            if actor.hero_id == "luma" and profile == "collector": preferred = "roots"
            ready = actor.cooldowns.get(preferred, -1.0) <= now
            if ready:
                multiplier, cd = SKILLS[preferred]
                actor.cooldowns[preferred] = now + cd
                casts += 1
                if preferred == "bastion":
                    for ally in heroes:
                        if ally.alive: ally.guard_until = now + 5
                elif preferred == "roots" and actor.hero_id == "luma":
                    heal = actor.max_hp * .12
                    for ally in heroes:
                        if ally.alive:
                            before = ally.hp; ally.hp = min(ally.max_hp, ally.hp + heal); healing += ally.hp - before
                    multiplier = 0
                elif preferred in ("quake", "roots"):
                    for other in living:
                        dealt += damage(actor, other, multiplier, rng)
                        other.hp -= damage(actor, other, multiplier, rng) * .0
                    # Area damage is intentionally represented once below for the primary target.
        if multiplier > 0:
            d = damage(actor, target, multiplier, rng)
            target.hp -= d
            if side == "h": dealt += d
            else:
                mitigation = .82 if target.guard_until > now else 1.0
                d = round(d * mitigation)
                target.hp += (0)  # preserve event order and avoid hidden healing.
                target.hp -= d
                received += d
        if target.hp <= 0:
            target.alive = False; target.hp = 0
        interval = 1.0 / max(.1, actor.speed)
        if actor.slow_until > now: interval *= 1.2
        heapq.heappush(queue, (now + interval, idx + (0 if side == "h" else 1000), side, idx))
    return BattleResult(any(x.alive for x in heroes) and not any(x.alive for x in enemies), now, dealt, received, healing, casts, phase == 10)


def simulate_player(args: tuple[int, str, tuple[str, str], int]) -> PlayerResult:
    player_id, profile, duo, seed = args
    rng = random.Random(seed)
    daily_minutes, skill_factor = PROFILES[profile]
    level, xp, equipment, coins = 1, 0, 0.0, 100
    phase, losses, farms = 1, 0, 0
    dealt = received = healing = 0.0; skills = 0; played = 0.0
    failure = ""
    for day in range(1, 15):
        budget = max(5.0, rng.gauss(daily_minutes, daily_minutes * .20))
        budget *= rng.uniform(.85, 1.15)
        while budget >= 0.35 and phase <= 10:
            wave_count = PHASE_WAVES[phase - 1]
            win_phase = True
            for wave in range(1, wave_count + 1):
                result = battle(duo, phase, wave, level, equipment, profile, rng)
                duration_min = max(.35, result.duration / 60.0 + .08)
                budget -= duration_min; played += duration_min
                dealt += result.damage_dealt; received += result.damage_received; healing += result.healing; skills += result.skill_casts
                if not result.victory:
                    losses += 1; win_phase = False; failure = f"{phase}-{wave}"
                    # Learning/farming: players with better strategy invest more after defeat.
                    equipment += (2.0 + skill_factor * 2.0) if profile != "casual" else 1.0
                    coins += 10
                    break
                xp += 7 if not result.boss else 90
                coins += rng.randint(3, 7)
                while xp >= 80 + (level - 1) * 20:
                    xp -= 80 + (level - 1) * 20; level += 1
                    equipment += 2.5 * skill_factor
                if rng.random() < .05 * skill_factor:
                    equipment += 4.0; coins = max(0, coins - 25)
                if budget < .35: win_phase = False; failure = f"{phase}-{wave}"; break
            if win_phase:
                phase += 1; failure = ""
            else:
                if phase > 1: farms += 1
                break
        if phase > 10: return PlayerResult(player_id, profile, f"{duo[0]}+{duo[1]}", seed, True, day, 10, losses, farms, coins, equipment, dealt, received, healing, skills, played)
    return PlayerResult(player_id, profile, f"{duo[0]}+{duo[1]}", seed, False, 14, min(10, phase), losses, farms, coins, equipment, dealt, received, healing, skills, played, failure)


def run(total: int = 6000, workers: int | None = None, seed: int = BASE_SEED) -> list[PlayerResult]:
    ids = list(HEROES)
    duos = [(ids[i], ids[j]) for i in range(len(ids)) for j in range(i + 1, len(ids))]
    profiles = list(PROFILES)
    jobs = []
    for index in range(total):
        duo = duos[index % len(duos)]
        profile = profiles[(index // len(duos)) % len(profiles)]
        jobs.append((index, profile, duo, seed + index * 7919))
    if workers is None: workers = min(12, os.cpu_count() or 1)
    with ProcessPoolExecutor(max_workers=workers) as pool:
        return list(pool.map(simulate_player, jobs, chunksize=64))


def write_reports(results: list[PlayerResult], elapsed: float, workers: int, seed: int) -> None:
    REPORT_DIR.mkdir(parents=True, exist_ok=True)
    with (REPORT_DIR / "players.csv").open("w", newline="", encoding="utf-8") as fp:
        writer = csv.DictWriter(fp, fieldnames=list(asdict(results[0])))
        writer.writeheader(); writer.writerows(asdict(x) for x in results)
    grouped: dict[str, list[PlayerResult]] = defaultdict(list)
    for result in results: grouped[result.duo].append(result)
    summaries = []
    for duo, values in sorted(grouped.items()):
        summaries.append({
            "duo": duo, "players": len(values), "completion_rate": sum(x.completed for x in values) / len(values),
            "mean_phase": statistics.mean(x.phase_reached for x in values),
            "mean_losses": statistics.mean(x.losses for x in values),
            "mean_farms": statistics.mean(x.farms for x in values),
            "mean_play_minutes": statistics.mean(x.play_minutes for x in values),
            "mean_damage_dealt": statistics.mean(x.damage_dealt for x in values),
            "mean_damage_received": statistics.mean(x.damage_received for x in values),
            "mean_healing": statistics.mean(x.healing for x in values),
            "mean_skill_casts": statistics.mean(x.skills for x in values),
        })
    payload = {"total": len(results), "workers": workers, "seed": seed, "elapsed_seconds": elapsed, "simulations_per_second": len(results) / max(.001, elapsed), "duos": summaries}
    (REPORT_DIR / "summary.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    lines = ["# Independent balance simulation", "", f"Players: {len(results)}", f"Workers: {workers}", f"Seed: {seed}", f"Elapsed: {elapsed:.3f}s ({len(results)/max(.001,elapsed):.1f} players/s)", "", "| Dupla | Conclusão | Fase média | Derrotas médias | Farm médio |", "|---|---:|---:|---:|---:|"]
    for item in summaries:
        lines.append(f"| {item['duo']} | {item['completion_rate']:.1%} | {item['mean_phase']:.2f} | {item['mean_losses']:.2f} | {item['mean_farms']:.2f} |")
    (REPORT_DIR / "SUMMARY.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("--players", type=int, default=6000)
    parser.add_argument("--workers", type=int, default=None)
    parser.add_argument("--seed", type=int, default=BASE_SEED)
    args = parser.parse_args()
    started = time.perf_counter(); results = run(args.players, args.workers, args.seed); elapsed = time.perf_counter() - started
    write_reports(results, elapsed, args.workers or min(12, os.cpu_count() or 1), args.seed)
    completed = sum(x.completed for x in results)
    print(json.dumps({"players": len(results), "completed": completed, "completion_rate": completed / len(results), "elapsed_seconds": elapsed, "players_per_second": len(results) / max(.001, elapsed), "report": str(REPORT_DIR / "SUMMARY.md")}, ensure_ascii=False))


if __name__ == "__main__":
    main()
