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

O teste injeta eventos `InputEventMouseButton` e `InputEventScreenTouch` pelo viewport, percorrendo o roteamento nativo dos botões PAUSE e REPETIR. Ele verifica a escala durante e após a pressão, as ações independentes, o destaque persistente, os ícones, o texto `REPETIR - ON` e seu encaixe no botão. Em execução com renderer gráfico, também salva capturas dos estados em `work/combat_control_bar_*.png`; no modo headless, as verificações de entrada e estado continuam ativas e as capturas são ignoradas.

O hit-test manual anterior mascarava o problema porque o teste chamava seu método interno diretamente e não exercitava a entrega real de eventos aos controles. O teste agora usa eventos no viewport, verificando a ativação dos sinais dos próprios botões.

Validado com Godot 4.7.2: o teste dedicado terminou com zero falhas nos modos headless e gráfico; `tests/test_map_integration.gd` terminou com zero falhas em modo headless. As capturas de pausa e repetição ativa foram revisadas.
