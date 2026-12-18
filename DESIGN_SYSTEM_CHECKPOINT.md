# Beastbound — Design System / checkpoint 2

**Registro histórico:** este checkpoint descreve a consolidação anterior. A direção vigente é Emerald Royal; consulte `docs/SYSTEMS/MODERN_DESIGN_SYSTEM.md` e `docs/CHANGELOG.md` para as alterações e pendências de 15/12/2026. Não usar a antiga paleta roxa como padrão atual.

## Etapa 1
Validação manual do usuário: 8/8 OK (mapa, bloqueios, dificuldade, confirmação, vitória/derrota, recompensas, descarte, navegação). Commits d1ed4e4, 9c3a613, 2f61f7a.

## Auth — componentes Emerald Royal

A tela de autenticação utiliza as molduras fornecidas em `ui/emerald/auth/`.
Os controles `Button` e `LineEdit` mantêm texto e ícones independentes.
Os campos preservam os chanfros com NinePatchRect e iluminam a mesma
moldura no foco. A interface e as microanimações foram aprovadas manualmente
em 18/12/2026. Validação em Android físico pendente.

## Etapa 2 — Consolidação de tokens
Fonte principal: `scripts/ui/modern_design.gd`. Fundo #201a2b, superfície #2c2438, elevado #372d44, borda #483c54, ouro #c5a06b, texto #f2edf6, secundário #a99db8. Usar tokens semânticos para sucesso, destruição, ofensivo, defensivo e utilidade. Nunito Bold/ExtraBold para leitura; Exo 2 para títulos. Os valores existentes foram preservados para evitar regressões visuais.

Usar `surface`, `rpg_surface`, `rpg_frame`, `backdrop`, `make_label`, `label_style`, `center_ink`, `button_palette` e `motion` para novas interfaces; preferir os componentes de `ui/components/modern`. Referência de layout: 1080×1920. Preservar Safe Area existente e testar em Android. Não substituir geometria específica de telas por espaçamentos genéricos sem validação.

Migração neste lote: shell, heróis, inventário, mapa, combate, habilidades, detalhes e microanimações. Não altera regras de combate, progressão, inventário ou navegação. Estilos específicos de raridade e arte permanecem locais. Testes Godot e Android pendentes; não considerar a migração de todos os valores locais concluída apenas por este checkpoint.

## Encerramento do escopo revisado
Por decisão do usuário, a modernização visual está congelada. A limpeza remove somente o grupo legado de inventário expandido/equipamentos e dados demo, sem remover assets de referência. A documentação oficial permanece indexada em `docs/README.md`. A regressão no Godot após a limpeza ainda é necessária; este registro não representa aprovação de merge na main.

## Validação manual final — 2026-12-08
Etapa 2: 8/8 verificações aprovadas pelo usuário (inicialização, combate, heróis/equipe, habilidades, inventário/drops/descarte, mapa/progressão, shell e aparência). Total das etapas 1 e 2: 16/16. Testes headless e Android ainda não executados. Branch experimental à frente da main, sem divergência da base no momento da comparação. Não promover sem regressão automatizada.

## Etapa 3 — aprovação final (2026-12-08)
Validação manual acumulada: 16/16. Regressão local Windows, Godot 4.7.2 headless, confirmada pelo usuário no commit `1493f991897c91d31722aa9e84eda800dabd71d4`: `Testes: 20; falhas: 0`. Promoção à main autorizada pelo usuário. Modernização visual congelada; próximas alterações focam mecânicas e progressão de habilidades. Validação física e exportação Android continuam pendentes; aprovação headless não equivale a homologação Android.
