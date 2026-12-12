# Beastbound Balance Optimizer

## Revisão do registro, da busca e do relógio

Esta seção descreve o comportamento atual. Os números da execução inicial
de 45 dias no fim do guia são históricos.

- O registro contém **663 parâmetros**, incluindo 180 de talentos, 176 de
  resistências individuais, 119 de equipamento e 108 de habilidades.
  Valores de talento substituídos por variantes em todos os heróis ficam
  fora do registro. A geração suporta os cinco limiares das seis raridades,
  a chance de evolução por raridade na reforja, modelos, cinco famílias de
  afixos, escalonamento por tier e pesos de seleção sem reposição.
- **214 parâmetros são hipóteses experimentais**: resistências sem campo
  explícito de produção e pesos por afixo, originalmente uniformes.
  Influenciam as simulações com seus valores alternativos. A exportação
  bloqueia um candidato que altere qualquer um deles.
- Melee avança até o próximo evento relevante e inicia a contagem de ataque
  ao alcançar o alvo. Recuperação, raiz, lentidão, atordoamento e troca de
  alvo usam a posição efetivamente alcançada. Dano periódico tem prioridade
  sobre regeneração do mesmo combatente quando coincidem. A ativação manual
  conserva tempo de reação separado e reavalia alcance. Permanecem
  aproximações de quantização dos frames, ordem dos callbacks, calibração
  da reação manual e regras de conta offline.
- A função objetivo combina o erro médio com o pior marco e o ritmo entre
  marcos. A penalidade de estagnação cresce em sequências acima de
  `stagnation_days`. O limite `milestone_guard` protege cada marco na
  validação reservada.
- A busca intercala testes isolados por grupo, normaliza a resposta pelo
  tamanho da perturbação e trabalha com até `search_top` parâmetros
  influentes. Alterna refinamento por grupo e combinado, com passos
  decrescentes. Orçamentos pequenos podem não alcançar todos os grupos.
- `holdout_repeats` vale 3 por padrão. O original e o candidato usam as
  mesmas seeds na validação, disjuntas das usadas na busca. A aprovação
  exige melhora nas duas amostras, ausência de regressão acima da
  tolerância e IC95% pareado favorável para o erro individual de progressão.
  Com menos de três repetições por dupla, o candidato não é aprovado.
- O dashboard tem busca e bloqueio/desbloqueio por seleção na tabela. A
  aba Configuração permite ajustar metas, pesos, grupos e tamanho das
  amostras em JSON. Resultados mostra desvios, situação por marco,
  avanço entre marcos, valores original/candidato, sensibilidade e
  confiança estatística.

### Execução integrada da revisão

```powershell
python -B -m tools.balance_optimizer dashboard
python -B -m tools.balance_optimizer run tools/balance_optimizer/example_validation.json work/my-validation
```

Foram avaliadas 100 contas Regular, distribuídas pelas dez duplas e
simuladas por sete dias. Quarenta contas compuseram a busca, incluindo o
original, e 60 a validação, divididas em 30 pares de seeds reservadas.
Com a nova função objetivo, o original marcou 7,29 e o melhor
desafiante marcou 7,37 na busca. O desafiante usava
`curve.phase=0.051549`.

| Dia | Meta global | Mediana original reservada | Mediana candidata reservada |
|---:|---:|---:|---:|
| 1 | 10 | 17 | 18,5 |
| 3 | 20 | 25 | 26 |
| 5 | 30 | 28,5 | 30,5 |
| 7 | 40 | 31 | 35,5 |

O ganho no dia 7 veio acompanhado de piora no começo. O IC95% pareado da
variação do erro individual foi de +0,61 a +1,65 fases e a dispersão entre
duplas ultrapassou a tolerância. A exportação retornou erro e não criou
patch. O checkpoint reutilizou todas as 100 avaliações quando reaberto.
Esse ensaio exercita a seleção e o bloqueio de risco em sete dias, sem
estimar o balanceamento do Extremo.

Passaram 13 testes do otimizador e nove do simulador. A interface gráfica
foi exercitada com filtro e desbloqueio pela tabela.

Ferramenta local para configurar, buscar, comparar, validar e exportar
alternativas de balanceamento. Usa Python 3.11+ e a biblioteca padrão.
O dashboard usa Tkinter, incluído na instalação padrão do Python para
Windows. Rode os comandos na raiz do projeto experimental.

```powershell
python -B -m tools.balance_optimizer dashboard
python -B -m tools.balance_optimizer registry
python -B -m tools.balance_optimizer run tools/balance_optimizer/example_regular.json work/my-experiment
```

