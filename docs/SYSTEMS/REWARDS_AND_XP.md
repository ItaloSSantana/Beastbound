# Recompensas e XP

## Recompensas por inimigo

`EnemyRewardCatalog` define moedas, XP e itens por tipo de inimigo. `RewardManager.register_enemy_defeat` evita repetir recompensas para a mesma instância, credita moedas e itens na sessão e acumula o XP dos participantes para a onda. Ao concluir a onda, `RewardManager.complete_wave` distribui o XP pelo `HeroRoster` e fecha o resumo.

Os itens recebidos são registrados diretamente no armazenamento usado pela tela oficial do Inventário (`Equipment.tscn`). Quantidades acumulam por ID. `inventory_changed` e `item_lock_changed` atualizam a interface. A tela não cria um segundo registro. Para descarte em lote, `RewardManager.discard_items` valida todas as pilhas antes de remover qualquer uma, rejeitando itens bloqueados, ausentes, duplicados ou inválidos.

O catálogo tem `slime_jelly` (Gelatina de Slime) e `mushroom_spore` (Esporo de Cogumelo), ambos materiais. Valores e probabilidades continuam centralizados em `scripts/rewards/enemy_reward_catalog.gd`; `scripts/rewards/item_catalog.gd` associa nomes, categorias e ícones. Esta integração não muda as chances de drop.

## Progressão de nível

`ExperienceProgression.required_xp_for_level(level)` retorna 80 + 20 × max(0, level − 1) XP para o próximo nível. O perfil recebe XP e atualiza seu nível. Não foi observado escalonamento de atributos de combate como consequência do nível.

## Limites

Moedas e itens são creditados por inimigo; o XP acumulado é concedido quando a onda termina. Moedas, XP e inventário permanecem em memória e não são persistidos entre sessões. A capacidade de 40 pilhas é apresentada pela tela, mas o recebimento de loot ainda não a impõe. Regras de chefe e composição das ondas estão em [Combate](COMBAT.md); campanha e totais de ondas estão em [Mapa](MAP.md).

## Arquivos principais

- `scripts/rewards/reward_manager.gd` — acúmulo, crédito e descarte de resultados.
- `scripts/rewards/enemy_reward_catalog.gd` — valores e drops por inimigo.
- `scripts/rewards/item_catalog.gd` e `scripts/rewards/item_definition.gd` — itens, categorias e ícones aceitos.
- `scripts/rewards/experience_progression.gd` — XP por nível.
- `scripts/heroes/hero_roster.gd` e `scripts/heroes/hero_profile.gd` — destinatários e dados de XP.
