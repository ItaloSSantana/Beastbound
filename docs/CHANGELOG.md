# Changelog

## 2026-12-03 — Documentação técnica e funcional

- Adicionada a referência central em `docs/` após inspeção de cenas

## 2026-12-03 — Mapa e progressão da campanha

- Integrada a tela do Figma como scenes/map/Map.tscn, com assets isolados em map_assets/ e tipografia Nunito/Exo 2 existente.
- Criado MapProgression com quatro capítulos, dez fases cada e dificuldade por fase em memória.
- Adicionado botão Mapa na Aventura e rotas de retorno para Aventura, Heróis e Equipamentos.
- GameManager usa ondas configuradas por fase e exige confirmação antes de substituir batalha ativa.
- Adicionados testes de progressão e integração; atualizada a suíte de regressão e a documentação do sistema.
