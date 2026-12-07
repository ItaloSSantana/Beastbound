# Reformulação visual de inventário e equipamentos

## Ponto de continuidade

Etapas A1 e A2 concluídas; o usuário aprovou manualmente o layout, as correções visuais, as interações e as microanimações da A2. Próxima etapa: A3 — reformulação da tela de Heróis, somente mediante nova instrução. O ajuste anterior dos oito slots de herói permanece como alteração local separada e não integra esta etapa.

Referência somente para consulta: `Beastbound_UI_Export-NAO-E-PROJETO/Inventario e equip/` no diretório do projeto. É uma exportação Figma Make/React, não uma cena Godot nem parte do jogo. Não editar, mover ou importar seu menu demonstrativo.

## Índice das referências

O índice `src/itemFrames.json` contém **80 entradas** na versão inspecionada, em vez das 79 informadas anteriormente. Use os campos `id`, `category`, `props.screen` e `props.state` para localizar cada exemplo, sem reproduzir seus dados mockados:

| Grupo | Entradas | Referências principais |
| --- | ---: | --- |
| Inventário | 12 | `itens-inventario`, `itens-materiais`, `itens-equipamentos`, `itens-selecao-multipla`, filtros e ordenação |
| Heróis e equipamentos | 18 | `itens-slots-*`, `itens-escolher-*`, `itens-comparacao*` |
| Detalhes | 11 | `itens-gelatina`, `itens-esporo`, `itens-detalhe-*` |
| Forja | 22 | `itens-forja`, `itens-fabricacao*`, `itens-aprimorar*`, `itens-reforja*`, `itens-desmontar*`, `itens-transferir*` |
| Gerenciamento | 17 | `itens-loot`, `itens-reserva*`, `itens-expandir*`, `itens-confirmar-*` |

`src/ItemEquipment.tsx`, `ItemEquipmentUI.tsx`, `ItemForge.tsx` e `itemEquipmentData.ts` descrevem composição e estados; `item-equipment.css`, `revision.css` e `management.css` definem estilos e posicionamentos. A tela usa proporção retrato 1080×1920; `item-equipment.css` usa unidades `cqw` (altura 177,777778cqw), portanto consultar os valores originais em cada implementação. `src/App.tsx`, `StaticGallery.tsx` e `staticFrames.json` pertencem à galeria demonstrativa; não integrá-la ao jogo. `public/frames/beastbound` contém capturas de referência; `public/beastbound-ui/Layout`, `Screens`, `View` e `References` incluem exportações e referências anteriores. `public/exports` contém arquivos compactados e capturas, também apenas para consulta.

## Recursos oficiais e reutilização

Foram copiados, sem conversão, para `res://inventory_ui/Components/beastbound/item_system/`: seis molduras de raridade em `frames/` e os ícones `sword`, `axe`, `shield`, `filter`, `sort`, `loot` e `reserve` em `icons/`. São recursos isolados para a etapa inicial; não há cenas dependendo deles ainda. Os SVGs escolhidos foram comparados por hash com os diretórios existentes de inventário, UI, ícones e árvore de habilidades, sem coincidência exata.

Reutilizar quando compatíveis `res://inventory_ui/Components/beastbound/inventory/`, `inventory_slots/`, `inventory_actions/`, `equipment/icons/` e `icons/`; cabeçalho e navegação globais existentes; fontes Nunito em `res://fonts/typography_test/` e Exo 2 em `res://skill_tree_ui/figma/Exo2.ttf`. Comparar variantes e licenças antes de adicionar fontes ou elementos. Imagens e sprites específicos de outras telas só devem ser copiados quando necessários. Não copiar o aplicativo React, `node_modules`, capturas, arquivos temporários ou telas achatadas.

## Independência e exportação

Os novos recursos estão sob `inventory_ui/`, sem caminhos absolutos ou referência ao diretório `Beastbound_UI_Export-NAO-E-PROJETO`. Busca nos scripts, cenas, recursos e `project.godot` externos às exportações não encontrou referências diretas a esse diretório. Isto não comprova independência completa de outras pastas de referência antigas nem substitui um teste de exportação Android.

