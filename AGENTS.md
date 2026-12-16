# Instruções do projeto Beastbound

## Contexto e leitura

- Este é um protótipo mobile em Godot 4.7.2. Preserve o viewport de 1080×1920, a Safe Area, as fontes Nunito e Exo 2 e os assets existentes.
- Antes de alterar um sistema, consulte `docs/README.md` e apenas as referências relevantes em `docs/`. A documentação do Mapa, combate, equipe, progressão, recompensas, inventário, equipamentos, navegação, assets e testes descreve os limites atuais.
- Preserve a continuidade do combate e use o `GameManager` existente como fonte global de sessão. Não crie uma segunda simulação ao trocar de tela.

## Coordenação

- O Codex principal é o ponto de contato do usuário e mantém a decisão e revisão finais.
- Use os agentes em `.codex/agents/` somente quando a tarefa realmente se beneficiar de especialização ou trabalho independente. Tarefas simples ficam com o agente principal; não invoque todos por padrão.
- Ao delegar, envie objetivo, contexto curto, arquivos relevantes, restrições e resultado esperado. Não peça a dois agentes para editar o mesmo arquivo; separe tarefas dependentes em sequência.
- O principal integra e revisa os resultados dos agentes antes de apresentar a conclusão.

## Preservação e escopo

- Verifique `git status` antes de editar e preserve alterações locais, inclusive as que não pertencem à tarefa.
- Não use operações destrutivas do Git; não troque a versão do Godot nem introduza dependências sem necessidade.
- Não crie funcionalidades de jogo não especificadas ou não aprovadas. Mantenha cada mudança no escopo pedido.
- Não faça commit sem autorização explícita do usuário.

## Validação e documentação

- Valide a mudança com os testes existentes mais relacionados; relate comandos, resultados e limitações reais. Não declare sucesso sem executar a validação correspondente.
- Atualize somente a documentação afetada e descreva como implementado apenas o comportamento confirmado no código e nos testes.
- Consulte `docs/AGENT_WORKFLOW.md` para responsabilidades e delegação dos agentes.

## Changelog obrigatório (decisão do usuário, 2026-12-15)

- Toda alteração entregue deve atualizar `docs/CHANGELOG.md` no mesmo lote, inclusive correções visuais, assets, refatorações, testes e documentação. Não aguardar uma etapa futura.
- Registrar data, escopo e categorias **Adicionado**, **Alterado**, **Removido**, **Corrigido**, **Validação e pendências**. Omitir categorias vazias; distinguir remoção funcional de exclusão física de arquivos. Informar migrações, efeitos sobre saves e assets distribuídos separadamente.
- Atualizar os documentos existentes do sistema afetado e o roadmap quando mudar prioridades. Registrar decisões duráveis em `docs/DECISIONS/ARCHITECTURE_DECISIONS.md` quando relevantes.
- Separar implementação confirmada no código, testes realmente executados, aprovação visual do usuário e pendências. Não marcar como concluído o que não foi validado.
- Antes de encerrar, conferir se o changelog e os documentos afetados fazem parte da alteração; preservar histórico anterior. O agente principal é responsável por essa conferência, mesmo quando delegar.

## Baseline visual e limpeza
- A UI aprovada está congelada: preserve dimensões, estilos, assets e comportamento, salvo solicitação específica.
- Antes de remover código, revise referências por caminho, UID, carregamento dinâmico, cenas e testes. Não remova assets por ausência de uma referência textual isolada.
- Alterações de documentação devem aproveitar `docs/README.md` e documentos existentes; não criar índices concorrentes.

## Lotes de consultas ao GitHub (decisão do usuário, 2026-12-16)

- Limite cada grupo de operações do conector a dez consultas. Reaproveite os resultados, prossiga em lotes consecutivos enquanto houver acesso e preserve checkpoints verificáveis. Não declare conclusão sem publicação e validação proporcionais ao escopo. Registre bloqueios reais e pendências.
