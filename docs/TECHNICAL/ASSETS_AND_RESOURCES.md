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

### Lote 8 — consolidação final

Auditoria de 348 consumidores de código, cenas, Resources, dados, configurações, testes e ferramentas contra os 94 caminhos e UIDs abaixo. Comparados os parâmetros de importação dos grupos importados. Duas cópias do marcador bloqueado não tinham .import. Limite de dez consultas ao GitHub por grupo de leitura. Referências diretas corrigidas em `Equipment.tscn`, `scenes/map/Map.tscn`, `scripts/map/map_controller.gd`, `scripts/ui/heroes_controller.gd`, `scripts/ui/inventory_visual_feedback.gd`, `scripts/ui/missions_view.gd`.

| Caminho removido | Canônico | UID anterior | UID canônico |
|---|---|---|---|
| `equipment_ui_assets/equipment/portraits/placeholder_brutus.svg` | `characters/placeholder_brutus.svg` | `uid://f2yji8hbnv` | `uid://q7dlvlqyw51r` |
| `equipment_ui_assets/equipment_screen/equipment/portraits/placeholder_brutus.svg` | `characters/placeholder_brutus.svg` | `uid://cwo6d038rlhds` | `uid://q7dlvlqyw51r` |
| `equipment_ui_assets/equipment/portraits/placeholder_fyra.svg` | `characters/placeholder_fyra.svg` | `uid://bq7mfc8rhiu41` | `uid://cj5ldodnpaqfe` |
| `equipment_ui_assets/equipment_screen/equipment/portraits/placeholder_fyra.svg` | `characters/placeholder_fyra.svg` | `uid://dvgavko3xvlu` | `uid://cj5ldodnpaqfe` |
| `map_assets/characters/placeholder_fyra.svg` | `characters/placeholder_fyra.svg` | `uid://4p4ohgldqhxq` | `uid://cj5ldodnpaqfe` |
| `equipment_ui_assets/equipment/portraits/placeholder_luma.svg` | `characters/placeholder_luma.svg` | `uid://cyg6ef5ku1us1` | `uid://b1dybixvb0dx` |
| `equipment_ui_assets/equipment_screen/equipment/portraits/placeholder_luma.svg` | `characters/placeholder_luma.svg` | `uid://7af4qe1beyu0` | `uid://b1dybixvb0dx` |
| `map_assets/characters/placeholder_mushroom.svg` | `characters/placeholder_mushroom.svg` | `uid://g1u5lbriwke2` | `uid://c06f42jaidgol` |
| `equipment_ui_assets/equipment/portraits/placeholder_niko.svg` | `characters/placeholder_niko.svg` | `uid://drmdk6lhsqjc8` | `uid://dkccgcjpepv1w` |
| `equipment_ui_assets/equipment_screen/equipment/portraits/placeholder_niko.svg` | `characters/placeholder_niko.svg` | `uid://cktjxwinsrr42` | `uid://dkccgcjpepv1w` |
| `map_assets/characters/placeholder_slime.svg` | `characters/placeholder_slime.svg` | `uid://bxhdgvcx6qgat` | `uid://c8tefcobu1qon` |
| `equipment_ui_assets/equipment/portraits/placeholder_tigran.svg` | `characters/placeholder_tigran.svg` | `uid://im8nydy7txfp` | `uid://csynliyli6bfx` |
| `equipment_ui_assets/equipment_screen/equipment/portraits/placeholder_tigran.svg` | `characters/placeholder_tigran.svg` | `uid://c27s25rpfwdbp` | `uid://csynliyli6bfx` |
| `map_assets/characters/placeholder_tigran.svg` | `characters/placeholder_tigran.svg` | `uid://ed0tsslt74m2` | `uid://csynliyli6bfx` |
| `skill_tree_ui/figma/Components/beastbound/characters/placeholder_tigran.svg` | `characters/placeholder_tigran.svg` | `uid://b8w82byylrxda` | `uid://csynliyli6bfx` |
| `equipment_ui_assets/equipment/portraits/sprite_shadow.svg` | `characters/sprite_shadow.svg` | `uid://eg6bfn1tamv5` | `uid://c2aqroqrscfe5` |
| `equipment_ui_assets/equipment_screen/equipment/portraits/sprite_shadow.svg` | `characters/sprite_shadow.svg` | `uid://dkeofgs2ppyck` | `uid://c2aqroqrscfe5` |
| `map_assets/characters/sprite_shadow.svg` | `characters/sprite_shadow.svg` | `uid://dspwlou1ujqxg` | `uid://c2aqroqrscfe5` |
| `map_assets/controls/button_pause.svg` | `controls/button_pause.svg` | `uid://dopayslajep4c` | `uid://dse1cnqv3f7qt` |
| `map_assets/controls/button_speed.svg` | `controls/button_speed.svg` | `uid://c0qriy65lj7bj` | `uid://dhseuhpi34niw` |
| `map_assets/controls/chip_speed_selected.svg` | `controls/chip_speed_selected.svg` | `uid://bgosfbj5tvq35` | `uid://3p2o64h6qskg` |
| `map_assets/controls/indicator_auto.svg` | `controls/indicator_auto.svg` | `uid://c45jrbjmvck6w` | `uid://cp37p6eqfqr7v` |
| `map_assets/controls/indicator_combat.svg` | `controls/indicator_combat.svg` | `uid://cq2yqj7pkjt8p` | `uid://ebptneirdaxx` |
| `map_assets/controls/separator_pause.svg` | `controls/separator_pause.svg` | `uid://b2ukg34dsqtqy` | `uid://dexrksga81uxf` |
| `equipment_ui_assets/equipment_screen/backgrounds/equipment_workshop.svg` | `equipment_ui_assets/backgrounds/equipment_workshop.svg` | `uid://cltksueiqcsr0` | `uid://r1gqxfg53waj` |
| `equipment_ui_assets/equipment_screen/backgrounds/equipment_workshop_trim.svg` | `equipment_ui_assets/backgrounds/equipment_workshop_trim.svg` | `uid://c1cri0cf8o5d0` | `uid://bh6skhfc5wnl8` |
| `equipment_ui_assets/equipment_screen/equipment/slot_socket.svg` | `equipment_ui_assets/equipment/slot_socket.svg` | `uid://ce7hk4krd1u5p` | `uid://dha66aeu2v4vs` |
| `equipment_ui_assets/equipment_screen/equipment/slot_unequipped.svg` | `equipment_ui_assets/equipment/slot_unequipped.svg` | `uid://bd2n7o5gmbh28` | `uid://bodwd1j0gfl7m` |
| `skill_tree_ui/figma/Components/beastbound/hero_details/icons/collapse.svg` | `hero_details_assets/hero_details/icons/collapse.svg` | `uid://vbctj85hg7vb` | `uid://cdsm0mbybk0ox` |
| `skill_tree_ui/figma/Components/beastbound/hero_details/icons/expand.svg` | `hero_details_assets/hero_details/icons/expand.svg` | `uid://cgeyj78j0mgqx` | `uid://c63ww4gfmaet5` |
| `equipment_ui_assets/equipment_screen/icons/crafting_combine.svg` | `inventory_ui/Components/beastbound/icons/crafting_combine.svg` | `uid://dra7k8rxo5rwy` | `uid://du2lvn41fshjg` |
| `equipment_ui_assets/icons/crafting_combine.svg` | `inventory_ui/Components/beastbound/icons/crafting_combine.svg` | `uid://c2qdri4oea66a` | `uid://du2lvn41fshjg` |
| `equipment_ui_assets/equipment_screen/icons/heroes_diamond.svg` | `icons/heroes_diamond.svg` | `uid://cvryo3o47uh6v` | `uid://b2lw3ne3d43d1` |
| `equipment_ui_assets/icons/heroes_diamond.svg` | `icons/heroes_diamond.svg` | `uid://278dkq8cl4y2` | `uid://b2lw3ne3d43d1` |
| `map_assets/icons/heroes_diamond.svg` | `icons/heroes_diamond.svg` | `uid://b6k3xlqio44e8` | `uid://b2lw3ne3d43d1` |
| `skill_tree_ui/figma/Components/beastbound/icons/heroes_diamond.svg` | `icons/heroes_diamond.svg` | `uid://cfle6avri16ry` | `uid://b2lw3ne3d43d1` |
| `equipment_ui_assets/equipment_screen/icons/heroes_lock.svg` | `icons/heroes_lock.svg` | `uid://bvmwcjh3tdetq` | `uid://byofsccxtfu8i` |
| `equipment_ui_assets/icons/heroes_lock.svg` | `icons/heroes_lock.svg` | `uid://ceslx5uxfn5mt` | `uid://byofsccxtfu8i` |
| `inventory_ui/Components/beastbound/icons/heroes_lock.svg` | `icons/heroes_lock.svg` | `uid://41osiqrthp14` | `uid://byofsccxtfu8i` |
| `map_assets/icons/heroes_lock.svg` | `icons/heroes_lock.svg` | `uid://b67iixhyaccun` | `uid://byofsccxtfu8i` |
| `skill_tree_ui/figma/Components/beastbound/icons/heroes_lock.svg` | `icons/heroes_lock.svg` | `uid://e6b4kp714qy5` | `uid://byofsccxtfu8i` |
| `equipment_ui_assets/equipment_screen/inventory/quantity_chip.svg` | `inventory_ui/Components/beastbound/inventory/quantity_chip.svg` | `uid://deb84u2lxkrui` | `uid://hhryy31b13w6` |
| `equipment_ui_assets/inventory/quantity_chip.svg` | `inventory_ui/Components/beastbound/inventory/quantity_chip.svg` | `uid://cs6tii4kgj0fg` | `uid://hhryy31b13w6` |
| `equipment_ui_assets/equipment_screen/inventory/slot_empty.svg` | `equipment_ui_assets/inventory_slots/slot_empty.svg` | `uid://bpr4gnfjt8rg1` | `uid://mko684gnxcho` |
| `equipment_ui_assets/equipment_screen/inventory/slot_occupied.svg` | `inventory_ui/Components/beastbound/inventory/slot_occupied.svg` | `uid://bhwfc706ks8kh` | `uid://du6n4k076fxur` |
| `equipment_ui_assets/inventory_slots/slot_occupied.svg` | `inventory_ui/Components/beastbound/inventory/slot_occupied.svg` | `uid://c5odvbdycds6s` | `uid://du6n4k076fxur` |
| `equipment_ui_assets/icons/heroes_details.svg` | `icons/heroes_details.svg` | `uid://eyki4v82e53e` | `uid://b2grn4xnvlmlr` |
| `inventory_ui/Components/beastbound/icons/heroes_details.svg` | `icons/heroes_details.svg` | `uid://3b3v170f7c51` | `uid://b2grn4xnvlmlr` |
| `equipment_ui_assets/icons/inventory_discard.svg` | `inventory_ui/Components/beastbound/icons/inventory_discard.svg` | `uid://deh1l2udqintw` | `uid://8fvr621xqy8t` |
| `equipment_ui_assets/icons/inventory_equip.svg` | `inventory_ui/Components/beastbound/icons/inventory_equip.svg` | `uid://ct60wjcd01us6` | `uid://ewgwcn8kf7s2` |
| `equipment_ui_assets/inventory/category_current.svg` | `inventory_ui/Components/beastbound/inventory/category_current.svg` | `uid://dibin0aq4g5f5` | `uid://dr2qtfem0grf3` |
| `equipment_ui_assets/inventory/category_track.svg` | `inventory_ui/Components/beastbound/inventory/category_track.svg` | `uid://cqc8nt04kabwi` | `uid://b777lqh5ut67c` |
| `equipment_ui_assets/inventory/panel_selected_item.svg` | `inventory_ui/Components/beastbound/inventory/panel_selected_item.svg` | `uid://c2dgpebvgs4lm` | `uid://bfmwacj36aqfa` |
| `equipment_ui_assets/inventory_slots/slot_selected.svg` | `inventory_ui/Components/beastbound/inventory_slots/slot_selected.svg` | `uid://c2if80mjnmsuq` | `uid://dyrmq1cyjve26` |
| `equipment_ui_assets/inventory/panel_expanded.svg` | `inventory_ui/Components/beastbound/inventory/panel_expanded.svg` | `uid://cgn72wlfybpvb` | `uid://bjckwgo2vxfg4` |
| `skill_tree_ui/figma/Components/beastbound/inventory/panel_expanded.svg` | `inventory_ui/Components/beastbound/inventory/panel_expanded.svg` | `uid://dnemyypdvivw5` | `uid://bjckwgo2vxfg4` |
| `equipment_ui_assets/inventory_actions/button_secondary.svg` | `inventory_ui/Components/beastbound/inventory_actions/button_secondary.svg` | `uid://7mko27usgvbk` | `uid://d2soscjrsfoxw` |
| `skill_tree_ui/figma/Components/beastbound/inventory_actions/button_secondary.svg` | `inventory_ui/Components/beastbound/inventory_actions/button_secondary.svg` | `uid://cgj7hku6vseqm` | `uid://d2soscjrsfoxw` |
| `skill_tree_ui/figma/Components/beastbound/icons/heroes_attack.svg` | `icons/heroes_attack.svg` | `uid://bhekqy2lveid5` | `uid://be1pnfv14eo7i` |
| `skill_tree_ui/figma/Components/beastbound/icons/heroes_defense.svg` | `icons/heroes_defense.svg` | `uid://uu5fg2ayp3lm` | `uid://bwfnvpyhagjyp` |
| `map_assets/icons/heroes_check.svg` | `icons/heroes_check.svg` | `uid://br00esbas682j` | `uid://ds33xcpkffu11` |
| `skill_tree_ui/figma/Components/beastbound/icons/heroes_check.svg` | `icons/heroes_check.svg` | `uid://rywvmhaesuay` | `uid://ds33xcpkffu11` |
| `map_assets/scenario/background_decorations.svg` | `scenario/background_decorations.svg` | `uid://mens4beptqgi` | `uid://b33q6igfm7666` |
| `map_assets/scenario/background_forest.svg` | `scenario/background_forest.svg` | `uid://cmxbnhv0uok8l` | `uid://cdhe3ll246sfn` |
| `map_assets/scenario/overlay_battlefield.svg` | `scenario/overlay_battlefield.svg` | `uid://p75fwgk3jcud` | `uid://d0qu2ano6vb5t` |
| `map_assets/skills/divider_heading.svg` | `skills/divider_heading.svg` | `uid://c4hoctgm782nw` | `uid://b85iep3gy0dvw` |
| `map_assets/skills/divider_heroes.svg` | `skills/divider_heroes.svg` | `uid://bdofbe3vgfkqp` | `uid://c56evjf2djbs2` |
| `map_assets/skills/icon_skill_1.svg` | `skills/icon_skill_1.svg` | `uid://bplix0051j3r5` | `uid://fn57oxgxcg36` |
| `map_assets/skills/icon_skill_2.svg` | `skills/icon_skill_2.svg` | `uid://ccmhkfhychs4w` | `uid://ci43pujsakm1i` |
| `map_assets/skills/icon_skill_3.svg` | `skills/icon_skill_3.svg` | `uid://ddj2ge28rn2fj` | `uid://bmft611t2udbm` |
| `map_assets/skills/icon_skill_4.svg` | `skills/icon_skill_4.svg` | `uid://civwypxb5h6x3` | `uid://dfyawjso8uskf` |
| `map_assets/skills/marker_fyra.svg` | `skills/marker_fyra.svg` | `uid://cut6iqfxh1r3i` | `uid://b7nfhxxfpa8l` |
| `map_assets/skills/marker_tigran.svg` | `skills/marker_tigran.svg` | `uid://c0bs48i81xark` | `uid://bigfqje7qq8ps` |
| `map_assets/skills/slot_amber_backing.svg` | `skills/slot_amber_backing.svg` | `uid://faxspjnnuk5y` | `uid://bl761mp5dluxe` |
| `map_assets/skills/slot_coral_backing.svg` | `skills/slot_coral_backing.svg` | `uid://ck2y0gcq7wchh` | `uid://vgkbr2awxg5f` |
| `map_assets/skills/slot_lilac_backing.svg` | `skills/slot_lilac_backing.svg` | `uid://d20lvvya1fskt` | `uid://kbe6sivg3v3i` |
| `map_assets/skills/slot_violet_backing.svg` | `skills/slot_violet_backing.svg` | `uid://cmdp22gvjduhc` | `uid://tfnbg3b0y6qo` |
| `map_assets/ui/badge_boss.svg` | `ui/badge_boss.svg` | `uid://cusii80s3hlu1` | `uid://bufaw3nybf32k` |
| `map_assets/ui/bar_enemy_fill.svg` | `ui/bar_enemy_fill.svg` | `uid://bg6adl52i8xld` | `uid://b0xq40de34pcl` |
| `map_assets/ui/bar_enemy_track.svg` | `ui/bar_enemy_track.svg` | `uid://de3cipq3sadke` | `uid://brpbdorp1fevd` |
| `map_assets/ui/bar_hp_fill.svg` | `ui/bar_hp_fill.svg` | `uid://eo5jcrpctay5` | `uid://cwuqduse6abin` |
| `map_assets/ui/chip_combat.svg` | `ui/chip_combat.svg` | `uid://ocdu24qiosxh` | `uid://b8pha2vqedyis` |
| `map_assets/ui/chip_cooldown.svg` | `ui/chip_cooldown.svg` | `uid://mqxlit1f1w66` | `uid://d1ktha8dkd7oi` |
| `map_assets/ui/chip_wave.svg` | `ui/chip_wave.svg` | `uid://cjrg8c20130hh` | `uid://bspdowmlk5a8s` |
| `map_assets/ui/panel_character_status.svg` | `ui/panel_character_status.svg` | `uid://bkahgalblrev1` | `uid://by0wjiaskk7j5` |
| `map_assets/ui/panel_combat_controls.svg` | `ui/panel_combat_controls.svg` | `uid://cjj05t0dwcook` | `uid://b67q4g0a5r7du` |
| `map_assets/ui/panel_region_info.svg` | `ui/panel_region_info.svg` | `uid://cbc8cshvohn18` | `uid://dd8oxxdg7ptsm` |
| `map_assets/ui/panel_skills.svg` | `ui/panel_skills.svg` | `uid://d1o5bkkd4mpxn` | `uid://butuqhwgwst5a` |
| `map_assets/ui/skill_slot.svg` | `ui/skill_slot.svg` | `uid://cmkf8jaokmo6l` | `uid://di5bbher75b65` |
| `map_assets/ui/strip_region.svg` | `ui/strip_region.svg` | `uid://dc4617i1js7eb` | `uid://87hg00v2835d` |
| `map_assets/ui/strip_skills.svg` | `ui/strip_skills.svg` | `uid://crf5hd108ldni` | `uid://csbmte8cmbmgb` |
| `map_assets/ui/wave_track.svg` | `ui/wave_track.svg` | `uid://bjmqr4rut31r1` | `uid://2ylptkaddsjb` |
| `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/offense_locked.svg` | `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/defense_locked.svg` | — | — |
| `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/tactics_locked.svg` | `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/defense_locked.svg` | — | — |

