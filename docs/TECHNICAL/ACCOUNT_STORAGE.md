# Account-scoped storage foundation

The AccountStorage object resolves explicit account IDs to account-specific domain files, journals and backup directories. It is not yet bound to live autoloads; gameplay still uses its existing paths. Do not enable multi-account gameplay until the bootstrap and every consumer are routed consistently.

Legacy migration is opt-in for a single designated account and runs only before its gameplay managers start. Validate and recover legacy transactions first; pending journals or replacement files block migration. A claim reserves the legacy data for one account; retries by the same owner are allowed. Source configs are copied into staging, hashes are verified, and the directory is published by rename. The originals remain untouched. Existing account directories are never overwritten. The prior snapshot and journal formats contain paths and must not be blindly copied. Device settings currently belong to the legacy domain list; separating them is a future design choice.

This is a single-process development migration, not a concurrent or server-authoritative mechanism. If interrupted, keep original files and the claim; retry for the same account. If the claim itself is unreadable, manual inspection is required. Do not remove the claim to assign old data to another account.

Tests: test_account_storage.gd covers scoped paths, legacy copy, blocked transaction, exclusive ownership, independent writes and idempotency. Godot execution pending.

Next: integrate account bootstrap and scope every direct load/save, transactions, backups, offline clock, autoload initialization and legacy skill paths. Only after those checks pass wire the approved UI to actual mock sessions.
