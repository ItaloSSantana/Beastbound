# Combate

## Objetivo e escopo

Executar o combate automático em sessão e publicar estado suficiente para UI e recompensas. Implementação principal: `scripts/combat/combat_manager.gd`; ondas em `wave_manager.gd`; unidade em `combatant_data.gd`; apresentação em `combat_scene_presenter.gd` e `combat_ui.gd`.

## Funcionamento

`GameManager` é Autoload

## Controles da Aventura

`scenes/combat/combat_control_bar.tscn` instancia o componente `CombatControlBar` em `Gameplay_Mobile_1080x1920.tscn`. Seu script, `scripts/combat/combat_control_bar.gd`, cuida apenas da apresentação dos estados globais recebidos por `combat_ui.gd` e `combat_scene_presenter.gd`.

- PAUSE mostra `PAUSE` e o ícone de pausa durante o combate. Quando `GameManager` informa uma pausa, o controle mostra `RETOMAR`, troca para o ícone de reprodução e mantém o fundo de destaque visível. Ao retomar, volta ao estado normal.
- REPETIR mantém o ícone de loop nos dois estados. Quando ativa, exibe `REPETIR - ON`, muda a cor do conteúdo e mantém o fundo de destaque visível; quando desativa, restaura o texto e as cores originais.
- Os dois controles usam a escala curta de pressão descrita em [Microanimações](MICROANIMATIONS.md). A escala retorna a `1,0` ao soltar; ela não representa um tamanho permanente.

O componente não altera regras de combate, pausa ou repetição: a entrada continua roteada por `scripts/ui_microanimations.gd`, que chama `GameManager` para executar as ações.
