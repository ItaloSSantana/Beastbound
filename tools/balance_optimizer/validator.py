"""Experiment schema, score components and out-of-sample checks."""
from collections import Counter, defaultdict
from itertools import combinations
from math import isfinite, log1p, sqrt
from statistics import mean, median, pstdev
import random

from .behavior import PROFILES
from .. import independent_fidelity_rules as r

MILESTONES = [(1,10),(3,20),(5,30),(7,40),(10,50),(14,60),
              (17,70),(20,80),(25,90),(30,100),(37,110),(45,120)]
WEIGHTS = dict(progression=4., pairing=1., pace=1., economy=.7, diversity=.5, stability=.8)


def defaults():
    return dict(days=45,repeats=1,holdout_repeats=3,workers=6,seed=3203334143,candidates=10,
                max_seconds=3600,max_simulations=1080,patience=5,exact_daily=False,
                difficulties=["normal","hard","extreme"],target_profile="regular",tolerance=2,
                targets=[dict(day=day,stage=stage,weight=2 if day in (7,20,30) else 1)
                         for day,stage in MILESTONES],
                weights=WEIGHTS.copy(),
                profiles={name:dict(minutes=minutes,patience=1.,defense=1.,manual=None)
                          for name,minutes in PROFILES.items()},
                groups=[], unlocked=["curve.chapter","curve.phase","difficulty.hard","difficulty.extreme"],
                locked=[], initial={}, holdout_limit=.15, milestone_guard=2, worst_weight=.65,
                search_top=4, stagnation_days=2)


def validate(config, registry):
    def numeric(name, low, high, integral=False):
        value = config[name]
        if (isinstance(value,bool) or not isinstance(value,(int,float)) or not isfinite(value)
                or not low <= value <= high or (integral and not isinstance(value,int))):
            raise ValueError(f"{name}: valor fora de [{low}, {high}]")
    for name,lo,hi in (("days",1,365),("workers",1,32),("repeats",1,100),("holdout_repeats",1,300),("seed",0,2**62),
                       ("candidates",2,10000),("max_seconds",5,86400),("max_simulations",30,1_000_000),
                       ("patience",1,1000),("search_top",1,32),("stagnation_days",1,30)):
        numeric(name,lo,hi,True)
    numeric("tolerance",0,12)
    numeric("holdout_limit",0,2)
    numeric("milestone_guard",0,20)
    numeric("worst_weight",0,5)
    if set(config["weights"]) != set(WEIGHTS) or not all(
            isinstance(value,(int,float)) and isfinite(value) and value >= 0 for value in config["weights"].values()
    ) or not any(config["weights"].values()):
        raise ValueError("Pesos precisam ser finitos, não negativos e ter pelo menos um objetivo ativo")
    profiles = config["profiles"]
    if config["target_profile"] not in profiles or set(profiles)-set(PROFILES):
        raise ValueError("Perfis inválidos")
    for key,policy in profiles.items():
        for name,lo,hi in (("minutes",1,720),("patience",.25,5),("defense",.2,3),("manual",0,1)):
            value = policy[name]
            if name=="manual" and value is None:
                continue
            if isinstance(value,bool) or not isinstance(value,(int,float)) or not isfinite(value) or not lo<=value<=hi:
                raise ValueError(f"{key}.{name}: valor inválido")
    route = config["difficulties"]
    if not route or len(set(route))!=len(route) or set(route)-set(r.DIFFICULTIES):
        raise ValueError("Dificuldades inválidas")
    total = len(r.CHAPTERS)*len(r.WAVES)*len(route)
    if not config["targets"]:
        raise ValueError("Defina ao menos um marco")
    previous = (0,0)
    for target in config["targets"]:
        day,stage,weight = (target[key] for key in ("day","stage","weight"))
        if (type(day) is not int or type(stage) is not int or not previous[0]<day<=config["days"]
                or not previous[1]<=stage<=total or stage<1 or not isfinite(weight) or weight<=0):
            raise ValueError("Marcos precisam ser crescentes, positivos e internos à campanha e ao horizonte")
        previous = day,stage
    if set(config["groups"])-{parameter.group for parameter in registry.values()}:
        raise ValueError("Grupo desconhecido")
    if (set(config["locked"]) | set(config["unlocked"])) - set(registry):
        raise ValueError("Bloqueio ou desbloqueio de parâmetro desconhecido")
    keys = (set(config["unlocked"]) | {p.key for p in registry.values() if p.group in config["groups"]}) - set(config["locked"])
    if not keys or set(config["initial"])-keys:
        raise ValueError("Escolha parâmetros ajustáveis; os valores iniciais também precisam estar desbloqueados")
    batch = len(profiles)*len(list(combinations(r.HEROES,2)))*config["repeats"]
    minimum = 2*batch + 2*batch//config["repeats"]*config["holdout_repeats"]
    if config["max_simulations"] < minimum:
        raise ValueError(f"Reserve ao menos {minimum} simulações para baseline, candidato e validação")
    return sorted(keys)


