# Interface persistente — etapa 1/4

Objetivo: manter um shell e uma TabBar comuns durante a navegação entre Aventura, Heróis e Inventário, preservando o combate global.

Estado: investigação inicial; migração ainda não implementada. Branch `refactor/persistent-ui-shell`, ponto de partida `374fea7`. Há alterações locais anteriores em Heróis, Inventário, testes e na exportação; preservá-las e não incluí-las indiscriminadamente no commit.

Decisões e dependências identificadas: `project.godot` inicia `Gameplay_Mobile_1080x1920.tscn`; `scene_navigation.gd` troca cenas inteiras e é usado também pelo Mapa. `ui_microanimations.gd` acessa a navegação local e troca diretamente para Mapa/Heróis; `map_controller.gd` retorna diretamente à Aventura. `ui_safe_area.gd` captura `Navegacao` local. Esses caminhos precisam ser adaptados sem interromper o combate do `GameManager`.

Arquivos modificados nesta etapa até agora: apenas este checkpoint. Nenhum teste da migração foi executado.

Marco em andamento: criados `Main.tscn` e `scripts/ui/persistent_shell.gd`, com barra duplicada a partir da cena de Inventário, rotas centrais e entrada do projeto alterada. Adaptados trechos de `scene_navigation.gd`, `ui_microanimations.gd` e retorno do Mapa. Implementação ainda não validada: testar inicialização, correções de ciclo de vida, safe area, modal e continuidade do combate antes de considerar concluída. As barras locais estão ocultas, ainda não removidas. Não incluir alterações prévias dos arquivos compartilhados indiscriminadamente no commit.

Marco posterior: `tests/test_persistent_shell.gd` executado no Godot 4.7.2 com sucesso para rotas repetidas, mesma instância da barra, pausa, repetição e onda atual. Adicionado `PressFeedback` à barra global e bloqueio da navegação enquanto o modal de descarte estiver aberto; este bloqueio ainda precisa ser testado. As barras locais continuam necessárias para caminhos de `heroes_controller.gd`, `ui_safe_area.gd` e `ui_microanimations.gd`. Pendentes: remover essas dependências e barras, validar safe area, modal, recompensas, equipe, navegação pelo clique, Mapa e capturas das três telas; atualizar documentação final e fazer commit seletivo.

Continuação: `ui_safe_area.gd` comunica o inset inferior ao shell, que reposiciona a barra global; o teste focado de rotas foi repetido e passou. A Safe Area ainda precisa ser validada com insets simulados e em dispositivo. Permanecem as demais pendências acima; sem commit.

Continuação seguinte: o shell remove a barra local da instância carregada; `heroes_controller.gd` aceita sua ausência e `ui_microanimations.gd` mantém feedback de habilidades e mapa sem depender dela. O teste anterior de rotas voltou a passar após essa mudança. Acrescentado teste com eventos de mouse nas abas: a asserção na linha 41 falhou, mesmo após aguardar um frame entre pressionar e soltar. `--quit-after` retornou 0 apesar da asserção, portanto esse teste não passou. Próxima ação: diagnosticar a entrega dos eventos e corrigir ou testar cliques reais em janela; em seguida validar mapa, modais, recompensas, equipe, Safe Area e capturas. Não fazer commit antes dessas validações.

Atualização: a falha de cliques era do teste: `Input.parse_input_event` recebe coordenadas da janela, enquanto `get_global_rect` fornece coordenadas do canvas 1080×1920; o teste agora aplica `root.get_screen_transform()`. Substituídas as asserções por verificações que acumulam falhas e retornam saída 1. Godot headless: cliques simulados nas três abas, toque simulado em Heróis, inset inferior de 42 unidades e ausência de `Navegacao` local nas quatro instâncias passaram (saída 0). Ainda faltam interação gráfica real, Mapa pelo botão e retorno, modais, recompensas, equipe, fidelidade e capturas; não fazer commit ainda.

Validação gráfica parcial: o projeto abriu em Aventura; cliques reais abriram Heróis e Inventário, com uma barra global visível. O combate concedeu moedas durante a navegação e um item apareceu no Inventário. O modal de descarte abriu. O clique de bloqueio da navegação não pôde ser confirmado porque a captura seguinte mostrou outra janela sobre o jogo. Falta validar fechamento/bloqueio do modal, Mapa pelo botão e retorno, troca de equipe e reinício, e revisar as três capturas contra referências. Observado que o saldo exibido no cabeçalho do Inventário permaneceu em 12.450 enquanto Heróis mostrava 12.465: investigar atualização do cabeçalho antes de concluir.

