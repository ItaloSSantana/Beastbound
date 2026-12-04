# Beastbound — Exportação UI/UX

Extraia o ZIP e abra **`Beastbound_UI_Export/index.html`** no navegador. O menu dá acesso direto a todas as telas e variantes. Onde há conteúdo abaixo da dobra, **Vista inicial** e **Vista inferior** abrem arquivos distintos, sem mover nada dentro da composição. Não precisa instalar dependências, iniciar um servidor ou ficar conectado.

| Caminho                          | O que contém                                                                                                                                                                                              |
| -------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Screens/`                       | Composições HTML em camadas, por família. Cada uma carrega SVGs independentes e mantém os rótulos como texto. Sem scripts, animações, cliques ou rolagem.                                                 |
| `References/`                    | Um PNG inicial de 1080 × 1920 por quadro. Nas telas extensas, há também `-inferior.png` (1080 × 1920) e `-integral.png` (1080 × altura total). Não use os PNGs como texturas de tela.                     |
| `Components/beastbound/`         | SVGs individuais, PNGs transparentes alternativos de sprites e ícones de equipamentos, fontes e licenças.                                                                                                 |
| `Layout/`                        | Um JSON por quadro: canvas total, área visível, posição e tamanho por camada, pai/filho, estilos, assets e caixas de texto. Nas telas extensas, inclui as medidas da janela de recorte e da barra visual. |
| `Documentation/GODOT_UI_SPEC.md` | Constraints por família, medidas numéricas por quadro, anchors, área segura e tradução para nós de Godot 4.7.2.                                                                                           |
| `Documentation/ASSET_CATALOG.md` | Relação de arquivos, dimensões intrínsecas, formato, papel e quadros onde aparecem.                                                                                                                       |
| `Documentation/DESIGN_GUIDE.md`  | Identidade, tipografia, paleta e estados visuais.                                                                                                                                                         |
| `Documentation/SCREEN_INDEX.md`  | Acesso direto a cada quadro, PNG, composição e mapa de medidas.                                                                                                                                           |

Para o Codex, envie o ZIP e indique o quadro pelo nome ou ID no índice. Reconstrua os textos como nós `Label`, os gráficos como texturas e os estados como composições distintas. Não há cenas `.tscn`, regras de jogo ou scripts no pacote.
