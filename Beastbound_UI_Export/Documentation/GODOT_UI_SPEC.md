# Beastbound — GODOT_UI_SPEC

**Alvo:** Godot 4.7.2, UI/UX de RPG mobile. Esta entrega não contém cenas Godot, scripts de jogo nem regras de progressão. Cada estado tem sua própria composição HTML sem JavaScript, sua referência PNG e seu mapa numérico de camadas. Quadros extensos também têm HTML e PNG integrais e uma vista inferior congelada.

## Canvas, área segura e escala

- **Área visível: 1080 × 1920 px**, **9:16**, Portrait. Origem `(0,0)` no canto superior esquerdo; X para a direita e Y para baixo. Não aplique molduras nem escala assimétrica. `1cqw` nos HTMLs equivale a **10,8 px**. Em composições extensas, a largura e escala não mudam; somente a altura total cresce. `Layout/*.json` distingue `visibleArea` (referência do smartphone) de `canvas` (composição integral).
- Para comparação visual, configure `viewport_width = 1080`, `viewport_height = 1920`, `window/stretch/mode = "canvas_items"` e `window/stretch/aspect = "keep"`. Para encaixar a referência numa área `W×H`: `s = min(W/1080, H/1920)` e origem centralizada `((W−1080s)/2, (H−1920s)/2)`.
- O quadro usa aproximadamente **38 px** de margem interna horizontal nos painéis principais. Para a barra do jogador e o rodapé, há respiração de cerca de **35 px** acima do conteúdo e **33 px** abaixo. Isso não substitui os insets do aparelho. No projeto Android, converta o retângulo retornado por `DisplayServer.get_display_safe_area()` do espaço da janela para o da referência; aplique `max(margem do design, inset convertido)` no conteúdo dessa borda, sem duplicar o inset quando o canvas centralizado já estiver dentro da área segura. Deixe as texturas de fundo cobrirem o quadro. Os números abaixo são do quadro de referência sem recorte físico.

## Como usar as medidas

1. No índice abaixo, abra o PNG para comparar e o HTML para inspecionar as camadas separadas. O PNG nunca é o fundo de uma cena final.
2. No JSON de `Layout/<Grupo>/<id>.json`, `placements` contém os nós na ordem do documento. `id` e `parent` dão a hierarquia; `rect` é a caixa global, em px. Para um `Control` com âncora `(0,0)` dentro do pai, comece por `position = (x−parent.x, y−parent.y)` e `size = (width,height)`. Caixas com largura/altura zero podem ser wrappers, marcadores técnicos ou elementos invisíveis. Não as torne clicáveis.
3. `asset` aponta para o SVG independente. `style.backgroundImage` e `style.maskImage` apontam a fundos/máscaras externos ou dão os gradientes numéricos; `border`, `borderRadius`, `boxShadow` e `opacity` cobrem os detalhes CSS. `objectSize` traz o tamanho intrínseco; `objectFit`, `objectPosition` e `transform` informam o ajuste. `rect` já inclui a transformação CSS — não some a transformação outra vez quando usar offsets absolutos.
4. `texts` traz os rótulos separadamente, o nó pai, caixas das linhas, fonte, peso, cor e alinhamento. A origem da linha corresponde à caixa do texto no navegador, não à baseline do Godot. Ajuste a métrica vertical do `Label` para o centro ou a baseline em comparação com o PNG. Onde `whiteSpace` for `nowrap`, não quebre; nos títulos/cards com linhas distintas, use o `autowrap_mode` apropriado e reserve a altura medida. Para pesos variáveis, use `FontVariation` sobre os TTFs.
5. `pseudo` guarda a aparência de divisórias e overlays CSS. Para pseudo-elementos em fluxo, use a posição do pai e o alinhamento CSS junto ao PNG; suas caixas são aproximadas. `keyRegions` é um índice rápido para regiões de projeto, não uma segunda hierarquia.
6. Use `StyleBoxFlat` para camadas que têm borda/cor/sombra mas não têm `asset`; use `GradientTexture2D` ou um `TextureRect` independente quando houver preenchimento gradiente. Não renderize CSS, texto ou subárvores inteiras em uma textura composta. `Documentation/SCREEN_INDEX.json` lista os assets efetivamente medidos por quadro, enquanto `ASSET_CATALOG.json` faz a consulta inversa.

## Janelas estáticas e conteúdo excedente

- `scrollWindows.initial`, `.lower` e `.full` registram, respectivamente, o recorte superior, inferior e a composição integral. Cada um traz `clip`, `content`, `track` e `thumb` como retângulos absolutos. A extensão pertence à camada de conteúdo, não ao `Viewport` do jogo.
- Em Inventário, apenas a **grade** é deslocada. Cabeçalho, título, filtros, ações e navegação mantêm os mesmos offsets nas duas vistas de smartphone. Em Heróis, o **palco + atributos + equipe** é a faixa; cabeçalho, título, retratos e rodapé ficam fora dela. Em Habilidades, a **árvore inteira**, inclusive título e ficha, é a faixa; o trilho fica acima da faixa como decoração independente.
- Para reconstruir o protótipo estático, use um `Control` com `clip_contents = true` nas medidas de `clip` e um filho com as medidas de `content`, relativas ao início da janela. Use `TextureRect` independentes para trilho e indicador, sem sinais nem `ScrollBar` funcional. O quadro inferior instancia exatamente a mesma faixa e aplica o deslocamento fixo indicado em `scrollWindows.lower`; não simula uma ação de rolar.
- Se o Codex for solicitado **numa implementação posterior** a habilitar rolagem, substitua somente a janela por `ScrollContainer`, com horizontal desativado, faixa `custom_minimum_size.y` igual à `content.height` medida e largura `SIZE_EXPAND_FILL`. Reaplique a área segura à estrutura de viewport e não à altura da faixa; mantenha cabeçalho, ações e rodapé como irmãos do `ScrollContainer`, conforme o quadro. Nenhum quadro desta entrega contém esse comportamento.

## Constraints por família

