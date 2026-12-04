# Recompensas e XP

## Recompensas por inimigo

EnemyRewardCatalog define moedas, XP e itens por tipo de inimigo. RewardManager.register_enemy_defeat evita duplicar a recompensa do inimigo, credita moedas e itens imediatamente e acumula o XP por participante para a onda. Ao concluir a onda, RewardManager.complete_wave distribui esse XP aos heróis pelo HeroRoster e fecha o resumo da onda.

O catálogo de itens atual contém dois materiais. Valores e drops estão centralizados em scripts/rewards/enemy_reward_catalog.gd e scripts/rewards/item_catalog.gd; os resultados ficam em memória.

## Progressão de nível

ExperienceProgression.required_xp_for_level(level) retorna 80 + 20 × max(0, level − 1) XP para o próximo nível. O perfil recebe XP e atualiza seu nível. Não foi observado escalonamento de atributos de combate como consequência do nível.

## Limites

Moedas e itens são creditados por inimigo; o XP acumulado é concedido quando a onda termina. A tela de fim de batalha consome o resumo produzido pela conclusão da onda. Moedas, XP e inventário não são persistidos entre sessões. Regras de chefe e composição das ondas estão em [Combate](COMBAT.md); a campanha e os totais de ondas estão em [Mapa](MAP.md).

## Arquivos principais

- scripts/rewards/reward_manager.gd — acúmulo e crédito de resultados.
- scripts/rewards/enemy_reward_catalog.gd — valores e drops por inimigo.
- scripts/rewards/item_catalog.gd — itens aceitos.
- scripts/rewards/experience_progression.gd — XP por nível.
- scripts/heroes/hero_roster.gd, scripts/heroes/hero_profile.gd — destinatários e dados de XP.