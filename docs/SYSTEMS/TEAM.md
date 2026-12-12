# Equipe

HeroRoster guarda a seleção e limita a equipe a dois heróis. `add_to_team`, `remove_from_team`, `select_hero` e `get_combat_party` validam desbloqueios; apenas heróis recrutados podem participar do combate. O presenter aplica a composição atual ao combate. Trocar dificuldade não reinicia nem substitui a equipe.

A composição e a seleção persistem em `user://hero_roster.cfg`. Saves legados preservam membros da equipe e personagens selecionados mesmo que tenham sido liberados pela regra temporária antiga. Os integrantes nunca são trocados automaticamente ao recrutar um herói.

Não há efeitos de formação ou bônus de sinergia. Vínculos são um sistema separado. Consulte [Heróis](HEROES.md), [Recrutamento](RECRUITMENT.md) e [Combate](COMBAT.md).
