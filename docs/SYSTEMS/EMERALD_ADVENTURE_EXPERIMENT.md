# Emerald Adventure visual experiment

Branch experiment/emerald-adventure-ui, based on 05dceb7. The supplied 756×1344 composition and 864×1152 transparent sheet are the visual references. Logical canvas remains 1080×1920. Only Aventura receives the new dark teal/gold skin; other tabs restore the former global shell. The combat area extends behind the compact skill panel. Existing forest/terrain parallax and animated hero sprites are retained; a presentation-only vertical offset aligns ground contact without changing logical range, battle movement, stats, timers, rewards, map, or missions. Map, pause/repeat, chest, manual skills, navigation and Ferreiro shortcut remain functional. Guilda, Eventos, Opções, Ranking, Correio are decorative placeholders; no systems added. Player identity/XP still use the existing header values, not the screenshot numbers.

Optional reference PNGs in ui/emerald/reference are extracted from the provided transparent sheet. The connector cannot transfer local binary assets directly; a separate ZIP contains them. Without it, the branch uses built-in textures plus new vector fallbacks. Import the optional pack via Godot after extracting to repo root. Portrait/skill imagery only replaces compatible visuals; hero sprites keep existing animation atlases. No screenshot is used as a full-screen texture. Actual visual parity requires local rendering and iteration. No balance changes or merge to main.

The experiment uses a compact 155 logical pixel navigation bar in Adventure only; on other routes, original layout and dimensions return. Safe area inset uses route-specific base Y. Existing combat control and persistent-shell tests updated for the new palette and route-specific layout. Runtime not executed here. The optional assets ZIP contains clean crops where possible; shortcuts with baked NEW badges use vector fallbacks instead. Existing forest/terrain art is retained; this is not a pixel-identical reconstruction of the supplied painted forest.

Visual pass 2: increased hero art at fixed foot anchor and adjusted presentation-only ground offset; matched overlay bounds. Mirrored both existing landscape layers to favor the reference orientation. Native skill panel no longer scales nested UI; improved title layering, icon size and two-line labels. New Dastan illustrations, decorative gradient plates, stronger portrait, teal level chip, improved navigation and chapter-specific boss label. No combat rule changes. Pending local visual and runtime verification.

Final detail pass: chapter emblems resolve from the existing map_assets/chapters directory and update only when the chapter changes; active pause/repeat retain their visual state on gradient plates; selected navigation adds a gold diamond. No extra asset package required for these changes. Existing reference PNG pack remains optional. Runtime check pending.

## Continuous L header and global navigation

The Emerald header silhouette is a single transparent SVG: full-width top band, curved inside corner at the region panel and extended left resource column, with double ornamental border. The chapter panel remains independent and is inset within the opening. Only Adventure uses this extended header; other screens retain their compact header so existing content does not overlap it. The Emerald TabBar is now a single persistent global component across all routes, including Map, with fixed 155 logical pixel height and base Y 1765, shared assets, selection ornament and Android safe inset. It is initialized once rather than reconstructed or recolored during route changes. The existing Shop entry remains inert. Existing screens' body layouts are unchanged; the previous 44.2px footer gap can be used by later visual revisions. Focused navigation tests updated; Godot runtime remains pending.

## Shared header and continuous panorama

The L-shaped header and resource controls now initialize once in the persistent shell, including on Map. Map's legacy header styling is optional for standalone scenes; embedded scenes remove local headers. Existing Heroes/Inventory/Map content uses a uniform fit inside the shared safe rectangle (390 to 1765 logical pixels, minus safe insets), preserving aspect and hit targets until individual screen redesign. Missions has a shorter scroll viewport with explicit safe margins. No gameplay or data rules changed. Adventure forest extends above the combat area behind the translucent chapter panel. It retains the same horizontal tile width, mirror/repeat, motion and terrain base; the forest image is stretched vertically to cover the additional canopy area. Root clipping remains, combat clipping is disabled for this continuous visual layer. Navigation and forest scroll tests updated. Godot runtime and visual review pending.

## Reference chapter HUD fidelity

Chapter panel now touches the common L boundary: X=230, no duplicate left edge, simple round right corners, translucent gradient with the live scenery visible. Header resource chips aligned, chapter title and wave text measured as contiguous text runs. A dedicated texture-backed wave control draws ten beveled green capsules, true partial fill, smooth 0.38s transitions and a pulsing yellow front glow at 30Hz; reset/phase regressions snap back without residual progress. It uses the real current/total wave values, not screenshot values. Green diamond and gold map button are purpose-made SVGs. Existing forest test extended for exact fractional target and reset. Runtime rendering not verified remotely.

