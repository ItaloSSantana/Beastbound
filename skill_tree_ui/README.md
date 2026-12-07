# Árvore de habilidades — prévia visual

A referência oficial é `Beastbound_UI_Export-NAO-E-PROJETO/HabilidadesTela/public/beastbound-ui`. Os 12 layouts, a topologia e os recursos necessários foram copiados para `skill_tree_ui/figma`; a pasta de referência permanece sem alterações. A antiga prévia de 45 nós foi substituída.

A topologia exportada contém 28 nós principais, uma origem e oito modificadores terminais. São quatro habilidades ativas, cada uma com dois modificadores ligados lateralmente; modificadores não aparecem nas conexões principais. Os dados, posições, estados e textos vêm dos JSONs do Figma. As conexões, molduras, ícones, fontes e painéis usam os assets originais. A grade usa uma cópia PNG transparente derivada do SVG original porque o renderizador SVG do Godot não reproduziu o padrão `<pattern>`; o SVG original também foi preservado.

`skill_tree_preview.tscn` monta Controls e TextureRects a partir dos layouts exportados. A navegação permanece integrada ao botão HABILIDADES, com retorno à mesma instância de Heróis e bloqueio da navegação subjacente. Os estados permanecem disponíveis pela propriedade `estado` no Inspector e por testes automatizados; não há seletor nem atalhos acessíveis ao jogador. A camada de prévia não pausa o combate nem modifica dados do personagem.

A comparação visual foi realizada nas capturas `skill-atlas-godot-0.png` e `skill-atlas-godot-8.png` em `Documents/Codex/2026-11-29`, com as referências `arvore-tigran.png` e `arvore-substituicao.png`, respectivamente, ambas em 1080 × 1920. Há pequenas diferenças de espaçamento de texto e gradientes, pois o Godot não reproduz todos os estilos CSS. As demais composições carregaram no teste focado, mas não foram todas comparadas visualmente.

`tests/test_skill_tree_preview.gd` valida abertura, retorno, seleção, disponibilidade dos 12 estados, topologia e manutenção da referência ao combate global. O fluxo de navegação pelo botão HABILIDADES foi verificado graficamente; a interface e suas interações foram aprovadas pelo usuário. A validação em dispositivo Android físico permanece pendente. A interface não implementa pontos, regras de combate, redefinição real ou persistência.

Após integração à main, a inicialização headless e os testes `test_skill_tree_preview`, `test_skill_tree_bounds`, `test_skill_detail_scroll`, `test_skill_tree_initial_panel`, `test_skill_tree_loadout` e `test_hero_details_modal` passaram no Godot 4.7.2. O teste de prévia foi atualizado para os limites de centralização e o estado inicial do painel aprovados.

## Interações de exploração visual

`skill_tree_interactions.gd` adiciona arraste com mouse/toque, pinça, roda do mouse, controles de zoom (1,0× a 2,2×) e centralização. A transformação é aplicada apenas ao mapa recortado, mantendo cabeçalho e controles fixos. Toque curto seleciona um nó; arrastes e pinças não selecionam. A seleção atualiza o painel demonstrativo e preserva o enquadramento. O painel pode ser expandido ou recolhido; os popups de substituição, redefinição, informação e legenda bloqueiam o mapa. Botões e transições usam Tweens curtos, sem alterar os dados de jogo.

Os sete exemplos detalhados usam os dados da exportação. Para outros nós, a prévia apresenta o nome, o tipo e o nível quando disponível, e informa quando a referência não fornece detalhes. A área entre o cabeçalho e os botões de ação rola verticalmente por roda do mouse ou gesto de toque quando o conteúdo ultrapassa o espaço. A barra aparece somente quando necessária; os gestos do painel não movimentam a árvore. A confirmação de redefinição permanece demonstrativa e não altera pontos ou moedas.

Validação focada: limites de zoom, arraste, pinça simulada, centralização, seleção de modificadores, expansão, popup de redefinição, legenda, preservação da pausa/repetição e avanço do combate. Na execução gráfica foram verificados zoom, arraste, centralização, seleção, expansão e abertura/fechamento da redefinição. Não houve teste em dispositivo Android real; o gesto de pinça foi simulado. O usuário aprovou manualmente a interface e as interações.

O teste `tests/test_skill_detail_scroll.gd` usa uma descrição extensa temporária, sem modificar os dados de demonstração, para conferir a barra automática, entrada de roda e toque simulados, isolamento do mapa e posição fixa do cabeçalho e dos botões. A roda também foi testada em uma janela gráfica separada. Toque físico em Android ainda não foi validado.

Ao abrir a árvore na prévia padrão, o painel começa expandido com a primeira habilidade ativa demonstrativa disponível. Sem uma ativa disponível, o painel permanece recolhido. A seleção manual e o recolhimento continuam disponíveis; `tests/test_skill_tree_initial_panel.gd` verifica esses casos.

## Habilidades equipadas temporariamente

Os dois espaços começam vazios ao iniciar o jogo. Habilidades ativas demonstrativas disponíveis podem ser equipadas ou removidas; quando os dois espaços estão ocupados, uma terceira abre a escolha de substituição. Habilidades marcadas como bloqueadas na prévia não podem ser equipadas. As escolhas são mantidas em memória por herói enquanto o shell existir, inclusive ao voltar à tela, e são perdidas ao fechar o jogo. Elas não são gravadas e não alteram o combate ou a progressão. `tests/test_skill_tree_loadout.gd` cobre os espaços vazios, equipar, remover, substituir, bloqueio e reabertura durante a sessão; o botão de equipar e remover também foi verificado por clique no Godot.

Os limites de arraste usam a área dos nós, modificadores, textos e pontos das conexões, com margem de 4% do mapa. Os eixos em que a árvore cabe ficam centralizados; os limites são recalculados a cada alteração de zoom e ao trocar o estado do painel. `tests/test_skill_tree_bounds.gd` verifica os extremos, a acessibilidade dos nós, a redução de zoom e a centralização com o painel aberto, fechado e na prévia aproximada.
