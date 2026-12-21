# Auth foundation (development only)

## Interface de entrada aprovada

A cena scenes/auth/login_screen.tscn é a entrada padrão do projeto. O usuário aprovou a composição Royal Emerald de login e registro como referência oficial da autenticação na branch experiment/emerald-royal-design-system. As variantes são carregadas diretamente pelo login_screen.gd. Os detalhes visuais estão documentados em docs/SYSTEMS/MODERN_DESIGN_SYSTEM.md. A validação física em Android permanece pendente.

## Gerenciamento de conta local

A tela secundária fica em Configurações → Conta → Gerenciar conta. O ViewModel
consulta a sessão do AuthBootstrap e o nome do PlayerProfile. A interface
reutiliza os componentes Royal Esmeralda e PressFeedback. A sessão de
autenticação com dados isolados continua sendo ativada explicitamente no
debug com `-- --auth-scoped-dev`. Sem essa opção o gerenciamento informa que
não há conta disponível e o fluxo legado permanece intacto.

O MockAuthProvider altera a senha mediante verificação da senha atual.
A vinculação de visitante mantém o mesmo ID e diretório, rejeitando e-mails
já cadastrados sem mesclar progressos. Visitantes devem vincular a conta antes
de sair ou trocar de sessão, pois não possuem credenciais de retorno.
Trocar conta salva e encerra a sessão, voltando ao login existente.
A recuperação aceita uma solicitação simulada, sem enviar e-mail nem alterar
a senha. Não há autenticação externa ou segurança de produção.

A exclusão exige a palavra EXCLUIR e, para contas com senha, a senha atual.
Após salvar, o repositório registra um journal e move apenas o diretório da
conta selecionada para uma área temporária. A remoção da identidade local
precede a limpeza após desmontar os gerenciadores. Uma falha de identidade
restaura o diretório; a recuperação na inicialização restaura ou conclui a
limpeza conforme a existência da identidade. O journal é preservado se a
limpeza falhar. Dados legados fora da conta não são excluídos.

### Validação e uso

Inicie o Godot 4.7.2 com `--path . -- --auth-scoped-dev`, registre uma conta
fictícia ou entre como visitante e abra Configurações → Gerenciar conta.
Para testes isolados, use também `--auth-fixture=<token_alfanumerico>`;
esse modo guarda os dados em um namespace de teste separado.
Os testes dedicados são `tests/test_account_management_storage.gd` e
`tests/account_management_fixture.tscn`. O segundo exige
`-- --auth-scoped-dev --auth-fixture=<token_novo>`.
Capturas gráficas estão em `docs/screenshots/account-management/`.
A validação manual foi aprovada em 20/12/2026. A validação em Android físico permanece pendente.

## Histórico da fundação


- AuthProvider is a synchronous local contract for this first mock. Remote providers will need asynchronous operations and server-issued tokens; never treat mock IDs or local session files as authentication proof.
- MockAuthProvider persists isolated fixture identities in user://auth/mock_accounts.cfg, with normalized email uniqueness, salted iterative mock verifiers, guest and provider-subject identities, guest linking preserving the ID, and simulated unavailability.
- AuthManager persists the mock account identifier separately in user://auth/session.cfg and supports restoration and logout. No real passwords or personal information should be used. The local verifier and session are not production security.
- No network traffic, real OAuth, password reset email, autoload, or UI changes in this commit.
- Gameplay managers currently initialize shared user:// saves before login. Do not enable multiple playable accounts until account-scoped bootstrap, domain paths, transaction journals, backups, migration and offline state are tested. Do not fix the existing project-name encoding until its save-directory impact is assessed.
- Next: account-scoped storage/bootstrap and isolated regression fixtures; then wire the existing Emerald UI to the manager, add controlled mock recovery and logout, and verify account switching and migration.
- Validation: test_auth_foundation.gd plus existing regression. Runtime validation pending on the Windows Godot installation.

## Emerald authentication components

Login and registration use the final Emerald UI PNGs from
`ui/emerald/auth/`. Both tabs share `tab.png` and both social actions share
`social_button.png`. The primary action uses `primary_button_simple.png`.
Native buttons, field editors, text, existing icons and authentication callbacks
retain their roles. Fields preserve the end caps with NinePatchRect. The
`auth_top_light.gdshader` shader highlights the top edge on interaction without
changing the contour.

Login and registration were captured from the graphical Godot 4.7.2 runtime.
The user approved the UI and interaction animations on 18/12/2026.
Physical Android validation remains pending.

The final asset manifest is maintained in `ui/emerald/auth/manifest.json`.
The superseded installer packages and unused legacy ornaments were archived
outside the project. No runtime assets were changed during consolidation.
