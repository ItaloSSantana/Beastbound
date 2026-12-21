# Beastbound — Design System moderno

Status: identidade Esmeralda consolidada na main/dev; refinamento em feature/ui-ux-refinement.
Referência: 1080 × 1920, orientação vertical, respeitando Safe Area.
As mudanças desta branch exigem validação antes de integrar à dev.

## Direção vigente — Emerald Royal (15/12/2026)

Adotar fundos esmeralda escuro, acabamento dourado ornamental, molduras com profundidade e legibilidade mobile; usar os helpers compartilhados de `emerald_royal_secondary.gd` e `emerald_typography.gd`. Preservar retratos oficiais e proporções do projeto. Referência aprovada é direção artística, não comprovação de equivalência visual no jogo.

Tela de habilidades: `skill_tree_ui/skill_progression.gd`, progressão vertical em três colunas e marcadores conectados; dois slots no cabeçalho, painel contextual inferior. Assets específicos em `ui/emerald/premium/talent_royal_*.svg`; PNGs opcionais em `ui/emerald/talent_reference/` distribuídos separadamente. Fallback SVG quando ausentes. Não usar captura inteira como interface estática. Textos e estados permanecem dinâmicos. A última captura mostra resíduos de recorte nos painéis/marcadores, tipografia e dimensões ainda divergentes; acabamento pendente.

Sprites de heróis e inimigos: sem partículas, rastros, flashes ou impactos incorporados em novos atlas; VFX separados para sincronização posterior. Não confundir essa diretriz com migração já concluída de todos os assets legados.

## Arquitetura

- scripts/ui/modern_design.gd: tokens, superfícies, fontes, alinhamento óptico, cache de raridade, criação de labels e Tweens.
- ui/components/modern/ModernTheme.tres: tema base, ainda parcialmente adotado.
- ModernButton.tscn / modern_button.gd: variantes Primary, Secondary, Tertiary, Destructive; conteúdo centralizado.
- ActionSurface.tscn, StatSurface.tscn, ItemSurface.tscn: superfícies reutilizáveis.
- StatCard.tscn / stat_card.gd: título, ícone e valor; configure e set_value.
- EquipmentSlot.tscn / equipment_slot.gd: apresentação de estados, raridade e bloqueio; sem regras de equipamento.
- ExperienceBar.tscn: apresentação da experiência; atualização ainda coordenada pela tela.
- ModalOverlay.tscn / modal_overlay.gd: scrim, posicionamento central ou inferior, entrada de sheet, montagem de scroll e descarte da camada.
- scripts/ui/press_feedback.gd: feedback de pressão, cancelamento e restauração.

Controladores fornecem dados e coordenam interações. Componentes não devem alterar inventário, economia, combate ou progressão.

## Tokens

| Token | Valor |
|---|---|
| Background | #102629 |
| Surface | #193638 |
| Elevated | #28473D |
| Border | #51675B |
| Gold | #C5A366 |
| Text | #F3EAD7 |
| Muted | #A9BEB3 |
| Primary button | #B18A55 |
| Destructive text | #D98888 |
| Radius | 18 |
| Border width | 2 |
| Content inset | 18 |
| Control gap | 16 |

Usar os papéis de fonte de emerald_typography.gd nas telas Esmeralda (Lora nos títulos, Roboto nas informações). Exo 2/Nunito permanecem em componentes legados até migração. Títulos de atributos 34, valores 50, nomes de slots 27 ou 23 quando longos, status 25 ou 22 quando indisponível. Valores são unidades da resolução de referência, não dp Android.

## Padrão Esmeralda atual

- Superfícies leves: `Emerald.glass_style()` reutiliza os SVGs light_glass; sem blur de tela em tempo real.
- `Emerald.glass_button()` padroniza os estados de botão; dourado reservado para seleção e ações prioritárias.
- Shell compacto de 170 unidades, TabBar a partir de 1765, ambos com safe area. Aventura, Heróis, Inventário, Missões e Mapa usam o mesmo cabeçalho compacto.
- Missões: cards com progresso esmeralda, prontas para resgate primeiro, concluídas/resgatadas por último, sem alterar catálogo ou recompensas.
- Inventário: detalhes reais acessíveis pelo painel inline. Não alterar dados ou regras de equipamento nesta etapa.

## Movimento

Pressão: escala 0,96, 70 ms; retorno 130 ms. Seleção 150 ms, transição rápida 180 ms, padrão 220 ms. Tween quadrático Ease Out. Reutilizar press_feedback e ModernDesign.motion. Cancelar animações concorrentes e preservar comportamento de drag, foco e navegação. Não reconstruir a tela inteira para uma seleção.

## Regras de integração

1. Consultar os componentes existentes antes de criar novos.
2. Preservar aparência aprovada, assets originais, cabeçalho e TabBar persistentes.
3. Usar tokens e helpers compartilhados; evitar estilos locais duplicados. Superfícies em cenas ainda precisam de sincronização com tokens.
4. Manter dados reais separados de previews. Não implementar regras futuras de equipamento ou forja em refatorações visuais.
5. Não remover nós legados sem revisar caminhos, sinais, testes e consumidores.
6. Não depender de exports Figma em runtime nem copiar projetos React para o jogo.
7. Manter modais com bloqueio de navegação, confirmação explícita de ações destrutivas e scroll apenas no conteúdo quando necessário.
8. Preservar o painel contextual inline do Inventário; não convertê-lo em modal.
9. Validar proporcionalmente ao risco. Alterações em componentes compartilhados exigem regressão das telas consumidoras. Validar Android antes da aprovação final.

## Estado e pendências

Heróis e Inventário adotam parte dos componentes. A validação manual anterior à migração dos modais foi relatada como OK pelo usuário. Alterações posteriores de modais, botões, tipografia e labels ainda exigem execução no Godot.

Pendências: migração dos botões e modais restantes, adoção global do tema, eliminação segura de nós legados, sincronização de estilos duplicados entre cenas e tokens, validação integrada e Android. Aventura modernizada visualmente; integração técnica e regressão ainda pendentes. Animação de saída dos modais não padronizada. Não declarar a migração completa antes dessas verificações.

## Checklist de regressão

