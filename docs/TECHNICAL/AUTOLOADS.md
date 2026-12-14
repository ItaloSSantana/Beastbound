# Autoloads

`project.godot` declara os autoloads abaixo. A instância global `GameManager` aponta para `scripts/combat/combat_manager.gd`.

| Nome | Script | Responsabilidade e estado |
| --- | --- | --- |
| `SaveManager` | `scripts/persistence/save_manager.gd` | Publicação atômica, journal de transações e snapshots/recuperação de domínios persistentes. |
| `HeroRoster` | `scripts/heroes/hero_roster.gd` | Recrutamentos, fila de apresentação, perfis, seleção, equipe, nível, XP, talentos e loadouts; lê/grava `user://hero_roster.cfg`. |
| `RewardManager` | `scripts/rewards/reward_manager.gd` | Recompensas, moedas, energia, inventário, equipamentos, missões e recibos idempotentes de marcos; lê/grava `user://economy.cfg`. |
| `MapProgression` | `scripts/map/map_progression.gd` | Campanhas independentes por dificuldade, marcos pendentes e migração v1/v2; lê/grava `user://map_progression.cfg`. |
| `GameManager` | `scripts/combat/combat_manager.gd` | Autoridade única da batalha, ondas, timers, pausa/repetição e estado usado pela apresentação. |
| `OfflineProgression` | `scripts/progression/offline_progression_manager.gd` | Checkpoint do ciclo mobile, histórico, estimativa offline, resgate idempotente e restauração segura da fase/onda. |
| `BestiaryManager` | `scripts/bestiary/bestiary_manager.gd` | Descoberta/região e contagem de derrotas idempotente; lê/grava `user://bestiary_state.cfg`. |
| `BattleHistoryManager` | `scripts/combat/battle_history_manager.gd` | Agrega métricas por combate, publica relatório e mantém os 50 registros recentes e estatísticas vitalícias em `user://battle_history.cfg`. |
| `PermanentProgressManager` | `scripts/progression/permanent_progress_manager.gd` | Resolve conquistas e objetivos de Resources com marcos, segredos, pré-requisitos, recibos de evento e save em `user://permanent_progress.cfg`. |
| `CollectionManager` | `scripts/collections/collection_manager.gd` | Mantém aquisições/descobertas sem duplicar autoridade do Bestiário; consulta posse atual aos sistemas existentes e salva `user://collection_state.cfg`. |
| `BuildPresets` | `scripts/build_presets/build_presets_autoload.gd` | Fachada dos presets e aplicação de loadout coordenada entre roster e economia; core em `scripts/build_presets/build_preset_manager.gd`. |
| `Stage6EventBridge` | `scripts/progression/stage6_event_bridge.gd` | Conecta eventos confirmados dos domínios aos objetivos/conquistas e coleções; baselines e recibos evitam contagem retroativa ou repetição em retries. |

`Main.tscn` contém também `ProgressionEventOverlay`, responsável apenas por apresentar eventos enviados pelos autoloads. Não é autoload: acompanha a vida do shell visual e não possui regras de recompensa ou elegibilidade.

Trocar de cena não destrói os autoloads. Para persistência e fluxo entre cenas, veja [Arquitetura](../ARCHITECTURE.md), [saves](SAVE_ARCHITECTURE.md) e [Interface e navegação](../SYSTEMS/UI_AND_NAVIGATION.md).
