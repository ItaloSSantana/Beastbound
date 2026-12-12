"""Source-backed rules for the standalone simulation. No engine dependencies."""
import ast
import math
import re
from functools import lru_cache
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TUNING = {}
POOL_STYLES = {"generic":0,"brutus":1,"physical":2,"fyra":3,"luma":4}
POOL_LABELS = ("",'"brutus"','"tigran", "niko"','"fyra"','"luma"')


def tune(key, default):
    return TUNING.get(key, default)


def tuned_tree(prefix, value):
    if isinstance(value,dict):
        return {key:tuned_tree(f"{prefix}.{key}",item) for key,item in value.items()}
    if type(value) in (int,float):
        return tune(prefix,value)
    return value


def literal(path, name, constants=None):
    source = (ROOT / "scripts" / path).read_text(encoding="utf-8")
    value = re.search(rf"^const {name} := (.+?(?=^(?:const |static |func |var |#)|\Z))", source, re.M | re.S)[1]
    value = value.strip()
    if value[0] in "[{":
        value = value[:value.rfind("}" if value[0] == "{" else "]") + 1]
    else:
        value = value.splitlines()[0].split("#")[0].strip()
    def token(match):
        word = match[0]
        if word.startswith('"'):
            return word
        return repr((constants or {}).get(word, {"true": True, "false": False}.get(word, word)))
    value = re.sub(r'"(?:\\.|[^"\\])*"|\b[A-Za-z_]\w*\b', token, value.replace('&"', '"'))
    tree = ast.parse(value.strip(), mode="eval")
    def read(node):
        if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Add):
            return read(node.left) + read(node.right)
        if isinstance(node, ast.Dict):
            return {read(k): read(v) for k, v in zip(node.keys, node.values)}
        if isinstance(node, ast.List):
            return [read(x) for x in node.elts]
        return ast.literal_eval(node)
    return read(tree.body)


HEROES = literal("combat/character_catalog.gd", "HERO_DEFINITIONS",
                 {"STARTING_LEVEL": 1, "STARTING_EXPERIENCE": 0})
ENEMIES = literal("combat/enemy_catalog.gd", "BASE_STATS")
WAVES = literal("combat/combat_balance.gd", "PHASE_WAVE_COUNTS")
CHAPTERS = literal("map/map_data.gd", "CHAPTER_DEFINITIONS")
DIFFICULTIES = literal("combat/combat_balance.gd", "DIFFICULTY")
REWARDS = literal("rewards/enemy_reward_catalog.gd", "REWARDS", {"REMOVED_BOSS_PHASE_XP": 264})
ACTIVES = literal("combat/skill_catalog.gd", "DEFINITIONS")
SKILL_VARIANTS = literal("combat/skill_catalog.gd", "HERO_VARIANTS")
TALENTS = literal("heroes/talent_catalog.gd", "DEFINITIONS")
CONDITIONAL = literal("heroes/talent_catalog.gd", "CONDITIONAL_TUNING")
VARIANTS = [literal("heroes/talent_catalog.gd", key)
            for key in ("HERO_VARIANTS", "EXTRA_VARIANTS", "SUSTAIN_VARIANTS")]
ITEMS = literal("rewards/item_catalog.gd", "ITEM_DEFINITIONS")
TEMPLATES = literal("rewards/item_catalog.gd", "TEMPLATES")
ELEMENTS = literal("combat/combat_attributes.gd", "ELEMENTS")
EFFECTS = literal("combat/combat_attributes.gd", "EFFECTS")
BONDS = literal("heroes/bond_catalog.gd", "DEFINITIONS")
BOND_THRESHOLDS = literal("heroes/bond_catalog.gd", "THRESHOLDS")
STARTER = ("brutal", "quake", "rush")


def iround(value):
    return math.floor(value + .5) if value >= 0 else math.ceil(value - .5)


def clamp(value, low=0., high=1.):
    return max(low, min(high, value))


