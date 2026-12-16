# Assets e recursos

## Organização observada

- `characters/`, `backgrounds/`, `ui/` e `icons/`: artes usadas por cenas do protótipo, incluindo placeholders.
- `fonts/typography_test/`: fontes Nunito e Exo 2 referenciadas pelas cenas.
- `map_assets/`: recursos próprios do export da tela de Mapa.
- `equipment_ui_assets/`: recursos de interface relacionados a Equipamentos.

Os cartões de Equipamentos usam ícones e fundos visuais, mas não têm estado de item equipado conectado ao gameplay. Retratos/ícones placeholder não indicam conteúdo final.

## Referências externas

A referência Figma Make de combate não foi acessível pelo MCP nesta implementação; os ajustes descritos em `SYSTEMS/COMBAT.md` e `SYSTEMS/EQUIPMENT.md` foram baseados no briefing e nos assets/screenshots fornecidos localmente. O Mapa foi integrado com seus recursos locais em `map_assets/`. Não assuma que um asset exportado implica uma ação de jogo.
Os assets de referência, exports Figma, ZIP e protótipo HTML foram preservados. Não houve exclusão em massa de SVGs ou fontes, pois caminhos dinâmicos e referências de autoria precisam de validação adicional.

## Saneamento gráfico — 16/12/2026

Lote 1: exclusão de 157 cópias do export expandido, preservando o ZIP e imagens exclusivas. O export expandido não deve mais ser tratado como pacote autônomo. Caminhos abaixo indicam cópias com conteúdo idêntico, não necessariamente uma decisão final de centralização. Auditoria completa de consumidores e teste Godot pendentes.

