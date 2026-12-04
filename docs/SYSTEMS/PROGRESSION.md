# Progressão

A progressão tem dois eixos independentes: campanha do Mapa e evolução individual de heróis.

## Campanha

MapProgression acompanha capítulo liberado, fase atual, fases concluídas e dificuldade por fase. Em uma instalação sem arquivo salvo, o estado inicial é a fase 1-1, sem conclusão anterior. A campanha é salva em `user://map_progression.cfg`; portanto, sobrevive ao fechamento do jogo.

As fases avançam em sequência. Completar a fase 10 libera o capítulo seguinte. Os totais de ondas por posição de fase são 10, 10, 10, 12, 12, 12, 15, 15, 15 e 20. Chefes e modificadores de dificuldade estão descritos em [Mapa](MAP.md) e [Combate](COMBAT.md).

Normal é a dificuldade inicial disponível. Difícil e Extremo têm modificadores implementados, mas não há fluxo ativo observado para desbloqueá-los.

## Heróis e XP

Cada perfil guarda nível e XP acumulado. ExperienceProgression.required_xp_for_level(level) calcula a necessidade como 80 + 20 × max(0, level − 1). HeroRoster distribui XP de acordo com os resultados comunicados pelo RewardManager.

O código atualiza nível e XP, mas os atributos de combate do herói não escalam com o nível no código observado. Perfis, equipe e XP permanecem em memória e não são salvos entre sessões.

Consulte [Heróis e equipe](HEROES.md), [Recompensas e XP](REWARDS_AND_XP.md) e [Mapa](MAP.md).