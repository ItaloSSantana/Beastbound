# Arquitetura

## Fontes de estado

`project.godot` declara quatro autoloads:

| Autoload | Responsabilidade observada |
| --- | --- |
| `GameManager` | Instancia `scripts/combat/combat_manager.gd`; mantém simulação, estado da batalha, ondas e timers. |
| `MapProgression` | Mantém catálogo/estado da campanha e salva progresso e dificuldade em `user://map_progression.cfg`. |
| `HeroRoster` | Mantém perfis, seleção, equipe e XP durante a execução atual. |
| `RewardManager` | Autoridade de moeda, loot, Inventário/Reserva, expansão, equipamento, transações do Ferreiro e save de economia v3. |

`GameManager` é a autoridade única da batalha. `WaveManager` agenda ondas; `CombatBalance` calcula composições/atributos; `EnemyCatalog` cria unidades; `CombatantData` contém atributos e regras de dano/efeitos.

## Fluxo de início e apresentação

`MapController` valida a fase escolhida e pede confirmação ao substituir uma batalha ativa. A chamada chega ao `GameManager`, que configura o `WaveManager` para a fase. `combat_scene_presenter.gd` conecta os sinais do manager à `combat_ui.gd` e `JourneyController`.

A navegação troca a cena de apresentação, não o autoload. Uma batalha não pausada continua avançando quando o Mapa ou outra tela está aberta. Ao voltar à Aventura, o presenter consulta o estado mantido pelo manager e recompõe as vistas. Essa reconstrução reinicia elementos puramente visuais da caminhada/cenário.

## Persistência e limites

`MapProgression` persiste campanha em `user://map_progression.cfg`; `HeroRoster` persiste equipe/perfis e progressão; `RewardManager` persiste economia e inventário em `user://economy.cfg` schema v3. Auto Loot mantém configuração separada em `user://auto_loot_rules.cfg`. Ainda são saves de sistema separados: não existe transação global/backup que recupere corrupção nem retomada exata da batalha após reiniciar.

Inventário, Reserva, expansão, roteamento seguro de recompensas, comparação/transferência de equipamentos e fabricação/desmontagem são coordenados por RewardManager; a interface apenas valida prévias e solicita transações. Custos/retornos de Forge e expansão são provisórios. A árvore de habilidades não recebe pontos funcionais por esta etapa. Para contratos e limitações por sistema, consulte `SYSTEMS/` e [Autoloads](TECHNICAL/AUTOLOADS.md).
