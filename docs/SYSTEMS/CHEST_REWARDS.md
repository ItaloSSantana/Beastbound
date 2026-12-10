# Chest rewards

Enemy defeats grant XP only. Wave completion rolls 5% for a free chest. Chests expire on run restart. Victory offers a final chest; claiming costs 10 of 100 persistent energy, skipping is free. No regeneration yet. Loot and costs are provisional. UI and regression require local Godot validation. Legacy reward and automatic advancement tests need migration.

Final chest timeout: 10 real-time seconds, owned by global combat manager; expiration skips the chest without spending energy and advances or repeats normally. Countdown is restored when returning to Adventure.

## Energy regeneration

One point per 300 seconds, capped at 100. The next recovery Unix timestamp is saved with economy data; elapsed offline intervals are credited on load. Spending from full starts a new interval; further spending preserves the interval. Legacy saves without a timestamp start a fresh interval. Local clock changes are not server-authoritative; forward changes can accelerate recovery, while backward changes reset an implausibly distant deadline. Header shows the next recovery countdown.