Validação posterior com combate pausado (`tests/test_shell_pending.gd`, Godot 4.7.2, saída 0): saldo real de teste 12.457 e Heróis 12.457; Inventário mostrava 12.450. `RewardManager` é a fonte única e `Equipment.tscn/Cabecalho/GoldAmount` contém texto fixo; divergência visual do cabeçalho individual fica para etapa 2, conforme instrução. Testados abertura/cancelamento do modal e estado de bloqueio do shell; mudança de equipe ficou pendente e retorno à Aventura aplicou a equipe e reiniciou na onda 0. Ainda verificar clique na TabBar com modal aberto e botão do Mapa e retorno; capturas gráficas anteriores existem na conversa mas não foram salvas como arquivos. O projeto não deve ser commitado antes de resolver a validação do Mapa e revisar staging seletivo.

Validação final funcional: `test_shell_pending.gd` no Godot 4.7.2, saída 0. Eventos de clique confirmaram bloqueio da TabBar com modal aberto e retomada após cancelar; botão Mapa abriu o mapa e aba Aventura retornou com estado pausado preservado. Testes também confirmaram equipe e reinício. A comparação visual das três telas depende de aprovação manual do usuário. O saldo fixo do cabeçalho do Inventário permanece pendente para a etapa 2.

## Etapa 2 — em andamento

O shell agora instancia o cabeçalho visual do Inventário uma vez e atualiza moedas pelo sinal de `RewardManager`; cabeçalhos locais são removidos das três telas principais e mantidos no Mapa. Controladores de Aventura e Heróis toleram a ausência do cabeçalho local. `test_persistent_shell.gd` passou após a alteração. Pendências: Safe Area superior, testes específicos de persistência do cabeçalho e atualização de moeda em outras abas, validação visual manual, documentação arquitetural e commit seletivo; `hero_progress_view.gd` contém alterações visuais anteriores que devem ser preservadas fora do commit.

Validação da etapa 2: `test_global_header.gd` passou no Godot 4.7.2 para instância persistente, ausência de cabeçalhos locais nas três abas, sinal de moedas, estado pausado do combate e insets simulados de 35 e 42. `test_persistent_shell.gd` também passou após a migração. Avatar, nome, nível, barra de XP do jogador e gemas mantêm a apresentação anterior; não há fonte funcional de dados de jogador para esses indicadores no cabeçalho. O Mapa mantém seu cabeçalho local. Aprovação visual manual pendente.

## Etapa 3 — ciclo de vida

O shell carrega cada cena sob demanda, mantém somente a tela ativa e libera a anterior com `queue_free`; não há cache de instâncias. Os componentes persistentes e autoloads continuam ativos. O controlador de navegação local redundante agora é removido antes de a tela entrar na árvore; as cenas independentes mantêm seus controladores para compatibilidade. Godot desconecta sinais cujos receptores são liberados. `test_screen_lifecycle.gd`: seis ciclos, 197 nós e duas conexões de moeda em cada ciclo, uma tela ativa e anteriores liberadas; combate pausado preservado. `test_shell_pending.gd`: modal, bloqueio, equipe, mapa e retorno passaram após atualização dos caminhos do teste para o cabeçalho global. O teste de interface gráfica e dispositivo físico fica para a etapa 4. Próxima etapa: validação integrada completa.

## Etapa 4 — validação em andamento

Godot 4.7.2 headless: passaram `test_global_header`, `test_persistent_shell`, `test_screen_lifecycle`, `test_shell_pending`, `test_rewards`, `test_map_progression`, `test_map_integration`, `test_inventory_integration`, `test_combat_control_bar_feedback` e `test_global_combat`. `test_rewards_integration` falhou inicialmente por caminho antigo do XP; atualizado para a hierarquia atual e passou com 13 verificações. `test_equipment_finish` falhou ao acessar `_compact_slots` na cena principal de Inventário; o teste referencia a interface legada e não pode ser declarado aprovado. Persistência após reinicialização, revisão final do Git e tratamento do teste legado permanecem pendentes. Aprovação visual e Android são manuais. Sem commit da etapa 4.

