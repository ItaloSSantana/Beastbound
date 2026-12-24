# Testes automatizados

## Revisão visual de telas — 24/12/2026

Fonte de referência: arquivo Beastbound `D:\Downloads\Untitled.fig`, com os frames listados no changelog. A camada `FigmaPage` mascara a apresentação e bloqueia a entrada da cena legada nas rotas Aventura/Heróis/Inventário/Missões/Mapa; os controladores continuam ativos como fonte de dados e comandos.

Foram capturadas em execução gráfica (Godot 4.7.2, renderer Compatibility, 390 × 693) Configurações, Bestiário, Conquistas e Objetivos. Capturas: `%TEMP%\BeastboundFigmaCaptures\settings.png`, `bestiary.png`, `achievements.png` e `objectives.png`. O script temporário de captura foi removido após uso.

Após as mudanças visuais, passaram: `test_player_settings.gd` (0 falhas), `test_stage6_ui_loading.gd` (41 verificações/0 falhas), `test_player_profile.gd` (48 asserções/0 falhas), `test_figma_pages.gd`, `test_figma_screen_assets.gd`, `test_map_integration.gd`, `test_skill_tree_preview.gd` e `test_skill_detail_scroll.gd` (código de saída 0). O Perfil inclui uma asserção para garantir que a etiqueta de diagnóstico não cubra a interface. `test_player_profile.gd` registra um erro de parse intencional no cenário de recuperação de save corrompido.

O Bestiário foi capturado com perfil sem descobertas; assim, a imagem mostra entradas desconhecidas válidas, não fichas descobertas. Não foi feita validação física em Android. O Windows/Godot pode emitir `Failed to read the root certificate store`; esse aviso ambiental não alterou o código de saída dos testes acima.

## Auditoria de interface — 23/12/2026

Na verificação focada de telas, `figma_game_page.gd` tinha uma anotação `Resource` para `item.definition`, cujo tipo concreto é `RefCounted`. A criação dos cards do Inventário emitia esse erro repetidamente. A anotação foi corrigida para `RefCounted`.

Os testes de Mapa e Árvore de Habilidades foram alinhados à estrutura atual: o Mapa é um `Button` chamado `Map` no HUD nativo; a tela de Habilidades tem 11 linhas geradas, dois botões no host de slots e um botão `Back` nomeado; a descrição deve ser comparada ao efeito retornado pelo catálogo. Isso removeu expectativas de estrutura/texto de uma implementação anterior sem reduzir a cobertura funcional.

Os 18 testes focados abaixo passaram, contando a repetição dos três afetados após alinhar as expectativas: `test_auth_ui_preview.gd`, `test_boot_screen.gd`, `test_illustrated_adventure.gd`, `test_modern_navigation_regression.gd`, `test_global_header.gd`, `test_figma_pages.gd`, `test_inventory_integration.gd`, `test_equipment_ui.gd`, `test_equipment_transfer_modal.gd`, `test_map_integration.gd`, `test_campaign_ui_integration.gd`, `test_player_profile.gd`, `test_player_settings.gd`, `test_stage6_ui_loading.gd`, `test_auto_loot_config_ui.gd`, `test_hero_details_modal.gd`, `test_skill_tree_preview.gd` e `test_skill_detail_scroll.gd`. Todos usaram `APPDATA` temporário. O Windows ainda registra um aviso ambiental sobre leitura do root certificate store; o teste de perfil também registra intencionalmente a preservação de um arquivo corrompido.

Na execução gráfica da cena principal, foram abertas Aventura, Heróis, Inventário e Missões; o Mapa abriu e retornou à Aventura mantendo o combate. A aba Loja não possui rota de tela implementada e permanece como funcionalidade pendente, não como falha de carregamento.

Os scripts em `tests/` são testes direcionados do projeto. Para executar um, use Godot 4.7.2 e o comando indicado abaixo a partir da raiz do projeto. A integração do Inventário usa `test_inventory_integration.gd` para validar a tela oficial `Equipment.tscn`, drops, pilhas, filtros, seleção, bloqueios, confirmação de descarte e navegação repetida. A cena expandida antiga foi removida; o teste permanece direcionado ao inventário oficial.

## Testes existentes

