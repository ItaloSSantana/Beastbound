# Microanimações

## Implementação

O feedback de pressão é feito por tweens curtos com transição quadrática e easing de saída. `scripts/ui_microanimations.gd` usa escala `0,96` nos botões comuns. Na barra de combate, `CombatControlBar` usa escala `0,93` durante a pressão (`0,07 s`); ao soltar, retorna à escala original em `0,13 s`.

PAUSE e REPETIR são botões nativos independentes. `button_down` e `button_up` iniciam `CombatControlBar.animate_button_scale`, que mantém pivô central e interrompe um tween anterior do mesmo botão antes de iniciar o próximo. `pressed` alterna apenas a ação correspondente. Isso permite pressionar e soltar sem deixar escala residual. O destaque persistente de pausa ou repetição é separado da escala de pressão e reflete o estado publicado pelo `GameManager`.

Os botões nativos recebem mouse e toque pelo roteamento de interface do Godot. Os demais elementos customizados continuam usando o hit-test de `scripts/ui_microanimations.gd`. O teste da barra injeta eventos reais de botão no viewport para cobrir o fluxo de entrada da interface, em vez de chamar diretamente o método interno de hit-test.
