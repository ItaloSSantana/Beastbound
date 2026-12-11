# Combate

## Efeitos temporários em desenvolvimento

O combatente possui um registro de efeitos com origem, potência, duração limitada a 10 segundos, resistência e até três aplicações. A duração avança apenas durante combate não pausado. Atordoamento e congelamento impedem ataques e deslocamento; enraizamento impede deslocamento; lentidão reduz velocidade de movimento e ataque; cegueira reduz precisão; maldição reduz ataque e defesa. Sangramento e queimadura emitem pulsos a cada segundo: sangramento considera armadura e queimadura considera resistência a fogo; derrotas seguem o mesmo tratamento de recompensa de ataques. Silêncio impede habilidades. Impacto sísmico pode aplicar lentidão. O sistema ainda exige validação integrada e balanceamento.

## Habilidades em desenvolvimento

Golpe brutal, Impacto sísmico e Investida bestial usam o resolvedor central de dano e recargas provisórias de 8, 12 e 9 segundos. Habilidades selecionadas são automáticas por padrão; o botão na árvore alterna para modo manual, acionado pelo slot de combate. O Impacto sísmico atinge todos os alvos vivos e tem 50% de chance básica de lentidão por dois segundos, sujeita à resistência. Habilidades passivas não estão integradas e esses valores não foram balanceados.

Simulações provisórias usam o combate real em modo headless, velocidade 4× e 60 quadros fixos, dez pares e duas sementes. Com a curva intermediária, equipes sem equipamentos terminaram entre 1-7 e 1-10; algumas com Bramor venceram 1-10. A rodada extrema mais recente completou 40 execuções sem timeout; a normal mais recente foi interrompida a pedido do usuário. Equipamentos são fornecidos desde o início apenas nas rodadas de comparação, e habilidades ainda não são incluídas. Esses resultados não comprovam a curva final desejada.

As posições originais dos nós de personagens e sprites são mantidas por instância visual durante a jornada. Antes desta correção, cada reinício recapturava a posição já deslocada pela caminhada, acumulando avanço até que o personagem e sua barra saíssem da área de combate. O teste `test_hero_visual_lifecycle.gd` verifica repetidas transições e reinícios, visibilidade, posição, escala e transparência.

Após a correção, `test_global_combat.gd` foi executado integralmente no Godot 4.7.2 em modo headless, com limite de 180 segundos: terminou com código 0 e resumo de zero falhas. Cobriu navegação, continuidade das ondas, recompensas, pausa, repetição, derrota e mudança de equipe.

## Responsabilidade e fluxo

GameManager (scripts/combat/combat_manager.gd) é o Autoload e autoridade da simulação. Controla estados, timers, pausa, repetição, ataques, derrotas e fim de batalha. WaveManager agenda e conclui ondas; EnemyCatalog monta inimigos; CombatBalance calcula composições e atributos; CombatantData contém regras de unidades e habilidades especiais. Presenter, jornada visual e UI refletem o estado sem criar outra simulação.

A troca entre Aventura, Mapa, Heróis e Equipamentos não destrói o Autoload. Se o combate não estiver pausado, ele pode continuar durante a navegação. Ao retornar à Aventura, o presenter sincroniza a apresentação a partir do GameManager.

## Ondas, inimigos e chefe

O total de ondas é escolhido pela posição da fase no capítulo: 10, 10, 10, 12, 12, 12, 15, 15, 15 e 1. CombatBalance também define papéis e escala atributos conforme capítulo, fase, onda e dificuldade.

A fase 10 de cada capítulo contém uma única onda, exclusivamente com o chefe do capítulo. O catálogo de inimigos define esses chefes e CombatantData implementa habilidades especiais. A conclusão de ondas alimenta o fluxo de recompensas e a progressão do Mapa.

## Dificuldade

Normal, Difícil e Extremo têm configurações/modificadores no código de balanceamento. Normal está disponível por padrão. Difícil e Extremo começam bloqueadas; embora exista a função MapProgression.unlock_difficulty, não foi encontrado um fluxo ativo do jogo que a invoque. Portanto, seus modificadores estão implementados, mas não são acessíveis pelo fluxo padrão observado.

## Pausa e repetição

O componente CombatControlBar em scenes/combat/combat_control_bar.tscn apresenta o estado global e conecta botões independentes ao GameManager.

- PAUSE alterna execução/pausa e muda a apresentação entre PAUSE/ícone de pausa e RETOMAR/ícone de reprodução.
- REPETIR alterna a repetição da batalha e mostra o estado persistente REPETIR - ON, mantendo o ícone de loop visível nos dois estados.
- Os botões usam sinais nativos independentes para pressão e ação. A microanimação retorna à escala original ao soltar.

A apresentação da jornada é descrita em [Exploração](EXPLORATION.md); detalhes de feedback estão em [Microanimações](MICROANIMATIONS.md).

## Equipe e recompensas

A equipe de até dois heróis vem de HeroRoster. RewardManager recebe derrotas, agrega recompensas por onda, evita duplicações e distribui XP ao final da onda. Fórmulas e limitações estão em [Recompensas e XP](REWARDS_AND_XP.md).

## Arquivos principais

- scripts/combat/combat_manager.gd — estados e ciclo de batalha.
- scripts/combat/wave_manager.gd — ciclo das ondas.
- scripts/combat/combat_balance.gd — contagens, papéis, atributos e modificadores.
- scripts/combat/enemy_catalog.gd — inimigos e chefes.
- scripts/combat/combatant_data.gd — combate e habilidades.
- scripts/combat/combat_scene_presenter.gd, scripts/combat/combat_ui.gd — apresentação.
- scripts/combat/combat_control_bar.gd — controles da barra.

Testes relacionados e limites de cobertura estão em [Testes](../TECHNICAL/TESTING.md).

### Repositório

Os testes podem gerar artefatos temporários em `res://work`; esse diretório não é recurso de runtime e permanece fora do versionamento. A consolidação de assets não altera regras de combate.

## Fluxo contínuo experimental

Derrota com equipe ativa reinicia a mesma fase independentemente de REPETIR. Vitória com REPETIR ligado mantém a fase; desligado avança à fase seguinte disponível, inclusive entre capítulos, preservando a dificuldade. Sem próxima fase disponível, repete a atual. O GameManager mantém a autoridade e emite phase_completed_notice; a UI apresenta aviso temporário sem bloquear entrada. Recompensas já registradas são preservadas. O caso de equipe vazia permanece terminal para evitar reinício infinito.

O teste test_global_combat.gd foi atualizado para o novo contrato. A execução anterior citada neste documento é histórica e não valida estas mudanças. Validação Godot e Android pendentes.


## Core recovery — provisional tuning

The recovery branch centralizes encounter generation in combat_balance.gd. Chapter and phase factors are 1 + 0.25*(chapter-1) and 1 + 0.06*(phase-1). Difficulty factors are 1.0, 1.35 and 1.8. HP wave growth is 1.2% capped at 24%; attack growth is 0.8% capped at 16%. Encounters contain one to three enemies. R2: chapter bosses occupy the only encounter of phase 10. Boss artwork uses temporary slime views. Boss rewards are provisional coins and XP only. The new test_combat_balance.gd checks encounter generation, unique IDs, reward definitions and scaling. Runtime and visual regression remain pending; this document does not certify the implementation.

R2: chapter-final hero XP on victory is 294/309/324/344, including 264 XP formerly granted by the 19 ordinary waves. No new currency reward or energy change. The boss itself must be defeated to receive this XP.
