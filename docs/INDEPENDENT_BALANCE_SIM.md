# Simulação independente de balanceamento

> A implementação revisada está em `tools/independent_balance_audit.py`.
> O executável descrito abaixo foi preservado para rastreabilidade. Seus
> resultados de gameplay foram invalidados pela
> [auditoria de fidelidade](INDEPENDENT_FIDELITY_AUDIT.md).

## Escopo

`tools/independent_balance_sim.py` é um simulador headless em Python, isolado do
Godot. Ele não importa scripts GDScript, não inicia instâncias do motor e não
usa `tools/balance_lab.gd`, `tools/simulate_campaign.gd`, Native Clock, Virtual
Clock ou Balance Lab.

## Regras reproduzidas

- Atributos base dos cinco heróis: `scripts/combat/character_catalog.gd`.
- Slime, Cogumelo e Guardião Esmeralda: `scripts/combat/enemy_catalog.gd`.
- Curva de Normal, ondas e composição: `scripts/combat/combat_balance.gd`.
- Fórmula de ataque: dano físico/mágico `max(1, ataque - defesa)`, crítico,
  bloqueio, redução e velocidade por evento, conforme
  `scripts/combat/combat_attributes.gd`.
- Progressão de XP: `scripts/rewards/experience_progression.gd`.
- Multiplicadores e recargas das seis ativas: `scripts/combat/skill_catalog.gd`.

## Hipóteses explícitas

Para regras de campanha adicionadas depois do simulador, consulte o [contrato de progressão](TECHNICAL/PROGRESSION_SIMULATOR_CONTRACT.md). Esse contrato ainda não foi incorporado ao executável: ele deve reproduzir campanhas independentes por dificuldade, primeira conclusão identificada por `(dificuldade, fase)`, recrutamentos por Normal 1-3/1-5/1-7 e ausência dos novos prêmios econômicos enquanto o catálogo permanecer desabilitado.

A implementação atual não fornece uma API independente para simular economia,
missões, energia, abertura de baús, reforja ou todas as passivas. O simulador
usa agentes comportamentais leves e documenta esses pontos como aproximações:
tempo diário por perfil, melhoria de equipamento agregada, farm após derrota e
recompensas econômicas simplificadas. Não há alegação de equivalência completa
com o motor Godot. O relatório separa resultados reproduzidos de hipóteses.

## Execução

```powershell
python tools/independent_balance_sim.py --players 6000 --workers 12 --seed 3203334143
```

Saídas: `reports/independent_balance/players.csv`, `summary.json` e
`SUMMARY.md`. Seeds são determinísticas; o lote é dividido equilibradamente em
10 duplas e seis perfis (Casual, Regular, Dedicated, Hardcore, Collector e
Strategic), com horizonte de 14 dias.
