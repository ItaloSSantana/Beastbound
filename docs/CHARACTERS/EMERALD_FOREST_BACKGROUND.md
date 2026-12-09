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