| Script | Escopo indicado pelo teste |
| --- | --- |
| `test_global_combat.gd` | Estado global do combate, drops e continuidade ao trocar para a tela oficial de Inventário. |
| `test_map_integration.gd` | Integração entre Mapa, Aventura, batalha ativa e progressão. |
| `test_map_progression.gd` | Catálogo e estado de capítulos/fases/dificuldade, incluindo progresso salvo. |
| `test_rewards.gd` / `test_rewards_integration.gd` | Cálculo e integração das recompensas. |
| `test_inventory_integration.gd` | Drops, armazenamento, apresentação, ações e rotas da tela oficial de Inventário. |
| `test_equipment_finish.gd` | Inventário oficial, itens reais, seleção, navegação e microanimações; confirma que Equipar permanece desativado. A antiga grade compacta e seus dados demonstrativos deixaram de integrar a tela oficial. |
| `test_combat_control_bar_feedback.gd` | Estados e feedback de PAUSE/REPETIR/MAPA. |
| `test_difficulty_progression.gd` | Três campanhas isoladas, marcos, migração, conclusão, fila persistente de eventos e resgates inéditos. |
| `test_hero_recruitment.gd` | Requisitos Normal 1-3/1-5/1-7, bloqueios, fila de recrutamento e migração incluindo investimento em vínculo. |
| `test_campaign_reward_integration.gd` | Catálogo desligado por padrão, chaves idempotentes, validação e persistência isolada dos recibos. |
| `test_campaign_ui_integration.gd` | Herói bloqueado em modo somente leitura, modal, bloqueio real da TabBar, recrutamento, escolha de farm e troca de dificuldade/campanha. |
| `test_inventory_storage.gd` | Capacidade, Reserva, transferências atômicas, expansão, recompensa sem perda, save de instância e descarte da Reserva. |
| `test_auto_loot_rules.gd` / `test_auto_loot_config_ui.gd` | Validação, prioridade, gates destrutivos, persistência e uso da configuração pela UI. |
| `test_equipment_comparison_projection.gd` | Projeção dos atributos efetivos sem mutar heróis/equipamentos. |
| `test_forge_modes.gd` | Quatro áreas do Ferreiro, seleção, filtro, prévia e desmontagem em lote. |
| `test_inventory_forge_transactions.gd` | Craft, desmontagem, transferência, roteamento/retry, inventário cheio, expansão e migração de economia v2. |
| `test_equipment_transfer_modal.gd` | Seleção de destino, comparação, confirmação e conservação do equipamento substituído. |

## Comandos

    godot --headless --path . --script res://tests/test_global_combat.gd
    godot --headless --path . --script res://tests/test_map_integration.gd
    godot --headless --path . --script res://tests/test_map_progression.gd
    godot --headless --path . --script res://tests/test_rewards.gd
    godot --headless --path . --script res://tests/test_rewards_integration.gd
    godot --headless --path . --script res://tests/test_inventory_integration.gd
    godot --headless --path . --script res://tests/test_equipment_finish.gd
    godot --headless --path . --script res://tests/test_combat_control_bar_feedback.gd

Para a integração de Inventário, os testes mais relevantes são `test_inventory_integration.gd`, `test_rewards.gd` e `test_global_combat.gd`. A lista de comandos não implica que todos os testes tenham sido executados.

## Etapa 4 — experiência do jogador

`test_player_profile.gd` verifica perfil/ID local, nome e avatar recrutado, XP idempotente, métricas, tempo, migração sem estatísticas históricas inventadas, arquivo corrompido em somente leitura, UI e personalização opcional no primeiro acesso. `test_player_settings.gd` cobre as opções funcionais, mudanças reais no `AudioServer`/`Engine.max_fps`, persistência, checksum, validação e restauração transacional de backup. `test_tutorial_manager.gd` cobre primeiro acesso, retomada, pulo, eventos e ajuda. `test_boot_screen.gd` espera o carregamento real de `Main.tscn` pela tela de boot e verifica o estado do botão Continuar.

Para executar os testes persistentes sem tocar no save real do usuário, a validação deve iniciar Godot com a variável de processo `APPDATA` apontada a uma pasta temporária, por exemplo `$env:APPDATA = Join-Path $env:TEMP 'beastbound-tests'` no PowerShell. O ponto de entrada também deve ser executado após importação headless com o mesmo isolamento. Esse isolamento é essencial porque o modo `--script` usa `user://` do projeto.

## Etapa 5 — conteúdo de inimigos e Bestiário

