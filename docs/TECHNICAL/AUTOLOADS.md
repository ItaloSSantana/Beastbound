# Autoloads

`project.godot` declara os autoloads abaixo. A instância global `GameManager` aponta para `scripts/combat/combat_manager.gd`.

| Nome | Script | Responsabilidade e estado |
| --- | --- | --- |
| `HeroRoster` | `scripts/heroes/hero_roster.gd` | Recrutamentos, fila de apresentação, perfis, seleção, equipe, nível, XP, talentos e loadouts; lê/grava `user://hero_roster.cfg`. |
| `RewardManager` | `scripts/rewards/reward_manager.gd` | Recompensas, moedas, energia, inventário, equipamentos, missões e recibos idempotentes de marcos; lê/grava `user://economy.cfg`. |
| `MapProgression` | `scripts/map/map_progression.gd` | Campanhas independentes por dificuldade, marcos pendentes e migração v1/v2; lê/grava `user://map_progression.cfg`. |
| `GameManager` | `scripts/combat/combat_manager.gd` | Autoridade única da batalha, ondas, timers, pausa/repetição e estado usado pela apresentação. |

`Main.tscn` contém também `ProgressionEventOverlay`, responsável apenas por apresentar eventos enviados pelos autoloads. Não é autoload: acompanha a vida do shell visual e não possui regras de recompensa ou elegibilidade.

Trocar de cena não destrói os autoloads. Para persistência e fluxo entre cenas, veja [Arquitetura](../ARCHITECTURE.md) e [Interface e navegação](../SYSTEMS/UI_AND_NAVIGATION.md).
