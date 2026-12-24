# Changelog

## 2026-12-24 — Inicialização da Aventura no shell

### Corrigido
- A camada visual busca PauseRow e RepeatRow pelos nomes e usa HBoxContainer, conforme combat_control_bar.tscn. A referência genérica ao primeiro filho e o cast para VBoxContainer retornavam null e interrompiam Illustrated.apply.

### Validação e pendências
- Godot 4.7.2: test_illustrated_adventure e test_modern_navigation_regression passaram. No editor, F5 mostrou login_screen sem SCRIPT ERROR; F6 abriu Main/Aventura e a rota Heróis carregou Heroes.tscn com heroes_controller.gd e os oito slots atuais, sem o erro de null.
- A execução CLI registrou falha de leitura do certificado do sistema e bloqueio de escrita em user:// (ERR 12) por restrição do ambiente; saves e configurações do usuário não foram alterados.

## 2026-12-24 — Ajustes na tela de Heróis

### Corrigido
- Ocultadas as etiquetas estáticas do carrossel que apareciam junto com os nomes dinâmicos e duplicavam os nomes dos heróis.
- O botão da equipe mantém os rótulos “Gerenciar equipe” e “Concluir” e expõe os comandos de adicionar ou remover o herói selecionado.
- A barra de experiência acompanha o percentual exibido ao lado.

### Validação e pendências
- Não foi executado teste nesta alteração.
- A conferência visual final no Godot 4.7.2 ainda está pendente.

## 2026-12-23 — Composição Figma nas abas internas

### Adicionado
- Camada de apresentação baseada nas coordenadas dos frames do Figma para Heróis, Inventário, Missões e Mapa, com textos e controles nativos vinculados aos serviços existentes.
- Teste focado de navegação e seleção das novas páginas.

### Alterado
- Habilidades e Vínculos passam a usar a composição dos frames ilustrados para identidade, seleção e detalhes.
- Inventário passa a apresentar três colunas com rolagem e painel de detalhes. Missões usam cartões compactos e categorias do frame.

### Corrigido
- A troca anterior de superfícies preservava a organização antiga. A apresentação das abas agora usa dimensões e posições dos frames.

### Validação e pendências
- Testes headless de páginas, navegação e painel inicial de talentos executados em Godot 4.8. A validação visual em Godot 4.7.2 permanece pendente.
- Perfil, Configurações, Bestiário e demais modais ainda usam a integração visual compartilhada anterior. Sem migração de saves ou alteração das regras de jogo.

## 2026-12-23 — Recursos Figma nas telas internas

### Adicionado
- Recursos extraídos do arquivo Figma para fundos de Inventário, Missões, Habilidades, Vínculos e floresta do Mapa/Heróis, além de superfícies, estados e ícones compartilhados.
- Teste focado de carregamento e integração dos recursos visuais.

### Alterado
- Controles de Heróis, Inventário, Missões, Mapa, Vínculos, Habilidades, Forja, Perfil, Bestiário, registros e Configurações usam a família visual ilustrada. A navegação global permanece compartilhada.
- Tipografia dos componentes internos alinhada às fontes do Figma. A arte específica dos heróis, itens e estados de jogo permanece vinculada aos dados existentes.

### Corrigido
- Removidos adornos Royal conflitantes dos cabeçalhos e modais internos. Botões selecionados e ações de missão usam a superfície vermelha da referência.

### Validação e pendências
- Testes focados de navegação, cabeçalho, inventário, vínculos, habilidades, perfil, forja, registros e recursos Figma executados em Godot 4.8. Aprovação visual em Godot 4.7.2 e Android pendente. Sem migração de saves. O pacote de aplicação distribui os PNGs e metadados de importação.

## 2026-12-23 — Proporções da Aventura

### Corrigido
- Ajustados recuos, raios, espaçamentos e tamanhos de ícones do HUD e do shell global.
- Corrigido o SVG da varinha e aproximados os gradientes dos controles às cores CSS do Stitch.

### Validação e pendências
- Renderização OpenGL e testes focados do HUD e shell. Aprovação visual do usuário pendente. Sem mudanças em combate ou saves.


## 2026-12-23 — Aventura em cena nativa

### Adicionado
- Cena de HUD com containers, botões, labels e barras nativas e tema reutilizável.

### Alterado
- Aventura conecta os controles nativos ao combate existente e respeita os recuos da Safe Area. Cabeçalho e navegação continuam globais no shell.

### Corrigido
- Alinhamento das ações e distribuição das habilidades por containers. Controles legados ficam ocultos na Aventura.

### Validação e pendências
- Renderização OpenGL local e testes focados de HUD, ações e navegação. Aprovação visual e Android físico pendentes. Sem migração de saves.


## 2026-12-23 — Renderização dos componentes do Stitch

### Adicionado
- Texturas transparentes renderizadas do CSS e SVG originais e gerador reproduzível em `tools/stitch`.

### Alterado
- Aventura e shell global usam as texturas do Stitch para superfícies, botões e barras. Textos e estados permanecem dinâmicos.

### Corrigido
- Dimensões e alinhamento dos painéis, espaçamento e faixa de caminhada.

### Validação e pendências
- Testes focados de Aventura, controles e navegação e renderização OpenGL local. Android físico não validado. Sem alterações nos saves.

## 2026-12-23 — Finalização visual da Aventura

### Alterado
- Cabeçalho e navegação globais com a mesma apresentação em todas as rotas do shell.
- Tipografia Baloo 2 e JetBrains Mono, ícones Material Symbols e superfícies com gradientes baseados no Stitch.

### Corrigido
- Alinhamento dos controles da fase, legendas e ícones das habilidades, atalhos e cartões de vida.
- Preservação da geometria do shell ao alternar entre telas.

### Validação e pendências
- Testes focados de Aventura, controles, navegação e cabeçalho em Godot 4.8. Renderização OpenGL conferida localmente.
- Android físico e aprovação visual do usuário seguem fora desta validação. Sem migração de saves ou mudanças nas regras de combate.

## 2026-12-23 — Componentes ilustrados compartilhados