A referência continua fisicamente dentro da raiz do projeto e não possui `.gdignore` na raiz: **não está garantidamente isolada da importação/exportação**. Não há `export_presets.cfg` no projeto. Antes de exportar para Android, configurar um preset que exclua `Beastbound_UI_Export-NAO-E-PROJETO/**` e verificar o pacote; para impedir também a varredura do editor, a solução segura é manter a referência fora da raiz ou inserir `.gdignore` apenas com autorização, pois ambas alteram a organização da referência. Não alterar o conteúdo da exportação nesta etapa.

Atualização A2: foi criado `.gdignore` na raiz da referência, com autorização, para impedir sua varredura pelo editor. O arquivo está dentro da pasta local de referência e precisa ser mantido em cada ambiente. Ainda não existe preset Android e a exclusão do pacote não foi comprovada; configurá-la e validá-la antes da publicação. A busca em recursos oficiais não encontrou referências diretas à pasta de referência.

## A2 — implementação visual, aprovação pendente

`scripts/ui/inventory_visual_feedback.gd` adapta a tela existente: apresenta capacidade real e barra de ocupação, controles visuais para expansão, reserva, loot, filtros e ordenação, grade de quatro colunas, painel inferior separado e Forja. As ações novas são apenas visuais; o catálogo, as recompensas, filtros existentes, seleção e descarte continuam ligados ao sistema atual. Foi copiado `item_system/icons/anvil.svg`; os ícones e as seis molduras preparados na A1 foram reutilizados. No Inspector do nó `VisualFeedback` de `Equipment.tscn`, `preview_mode` oferece dados reais (padrão), raridades, vazio e cheio; os exemplos não alteram o `RewardManager`. Teste `test_inventory_integration.gd`: 48 verificações passaram; teste isolado dos quatro modos confirmou que a prévia não altera os dados reais.

Os quadros HTML e os JSONs de layout da exportação foram renderizados e comparados com capturas Godot em 1080×1920. Permanecem diferenças: controles e cores de algumas bordas, texto de capacidade compatível com a regra real de 40 pilhas, barra de ocupação simplificada, e rodapé múltiplo com os comandos existentes de descarte em vez das ações de venda e desmontagem ainda inexistentes. A aparência das prévias usa exemplos visuais isolados. Aprovação visual manual e validação Android permanecem pendentes; não há funcionalidades novas de equipamentos ou persistência.

## A2.1 — refinamento visual, aprovação pendente

A partir dos retângulos e estilos do quadro `itens-inventario.json`, foram ajustados a hierarquia da capacidade, a barra usando os SVGs oficiais de trilho e preenchimento, tamanhos e alinhamento de ícones e textos dos botões, categorias, rótulo `Material · ×quantidade`, e ações inferiores horizontais com estado visual desativado. `inventory_ui/Components/beastbound/item_system/icons/expand.svg` foi copiado para o botão de expansão; a Forja utiliza a bigorna oficial. A comparação gráfica utilizou duas capturas em 1080×1920 com a prévia de raridades. A seleção múltipla mantém a composição e a operação de descarte previamente existentes; ela difere da referência que apresenta venda e desmontagem, funcionalidades adiadas. Os cartões de prévia são exemplos, e o contador real permanece limitado a 40 espaços. Teste de integração: 48 verificações; teste das prévias: aprovado. Aprovação visual manual e Android permanecem pendentes.

## Roadmap visual

### A3 — Heróis, aguardando aprovação

A tela existente usa oito espaços nas posições derivadas de `Layout/ItemEquipment/itens-slots-vazios.json`: capacete, armadura, calça e bota à esquerda; arma principal, mão secundária, anel e amuleto à direita. O trabalho anterior de oito espaços foi reaproveitado e reorganizado; sprite, pedestal, identidade, atributos, equipe e navegação foram preservados. `HeroSelectionController` oferece no Inspector `equipment_preview`: dados reais (padrão), vazios, raridades, aprimorados/bloqueados e arma de duas mãos. `equipment_preview_enhancement` permite visualizar +1 a +15. As prévias são apenas visuais e não alteram equipe, atributos, inventário, combate nem recompensas.

