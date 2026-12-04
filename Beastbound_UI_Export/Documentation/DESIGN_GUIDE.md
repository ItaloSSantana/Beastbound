# Beastbound — DESIGN_GUIDE

Referência visual de RPG Chibi Pixel Art, vertical 9:16, sem mockup de aparelho. Escolha um quadro pelo [Menu da demonstração](../index.html). Os estados são ilustrações independentes; nenhum indica que o sistema já está implementado.

## Paleta

| Token           | HEX                               | Papel                                         |
| --------------- | --------------------------------- | --------------------------------------------- |
| Fundo externo   | `#171120`                         | Fundo de apresentação e base mais escura      |
| Base roxa       | `#251B32`                         | Fundo da UI                                   |
| Painel roxo     | `#332640`                         | Área interna dos painéis                      |
| Linha lilás     | `#6F5270`                         | Bordas secundárias e divisões                 |
| Borda quente    | `#AE887F`                         | Enquadramento da trilha e painéis de destaque |
| Texto           | `#FAE9F0`                         | Rótulos e valores principais                  |
| Apoio           | `#CEB8D6`                         | Subtítulos, textos de ajuda e estados neutros |
| Dourado         | `#F5D299`                         | Seleção, rótulos de destaque e quantidades    |
| Ação quente     | `#503548` / `#FFE4B6`             | Fundo e contraste dos botões dourados         |
| Rosa perigo     | `#FFDAE1`                         | Descarte e remoção                            |
| Verde progresso | `#B7E6B0` / `#75C69E` / `#4D9D8C` | Três patamares da barra de vida               |
| Lilás XP        | `#E9B7F7` / `#B681DD` / `#815CAE` | Três patamares da barra de experiência        |
| Véu             | `#120D1B` a 85%                   | Isola modal sem alterar o conteúdo do fundo   |

As molduras mantêm cantos facetados ou arredondados e contornos internos discretos. Os SVGs dos painéis e botões contêm seus próprios gradientes, bordas e sombras decorativas. Para os efeitos CSS que não são texturas, use os valores exatos em `style` no mapa de layout.

## Tipografia e proporções

- **Nunito** para leitura e **Exo 2** para títulos, rótulos de ação e números. Tipografia real e quebras são especificadas em `Layout/`. Fontes e licenças ficam em `Components/beastbound/fonts/`.
- Mantenha sprites pixelados separados de fundos e retratos; ícones não devem comandar o layout. Use os PNGs transparentes como alternativa aos SVGs de personagens e itens.
- Painéis e títulos ocupam a área útil lateral; comprimento dos rótulos foi projetado para o canvas de celular, não para desktop. Em quadros com modal e filtros, não corte a base da tela nem use scroll para revelar informações.
- Nas telas extensas, a janela permanece em 9:16 e a arte continua na mesma escala. Inventário mantém filtros/ações fixos em torno da grade; Heróis preserva o palco e dá largura integral a atributos e equipe; Habilidades usa a distância vertical para separar os ramos e identificar cada nó pelo nome. O trilho escuro e o indicador dourado são dois SVGs: o indicador aparece no início ou no fim, conforme o quadro estático.

## Tratamento dos estados

- **Selecionado**: moldura quente, cor de foco e/ou emblema separado. **Disponível**: moldura neutra e contraste integral. **Bloqueado**: moldura fria, arte atenuada, cadeado independente. Na grade de Inventário, protegido e equipado nunca são apresentados como opções selecionadas.
- **Dificuldades**: NORMAL no mapa principal, DIFÍCIL e EXTREMO bloqueados na amostra inicial aberta. As seleções DIFÍCIL e EXTREMO são quadros isolados de referência, sem requisitos de desbloqueio. O exemplo de capítulo disponível também é isolado.
- **Combate**: execução, pausa e repetição têm rótulos e cores próprias; nenhum sprite é animado. **Habilidades**: cor dos caminhos é acompanhada por marcações de estado, incluindo seleção e bloqueio.
- **Slots**: preserve o tipo de item alinhado abaixo do ícone. Modele fundo do slot, item, indicação de equipado, texto e realce como camadas separadas.

Consulte [GODOT_UI_SPEC.md](GODOT_UI_SPEC.md) para anchors e medidas e [ASSET_CATALOG.md](ASSET_CATALOG.md) para arquivos, dimensões e usos.
