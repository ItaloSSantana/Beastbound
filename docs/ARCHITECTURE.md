# Arquitetura

## Fontes de estado

`project.godot` declara quatro autoloads:

| Autoload | Responsabilidade observada |
| --- | --- |
| `GameManager` | Instancia `scripts/combat/combat_manager.gd`; mantém simulação, estado da batalha, ondas e timers. |
| `MapProgression` | Mantém catálogo/estado da campanha e salva progresso e dificuldade em `user://map_progression.cfg`. |
| `HeroRoster` | Mantém perfis, seleção, equipe e XP durante a execução atual. |
| `RewardManager` | Registra recompensas e mantém moedas/inventário durante a execução atual. |

`GameManager` é a autoridade única da batalha. `WaveManager` agenda ondas; `CombatBalance` calcula composições/atributos; `EnemyCatalog` cria unidades; `CombatantData` contém atributos e regras de dano/efeitos.

## Fluxo de início e apresentação

`MapController` valida a fase escolhida e pede confirmação ao substituir uma batalha ativa. A chamada chega ao `GameManager`, que configura o `WaveManager` para a fase. `combat_scene_presenter.gd` conecta os sinais do manager à `combat_ui.gd` e `JourneyController`.

A navegação troca a cena de apresentação, não o autoload. Uma batalha não pausada continua avançando quando o Mapa ou outra tela está aberta. Ao voltar à Aventura, o presenter consulta o estado mantido pelo manager e recompõe as vistas. Essa reconstrução reinicia elementos puramente visuais da caminhada/cenário.

## Persistência e limites

`MapProgression` lê e grava em `user://map_progression.cfg`. Não há persistência ativa encontrada para uma batalha em andamento, equipe/perfis, XP, moedas ou inventário. `combat_session.gd` contém lógica de snapshot, mas não foi encontrado uso no fluxo ativo.

O inventário possui controles de seleção, bloqueio e descarte. Equipamentos, crafting e ativação de habilidades do herói ainda não alteram a simulação. Para estados exatos por sistema, consulte `SYSTEMS/` e [Autoloads](TECHNICAL/AUTOLOADS.md).