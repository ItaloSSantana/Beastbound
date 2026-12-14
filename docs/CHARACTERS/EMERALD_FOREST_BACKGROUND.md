# Floresta Esmeralda — cenário de combate ilustrado

Primeira região convertida da pixel art para fantasia 2D ilustrada, seguindo o conceito visual aprovado com Maeron. Não altera layout, personagens, colisões, recompensas ou motor de combate.

## Assets
Instalar o pacote na raiz do projeto (ao lado de project.godot):
- `scenario/emerald_forest/forest.webp`: panorama 1774×887.
- `scenario/emerald_forest/terrain.webp`: faixa inferior 1774×319, transição alpha suave na borda superior, extraída do mesmo panorama.

Os dois arquivos são necessários para ativar a arte nova. Sem ambos, o cenário SVG anterior permanece funcional. A entrega dos binários é separada do commit por limitação do conector. Após extrair, importar no Godot e versionar os WebP junto com os respectivos arquivos .import gerados pelo editor.

## Movimento
O JourneyController usa duas camadas a 36 e 64 pixels lógicos por segundo, respectivamente, com filtro linear e proporção preservada. As cópias alternam entre normal e espelhada; bordas correspondentes coincidem e o cálculo por módulo de duas larguras permite deslocamentos longos sem lacunas. O cenário inicia centralizado. A faixa de terreno permanece alinhada à base da área de combate e sua transparência suaviza a transição para a floresta. Não são quatro planos independentes: o primeiro plano e o terreno estão na mesma faixa nesta versão.

O relógio de caminhada e a mistura de movimento existente controlam a rolagem e os quadros de caminhada do Maeron. A aproximação desacelera, combate e pausa congelam o cenário, a caminhada seguinte retoma a rolagem. A restauração de snapshots conserva os offsets quando fornecidos; o apresentador global continua com sua política anterior de reinicializar a posição ao reconstruir a tela.

## Validação
`tests/test_emerald_forest_scroll.gd` verifica importação, cobertura, alinhamento, velocidades, pausa, combate, repetição e restauração. Executar depois de instalar os assets. Validar também visualmente a transição entre as duas camadas, o contato dos pés com o caminho e o desempenho no Android. Não executado nesta sessão.

## Experimento de camadas independentes

A nova versão usa os arquivos aprovados `scenario/emerald_forest/forest_parallax.webp` (2172 × 724, opaco) e `scenario/emerald_forest/ground_parallax.webp` (1912 × 500, alpha). O terreno foi recortado nas extremidades arredondadas e na parte inferior opaca para permitir repetição espelhada sem lacunas. Ambos devem estar instalados e importados; se faltar um, a dupla anterior permanece ativa. O pacote `Beastbound_Parallax_Floresta.zip` contém apenas esses dois recursos nos caminhos corretos; extrair na raiz do projeto, mantendo a arte anterior. A versão experimental reaproveita o cenário florestal atual, inclusive onde ele já era usado fora do primeiro capítulo.

Cada camada preserva sua própria proporção e largura. A floresta cobre a altura da área de combate mais a região superior; o chão usa a linha de contato medida em 48% da sua altura, alinhada aos pés lógicos do inimigo e ao deslocamento de apresentação existente. As duas camadas avançam nas velocidades atuais (36 e 64), repetem com espelhamento, param e retomam pelo fluxo existente. Sem alteração de posições lógicas, alcance, movimento do combate ou balanceamento. Testes de geometria e seleção da dupla atualizados; execução Godot e validação visual pendentes. Os WebP são entregues em pacote local, não incluídos neste commit.
