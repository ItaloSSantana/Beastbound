# Visão geral — dezembro de 2026

Beastbound é um RPG mobile 2D de combate automático em Godot. O ciclo central combina combate, recompensas, equipamentos, talentos, habilidades, vínculos e campanha. `Main.tscn` mantém cabeçalho e TabBar globais; as telas seguem o Design System Esmeralda.

## Sistemas existentes

- Combate global, pausa, repetição, habilidades automáticas/manuais, passivas, efeitos e atributos.
- Maeron, Nyrelle, Bramor, Serenna e Dastan; equipe de até dois, seis ativas por herói, dois slots de habilidade e árvores de talento.
- Quatro capítulos com dez fases em três campanhas independentes. Normal começa disponível; Difícil e Extremo se liberam ao concluir a campanha anterior.
- Maeron e Nyrelle começam disponíveis; Serenna, Bramor e Dastan são recrutados em Normal 1-3, 1-5 e 1-7.
- Economia, energia, missões, inventário, equipamentos gerados, aprimoramento, reforja e baús.
- Persistência local separada para campanha, economia, heróis/equipe e vínculos; não há transação global nem retomada exata de combate.

## Limites e próximas decisões

Valores de economia e progressão continuam provisórios, e não houve nova calibração de balanceamento nesta etapa. O catálogo de recompensas adicionais por marcos está preparado, mas desligado até seus valores serem aprovados. Loja, sistemas de endgame e progressão offline estão fora do escopo atual. Android ainda exige validação manual. Consulte [Roadmap](ROADMAP.md), [Progressão](SYSTEMS/PROGRESSION.md) e [Balance Lab](SYSTEMS/BALANCE_LAB.md).