No dashboard, escolha uma pasta de experimento, ajuste o JSON na aba
Configuração e use Executar / Retomar. A aba Parâmetros apresenta os valores
de referência, limites e arquivos. Resultados inclui as curvas da meta,
do original e do candidato, além da comparação de objetivos e exportação do
patch validado. A aba Execução acompanha os candidatos. Pela CLI, o comando
`defaults` imprime o JSON da configuração padrão. O exemplo no comando
acima prioriza Regular, 60 minutos exatos por dia e uma dupla por célula.

## Contratos

| Módulo | Entrada e saída |
|---|---|
| `simulator.py` | Valores candidatos, configuração, seeds e prazo → linhas por jogador do simulador auditado |
| `registry.py` | Fontes GDScript → parâmetros tipados com limites, dependências, grupo, localização e descrição |
| `behavior.py` | Perfis e número de repetições → coorte balanceada por perfil e dupla |
| `optimizer.py` | Coorte, metas, orçamento e parâmetros permitidos → histórico, busca, frente de Pareto, validação e checkpoint |
| `validator.py` | Resultados diários e configuração → componentes da função objetivo, intervalos e proteção de regressão |
| `reporter.py` | Checkpoint → relatório Markdown, gráfico SVG e alternativas em JSON |
| `exporter.py` | Candidato verificado → patch estrito e SHA-256 para revisão |
| `dashboard.py` | Configuração local, início, acompanhamento, interrupção, retomada e exportação |

Um parâmetro adicional deve localizar um valor único de fonte, ter consumidor
no modelo e receber teste de sensibilidade. Hipóteses exclusivas da simulação
também precisam de consumidor e ficam marcadas como impedidas de exportar.

Por padrão, só quatro parâmetros de curva e dificuldade estão desbloqueados.
`unlocked` libera IDs, `groups` libera grupos inteiros e `locked` tem
precedência. `initial` adiciona um candidato inicial dentro do conjunto
permitido. Os perfis configuram minutos, tolerância a derrotas, inclinação
defensiva e frequência de uso manual. O investimento, farm e combinação de
talentos ainda variam com a seed e com o que cada conta observou.

## Progressão

O código de produção guarda um estado por ID de fase e associa uma dificuldade
selecionada a cada fase. O seletor depende de desbloqueio explícito e a vitória
em um capítulo avança pelo mapa. A progressão experimental do Optimizer
encadeia Normal → Difícil → Extremo após o último chefe de cada dificuldade.
As 40 fases se repetem em cada dificuldade, com multiplicadores de fonte e a
mesma conta. Níveis, XP, equipamentos, talentos, afinidade, energia e moedas
atravessam a transição. A exportação de parâmetros não instala essa regra no
mapa de produção.

As metas são cumulativas: fase global 40 é Normal 4-10, 80 é Difícil 4-10 e
100 é Extremo 2-10. Os marcos padrão usam a mediana Regular ao final dos dias
1, 3, 5, 7, 10, 14, 17, 20, 25, 30, 37 e 45. A tolerância é uma quantidade de
fases. A passagem entre dificuldades depende de vitória, em qualquer dia.

## Busca, avaliação e retomada

A busca testa o original e um candidato inicial opcional. A sondagem seguida
de refinamento progressivo prioriza as alterações mais influentes observadas.
A abordagem funciona com inteiros, reais e restrições cruzadas, sem
dependências externas. O relatório separa seis perdas ponderáveis. A menor
pontuação é melhor. A análise combina desvio dos marcos, taxas de conclusão,
dispersão entre duplas, derrotas e chefes, farm e estagnação, fluxo de moedas,
energia, melhorias, diversidade de build e distância da configuração original.
Sobrevivência ainda é uma aproximação pelas derrotas e não uma medição de HP
remanescente. O relatório mantém tempo ativo, dispersão e intervalo binomial
de Wilson. Coortes pequenas aumentam a incerteza. A busca descarta
configurações inválidas e evita refinar as dominadas. Com mais de uma repetição
por célula, ela pode interromper um candidato quando nem o melhor resultado
matematicamente possível dos jogadores restantes supera a nota já observada.

Os candidatos compartilham as seeds de busca. A validação repete a comparação
com seeds disjuntas e protege ritmo, duplas, economia e diversidade usando
tolerância. O vencedor precisa superar o original nas duas amostras.
Um lote pequeno serve para verificar o fluxo; para decisões de produção,
aumente `repeats` e os orçamentos de tempo e de simulações. Cada candidato
usa o mesmo conjunto equilibrado de duplas dentro dos perfis habilitados.