@lru_cache(None)
def enemies(chapter, phase, wave, difficulty="normal"):
    if phase == 10:
        ids = [tuple(ENEMIES)[chapter - 1]]
    elif chapter == phase == 1 and wave <= 5:
        ids = ["slime" if wave <= 3 else "mushroom"]
    elif chapter == 1 and phase <= 2 and wave <= 3:
        ids = ["slime"]
    else:
        ids = ["mushroom", "slime"] if (wave + phase) % 3 == 0 else ["slime", "mushroom"]
    if phase != 10 and (phase >= 4 or chapter >= 2) and wave % 3 == 0:
        ids.append("slime" if wave % 2 == 0 else "mushroom")
    t = (phase - 1) / 9
    if chapter == 1:
        h, a, d = .40 + .16*t, .38 + .12*t, .65 + .15*t
        if phase >= 8:
            h *= (1.08, 1.22, 1.28)[phase - 8]
            a *= (1.06, 1.18, 1.22)[phase - 8]
            d *= (1.02, 1.05, 1.08)[phase - 8]
    elif chapter == 2:
        h, a, d = .88 + .12*t, .75 + .25*t, 1.06 - .06*t
    else:
        h = a = d = 1.
    factor = (1 + tune("curve.chapter",.25)*(chapter-1)) * (1 + tune("curve.phase",.06)*(phase-1))
    factor *= (1 + .08*max(0,chapter-2))*tune("difficulty."+difficulty,DIFFICULTIES[difficulty])
    offset = wave - 1
    result = []
    for index, key in enumerate(ids):
        base = ENEMIES[key]
        value = lambda stat: tune(f"enemy.{key}.{stat}",base[stat])
        defense = iround(value("defense") * factor * d)
        result.append((key, iround(value("hp") * factor * h * (1 + min(.24,tune("curve.wave_hp",.012)*offset))),
                       iround(value("attack") * factor * a * (1 + min(.16,tune("curve.wave_attack",.008)*offset))),
                       iround(defense * 1.5) if key == "crystal_guardian" else defense,
                       value("attack_speed") * (1 + .003*offset) * (1.5 if key == "phoenix" else 1),
                       995 if key in ids[:index] else {"slime": 690, "mushroom": 845}.get(key, 925)))
    return tuple(result)


def required_xp(level):
    return tune("xp.base",80) + (level - 1)*tune("xp.step",20) + max(0, level - 12)**2*8


def advance_xp(level, xp, gain):
    xp += gain
    while xp >= required_xp(level):
        xp -= required_xp(level)
        level += 1
    return level, xp


def talent_definition(hero, name):
    result = tuned_tree("talent.definitions."+name,TALENTS[name])
    if name not in ("bastion", "roots"):
        for index, group in enumerate(VARIANTS):
            variant = ("hero_variants","extra_variants","sustain_variants")[index]
            extra = tuned_tree(f"talent.{variant}.{hero}.{name}",group.get(hero, {}).get(name, {}))
            if extra and (index != 1 or "flat" in extra or "percent" in extra):
                result.pop("flat", None)
                result.pop("percent", None)
            result.update(extra)
    return result


def eligible(ranks, name, level):
    rule = TALENTS[name]
    requirement = rule["requires"]
    return (sum(ranks.values()) < level - 1 and ranks.get(name, 0) < tune(f"talent.definitions.{name}.max",rule["max"])
            and (not requirement or requirement in STARTER or ranks.get(requirement, 0)))


