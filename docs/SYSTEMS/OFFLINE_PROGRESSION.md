# Progressão offline

## Estado e checkpoint

`OfflineProgression` registra em `user://offline_progression.cfg` a sessão, o timestamp UTC, a fase/dificuldade, equipe ativa, níveis, XP, talentos, habilidades, modificadores, instâncias de equipamento, vínculo, regras de loot, energia, repetição e pausa. Ao colocar o app em segundo plano, o combate global é pausado; o tempo de suspensão não é contado como combate ativo. O retorno, fechamento normal e encerramento mobile passam por `SaveManager`.

No reinício, o combate pode voltar apenas em um limite seguro: fase/dificuldade e repetição são restauradas; a onda interrompida é descartada e a próxima onda é iniciada para não repetir inimigos já pagos. Não se restaura posição, HP ou temporizadores individuais. A equipe precisa continuar elegível e compatível; se não puder ser restaurada, o jogo permanece pausado.

## Elegibilidade e cálculo

- Só pode ser farmada uma fase já concluída na dificuldade liberada. A fase selecionada é preferida; caso contrário usa-se a fase concluída mais recente dessa dificuldade.
- A mesma equipe, dificuldade e configuração de combate precisa ter histórico recente: até 30 tentativas reais, incluindo vitórias e derrotas. Configuração inclui heróis, nível, talentos, loadouts, modificadores, equipamento/afixos, nível do vínculo e regras de loot.
- A eficiência usa o limite inferior unilateral de Wilson com z=1,96 aplicado às vitórias observadas, multiplicado pela duração média das tentativas observadas. Não presume vitória garantida. Uma equipe sem vitória compatível ou sem amostras não recebe progresso de combate.
- A duração máxima inicial é oito horas, ajustável pelo export `max_offline_hours` do autoload. O tempo total e o tempo creditado são apresentados separadamente. Relógio UTC retrocedido invalida o período atual; avanços são limitados ao teto. O relógio é local e pode ser manipulado; não há servidor ou proteção absoluta.
- XP por vitória é somado do `EnemyCatalog` e do `RewardManager.roll_enemy_rewards` ativos para cada onda, sem criar cenas/entidades ou avançar frames. Vínculo usa `BondCatalog.phase_xp` somente para vitórias estimadas. Energia usa a regeneração UTC existente. Missões recebem somente métricas compatíveis de mortes, ondas e fases estimadas; não há evento de primeira conclusão.

## Recompensas e limites ativos

O resgate é preparado antes da UI e confirmado por um ID de período. A aplicação de XP, vínculo, missões, estado pendente e marcador de período processado ocorre em uma transação com o SaveManager. Repetir o clique, reiniciar enquanto o modal está aberto ou interromper a transação não concede o mesmo período de novo. A tela de retorno bloqueia a navegação e mantém a batalha pausada até o resgate.

No código ativo atual, `RewardManager.roll_enemy_rewards()` retorna somente XP: moedas são zero e itens são vazios, apesar de existirem definições de catálogo de drop. Assim a progressão offline não fabrica moedas, materiais ou equipamento e não encaminha drops à Reserva. Baús que custam energia, recompensas de primeira conclusão, desbloqueios, consumo/gasto, craft e loot destrutivo nunca são processados offline. A energia continua regenerando pela regra existente.

O modal não aparece sem recompensa de combate elegível. O relatório mostra ausência, tempo creditado, fase/dificuldade, equipe, número conservador de tentativas/vitórias, XP por herói, vínculo e energia; materiais/reserva/equipamentos ficam vazios sob as regras de loot atuais.

## Arquivos e validação

- `scripts/progression/offline_progression_manager.gd`
- `scripts/ui/offline_return_modal.gd` e integração em `persistent_shell.gd`
- `tests/test_idle_progression_persistence.gd`
- Persistência coordenada: [Arquitetura de saves](../TECHNICAL/SAVE_ARCHITECTURE.md)

O teste isolado cobre perfil novo, histórico sem vitórias, troca de equipe/talentos/equipamento, Wilson, retorno de uma hora, teto de oito horas, relógio retrocedido, pausa/retomada, relatório após recarga, modal/navegação, transação, idempotência e snapshot corrompido. A aceitação visual manual e teste físico em Android ainda são pendentes. O Balance Lab/Optimizer não reproduz essa progressão e não deve ser usado para estimar a nova economia sem atualizar seu contrato.
