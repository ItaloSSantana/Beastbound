# Roadmap — ciclo de balanceamento e progressão

1. Consolidação visual: checkpoint 986c3cc integrado à dev após usuário reportar regressão sem falhas. Main preservada. Design System Esmeralda mantido.
2. Balance Lab V2: arquitetura experimental em `feature/balance-lab-v2`; o usuário pausou o balanceamento para concluir primeiro a progressão real. Nenhuma busca ou alteração de parâmetros ocorreu durante a Etapa 1.
3. **Etapa 1 concluída nesta branch:** campanha independente Normal/Difícil/Extremo, recrutamento de heróis, apresentações persistentes, integração de recompensas e migração de saves; ver [Progressão](SYSTEMS/PROGRESSION.md).
4. Próximo: retomar validação/calibração do Balance Lab somente por solicitação; o simulador independente deve seguir [seu contrato de progressão](TECHNICAL/PROGRESSION_SIMULATOR_CONTRACT.md).
5. Conteúdo: inimigos por região, variedade de ondas, onboarding e novos requisitos somente após aprovação de escopo.
6. Robustez: saves recuperáveis, progressão offline, loja e demais sistemas depois de estabilizar ciclo principal.
7. Alpha Android: exportação, safe area, desempenho, memória, bateria e testes manuais.

PvP, guildas, monetização e expansão ampla de elenco não são prioridades atuais. Balanceamento segue pausado e nenhum commit desta etapa deve ser integrado à `main` sem instrução do usuário.