### Alterado
- Moldura baseada no SVG do Stitch e botões com cores e gradientes da tela de referência.
- Cabeçalho e navegação ilustrados aplicados às rotas principais.

### Validação e pendências
- Verificações focadas de controles, navegação e cabeçalho em Godot headless e renderização OpenGL local. Comparação visual final e Android físico pendentes.


## 2026-12-23 — Revisão visual da Aventura

### Adicionado
- Moldura, ícones SVG e barras separados para a apresentação ilustrada.

### Corrigido
- Alinhamento do cabeçalho e da fase, ordem dos cartões, espaços vazios de habilidades e restauração visual ao navegar.
- Fundo suavizado e faixa de caminhada ajustada para reduzir sobreposição com os cartões.

### Validação e pendências
- Testes focados de Aventura, controles, navegação e cabeçalho executados em Godot headless. Renderização OpenGL local conferida.
- Aprovação visual do usuário e Android físico pendentes. Sem migração de saves ou alteração das regras de combate.

## 2026-12-23 — Aventura ilustrada

### Adicionado
- Camada visual da Aventura com fundo ilustrado, painéis simplificados e navegação adaptada ao layout do Stitch.

### Alterado
- Cabeçalho, recursos, controles de fase, cartões de vida e habilidades usam a composição ilustrada.
- O chão continua no loop existente. A floresta ilustrada fica fixa atrás da cena.
- O estilo compartilhado das outras telas é restaurado ao sair da Aventura.

### Validação e pendências
- Testes focados de navegação e controles executados em Godot headless.
- Comparação visual em janela e validação em Android permanecem pendentes. Sem alterações em saves ou regras de combate.

## 2026-12-20 — Fechamento da auditoria funcional

### Corrigido
- Integradas transações de vitória, baú, forja, heróis e vínculos com recuperação de estados e recibos idempotentes.
- Eventos de coleção repetidos são reconhecidos sem duplicação.

### Adicionado
- Testes de encerramento forçado em processos isolados e sondas gráficas prolongadas.

### Validação e pendências
- Regressão 105/105, 29/29 interrupções de gameplay/journal e 1/1 troca de conta aprovadas.
- Medições gráficas de 5, 15 e 30 minutos concluídas. Crescimento de objetos segue sem causa demonstrada.
- Validação humana e Android físico permanecem pendentes. Sem alteração de assets, estética ou balanceamento.

## 2026-12-20 — Transação de recompensa e validação ampliada

### Corrigido
- Registro de conquistas de inimigos incluído na transação da recompensa; falha do perfil provoca rollback.

### Alterado
- Sonda registra timers, conexões, tweens e escritas atômicas.

### Validação e pendências
- Regressão 105/105. Sonda headless e OpenGL executada com dados isolados.
- Atomicidade integral de produtores secundários e validação humana do primeiro acesso permanecem pendentes.

## 2026-12-20 — Recuperação de eventos e medição

### Alterado
- Fila de reenvio persistida por conta e incluída nos snapshots.
- Teste de armazenamento atualizado para os domínios atuais.

### Adicionado
- Teste de recuperação da fila e sonda headless de navegação e recursos.

### Validação e pendências
- Testes focados de eventos, persistência, contas, passivas, talentos, recompensas e tutorial passaram.
- Atomicidade entre todos os produtores e a fila, medição gráfica e validação humana de primeiro acesso permanecem pendentes.
- Nenhum asset removido sem comprovação de equivalência de referências.


## 2026-12-20 — Auditoria geral de qualidade

### Adicionado
- Relatório de diagnóstico e backlog priorizado em `docs/AUDITS/`, com evidências, critérios de aceitação e limites da análise.
- Revisão de UX focada em operação, clareza e navegação. Qualidade estética da UI fora do escopo.

### Validação e pendências
- Auditoria estática. A regressão histórica 104/104 não foi repetida.
- Riscos de performance e hipóteses de UX aguardam medição ou validação manual. Android físico permanece pendente.
- Sem alterações de gameplay, assets, saves ou balanceamento. Backlog aguarda aprovação.

## 2026-12-20 — Integração da autenticação na dev

### Alterado
- Integrada a autenticação aprovada, incluindo gerenciamento local de conta.
- Removidas apenas linhas vazias finais em dois scripts durante a integração.

### Validação e pendências
- Godot 4.7.2: regressão completa 104/104, sem falhas ou timeouts.
- Persistência entre quatro processos, troca A/B/A e gerenciamento de conta aprovados em fixtures isoladas.
- Aprovação visual manual registrada anteriormente. Android físico permanece pendente.


## 2026-12-20 — Aprovação do gerenciamento de conta

### Validação e pendências
- Validação manual da interface e dos fluxos locais aprovada pelo usuário.
- Android físico continua pendente. Backend real, OAuth e nuvem permanecem fora do escopo.
- Nenhuma alteração funcional nesta consolidação.


## 2026-12-18 — Gerenciamento de conta local

### Adicionado
- Tela Royal Esmeralda em Configurações para consultar identidade e ações disponíveis.
  Visitantes podem vincular o mesmo ID; contas com senha podem alterá-la,
  solicitar recuperação simulada, trocar sessão ou excluir a conta.
- Exclusão local com confirmação explícita, journal de recuperação e limpeza
  restrita ao diretório da conta selecionada. Testes de integração e recuperação
  de exclusão, além de duas capturas reais do Godot.

### Alterado
- A saída e a troca salvam o progresso antes de retornar ao login.
  Visitantes devem vincular a conta antes de sair. Conflitos de e-mail
  preservam ambas as contas sem transferir progresso.
- Removido o encerramento de sessão duplicado do ViewModel de configurações.
  O gerenciamento usa AuthBootstrap e o MockAuthProvider existentes.

### Corrigido
- A composição de serviços verifica a validade de nós antes de testar seu tipo
  durante a recriação dos gerenciadores.
- Vincular um visitante não regrava desnecessariamente o ID da sessão.

### Validação e pendências
- Regressão completa com 103 scripts, zero falhas e zero timeouts.
  Após a limpeza localizada do ViewModel, seu teste e a integração de conta
  passaram novamente. Teste adicional de armazenamento e recuperação de
  exclusão aprovado. Fixtures de reinício em quatro processos e troca A/B/A
  gráfica e headless aprovadas.
