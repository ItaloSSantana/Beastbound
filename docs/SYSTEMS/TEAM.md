# Equipe

HeroRoster mantém os IDs da equipe em memória, com limite atual de dois heróis. add_to_team e remove_from_team alteram essa seleção, respeitando o limite; get_combat_party cria a lista de combatentes entregue à simulação.

O presenter aplica a equipe ao carregar a apresentação de combate. Alterações não são persistidas entre sessões. O projeto não implementa efeitos de formação ou bônus de sinergia: a responsabilidade observada da equipe é selecionar os participantes do combate.

Consulte [Heróis](HEROES.md) para perfis, seleção e XP, e [Combate](COMBAT.md) para a simulação.