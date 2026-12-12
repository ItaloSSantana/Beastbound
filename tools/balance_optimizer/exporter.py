"""Prepare a reviewable patch and apply it only with explicit approval."""
from collections import defaultdict
from difflib import unified_diff
from hashlib import sha256
from pathlib import Path
import subprocess

from .registry import ROOT, build_registry, validate_candidate
from .optimizer import source_manifest


def production_patch(values, registry, root=ROOT):
    edits = defaultdict(list)
    for key,value in validate_candidate(values,registry).items():
        parameter = registry[key]
        if value != parameter.original:
            if parameter.model_only:
                raise ValueError(f"{key}: hipótese exclusiva do simulador, sem equivalência editável no GDScript")
            edits[parameter.file].append((parameter,value))
    lines = []
    for filename,changes in sorted(edits.items()):
        source = (root/filename).read_text(encoding="utf-8")
        replacements = []
        for parameter,value in changes:
            start,end = parameter.locate(source)
            if float(source[start:end])+parameter.offset != parameter.original:
                raise ValueError(f"Fonte alterada: {filename} ({parameter.key})")
            replacements.append((start,end,str(value-parameter.offset)))
        updated = source
        for start,end,replacement in sorted(replacements,reverse=True):
            updated = updated[:start]+replacement+updated[end:]
        lines.extend(unified_diff(source.splitlines(keepends=True),updated.splitlines(keepends=True),
                                  "a/"+filename,"b/"+filename))
    return "".join(lines).encode("utf-8"),sorted(edits)


def prepare(state,output):
    if state["status"]!="complete" or not state.get("holdout") or not state["holdout"]["passed"]:
        raise ValueError("Exporte apenas um candidato aprovado na validação independente")
    manifest = source_manifest()
    # A dashboard/report edit does not change what will be applied; any GDScript
    # change can alter the reference against which the candidate was validated.
    if any(manifest.get(key)!=digest for key,digest in state["source"].items() if key.startswith("scripts/")):
        raise ValueError("O código de referência mudou após o experimento")
    patch,paths = production_patch(state["holdout"]["candidate"]["values"],build_registry())
    if not patch:
        raise ValueError("O candidato não produz alterações")
    output = Path(output)
    output.write_bytes(patch)
    return sha256(patch).hexdigest(), paths


def apply(state, patch_path, approval):
    original = Path(patch_path).read_bytes()
    if sha256(original).hexdigest() != approval:
        raise ValueError("A aprovação precisa ser o SHA-256 do patch revisado")
    patch,files = production_patch(state["holdout"]["candidate"]["values"],build_registry())
    if patch!=original or not state["holdout"]["passed"] or state["status"]!="complete":
        raise ValueError("Patch diferente do candidato aprovado")
    manifest = source_manifest()
    if any(manifest.get(key)!=digest for key,digest in state["source"].items() if key.startswith("scripts/")):
        raise ValueError("O código de referência mudou após o experimento")
    git = ["git","-c",f"safe.directory={ROOT.as_posix()}","-C",str(ROOT)]
    branch = subprocess.check_output([*git,"branch","--show-current"],text=True).strip()
    if branch!="feature/balance-lab-v2":
        raise ValueError("A aplicação requer a branch feature/balance-lab-v2")
    dirty = subprocess.check_output([*git,"status","--porcelain","--",*files],text=True)
    if dirty:
        raise ValueError("Os arquivos de produção envolvidos têm alterações locais")
    subprocess.run([*git,"apply","--check","-"],input=original,check=True)
    subprocess.run([*git,"apply","-"],input=original,check=True)
    return files