- Godot 4.7.2 gráfico capturou a visão geral e o formulário de senha em
  `docs/screenshots/account-management/`. Aprovação visual e Android físico pendentes.
- Autenticação isolada continua opt-in no debug com `-- --auth-scoped-dev`.
  Recuperação não envia e-mail nem altera senha. Backend, OAuth e nuvem fora do escopo.

## 2026-12-18 — Microanimações da autenticação

### Alterado
- A autenticação reutiliza `PressFeedback` e a política de tweens de
  `ModernDesign`. O botão nativo conserva seu retângulo de entrada;
  somente a composição visual escala (1,015 no hover, 0,97 na pressão).
- Hover de 150 ms, pressão de 80 ms e dissipação em 180 ms. Abas não
  escalam e preservam a seleção iluminada. Links, modais e visibilidade de
  senha também recebem feedback.
- Shader CanvasItem sobre a textura da moldura, abaixo dos textos e ícones:
  brilho superior dourado, iluminação esmeralda, pulso radial de 350 ms
  na coordenada local e reflexo único de 450 ms nas ações principais.
  Efeitos temporários cancelam tweens anteriores e respeitam o alfa.
- `press_feedback.gd` aceita duração e retorno elástico opcionais,
  preservando os valores anteriores dos consumidores existentes.

### Validação e pendências
- Godot 4.7.2 gráfico: eventos de mouse pelo viewport confirmaram escala
  1,015, pressão 0,97, origem radial (0,27; 0,55) e retorno a 1,0
  ao soltar fora do botão. Capturas de login, hover, pressão, cadastro e foco.
  Toque emulado confirmou escala 0,97, origem (0,72; 0,34), ausência de
  hover e restauração imediata no cancelamento, sem ativação residual.
- `test_auth_ui_preview.gd`, `test_equipment_finish.gd` e
  `test_login_view_model.gd`: zero falhas. Cobertura de toque emulado,
  cancelamento, foco, botão desabilitado e área de clique fixa.
- Aprovação manual das microanimações confirmada pelo usuário em 18/12/2026.
  Teste em dispositivo Android físico permanece pendente.
  Assets em uso, layout, regras e saves preservados.

### Removido
- Arquivados fora do projeto os instaladores de prévias de autenticação,
  seus manifestos e instruções antigos, a imagem conceitual não consumida
  pelo jogo, e as sete peças antigas sem referências em `ui/emerald/auth/`
  (close_button, diamond_button, eye_on/off, ornament_left/center/right)
  com seus metadados de importação. Os ícones nativos em uso permanecem.
- O manifesto vigente descreve somente os nove PNGs finais, mantendo
  primary_button e emerald_gem disponíveis no Design System.

## 2026-12-16 — Integração final dos assets de autenticação

### Alterado
- Login e cadastro usam `primary_button_simple.png`, a mesma `tab.png` nas
  duas abas, `field.png`, `social_button.png` para ambos os provedores,
  `guest_button.png`, `secondary_button.png` e as pontas de `divider.png`.
- Brilho localizado na parte superior para seleção, foco, hover e
  pressionamento. O shader preserva o canal alfa e as dimensões das molduras.
- O botão ornamentado e o cristal independente seguem disponíveis no Design
  System. Cenário, logotipo, ícones existentes e fluxos de autenticação foram
  preservados.

### Removido
- `field_normal.png`, `field_focused.png`, `tab_active.png`,
  `tab_inactive.png`, `social_green.png`, `social_blue.png` e seus
  metadados de importação. As molduras PNG e SVG anteriores já removidas no
  lote anterior continuam fora da implementação.

### Validação e pendências
- Capturas gráficas de login e cadastro revisadas no Godot 4.7.2.
- Testes da prévia, ViewModel, autenticação e recuperação aprovados. A
  aprovação visual permanece pendente.

## 2026-12-16 — Assets Emerald da autenticação

### Adicionado
- Molduras fornecidas em `ui/emerald/auth/` para botões, abas e campos.

### Alterado
- Login e registro usam os PNGs fornecidos com texto, ícones e entradas nativas.
- Os campos usam NinePatchRect para preservar os chanfros. O foco ilumina a
  mesma moldura, pois a imagem de foco do pacote tem geometria diferente.

### Removido
- Seis molduras PNG anteriores e seis SVGs da tentativa local, com seus
  metadados de importação. Cenário e ícones em uso foram preservados.

### Validação e pendências
- Capturas de login e registro renderizadas no Godot 4.7.2 para revisão visual.
  Os ornamentos seguem as variantes fornecidas no pacote. Aprovação visual
  pendente.
- Importação e testes de prévia da interface, ViewModel de login, autenticação
  local e recuperação aprovados com dados isolados.

Formato a partir de 15/12/2026: Adicionado, Alterado, Removido, Corrigido, Validação e pendências. Entradas retrospectivas abaixo registram o trabalho recente na branch `feature/balance-lab-v2`; não equivalem a uma release aprovada.

## 2026-12-16 — Saneamento gráfico (lote 8: consolidação final)

### Alterado
- 12 referências diretas em seis consumidores (`Equipment.tscn`, `scenes/map/Map.tscn`, `scripts/map/map_controller.gd`, `scripts/ui/heroes_controller.gd`, `scripts/ui/inventory_visual_feedback.gd`, `scripts/ui/missions_view.gd`) redirecionadas aos SVGs canônicos; UIDs canônicos mantidos. Carregamentos dinâmicos de ícones de talentos, biomas, capítulos, fases e variantes do inventário revisados e preservados.
- Limite de dez consultas ao GitHub por grupo de leitura adotado para este saneamento e registrado em AGENTS.md.

### Removido
- 94 SVGs redundantes (incluindo duas cópias idênticas de marcador bloqueado no export) e 92 metadados .import, total de 186 arquivos e 152510 bytes nesta etapa.
- Resultado acumulado: 356 imagens redundantes e 197 metadados excluídos (553 arquivos; 450099 bytes), mantendo os 498 conteúdos gráficos distintos.

