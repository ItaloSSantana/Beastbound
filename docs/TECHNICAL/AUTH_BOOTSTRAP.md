# Account bootstrap development checkpoint

AuthBootstrap is first in the autoload order. Normal launches remain in legacy mode. The explicit --auth-scoped-dev user argument enables session restoration and account selection before subsequent autoloads. --claim-legacy-dev is a separate explicit migration opt-in. Never use these flags against a valuable save until runtime validation is complete. No automatic legacy claim occurs.

A failed restoration selects an isolated disposable namespace and quits with code 2 rather than opening shared data. If storage is unavailable even for quarantine, fail hard before later autoloads run. This is a development harness, not a production login flow. The current V4 preview must not be used to switch identity inside a scoped process; UI activation, session entry, logout/restart lifecycle and mobile behavior remain pending. Existing session creation tests use isolated fixture files, so a dedicated end-to-end fixture launcher is needed before enabling this flag.

Cleanup acceptance criteria after functional integration: remove preview-only login branches, obsolete boot flow only after checking scene and script references, duplicate helpers and superseded tests; retain migrations, compatibility readers, regression fixtures and any dynamically loaded resources still needed. Run reference audit and full regression before deleting. Do not remove original user saves or assets indiscriminately.

Runtime validation pending.
