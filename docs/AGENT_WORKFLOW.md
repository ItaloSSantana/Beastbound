# Fluxo multiagente no Codex — Beastbound

O Codex principal continua sendo o único ponto de contato: interpreta a solicitação, decide se delegar ajuda, define escopo e restrições, integra o trabalho e apresenta o resultado final. O projeto não cria automaticamente um agente para cada tarefa.

## Agentes disponíveis

| Agente | Responsabilidade | Referências iniciais |
| --- | --- | --- |
| `gameplay_agent` | Regras e estado de combate, heróis, inimigos, ondas, capítulos, progressão, equilíbrio, habilidades, recompensas, inventário, equipamentos e persistência. | `docs/ARCHITECTURE.md`, `docs/SYSTEMS/` do sistema afetado, `docs/TECHNICAL/AUTOLOADS.md` |
| `ui_agent` | Cenas, componentes, navegação, responsividade, Safe Area, assets, estados visuais e microanimações. | `docs/SYSTEMS/UI_AND_NAVIGATION.md`, `docs/SYSTEMS/MICROANIMATIONS.md`, `docs/TECHNICAL/MOBILE_CONFIGURATION.md`, `docs/TECHNICAL/ASSETS_AND_RESOURCES.md` |
| `qa_agent` | Reprodução de bugs, execução de testes relevantes, integração e regressão. Atua em leitura por padrão e não corrige gameplay/UI. | `docs/TECHNICAL/TESTING.md` e documentação do sistema afetado |
| `documentation_agent` | Documentação técnica e de design, decisões, instruções e changelog. | `docs/README.md` e documentos afetados |

As instruções individuais estão em `.codex/agents/`. A configuração limita a quatro agentes simultâneos; isso é um teto, não uma instrução para iniciar todos. A delegação usa o contexto mínimo suficiente e evita agentes editando o mesmo arquivo.

## Como pedir

Pode citar o nome do agente no pedido, por exemplo:

- “Use `gameplay_agent` para implementar a regra de XP descrita em `docs/SYSTEMS/PROGRESSION.md`; não altere a UI.”
- “Peça ao `qa_agent` para executar os testes do Mapa e relatar regressões, sem editar arquivos.”
- “Use `ui_agent` para ajustar esse painel preservando as dimensões e assets atuais.”
- “Após a implementação aprovada, peça ao `documentation_agent` para registrar somente o comportamento confirmado.”

Também pode pedir ao Codex principal para avaliar se uma tarefa precisa de delegação; tarefas curtas e dependentes normalmente ficam com ele. Para trabalho paralelo, cada agente recebe arquivos e resultados esperados distintos. O principal revisa e integra as saídas.

## Como identificar a delegação

No Codex desktop, uma tarefa delegada aparece na atividade de subagentes; é possível abrir a conversa do agente e conferir seu resumo. Se não houver atividade ou conversa de agente, o trabalho foi feito diretamente pelo Codex principal. O relatório final deve separar alterações próprias e resultados delegados quando isso for relevante.

Agentes herdam as permissões da conversa principal; as instruções de papel não criam um sandbox separado. A configuração `.codex/config.toml` e os agentes de projeto são lidos quando o projeto confiável inicia uma sessão do Codex. Se os papéis não aparecerem numa conversa que já estava aberta, abra uma nova conversa do Codex com este repositório confiável.

## Regras comuns

- Preservar trabalho local, identidade visual, viewport 1080×1920, fontes Nunito/Exo 2 e Godot 4.7.2.
- Não criar funcionalidades indefinidas, alterar escopos alheios ou fazer operações destrutivas do Git.
- Testes e documentação devem refletir o que realmente foi executado e implementado.
- Commit só com autorização explícita do usuário.
