# Heróis

## Perfis e catálogo

HeroRoster é o estado global dos perfis de heróis. O catálogo atual contém cinco perfis, com dados de nível, XP e atributos usados para criar combatentes. CharacterCatalog.TEMPORARY_UNLOCK_ALL está ativo e torna acessíveis heróis que aparecem como bloqueados na definição do catálogo; esses bloqueios não representam uma progressão de desbloqueio funcional nesta configuração.

A tela `Heroes.tscn` mantém fixos o cabeçalho, o título, o seletor dos cinco heróis e a navegação inferior. O painel de foco, atributos e equipe ficam em uma única área rolável vertical. A seleção continua em memória e atualiza nome, classe, nível, sprite e atributos do herói em foco.

O painel de foco apresenta seis espaços visuais por categoria. Como o projeto ainda não tem instâncias de equipamento ligadas aos perfis, todos exibem o estado vazio; esses elementos não criam nem equipam itens. `Ver equipamentos` e `Habilidades` são ações visuais preparadas para integração futura e não abrem sistemas novos. O botão existente `Ver detalhes` permanece apresentado no painel.

A aba inferior que antes exibia `Equipamentos` agora exibe `Inventário`. Ela mantém o nó `Aba_Equipamentos` para reutilizar a rota compartilhada já configurada para a cena principal `Equipment.tscn`.

## XP e combate

HeroRoster distribui XP aos participantes quando uma onda é concluída. O cálculo do próximo nível está em ExperienceProgression.required_xp_for_level. Aumentar nível atualiza o perfil, mas os atributos de combate não são recalculados por nível no código observado.

get_combat_party converte os IDs da equipe em unidades para GameManager. A equipe atual é aplicada quando o presenter de combate é construído/carregado; não há salvamento persistente de perfis, equipe ou XP.

## Arquivos principais

- scripts/heroes/hero_roster.gd — perfis, foco, equipe e distribuição de XP.
- scripts/heroes/hero_profile.gd — dados do perfil e criação do combatente.
- scripts/combat/character_catalog.gd — catálogo e flag temporária de liberação.
- scripts/rewards/experience_progression.gd — fórmula de XP.
- Heroes.tscn — interface de seleção.

## Interface atual

`Heroes.tscn` cria a área rolável com conteúdo de personagem, atributos e equipe, preservando o cabeçalho, seletor e navegação no lugar. A rolagem por roda do mouse foi verificada na janela; o controlador também processa arraste do mouse e gestos de toque. A trilha e o indicador usam os assets do projeto. A posição inicial mostra o perfil, os seis slots vazios, ações e atributos; a posição inferior revela Minha Equipe.

Os espaços de capacete, calça, anel, armadura, bota e amuleto são apenas apresentação: não há equipamento ligado aos perfis. `Ver equipamentos` e `Habilidades` também não navegam nem executam regras novas. A aba `Inventário` mantém o ID de nó `Aba_Equipamentos` para continuar usando `scene_navigation.gd` e a rota já existente.

Validação focada em Godot 4.7.2: `Heroes.tscn` iniciou sem erros em execução headless e em janela. Na janela, a rolagem mostrou o painel de equipe; selecionar Fyra atualizou sprite, nível e atributos; remover e readicionar Fyra atualizou o botão e o contador de 1/2 para 2/2.

O limite e as operações da equipe estão em [Equipe](TEAM.md); o fluxo de prêmios está em [Recompensas e XP](REWARDS_AND_XP.md).
