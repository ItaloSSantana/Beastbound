# Cenas e nós

| Cena | Papel observado | Integrações principais |
| --- | --- | --- |
| `Gameplay_Mobile_1080x1920.tscn` | Aventura, arena e apresentação do combate | `combat_scene_presenter.gd`, `combat_ui.gd`, `JourneyController`, controles de combate, `ui_safe_area.gd`, `Navegacao_Telas` |
| `scenes/map/Map.tscn` | Campanha, capítulos, fases e dificuldade | `map_controller.gd`, `difficulty_selector.gd`, `scene_navigation.gd`, `ui_safe_area.gd` |
| `Heroes.tscn` | Elenco e seleção/equipe | `HeroRoster`, controlador da tela, `scene_navigation.gd`, `ui_safe_area.gd` |
| `Equipment.tscn` | Tela oficial de Inventário; nome legado do arquivo | `inventory_visual_feedback.gd`, `RewardManager`, `scene_navigation.gd`, `PressFeedback` |
| `InventoryExpanded.tscn` | Tela antiga de Inventário, não ligada à navegação oficial | `inventory_expanded_controller.gd`, o mesmo `RewardManager`; não é a interface oficial |

A troca de cena mantém os Autoloads da sessão. Aventura e Inventário agora reconhecem as mesmas rotas de navegação de Heróis e Mapa; as abas de Missões e Loja não têm destino conectado.

Em `Equipment.tscn`, `Conteudo/ItemViewport` é um `ScrollContainer` vertical, com rolagem nativa visualmente oculta. `ItemGrid/ItemCard01` é um template oculto; o controlador gera um cartão por pilha presente no catálogo e em `RewardManager.get_inventory()`. `ScrollbarTrack` e `ScrollbarThumb` mostram a posição e a proporção da grade. O nó `VisualFeedback` controla seleção, filtros, modo múltiplo, confirmação de descarte, bloqueio e atualização visual.

O overlay de confirmação é criado pela tela quando necessário e impede que toques cheguem à navegação inferior. Ele remove pilhas usando os métodos de `RewardManager`; não mantém dados próprios. `InventoryExpanded.tscn` permanece fora das rotas para compatibilidade com o histórico do projeto.
