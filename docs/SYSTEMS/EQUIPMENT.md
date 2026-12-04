# Equipamentos

## Tela atual

Equipment.tscn usa assets da revisão local e scripts/ui/equipment_controller.gd. A tela apresenta o cabeçalho do jogador, a oficina e seis espaços visuais distribuídos em duas colunas: Capacete/Armadura, Calça/Bota, Anel/Amuleto.

Os cartões mostram o estado vazio. Não existe estado de equipamento ligado aos heróis, nem atributos ou efeitos aplicados pela tela. Selecionar um cartão não equipa um item.

## Limites funcionais

Inventário, seleção de herói e crafting visual têm elementos existentes, mas o código observado não implementa uma ação de crafting nem integração de itens com os slots. Não descreva os slots ou o botão como funcionalidades de jogo disponíveis.

O container antigo de equipamento permanece oculto na árvore para conservar compatibilidade com caminhos de nós. A cena não referencia o ajuste de Safe Area Android usado em Aventura, Heróis e Mapa.

## Referência visual

A oficina usa revision_assets/equipment/equipment_workshop.svg e equipment_workshop_trim.svg; os ícones estão em revision_assets/equipment/icons/, e os cartões usam slot_unequipped.svg. Os seis cartões são elementos passivos, sem inventar estados de item equipado.

A referência Figma Make não pôde ser acessada pelo MCP. A implementação visual se baseou no briefing e nos screenshots, HTML/CSS e SVGs fornecidos em BeastBoundAssets/Revisão. Detalhes de tela não alteram a ausência da lógica de equipamento/crafting.