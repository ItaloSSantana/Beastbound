# Estrutura do projeto

```text
project.godot                         Configuração

## Arquivos do Mapa

- scenes/map/Map.tscn: cena de Mapa derivada do export do Figma.
- scripts/map/: dados de capítulo/fase, estado de campanha, controlador visual e seletor de dificuldade.
- map_assets/: SVGs do export de Mapa isolados dos assets existentes.
- tests/test_map_progression.gd e tests/test_map_integration.gd: verificações de catálogo, navegação e fluxo.
