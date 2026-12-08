# Inventário

## Tela oficial e fonte de dados

`Equipment.tscn` é a tela oficial do Inventário, apesar do nome histórico da cena. Sua grade não contém itens demonstrativos: `inventory_visual_feedback.gd` monta cartões a partir de `RewardManager.get_inventory()` e das definições de `ItemCatalog`. A cena é baseada nos componentes e estados da exportação visual em `Beastbound_UI_Export`; o export HTML/SVG é referência estática, não contém lógica de jogo.

`RewardManager` é a única fonte de quantidades e bloqueios. A grade escuta `inventory_changed` e `item_lock_changed`, então drops, descartes e bloqueios atualizam os cartões, a capacidade e o estado selecionado. Quantidades de um mesmo ID acumulam; IDs distintos permanecem em pilhas separadas. `register_enemy_defeat` evita conceder novamente a recompensa da mesma instância de inimigo.

O armazenamento fica em memória durante a sessão. O projeto ainda não tem persistência de moedas e itens entre sessões. A capacidade exibida é 40 pilhas por ID, mas o recebimento de drops não impõe esse limite.

## Catálogo e recompensas

O catálogo atual define somente estes materiais:

| ID | Nome | Categoria | Ícone |
| --- | --- | --- | --- |
| `slime_jelly` | Gelatina de Slime | Materiais | `Beastbound_UI_Export/Components/beastbound/materials/slime.svg` |
| `mushroom_spore` | Esporo de Cogumelo | Materiais | `Beastbound_UI_Export/Components/beastbound/materials/spore.svg` |

`EnemyRewardCatalog` mantém as probabilidades, quantidades e chances críticas atuais. O `RewardManager` adiciona o resultado diretamente ao armazenamento oficial. A tela não inventa itens nem altera o balanceamento. O filtro Equipamentos existe visualmente, mas fica vazio enquanto o catálogo não tiver itens dessa categoria.

## Interações

- Tocar em um cartão seleciona um item e atualiza nome e quantidade no painel inferior. Tocar novamente no item selecionado limpa a seleção.
- O checkbox superior ativa a seleção múltipla. Cartões elegíveis recebem checkboxes; itens bloqueados exibem o cadeado e não entram em operações em lote.
- “Selecionar todos” inclui os itens elegíveis visíveis no filtro atual. A seleção já feita é mantida ao trocar de filtro. Cancelar encerra o modo e limpa a seleção.
- Descartar um item individual solicita confirmação e remove a pilha inteira confirmada. O descarte múltiplo lista as pilhas selecionadas e remove todas de forma atômica; uma pilha bloqueada, ausente ou inválida impede a operação inteira. Quantidades nunca são decrementadas abaixo de zero.
- Bloquear/desbloquear usa `RewardManager.set_item_locked`; itens bloqueados não podem ser descartados.
- A grade permanece num `ScrollContainer` vertical. O indicador customizado acompanha o tamanho e a posição do conteúdo; a barra nativa permanece oculta.

Equipar, Detalhes e Crafting continuam sem efeitos de gameplay definidos e não foram conectados a regras novas. O filtro por categoria é apenas de apresentação. A exportação do Figma apresenta layouts de seleção múltipla e confirmação, usados como referência para esses estados.

## Telas antigas

`InventoryExpanded.tscn` e `inventory_expanded_controller.gd` permanecem no repositório como código legado, mas não são abertos pela navegação global nem usados pela tela oficial. Eles não possuem um armazenamento separado: quando carregados manualmente, consultam o mesmo `RewardManager`. A navegação oficial não cria uma segunda tela nem outra fonte de quantidades.

## Arquivos principais

