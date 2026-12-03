# Progressão

## Progressão realmente implementada

Cada perfil tem `level` e XP acumulado. `ExperienceProgression.required_xp_for_level(level)` calcula `80 + max(0

## Progressão da campanha (adicionada em 2026-12-03)

A campanha do mapa é independente do XP individual dos heróis documentado acima. MapProgression mantém capítulo liberado, IDs de fase concluídos/atual e dificuldade por fase apenas durante a sessão. O estado inicial é 1-1/1-2 concluídas e 1-3 atual. Cada fase possui wave_count configurado (15 provisório por fase, faixa aceita 10–20); a conclusão da fase atual libera a próxima. Não há salvamento permanente, requisitos definitivos de desbloqueio ou balanceamento de ondas. Detalhes: SYSTEMS/MAP.md.
