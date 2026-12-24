# Conquistas e objetivos permanentes

## Dados e progresso

`PermanentGoalDefinition` é o recurso de dados para uma conquista ou objetivo permanente. `PermanentGoalCatalog` carrega `.tres` de `resources/achievements/` e `resources/long_term_objectives/`; adicionar uma definição não exige alterar o manager. Cada recurso declara ID, título, descrição, categoria, tipo, segredo, pré-requisitos, marcos e recompensas opcionais. Recompensas ficam vazias até aprovação de game design.

`PermanentProgressManager` soma apenas deltas positivos recebidos por `record_event(event_id, metric_deltas)`, preserva recibos idempotentes, calcula marcos, timestamps, pré-requisitos e progresso do próximo nível. Eventos repetidos são aceitos como duplicatas sem somar progresso. Consultas individuais e listas ocultam título, descrição e requisito de objetivos secretos até a conclusão. Saves antigos começam sem progresso estimado; não são reconstruídas estatísticas que não existiam.

O catálogo inicial contém 15 conquistas em Campanha, Combate, Heróis, Equipamentos, Ferreiro e Afinidade, e três objetivos permanentes para regiões, operações de forja e coleção do Bestiário. Os valores de marcos são provisórios e configuráveis nos Resources. Os IDs das métricas correspondem a totais observados, como `phases_won`, `bosses_defeated`, `heroes_recruited`, `talents_invested`, `equipment_rarity_N`, `forge_operations`, `bonds_developed` e `bestiary_entries_discovered`.

## Eventos e interface

`Stage6EventBridge` usa sinais autoritativos de `RewardManager`, `HeroRoster`, `BondManager`, `BestiaryManager`, `MapProgression` e `GameManager`. Baselines capturadas no arranque evitam tratar inventário, equipe e talentos antigos como novas aquisições. Recibos de recompensa/fase impedem repetição; evento que não persiste é enfileirado para retry. As telas de Conquistas e Objetivos são atalhos do Perfil, sem uma nova aba. Uma conclusão apresenta notificação discreta no shell, sem abrir modal nem parar combate.

Na revisão visual de 24/12/2026, os overlays de Conquistas e Objetivos passaram a usar hierarquia compacta de título/subtítulo, resumo, filtro e cartões de progresso compatíveis com os frames Figma. Nenhuma métrica, definição, recompensa ou evento foi alterado.

## Persistência e limites

O save `user://permanent_progress.cfg` v1 contém métricas, marcos concluídos e recibos de eventos. O `SaveManager` inclui o arquivo no backup e recovery. Não existem recompensas econômicas aprovadas, sincronização de servidor, conversão de missões ou preenchimento retroativo. A lista inicial é conteúdo provisório, extensível por Resources.

Teste focado: `tests/test_permanent_goals.gd` (53 checks) e integração de eventos em `tests/test_stage6_event_integration.gd`.
