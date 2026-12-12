"""Numeric source locations and candidate validation."""
from dataclasses import dataclass
from pathlib import Path
import math
import re

from .. import independent_fidelity_rules as rules

ROOT = rules.ROOT
NUMBER = r"(?P<value>\d+(?:\.\d+)?)"


@dataclass(frozen=True)
class Parameter:
    key: str
    group: str
    file: str
    pattern: str
    kind: str
    minimum: float
    maximum: float
    original: float
    description: str
    dependencies: tuple = ()
    offset: int = 0

    def locate(self, source):
        matches = list(re.finditer(self.pattern, source, re.M))
        if len(matches) != 1:
            raise ValueError(f"{self.key}: expected one source location in {self.file}")
        return matches[0].span("value")

    def convert(self, value):
        if isinstance(value,bool) or not isinstance(value,(int,float)) or not math.isfinite(value):
            raise ValueError(f"{self.key}: expected a finite number")
        if not self.minimum <= value <= self.maximum or (self.kind == "int" and int(value) != value):
            raise ValueError(f"{self.key}: outside [{self.minimum}, {self.maximum}] or invalid type")
        return int(value) if self.kind == "int" else float(value)


def build_registry():
    entries = {}
    sources = {}

    def add(key, group, file, prefix, low, high, description, integer=False, dependencies=(), offset=0):
        file = "scripts/" + file
        if file not in sources:
            sources[file] = (ROOT/file).read_text(encoding="utf-8")
        pattern = prefix + NUMBER
        matches = list(re.finditer(pattern,sources[file],re.M))
        if len(matches)!=1:
            raise ValueError(f"{key}: expected one source match, found {len(matches)}")
        parse = int if integer else float
        original = parse(matches[0]["value"]) + offset
        entries[key] = Parameter(key,group,file,pattern,"int" if integer else "float",
                                 low,high,original,description,dependencies,offset)

    def const(key, group, file, name, low, high, description, integer=False):
        add(key,group,file,rf"^const {name} := ",low,high,description,integer)

    for system, definitions, path in (("hero",rules.HEROES,"character_catalog"),
                                       ("enemy",rules.ENEMIES,"enemy_catalog")):
        for species, stats in definitions.items():
            for stat in ("hp","attack","defense","attack_speed"):
                integer = stat != "attack_speed"
                low, high = (math.floor(stats[stat]*.65),math.ceil(stats[stat]*1.6)) if integer else (.3,2.5)
                group = "heroes" if system=="hero" else "bosses" if species not in ("slime","mushroom") else "enemies"
                prefix = rf'&"{species}":\s*\{{[^}}]*?"{stat}":\s*'
                add(f"{system}.{species}.{stat}",group,"combat/"+path+".gd",prefix,low,high,f"{species}: {stat}",integer)

    balance = "combat/combat_balance.gd"
    for name, prefix, low, high in (
        ("chapter",r"\(1\.0 \+ (?=\d+\.\d+ \* maxi\(0, chapter)",.05,.55),
        ("phase",r"\(1\.0 \+ (?=\d+\.\d+ \* maxi\(0, phase)",.01,.16),
        ("wave_hp",r"minf\((?=\d+\.\d+ \* offset, 0\.24)",.002,.03),
        ("wave_attack",r"minf\((?=\d+\.\d+ \* offset, 0\.16)",.002,.025),
    ):
        add("curve."+name,"curves",balance,prefix,low,high,"Escalonamento: "+name)
    for name,low,high in (("hard",1.05,2.5),("extreme",1.1,3.5)):
        add("difficulty."+name,"curves",balance,rf'&"{name}": ',low,high,
            "Multiplicador da dificuldade",dependencies=("difficulty.hard","difficulty.extreme"))

    for key, group, file, name, lo, hi, kind in (
        ("xp.base","xp","rewards/experience_progression.gd","BASE_XP_TO_NEXT_LEVEL",30,180,True),
        ("xp.step","xp","rewards/experience_progression.gd","XP_STEP_PER_LEVEL",5,60,True),
        ("gear.enhance_step","equipment","rewards/item_catalog.gd","ENHANCEMENT_STEP",.015,.10,False),
        ("economy.start_coins","economy","rewards/reward_manager.gd","STARTING_CURRENCY",0,1000,True),
        ("economy.chest_cost","economy","rewards/reward_manager.gd","FINAL_CHEST_COST",1,30,True),
        ("economy.energy_regen","economy","rewards/reward_manager.gd","ENERGY_REGEN_SECONDS",60,900,True),
        ("bond.wave_xp","affinity","heroes/bond_catalog.gd","XP_PER_PHASE_WAVE",1,12,True),
        ("bond.boss_xp","affinity","heroes/bond_catalog.gd","BOSS_PHASE_XP",20,250,True),
    ):
        const(key,group,file,name,lo,hi,name,kind)

    for key,stat in (("growth_hp","max_hp"),("growth_attack","attack"),("growth_defense","defense")):
        add("hero."+key,"heroes","heroes/hero_profile.gd",
            rf"^\s*{stat} = roundi\(base_\w+ \* \(1\.0 \+ ",.008,.065,"Crescimento por nível")
    for key,prefix,lo,hi,integer in (
        ("gear.defensive_scale",r"var defensive_scale := ",.7,2,False),
        ("gear.enhance_cost",r"var cost := (?=\d+ \* \(rarity \+ 1\) \* next)",20,120,True),
        ("gear.reforge_cost",r"var cost := (?=\d+ \* \(rank \+ 1\))",40,250,True),
    ):
        add(key,"equipment","rewards/item_catalog.gd" if not integer else "rewards/reward_manager.gd",
            prefix,lo,hi,key,integer)
    for species,definition in rules.REWARDS.items():
        original = definition["experience"]
        offset = 264 if species not in ("slime","mushroom") else 0
        add("xp.reward."+species,"xp","rewards/enemy_reward_catalog.gd",
            rf'&"{species}":\s*\{{[^}}]*?"experience":\s*',
            max(offset+1,original//2),original*2,"XP por inimigo abatido",True,offset=offset)
    for kind in (row["kind"] for row in rules.BONDS.values()):
        add("bond."+kind,"affinity","heroes/bond_catalog.gd",
            rf'"kind": "{kind}", "max": ',0,.35,"Bônus no último nível do vínculo")
    for key,prefix in (("emerald",r'var area_interval := (?=\d+ if attacker\.species_id == &"emerald_guardian")'),
                       ("glacial",r'else \((?=\d+ if attacker\.species_id == &"glacial_guardian")')):
        add("boss."+key+"_area","bosses","combat/combat_manager.gd",prefix,2,9,"Intervalo de ataques em área",True)
    for key,skill in rules.ACTIVES.items():
        for stat, low, high in (("multiplier",.5,2.5),("cooldown",4,25)):
            add(f"skill.{key}.{stat}","skills","combat/skill_catalog.gd",
                rf'^\s*&"{key}": \{{[^}}]*?"{stat}": ',low,high,"Valor base anterior à variante individual")
    for key,prefix,lo,hi in (
        ("maeron",r"return 1\.0 \+ ",.01,.08),
        ("nyrelle",r"return (?=\d+\.\d+ if strike % 4)",1.05,1.5),
        ("dastan",r"return (?=\d+\.\d+ if target_hp_ratio)",1.05,1.5),
        ("serenna",r'float\(caster\["magic"\]\) \* ',.25,.8),
    ):
        add("passive."+key,"skills","combat/hero_passives.gd",prefix,lo,hi,"Coeficiente da passiva")
    for key,stat in (("force","physical"),("force","magic"),("vigor","hp"),("armor","armor"),("armor","magic_defense")):
        add(f"talent.{key}.{stat}","talents","heroes/talent_catalog.gd",
            rf'^\s"{key}": \{{"max":[^\n]+?"{stat}": ',.005,.06,"Bônus percentual do nó base")
    for definition in rules.REWARDS.values():
        for drop in definition["drops"]:
            item = drop["item_id"]
            add("drop."+item,"equipment" if item.startswith("training") else "economy",
                "rewards/enemy_reward_catalog.gd",
                rf'"item_id": &"{item}",\s*"quantity_base": \d+,\s*"drop_chance_percent": ',
                0,80,"Chance percentual de drop")
    return entries


def validate_candidate(values, registry):
    clean = {}
    for key,value in values.items():
        if key not in registry:
            raise ValueError(f"Parâmetro desconhecido: {key}")
        clean[key] = registry[key].convert(value)
    hard = clean.get("difficulty.hard",registry["difficulty.hard"].original)
    extreme = clean.get("difficulty.extreme",registry["difficulty.extreme"].original)
    if hard >= extreme:
        raise ValueError("Extremo precisa ser mais forte que Difícil")
    return clean
