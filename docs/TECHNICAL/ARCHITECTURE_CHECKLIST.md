# Arquitetura — checklist de consolidação

Branch: feature/auth-foundation

- [x] Composition root AppServices criado e rebinding após troca de conta.
- [x] Serviços determinísticos iniciais extraídos (storage, energia, drops,
  loadout, settlement, hit resolution e regras de equipe).
- [x] Envelope de persistência isolado em SaveEnvelopeProvider.
- [x] Repository de economia extraído sem alterar o schema ou a publicação atômica.
- [x] Codec puro para serialização do progresso de campanha extraído.
- [x] Lote adicional de consumidores migrado para ServiceAccess (Beastbond e Boot).
- [x] ProfileRepository encapsula o I/O do perfil sem alterar migração ou schema.
- [x] Bestiary, Collections e BuildPresets migrados para ServiceAccess com fallback.
- [x] Codec de estado offline extraído sem alterar recompensas ou balanceamento.
- [x] Settings, Missions e CombatControlBar migrados nos consumidores seguros.
- [x] ViewModels principais e telas críticas migrados para AppServices.
- [x] Cobertura de regressão preservada; 103 scripts aprovados no último lote.
- [ ] Repositories/providers explícitos para os domínios de persistência restantes.
- [ ] Injeção explícita em managers e consumidores ainda acoplados à SceneTree.
- [ ] Migração dos acessos diretos a /root que não forem infraestrutura legítima.
- [ ] Auditoria e remoção somente de componentes comprovadamente obsoletos.
- [x] Regressão final, autenticação, isolamento A/B/A e persistência após os
  lotes atuais.

As referências restantes a /root foram reduzidas de 176 para 149. As que
permanecem são majoritariamente infraestrutura de autoload, fallback de cenas
independentes ou managers que ainda coordenam ciclo de vida e transações; novas
migrações devem continuar somente com contratos e testes equivalentes.

Os itens marcados como pendentes são checkpoints internos de execução, não
critério para encerrar a tarefa. Cada lote deve atualizar este arquivo, executar
os testes proporcionais e iniciar o próximo lote.