def wilson(wins, size):
    p = wins/size
    z = 1.96
    center = (p + z*z/(2*size))/(1 + z*z/size)
    margin = z*sqrt(p*(1-p)/size+z*z/(4*size*size))/(1+z*z/size)
    return [max(0.,center-margin), min(1.,center+margin)]


def summarize(rows, config, values, registry):
    if not rows or len({row["seed"] for row in rows}) != len(rows):
        raise ValueError("Amostra incompleta ou seeds duplicadas")
    population = [row for row in rows if row["profile"]==config["target_profile"]]
    milestones = []
    for target in config["targets"]:
        data = [row["daily"][target["day"]-1] for row in population]
        observed = median(data)
        wins = sum(stage >= target["stage"] for stage in data)
        deviation = observed-target["stage"]
        gap = max(0,abs(deviation)-config["tolerance"])
        milestones.append(target | dict(observed=observed,rate=wins/len(data),interval=wilson(wins,len(data)),
                                        deviation=deviation,within_tolerance=not gap,
                                        loss=(gap/10)**2+abs(.5-wins/len(data))*.35))
    groups = defaultdict(list)
    for row in population:
        groups[row["duo"]].append(row["best"])
    pair = {name:median(stages) for name,stages in groups.items()}
    losses = mean(row["losses"] for row in population)
    farm = mean(row["farms"] for row in population)
    boss = mean(row["metrics"].get("boss_losses",0) for row in population)
    final_stage = len(r.CHAPTERS)*len(r.WAVES)*len(config["difficulties"])
    def dry_spells(row):
        ages = []
        streak = 0
        for a,b in zip([0]+row["daily"],row["daily"]):
            streak = streak+1 if a==b and b<final_stage else 0
            ages.append(streak)
        return max(ages),sum(max(0,age-config["stagnation_days"]) for age in ages)

    spells = [dry_spells(row) for row in population]
    stagnant = mean(weighted for _,weighted in spells)
    intervals = []
    previous = (0,0)
    for target in config["targets"]:
        day,stage = target["day"],target["stage"]
        prior_day,prior_stage = previous
        actual = median(row["daily"][day-1]-(row["daily"][prior_day-1] if prior_day else 0) for row in population)
        intervals.append(dict(start=prior_day,end=day,expected=stage-prior_stage,observed=actual))
        previous = day,stage
    coins = mean(row["coins"] for row in population)
    spends = mean(row["metrics"].get("coins_spent",0) for row in population)
    earned = mean(row["metrics"].get("coins_earned",0) for row in population)
    improvements = mean(row["metrics"].get("enhancements",0)+row["metrics"].get("reforges",0) for row in population)
    builds = Counter(tuple((hero,tuple(sorted(ranks.items()))) for hero,ranks in sorted(row["talents"].items())) for row in population)
    gear = Counter((slot,rank) for row in population for slots in row["equipment"].values() for slot,rank in slots.items())
    scale = config["days"]
    interval_loss = mean((max(0,abs(row["expected"]-row["observed"])-config["tolerance"])/10)**2 for row in intervals)
    parts = dict(progression=sum(x["loss"]*x["weight"] for x in milestones)/sum(x["weight"] for x in milestones)
                 +config["worst_weight"]*max(x["loss"] for x in milestones)+.35*interval_loss,
                 pairing=pstdev(pair.values())/10,
                 pace=(log1p((farm+boss+losses*.10)/scale)+stagnant/(scale*scale))/2,
                 economy=abs(.65-spends/max(1,earned))+.20*log1p(coins/(scale*300))
                         +mean(row["metrics"].get("energy_blocked",0) for row in population)/(scale*20)
                         +.15/(1+improvements/scale),
                 diversity=mean((max(builds.values())/len(population),1/(1+len(gear)))),
                 stability=sum(((value-registry[key].original)/(registry[key].maximum-registry[key].minimum))**2
                               for key,value in values.items()))
    score = sum(config["weights"][key]*value for key,value in parts.items())
    return dict(score=score,components=parts,milestones=milestones,intervals=intervals,duos=pair,
                sample=len(rows),losses=losses,farms=farm,boss_losses=boss,coins=coins,
                distinct_builds=len(builds),equipment_variants=len(gear),mean_improvements=improvements,
                median_active_minutes=median(row["played_minutes"] for row in population),
                active_minutes_sd=pstdev(row["played_minutes"] for row in population),
                survival_proxy=1/(1+losses/scale),median_longest_stagnation=median(x for x,_ in spells))


