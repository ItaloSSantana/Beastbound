# Backlog de qualidade — 2026-12-20

Baseado em [Auditoria](GAME_QUALITY_AUDIT.md). Nenhuma implementação de jogo autorizada neste lote. Prioridades indicam ordem proposta, sujeita à aprovação. UX cobre operação e compreensão. Avaliação estética da UI foi excluída.

## 1. Correções obrigatórias e condições de distribuição

| Ordem | Item | Ação e critério de saída |
| --- | --- | --- |
| 1 | QA-02 · P1 para distribuição | Informar que autenticação e recuperação são mock de desenvolvimento. Aceitar quando documentação e interface não sugerirem envio de e-mail real. Provedor real é futuro e está fora deste backlog de correções. |
| 2 | QA-01 · P2 condicional | Injetar falha de entrega e reiniciar com save isolado. Se reproduzido, corrigir durabilidade junto à origem e validar entrega exatamente uma vez após duas reaberturas. Se não reproduzido, registrar evidência e manter monitoramento. Não há perda confirmada. |

## 2. Padronizações necessárias

| Ordem | Item | Ação e critério de saída |
| --- | --- | --- |
| 3 | QA-06 · P2 | Explicar indisponibilidade do modo de conta e documentar o argumento de desenvolvimento. Validar entendimento e ausência de promessa de funcionalidade real. |
| 4 | QA-09 · P3 | Marcar checkpoints históricos e vincular regras/rotas vigentes. Conferir links e instruções em fluxo ativo. |
| 5 | QA-07 · P2 | Mapear consumidores do fallback de serviços. Migrar apenas dependências comprovadamente inadequadas, mantendo execução isolada e shell cobertos. |

## 3. Melhorias recomendadas

| Ordem | Item | Ação e critério de saída |
| --- | --- | --- |
| 6 | QA-03 · P2 | Medir atualização do texto de baú. Caso custo relevante, atualizar por evento ou mudança de valor. Manter texto e disponibilidade corretos ao regenerar energia. |
| 7 | QA-04 · P2 | Medir refresh de Missões com lista populada. Se relevante, separar relógio de atualização de cards. Validar eventos, resets e resgates sem atraso. |
| 8 | QA-05 · P2 | Medir consultas de teclado com e sem foco em Android. Se necessário, suspender trabalho sem editor focado. Validar teclado, cancelamento e campo visível. |
| 9 | QA-10 · P3 | Conduzir teste de primeiro acesso com tarefas de equipe, combate, item e retorno offline. Registrar dúvidas e taxa de conclusão antes de mudar instruções. |

## 4. Melhorias opcionais

| Ordem | Item | Ação e critério de saída |
| --- | --- | --- |
| 10 | QA-08 · P3 | Mapear hashes duplicados, referências por UID, importação e caminhos dinâmicos. Somente consolidar recursos comprovadamente equivalentes após aprovação e teste de importação. Nenhuma exclusão autorizada aqui. |

## 5. Funcionalidades futuras

Provedor de autenticação de produção, caso venha a ser definido, exige projeto próprio de segurança, recuperação e isolamento. Não há backend, monetização ou novos sistemas propostos neste lote.

## Sequência e verificação

- Primeiro esclarecer QA-01 e comunicar QA-02/06. Preservar saves e usar ambiente isolado para falhas.
- Em seguida alinhar documentação e dependências de apresentação. Testar rotas independentes e shell se houver alteração funcional.
- Medir QA-03–05 antes de otimizar. Sem medição não há gargalo confirmado.
- Fazer avaliação de UX guiada em aparelho e revisar candidatos de assets por último.
- Cada lote exige aprovação do usuário e testes proporcionais ao impacto. Alterações de transação ou persistência exigem testes de falha, recuperação e isolamento A/B/A.

## Checkpoint parcial — 2026-12-20

QA-01 recebeu fila persistente com isolamento por conta e teste de restauração. Falta garantir atomicidade entre todos os produtores e a fila em uma queda. QA-03–05 permanecem sem gargalo gráfico comprovado. A medição headless está na auditoria. QA-08 permanece sem remoções seguras comprovadas. QA-10 requer sessão manual com novo jogador. Nenhum ajuste de balanceamento ou autenticação de produção foi realizado.
### Segundo lote

Recompensa de inimigo e conquistas passam pela mesma transação. Persistem caminhos secundários fora dessa transação. Reproduzir interrupções entre origem e publicação antes de fechar QA-01. Regressão 105/105. Sonda gráfica e headless executadas, sem evidência suficiente para otimização. Roteiro manual na auditoria.

## Estado final da etapa

- QA-01: concluída e validada nos pontos instrumentados, com 29/29 encerramentos reais e 1/1 teste de troca de conta. Regressão 105/105.
- QA-02, QA-07 e QA-08: adiadas intencionalmente. Backend e alterações de assets fora do escopo; fallback de cenas preservado.
- QA-03–05: adiadas intencionalmente. Sessões gráficas de 5/15/30 min não comprovaram gargalo específico. Crescimento de objetos permanece em observação, sem causa demonstrada.
- QA-06 e QA-09: concluídas na documentação.
- QA-10: depende de validação manual pelo usuário. Roteiro na auditoria.
- Android, teclado e bateria: dependem de dispositivo físico.

## Encerramento da investigação de objetos — 2026-12-20

- Concluída e validada a correção de retenção de Tweens por callbacks que vinculavam o próprio objeto. Os callbacks agora usam IDs. Teste focado de liberação aprovado.
- Medição gráfica de 5 min: 2.899 → 2.958 objetos, com pico amostrado de 2.975, contra 2.953 → 3.663 antes. Sessão de 90 s com navegação e descarregamento sem nós órfãos. Detalhes na auditoria.
- Dependem de validação manual a experiência do jogador e de dispositivo físico Android o desempenho, teclado e bateria. Backend e demais melhorias opcionais permanecem adiados. Sessões de 15/30 min após a correção não foram medidas.

## Encerramento técnico — retenção de Tweens

- Concluída e validada nas sessões gráficas de 15 e 30 minutos. Objetos estabilizados na faixa observada; memória estática ainda apresentou crescimento gradual sem vazamento residual de Tween comprovado. Ver limites na auditoria.
- Regressão de confirmação 106/106 aprovada após uma falha intermitente de iluminação no primeiro lote, seguida de três aprovações isoladas. Erro ambiental do certificado Windows tratado explicitamente no executor.
- Pendências futuras de validação são a experiência manual do jogador e Android físico.
