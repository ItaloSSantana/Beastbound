# Documentação do Beastbound

Referência técnica e de design do protótipo Godot. Os documentos de sistemas descrevem o comportamento observado no código atual; `GAME_DESIGN.md` e `ROADMAP.md` separam intenção de design das funcionalidades existentes.

Última revisão direcionada: 24/12/2026. Em documentos com checkpoints históricos, a seção de estado vigente prevalece. O changelog deve acompanhar cada alteração conforme AGENTS.md.

## Visão geral

- [Visão geral do projeto](PROJECT_OVERVIEW.md)
- [Arquitetura](ARCHITECTURE.md)
- [Design conhecido e lacunas](GAME_DESIGN.md)
- [Roadmap e pendências](ROADMAP.md)
- [Decisões de arquitetura observadas](DECISIONS/ARCHITECTURE_DECISIONS.md)
- [Changelog](CHANGELOG.md)

## Sistemas

- [Combate, ondas e controles](SYSTEMS/COMBAT.md)
- [Mapa e campanha](SYSTEMS/MAP.md)
- [Progressão e XP](SYSTEMS/PROGRESSION.md)
- [Progressão offline](SYSTEMS/OFFLINE_PROGRESSION.md)
- [Heróis](SYSTEMS/HEROES.md) e [equipe](SYSTEMS/TEAM.md)
- [Talentos, passivas e Beastbond](SYSTEMS/PASSIVES_AND_PROGRESSION.md)
- [Conteúdo de inimigos e Bestiário](SYSTEMS/ENEMY_CONTENT.md)
- [Design System Emerald Royal](SYSTEMS/MODERN_DESIGN_SYSTEM.md)
- [Recompensas e XP](SYSTEMS/REWARDS_AND_XP.md)
- [Inventário](SYSTEMS/INVENTORY.md) e [equipamentos](SYSTEMS/EQUIPMENT.md)
- [Exploração visual](SYSTEMS/EXPLORATION.md)
- [Interface e navegação](SYSTEMS/UI_AND_NAVIGATION.md)
- [Microanimações](SYSTEMS/MICROANIMATIONS.md)

## Referência técnica

- [Autoloads](TECHNICAL/AUTOLOADS.md), [estrutura](TECHNICAL/PROJECT_STRUCTURE.md) e [cenas/nós](TECHNICAL/SCENES_AND_NODES.md)
- [Configuração mobile](TECHNICAL/MOBILE_CONFIGURATION.md)
- [Arquitetura de salvamento](TECHNICAL/SAVE_ARCHITECTURE.md)
- [Assets e recursos](TECHNICAL/ASSETS_AND_RESOURCES.md)
- [Testes automatizados](TECHNICAL/TESTING.md)
- [Fluxo multiagente do Codex](AGENT_WORKFLOW.md)

## Refatoração de personagens — planejamento

- [Character Bible](CHARACTERS/CHARACTER_BIBLE.md) — identidade criativa, elenco, direção artística, sprites, balanceamento e vínculos. Não descreve funcionalidades já implementadas.
