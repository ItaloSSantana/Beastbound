# Inventário

## Tela oficial e fonte de dados

`Equipment.tscn` é a tela oficial do Inventário, apesar do nome histórico da cena. Sua grade não contém itens demonstrativos: `inventory_visual_feedback.gd` monta cartões a partir de `RewardManager.get_inventory()` e das definições de `ItemCatalog`. A cena é baseada nos componentes e estados da exportação visual em `Beastbound_UI_Export`; o export HTML/SVG é referência estática, não contém lógica de jogo.

`RewardManager` é a única fonte de quantidades e bloqueios. A grade escuta `inventory_changed` e `item_lock_changed`, então drops, descartes e bloqueios atualizam os cartões, a capacidade e o estado selecionado. Quantidades de um mesmo ID acumulam; IDs distintos permanecem em pilhas separadas. `register_enemy_defeat` evita conceder novamente a recompensa da mesma instância de inimigo.

O armazenamento fica em memória durante a sessão. O projeto ainda não tem persistência de moedas e itens entre sessões. A capacidade exibida é 40 pilhas por ID, mas o recebimento de drops não impõe esse limite.

## Catálogo e recompensas

O catálogo atual define somente estes materiais:

| ID | Nome | Categoria | Ícone |
| --- | --- | --- | --- |
| `slime_jelly` | Gelatina de Slime | Materiais | `inventory_ui/Components/beastbound/materials/slime.svg` |
| `mushroom_spore` | Esporo de Cogumelo | Materiais | `inventory_ui/Components/beastbound/materials/spore.svg` |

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
