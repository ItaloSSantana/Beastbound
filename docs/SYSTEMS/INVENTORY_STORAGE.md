# Inventário, Reserva e expansão

`RewardManager` é a fonte de verdade dos dois armazenamentos. Inventário e Reserva começam com 40 espaços cada; materiais empilham por ID, e equipamento gerado é uma instância única com atributos próprios. O limite e os custos da expansão são centralizados em `scripts/rewards/inventory_expansion_catalog.gd` e são provisórios enquanto o balanceamento está pausado. A capacidade começa em 40 e pode chegar a 100.

## Comportamento e API

- `store_item` e o fluxo de recompensas armazenam primeiro numa pilha existente, depois no destino configurado, com fallback seguro entre Inventário e Reserva. Se ambos estiverem cheios, a recompensa permanece pendente; nenhum item, moeda ou recibo é consumido.
- `reserve_item(s)` e `withdraw_reserved_item(s)` movem IDs existentes atomicamente, sem regenerar equipamentos. Lotes são validados integralmente antes da mutação.
- `discard_reserved_item(s)` usa confirmação da interface e revalida itens bloqueados/equipados no serviço.
- `get_storage_state`, capacidades, ocupação, `get_next_inventory_expansion` e `expand_inventory_capacity` alimentam UI e transações. A expansão valida moeda, capacidade seguinte e gravação antes de confirmar.
- Recompensas de inimigo bloqueadas por falta de espaço ficam pendentes e podem ser repetidas; chaves de inimigo e marcadores de rota impedem crédito duplicado.

## Persistência

`user://economy.cfg`, schema v3, persiste inventário, Reserva, capacidades, IDs e instâncias de equipamentos, recursos, recompensas pendentes e processadas, recibos, receitas desbloqueadas e estatísticas do Ferreiro. Saves v1/v2 continuam aceitos; o carregador normaliza Reserva e capacidade quando os campos não existem. `RewardManager.persistence_test_path` isola os testes. As gravações que alteram recursos/itens são revertidas em memória se o save falhar.

## Interface

`Equipment.tscn` continua sendo a tela oficial. O painel de gerenciamento abre Reserva, configura regras de Loot automático e apresenta prévia/confirmacão da expansão. A Reserva permite seleção e movimentação individual ou em lote, detalhes de equipamento, descarte com confirmação e encaminhamento de equipamentos à desmontagem pelo Ferreiro. O contador de recompensas pendentes e o aviso de capacidade cheia usam o estado real do serviço.

## Limites

Expansões e custos são parâmetros provisórios, não economia aprovada. Não há expiração. A UI não inventa itens. Falta de espaço em ambos os armazenamentos preserva a recompensa e aguarda espaço; não há descarte automático padrão.