| Caminho removido | Cópia preservada |
|---|---|
| `Beastbound_UI_Export/Components/beastbound/backgrounds/equipment_workshop.svg` | `equipment_ui_assets/backgrounds/equipment_workshop.svg` |
| `Beastbound_UI_Export/Components/beastbound/backgrounds/equipment_workshop_trim.svg` | `equipment_ui_assets/backgrounds/equipment_workshop_trim.svg` |
| `Beastbound_UI_Export/Components/beastbound/backgrounds/heroes_sanctuary.svg` | `backgrounds/heroes_sanctuary.svg` |
| `Beastbound_UI_Export/Components/beastbound/backgrounds/heroes_sanctuary_trim.svg` | `backgrounds/heroes_sanctuary_trim.svg` |
| `Beastbound_UI_Export/Components/beastbound/backgrounds/heroes_screen.svg` | `backgrounds/heroes_screen.svg` |
| `Beastbound_UI_Export/Components/beastbound/backgrounds/inventory_scrim.svg` | `equipment_ui_assets/backgrounds/inventory_scrim.svg` |
| `Beastbound_UI_Export/Components/beastbound/backgrounds/modal_veil.svg` | `skill_tree_ui/figma/Components/beastbound/backgrounds/modal_veil.svg` |
| `Beastbound_UI_Export/Components/beastbound/biomes/ash_valley.svg` | `map_assets/biomes/ash_valley.svg` |
| `Beastbound_UI_Export/Components/beastbound/biomes/crystal_caverns.svg` | `map_assets/biomes/crystal_caverns.svg` |
| `Beastbound_UI_Export/Components/beastbound/biomes/forest_details.svg` | `map_assets/biomes/forest_details.svg` |
| `Beastbound_UI_Export/Components/beastbound/biomes/forest_terrain.svg` | `map_assets/biomes/forest_terrain.svg` |
| `Beastbound_UI_Export/Components/beastbound/biomes/frozen_mountains.svg` | `map_assets/biomes/frozen_mountains.svg` |
| `Beastbound_UI_Export/Components/beastbound/branding/forest_emblem.svg` | `branding/forest_emblem.svg` |
| `Beastbound_UI_Export/Components/beastbound/branding/paw_crest.svg` | `branding/paw_crest.svg` |
| `Beastbound_UI_Export/Components/beastbound/branding/showcase_ornament.svg` | `branding/showcase_ornament.svg` |
| `Beastbound_UI_Export/Components/beastbound/chapters/chapter_cinzas.svg` | `map_assets/chapters/chapter_cinzas.svg` |
| `Beastbound_UI_Export/Components/beastbound/chapters/chapter_cristal.svg` | `map_assets/chapters/chapter_cristal.svg` |
| `Beastbound_UI_Export/Components/beastbound/chapters/chapter_esmeralda.svg` | `map_assets/chapters/chapter_esmeralda.svg` |
| `Beastbound_UI_Export/Components/beastbound/chapters/chapter_gelo.svg` | `map_assets/chapters/chapter_gelo.svg` |
| `Beastbound_UI_Export/Components/beastbound/characters/placeholder_brutus.svg` | `characters/placeholder_brutus.svg` |
| `Beastbound_UI_Export/Components/beastbound/characters/placeholder_fyra.svg` | `characters/placeholder_fyra.svg` |
| `Beastbound_UI_Export/Components/beastbound/characters/placeholder_luma.svg` | `characters/placeholder_luma.svg` |
| `Beastbound_UI_Export/Components/beastbound/characters/placeholder_mushroom.svg` | `characters/placeholder_mushroom.svg` |
| `Beastbound_UI_Export/Components/beastbound/characters/placeholder_niko.svg` | `characters/placeholder_niko.svg` |
| `Beastbound_UI_Export/Components/beastbound/characters/placeholder_slime.svg` | `characters/placeholder_slime.svg` |
| `Beastbound_UI_Export/Components/beastbound/characters/placeholder_tigran.svg` | `characters/placeholder_tigran.svg` |
| `Beastbound_UI_Export/Components/beastbound/characters/sprite_shadow.svg` | `characters/sprite_shadow.svg` |
| `Beastbound_UI_Export/Components/beastbound/controls/button_pause.svg` | `controls/button_pause.svg` |
| `Beastbound_UI_Export/Components/beastbound/controls/button_speed.svg` | `controls/button_speed.svg` |
| `Beastbound_UI_Export/Components/beastbound/controls/chip_speed_selected.svg` | `controls/chip_speed_selected.svg` |
| `Beastbound_UI_Export/Components/beastbound/controls/indicator_auto.svg` | `controls/indicator_auto.svg` |
| `Beastbound_UI_Export/Components/beastbound/controls/indicator_combat.svg` | `controls/indicator_combat.svg` |
| `Beastbound_UI_Export/Components/beastbound/controls/separator_pause.svg` | `controls/separator_pause.svg` |
| `Beastbound_UI_Export/Components/beastbound/equipment/icons/amulet.svg` | `inventory_ui/Components/beastbound/equipment/icons/amulet.svg` |
| `Beastbound_UI_Export/Components/beastbound/equipment/icons/armor.svg` | `inventory_ui/Components/beastbound/equipment/icons/armor.svg` |
| `Beastbound_UI_Export/Components/beastbound/equipment/icons/boots.svg` | `inventory_ui/Components/beastbound/equipment/icons/boots.svg` |
| `Beastbound_UI_Export/Components/beastbound/equipment/icons/helmet.svg` | `inventory_ui/Components/beastbound/equipment/icons/helmet.svg` |
| `Beastbound_UI_Export/Components/beastbound/equipment/icons/pants.svg` | `inventory_ui/Components/beastbound/equipment/icons/pants.svg` |
| `Beastbound_UI_Export/Components/beastbound/equipment/icons/ring.svg` | `inventory_ui/Components/beastbound/equipment/icons/ring.svg` |
| `Beastbound_UI_Export/Components/beastbound/equipment/slot_equipped.svg` | `equipment_ui_assets/equipment/slot_equipped.svg` |
| `Beastbound_UI_Export/Components/beastbound/equipment/slot_selected.svg` | `equipment_ui_assets/equipment/slot_selected.svg` |
| `Beastbound_UI_Export/Components/beastbound/equipment/slot_socket.svg` | `equipment_ui_assets/equipment/slot_socket.svg` |
| `Beastbound_UI_Export/Components/beastbound/equipment/slot_unequipped.svg` | `equipment_ui_assets/equipment/slot_unequipped.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/crafting_combine.svg` | `equipment_ui_assets/icons/crafting_combine.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/heroes_attack.svg` | `icons/heroes_attack.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/heroes_check.svg` | `icons/heroes_check.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/heroes_defense.svg` | `icons/heroes_defense.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/heroes_details.svg` | `icons/heroes_details.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/heroes_diamond.svg` | `icons/heroes_diamond.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/heroes_hp.svg` | `icons/heroes_hp.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/heroes_lock.svg` | `icons/heroes_lock.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/heroes_plus.svg` | `icons/heroes_plus.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/inventory_close.svg` | `equipment_ui_assets/icons/inventory_close.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/inventory_discard.svg` | `equipment_ui_assets/icons/inventory_discard.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/inventory_equip.svg` | `equipment_ui_assets/icons/inventory_equip.svg` |
| `Beastbound_UI_Export/Components/beastbound/icons/map_boss.svg` | `map_assets/icons/map_boss.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory/category_current.svg` | `equipment_ui_assets/inventory/category_current.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory/category_track.svg` | `equipment_ui_assets/inventory/category_track.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory/checkbox_empty.svg` | `inventory_ui/Components/beastbound/inventory/checkbox_empty.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory/checkbox_marked.svg` | `inventory_ui/Components/beastbound/inventory/checkbox_marked.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory/panel_expanded.svg` | `equipment_ui_assets/inventory/panel_expanded.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory/panel_selected_item.svg` | `equipment_ui_assets/inventory/panel_selected_item.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory/quantity_chip.svg` | `equipment_ui_assets/inventory/quantity_chip.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory/slot_empty.svg` | `equipment_ui_assets/inventory_slots/slot_empty.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory/slot_occupied.svg` | `equipment_ui_assets/inventory_slots/slot_occupied.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory_actions/button_equip.svg` | `equipment_ui_assets/inventory_actions/button_equip.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory_actions/button_secondary.svg` | `equipment_ui_assets/inventory_actions/button_secondary.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory_actions/icon_expand.svg` | `inventory_ui/Components/beastbound/item_system/icons/expand.svg` |
| `Beastbound_UI_Export/Components/beastbound/inventory_slots/slot_selected.svg` | `equipment_ui_assets/inventory_slots/slot_selected.svg` |
| `Beastbound_UI_Export/Components/beastbound/materials/quartz.svg` | `inventory_ui/Components/beastbound/materials/quartz.svg` |
| `Beastbound_UI_Export/Components/beastbound/materials/root.svg` | `inventory_ui/Components/beastbound/materials/root.svg` |
| `Beastbound_UI_Export/Components/beastbound/materials/slime.svg` | `inventory_ui/Components/beastbound/materials/slime.svg` |
| `Beastbound_UI_Export/Components/beastbound/materials/spore.svg` | `inventory_ui/Components/beastbound/materials/spore.svg` |
| `Beastbound_UI_Export/Components/beastbound/navigation/nav_adventure.svg` | `navigation/nav_adventure.svg` |
| `Beastbound_UI_Export/Components/beastbound/navigation/nav_equipment.svg` | `navigation/nav_equipment.svg` |
| `Beastbound_UI_Export/Components/beastbound/navigation/nav_heroes.svg` | `navigation/nav_heroes.svg` |
| `Beastbound_UI_Export/Components/beastbound/navigation/nav_missions.svg` | `navigation/nav_missions.svg` |
| `Beastbound_UI_Export/Components/beastbound/navigation/nav_shop.svg` | `navigation/nav_shop.svg` |
| `Beastbound_UI_Export/Components/beastbound/paths/chapter_01_trail.svg` | `map_assets/paths/chapter_01_trail.svg` |
| `Beastbound_UI_Export/Components/beastbound/phase_markers/boss.svg` | `map_assets/phase_markers/boss.svg` |
| `Beastbound_UI_Export/Components/beastbound/phase_markers/current.svg` | `map_assets/phase_markers/current.svg` |
| `Beastbound_UI_Export/Components/beastbound/phase_markers/done.svg` | `map_assets/phase_markers/done.svg` |
| `Beastbound_UI_Export/Components/beastbound/phase_markers/locked.svg` | `map_assets/phase_markers/locked.svg` |
| `Beastbound_UI_Export/Components/beastbound/resources/icon_crystal.svg` | `resources/icon_crystal.svg` |
| `Beastbound_UI_Export/Components/beastbound/resources/icon_experience.svg` | `resources/icon_experience.svg` |
| `Beastbound_UI_Export/Components/beastbound/resources/icon_gold.svg` | `resources/icon_gold.svg` |
| `Beastbound_UI_Export/Components/beastbound/scenario/background_decorations.svg` | `scenario/background_decorations.svg` |
| `Beastbound_UI_Export/Components/beastbound/scenario/background_forest.svg` | `scenario/background_forest.svg` |
| `Beastbound_UI_Export/Components/beastbound/scenario/overlay_battlefield.svg` | `scenario/overlay_battlefield.svg` |
| `Beastbound_UI_Export/Components/beastbound/scrollbars/thumb.svg` | `inventory_ui/Components/beastbound/scrollbars/thumb.svg` |
| `Beastbound_UI_Export/Components/beastbound/scrollbars/track.svg` | `inventory_ui/Components/beastbound/scrollbars/track.svg` |
| `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/back.svg` | `skill_tree_ui/figma/Components/beastbound/skill_tree/icons/back.svg` |
| `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/tree.svg` | `skill_tree_ui/figma/Components/beastbound/skill_tree/icons/tree.svg` |
| `Beastbound_UI_Export/Components/beastbound/skill_tree/ui/board.svg` | `skill_tree_ui/figma/Components/beastbound/skill_tree/ui/board.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/divider_heading.svg` | `skills/divider_heading.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/divider_heroes.svg` | `skills/divider_heroes.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/icon_skill_1.svg` | `skills/icon_skill_1.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/icon_skill_2.svg` | `skills/icon_skill_2.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/icon_skill_3.svg` | `skills/icon_skill_3.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/icon_skill_4.svg` | `skills/icon_skill_4.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/marker_fyra.svg` | `skills/marker_fyra.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/marker_tigran.svg` | `skills/marker_tigran.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/slot_amber_backing.svg` | `skills/slot_amber_backing.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/slot_coral_backing.svg` | `skills/slot_coral_backing.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/slot_lilac_backing.svg` | `skills/slot_lilac_backing.svg` |
| `Beastbound_UI_Export/Components/beastbound/skills/slot_violet_backing.svg` | `skills/slot_violet_backing.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/avatar_domador.svg` | `ui/avatar_domador.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/badge_boss.svg` | `ui/badge_boss.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/bar_enemy_fill.svg` | `ui/bar_enemy_fill.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/bar_enemy_track.svg` | `ui/bar_enemy_track.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/bar_fill.svg` | `ui/bar_fill.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/bar_hp_fill.svg` | `ui/bar_hp_fill.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/bar_track.svg` | `ui/bar_track.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/bar_xp_fill.svg` | `ui/bar_xp_fill.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/button_map_pressed.svg` | `map_assets/ui/button_map_pressed.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/chip_combat.svg` | `ui/chip_combat.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/chip_cooldown.svg` | `ui/chip_cooldown.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/chip_currency.svg` | `ui/chip_currency.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/chip_level.svg` | `ui/chip_level.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/chip_wave.svg` | `ui/chip_wave.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/difficulty/chevron.svg` | `map_assets/ui/difficulty/chevron.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/difficulty/emblem.svg` | `map_assets/ui/difficulty/emblem.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/difficulty/extreme.svg` | `map_assets/ui/difficulty/extreme.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/difficulty/hard.svg` | `map_assets/ui/difficulty/hard.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/difficulty/menu.svg` | `map_assets/ui/difficulty/menu.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/difficulty/normal.svg` | `map_assets/ui/difficulty/normal.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/difficulty/option_locked.svg` | `map_assets/ui/difficulty/option_locked.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/difficulty/option_selected.svg` | `map_assets/ui/difficulty/option_selected.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/difficulty/trigger.svg` | `map_assets/ui/difficulty/trigger.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_action_active.svg` | `ui/heroes_action_active.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_action_add.svg` | `ui/heroes_action_add.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_action_details.svg` | `ui/heroes_action_details.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_bar_atk_fill.svg` | `ui/heroes_bar_atk_fill.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_bar_def_fill.svg` | `ui/heroes_bar_def_fill.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_focus_panel.svg` | `ui/heroes_focus_panel.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_heading_rule.svg` | `ui/heroes_heading_rule.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_portrait_available.svg` | `ui/heroes_portrait_available.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_portrait_locked.svg` | `ui/heroes_portrait_locked.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_portrait_selected.svg` | `ui/heroes_portrait_selected.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_selected_chip.svg` | `ui/heroes_selected_chip.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_small_panel.svg` | `ui/heroes_small_panel.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_team_count.svg` | `ui/heroes_team_count.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_team_slot.svg` | `ui/heroes_team_slot.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/heroes_title_badge.svg` | `ui/heroes_title_badge.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/nav_selected.svg` | `ui/nav_selected.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/panel_character_status.svg` | `ui/panel_character_status.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/panel_combat_controls.svg` | `ui/panel_combat_controls.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/panel_navigation.svg` | `ui/panel_navigation.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/panel_player_info.svg` | `ui/panel_player_info.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/panel_region_info.svg` | `ui/panel_region_info.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/panel_skills.svg` | `ui/panel_skills.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/skill_slot.svg` | `ui/skill_slot.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/strip_region.svg` | `ui/strip_region.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/strip_skills.svg` | `ui/strip_skills.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/wave_segment_complete.svg` | `map_assets/ui/wave_segment_complete.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/wave_segment_empty.svg` | `map_assets/ui/wave_segment_empty.svg` |
| `Beastbound_UI_Export/Components/beastbound/ui/wave_track.svg` | `ui/wave_track.svg` |

