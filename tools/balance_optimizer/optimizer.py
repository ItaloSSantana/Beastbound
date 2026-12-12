"""Deterministic exploration, refinement, caching and held-out validation."""
from collections import defaultdict
from hashlib import sha256
import json
from pathlib import Path
import random
import time

from .behavior import cohort
from .registry import ROOT, build_registry, validate_candidate
from .simulator import Simulator
from .validator import compare, optimistic_score, summarize, validate


def fingerprint(value):
    return sha256(json.dumps(value,sort_keys=True,separators=(",",":")).encode()).hexdigest()


def write_json(path,value):
    temporary = path.with_suffix(path.suffix+".tmp")
    temporary.write_text(json.dumps(value,ensure_ascii=False,indent=2),encoding="utf-8")
    temporary.replace(path)


def source_manifest():
    paths = sorted((ROOT/"scripts").rglob("*.gd"))
    paths += sorted((ROOT/"tools"/"balance_optimizer").glob("*.py"))
    paths += [ROOT/"tools"/name for name in ("independent_balance_audit.py","independent_fidelity_rules.py")]
    return {path.relative_to(ROOT).as_posix():sha256(path.read_bytes()).hexdigest() for path in paths}


def frontier(records):
    def dominates(a,b):
        left,right = a["metrics"]["components"],b["metrics"]["components"]
        return all(left[k]<=right[k] for k in left) and any(left[k]<right[k] for k in left)
    return [entry for entry in records if not any(dominates(other,entry) for other in records)]


