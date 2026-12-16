# Atlas de habilidades — checkpoint visual

**Histórico:** interface substituída pela progressão ancestral. Os scripts e JSONs do atlas descritos abaixo foram removidos em 15/12/2026. Consulte README.md para a implementação vigente.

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

## Segunda revisão — composição completa

Após o primeiro teste visual, a direção passou a privilegiar superfícies discretas, contraste e espaço útil. Foram removidos os anéis ornamentais e o fundo ilustrado; as conexões secundárias foram suavizadas; perfil, pontos, slots, categorias, mapa, talentos e ficha receberam tratamento consistente. Perfil e slots foram compactados para ampliar a área do mapa, com atualização dos metadados de posição. Commits: `6571327`, `e2f04e9`, `edb49ca`, `aec068d`, `f43176f`.

Checkpoint de implementação: pronto para teste manual, não aprovado em execução. Conferir especialmente cortes no perfil e slots, alinhamento dos controles do mapa e rodapé nos estados aberto e fechado, além dos seis critérios anteriores. A geometria externa e os dados ainda dependem dos JSONs; não foi realizada uma migração integral. Não houve execução do Godot pelo conector.

## Revisão de UX contextual

A tela abre com ficha recolhida; selecionar talento abre detalhes automaticamente. Recolher devolve espaço ao mapa. Indicador duplicado de seleção removido. Cabeçalho restaurado ao estilo exportado anterior e TabBar não modificada. Tipografia do conteúdo usa tokens compartilhados. Commits `15a4f2c`, `dede6e1`, `4ce1ed7`, `4224bfc`.

Teste manual: entrada com ficha recolhida, seleção de talento, expansão, recolhimento, zoom, slots e retorno. A geometria exportada ainda é utilizada; não há validação de execução nem reconstrução integral independente.

## Revisão artística — teste manual

Novas silhuetas semânticas para talentos, gradientes, reflexos metálicos e detalhes rúnicos. Remoção dos preenchimentos poligonais antigos. Ficha contextual com sombra, acento superior e cartões de atributos com acento lateral. Cabeçalho global e TabBar fora do escopo. Commits `56cf315`, `83b6bfa`, `7734fca`, `d231f9b`.

Teste: abrir habilidades, verificar renderização das quatro silhuetas, contraste dos ícones, seleção e abertura da ficha, rolagem, equipagem, zoom e retorno. Não houve execução do Godot pelo conector. A geometria exportada permanece como adaptador.

## Checkpoint de interação

Cor ofensiva coral, remoção do fundo residual, contraste de talentos bloqueados, animação de seleção, reabertura da ficha, atualização de talentos do mesmo tipo e sincronização dos slots e da rolagem. Testar seleção consecutiva, recolher/reabrir, equipar/desequipar, zoom e retorno. Sem execução do Godot neste ambiente.
