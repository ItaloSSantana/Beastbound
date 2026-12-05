# Detalhes do herói — layout visual

Cena independente: `res://scenes/hero_details/hero_details.tscn`, na branch `feature/hero-details-ui`. A propriedade `estado` no inspetor apresenta seis composições estáticas: Recolhido, Ofensivo, Defensivo, Elemental, Todos e Composição. Dados são demonstrativos; cálculos e integração aos atributos reais ainda não foram implementados. Os SVGs específicos da exportação foram copiados para `hero_details_assets/hero_details/`; a referência foi preservada.

O botão Ver detalhes abre uma instância sobre a tela de Heróis; fechar preserva a tela. Categorias, popup demonstrativo e controles de fechamento foram ligados para inspeção. A tabela elemental ganhou ícones e colunas individuais. `test_hero_details_modal.gd` passou para abertura única, bloqueio da TabBar, expansão, popup, fechamento e preservação da seleção. A referência React não pôde ser renderizada localmente porque as dependências não estão instaladas; os valores de CSS e SVGs exportados foram consultados. O fluxo integrado foi validado por cliques e rolagem; a aprovação visual foi concedida pelo usuário.

## Microanimações

O modal e o popup usam transições de escala e opacidade de 200 ms; as categorias ajustam altura e rotação do indicador em 220 ms, sem reconstruir o conteúdo ou a rolagem. Botões recebem feedback discreto, inclusive Ver detalhes; a barra de rolagem ganha realce ao passar o ponteiro. Tweens anteriores são interrompidos nas mesmas propriedades para permitir interações rápidas. O modal mantém a navegação bloqueada até o fechamento terminar. Dados continuam demonstrativos e os seis estados estáticos permanecem disponíveis.

Validados em execução gráfica: abertura, expansão e recolhimento, abertura e fechamento do popup, rolagem, fechamento por X e botão, e navegação para Inventário. `test_hero_details_modal.gd` verifica também interações consecutivas, preservação da rolagem, bloqueio e liberação da navegação e os estados estáticos. As microanimações foram aprovadas visualmente pelo usuário. A validação em dispositivo Android permanece pendente.

O realce de toque foi limitado ao interior dos controles, com cantos arredondados. Os dois botões X receberam uma moldura discreta com o símbolo centralizado.