### Validação e pendências
- Mapeamento de 69 grupos por SHA e comparação de parâmetros e cabeçalhos de importação normalizados dos grupos importados; cruzamento de todos os 348 arquivos de código/cenas/Resources/configurações/dados/testes/ferramentas com os 94 caminhos e UIDs removidos neste lote. Nenhuma referência UID retirada encontrada nesse conjunto. Verificação estática das referências corrigidas e da presença de cada canônico na árvore Git. A validação em execução no Godot e a revisão de imagens únicas obsoletas permanecem pendentes. Não foram removidos scripts, fontes, cenas, saves ou dados de gameplay.

- Pós-publicação: os 348 consumidores foram conferidos contra todos os 356 caminhos gráficos removidos e os 197 UIDs retirados, sem referências textuais residuais. Nenhum .import correspondente às imagens removidas permaneceu. Oito caminhos de sprites/parallax não versionados já estavam ausentes na base anterior; os nove consumidores que os citam estão byte a byte inalterados. A ausência é preexistente e a presença local desses assets não foi confirmada. Validação dinâmica e Godot pendentes.

## 2026-12-16 — Saneamento gráfico (lote 7: painéis e retratos de interface)

### Alterado
- 16 referências diretas nas cenas de inventário/mapa, inventory_visual_feedback.gd e asset_map.json redirecionadas para ui/; corrigido o carregamento dinâmico dos três estados de retrato em map_controller.gd.

### Removido
- 43 SVGs duplicados e 43 arquivos .import (67244 bytes).

### Validação e pendências
- 56 importações comparadas, parâmetros equivalentes. Inspeção direcionada de 30 consumidores em lotes de até dez consultas; nenhum UID retirado identificado no conjunto. Chaves Figma do asset_map e IDs de cenas preservados. Restam 94 duplicatas gráficas. Auditoria global e Godot pendentes; sem alteração intencional de arte, gameplay ou saves.

## 2026-12-16 — Saneamento gráfico (lote 6: cabeçalho)

### Alterado
- 12 referências em Equipment.tscn, scenes/map/Map.tscn e scripts/ui/inventory_visual_feedback.gd passam a usar os seis SVGs canônicos de cabeçalho em ui/.

### Removido
- 23 SVGs duplicados e 23 metadados .import (33414 bytes).

### Validação e pendências
- 29 importações comparadas, parâmetros equivalentes. Inspeção de 20 consumidores em grupos de até dez consultas; nenhum UID retirado encontrado no conjunto. Caminhos dinâmicos de capítulos e retratos do mapa preservados. Restam 137 duplicatas gráficas; auditoria global e Godot pendentes. Sem alteração intencional de arte, gameplay ou saves.

## 2026-12-16 — Saneamento gráfico (lote 5: fundo e emblema)

### Alterado
- Duas referências de cena redirecionadas ao fundo compartilhado backgrounds/heroes_screen.svg; mantido branding/forest_emblem.svg como canônico.

### Removido
- Seis SVGs duplicados e seis arquivos .import (9663 bytes).

### Validação e pendências
- Oito importações comparadas, parâmetros e cabeçalhos normalizados iguais. Inspeção direcionada de 20 consumidores em lotes de até dez consultas. Restam 160 duplicatas gráficas. Auditoria global e Godot pendentes; sem alteração intencional de arte, gameplay ou saves.

## 2026-12-16 — Saneamento gráfico (lote 4: navegação)

### Alterado
- Dez referências em Equipment.tscn e scenes/map/Map.tscn redirecionadas aos cinco SVGs em navigation/, sem alterar layout ou UIDs canônicos.

### Removido
- Vinte SVGs duplicados e vinte arquivos .import (32895 bytes).

### Validação e pendências
- 25 importações comparadas, parâmetros e cabeçalhos normalizados iguais. Inspeção direcionada de 17 consumidores; nenhum UID retirado ou caminho dinâmico de navegação encontrado nesse conjunto. Restam 166 duplicatas gráficas. Auditoria integral e Godot pendentes; saves e gameplay preservados.

## 2026-12-16 — Saneamento gráfico (lote 3: cristais e experiência)

### Alterado
- Quatro referências em Equipment.tscn e scenes/map/Map.tscn redirecionadas a resources/icon_crystal.svg e resources/icon_experience.svg, preservando seus UIDs canônicos.

### Removido
- Oito SVGs duplicados e oito metadados .import correspondentes (11612 bytes).

### Validação e pendências
- Dez importações comparadas: mesmos parâmetros e cabeçalhos normalizados; diferenças de UID e caminhos. Inspeção direcionada de 16 consumidores prioritários; nenhuma referência UID removida encontrada nesse conjunto. Restam 186 duplicatas gráficas. Auditoria global e Godot pendentes; sem mudança intencional de gameplay, arte ou saves.

## 2026-12-16 — Saneamento gráfico (lote 2: moedas)

### Alterado
- Equipment.tscn e scenes/map/Map.tscn referenciam resources/icon_gold.svg; mantido o UID canônico uid://ckhrmy2r5i24c.

### Removido
- Cinco cópias SVG idênticas do ícone de ouro e seus cinco metadados .import (7947 bytes).

### Validação e pendências
- Seis importações comparadas: parâmetros iguais, diferenças apenas de UID e caminhos. Busca direcionada em 15 consumidores prioritários; duas referências diretas corrigidas, sem UID removido encontrado nesse conjunto. Auditoria global e teste Godot ainda pendentes. 194 duplicatas gráficas restantes. Nenhuma alteração intencional no visual, gameplay ou saves.

## 2026-12-16 — Saneamento gráfico (lote 1)

### Removido
- 157 imagens redundantes do diretório de exportação Figma, 134814 bytes de conteúdo versionado. Cada imagem tem uma cópia de SHA idêntico fora desse diretório. ZIP original mantido como referência histórica. Não foram removidas imagens exclusivas nem metadados de importação ativos.

