# Auditoria geral de qualidade — 2026-12-20

## Escopo e evidência

Base `dev` / `origin/dev` em `7bfb2fd946be06bb8113ffb8c5152db5bcbb5195`. Branch isolada `feature/game-quality-audit`. Diagnóstico estático do código, cenas, documentação, referências e testes existentes. Por solicitação do usuário, a qualidade estética da UI está fora do escopo. A análise de UX cobre operação, clareza e navegação. Não houve alteração funcional, execução de partidas, medição de FPS, inspeção física Android ou validação visual manual neste lote. O resultado histórico da integração na dev foi 104/104 scripts aprovados em Godot 4.7.2, conforme o changelog. Não foi repetido. Testes listados abaixo são cobertura declarada pelos scripts, não resultados novos.

**Leitura dos estados** — “integrado” indica ligação encontrada no código, não aprovação visual ou prova de todos os casos de borda. “Parcial” indica limite observável ou validação ainda necessária. Não foram confirmadas perdas de save ou falhas críticas P0 nesta análise. Os riscos condicionais exigem reprodução antes de alterar produção.

## Inventário funcional e integração

| Sistema | Estado e evidência | Limite / atenção |
| --- | --- | --- |
| Combate e habilidades | Integrado. `scripts/combat/combat_manager.gd` resolve habilidades com ranks reais (linha 1159), cura, guarda e roubo de vida (1180–1194, 1237–1242); `test_skill_combat`, `test_status_effects`, `test_global_combat`. | A continuidade visual durante sessões longas requer observação gráfica; `test_hero_visual_lifecycle` cobre ciclo de vida automatizado. |
| Heróis, equipe, atributos e evolução | Integrado. `scripts/heroes/hero_roster.gd`, `hero_profile.gd` e `scripts/combat/combat_attributes.gd`; XP concedido por herói em `scripts/rewards/reward_manager.gd:535–540`. `test_hero_team_service`, `test_combat_attributes`, `test_level_health_regression`. | Valores e balanceamento fora do escopo. Recrutamento por marcos em `test_hero_recruitment`. |
| Talentos e passivas | Integrado. `scripts/heroes/talent_catalog.gd`, `scripts/combat/skill_catalog.gd`, `hero_passives.gd`; ranks chegam ao combate. `test_full_talent_tree`, `test_talent_equipment_integration`, `test_talent_persistence`. | Documentação histórica contém regras antigas; usar seções vigentes de `docs/SYSTEMS/PASSIVES_AND_PROGRESSION.md`. |
| Equipamentos e inventário | Integrado. `scripts/rewards/` mantém propriedade, inventário e Reserva; `scripts/ui/equipment_transfer_modal.gd` apresenta comparação/transferência. `test_equipment_ownership`, `test_equipment_two_handed`, `test_inventory_storage`. | Prévia de atributos não deve mutar o item; `test_equipment_comparison_projection` cobre projeção. |
| Forja, aprimoramento e reforja | Integrado às transações da economia, `scripts/ui/forge_view_model.gd`, `test_forge_modes`, `test_inventory_forge_transactions`. | Custos e saídas devem permanecer atômicos inclusive sem espaço. |
| Vínculos | Integrado. `scripts/heroes/bond_manager.gd`; combate chama `award_phase` em `combat_manager.gd:1395`. `test_beastbond`. | Confirmar legibilidade da explicação dos bônus com jogador novo. |
| Inimigos e chefes | Catálogos e definições em `scripts/combat/`, ondas em `wave_manager.gd`; encontro registrado em `combat_manager.gd:542–543`. `test_stage5_content`, `test_stage5_content` e `test_rewards_integration`. | Não foi reavaliado balanceamento ou eficiência de estratégias. |
| Mapa e dificuldades | `scripts/map/` mantém progresso independente, desbloqueios após 4-10; `test_difficulty_progression`, `test_map_integration`. | Extremo encerra conteúdo disponível, sem endgame. |
| Energia e regeneração | Relógio UTC existente e baús com custo; cabeçalho e popup em `scripts/ui/persistent_shell.gd`. `test_periodic_rewards`, `test_idle_progression_persistence`. | Relógio local manipulável, sem servidor. Ver QA-01. |
| Baús e recompensas | `scripts/rewards/reward_manager.gd` concede XP, itens e moedas; registra perfil e Bestiário (568–596) e missões (1709–1727). `test_rewards_integration`, `test_campaign_reward_integration`. | Catálogo de recompensas de campanha é configurável e desligado por padrão conforme teste de integração. Evitar apresentar conteúdo desativado como resgatável. |
| Missões e conquistas | Missões recebem métricas do fluxo de recompensa; `scripts/progression/stage6_event_bridge.gd` converte sinais reais em eventos permanentes. `test_stage6_event_integration`, `test_permanent_goals`. | Reenvio de falha do bridge fica em memória, QA-01. |
| Bestiário e coleções | Descobertas vinculadas aos encontros e recompensas; `scripts/bestiary/bestiary_manager.gd`, `scripts/collections/collection_manager.gd`. `test_stage5_content`, `test_collections_stage6`. | Não inferem eventos históricos ausentes em saves antigos. |
| Progresso offline | `scripts/progression/offline_progression_manager.gd` usa histórico compatível, teto e recibo transacional. `test_idle_progression_persistence`. | Estimativa conservadora, não reproduz cada batalha; exclui baús pagos, primeiras conclusões e operações de forja. |
| Perfil e configurações | `scripts/profile/player_profile_manager.gd`, `scripts/settings/player_settings_manager.gd`; dados reais no cabeçalho e opções Master/FPS. `test_player_profile`, `test_player_settings`. | Barramentos de música/efeitos separados indisponíveis; não simular controle funcional. |
| Tutorial e onboarding | `scripts/tutorial/tutorial_manager.gd` guarda passos, permite pular/retomar e usa âncoras semânticas. `test_tutorial_manager`, `test_boot_screen`. | Clareza dos textos e alvos no aparelho requer verificação manual. |
| Autenticação e conta | `scripts/auth/auth_bootstrap.gd` habilita isolamento com `--auth-scoped-dev`; `mock_auth_provider.gd` é explicitamente mock. `test_auth_foundation`, `test_auth_recovery`, `test_account_management_storage`. | Recuperação simulada sem envio real. Sem provedor de produção. Ver QA-02. |
| Persistência e recuperação | `scripts/persistence/save_manager.gd` coordena journals, snapshots e recuperação; `test_persistence_roundtrip`, `test_save_envelope_provider`, `test_account_bootstrap_service`. | Saves locais e backups não criptografados; transações compostas legadas fora do fluxo offline ainda merecem validação dirigida. |
| Presets e histórico | `scripts/build_presets/build_preset_manager.gd` valida IDs existentes e aplica transacionalmente; `scripts/combat/battle_history_manager.gd` registra tentativas. `test_build_presets_core`, `test_stage6_battle_history`. | Presets não recriam itens ausentes. Histórico antigo não é reconstruído. |
| Loot automático | `scripts/ui/auto_loot_config_modal.gd` e regras usadas pelo roteador de recompensas. `test_auto_loot_rules`, `test_auto_loot_config_ui`. | Desmontagem exige gates e confirmação; protegidos/equipados preservados. Sem Loja. |

