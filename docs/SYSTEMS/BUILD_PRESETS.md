# Presets de build

`BuildPresetManager` salva até três presets por herói (limite configurável no core). Um preset tem nome, IDs de equipamento, ranks de talentos, habilidades, modos auto/manual e timestamps. Equipamento é uma referência ao item existente, sem cópia física. O `BuildPresets` autoload configura os managers do jogo e aplica uma seleção com transação multiarquivo de `SaveManager` sobre `hero_roster.cfg` e `economy.cfg`.

## Prévia e validação

Antes de aplicar, o manager verifica personagem desbloqueado, slots e catálogo de itens, compatibilidade de herói/slot, disponibilidade no inventário ou no próprio loadout, exclusividade de dono, itens repetidos, arma de duas mãos + secundário, talentos válidos para o orçamento atual, habilidades liberadas/equipáveis e modos associados somente às habilidades salvas. A prévia usa cópias do perfil e comparação central de atributos; não altera os dados reais. Exibe diferenças de atributos, loadout, talentos, skills e custo atual do reset. Saldo insuficiente bloqueia a aplicação antes da confirmação.

Aplicação pede confirmação. Não transfere itens de outro herói. Se o item foi descartado/desmontado ou se o perfil mudou, o preset fica indisponível e deve ser atualizado. A mutação falha inteira se algum passo ou save transacional falhar; não existe caminho de aplicação parcial nem bypass de custo de reset.

## Operações e interface

É possível criar da build atual, visualizar/pré-visualizar, atualizar, renomear, duplicar, excluir e aplicar. O modal é aberto pelo botão `PRESETS DE BUILD` dentro de Detalhes do Herói e mantém o herói de origem. O save `user://build_presets.cfg` usa schema v1 e o `SaveManager` o inclui em snapshots/backups.

## Limites atuais

Não há presets compartilhados, importação/exportação, transferência automatizada, sistema de slots de equipamento fora dos existentes nem salvamento de layouts de equipe. O limite por herói permanece três por padrão. Aplicação requer que o conteúdo permaneça disponível; não re-roda craft, upgrade ou reforja para recriar itens ausentes.

Teste core: `tests/test_build_presets_core.gd`; carga de UI: `tests/test_stage6_ui_loading.gd`.
