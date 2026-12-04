# Cenas e nós

| Cena | Papel observado | Integrações principais |
| --- | --- | --- |
| `Gameplay_Mobile_1080x1920.tscn` | Aventura, arena e apresentação do combate | `combat_scene_presenter.gd`, `combat_ui.gd`, `JourneyController`, controles de combate, `ui_safe_area.gd` |
| `scenes/map/Map.tscn` | Campanha, capítulos, fases e dificuldade | `map_controller.gd`, `difficulty_selector.gd`, `scene_navigation.gd`, `ui_safe_area.gd` |
| `Heroes.tscn` | Elenco e seleção/equipe | `HeroRoster`, controlador da tela e `ui_safe_area.gd` |
| `Equipment.tscn` | Oficina e seis cartões visuais de equipamento | `equipment_controller.gd`, `ui_safe_area` não referenciado nesta cena |
| `InventoryExpanded.tscn` | Lista e ações disponíveis do inventário | `inventory_expanded_controller.gd`; não referencia `ui_safe_area.gd` |

A troca de tela mantém os autoloads da sessão. Os cartões de equipamento, as abas sem rota e os slots visuais de habilidades não implicam ações de gameplay; consulte os documentos de sistema correspondentes.