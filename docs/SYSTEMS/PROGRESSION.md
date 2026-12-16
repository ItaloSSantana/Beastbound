# Progressão

A progressão reúne a campanha do Mapa e a evolução individual dos heróis. A campanha tem curso independente para Normal, Difícil e Extremo; conta, equipe, inventário e recursos continuam compartilhados.

## Campanha por dificuldade

MapProgression mantém para cada dificuldade as fases concluídas, capítulos liberados e concluídos, cursor atual e resgates de primeira conclusão. Normal começa disponível em 1-1. Concluir a campanha Normal (atualmente quatro capítulos) libera Difícil em 1-1; concluir Difícil libera Extremo em 1-1; concluir Extremo conclui a campanha atualmente disponível. As fases concluídas em outra dificuldade não são herdadas. A fase concluída mais recente continua disponível para farm, mesmo quando a campanha daquela dificuldade não tem próxima fase.

O estado selecionado, as três campanhas e a fila pendente de modais são gravados em `user://map_progression.cfg`. A versão 1, que não separava dificuldade de forma confiável, migra as conclusões para Normal. A migração libera Difícil somente quando Normal está realmente completo; registros antigos de escolha de dificuldade não inventam conclusões ou desbloqueios. Saves v2 são atualizados para v3, acrescentando fila durável de marcos.

Os marcos de dificuldade e campanha são persistidos até o overlay apresentar o modal e consumi-los. Recrutamentos usam a fila própria de HeroRoster. Isso evita perder apresentações se o jogo reiniciar entre a conquista e a abertura da interface.

## Recrutamento

Maeron e Nyrelle (IDs legados `tigran` e `fyra`) começam disponíveis. Serenna (`luma`) é recrutada na primeira conclusão de Normal 1-3, Bramor (`brutus`) em Normal 1-5 e Dastan (`niko`) em Normal 1-7. Repetição de fase e progresso em outra dificuldade não repetem nem satisfazem esses requisitos. O catálogo está em [Recrutamento](RECRUITMENT.md).

Saves de roster v2/v3, criados enquanto todos os heróis estavam temporariamente disponíveis, migram para v4. Preserva heróis iniciais, membros da equipe, herói selecionado, nível/XP, talentos, habilidades, equipamentos e vínculos investidos. Progresso de campanha já elegível desbloqueia silenciosamente os personagens correspondentes, sem repetir modais. Os demais desbloqueios temporários não usados são removidos. Detalhes em [Migração](../TECHNICAL/SAVE_MIGRATION.md).

## Heróis e XP

Cada perfil guarda nível e XP acumulado. `ExperienceProgression.required_xp_for_level(level)` calcula 80 + 20 × max(0, level − 1) + 8 × max(0, level − 12)². HeroRoster distribui XP aos participantes informados pelo RewardManager. Nível e XP persistem em `user://hero_roster.cfg`.

O crescimento por nível usa a base do perfil: vida +3%, ataque +2,5% e defesa +2% por incremento efetivo: min(offset, 20) + 0,55 × max(0, offset − 20), com offset = nível − 1. Para atributos, contrato e limitações existentes, consulte [Heróis](HEROES.md) e [Recompensas e XP](REWARDS_AND_XP.md).

## Atributos e limites atuais

O resolvedor aceita valores aditivos por origem, subchave `percent` (percentuais somados) e `multiply` (fatores multiplicados). Ordem: `(base + aditivos) × (1 + soma dos percentuais) × produto dos fatores`. O perfil copia os modificadores ao criar o combatente. Equipamentos e talentos fornecem modificadores pelas origens existentes; consultar os respectivos sistemas para limitações.

O combatente mantém a vida-base separada da vida máxima efetiva. Ao recalcular, preserva o dano recebido e não ressuscita um combatente derrotado; alterações de nível atualizam a vida sem acumular bônus.

Na ficha interativa, as categorias mostram valores disponíveis no resolvedor; as prévias do editor permanecem demonstrativas. O poder de combate é uma estimativa provisória: quatro vezes o dano esperado por segundo, considerando crítico, mais metade da vida ponderada por defesas, redução, esquiva, bloqueio e resistência elemental média. Não estima habilidades ou cura e não garante vitória. A composição de dano físico detalha base, crescimento e contribuição marginal por origem; atributos sem consumidor não indicam mecânica implementada.

## Talentos e repetição (15/12/2026)

A progressão de talentos usa grupos de nível 1 a 100, com 28 opções investíveis; consulte [Talentos](PASSIVES_AND_PROGRESSION.md). O avanço após replay utiliza a fase efetivamente concluída como referência, sem saltar para a fronteira da campanha. A correção de replay foi validada manualmente pelo usuário; regressão das novas regras de talentos permanece pendente.

## Contrato para o simulador

O simulador independente deve manter estados separados por dificuldade, completar a fase/capítulo/campanha na mesma regra do jogo, contar apenas primeira conclusão para recrutamentos e recompensas inéditas, respeitar a disponibilidade dos heróis, e preservar conta, inventário e elenco ao trocar dificuldade. O contrato está detalhado em [Progressão no simulador](../TECHNICAL/PROGRESSION_SIMULATOR_CONTRACT.md). Nenhuma busca de balanceamento foi executada nesta etapa.