- Inicialização sem erros de parser ou recursos.
- Heróis: seleção, atributos reais, XP, oito slots, detalhes, habilidades, equipe.
- Inventário: categorias, seleção, rolagem, painel inline, descarte individual e múltiplo.
- Modais: abrir, cancelar, confirmar quando aplicável, scroll, bloqueio da TabBar, retorno.
- Navegação: alternância entre telas, combate e recompensas preservados.
- Verificar ausência de botões presos, sobreposição e alterações visuais inesperadas.
- Android: toque, safe area, resolução e desempenho.

## Checkpoint de aprovação manual

Usuário relatou que as alterações acumuladas estão OK após o checkpoint a025b7d. Aprovação manual geral, sem relatório individual de testes. Android permanece pendente. Próxima etapa: modernização visual da Aventura, preservando combate, controles, navegação e recompensas.

## Aventura — checkpoint visual experimental

A apresentação reutiliza ModernDesign para superfícies, gradientes de habilidades, tipografia e feedback de pressão. Os painéis de vida compartilham um helper de apresentação, preservando os nós e referências existentes. O indicador circular acompanha os estados de combate e pausa; controles mantêm os sinais originais. A fase ativa permanece derivada do GameManager. Não houve alteração intencional de regras de combate, economia ou progressão.

Validação manual pendente: inicialização, proporções em 1080 × 1920, pausa/retomada, repetição, troca de equipe, HP com quatro dígitos, ondas, mapa, habilidades e navegação. Cooldowns preservam a apresentação existente; este checkpoint não implementa lógica nova de habilidades. Android pendente.

Acabamento posterior: badge da fase, contornos cromáticos de habilidades, contraste de HP, indicador circular sem textura legada e largura reduzida do resumo de recompensas. Controles ativos recebem superfície mais clara. Validação visual e execução no Godot continuam pendentes.

Refinamento de superfícies da Aventura: tinturas com o gradiente compartilhado, moldura do título de habilidades, ícones de controles dourados e indicador com StyleBoxFlat circular de detalhe 12. Mantidos os limites dos painéis e os sinais de combate. Validação em execução pendente.

### Ilustração regional

`ui/region_forest_backdrop.svg` é uma camada decorativa independente da superfície ModernDesign: silhuetas de árvores em planos roxos, iluminação magenta e máscara escura à esquerda para legibilidade. A textura fica atrás dos controles, ignora eventos de mouse e mantém o contorno do painel. Futuras regiões podem substituir a textura; seleção dinâmica por capítulo ainda não implementada. Validação visual no Godot pendente.

### Acabamento dos controles de Aventura

`fantasy_action_surface(active)` é uma variante opt-in compartilhada, com base roxa escura, contorno bronze/dourado e sombra discreta. Mapa usa ícone SVG independente e legenda centralizada; pausa e repetição usam a variante conforme estado real. Habilidades mantêm a superfície roxa padrão com gradientes cromáticos atenuados. Nenhuma alteração de sinais ou mecânicas. Validação no Godot pendente.

Acabamento fino: gradientes de habilidades com modulação 0.85, base roxa levemente tonalizada, moldura do título e painéis de HP com contornos derivados dos tokens compartilhados. Sem alteração de layout de combate ou regras. Validação manual via F5 pendente.

## Consolidação técnica — primeira rodada

Referência visual da Aventura aceita pelo usuário após 387fbf8. Isso não equivale a aprovação funcional ou Android. Controles de combate agora evitam reconstruir estilos quando o estado não muda e restauram a escala ao perder foco ou visibilidade. A aparência e os sinais existentes são preservados. Validar pausa, repetição, alternância de abas e perda de foco durante pressão. Auditoria das demais telas e adoção global do tema ainda pendentes. Usar F5 no projeto experimental para validação.

### Ciclo de vida das interações compartilhadas

PressFeedback cancela tweens e restaura transformações na saída do controle da árvore, removendo referências e conexões temporárias. ModalOverlay cancela entradas concorrentes e interrompe o tween ao dispensar o modal. Preservados tempos, estilos, posicionamento final e descarte imediato. Revisão estática dos scripts realizada; testes de execução pendentes, incluindo troca de abas durante pressão, abertura/fechamento rápido de modais e reentrada de controles. Tema global e Safe Area ainda não auditados nesta rodada.

## Checkpoint de integração técnica

Shell persistente usa os tokens compartilhados de superfície, borda, ouro e movimento sem mudar valores visuais. Navegação ignora abas invisíveis e cancela toque interrompido. Configuração revisada: Main.tscn, viewport 1080 × 1920, canvas_items, keep, orientação vertical. Insets do shell continuam com comportamento existente; não foi validado em dispositivo. Tema global permanece opt-in para evitar alterações visuais não aprovadas. Não houve migração integral dos nós legados. Testar F5, alternância repetida das três abas, mapa e retorno, modais, pressão interrompida, recompensas e troca de equipe. Android e execução automatizada pendentes. Não realizar merge antes da validação.

## Correção de regressão e baseline vigente

O checkpoint 3095c3e restaurou persistent_shell.gd, press_feedback.gd, scene_navigation.gd e modal_overlay.gd ao baseline visual 387fbf8. As descrições de mudanças nesses quatro arquivos nas seções anteriores são históricas, não representam o código vigente. A causa do travamento de Heróis era a inicialização tardia de HeroRoster, corrigida em a154d67 e confirmada manualmente pelo usuário. As mudanças de combat_control_bar.gd permanecem. Não reaplicar as alterações revertidas em bloco sem testes de execução. Tema global opt-in e Safe Area Android continuam pendentes. A regressão de navegação deve ser testada pelo shell Main, não apenas por cenas isoladas.

### Checkpoint de validação pós-correção

Shell reutiliza BACKGROUND, SURFACE, BORDER, GOLD e STANDARD_TRANSITION com valores idênticos aos anteriores; nenhuma alteração no ciclo de navegação ou easing. O teste tests/test_modern_navigation_regression.gd cobre três ciclos de Heróis, Inventário, Aventura, Mapa e retorno, dependências dos controladores e aplicação repetida/restauração dos insets globais. Executar com Godot --headless --path . --script res://tests/test_modern_navigation_regression.gd. Teste ainda não executado. Insets simulados não substituem validação Android. Tema global continua opt-in; migração integral de componentes legados não concluída.

