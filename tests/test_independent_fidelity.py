import random
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import independent_fidelity_rules as r
from independent_balance_audit import Account, Unit, roll_item, simulate, wave


class Fidelity(unittest.TestCase):
    def test_direct_damage_cases(self):
        a = r.attributes("fyra", 780, 142, 34, 1.15)
        b = r.attributes("brutus", 1200, 96, 64, .72)
        b["armor"] = 200
        self.assertEqual(r.hit(a, b, (0, .9, .9)), (78, False, False))
        self.assertEqual(r.hit(a, b, (0, .9, 0)), (55, False, True))
        b["dodge"] = .2
        self.assertEqual(r.hit(a, b, (.8, .9, .9))[0], 0)

    def test_damage_applied_once_and_no_free_first_attack(self):
        hero = Unit("fyra", r.attributes("fyra", 100, 1, 0, .1))
        outcome, _, _, metrics = wave([hero], [("slime", 100, 17, 0, 1, 690)], random.Random(4), budget=1.1)
        self.assertEqual((outcome, hero.hp, metrics["damage_received"]), ("budget", 83, 17))
        self.assertEqual(metrics["damage_dealt"], 0)

    def test_wave_state_and_death(self):
        hero = Unit("fyra", r.attributes("fyra", 100, 100, 0, 1))
        hero.hp = 20
        hero.skills = [("brutal", r.skill("fyra", "brutal", {}))]
        outcome, now, killed, metrics = wave([hero], [("slime", 10, 1, 0, .1, 690)], random.Random(4))
        self.assertEqual((outcome, killed, hero.hp, metrics["damage_dealt"]), ("win", ["slime"], 20, 10))
        self.assertEqual(hero.ready["brutal"], now + 8)
        _, _, _, second = wave([hero], [("slime", 10, 1, 0, .1, 690)], random.Random(4), now)
        self.assertEqual(second["skill_brutal"], 0)
        hero.hp = 0
        hero.refresh(r.attributes("fyra", 200, 100, 0, 1))
        self.assertEqual(hero.hp, 0)

    def test_progression_and_rewards(self):
        self.assertEqual(r.advance_xp(1, 79, 101), (3, 0))
        self.assertEqual(r.required_xp(13), 328)
        account = Account("regular", ("tigran", "fyra"), random.Random(3))
        account.reward(["emerald_guardian"], 1)
        self.assertEqual((account.level, account.xp), (3, 114))
        self.assertTrue(320 <= account.coins <= 330)
        account.energy, account.energy_at = 3, 0
        account.refresh_energy(599)
        self.assertEqual(account.energy, 4)

    def test_equipment_and_talents_change_damage_and_health(self):
        sword = r.ITEMS["training_sword"]
        a = r.attributes("tigran", 960, 130, 48, .95, [sword], {"force": 2, "vigor": 1})
        self.assertAlmostEqual(a["physical"], (130+12)*1.04)
        self.assertAlmostEqual(a["hp"], 960*1.03)
        self.assertFalse(r.eligible({}, "edge", 2))
        self.assertTrue(r.eligible({"force":1}, "edge", 3))
        self.assertAlmostEqual(r.skill("fyra", "brutal", {"brutal":1,"double":1})["multiplier"], 2.025)
        template = r.TEMPLATES[1]
        gear = roll_item(random.Random(1), 10, ("brutus", "fyra"), template, 2)
        self.assertTrue(gear["two_handed"])
        self.assertEqual(gear["modifiers"]["hp"], 112)
        self.assertAlmostEqual(gear["modifiers"]["block"], .056)

    def test_boss_scaling_and_chapters(self):
        self.assertEqual(r.enemies(1,10,1)[0][:5], ("emerald_guardian", 8831, 146, 40, .65))
        self.assertEqual([r.enemies(i,10,1)[0][0] for i in range(1,5)],
                         ["emerald_guardian","crystal_guardian","phoenix","glacial_guardian"])
        self.assertEqual([unit[0] for unit in r.enemies(1,4,3)], ["slime","mushroom","mushroom"])

    def test_boss_fourth_attack_hits_both_living_heroes(self):
        heroes = [Unit(key, r.attributes(key, 200, 1, 0, .1)) for key in ("fyra", "luma")]
        _, _, _, metrics = wave(heroes, [("emerald_guardian", 100, 10, 0, 1, 925)],
                                random.Random(4), budget=4.1)
        self.assertEqual(metrics["damage_received"], 50)
        self.assertEqual([hero.hp for hero in heroes], [170, 180])

    def test_serenna_support_changes_effective_healing(self):
        caster = Unit("luma", r.attributes("luma", 500, 100, 0, 1))
        _, _, _, metrics = wave([caster], [("slime", 999, 30, 0, 2, 690)],
                                random.Random(4), budget=3.1)
        self.assertEqual(metrics["healing"], 55)
        self.assertEqual(caster.hp, 375)

    def test_seed_replays_player(self):
        job = (0, ("tigran","fyra"), "strategic", 123, 1, 5.)
        self.assertEqual(simulate(job), simulate(job))


if __name__ == "__main__":
    unittest.main()
