# Experiência do jogador — Etapa 4

## Perfil local e progresso da conta

`PlayerProfile` cria um identificador local e registra nome, avatar recrutado, nível/XP da conta, datas, tempo ativo/offline, campanha, heróis recrutados e estatísticas. A experiência da conta é independente do nível dos heróis. As fontes válidas são eventos de combate, chefes, fases, missões e resgates offline; valores padrão no Inspector são provisórios. O nível não bloqueia conteúdo nem concede bônus de combate/economia.

Os eventos têm IDs idempotentes e escrevem XP/métricas juntos. Recompensas de inimigos e resgates offline envolvem perfil e domínios econômicos na transação do `SaveManager`. Estatísticas começam a contar nesta versão. Saves antigos não ganham históricos inferidos; campos indisponíveis aparecem zerados com aviso de início de contagem. O limite do perfil é 100 níveis e o mapa de XP fica configurável no autoload.

O cabeçalho global usa o avatar, nome, nível e barra de XP reais. Tocar no avatar abre a tela de perfil como overlay sem adicionar aba à TabBar ou descarregar o combate. A tela apresenta identidade editável, campanhas Normal/Difícil/Extremo, fases/capítulos concluídos, heróis recrutados, métricas realmente registradas e atalhos.

## Configurações e backups

`SettingsManager` persiste volume Master, limite de FPS e versão das configurações. Os controles modificam `AudioServer` e `Engine.max_fps`; o projeto só possui barramento Master, então Música/Efeitos separados são informados como indisponíveis. Limite de FPS é a única opção gráfica funcional no momento. Intensidade de efeitos/partículas/tremor, preferências de feedback e configurações fictícias foram deixadas fora da tela.

Exportação `.bbbackup` contém os nove domínios coordenados. A restauração valida formato, versão, lista permitida de caminhos, tamanho e SHA-256; cria uma cópia prévia e grava os arquivos transacionalmente. Saves antigos permanecem nos schemas dos respectivos sistemas. A tela pede reinício após restaurar para que os autoloads recarreguem os dados.

## Onboarding e ajuda

`TutorialManager` persiste onboarding retomável por tópicos e passos sem processamento por frame. No primeiro acesso válido, o jogador recebe uma breve introdução e pode definir nome/avatar ou continuar sem personalização. Pode pular o onboarding; a posição de um passo interrompido é preservada. Orientações apontam para controles por IDs semânticos, não por coordenadas absolutas.

Há instruções breves sobre batalha automática, ondas/controles, equipe e inventário, além de uma ajuda contextual com assuntos do catálogo de afinidade, energia, raridade, atributos, Forja, loot automático e retorno offline. O catálogo só descreve funcionalidades já existentes; não cria regras novas.

## Inicialização

O ponto de entrada é `scenes/boot/boot_screen.tscn`. A tela verifica os saves, exibe estado de carregamento e carrega `Main.tscn` com `ResourceLoader` threaded, sem subcarregamento paralelo dos scripts GDScript. O botão só habilita quando a cena foi carregada; a falha mostra retry. Perfil, tutorial e ajuda são overlays do shell persistente.

## Recompensas offline da Etapa 3

O cálculo reutiliza os catálogos e o roteador da economia real: moedas e itens elegíveis são estimados a partir da taxa conservadora de vitórias e distribuídos via Inventário/Reserva/loot automático. Não altera valores ou probabilidades, não abre baús pagos, não gera recompensa de primeira conclusão e não executa ações destrutivas. O resgate de XP, moedas, itens, tempo e métricas é protegido por recibo e transação idempotente. O limite de oito horas e o relógio local continuam provisórios; a ferramenta Balance Optimizer não modela estas regras.

## Arquivos principais e testes

- `scripts/profile/player_profile_manager.gd`, `scripts/profile/player_profile_view.gd`, `scenes/profile/PlayerProfile.tscn`.
- `scripts/settings/player_settings_manager.gd`, `scripts/ui/player_settings_screen.gd`, `scenes/settings/player_settings_screen.tscn`.
- `scripts/tutorial/tutorial_manager.gd`, `scripts/tutorial/tutorial_catalog.gd`, `scripts/tutorial/tutorial_guide_overlay.gd`, `scripts/tutorial/context_help_panel.gd`.
- `scripts/ui/boot_screen.gd`, `scenes/boot/boot_screen.tscn`.
- `tests/test_player_profile.gd`, `tests/test_player_settings.gd`, `tests/test_tutorial_manager.gd`, `tests/test_boot_screen.gd`.

Na execução isolada em Godot 4.7.2: perfil — 34 asserts; configurações — 15; tutorial — 16; recompensas — 28; o teste de progressão offline cobriu transações, moedas, itens e resgate sem falhas; teste do shell confirmou rotas/modais; boot — 4 verificações. A importação headless e a inicialização do ponto de entrada foram repetidas após corrigir subcarregamento paralelo. A mensagem do Windows sobre root certificate store e avisos de objetos remanescentes ao encerrar testes headless são ambientais da execução de teste.

Limitações: não há controles independentes de música/efeitos porque esses buses não existem; efeitos gráficos globais ainda não têm implementação; o nível de conta não afeta combate/economia; estatísticas antigas não podem ser reconstruídas; sem conta/servidor, sincronização em nuvem ou proteção contra edição do relógio local. Android e revisão visual manual consolidada das Etapas 1–4 permanecem pendentes.