Further HUD refinement: resource label fit is measured whenever the currency/energy values change; the three rows use fixed internal padding. Chapter glass is darker with higher-contrast typography and a finer illuminated outline. The loading bar now uses one continuously cropped green fill, with decorative bevels only on its filled portion, plus a two-layer animated gold front. Visual progress remains current wave / total waves. Tests cover exact width, full fill, reset, and energy containment. Runtime and pixel fidelity still require local validation.

## Emerald typography

New reusable roles in scripts/ui/emerald_typography.gd: Lora 700 (display), Roboto Condensed 650/500/400 (title/chapter/small), Roboto 400/500 (body/numeric). The bundled variable fonts and OFL texts come from google/fonts at d09e8d5f6625799e52fd953a339dac3b3f18683b; no platform font dependencies. Applied to shared header, navigation and Adventure HUD, including measured chapter runs, readable phase and boss text, status controls, HP, skill labels and new native victory ribbon. The XP bar preserves the original displayed fraction; only its frame, fill and jewel are replaced, no player XP logic added. Other screens retain existing body layouts and typography until their redesign; shared header/footer always use the new roles. Static checks and focused test updates; Godot runtime pending.

Typography correction: phase, separator and wave count now share a single native Label with the same baseline, font and color. Legacy Onda children remain hidden for compatibility. Chapter and region title rectangles are assigned after changing fonts, and their ascents are matched even if the region title needs a smaller size. Tests cover single-line output and double-digit updates; local rendering pending.

## Emerald Heroes screen

Embedded Heroes now uses the L opening for the real active team, actual bond name, level and potency (no invented flat damage bonus). Manage toggles an explicit add/remove action for the selected hero; full/locked states disable it. Legacy team controls remain in the tree for compatibility but are hidden in the embedded screen. Body uses full 1080 logical width, a safe-height scroll viewport, original eight equipment slots/rarity and selected hero, native details/skills/bonds actions, real stats/XP. Green/gold skin and vector sanctuary overlay use the existing forest image and original hero/item textures; no new character art or gameplay mechanics. Standalone Heroes retains its previous layout. Existing shell test extended; runtime pending.

### Heroes polish pass

Revisited the approved generated mockup and local screenshot. Richer nine-slice plates and gold primary actions, cropped cached hero portraits, larger roster, title crest, illustrated stone sanctuary overlay, larger equipment presentation, consistent attributes and XP. Team header keeps the actual conditional Beastbond power and adds real progress toward the next bond level, hidden during team management. Native 1080-wide layout uses most of the available vertical space; Safe Area may still require scrolling. Existing original character portraits and item icons are retained, not replacements copied from mockup. Static checks only; local Godot rendering pending.

### Illustrated-light polish

Reference-inspired metallic gradients, layered gold borders, corner ornaments and deeper emerald panels. Hero cards and the persistent selected navigation tab have animated edge glints. Sanctuary has a separate lightweight 24 Hz decorative overlay with light rays, glowing rune ring and 14 floating motes; original hero sprite, item slots, input and data remain separate. XP and bond bars use updated gradient textures, XP tip has animated glint. No global glow postprocessing or gameplay changes. Shared header geometry and navigation geometry preserved. Static review only; render and mobile performance need local verification.

## Inventory adoption

Adopted approved Emerald design as current experimental identity in MODERN_DESIGN_SYSTEM.md. Embedded inventory uses contextual bag capacity in the header opening, four-column native-size cards, real names/rarity/quantity, shared metallic plates, real capacity fill, adaptive forge and bulk footer, and inline item panel positioning. Legacy standalone view keeps its previous layout. Existing actions and preview mode are retained, no changes to item/economy/forge rules. Reforge view itself remains a later visual migration. Godot runtime pending.

Inventory polish after local visual feedback: capacity track and fill use fixed corner nine-slice geometry instead of stretched short SVGs; occupancy count and label share a measured baseline region, zero capacity usage hides fill. Simplified gold plates avoid distorted ornaments in wide, short controls. Forge icon enlarged and changed to approved emerald art; card labels larger and brighter. Known amulets and astral focus use their distinct visual icons, without touching item definitions or stats. Existing layout, four columns, inline actions and footer preserved. Local rendering pending.


## Aventura ilustrada

A apresentação da Aventura usa `illustrated_adventure_skin.gd` sobre os controles existentes. O cabeçalho e a navegação são globais e mantêm a mesma apresentação nas rotas do shell. O fundo vertical ilustrado fica fixo enquanto o chão mantém o loop do JourneyController. Os dados de vida, ondas, habilidades e ações continuam ligados aos serviços existentes.

### Referência Stitch

