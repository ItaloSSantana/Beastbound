# Continuidade do Beastbound

Este documento descreve o estado da branch de desenvolvimento após as etapas 1 a 6 e a revisão parcial de interfaces. A aplicação usa Godot 4.7.2 e GDScript. A cena de entrada definida no projeto é scenes/boot/boot_screen.tscn, que carrega Main.tscn. O shell persistente mantém cabeçalho e TabBar, enquanto GameManager conserva o combate ao trocar telas.

## Onde encontrar cada parte

- scripts/combat, scripts/heroes e scripts/progression: combate, personagens, habilidades, talentos, vínculos e progressão.
- scripts/map, scripts/rewards e scripts/persistence: campanha, economia, inventário, equipamentos, ferreiro e salvamento.
- scripts/profile, scripts/settings, scripts/tutorial, scripts/bestiary, scripts/collections e scripts/build_presets: perfil, opções, onboarding, bestiário, coleções e presets.
- scripts/ui e scenes: apresentação, shell, modais e telas. Os recursos Esmeralda estão em ui/emerald e fontes em fonts/emerald.
- resources: catálogos e Resources do jogo. tests contém testes Godot.
- tools/balance_optimizer e ferramentas de simulação independentes: ferramentas experimentais; seus resultados não são parâmetros de produção.
- tools/diagnostico_manual.ps1 e tools/diagnostico_*.gd: perfis isolados para validação manual.

O projeto inclui as imagens opcionais em ui/emerald/reference que o tema pode carregar dinamicamente. Os demais diretórios de exportação visual do Figma não são dependências de execução.

## Estado funcional

As etapas 1 a 6 incluem campanha independente por dificuldade, recrutamento, inventário e Reserva, loot configurável, operações de ferreiro, farm offline conservador, perfil, configurações, tutorial, bestiário, conquistas, objetivos, coleções, telemetria, histórico e presets. Algumas integrações de gameplay e telas ainda precisam de validação manual. Veja os documentos individuais em docs/SYSTEMS.

SaveManager usa arquivos user:// por domínio, gravação atômica, journal para operações coordenadas e snapshots. A retomada de combate é por checkpoint seguro, sem estado exato dos atores. A documentação de referência é [Arquitetura de saves](SAVE_ARCHITECTURE.md). Os dados offline usam histórico de vitórias e valores dos catálogos; baús pagos e recompensas de primeira conclusão não são simulados. Não há sincronização de saves em nuvem.

O Balance Optimizer continua disponível, mas não substitui a validação das regras reais nem está calibrado integralmente para a economia offline. A calibração de produção permanece pendente. Consulte docs/SYSTEMS/OFFLINE_PROGRESSION.md e os documentos das ferramentas.

## Interface e pendências

O Design System Esmeralda usa componentes, tipografia e recursos compartilhados; consulte docs/SYSTEMS/MODERN_DESIGN_SYSTEM.md. A revisão mais recente corrigiu sobreposições nas conquistas, seções ausentes de configurações, perfil, Bestiário, camadas de modais, resumo de onda, habilidades no cenário completo e apresentação inicial. Aventura, Perfil, Configurações, Conquistas e Bestiário foram inspecionados na janela reduzida com viewport lógico 1080 × 1920. Ainda é necessária inspeção visual detalhada das demais telas e de textos longos, estados e resoluções. As capturas não foram salvas. Android, toque em aparelho e exportação continuam pendentes. A barra de atalhos do cabeçalho e a tela inicial merecem revisão visual pelo usuário.

A worktree original mantém uma alteração não commitada que remove window/stretch/aspect="keep" de project.godot. A versão registrada preserva keep, conforme decisão anterior do usuário. A alteração local não foi descartada nem incluída por não haver evidência de que deva substituir essa configuração.

## Execução e testes

Abra project.godot no Godot 4.7.2 e pressione F5. Em Windows, na pasta do projeto, o diagnóstico isolado pode ser iniciado com:

```powershell
powershell -ExecutionPolicy Bypass -File tools/diagnostico_manual.ps1 -Cenario completo
powershell -ExecutionPolicy Bypass -File tools/diagnostico_manual.ps1 -Cenario offline
powershell -ExecutionPolicy Bypass -File tools/diagnostico_manual.ps1 -Cenario backup
```

O caminho dos executáveis do Godot no iniciador é específico da máquina de desenvolvimento e deve ser ajustado em outras máquinas. Perfis de diagnóstico usam APPDATA isolado por cenário. O checklist de validação e os demais cenários estão em [Testes](TESTING.md).

A última regressão após a revisão de UI executou 81 scripts tests/test_*.gd em processos com APPDATA separado e passou sem falhas ou timeouts. Importação headless passou com o aviso ambiental do Windows referente ao repositório de certificados. Não confunda esses resultados com aprovação visual ou validação em dispositivo.

## Próximos passos

1. Completar a validação visual dos fluxos das etapas 1 a 6 usando os cenários isolados.
2. Corrigir divergências reproduzidas e executar os testes afetados.
3. Planejar a calibração de economia e balanceamento considerando progressão offline.
4. Tratar Android, Loja e novos sistemas somente quando forem autorizados.
