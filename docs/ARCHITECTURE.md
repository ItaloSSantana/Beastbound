# Arquitetura

## Fontes de estado

`project.godot` declara autoloads para persistência, progressão, campanha, economia e combate:

| Autoload | Responsabilidade observada |
| --- | --- |
| `GameManager` | Instancia `scripts/combat/combat_manager.gd`; mantém simulação, estado da batalha, ondas e timers. |
| `SaveManager` | Salva atomicamente os domínios existentes, registra journals multiarquivo e mantém snapshots recuperáveis. |
| `MapProgression` | Mantém catálogo/estado da campanha e salva progresso e dificuldade em `user://map_progression.cfg`. |
| `HeroRoster` | Mantém perfis, seleção, equipe e XP durante a execução atual. |
| `RewardManager` | Autoridade de moeda, loot, Inventário/Reserva, expansão, equipamento, transações do Ferreiro e save de economia v3. |
| `OfflineProgression` | Captura ciclo de vida, estima apenas farm elegível com histórico real, prepara resgate persistente e restaura checkpoint seguro. |
| `PlayerProfile` | Perfil local, identidade, nível/XP de conta, estatísticas com eventos idempotentes e tempo ativo/offline. |
| `SettingsManager` | Preferências aplicáveis ao projeto e exportação/restauração validada de backup local. |
| `TutorialManager` | Onboarding retomável por eventos, progresso persistente e encaminhamento de ajuda contextual. |
| `BestiaryManager` | Descobertas e derrotas por ID estável; grava `user://bestiary_state.cfg`. |

`GameManager` é a autoridade única da batalha. `WaveManager` agenda ondas; `CombatBalance` calcula composições/atributos; `EnemyCatalog` cria unidades; `CombatantData` contém atributos e regras de dano/efeitos.

Conteúdo extensível vive como Resources em `resources/enemies`, `enemy_abilities`, `boss_phases`, `regions`, `encounters` e `enemy_rewards`. `EnemyContentCatalog` resolve esses dados; a campanha continua usando `CombatBalance.composition()` como fallback, sem overrides de produção. O Bestiário consulta o mesmo catálogo e oculta os detalhes até a descoberta.

## Fluxo de início e apresentação

`MapController` valida a fase escolhida e pede confirmação ao substituir uma batalha ativa. A chamada chega ao `GameManager`, que configura o `WaveManager` para a fase. `combat_scene_presenter.gd` conecta os sinais do manager à `combat_ui.gd` e `JourneyController`.

A navegação troca a cena de apresentação, não o autoload. Uma batalha não pausada continua avançando quando o Mapa ou outra tela está aberta. Ao voltar à Aventura, o presenter consulta o estado mantido pelo manager e recompõe as vistas. Essa reconstrução reinicia elementos puramente visuais da caminhada/cenário.

## Persistência e limites

`SaveManager` preserva os schemas e arquivos independentes dos sistemas e fornece publicação atômica, journal transacional e três snapshots rotativos por padrão; detalhes e limites em [Arquitetura de salvamento](TECHNICAL/SAVE_ARCHITECTURE.md). O fluxo de resgate offline usa a transação multiarquivo. O combate após reinício é retomado em checkpoint seguro, não com estado exato de atores/timers.

O projeto inicia pela cena `scenes/boot/boot_screen.tscn`: valida os domínios persistentes, apresenta status e carrega `Main.tscn` em thread sem subcarregar dependências GDScript paralelamente. Perfil, configurações e ajuda são overlays do shell persistente, sem novas abas e sem descarregar o combate global. A Etapa 4 e suas limitações estão em [Experiência do jogador](SYSTEMS/PLAYER_EXPERIENCE.md).

Inventário, Reserva, expansão, roteamento seguro de recompensas, comparação/transferência de equipamentos e fabricação/desmontagem são coordenados por RewardManager; a interface apenas valida prévias e solicita transações. Custos/retornos de Forge e expansão são provisórios. A árvore de habilidades não recebe pontos funcionais por esta etapa. Para contratos e limitações por sistema, consulte `SYSTEMS/` e [Autoloads](TECHNICAL/AUTOLOADS.md).