def proposal(index,keys,history,config,registry):
    rng = random.Random(config["seed"]+index*104729)
    baseline = {key:registry[key].original for key in keys}
    if index == 0:
        return {}
    for _ in range(100):
        if index == 1 and config["initial"]:
            values = config["initial"]
        elif index-int(bool(config["initial"])) <= len(keys):
            key = keys[index-1-int(bool(config["initial"]))]
            p = registry[key]
            center = p.original
            span = (p.maximum-p.minimum)*.22
            offset = rng.choice((-1,1))*rng.uniform(.5,1)*span
            values = {key:min(p.maximum,max(p.minimum,center+offset))}
        elif index <= len(keys)+2 or len(history)<3:
            values = {key:rng.uniform(registry[key].minimum,registry[key].maximum) for key in keys}
        else:
            parent = rng.choice(sorted(frontier(history),key=lambda row:row["metrics"]["score"])[:4])
            values = baseline | parent["values"]
            changed = rng.sample(keys,min(len(keys),max(1,len(keys)//3)))
            for key in changed:
                p = registry[key]
                step = (p.maximum-p.minimum)*max(.035,.20/(1+index/15))
                values[key] = min(p.maximum,max(p.minimum,rng.gauss(values[key],step)))
        cleaned = {key:round(value) if registry[key].kind=="int" else round(value,6) for key,value in values.items()}
        try:
            return {key:value for key,value in validate_candidate(cleaned,registry).items() if value != baseline[key]}
        except ValueError:
            if index==1 and config["initial"]:
                raise
    raise ValueError("Nenhuma configuração válida encontrada dentro dos limites")


def optimize(config, directory, progress=print):
    registry = build_registry()
    keys = validate(config,registry)
    validate_candidate(config["initial"],registry)
    directory = Path(directory)
    directory.mkdir(parents=True,exist_ok=True)
    if (directory/"stop.request").exists():
        raise ValueError("O diretório contém stop.request. Remova-o para retomar.")
    manifest = source_manifest()
    context = fingerprint({"config":config,"source":manifest})
    checkpoint = directory/"checkpoint.json"
    if checkpoint.exists():
        state = json.loads(checkpoint.read_text(encoding="utf-8"))
        if state["context"]!=context:
            raise ValueError("Checkpoint incompatível com configuração ou fontes atuais")
    else:
        state = dict(context=context,config=config,source=manifest,history=[],pruned=[],cache={},used=0,attempts=0,
                     next_trial=0,holdout=None,status="new")
    seed = config["seed"]
    holdout_seed = seed ^ (1<<62)
    workers = config["workers"]
    deadline = time.time()+config["max_seconds"]
    batch = len(cohort(config,seed))
    state["status"] = "running"
    write_json(checkpoint,state)

    def evaluate(simulator,values,trial_seed,incumbent=None):
        key = fingerprint([values,trial_seed])
        if key in state["cache"]:
            return state["cache"][key]
        if state["used"]+batch > config["max_simulations"]:
            raise RuntimeError("Orçamento de simulações encerrado")
        state["attempts"] += batch
        # Charge only completed cohorts to the persistent candidate budget.
        # An interrupted cohort can be retried with the same seeds.
        write_json(checkpoint,state)
        def eliminate(rows):
            relevant = batch//len(config["profiles"])
            return optimistic_score(rows,relevant,config,values,registry)>incumbent+1e-9
        rows = simulator.evaluate(values,config,trial_seed,deadline,directory/"stop.request",
                                  eliminate if incumbent is not None and config["repeats"]>1 else None)
        complete = len(rows)==batch
        metrics = summarize(rows,config,values,registry) if complete else None
        write_json(directory/f"cohort-{key[:16]}.json",rows)
        state["used"] += len(rows)
        result = dict(values=values,metrics=metrics,cohort=f"cohort-{key[:16]}.json",players=len(rows))
        state["cache"][key] = result
        write_json(checkpoint,state)
        return result

    try:
        with Simulator(workers) as simulator:
            stale = 0
            for index in range(state["next_trial"],config["candidates"]*4):
                if len(state["history"])+len(state["pruned"])>=config["candidates"]:
                    break
                values = proposal(index,keys,state["history"],config,registry)
                if all(item["values"]!=values for item in state["history"]+state["pruned"]):
                    cost = 0 if fingerprint([values,seed]) in state["cache"] else batch
                    if state["used"]+cost+2*batch>config["max_simulations"]:
                        break
                    old = min((x["metrics"]["score"] for x in state["history"]),default=float("inf"))
                    # Retain at least one complete challenger for holdout
                    # even when the original scores better than all trials.
                    result = evaluate(simulator,values,seed,old if len(state["history"])>=2 else None)
                    if result["metrics"] is None:
                        state["pruned"].append(result)
                        stale += 1
                        progress(f"Candidato eliminado após {result['players']} simulações, pelo limite otimista")
                    else:
                        state["history"].append(result)
                        stale = stale+1 if result["metrics"]["score"] >= old-1e-6 else 0
                        progress(f"Candidato {len(state['history'])}: {result['metrics']['score']:.4f}")
                state["next_trial"] = index+1
                write_json(checkpoint,state)
                if stale>=config["patience"] and index>=len(keys)+3:
                    break
            if len(state["history"])>=2:
                baseline = state["history"][0]
                selected = min(state["history"][1:],key=lambda item:item["metrics"]["score"])
                out_base = evaluate(simulator,baseline["values"],holdout_seed)
                out_selected = evaluate(simulator,selected["values"],holdout_seed)
                guard = compare(out_base["metrics"],out_selected["metrics"],config["holdout_limit"])
                guard["training_delta"] = selected["metrics"]["score"]-baseline["metrics"]["score"]
                guard["passed"] &= guard["training_delta"] < 0
                state["holdout"] = dict(baseline=out_base,candidate=out_selected,**guard)
            state["status"] = "complete"
    except TimeoutError as error:
        state["status"] = "interrupted"
        state["reason"] = str(error)
    write_json(checkpoint,state)
    return state


def sensitivity(state):
    base = state["history"][0]["metrics"]["score"] if state["history"] else 0
    effects = defaultdict(list)
    for row in state["history"][1:]:
        if len(row["values"])==1:
            key = next(iter(row["values"]))
            effects[key].append(row["metrics"]["score"]-base)
    return dict(effects)