## UX e operação das interfaces

A estética, beleza, paleta, fidelidade de layout e qualidade artística estão fora desta avaliação. A inspeção abaixo identifica fluxos e riscos de uso a verificar. Não houve sessão manual nem medição de alvos de toque.

| Superfície | Fluxo e verificação de uso |
| --- | --- |
| Boot, login, registro e conta | `scripts/ui/boot_screen.gd`, `scripts/auth/login_screen.gd`, `scripts/ui/account_management_screen.gd`. Verificar teclado, foco, mensagens de erro, ações indisponíveis e retorno após cancelamento. |
| Aventura, cabeçalho, TabBar e Mapa | `scripts/ui/persistent_shell.gd`, `scripts/combat/combat_ui.gd`, `scenes/map/Map.tscn`. Verificar compreensão de pausa/repetição, energia e retorno ao combate sem perda de contexto. |
| Heróis, detalhes e habilidades | `scripts/ui/heroes_controller.gd`, `scenes/hero_details/hero_details.tscn`, `skill_tree_ui/skill_progression.gd`. Verificar descoberta de ações, requisitos, rolagem e confirmação de mudanças. |
| Inventário, itens e Forja | `scripts/ui/inventory_visual_feedback.gd`, `scripts/ui/equipment_transfer_modal.gd`, `scripts/ui/reforge_view.gd`. Verificar estado vazio, seleção múltipla, proteção, comparação e acesso aos últimos dados. |
| Missões, recompensas e retorno offline | `scripts/ui/missions_view.gd`, `scripts/ui/offline_return_modal.gd`, `scripts/ui/progression_event_overlay.gd`. Verificar entendimento de resgate, status, espera e prevenção de resgate repetido. |
| Perfil, configurações e registros | `scenes/profile/PlayerProfile.tscn`, `scenes/settings/player_settings_screen.tscn`, `scenes/profile/Stage6Records.tscn`. Verificar textos de indisponibilidade, confirmação e recuperação de backup. |
| Bestiário, coleções, vínculos e presets | `scripts/ui/bestiary_view.gd`, `scripts/ui/beastbond_view.gd`, `scenes/hero_details/BuildPresets.tscn`. Verificar descoberta dos atalhos, navegação, estados vazios e ações bloqueadas. Conquistas e coleções são atalhos do Perfil. |

`scripts/ui/account_management_screen.gd` comunica a indisponibilidade e pede iniciar o modo local, mas não informa o comando de ativação. Ver QA-06. Testes de toque, teclado Android, gestos e navegação assistida permanecem pendentes. As verificações propostas são hipóteses de uso, não defeitos visuais confirmados.
### Jornada de primeiro acesso

