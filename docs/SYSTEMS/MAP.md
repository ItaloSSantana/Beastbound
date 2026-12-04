# Mapa e campanha

## Estado implementado

A tela do Mapa apresenta quatro capítulos com dez fases cada e permite selecionar fases, consultar estados e escolher dificuldade. MapController liga a apresentação às regras de MapProgression; o combate continua sob a autoridade única de GameManager.

Em uma instalação sem dados salvos, a campanha começa em 1-1, sem fases concluídas. MapProgression persiste capítulo, fase atual, fases concluídas, capítulos liberados e dificuldade por fase em `user://map_progression.cfg`. O estado inicial pode diferir quando esse arquivo já contém progresso.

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

Normal está disponível por padrão. Difícil e Extremo têm modificadores de combate codificados em CombatBalance, porém começam bloqueadas. O código contém a API unlock_difficulty, mas não foi encontrado um fluxo ativo do jogo que a chame. Assim, os modificadores existem, mas não são acessíveis pelo fluxo normal observado. A escolha disponível é guardada por fase junto ao progresso local.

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
- scripts/map/map_progression.gd — _load_progress, _save_progress, complete_phase, unlock_difficulty, select_difficulty.
- scripts/map/map_controller.gd — seleção, painel e confirmação para iniciar fase.
- scripts/map/difficulty_selector.gd — seleção de opções disponíveis.
- scripts/combat/combat_balance.gd, scripts/combat/enemy_catalog.gd — ondas, modificadores e chefes.
- scenes/map/Map.tscn — hierarquia visual da tela.
- tests/test_map_progression.gd, tests/test_map_integration.gd, tests/test_combat_balance.gd e tests/test_global_combat.gd.

Consulte ../TECHNICAL/TESTING.md para escopo e comandos dos testes.