### Encerramento do pacote de consolidação conservadora

Heróis usa ACTION_OUTLINE no gerenciamento de equipe; Inventário usa PRIMARY_BUTTON no crafting e DESTRUCTIVE_TEXT no descarte. Os valores são idênticos aos literais substituídos. Revisão estática focada dos consumidores de ModernDesign, dependências de inicialização e shell realizada. Não houve migração integral de componentes legados nem reintrodução das mudanças de ciclo de vida revertidas. Próximo gate: executar regressão headless e validar manualmente navegação, combate, modais e inventário pelo F5; Android separado. Não declarar aprovação funcional ou realizar merge antes desses resultados.

### Correções da validação manual do inventário

Equipment.tscn volta ao preview_mode = 0 (dados reais). A prévia de raridades permanece disponível para testes visuais, mas não permite mutações de inventário. Em seleção múltipla, PageTitle substitui o título Inventário e o subtítulo fica vazio, evitando sobreposição com capacidade. Validar descarte individual e em lote com drops reais, incluindo cancelamento e proteção de itens bloqueados. Execução Godot pendente.

### Descarte individual e saída da seleção múltipla

Confirmação individual permite aumento de quantidade durante o modal, descartando somente a quantidade exibida na confirmação. Quantidade insuficiente e bloqueio continuam impedindo a operação; lote mantém validação anterior. Toque em área vazia de Conteudo fora da barra de seleção e sem modal encerra seleção múltipla na soltura, respeitando o limiar de arraste e alvos registrados. Validar com combate ativo e rolagem. Hipótese de concorrência de drops ainda depende de confirmação em execução.

### Aceite manual e preparação de integração

Usuário confirmou descarte individual com combate ativo e pausado, descarte em lote, saída da seleção múltipla por área vazia e seleção/filtros. Rolagem em seleção múltipla não testada por quantidade insuficiente de itens reais. Testes headless e Android não executados. Comparação prévia com main: 156 commits à frente, nenhum atrás, 244 arquivos reportados; inclui remoção da pasta de referência Beastbound_UI_Export. Revisar essa remoção e executar testes antes de autorizar merge. Manter main intacta até aprovação explícita.

### Checkpoint visual — Mapa

Mapa usa superfícies, cores e tipografia compartilhadas para cabeçalho, capítulos, painel de fase, ação principal e seletor de dificuldade. Biomas e marcadores ilustrados preservados; confirmação de troca de batalha recebe tema local. Overlay de dificuldade pertence à cena Mapa, não ao shell persistente. Validação manual pendente: capítulos bloqueados, fases, chefes, dropdown, confirmação/cancelamento, retorno à Aventura e reabertura do Mapa. Sem execução Godot nesta sessão.

### Checkpoint — interfaces secundárias do inventário

Superfícies ornamentadas opt-in (`rpg_surface`, `rpg_frame`) compartilhadas com Mapa. Confirmação individual e múltipla, painel inline, gerenciamento, ações destrutivas, seleção e estado vazio receberam acabamento visual. Opções futuras permanecem indisponíveis. Validação manual pendente: abrir/fechar painéis, descarte individual e múltiplo, bloqueio, filtros vazios, rolagem e navegação. Godot e Android não executados nesta sessão; main preservada.

### Checkpoint — interfaces secundárias dos Heróis

Ficha de atributos e composição usam superfícies compartilhadas; previews de equipamento e habilidades adotam molduras em painéis retangulares amplos, preservando geometria e raridades. Slots preenchidos recebem moldura de raridade; vazios e indisponíveis usam superfícies neutras. Botão de gerenciamento da equipe recebe moldura compartilhada. Inventário secundário aceito pelo usuário; Mapa encerrado provisoriamente. Validar visualmente e testar abertura, fechamento, rolagem e navegação dos Heróis. Dados demonstrativos e mecânicas existentes preservados. Godot não executado nesta sessão.

## Feedback de combate contínuo

CombatUI usa um único aviso temporário para derrota, repetição, avanço e conclusão de capítulo. A superfície reutiliza rpg_surface e motion; tokens SUCCESS_SURFACE #293A30, SUCCESS_OUTLINE #64866B e SUCCESS_TEXT #A8D7A2. Avisos não bloqueiam controles e substituem o aviso anterior. A antiga camada modal de encerramento foi removida. Cabeçalho acompanha a fase e o capítulo ativos; ilustração regional ainda estática. Resumos de onda usam superfície e tipografia compartilhadas. Derrota aprovada manualmente antes da consolidação; demais mudanças e regressão pendentes de execução.


### Atlas de habilidades — checkpoint visual experimental

- Referência conceitual própria, sem retrato gigante; avatar compacto preservado.
- Fundo rúnico procedural, molduras por tipo de talento, ícones vetoriais próprios para parte do catálogo e superfícies compartilhadas.
- JSON exportado ainda fornece geometria e metadados para as interações existentes; não houve migração integral nem alteração de mecânicas.
- Validação pendente no Godot: abertura, seleção, zoom, arraste, centralização, ficha, equipar, melhorar, modais e retorno. Verificar contraste, alinhamento e ausência de erros de script.

## Baseline de 2026-12-08 — UI congelada
A Etapa 1 foi aprovada manualmente (8/8) pelo usuário. O commit 73f5d19 centralizou tokens e fontes sem redesenhar as telas. Por decisão do usuário, a adoção integral do tema, novas alterações de layout e a substituição de componentes ainda funcionais foram adiadas. A limpeza desta etapa não modifica a UI. Priorizar novas funcionalidades após regressão; corrigir inconsistências visuais conforme necessidade. Validação após a limpeza e Android pendentes.

## Identidade Esmeralda — padrão vigente na branch experiment/emerald-adventure-ui

Aprovada visualmente pelo usuário em 11/12/2026 após os checkpoints de Aventura e Heróis (efcd28d). As seções roxas anteriores são histórico e continuam úteis para manutenção dos consumidores legados. Não implicam aprovação funcional ou Android, nem autorização de merge na main.

