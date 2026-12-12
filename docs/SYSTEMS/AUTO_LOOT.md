# Loot automático

O Inventário abre `AutoLootConfigModal`; a tela compartilha o mesmo modelo de regras utilizado por `RewardManager`, sem manter uma cópia de UI divergente. `AutoLootRules` valida e salva a configuração em `user://auto_loot_rules.cfg`. `AutoLootRouter.evaluate` é uma decisão pura e determinística, ordenada por prioridade, com desempate pela ordem de cadastro.

Os filtros contemplam categoria/tipo, ID e família de material, slot, família de arma/herói, raridade, nível e disponibilidade de espaço no Inventário/Reserva. Destinos suportados: Inventário, Reserva ou desmontagem automática. Sem regra correspondente, a rota segura rejeita a decisão e o fluxo de recompensas tenta armazenamento padrão sem perder a recompensa.

## Proteções

Desmontagem automática vem desativada. Exige, simultaneamente, regra habilitada com `allow_destructive`, opção global salva e confirmação runtime do fluxo. Equipamentos únicos gerados, especiais, bloqueados ou equipados não são desmontados automaticamente; quando uma regra destrutiva não pode ser aplicada, o item é preservado no armazenamento padrão ou permanece pendente se não houver espaço. O roteamento é registrado na recompensa pendente antes de retry, e o recibo do inimigo evita reaplicações.

## Persistência e validação

Regras ausentes, inválidas ou com versão desconhecida falham para estado sem regras e sem destruição. `persistence_test_path` oferece save isolado. Testes cobrem ordenação, critérios de conteúdo/capacidade, rejeição segura, persistência, configuração na UI, integração no drop e idempotência.

Não há integração com Loja, descarte automático irreversível ou parâmetros de balanceamento definitivos. O Balance Optimizer ainda não modela essas regras econômicas.