### Lote 2 — moeda

Canônico: `resources/icon_gold.svg` (`uid://ckhrmy2r5i24c`). Parâmetros de importação idênticos entre seis cópias. Referências corrigidas em Equipment.tscn e scenes/map/Map.tscn. Removidos SVGs e respectivos `.import`:

- `equipment_ui_assets/equipment_screen/icons/icon_gold.svg`
- `equipment_ui_assets/icons/icon_gold.svg`
- `inventory_ui/Components/beastbound/resources/icon_gold.svg`
- `map_assets/resources/icon_gold.svg`
- `skill_tree_ui/figma/Components/beastbound/resources/icon_gold.svg`

Inspeção de 15 consumidores prioritários; não constitui auditoria integral de dependências. Godot pendente.

### Lote 3 — cristais e experiência

| Caminho removido (e respectivo .import) | Canônico |
|---|---|
| `equipment_ui_assets/equipment_screen/icons/icon_crystal.svg` | `resources/icon_crystal.svg` |
| `equipment_ui_assets/icons/icon_crystal.svg` | `resources/icon_crystal.svg` |
| `inventory_ui/Components/beastbound/resources/icon_crystal.svg` | `resources/icon_crystal.svg` |
| `map_assets/resources/icon_crystal.svg` | `resources/icon_crystal.svg` |
| `equipment_ui_assets/equipment_screen/icons/icon_experience.svg` | `resources/icon_experience.svg` |
| `equipment_ui_assets/icons/icon_experience.svg` | `resources/icon_experience.svg` |
| `inventory_ui/Components/beastbound/resources/icon_experience.svg` | `resources/icon_experience.svg` |
| `map_assets/resources/icon_experience.svg` | `resources/icon_experience.svg` |