### Alterado
- Inventário de caminhos substitutos registrado em ASSETS_AND_RESOURCES.md. Os 17 consumidores prioritários consultados não referenciam o diretório de exportação; referências ativas existentes permanecem intactas.

### Validação e pendências
- Comparação de SHA da árvore Git e inspeção dos 17 consumidores prioritários. Auditoria integral de consumidores e carregamentos dinâmicos ainda pendente; Godot não executado. Permanecem 199 cópias gráficas redundantes fora deste lote. Sem mudança intencional de gameplay ou saves.

## 2026-12-15 — Saneamento de código legado

### Removido
- `skill_tree_ui/skill_tree_preview.gd`, `skill_tree_interactions.gd` e `royal_atlas_palette.gd`: apresentação/interações da árvore ramificada substituída por skill_progression.gd; removidos os UIDs órfãos versionados correspondentes.
- `skill_tree_ui/figma/arvore-*.json` (12 layouts) e `atlas-topology.json`: dados exclusivos do atlas retirado.
- `scripts/combat/combat_session.gd` e seu UID: armazenamento temporário sem consumidores; GameManager permanece responsável pelo combate.
- `scripts/combat/slime_animation.gd`: animador específico substituído por enemy_sprite_animation.gd.
- Total: 21 arquivos e 9094291 bytes de fontes versionadas excluídos. Sem remoção de cenas ativas, saves ou arte compartilhada.

### Corrigido
- Testes da interface de talentos e integração de campanha agora usam a progressão vertical, em vez de procurar Interactions, zoom, topologia e estados exportados.
- Testes de investimento, ranks, seis ativas e sustain alinhados aos requisitos de nível e à retirada de modificadores; adicionada fixture compartilhada da UI.
- Documentação do atlas anterior marcada como histórica e referências técnicas atualizadas.

### Validação e pendências
- Busca direcionada por caminhos, métodos e referências nos 262 arquivos de código/cenas/scripts de ferramentas e 66 Resources/shaders da base. Encontrados consumidores ativos de scene_navigation.gd, hero_progress_view.gd, fontes e ícones Figma; preservados. Não é auditoria de todos os assets binários/locais nem de toda dependência dinâmica possível.
- Não foi executado Godot ou a suíte de regressão neste ambiente; executar localmente antes de integrar. Sem alteração intencional de gameplay, balanceamento ou identidade visual. Migrações, definições de talentos legadas, IDs e simuladores preservados.

## 2026-12-15 — Progressão de talentos e acabamento Emerald Royal

### Adicionado
- Tela nativa `skill_tree_ui/skill_progression.gd`: grupos por nível, duas colunas passivas, uma ativa, dois slots equipáveis, painel de detalhes, investimento, reset e modo automático/manual.
- Molduras Royal próprias para talentos passivos/ativos e marcadores de nível; integração de PNGs recortados da referência aprovada em `ui/emerald/talent_reference/` com fallback para SVG. Pacote visual distribuído separadamente; não presumir que os PNGs estejam versionados.
- Progressão por nível de 1 a 100, 22 passivas e seis ativas por herói.

### Alterado
- Sete passivas (force, vigor, armor, edge, breath, balance, energy) passam de cinco para dez ranks. Mantidos IDs legados e fórmulas por rank, com valores provisórios.
- Carregamento preserva ranks válidos dos talentos mantidos dentro do orçamento de pontos, mesmo acima do nível de desbloqueio atual; habilidades avançadas aprendidas permanecem disponíveis.
- A apresentação antiga foi substituída na cena `skill_tree_preview.tscn` sem apagar os scripts/exportações legados.

### Removido
- Pré-requisitos entre nós para novos investimentos; substituídos por requisitos de nível.
- Doze modificadores deixam de ser investíveis e são descartados no carregamento: brutal-force, double, bleed, long-bleed, area, stun, quick, break, bastion-strength, bastion-duration, roots-power, roots-quick. Pontos retornam ao orçamento; definições e consumidores legados ainda existem no código. Não confundir com exclusão física.

### Corrigido
- Refinamentos iterativos de espaçamento, legibilidade, separação visual entre passivas/ativas e estados bloqueados.
- A tela passou de botões de texto a ícones, depois a molduras Royal e arte recortada.

### Validação e pendências
- Usuário abriu a tela no Godot e enviou capturas; última versão ainda apresenta resíduos de recorte, marcadores com fundo quadrado, diferenças de tipografia, retrato e composição. Fidelidade visual não aprovada como final.
- Testes antigos da árvore e simulador Python precisam revisão. Três ativas iniciais ainda são gratuitas e equipáveis desde o início pela regra legada, apesar das linhas de nível 1/10/20; resolver antes de considerar o desbloqueio consistente.
- Commits de referência: ed31ea8, 0799b06, 3ce2dcd, 12633d6, 1f24f43, cec9a4a, c8a9983.

## 2026-12-14 a 15 — Floresta Esmeralda e mecânicas dos inimigos

### Adicionado
- Variantes verde/vermelha do cogumelo, Espírito Silvestre, Raiz Errante, Treant Ancestral e apresentação do Colosso Esmeralda, mantendo o ID emerald_guardian.
- Controlador compartilhado de atlas de inimigos, suporte a células largas, flutuação do espírito, apresentação de morte por fade e HUD de HP exclusivo do chefe.
- Regeneração do cogumelo verde (0,8% do HP escalado por segundo); Esporos venenosos do vermelho (a cada três ataques, recarga 6 s, chance 65%, duração 3 s, potência por tick de 12% do ataque escalado); efeito periódico poison com resistência elemental.
- Colosso: fase defensiva aos 65% de HP (+15% multiplicador de defesa), fase ofensiva aos 30% (+15% multiplicador de ataque e defesa normal).

### Alterado
- Composição da Floresta com novas criaturas; Treant no encontro final de 1-8 e 1-9. Fase 10 com encontro único de chefe.
- Parallax de floresta e folhas, chão e apresentação de aproximação; sprites do chefe substituídos por perfil lateral esquerdo, com escala e posicionamento ajustados. Assets de personagens distribuídos por pacotes separados em parte das entregas.
- Padrão artístico: sprites de personagens e monstros não devem incorporar VFX; efeitos serão separados e sincronizados pelo motor.

