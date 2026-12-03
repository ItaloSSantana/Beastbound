# Configuração mobile

## Configuração do projeto

Em `project.godot`: viewport lógico 1080 × 1920; override de janela 432 × 768; stretch `canvas_items`; aspecto `keep`; orientação handheld `1` (retrato no alvo Godot); renderizador `gl_compatibility` também para mobile. Cena principal é Aventura.

## Safe Area

`scripts/ui_safe_area.gd` consulta `DisplayServer.get_display_safe_area()` somente quando `OS.has_feature("android")`
