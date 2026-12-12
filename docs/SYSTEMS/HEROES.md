# Heróis

## Catálogo, recrutamento e seleção

HeroRoster mantém os cinco perfis e a equipe ativa. Maeron (ID legado `tigran`) e Nyrelle (`fyra`) começam desbloqueados. Serenna (`luma`) requer a primeira conclusão de Normal 1-3, Bramor (`brutus`) de Normal 1-5 e Dastan (`niko`) de Normal 1-7. Os requisitos e textos vêm de `RecruitmentCatalog`; veja [Recrutamento](RECRUITMENT.md).

Heróis bloqueados podem ser consultados na tela, sem alterar o herói selecionado da conta. Não podem entrar na equipe, receber XP de combate, talento, equipamento ou habilidades ativas. A árvore de habilidades pode ser consultada em modo somente leitura. O recrutamento não substitui membros da equipe; o jogador escolhe depois quem levar.

Ao atingir um requisito, o personagem é desbloqueado e entra na fila persistente de apresentações. O modal especial oferece ver o herói ou continuar a Aventura. Filas e desbloqueios são salvos em `user://hero_roster.cfg`.

## Perfis, XP e equipe

Cada perfil guarda nível, XP, talentos, habilidades equipadas e modos. `ExperienceProgression.required_xp_for_level` define o XP necessário; HeroRoster distribui XP apenas aos heróis participantes e desbloqueados. O limite da equipe continua sendo dois integrantes nesta versão. Trocar dificuldade não altera elenco, níveis, XP, equipe, talentos, loadouts, equipamentos, vínculos ou economia.

Saves v2/v3, da época do desbloqueio temporário global, migram para roster v4. Permanecem desbloqueados os heróis iniciais e personagens com evidência de uso/investimento: equipe antiga, seleção, nível/XP, talentos, habilidade equipada, equipamento ou XP de vínculo. As propriedades do personagem e o vínculo são carregados antes do reconciliador final; os demais desbloqueios temporários desaparecem. Progresso Normal elegível pode desbloquear silenciosamente um herói sem reapresentar o recrutamento. Veja [Migração](../TECHNICAL/SAVE_MIGRATION.md).

## Interface

`Heroes.tscn` mantém cabeçalho, seletor dos cinco personagens e navegação fixos; foco, equipamentos visuais, atributos e equipe ficam em uma única área rolável. Se o herói consultado estiver bloqueado, retrato, nome, classe, descrição, especialização e requisito continuam visíveis, enquanto ações incompatíveis ficam indisponíveis. Os slots são visuais e só refletem equipamento real para heróis já desbloqueados.

## Arquivos principais

- `scripts/heroes/hero_roster.gd` — desbloqueios, elegibilidade, recrutamento, fila, equipe, seleção e XP.
- `scripts/heroes/recruitment_catalog.gd` — requisitos e textos configuráveis.
- `scripts/heroes/hero_profile.gd` — dados de perfil e criação do combatente.
- `scripts/combat/character_catalog.gd` — dados base; o desbloqueio temporário global foi removido.
- `scripts/ui/heroes_controller.gd` — prévia visual sem mutação para heróis bloqueados.
- `scripts/ui/progression_event_overlay.gd` — modal de recrutamento.
- `tests/test_hero_recruitment.gd`, `tests/test_campaign_ui_integration.gd`.
