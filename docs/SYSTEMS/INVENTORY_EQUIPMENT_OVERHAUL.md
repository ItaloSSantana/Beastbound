# Reformulação visual de inventário e equipamentos

## Ponto de continuidade

Etapa A1: preparação de recursos; nenhuma tela ou regra nova implementada. Próxima etapa: A2, reformulação visual do inventário, mediante nova instrução. O ajuste anterior dos oito slots de herói permanece como alteração local separada e não integra esta etapa.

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

## Roadmap visual

- A1 — Preparação e organização: concluída nesta branch.
- A2 — Inventário.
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
