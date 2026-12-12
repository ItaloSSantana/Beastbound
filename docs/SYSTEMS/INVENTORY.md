# Inventário

## Fonte de dados e tela

`Equipment.tscn` continua como tela oficial, com dados reais de `RewardManager`/`ItemCatalog` por padrão. `inventory_visual_feedback.gd` mantém cartões, filtros, seleção individual/múltipla, bloqueio, descarte confirmado, detalhes, Forja, capacidade, Reserva, expansão e Loot automático. Nenhum cartão demonstrativo é injetado no jogador.

## Armazenamento

Inventário e Reserva são persistentes e começam com 40 espaços cada. Materiais empilham por ID; cada equipamento gerado ocupa um espaço e conserva seu ID, raridade, atributos e aprimoramento. Recompensas tentam seguir regra de Loot automático com fallback seguro entre os armazenamentos. Se ambos estiverem cheios, ficam pendentes sem consumir a fonte ou conceder moedas. O catálogo de expansão permite 40–100 espaços; custos são provisórios. Ver [Inventário e Reserva](INVENTORY_STORAGE.md).

Reserva permite selecionar e transferir itens para o Inventário individualmente ou em lote. Descarte exige confirmação; itens bloqueados e equipamentos equipados são protegidos. A UI oferece detalhes e acesso à desmontagem no Ferreiro.

## Equipamentos e Ferreiro

Itens compatíveis podem ser equipados por personagens recrutados; atributos são resolvidos pelo sistema de atributos existente. A comparação usa os atributos efetivos reais sem alterar o herói. O modal de transferência preserva instâncias e valida compatibilidade, substituição e armas de duas mãos. O Ferreiro organiza Aprimorar, Reforjar, Fabricar e Desmontar em uma interface compartilhada; ver [Equipamentos](EQUIPMENT.md) e [Ferreiro](FORGE.md).

Receitas e retornos atuais são protótipos provisórios, centralizados e identificados para futura revisão do balanceamento. A Loja e monetização não fazem parte desta etapa.

## Recompensas, persistência e integridade

`RewardManager.register_enemy_defeat` mantém a prevenção de duplicatas e agora registra o destino de cada item, incluindo retries pendentes. Operações de fabricação, desmontagem, transferência, expansão e armazenamento validam antes da mutação e revertem estado em caso de falha no save. O schema de economia v3 migra saves anteriores, preservando instâncias de itens, capacidade, Reserva, configurações e estatísticas.

Testes específicos de armazenamento, UI do inventário, receitas, loot, comparação e transferência estão listados em [Testes automatizados](../TECHNICAL/TESTING.md). Persistência global transacional e backup/recuperação de saves pertencem à etapa posterior.
