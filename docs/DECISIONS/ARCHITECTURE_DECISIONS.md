# Decisões de arquitetura observadas

Este documento registra fatos deduzidos do código atual; não é uma série formal de ADRs nem cria requisitos novos.

## Uma simulação de combate por sessão

`GameManager` é o autoload que mantém a batalha. Trocas de cena substituem a apresentação e não criam outro simulador. `MapController` encaminha uma fase ao mesmo manager e exige confirmação quando a batalha ativa será substituída.

## Separação entre estado e apresentação

`combat_scene_presenter.gd`, `combat_ui.gd` e `JourneyController` observam/publicam a apresentação do estado que vive no manager. Reentrar na Aventura reconstrói as vistas; detalhes visuais da jornada podem recomeçar sem reiniciar a simulação.

## Persistência separada por sistema

`MapProgression` grava a campanha em `user://map_progression.cfg`. Heróis, inventário e outros sistemas possuem persistência própria; SaveManager oferece transações, journal e recuperação nos fluxos integrados. Consultar [Arquitetura de saves](../TECHNICAL/SAVE_ARCHITECTURE.md) para limites.

## Decisões aprovadas em 15/12/2026

- Substituir árvore ramificada por trilha vertical de talentos por nível, mantendo IDs legados, duas ativas equipáveis e orçamento de pontos. Retirar modificadores do catálogo investível com devolução de pontos. Níveis e valores sujeitos a balanceamento; compatibilidade dos starters ainda pendente de revisão.
- Emerald Royal como identidade visual: componentes independentes, textos e estados dinâmicos, arte de referência recortada apenas como asset. Aprovação da imagem conceitual não equivale a aprovação da implementação.
- Separar spritesheets e VFX; não incorporar efeitos em novos personagens/monstros. Adiar produção audiovisual elaborada e manter Balance Lab pausado.
- Changelog atualizado em cada entrega com adições, alterações, remoções, correções, validações e pendências; agente principal confere documentação afetada antes de encerrar.