`test_stage5_content.gd` cobre 47 verificações: seis inimigos de produção, regiões/cenários, recompensas e XP preservados, igualdade das composições em 40 fases e todas as suas ondas, parâmetros dos chefes, encontro elite isolado, habilidade e passiva com efeitos reais, fase/escudo/imunidade, persistência/idempotência do Bestiário e tela/atalho do Perfil. Nesta etapa também passaram `test_rewards.gd`, `test_campaign_reward_integration.gd`, `test_campaign_ui_integration.gd`, `test_player_profile.gd`, `test_player_settings.gd`, `test_tutorial_manager.gd` e `test_persistent_shell.gd`, em processos Godot 4.7.2 separados. Importação do editor e inicialização headless passaram.

Use `APPDATA` temporário para preservar o save pessoal. O Windows pode imprimir a falha ambiental de leitura do root certificate store; o teste de perfil intencionalmente tenta carregar um arquivo corrompido e valida que ele não é sobrescrito. A rodada não incluiu a suíte completa, Balance Lab, simulações, Android ou aprovação visual manual.

## Etapa 2 — Inventário e Ferreiro (2026-12-12)

Godot 4.7.2: regressão completa dos 68 scripts `tests/test_*.gd`, com 1.961 verificações e zero falhas. Inclui Reserva/expansão, Forge, regras e UI de Loot, comparação, transações, modal de transferência, integração do Inventário, combate e navegação. A importação headless do editor e a inicialização do projeto também terminaram com código 0 e sem erros de script. A mensagem do Windows sobre leitura do repositório de certificados permanece ambiental; não houve simulação de balanceamento, execução do Balance Lab ou exportação Android.

## Validação da integração de Inventário — 2026-12-04

Executados no Godot 4.7.2 em modo headless:

- `test_inventory_integration.gd` — passou, 0 falhas. Cobriu drops determinísticos, pilhas, anti-duplicação, ícones e quantidades, filtros, seleção simples e múltipla, bloqueio, descarte com cancelar/confirmar, navegação Inventário ↔ Heróis ↔ Aventura, sinais únicos e dados mantidos durante as trocas.
- `test_rewards.gd` — passou, 0 falhas. Confirmou que probabilidades, quantidades, moedas, XP e prevenção de duplicidade continuam válidos.
- `test_global_combat.gd` — passou, 0 falhas. Confirmou que o combate e o Inventário permanecem consistentes ao trocar de telas.

Não foi feita validação física em Android/touchscreen nem uma revisão visual manual completa do modal no aparelho. A interação com o `ScrollContainer` permanece baseada no controle nativo do Godot e no indicador customizado existente. O catálogo contém atualmente apenas dois IDs de item, então o conteúdo não transborda o viewport e a rolagem de uma lista longa ainda não foi exercitada.

## Checkpoint de limpeza — 2026-12-08
A Etapa 1 recebeu aprovação manual do usuário (8/8). Após a centralização visual e a remoção dos arquivos legados, executar importação headless e todos os scripts `tests/test_*.gd` com Godot 4.7.2, além de F5 e validação Android. A auditoria de referências foi estática; a suíte não foi executada pelo conector GitHub.

## Etapa 1 — Progressão e desbloqueios

Godot 4.7.2: os 61 scripts `tests/test_*.gd` foram executados em processos headless isolados, com `APPDATA` apontado a uma pasta temporária. A importação limpa do editor também concluiu. Os testes específicos cobriram campanhas independentes, desbloqueios, recrutamento, leitura de herói bloqueado, modal e bloqueio da navegação, escolha de farm, resgates idempotentes, migração de campanha/roster/economia e preservação da equipe e personagem com vínculo investido. Todos passaram na execução consolidada. O Windows emitiu `ERROR: Failed to read the root certificate store.` em cada inicialização headless; essa mensagem ambiental foi excluída da classificação de falhas. Não foram executados Balance Lab, simulação massiva ou exportação Android.

Os testes de combate já existentes que usam heróis avançados agora preparam seus perfis cumprindo a regra de recrutamento, em vez de depender do antigo `TEMPORARY_UNLOCK_ALL`. A cobertura de atlas de ataque para Maeron, Dastan e Bramor e a animação de Serenna passou com os assets instalados localmente.

## Validação manual final — 2026-12-08
Etapa 2: 8/8 verificações aprovadas pelo usuário (inicialização, combate, heróis/equipe, habilidades, inventário/drops/descarte, mapa/progressão, shell e aparência). Total das etapas 1 e 2: 16/16. Testes headless e Android ainda não executados. Branch experimental à frente da main, sem divergência da base no momento da comparação. Não promover sem regressão automatizada.

