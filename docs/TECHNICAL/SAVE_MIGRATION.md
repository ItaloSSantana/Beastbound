# Persistência e migração — progressão e recrutamento

## Campaign (`user://map_progression.cfg`)

O formato atual v3 armazena dificuldade ativa, campanhas por dificuldade, capítulo/fases concluídos e liberados, cursor, marcadores de recompensa inédita e marcos de apresentação pendentes. Saves v1 (estado antigo compartilhado) migram todas as conclusões para Normal. Dificuldades previamente selecionadas não provam conclusão: não são copiados clears para Difícil/Extremo, nem se inventam marcadores de recompensa. Hard é liberada somente se Normal está completo. Saves v2 já separados são lidos e regravados em v3 com fila pendente vazia.

## Hero roster (`user://hero_roster.cfg`)

O formato v4 grava equipe, foco, desbloqueios, fila de recrutamento, XP/nível, talentos e loadouts. Saves v2/v3 eram associados ao catálogo temporário de elenco todo aberto. A migração preserva os dois iniciais e qualquer personagem com evidência de uso/investimento: membro da equipe, selecionado, nível/XP, talentos, habilidade equipada, equipamento ou XP em vínculo. O roster reconcilia equipamento e vínculo depois que os autoloads terminam de carregar. Heróis cujos requisitos já constam em Normal são desbloqueados sem reapresentar modais. Os demais unlocks temporários são removidos.

O progresso investido no personagem (nível, XP, talentos, habilidades/loadouts), equipamento e vínculos não é limpo ao mudar a dificuldade ou migrar o roster.

## Economy (`user://economy.cfg`)

O schema v3 grava inventário, Reserva, capacidades, instâncias de equipamento, recibos de campanha, recompensas pendentes/processadas, receitas desbloqueadas e estatísticas do Ferreiro. Saves v1/v2 são lidos com Reserva vazia e capacidade inicial de 40, preservando conteúdo existente; migrações não geram itens nem atribuem prêmios. A configuração de regras de Loot permanece em `user://auto_loot_rules.cfg` v1, com fallback seguro sem regras e destruição desativada. Falha de save de uma transação de Forge/armazenamento reverte o estado em memória.

As migrações preservam arquivos de teste isolados via `persistence_test_path`. A Etapa 3 não reescreve os schemas legados. `SaveManager` mantém os formatos separados e acrescenta snapshots, recovery e journal para a transação offline; o novo arquivo `offline_progression.cfg` v1 começa com sessão confiável atual e nunca atribui tempo retroativo a saves antigos sem timestamp. Detalhes: [Arquitetura de saves](SAVE_ARCHITECTURE.md).

## Etapa 6

Os novos arquivos são independentes e versionados: `permanent_progress.cfg` v1, `collection_state.cfg` v1, `battle_history.cfg` v2 e `build_presets.cfg` v1. A inexistência de um arquivo significa estado inicial vazio; versões não reconhecidas são recusadas sem substituir o conteúdo inválido. `player_settings.cfg` v1 continua aceito e `combat_live_stats_enabled` recebe `false` quando o campo não existe; gravações novas usam schema v2. Não há geração de conquistas, drops, descobertas ou estatísticas para períodos anteriores. O `SaveManager` os inclui no conjunto de backup/recovery e a restauração mantém os arquivos como domínios separados.
