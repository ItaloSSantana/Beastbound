# Configuração mobile

## Projeto

`project.godot` define viewport lógico `1080 × 1920`, override de janela `432 × 768`, stretch `canvas_items`, aspecto `keep`, orientação handheld de retrato e renderer GL Compatibility. A cena principal é `Gameplay_Mobile_1080x1920.tscn`.

## Safe Area

`scripts/ui_safe_area.gd` consulta `DisplayServer.get_display_safe_area()` somente em Android. A cena principal, `Heroes.tscn` e `scenes/map/Map.tscn` referenciam esse script. `Equipment.tscn` e `InventoryExpanded.tscn` não o referenciam atualmente. Portanto, não se deve descrever a Safe Area como aplicada uniformemente a todas as telas.

Não foi feita nesta auditoria uma inspeção de build/export em aparelho. Para a configuração efetiva, confirme também as opções de export do projeto.