Foram copiados somente `equipment_ui_assets/equipment/slot_equipped.svg` e `slot_selected.svg`; os espaços vazios, ícones de equipamento, cadeado, armas e seis molduras reutilizam assets oficiais existentes. A prévia de proteção usa um ícone de cadeado sobre o equipamento; a mão secundária indisponível apresenta um cadeado central e a mensagem de arma de duas mãos. A posição e o tamanho dos slots seguem o JSON; o sprite e a ficha atuais foram preservados, de modo que a composição geral não é uma reprodução integral da nova tela Figma. Comparação realizada com coordenadas e estilos da exportação; três capturas Godot geradas. Testes focados de cinco modos, seleção e equipe passaram, assim como testes de detalhes e da árvore de habilidades. Aprovação visual, validação física Android e confirmação de exclusão da referência do pacote continuam pendentes.

### A3.1 — composição de Heróis, aguardando aprovação

O seletor foi compactado; o painel de personagem reúne cenário, oito slots, ficha, botões, três cartões de atributos e experiência. A área de equipe permanece visível em 1080×1920; o botão de gerenciamento abre a ação existente de adicionar/remover para o herói selecionado. O subtítulo acompanha o herói e a barra utiliza XP real. `scripts/ui/heroes_controller.gd` reorganiza os nós existentes; `scripts/ui/hero_progress_view.gd` apresenta a experiência real. Painéis, ícones e barras reutilizam assets oficiais, sem copiar novos arquivos nesta etapa. As prévias da A3 permanecem isoladas.

Foram renderizados os quadros HTML originais e comparados com duas capturas Godot na resolução de referência. Permanecem diferenças de acabamento, fonte e elementos demonstrativos, além da diferença proposital dos valores reais. Testes focados de seleção, abertura e ação da equipe, visibilidade do painel, cinco prévias, detalhes e habilidades passaram; o teste de habilidades confirmou a continuidade do combate. Aprovação visual, teste Android físico e exclusão da referência do pacote permanecem pendentes. Não há sistema funcional de equipamentos ou persistência.

Um teste adicional em sessão isolada confirmou que o ganho real de XP atualiza o texto e o preenchimento da barra.

### A3.2 — refinamento, aguardando aprovação

Painéis ornamentais reutilizam o SVG oficial com nove regiões; cartões de atributos seguem cores, bordas e raios do CSS exportado. Subtítulo, botões e gerenciamento de equipe receberam ajustes tipográficos; a barra usa os mesmos SVGs oficiais já existentes. Uma sessão gráfica isolada confirmou a barra vazia e com 100/300 XP; a captura final mostra o estado parcialmente preenchido. Verificação focada de painéis, cartões e atualização de XP passou. Nenhuma regra ou dado persistente foi alterado. Aprovação visual e Android físico permanecem pendentes.

Revisão adicional A3.2: ícones dos slots, retratos e botões foram centralizados usando os limites não transparentes dos SVGs e as áreas medidas na exportação. O filtro nearest preserva a nitidez; proporções originais e dimensões dos painéis foram mantidas. Captura gráfica localizada realizada; aprovação visual pendente.

Complemento A3.2: seletor superior ampliado em 10%, sem deslocar o painel principal. O integrante selecionado na equipe recebe moldura e losango dos assets oficiais e nome dourado; nenhum é destacado quando o herói selecionado não pertence à equipe. Teste isolado verificou Tigran, Fyra, herói fora da equipe, visibilidade dos painéis e barra de XP vazia/preenchida. Duas capturas 1080×1920 foram geradas; na captura com raridades, 100 XP são apenas de uma sessão isolada. Aprovação visual, Android físico e confirmação da exclusão da referência do pacote permanecem pendentes.

### A3.3 — aguardando aprovação manual

