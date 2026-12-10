# Equipamentos

## Estado atual

Integração em andamento: espada física, foco mágico e armadura de treino têm modificadores e slots definidos. O inventário controla posse, equipagem, proteção contra descarte, persistência e modificadores do perfil; a tela de Heróis apresenta o item equipado. Slimes e Cogumelos possuem drops provisórios de 5%. Os testes focados cobrem obtenção da espada, equipar, desequipar e carregar após reiniciar. Catálogo completo e balanceamento permanecem pendentes.

`Equipment.tscn` é a tela oficial do Inventário, apesar do nome legado do arquivo. Os slots e botões de prévia continuam demonstrativos; o item real de equipamento pode ser equipado pelo painel de seleção do inventário quando estiver presente no estoque.

Crafting e Detalhes também não possuem regras de gameplay conectadas e não foram implementados nesta integração. O filtro Equipamentos fica vazio até que existam definições dessa categoria no catálogo. Veja [Inventário](INVENTORY.md) para o fluxo de armazenamento e descarte.

## Implementação antiga

Os controladores antigos de equipamentos e inventário expandido, a cena expandida e os dados demonstrativos associados foram removidos. Recursos visuais foram preservados. A tela oficial continua consultando o `RewardManager`; não há segunda fonte de armazenamento.

## Referências visuais

A exportação em `Beastbound_UI_Export` fornece arquivos estáticos do Figma, inclusive variações de filtro, seleção múltipla e confirmação de descarte. Não contém scripts de jogo nem cenas Godot. A implementação usa esses componentes como referência visual sem importar regras de equipamentos ou crafting.
