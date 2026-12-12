# Auditoria do simulador independente

Referência de gameplay: fonte GDScript de `feature/balance-lab-v2` em
`82c304c`. Baseline independente: `cd752c6`. A versão auditada extrai os
catálogos diretamente dos arquivos de produção com Python e roda sem Godot,
Balance Lab ou relógios do jogo. A análise histórica de Strategic entre
2-5 e 3-5 em 60 minutos usa a faixa relatada, sem amostras Godot pareadas.

## Causas e correções

| Regra | Baseline | Modelo auditado | Fonte principal |
|---|---|---|---|
| Dano | Dano inimigo debitado duas vezes; crítico simplificado; 2% de erro artificial; área contabilizada sem baixar HP | Sorteios de acerto, crítico e bloqueio, componentes físico/mágico/elemental, penetração e redução; um débito por alvo e dano efetivo limitado pelo HP | `combat_attributes.gd`, `combatant_data.gd` |
| Guardião | 8.000 HP, 155 ATQ, 30 DEF sem escalonamento ou área | 8.831 HP, 146 ATQ, 40 DEF, 0,65 ações/s; área a cada quatro ataques | `enemy_catalog.gd`, `combat_balance.gd`, `combat_manager.gd` |
| Ações | Primeiro golpe imediato, todos miravam menor HP e a ativa inicial era predefinida por perfil | Primeiro golpe após intervalo, alvo por rodízio ou proximidade, recarga individual, duas ativas elegíveis e efeitos sobre HP ou atributos | `combat_manager.gd`, `battlefield_layout.gd`, `skill_catalog.gd` |
| Passivas, cura e efeitos | Cura sintética de um perfil; lentidão e sangramento praticamente inertes | Maeron acumula golpe, Nyrelle reforça a cada quarto, Dastan executa, Bramor retalia, Serenna cura a cada três acertos; cura por magia, guarda, regeneração, roubo de vida, estados e dano periódico têm consumidores | `hero_passives.gd`, `status_effects.gd`, `combatant_data.gd` |
| Equipamentos e talentos | Pontuação agregada e poder ganho artificialmente após derrota | Drops e baús geram itens reais por slot, nível, herói e raridade; modificadores entram no cálculo; gasto real em aprimoramento e reforja; pontos de talento, pré-requisitos, variantes, condicionais e modificadores de ativas | `item_catalog.gd`, `reward_manager.gd`, `talent_catalog.gd` |
| Progressão e derrota | XP genérico por onda, HP restaurado por onda e limite de 300 s por combate | XP por inimigo morto liquidado ao fim da onda ou derrota, crescimento por nível, HP preservado entre ondas, regeneração e restauração no início da fase; os encontros são limitados pelo orçamento da sessão | `experience_progression.gd`, `hero_profile.gd`, `combat_manager.gd` |
| Economia e farm | 100 moedas iniciais, recompensa artificial por derrota e contador de farm sem execução de outra fase | 300 moedas, drops por espécie, energia de baú e recuperação temporal, missões do catálogo, decisões adaptativas e repetição real de uma fase vencida | `enemy_reward_catalog.gd`, `reward_manager.gd`, `mission_catalog.gd` |
| Afinidade e avanço | Sem afinidade e campanha encerrada em 1-10 | XP do vínculo ao ganhar fase, bônus condicionados à dupla viva; vitória no último chefe encerra o capítulo 4 | `bond_catalog.gd`, `bond_manager.gd`, `map_data.gd` |

O escalonamento aumenta o HP do primeiro chefe. A taxa de vitória subiu com a
correção conjunta de dano, cura, atributos, recompensas e estratégia. O
experimento não isola quanto cada correção contribuiu.

## Limites de fidelidade

Os testes validam casos calculados do código, sem comparação ação a ação.
Python usa outro gerador aleatório. A política dos jogadores equipa duas
habilidades starter no início, após criar o perfil. A conta Godot nasce
com slots vazios. As demais duplas são selecionadas antes do primeiro
combate usando o desbloqueio temporário vigente.

O relógio contínuo aproxima o timer do Godot. A aproximação melee usa
distância, alcance, velocidade e reposicionamento em eventos, com diferenças
de recuperação e do instante em que o timer é reiniciado. O rodízio de alvos
reinicia a cada onda no modelo. A intenção manual é avaliada quando o herói
age, portanto a ativação manual fora do timer normal não é reproduzida. A
mudança de velocidade atualiza o intervalo no próximo evento e a regeneração
é integrada entre eventos. Os efeitos e o vínculo não têm verificação
pareada de todas as sequências de morte, expiração e simultaneidade.

A política escolhe talento, item e farm com as informações acumuladas
durante a sessão. Limpeza de inventário, instante de abrir baús, reforja sem
afixo garantido, reclamação de missões e fronteiras de sessão são aproximações
comportamentais. Períodos de missões usam o dia simulado. O modelo não
pretende representar tempo de menu, carregamento, pausa do usuário, desistência
ou a distribuição de preferências de jogadores reais. A saída
`observation_limit` representa censura pelo horizonte de observação.

