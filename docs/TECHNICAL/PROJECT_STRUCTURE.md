# Estrutura do projeto

```text
project.godot                         Configuração Godot e autoloads
Gameplay_Mobile_1080x1920.tscn        Cena principal da Aventura/combate
Heroes.tscn / Equipment.tscn          Telas de Heróis e Inventário visual exportado (nome legado)
InventoryExpanded.tscn                Inventário expandido
scenes/map/Map.tscn                    Tela de campanha
scripts/combat/                        Manager, ondas, dados, balanceamento e apresentação
scripts/map/                            Catálogo, progressão e interface do Mapa
scripts/heroes/                         Perfis e composição da equipe
scripts/rewards/                        Recompensas, XP e catálogo de itens
scripts/ui/                             Navegação, UI de inventário, feedback, equipamentos e Safe Area
revision_assets/                        Revisões visuais locais de Aventura/combate/equipamentos
map_assets/                             Assets próprios da tela de Mapa
ui/, characters/, backgrounds/, fonts/ Recursos e artes do projeto
tests/                                  Scripts SceneTree de integração/regressão
docs/                                   Arquitetura, sistemas, referência técnica e design
.codex/agents/                          Papéis locais do Codex para o projeto
```

`Equipment.tscn` usa `scripts/ui/inventory_visual_feedback.gd` para seleção visual única, alternância do checkbox sem ação associada e indicador de rolagem customizado. `docs/README.md` indexa as referências. Os assets e os scripts devem ser consultados no código antes de assumir que um elemento visual tem comportamento de jogo.
