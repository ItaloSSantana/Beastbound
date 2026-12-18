# Auth foundation (development only)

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
