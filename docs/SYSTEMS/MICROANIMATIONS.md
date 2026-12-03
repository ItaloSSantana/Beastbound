# Microanimações

## Implementação

O feedback de pressão é feito por tweens curtos com transição quadrática e easing de saída. `scripts/ui_microanimations.gd` usa escala `0,96` nos botões comuns e `0,93` na barra de combate durante a pressão (`0,07 s`); ao soltar, retorna à escala original em `0,13 s`.

Na barra de combate, a animação passa por `CombatControlBar.animate_button_scale`, que mantém pivô central e interrompe um tween anterior do mesmo botão antes de iniciar o próximo. Isso permite pressionar e soltar sem deixar escala residual. O destaque persistente de pausa ou repetição é separado da escala de pressão e reflete o estado publicado pelo `GameManager`.

O caminho de interação é compartilhado por toque e mouse. Ao perder o foco da janela, os controles pressionados são liberados e voltam suavemente à escala normal.
