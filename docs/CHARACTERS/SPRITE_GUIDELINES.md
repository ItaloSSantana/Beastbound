# Sprites e animações
Padrão inicial aprovado: 12 FPS, 12 quadros de caminhada e 12 de ataque básico por herói, 24 no total. Cada sequência dura 1 segundo na velocidade nominal. Caminhada em loop; ataque sem loop, com preparação, impacto e recuperação. Duas linhas de 12 colunas, fundo transparente PNG, personagem voltado à direita. Idle, dano, derrota e habilidades especiais ficam para etapa posterior.

## Critérios técnicos propostos
Células uniformes, margem suficiente para armas e efeitos, nenhum corte ou sobreposição entre quadros, escala e ponto de ancoragem dos pés consistentes. Conferir alpha real e remover resíduos de fundo; verificar contagem, continuidade, alinhamento e estabilidade de arma/rosto. Separar efeitos de combate quando necessário na produção final. Resolução por célula e escala em jogo a definir após teste no Godot 4.7.2. Não confundir FPS visual com frequência de ataques: o motor controla o tempo de combate e o evento de dano.

## Estado
Spritesheets conceituais geradas na conversa; não importadas nem validadas. Serenna ainda precisa da ampliação para 12+12 confirmada. Proposta de organização futura: assets/characters/<id>/, respeitando a estrutura real do projeto na integração. Validar caminhada, ataque, troca de equipe, navegação e reinícios sem deslocamento acumulado.
