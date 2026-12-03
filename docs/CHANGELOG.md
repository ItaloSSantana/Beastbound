# Changelog

## 2026-12-03 — Feedback visual dos controles de combate

- O componente CombatControlBar passou a destacar de forma persistente a pausa e a repetição ativa, mantendo o ícone de loop visível em ambos os estados.
- Os botões PAUSE e REPETIR agora delegam a microanimação de pressão ao componente, com retorno suave à escala original.
- Adicionado teste dedicado para estados, pressão, soltura, legibilidade e capturas gráficas da barra.
- Corrigida a interação real: PAUSE e REPETIR usam botões nativos independentes; os eventos de mouse/toque não dependem do hit-test manual de `ui_microanimations.gd`.
- Atualizado o teste dedicado para enviar eventos pelo viewport e verificar ações isoladas de pausa e repetição.

## 2026-12-03 — Documentação técnica e funcional

- Adicionada a referência central em `docs/` após inspeção de cenas

## 2026-12-03 — Mapa e progressão da campanha

- Integrada a tela do Figma como scenes/map/Map.tscn, com assets isolados em map_assets/ e tipografia Nunito/Exo 2 existente.
- Criado MapProgression com quatro capítulos, dez fases cada e dificuldade por fase em memória.
- Adicionado botão Mapa na Aventura e rotas de retorno para Aventura, Heróis e Equipamentos.
- GameManager usa ondas configuradas por fase e exige confirmação antes de substituir batalha ativa.
- Adicionados testes de progressão e integração; atualizada a suíte de regressão e a documentação do sistema.