- O catálogo `scripts/tutorial/tutorial_catalog.gd` explica combate automático, ondas, equipe e inventário em cinco passos, com personalização opcional. O caminho de aprendizagem existe no código. Verificar com jogador novo se ele identifica onde montar a equipe e como retornar ao combate.
- O mesmo catálogo oferece ajuda sobre afinidade, energia, raridade, atributos, forja, loot e retorno offline. O retorno offline é condicionado ao histórico compatível, o que pode surpreender quem espera progresso imediato. Verificar se a mensagem de retorno explica a condição quando não há resgate.
- `scripts/ui/player_settings_screen.gd` informa que música e efeitos separados não estão disponíveis e exige confirmação da restauração. A interface informa que o jogo precisa reiniciar após importar backup. Verificar se o usuário entende essa sequência antes de confirmar.
- `scripts/ui/account_management_screen.gd` informa que o modo local precisa ser iniciado, mas não mostra o argumento. A documentação pode orientar o desenvolvedor sem prometer recuperação real ao jogador.
- Equipamentos e talentos têm prévias e requisitos validados nos serviços e testes específicos. Verificar se uma pessoa consegue distinguir prévia, ação efetiva e motivo de bloqueio antes de gastar recursos.
## Achados priorizados

### QA-01 — Entrega de eventos após falha não é durável

**P2, risco condicional**. Sistemas de conquistas, coleções e recompensas permanentes. `scripts/progression/stage6_event_bridge.gd:41–95, 303–325` mantém `_pending_deliveries` em memória e tenta novamente por timer. Uma falha de persistência seguida de encerramento pode perder a tentativa; não foi reproduzido. Esperado é recuperar entrega pendente sem duplicação. Primeiro reproduzir falha e reinício com IDs de recibo; se confirmado, persistir a intenção junto à origem ou documentar a limitação. Impacto possível é progresso ausente. Complexidade média, risco médio por transações, depende da política de recibos e recuperação. Aceitação: evento interrompido chega uma vez após reinício, sem reaplicação na segunda abertura.

### QA-02 — Autenticação é exclusivamente de desenvolvimento

**P1 para distribuição, limitação intencional**. `scripts/auth/mock_auth_provider.gd:2–3, 166–174` usa verificador mock SHA-256 iterado e recuperação simulada; `auth_bootstrap.gd:2, 29–48` exige opt-in de debug. Um usuário não recebe e-mail de recuperação. Esperado é comunicar a limitação e não anunciar autenticação de produção. Manter aviso e instrução de modo local; provedor real é decisão futura fora deste lote. Impacto alto se distribuído como conta real, baixo no protótipo. Complexidade baixa para comunicação, alta para produção; risco baixo de documentação. Depende de definição de distribuição. Aceitação: interface e documentação diferenciam ações simuladas das reais.

### QA-03 — Atualização visual por frame do botão de baú

**P2, risco estático**. `scripts/combat/combat_ui.gd:1637–1639` atribui texto de `final_chest_text()` a cada frame enquanto o botão existe. Esperado é atualizar quando saldo/estado mudar. Medir primeiro e avaliar sinal ou atualização quando texto mudar. Impacto potencial em CPU mobile, não medido. Complexidade baixa, risco médio por contagem regressiva, depende dos eventos de energia. Aceitação: saldo e texto mudam imediatamente quando necessário, sem atribuições redundantes.

### QA-04 — Reconstrução periódica de Missões

**P2, risco estático**. `scripts/ui/missions_view.gd:216–226, 376–439` atualiza a cada segundo e também por sinais; o refresh percorre e ordena cards. Esperado é separar mudanças do relógio da lista. Medir custo e testar atualização incremental se relevante. Impacto potencial em fluidez, complexidade média, risco médio de estado visual desatualizado. Depende de inventário dos eventos de reset. Aceitação: progresso e resets corretos, sem reconstrução da lista quando nada muda.

### QA-05 — Consulta de teclado contínua no login

**P2, risco estático**. `scripts/auth/login_screen.gd:95–108` consulta teclado/foco por frame, necessário para manter editor visível no mobile. Esperado é limitar trabalho quando nenhum campo estiver focado sem perder o ajuste do teclado. Medir e validar em Android antes de alterar. Impacto potencial em bateria, complexidade baixa, risco médio para teclado. Depende de teste com teclado nativo. Aceitação: foco, abertura e fechamento mantêm campo acessível.

### QA-06 — Orientação para capacidades indisponíveis

**P2, risco de usabilidade**. `scripts/ui/account_management_screen.gd` informa que a autenticação local está indisponível fora do modo de desenvolvimento, mas não indica o argumento para ativá-la. `scripts/auth/auth_bootstrap.gd:2, 29–48` exige o argumento de debug. Esperado é informar o contexto e o caminho de ativação para desenvolvimento, sem sugerir capacidade de produção. Impacto é dificuldade de localizar o fluxo. Complexidade baixa, risco baixo, depende da política de distribuição. Aceitação: em modo normal a mensagem explica a limitação e a documentação indica o comando de desenvolvimento.
### QA-07 — Resolução de serviços tem fallback de apresentação