UIDs canônicos: cristal `uid://dpghui8qqv16d`, experiência `uid://bom62er5rdojd`. Dez importações equivalentes; quatro referências de cena corrigidas. Inspeção direcionada em 16 consumidores, não auditoria integral; Godot pendente.

### Lote 4 — navegação

| Caminho removido (e respectivo .import) | Canônico |
|---|---|
| `equipment_ui_assets/equipment_screen/navigation/nav_adventure.svg` | `navigation/nav_adventure.svg` |
| `equipment_ui_assets/navigation/nav_adventure.svg` | `navigation/nav_adventure.svg` |
| `inventory_ui/Components/beastbound/navigation/nav_adventure.svg` | `navigation/nav_adventure.svg` |
| `map_assets/navigation/nav_adventure.svg` | `navigation/nav_adventure.svg` |
| `equipment_ui_assets/equipment_screen/navigation/nav_equipment.svg` | `navigation/nav_equipment.svg` |
| `equipment_ui_assets/navigation/nav_equipment.svg` | `navigation/nav_equipment.svg` |
| `inventory_ui/Components/beastbound/navigation/nav_equipment.svg` | `navigation/nav_equipment.svg` |
| `map_assets/navigation/nav_equipment.svg` | `navigation/nav_equipment.svg` |
| `equipment_ui_assets/equipment_screen/navigation/nav_heroes.svg` | `navigation/nav_heroes.svg` |
| `equipment_ui_assets/navigation/nav_heroes.svg` | `navigation/nav_heroes.svg` |
| `inventory_ui/Components/beastbound/navigation/nav_heroes.svg` | `navigation/nav_heroes.svg` |
| `map_assets/navigation/nav_heroes.svg` | `navigation/nav_heroes.svg` |
| `equipment_ui_assets/equipment_screen/navigation/nav_missions.svg` | `navigation/nav_missions.svg` |
| `equipment_ui_assets/navigation/nav_missions.svg` | `navigation/nav_missions.svg` |
| `inventory_ui/Components/beastbound/navigation/nav_missions.svg` | `navigation/nav_missions.svg` |
| `map_assets/navigation/nav_missions.svg` | `navigation/nav_missions.svg` |
| `equipment_ui_assets/equipment_screen/navigation/nav_shop.svg` | `navigation/nav_shop.svg` |
| `equipment_ui_assets/navigation/nav_shop.svg` | `navigation/nav_shop.svg` |
| `inventory_ui/Components/beastbound/navigation/nav_shop.svg` | `navigation/nav_shop.svg` |
| `map_assets/navigation/nav_shop.svg` | `navigation/nav_shop.svg` |

