# Repository sanitization — 2026-12-10

## Scope

This pass organized the pending files on `fix/core-systems-recovery` without
changing game logic or discarding user changes. The pending state contained 539
entries relative to `d5b38f8`.

## Classification and decisions

- 347 tracked `.import` files were marked modified only because of LF/CRLF
  normalization. Their semantic contents match `HEAD`; they were not rewritten
  or staged.
- 124 untracked `.import` files have matching source assets in the project.
  They are legitimate Godot import settings for the skill-tree, hero-details,
  inventory, map, character, and UI assets and are versioned with their sources.
- 48 untracked `.uid` files correspond to scripts/scenes/resources in the
  project. Existing identifiers were preserved; no UID was regenerated.
- 16 untracked binary assets and one JSON atlas are runtime or prepared content:
  the five character asset groups, Emerald Forest layers, and Nyrelle metadata.
  They are versioned together with their import settings.
- `regression_failures.log` and `resultado_testes.txt` are local test output and
  are ignored; their existing copies remain on disk.
- `project.godot` has a pre-existing local name/aspect change and remains
  untouched and outside this maintenance commit.

The Figma/reference exports remain outside version control. Runtime references
resolve to project-owned directories (`inventory_ui`, `equipment_ui_assets`,
`hero_details_assets`, `skill_tree_ui/figma`, `characters`, and `scenario`).
No source asset was removed and no absolute path was introduced.

## Validation

The clean-up uses selective staging only. `git diff --check` and
`git diff --cached --check` are required before committing. A Godot 4.7.2
headless import is run after staging to confirm that no required asset is
missing; generated `.godot/` data remains ignored.

The local backup of the pre-cleanup state is stored outside the repository at:
`C:/Users/Italo e Duda/Documents/Codex/Beastbound_Experimental_pending_backup_20261210`.

## Saneamento — 15/12/2026

Base: 9ae448f43faaee4bc96e16b39fe2396976921c6f, branch feature/balance-lab-v2. Varredura direcionada dos 262 arquivos de código/cenas/scripts de ferramentas e 66 Resources/shaders por referências aos candidatos; não é prova de ausência de dependências arbitrariamente construídas. Excluídos 21 arquivos (9094291 bytes de fontes versionadas), incluindo cinco scripts, três UIDs e 13 JSONs da árvore antiga. Alterações restritas a código obsoleto, testes e documentação; nenhum arquivo de save, cena ativa ou asset gráfico compartilhado excluído. Mantidos IDs e compatibilidade de talentos, simuladores, arquivos de referência e navegação/cabeçalho ativos. Lista integral no diff e no changelog. Sem checkout local/Godot disponível; importação, regressão e análise de assets locais pendentes.
