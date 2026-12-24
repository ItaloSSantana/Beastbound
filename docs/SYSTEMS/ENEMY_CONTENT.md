# Conteúdo de inimigos e Bestiário — Etapa 5

## Atualização vigente — Floresta Esmeralda, 15/12/2026

Os checkpoints históricos abaixo descrevem a Etapa 5 antes da integração de conteúdo real. A campanha agora utiliza Espírito Silvestre (forest_spirit), Raiz Errante (wandering_root) e Treant Ancestral (ancient_treant), além de slime, cogumelos e Colosso/Guardião Esmeralda (emerald_guardian). O Treant aparece nas ondas finais de 1-8 e 1-9; a fase 1-10 tem encontro de chefe único. Composição permanece em CombatBalance/EnemyCatalog.

Cogumelos verde e vermelho compartilham species/reward ID mushroom; variante determinística pela fase, onda e índice. Verde: regeneração de 0,8% de HP escalado/s. Vermelho: mushroom_venom, intervalo 3 ataques, cooldown 6 s, multiplicador direto 0,85, chance 65%, duração 3 s, potência periódica de 12% do ataque escalado. poison integra StatusEffects.advance e horizonte de clock; dano reduzido por resist_poison. Espírito converte ataque em 90% magia/10% natureza. Raiz possui maior defesa e menor cadência; Treant usa varredura em área (0,65, intervalo 4, cooldown 10 s, 30% de lentidão por 2 s, potência 0,15).

Colosso mantém ataque em área a cada quatro ataques; fase aos 65% HP multiplica defesa por 1,15, aos 30% restaura defesa e multiplica ataque por 1,15. Valores provisórios. HUD exclusivo e atlas animado lateral com largura limitada; sprites e efeitos separados. Pacotes de arte podem exigir extração local, com fallback quando ausentes.

Validação: código integrado, capturas e verificações manuais intermediárias; regressão das mecânicas novas e paridade do simulador Python pendentes. A Etapa 5 descrita abaixo é histórico, não garantia de que as composições ainda sejam idênticas.

## Catálogo data-driven

As definições vivem em `resources/enemies`, `enemy_abilities`, `enemy_passives`, `boss_phases`, `regions`, `encounters` e `enemy_rewards`. `EnemyContentCatalog` carrega Resources e resolve IDs estáveis. `EnemyDefinition` separa ficha-base de `CombatantData`, que permanece sendo a instância mutável usada no combate. O catálogo aceita categorias comum/elite/chefe, famílias, região, resistências/fraquezas, habilidades, passivas de atributos, efeitos, recompensas e chave/caminho visual.

Para adicionar uma criatura declarativa, criar um `EnemyDefinition` e seus Resources associados; os atributos, resistência e fraquezas são copiados para a instância. `EnemyPassiveDefinition.stat_modifiers` usa as fontes existentes de `CombatAttributes`, sem nova fórmula. `EnemyAbilityDefinition` configura gatilho por intervalo ou limiar de HP, cooldown, multiplicador, área, chance/duração/potência de efeito, escudo, imunidade e telegraph. O resolvedor de habilidades e o temporizador continuam sob `GameManager` para reaproveitar eventos, estados e sincronização já existentes.

## Composição e regiões

`RegionDefinition` associa nome, cenário, parallax, música, lista de inimigos/materiais, chefe, efeitos ambientais e identidade visual. Os recursos das quatro regiões apontam para os biomas já disponíveis. Campos sem asset ou sistema ativo ficam vazios/metadados; esta etapa não cria áudio, arte nem efeitos ambientais definitivos.

`EncounterRule` pode substituir a composição de uma onda ou acrescentar elite por intervalo. Sem regra aplicável, `EnemyCatalog` usa `CombatBalance.composition()` como fallback. As composições existentes dos quatro capítulos e dez fases foram verificadas em todas as ondas: nenhuma divergência. `demo_elite_wave` só substitui a onda do capítulo 0, uma rota demonstrativa; não é conteúdo da campanha. `elite_slime` e `practice_warden` são `development_only` e não aparecem no catálogo público.

## Chefes e elites

`CombatantData` mantém metadados de classificação/família, habilidades, resistências, escudo e fase de chefe. A habilidade de elite de exemplo causa dano e aplica lentidão. O chefe demonstrativo verifica fase por limiar de HP, escudo e imunidade temporária. Os quatro chefes da campanha mantêm base, multiplicadores, XP, ataques em área e resistências anteriores; parâmetros antigos foram movidos para Resources para evitar aplicação duplicada.

`combat_scene_presenter.gd` encaminha sinais de habilidade e fase para `combat_ui.gd`; o feedback reutiliza a interface atual. Não foram adicionadas fórmulas de dano ou mudanças de balanceamento. A renderização utiliza caminhos visuais existentes/fallbacks; artes próprias, efeitos novos e componentes visuais definitivos de chefe permanecem pendentes de direção artística.

## Bestiário

O Bestiário abre por um atalho na tela de Perfil, como overlay que bloqueia interação atrás dele; não adiciona aba à TabBar. Categorias: todos, comuns, elites e chefes. Antes da primeira aparição, a ficha oculta detalhes; após encontro, exibe descrição, região, atributos-base, resistências, fraquezas, habilidade/passiva/efeito e recompensas configuradas. A interface apresenta descoberta, contagem de derrotas e regiões pelo catálogo real.

Na revisão visual de 24/12/2026, o overlay recebeu cabeçalho compacto, filtros e cartões alinhados ao frame Figma de Bestiário. Os dados continuam ligados ao catálogo e ao manager atuais. A captura de validação usa perfil sem descobertas e, corretamente, apresenta nomes e fichas ocultos.

`BestiaryManager` salva `user://bestiary_state.cfg`. Descoberta só é registrada para IDs definidos. A derrota aceita passa pelo `RewardManager`, compartilha sua transação do `SaveManager` e usa o mesmo evento idempotente da recompensa, evitando contagem duplicada em retries. O schema atual é v1; o arquivo corrompido é reportado e os detalhes não são inferidos.

## Validação e limites

`tests/test_stage5_content.gd`: 47 verificações sobre recursos públicos, referências de região, recompensas/XP antigos, composições, multiplicadores, elite isolada, habilidade/passiva funcionais, fase/escudo/imunidade, Bestiário e tela. Também executados `test_rewards.gd`, `test_campaign_reward_integration.gd`, `test_campaign_ui_integration.gd`, `test_player_profile.gd`, `test_player_settings.gd`, `test_tutorial_manager.gd` e `test_persistent_shell.gd`; importação e boot headless passaram no Godot 4.7.2.

Limitações: efeitos ambientais e áudio ainda são referências de metadados, não efeitos jogáveis; regra de encontros de produção fica no catálogo antigo até um futuro conteúdo aprovado; elite é exemplo isolado; atributos exibidos são a ficha-base, não escala de fase; Bestiário não tem arte definitiva nem validação visual/manual ou em Android. A Etapa 6 não foi iniciada. Balance Lab, parâmetros de produção, main, merge e push não foram alterados.
