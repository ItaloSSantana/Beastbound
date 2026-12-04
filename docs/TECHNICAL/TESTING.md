# Testes automatizados

Os scripts em `tests/` são testes direcionados do projeto. Para executar um, use a versão Godot 4.7.2 e o comando indicado abaixo a partir da raiz do projeto. Esta auditoria documental não executou testes do jogo; resultados registrados de execuções anteriores não são uma validação nova.

## Testes existentes

| Script | Escopo indicado pelo teste |
| --- | --- |
| `test_global_combat.gd` | Estado global do combate, navegação e reconstrução da apresentação. |
| `test_map_integration.gd` | Integração entre Mapa, Aventura, batalha ativa e progressão. |
| `test_map_progression.gd` | Catálogo e estado de capítulos/fases/dificuldade, incluindo leitura do progresso salvo. |
| `test_combat_balance.gd` | Contagem/composição de ondas, modificadores, inimigos e chefes. |
| `test_rewards.gd` / `test_rewards_integration.gd` | Cálculo e integração das recompensas. |
| `test_inventory_integration.gd` | Fluxos de inventário. |
| `test_equipment_finish.gd` | Composição/integração visual da oficina e navegação; não implementa equipamento de itens. |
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

O teste da barra também pode ser executado com renderer gráfico para salvar capturas em `work/`. Confirme no relatório da execução quais testes realmente rodaram; não infira aprovação a partir desta lista.