### Removido
- Retirada visual dos inimigos derrotados ao encerrar a onda, substituída por fade; nomes flutuantes de inimigos comuns removidos da apresentação.
- Efeitos incorporados aos novos sprites deixam de ser requisito artístico; assets antigos não foram auditados integralmente.

### Corrigido
- Aproximação antecipada dos monstros antes da caminhada dos heróis; replay de fase deve avançar para a fase seguinte à efetivamente concluída, não para a fronteira de progresso.
- Enquadramento e aproximação melee do Colosso, incluindo alinhamento em uma mesma linha de chão e distância adicional.

### Validação e pendências
- Usuário validou visualmente etapas intermediárias e a correção de avanço de replay. Não há registro de suíte Godot executada para todo este lote; mecânicas de veneno, regeneração e fases do chefe exigem regressão.
- Simulador independente ainda não incorpora essas mudanças; balanceamento permanece pausado. VFX elaborados e áudio adiados.
- Commits de referência: 07a58b3, 3e957f9, 8638ac1, 7f3c595, 89f0757, f87ed5a.

## 2026-12-15 — Governança documental

### Adicionado
- Regra permanente de atualização do changelog e documentação afetada em AGENTS.md, com categorias explícitas e validação honesta.

### Corrigido
- Registros desatualizados de design, progressão, talentos, inimigos, identidade visual e prioridades; histórico preservado quando pertinente.

### Validação e pendências
- Revisão documental baseada nos arquivos da branch e nas capturas/relatos do usuário. Sem alterações de gameplay, testes Godot ou simulações nesta tarefa. Auditoria integral de todos os documentos históricos ainda não realizada.


## 2026-12-13 — Etapa 5: conteúdo extensível de inimigos e Bestiário
- Catálogos data-driven de inimigos, habilidades, recompensas, encontros, fases de chefe e regiões usando Resources; instâncias continuam sendo `CombatantData`.
- `CombatBalance` continua como fallback da campanha e as composições atuais foram comparadas sem divergências. Elite e encontro de exemplo permanecem fora da campanha pública.
- Habilidades/telegraph e componentes de escudo, imunidade e fase de chefe são acionados pelo motor existente; dados dos quatro chefes preservados.
- Bestiário integrado como overlay do Perfil, sem nova aba; descoberta e derrota persistem, com derrota integrada à transação do RewardManager.
- Godot 4.7.2: 46 checks de conteúdo e regressões focadas de recompensas, campanha, perfil, configurações, tutorial e shell passaram; importação e boot headless passaram.

## 2026-12-09 — Diagnóstico de ataques em combate
- Avisos explícitos para atlas de ataque ausente, não importado ou incompatível; caminhada válida preservada.
- Recuperação visual mantém o intervalo da unidade quando o timer não está disponível, sem alterar dano ou cadência.
- Teste de integração com a cena real, timers e eventos de ataque de Maeron e Dastan. Validação local pendente.

## 2026-12-09 — Ataque de Dastan
- Ataque básico de 16 quadros, sem loop, alinhado à caminhada existente; atlas WebP em pacote separado.
- Impacto visual configurável por herói, sincronizado ao primeiro corte de Dastan; segundo corte apenas visual, sem alteração de dano ou velocidade.
- Fallback para idle quando o atlas não estiver instalado; demais heróis preservados. Teste focal ampliado, execução local pendente.

## 2026-12-09 — Integração visual de Dastan
- Dastan substitui Niko, mantendo ID legado e atributos; classe visível Assassino.
- Caminhada original de 13 quadros, células nativas de 314 px, 12 FPS; três células vazias ignoradas.
- Retrato e atlas distribuídos em pacote separado; ataque provisório e equipe inicial preservados.
- Teste focal ampliado; execução local pendente.

## 2026-12-08 — Encerramento da modernização e limpeza técnica
- Etapa 1 validada manualmente pelo usuário (8/8 verificações).
- Centralização inicial do Design System em `modern_design.gd`; UI aprovada congelada por decisão do usuário.
- Remoção da cena de inventário expandido, dos dois controladores antigos e dos dados demonstrativos, incluindo UIDs associados.
- Documentação atualizada; referências visuais preservadas. Testes Godot e Android após a limpeza ainda pendentes.

## 2026-12-03 — Ajustes visuais da Aventura e Equipamentos

- Botão MAPA usa o fundo largo, ícone dobrado e seta da revisão local, com `296 × 120` e posição inferior direita.
- PAUSE e REPETIR mantêm suas dimensões e microanimações, agora com fundos e ícones de estado da revisão.
- Oficina cresce para a composição revisada e mostra os seis ícones de equipamento em cartões passivos vazios.
- Referência Figma Make indisponível pelo MCP; a pasta local `BeastBoundAssets/Revisão` forneceu screenshots, HTML/CSS e SVGs usados na implementação.

## 2026-12-03 — Alinhamento dos controles de combate

- PAUSE e REPETIR foram alinhados à linha de EM COMBATE/ENCONTRO, mantendo as dimensões atuais dos botões e da barra.
- Os rótulos PAUSE e REPETIR voltaram a Nunito ExtraBold para corrigir a aparência inclinada, preservando o estilo do projeto.
- O teste da barra agora verifica alinhamento, fonte e permanência do conteúdo dentro do botão REPETIR.

## 2026-12-03 — Feedback visual dos controles de combate

- O componente CombatControlBar passou a destacar de forma persistente a pausa e a repetição ativa, mantendo o ícone de loop visível em ambos os estados.
- Os botões PAUSE e REPETIR agora delegam a microanimação de pressão ao componente, com retorno suave à escala original.
- Adicionado teste dedicado para estados, pressão, soltura, legibilidade e capturas gráficas da barra.
- Corrigida a interação real: PAUSE e REPETIR usam botões nativos independentes; os eventos de mouse/toque não dependem do hit-test manual de `ui_microanimations.gd`.
- Atualizado o teste dedicado para enviar eventos pelo viewport e verificar ações isoladas de pausa e repetição.

## 2026-12-03 — Documentação técnica e funcional

