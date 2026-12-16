# Estrutura do projeto

```text
project.godot                         Configuração Godot e autoloads
Main.tscn                             Shell persistente e cena inicial
Gameplay_Mobile_1080x1920.tscn        Tela da Aventura/combate
Heroes.tscn / Equipment.tscn          Telas de Heróis e Inventário visual exportado (nome legado)
scenes/map/Map.tscn                    Tela de campanha
scripts/combat/                        Manager, ondas, dados, balanceamento e apresentação
scripts/map/                            Catálogo, progressão e interface do Mapa
scripts/heroes/                         Perfis e composição da equipe
scripts/rewards/                        Recompensas, XP e catálogo de itens
scripts/ui/                             Navegação, UI de inventário, feedback, equipamentos e Safe Area
map_assets/                             Assets próprios da tela de Mapa
ui/, characters/, backgrounds/, fonts/ Recursos e artes do projeto
tests/                                  Scripts SceneTree de integração/regressão
docs/                                   Arquitetura, sistemas, referência técnica e design
.codex/agents/                          Papéis locais do Codex para o projeto
```

`Equipment.tscn` usa `scripts/ui/inventory_visual_feedback.gd` para o inventário oficial, incluindo seleção, filtros, bloqueios, descarte e rolagem, integrado ao RewardManager. `docs/README.md` indexa as referências. Os assets e os scripts devem ser consultados no código antes de assumir que um elemento visual tem comportamento de jogo.

Os exports Figma e o protótipo HTML são referências preservadas, não cenas de execução do Godot. O inventário expandido antigo, seus controladores e dados demonstrativos foram removidos; o inventário oficial permanece em `Equipment.tscn`.

## Saneamento de 15/12/2026

A tela de habilidades mantém `skill_tree_ui/skill_tree_preview.tscn`, ligada a `skill_progression.gd`; os controladores e JSONs da árvore ramificada foram removidos. `GameManager` é a fonte do estado de combate; o antigo `combat_session.gd` sem consumidor foi removido. `enemy_sprite_animation.gd` substitui o animador específico de slime. Navegação e adaptador de cabeçalho ainda são usados em cenas/shell, portanto preservados. Fontes e ícones compartilhados do Figma permanecem.
