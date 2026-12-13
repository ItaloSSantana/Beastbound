# Contrato de progressão para o simulador independente

Este documento registra as regras reais do jogo para futura reprodução no simulador. Nenhuma simulação, otimização ou alteração de balanceamento foi realizada como parte da Etapa 1.

## Estado e avanço

- Manter os estados de campanha independentes para `normal`, `hard` e `extreme`.
- Cada novo estado começa em 1-1. Os quatro capítulos atuais têm dez fases cada; contar os dados de MapData em vez de codificar esse total quando possível.
- Uma fase só pode ser iniciada se sua dificuldade estiver liberada e a fase estiver concluída/revisitável ou for o cursor atual em capítulo liberado.
- Primeira conclusão marca a fase e move o cursor. Completar a última fase do capítulo libera o próximo capítulo. Completar 4-10 libera a próxima dificuldade (Normal→Hard→Extreme), sem copiar progresso.
- Replay de fase concluída não move o cursor e não é first-clear. O jogador pode selecionar dificuldade anterior e repetir sua última fase concluída para farm.
- Completar 4-10 em Extreme encerra a campanha de conteúdo atual; não iniciar fases/endgame inexistentes.

## Recrutamento

- Tigran/Maeron e Fyra/Nyrelle começam disponíveis; IDs em saves/código permanecem legados `tigran` e `fyra`.
- Luma/Serenna: primeira conclusão de Normal 1-3; Brutus/Bramor: Normal 1-5; Niko/Dastan: Normal 1-7.
- Replays, dificuldades diferentes, navegação e carregamento não disparam novamente o recrutamento.
- Só heróis recrutados podem compor equipe, participar de combate, ganhar XP, receber talento, equipamento ou loadout. Nova conta tem equipe inicial Maeron + Nyrelle.

## Recompensas e missões

- Inimigo/onda/baú seguem seus catálogos reais e não são substituídos por recompensas de progresso.
- Jornada `unique_phases` conta primeiras conclusões `(difficulty, phase)`; `chapters` conta capítulos concluídos por dificuldade. Métricas diárias/semanais `phases` podem contar replay como atualmente configurado.
- Recompensas adicionais de primeira fase/capítulo/dificuldade têm catálogo estrutural, mas estão desligadas sem valores aprovados. Respeitar recibos idempotentes antes de creditar recurso.
- Não tratar um marco já persistido como novo ao carregar. Pendências de apresentação podem ser apresentadas uma vez e então consumidas.

## Fora do contrato atual

Não simular a tela/modal, salvo custos de escolha de menu quando já presentes no perfil do agente. Não há Loja, gacha, desbloqueio de heróis por moeda, endgame ou recompensas adicionais habilitadas. A disponibilidade de uma missão de campanha não pode ser convertida em prêmio novo sem consultar os dados de produção.

## Etapa 2 — economia e equipamentos fora do modelo

O Balance Optimizer/simulador não aplica atualmente Reserva, custos e níveis de expansão, regras de Loot automático, receitas, materiais/custos do Ferreiro, desmontagem, transferência entre heróis ou configuração de armazenamento. Os valores da expansão, fabricação e retorno da desmontagem no jogo estão marcados como provisórios. Não usar saídas do simulador como evidência sobre eficiência dessas funções, nem afirmar equivalência até implementar e validar um contrato específico com as regras reais do RewardManager.

## Etapa 3 — progressão offline fora do modelo

O jogo agora estima fazendas offline apenas a partir de tentativas reais recentes, fase concluída e configuração da equipe compatível; usa limite inferior de Wilson e duração média real. Esse comportamento não existe no simulador independente. Além disso, o `RewardManager.roll_enemy_rewards()` ativo retorna XP sem moeda/itens, ao passo que os resultados históricos do simulador podem modelar economia simplificada. Portanto, os resultados anteriores não são comparáveis à economia após Etapa 3. Não ajuste balanceamento ou credite a eficiência offline com base no simulador até que sua política, incerteza e integração sejam atualizadas e validadas em tarefa separada.
