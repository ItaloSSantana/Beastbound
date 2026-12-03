# Mapa e progressão da campanha

## Estado

**Implementado e validado por testes automatizados:** tela de Mapa, navegação desde Aventura, seleção de capítulos e fases, estados iniciais, seletor de dificuldade e substituição confirmada de batalha.

**Parcial ou ainda não implementado:** salvar progresso entre sessões, regras definitivas de desbloqueio, conteúdo/balanceamento por fase, chefes jogáveis e trilhas ilustradas para os capítulos 2–4.

## Referência visual

A cena foi derivada de Map_Mobile_1080x1920_Difficulty_Open.tscn em BeastBoundAssets/Map_Mobile_1080x1920/screens/. O export define layout, dimensões, painéis, tipografia, barra de capítulos, trilha, marcadores e dropdown. Os SVGs do export foram copiados para map_assets/ sem substituir assets já existentes. A cena usa os arquivos de fonte Nunito Bold e Exo 2 Bold que já pertencem ao projeto.

Gameplay_Mobile_1080x1920_Updated.tscn definiu a posição do botão de Mapa na Aventura. O botão usa map_assets/ui/button_map.svg e seu estado pressionado usa o SVG correspondente. A composição do mapa continua editável em nós Godot; a tela não foi achatada em uma imagem.

## Dados e responsabilidade

- scripts/map/phase_data.gd: ID numérico da fase, capítulo, índice, quantidade de ondas e indicador visual de chefe.
- scripts/map/chapter_data.gd: nome, bioma, requisito informativo e dez fases do capítulo.
- scripts/map/map_data.gd: catálogo estático dos quatro capítulos exportados.
- scripts/map/map_progression.gd / Autoload MapProgression: estado de sessão, fase atual, fases concluídas, capítulos liberados e dificuldade escolhida por fase.
- scripts/map/map_controller.gd: traduz o estado em nós da cena e recebe interação; não determina regras de progresso.
- scripts/map/difficulty_selector.gd: abre/fecha as opções e pede ao Autoload para validar e guardar a escolha.
- GameManager continua sendo a única autoridade da batalha. Ele consulta a fase iniciada e configura o WaveManager; mapa e interface não simulam combate.

## Estado inicial e regras executadas

O catálogo contém quatro capítulos, cada qual com dez IDs numéricos (1-1 a 1-10, 2-1 a 2-10 etc.). No primeiro início da sessão:

- Capítulo 1 — Floresta Esmeralda: liberado.
- Capítulos 2–4 — Cavernas de Cristal, Vale das Cinzas e Montanhas Congeladas: começam bloqueados e são liberados em sequência ao concluir a fase 10 do capítulo anterior.
- 1-1 e 1-2: concluídas, conforme o estado visual do Figma.
- 1-3: fase atual.
- Fases após a atual: bloqueadas até a conclusão linear da fase anterior.
- Fase 10: recebe o marcador de chefe no mapa; concluí-la libera o próximo capítulo, mas a luta ainda não tem um inimigo ou mecânica de chefe próprios.

Fases atuais e concluídas podem ser iniciadas/revisitadas. Selecionar fase ou capítulo bloqueado apenas atualiza o painel informativo e não troca o combate nem a fase atual. Concluir a fase 10 marca o capítulo como concluído e libera a fase 1 do capítulo seguinte, se houver. A API `unlock_chapter` permanece disponível para requisitos adicionais futuros.

Cada PhaseData tem seu próprio wave_count. O valor inicial de catálogo é **15 em todas as fases**, limitado a 10–20. É um valor provisório para preparar o fluxo e não representa balanceamento final. O Figma mostra 15 ondas na fase 1-3. O WaveManager usa o total da fase ativa, e a interface de Aventura mostra esse total dinamicamente.

Normal começa liberada e selecionada por padrão. Difícil e Extremo começam bloqueadas. A escolha válida fica associada à fase durante a sessão; ainda não existem modificadores de atributos, inimigos ou recompensas por dificuldade.

## Fluxo de batalha e navegação

Aventura → botão Mapa → Map.tscn → MapProgression → GameManager → WaveManager configurado pela fase.

Abertura e saída do mapa apenas trocam a cena de apresentação. O Autoload GameManager, os inimigos, timers, pausa, repetição e recompensas permanecem na mesma instância. Ao iniciar uma fase diferente com batalha ativa, MapController abre um diálogo de confirmação. Cancelar preserva a batalha. Confirmar finaliza a recompensa da onda aberta uma vez, reinicia o mesmo GameManager com a fase escolhida e retorna à Aventura. O método GameManager.start_phase também recusa a substituição se não receber confirmação.

A navegação inferior usa scripts/ui/scene_navigation.gd, agora compatível com os nomes de abas das telas existentes e com os nomes usados no export do mapa. Missões e Loja continuam sem rota funcional.

## Limitações conhecidas

- O Autoload mantém progresso apenas em memória; fechar o jogo restaura o estado inicial.
- Os quatro capítulos têm dados e marcadores, mas somente a trilha sinuosa do capítulo 1 foi exportada. Os biomas dos capítulos 2–4 existem; suas rotas específicas precisam de assets próprios antes de liberar esses capítulos.
- Todos os totais de ondas permanecem provisórios em 15.
- A fase 10 libera o próximo capítulo ao concluir sua última onda. O marcador é visual; catálogo de chefe, combate de chefe e recompensas especiais não foram implementados.
- Modificadores e requisitos próprios de dificuldade permanecem configuráveis/pendentes.
- Os números e dados do cabeçalho seguem o export visual; não há progressão global do Domador nem carteira de Cristais ligada ao mapa.

## Testes

Testes executados com Godot 4.7.2:

- tests/test_map_progression.gd: catálogo, 10 fases por capítulo, IDs, estado inicial, limites das ondas, dificuldades, avanço linear e liberação do próximo capítulo ao concluir a fase 10.
- tests/test_map_integration.gd: botão da Aventura, abertura do mapa com combate avançando, preservação de fase/inimigos/recompensas, bloqueios, dropdown, Safe Area, retorno, confirmação de substituição e liberação do capítulo seguinte após vitória na fase 10.
- tests/test_global_combat.gd: preservação dos fluxos de pausa, repetição, equipe e combate global com total de ondas por fase.
- Testes existentes de recompensas, inventário e acabamento de Equipamentos também foram executados após a integração.

A execução headless registra avisos do ambiente ao tentar acessar o armazenamento de certificados e user://logs; os testes listados terminaram com zero falhas.
