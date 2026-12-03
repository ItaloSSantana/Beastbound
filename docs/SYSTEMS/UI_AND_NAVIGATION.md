# Interface e navegação

## Cenas de interface

- Aventura: `Gameplay_Mobile_1080x1920.tscn`.
- Heróis: `Heroes.tscn`.
- Equipamentos: `Equipment.tscn`.
- Inventário expandido: `InventoryExpanded.tscn`

## Rota de Mapa (adicionada em 2026-12-03)

A cena scenes/map/Map.tscn abre pelo botão Botao_Mapa na Aventura e volta pelas abas da navegação inferior. A cena reaproveita scene_navigation.gd, Safe Area e PressFeedback. Navegar só troca a apresentação; o Autoload GameManager mantém a batalha e suas recompensas. Iniciar uma fase diferente exige confirmação explícita. Veja SYSTEMS/MAP.md.
