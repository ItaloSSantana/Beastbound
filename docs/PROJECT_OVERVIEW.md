# Visão geral do projeto

Beastbound é um protótipo mobile em Godot 4.7.2 de combate automático. A sessão apresenta heróis em uma jornada visual, encontros em ondas, recompensas e uma campanha de quatro capítulos.

## Implementado no código atual

- Combate automático mantido por um único autoload `GameManager`, com ondas, inimigos, estados de batalha, pausa, repetição e recompensas.
- Catálogo de campanha com quatro capítulos de dez fases, progresso linear e persistência local de campanha/dificuldade.
- Elenco de cinco perfis de herói, formação de até dois participantes e XP por conclusão de onda.
- Inventário em memória com recebimento de itens, quantidades, bloqueio, seleção e descarte.
- Cenas de Aventura, Mapa, Heróis, Equipamentos e Inventário expandido, com navegação entre as rotas implementadas.

## Parcial ou ainda sem lógica conectada

- Difícil/Extremo têm modificadores de balanceamento no código, mas iniciam bloqueadas e não foi encontrado fluxo ativo de desbloqueio.
- Equipamentos e crafting são apresentados visualmente, sem equipar itens, receitas ou efeitos de jogo.
- Slots de habilidade e abas Missões/Loja não executam as ações que sugerem visualmente.
- O progresso de campanha é salvo; combate em andamento, equipe, perfis, XP, moedas e inventário não são restaurados entre execuções.

Consulte [Arquitetura](ARCHITECTURE.md), [Design](GAME_DESIGN.md) e [Roadmap](ROADMAP.md) para distinguir o comportamento real das ideias ainda pendentes.