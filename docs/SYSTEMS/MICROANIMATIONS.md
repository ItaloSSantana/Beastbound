# Microanimações

## Implementação

ui_microanimations.gd aplica tweens curtos aos alvos de interface registrados, com escala 0,96 nos botões comuns. PressFeedback oferece feedback visual para os elementos que o utilizam. Os controles PAUSE e REPETIR da barra de combate usam escala 0,93 durante a pressão por 0,07 s e retornam em 0,13 s.

PAUSE e REPETIR são botões nativos independentes. button_down e button_up acionam a escala de pressão em CombatControlBar; pressed alterna a ação correspondente. Um tween anterior no mesmo botão é interrompido e a escala volta a 1,0. O destaque persistente de pausa/repetição é separado do feedback temporário de pressão.

O botão MAPA também tem feedback de pressão sobre sua composição. Abas implementadas recebem o feedback correspondente do controlador de microanimações.

Na tela de Inventário exportada em `Equipment.tscn`, `inventory_visual_feedback.gd` usa `PressFeedback` para reduzir brevemente a escala dos cartões e controles registrados. A seleção mantém o contorno do cartão escolhido e atualiza os detalhes; limpar a seleção remove esse destaque. O checkbox superior troca entre os SVGs vazio e marcado sem alterar dados ou ações. O indicador customizado de rolagem acompanha o deslocamento da grade.

## Limite funcional

Os slots visuais de habilidade podem encolher ao toque para confirmar a interação, mas esse feedback não ativa habilidade nem envia uma ação de combate. Interação visual não significa função de gameplay.

Consulte [Combate](COMBAT.md) para o componente e [Interface e navegação](UI_AND_NAVIGATION.md) para rotas.
