# Atlas de habilidades — checkpoint visual

Base: `5e1462f`. Branch: `experiment/modern-inventory-ui`.

## Alterações

- Passagem de apresentação nativa após a montagem dos dados de layout e antes da ligação das interações.
- Categorias em três cartões com espaçamento uniforme e cores semânticas.
- Ficha com superfície RPG, moldura interna, cartões de efeitos, requisito e ações com tokens compartilhados.
- Tipografia do Design System e proporções distintas para ícones e molduras de talentos maiores e menores.
- Metadados, topologia, coordenadas de ações e lógica de equipagem preservados. Os JSONs exportados continuam sendo adaptadores de geometria e conteúdo; a migração integral para containers nativos ainda está pendente.

## Validação manual pendente

No Godot 4.7, abrir Heróis > Habilidades; conferir categorias, legibilidade, ficha recolhida/expandida, seleção de cada tipo de talento, rolagem da descrição, equipar/desequipar, substituição, modais, zoom, arraste e retorno. Verificar sobreposição de molduras e textos em resolução mobile. Nenhum teste de execução foi realizado pelo conector GitHub.

Não houve alteração de regras de combate, progressão ou persistência.

## Checkpoint manual consolidado

Commits posteriores: `0161f93` (VBox e rolagem), `d7a66c3` (cabeçalho proporcional), `fc721cb` (cartões e ações), `aeae57e` (transformações reais para seleção e rolagem).

A ficha agora possui uma pilha vertical nativa e cálculo próprio de proporções do cabeçalho e das linhas. Os estados exportados ainda fornecem conteúdo e geometria externa, incluindo a altura da ficha. Não se trata de remoção integral do Figma.

### Critérios de aprovação

1. Abrir a tela sem erros no debugger; conferir categorias e ícones.
2. Selecionar talentos básicos, passivos, ativos, modificadores, bloqueados e supremos; conferir título e status.
3. Expandir/recolher repetidamente; verificar ausência de sobreposição e rolagem apenas quando necessária.
4. Equipar/desequipar e substituir habilidades; verificar slots e modal.
5. Arrastar, aproximar, afastar e centralizar; selecionar talentos após cada transformação.
6. Retornar a Heróis e reabrir a tela; verificar navegação e estado da sessão.

Validação de execução pendente: o ambiente de edição remota não executa Godot. A aprovação depende do teste manual.