Continuação: confirmado que `Equipment.tscn` usa `VisualFeedback` e a grade do inventário real; `_compact_slots` e `InventoryDemoDataScript` são da interface anterior e as verificações do teste legado ainda precisam ser adaptadas sem perder cobertura. Busca por `user://`, `FileAccess`, `ConfigFile`, `ResourceSaver` e `DirAccess` em `scripts/` não encontrou implementação de persistência; `RewardManager`, `HeroRoster` e `MapProgression` mantêm estado em memória. Não há salvamento funcional nesses sistemas para testar após reinício. `git diff --check 374fea7...HEAD` passou, e a branch tem três commits sobre `main`; a revisão de referências obsoletas e o teste legado permanecem pendentes. Nenhum commit desta etapa foi feito.

Conclusão da validação: os 12 scripts executados passaram após corrigir o caminho de XP em `test_rewards_integration.gd` e reescrever `test_equipment_finish.gd` para a interface oficial; este último passou com 19 verificações. A antiga grade compacta, dados demonstrativos e navegação pela tela expandida deixaram de ser o fluxo oficial; o teste atual verifica dados de sessão, seleção, barra global e feedback. Inventário, equipe, XP e progressão de mapa não possuem salvamento entre execuções: limitação preexistente, sem persistência a testar nesta etapa. Aprovação visual manual e teste Android permanecem pendentes; não houve merge.

## Aprovação para integração

As quatro etapas foram concluídas e os 12 scripts de validação integrada passaram. O usuário aprovou visual e funcionalmente a interface no Godot e autorizou o merge. A validação em dispositivo Android permanece pendente. A ausência de persistência entre sessões é uma limitação preexistente; o sistema funcional de equipamentos também ainda não foi implementado.

## Retorno à main

O merge `063bc504` integra o shell persistente. Os refinamentos locais de Heróis e o indicador de XP foram integrados em `76623e0`; a compatibilidade da navegação independente foi integrada em `54c75a3`. A inicialização do projeto, a cena independente de Heróis, os testes de navegação e Inventário e a apresentação de nível e XP foram verificados em Godot 4.7.2. As alterações locais não relacionadas foram preservadas. Teste físico em Android continua pendente.

## Detalhes do herói — aprovado

Na branch `feature/hero-details-ui`, a cena de Detalhes do Herói foi integrada ao botão Ver detalhes com modal, bloqueio de navegação, rolagem, categorias e popup demonstrativo. Foram implementadas microanimações, feedbacks de toque e seis estados estáticos. O usuário aprovou visualmente a interface e as microanimações.

O teste focado passou, incluindo interações rápidas e os seis estados; o fluxo gráfico foi testado com cliques, rolagem e retorno ao Inventário. A referência React não foi renderizada por falta de dependências. Os valores continuam demonstrativos: atributos, dano e resistências reais não foram integrados. A validação em dispositivo Android permanece pendente.

## Árvore de habilidades — aprovada

Interface e interações aprovadas manualmente pelo usuário: 28 nós principais, origem e oito modificadores; navegação no shell, seleção, arraste, zoom, limites, painel rolável e popups. Dois espaços por herói começam vazios e permitem equipar, remover ou substituir habilidades disponíveis. A escolha existe apenas em memória durante a sessão; disponibilidade usa dados demonstrativos, sem persistência nem integração com o combate. Os atalhos temporários foram removidos; os estados permanecem disponíveis para testes e no Inspector. A validação em dispositivo Android físico permanece pendente. Detalhes e testes constam em `skill_tree_ui/README.md`.

Integrada à main por fast-forward. Inicialização headless e seis testes focados da árvore e dos detalhes do herói passaram no Godot 4.7.2; o teste de prévia foi atualizado para os limites e o painel aprovados.

## Reformulação de inventário e equipamentos — A1

Preparação na branch `feature/inventory-equipment-overhaul`: referências indexadas e 13 SVGs necessários à futura reformulação inicial copiados para `inventory_ui/`. Nenhuma tela ou regra alterada nesta etapa. O índice atual possui 80 estados. A exportação Figma continua dentro da raiz e seu isolamento do editor e de um futuro pacote Android ainda precisa ser configurado sem modificá-la. Consulte `docs/SYSTEMS/INVENTORY_EQUIPMENT_OVERHAUL.md`; próxima etapa, A2, somente após nova instrução.

## A2 — em andamento