## Reprodução

```powershell
python -B tests/test_independent_fidelity.py
python -B tools/independent_balance_audit.py --players 60 --days 1 --minutes 60 --output reports/independent_balance/audit-60min-60
python -B tools/independent_balance_audit.py --players 600 --days 1 --minutes 60 --output reports/independent_balance/audit-60min-600
python -B tools/independent_balance_audit.py --players 6000 --days 1 --minutes 60 --output reports/independent_balance/audit-60min-6000
python -B tools/independent_balance_audit.py --players 60 --days 14 --output reports/independent_balance/audit-14days-60
```

Cada lote usa 12 processos por padrão e a mesma semente inicial. A gravação
por jogador conserva melhores fases **concluídas**, tempo acumulado, perdas
por fase, ações, dano, cura, escolhas de talentos e equipamento. A faixa
histórica informada diz respeito a fases **alcançadas**. Uma conta que
concluiu 2-4 e entrou em 2-5 conta aqui como 2-4.

## Vazão

O baseline registrou 604,4 jogadores/s em 6.000 jogadores, medindo apenas a
função de simulação, com uma seed fixa. O número de 330,6 jogadores/s em
600 jogadores incluiu iniciar Python e gravar relatórios, além de usar seed
distinta. Amortização de criação dos processos, escopos de cronômetro e
amostragem impedem atribuir a diferença a um único fator. Os lotes auditados
usam o mesmo cronômetro, do início do processamento ao fechamento do JSONL
por jogador. O custo cresceu porque os jogadores percorrem mais fases,
enfrentam combate com efeitos e processam builds, farm e economia. Jogadores
por segundo mede o custo do cenário completo e varia com o trabalho executado
por jogador.

## Resultados

Todos os lotes abaixo usaram Normal, dez duplas, seis perfis, seed inicial
`3203334143` e 12 processos. As colunas por fase contam vitórias acumuladas.

| Lote auditado | Janela | 1-10 | 2-5 | 3-5 | 4-10 | Fase mediana | Jogadores/s |
|---|---|---:|---:|---:|---:|---|---:|
| Piloto | 60 min | 60/60 | 55/60 | 6/60 | 0/60 | 2-7 | 19,9 |
| Inicial | 60 min | 600/600 | 526/600 | 44/600 | 0/600 | 2-7 | 32,0 |
| Completo | 60 min | 6.000/6.000 | 5.288/6.000 | 420/6.000 | 0/6.000 | 2-7 | 32,7 |
| Piloto prolongado | 14 dias | 60/60 | 60/60 | 59/60 | 32/60 | 4-10 | 1,31 |

No lote completo, os 1.000 Strategic concluíram fases de 2-3 a 3-6, com
mediana em 2-6. Desses, 848 concluíram 2-5 e 28 concluíram 3-5. A distribuição
se sobrepõe à faixa histórica relatada de 2-5 a 3-5. A comparação abrange
coortes e políticas diferentes.

Os 420 que concluíram 3-5 jogavam com Serenna: 136 com Nyrelle, 133 com
Maeron, 98 com Bramor e 53 com Dastan. Isso descreve a política ensaiada e
merece verificação antes de qualquer ajuste no jogo. O lote registrou
348.068.172 pontos de cura efetiva, 206.713 aprimoramentos, 41 reforjas,
103.039 baús e 90.080 missões resgatadas. Os valores por jogador e por dupla
estão no JSONL e no resumo de cada lote.

Na janela de 60 minutos, o lote completo levou 183,25 s. Os lotes de 600
e 6.000 convergiram para 32,0 e 32,7 jogadores/s com o mesmo cronômetro,
enquanto o piloto levou 3,02 s, com maior peso relativo de inicialização.
O lote antigo tinha 0/6.000 vitórias no primeiro chefe em 14 dias e sequer
continha os capítulos 2–4. A nova janela de 60 minutos foi escolhida para
comparar com a referência histórica do Godot. As taxas de conclusão em
60 minutos e 14 dias representam horizontes diferentes.

No piloto prolongado, 32 de 60 concluíram 4-10. A conclusão variou de
0/10 entre Casuais a 10/10 entre Hardcore. A mediana Casual foi 3-8, e
seis dos dez Strategic concluíram a campanha. O piloto de 14 dias levou
45,71 s, com orçamentos diários por perfil. A amostra de 6.000 foi
executada na janela de 60 minutos.

Nove testes focados passaram. Incluem caso de dano mágico mitigado por defesa
mágica, bloqueio e esquiva, débito único de HP, tempo de primeira ação, quarta
ação em área do Guardião, passiva de Serenna, recarga entre ondas, ausência
de ressurreição ao atualizar atributos, XP e energia, atributos de equipamento,
efeitos de talentos e reprodução determinística de uma conta.
