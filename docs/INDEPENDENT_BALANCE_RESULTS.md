# Resultados da simulação independente

> Lote histórico da implementação original. A auditoria invalidou seu uso
> para decisões de balanceamento: o simulador descontava dano inimigo duas
> vezes e não aplicava ao chefe o escalonamento de produção. Consulte
> [a auditoria de fidelidade](INDEPENDENT_FIDELITY_AUDIT.md).

## Lote completo inicial

- Branch: `feature/balance-lab-v2`
- Jogadores: 6.000
- Seeds: `3203334143 + player_id * 7919`
- Distribuição: 10 duplas × 6 perfis × 100 jogadores
- Horizonte: 14 dias simulados
- Dificuldade: Normal
- Processos: 12
- Tempo: 9,891 s
- Vazão: 606,6 jogadores/s
- Conclusão da campanha: 0/6.000 (0%)
- Fase média alcançada: 10 (todos chegaram ao chefe)

Benchmark independente com 600 jogadores por lote: 1 worker = 80,8
jogadores/s; 6 workers = 258,1 jogadores/s; 12 workers = 330,6 jogadores/s.
O lote final usou 12 workers e terminou em 9,927 s; os números de benchmark
incluem inicialização de processos e escrita do relatório.

## Leitura do resultado

O lote não apresentou falha de infraestrutura nem abandono antes do conteúdo
final. Todos os agentes alcançaram `1-10`, mas nenhum derrotou o Guardião
Esmeralda no horizonte de 14 dias. O gargalo é, portanto, o encontro de chefe
ou a disponibilidade de poder imediatamente antes dele. Esta é uma evidência de
balanceamento, não uma correção aplicada automaticamente: nenhuma constante de
produção foi modificada nesta etapa.

O detalhamento por dupla está em
`reports/independent_balance/SUMMARY.md`; dados por jogador estão em
`reports/independent_balance/players.csv` e o resumo estruturado em
`reports/independent_balance/summary.json`.

## Confiabilidade e limites

Os valores de heróis, inimigos, ondas, curva de Normal, fórmula de dano,
habilidades e XP foram transcritos do código da branch. A economia, missões,
energia, reforja, baús e decisões de talentos não possuem uma API desacoplada no
projeto; foram modelados por agentes comportamentais leves e estão marcados
como aproximações no relatório. A simulação não declara equivalência completa
com o motor Godot.

Testes focados cobrem catálogo, curva, dano e reprodutibilidade. O próximo
experimento recomendado é comparar variantes de recompensa/equipamento para o
chefe `1-10`, mantendo este lote como baseline imutável.
