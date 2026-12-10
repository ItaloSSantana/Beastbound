# Checklist — sistemas centrais

- [ ] Resolver atributos e modificadores com limites e unidades documentados.
- [ ] Integrar equipamentos reais, inventário, ficha, combate e persistência.
  - Parcial: espada, foco e armadura podem ser obtidos por drops provisórios, equipados e removidos; posse e modificadores são preservados em save isolado. Ainda faltam catálogo completo e balanceamento.
- [ ] Integrar habilidades ativas e passivas ao combate e à persistência.
  - Parcial: três habilidades ativas, recargas, modos automático/manual, botão de combate e persistência foram implementados. Passivas, progressão da árvore e integração de suporte ainda faltam.
- [ ] Concluir efeitos, incluindo dano periódico, resistência, pausas e recompensas sem duplicação.
  - Verificado: queima periódica, pausa e recompensa única ao derrotar um inimigo. Ainda faltam aplicação por habilidades, silêncio e cobertura das demais combinações.
- [ ] Concluir ficha dinâmica, decomposição e poder de combate validado.
- [ ] Validar progressão, compatibilidade de saves e identidades dos heróis e inimigos.
- [ ] Simular fases 1-1 a 1-10, equipes, sementes e impacto de equipamentos.
  - Foram executadas rodadas de 40 simulações (dez pares, duas sementes, com e sem equipamentos) em curvas provisórias. A rodada extrema mais recente terminou sem timeout; a rodada normal mais recente foi interrompida a pedido do usuário. Resultados ainda não comprovam a curva desejada para todas as equipes, nem incluem habilidades ou todas as métricas.
- [ ] Executar testes focados, suíte de regressão e `git diff --check`.
  - Suíte executada com 36 scripts e zero falhas antes do último ajuste localizado na tela de Heróis; o teste focado dessa alteração passou depois.
- [ ] Atualizar documentação com resultados reais e limitações.
  - Checkpoint parcial solicitado pelo usuário: a implementação permanece em andamento e não representa aprovação do balanceamento.
- [ ] Revisar alterações, criar commits e enviar `fix/core-systems-recovery`.