25 importações equivalentes; 10 referências de cena corrigidas. Inspeção direcionada de 17 consumidores; Godot pendente.

### Lote 5 — fundo e emblema

| Caminho removido (e respectivo .import) | Canônico |
|---|---|
| `equipment_ui_assets/backgrounds/heroes_screen.svg` | `backgrounds/heroes_screen.svg` |
| `equipment_ui_assets/equipment_screen/backgrounds/heroes_screen.svg` | `backgrounds/heroes_screen.svg` |
| `inventory_ui/Components/beastbound/backgrounds/heroes_screen.svg` | `backgrounds/heroes_screen.svg` |
| `map_assets/backgrounds/heroes_screen.svg` | `backgrounds/heroes_screen.svg` |
| `skill_tree_ui/figma/Components/beastbound/backgrounds/heroes_screen.svg` | `backgrounds/heroes_screen.svg` |
| `map_assets/branding/forest_emblem.svg` | `branding/forest_emblem.svg` |

Oito importações equivalentes; duas referências corrigidas. Inspeção direcionada em 20 consumidores, Godot pendente.

### Lote 6 — cabeçalho

| Caminho removido (e respectivo .import) | Canônico |
|---|---|
| `equipment_ui_assets/equipment_screen/ui/avatar_domador.svg` | `ui/avatar_domador.svg` |
| `equipment_ui_assets/ui/avatar_domador.svg` | `ui/avatar_domador.svg` |
| `inventory_ui/Components/beastbound/ui/avatar_domador.svg` | `ui/avatar_domador.svg` |
| `map_assets/ui/avatar_domador.svg` | `ui/avatar_domador.svg` |
| `equipment_ui_assets/equipment_screen/ui/bar_fill.svg` | `ui/bar_fill.svg` |
| `equipment_ui_assets/ui/bar_fill.svg` | `ui/bar_fill.svg` |
| `map_assets/ui/bar_fill.svg` | `ui/bar_fill.svg` |
| `equipment_ui_assets/equipment_screen/ui/bar_track.svg` | `ui/bar_track.svg` |
| `equipment_ui_assets/ui/bar_track.svg` | `ui/bar_track.svg` |
| `inventory_ui/Components/beastbound/ui/bar_track.svg` | `ui/bar_track.svg` |
| `map_assets/ui/bar_track.svg` | `ui/bar_track.svg` |
| `equipment_ui_assets/equipment_screen/ui/bar_xp_fill.svg` | `ui/bar_xp_fill.svg` |
| `equipment_ui_assets/ui/bar_xp_fill.svg` | `ui/bar_xp_fill.svg` |
| `inventory_ui/Components/beastbound/ui/bar_xp_fill.svg` | `ui/bar_xp_fill.svg` |
| `map_assets/ui/bar_xp_fill.svg` | `ui/bar_xp_fill.svg` |
| `equipment_ui_assets/equipment_screen/ui/chip_currency.svg` | `ui/chip_currency.svg` |
| `equipment_ui_assets/ui/chip_currency.svg` | `ui/chip_currency.svg` |
| `inventory_ui/Components/beastbound/ui/chip_currency.svg` | `ui/chip_currency.svg` |
| `map_assets/ui/chip_currency.svg` | `ui/chip_currency.svg` |
| `equipment_ui_assets/equipment_screen/ui/chip_level.svg` | `ui/chip_level.svg` |
| `equipment_ui_assets/ui/chip_level.svg` | `ui/chip_level.svg` |
| `inventory_ui/Components/beastbound/ui/chip_level.svg` | `ui/chip_level.svg` |
| `map_assets/ui/chip_level.svg` | `ui/chip_level.svg` |

