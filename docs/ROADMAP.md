# Roadmap — ciclo de balanceamento e progressão

1. Consolidação visual: checkpoint 986c3cc integrado à dev após usuário reportar regressão sem falhas. Main preservada. Design System Esmeralda mantido.
2. Balance Lab V2: arquitetura experimental em `feature/balance-lab-v2`; o usuário pausou o balanceamento para concluir primeiro a progressão real. Nenhuma busca ou alteração de parâmetros ocorreu durante a Etapa 1.
3. **Etapa 1 concluída nesta branch:** campanha independente Normal/Difícil/Extremo, recrutamento de heróis, apresentações persistentes, integração de recompensas e migração de saves; ver [Progressão](SYSTEMS/PROGRESSION.md).
4. **Etapa 2 implementada nesta branch:** Reserva, expansão provisória, roteamento configurável de loot, comparação/transferência e Fabricar/Desmontar no Ferreiro; custos e retornos precisam de aprovação de balanceamento. Ver [Inventário](SYSTEMS/INVENTORY.md), [Ferreiro](SYSTEMS/FORGE.md) e [Loot automático](SYSTEMS/AUTO_LOOT.md).
5. **Etapa 3 concluída nesta branch:** estimativa de farm offline baseada em histórico real, retorno com resgate, checkpoint seguro, SaveManager atômico, journal, snapshots e recuperação. A Etapa 4 habilita moedas e drops elegíveis via catálogos de produção; ver [Progressão offline](SYSTEMS/OFFLINE_PROGRESSION.md) e [Arquitetura de saves](TECHNICAL/SAVE_ARCHITECTURE.md).
6. **Etapa 4 concluída:** perfil/nível de conta, estatísticas com contagem iniciada nesta versão, configurações funcionais, backup local, onboarding e ajuda contextual, tela de boot e recompensas offline fiéis aos resolvedores ativos. Consulte [Experiência do jogador](SYSTEMS/PLAYER_EXPERIENCE.md).
7. **Etapa 5 concluída nesta branch:** catálogo de conteúdo de inimigos em Resources, regras de encontro opcionais, exemplo de elite isolado, componentes configuráveis de chefes, metadados regionais e Bestiário persistente no Perfil. Consulte [Conteúdo de inimigos e Bestiário](SYSTEMS/ENEMY_CONTENT.md).
8. Etapa 6 (conquistas, estatísticas/histórico de batalha, presets e objetivos/coleções) ainda não iniciada.
9. Robustez futura: sincronização externa, refinamento das transações legadas e Loja somente em etapa própria.
10. Alpha Android: exportação, safe area, desempenho, memória, bateria e testes manuais.

PvP, guildas, monetização e expansão ampla de elenco não são prioridades atuais. Balance Lab/Optimizer permanecem pausados; os resultados históricos não modelam a progressão offline desta branch e não devem ser usados para conclusões econômicas até atualização separada do simulador. Não alterar parâmetros de produção nem integrar à `main` sem instrução do usuário.
