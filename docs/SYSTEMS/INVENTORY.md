# Inventário

## Estado e persistência

RewardManager mantém moedas, quantidades de itens e bloqueios de descarte em memória. Não há persistência entre sessões. O catálogo atual contém dois materiais recebidos como recompensas.

A capacidade declarada é de 40 IDs de item ocupados; o caminho de recebimento de loot atualmente não impõe esse limite. Não trate a capacidade como validação efetiva até que o recebimento também a aplique.

## Interações da tela

InventoryExpanded.tscn e inventory_expanded_controller.gd apresentam os itens e permitem selecionar, bloquear/desbloquear e solicitar descarte com confirmação. Categorias e detalhes visuais não representam um sistema de categoria ou atributos de gameplay.

O botão Equipar e controles de crafting não executam ações de jogo no fluxo observado. Equipamentos são cartões vazios e passivos; veja [Equipamentos](EQUIPMENT.md).

A tela pode exibir entradas de demonstração quando a flag de inicialização correspondente é fornecida. Esses dados demo são protegidos contra mutações do inventário real.

## Arquivos principais

- scripts/rewards/reward_manager.gd — quantidades, moeda e bloqueios.
- scripts/rewards/item_catalog.gd — itens aceitos.
- scripts/ui/inventory_expanded_controller.gd — apresentação e interação.
- scripts/ui/inventory_demo_data.gd — entradas de demonstração.
- InventoryExpanded.tscn — cena da interface.