- Adicionada a referência central em `docs/` após inspeção de cenas

## 2026-12-03 — Mapa e progressão da campanha

- Integrada a tela do Figma como scenes/map/Map.tscn, com assets isolados em map_assets/ e tipografia Nunito/Exo 2 existente.
- Criado MapProgression com quatro capítulos, dez fases cada e dificuldade por fase em memória.
- Adicionado botão Mapa na Aventura e rotas de retorno para Aventura, Heróis e Equipamentos.
- GameManager usa ondas configuradas por fase e exige confirmação antes de substituir batalha ativa.
- Adicionados testes de progressão e integração; atualizada a suíte de regressão e a documentação do sistema.

## Validação manual final — 2026-12-08
Etapa 2: 8/8 verificações aprovadas pelo usuário (inicialização, combate, heróis/equipe, habilidades, inventário/drops/descarte, mapa/progressão, shell e aparência). Total das etapas 1 e 2: 16/16. Testes headless e Android ainda não executados. Branch experimental à frente da main, sem divergência da base no momento da comparação. Não promover sem regressão automatizada.

## Etapa 3 — aprovação final (2026-12-08)
Validação manual acumulada: 16/16. Regressão local Windows, Godot 4.7.2 headless, confirmada pelo usuário no commit `1493f991897c91d31722aa9e84eda800dabd71d4`: `Testes: 20; falhas: 0`. Promoção à main autorizada pelo usuário. Modernização visual congelada; próximas alterações focam mecânicas e progressão de habilidades. Validação física e exportação Android continuam pendentes; aprovação headless não equivale a homologação Android.


### Bramor — ataque de escudo
- Integra atlas de ataque de 16 quadros, 1024×1024, com impacto no oitavo quadro e a mesma escala/âncora da caminhada.
- Reutiliza a sincronização de ataque existente, sem alterar combate, movimentação, atributos ou assets dos demais heróis. Pacote binário separado; instalar `characters/bramor/attack.webp`.
- Atualiza testes de atlas e adiciona teste de ataque na Aventura com Maeron e Bramor. Validação no Godot pendente.


### Protótipo de campo de batalha com profundidade
- Aproximação melee global por alcance, com duas faixas de profundidade e recuperação do golpe antes de perseguir outro alvo; Nyrelle e Luma permanecem à distância. Inimigos lado a lado na mesma linha de chão. Atributos e recompensas preservados.
- Parallax de floresta e terreno com deslocamento adicional de câmera durante a aproximação, estabilizado durante ataques; todos os atores acompanham a câmera. Retorno suave à formação.
- Ordenação por posição dos pés, barras compactas em camada independente (herói dianteiro abaixo dos pés, traseiro e inimigos acima), resolução de sobreposição e ocultação fora da tela; inimigos derrotados liberam espaço. Cabeçalho, TabBar e assets preservados.


### Ajuste visual da formação após teste no Godot
- Faixa de chão compartilhada: pés dos heróis a apenas 24 px da linha dos inimigos, em vez de 80 px; dianteiro à direita durante exploração. Melee escalonados horizontalmente por alcance, sem mudar dano por golpe.
- Ambos os painéis de vida acima da cabeça, usando limites estáveis do corpo sem margens transparentes do atlas. Prioriza pequenos ajustes laterais para evitar colisões com outros painéis e corpos. Preserva parallax, ordenação por pés e assets.


### Continuidade da caminhada entre ondas
- Posições, progresso da caminhada e deslocamento acumulado da câmera pertencem ao GameManager. Ao sair do combate, a câmera é rebaseada sem salto visual; os heróis caminham a partir da posição final, e a formação se recompõe pelo avanço do cenário e aproximação da retaguarda.
- O encontro seguinte usa as posições reais ao terminar a caminhada, sem recolocar os heróis na formação inicial. A pausa congela o movimento; reabrir Aventura restaura o progresso global do cenário. Preserva as animações e barras existentes. O intervalo de vitória só é estendido se a recuperação do golpe exigir.


### Serenna — caminhada
- Substitui o visual de Luma por Serenna (Druida), preservando ID legado e atributos. Atlas de caminhada de 16 quadros em 4×4, 12 FPS, resolução nativa e âncora fixa; retrato do primeiro quadro.
- Mantém combate à distância e não adiciona atlas de ataque nem habilidades novas. Assets binários fornecidos separadamente. Teste focal de caminhada na Aventura; execução Godot pendente.
## Etapa 2 — Inventário e Ferreiro (2026-12-12)

- Reserva, expansão provisória, loot automático configurável, comparação/transferência de equipamentos, fabricação e desmontagem integrados ao RewardManager.
- Economia schema v3 com migração de versões anteriores, recibos e transações revertidas se o save falhar.
- 68 scripts Godot headless / 1.961 verificações aprovados; importação e inicialização headless concluídas. Sem Balance Lab/simulações de balanceamento ou Android.

## 2026-12-13 — Etapa 3: experiência idle e persistência
- Adicionados SaveManager com gravação atômica, journal de transações e snapshots recuperáveis, além de checkpoint de ciclo de vida.
- Farm offline conservador baseado em fases concluídas, equipe/configuração compatível e histórico real, com limite de Wilson e cap provisório de oito horas.
- Integrados XP, energia, vínculo e métricas elegíveis de missões; modal de retorno mantém a batalha pausada até resgate idempotente.
- Não gera moedas ou itens porque o resolvedor ativo não os retorna; sem desbloqueios, primeiro-clear, consumo de energia, baús ou gastos offline.
- Godot 4.7.2: 69 scripts `test_*.gd` aprovados, importação e inicialização headless aprovadas. Android visual/touch pendente.