**P2, manutenção**. `scripts/core/service_access.gd:6–15` tenta AppServices e depois `/root`; `scripts/combat/combat_ui.gd:58–63` mistura resolução e acessos diretos. O fallback é útil a cenas independentes; não remover indiscriminadamente. Mapear consumidores e substituir apenas dependência oculta que dificulte teste. Impacto indireto em confiabilidade, complexidade média, risco médio para cenas independentes. Depende de testes de shell e cena isolada. Aceitação: mesmas rotas e inicialização nos dois contextos, exceções documentadas.

### QA-08 — Recursos idênticos e exportação rastreada

**P3, candidato a limpeza**. Hash SHA-256 de assets rastreados encontrou quatro grupos idênticos e seis cópias excedentes de fontes; `git ls-files` inclui nove arquivos em `Beastbound_UI_Export`. Igualdade de bytes não prova ausência de uso. Esperado é autonomia do jogo sem referências quebradas. Mapear caminhos, UIDs, cenas, importações e carregamento dinâmico antes de qualquer consolidação. Impacto potencial no tamanho, complexidade média, risco alto se remover incorretamente. Depende de importação limpa. Aceitação: inventário de referências e teste de carga preservando fontes e assets distribuídos. Nenhum arquivo excluído nesta auditoria.

### QA-09 — Documentação histórica pode induzir uso incorreto

**P3, documentação**. `docs/TECHNICAL/UI_ARCHITECTURE.md` contém notas históricas de preview; `docs/SYSTEMS/PASSIVES_AND_PROGRESSION.md` distingue regras vigentes e antigas. Esperado é apontar claramente o fluxo ativo e a opção de autenticação local. Impacto indireto em manutenção e diagnóstico, complexidade baixa, risco baixo. Depende de confirmação das referências atuais. Aceitação: índice e instruções identificam caminho ativo sem apresentar checkpoints antigos como regras atuais.

### QA-10 — Compreensão do jogador novo precisa de teste guiado

**P3, hipótese de UX**. `scripts/tutorial/tutorial_manager.gd` oferece ajuda contextual; `docs/SYSTEMS/PLAYER_EXPERIENCE.md` lista assuntos. A presença da ajuda não comprova que é descoberta ou compreendida. Validar com roteiro novo → equipe → combate → item → retorno offline, observando dúvidas e feedback de erro. Impacto potencial na aprendizagem, complexidade baixa para avaliação, risco baixo. Depende de validação manual. Aceitação: registrar tarefas concluídas, dúvidas reais e evidências antes de alterar textos.

## Performance e recursos

Não houve profiler ou medições de GPU/CPU, memória, bateria, alocações e disco. QA-03–05 são riscos estáticos. `scripts/ui/emerald_visual_fx.gd:13–26` e `emerald_wave_bar.gd:17–21,43–48` já limitam processamento por visibilidade e redraw; não demonstram vazamento. Medir sessão prolongada, troca de abas e retorno mobile com profiler antes de otimizar. Inspecionar contagem de nós, Tweens, sinais, recursos e gravações por minuto. Não há gargalo confirmado por medição neste lote.

## Assets, código e cobertura

Referências estáticas e hashes ajudam a localizar duplicatas, não provam abandono. Preservar recursos de fallback, UIDs, importações, cenas independentes, ferramentas de simulação e migrações de save. Não houve demonstração de asset removível com segurança; não foi removido nenhum arquivo. Referências dinâmicas e caminhos construídos exigem inspeção específica antes de qualquer limpeza (QA-08).

Há 104 scripts `tests/test_*.gd`; os nomes e escopos em `docs/TECHNICAL/TESTING.md` cobrem combate, economia, transações, UI, autenticação e persistência. A aprovação histórica não comprova interação física, custo de GPU ou recuperação de eventos sob falha injetada. A lacuna prioritária é falha + encerramento no bridge; complementar com roteiro visual e medição somente quando houver motivo concreto.

## Continuidade

Ordem de execução proposta em [Backlog](GAME_QUALITY_BACKLOG.md). Não foram alterados gameplay, balanceamento, assets, saves ou interfaces. A aprovação do backlog permanece com o usuário.

## Lote de correções — 2026-12-20

A fila de reenvio do Stage6 agora grava `event_delivery.cfg` por publicação atômica, recarrega ao iniciar o runtime e remove recibos entregues. O arquivo participa dos domínios de conta e dos snapshots. Reenvio usa os IDs existentes dos destinos idempotentes. A janela entre gravação da origem e registro da fila continua exigindo uma transação conjunta para garantia integral de entrega após queda abrupta. Falha de escrita da própria fila também impede garantia de recuperação. Não foi comprovada atomicidade de todos os produtores. Não considerar QA-01 integralmente encerrado.

