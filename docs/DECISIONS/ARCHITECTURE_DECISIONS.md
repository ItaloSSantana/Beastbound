# Decisões de arquitetura observadas

Este documento registra fatos deduzidos do código atual; não é uma série formal de ADRs nem cria requisitos novos.

## Uma simulação de combate por sessão

`GameManager` é o autoload que mantém a batalha. Trocas de cena substituem a apresentação e não criam outro simulador. `MapController` encaminha uma fase ao mesmo manager e exige confirmação quando a batalha ativa será substituída.

## Separação entre estado e apresentação

`combat_scene_presenter.gd`, `combat_ui.gd` e `JourneyController` observam/publicam a apresentação do estado que vive no manager. Reentrar na Aventura reconstrói as vistas; detalhes visuais da jornada podem recomeçar sem reiniciar a simulação.

## Persistência separada por sistema

`MapProgression` grava a campanha em `user://map_progression.cfg`. Os demais dados de sessão citados em [Arquitetura](../ARCHITECTURE.md) permanecem em memória; `combat_session.gd` não foi encontrado no caminho ativo de salvar/restaurar.