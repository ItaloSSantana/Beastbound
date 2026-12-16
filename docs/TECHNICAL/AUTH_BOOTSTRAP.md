# Account bootstrap development checkpoint

Normal launches remain legacy while --auth-scoped-dev opts into the experimental flow. Existing valid sessions select storage before autoload initialization. Without a session, gameplay autoloads retain their node identities but defer initialization, process callbacks and persistence notifications until authentication. Auto-loot construction defers disk reads. Successful login selects storage and initializes managers in original autoload order. The first-login close/relaunch modal and quarantine allocation were removed. Logout still flushes and closes; same-process teardown requires separate lifecycle work. --claim-legacy-dev remains explicit; test only against disposable data.

Runtime validation pending: startup ordering, deferred callbacks, manager initializers, direct file access, account A/B isolation, offline and backups. Existing regression defaults remain legacy. Cleanup of preview compatibility and obsolete boot resources is deferred until replacement is validated; preserve migrations and regression fixtures.

## Session shutdown and recovery
Logout flushes profile time, retries the offline checkpoint, and verifies backup flush before clearing the local session. Active transactions cannot report a successful backup flush. Recovery now uses the provider contract and returns identical mock acceptance for existing and unknown addresses; it sends no email and changes no password. Same-process teardown is not enabled: live manager references, deferred callbacks and autoload globals must be isolated before resetting the namespace. Runtime tests remain pending.

## Runtime fixture
Run tools/run_auth_runtime_fixture.ps1 after importing Godot. It launches three processes with a unique debug-only fixture namespace under user://auth_runtime_fixtures, with independent mock credentials and session storage. Stages A, B and A again check deferred initialization, account path selection, persistence and foreign/legacy write rejection, then exercise logout. No automatic deletion of fixture data. The fixture rejects migration and talent-test flags. This verifies cross-process isolation, not same-process account switching. Tests have not been executed yet.

## Validation checkpoint
The fixture now also restores A's persisted session on a fourth launch. SaveManager rejects pre-login writes/transactions in scoped mode and rejects mixed-account recovery archives before restoring any entry. Scoped mode is debug-only and incompatible with talent-test overrides. The fixture and full regression should be run before changing autoload lifetime or deleting preview compatibility. Same-process switching remains deliberately blocked: direct global autoload references cannot safely be replaced by simply freeing and recreating their nodes. Runtime verification is required before further lifecycle changes.

## Runtime service
GameplayRuntimeService owns the ordered registry, initialization preflight and shutdown persistence. AuthBootstrap delegates these operations rather than duplicating gameplay dependencies. Existing autoload identities and namespace lock are retained in this checkpoint. This is a prerequisite for safe teardown, not same-process account switching. The existing four-process fixture was reported passing at d2ddcd5; new service tests and full regression remain pending.