def skill(hero, key, ranks):
    variant = tuned_tree(f"skill.variant.{hero}.{key}",SKILL_VARIANTS.get(hero, {}).get(key, {}))
    s = tuned_tree("skill.base."+key,ACTIVES[key]) | variant
    for stat in ("multiplier","cooldown"):
        if stat not in variant:
            s[stat] = tune(f"skill.{key}.{stat}",s[stat])
    factor = 1 + tune("talent.active.rank_factor",.08)*max(0, ranks.get(key, 0) - (key not in STARTER))
    power = "heal_factor" if "heal_factor" in s else "multiplier"
    s[power] *= factor
    if power == "heal_factor":
        s.pop("effect", None)
    if key == "brutal":
        s[power] *= (tune("talent.active.brutal-force",1.15) if "brutal-force" in ranks else 1)*(tune("talent.active.double",1.25) if "double" in ranks else 1)
    if key == "quake":
        s[power] *= tune("talent.active.area",1.15) if "area" in ranks else 1
        if "stun" in ranks:
            s.update(effect="stun", duration=tune("talent.active.stun_duration",1.), potency=1,
                     chance=min(1,s["chance"]+tune("talent.active.stun_chance",.35)))
    if key == "rush":
        s["cooldown"] *= tune("talent.active.quick",.8) if "quick" in ranks else 1
        s[power] *= tune("talent.active.break",1.15) if "break" in ranks else 1
    if key == "bastion":
        s["guard_factor"] = s["guard_factor"]*factor + (tune("talent.active.bastion-strength",.05) if "bastion-strength" in ranks else 0)
        s["guard_duration"] += tune("talent.active.bastion-duration",2.) if "bastion-duration" in ranks else 0
    if key == "roots":
        s[power] *= tune("talent.active.roots-power",1.2) if "roots-power" in ranks else 1
        s["cooldown"] *= tune("talent.active.roots-quick",.8) if "roots-quick" in ranks else 1
    if key == "blood":
        s[power] *= tune("talent.active.bleed",1.2) if "bleed" in ranks else 1
        if "long-bleed" in ranks:
            if power == "heal_factor":
                s["cooldown"] *= tune("talent.active.long_bleed_cooldown",.85)
            else:
                s["duration"] += tune("talent.active.long_bleed_duration",2.)
    return s


def attributes(key, hp, attack, defense, speed, gear=(), ranks=None):
    magic = key in ("fyra", "luma")
    a = dict(hp=hp, physical=0 if magic else attack, magic=attack if magic else 0,
             armor=defense, magic_defense=defense, speed=speed, accuracy=1.,
             crit={"tigran": .05, "niko": .10}.get(key, 0.), crit_damage=1.5,
             block=.15 if key == "brutus" else 0., block_efficiency=.3,
             healing_done=1., healing_received=1., element_multiplier=1.)
    if key in ("phoenix", "glacial_guardian"):
        a["resist_" + ("fire" if key == "phoenix" else "ice")] = .25
    for effect in (*ELEMENTS,*EFFECTS):
        stat = "resist_" + effect
        value = tune(f"resist.{key}.{effect}",a.get(stat,0.))
        if value:
            a[stat] = value
    percent = {}
    for item in gear:
        for stat, value in item["modifiers"].items():
            a[stat] = a.get(stat, 0) + value*(1 + tune("gear.enhance_step",.05)*item.get("enhancement", 0))
    for name, rank in (ranks or {}).items():
        rule = talent_definition(key, name)
        for stat, value in rule.get("flat", {}).items():
            a[stat] = a.get(stat, 0) + rank*value
        for stat, value in rule.get("percent", {}).items():
            percent[stat] = percent.get(stat, 0) + rank*value
    for stat, value in percent.items():
        a[stat] = a.get(stat, 0)*(1 + value)
    if percent:
        a["_talent_percent"] = percent
    return a


def hit(a, b, rolls, multiplier=1., defense_scale=1.):
    accuracy = clamp(a["accuracy"], .05, 1)
    if rolls[0] >= clamp(accuracy - b.get("dodge", 0), .05, 1):
        return 0, False, False
    crit = rolls[1] < clamp(a["crit"])
    blocked = rolls[2] < clamp(b["block"])
    multiplier *= max(1, a["crit_damage"]) if crit else 1.
    mitigation = (1 - clamp(b["block_efficiency"], 0, .9) if blocked else 1)
    mitigation *= 1 - clamp(b.get("reduction", 0), 0, .9)
    total = 0.
    for damage, defense, pen in (("physical", "armor", "physical_pen"), ("magic", "magic_defense", "magic_pen")):
        raw = a[damage]*multiplier
        if raw > 0:
            total += max(1, raw - max(0, b[defense])*defense_scale*(1-clamp(a.get(pen, 0))))
    for key in ELEMENTS:
        if (amount := a.get("damage_" + key, 0)) > 0:
            resist = clamp(b.get("resist_" + key, 0) - a.get("element_pen", 0), -.75, .9)
            total += amount * multiplier * max(0, a["element_multiplier"]) * (1-resist)
    return (max(1, iround(total*mitigation)) if total else 0), crit, blocked