- `Equipment.tscn` — tela oficial e template visual dos cartões.
- `scripts/ui/inventory_visual_feedback.gd` — renderização, filtros, seleção, confirmação de descarte, bloqueio e rolagem.
- `scripts/rewards/reward_manager.gd` — fonte única de itens/bloqueios, acúmulo de loot, prevenção de recompensa duplicada e descarte atômico.
- `scripts/rewards/item_catalog.gd` e `scripts/rewards/item_definition.gd` — nomes, categorias e ícones aceitos.
- `scripts/rewards/enemy_reward_catalog.gd` — regras existentes de drop.
- `InventoryExpanded.tscn` e `scripts/ui/inventory_expanded_controller.gd` — interface antiga, não ligada à navegação oficial.

## Validação visual e navegação (2026-12-04)

### Referências e comparação

A referência principal usada na comparação é `Beastbound_UI_Export/References/Inventory/inventario.png`. As variantes de categoria, seleção múltipla e confirmação ficam em `Beastbound_UI_Export/References/Inventory/`; a tela usa os SVGs e fontes originais em `Beastbound_UI_Export/Components/beastbound/`. A exportação não foi editada.

A cena `Equipment.tscn` foi executada no Godot 4.7.2 e capturada em 1080×1920. Foram gerados uma captura, uma sobreposição a 50% e uma imagem de diferença. Métricas da comparação direta com `inventario.png`: MAE 17,51/255; RMSE 39,06/255; 13,3% dos pixels têm diferença máxima por canal acima de 32. Essas métricas incluem diferenças de conteúdo e rasterização de fonte; não servem isoladamente como aprovação visual.

A referência mostra 28/40 espaços ocupados e um item selecionado. A captura inicial real tinha 0/40, sem seleção. O catálogo e a sessão de jogo fornecem apenas Gelatina de Slime e Esporo de Cogumelo; os cartões de equipamento e os demais itens visíveis no PNG não existem como dados de runtime. Não foram criados itens fictícios para forçar a comparação. O enquadramento geral do cabeçalho, título, filtros, painel, ações, crafting e navegação acompanha a composição e as medidas do JSON. O resultado não representa fidelidade integral de conteúdo: a grade populada da referência não pode ser reproduzida com os dados disponíveis, e a comparação também mostra diferenças legítimas de rasterização entre navegador e Godot.

A comparação revelou que a ordenação alfabética colocava Esporo antes de Gelatina, ao contrário da referência. A grade agora respeita a ordem declarada pelo catálogo. Nenhuma dimensão ou posição foi ajustada com base apenas na métrica de diferença. As capturas e o relatório da comparação foram entregues como arquivos `inventory-godot-capture.png`, `inventory-overlay.png`, `inventory-difference.png` e `inventory-difference-metric.txt`.

### Estados percorridos

- Captura inicial vazia: 0/40, sem seleção.
- No runtime interativo: categoria Todos, Materiais e Equipamentos; a categoria Equipamentos informa que não há itens.
- Item real Gelatina de Slime selecionado e desmarcado; o painel mostrou 3 unidades.
- Modo de seleção múltipla aberto, “Selecionar todos” selecionou a única pilha disponível, e “Cancelar” encerrou o modo sem alterar o estoque.
- Confirmação de descarte aberta para Gelatina de Slime ×3 e cancelada. O item permaneceu no inventário.
- Rolagem: a cena contém um `ScrollContainer` vertical e indicador próprio, mas não foi possível produzir overflow com a sessão/catálogo atual. Portanto, o movimento da grade não foi validado visualmente nesta execução.
- Não houve alteração de quantidade durante o teste; foi conferida a exibição da pilha real de 3 unidades. Não foi executado o descarte.

### Navegação entre telas

A navegação compartilhada foi verificada visualmente nas rotas Inventário → Heróis → Inventário e Inventário → Aventura. As cenas integradas são Aventura, Heróis e Inventário, com estado mantido pelos Autoloads durante a troca. Missões e Loja continuam sem destino porque ainda não há cenas correspondentes integradas; nenhum destino fictício foi criado.

### Reprodutibilidade

Os recursos utilizados pela tela e pelos modais são carregados exclusivamente de diretórios oficiais. Referências históricas à exportação Figma foram removidas dos scripts, catálogo e `Equipment.tscn`; a pasta de referência e seus caches não fazem parte do runtime.
