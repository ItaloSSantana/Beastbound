# Testes automatizados

Os scripts em `tests/` são testes direcionados do projeto. Para executar um, use Godot 4.7.2 e o comando indicado abaixo a partir da raiz do projeto. A integração do Inventário usa `test_inventory_integration.gd` para validar a tela oficial `Equipment.tscn`, drops, pilhas, filtros, seleção, bloqueios, confirmação de descarte e navegação repetida. O teste não usa `InventoryExpanded.tscn` como interface oficial.

## Testes existentes

| Script | Escopo indicado pelo teste |
| --- | --- |
| `test_global_combat.gd` | Estado global do combate, drops e continuidade ao trocar para a tela oficial de Inventário. |
| `test_map_integration.gd` | Integração entre Mapa, Aventura, batalha ativa e progressão. |
| `test_map_progression.gd` | Catálogo e estado de capítulos/fases/dificuldade, incluindo progresso salvo. |
| `test_combat_balance.gd` | Contagem/composição de ondas, modificadores, inimigos e chefes. |
| `test_rewards.gd` / `test_rewards_integration.gd` | Cálculo e integração das recompensas. |
| `test_inventory_integration.gd` | Drops, armazenamento, apresentação, ações e rotas da tela oficial de Inventário. |
| `test_equipment_finish.gd` | Inventário oficial, itens reais, seleção, navegação e microanimações; confirma que Equipar permanece desativado. A antiga grade compacta e seus dados demonstrativos deixaram de integrar a tela oficial. |
| `test_combat_control_bar_feedback.gd` | Estados e feedback de PAUSE/REPETIR/MAPA. |
| `test_enemy_formation_ui.gd` | Apresentação/formação de inimigos. |

## Comandos

    godot --headless --path . --script res://tests/test_global_combat.gd
    godot --headless --path . --script res://tests/test_map_integration.gd
    godot --headless --path . --script res://tests/test_map_progression.gd
    godot --headless --path . --script res://tests/test_combat_balance.gd
    godot --headless --path . --script res://tests/test_rewards.gd
    godot --headless --path . --script res://tests/test_rewards_integration.gd
    godot --headless --path . --script res://tests/test_inventory_integration.gd
    godot --headless --path . --script res://tests/test_equipment_finish.gd
    godot --headless --path . --script res://tests/test_combat_control_bar_feedback.gd
    godot --headless --path . --script res://tests/test_enemy_formation_ui.gd

Para a integração de Inventário, os testes mais relevantes são `test_inventory_integration.gd`, `test_rewards.gd` e `test_global_combat.gd`. A lista de comandos não implica que todos os testes tenham sido executados.

## Validação da integração de Inventário — 2026-12-04

Executados no Godot 4.7.2 em modo headless:

- `test_inventory_integration.gd` — passou, 0 falhas. Cobriu drops determinísticos, pilhas, anti-duplicação, ícones e quantidades, filtros, seleção simples e múltipla, bloqueio, descarte com cancelar/confirmar, navegação Inventário ↔ Heróis ↔ Aventura, sinais únicos e dados mantidos durante as trocas.
- `test_rewards.gd` — passou, 0 falhas. Confirmou que probabilidades, quantidades, moedas, XP e prevenção de duplicidade continuam válidos.
- `test_global_combat.gd` — passou, 0 falhas. Confirmou que o combate e o Inventário permanecem consistentes ao trocar de telas.

Não foi feita validação física em Android/touchscreen nem uma revisão visual manual completa do modal no aparelho. A interação com o `ScrollContainer` permanece baseada no controle nativo do Godot e no indicador customizado existente. O catálogo contém atualmente apenas dois IDs de item, então o conteúdo não transborda o viewport e a rolagem de uma lista longa ainda não foi exercitada.