### Medição local headless

`tools/quality_runtime_probe.gd`, Godot 4.7.2 Windows, APPDATA isolado. Carga do shell 2247,107 ms; 30 navegações em 483,133 ms. Antes/depois da navegação: 334/334 nós, 370/370 recursos, memória estática 170050931/170050227 bytes. Após 300 frames em 5009,083 ms: 339 nós, 388 recursos, 171456891 bytes. São amostras de uma execução, incluindo carregamento tardio. Não medem GPU, FPS gráfico, bateria ou vazamento prolongado. Não justificam otimização de QA-03–05. Frequência de escrita e carga gráfica ainda requerem instrumentação dedicada.

### Validação executada

Passaram `test_event_delivery_recovery`, `test_stage6_event_integration`, `test_persistence_roundtrip`, `test_account_storage`, `test_hero_passives`, `test_talent_equipment_integration`, `test_rewards_integration` e `test_tutorial_manager`. O teste de storage foi adaptado à lista de domínios, que exclui skill_loadouts da migração legada. A importação e inicialização headless passaram com aviso de leitura do repositório de certificados do Windows. A inspeção do gameplay confirmou caminhos de atributos, talentos, equipamentos, vínculos e recompensas já cobertos pelos testes citados. Não houve sessão humana de primeiro acesso ou teste gráfico Android.

### Pendências do lote

A transação entre produtores e fila, testes de queda entre gravações, medição gráfica e verificação manual de descoberta permanecem pendentes. Autenticação mock continua restrita ao desenvolvimento. Fontes com bytes iguais não foram removidas porque a equivalência de referências e exportação não foi comprovada. Nenhum balanceamento ou estética foi alterado.
## Segundo lote — 2026-12-20

A transação de recompensa de inimigo agora inclui o registro de conquistas pelo mesmo ID do bridge, junto de economia, perfil e Bestiário. Falha ao gravar o perfil passa a abortar a transação. Em rollback, recarregam-se os estados afetados. A repetição do ID é reconhecida pelo gerenciador de objetivos. A fila anterior continua disponível para falhas de entregas secundárias.

**Limites:** missões, eventos de progressão de heróis, vínculo, forja e mapa ainda possuem pontos de publicação posteriores à gravação de origem. A fila de retry não torna esses caminhos atomicamente duráveis. Não foi demonstrada garantia global contra encerramento em todas as janelas. As provas existentes de journal simulam estados preparados e recuperação, não encerramento forçado de cada produtor. A confirmação integral de QA-01 continua pendente.

### Validações

- Regressão completa: 105/105 scripts com saída zero, sem erros inesperados no filtro. Godot 4.7.2. Aviso do certificado do Windows e erros esperados de fixtures corrompidas foram excluídos da contagem.
- Testes focados de recompensas, eventos, fila, persistência offline e armazenamento de conta passaram.
- A regressão inclui atributos, passivas, habilidades, talentos, equipamentos, vínculos, forja, energia, missões, conquistas, Bestiário, offline e dificuldades. Ver os scripts específicos em `tests/`. Aprovação não comprova cada interação visual ou todos os caminhos de falha.
- `git diff --check` executado sem erros.

### Sonda comparável

Uma execução por modo, 30 trocas de tela e 1800 frames. APPDATA isolado. A sonda carrega Main diretamente e não força uma batalha de longa duração, portanto não comprova estabilidade de combate prolongado.

| Medida | Headless | Gráfico OpenGL RTX 2060 |
| --- | --- | --- |
| Carga do shell | 2118,427 ms | 2349,190 ms |
| 30 navegações | 466,997 ms | 475,919 ms |
| Nós antes/após navegação/após frames | 334 / 334 / 338 | 334 / 334 / 338 |
| Recursos | 370 / 370 / 388 | 370 / 370 / 388 |
| Memória estática em bytes | 170065015 / 170064311 / 171559651 | 72570894 / 72571070 / 73749826 |
| Timers | 7 / 7 / 11 | 7 / 7 / 11 |
| Conexões | 707 / 707 / 711 | 707 / 707 / 711 |
| Tweens | 1 / 0 / 0 | 1 / 0 / 0 |
| Escritas atômicas acumuladas | 2 / 2 / 20 | 2 / 2 / 21 |
| Tempo dos 1800 frames | 30056,446 ms | 30160,878 ms |

A sonda mede frames de processamento, não tempo de GPU. O crescimento observado pode incluir inicialização tardia. Uma amostra não demonstra vazamento. Não há medição Android nem otimização de performance comprovada.

### Roteiro manual de primeiro acesso