## Correções após primeira regressão local
A primeira execução encontrou referências antigas aos controles de combate, painel de Heróis, descarte inline e botão de Mapa, e foi interrompida por um erro no teste de Mapa. A apresentação de nível/XP já pertence ao HeroesController; HeroProgressView fica restrito ao saldo da cena independente. Os testes foram alinhados aos estados atuais, preservando verificações de comportamento. O executor limita cada teste a 120 segundos (configurável com -TimeoutSeconds), reporta erros de execução e continua após falhas. Nova execução local necessária; não houve validação headless pelo conector.

## Segunda regressão local
20 scripts executados; 13 aprovados, 7 reprovados. Combate e recompensas aprovados. Quatro reprovações compartilhavam o acesso a metadado opcional phase_glow. Corrigida a consulta do metadado, a remoção imediata de painéis inline substituídos, e as expectativas dos testes para direção do dropdown e painel de habilidades inicialmente recolhido. A rolagem passa a validar tanto conteúdo que cabe quanto conteúdo que excede o viewport. Sem alteração intencional do design. Validação local pendente.

## Terceira regressão local
19/20 scripts aprovados; todas as verificações funcionais de loadout passaram, mas o executor detectou acesso absoluto fora da árvore ativa durante transição de telas. Desconexão dos sinais globais em _exit_tree e teste determinístico de desligamento antes da liberação da cena. Carregamento raster da árvore de habilidades convertido para Texture2D importada, evitando o aviso de exportação observado. Nova validação local necessária; APK ainda não validado.

## Etapa 3 — aprovação final (2026-12-08)
Validação manual acumulada: 16/16. Regressão local Windows, Godot 4.7.2 headless, confirmada pelo usuário no commit `1493f991897c91d31722aa9e84eda800dabd71d4`: `Testes: 20; falhas: 0`. Promoção à main autorizada pelo usuário. Modernização visual congelada; próximas alterações focam mecânicas e progressão de habilidades. Validação física e exportação Android continuam pendentes; aprovação headless não equivale a homologação Android.


### Campo de batalha com profundidade
Executar `tests/test_battlefield_depth.gd`, os testes de ataque real, `test_emerald_forest_scroll.gd`, `test_hero_visual_lifecycle.gd` e a regressão global. O protótipo altera a temporização inicial dos melee e a seleção de alvo (inimigo vivo mais próximo); atributos e dano por golpe permanecem. Conferir visualmente escala, distância, ordenação dos pés, barras e transições no Godot com os assets locais. Sem execução local nesta sessão.


### Continuidade entre ondas
`tests/test_journey_continuity.gd` verifica a transição vitória/caminhada, ausência de salto na posição e no cenário, avanço relativo ao mundo, pausa e entrada no próximo combate sem reiniciar a formação. Executar também `test_battlefield_depth.gd` e `test_emerald_forest_scroll.gd`. Validação visual e execução Godot pendentes.

## Etapa 3 — experiência idle e persistência (2026-12-13)

Godot 4.7.2: regressão completa de `tests/test_*.gd` executada em perfis `APPDATA` separados: **69 scripts, 0 falhas**. O teste novo `test_idle_progression_persistence.gd` cobre salvamento atômico/journal e recuperação, elegibilidade de farm, histórico real de vitórias e derrotas, assinatura de equipe/equipamentos/talentos, Wilson, ausência de recompensas fictícias, energia, teto de 8 h, retorno/idempotência, modal bloqueante e tempo de cálculo (1 h e teto de 8 h). Importação headless do editor e inicialização do projeto também concluíram sem erros de script. A mensagem ambiental do Windows sobre root certificate store pode aparecer no Godot headless.

O teste de progressão usa dados isolados. Não foram executadas simulações massivas, Balance Lab/Optimizer, exportação ou validação em dispositivo Android. A homologação visual/touch e Android permanece manual.

## Etapa 6 — sistemas complementares (2026-12-13)

Validação focal em Godot 4.7.2, com `APPDATA` temporário para não tocar nos dados do jogador:

