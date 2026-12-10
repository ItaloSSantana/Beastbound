# Chest rewards

Enemy defeats grant XP only. Wave completion rolls 5% for a free chest. Chests expire on run restart. Victory offers a final chest; claiming costs 10 of 100 persistent energy, skipping is free. No regeneration yet. Loot and costs are provisional. UI and regression require local Godot validation. Legacy reward and automatic advancement tests need migration.

Final chest timeout: 10 real-time seconds, owned by global combat manager; expiration skips the chest without spending energy and advances or repeats normally. Countdown is restored when returning to Adventure.
