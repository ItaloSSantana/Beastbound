# Roadmap — ciclo de balanceamento e progressão

1. Consolidação visual: checkpoint 986c3cc integrado à dev após usuário reportar regressão sem falhas. Main preservada. Design System Esmeralda mantido.
2. Balance Lab V2: arquitetura experimental em `feature/balance-lab-v2`; o usuário pausou o balanceamento para concluir primeiro a progressão real. Nenhuma busca ou alteração de parâmetros ocorreu durante a Etapa 1.
3. **Etapa 1 concluída nesta branch:** campanha independente Normal/Difícil/Extremo, recrutamento de heróis, apresentações persistentes, integração de recompensas e migração de saves; ver [Progressão](SYSTEMS/PROGRESSION.md).
4. **Etapa 2 implementada nesta branch:** Reserva, expansão provisória, roteamento configurável de loot, comparação/transferência e Fabricar/Desmontar no Ferreiro; custos e retornos precisam de aprovação de balanceamento. Ver [Inventário](SYSTEMS/INVENTORY.md), [Ferreiro](SYSTEMS/FORGE.md) e [Loot automático](SYSTEMS/AUTO_LOOT.md).
5. Próximo: Etapa 3 — somente por solicitação, conforme o plano do projeto. Balance Lab permanece pausado; seu simulador independente não modela ainda os novos fluxos econômicos.
6. Conteúdo: inimigos por região, variedade de ondas, onboarding e novos requisitos somente após aprovação de escopo.
7. Robustez: saves recuperáveis, progressão offline, loja e demais sistemas depois de estabilizar ciclo principal.
8. Alpha Android: exportação, safe area, desempenho, memória, bateria e testes manuais.

PvP, guildas, monetização e expansão ampla de elenco não são prioridades atuais. Balanceamento segue pausado e a Etapa 2 não deve alterar parâmetros de produção nem ser integrada à `main` sem instrução do usuário.