| Teste | Resultado |
| --- | ---: |
| `test_permanent_goals.gd` | 53 checks, 0 falhas |
| `test_collections_stage6.gd` | 23 checks, 0 falhas |
| `test_build_presets_core.gd` | 19 checks, 0 falhas |
| `test_stage6_battle_history.gd` | 14 checks, 0 falhas |
| `test_stage6_event_integration.gd` | 4 checks, 0 falhas |
| `test_stage6_ui_loading.gd` | 17 checks, 0 falhas |
| `test_combat_control_bar_feedback.gd` | 0 falhas após correção da largura mínima do rótulo |

O teste do histórico inclui um microbenchmark: 10.000 agregações incrementais de tempo para seis combatentes concluíram em 190,38 ms nesta máquina (0,019 ms por frame simulado), abaixo do limite de 3 s definido no teste. A verificação de RNG confirma que a telemetria não consome números aleatórios. Esse resultado mede o agregador, não é benchmark de FPS em dispositivo.

Importação headless do editor (`--editor --import`) e inicialização padrão (`--quit-after 10`) passaram. O Windows emitiu `ERROR: Failed to read the root certificate store.` em processos headless; é um aviso ambiental. O teste de UI passou, mas o encerramento reportou RIDs/objetos em uso no teardown; não houve falha de execução.

Regressão completa sequencial, com 80 processos e perfil `APPDATA` independente por teste: 67 passaram, 5 falharam e 8 excederam o timeout de 60 s. A falha de overflow da barra de combate não ocorreu nesta rodada após a correção. `test_campaign_ui_integration` e `test_persistent_shell` passaram em execuções isoladas com perfil inicializado, mas um falhou e outro expirou sob perfis novos no lote sequencial, mostrando uma pré-condição de fixture ainda não resolvida. Falhas observadas: `test_campaign_ui_integration` (navegação ao herói no perfil novo), `test_global_combat` (expectativas de não conceder moedas/itens diretamente), `test_inventory_forge_transactions` (quatro verificações do roteamento de loot), `test_rewards_integration` (expectativa de não conceder moedas) e `test_screen_lifecycle` (espera remoção imediata dos presenters, incompatível com a cena persistente). Timeouts: `test_equipment_finish` (legado), `test_hero_details_modal`, `test_modern_navigation_regression`, `test_persistent_shell`, `test_shell_pending`, `test_skill_mode_ui`, `test_skill_tree_loadout` e `test_skill_tree_preview` (testes com caminhos/fluxos antigos ou fixture incompleta). `test_inventory_forge_transactions` repetido sem o autoload `Stage6EventBridge` falhou nas mesmas quatro verificações, indicando que a ponte Stage 6 não as causou. Esses resultados não são declarados aprovados nem mascarados; a regressão completa permanece pendente antes de tratar o projeto todo como verde.

Não foram executadas simulações massivas, Balance Lab, exportação Android ou testes em aparelho. Validação visual manual permanece pendente.

## Estabilização das etapas 1 a 6 — 2026-12-14

A regressão de 80 scripts executada com APPDATA isolado por processo concluiu com 80 códigos de saída zero, sem timeout. O histórico anterior de 67/80 é preservado acima. Os testes de navegação agora preparam onboarding completo antes de exercitar rotas; combate e recompensas conferem os recibos realmente emitidos. As fixtures de armazenamento, forja, transferência, campanha, recrutamento e loot automático usam caminhos user:// isolados, aceitos pelo SaveManager transacional. Os caminhos absolutos anteriores eram recusados e provocavam rollback ou falha de gravação. Isso explica as falhas de persistência observadas nos seis testes. Não houve alteração de regras de produção.

Importação do editor e inicialização headless no Godot 4.7.2 concluíram com código zero. O sistema emitiu o aviso ambiental de leitura do repositório de certificados do Windows. A validação gráfica e Android permanecem pendentes.

O retorno offline calcula XP, moedas e itens a partir dos catálogos reais dos inimigos e da estimativa conservadora de vitórias. A afinidade requer dupla elegível. A energia segue sua regeneração normal. O total de cada drop esperado é arredondado para baixo; baús pagos e recompensas de primeira conclusão não são simulados. A existência de equipamentos elegíveis depende dos drops do catálogo e do período estimado, portanto não é garantida em todo retorno. O resgate usa transação e identifica períodos processados. O teste idle cobre resgate e idempotência, não todas as combinações de raridade e rotas de loot.