| Região                                  | Implementação estática e adaptação                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| --------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Raiz e fundo                            | `Control` Full Rect; textura de fundo numa camada independente Full Rect, com `expand_mode = EXPAND_IGNORE_SIZE`. Para texturas de painel stretch, use `STRETCH_SCALE` ou `NinePatchRect` e margens que preservem as áreas dos cantos; não aplique nine-slice a retratos ou sprites.                                                                                                                                                                                         |
| Cabeçalho e rodapé                      | Cabeçalho **Top Wide**, rodapé **Bottom Wide**. Logo/avatar à esquerda; recursos à direita num `HBoxContainer` com separação medida. Rodapé num `GridContainer` de 5 colunas, larguras iguais e gap registrado; fundo da aba atual separado do ícone e do texto. Não mude estado ao clicar.                                                                                                                                                                                  |
| Aventura                                | `VBoxContainer` com cabeçalho, capítulo, arena, deck e rodapé. A arena usa expansão vertical (`SIZE_EXPAND_FILL`); capítulo e deck usam altura da tabela do quadro. Paisagem em `TextureRect` com crop equivalente ao `object-fit: cover`, alinhado ao centro inferior; decoração é outra textura. Controles em Top Right; Mapa em Bottom Right dentro da arena, não no viewport. Posicione os sprites em relação à linha do chão; indicadores de HP ficam acima de cada um. |
| Controles e equipe (quadros de estados) | Coluna central de painéis de comparação, não um menu de jogo. Widgets lado a lado com `SIZE_EXPAND_FILL` em larguras iguais no quadro de combate; rótulos e fundos desenhados em camadas independentes.                                                                                                                                                                                                                                                                      |
| Mapa                                    | Título e `GridContainer` de 4 capítulos. Trilha em `Control` com `clip_contents`, expandindo entre capítulos e painel da fase. Centralize cada marcador na proporção `(centro−origem da trilha)/tamanho da trilha`, mantendo seu fundo, ícone e rótulo separados. O cenário e o traçado ficam atrás dos 10 marcadores. O painel inferior reserva a altura da variante com seletor aberto, sem Dropdown interativo.                                                           |
| Inventário                              | Painel simétrico: três filtros de largura igual, `GridContainer` de 4 colunas com gaps de **13,5 px** e ações abaixo. O estoque completo usa 7 linhas; filtros e modais de confirmação usam composição compacta, com 4 linhas. Nas variantes extensas, use o recorte e os offsets de `scrollWindows`, sem reduzir a grade inteira para a altura do celular. Na seleção, a barra de contador/ações fica fora do recorte.                                                      |
| Inventário expandido                    | A tela de base fica sob um véu separado. Centralize o painel; mantenha três filtros e quatro ações individuais na hierarquia do HTML. A grade, o resumo e os ícones de quantidade são camadas distintas.                                                                                                                                                                                                                                                                     |
| Heróis e equipamentos                   | Cinco retratos em largura igual. `Control` do destaque com sprite centrado e slots em duas colunas laterais, três linhas: Capacete/Armadura, Calça/Bota, Anel/Amuleto. Os offsets dos slots são locais ao palco. Em Heróis principal, use `VBoxContainer` para palco → atributos → equipe, dentro do recorte definido. As variantes compactas de equipamento mantêm os dois painéis finais lado a lado; na Oficina, preserve inventário e Crafting.                          |
| Confirmação e seletor de slot           | Véu Full Rect atrás do modal; painel ancorado em Center com offsets `± width/2` e `± height/2`. Use região fixa por estado para título, estado atual, lista, nota e dois botões. Não use `AcceptDialog` nem `Popup` que responda a entrada.                                                                                                                                                                                                                                  |
| Árvore de habilidades                   | Janela 9:16; faixa vertical com cabeçalho, perfil, tabuleiro, ficha e rodapé. No tabuleiro, posicione os três SVGs `*_extended.svg` Full Rect; mantenha centros das fileiras a 358, 650, 942, 1234 e 1526 px do topo do tabuleiro. Respectivamente, os eixos X são 18/50/82% da largura, com alternância de +3/−3/−3 p.p. nas fileiras 2 e 4. A legenda fica abaixo dos 15 medalhões. Fundo, conexões, molduras dos nós, ícones, marcas, nomes e ficha são independentes.    |

## Textos, texturas e nós Godot

- Corpo: Nunito, normalmente 700–850; identidade e títulos/controladores: Exo 2, geralmente 800–850. No canvas, `2.55cqw ≈ 27,5 px`, `2.9cqw ≈ 31,3 px`, `5.2cqw ≈ 56,2 px`. O JSON dá cada tamanho, peso, cor e altura de linha reais, inclusive as exceções. Use `Label`/`RichTextLabel`, não renderize textos como texturas.
- Texturas coloridas ou SVG graduados preservam a arte: Aventura ganha arte pixelada com `texture_filter = NEAREST` para sprites; bordas vetoriais e tipografia usam filtro linear ou renderização nativa. Em `TextureRect`, ajuste o modo (`STRETCH_KEEP_ASPECT_CENTERED`, `STRETCH_KEEP_ASPECT_COVERED` ou escala integral) ao `objectFit` informado.
- Para as barras de HP/XP e atributos, use um track e uma camada de preenchimento independente; a largura é a caixa medida para o estado, não uma variável de gameplay. As variantes de botão e slot estão listadas no catálogo e abaixo na aparência de cada quadro.
- Use `CanvasItem` / `z_index` para cena → decoração → atores → HUD → véu → modal. Em Godot, `mouse_filter = MOUSE_FILTER_IGNORE`, `focus_mode = FOCUS_NONE`, sem sinais, eventos, animações, linhas de tempo ou alterações de estado. Um botão de UI é visualmente `Panel/NinePatchRect + TextureRect + Label`, não um controle funcional.

## Referências e componentes por quadro

Cada seção abaixo lista as principais caixas em px `(x, y, largura, altura)` e os caminhos reais da composição. Os layouts JSON detalham as relações, as posições individuais e os rótulos que não cabem nas tabelas resumidas.

### Aventura — Combate · Visão principal

