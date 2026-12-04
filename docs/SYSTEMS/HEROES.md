# Heróis

## Perfis e catálogo

HeroRoster é o estado global dos perfis de heróis. O catálogo atual contém cinco perfis, com dados de nível, XP e atributos usados para criar combatentes. CharacterCatalog.TEMPORARY_UNLOCK_ALL está ativo e torna acessíveis heróis que aparecem como bloqueados na definição do catálogo; esses bloqueios não representam uma progressão de desbloqueio funcional nesta configuração.

A tela Heroes.tscn apresenta os perfis e permite selecionar o herói em foco. A seleção é mantida em memória.

## XP e combate

HeroRoster distribui XP aos participantes quando uma onda é concluída. O cálculo do próximo nível está em ExperienceProgression.required_xp_for_level. Aumentar nível atualiza o perfil, mas os atributos de combate não são recalculados por nível no código observado.

get_combat_party converte os IDs da equipe em unidades para GameManager. A equipe atual é aplicada quando o presenter de combate é construído/carregado; não há salvamento persistente de perfis, equipe ou XP.

## Arquivos principais

- scripts/heroes/hero_roster.gd — perfis, foco, equipe e distribuição de XP.
- scripts/heroes/hero_profile.gd — dados do perfil e criação do combatente.
- scripts/combat/character_catalog.gd — catálogo e flag temporária de liberação.
- scripts/rewards/experience_progression.gd — fórmula de XP.
- Heroes.tscn — interface de seleção.

O limite e as operações da equipe estão em [Equipe](TEAM.md); o fluxo de prêmios está em [Recompensas e XP](REWARDS_AND_XP.md).