1. Usar um APPDATA temporário e iniciar o jogo. Confirmar introdução, personalização opcional e retomada após fechar.
2. Acompanhar combate automático, abrir Mapa e retornar. Conferir energia e recompensa.
3. Abrir Heróis, consultar atributos, habilidades e requisitos de recrutamento. Verificar feedback de bloqueio.
4. Após obter item, comparar no Inventário, conferir origem e voltar ao combate. Consultar missões e conquistas.
5. Validar com usuário a clareza das instruções e mensagens. Não alterar balanceamento para completar o roteiro.
## Revisão de recursos e orientação

A comparação SHA-256 dos arquivos rastreados confirmou quatro grupos de fontes com bytes iguais, totalizando seis cópias excedentes. Exo2 e Nunito aparecem em exportações e diretórios de prévia. Oxanium e Outfit também aparecem no diretório fonts. A igualdade de bytes não comprova equivalência de caminhos e UIDs em todas as prévias. Os assets aprovados foram preservados. QA-08 fica adiado por restrição de alteração de assets.

Para validar a autenticação mock em desenvolvimento, use `godot --path . -- --auth-scoped-dev` com um APPDATA temporário. O modo normal mantém o fluxo legado. Recuperação mock não envia e-mail. A execução normal e a execução com conta não devem ser confundidas com autenticação de produção.

Para primeiro acesso isolado no PowerShell, defina `$env:APPDATA = Join-Path $env:TEMP ("beastbound-manual-" + [guid]::NewGuid())` antes de iniciar o Godot. Use um terminal dedicado para não alterar o ambiente dos demais processos. Valide tutorial, equipe, recrutamento, item recebido, talentos, missão e retorno ao combate. O roteiro não substitui uma sessão real com jogador novo.
## Matriz de produtores persistentes

| Produtor / operação | Consumidores e dados | Recuperação / limite |
| --- | --- | --- |
| Combate: derrota de inimigo | RewardManager: economia, perfil, Bestiário, objetivos e missão de abates | Journal de SaveManager; ID de sessão e recibo em economia. Replay reconhece o ID. |
| Combate: fim de onda | RewardManager e HeroRoster: XP, resumo e missões | Journal dos domínios, recibo da onda e recarga dos consumidores após rollback. |
| Combate: vitória e decisão de baú | BondManager, RewardManager, MapProgression, perfil e objetivos | Estado de vitória pendente no save, decisão explícita e transação de confirmação. |
| Mapa: conclusão e dificuldade | Recompensas de campanha, recrutamento, objetivos e coleções | Journal dos domínios e restauração em memória. |
| Heróis: recrutamento e talentos | Objetivos e coleções | Journal de roster e consumidores; recibos dos eventos. |
| Vínculos: XP de fase e offline | Objetivos e coleções | Journal e recarga de progresso após rollback. |
| Inventário e equipamento | RewardManager, objetivos e coleções | Economia e consumidores; observar os caminhos de atualização dentro da transação. |
| Forja: criar, desmontar, aprimorar, reforjar | Economia, missões e objetivos | Journal dos domínios e restauração de economia e progresso. |
| Resgate de missão e baú | Economia, perfil e itens | Recibos no save e operações protegidas por journal quando agrupadas. |
| Retorno offline | Economia, roster, mapa, vínculo, perfil e relatório | Journal existente com ID de período, recarga após rollback. |
| Bestiário e coleções | Objetivos e registros permanentes | Recibos idempotentes e journal quando chamados pelo produtor transacional. |
| Presets de build | Roster e economia | Transação multiarquivo com validação prévia. |
| Sessão de conta | SaveManager e domínios da conta selecionada | Flush antes de troca, caminhos por conta e restauração de journal na inicialização. |
| Eventos transitórios de combate | Stage6EventBridge e objetivos | Recibos e fila persistente de reenvio. Eventos sem estado de origem durável não podem ser reconstruídos antes da publicação. |

A matriz descreve os caminhos de código. Os testes de processo cobrem janelas específicas e não equivalem a uma prova de todas as instruções e falhas possíveis do sistema de arquivos.

## Encerramento técnico — 2026-12-20

### Garantias e limites

A transação existente de SaveManager cobre os domínios envolvidos e detecta falhas de escrita internas. O journal preparado é revertido na inicialização; o comprometido é preservado. Consumidores recarregam estado após rollback. A fila de eventos tem caminho isolado por conta. Eventos de coleção repetidos agora recebem confirmação idempotente sem incrementar histórico.

A última onda, XP, vínculo, missões e a oferta de vitória pendente são registrados conjuntamente. A decisão de baú e a conclusão de fase, perfil e recompensas de campanha usam a mesma infraestrutura. A oferta pendente é restaurada sem conceder o baú automaticamente. O tempo limite original continua aplicável. IDs de inimigos incluem identidade aleatória da sessão e os recibos persistem no domínio econômico.

Recibos de inimigos e ondas crescem com o histórico. Não há política de expiração segura para IDs externos arbitrários. A medição de sessões finitas não comprova custo ilimitado. Sinais de apresentação podem ser emitidos antes de um rollback e são ressincronizados. Não há garantia contra falha física do armazenamento ou relógio manipulado.

### Testes