Referência HTML renderizada e coordenadas do JSON comparadas em 1080×1920; composição de capacidade, atalhos, filtros, grade e Forja no controlador existente, com prévia isolada dos estados vazio, raridades e cheio no Inspector. Integração do inventário passou com 48 verificações; teste dos modos confirmou que a prévia não altera o inventário real. Os controles novos são apenas visuais. `.gdignore` local protege a referência da varredura do editor; exportação Android e aprovação visual manual permanecem pendentes. As diferenças visuais e demais limitações estão em `docs/SYSTEMS/INVENTORY_EQUIPMENT_OVERHAUL.md`. O controlador contém alterações locais anteriores misturadas à A2, que precisam ser preservadas ao preparar o commit.

## A2.1 — correção visual

Ajustados capacidade, barra com SVGs oficiais, ícone de expansão, botões com conteúdo centralizado, categorias, quantidade de materiais e ações horizontais. Comparação em 1080×1920 e duas capturas com prévia de raridades geradas; integração do inventário e isolamento das prévias aprovados. O descarte múltiplo existente permanece no lugar de venda/desmontagem ainda não implementadas. Aprovação visual e validação Android pendentes; sem commit.

## A2.2 — refinamento visual

Removidos os traços de fundo dos cartões mediante reutilização de outro SVG oficial, ajustados rodapé das categorias, recuo do trilho, painel inferior e estado desabilitado do Equipar. Uma captura gráfica e verificação localizada passaram; aprovação visual pendente. Sem commit.

## A2.3 — interações do inventário

Layout normal aprovado pelo usuário. Feedback de toque reutiliza `press_feedback.gd`; transições de categoria, seleção e painel usam Tweens curtos canceláveis. Arrasto cancela pressão e o modal restringe os alvos de entrada. Integração (48 verificações) e teste focado de interações e navegação passaram; detalhes em `docs/SYSTEMS/INVENTORY_EQUIPMENT_OVERHAUL.md`. Aprovação manual das interações e teste em Android pendentes. Sem commit.

## A2.4 — aprovação manual

O usuário aprovou manualmente a A2 completa, incluindo layout, fidelidade, interações e microanimações. O modo padrão usa dados reais; prévias são isoladas no Inspector. Os testes anteriores de integração (48 verificações) e os testes focados passaram; `press_feedback.gd` foi reutilizado. Recursos adicionados não dependem da exportação Figma. Permanecem pendentes a validação física em Android e a confirmação de exclusão da referência do pacote Android; equipamentos, persistência e outras mecânicas futuras não foram implementados. Próxima etapa: A3 — Heróis, apenas após nova instrução.

Consolidação autorizada pelo usuário: alterações anteriores interdependentes do controlador, modal de descarte, seleção múltipla e `Equipment.tscn` integram a versão validada da A2. O catálogo de ícones e o teste de integração correspondentes à versão testada também são incluídos; alterações da tela de Heróis permanecem locais.

## A3 — Heróis, aprovação visual pendente

Os oito espaços locais anteriores foram reorganizados de acordo com a referência; as prévias isoladas de vazio, raridades, aprimoramento/bloqueio e arma de duas mãos usam recursos oficiais. A ficha, o sprite e a navegação atuais permanecem preservados; a composição geral ainda difere da nova referência. Testes focados de cinco modos, equipe, detalhes e árvore de habilidades passaram. Três capturas gráficas geradas. Android físico e exclusão da referência do pacote continuam pendentes. Sem commit; não iniciar A4.

## A3.1 — composição de Heróis

Seletor compacto, painel integrado de personagem/slots/atributos/XP e gerenciamento de equipe reorganizados pela referência. O botão de equipe abre a ação existente para o herói selecionado; as prévias continuam isoladas. Quadros HTML originais comparados graficamente a duas capturas Godot em 1080×1920. Testes focados de seleção, equipe, detalhes, habilidades e prévias passaram. Existem diferenças visuais de acabamento e fonte; aprovação visual, validação Android e exclusão da referência do pacote pendentes. Sem commit; não iniciar A4.

## A3.2 — refinamento visual

Painéis com nove regiões do asset oficial, cards de atributos e tipografia dos controles ajustados; barra de XP conferida vazia e parcialmente preenchida em sessão isolada. Verificação localizada passou e uma captura final foi gerada. Aprovação visual, Android físico e exclusão da referência do pacote continuam pendentes; sem commit.

