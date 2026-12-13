# Recompensas e XP

## Combate e progressão

`EnemyRewardCatalog` define moedas, XP e itens por tipo de inimigo. `RewardManager.register_enemy_defeat` evita creditar duas vezes a mesma instância, concede moedas/itens e acumula XP para os participantes da onda; `complete_wave` distribui XP pelo HeroRoster. Heróis bloqueados não podem receber XP. Os materiais `slime_jelly` e `mushroom_spore`, probabilidades e quantidades seguem seus catálogos existentes.

Ao vencer uma fase, as métricas diárias/semanais contam vitórias como antes; marcos de Jornada acompanham fases inéditas e capítulos concluídos por dificuldade. `unique_phases` representa primeira conclusão de cada fase em cada campanha de dificuldade, e `chapters` cada conclusão de capítulo em uma dificuldade. Repetições não aumentam as métricas inéditas. Consultar [Missões](MISSIONS.md).

## Recompensas de campanha

`CampaignRewardCatalog` separa primeira conclusão, conclusão de capítulo e conclusão de dificuldade das recompensas de inimigos, ondas e baús. Chaves de recibo contêm dificuldade e identificador do marco e são salvas junto à economia em `user://economy.cfg`. O recebimento valida moedas/energia/itens/capacidade, aplica a recompensa e grava o recibo; uma falha ao salvar reverte a alteração. O recibo torna a operação idempotente após reinicialização.

O catálogo de primeiros marcos está intencionalmente desabilitado e sem valores econômicos até aprovação do balanceamento. No combate ativo e no cálculo offline, o RewardManager aplica as faixas de moeda, rolagens de itens e probabilidades existentes nos catálogos. Drops seguem o roteador configurado e entram uma única vez em Inventário/Reserva. O resgate offline reproduz probabilidades elegíveis; não abre baús pagos, não concede primeira conclusão e não inventa itens. Não foram alterados valores nem probabilidades de produção.

## XP e persistência

`ExperienceProgression.required_xp_for_level(level)` retorna 80 + 20 × max(0, level − 1) XP. O nível recalcula atributos conforme as regras já existentes. Moedas, itens, energia, equipamentos, missões e recibos de campanha persistem em `user://economy.cfg`; perfis, equipe, níveis, talentos, loadouts, recrutamentos e fila de recrutamento ficam em `user://hero_roster.cfg`; progresso de campanha, dificuldade e modais de campanha pendentes ficam em `user://map_progression.cfg`. `SaveManager` fornece escritas atômicas, snapshots recuperáveis e journal; a reivindicação offline transaciona economia, elenco, vínculo e recibo. Veja [Arquitetura de saves](../TECHNICAL/SAVE_ARCHITECTURE.md).

O farm offline só usa fase previamente concluída, amostras reais recentes e uma taxa conservadora pelo limite inferior de Wilson. Recompensas de primeira conclusão, baús e gastos não são processados. Moedas e itens utilizam o resolvedor de produção e o catálogo de drops, sem criar entidades ou avançar o combate. O Balance Optimizer não modela integralmente conta e recompensas idle; ver [Progressão offline](OFFLINE_PROGRESSION.md).

O armazenamento agora tem capacidade inicial de 40 para Inventário e Reserva, catálogo de expansão provisório até 100, regras configuráveis de roteamento e fila sem perda quando ambos os espaços lotam. Equipamentos podem ser transferidos, fabricados ou desmontados através do Ferreiro; custos/retornos são provisórios e estão documentados em [Ferreiro](FORGE.md). O Balance Optimizer ainda não reproduz esses parâmetros econômicos.

## Arquivos principais

- `scripts/rewards/reward_manager.gd` — combate, economia, itens e recibos.
- `scripts/rewards/campaign_reward_catalog.gd` — marcos configuráveis, sem valores habilitados.
- `scripts/rewards/enemy_reward_catalog.gd`, `scripts/rewards/item_catalog.gd` — recompensas atuais e itens.
- `scripts/rewards/experience_progression.gd` e `scripts/heroes/hero_roster.gd` — XP.
- `tests/test_campaign_reward_integration.gd`, `tests/test_rewards.gd`, `tests/test_rewards_integration.gd`.
