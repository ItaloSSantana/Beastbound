# Progressão ancestral — tela de habilidades vigente

A cena `skill_tree_preview.tscn` usa exclusivamente `skill_progression.gd`. O nome da cena permanece estável para navegação e testes. Onze linhas de nível, 22 talentos passivos e seis ativos; duas habilidades equipáveis; detalhes, investimento, modos e reset integrados a HeroRoster. Consulte [Talentos e progressão](../docs/SYSTEMS/PASSIVES_AND_PROGRESSION.md) e [Emerald Royal](../docs/SYSTEMS/MODERN_DESIGN_SYSTEM.md).

Em 15/12/2026 foram excluídos os controladores e 13 arquivos JSON de layout/topologia do atlas antigo, que não são mais carregados. O material histórico permanece no histórico Git e em NATIVE_ATLAS_CHECKPOINT.md. A pasta figma mantém fontes e arte compartilhada, inclusive ícones usados no combate, inventário, heróis e detalhes de itens. Não exclua essa pasta inteira.

Testes da tela agora exercitam a progressão vertical, seleção, retorno, limites de rolagem, painel contextual, loadout e modo auto/manual. Execução Godot e aprovação visual permanecem pendentes para esta limpeza. Nenhuma alteração de gameplay intencional.