Resultado conferido na árvore Git candidata à publicação: 498 imagens distintas, nenhuma cópia de conteúdo idêntico. Comparação com a base inicial: 356 imagens redundantes e 197 metadados removidos (553 arquivos, 450099 bytes); todos os 498 conteúdos gráficos originais preservados. Preservados ZIP original, artes exclusivas, dados, fontes, cenas e lógica. A validação Godot e análise de imagens únicas obsoletas não foram executadas nesta etapa. A equivalência é por bytes e parâmetros de importação, não por semelhança visual.

### Verificação estática pós-publicação

- Revisão de todos os 348 consumidores contra os 356 caminhos gráficos removidos e 197 UIDs retirados: zero referências textuais residuais. Zero metadados .import associados às imagens removidas permanecem na árvore.
- Oito caminhos citados nos consumidores não estavam presentes na árvore original nem na final (não foram excluídos pelo saneamento):
- `characters/ancient_treant/ancient_treant.png`
- `characters/emerald_guardian/emerald_guardian.png`
- `characters/forest_spirit/forest_spirit.png`
- `characters/mushroom/mushroom_green.png`
- `characters/slime/slime.png`
- `characters/wandering_root/wandering_root.png`
- `scenario/emerald_forest/forest_parallax.webp`
- `scenario/emerald_forest/ground_parallax.webp`
- Os nove consumidores desses caminhos permaneceram byte a byte inalterados. Confirmar a instalação local dos assets distribuídos separadamente e executar Godot antes de integrar a branch. A análise textual não prova que toda combinação dinâmica em execução existe.


