# Equipamentos

## Estado atual

`Equipment.tscn` é a tela oficial do Inventário, apesar do nome legado do arquivo. Os slots e botões visuais de equipamento não são integração funcional: o catálogo atual contém somente dois materiais e não há estado de equipamento associado aos heróis nem atributos aplicados por itens. A ação Equipar permanece desativada.

Crafting e Detalhes também não possuem regras de gameplay conectadas e não foram implementados nesta integração. O filtro Equipamentos fica vazio até que existam definições dessa categoria no catálogo. Veja [Inventário](INVENTORY.md) para o fluxo de armazenamento e descarte.

## Implementação antiga

Os scripts e recursos da oficina anterior permanecem no projeto para preservar dependências locais. Eles não estão ligados à cena oficial. `InventoryExpanded.tscn` é uma interface de inventário legada que pode ser carregada manualmente, mas não está na navegação global e consulta o mesmo `RewardManager`; não há uma segunda fonte de armazenamento.

## Referências visuais

A exportação em `Beastbound_UI_Export` fornece arquivos estáticos do Figma, inclusive variações de filtro, seleção múltipla e confirmação de descarte. Não contém scripts de jogo nem cenas Godot. A implementação usa esses componentes como referência visual sem importar regras de equipamentos ou crafting.