Revisão adicional: ícones de equipamentos, retratos e grupos de botão alinhados pelas áreas visíveis dos assets e dimensões exportadas; uma validação gráfica localizada foi realizada. Aprovação visual pendente.

Complemento A3.2: seletor ampliado em 10% e integrante selecionado destacado na equipe por moldura, losango e nome dourados. Testes isolados passaram para Tigran, Fyra, herói fora da equipe, posição dos painéis e XP vazio/parcial. Duas capturas foram geradas; a prévia com 100 XP é temporária. Sem commit; aprovação visual e validação Android pendentes.

## A3.3 — em andamento

Feedback compartilhado de pressão, transições de cor e entrada/saída dos destaques implementados na tela de Heróis; arrasto acumulado cancela a pressão. Testes focados de pressão/liberação, trocas rápidas, término dos Tweens, equipe, arrasto, navegação, detalhes, habilidades e cinco prévias passaram. Aprovação manual e Android físico pendentes; sem commit.

## Registro da A3

O trabalho de Heróis foi registrado no commit `4b18ad1` da branch `feature/inventory-equipment-overhaul`; as referências anteriores a “sem commit” são históricas. A composição A3.1 foi aprovada, e a aprovação manual das interações A3.3 permanece pendente. O documento `docs/SYSTEMS/INVENTORY_EQUIPMENT_OVERHAUL.md` contém caminhos, prévias, componentes, testes executados e limitações. Persistem as pendências de validação física em Android e verificação de exclusão da referência do pacote; não iniciar A4 sem nova instrução.

### A4 — detalhes de equipamentos e materiais

Prévia visual isolada criada em `item_details_ui/item_details_preview.tscn`, com 13 estados selecionáveis no Inspector e recursos oficiais existentes. Os estados de incompatibilidade e nível insuficiente são adaptações demonstrativas, pois os quadros correspondentes da exportação são seletores. Não foram implementadas interações, integração ao inventário ou regras de equipamentos. Teste focado carregou os 13 estados e confirmou 20 recursos; capturas de comum, mítico, aprimorado e material foram comparadas com os quadros originais em 1080 × 1920. A prévia usa fundo isolado; há diferenças pontuais de divisórias e tipografia. Aguardam aprovação visual manual, refinamentos anteriores de Heróis e teste físico em Android.

Atualização de validação A4: modo de raridades ativado temporariamente em `Equipment.tscn`, com seis equipamentos e dois materiais demonstrativos; DETALHES abre a prévia selecionada e X/FECHAR retornam. Teste focado confirmou os exemplos, quatro prévias e inventário real intacto. Restaurar `preview_mode = 0` em `VisualFeedback` para usar dados reais.

A4.2 implementou o ciclo visual dos detalhes: abertura/fechamento com tween, scrim bloqueando o fundo, clique fora, X/FECHAR, rolagem demonstrativa e encaminhamento de slots ocupados de Heróis. Não há equipagem, comparação, bloqueio ou persistência funcionais. Teste focado passou com quatro estados, fechamento por clique e dados reais preservados.

Correção posterior: a rolagem agora atua exclusivamente nos filhos do painel de conteúdo e mantém cabeçalho e botões fixos. O teste verificou deslocamento interno sem alterar a posição do modal.

A4.2.1: substituído o deslocamento manual por ScrollContainer; o trilho exportado era ilustrativo e foi ocultado. Nos cinco quadros exportados, o conteúdo cabe na área disponível. Com conteúdo artificialmente estendido em teste headless, a roda alterou scroll_vertical e foi possível alcançar o final. Validação gráfica de arraste e toque ainda pendente.

A4.2.1 atualização: dimensões externas padronizadas em 967,7 × 1326 na referência 1080 × 1920, com área central de 938,5 e rodapé fixo. Verificados os 13 estados em headless; eventos de roda alteraram `scroll_vertical` nos estados com conteúdo excedente e os estados curtos não possuem excesso. Ainda falta validar graficamente arraste, toque e integração completa no jogo.

A4 aprovada manualmente pelo usuário. Permanecem as pendências anteriores de teste em Android físico, exclusão da referência do pacote e funcionalidades reais de equipamentos e persistência.

## Consolidação do repositório — 2026-12-07