- Fundo: verde-petróleo escuro (#0a2628 / #10282d); superfícies em esmeralda; textos marfim (#f3f0df); secundários #cbd7c9; ouro #c9a76c / #f2d492; preservar cores semânticas de raridade e ações destrutivas.
- `emerald_skin.gd`, `emerald_typography.gd`, `emerald_heroes_skin.gd`: reutilizar helpers e placas metálicas nine-slice já aprovadas. Lora 700 para display; Roboto Condensed 650/500/400 para títulos e controles; Roboto 400/500 para corpo e valores. Fontes empacotadas com OFL.
- Molduras ornamentais com relevo e reflexo dourado controlado; brilho de seleção e partículas decorativas apenas onde justificadas, sem pós-processamento global. `emerald_visual_fx.gd` é opt-in e redesenha efeitos visíveis a 24 Hz.
- Cabeçalho em L e Navbar são persistentes, não duplicar. A abertura do L recebe informação contextual real: capítulo na Aventura, equipe/vínculo em Heróis, capacidade em Inventário. Usar largura lógica 1080, conteúdo abaixo de 390 + safe top, terminar antes de 1765 - safe bottom. Preferir reflow e scroll à redução da tela inteira.
- Adotar gradualmente por tela, não recolorir ModernDesign em bloco. Reutilizar dados e assets reais, manter regras, sinais, ações e acessibilidade. O protótipo ilustrado é referência de linguagem, não textura de interface estática.
- Inventário: `emerald_inventory_skin.gd` reutiliza placas existentes; cards mostram nome, quantidade ou raridade/nível reais. Capacidade vai para o L, grade ocupa largura original, Forja e ações inline/bulk ajustam ao rodapé. Modais de inventário adotam parcialmente a nova apresentação, Forja e suas telas secundárias ainda não migradas. Os botões de filtro/ordenação originalmente visuais mantêm o comportamento anterior. Validação de execução pendente.

## Refinamento de Mapa e Aventura

Mapa: superfícies Esmeralda compartilhadas, tipografia, progresso verde, atalho Fase em combate, cabeçalho compacto e safe area. Mantidos os marcadores, dificuldades e confirmação de troca de batalha. Aventura: resumo de onda compacto no canto esquerdo; resumo detalhado preservado em ganho de nível e fim de fase. Sem mudança nas recompensas. Testes de shell ajustados; validação Godot/Android pendente.

## Heróis e Inventário — refinamento de interação

Slots vazios mais discretos; slots reais equipados abrem detalhes reais; slots vazios e ação Equipamentos levam ao Inventário. Itens equipados têm identificação própria, bloqueio manual permanece distinto, seleção múltipla mantém proteção. Ordenação alterna ordem padrão e raridade/nível. Comparação apresenta bônus atuais e novos em português, com percentuais e substituições de duas mãos; não representa simulação dos atributos finais de combate. Validação de Godot pendente.

## Interfaces secundárias — Esmeralda

Árvore: superfícies leves, tipografia, legenda de disponibilidade e rank aprendido; controles reais preservados. Ficha: categorias recolhidas por padrão, vínculos ao final, composição de dano físico preservada. Beastbond: linhas de equipe em dourado, parceiros recrutados em verde, bônus potencial separado do bônus em equipe. Ferreiro: placas compartilhadas e comparação de bônus de aprimoramento com diferença explícita; custos preservados e saldo disponível visível. Nenhuma regra de talentos, vínculo, atributos ou forja foi alterada. Validação em Godot pendente.

## Polimento e checkpoint

Controles de combate usam uma única placa de vidro compartilhada, repetição mostra Loop ativo; números de HP ajustam fonte e sinalizam vida crítica. A barra de ondas interrompe atualização decorativa quando invisível. Modais compartilhados usam scrim esmeralda, transição suave e margem inferior respeitando a safe area do shell. TabBar de Missões indica recompensas prontas, sem criar uma regra nova de resgate. Revisão estática concluída; importação, regressão e validação visual Godot/Android ainda pendentes. Não integrar na dev antes de aprovar o checkpoint.

## Segunda rodada visual — conceito aprovado

Mapa: atalho independente Voltar ao combate (sem reiniciar fase), foco na fase ativa preservado. Missões: banner ilustrado e progresso real de resgates, medalhões, recompensas agrupadas. Ferreiro: itens ilustrados, seleção lateral e destaque do equipamento, custos em placa própria, regras atuais de aprimoramento e reforja. Detalhes do item: arte ampliada, raridade, comparação em colunas e ações Equipar/Aprimorar conectadas aos sistemas existentes. Sem pontos diários, novos baús de missão, recompensas fictícias ou mudança de balanceamento. Arte existente reutilizada; validação Godot e visual pendente.

## Refinamento visual de segunda rodada

Adicionados SVGs vetoriais temáticos em `ui/emerald/premium`: forja, altar, moedas, energia e medalhões. Missões usam recompensas com ícones e quantidades reais; Mapa usa numeração dinâmica do capítulo e marcadores mais distintos. Ferreiro apresenta cenário e estados vazios ilustrados, preservando as regras. A ficha de equipamento compartilhada `item_detail_skin.gd` é reutilizada por Heróis e Inventário, com altura proporcional aos atributos e comparação real. Ações específicas de cada contexto permanecem separadas. Validar Godot e aparência antes de integrar.

## Missões — composição baseada no conceito aprovado

Cabeçalho e TabBar globais preservados. Título ilustrado, abas acima do painel de progresso, seleção dourada e indicador de resgates por categoria. Painel de progresso com um marco por missão real resgatada (sem criar baús, pontos ou bônus adicionais). Cards compactos com medalhão de objetivo, descrição, progresso, chips de recompensas e ação à direita. `Ir` leva à tela adequada (Aventura, Heróis ou Inventário), sem iniciar outras operações automaticamente. Assets de card e ação dourada em SVG de nove partes, reutilizados por toda a lista. Recompensas, metas, prazos e persistência permanecem no catálogo e RewardManager. Validação visual e testes Godot pendentes.

### Ajuste de fidelidade — Missões
Cards horizontais reduzidos para 200 unidades, medalhões circulares, sem divisor vertical ou rótulo repetido de recompensas. Arte de floresta contínua, título serifado, aba ativa bronze e ação dourada luminosa. Marcos ilustrados por baús exclusivamente como indicadores de resgates reais; não são baús adicionais nem pontos diários. A área livre mantém fundo ilustrado sem inventar conteúdo. Regras e navegação preservadas.

### Missões — acabamento e proporção
Lista com cards de 244 unidades lógicas para aproveitar melhor a altura padrão, tipografia ampliada, faixa de marcos de 250 unidades, baús maiores, fundo de floresta com degradê de contraste. Artes locais próprias para combate, ondas, fases e materiais exibidos em recompensas, sem mudar o catálogo. Cabeçalho e TabBar globais preservados; nenhuma mecânica adicional. Revisão no Godot pendente.

### Missões — escala e acabamento fino
Cards de 182 unidades (antes 244), ícone de objetivo menor, contador junto à barra, recompensa 112 unidades, botão 82. Painel de progresso de 190 unidades, baús compactos com marca de resgatado, aba ativa específica e destaque de resgate por ponto vermelho. Bordas mais finas, ranhuras de luz, placas de recompensas rebaixadas e ornamento de título. Preservar a área ilustrada restante, sem aumentar componentes para preencher a tela. Sem mudanças de mecânica; teste visual pendente.

### Missões — acabamento e feedback funcional
Mantida altura de 182 unidades. Cards alinhados à mesma largura de 1004 unidades do painel e das abas, espaço lateral para scrollbar, refinamento de bordas metálicas e realces, estados visuais distintos ao pressionar e passar sobre Resgatar. Mensagem de resgate temporária animada com o resultado real do RewardManager, sem ocupar permanentemente a lista. Títulos e contadores distinguem missões prontas. Fundo mais visível na área livre. Nenhuma alteração no catálogo, recompensas ou persistência; validação visual e regressão pendentes.

### Missões — leitura dos estados
Mantida escala compacta de 182 unidades. Estrela dourada decorativa junto ao contador real de resgates, marcas ligadas à trilha, relógio no prazo, tipografia numérica consistente e botão secundário verde com feedback de interação. Não representa pontos diários nem concede baús adicionais. Nenhuma alteração de metas/recompensas. Validação em Godot pendente.

## Fundos temáticos compartilhados

`emerald_screen_backdrop.gd` aplica textura em cobertura, tintura esmeralda e degradê de contraste; não captura cliques e acompanha a dimensão do contêiner. Heróis e ficha usam santuário, Inventário usa depósito, Mapa acompanha o bioma selecionado sem alterar trilha, Forja usa cenário próprio, detalhes de item, Vínculos e Árvore usam salão rúnico. Missões mantém o fundo aprovado como referência. Três SVGs temáticos novos, sem mudanças em sistemas de jogo, cabeçalho ou TabBar. Não aplicar ao combate. Validação visual e regressão pendentes.

## Revisão de interface — 2026-12-14

As telas de Perfil, Configurações, Bestiário, Conquistas, Objetivos, Coleções, Histórico e retorno offline foram revistas para eliminar problemas de composição. Os cartões de registros passaram a usar uma coluna dentro da moldura, com margens reais, quebra de texto e altura guiada pelo conteúdo. Filtros de categorias agora são anexados à árvore. Configurações recebeu as seções ausentes, fundo opaco e bloqueio de interação com a tela inferior. Perfil usa barras de progressão em linhas, estatísticas em duas colunas e atalhos em grade. O retorno offline mantém cabeçalho e ação fixos com rolagem interna.

O shell mantém uma faixa de profundidade para modais acima dos elementos da tela. O resumo visual de recompensas da Aventura passou a usar um controle na árvore da interface para respeitar essa ordem, preservando a apresentação sobre o combate. A Aventura mantém o acesso a histórico pelo Perfil e apresenta estado vazio nos slots de habilidades. O cenário completo recebe uma atualização isolada que equipa habilidades iniciais em slots vazios.

A abertura apresenta o nome Beastbound, informações de carregamento e versão de desenvolvimento quando não há versão configurada. Para perfis recorrentes com saves válidos e onboarding concluído, a entrada prossegue automaticamente após carregar.

Validação: execução gráfica em janela de 432 × 768, com viewport lógico 1080 × 1920, conferiu Aventura, Perfil, Configurações, Conquistas e Bestiário. A primeira captura revelou indicador de conclusão estreito e fontes pequenas no Bestiário; ambos foram corrigidos e inspecionados novamente. Regressão headless consolidada em perfis isolados: 81 scripts, 0 falhas, 0 timeouts. Importação headless no Godot 4.7.2 concluiu com código zero e o aviso conhecido do repositório de certificados do Windows. Validação gráfica detalhada das demais telas, resoluções físicas e Android permanece pendente.


### Família de telas secundárias — revisão visual

Perfil, Conquistas, Objetivos, Coleções, Histórico, Bestiário e Configurações adotam os helpers opt-in `secondary_style`, `secondary_frame`, `secondary_button` e `secondary_progress` de `emerald_skin.gd`: fundo esmeralda profundo, contorno dourado discreto, superfícies internas de contraste, títulos display e botões maiores. Perfil antecipa atalhos e agrupa métricas em tiles; conquistas usam medalhões por categoria, barra geral e textos de progresso em português. Aventura mantém Pausar, Repetir e Mapa em uma linha, preservando os nós e sinais. Não foram modificadas regras de combate ou economia. Revisão estática feita via GitHub; execução Godot e aprovação visual local pendentes.

## Refinamento de navegação secundária e ações de aventura

O modelo opt-in `secondary_frame`, `secondary_style`, `secondary_button` e `secondary_progress` em `emerald_skin.gd` mantém a paleta Esmeralda e diferencia cabeçalho, moldura, cards, tiles e estados ativos. A revisão acrescenta placa de cabeçalho ornamentada, contraste de superfícies e bordas, divisores e atalhos ilustrados no Perfil, além de hierarquia nas coleções e seções dos relatórios. Conquistas, Objetivos, Coleções, Histórico, Bestiário e Configurações reaproveitam o modelo existente; não há mudança em seus contratos de dados.

Pausar, Repetir e Mapa passam a usar a mesma superfície de ação e alinhamento em uma única linha. O botão de relatório permanece fora da Aventura. O teste `test_combat_control_bar_feedback.gd` verifica os estados visuais por propriedades da superfície e o alinhamento do Mapa sem sobreposição. O texto Loop ativo e os sinais de gameplay são preservados.

Alterações realizadas via GitHub; revisão estática e conferência dos commits remotos, sem execução do Godot nesta sessão. A aprovação visual e os testes focados em execução permanecem pendentes. Nenhuma alteração de fórmulas de combate, economia, progressão, `project.godot` ou balanceamento.

## Perfil e Conquistas — referência ilustrada

`emerald_royal_secondary.gd` e os SVGs `secondary_royal_*` implementam molduras douradas de nove segmentos, placas, gemas, medalhões e superfícies de vidro inspirados nos conceitos aprovados. Perfil usa retrato circular, editor recolhível, campanha por dificuldade, estatísticas compactas e atalhos em quatro colunas; Conquistas usa medalhões, progresso geral, filtro e cards horizontais com status de marco. Dados e ações continuam conectados aos gerenciadores existentes. Os demais modos de registros mantêm sua moldura anterior. Validação gráfica e testes Godot pendentes; não houve alterações de gameplay.

### Segunda revisão visual de Perfil e Conquistas

A partir das capturas reais, a identidade passou a ser uma composição própria (sem título de seção), com retrato ampliado, paisagem vetorial discreta e recrutamento junto à conta. Campanha, estatísticas e atalhos utilizam placas de seção e superfícies menos repetitivas; as métricas de tempo continuam reais. Conquistas receberam ícones simbólicos distintos, medalhão maior, filtro identificado, percentual em placa e status com margem interna. Recursos SVG `royal_icon_*`, `secondary_royal_tile`, `secondary_royal_identity` e `secondary_royal_section` são restritos a essas interfaces. Validação visual em Godot ainda pendente.

### Terceira revisão de Perfil e Conquistas

A partir da captura real, os valores de duração passam a utilizar largura reservada e quebra de linha desativada, impedindo a expansão vertical dos tiles e o deslocamento dos atalhos. Perfil usa moldura de altura ampliada, XP com contador sobre a barra, dificuldade em linha horizontal e atalhos em duas linhas. O modelo real recebe moldura vetorial de proporção vertical, cantos folhados, encraves, gemas facetadas, placa de título, lauréis, fechar octogonal, botões ilustrados e preenchimentos de progresso. Conquistas preserva categorias e dados, compacta cards e usa indicador horizontal de marco. A paleta segue a Aventura (petróleo/esmeralda escuros, dourado e creme). Testes de layout adicionados ao teste do Perfil; execução Godot e revisão gráfica pendentes.

### Refinamento de moldura e iconografia

O shell esconde a instância existente do Perfil durante a exibição de registros e a restaura ao fechar, evitando a moldura fantasma sob o overlay sem reconstruir dados ou perder posição de rolagem. Moldura com filetes mais finos, ornamentos integrados, cards sem grandes cunhas douradas, medalhões com bases esmeralda/carmesim/violeta e ícones de ajuda, bestiário, configurações, pergaminho, estatísticas e bússola distintos. A identidade recebe uma paisagem vetorial escura com castelo. Layout compacto e funções existentes preservados. Testes de navegação e descoberta de filtro aninhado atualizados; execução do Godot pendente.

O cabeçalho Royal passa a separar o emblema em encaixe opaco próprio, a placa de título e o fechamento, com áreas não sobrepostas. Os ornamentos superiores da moldura ficam restritos à borda externa; os inferiores permanecem inalterados. Testes de geometria adicionados ao Perfil e às Conquistas, execução Godot pendente.

### Polimento do Perfil

O contador de XP passa a uma coluna separada, o nível ganha uma placa própria, e recrutamento e edição dividem uma linha de ações. Brasões exclusivos de Normal/Difícil/Extremo substituem os medalhões genéricos, com cadeado explícito nas dificuldades bloqueadas. Títulos de seções proporcionais, retrato lapidado, atalhos com margem interna e estatísticas com mais respiro aproveitam o espaço livre inferior, mantendo as oito ações no mesmo grid. Teste de geometria do contador de XP incluído. Validação no Godot pendente.

### Referência raster aprovada do Perfil

O Perfil aceita os PNGs recortados do conceito aprovado em `ui/emerald/profile_reference/` através de `scripts/profile/profile_reference_art.gd`. As imagens estáticas de moldura, título, botões, títulos de seção e ícones são independentes dos dados reais. O avatar, nome, nível, XP, dificuldades, estatísticas e navegação continuam dinâmicos. Se o pacote externo de PNGs não estiver presente ou importado, a tela usa a arte Royal vetorial anterior; os espaçamentos corrigidos são aplicados em ambos os casos. Não alterar as telas de registros nesta rodada. Validação visual e importação Godot pendentes.

#### Instalação e diagnóstico do pacote de arte

O pacote `Beastbound_Perfil_PNG.zip` é instalado por `powershell -ExecutionPolicy Bypass -File tools/instalar_arte_perfil.ps1`. O instalador procura a raiz do projeto ou Downloads, aceita `-Pacote` e verifica os 39 PNGs antes de copiá-los. Em builds de desenvolvimento, o Perfil mostra a contagem de recursos carregados no terminal e um aviso se faltarem imagens. O carregador usa os recursos importados e, apenas em debug, permite leitura direta dos PNGs recém-extraídos. Os arquivos binários ainda precisam ser instalados e versionados; o código e o instalador não incluem os PNGs.

#### Polimento da arte raster em execução

O recorte da moldura PNG deixa uma abertura no filete superior. O Perfil reaproveita uma faixa do próprio PNG como AtlasTexture atrás do título, sem exigir novo pacote. Os ícones PNG individuais têm a margem alfa excedente removida por AtlasTexture em cache, preservando a pintura. Ações de identidade equilibradas, espaçamento de estatísticas e reserva de rodapé ajustados. Validação estática e testes de geometria adicionados; execução no Godot pendente.

## Identidade aprovada — Emerald Classic e Emerald Royal

A aprovação visual do Perfil pelo usuário estabelece duas variantes complementares. Classic mantém os tokens originais e a HUD de Aventura, cabeçalho e TabBar existentes. Royal utiliza a paleta esmeralda profunda, texturas douradas e PNGs ilustrados da referência aprovada para telas secundárias. A moldura, o botão de fechar, os ícones disponíveis e as superfícies de ação e conteúdo são reaproveitados do pacote já instalado em `ui/emerald/profile_reference/`. Títulos específicos são dinâmicos com Lora; nunca reutilizar o título rasterizado do Perfil em outra tela. `profile_reference_art.gd` oferece os helpers Royal compartilhados, com fallback vetorial se o pacote local não estiver instalado.

Primeiro lote: Conquistas, Objetivos, Coleções, Histórico de batalhas, Bestiário e Configurações. Perfil fica oculto ao abrir Bestiário ou Configurações e retorna ao fechar, como nos registros. Aventura, Heróis, Inventário, Missões, mapa e TabBar não foram alterados. Ajuda, Sobre o jogo e demais modais ficam para lote posterior. Nenhuma alteração de gameplay, dados ou balanceamento. PNGs ainda não estão versionados remotamente; preservar o pacote local. Validação visual e execução dos testes Godot pendentes.

### Emerald Royal — peso visual reduzido

A moldura PNG aprovada é preservada. Um derivado em cache comprime as bandas laterais de 5,5% para 3% da largura, superiores de 3,2% para 2% da altura e inferiores de 4,6% para 3,6%; o centro compensa a diferença. O filete superior acompanha a nova geometria. A placa de título e as gemas compartilhadas são discretamente menores. Os PNGs originais, ícones, cards, textos, layout, áreas de toque e Classic não são alterados. Aplicável ao Perfil e às seis telas Royal já migradas. Sem reinstalação de assets. Testes de cache e resolução adicionados; validação em execução pendente.

#### Segunda redução da ornamentação

As bandas da moldura raster passam de 3% para 1,8% da largura por lateral, de 2% para 1,3% da altura no topo e de 3,6% para 2,6% na base (reduções relativas de 40%, 35% e aproximadamente 28% sobre a revisão anterior). Filete superior de 8 para 6 unidades na escala do PNG de referência, placa raster 706 × 132, placa vetorial 706 × 106, louros 706 × 84 e gemas vetoriais 54 × 54. Layout, áreas de toque, ícones, tipografia, cards internos e arquivos PNG originais preservados. Aplicação compartilhada nas telas Royal. Validação visual e testes Godot pendentes.

#### Moldura fina definitiva e oito subtelas do Perfil

O cristal inferior deixa de ser comprimido junto com o PNG da moldura: o cristal pintado do título instalado é recortado com máscara alfa, mantido em cache e exibido em proporção equivalente ao superior. A placa ilustrada das subtelas deriva do mesmo PNG do Perfil, retirando apenas a área do texto fixo e sobrepondo títulos dinâmicos; os PNGs originais permanecem intactos. O frame Royal usa a área 1024 × 1768 nas oito subtelas do Perfil, com margens internas e rodapé reservado. Conquistas, Objetivos, Coleções, Histórico de batalhas, Bestiário e Configurações recebem a placa compartilhada. Ajuda e Sobre o jogo usam a mesma moldura, ícones, barra de rolagem, cards e fechamento, preservando o catálogo de ajuda e a versão real. Fechar essas telas restaura o Perfil existente. Classic, gameplay e dados permanecem inalterados. Nenhum novo PNG necessário; testes de geometria e navegação atualizados, execução Godot pendente.

### Emerald Royal — interfaces funcionais e modais compactos

O Perfil e seus oito atalhos mantêm o Royal completo. As demais interfaces secundárias passam a usar o mesmo vocabulário visual em uma variante compacta: painéis de textura PNG com nove fatias, filetes discretos, títulos Lora, ícones disponíveis, botões e trilhos de rolagem compartilhados. Os helpers `adapted_style`, `adapted_button`, `adapted_heading` e `adapted_close_art` em `profile_reference_art.gd` são opt-in e mantêm a geometria e os alvos existentes. A arte PNG instalada continua sendo a fonte preferencial; fallback vetorial e margens de textura limitadas ao tamanho real do recurso.

Escopo: detalhes/comparação de item, Ferreiro (quatro abas), vínculos, ficha do herói e composição de atributos, presets, gestão do inventário, expansão, descarte, regras de loot, transferência, árvore de habilidades (painéis e ações, não os nós/conexões), retorno offline, recrutamento/desbloqueios/conclusão, seletor e confirmação do mapa e popup de baú. Reserva mantém a grade compartilhada com o Inventário, sem ornamentar a tela principal. Mapa preserva cenário e marcadores. Aventura/HUD, páginas de Heróis, Inventário e Missões da TabBar e Loja não são redesenhadas. Confirmações destrutivas mantêm semântica de cor, regras e sinais existentes. Nenhuma mudança em combate, economia ou balanceamento. Reutiliza o pacote PNG já instalado, sem novo download. Revisão estática e conferência visual/execução Godot pendentes.

### Correção de escopo — Royal completo nas subtelas navegáveis

O usuário esclareceu que o Royal Compact não substitui o padrão completo do Perfil nas subtelas abertas pelas páginas da TabBar. O helper `page_chrome` aplica a mesma moldura raster fina, placa de título, cristais e emblema nas páginas navegáveis; `page_close` reaproveita o fechamento. Ferreiro, detalhes/comparação de item, ficha de herói, presets, vínculos, configuração de loot e transferência recebem a estrutura completa. A árvore de habilidades preserva mapa, nós e controles de voltar/informações; o mapa mantém terreno e atalhos de navegação, adaptando a moldura ao espaço disponível entre cabeçalho e TabBar. Janelas pequenas de confirmação, mensagens temporárias e conteúdo interno permanecem compactos. A grade da Reserva continua compartilhando o Inventário. Nenhuma alteração na Aventura, páginas da TabBar, regras ou dados. Validação estática; testes no Godot e revisão gráfica pendentes.

A moldura completa é inserida acima do véu de fundo e abaixo dos controles. Gerenciar inventário e Reserva também recebem o Royal completo; a Reserva preserva sua grade, dados, filtros e lógica, e o Inventário volta ao Classic ao sair. O mapa mantém a navegação própria e o ornamento superior. Testes estruturais de camada e Ferreiro adicionados; execução pendente.

### Estabilização visual das subtelas

Inspeção direta do PNG de título (635 × 128): a interpolação vertical anterior amostrava sombras das letras e produzia marcas verticais. A versão sem texto agora usa amostras laterais limpas. Área de título alinhada ao interior pintado; ajuste de fonte pela largura real. Reserva recalcula o fim da lista após reposicionar ações/rodapé e mantém o painel de detalhe acima do rodapé; remove a moldura antiga antes de recriá-la. Vínculos ganha área interna com margens laterais e folga inferior, mantendo coordenadas relativas de cartões e conexões. Mapa mantém cenário afastado das gemas; Ferreiro corrige sobreposição de resumo/status e ajusta textos de linha. Ajuda e Configurações quebram textos longos; títulos cabem na placa. Teste geométrico adicionado. Sem alteração de dados, regras ou TabBar. Validação visual e execução Godot pendentes.

Complemento: títulos dos registros e Bestiário usam a largura real da placa; cartões de conquistas preservam largura mínima da barra e limitam texto de estado. Filtro do Bestiário remove os cards anteriores antes de reconstruir e separa região dos atributos. Comparação de equipamentos reserva 37% da tabela ao nome do atributo e alinha as três colunas numéricas à direita, sem alterar os cálculos. Validação Godot pendente.

### Auditoria cromática — árvore de habilidades

A árvore importava a paleta violeta dos JSONs e SVGs históricos mesmo após receber a moldura Royal. `royal_atlas_palette.gd` converte exclusivamente a família violeta/rosa neutra do atlas para verde profundo e sálvia, mantendo transparência, geometria, categorias de ataque/defesa/utilidade e dourado dos talentos aprendidos. Molduras geradas, fundo da árvore, cards legados, controles e ajuda/legenda usam o Royal; não recolorir retratos, raridades de equipamentos, brasão Extremo ou XP do Perfil já aprovado. Vínculos volta ao preenchimento verde e medalha de caça usa o mesmo acento de combate. Testes de conversão e preservação de cores adicionados; não alteramos topologia, talentos, combate nem telas da TabBar. Execução Godot e validação gráfica pendentes.

## Padrão aprovado de autenticação Royal Emerald

A composição de login e registro aprovada pelo usuário na branch experiment/emerald-royal-design-system é a referência visual oficial para a autenticação. A cena de entrada é scenes/auth/login_screen.tscn, definida em project.godot.

- Molduras SVG em ui/emerald/auth/variants/: abas chanfradas com estado ativo distinto, ação principal com moldura dourada fina e esmeralda, botões sociais com chanfros suaves e visitante arredondado.
- Folhas laterais apenas em Entrar. Veios de jade derivados do asset original field.png e losangos dourados discretos nos botões.
- Campos de texto em field_dark.svg, com preenchimento mais escuro, moldura dourada e feedback de foco.
- Registro com espaçamento ampliado entre campos e ação principal. Ícones sociais agrupados e centralizados com os textos.
- Preservar o cenário, o logotipo, a moldura externa, os componentes nativos e as microanimações aprovadas. A paleta e os SVGs atuais são a referência para os próximos refinamentos.

Aplicação confirmada na autenticação; aprovação manual em PC registrada. Android físico pendente.


## Experimento Cartoon Fantasy — Aventura (21/12/2026)

Na branch `experiment/cartoon-fantasy-ui`, a skin opcional usa a demo gratuita do [Fantasy RPG UI Pack — dobo_ui](https://dobo-ui.itch.io/fantasy-rpg-ui-pack). Não é uma alteração do design aprovado Royal Emerald. A instalação é local: `powershell -ExecutionPolicy Bypass -File .\tools\install_cartoon_demo.ps1 -DemoZip "C:\caminho\DEMO_Fantasy_RPG_UI_doboui.zip"`. Abra o editor para importar os PNGs; sem eles o jogo usa o visual existente. O diretório `ui/cartoon_demo/` é ignorado pelo Git. A Aventura conserva cenário, heróis, layout, recursos, estados de pausa/repetição, ondas, navegação e habilidades reais; nenhuma nova mecânica. A camada do shell compartilhado é restaurada ao sair da Aventura. Teste visual integrado no Android e PC pendente.

A variante Cartoon Esmeralda remapeia em memória os tons cromáticos dos PNGs Dobo (azul para verde escuro e lima/amarelo para esmeralda mais luminoso). Usa os tokens Royal de base, borda e texto; preserva alfa, contornos pretos e brilhos neutros. Mantém os originais locais intactos e reutiliza texturas recoloridas em cache. Não muda a autenticação ou as demais rotas.

Layout experimental seguinte: faixa de capítulo separada do cabeçalho, campo de combate de 1080 × 950 na camada de apresentação, controles alinhados em uma linha e dois cartões de heróis com retrato, nível e HP atualizados a partir dos mesmos eventos do CombatUI. Os slots de habilidades mantêm os nós e ações originais; o atalho Ferreiro permanece acessível. Não muda o modelo de combate nem a interface das outras rotas. Teste integrado e validação visual pendentes.

Acabamento Cartoon Esmeralda: barras compactas no campo, dados completos nos cartões, retratos por ID de herói e molduras de habilidades alinhadas. A base da tela experimental usa a cor esmeralda do tema. As outras rotas mantêm seus estilos.

Teste de paleta verde floresta na Aventura: fundo `#142B22`, cartões `#203D2F`, botões `#347D50`, destaque `#49A86D`, dourado `#B6A36A` e texto `#FFF1D0`. A recoloração ocorre em memória e mantém os assets originais. A navegação e os controles experimentais acompanham a paleta.

A estrutura da Aventura foi restaurada à composição anterior à reorganização Cartoon. Os assets Dobo locais usam suas cores originais, com superfícies neutras de apoio. O visual Emerald Royal permanece como fallback quando a demo não está instalada.

Na Aventura Cartoon, o cabeçalho e a navegação permanecem no shell. A região, o campo, as ações e os cartões ocupam faixas próprias. O campo mantém 1080 × 950 unidades lógicas e sua apresentação se ajusta às áreas seguras. Os assets Dobo locais permanecem originais.
