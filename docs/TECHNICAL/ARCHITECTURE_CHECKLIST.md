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
- [x] Repositories/providers extraídos onde havia uma fronteira estável e testável;
  managers transacionais permanecem coordenadores.
- [x] Injeção explícita aplicada aos consumidores desacopláveis; SceneTree foi
  preservada apenas na coordenação de ciclo de vida.
- [x] Referências diretas a /root classificadas individualmente; acoplamentos
  inadequados da apresentação foram migrados.
- [x] Auditoria de legado concluída; nenhuma remoção segura adicional foi
  comprovada.
- [x] Regressão final, autenticação, isolamento A/B/A e persistência após os
  lotes atuais.

As referências restantes a /root foram reduzidas de 176 para 149 antes do
último lote e para 127 após a migração final. Permanecem concentradas em infraestrutura de autoload,
fallback de cenas independentes e managers que coordenam ciclo de vida,
transações ou sinais. Essas exceções estão classificadas como legítimas; não
há acoplamento inadequado conhecido na camada de apresentação após o último
lote.

Os itens marcados como pendentes são checkpoints internos de execução, não
critério para encerrar a tarefa. Cada lote deve atualizar este arquivo, executar
os testes proporcionais e iniciar o próximo lote.