O iniciador tools/diagnostico_manual.ps1 utiliza uma pasta APPDATA própria por perfil. Execute no diretório do projeto:
- powershell -ExecutionPolicy Bypass -File tools/diagnostico_manual.ps1 -Cenario novo
- powershell -ExecutionPolicy Bypass -File tools/diagnostico_manual.ps1 -Cenario ferreiro
- powershell -ExecutionPolicy Bypass -File tools/diagnostico_manual.ps1 -Cenario vinculos

Os perfis persistem separadamente entre execuções. Novo inicia conta isolada; ferreiro ativa os modos existentes de talentos e aprimoramento; vínculos ativa o modo demonstrativo existente. O iniciador é ferramenta de desenvolvimento e não integra a cena principal. Ainda faltam cenários preparados para campanha avançada, dificuldades, inventário cheio, reserva, recompensas offline, backup e registros; esses itens não foram validados manualmente nesta etapa.

## Perfis para validação manual — 2026-12-14

No PowerShell, a partir da pasta do projeto:

```powershell
powershell -ExecutionPolicy Bypass -File tools/diagnostico_manual.ps1 -Cenario completo
powershell -ExecutionPolicy Bypass -File tools/diagnostico_manual.ps1 -Cenario offline
powershell -ExecutionPolicy Bypass -File tools/diagnostico_manual.ps1 -Cenario backup
```

Outros valores aceitos: novo, recrutamento, campanha, dificil, extremo, inventario, reserva, loot, ferreiro e vinculos. Cada valor usa APPDATA separado em LOCALAPPDATA/BeastboundDiagnostic, persistente entre execuções e independente do save principal. A preparação inicial ocorre uma vez por perfil. Para recriar um cenário, mova ou renomeie a respectiva pasta de diagnóstico com o jogo fechado e inicie novamente. O preparador recusa execução fora de build de depuração e sem o ambiente isolado. O modo ferreiro e vínculos usa as flags de teste existentes.

O cenário completo prepara progresso nas três dificuldades, moedas, materiais, equipamentos com raridades variadas, reserva, heróis, talentos, vínculo, perfil, entradas de objetivos, bestiário, histórico e um preset. Alguns registros são demonstrativos e refletem eventos de diagnóstico. O cenário offline cria uma amostra de desempenho demonstrativa e calcula o relatório pelo sistema de produção. O cenário backup cria um snapshot e corrompe a economia desse perfil isolado para que o carregamento seguinte execute a recuperação. Os arquivos permanecem fora do save principal.

Checklist de validação manual:

- [ ] Conta nova: iniciar tutorial, avançar e fechar.
- [ ] Recrutamento e dificuldades: concluir a próxima fase, verificar desbloqueio e persistência.
- [ ] Completo: consultar equipe, atributos, talentos, habilidades e vínculos.
- [ ] Inventário e reserva: consultar raridades, comparar, transferir e testar loot automático.
- [ ] Ferreiro: fabricar, desmontar, aprimorar e reforjar quando elegível.
- [ ] Offline: abrir o relatório, conferir recursos e resgatar uma vez.
- [ ] Backup: abrir o perfil e conferir a recuperação e o carregamento da economia.
- [ ] Completo: consultar perfil, configurações, bestiário, conquistas e coleções.
- [ ] Completo: consultar histórico, estatísticas e aplicar ou pré-visualizar preset.
- [ ] Navegar entre telas durante combate e conferir continuidade, fechar e abrir o perfil novamente.

Preparação e leitura em processos headless separados passaram para completo, offline e backup. Os demais perfis preparados passaram na execução headless do preparador. Isso não substitui a validação visual manual. O ambiente emitiu o aviso de certificados do Windows. O projeto original segue com a alteração preexistente em project.godot e arquivos locais não relacionados.

## Saneamento da árvore antiga — 15/12/2026

Os seis testes da interface (test_skill_tree_preview, test_skill_tree_bounds, test_skill_tree_initial_panel, test_skill_detail_scroll, test_skill_tree_loadout, test_skill_mode_ui) foram adaptados à progressão vertical real e usam tests/talent_ui_fixture.gd. Test_campaign_ui_integration verifica o modo somente leitura da interface nova. Test_full_talent_tree, test_six_active_skills, test_talent_persistence e test_sustain_talents foram alinhados a níveis e retirada dos modificadores, sem eliminar as verificações de gameplay que continuam aplicáveis. As expectativas de zoom/arraste, 12 layouts e painel recolhível pertenciam exclusivamente à interface retirada. Esta revisão não foi executada no Godot; rodar importação headless, suíte completa isolada e validar visualmente antes de integrar.
