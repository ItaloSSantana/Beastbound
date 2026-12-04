# Autoloads

`project.godot` declara os autoloads abaixo. A instância global `GameManager` aponta para `scripts/combat/combat_manager.gd`.

| Nome | Script | Responsabilidade e estado |
| --- | --- | --- |
| `HeroRoster` | `scripts/heroes/hero_roster.gd` | Perfis, seleção, equipe e XP durante a execução; sem persistência entre execuções encontrada. |
| `RewardManager` | `scripts/rewards/reward_manager.gd` | Recompensas, moedas e inventário em memória. |
| `MapProgression` | `scripts/map/map_progression.gd` | Catálogo/estado da campanha, fase e dificuldade; lê/grava `user://map_progression.cfg`. |
| `GameManager` | `scripts/combat/combat_manager.gd` | Autoridade única da batalha, ondas, timers, pausa/repetição e estado usado pela apresentação. |

Trocar de cena não destrói os autoloads. Para persistência e fluxo entre cenas, veja [Arquitetura](../ARCHITECTURE.md) e [Interface e navegação](../SYSTEMS/UI_AND_NAVIGATION.md).