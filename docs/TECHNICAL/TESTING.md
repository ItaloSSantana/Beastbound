# Testes automatizados

## Formato

Os testes em `tests/` são scripts independentes `SceneTree` com `_init()` que agenda `_run()`

## Mapa e regressão

Validados com Godot 4.7.2 headless:

    godot --headless --path . --script res://tests/test_map_progression.gd
    godot --headless --path . --script res://tests/test_map_integration.gd
    godot --headless --path . --script res://tests/test_global_combat.gd
    godot --headless --path . --script res://tests/test_rewards.gd
    godot --headless --path . --script res://tests/test_rewards_integration.gd
    godot --headless --path . --script res://tests/test_inventory_integration.gd
    godot --headless --path . --script res://tests/test_equipment_finish.gd

Os sete scripts terminaram com zero falhas. test_map_integration.gd também verifica que a onda avança sem pausa enquanto o mapa está aberto e que a confirmação cancelável protege a batalha ao trocar de fase.