As referências runtime que apontavam para `Beastbound_UI_Export/` foram migradas para `inventory_ui`, `equipment_ui_assets` e `skill_tree_ui/figma`. A exportação antiga e a pasta de referência Figma não são dependências de execução e ficam fora do pacote versionado; a varredura final encontrou apenas `res://work`, saída temporária de teste, e nenhum asset runtime ausente.

## Etapa 2 — Inventário e Ferreiro (branch feature/balance-lab-v2)

Concluídos: Reserva persistente com movimentos atômicos; expansão 40–100 por catálogo provisório; loot determinístico configurável aplicado uma vez por recompensa e com gates destrutivos seguros; comparação de atributos finais; transferência entre heróis; fabricação e desmontagem; quatro áreas do Ferreiro, preservando Aprimorar/Reforjar. Economia usa schema v3 e migra v1/v2 preservando os dados válidos. O modal de transferência valida, mostra projeção e confirma a operação.

Correções desta etapa: lista de materiais convertida corretamente para o sinal de atualização após craft; modal passou a manter referência direta à lista de destinos em vez de buscar um caminho incorreto; teste legado de Equipar agora confirma botão desativado/inócuo para materiais. Testes focados: Reserva 29, Inventário 46 verificações PASS nessa execução, Forja 38, regras de Loot 17, configuração de Loot 5, comparação 14, transações/migração 42 e modal de transferência 7.

Validação final Godot 4.7.2: 68 scripts test_*.gd, 1.961 verificações PASS, 0 falhas; importação do editor headless e inicialização do projeto sem erros de script. Os scripts Python de simulação e otimização não foram executados. O Windows reporta falha ao ler o root certificate store nas execuções headless; é uma mensagem ambiental conhecida.

Limitações: receitas, custos, retornos e expansões são provisórios; sem Loja, monetização ou novas mecânicas de combate. Balance Optimizer não incorpora essas regras, conforme contrato atualizado. Validação visual manual e em Android físico permanecem para checklist posterior. A main está intocada.
## Etapa 3 — Experiência Idle e persistência (2026-12-13)

Implementados `SaveManager` (escritas atômicas, journal transacional, snapshots rotativos e recuperação), `OfflineProgression` (elegibilidade baseada em fase já concluída e amostras reais, limite inferior de Wilson, teto provisório de 8 horas), retomada segura do combate, integração com XP/vínculo/missões/energia e modal de retorno que bloqueia a navegação até resgate idempotente. Escritores dos domínios existentes foram conectados ao SaveManager sem trocar seus schemas; o estado idle inicia em schema v1 sem tempo retroativo.

Validação Godot 4.7.2: importação headless, inicialização e regressão completa `tests/test_*.gd`: **69 scripts, 0 falhas**. O teste novo `test_idle_progression_persistence.gd` também mediu cálculo de 1 hora e do teto de 8 horas em cerca de 20 ms cada nesta máquina. Nenhuma simulação massiva ou Balance Lab foi executada.

Limitações: a saída ativa de `RewardManager.roll_enemy_rewards()` ainda concede XP sem moedas ou itens; não foram inventados drops. O relógio UTC local pode ser alterado, as 8 horas são provisórias, a retoma é em limite seguro (pula a onda interrompida e não restaura HP/posições/timers), e saves anteriores não recebem tempo retroativo. Teste visual e físico em Android permanecem pendentes. A main e alterações locais não relacionadas foram preservadas; não foi feito commit nem push.

## Etapa 4 — experiência do jogador (implementação concluída)

Perfil local persistente e nível de conta foram integrados ao cabeçalho e à tela de Perfil. Nome/avatar são editáveis; XP e estatísticas usam eventos idempotentes. Configurações persistem volume Master e limite FPS, exportam/importam backup validado com cópia prévia e recuperação transacional. Onboarding modular com nome/avatar opcionais, passos retomáveis, pulo e ajuda contextual foi integrado ao shell. A cena Boot valida os domínios e carrega Main; subcarregamento paralelo da cena principal causava falhas de parse e foi desativado. O perfil, configurações e tutorial entraram nos domínios coordenados pelo SaveManager.

A limitação de recompensas offline da Etapa 3 foi resolvida reutilizando catálogos/roteador reais para moedas e itens elegíveis, mantendo teto conservador, recibo e transação única. Baús de energia, marcos de primeira conclusão e ações destrutivas continuam fora do processamento offline. Coeficientes de XP de conta são configuráveis e provisórios; não afetam combate/economia.

