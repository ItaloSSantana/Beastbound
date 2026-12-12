# Equipamentos

## Estado atual

O sistema mantém espada física, foco mágico e armadura de treino, slots e modificadores. Equipamento pode ser protegido, salvo e refletido nos atributos efetivos do perfil; itens equipados não são desmontados nem descartados pelo fluxo protegido. A transferência entre heróis recrutados é confirmada e mantém o ID, atributos, raridade e aprimoramento da instância. Compatibilidade e armas de duas mãos são validadas antes de alterar a formação.

`Equipment.tscn` é a tela oficial do Inventário, apesar do nome legado do arquivo. Ela lista equipamentos reais, apresenta comparação com atributos efetivos e encaminha gerenciamento ao Ferreiro.

Fabricação e desmontagem funcionam pelo Ferreiro, com custos, receitas e retornos provisórios. Comparação mostra impacto nos atributos finais sem mutar dados persistentes. Expansão e Reserva estão descritas em [Inventário](INVENTORY.md). O catálogo completo e o balanceamento definitivo permanecem pendentes.

## Implementação antiga

Os controladores antigos de equipamentos e inventário expandido, a cena expandida e os dados demonstrativos associados foram removidos. Recursos visuais foram preservados. A tela oficial continua consultando o `RewardManager`; não há segunda fonte de armazenamento.

## Referências visuais

A exportação em `Beastbound_UI_Export` fornece arquivos estáticos do Figma, inclusive variações de filtro, seleção múltipla e confirmação de descarte. Não contém scripts de jogo nem cenas Godot. A implementação usa esses componentes como referência visual sem importar regras de equipamentos ou crafting.