## 2026-12-13 — Etapa 4: experiência do jogador
- Perfil local e progressão de conta com eventos idempotentes; identidade, campanha, estatísticas e tempo integrados ao header e ao overlay de Perfil.
- Configurações persistentes para Master/FPS, backup local validado e restauração transacional com backup prévio.
- Onboarding retomável com personalização opcional de identidade, dicas contextuais e tela Boot com carregamento verificado.
- Recompensas offline passam a usar os catálogos reais de moedas/itens e o roteador existente, sem baús pagos, first-clear ou ações destrutivas.
- Correção do carregamento threaded: dependências GDScript da cena principal não são subcarregadas em paralelo; o boot e o shell inicializam no Godot 4.7.2.
- Testes focados: perfil 31 asserts, configurações 15, tutorial 16, recompensas 28, integração offline, shell e boot aprovados em `APPDATA` isolado. Sem simulação massiva, Android, merge ou push.

## 2026-12-20 — Retenção de animações

### Corrigido
- Callbacks de conclusão não retêm mais o próprio Tween. A identidade é verificada por ID, preservando os efeitos existentes.

### Validação
- Testes focados de ciclo de vida, feedback e navegação aprovados. Combate gráfico de 5 min e navegação/descarregamento de 90 s medidos. Comparação e limites documentados na auditoria.
- Validação Android e experiência manual continuam pendentes.

## 2026-12-20 — Validação final de retenção de Tweens

- Sessões gráficas de 15 e 30 min concluídas. Contagem de objetos estável na faixa amostrada, com recursos constantes; memória estática ainda cresceu gradualmente.
- Regressão de confirmação 106/106 aprovada. Falha intermitente inicial de iluminação na prévia de autenticação passou em três repetições isoladas e na confirmação.
- Auditoria técnica de retenção encerrada. UX manual e Android físico permanecem pendentes.

### Aprovação
- Encerramento da auditoria técnica aprovado. Resultados finais: 106/106 scripts e 30/30 interrupções reais. UX manual e Android físico permanecem pendentes.

# 2026-12-23 — Auditoria focada de rotas e regressões

## Corrigido
- Corrigida a tipagem de `item.definition` no construtor dos cards da página de Inventário (`Resource` para `RefCounted`), removendo o erro de atribuição que se repetia durante a criação dos itens.
- Atualizados os testes do Mapa e da Árvore de Habilidades para validar os controles e os dados da implementação atual, em vez de nós e textos da estrutura anterior.

## Validação e pendências
- 18 testes focados de autenticação, inicialização, navegação, aventura, heróis, inventário, mapa, perfil, configurações, habilidades e modais passaram com perfil de usuário isolado. O teste do Mapa e os dois testes da Árvore de Habilidades foram repetidos após a atualização das expectativas e passaram.
- A execução gráfica abriu Aventura, Heróis, Inventário, Missões e Mapa; o retorno à Aventura preservou o combate. A aba Loja não possui rota implementada e segue pendente.
- Persiste um aviso ambiental do Godot no Windows ao ler o repositório de certificados. Não houve erros de script novos após a correção.

# 2026-12-24 — Correspondência visual com as páginas do Figma

## Referência
- Revisados os frames do arquivo local `D:\Downloads\Untitled.fig`, identificado como o arquivo Beastbound aberto no Figma: Aventura, Configurações, Bestiário, Heróis, Conquistas, Inventário, Objetivos, Missões, Sobre o Jogo, Mapa, Habilidades e Talentos, Forja, Vínculos e Perfil do Jogador.
- Aventura, Heróis, Inventário, Missões e Mapa já usam a camada de composição Figma conectada aos controladores existentes. As alterações desta rodada ficaram limitadas às divergências observadas nas telas auxiliares abaixo.

## Alterado
- Configurações agora usa composição compacta de 390 unidades, cabeçalho e seções roláveis alinhados ao frame, mantendo os controles e operações do `SettingsViewModel`.
- Bestiário usa cabeçalho compacto, filtros e entradas densas; fichas de criaturas descobertas continuam vindo do catálogo e o estado desconhecido não revela dados.
- Conquistas e Objetivos usam títulos e hierarquia compactos, resumo, filtro e cartões alinhados ao padrão dos frames. Os dados e os eventos de progresso permanecem os mesmos.
- Superfícies compactas usam `StyleBoxFlat` com cores derivadas do asset de painel do Figma, evitando compressão incorreta dos 9-slices de 1080 px em controles de 390 px.
- Removido do Perfil o aviso visual de diagnóstico de assets ausentes que cobria o subtítulo; a informação de diagnóstico continua no log de depuração.

## Corrigido
- Capturas gráficas revelaram cantos e molduras comprimidos em Configurações e Bestiário quando os assets 9-slice eram reduzidos ao frame compacto. Os componentes afetados passaram a usar superfícies nativas arredondadas nessa escala.
- O botão de fechar do Bestiário agora usa o ícone Figma como filho nativo de 16 px, centralizado na área de toque, sem ampliar o X além do frame.

## Validação e pendências
- Godot 4.7.2, renderer Compatibility em RTX 2060: capturas gráficas reais de Configurações, Bestiário, Conquistas e Objetivos salvas em `%TEMP%\BeastboundFigmaCaptures\` (`settings.png`, `bestiary.png`, `achievements.png`, `objectives.png`). A área capturada foi 390 × 693, correspondente à escala vertical do viewport 1080 × 1920.
- Testes finais focados aprovados: `test_player_settings.gd` (0 falhas), `test_stage6_ui_loading.gd` (41 verificações, 0 falhas), `test_player_profile.gd` (48 asserções, 0 falhas), `test_figma_pages.gd`, `test_figma_screen_assets.gd`, `test_map_integration.gd`, `test_skill_tree_preview.gd` e `test_skill_detail_scroll.gd` (todos com código de saída 0).
- A importação anterior e as validações gráficas registraram o aviso ambiental do Windows `Failed to read the root certificate store`; os testes focados terminaram com código 0. O teste de perfil também emite o erro de parsing esperado ao exercitar recuperação de save corrompido.
- A captura do Bestiário usa um perfil sem descobertas e mostra corretamente entradas desconhecidas. Validação visual em Android físico permanece pendente.
- O frame “Sobre o Jogo” foi encontrado na referência, mas não há rota dedicada conectada no shell atual; sua implementação não foi inventada nesta auditoria. Forja e Vínculos continuam como fluxos existentes do jogo, e os frames correspondentes devem ser revisados dentro desses fluxos.