29 importações equivalentes; 12 referências corrigidas. Inspeção direcionada de 20 consumidores; Godot pendente.

### Lote 7 — painéis e retratos de interface

| Caminho removido (e respectivo .import) | Canônico |
|---|---|
| `equipment_ui_assets/equipment_screen/ui/heroes_portrait_available.svg` | `ui/heroes_portrait_available.svg` |
| `equipment_ui_assets/ui/heroes_portrait_available.svg` | `ui/heroes_portrait_available.svg` |
| `map_assets/ui/heroes_portrait_available.svg` | `ui/heroes_portrait_available.svg` |
| `equipment_ui_assets/equipment_screen/ui/heroes_portrait_locked.svg` | `ui/heroes_portrait_locked.svg` |
| `equipment_ui_assets/ui/heroes_portrait_locked.svg` | `ui/heroes_portrait_locked.svg` |
| `map_assets/ui/heroes_portrait_locked.svg` | `ui/heroes_portrait_locked.svg` |
| `equipment_ui_assets/equipment_screen/ui/heroes_portrait_selected.svg` | `ui/heroes_portrait_selected.svg` |
| `equipment_ui_assets/ui/heroes_portrait_selected.svg` | `ui/heroes_portrait_selected.svg` |
| `map_assets/ui/heroes_portrait_selected.svg` | `ui/heroes_portrait_selected.svg` |
| `skill_tree_ui/figma/Components/beastbound/ui/heroes_portrait_selected.svg` | `ui/heroes_portrait_selected.svg` |
| `equipment_ui_assets/equipment_screen/ui/heroes_small_panel.svg` | `ui/heroes_small_panel.svg` |
| `equipment_ui_assets/ui/heroes_small_panel.svg` | `ui/heroes_small_panel.svg` |
| `map_assets/ui/heroes_small_panel.svg` | `ui/heroes_small_panel.svg` |
| `skill_tree_ui/figma/Components/beastbound/ui/heroes_small_panel.svg` | `ui/heroes_small_panel.svg` |
| `equipment_ui_assets/equipment_screen/ui/heroes_focus_panel.svg` | `ui/heroes_focus_panel.svg` |
| `equipment_ui_assets/ui/heroes_focus_panel.svg` | `ui/heroes_focus_panel.svg` |
| `skill_tree_ui/figma/Components/beastbound/ui/heroes_focus_panel.svg` | `ui/heroes_focus_panel.svg` |
| `equipment_ui_assets/equipment_screen/ui/heroes_action_add.svg` | `ui/heroes_action_add.svg` |
| `equipment_ui_assets/ui/heroes_action_add.svg` | `ui/heroes_action_add.svg` |
| `inventory_ui/Components/beastbound/ui/heroes_action_add.svg` | `ui/heroes_action_add.svg` |
| `map_assets/ui/heroes_action_add.svg` | `ui/heroes_action_add.svg` |
| `skill_tree_ui/figma/Components/beastbound/ui/heroes_action_add.svg` | `ui/heroes_action_add.svg` |
| `equipment_ui_assets/equipment_screen/ui/heroes_heading_rule.svg` | `ui/heroes_heading_rule.svg` |
| `equipment_ui_assets/ui/heroes_heading_rule.svg` | `ui/heroes_heading_rule.svg` |
| `inventory_ui/Components/beastbound/ui/heroes_heading_rule.svg` | `ui/heroes_heading_rule.svg` |
| `map_assets/ui/heroes_heading_rule.svg` | `ui/heroes_heading_rule.svg` |
| `equipment_ui_assets/equipment_screen/ui/heroes_title_badge.svg` | `ui/heroes_title_badge.svg` |
| `equipment_ui_assets/ui/heroes_title_badge.svg` | `ui/heroes_title_badge.svg` |
| `inventory_ui/Components/beastbound/ui/heroes_title_badge.svg` | `ui/heroes_title_badge.svg` |
| `equipment_ui_assets/equipment_screen/ui/nav_selected.svg` | `ui/nav_selected.svg` |
| `equipment_ui_assets/ui/nav_selected.svg` | `ui/nav_selected.svg` |
| `inventory_ui/Components/beastbound/ui/nav_selected.svg` | `ui/nav_selected.svg` |
| `map_assets/ui/nav_selected.svg` | `ui/nav_selected.svg` |
| `equipment_ui_assets/equipment_screen/ui/panel_navigation.svg` | `ui/panel_navigation.svg` |
| `equipment_ui_assets/ui/panel_navigation.svg` | `ui/panel_navigation.svg` |
| `inventory_ui/Components/beastbound/ui/panel_navigation.svg` | `ui/panel_navigation.svg` |
| `map_assets/ui/panel_navigation.svg` | `ui/panel_navigation.svg` |
| `equipment_ui_assets/equipment_screen/ui/panel_player_info.svg` | `ui/panel_player_info.svg` |
| `equipment_ui_assets/ui/panel_player_info.svg` | `ui/panel_player_info.svg` |
| `inventory_ui/Components/beastbound/ui/panel_player_info.svg` | `ui/panel_player_info.svg` |
| `map_assets/ui/panel_player_info.svg` | `ui/panel_player_info.svg` |
| `equipment_ui_assets/equipment_screen/ui/heroes_action_details.svg` | `ui/heroes_action_details.svg` |
| `equipment_ui_assets/ui/heroes_team_count.svg` | `ui/heroes_team_count.svg` |

56 importações equivalentes; 16 referências diretas e um carregamento dinâmico corrigidos. Inspeção direcionada de 30 consumidores; Godot pendente.
