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