Cada experimento grava `checkpoint.json`, coortes completas, `REPORT.md`,
`frontier.json` e `progression.svg` na pasta escolhida. Use uma pasta por
experimento e uma execução ativa por pasta. O checkpoint permite retomar com
a mesma configuração e a mesma revisão das fontes. O limite de tempo é por
execução. O orçamento de simulações inclui jogadores avaliados nos candidatos
eliminados cedo e as duas coortes de validação. Tentativas interrompidas ficam
contabilizadas à parte e a
coorte incompleta é refeita na retomada. Na CLI, criar `stop.request` na
pasta solicita interrupção cooperativa. Remova esse arquivo antes de
retomar pela CLI. No dashboard, Executar / Retomar faz essa liberação.

## Exportação e aplicação

A exportação exige validação aprovada com seeds reservadas. O patch altera
somente valores numéricos registrados nas origens verificadas.

```powershell
python -B -m tools.balance_optimizer export work/my-experiment work/approved.patch
git apply --stat work/approved.patch
python -B -m tools.balance_optimizer apply work/my-experiment work/approved.patch --approve SHA256_EXIBIDO
```

Revise o conteúdo antes de aprovar. A aplicação checa SHA-256, candidato,
fontes, branch e ausência de alterações locais nos alvos. Também executa
`git apply --check` antes da aplicação. O resultado fica como alteração
local na branch experimental para inspeção e testes de gameplay.

## Fidelidade

Regras reais de progressão para futuras versões do simulador estão registradas em [contrato de progressão](TECHNICAL/PROGRESSION_SIMULATOR_CONTRACT.md): campanhas Normal/Difícil/Extremo independentes, desbloqueio sequencial, primeira conclusão por dificuldade, recrutamento de heróis e recibos de recompensas. A Etapa 1 não executou busca nem alterou parâmetros do Balance Optimizer. A integração dessas regras no simulador deverá ser uma tarefa separada e validada, antes de usar seus resultados para decisões de balanceamento.

Base de combate: `independent_balance_audit.py`, com fórmulas, estado
entre ondas, recompensas por morte, farm real e três dificuldades.
O rodízio de alvos atravessa ondas dentro da fase. A ativa escolhida como
manual ganhou agendamento próprio, com tempo de reação modelado e sem
consumir automaticamente o ataque básico. As outras ativas seguem sua
recarga e o timer normal. Ainda há diferenças frente ao motor de produção
em empates de eventos, transições de alcance/recovery melee, temporização
de haste/lentidão, regeneração fracionária e períodos offline. A política
equipa as primeiras habilidades após criar a conta, enquanto a conta nova
do jogo inicia com os slots vazios. O evento de interação do jogador,
as escolhas de loadout e a duração dos menus são modelados. Seeds não são
comparáveis ação a ação com Godot.

Os testes focados ficam em `tests/test_independent_fidelity.py` e
`tests/test_balance_optimizer.py`. O teste de rota verifica as 120
transições com combates controlados. O teste integrado usa combate independente
e avalia seeds de busca, seeds reservadas, relatórios, validação, patch e
retomada.

## Execução de verificação anterior

O exemplo Regular processou 60 contas de 45 dias. Foram 40 avaliações
de busca, incluindo o original, e 20 contas com seeds reservadas, divididas
entre o original e o candidato final. A nota na busca caiu de 30,31 para
8,19. A nota reservada caiu 25,41 pontos, dentro dos limites de regressão.
O candidato propõe somente `curve.phase: 0.060000 → 0.032437`.

| Dia | Meta global | Mediana original | Mediana candidata | Taxa candidata no marco |
|---:|---:|---:|---:|---:|
| 1 | 10 | 17 | 23,5 | 100% |
| 7 | 40 | 28 | 39 | 30% |
| 20 | 80 | 39 | 78 | 40% |
| 30 | 100 | 67,5 | 79 | 40% |
| 45 | 120 | 76 | 92,5 | 0% |

O candidato melhora a pontuação agregada e ainda deixa o começo rápido
demais e o Extremo atrás das metas. A coorte reservada tem dez contas por
configuração, insuficientes para aprovar o balanceamento definitivo.
O patch foi exportado na pasta `work/balance-optimizer-v1-validation`
e verificado com `git apply --check`. O experimento foi retomado na mesma
pasta e reutilizou as 60 avaliações. Nenhum ajuste foi aplicado ao jogo.