- Godot 4.7.2: regressão completa 105/105 com APPDATA distinto por script. Avisos de certificado do Windows e erros esperados de fixtures corrompidas foram separados dos erros inesperados.
- Encerramento de processos pelo sistema operacional: 29/29 cenários de journal e gameplay, mais 1/1 de autenticação A/B/A. Cobertura de journal antes/preparado/escrita/commit, recompensa, mapa, forja, talento, vínculo, offline, vitória e decisão de baú. A autenticação foi interrompida após limpar sessão e antes do teardown. São pontos de interrupção instrumentados, não todas as instruções possíveis.
- Ferramentas: `tools/run_crash_recovery.ps1 -Godot <godot-console> -Extended` e `tools/run_auth_crash_switch.ps1`. Usam perfis isolados. Não executar testes contra saves pessoais.
- O teste de coleção foi atualizado para confirmar sucesso idempotente e verificar que a contagem permanece igual. A fila usa fixture de conta própria.

### Classificação do backlog

| Item | Estado | Motivo |
| --- | --- | --- |
| QA-01 | Concluída e validada nos pontos instrumentados | Journal, recibos e recuperação exercitados em processos independentes. |
| QA-02 | Adiada intencionalmente | Autenticação continua mock. Backend fora do escopo. |
| QA-03, QA-04, QA-05 | Adiada intencionalmente | Riscos estáticos sem gargalo comprovado; teclado e bateria dependem de dispositivo físico. |
| QA-06 | Concluída e validada documentalmente | Comando de modo local e limitações registrados neste relatório. |
| QA-07 | Adiada intencionalmente | Fallback de cena independente preservado. Sem regressão de navegação comprovada. |
| QA-08 | Adiada intencionalmente | Fontes iguais por hash têm referências distintas. Assets aprovados preservados. |
| QA-09 | Concluída na documentação desta auditoria | Histórico e comportamento vigente identificados. |
| QA-10 | Dependente de validação manual | Roteiro abaixo requer observação humana. |
| Android e bateria | Dependente de dispositivo físico | Sem medição em aparelho. |

### Roteiro consolidado de validação manual

1. Abra um terminal PowerShell dedicado e defina `$env:APPDATA = Join-Path $env:TEMP ("beastbound-manual-" + [guid]::NewGuid())`. Inicie o jogo a partir da raiz. Para conta mock, acrescente `-- --auth-scoped-dev` ao comando do Godot.
2. Com perfil novo, conclua ou pule o tutorial. Confira equipe, requisitos de recrutamento, atributos e talentos. Verifique a clareza das mensagens.
3. Acompanhe uma batalha, receba itens, compare equipamentos e confira missão, Bestiário e conquista. Faça uma operação de forja.
4. Na vitória, teste aceitar e recusar o baú em batalhas diferentes. Feche e reabra durante a oferta e confirme que não houve crédito automático ou duplicado.
5. Teste retorno offline elegível, backup e alternância A/B/A com dados distintos. Confirme isolamento e recuperação.
6. Em Android físico, repita navegação, teclado, rolagem e combate prolongado. Registre FPS, temperatura, bateria e quaisquer interrupções.


### Combate gráfico prolongado

Godot 4.7.2, OpenGL, RTX 2060, repetição da fase 1-1, perfil isolado. Código congelado, SHA256 agregado dos scripts 54B19ACF7B1D0AB178567FD977B4DB1374890533ACE2501A48D2904E9A86A210. Logs locais em `.godot/quality_measurements/stable-{300,900,1800}.log`. A sonda é executada com `godot --path . --script res://tools/quality_combat_probe.gd -- --seconds=300`. Os logs são gerados localmente.

| Duração | FPS médio | Frame p50 / p95 / p99 (ms) | Memória estática inicial → final (bytes) | Objetos inicial → final | Escritas |
| --- | --- | --- | --- | --- | --- |
| 5 min | 59,560 | 16,655 / 16,891 / 16,986 | 74002786 → 77107696 | 2953 → 3663 | 169 |
| 15 min | 59,432 | 16,653 / 16,873 / 16,962 | 74010082 → 81165188 | 2953 → 5031 | 515 |
| 30 min | 59,388 | 16,654 / 16,890 / 16,981 | 74010522 → 87242992 | 2953 → 7018 | 1008 |

Amostras iniciais aos 30 segundos e finais. Nos pontos finais, 334 nós, 388 recursos, 707 conexões e 7 timers em todas as sessões. Tweens finais 1/3/1. Contagens variam durante combate e vitória. Percentis são de tempo de frame observado, sem medição direta de GPU. A sonda registra também tempo de processamento e física em amostras. Crescimento de objetos é real na medição, mas sua causa não foi estabelecida. Sonda adicional de 90 s observou liberação de combatentes e estados de status antigos; não comprovou vazamento desses tipos. Sem otimização especulativa. Avisos de certificado Windows e spritesheets de slime/mushroom ausentes ocorreram com fallback existente. Assets preservados.

