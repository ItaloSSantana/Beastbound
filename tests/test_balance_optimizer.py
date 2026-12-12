import json
import random
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from tools import independent_balance_audit as audit
from tools.balance_optimizer import exporter, optimizer, reporter
from tools.balance_optimizer.behavior import cohort
from tools.balance_optimizer.registry import build_registry, validate_candidate
from tools.balance_optimizer.validator import compare, defaults, optimistic_score, paired_progression_interval, validate


def quick_configuration():
    config = defaults()
    config.update(days=1,candidates=2,max_simulations=240,workers=2,max_seconds=90,exact_daily=True,holdout_repeats=1,
                  targets=[dict(day=1,stage=2,weight=1)], unlocked=["enemy.slime.hp"],
                  initial={"enemy.slime.hp":370},tolerance=0)
    for profile in config["profiles"].values():
        profile["minutes"] = 3
    return config


class OptimizerTests(unittest.TestCase):
    def test_registry_and_candidate_consumption(self):
        registry = build_registry()
        self.assertGreater(len(registry),100)
        self.assertEqual(registry["enemy.emerald_guardian.hp"].original,8000)
        self.assertEqual(registry["difficulty.hard"].original,1.35)
        with self.assertRaises(ValueError):
            validate_candidate({"difficulty.hard":2.0,"difficulty.extreme":1.5},registry)
        with self.assertRaises(ValueError):
            validate_candidate({"enemy.slime.hp":500.5},registry)
        r = audit.r
        baseline = r.enemies(1,1,1)
        try:
            r.TUNING = {"enemy.slime.hp":420}
            r.enemies.cache_clear()
            self.assertLess(r.enemies(1,1,1)[0][1],baseline[0][1])
            self.assertGreater(r.enemies(1,1,1,"extreme")[0][1],r.enemies(1,1,1,"hard")[0][1])
        finally:
            r.TUNING = {}
            r.enemies.cache_clear()

    def test_uninterrupted_120_phase_route(self):
        encounters = []
        earned_levels = []
        original = audit.r.enemies

        def record(chapter,phase,wave,difficulty):
            encounters.append((chapter,phase,wave,difficulty))
            return original(chapter,phase,wave,difficulty)

        def fast_win(heroes,lineup,rng,clock,bond,manual,budget,target_cursors):
            earned_levels.append(heroes[0].max_hp)
            return "win",clock,[entry[0] for entry in lineup],{}

        with patch.object(audit.r,"enemies",side_effect=record), patch.object(audit,"wave",side_effect=fast_win):
            row = audit.simulate((0,("tigran","fyra"),"regular",5,2,180),("normal","hard","extreme"))
        self.assertEqual(row["best"],120)
        self.assertEqual(len(row["reached"]),120)
        self.assertIn((1,1,1,"hard"),encounters)
        self.assertIn((1,1,1,"extreme"),encounters)
        transition = encounters.index((1,1,1,"hard"))
        self.assertGreater(earned_levels[transition],earned_levels[0])

    def test_manual_skill_can_fire_before_attack_timer(self):
        rng = __import__("random").Random(1)
        hero = audit.Unit("fyra",audit.r.attributes("fyra",120,142,0,1))
        hero.skills = [("brutal",audit.r.skill("fyra","brutal",{}))]
        _,_,_,events = audit.wave([hero],[("slime",500,10,0,.5,690)],rng,manual=True,budget=.5)
        self.assertEqual(events["skill_brutal"],1)
        self.assertGreater(events["damage_dealt"],0)

    def test_production_patch_is_narrow_and_validates_bounds(self):
        registry = build_registry()
        body,files = exporter.production_patch({"enemy.slime.hp":450,"xp.reward.emerald_guardian":310},registry)
        self.assertEqual(files,["scripts/combat/enemy_catalog.gd","scripts/rewards/enemy_reward_catalog.gd"])
        self.assertIn(b'"hp": 450',body)
        self.assertIn(b'"experience": 46 + REMOVED_BOSS_PHASE_XP',body)
        with self.assertRaises(ValueError):
            exporter.prepare(dict(status="complete",holdout={"passed":False}),Path("invalid.patch"))

    def test_end_to_end_and_resume(self):
        config = quick_configuration()
        registry = build_registry()
        self.assertEqual(validate(config,registry),["enemy.slime.hp"])
        self.assertEqual(len(cohort(config,9)),60)
        with TemporaryDirectory() as temp:
            path = Path(temp)
            state = optimizer.optimize(config,path,progress=lambda _:None)
            self.assertEqual(state["status"],"complete")
            self.assertEqual(state["used"],240)
            self.assertEqual(len(state["history"]),2)
            self.assertIsNotNone(state["holdout"])
            rows = [json.loads((path/record["cohort"]).read_text(encoding="utf-8")) for record in state["history"]]
            self.assertEqual([row["seed"] for row in rows[0]],[row["seed"] for row in rows[1]])
            holdout = json.loads((path/state["holdout"]["candidate"]["cohort"]).read_text(encoding="utf-8"))
            self.assertFalse({row["seed"] for row in rows[0]} & {row["seed"] for row in holdout})
            reporter.report(state,path)
            self.assertTrue((path/"progression.svg").exists())
            resumed = optimizer.optimize(config,path,progress=lambda _:None)
            self.assertEqual(resumed["used"],240)
            with self.assertRaises(ValueError):
                optimizer.optimize(config | {"seed":7},path,progress=lambda _:None)

    def test_optimistic_elimination_bound(self):
        config = quick_configuration()
        config.update(tolerance=0,targets=[dict(day=1,stage=40,weight=1)])
        rows = [dict(profile="regular",daily=[0])]*15
        registry = build_registry()
        self.assertEqual(optimistic_score([],20,config,{},registry),0)
        self.assertGreater(optimistic_score(rows,20,config,{},registry),50)

    def test_resume_after_timed_out_cohort(self):
        config = quick_configuration()
        with TemporaryDirectory() as temp:
            path = Path(temp)
            with patch.object(optimizer.Simulator,"evaluate",side_effect=TimeoutError("deadline")):
                cut = optimizer.optimize(config,path,progress=lambda _:None)
            self.assertEqual((cut["status"],cut["used"],cut["attempts"]),("interrupted",0,60))
            resumed = optimizer.optimize(config,path,progress=lambda _:None)
            self.assertEqual((resumed["status"],resumed["used"],resumed["attempts"]),("complete",240,300))

    def test_expanded_registry_changes_stats_and_export_protects_model(self):
        registry = build_registry()
        r = audit.r
        values = {"resist.tigran.fire":.5,"talent.sustain_variants.tigran.vigor.percent.hp":.045,
                  "skill.variant.fyra.brutal.multiplier":1.75,"gear.template.0.3":17.}
        r.TUNING = validate_candidate(values,registry)
        try:
            stats = r.attributes("tigran",960,130,48,.95,ranks={"vigor":2})
            self.assertEqual(stats["resist_fire"],.5)
            self.assertAlmostEqual(stats["hp"],1046.4)
            self.assertEqual(r.skill("fyra","brutal",{})["multiplier"],1.75)
            gear = audit.roll_item(random.Random(1),1,("tigran","fyra"),r.TEMPLATES[0],0)
            self.assertEqual(gear["modifiers"]["physical"],17)
        finally:
            r.TUNING = {}
        with self.assertRaises(ValueError):
            exporter.production_patch({"resist.tigran.fire":.5},registry)
        body,_ = exporter.production_patch({"talent.sustain_variants.tigran.vigor.percent.hp":.045},registry)
        self.assertIn(b'"hp": 0.045',body)

    def test_late_gain_does_not_hide_early_regression(self):
        parts = dict(pairing=0, pace=0, economy=0, diversity=0)
        base = dict(score=10,components=parts,milestones=[dict(day=1,deviation=0),dict(day=7,deviation=-15)])
        candidate = dict(score=5,components=parts,milestones=[dict(day=1,deviation=7),dict(day=7,deviation=0)])
        self.assertEqual(compare(base,candidate,.15)["marker_regressions"],[1])
        self.assertFalse(compare(base,candidate,.15)["passed"])

    def test_paired_interval_requires_replicates(self):
        config = quick_configuration()
        before = [dict(seed=i,duo="a+b",profile="regular",daily=[0]) for i in range(3)]
        after = [row|{"daily":[2]} for row in before]
        self.assertEqual(paired_progression_interval(before,after,config),[-2,-2])
        self.assertIsNone(paired_progression_interval(before[:2],after[:2],config))

    def test_melee_root_stops_approach_until_expiry(self):
        hero = audit.Unit("tigran",audit.r.attributes("tigran",960,130,48,1.))
        hero.effects["root"] = (1.,1.,1,float("inf"))
        lineup = [("slime",2000,1,0,.1,690)]
        _,_,_,first = audit.wave([hero],lineup,random.Random(1),budget=2.)
        self.assertEqual(first["damage_dealt"],0)
        self.assertGreater(hero.x,340)
        hero.effects["root"] = (1.,1.,1,float("inf"))
        _,_,_,second = audit.wave([hero],lineup,random.Random(1),budget=2.5)
        self.assertGreater(second["damage_dealt"],0)

    def test_periodic_damage_precedes_same_instant_regeneration(self):
        stats = audit.r.attributes("fyra",100,10,0,.1)
        hero = audit.Unit("fyra",stats | {"regen":1.})
        hero.hp = 1
        hero.effects["burn"] = (1.,1.,1,1.)
        result,now,_,metrics = audit.wave([hero],[("slime",100,1,0,.1,690)],random.Random(1))
        self.assertEqual((result,now,hero.hp,metrics["healing"]),("loss",1.,0,0))

    def test_affix_probability_changes_distribution(self):
        r = audit.r
        def rolls():
            rng = random.Random(17)
            return sum("crit" in audit.roll_item(rng,1,("tigran","fyra"),r.TEMPLATES[0],1)["modifiers"]
                       for _ in range(200))
        base = rolls()
        try:
            r.TUNING = {"gear.weight.physical.crit":10.}
            self.assertGreater(rolls(),base+60)
        finally:
            r.TUNING = {}


if __name__ == "__main__":
    unittest.main()
