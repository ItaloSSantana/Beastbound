"""Human-readable experiment reports and a standalone SVG chart."""
from .optimizer import frontier, influence, sensitivity, write_json
from .registry import build_registry


def report(state,directory):
    history = state["history"]
    if not history:
        return
    options = sorted(frontier(history),key=lambda row:row["metrics"]["score"])
    baseline = history[0]
    best = min(history,key=lambda row:row["metrics"]["score"])
    holdout = state.get("holdout")
    sensitivity_values = sensitivity(state)
    registry = build_registry()
    influential = influence(history,registry)
    lines = ["# Beastbound Balance Optimizer","",
             f"Estado: {state['status']}. Jogadores avaliados: {state['used']}. Candidatos eliminados cedo: {len(state.get('pruned',[]))}.",
             "", "## Metas no conjunto de busca","",
             "| Dia | Meta global | Original | Melhor | Desvio | Tolerância | Taxa do melhor | IC95% Wilson |",
             "|---:|---:|---:|---:|---:|---|---:|---|"]
    for original,new in zip(baseline["metrics"]["milestones"],best["metrics"]["milestones"]):
        lo,hi = new["interval"]
        status = "dentro" if new["within_tolerance"] else "fora"
        lines.append(f"| {new['day']} | {new['stage']} | {original['observed']} | {new['observed']} | {new['deviation']:+g} | {status} | {new['rate']:.0%} | {lo:.0%}–{hi:.0%} |")
    lines += ["","## Ritmo entre marcos","","| Janela em dias | Avanço esperado | Original | Melhor |","|---|---:|---:|---:|"]
    for old,new in zip(baseline["metrics"]["intervals"],best["metrics"]["intervals"]):
        lines.append(f"| {new['start']}–{new['end']} | {new['expected']} | {old['observed']} | {new['observed']} |")
    lines += ["",f"Maior estagnação mediana: {baseline['metrics']['median_longest_stagnation']} → {best['metrics']['median_longest_stagnation']} dias.",
              "", "## Parâmetros do candidato", "", "| Parâmetro | Produção | Candidato | Exportável |","|---|---:|---:|---|"]
    for key,value in best["values"].items():
        p = registry[key]
        lines.append(f"| {key} | {p.original} | {value} | {'experimental' if p.model_only else 'sim'} |")
    lines += ["","## Soluções não dominadas","","| Nota | Progressão | Duplas | Ritmo | Economia | Diversidade | Estabilidade | Mudanças |",
              "|---:|---:|---:|---:|---:|---:|---:|---|"]
    for row in options:
        m = row["metrics"]
        parts = " | ".join(f"{m['components'][key]:.3f}" for key in ("progression","pairing","pace","economy","diversity","stability"))
        changes = ", ".join(f"{key}={value}" for key,value in row["values"].items()) or "Original"
        lines.append(f"| {m['score']:.3f} | {parts} | {changes} |")
    lines += ["","## Sensibilidade local","","Cada delta compara a alteração isolada à configuração original com as mesmas seeds.",""]
    for key in sorted(influential,key=influential.get,reverse=True):
        deltas = ", ".join(f"{value:+.4f}" for value in sensitivity_values[key])
        lines.append(f"- {key} · influência normalizada {influential[key]:.3f} · deltas {deltas}")
    lines += ["","## Validação com seeds reservadas",""]
    if holdout:
        lines += [f"Resultado: {'aprovado' if holdout['passed'] else 'reprovado'}. Delta da nota: {holdout['delta']:+.4f}.",
                  "Regressões acima da tolerância: "+(", ".join(holdout["regressions"]) or "nenhuma detectada")+"."]
        days = ", ".join(map(str,holdout["marker_regressions"])) or "nenhum"
        lines.append(f"Marcos com regressão acima do limite: {days}.")
        interval = holdout["paired_interval"]
        n = holdout["candidate"]["metrics"]["sample"]
        lines.append(f"Amostra reservada: {n} contas por configuração.")
        lines.append(f"IC95% pareado do erro individual: [{interval[0]:+.3f}, {interval[1]:+.3f}] fases."
                     if interval else "IC pareado indisponível: menos de três repetições por dupla.")
        lines += ["", "| Dia | Meta | Original reservado | Candidato reservado | Desvio | Taxa e IC95% |",
                  "|---:|---:|---:|---:|---:|---|"]
        for old,new in zip(holdout["baseline"]["metrics"]["milestones"],holdout["candidate"]["metrics"]["milestones"]):
            lo,hi = new["interval"]
            lines.append(f"| {new['day']} | {new['stage']} | {old['observed']} | {new['observed']} | {new['deviation']:+g} | {new['rate']:.0%} ({lo:.0%}–{hi:.0%}) |")
    else:
        lines.append("Validação ainda pendente.")
    lines += ["","## Limites do ensaio","",
              "A simulação usa aproximações de resolução temporal, reação manual, decisões de conta e calendário.",
              "O intervalo pareado mede erro de progressão individual, com reamostragem dentro de cada dupla.",
              "Um patch aprovado exige valores com origem gravável e aprovação explícita para aplicação.",""]
    (directory/"REPORT.md").write_text("\n".join(lines),encoding="utf-8")
    write_json(directory/"frontier.json",dict(options=options,sensitivity=sensitivity_values,influence=influential,holdout=holdout))
    markers = best["metrics"]["milestones"]
    maximum = max(1,*(max(x["stage"],x["observed"]) for x in markers))
    day_max = max(x["day"] for x in markers)

    def coordinates(series,key):
        return " ".join(f"{55+620*x['day']/day_max:.1f},{285-220*x[key]/maximum:.1f}" for x in series)

    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 715 345">
<rect width="715" height="345" fill="#10202d"/>
<g fill="#eef8fa" font-family="sans-serif" font-size="16"><text x="55" y="30">Progressão mediana · fase global concluída</text>
<text x="55" y="322">Dia 0</text><text x="615" y="322">Dia {day_max}</text>
<text x="10" y="70">{maximum}</text><text x="27" y="286">0</text></g>
<path d="M55 52V285H675" fill="none" stroke="#7890a0"/>
<polyline points="{coordinates(markers,'stage')}" fill="none" stroke="#f2bd6c" stroke-width="3"/>
<polyline points="{coordinates(baseline['metrics']['milestones'],'observed')}" fill="none" stroke="#a5b9d7" stroke-width="3"/>
<polyline points="{coordinates(markers,'observed')}" fill="none" stroke="#71dfbb" stroke-width="3"/>
<g font-family="sans-serif" font-size="13"><text x="360" y="48" fill="#f2bd6c">Meta</text>
<text x="428" y="48" fill="#a5b9d7">Original</text><text x="506" y="48" fill="#71dfbb">Melhor candidato</text></g>
</svg>
'''
    (directory/"progression.svg").write_text(svg,encoding="utf-8")
