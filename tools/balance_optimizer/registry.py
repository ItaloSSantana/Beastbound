"""Numeric source locations and candidate validation."""
from dataclasses import dataclass
from pathlib import Path
import math
import json
import re

from .. import independent_fidelity_rules as rules
from .source_values import numeric_leaves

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
    literal_name: str = ""
    literal_path: tuple = ()
    model_only: bool = False

    def locate(self, source):
        if self.model_only:
            raise ValueError(f"{self.key}: parâmetro experimental, sem origem gravável")
        if self.literal_name:
            _,start,end = numeric_leaves(source,self.literal_name)[self.literal_path]
            return start,end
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
    for definition in rules.REWARDS.values():
        for drop in definition["drops"]:
            item = drop["item_id"]
            add("drop."+item,"equipment" if item.startswith("training") else "economy",
                "rewards/enemy_reward_catalog.gd",
                rf'"item_id": &"{item}",\s*"quantity_base": \d+,\s*"drop_chance_percent": ',
                0,80,"Chance percentual de drop")
    def tree(file, name, prefix, group, select=lambda path: True):
        source = (ROOT/file).read_text(encoding="utf-8")
        for path,(original,_,_) in numeric_leaves(source,name).items():
            if not select(path):
                continue
            key = prefix+"."+".".join(map(str,path))
            kind = "int" if path[-1]=="max" else "float"
            minimum,maximum = (int(max(1,original-2)),int(original+3)) if kind=="int" else (original*.5,original*1.6)
            if path[-1] == "chance":
                minimum,maximum = 0.,1.
            if name=="UPGRADE_CHANCES":
                minimum,maximum = (0.,0.) if path==(5,) else (0.,.8)
            if minimum==maximum:
                continue
            entries[key] = Parameter(key,group,file,"",kind,minimum,maximum,original,
                                     f"{name}: {' / '.join(map(str,path))}",literal_name=name,literal_path=path)

    talent_file = "scripts/heroes/talent_catalog.gd"
    for name in ("DEFINITIONS","HERO_VARIANTS","EXTRA_VARIANTS","SUSTAIN_VARIANTS","CONDITIONAL_TUNING"):
        def consumed(path):
            if name=="CONDITIONAL_TUNING" or path[-1]=="max":
                return True
            variants = ("HERO_VARIANTS","EXTRA_VARIANTS","SUSTAIN_VARIANTS")
            node,kind,stat = path[-3:]
            if kind not in ("flat","percent"):
                return False
            heroes = rules.HEROES if name=="DEFINITIONS" else [path[0]]
            for hero in heroes:
                winner = "DEFINITIONS"
                if node not in ("bastion","roots"):
                    for index,(source,group) in enumerate(zip(variants,rules.VARIANTS)):
                        rule = group.get(hero,{}).get(node,{})
                        if rule and (index!=1 or "flat" in rule or "percent" in rule):
                            winner = source
                if winner==name:
                    return True
            return False
        tree(talent_file,name,"talent."+name.lower(),"talents",consumed)
    tree("scripts/combat/skill_catalog.gd","HERO_VARIANTS","skill.variant","skills")
    tree("scripts/combat/skill_catalog.gd","DEFINITIONS","skill.base","skills",
         lambda path:path[-1] not in ("multiplier","cooldown"))
    for key,operator in (
        ("brutal-force","*"),("double","*"),("area","*"),("quick","*"),("break","*"),
        ("bastion-strength","+"),("bastion-duration","+"),("roots-quick","*")
    ):
        limit = (.4,1.) if key in ("quick","roots-quick") else (.005,.25) if key=="bastion-strength" else (.5,5.) if key=="bastion-duration" else (1.,1.6)
        add("talent.active."+key,"talents","combat/skill_catalog.gd",
            rf'if ranks\.has\("{key}"\):\s*[^\n]+ {re.escape(operator)} ',*limit,
            "Modificador numérico da habilidade desbloqueado pelo talento")
    for key,prefix,low,high in (
        ("rank_factor",r"var rank_factor := 1\.0 \+ ",.01,.2),
        ("stun_duration",r'"effect": &"stun", "duration": ',.25,2.5),
        ("stun_chance",r'float\(result.get\("chance", 0\.0\)\) \+ ',0,.7),
        ("bleed",r'result\[key\] = float\(result\[key\]\) \* ',1.,1.6),
        ("roots-power",r'result\[potency_key\] = float\(result\[potency_key\]\) \* ',1.,1.6),
        ("long_bleed_cooldown",r'if ranks.has\("long-bleed"\):\s*if result.has\("heal_factor"\):\s*[^\n]+ \* ',.4,1.),
        ("long_bleed_duration",r'float\(result.get\("duration", 0\.0\)\) \+ ',.5,5.),
    ):
        add("talent.active."+key,"talents","combat/skill_catalog.gd",prefix,low,high,"Modificador de habilidade")
    equipment = "scripts/rewards/item_catalog.gd"
    tree(equipment,"TEMPLATES","gear.template","equipment")
    tree(equipment,"UPGRADE_CHANCES","gear.reforge_chance","equipment")
    for index in range(5):
        prefix = r"for threshold in \[" + r"\d+(?:\.\d+)?, " * index
        add(f"gear.rarity_threshold.{index}","equipment","rewards/item_catalog.gd",prefix,
            1.,99.99,"Limite acumulado de raridade",dependencies=tuple(f"gear.rarity_threshold.{i}" for i in range(5)))
    for name,prefix,low,high in (
        ("flat_tier",r"var flat_scale := 1\.0 \+ ",0.,1.),
        ("rate_tier",r"var rate_scale := 1\.0 \+ ",0.,.5),
        ("defensive_tier",r"var defensive_scale := \d+\.\d+ \* \(1\.0 \+ ",0.,1.),
        ("defensive_square",r"\* tier \+ (?=\d+\.\d+ \* tier \* tier\))",0.,.2),
        ("roll_low",r"rng\.randf_range\(",.25,1.),
        ("roll_high",r"rng\.randf_range\(\d+\.\d+, ",1.,2.),
        ("rarity_bonus",r"if switched else 1\.0 \+ ",0.,.4),
    ):
        add("gear."+name,"equipment","rewards/item_catalog.gd",prefix,low,high,"Escala e distribuição da rolagem")
    catalog = (ROOT/equipment).read_text(encoding="utf-8")
    pools = re.findall(r"^\s*(?:var pool :=|pool =) (\{[^\n]+\})",catalog,re.M)
    for style,index in rules.POOL_STYLES.items():
        pool = json.loads(pools[index])
        for stat,amount in pool.items():
            prefix = r"(?m)^\s*var pool := \{" if index==0 else rf'(?m)^\s*{rules.POOL_LABELS[index]}:\s*pool = \{{'
            add(f"gear.affix.{style}.{stat}","equipment","rewards/item_catalog.gd",
                prefix+rf'[^}}]*?"{stat}": ',amount*.5,amount*1.75,"Magnitude base do afixo")
            key = f"gear.weight.{style}.{stat}"
            entries[key] = Parameter(key,"equipment",equipment,"","float",.1,10.,1.,
                                     "Peso experimental de seleção do afixo",model_only=True)
    combat = "scripts/combat/combat_attributes.gd"
    for species in (*rules.HEROES,*rules.ENEMIES):
        for effect in (*rules.ELEMENTS,*rules.EFFECTS):
            key = f"resist.{species}.{effect}"
            if (species,effect) in (("phoenix","fire"),("glacial_guardian","ice")):
                add(key,"resistances","combat/combat_attributes.gd",rf's\["resist_{effect}"\] = ',0,.9,"Resistência individual")
            else:
                entries[key] = Parameter(key,"resistances",combat,"","float",
                                         -.5 if effect in rules.ELEMENTS else 0,.9,0.,
                                         "Resistência individual experimental sem campo em produção",model_only=True)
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
    thresholds = [clean.get(key, registry[key].original) for key in
                  (f"gear.rarity_threshold.{index}" for index in range(5))]
    if any(a>=b for a,b in zip(thresholds,thresholds[1:])):
        raise ValueError("Limites de raridade precisam ser estritamente crescentes")
    return clean
