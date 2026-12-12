# Progressão

A progressão tem dois eixos independentes: campanha do Mapa e evolução individual de heróis.

## Campanha

MapProgression acompanha capítulo liberado, fase atual, fases concluídas e dificuldade por fase. Em uma instalação sem arquivo salvo, o estado inicial é a fase 1-1, sem conclusão anterior. A campanha é salva em `user://map_progression.cfg`; portanto, sobrevive ao fechamento do jogo.

As fases avançam em sequência. Completar a fase 10 libera o capítulo seguinte. Os totais de ondas por posição de fase são 10, 10, 10, 12, 12, 12, 15, 15, 15 e 20. Chefes e modificadores de dificuldade estão descritos em [Mapa](MAP.md) e [Combate](COMBAT.md).

Normal é a dificuldade inicial disponível. Difícil e Extremo têm modificadores implementados, mas não há fluxo ativo observado para desbloqueá-los.

## Heróis e XP

Em um novo jogo, os cinco heróis são criados no nível 1, com 0 XP, vida cheia, atributos-base e sem talentos investidos. O saldo inicial é de 300 moedas. Saves existentes mantêm os níveis, XP e saldo persistidos; iniciar o jogo novamente não reinicia o progresso.

Cada perfil guarda nível e XP acumulado. ExperienceProgression.required_xp_for_level(level) calcula a necessidade como 80 + 20 × max(0, level − 1). HeroRoster distribui XP de acordo com os resultados comunicados pelo RewardManager.

O crescimento por nível usa a base do perfil: vida +3%, ataque +2,5% e defesa +2% por nível adicional. Nível e XP são persistidos pelo HeroRoster.

Consulte [Heróis e equipe](HEROES.md), [Recompensas e XP](REWARDS_AND_XP.md) e [Mapa](MAP.md).

## Correção em andamento: saúde ao subir de nível

O recálculo de atributos mantém a saúde em zero para heróis derrotados; para heróis vivos, a diferença de vida máxima é adicionada à vida atual. A integração completa dos novos atributos, equipamentos e balanceamento continua pendente.

O resolvedor de atributos aceita valores aditivos por origem, uma subchave `percent` de percentuais somados e uma subchave `multiply` de fatores multiplicados. A ordem é `(base + aditivos) × (1 + soma dos percentuais) × produto dos fatores`; as origens previstas são equipamentos, habilidades, afinidade e efeitos temporários. Isso estabelece o contrato de cálculo, mas não significa que todas essas origens já estejam integradas ao jogo.

O perfil pode consultar esse mesmo resolvedor e copia os modificadores ao criar o combatente, evitando compartilhamento acidental de dicionários. A interface de equipamentos ainda não fornece esses modificadores.

O combatente mantém a vida-base separada da vida máxima efetiva. Ao recalcular, preserva o dano recebido e não ressuscita um combatente derrotado; alterações de nível atualizam novamente a vida efetiva sem acumular bônus.

Na ficha interativa, as seis categorias mostram os valores disponíveis no resolvedor; as prévias do editor permanecem demonstrativas. O poder de combate é uma estimativa provisória: quatro vezes o dano esperado por segundo, considerando crítico, mais metade da vida ponderada por defesas, redução, esquiva, bloqueio e resistência elemental média. Não estima habilidades ou cura e não garante vitória. A composição de dano físico detalha base, crescimento e contribuição marginal por origem; atributos sem consumidor de combate não devem ser interpretados como mecânicas implementadas.
