# Campanhas por dificuldade

MapProgression guarda uma campanha separada para cada ID de `DIFFICULTY_IDS`. Com o conteúdo atual, cada dificuldade contém quatro capítulos e cada capítulo dez fases. Normal começa liberado em 1-1; Difícil começa bloqueado e é liberado após Normal 4-10; Extremo é liberado após Difícil 4-10. Cada campanha recém-liberada começa no próprio 1-1.

Fases, capítulos, cursor, conclusão e marcadores de primeira recompensa são isolados por dificuldade. Uma fase concluída pode ser repetida; isso não avança nem reinicia o cursor. O jogador pode voltar para uma dificuldade anterior para farm, e selecionar outra dificuldade não muda heróis, equipe, nível/XP, equipamentos, talentos, habilidades, vínculos, missões, inventário, moeda, energia ou materiais.

O modal de desbloqueio oferece iniciar a nova dificuldade ou continuar na dificuldade anterior, usando a última fase concluída para repetição quando não há cursor seguinte. Após concluir Extremo, um modal encerra a campanha atualmente disponível e leva ao Mapa; não há endgame implementado.

Os multiplicadores de combate continuam nas tabelas existentes de CombatBalance. Esta implementação não altera atributos ou parâmetros de balanceamento. O seletor do Mapa mostra requisito e totais por dificuldade.

Formato persistente e migração: [Migração de saves](../TECHNICAL/SAVE_MIGRATION.md). Contrato da simulação independente: [Progressão do simulador](../TECHNICAL/PROGRESSION_SIMULATOR_CONTRACT.md).
