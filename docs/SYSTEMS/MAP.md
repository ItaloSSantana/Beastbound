# Mapa e campanha

## Estado implementado

A tela do Mapa apresenta quatro capítulos com dez fases cada e permite selecionar fases, consultar estados e escolher dificuldade. MapController liga a apresentação às regras de MapProgression; o combate continua sob a autoridade única de GameManager. Cada dificuldade tem sua própria campanha.

Em uma instalação sem dados salvos, Normal começa em 1-1 e sem fases concluídas. Difícil e Extremo estão bloqueados e cada um terá o próprio cursor 1-1 ao ser liberado. MapProgression persiste estados por dificuldade, seleção ativa, fases e capítulos concluídos/liberados, recompensas inéditas marcadas e modais de marco ainda não apresentados em `user://map_progression.cfg`.

A conclusão da fase atual avança linearmente. Concluir a fase 10 libera o capítulo seguinte. Fases bloqueadas podem ser consultadas no painel, mas não iniciadas. Fases atuais e concluídas podem ser iniciadas/revisitadas, conforme as validações de MapProgression.

## Capítulos, ondas e chefes

map_data.gd define quatro capítulos e chapter_data.gd cria dez fases para cada um. O total de ondas por posição da fase é configurado em CombatBalance.PHASE_WAVE_COUNTS:

| Posição da fase no capítulo | Ondas |
| --- | ---: |
| 1–3 | 10 cada |
| 4–6 | 12 cada |
| 7–9 | 15 cada |
| 10 | 20 |

A fase 10 de cada capítulo gera o chefe correspondente na última onda. Chefes têm dados e habilidades especiais em EnemyCatalog e CombatantData; o marcador de chefe no mapa acompanha essa estrutura de combate. Composição e atributos de inimigos também variam conforme fase, capítulo, onda e dificuldade.

## Dificuldades

Normal está disponível por padrão. A conclusão de 4-10 libera Difícil; concluir 4-10 em Difícil libera Extremo. Cada uma inicia em 1-1 e mantém conclusão, capítulo aberto e cursor separados. Retornar a dificuldade anterior e repetir fases concluídas não apaga o cursor de uma campanha. Dificuldade ativa, seleção no mapa e dificuldade passada ao combate são validadas em conjunto; MapProgression é a autoridade do progresso e GameManager é a autoridade da batalha. O seletor informa progresso e requisito para opções bloqueadas.

As fases 1-3, 1-5 e 1-7 em Normal recrutam Serenna, Bramor e Dastan, respectivamente, somente na primeira conclusão. Consulte [Recrutamento](RECRUITMENT.md) e [Progressão](PROGRESSION.md).

O modal de desbloqueio e o encerramento de campanha têm uma fila persistente no MapProgression. A escolha de farm reinicia na última fase concluída da dificuldade selecionada; iniciar a nova dificuldade começa em seu cursor 1-1. A conclusão do Extremo apresenta o encerramento da campanha atualmente disponível, sem endgame adicional.

## Fluxo e limites

O caminho principal é Aventura → Mapa → selecionar fase → confirmação (se houver combate ativo) → Aventura. A troca de cena não substitui GameManager; a batalha segue ativa enquanto a tela de Mapa está aberta. Ao escolher outra fase durante combate, MapController pede confirmação antes de reiniciar a simulação. GameManager.start_phase também protege a substituição sem confirmação.

O mapa não implementa carteira de cristais nem progresso global do Domador. Os dados de capítulo/fase e o combate têm integração; requisitos e balanceamento são tabelas locais, sem sistema externo de conteúdo.

## Apresentação

scenes/map/Map.tscn é uma interface editável em nós Godot, derivada da referência local de Mapa. A cena usa os assets em map_assets/ e a tipografia Nunito/Exo 2 disponível no projeto. A trilha específica exportada existe para o capítulo 1; os capítulos seguintes têm dados e biomas, mas não rotas ilustradas próprias.

O botão MAPA da Aventura navega para essa cena e mantém a composição e os assets locais em revision_assets/adventure/. A Safe Area é aplicada pelo Mapa em dispositivos Android.

A barra inferior inclui destinos reais para Aventura, Heróis e Equipamentos. Missões e Loja aparecem visualmente, mas não têm rota funcional no SceneNavigation.

## Arquivos e testes relacionados

- scripts/map/map_data.gd — catálogo e criação de capítulos.
- scripts/map/chapter_data.gd, scripts/map/phase_data.gd — dados de capítulos/fases, ondas e marcador de chefe.
- scripts/map/map_progression.gd — estados por dificuldade, migração v1/v2, filas de marcos, complete_phase, unlock_difficulty, select_difficulty.
- scripts/ui/progression_event_overlay.gd — apresentações enfileiradas de recrutamento, dificuldade e conclusão.
- scripts/heroes/recruitment_catalog.gd e scripts/heroes/hero_roster.gd — requisitos e elegibilidade de recrutamento.
- scripts/rewards/campaign_reward_catalog.gd e scripts/rewards/reward_manager.gd — catálogo e recibos idempotentes das recompensas adicionais de campanha.
- scripts/map/map_controller.gd — seleção, painel e confirmação para iniciar fase.
- scripts/map/difficulty_selector.gd — seleção de opções disponíveis.
- scripts/combat/combat_balance.gd, scripts/combat/enemy_catalog.gd — ondas, modificadores e chefes.
- scenes/map/Map.tscn — hierarquia visual da tela.
- tests/test_map_progression.gd, tests/test_map_integration.gd, tests/test_difficulty_progression.gd, tests/test_campaign_ui_integration.gd, tests/test_campaign_reward_integration.gd, tests/test_combat_balance.gd e tests/test_global_combat.gd.

Consulte ../TECHNICAL/TESTING.md para escopo e comandos dos testes.
