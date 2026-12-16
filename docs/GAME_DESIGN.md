# Game design — estado atual e intenção

Referência: branch experimental feature/balance-lab-v2, revisão documental de 15/12/2026. Implementação no código não equivale a aprovação final, balanceamento ou validação Android. Consulte os documentos de sistemas para contratos detalhados.

## Regras implementadas

- RPG mobile idle com combate automático, equipe de até dois dos cinco heróis iniciais, habilidades automáticas/manuais e dois slots equipáveis por herói.
- Quatro capítulos com dez fases, dificuldades Normal/Difícil/Extremo com campanhas independentes. Completar Normal libera Difícil; completar Difícil libera Extremo. Fase 10 tem encontro único de chefe. Repetições podem conceder recompensas e vínculo.
- Maeron e Nyrelle disponíveis inicialmente; Serenna, Bramor e Dastan recrutados em marcos da campanha Normal. IDs legados preservados.
- Nível/XP e atributos dos heróis evoluem: custo do próximo nível = 80 + 20 × max(0, nível−1) + 8 × max(0, nível−12)². Crescimento-base de vida 3%, ataque 2,5%, defesa 2% por incremento efetivo; crescimento após os primeiros 20 incrementos reduzido a 55%.
- Inventário, equipamento, forja, energia, baús, talentos, missões e persistência estão conectados aos respectivos sistemas. Progressão offline, perfil, configurações, conquistas, coleções, histórico e presets possuem implementação na branch (ver roadmap para situação de validação).
- Beastbond registra afinidade de pares em vitórias de fase, inclusive repetidas. Efeitos e valores ainda provisórios.
- Talentos: 28 opções investíveis (22 passivas e 6 ativas), dois passivos por nível de 1 a 100, pontos por nível acima de 1. A tela antiga ramificada foi substituída por progressão vertical. Três ativas iniciais continuam gratuitas por compatibilidade; demais exigem investimento e nível para novas aquisições. A migração devolve pontos de modificadores retirados.
- Floresta Esmeralda inclui slime, dois cogumelos, Espírito Silvestre, Raiz Errante, Treant e Colosso Esmeralda. As novas mecânicas de regeneração, veneno e fases de chefe estão descritas em [Inimigos](SYSTEMS/ENEMY_CONTENT.md).

## Direção visual

Emerald Royal: fundo esmeralda escuro, ornamentação dourada, hierarquia de leitura, interface vertical 1080×1920 e Safe Area. Sprites laterais de combate, monstros voltados aos heróis; efeitos visuais separados dos spritesheets.

## Pendências

- Finalizar fidelidade visual da tela de talentos, revisar desbloqueios iniciais e testar migração, combate e presets.
- Refinar Beastbond, conteúdo dos capítulos restantes, balanceamento e validação Android.
- VFX elaborados e áudio adiados; loja/monetização não são prioridade atual.
- Balance Lab pausado; não tratar os resultados anteriores como validação das mecânicas recentes.

Fontes: [Progressão](SYSTEMS/PROGRESSION.md), [Talentos e vínculos](SYSTEMS/PASSIVES_AND_PROGRESSION.md), [Design System](SYSTEMS/MODERN_DESIGN_SYSTEM.md), [Roadmap](ROADMAP.md), [Changelog](CHANGELOG.md).