Menu → **Aventura** → **Combate · Visão principal**. [Inicial](../View/aventura.html) · [HTML em camadas](../Screens/Adventure/aventura.html) · [PNG](../References/Adventure/aventura.png) · [JSON de medidas](../Layout/Adventure/aventura.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/branding/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/fonts/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/scenario/`, `Components/beastbound/skills/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Capítulo e progresso | `(37.8, 166.8, 1004.4, 248.5)` | `23.22px 30.24px 21.06px` / `normal` |
| Arena | `(0, 441.8, 1080, 927.5)` | `0px` / `normal` |
| Indicadores da arena | `(37.8, 469.3, 1004.4, 72.4)` | `0px` / `21.6px` |
| Controles da arena | `(415.8, 560.5, 626.4, 113.4)` | `0px` / `normal` |
| Botão Mapa | `(743.3, 1211.6, 298.9, 121)` | `0px 24.84px` / `18.9px` |
| Habilidades equipadas | `(37.8, 1392.5, 1004.4, 305.1)` | `23.76px 46.44px 25.92px` / `normal` |

### Aventura — Controles · PAUSE, RETOMAR e REPETIR

Menu → **Aventura** → **Controles · PAUSE, RETOMAR e REPETIR**. [Inicial](../View/controles.html) · [HTML em camadas](../Screens/Adventure/controles.html) · [PNG](../References/Adventure/controles.png) · [JSON de medidas](../Layout/Adventure/controles.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/controls/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 164.1)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel de estados | `(59.4, 625.8, 961.2, 440.3)`, `(59.4, 1109.3, 961.2, 440.3)` | `42.12px` / `normal` |

### Aventura — Combate · Pausado / Repetir desativado

Menu → **Aventura** → **Combate · Pausado / Repetir desativado**. [Inicial](../View/aventura-pausada.html) · [HTML em camadas](../Screens/Adventure/aventura-pausada.html) · [PNG](../References/Adventure/aventura-pausada.png) · [JSON de medidas](../Layout/Adventure/aventura-pausada.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/branding/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/fonts/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/scenario/`, `Components/beastbound/skills/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Capítulo e progresso | `(37.8, 166.8, 1004.4, 248.5)` | `23.22px 30.24px 21.06px` / `normal` |
| Arena | `(0, 441.8, 1080, 927.5)` | `0px` / `normal` |
| Indicadores da arena | `(37.8, 469.3, 1004.4, 72.4)` | `0px` / `21.6px` |
| Controles da arena | `(415.8, 560.5, 626.4, 113.4)` | `0px` / `normal` |
| Botão Mapa | `(743.3, 1211.6, 298.9, 121)` | `0px 24.84px` / `18.9px` |
| Habilidades equipadas | `(37.8, 1392.5, 1004.4, 305.1)` | `23.76px 46.44px 25.92px` / `normal` |

### Aventura — Combate · Em execução / Repetir ativado

Menu → **Aventura** → **Combate · Em execução / Repetir ativado**. [Inicial](../View/aventura-repetir.html) · [HTML em camadas](../Screens/Adventure/aventura-repetir.html) · [PNG](../References/Adventure/aventura-repetir.png) · [JSON de medidas](../Layout/Adventure/aventura-repetir.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/branding/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/fonts/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/scenario/`, `Components/beastbound/skills/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Capítulo e progresso | `(37.8, 166.8, 1004.4, 248.5)` | `23.22px 30.24px 21.06px` / `normal` |
| Arena | `(0, 441.8, 1080, 927.5)` | `0px` / `normal` |
| Indicadores da arena | `(37.8, 469.3, 1004.4, 72.4)` | `0px` / `21.6px` |
| Controles da arena | `(415.8, 560.5, 626.4, 113.4)` | `0px` / `normal` |
| Botão Mapa | `(743.3, 1211.6, 298.9, 121)` | `0px 24.84px` / `18.9px` |
| Habilidades equipadas | `(37.8, 1392.5, 1004.4, 305.1)` | `23.76px 46.44px 25.92px` / `normal` |

### Mapa — Capítulo 01 · Mapa e fases

Menu → **Mapa** → **Capítulo 01 · Mapa e fases**. [Inicial](../View/mapa.html) · [HTML em camadas](../Screens/Map/mapa.html) · [PNG](../References/Map/mapa.png) · [JSON de medidas](../Layout/Map/mapa.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/biomes/`, `Components/beastbound/chapters/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/navigation/`, `Components/beastbound/paths/`, `Components/beastbound/phase_markers/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`, `Components/beastbound/ui/difficulty/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Cartões de capítulos | `(37.8, 282.9, 1004.4, 168.5)` | `0px 0px 4.536px` / `12.96px` |
| Trilha / cenário | `(37.8, 469.8, 1004.4, 905.5)` | `0px` / `normal` |
| Marcador de fase | `(179.3, 1212.6, 103.1, 77.2)`, `(352.4, 1116.9, 103.1, 77.2)`, `(591.9, 1092.7, 126.4, 91.8)`, `(771.5, 970.4, 103.1, 77.2)`, `(568.5, 894.3, 103.1, 77.2)`, `(294.3, 882.1, 103.1, 77.2)`, `(224.3, 759.1, 103.1, 77.2)`, `(477.4, 718.7, 103.1, 77.2)`, `(725.5, 652, 103.1, 77.2)`, `(503.5, 550.8, 121, 88)` | `0px 0px 6.264px` / `normal` |
| Resumo da fase | `(37.8, 1393.7, 1004.4, 304.4)` | `19.44px 25.38px 21.6px` / `10.26px` |
| Seletor de dificuldade | `(649.6, 1512.4, 367.2, 66.4)` | `5.4px 15.12px` / `9.72px` |

### Mapa — Seletor de dificuldade aberto

Menu → **Mapa** → **Seletor de dificuldade aberto**. [Inicial](../View/mapa-dificuldade.html) · [HTML em camadas](../Screens/Map/mapa-dificuldade.html) · [PNG](../References/Map/mapa-dificuldade.png) · [JSON de medidas](../Layout/Map/mapa-dificuldade.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/biomes/`, `Components/beastbound/chapters/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/navigation/`, `Components/beastbound/paths/`, `Components/beastbound/phase_markers/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`, `Components/beastbound/ui/difficulty/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Cartões de capítulos | `(37.8, 282.9, 1004.4, 168.5)` | `0px 0px 4.536px` / `12.96px` |
| Trilha / cenário | `(37.8, 469.8, 1004.4, 674)` | `0px` / `normal` |
| Marcador de fase | `(179.3, 1012.5, 103.1, 77.2)`, `(352.4, 941.3, 103.1, 77.2)`, `(591.9, 921.5, 126.4, 91.8)`, `(771.5, 832.4, 103.1, 77.2)`, `(568.5, 775.9, 103.1, 77.2)`, `(294.3, 766.8, 103.1, 77.2)`, `(224.3, 675.4, 103.1, 77.2)`, `(477.4, 645.4, 103.1, 77.2)`, `(725.5, 595.8, 103.1, 77.2)`, `(503.5, 519.2, 121, 88)` | `0px 0px 6.264px` / `normal` |
| Resumo da fase | `(37.8, 1162.2, 1004.4, 535.9)` | `19.44px 25.38px 21.6px` / `10.26px` |
| Seletor de dificuldade | `(649.6, 1280.9, 367.2, 66.4)` | `5.4px 15.12px` / `9.72px` |
| Linha de dificuldade | `(70.9, 1362.1, 938.1, 66.4)`, `(70.9, 1433.3, 938.1, 66.4)`, `(70.9, 1504.6, 938.1, 66.4)` | `3.888px 12.96px` / `10.26px` |

### Mapa — Difícil selecionado · Amostra visual

Menu → **Mapa** → **Difícil selecionado · Amostra visual**. [Inicial](../View/mapa-dificil.html) · [HTML em camadas](../Screens/Map/mapa-dificil.html) · [PNG](../References/Map/mapa-dificil.png) · [JSON de medidas](../Layout/Map/mapa-dificil.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/biomes/`, `Components/beastbound/chapters/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/navigation/`, `Components/beastbound/paths/`, `Components/beastbound/phase_markers/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`, `Components/beastbound/ui/difficulty/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Cartões de capítulos | `(37.8, 282.9, 1004.4, 168.5)` | `0px 0px 4.536px` / `12.96px` |
| Trilha / cenário | `(37.8, 469.8, 1004.4, 674)` | `0px` / `normal` |
| Marcador de fase | `(179.3, 1012.5, 103.1, 77.2)`, `(352.4, 941.3, 103.1, 77.2)`, `(591.9, 921.5, 126.4, 91.8)`, `(771.5, 832.4, 103.1, 77.2)`, `(568.5, 775.9, 103.1, 77.2)`, `(294.3, 766.8, 103.1, 77.2)`, `(224.3, 675.4, 103.1, 77.2)`, `(477.4, 645.4, 103.1, 77.2)`, `(725.5, 595.8, 103.1, 77.2)`, `(503.5, 519.2, 121, 88)` | `0px 0px 6.264px` / `normal` |
| Resumo da fase | `(37.8, 1162.2, 1004.4, 535.9)` | `19.44px 25.38px 21.6px` / `10.26px` |
| Seletor de dificuldade | `(649.6, 1280.9, 367.2, 66.4)` | `5.4px 15.12px` / `9.72px` |
| Linha de dificuldade | `(70.9, 1362.1, 938.1, 66.4)`, `(70.9, 1433.3, 938.1, 66.4)`, `(70.9, 1504.6, 938.1, 66.4)` | `3.888px 12.96px` / `10.26px` |

### Mapa — Extremo selecionado · Amostra visual

Menu → **Mapa** → **Extremo selecionado · Amostra visual**. [Inicial](../View/mapa-extremo.html) · [HTML em camadas](../Screens/Map/mapa-extremo.html) · [PNG](../References/Map/mapa-extremo.png) · [JSON de medidas](../Layout/Map/mapa-extremo.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/biomes/`, `Components/beastbound/chapters/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/navigation/`, `Components/beastbound/paths/`, `Components/beastbound/phase_markers/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`, `Components/beastbound/ui/difficulty/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Cartões de capítulos | `(37.8, 282.9, 1004.4, 168.5)` | `0px 0px 4.536px` / `12.96px` |
| Trilha / cenário | `(37.8, 469.8, 1004.4, 674)` | `0px` / `normal` |
| Marcador de fase | `(179.3, 1012.5, 103.1, 77.2)`, `(352.4, 941.3, 103.1, 77.2)`, `(591.9, 921.5, 126.4, 91.8)`, `(771.5, 832.4, 103.1, 77.2)`, `(568.5, 775.9, 103.1, 77.2)`, `(294.3, 766.8, 103.1, 77.2)`, `(224.3, 675.4, 103.1, 77.2)`, `(477.4, 645.4, 103.1, 77.2)`, `(725.5, 595.8, 103.1, 77.2)`, `(503.5, 519.2, 121, 88)` | `0px 0px 6.264px` / `normal` |
| Resumo da fase | `(37.8, 1162.2, 1004.4, 535.9)` | `19.44px 25.38px 21.6px` / `10.26px` |
| Seletor de dificuldade | `(649.6, 1280.9, 367.2, 66.4)` | `5.4px 15.12px` / `9.72px` |
| Linha de dificuldade | `(70.9, 1362.1, 938.1, 66.4)`, `(70.9, 1433.3, 938.1, 66.4)`, `(70.9, 1504.6, 938.1, 66.4)` | `3.888px 12.96px` / `10.26px` |

### Mapa — Capítulos · Estado disponível

Menu → **Mapa** → **Capítulos · Estado disponível**. [Inicial](../View/mapa-capitulos.html) · [HTML em camadas](../Screens/Map/mapa-capitulos.html) · [PNG](../References/Map/mapa-capitulos.png) · [JSON de medidas](../Layout/Map/mapa-capitulos.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/biomes/`, `Components/beastbound/chapters/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/navigation/`, `Components/beastbound/paths/`, `Components/beastbound/phase_markers/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`, `Components/beastbound/ui/difficulty/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Cartões de capítulos | `(37.8, 282.9, 1004.4, 168.5)` | `0px 0px 4.536px` / `12.96px` |
| Trilha / cenário | `(37.8, 469.8, 1004.4, 905.5)` | `0px` / `normal` |
| Marcador de fase | `(179.3, 1212.6, 103.1, 77.2)`, `(352.4, 1116.9, 103.1, 77.2)`, `(591.9, 1092.7, 126.4, 91.8)`, `(771.5, 970.4, 103.1, 77.2)`, `(568.5, 894.3, 103.1, 77.2)`, `(294.3, 882.1, 103.1, 77.2)`, `(224.3, 759.1, 103.1, 77.2)`, `(477.4, 718.7, 103.1, 77.2)`, `(725.5, 652, 103.1, 77.2)`, `(503.5, 550.8, 121, 88)` | `0px 0px 6.264px` / `normal` |
| Resumo da fase | `(37.8, 1393.7, 1004.4, 304.4)` | `19.44px 25.38px 21.6px` / `10.26px` |
| Seletor de dificuldade | `(649.6, 1512.4, 367.2, 66.4)` | `5.4px 15.12px` / `9.72px` |

### Mapa — Mapa · Estados de capítulo, chefe e acesso

Menu → **Mapa** → **Mapa · Estados de capítulo, chefe e acesso**. [Inicial](../View/mapa-estados.html) · [HTML em camadas](../Screens/Map/mapa-estados.html) · [PNG](../References/Map/mapa-estados.png) · [JSON de medidas](../Layout/Map/mapa-estados.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/chapters/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Cartões de capítulos | `(37.8, 367.4, 1004.4, 169.5)` | `0px 0px 10.8px` / `12.96px` |
| Resumo da fase | `(37.8, 624.6, 1004.4, 227.7)`, `(37.8, 940, 1004.4, 233.8)` | `19.44px 25.38px 21.6px` / `10.26px` |

### Inventário — Inventário · Principal

Menu → **Inventário** → **Inventário · Principal**. [Inicial](../View/inventario.html) · [Inferior](../View/inventario-inferior.html) · [HTML em camadas](../Screens/Inventory/inventario.html) · [PNG](../References/Inventory/inventario.png) · [JSON de medidas](../Layout/Inventory/inventario.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 2514 px.

[HTML inferior](../Screens/Inventory/inventario-inferior.html) · [PNG inferior](../References/Inventory/inventario-inferior.png) · [HTML integral](../Screens/Inventory/inventario-integral.html) · [PNG integral](../References/Inventory/inventario-integral.png).

| Vista | Janela de recorte | Faixa de conteúdo antes do recorte | Trilho | Indicador | Deslocamento relativo da faixa |
| --- | --- | --- | --- | --- | ---: |
| Inicial | `(64.8, 524.8, 950.4, 791)` | `(64.8, 524.8, 926.1, 1385)` | `(1002.8, 524.8, 12.4, 791)` | `(1004.3, 524.8, 9.4, 450.9)` | 0 px |
| Inferior | `(64.8, 524.8, 950.4, 791)` | `(64.8, -69.2, 926.1, 1385)` | `(1002.8, 524.8, 12.4, 791)` | `(1004.3, 865, 9.4, 450.9)` | -594 px |
| Integral | `(64.8, 524.8, 950.4, 1385)` | `(64.8, 524.8, 926.1, 1385)` | `(1002.8, 524.8, 12.4, 791)` | `(1004.3, 524.8, 9.4, 450.9)` | 0 px |

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/inventory_slots/`, `Components/beastbound/materials/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/scrollbars/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 2514)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 2314.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel Inventário | `(37.8, 277, 1004.4, 2016.2)` | `27px` / `16.2px` |
| Filtros | `(64.8, 414.7, 950.4, 94)` | `7.02px` / `7.02px` |
| Grade de 4 colunas | `(64.8, 524.8, 926.1, 1385)` | `0px` / `13.5px` |
| Detalhes do item | `(64.8, 1926, 950.4, 122)` | `17.28px 26.46px` / `10.8px` |
| Ações individuais | `(64.8, 2060.5, 950.4, 116.6)` | `0px` / `11.88px` |
| Trilho estático | `(1002.8, 524.8, 12.4, 791)` | `0px` / `normal` |
| Indicador estático | `(1004.3, 524.8, 9.4, 450.9)` | `0px` / `normal` |

### Inventário — Filtro · Materiais e detalhes

Menu → **Inventário** → **Filtro · Materiais e detalhes**. [Inicial](../View/inventario-materiais.html) · [HTML em camadas](../Screens/Inventory/inventario-materiais.html) · [PNG](../References/Inventory/inventario-materiais.png) · [JSON de medidas](../Layout/Inventory/inventario-materiais.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/equipment/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/inventory_slots/`, `Components/beastbound/materials/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel Inventário | `(37.8, 277, 1004.4, 1422.2)` | `27px` / `16.2px` |
| Filtros | `(64.8, 414.7, 950.4, 94)` | `7.02px` / `7.02px` |
| Grade de 4 colunas | `(64.8, 524.8, 950.4, 765.9)` | `0px` / `13.5px` |
| Detalhes do item | `(64.8, 1306.9, 950.4, 147.2)` | `17.28px 26.46px` / `10.8px` |
| Ações individuais | `(64.8, 1466.5, 950.4, 116.6)` | `0px` / `11.88px` |

### Inventário — Filtro · Equipamentos e item bloqueado

Menu → **Inventário** → **Filtro · Equipamentos e item bloqueado**. [Inicial](../View/inventario-equipamentos.html) · [HTML em camadas](../Screens/Inventory/inventario-equipamentos.html) · [PNG](../References/Inventory/inventario-equipamentos.png) · [JSON de medidas](../Layout/Inventory/inventario-equipamentos.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/inventory_slots/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel Inventário | `(37.8, 277, 1004.4, 1422.2)` | `27px` / `16.2px` |
| Filtros | `(64.8, 414.7, 950.4, 94)` | `7.02px` / `7.02px` |
| Grade de 4 colunas | `(64.8, 524.8, 950.4, 765.9)` | `0px` / `13.5px` |
| Detalhes do item | `(64.8, 1306.9, 950.4, 147.2)` | `17.28px 26.46px` / `10.8px` |
| Ações individuais | `(64.8, 1466.5, 950.4, 116.6)` | `0px` / `11.88px` |

### Inventário — Seleção múltipla · Nenhum selecionado

Menu → **Inventário** → **Seleção múltipla · Nenhum selecionado**. [Inicial](../View/selecao-vazia.html) · [Inferior](../View/selecao-vazia-inferior.html) · [HTML em camadas](../Screens/Inventory/selecao-vazia.html) · [PNG](../References/Inventory/selecao-vazia.png) · [JSON de medidas](../Layout/Inventory/selecao-vazia.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 2568 px.

[HTML inferior](../Screens/Inventory/selecao-vazia-inferior.html) · [PNG inferior](../References/Inventory/selecao-vazia-inferior.png) · [HTML integral](../Screens/Inventory/selecao-vazia-integral.html) · [PNG integral](../References/Inventory/selecao-vazia-integral.png).

| Vista | Janela de recorte | Faixa de conteúdo antes do recorte | Trilho | Indicador | Deslocamento relativo da faixa |
| --- | --- | --- | --- | --- | ---: |
| Inicial | `(64.8, 555.5, 950.4, 864.5)` | `(64.8, 555.5, 926.1, 1512.5)` | `(1002.8, 555.5, 12.4, 864.5)` | `(1004.3, 555.5, 9.4, 492.8)` | 0 px |
| Inferior | `(64.8, 555.5, 950.4, 864.5)` | `(64.8, -92.5, 926.1, 1512.5)` | `(1002.8, 555.5, 12.4, 864.5)` | `(1004.3, 927.3, 9.4, 492.8)` | -648 px |
| Integral | `(64.8, 555.5, 950.4, 1512.5)` | `(64.8, 555.5, 926.1, 1512.5)` | `(1002.8, 555.5, 12.4, 864.5)` | `(1004.3, 555.5, 9.4, 492.8)` | 0 px |

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/materials/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/scrollbars/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 2568)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 2368.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel Inventário | `(37.8, 277, 1004.4, 2070.2)` | `27px` / `16.2px` |
| Filtros | `(64.8, 394.8, 950.4, 94)` | `7.02px` / `7.02px` |
| Grade de 4 colunas | `(64.8, 555.5, 926.1, 1512.5)` | `0px` / `13.5px` |
| Ações de seleção | `(64.8, 2084.2, 950.4, 235.9)` | `18.9px` / `9.72px` |
| Trilho estático | `(1002.8, 555.5, 12.4, 864.5)` | `0px` / `normal` |
| Indicador estático | `(1004.3, 555.5, 9.4, 492.8)` | `0px` / `normal` |

### Inventário — Seleção múltipla · Itens selecionados e protegidos

Menu → **Inventário** → **Seleção múltipla · Itens selecionados e protegidos**. [Inicial](../View/selecao-multipla.html) · [Inferior](../View/selecao-multipla-inferior.html) · [HTML em camadas](../Screens/Inventory/selecao-multipla.html) · [PNG](../References/Inventory/selecao-multipla.png) · [JSON de medidas](../Layout/Inventory/selecao-multipla.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 2568 px.

[HTML inferior](../Screens/Inventory/selecao-multipla-inferior.html) · [PNG inferior](../References/Inventory/selecao-multipla-inferior.png) · [HTML integral](../Screens/Inventory/selecao-multipla-integral.html) · [PNG integral](../References/Inventory/selecao-multipla-integral.png).

| Vista | Janela de recorte | Faixa de conteúdo antes do recorte | Trilho | Indicador | Deslocamento relativo da faixa |
| --- | --- | --- | --- | --- | ---: |
| Inicial | `(64.8, 555.5, 950.4, 864.5)` | `(64.8, 555.5, 926.1, 1512.5)` | `(1002.8, 555.5, 12.4, 864.5)` | `(1004.3, 555.5, 9.4, 492.8)` | 0 px |
| Inferior | `(64.8, 555.5, 950.4, 864.5)` | `(64.8, -92.5, 926.1, 1512.5)` | `(1002.8, 555.5, 12.4, 864.5)` | `(1004.3, 927.3, 9.4, 492.8)` | -648 px |
| Integral | `(64.8, 555.5, 950.4, 1512.5)` | `(64.8, 555.5, 926.1, 1512.5)` | `(1002.8, 555.5, 12.4, 864.5)` | `(1004.3, 555.5, 9.4, 492.8)` | 0 px |

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/inventory_slots/`, `Components/beastbound/materials/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/scrollbars/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 2568)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 2368.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel Inventário | `(37.8, 277, 1004.4, 2070.2)` | `27px` / `16.2px` |
| Filtros | `(64.8, 394.8, 950.4, 94)` | `7.02px` / `7.02px` |
| Grade de 4 colunas | `(64.8, 555.5, 926.1, 1512.5)` | `0px` / `13.5px` |
| Ações de seleção | `(64.8, 2084.2, 950.4, 235.9)` | `18.9px` / `9.72px` |
| Trilho estático | `(1002.8, 555.5, 12.4, 864.5)` | `0px` / `normal` |
| Indicador estático | `(1004.3, 555.5, 9.4, 492.8)` | `0px` / `normal` |

### Inventário — Seleção múltipla · Todos os elegíveis

Menu → **Inventário** → **Seleção múltipla · Todos os elegíveis**. [Inicial](../View/selecao-todos.html) · [HTML em camadas](../Screens/Inventory/selecao-todos.html) · [PNG](../References/Inventory/selecao-todos.png) · [JSON de medidas](../Layout/Inventory/selecao-todos.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/equipment/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/inventory_slots/`, `Components/beastbound/materials/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel Inventário | `(37.8, 277, 1004.4, 1422.2)` | `27px` / `16.2px` |
| Filtros | `(64.8, 394.8, 950.4, 94)` | `7.02px` / `7.02px` |
| Grade de 4 colunas | `(64.8, 555.5, 950.4, 864.5)` | `0px` / `13.5px` |
| Ações de seleção | `(64.8, 1436.2, 950.4, 235.9)` | `18.9px` / `9.72px` |

### Inventário — Confirmação · Descarte em lote

Menu → **Inventário** → **Confirmação · Descarte em lote**. [Inicial](../View/confirmacao-descarte.html) · [HTML em camadas](../Screens/Inventory/confirmacao-descarte.html) · [PNG](../References/Inventory/confirmacao-descarte.png) · [JSON de medidas](../Layout/Inventory/confirmacao-descarte.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/inventory_slots/`, `Components/beastbound/materials/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel Inventário | `(37.8, 277, 1004.4, 1422.2)` | `27px` / `16.2px` |
| Filtros | `(64.8, 394.8, 950.4, 94)` | `7.02px` / `7.02px` |
| Grade de 4 colunas | `(64.8, 555.5, 950.4, 864.5)` | `0px` / `13.5px` |
| Ações de seleção | `(64.8, 1436.2, 950.4, 235.9)` | `18.9px` / `9.72px` |
| Modal | `(59.4, 599.8, 961.2, 720.4)` | `0px` / `normal` |
| Itens para descarte | `(99.4, 939.8, 881.3, 139.3)` | `0px` / `normal` |
| Ações do modal | `(99.4, 1174.4, 881.3, 105.8)` | `0px` / `12.96px` |

### Inventário — Confirmação · Descarte individual

Menu → **Inventário** → **Confirmação · Descarte individual**. [Inicial](../View/descarte-individual.html) · [HTML em camadas](../Screens/Inventory/descarte-individual.html) · [PNG](../References/Inventory/descarte-individual.png) · [JSON de medidas](../Layout/Inventory/descarte-individual.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/inventory_slots/`, `Components/beastbound/materials/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel Inventário | `(37.8, 277, 1004.4, 1422.2)` | `27px` / `16.2px` |
| Filtros | `(64.8, 414.7, 950.4, 94)` | `7.02px` / `7.02px` |
| Grade de 4 colunas | `(64.8, 524.8, 950.4, 791)` | `0px` / `13.5px` |
| Detalhes do item | `(64.8, 1332, 950.4, 122)` | `17.28px 26.46px` / `10.8px` |
| Ações individuais | `(64.8, 1466.5, 950.4, 116.6)` | `0px` / `11.88px` |
| Modal | `(59.4, 634.6, 961.2, 650.7)` | `0px` / `normal` |
| Itens para descarte | `(99.4, 974.7, 881.3, 69.7)` | `0px` / `normal` |
| Ações do modal | `(99.4, 1139.6, 881.3, 105.8)` | `0px` / `12.96px` |

### Inventário — Inventário expandido · Painel de itens

Menu → **Inventário** → **Inventário expandido · Painel de itens**. [Inicial](../View/inventario-expandido.html) · [HTML em camadas](../Screens/Inventory/inventario-expandido.html) · [PNG](../References/Inventory/inventario-expandido.png) · [JSON de medidas](../Layout/Inventory/inventario-expandido.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/equipment/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/inventory_slots/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel expandido | `(38.9, 307.2, 1002.2, 1305.6)` | `34px 36px 36px` / `normal` |
| Grade do painel | `(74.9, 575.2, 930.3, 741.7)` | `0px` / `13px` |

### Heróis — Heróis · Principal / Tigran

Menu → **Heróis** → **Heróis · Principal / Tigran**. [Inicial](../View/herois.html) · [Inferior](../View/herois-inferior.html) · [HTML em camadas](../Screens/Heroes/herois.html) · [PNG](../References/Heroes/herois.png) · [JSON de medidas](../Layout/Heroes/herois.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 2298 px.

[HTML inferior](../Screens/Heroes/herois-inferior.html) · [PNG inferior](../References/Heroes/herois-inferior.png) · [HTML integral](../Screens/Heroes/herois-integral.html) · [PNG integral](../References/Heroes/herois-integral.png).

| Vista | Janela de recorte | Faixa de conteúdo antes do recorte | Trilho | Indicador | Deslocamento relativo da faixa |
| --- | --- | --- | --- | --- | ---: |
| Inicial | `(37.8, 510.5, 1004.4, 1188.7)` | `(37.8, 510.5, 980.1, 1566.7)` | `(1029.8, 510.5, 12.4, 1188.7)` | `(1031.3, 510.5, 9.4, 903.4)` | 0 px |
| Inferior | `(37.8, 510.5, 1004.4, 1188.7)` | `(37.8, 132.5, 980.1, 1566.7)` | `(1029.8, 510.5, 12.4, 1188.7)` | `(1031.3, 795.8, 9.4, 903.4)` | -378 px |
| Integral | `(37.8, 510.5, 1004.4, 1566.7)` | `(37.8, 510.5, 980.1, 1566.7)` | `(1029.8, 510.5, 12.4, 1188.7)` | `(1031.3, 510.5, 9.4, 903.4)` | 0 px |

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/scrollbars/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 2298)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 2098.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1566.7)` | `0px 24.3px 0px 0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 963.7, 561.6)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 963.7, 561.6)` | `0px` / `normal` |
| Personagem | `(336.2, 702.7, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 649.8, 963.7, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 666, 244.3, 144.7)`, `(749.3, 666, 244.3, 144.7)`, `(62.2, 822, 244.3, 144.7)`, `(749.3, 822, 244.3, 144.7)`, `(62.2, 978, 244.3, 144.7)`, `(749.3, 978, 244.3, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1189.7, 980.1, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1420.4, 980.1, 284.4)` | `29.16px` / `normal` |
| Equipe | `(37.8, 1721.5, 980.1, 355.7)` | `29.16px` / `normal` |
| Trilho estático | `(1029.8, 510.5, 12.4, 1188.7)` | `0px` / `normal` |
| Indicador estático | `(1031.3, 510.5, 9.4, 903.4)` | `0px` / `normal` |

### Heróis — Tigran · Equipamentos e seis slots

Menu → **Heróis** → **Tigran · Equipamentos e seis slots**. [Inicial](../View/equipamentos.html) · [HTML em camadas](../Screens/Heroes/equipamentos.html) · [PNG](../References/Heroes/equipamentos.png) · [JSON de medidas](../Layout/Heroes/equipamentos.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |

### Equipamentos — Oficina · Equipamentos e Crafting

Menu → **Equipamentos** → **Oficina · Equipamentos e Crafting**. [Inicial](../View/oficina.html) · [HTML em camadas](../Screens/Equipment/oficina.html) · [PNG](../References/Equipment/oficina.png) · [JSON de medidas](../Layout/Equipment/oficina.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 153.4)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1725, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Palco da oficina | `(62.6, 603.6, 954.8, 482.7)` | `0px` / `normal` |
| Personagem | `(353.7, 658.7, 372.6, 372.6)` | `0px` / `normal` |
| Área dos seis slots | `(62.6, 603.6, 954.8, 482.7)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(78.8, 619.8, 239.8, 142.5)`, `(761.4, 619.8, 239.8, 142.5)`, `(78.8, 773.7, 239.8, 142.5)`, `(761.4, 773.7, 239.8, 142.5)`, `(78.8, 927.6, 239.8, 142.5)`, `(761.4, 927.6, 239.8, 142.5)` | `0px` / `3.24px` |
| Inventário da oficina | `(37.8, 1131.6, 1004.4, 569.6)` | `24.84px` / `normal` |
| Crafting | `(62.6, 1572.2, 954.8, 104.2)` | `0px` / `15.12px` |

### Heróis — Fyra · Equipamentos

Menu → **Heróis** → **Fyra · Equipamentos**. [Inicial](../View/heroi-fyra.html) · [HTML em camadas](../Screens/Heroes/heroi-fyra.html) · [PNG](../References/Heroes/heroi-fyra.png) · [JSON de medidas](../Layout/Heroes/heroi-fyra.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |

### Heróis — Luma · Estado bloqueado

Menu → **Heróis** → **Luma · Estado bloqueado**. [Inicial](../View/heroi-luma.html) · [HTML em camadas](../Screens/Heroes/heroi-luma.html) · [PNG](../References/Heroes/heroi-luma.png) · [JSON de medidas](../Layout/Heroes/heroi-luma.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |

### Heróis — Brutus · Estado bloqueado

Menu → **Heróis** → **Brutus · Estado bloqueado**. [Inicial](../View/heroi-brutus.html) · [HTML em camadas](../Screens/Heroes/heroi-brutus.html) · [PNG](../References/Heroes/heroi-brutus.png) · [JSON de medidas](../Layout/Heroes/heroi-brutus.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |

### Heróis — Niko · Estado bloqueado

Menu → **Heróis** → **Niko · Estado bloqueado**. [Inicial](../View/heroi-niko.html) · [HTML em camadas](../Screens/Heroes/heroi-niko.html) · [PNG](../References/Heroes/heroi-niko.png) · [JSON de medidas](../Layout/Heroes/heroi-niko.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |

### Heróis — Slot · Capacete

Menu → **Heróis** → **Slot · Capacete**. [Inicial](../View/slot-capacete.html) · [HTML em camadas](../Screens/Heroes/slot-capacete.html) · [PNG](../References/Heroes/slot-capacete.png) · [JSON de medidas](../Layout/Heroes/slot-capacete.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Modal | `(59.4, 573.7, 961.2, 772.6)` | `0px` / `normal` |
| Equipamento atual | `(99.4, 742.1, 881.3, 131.9)` | `26.46px` / `25.38px` |
| Itens compatíveis | `(99.4, 969.2, 881.3, 136.1)` | `0px` / `11.88px` |
| Ações do modal | `(99.4, 1200.5, 881.3, 105.8)` | `0px` / `12.96px` |

### Heróis — Slot · Armadura / Substituir

Menu → **Heróis** → **Slot · Armadura / Substituir**. [Inicial](../View/slot-armadura.html) · [HTML em camadas](../Screens/Heroes/slot-armadura.html) · [PNG](../References/Heroes/slot-armadura.png) · [JSON de medidas](../Layout/Heroes/slot-armadura.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/inventory_slots/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Modal | `(59.4, 573.7, 961.2, 772.6)` | `0px` / `normal` |
| Equipamento atual | `(99.4, 742.1, 881.3, 131.9)` | `26.46px` / `25.38px` |
| Itens compatíveis | `(99.4, 969.2, 881.3, 136.1)` | `0px` / `11.88px` |
| Ações do modal | `(99.4, 1200.5, 881.3, 105.8)` | `0px` / `12.96px` |

### Heróis — Slot · Calça / Equipar

Menu → **Heróis** → **Slot · Calça / Equipar**. [Inicial](../View/slot-calca.html) · [HTML em camadas](../Screens/Heroes/slot-calca.html) · [PNG](../References/Heroes/slot-calca.png) · [JSON de medidas](../Layout/Heroes/slot-calca.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/inventory_slots/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Modal | `(59.4, 573.7, 961.2, 772.6)` | `0px` / `normal` |
| Equipamento atual | `(99.4, 742.1, 881.3, 131.9)` | `26.46px` / `25.38px` |
| Itens compatíveis | `(99.4, 969.2, 881.3, 136.1)` | `0px` / `11.88px` |
| Ações do modal | `(99.4, 1200.5, 881.3, 105.8)` | `0px` / `12.96px` |

### Heróis — Slot · Bota

Menu → **Heróis** → **Slot · Bota**. [Inicial](../View/slot-bota.html) · [HTML em camadas](../Screens/Heroes/slot-bota.html) · [PNG](../References/Heroes/slot-bota.png) · [JSON de medidas](../Layout/Heroes/slot-bota.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Modal | `(59.4, 573.7, 961.2, 772.6)` | `0px` / `normal` |
| Equipamento atual | `(99.4, 742.1, 881.3, 131.9)` | `26.46px` / `25.38px` |
| Itens compatíveis | `(99.4, 969.2, 881.3, 136.1)` | `0px` / `11.88px` |
| Ações do modal | `(99.4, 1200.5, 881.3, 105.8)` | `0px` / `12.96px` |

### Heróis — Slot · Anel

Menu → **Heróis** → **Slot · Anel**. [Inicial](../View/slot-anel.html) · [HTML em camadas](../Screens/Heroes/slot-anel.html) · [PNG](../References/Heroes/slot-anel.png) · [JSON de medidas](../Layout/Heroes/slot-anel.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Modal | `(59.4, 573.7, 961.2, 772.6)` | `0px` / `normal` |
| Equipamento atual | `(99.4, 742.1, 881.3, 131.9)` | `26.46px` / `25.38px` |
| Itens compatíveis | `(99.4, 969.2, 881.3, 136.1)` | `0px` / `11.88px` |
| Ações do modal | `(99.4, 1200.5, 881.3, 105.8)` | `0px` / `12.96px` |

### Heróis — Slot · Amuleto

Menu → **Heróis** → **Slot · Amuleto**. [Inicial](../View/slot-amuleto.html) · [HTML em camadas](../Screens/Heroes/slot-amuleto.html) · [PNG](../References/Heroes/slot-amuleto.png) · [JSON de medidas](../Layout/Heroes/slot-amuleto.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Modal | `(59.4, 499.7, 961.2, 920.6)` | `0px` / `normal` |
| Equipamento atual | `(99.4, 668.2, 881.3, 131.9)` | `26.46px` / `25.38px` |
| Itens compatíveis | `(99.4, 895.2, 881.3, 284)` | `0px` / `11.88px` |
| Ações do modal | `(99.4, 1274.5, 881.3, 105.8)` | `0px` / `12.96px` |

### Equipamentos — Slots · Equipamento e substituição ilustrados

Menu → **Equipamentos** → **Slots · Equipamento e substituição ilustrados**. [Inicial](../View/equipamentos-resultado.html) · [HTML em camadas](../Screens/Equipment/equipamentos-resultado.html) · [PNG](../References/Equipment/equipamentos-resultado.png) · [JSON de medidas](../Layout/Equipment/equipamentos-resultado.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/controls/`, `Components/beastbound/equipment/`, `Components/beastbound/equipment/icons/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/inventory_actions/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Retratos | `(37.8, 321, 1004.4, 170.6)` | `0px` / `15.66px` |
| Janela dos painéis de Heróis | `(37.8, 510.5, 1004.4, 1188.7)` | `0px` / `16.74px` |
| Palco do herói | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Palco da oficina | `(46, 613.6, 988, 529.2)` | `0px` / `normal` |
| Personagem | `(348.3, 686.5, 383.4, 383.4)` | `0px` / `normal` |
| Área dos seis slots | `(46, 633.6, 988, 489.2)` | `16.2px` / `11.34px 442.8px` |
| Slot de equipamento | `(62.2, 649.8, 256.4, 144.7)`, `(761.4, 649.8, 256.4, 144.7)`, `(62.2, 805.8, 256.4, 144.7)`, `(761.4, 805.8, 256.4, 144.7)`, `(62.2, 961.8, 256.4, 144.7)`, `(761.4, 961.8, 256.4, 144.7)` | `0px` / `3.24px` |
| Nome, nível e ações | `(37.8, 1157.3, 1004.4, 213.9)` | `4.104px 21.6px 12.42px` / `normal` |
| Atributos | `(37.8, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |
| Equipe | `(548.4, 1388, 493.8, 311.2)` | `27px 29.16px` / `normal` |

### Habilidades — Tigran · Árvore de habilidades

Menu → **Habilidades** → **Tigran · Árvore de habilidades**. [Inicial](../View/habilidades.html) · [Inferior](../View/habilidades-inferior.html) · [HTML em camadas](../Screens/Skills/habilidades.html) · [PNG](../References/Skills/habilidades.png) · [JSON de medidas](../Layout/Skills/habilidades.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 2688 px.

[HTML inferior](../Screens/Skills/habilidades-inferior.html) · [PNG inferior](../References/Skills/habilidades-inferior.png) · [HTML integral](../Screens/Skills/habilidades-integral.html) · [PNG integral](../References/Skills/habilidades-integral.png).

| Vista | Janela de recorte | Faixa de conteúdo antes do recorte | Trilho | Indicador | Deslocamento relativo da faixa |
| --- | --- | --- | --- | --- | ---: |
| Inicial | `(0, 0, 1080, 1920)` | `(0, 0, 1080, 2688)` | `(1049.8, 41, 12.4, 1837.9)` | `(1051.3, 41, 9.4, 1312.8)` | 0 px |
| Inferior | `(0, 0, 1080, 1920)` | `(0, -768, 1080, 2688)` | `(1049.8, 41, 12.4, 1837.9)` | `(1051.3, 566.1, 9.4, 1312.8)` | -768 px |
| Integral | `(0, 0, 1080, 2688)` | `(0, 0, 1080, 2688)` | `(1049.8, 41, 12.4, 1837.9)` | `(1051.3, 41, 9.4, 1312.8)` | 0 px |

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/characters/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/scrollbars/`, `Components/beastbound/skill_tree/connections/`, `Components/beastbound/skill_tree/icons/`, `Components/beastbound/skill_tree/nodes/`, `Components/beastbound/skill_tree/ui/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Árvore de habilidades | `(0, 0, 1080, 2688)` | `0px` / `normal` |
| Perfil e pontos | `(40, 174.9, 1000.1, 176)` | `24.3px` / `22.68px` |
| Tabuleiro | `(40, 376.9, 1000.1, 1740)` | `0px` / `normal` |
| Conexão de caminho | `(40, 376.9, 1000.1, 1740)`, `(40, 376.9, 1000.1, 1740)`, `(40, 376.9, 1000.1, 1740)` | `0px` / `normal` |
| Medalhão e rótulo de habilidade | `(95.8, 673.9, 248.4, 175.3)`, `(125.8, 965.9, 248.4, 175.3)`, `(95.8, 1257.9, 248.4, 175.3)`, `(125.8, 1549.9, 248.4, 175.3)`, `(95.8, 1841.9, 248.4, 175.3)`, `(415.8, 673.9, 248.4, 175.3)`, `(385.8, 965.9, 248.4, 175.3)`, `(415.8, 1257.9, 248.4, 175.3)`, `(385.8, 1549.9, 248.4, 175.3)`, `(415.8, 1841.9, 248.4, 175.3)`, `(735.8, 673.9, 248.4, 175.3)`, `(705.8, 965.9, 248.4, 175.3)`, `(735.8, 1257.9, 248.4, 175.3)`, `(705.8, 1549.9, 248.4, 175.3)`, `(735.8, 1841.9, 248.4, 175.3)` | `0px` / `9.18px` |
| Legenda de estados | `(94, 2054.9, 892.1, 31.7)` | `0px` / `10.8px` |
| Ficha da habilidade selecionada | `(40, 2139.5, 1000.1, 472.1)` | `27px 32.4px` / `20.52px` |
| Botão ilustrativo de desbloqueio | `(72.3, 2498.2, 935.3, 86.4)` | `0px` / `15.12px` |
| Trilho estático | `(1049.8, 41, 12.4, 1837.9)` | `0px` / `normal` |
| Indicador estático | `(1051.3, 41, 9.4, 1312.8)` | `0px` / `normal` |

### Heróis — Equipe · Estados dos botões

Menu → **Heróis** → **Equipe · Estados dos botões**. [Inicial](../View/equipe-estados.html) · [HTML em camadas](../Screens/Heroes/equipe-estados.html) · [PNG](../References/Heroes/equipe-estados.png) · [JSON de medidas](../Layout/Heroes/equipe-estados.json).

**Área visível:** 1080 × 1920, Portrait 9:16. **Composição integral:** 1080 × 1920 px.

Principais pastas de componentes: `Components/beastbound/backgrounds/`, `Components/beastbound/fonts/`, `Components/beastbound/icons/`, `Components/beastbound/navigation/`, `Components/beastbound/resources/`, `Components/beastbound/ui/`.

| Elemento | Retângulo(s) em px `(x, y, w, h)` | Padding / gap do primeiro elemento |
| --- | --- | --- |
| Canvas | `(0, 0, 1080, 1920)` | `0px` / `normal` |
| Cabeçalho | `(0, 0, 1080, 166.8)` | `35.1px 37.8px 22.68px` / `25.92px` |
| Navegação inferior | `(0, 1720.8, 1080, 199.3)` | `16.74px 27.54px 32.94px` / `normal` |
| Painel de estados | `(59.4, 666, 961.2, 260.2)`, `(59.4, 969.4, 961.2, 260.2)`, `(59.4, 1272.8, 961.2, 260.2)` | `42.12px` / `normal` |

