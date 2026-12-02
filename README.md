# Beastbound — assets da tela estática

`Gameplay_Mobile_1080x1920` é a referência fixa de **1080 × 1920 px** da tela aprovada, sem margens externas nem moldura. A versão responsiva em `src/App.tsx` não foi alterada.

- `Gameplay_Mobile_1080x1920.tscn` — cena Godot estática, organizada em Cabeçalho, Região, Combate, Habilidades e Navegação. Cada imagem usa um `TextureRect` próprio; os textos são nós `Label` editáveis. A cena não contém scripts, animações ou ações.
- `Gameplay_Mobile_1080x1920.html` — referência visual independente, sem JavaScript. Abra o arquivo dentro desta pasta para carregar os SVGs e as fontes locais. A referência permanece com 1080 × 1920 px mesmo se a janela for menor.

Os SVGs são vetoriais e reutilizáveis, sem imagens rasterizadas, fontes incorporadas ou filtros. Os arquivos de fonte **Outfit** e **Oxanium** são fornecidos em `fonts/`, com as licenças SIL Open Font License.

O pacote completo para entrega está em `public/exports/Gameplay_Mobile_1080x1920.zip`. Extraia-o antes de abrir o HTML ou importar o projeto.

| Pasta         | Conteúdo                                                                           |
| ------------- | ---------------------------------------------------------------------------------- |
| `scenario/`   | Floresta e decorações sobrepostas, com as mesmas dimensões e origem                |
| `characters/` | Tigran, Fyra, slime e cogumelo provisórios, mais a sombra reutilizável             |
| `ui/`         | Painéis, avatar, indicadores, trilhas e preenchimentos de HP/XP, segmentos de onda |
| `resources/`  | Moedas, cristais e experiência                                                     |
| `skills/`     | Ícones provisórios, fundos dos quatro espaços, marcadores e divisórias             |
| `navigation/` | Cinco ícones da barra inferior                                                     |
| `controls/`   | Pausa, velocidade e indicadores de combate e de modo automático                    |
| `branding/`   | Emblema da região e assets de marca preservados fora da tela de combate            |

## Abrir no Godot

1. Importe o `project.godot` desta pasta no Godot 4. A cena principal já está configurada. A janela de referência é reduzida para caber no desktop, mas o viewport e o `Control` raiz continuam com **1080 × 1920**.
2. Abra `Gameplay_Mobile_1080x1920.tscn`. Os cenários estão em camadas alinhadas; os placeholders, sombras e estados das barras são peças separadas. O filtro `Nearest` está aplicado ao cenário e aos placeholders.
3. Para levar a cena a outro projeto, preserve os caminhos relativos à raiz (`ui/`, `scenario/`, `fonts/` e demais categorias), ou ajuste os caminhos `res://` no `.tscn`. As dimensões e a posição de cada elemento já estão definidas.

Moedas, níveis, HP, XP, onda e recargas são somente valores ilustrativos. A configuração de áreas seguras em dispositivos específicos fica para a implementação do jogo.
