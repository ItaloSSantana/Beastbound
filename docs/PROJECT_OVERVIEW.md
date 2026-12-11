# Visão geral atual — checkpoint dezembro de 2026
Beastbound é um RPG mobile 2D de combate automático em Godot, com cinco heróis, equipes de até dois, quatro capítulos de dez fases e quatro chefes. O ciclo central combina combate, recompensas, equipamentos, talentos, habilidades e vínculos. Main.tscn mantém cabeçalho e TabBar globais; as telas seguem o Design System Esmeralda.
## Sistemas existentes
- Combate global, pausa, repetição, habilidades automáticas/manuais, passivas, efeitos, crescimento de atributos.
- Maeron, Nyrelle, Bramor, Serenna e Dastan; seis ativas por herói, dois slots e 40 nós por árvore; dez vínculos persistentes.
- Campanha linear, baús, moedas, energia com regeneração, materiais, inventário de 40 espaços, equipamentos gerados, aprimoramento e reforja.
- 17 missões (4 diárias, 6 semanais, 7 de Jornada), resgate e renovação.
- Persistência local de campanha, economia, equipe, XP, talentos, loadouts e vínculos; saves separados, sem garantia de transação global ou retomada exata de batalha.
## Pendências
Balanceamento integrado, maior diversidade de inimigos, desbloqueios de heróis e dificuldades, economia inicial, progressão offline, loja e validação Android. Os valores e desbloqueios temporários são provisórios. Veja ROADMAP.md e SYSTEMS/BALANCE_LAB.md. O checkpoint visual 986c3cc foi aprovado pelo usuário sem falhas na suíte de regressão; isso não implica aprovação de balanceamento.
