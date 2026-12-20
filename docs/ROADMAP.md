# Roadmap — ciclo de balanceamento e progressão

1. Consolidação visual: checkpoint 986c3cc integrado à dev após usuário reportar regressão sem falhas. Main preservada. Design System Esmeralda mantido.
2. Balance Lab V2: arquitetura experimental em `feature/balance-lab-v2`; o usuário pausou o balanceamento para concluir primeiro a progressão real. Nenhuma busca ou alteração de parâmetros ocorreu durante a Etapa 1.
3. **Etapa 1 concluída nesta branch:** campanha independente Normal/Difícil/Extremo, recrutamento de heróis, apresentações persistentes, integração de recompensas e migração de saves; ver [Progressão](SYSTEMS/PROGRESSION.md).
4. **Etapa 2 implementada nesta branch:** Reserva, expansão provisória, roteamento configurável de loot, comparação/transferência e Fabricar/Desmontar no Ferreiro; custos e retornos precisam de aprovação de balanceamento. Ver [Inventário](SYSTEMS/INVENTORY.md), [Ferreiro](SYSTEMS/FORGE.md) e [Loot automático](SYSTEMS/AUTO_LOOT.md).
5. **Etapa 3 concluída nesta branch:** estimativa de farm offline baseada em histórico real, retorno com resgate, checkpoint seguro, SaveManager atômico, journal, snapshots e recuperação. A Etapa 4 habilita moedas e drops elegíveis via catálogos de produção; ver [Progressão offline](SYSTEMS/OFFLINE_PROGRESSION.md) e [Arquitetura de saves](TECHNICAL/SAVE_ARCHITECTURE.md).
6. **Etapa 4 concluída:** perfil/nível de conta, estatísticas com contagem iniciada nesta versão, configurações funcionais, backup local, onboarding e ajuda contextual, tela de boot e recompensas offline fiéis aos resolvedores ativos. Consulte [Experiência do jogador](SYSTEMS/PLAYER_EXPERIENCE.md).
7. **Etapa 5 concluída nesta branch:** catálogo de conteúdo de inimigos em Resources, regras de encontro opcionais, exemplo de elite isolado, componentes configuráveis de chefes, metadados regionais e Bestiário persistente no Perfil. Consulte [Conteúdo de inimigos e Bestiário](SYSTEMS/ENEMY_CONTENT.md).
8. **Etapa 6 implementada nesta branch:** conquistas e objetivos permanentes, coleções, telemetria/histórico de combate, estatísticas ao vivo opcionais e presets seguros de build. Após correções de fixtures e da interface, a regressão consolidada executou 81 scripts em perfis isolados, sem falhas nem timeouts; ver [Testes](TECHNICAL/TESTING.md). Consulte [Conquistas e objetivos permanentes](SYSTEMS/ACHIEVEMENTS_AND_OBJECTIVES.md), [Telemetria e histórico](SYSTEMS/COMBAT_TELEMETRY_AND_HISTORY.md), [Presets de build](SYSTEMS/BUILD_PRESETS.md) e [Coleções](SYSTEMS/COLLECTIONS.md). Validação visual manual e Android permanecem pendentes.
9. Robustez futura: sincronização externa, refinamento das transações legadas e Loja somente em etapa própria.
10. Alpha Android: exportação, safe area, desempenho, memória, bateria e testes manuais.

PvP, guildas, monetização e expansão ampla de elenco não são prioridades atuais. Balance Lab/Optimizer permanecem pausados; os resultados históricos não modelam a progressão offline desta branch e não devem ser usados para conclusões econômicas até atualização separada do simulador. Não alterar parâmetros de produção nem integrar à `main` sem instrução do usuário.

## Prioridades vigentes — 15/12/2026

- Em andamento: acabamento Emerald Royal da nova progressão de talentos até nível 100, consistência dos desbloqueios e regressão de saves/presets.
- Floresta Esmeralda: criaturas e chefe integrados; validar novas mecânicas, composição e enquadramento.
- Próximos: revisar Beastbond e interface; demais sistemas conforme lacunas reais, sem duplicar funcionalidades já implementadas nas etapas 1–6; depois conteúdo dos capítulos restantes.
- Adiados por custo/prioridade: VFX elaborados, áudio, loja e monetização. Balanceamento permanece pausado; atualizar simulador antes de retomá-lo.
- Documentação e changelog obrigatórios em cada lote. Android e aprovação final continuam pendentes.

## Gerenciamento de conta — 18/12/2026

- Implementada a gestão local com vínculo de visitante, troca via login,
  alteração de senha, recuperação simulada e exclusão isolada recuperável.
- Validação manual aprovada em 20/12/2026. Testes em Android físico pendentes. Integrações
  externas, OAuth e sincronização em nuvem continuam fora desta etapa.

## Integração na dev — 20/12/2026

- Autenticação e gerenciamento local integrados. Regressão 104/104 aprovada.
- Validação Android física, backend real, OAuth e nuvem permanecem pendentes.
