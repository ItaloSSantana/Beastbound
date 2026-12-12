# Recrutamento

`RecruitmentCatalog` é a fonte única de requisitos e conteúdo demonstrativo. Maeron (`tigran`) e Nyrelle (`fyra`) começam disponíveis; Serenna (`luma`) é liberada na primeira vitória em Normal 1-3, Bramor (`brutus`) em Normal 1-5 e Dastan (`niko`) em Normal 1-7. Marcos em Difícil/Extremo e replay não satisfazem nem repetem o recrutamento.

HeroRoster valida a elegibilidade, persiste desbloqueio e fila de apresentação em `user://hero_roster.cfg` e não modifica a composição da equipe. Heróis bloqueados podem ser inspecionados, inclusive na árvore de habilidades em modo somente leitura; seleção da conta, equipe, equipamento, XP, talentos e loadouts rejeitam essas instâncias.

O `ProgressionEventOverlay` consome o recrutamento pendente quando exibe o modal, que oferece visualizar o personagem ou continuar a aventura. A fila suporta mais de um personagem e não pausa nem reinicia GameManager.

Os requisitos estão preparados para tipos futuros, mas apenas `starting` e `phase_completed` estão implementados. Missões, níveis de conta, eventos e compras não são avaliados. Não há gacha nem Loja.

Testes relacionados: `tests/test_hero_recruitment.gd` e `tests/test_campaign_ui_integration.gd`.
