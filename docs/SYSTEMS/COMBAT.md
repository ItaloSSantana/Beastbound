# Combate

## Objetivo e escopo

Executar o combate automático em sessão e publicar estado suficiente para UI e recompensas. Implementação principal: `scripts/combat/combat_manager.gd`; ondas em `wave_manager.gd`; unidade em `combatant_data.gd`; apresentação em `combat_scene_presenter.gd` e `combat_ui.gd`.

## Funcionamento

`GameManager` é Autoload

## Controles da Aventura

`scenes/combat/combat_control_bar.tscn` instancia o componente `CombatControlBar` em `Gameplay_Mobile_1080x1920.tscn`. Seu script, `scripts/combat/combat_control_bar.gd`, apresenta os estados globais recebidos por `combat_ui.gd` e `combat_scene_presenter.gd` e conecta a interação dos dois botões ao `GameManager`.

- PAUSE mostra `PAUSE` e o ícone de pausa durante o combate. Quando `GameManager` informa uma pausa, o controle mostra `RETOMAR`, troca para o ícone de reprodução e mantém o fundo de destaque visível. Ao retomar, volta ao estado normal.
- REPETIR mantém o ícone de loop nos dois estados. Quando ativa, exibe `REPETIR - ON`, muda a cor do conteúdo e mantém o fundo de destaque visível; quando desativa, restaura o texto e as cores originais.
- PAUSE e REPETIR são nós `Button` independentes. Seus sinais nativos `button_down`, `button_up` e `pressed` iniciam a microanimação e alternam somente a ação correspondente no `GameManager`.
- Os dois controles usam a escala curta de pressão descrita em [Microanimações](MICROANIMATIONS.md). A escala retorna a `1,0` ao soltar; ela não representa um tamanho permanente.

Os botões recebem mouse e toque pelo roteamento nativo de interface do Godot. Isso evita depender do hit-test manual central de `scripts/ui_microanimations.gd`, que não encaminhava de forma confiável o clique real até esses controles. O componente apenas solicita ao `GameManager` que alterne pausa ou repetição; as regras de combate permanecem no gerenciador.
