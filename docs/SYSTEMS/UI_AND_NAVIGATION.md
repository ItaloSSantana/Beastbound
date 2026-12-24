# Interface e navegação

## Cenas

- Aventura — `Gameplay_Mobile_1080x1920.tscn`.
- Mapa — `scenes/map/Map.tscn`.
- Heróis — `Heroes.tscn`; cabeçalho, seletor e navegação são fixos, enquanto personagem/equipamentos visuais, atributos e equipe compartilham a área central rolável. A terceira aba exibe `Inventário` e continua usando o nó legado `Aba_Equipamentos` para acionar a rota existente de `Equipment.tscn`.
- Inventário — `Equipment.tscn` (nome de cena legado).

`InventoryExpanded.tscn` não é a tela oficial e não integra as rotas do shell. A Forja é um modal sobre o Inventário, com abas internas de Aprimorar, Reforjar, Fabricar e Desmontar; Reserva, expansão, regras de Loot e transferência de equipamento também abrem overlays dentro do fluxo atual.

## Rotas

O cabeçalho e a navegação Figma são compartilhados pelas rotas principais. Habilidades, detalhes completos e Forja são páginas internas em tela inteira e ocultam os controles globais até o fechamento. Modais em formato de folha desenham acima dos controles globais e bloqueiam seus toques enquanto abertos. A ordem de desenho está centralizada em `scripts/ui/ui_layers.gd`.

O shell `Main.tscn` mantém uma barra inferior e um cabeçalho globais nas três telas principais; o cabeçalho usa os recursos visuais do Inventário e atualiza moedas pelo sinal de `RewardManager`. O Mapa conserva seu cabeçalho local. Avatar, nome, nível, XP do jogador e gemas preservam os valores de apresentação existentes, sem um sistema global funcional correspondente. A aprovação visual manual da etapa 2 permanece pendente.

As rotas do shell carregam cenas sob demanda, sem cache de instâncias: a tela anterior é removida e liberada, inclusive seus sinais e animações vinculados a nós. Cada instância migrada tem removidos cabeçalho, barra e controlador locais substituídos; o Mapa mantém o cabeçalho próprio. Para adicionar uma tela, registre sua cena em `ROUTES`, defina a aba ativa em `_update_selected` e mantenha seu conteúdo independente da navegação local. O combate e as recompensas permanecem nos autoloads.

`ProgressionEventOverlay` é um CanvasLayer sob `Main.tscn`, acima das telas do shell. Enfileira recrutamentos, desbloqueios de dificuldade e conclusão da campanha. Seu modal bloqueia pointer/touch e a TabBar sem pausar GameManager. Os recrutamentos são confirmados pela fila do HeroRoster; dificuldades e campanha vêm da fila persistente do MapProgression. O recrutamento oferece visualizar o herói ou continuar; o desbloqueio oferece começar na dificuldade recém-liberada ou continuar/farmar a dificuldade atual; o fim do Extremo pode abrir o Mapa. Ações só mudam rota/dificuldade após validação.

Modais de descarte, expansão, Loot e transferência bloqueiam interação com a tela subjacente enquanto estão abertos. A Safe Area desloca os componentes persistentes pelos insets informados pelas telas. Inventário, Reserva, capacidades, recursos e instâncias de itens são persistidos por RewardManager em `user://economy.cfg` schema v3; regras de Loot usam arquivo separado. Saves continuam separados por sistema e não há backup transacional global. Aprovação visual/Android depende da validação da etapa em que cada tela foi entregue.

`scripts/ui/scene_navigation.gd` é o controlador compartilhado pelas abas inferiores. Está anexado à Aventura, Heróis, Mapa e Inventário. Aventura, Heróis e Inventário têm rotas configuradas; tocar na aba da cena atual não recarrega a tela. As abas de Missões e Loja continuam visuais sem destinos implementados, pois não há cenas correspondentes integradas.

O Inventário antes não tinha o controlador, então suas abas inferiores não abriam outra tela. As abas desenhadas na Aventura também estavam sem integração com esse controlador. As duas cenas agora usam o fluxo central e reconhecem os nomes próprios dos seus nós. A tela de Mapa e Heróis continuam usando a mesma implementação; o botão MAPA da Aventura abre `scenes/map/Map.tscn`, que também pode voltar à Aventura.

Os Autoloads sobrevivem à troca de cenas. Portanto, quantidades e bloqueios do Inventário continuam no `RewardManager`, assim como o estado de combate e campanha em seus controladores globais. O Inventário atualiza os cartões ao conectar seus sinais uma única vez por instância de cena. Seleção, filtro, modo múltiplo e rolagem são transitórios e reiniciam quando a tela é reconstruída.

## Safe Area e feedback

`scripts/ui_safe_area.gd` aplica insets de Safe Area no Android às cenas que o referenciam. A tela oficial de Inventário mantém o script da cena e o conteúdo atual; o modal de confirmação é centralizado sobre a viewport. Veja [Microanimações](MICROANIMATIONS.md) para o padrão de pressionamento usado pelos controles.


## Recursos visuais das telas internas

`scripts/ui/figma_screen_skin.gd` centraliza superfícies 9-slice, ícones e fundos extraídos do Figma em `ui/figma_screens/`. Os controladores mantêm seus sinais e dados. Os fundos já incluem o desfoque e a tonalidade da referência e não recebem uma segunda camada de sombra. Para cartões em coordenadas compactas (390 unidades), `compact_surface()` usa superfícies nativas com preenchimento, borda e raio derivados do painel Figma, pois comprimir os cantos 9-slice de 1080 px sobrepõe suas bordas. O Mapa mantém os cenários dos demais capítulos. Aventura e a interface global preservam seus componentes próprios.

Na revisão de 24/12/2026, Configurações e Bestiário foram ajustados a composições compactas; Conquistas e Objetivos usam títulos, resumo/filtro e cartões no padrão dos frames. Capturas gráficas dessas quatro telas e resultados dos testes estão em `docs/TECHNICAL/TESTING.md`. “Sobre o Jogo” existe como frame no Figma, mas ainda não tem rota dedicada no shell. Forja e Vínculos permanecem acessíveis nos fluxos atuais, não como novas abas globais.
