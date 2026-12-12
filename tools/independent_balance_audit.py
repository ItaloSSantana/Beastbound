"""Event-driven campaign experiment using the audited independent rules."""
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from itertools import combinations, product
from pathlib import Path
import argparse
import json
import random
import statistics
import time

if __package__:
    from . import independent_fidelity_rules as r
else:
    import independent_fidelity_rules as r

PROFILES = dict(casual=20, regular=60, dedicated=180, hardcore=480, collector=60, strategic=120)
MISSIONS = r.literal("missions/mission_catalog.gd", "DEFINITIONS")
MELEE = {"tigran": (175, 640), "brutus": (125, 540), "niko": (95, 760)}
POOLS = {
    "": dict(hp=25, armor=3, magic_defense=3, crit=.008, dodge=.006, block=.008, physical_pen=.01, magic_pen=.01, speed=.012),
    "brutus": dict(hp=35, armor=4, magic_defense=4, block=.01, block_efficiency=.01, reduction=.005, dodge=.005),
    "physical": dict(hp=25, armor=3, physical=3, crit=.008, crit_damage=.02, physical_pen=.01, speed=.012, dodge=.006),
    "fyra": dict(hp=25, magic_defense=3, magic=3, magic_pen=.01, crit=.008, speed=.012, element_pen=.01, damage_light=2),
    "luma": dict(hp=25, magic_defense=3, magic=3, healing_done=.015, healing_received=.01, regen=.5, cooldown=.008, dodge=.006),
}
RATES = {"crit", "dodge", "block", "physical_pen", "magic_pen", "speed", "healing_done",
         "block_efficiency", "reduction", "crit_damage", "element_pen", "healing_received", "cooldown"}


def roll_item(rng, progression, duo, template=None, rank=None):
    if template is None:
        template = rng.choice([entry for entry in r.TEMPLATES if entry[4] in ("", *duo)])
    if rank is None:
        roll = rng.random()*100
        rank = sum(roll >= r.tune(f"gear.rarity_threshold.{i}",boundary)
                   for i,boundary in enumerate((50,80,94,99,99.9)))
    tier = progression//10
    _, slot, primary, amount, hero = template
    amount = r.tune(f"gear.template.{r.TEMPLATES.index(template)}.3",amount)
    switched = slot == "weapon" and rank in (2, 5)
    if switched:
        primary = {"tigran":"speed", "niko":"speed", "brutus":"block", "fyra":"magic_pen", "luma":"healing_done"}[hero]
        amount = (.04 if rank == 2 else .09) if hero == "brutus" else (.05 if rank == 2 else .10)
    two_handed = slot == "weapon" and hero == "brutus"
    defensive = r.tune("gear.defensive_scale",1.25)*(1+r.tune("gear.defensive_tier",.45)*tier+r.tune("gear.defensive_square",.04)*tier*tier)
    rate = 1+r.tune("gear.rate_tier",.12)*tier

    def scaled(key, value):
        step = .001 if key in RATES else 1.
        factor = rate if key in RATES else defensive if key in ("hp", "armor", "magic_defense") else 1+r.tune("gear.flat_tier",.35)*tier
        return r.iround(value*factor/step)*step

    rarity_factor = 1+r.tune("gear.rarity_bonus",.12)*rank
    mods = {primary: scaled(primary, amount*(1 if switched else rarity_factor)*(1.25 if primary in ("block","dodge") else 1))}
    if two_handed:
        mods["hp"] = r.iround(60*defensive)
        if primary == "block":
            mods["armor"] = r.iround(16*defensive)
        else:
            mods["block"] = scaled("block", .0375*rarity_factor)
    style = "physical" if hero in ("tigran","niko") else hero or "generic"
    pool = POOLS["" if style=="generic" else style]
    keys = [key for key in pool if key not in mods]
    for _ in range(min(rank,len(keys))):
        weights = [r.tune(f"gear.weight.{style}.{key}",1.) for key in keys]
        key = rng.choices(keys,weights,k=1)[0] if any(weight!=1. for weight in weights) else rng.choice(keys)
        keys.remove(key)
        amount = r.tune(f"gear.affix.{style}.{key}",pool[key])
        mods[key] = scaled(key, amount*rng.uniform(r.tune("gear.roll_low",.8),r.tune("gear.roll_high",1.2))*(1.6 if two_handed else 1)
                           *(1.25 if key in ("block","dodge","block_efficiency","reduction") else 1))
    return dict(slot=slot, hero=hero, rank=rank, level=max(1, tier*10), template=template,
                modifiers=mods, two_handed=two_handed)