Testes em Godot 4.7.2 com `APPDATA` isolado: perfil 34 asserts; configurações 15; tutorial 16; recompensas 28; progressão offline/persistência sem falhas; shell com rotas/modais aprovado; boot 4 verificações aprovado. Importação do editor e inicialização após corrigir o boot não registraram erros de script. A pasta real `user://` permaneceu sem alteração nas rodadas isoladas desta retomada. Documentação em `docs/SYSTEMS/PLAYER_EXPERIENCE.md`; checklist manual conjunto em `docs/MANUAL_VALIDATION_STAGES_1_TO_4.md`.

Limitações: sem áudio em buses separados, efeitos gráficos globais ou sincronização online; não se inventam estatísticas históricas; Android/visual manual das Etapas 1–4 pendentes; teto offline e valores de XP provisórios; Balance Optimizer não modela conta e recompensas offline. Os próximos testes de integração devem continuar usando `APPDATA` temporário para não tocar o save pessoal.

## Checkpoint de conteúdo — Etapas 4 e 5 (2026-12-13)

Etapa 4 foi concluída e commitada em `c7d49cc` (`feat(player): add profile, settings and onboarding`), após os commits da Etapa 3 (`08228e3`). Perfil/nível de conta, configurações/backup, onboarding/ajuda, boot e recompensas offline foram implementados; testes focados e importação/boot headless constam nos registros anteriores.

Etapa 5 foi implementada na branch `feature/balance-lab-v2`. `EnemyDefinition`/`EnemyContentCatalog` e Resources descrevem inimigos, habilidades, passivas de atributos, recompensas, regiões, encontros e fases de chefe. `EnemyCatalog` mantém `CombatBalance` como fallback; nenhuma composição de campanha foi substituída. O exemplo `elite_slime` e o encontro `demo_elite_wave` permanecem fora da campanha pública. O Bestiário é overlay do Perfil e persiste descoberta/derrotas em `user://bestiary_state.cfg`, sem aba nova.

Validação Etapa 5 com Godot 4.7.2 e `APPDATA` isolado: `test_stage5_content` 47 verificações; `test_rewards`, `test_campaign_reward_integration`, `test_campaign_ui_integration`, `test_player_profile` (34 asserts), `test_player_settings` (15), `test_tutorial_manager` (16) e `test_persistent_shell` passaram. Importação headless e boot headless passaram. O Windows emitiu o aviso ambiental conhecido do root certificate store; o teste de perfil produz erros intencionais ao carregar um arquivo corrompido e confirma que o arquivo não é sobrescrito. Android e validação visual manual permanecem pendentes. Etapa 6 foi iniciada após este checkpoint histórico.

## Checkpoint — Etapa 6 implementada (2026-12-13)

Branch `feature/balance-lab-v2`. Foram adicionados marcos permanentes por Resources e integração idempotente a eventos reais, telemetria agregada e histórico limitado a 50 relatórios, métricas ao vivo opt-in, presets com prévia/transação de loadout, coleções conectadas ao Bestiário e acesso por overlays/Perfil. Os autoloads de domínio e a ponte de eventos estão registrados em `project.godot`. A largura mínima do rótulo da barra de combate foi corrigida após o teste direto detectar overflow inferior a 1 px.

Validação focal: conquistas 53 checks; coleções 23; presets 19; histórico 14 (inclui 10.000 agregações/6 combatentes em 190,38 ms); integração de eventos 4; carga da UI 17; feedback da barra de combate sem falhas. Importação e boot headless passaram. Os dados dos testes foram isolados por `APPDATA` temporário. Foram observados o aviso de certificado raiz do Windows e avisos de RIDs no teardown do teste de UI.

Regressão completa sequencial: 80 scripts, 67 passaram, 5 falharam e 8 atingiram timeout individual de 60 s. `test_inventory_forge_transactions` repetido sem `Stage6EventBridge` falhou do mesmo modo, portanto a ponte não causou as verificações de loot. Duas verificações de navegação variaram entre perfil novo e inicializado. Demais falhas/limitações estão detalhadas em `docs/TECHNICAL/TESTING.md`; não há alegação de regressão totalmente verde. Revisão visual manual e Android pendentes. Não foi executado Balance Lab nem simulação massiva. O ajuste preexistente `window/stretch/aspect` em `project.godot`, ZIP/logs e relatórios locais de simulação ficam fora do commit Stage 6. `main`, push e merge não foram alterados.
