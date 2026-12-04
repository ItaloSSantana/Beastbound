# Interface e navegação

## Cenas

- Aventura — Gameplay_Mobile_1080x1920.tscn.
- Mapa — scenes/map/Map.tscn.
- Heróis — Heroes.tscn.
- Equipamentos — Equipment.tscn.
- Inventário expandido — InventoryExpanded.tscn.

## Rotas implementadas

SceneNavigation liga Aventura, Heróis e Equipamentos. O botão MAPA da Aventura abre scenes/map/Map.tscn; a navegação do Mapa permite voltar à Aventura. Abas de Missões e Loja aparecem na composição, mas não têm destino funcional configurado.

A troca de cena muda a apresentação. Os Autoloads continuam vivos, então o combate e a campanha permanecem no estado global correspondente. A batalha em andamento pode continuar enquanto o jogador está no Mapa ou em outra tela, salvo se estiver pausada.

## Safe Area e feedback

scripts/ui/ui_safe_area.gd aplica insets de Safe Area no Android. A cena da Aventura, Heróis e Mapa usam o mecanismo; Equipamentos e Inventário expandido não o referenciam.

Os controles de combate e os botões de navegação têm feedback visual implementado. Os elementos dos slots de habilidade fornecem pressão visual, mas não ativam habilidades. Veja [Microanimações](MICROANIMATIONS.md) e [Combate](COMBAT.md).