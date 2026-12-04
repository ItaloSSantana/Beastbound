# Game design: estado observado e intenção

Este documento descreve o que o código executa hoje. Ideias de design sem uma implementação correspondente são marcadas como pendentes; não são regras ativas do jogo.

## Regras implementadas

- Combate automático com fases/estados, timers, ondas e composição de inimigos configurada por capítulo, fase, onda e dificuldade.
- Quatro capítulos com dez fases cada. A conclusão de fase avança linearmente; concluir a fase 10 libera o capítulo seguinte.
- A fase 10 tem encontro com chefe na última onda, configurado pelos catálogos de combate.
- A campanha é salva localmente. Uma instalação sem arquivo de progresso começa em 1-1, sem fases concluídas.
- O elenco tem cinco perfis; a equipe de combate aceita até dois heróis. Recompensas de onda distribuem XP aos participantes.
- XP para o próximo nível segue `80 + 20 × max(0, nível − 1)`. O código atualiza nível/XP, mas não recalcula atributos por nível.
- Inventário recebe itens e permite selecionar, bloquear e descartar. O conteúdo de equipe, perfis e inventário não é salvo entre execuções.

## Conteúdo configurado, porém incompleto

`CombatBalance` define de 10 a 20 ondas por índice de fase: 10, 10, 10, 12, 12, 12, 15, 15, 15 e 20. Difícil/Extremo têm modificadores codificados, mas começam bloqueadas; não foi encontrado fluxo ativo que as desbloqueie.

Equipamentos, crafting, uso de itens, habilidades ativas de herói e abas Missões/Loja não têm fluxo de jogo conectado. Cartões/slots e alguns controles são apenas apresentação ou feedback.

## Intenção de design

Balanceamento final, progressão de atributos por nível, requisitos de dificuldade, receitas, efeitos de equipamentos e conteúdo próprio de capítulos podem ser decisões futuras. Até serem aprovadas e implementadas no código, não alteram as regras descritas acima.