## Limpeza complementar — export expandido do Figma

Removidas 67 imagens remanescentes exclusivamente de `Beastbound_UI_Export/` (42.986 bytes). Nenhuma possuía `.import` versionado. A inspeção direcionada das cenas principais e carregadores de interface não identificou consumidores diretos ou indiretos desse grupo. A busca indexada do GitHub é apenas complementar, não uma auditoria integral da branch. O ZIP original, fontes, licenças e CSS foram preservados; o conteúdo interno do ZIP não foi verificado. A versão anterior mantém todas as imagens recuperáveis pelo Git. Validação Godot e regressão pendentes; reverter este commit caso surja dependência residual.

Arquivos removidos:

- `Beastbound_UI_Export/Components/beastbound/characters/placeholder_brutus.png`
- `Beastbound_UI_Export/Components/beastbound/characters/placeholder_fyra.png`
- `Beastbound_UI_Export/Components/beastbound/characters/placeholder_luma.png`
- `Beastbound_UI_Export/Components/beastbound/characters/placeholder_mushroom.png`
- `Beastbound_UI_Export/Components/beastbound/characters/placeholder_niko.png`
- `Beastbound_UI_Export/Components/beastbound/characters/placeholder_slime.png`
- `Beastbound_UI_Export/Components/beastbound/characters/placeholder_tigran.png`
- `Beastbound_UI_Export/Components/beastbound/controls/button_control_active.svg`
- `Beastbound_UI_Export/Components/beastbound/controls/button_control_idle.svg`
- `Beastbound_UI_Export/Components/beastbound/controls/icon_repeat.svg`
- `Beastbound_UI_Export/Components/beastbound/controls/icon_repeat_on.svg`
- `Beastbound_UI_Export/Components/beastbound/controls/icon_resume.svg`
- `Beastbound_UI_Export/Components/beastbound/equipment/icons/amulet.png`
- `Beastbound_UI_Export/Components/beastbound/equipment/icons/armor.png`
- `Beastbound_UI_Export/Components/beastbound/equipment/icons/boots.png`
- `Beastbound_UI_Export/Components/beastbound/equipment/icons/helmet.png`
- `Beastbound_UI_Export/Components/beastbound/equipment/icons/pants.png`
- `Beastbound_UI_Export/Components/beastbound/equipment/icons/ring.png`
- `Beastbound_UI_Export/Components/beastbound/icons/heroes_minus.svg`
- `Beastbound_UI_Export/Components/beastbound/inventory/checkbox_locked.svg`
- `Beastbound_UI_Export/Components/beastbound/materials/quartz.png`
- `Beastbound_UI_Export/Components/beastbound/materials/root.png`
- `Beastbound_UI_Export/Components/beastbound/materials/slime.png`
- `Beastbound_UI_Export/Components/beastbound/materials/spore.png`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/connections/defense.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/connections/defense_extended.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/connections/offense.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/connections/offense_extended.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/connections/tactics.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/connections/tactics_extended.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/defense_01.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/defense_02.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/defense_03.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/defense_04.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/defense_05.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/offense_01.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/offense_02.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/offense_03.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/offense_04.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/offense_05.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/tactics_01.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/tactics_02.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/tactics_03.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/tactics_04.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/icons/tactics_05.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/defense_available.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/defense_done.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/defense_locked.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/defense_selected.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/offense_available.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/offense_done.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/offense_selected.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/tactics_available.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/tactics_done.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/nodes/tactics_selected.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/ui/available.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/ui/board_decoration.svg`
- `Beastbound_UI_Export/Components/beastbound/skill_tree/ui/selected.svg`
- `Beastbound_UI_Export/Components/beastbound/skills/icon_skill_1.png`
- `Beastbound_UI_Export/Components/beastbound/skills/icon_skill_2.png`
- `Beastbound_UI_Export/Components/beastbound/skills/icon_skill_3.png`
- `Beastbound_UI_Export/Components/beastbound/skills/icon_skill_4.png`
- `Beastbound_UI_Export/Components/beastbound/ui/button_map.svg`
- `Beastbound_UI_Export/Components/beastbound/ui/button_map_wide.svg`
- `Beastbound_UI_Export/Components/beastbound/ui/heroes_action_remove.svg`
- `Beastbound_UI_Export/Components/beastbound/ui/icon_arrow_right.svg`
- `Beastbound_UI_Export/Components/beastbound/ui/icon_map_folded.svg`


## Demo Dobo UI — uso local experimental

O importador `tools/install_cartoon_demo.ps1` extrai oito PNGs originais da demo Fantasy RPG UI Pack (dobo_ui) para `ui/cartoon_demo/`, sem alterar a arte. Os arquivos não são versionados nem distribuídos junto ao código. A skin consulta recursos importados no Godot e mantém o Royal Emerald quando faltarem arquivos. A licença do pacote restringe a redistribuição dos assets como arquivos; cada desenvolvedor deve obter sua própria cópia autorizada. Nenhuma alteração em assets do Beastbound.
