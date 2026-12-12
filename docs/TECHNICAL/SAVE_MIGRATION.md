# Persistência e migração — progressão e recrutamento

## Campaign (`user://map_progression.cfg`)

O formato atual v3 armazena dificuldade ativa, campanhas por dificuldade, capítulo/fases concluídos e liberados, cursor, marcadores de recompensa inédita e marcos de apresentação pendentes. Saves v1 (estado antigo compartilhado) migram todas as conclusões para Normal. Dificuldades previamente selecionadas não provam conclusão: não são copiados clears para Difícil/Extremo, nem se inventam marcadores de recompensa. Hard é liberada somente se Normal está completo. Saves v2 já separados são lidos e regravados em v3 com fila pendente vazia.

## Hero roster (`user://hero_roster.cfg`)

O formato v4 grava equipe, foco, desbloqueios, fila de recrutamento, XP/nível, talentos e loadouts. Saves v2/v3 eram associados ao catálogo temporário de elenco todo aberto. A migração preserva os dois iniciais e qualquer personagem com evidência de uso/investimento: membro da equipe, selecionado, nível/XP, talentos, habilidade equipada, equipamento ou XP em vínculo. O roster reconcilia equipamento e vínculo depois que os autoloads terminam de carregar. Heróis cujos requisitos já constam em Normal são desbloqueados sem reapresentar modais. Os demais unlocks temporários são removidos.

O progresso investido no personagem (nível, XP, talentos, habilidades/loadouts), equipamento e vínculos não é limpo ao mudar a dificuldade ou migrar o roster.

## Economy (`user://economy.cfg`)

Mantém o formato atual e opcionalmente grava recibos `campaign_reward_receipts`, keyed por tipo de marco/dificuldade/fase ou capítulo. Saves anteriores sem essa chave são aceitos como mapa vazio. Uma recompensa adicional só é debitada/creditada após validar conteúdo e limites, salvar economia e guardar recibo. Falha de gravação reverte os valores em memória. A chave é persistida no mesmo arquivo que inventário/recursos, evitando pagamento duplicado após crash/reinicialização.

As migrações preservam arquivos de teste isolados via `persistence_test_path`. Os arquivos de campaign, roster, economia e vínculos ainda são saves independentes; não há transaction log comum nem backup automático/corrupção recuperável nesta etapa.