class Account:
    def __init__(self, profile, duo, rng):
        self.duo, self.rng, self.profile = duo, rng, profile
        self.level, self.xp, self.bond = 1, 0, 0
        self.coins, self.energy, self.energy_at = r.tune("economy.start_coins",300), 100, 0.
        self.gear, self.materials, self.counts = [], Counter(), Counter()
        self.ranks = {key: {} for key in duo}
        self.equipped = {key: {} for key in duo}
        self.claimed = set()
        self.daily, self.weekly = Counter(), Counter()
        self.day = 0
        self.best = 0
        self.defense = rng.uniform(.65, 1.35) + (.28 if profile == "strategic" else 0.)
        self.patience = rng.randint(1, 4)
        self.manual = rng.random() < (.75 if profile == "strategic" else .25)
        self.chest_preference = rng.uniform(.70, 1.)
        self.build = rng.choice(("offense", "hybrid", "defense"))
        if profile == "strategic":
            self.build = "hybrid"

    def record(self, name, amount=1):
        self.counts[name] += amount
        self.daily[name] += amount
        self.weekly[name] += amount

    def refresh_energy(self, now):
        if self.energy < 100:
            interval = r.tune("economy.energy_regen",300)
            gained = max(0, int((now-self.energy_at)//interval))
            self.energy = min(100, self.energy+gained)
            self.energy_at += gained*interval

    def award_coins(self, amount):
        self.coins += amount
        self.counts["coins_earned"] += amount

    def reward(self, killed, wave_number):
        gain = 0
        for key in killed:
            definition = r.REWARDS[key]
            self.award_coins(self.rng.randint(definition["coins_min"], definition["coins_max"]) + wave_number//10)
            gain += r.tune("xp.reward."+key,definition["experience"])
            for drop in definition["drops"]:
                chance = r.tune("drop."+drop["item_id"],drop["drop_chance_percent"])
                if self.rng.random()*100 >= chance:
                    continue
                item = drop["item_id"]
                if "modifiers" in r.ITEMS[item]:
                    self.gear.append(r.ITEMS[item])
                else:
                    self.materials[item] += 1 + (self.rng.random()*100 < drop["critical_chance_percent"])
        self.record("kills", len(killed))
        self.level, self.xp = r.advance_xp(self.level, self.xp, gain)

    def chest(self, phase, now, final):
        self.refresh_energy(now)
        cost = r.tune("economy.chest_cost",10)
        if final and self.energy < cost:
            self.counts["energy_blocked"] += 1
            return False
        if self.rng.random() >= self.chest_preference:
            return False
        if final:
            if self.energy == 100:
                self.energy_at = now
            self.energy -= cost
            self.counts["energy_spent"] += cost
            self.award_coins(self.rng.randint(40, 80))
            if self.rng.random() < .8:
                self.gear.append(roll_item(self.rng, phase, self.duo))
        elif self.rng.random() < .2:
            self.award_coins(self.rng.randint(8, 20))
        self.materials[self.rng.choice(("slime_jelly", "mushroom_spore"))] += self.rng.randint(2,4) if final else self.rng.randint(1,2)
        self.record("chests")
        return True

    def missions(self):
        journey = self.counts | Counter(unique_phases=self.best, chapters=self.best//10,
                  hero_level=self.level, talents=max(map(lambda x: sum(x.values()), self.ranks.values())),
                  bond_level=sum(self.bond >= x for x in r.BOND_THRESHOLDS))
        for mission in MISSIONS:
            category = mission["category"]
            period, counters = {"daily": (self.day, self.daily), "weekly": ((self.day+3)//7, self.weekly), "journey": (0, journey)}[category]
            key = (mission["id"], period)
            if key not in self.claimed and counters[mission["metric"]] >= mission["goal"]:
                self.claimed.add(key)
                self.award_coins(mission["coins"])
                self.energy = min(100, self.energy + mission["energy"])
                self.materials.update(mission["items"])
                self.counts["missions"] += 1

    def score(self, item):
        defensive = {"hp": .09, "armor": 1.8, "magic_defense": 1.2, "block": 185, "dodge": 240,
                     "reduction": 350, "regen": 4, "healing_received": 70, "healing_done": 85, "block_efficiency": 60}
        offensive = {"physical": 1.5, "magic": 1.5, "crit": 110, "speed": 180, "magic_pen": 95,
                     "physical_pen": 95, "crit_damage": 65, "cooldown": 120, "damage_light": 1.5}
        return sum(value*(defensive.get(key, 0)*self.defense + offensive.get(key, 0))
                   for key, value in item["modifiers"].items())*(1+.05*item.get("enhancement", 0))

    def prepare(self):
        assigned = set()
        for hero in self.duo:
            ranks = self.ranks[hero]
            order = {
                "offense": ("force","edge","brutal","brutal-force","double","focus","frenzy","blood","duelist","king","step","energy","rush","quick","break"),
                "defense": ("vigor","armor","skin","guard","bastion","wall","balance","quake","stun","step","breath","trail","roots","wild"),
                "hybrid": ("step","energy","rush","quick","break","vigor","armor","skin","quake","area","stun","force","edge","brutal","double"),
            }[self.build]
            if hero == "luma":
                order = ("step","breath","trail","roots","roots-power","roots-quick","wild","vigor") + order
            while sum(ranks.values()) < self.level-1:
                choices = list(dict.fromkeys(name for name in (*order, *r.TALENTS) if r.eligible(ranks,name,self.level)))
                if not choices:
                    break
                index = 0 if self.rng.random() < .75 else self.rng.randrange(min(5,len(choices)))
                name = choices[index]
                ranks[name] = ranks.get(name,0)+1
            slots = {}
            for i, item in sorted(enumerate(self.gear), key=lambda row: self.score(row[1]), reverse=True):
                slot = "amulet" if item["slot"] in ("accessory","necklace") else item["slot"]
                if i in assigned or slot in slots or item.get("hero","") not in ("",hero) or item.get("level",1)>self.level:
                    continue
                if slot=="offhand" and slots.get("weapon",{}).get("two_handed"):
                    continue
                if slot=="weapon" and item.get("two_handed") and "offhand" in slots:
                    assigned.remove(slots.pop("offhand")["_index"])
                slots[slot] = item | {"_index":i}
                assigned.add(i)
            self.equipped[hero] = slots
        for i in sorted(assigned, key=lambda index: self.score(self.gear[index]), reverse=True):
            item = self.gear[i]
            target = item.get("enhancement",0)+1
            if "rank" not in item or target > 15:
                continue
            cost = r.tune("gear.enhance_cost",50)*(item["rank"]+1)*target
            if self.coins >= cost and self.materials["slime_jelly"] >= target*2 and (target < 6 or self.materials["mushroom_spore"] >= target):
                self.coins -= cost
                self.counts["coins_spent"] += cost
                self.materials["slime_jelly"] -= target*2
                if target >= 6:
                    self.materials["mushroom_spore"] -= target
                self.gear[i] = item | {"enhancement":target}
                self.record("enhancements")
        groups = {}
        discard = set()
        for i,item in enumerate(self.gear):
            if i not in assigned and "template" in item and not item.get("enhancement"):
                groups.setdefault((tuple(item["template"]),item["rank"]), []).append(i)
        for (template,rank), ids in groups.items():
            cost = r.tune("gear.reforge_cost",100)*(rank+1)
            if len(ids) >= 3 and self.coins >= cost and self.profile in ("collector","strategic","hardcore"):
                self.coins -= cost
                self.counts["coins_spent"] += cost
                upgraded = self.rng.random() < r.tune(f"gear.reforge_chance.{rank}",(.40,.30,.20,.10,.05,0)[rank])
                level = min(self.gear[i]["level"] for i in ids[:3])
                self.gear.append(roll_item(self.rng,level,self.duo,template,rank+upgraded))
                discard.update(ids[:3])
                self.record("reforges")
        for slots in self.equipped.values():
            for slot,item in slots.items():
                slots[slot] = self.gear[item["_index"]]
        if len(self.gear) > 38:
            unused = sorted((i for i in range(len(self.gear)) if i not in assigned and i not in discard),
                            key=lambda i: self.score(self.gear[i]))
            discard.update(unused[:max(0,len(self.gear)-38-len(discard))])
        if discard:
            self.gear = [item for i,item in enumerate(self.gear) if i not in discard]

    def configure(self, hero):
        key = hero.key
        base = r.HEROES[key]
        growth = min(20,self.level-1)+max(0,self.level-21)*.55
        ranks = self.ranks[key]
        value = lambda stat: r.tune(f"hero.{key}.{stat}",base[stat])
        stats = r.attributes(key, r.iround(value("hp")*(1+r.tune("hero.growth_hp",.03)*growth)),
                             r.iround(value("attack")*(1+r.tune("hero.growth_attack",.025)*growth)),
                             r.iround(value("defense")*(1+r.tune("hero.growth_defense",.02)*growth)), value("attack_speed"),
                             self.equipped[key].values(), ranks)
        hero.refresh(stats)
        hero.ranks = ranks.copy()
        advanced = [name for name in ("roots","blood","bastion") if ranks.get(name)]
        order = (("rush","brutal","quake") if self.build=="offense" else ("quake","rush","brutal"))
        if key == "luma" or self.build=="defense":
            order = tuple(advanced) + order
        else:
            order = tuple(name for name in advanced if name != "bastion") + order
        hero.skills = [(name,r.skill(key,name,ranks)) for name in order[:2]]


def simulate(job, difficulties=("normal",), daily=None, exact_daily=False, behavior=None, deadline=None):
    index, duo, profile, seed, days, minutes = job
    rng = random.Random(seed)
    account = Account(profile, duo, rng)
    if behavior:
        account.patience = max(1, round(account.patience*behavior["patience"]))
        account.defense *= behavior["defense"]
        if behavior["manual"] is not None:
            account.manual = rng.random() < behavior["manual"]
    battle_rng = random.Random(seed ^ 0xDECAF)
    per_difficulty = len(r.WAVES)*len(r.CHAPTERS)
    max_phase = per_difficulty*len(difficulties)
    time_played = 0.
    failures = farm = streak = 0
    stage = 1
    heroes = None
    metrics = Counter()
    reached = {}
    daily_progress = []
    bond = r.BONDS["|".join(sorted(duo))]
    for day in range(days):
        account.day = day
        account.daily.clear()
        if day and (day+3)%7==0:
            account.weekly.clear()
        typical = (daily or PROFILES)[profile]
        duration = (typical*60 if exact_daily else max(60,rng.gauss(typical,typical*.2)*60)) if minutes is None else minutes*60
        now = day*86400.
        end = now + duration
        while now < end and account.best < max_phase:
            if deadline is not None and time.time() >= deadline:
                raise TimeoutError("Tempo do experimento encerrado")
            if heroes is None:
                stage = account.best+1
                if streak >= account.patience and account.best:
                    stage = account.best if account.best%10 != 0 else max(1, account.best-1)
                    farm += 1
                    streak = 0
                    account.defense = min(2.,account.defense+.12)
                    account.build = "defense" if rng.random()<.5 else "hybrid"
                account.prepare()
                heroes = [Unit(key, dict(hp=r.HEROES[key]["hp"])) for key in duo]
                for hero in heroes:
                    account.configure(hero)
                number = 1
                random_chests = 0
                target_cursors = [0,0]
            tier, local_stage = divmod(stage-1,per_difficulty)
            chapter, phase = divmod(local_stage,len(r.WAVES))
            chapter, phase = chapter+1, phase+1
            difficulty = difficulties[tier]
            delay = (1.8 if number==1 else 1.1) + 1.45
            if now + delay >= end:
                time_played += end-now
                break
            for hero in heroes:
                hero.ready = {key:deadline + delay for key,deadline in hero.ready.items()}
                hero.effects = {key:(expiry+delay,potency,stacks,tick+delay)
                                for key,(expiry,potency,stacks,tick) in hero.effects.items()}
                hero.guard = (hero.guard[0]+delay,hero.guard[1])
            now += delay
            time_played += delay
            p = r.tune("bond."+bond["kind"],bond["max"])*(sum(account.bond >= x for x in r.BOND_THRESHOLDS)-1)/4
            outcome, finish, killed, observed = wave(heroes,r.enemies(chapter,phase,number,difficulty),battle_rng,
                                                     now,(bond["kind"],p),account.manual,end-now,target_cursors)
            metrics.update(observed)
            time_played += finish-now
            now = finish
            old_level = account.level
            account.reward(killed,number)
            if outcome == "budget":
                heroes = None
                break
            if outcome == "loss":
                failures += 1
                metrics[f"loss_{chapter}-{phase}"] += 1
                if phase == len(r.WAVES):
                    metrics["boss_losses"] += 1
                streak += 1
                heroes = None
            else:
                exit_time = min(end-now,.72)
                now += exit_time
                time_played += exit_time
                account.record("waves")
                if random_chests < 2 and rng.random()<.02:
                    random_chests += 1
                    account.chest(stage,now,False)
                if number == r.WAVES[phase-1]:
                    account.record("phases")
                    account.bond = min(r.BOND_THRESHOLDS[-1],account.bond+(r.tune("bond.boss_xp",90) if phase==len(r.WAVES) else number*r.tune("bond.wave_xp",4)))
                    if not account.chest(local_stage+1,now,True):
                        waiting = min(end-now,10.)
                        now += waiting
                        time_played += waiting
                    if stage > account.best:
                        account.best = stage
                        reached[str(stage)] = round(time_played/60,3)
                        streak = 0
                    heroes = None
                else:
                    number += 1
            if heroes and account.level != old_level:
                for hero in heroes:
                    account.configure(hero)
            account.missions()
        daily_progress.append(account.best)
        if account.best == max_phase:
            daily_progress.extend([max_phase]*(days-len(daily_progress)))
            break
    return dict(id=index,profile=profile,duo="+".join(duo),seed=seed,best=account.best,
                reached=reached,level=account.level,losses=failures,farms=farm,daily=daily_progress,
                played_minutes=round(time_played/60,3), coins=account.coins,
                result="completed" if account.best==max_phase else "observation_limit",
                metrics=dict(metrics+account.counts), talents=account.ranks,
                equipment={key:{slot:item.get("rank",-1) for slot,item in slots.items()}
                           for key,slots in account.equipped.items()})


def run(players, seed, days, workers, output, minutes=None):
    if players < 60 or players%60 or days<1 or workers<1:
        raise ValueError("Use a positive multiple of 60 players, days and workers >= 1")
    cells = list(product(PROFILES,combinations(r.HEROES,2)))
    jobs = [(i,duo,profile,seed+i*7919,days,minutes)
            for i,(profile,duo) in enumerate(cells*(players//60))]
    output.mkdir(parents=True,exist_ok=True)
    started = time.perf_counter()
    with (output/"players.jsonl").open("w",encoding="utf-8") as out:
        with ProcessPoolExecutor(max_workers=workers) as executor:
            rows = []
            for row in executor.map(simulate,jobs,chunksize=4):
                rows.append(row)
                out.write(json.dumps(row)+"\n")
    seconds = time.perf_counter()-started
    groups = {}
    for name, group in [("all",rows)]+[(key,[row for row in rows if row["profile"]==key]) for key in PROFILES]+[
                       ("+".join(pair),[row for row in rows if row["duo"]=="+".join(pair)]) for pair in combinations(r.HEROES,2)]:
        totals = Counter()
        for row in group:
            totals.update(row["metrics"])
        groups[name] = dict(n=len(group),cleared_1_10=sum(row["best"]>=10 for row in group),
                            cleared_2_5=sum(row["best"]>=15 for row in group),
                            cleared_3_5=sum(row["best"]>=25 for row in group),
                            completed=sum(row["best"]==40 for row in group),
                            median_stage=statistics.median(row["best"] for row in group),
                            histogram=dict(sorted(Counter(row["best"] for row in group).items())),
                            mean_level=statistics.mean(row["level"] for row in group),totals=totals)
    payload = dict(players=players,seed=seed,workers=workers,days=days,minutes=minutes,
                   elapsed_seconds=seconds,players_per_second=players/seconds,groups=groups)
    (output/"summary.json").write_text(json.dumps(payload,indent=2),encoding="utf-8")
    print(json.dumps({k:v for k,v in payload.items() if k!="groups"} | {
        "cleared_1_10":groups["all"]["cleared_1_10"],"completed":groups["all"]["completed"],
        "median_stage":groups["all"]["median_stage"]}))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--players",type=int,required=True)
    parser.add_argument("--seed",type=int,default=3203334143)
    parser.add_argument("--days",type=int,default=14)
    parser.add_argument("--minutes",type=float)
    parser.add_argument("--workers",type=int,default=12)
    parser.add_argument("--output",type=Path,required=True)
    args = parser.parse_args()
    run(args.players,args.seed,args.days,args.workers,args.output,args.minutes)


class Unit:
    def __init__(self, key, stats, ranks=None):
        self.key, self.stats, self.ranks = key, stats, ranks or {}
        self.hp = self.max_hp = r.iround(stats["hp"])
        self.ready = {}
        self.effects = {}
        self.guard = (0., 0.)
        self.strikes = self.attacks = self.support = 0
        self.skills = []
        self.next = self.x = self.regen = 0.
        self.marks = {}
        self.charge = False
        self.manual_at = float("inf")
        self.recovery_until = 0.
        self.conditional = r.tuned_tree("talent.conditional_tuning."+key,r.CONDITIONAL.get(key,{}))

    def refresh(self, stats):
        maximum = r.iround(stats["hp"])
        if self.hp:
            self.hp = max(0, min(maximum, self.hp + maximum - self.max_hp))
        self.max_hp, self.stats = maximum, stats

    def potency(self, kind):
        return self.effects.get(kind, (0., 0., 0, 0.))[1]

    def effective(self, now, ally):
        if not (self.effects or self.ranks or self.guard[0] > now):
            return self.stats
        a = self.stats.copy()
        tuning = self.conditional
        percent = a.get("_talent_percent", {})
        reduction = self.guard[1] if self.guard[0] > now else 0.
        if ally and "steel" in self.ranks:
            reduction += tuning["steel"]
        if self.hp <= .3*self.max_hp and "last" in self.ranks:
            reduction += tuning["last"]
        a["reduction"] = a.get("reduction", 0.) + reduction
        speed_percent = percent.get("speed", 0.)
        speed_bonus = tuning["rhythm"] if ally and "rhythm" in self.ranks else 0.
        a["speed"] *= (1 - r.clamp(self.potency("slow"), 0, .8)) * (1 + speed_bonus/(1+speed_percent))
        a["accuracy"] -= self.potency("blind")
        curse = 1 - r.clamp(self.potency("curse"), 0, .8)
        bonus = (tuning["accord"] if ally and "accord" in self.ranks else 0) + (tuning["frenzy"] if self.hp <= .4*self.max_hp and "frenzy" in self.ranks else 0)
        for key in ("physical", "magic"):
            a[key] *= curse*(1+bonus/(1+percent.get(key,0)))
        for key in ("armor", "magic_defense"):
            a[key] *= curse
        return a

    def harm(self, amount):
        amount = min(self.hp, amount)
        self.hp -= amount
        return amount

    def heal(self, amount, efficiency=1.):
        if not self.hp:
            return 0
        gained = min(self.max_hp - self.hp, max(0, r.iround(amount*efficiency*self.stats["healing_received"])))
        self.hp += gained
        return gained


def wave(heroes, lineup, rng, clock=0., bond=("", 0.), manual=False, budget=float("inf"), target_cursors=None):
    foes = [Unit(key, r.attributes(key, hp, attack, defense, speed)) for key, hp, attack, defense, speed, _ in lineup]
    units = heroes + foes
    killed = []
    metrics = Counter()
    starts = [340, 155]
    end = clock + budget
    now = clock
    cursor = target_cursors if target_cursors is not None else [0,0]
    kind, power = bond
    for unit in units:
        unit.marks.clear()
        unit.charge = False
    for target, data in zip(foes, lineup):
        target.x = data[-1]

    def active_bond():
        return power if all(hero.hp for hero in heroes) else 0.

    def heal(caster, target, amount, efficiency):
        amount = target.heal(amount, efficiency)
        metrics["healing"] += amount
        if amount and caster.key == "luma" and active_bond():
            if kind == "heal_damage":
                target.marks["heal"] = now + 5
            elif kind == "heal_retaliation" and target.key == "brutus":
                target.charge = True

    def harm(target, amount):
        amount = target.harm(amount)
        side = target in foes
        metrics["damage_dealt" if side else "damage_received"] += amount
        if amount and side and not target.hp:
            killed.append(target.key)
        return amount

    def attack(actor, target, scale, allies, opponents):
        a = actor.effective(now, len(allies) > 1)
        b = target.effective(now, len(opponents) > 1)
        p = active_bond()
        ratio = target.hp/target.max_hp
        if actor in heroes:
            actor.strikes += 1
            if actor.key == "tigran":
                scale *= 1 + r.tune("passive.maeron",.04)*((actor.strikes-1) % 5)
            elif actor.key == "fyra" and actor.strikes % 4 == 0:
                scale *= r.tune("passive.nyrelle",1.25)
            elif actor.key == "niko" and ratio <= .35:
                scale *= r.tune("passive.dastan",1.20)
            if ratio <= .35 and "hunt" in actor.ranks:
                scale *= 1+r.tune(f"talent.conditional_tuning.{actor.key}.hunt",r.CONDITIONAL[actor.key]["hunt"])
        defense = 1-p if kind == "armor_break" and actor in heroes and target.marks.get("armor", 0) > now else 1.
        damage, critical, blocked = r.hit(a, b, (rng.random(), rng.random(), rng.random()), scale, defense)
        if damage and p:
            if actor in foes and target.key == "brutus" and blocked:
                if kind == "block_charge":
                    target.charge = True
                elif kind in ("armor_break", "block_critical"):
                    actor.marks["armor" if kind == "armor_break" else "critical"] = now + 5
            elif actor in heroes:
                charged = kind == "block_charge" and actor.key == "tigran" and any(u.charge for u in heroes)
                bonus = (charged or kind == "direct_damage" or (kind == "execution" and ratio < .30)
                         or (kind == "heal_damage" and actor.marks.get("heal", 0) > now)
                         or (kind == "block_critical" and critical and target.marks.get("critical", 0) > now)
                         or (kind == "afflicted_damage" and target.effects)
                         or (kind == "critical_mark" and target.marks.get("vulnerable", 0) > now))
                if bonus:
                    damage = r.iround(damage*(1+p))
                if charged:
                    for u in heroes:
                        u.charge = False
                if kind == "critical_mark" and actor.key == "niko" and critical:
                    target.marks["vulnerable"] = now + 4
        applied = harm(target, damage)
        if applied and a.get("lifesteal", 0):
            heal(actor, actor, applied*r.clamp(a["lifesteal"]), a["healing_done"])
        if applied and blocked and target.key == "brutus" and target.hp:
            retaliation = max(1, r.iround(max(0, b["armor"]*.45 + b["physical"]*.2 - a["armor"]*.25)*(1-r.clamp(a.get("reduction", 0), 0, .9))))
            if kind == "heal_retaliation" and target.charge and p:
                retaliation = r.iround(retaliation*(1+p))
                target.charge = False
            harm(actor, retaliation)
        return applied

    for index, unit in enumerate(units):
        unit.next = now + 1/max(.1, unit.stats["speed"])
        unit.recovery_until = now
        if unit.key in MELEE:
            unit.x = starts[index]
            unit.next = float("inf")
        unit.manual_at = max(now+.15,unit.ready.get(unit.skills[0][0],0.)) if manual and unit.skills and unit.key not in MELEE else float("inf")
    while all(any(unit.hp for unit in side) for side in (heroes, foes)):
        living = [unit for unit in units if unit.hp]
        foremost = min((unit for unit in foes if unit.hp),key=lambda unit:unit.x)
        movement_events = []
        arrival = float("inf")
        for index, unit in enumerate(heroes):
            if not unit.hp or unit.key not in MELEE:
                continue
            reach,speed = MELEE[unit.key]
            if len(heroes)>1 and (partner := heroes[1-index]).key in MELEE and reach>MELEE[partner.key][0]:
                reach = max(reach,MELEE[partner.key][0]+82)
            goal = foremost.x-reach
            if abs(goal-unit.x)<=.5000001:
                if unit.next==float("inf"):
                    unit.next = now+1/max(.1,unit.effective(now,len(heroes)>1 and all(h.hp for h in heroes))["speed"])
                    if manual and unit.skills:
                        unit.manual_at = max(now+.15,unit.ready.get(unit.skills[0][0],0.))
                continue
            unit.next = unit.manual_at = float("inf")
            if any(kind in unit.effects for kind in ("root","stun","freeze")):
                continue
            start = max(now,unit.recovery_until)
            speed *= 1-r.clamp(unit.potency("slow"),0,.8)
            movement_events.append((unit,goal,speed,start))
            arrival = min(arrival,start+(abs(goal-unit.x)-.5)/speed)
        actor = min(living,key=lambda u:u.next)
        manual_actor = min(living,key=lambda u:u.manual_at)
        manual_turn = manual_actor.manual_at < actor.next
        if manual_turn:
            actor = manual_actor
        action = min(actor.next,actor.manual_at)
        event = min((min(expiry, tick) for u in living for expiry, _, _, tick in u.effects.values()), default=float("inf"))
        next_time = min(action,event,arrival,end)
        for unit,goal,speed,start in movement_events:
            step = max(0,next_time-start)*speed
            distance = goal-unit.x
            unit.x += max(-step,min(step,distance))
        regen_owed = {}
        for unit in living:
            if unit.hp < unit.max_hp and (rate := unit.stats.get("regen", 0)):
                unit.regen += (next_time-now)*rate*unit.stats["healing_received"]
                whole = int(unit.regen+1e-9)
                unit.regen -= whole
                # At a tie, leave the final point to after status ticks
                # on this unit. Earlier points already happened in the interval.
                if whole and abs(unit.regen)<1e-8 and event==next_time:
                    regen_owed[unit] = 1
                    whole -= 1
                gained = min(whole, unit.max_hp-unit.hp)
                unit.hp += gained
                metrics["healing"] += gained
            else:
                unit.regen = 0.
        now = next_time
        if now >= end:
            metrics["combat_seconds"] += now-clock
            return "budget", now, killed, metrics
        if event==next_time:
            for unit in living:
                for effect, (expiry, potency, stacks, tick) in list(unit.effects.items()):
                    if tick <= now and unit.hp:
                        defense = unit.effective(now, False)
                        amount = (potency*stacks*(1-r.clamp(defense.get("resist_fire", 0), -.75, .9))
                                  if effect == "burn" else potency*stacks-defense["armor"])
                        harm(unit, max(1, r.iround(amount)))
                        tick += 1
                    if expiry <= now:
                        del unit.effects[effect]
                    else:
                        unit.effects[effect] = (expiry, potency, stacks, tick)
                if unit in regen_owed and unit.hp and unit.hp<unit.max_hp:
                    unit.hp += 1
                    metrics["healing"] += 1
            continue
        if arrival==next_time:
            continue
        human = actor in heroes
        allies = [u for u in (heroes if human else foes) if u.hp]
        opponents = [u for u in (foes if human else heroes) if u.hp]
        stats = actor.effective(now, len(allies) > 1)
        period = 1/max(.1, stats["speed"])
        if manual_turn:
            # Retry decisions only after another combat event could alter
            # targeting, health or control, plus a short reaction interval.
            actors_at = min(u.next for u in living)
            actor.manual_at = max(now+.15,min(actors_at,event)+.15)
        else:
            actor.next = now + period
        if "stun" in actor.effects or "freeze" in actor.effects:
            continue
        if actor.key in MELEE:
            target = foremost
        else:
            target = opponents[cursor[human] % len(opponents)]
            cursor[human] += 1
        cast = None
        hurt = []
        slots = actor.skills[:1] if manual_turn else actor.skills[int(manual):]
        for key, definition in slots if "silence" not in actor.effects else ():
            if actor.ready.get(key, 0.) > now:
                continue
            if "heal_factor" in definition:
                hurt = sorted((u for u in allies if u.hp < u.max_hp), key=lambda u: u.hp/u.max_hp)
                if not hurt or (manual and hurt[0].hp > .72*hurt[0].max_hp):
                    continue
            if manual and definition.get("area") and len(opponents) == 1 and len(foes) > 1 and opponents[0].hp < .25*opponents[0].max_hp:
                continue
            cast = definition
            actor.ready[key] = now + definition["cooldown"]*(1-r.clamp(stats.get("cooldown", 0), 0, .8))
            if manual_turn:
                actor.manual_at = actor.ready[key]+.15
            metrics["skill_" + key] += 1
            break
        if manual_turn and not cast:
            continue
        if actor.key in MELEE and cast:
            base_period = min(16/12,1/max(.1,actor.stats["speed"]))
            actor.recovery_until = now+base_period*(11 if actor.key=="niko" else 9)/16
        if cast and "guard_factor" in cast:
            for u in allies if cast.get("guard_party") else [actor]:
                if u.guard[0] <= now or cast["guard_factor"] >= u.guard[1]:
                    u.guard = (now + cast["guard_duration"], min(.6, cast["guard_factor"]))
        if cast and "heal_factor" in cast:
            for u in allies if cast.get("heal_all") else hurt[:1]:
                heal(actor, u, stats["magic"]*cast["heal_factor"], stats["healing_done"])
            continue
        if not cast:
            actor.attacks += 1
        interval = {"emerald_guardian":r.tune("boss.emerald_area",4),"glacial_guardian":r.tune("boss.glacial_area",3)}.get(actor.key,0)
        area = (cast and cast.get("area")) or (interval and actor.attacks % interval == 0)
        landed = False
        for u in opponents if area else [target]:
            if not actor.hp:
                break
            applied = attack(actor, u, cast["multiplier"] if cast else 1., allies, opponents)
            landed |= applied > 0
            if applied and cast and u.hp and (effect := cast.get("effect")):
                if rng.random() < r.clamp(cast["chance"] + stats.get("effect_chance", 0)) and rng.random() >= r.clamp(u.stats.get("resist_" + effect, 0)):
                    expiry, potency, stacks, tick = u.effects.get(effect, (0., 0., 0, now+1 if effect in ("bleed", "burn") else float("inf")))
                    u.effects[effect] = (max(expiry, now+min(10, cast["duration"]*stats.get("effect_duration", 1))),
                                         max(potency, cast["potency"]*stats.get("effect_power", 1)*(1+active_bond() if kind == "effect_power" else 1)),
                                         min(3, stacks+1), tick)
                    metrics["status_" + effect] += 1
        if landed and actor.key == "luma" and any(u.hp for u in foes):
            actor.support += 1
            hurt = [u for u in allies if 0 < u.hp < u.max_hp]
            if actor.support % 3 == 0 and hurt:
                heal(actor, min(hurt, key=lambda u: u.hp/u.max_hp), stats["magic"]*r.tune("passive.serenna",.55), stats["healing_done"])
        if landed and not cast and actor.key in MELEE:
            base_period = min(16/12,1/max(.1,actor.stats["speed"]))
            actor.recovery_until = now+base_period*(11 if actor.key=="niko" else 9)/16
    metrics["combat_seconds"] += now-clock
    return ("win" if not any(u.hp for u in foes) else "loss"), now, killed, metrics
