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

## Controles de combate

Execute a verificação dedicada da barra com:

    godot --headless --path . --script res://tests/test_combat_control_bar_feedback.gd

O teste percorre PAUSE, RETOMAR, REPETIR ligado e desligado; verifica a escala durante e após o toque, o destaque persistente, os ícones, o texto `REPETIR - ON` e seu encaixe no botão. Em execução com renderer gráfico, também salva capturas dos estados em `work/combat_control_bar_*.png`; no modo headless, as verificações de estado e escala continuam ativas e as capturas são ignoradas.

Validado com Godot 4.7.2: o teste dedicado terminou com zero falhas nos modos headless e gráfico; `tests/test_map_integration.gd` terminou com zero falhas em modo headless. As capturas gráficas dos estados da barra foram revisadas.
