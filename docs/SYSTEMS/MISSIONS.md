# Missões V1

A aba Missões passa a funcionar na TabBar original. Três filtros: Diárias (4), Semanais (6) e Jornada (7). Progresso e resgate manual, moedas, materiais e energia. Catálogo independente em scripts/missions/mission_catalog.gd. Metas e recompensas provisórias.

Renovação diária às 00:00 UTC, semanal na segunda-feira às 00:00 UTC. O relógio local do dispositivo é a fonte de tempo; regressão do relógio não reabre períodos expirados. Sem servidor/anti-cheat. Missões vencidas e não resgatadas expiram. Jornada não expira; metas de fases inéditas, capítulos, nível, talentos e vínculo recuperam progresso existente (maior valor já observado). Reforjas e aprimoramentos contam a partir da instalação. Não há resgate automático. Energia não é desperdiçada: o resgate exige espaço integral para o bônus. Inventário cheio só bloqueia caso a recompensa precise de novo slot.

Derrotas de inimigo contam uma vez no RewardManager. Ondas contam apenas no caminho de vitória de CombatManager, não no resumo de derrota ou troca de equipe. Fases contam na vitória, independentemente do baú. Baús, reforjas e aprimoramentos contam apenas após ação válida. Dados de missões ficam na economia e resgate grava marcador e recursos juntos, reverte memória em caso de erro; ConfigFile existente não é crash-atomic. Save isolado já existente do talent-test é respeitado. Não há mudança de balanceamento nem Balance Lab. A UI é funcional e provisória. 

Validação local: os testes existentes `test_periodic_rewards.gd` e `test_persistent_shell.gd` foram ampliados para progressão sem duplicação, resgate, limites de energia, save/reload, reset diário/semanal, jornada permanente e navegação. Não foi executado Godot no ambiente de edição remoto. A validação visual e de execução permanece pendente.