O controlador de Heróis reutiliza `press_feedback.gd` para retratos, slots e botões, cancela a pressão durante arrasto acumulado e bloqueia o slot secundário indisponível. Molduras do seletor e indicadores inferiores usam transições curtas; a cor dos nomes acompanha a seleção, e a moldura e o losango inferiores desaparecem suavemente. Tweens anteriores são cancelados por alvo. Testes focados passaram para pressão/liberação, trocas rápidas dos cinco heróis, término dos Tweens, seleção dentro e fora da equipe, arrasto, navegação, modal de detalhes, árvore de habilidades e cinco prévias. A validação manual das animações e em Android físico permanece pendente.

### A2.2 — refinamento aguardando aprovação

Os traços nos cartões vinham do SVG `slot_occupied`: o fundo utiliza agora outro asset oficial, sem os traços, preservando as molduras de raridade. A categoria foi afastada da borda, o trilho de rolagem recebeu recuo, o painel inferior usa nove regiões do mesmo SVG ornamental e o botão Equipar desabilitado usa o mesmo fundo discreto das demais ações. A altura das quatro ações foi ajustada aos 99,4 px do JSON exportado. Uma captura gráfica e uma verificação localizada de dimensões, barra e estado do botão foram realizadas; aprovação visual pendente.

### A2.3 — interações, aprovação pendente

O inventário reutiliza `scripts/ui/press_feedback.gd` para pressionar e liberar os controles, inclusive os acessos futuros sem ação funcional. Alvos desabilitados não recebem feedback. A seleção de cartões e os indicadores usam transições curtas de opacidade; o seletor de categoria interpola posição e largura, e a entrada dos painéis utiliza opacidade sem deslocar a grade. Tweens anteriores são cancelados por alvo e encerrados ao remover os nós. Arrastar cancela imediatamente o feedback de pressão; a rolagem continua nativa. Enquanto a confirmação está aberta, os alvos fora do modal ficam bloqueados. A seleção das prévias agora mantém o item selecionado sem modificar o inventário real.

Validação no Godot 4.7.2: integração do inventário com 48 verificações passou; teste focado de pressão/liberação, controle desabilitado, trocas rápidas de categorias, seleção individual e múltipla, arrasto, isolamento da prévia e navegação passou. A interação física por toque em Android e a aprovação manual das animações permanecem pendentes. Não foram adicionadas mecânicas de equipamentos, Forja ou persistência.

### A2.4 — aprovação e consolidação

O usuário aprovou manualmente o layout, as correções de fidelidade, as interações e as microanimações. O modo padrão usa dados reais; as prévias isoladas permanecem no Inspector, sem acesso pelo jogador. Os testes anteriores de integração (48 verificações) e os testes focados passaram. O feedback reutiliza `press_feedback.gd`; recompensas, filtros existentes, bloqueio e descarte permanecem integrados. Os recursos adicionados são locais ao projeto, sem dependência da pasta Figma. Expansão funcional, equipamentos, venda, desmontagem, Forja, loot automático, persistência e demais mecânicas continuam para etapas futuras. A validação física no Android e a comprovação de exclusão da pasta de referência do pacote Android seguem pendentes.

Por autorização do usuário, a consolidação incorpora as alterações anteriores do controlador de Inventário, do modal de descarte, da seleção múltipla e da cena `Equipment.tscn`, pois compõem a estrutura utilizada e validada na versão aprovada da A2. Os testes de integração e os caminhos de ícones do catálogo correspondentes à versão validada também acompanham a consolidação.

- A1 — Preparação e organização: concluída nesta branch.
- A2 — Inventário: aprovado manualmente.
- A3 — Heróis.
- A4 — Detalhes de equipamentos e materiais.
- A5 — Comparação e seleção de equipamentos.
- A6 — Tela principal da Forja.
- A7 — Fabricação e aprimoramento.
- A8 — Reforja e transferência.
- A9 — Desmontagem e confirmações.
- A10 — Loot automático, reserva e expansão.
- A11 — Integração visual e navegação.

As funcionalidades reais, persistência e integração com sistemas de jogo pertencem a etapas futuras.

A4 aprovada manualmente: 13 prévias de detalhes, dimensões padronizadas e rolagem nativa. A prévia do inventário permanece ativada temporariamente. Pendentes Android físico, exclusão da referência do pacote e funcionalidades reais de equipamentos e persistência.
