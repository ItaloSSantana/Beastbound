# Checklist manual consolidado — Etapas 1 a 6

Esse checklist é uma lista para homologação no Godot e em dispositivo, não uma afirmação de que cada fluxo foi revalidado nesta entrega. A suíte automatizada e importação headless estão registradas em `docs/TECHNICAL/TESTING.md`.

## Shell e ciclo principal

- [ ] Abrir o projeto no Godot 4.7.2 e iniciar pelo botão Play.
- [ ] Trocar entre Aventura, Heróis, Inventário, Perfil/Mapa e voltar sem reiniciar o combate.
- [ ] Confirmar cabeçalho/tabbar universais, safe area e overlays sem navegação por trás.
- [ ] Executar ciclo de batalha, vitória/derrota, recompensas, evolução e reinício.

## Personagens, habilidades e equipamentos

- [ ] Selecionar e montar equipe, consultar Detalhes do Herói e árvore de habilidades.
- [ ] Testar slot vazio/equipado e comparar atributos no equipamento.
- [ ] Testar operações funcionais atuais de Inventário/Ferreiro, incluindo modal de descarte e detalhes.
- [ ] Confirmar que os presets não duplicam equipamento nem ignoram incompatibilidades ou custos.

## Etapa 6

- [ ] Abrir Conquistas, Objetivos, Coleções e Histórico pelos atalhos do Perfil e Histórico pela Aventura.
- [ ] Confirmar que a conclusão mostra feedback discreto enquanto o combate continua.
- [ ] Completar um marco real, reiniciar o jogo e confirmar persistência sem progresso retroativo.
- [ ] Registrar uma batalha, consultar relatório, filtrar e comparar duas execuções compatíveis.
- [ ] Ativar/desativar estatística ao vivo em Configurações e confirmar o padrão desligado após instalação nova.
- [ ] Criar/editar/aplicar preset, verificar custo de talento e tentar item indisponível/pertencente a outro herói.
- [ ] Descobrir inimigo pelo combate e confirmar que coleção e Bestiário exibem o mesmo estado.
- [ ] Adquirir equipamento aleatório, desmontá-lo e confirmar família descoberta com posse atual zero.

## Mobile

- [ ] Repetir os fluxos de navegação, modais, combate, histórico, presets e rolagem em aparelho Android com toque.
- [ ] Validar safe area, desempenho, consumo de energia/memória e retorno de suspensão.

## Resultado automatizado da Etapa 6

- [x] Testes focados de conquistas/objetivos, telemetria/histórico, presets, coleções, integração de eventos e carga da UI.
- [x] Importação headless do editor e inicialização padrão no Godot 4.7.2.
- [ ] Aprovação visual manual das telas novas e dos relatórios.
- [ ] Regressão completa sem falhas: a rodada sequencial de 80 scripts teve 67 aprovações, 5 falhas e 8 timeouts; veja a lista em `docs/TECHNICAL/TESTING.md`.
- [ ] Validação em aparelho Android.