A tela “Aventura — Ilustrada Clean” orienta a geometria e os gradientes das superfícies. As superfícies e a moldura usam PNGs transparentes renderizados do CSS/SVG original com Chromium. A fonte HTML e o gerador ficam em `tools/stitch`. Para regenerar, instale Playwright, instale seu Chromium e execute `node tools/stitch/render_adventure.cjs` na raiz. A variável `CHROMIUM` pode apontar para outro executável. As texturas usam margens de expansão para preservar as sombras sem aumentar as áreas de toque. Os ícones vêm de Google Material Symbols, com licença Apache 2.0 em `ui/adventure/illustrated_icons/LICENSE.txt`. Baloo 2 e JetBrains Mono são distribuídas com suas licenças OFL em `fonts/illustrated`. Nunito permanece como fonte de corpo.

O HUD reserva uma faixa livre para os personagens e exibe as habilidades realmente equipadas. Espaços sem habilidade exibem o estado vazio. O mapa continua acessível pelo controle da fase. A navegação não modifica as regras do combate ou os saves.

## Cena nativa da Aventura

A referência é o HTML “Aventura — Ilustrada Clean” em `tools/stitch`. O mapa visual foi traduzido para a cena `scenes/ui/adventure_native_hud.tscn` e o tema `scenes/ui/adventure_theme.tres`.

| Bloco | Nós Godot | Tokens principais |
| --- | --- | --- |
| Fase | PanelContainer, VBoxContainer, HBoxContainer, ProgressBar, Button | painel #0D2B37, trilho #071922, progresso #F5A623 |
| Vida | HBoxContainer, PanelContainer, VBoxContainer, ProgressBar | painel #123645, vida #22C55E |
| Habilidades | PanelContainer, VBoxContainer, HBoxContainer, Button e Label | coral #C94332, borda #4CA9A4, texto #FFF1D6 |
| Cabeçalho e navegação | Shell persistente existente | compartilhados entre rotas |

Os containers distribuem os controles com separações de 8 a 20 pixels lógicos. Baloo 2 e JetBrains Mono compõem a tipografia. O tema usa StyleBoxTexture com superfícies vetoriais escaláveis para preservar os cantos e gradientes, e StyleBoxFlat para trilhos e estados auxiliares. As superfícies são geradas por `tools/stitch/build_native_surfaces.cjs`. A integração em `adventure_native_hud.gd` lê a sessão existente e encaminha as ações ao combate e ao shell. Os nós antigos permanecem ocultos para compatibilidade com o runtime. Não há mudança nas regras ou nos saves.

### Revisão de proporções

Os recuos internos dos painéis, o espaçamento entre habilidades e os raios dos botões foram ajustados para a referência visual. O cabeçalho e a navegação continuam compartilhados. Os ícones permanecem independentes dos textos e as habilidades exibem os dados reais da sessão.


## Aventura com o arquivo Figma fornecido

A tela “Aventura — Ilustrada Clean” do arquivo Untitled.fig fornece o fundo e as formas dos componentes. A origem e os identificadores estão em `ui/adventure/figma/source.json`. O HUD e o shell compartilhado posicionam as peças nas coordenadas do frame de 390 × 884,5, com grupos superiores e inferiores ancorados à área segura do viewport. As proporções dos componentes são preservadas e o espaço central se adapta ao viewport do jogo.

Textos, controles, vida, ondas e habilidades continuam vinculados à sessão. Os sprites existentes permanecem animados. As camadas de terreno anteriores ficam ocultas nesta apresentação para preservar a composição do fundo fornecido. Cabeçalho e navegação são compartilhados entre as rotas. O arquivo de origem não é distribuído com o projeto.

A revisão de proporções utiliza a escala horizontal para a largura e 78,39% dessa escala na vertical para o viewport 1080 × 1920. Os textos e ícones foram compensados para preservar suas proporções. O espaço central se adapta em telas mais altas.

### Cenário de combate

Na apresentação Figma, uma TextureRect direta em `Fundo_Base` exibe a floresta em toda a tela, atrás dos painéis. `combat_scenery.gd` limita a vegetação e o chão à área de combate e desenha seu contorno fino. Chão e vegetação usam velocidades distintas e repetição espelhada. O movimento acompanha o progresso e a câmera do JourneyController. A linha de contato da pista orienta a posição visual dos personagens. Os painéis de vida permanecem fora da pista.

O panorama `scenario/emerald_forest/combat_panorama.png` ocupa a camada distante da arena. Duas cópias espelhadas permitem repetir o deslocamento sem uma quebra brusca nas extremidades. O panorama se move a 24 unidades por segundo de progresso, a vegetação a 48 e o chão a 64.

A referência com moldura do arquivo Figma fornecido contém o frame “Main - 2. ÁREA NEUTRA RESERVADA AO COMBATE”, em 12, 247, com 366 × 407 no frame de 390 × 885. A borda interna usa raio 24, espessura 2 e turquesa com 40% de opacidade. A superfície usa #0A212B com 35% de opacidade. O topo acompanha a área segura e a base acompanha os cartões de vida. Em telas mais altas, a arena cresce entre os grupos do HUD. O arquivo Figma completo não é distribuído com o projeto.