## Investigação final de retenção — 2026-12-20

A causa reproduzida foi a conexão de finished com um argumento bind que mantinha o próprio Tween (RefCounted) vivo. Isso criava retenção mesmo após kill. Os callbacks de combate, navegação e feedback agora recebem apenas o ID, conferindo a identidade do Tween atual antes de removê-lo. Duração, curvas e comportamento visual foram preservados.

A sonda de objetos amostra a árvore, órfãos, timers, tweens ativos e IDs de combatentes e seus estados. A classificação de efeitos, projéteis e indicadores por nome é indicativa, não uma contagem exaustiva de subclasses. Na sessão de 90 s, nós 334/334/336, órfãos 0/0/0, recursos 388/388/388. Dos 9/17/23 combatentes e estados observados, 4/4/3 estavam vivos nas respectivas amostras. Após descarregar o shell e pausar o combate, restaram 28 nós, zero órfãos e zero tweens ativos; três combatentes/estados ainda pertenciam ao estado global pausado. Os contadores globais incluem autoloads e caches. A própria sonda guarda IDs numéricos durante a medição.

Em combate gráfico de 300 s, fase 1-1, perfil isolado, OpenGL, objetos passaram de 2.899 aos 30 s para 2.958 aos 300 s (máximo amostrado 2.975). Antes da correção, 2.953 → 3.663 no ensaio de 300 s. Após a correção, nós 334 → 334, recursos 388 → 388, conexões 707 → 707, timers 7 → 7 e memória estática 73.937.806 → 76.069.532 bytes. Média 59,492 FPS, p50/p95/p99 16,655/16,892/16,986 ms, 181 escritas. Há variação durante ondas e recompensas. O crescimento residual de memória não foi atribuído a um vazamento específico. Não se repetiram sessões de 15/30 min após a correção, portanto estabilidade além de 5 min permanece sem comprovação nesta versão.

Passaram test_tween_lifecycle, test_combat_control_bar_feedback, test_hero_visual_lifecycle e test_screen_lifecycle. O primeiro exercita pressionamento, conclusão e cancelamento reais e verifica liberação do objeto e do registro. git diff --check passou. Sem alterações transacionais neste lote; regressão completa e testes de interrupção não repetidos.

## Validação final dos Tweens — 2026-12-20

Sessões gráficas com Godot 4.7.2, OpenGL, fase 1-1 em repetir, perfis isolados e a mesma sonda das medições anteriores. Logs locais: %TEMP%/bb-final-tween-900.log e %TEMP%/bb-final-tween-1800.log. Os pontos inicial e final abaixo são a amostra de 30 s e a amostra final.

| Sessão | Objetos | Memória estática (bytes) | Nodes | Resources | Tweens ativos | FPS médio |
| --- | --- | --- | --- | --- | --- | --- |
| 15 min | 2899 → 2962 | 73941274 → 77998044 | 334 → 337 | 388 → 388 | 0 → 0 | 59,430 |
| 30 min | 2899 → 2961 | 73941822 → 81048212 | 334 → 334 | 388 → 388 | 0 → 1 | 59,339 |

Antes da correção, as mesmas durações terminaram com 5031 e 7018 objetos, partindo de 2953. Depois da correção, na segunda metade das sessões, objetos ficaram entre 2956–2981 e 2956–2990. Nodes variaram de 334–344 e 334–345, recursos ficaram em 388 e tweens ativos variaram de 0–5. Na sessão de 30 min, conexões terminaram em 707 e timers em 7. Frame p95/p99 final foi 16,881/16,981 ms em 15 min e 16,882/16,985 ms em 30 min.

A contagem de objetos estabilizou na faixa amostrada. A memória estática continuou crescendo, inclusive de 77.983.956 bytes aos 900 s para 81.048.212 aos 1800 s. O contador inclui alocações da sonda e dados do jogo; os recibos persistentes também crescem com o histórico. A medição não atribui todo o crescimento a uma causa nem comprova ausência de todo vazamento de memória. Não houve evidência de nova retenção progressiva de Tweens. Nenhuma alteração especulativa foi feita.

Regressão completa: 106/106 scripts aprovados na execução de confirmação. A primeira execução teve uma falha na asserção de iluminação da aba de autenticação; três execuções isoladas desse teste e a segunda regressão completa passaram. O executor foi aplicado em memória com exceção explícita apenas para o erro ambiental de leitura do certificado raiz do Windows, mantendo as demais verificações. Avisos de spritesheets de inimigos ausentes usam o fallback existente.

A investigação técnica da retenção de Tweens está encerrada dentro das condições medidas. Permanecem a validação manual de UX e a validação em Android físico.

Encerramento técnico aprovado pelo responsável. Foram validados 30/30 encerramentos reais em processos isolados, 106/106 scripts na regressão de confirmação e sessões gráficas de 15/30 min. A memória estática crescente permanece registrada para acompanhamento futuro.