def compare(baseline, candidate, tolerance, milestone_guard=2):
    protected = ("pairing","pace","economy","diversity")
    regressions = {key:candidate["components"][key]-baseline["components"][key] for key in protected
                   if candidate["components"][key]-baseline["components"][key]>tolerance}
    marker_regressions = [c["day"] for b,c in zip(baseline["milestones"],candidate["milestones"])
                          if abs(c["deviation"])-abs(b["deviation"])>milestone_guard]
    return dict(passed=candidate["score"] < baseline["score"] and not regressions and not marker_regressions,
                regressions=regressions,marker_regressions=marker_regressions,
                delta=candidate["score"]-baseline["score"])


def paired_progression_interval(baseline,candidate,config):
    """Stratified bootstrap of paired per-account milestone error."""
    def errors(rows):
        return {row["seed"]:(row["duo"], mean(
            max(0,abs(row["daily"][target["day"]-1]-target["stage"])-config["tolerance"])
            for target in config["targets"])) for row in rows if row["profile"]==config["target_profile"]}
    original,challenger = errors(baseline),errors(candidate)
    if set(original)!=set(challenger):
        raise ValueError("Validação reservada exige pares com as mesmas seeds")
    strata = defaultdict(list)
    for seed,(duo,a) in original.items():
        strata[duo].append(challenger[seed][1]-a)
    if min(map(len,strata.values()))<3:
        return None
    rng = random.Random(42911)
    samples = sorted(mean(rng.choice(values) for values in strata.values() for _ in values)
                     for _ in range(1500))
    return [samples[37],samples[1462]]


def optimistic_score(rows, population_size, config, values, registry):
    """Bound the final loss with every outstanding player placed optimally."""
    observed = [row for row in rows if row["profile"]==config["target_profile"]]
    missing = population_size-len(observed)
    last = len(r.CHAPTERS)*len(r.WAVES)*len(config["difficulties"])
    total = 0.
    for target in config["targets"]:
        scores = [row["daily"][target["day"]-1] for row in observed]
        low = median(scores+[0]*missing)
        high = median(scores+[last]*missing)
        goal = target["stage"]
        gap = max(0,low-goal-config["tolerance"],goal-high-config["tolerance"])
        wins = sum(value>=goal for value in scores)
        rate_gap = max(0,wins/population_size-.5,.5-(wins+missing)/population_size)
        total += target["weight"]*((gap/10)**2+.35*rate_gap)
    stability = sum(((value-registry[key].original)/(registry[key].maximum-registry[key].minimum))**2
                    for key,value in values.items())
    return (config["weights"]["progression"]*total/sum(row["weight"] for row in config["targets"])
            +config["weights"]["stability"]*stability)
