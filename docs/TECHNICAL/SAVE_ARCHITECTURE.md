# Arquitetura de salvamento

## Arquivos e compatibilidade

`SaveManager` coordena os arquivos persistentes existentes sem reescrever seus schemas: economia v3 (`economy.cfg`, incluindo inventário, Reserva, itens/equipamentos, missões e recibos), elenco (`hero_roster.cfg`), campanha (`map_progression.cfg`), vínculo (`beastbond.cfg`), loot automático (`auto_loot_rules.cfg`), estado offline v1 (`offline_progression.cfg`), perfil (`player_profile.cfg`), configurações (`player_settings.cfg`), tutorial (`tutorial_state.cfg`), Bestiário (`bestiary_state.cfg`) e os arquivos da Etapa 6: `battle_history.cfg` v2, `permanent_progress.cfg` v1, `collection_state.cfg` v1 e `build_presets.cfg` v1. Preferências de estatísticas ao vivo são campo opcional em `player_settings.cfg` v2; saves v1 recebem o padrão desligado. Migrações existentes continuam pertencendo aos respectivos sistemas. Não há migração retroativa de tempo offline, conquistas ou telemetria; progresso permanente começa em eventos confirmados após esta versão.

## Escritas atômicas e transações

`save_config_atomic` grava arquivo temporário, valida com `ConfigFile`, publica por rename e mantém uma cópia transitória para recuperação de interrupção. As escritas de economia, elenco, campanha, vínculo, loot, estado offline, perfil, configurações e tutorial usam esse serviço, com fallback de `ConfigFile.save` apenas em contextos sem autoload (testes isolados). Recompensas de combate e resgates offline incluem o perfil na transação que credita moedas/itens ou período, mantendo recibos idempotentes.

Para operações de vários arquivos, `transaction(id, paths, callable)` salva um journal `prepared` com imagem anterior e checksum, executa a operação e publica `committed`. Falha reverte os arquivos. Se a reversão não completar, o journal fica preservado para nova tentativa na próxima inicialização. Uma queda após o journal committed apenas limpa o journal, pois os arquivos e recibos já foram gravados. A reivindicação offline inclui economia, roster, mapa, vínculo, perfil e seu recibo no mesmo journal. Recompensas de inimigos integram economia, perfil e Bestiário na mesma gravação protegida. A aplicação de preset salva roster e economia em uma transação; os snapshots de preset são referências a IDs, não duplicatas de itens.

## Backups e recuperação

São mantidos três snapshots rotativos por padrão (configurável no Inspector de `SaveManager`, faixa 2–5), com timestamp UTC, geração, conteúdo base64 e SHA-256 do payload serializado. Só há snapshot quando um domínio muda, e a gravação periódica coalesce alterações por 60 s; conclusão de transação faz flush. Se um domínio for inválido/ausente, o snapshot íntegro mais recente restaura o conjunto de arquivos como uma geração coerente. Arquivos corrompidos são copiados para `*.corrupt_<timestamp>` quando possível; sem snapshot válido, permanecem no lugar e o erro é registrado. Backups são locais, limitados a três gerações por padrão, não criptografados e não substituem cópias externas.

## Ciclo mobile e limites

`NOTIFICATION_APPLICATION_PAUSED/RESUMED`, perda/retorno de foco, fechamento normal e back do sistema acionam checkpoint/flush. O relógio monotônico mede tentativas enquanto o jogo está ativo; UTC mede ausência. O combate é pausado durante a suspensão e sua intenção anterior é preservada. Reinício usa checkpoint seguro de fase/onda, sem restaurar atores ou temporizadores; a onda incompleta é pulada para evitar repetir recompensas. Um encerramento abrupto que não entregue notificação de pausa antes do primeiro checkpoint não permite inferir ausência com segurança.

O relógio do dispositivo pode ser manipulado. O limite de oito horas é provisório e local. Saves antigos permanecem nos formatos dos seus sistemas; não é feita migração ou cópia dos schemas existentes nesta etapa. Operações antigas compostas entre sistemas (por exemplo, efeitos de evento de campanha em arquivos distintos) ainda não foram migradas em bloco para transações globais; o journal garante atomicidade do fluxo offline e os saves individuais têm publicação atômica. Loja, sincronização em nuvem e servidor não estão incluídos.

Teste: `tests/test_idle_progression_persistence.gd`. Ele usa `APPDATA` isolado, verifica journal, rollback, reabertura, rotação, checksum e recuperação de save corrompido.
