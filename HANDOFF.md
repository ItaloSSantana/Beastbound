# Beastbound handoff

## Current branch

Work continues on `feature/auth-foundation`, based on `c88ad14` plus the current
service-extraction batch. Do not merge to
`main` or `dev` from this branch. The working tree contains user-owned assets,
UID/import metadata and a modified profile view; classify these before staging.

## Architecture

The project is being migrated incrementally to MVVM + Services +
Repository/Provider. Godot scenes and view scripts own layout and input. ViewModels
own presentation state and commands. Domain managers remain authoritative until
their rules have a tested service extraction. `SaveManager` remains the persistence
coordinator; repositories/providers hide account paths and identity storage.

`AppServices` (`scripts/core/application_services.gd`) is the composition root for
the existing autoloads. It resolves services by name without duplicating them and
supports standalone-scene fallback. Persistent shell, combat UI and profile view
use it for their primary dependencies. Transfer, Bestiary, Settings, Records and
Forge views use `ServiceAccess` for the same contract. Other direct autoload lookups are an
explicit migration backlog, not safe deletion candidates.

The current batch adds `SaveEnvelopeProvider`, `RewardSettlementService`,
`CombatHitService` and `HeroTeamService`. They are scene-independent
boundaries; `SaveManager`, `RewardManager`, `CombatManager` and
`HeroRoster` retain mutation, persistence, signal and lifecycle ownership.
No balance or save schema changed.

The following checkpoint adds EconomyRepository for ConfigFile I/O,
MapProgressionStateCodec for pure campaign serialization, and migrates
Beastbond and Boot views to ServiceAccess. Their existing fallbacks preserve
standalone-scene fixtures.

The latest checkpoint adds OfflineProgressionStateCodec and migrates safe
settings, missions and combat-control consumers. The offline manager was not
split beyond its state codec because its lifecycle and reward coordination
must remain atomic.

The current checkpoint also adds ProfileRepository for profile ConfigFile I/O
and migrates BestiaryManager, CollectionManager and BuildPresets to
ServiceAccess. OfflineProgressionManager was reviewed but not split
speculatively because it combines lifecycle, snapshots, rewards and manager
coordination; it remains an explicit follow-up boundary.

The final migration checkpoint moves remaining presentation/domain consumers
from direct /root lookups to ServiceAccess (Heroes, hero progress, inventory
feedback, offline progression, rewards, settings, missions and combat
controls). A full static classification found no safe legacy deletion:
remaining direct lookups are infrastructure, standalone-scene compatibility or
manager lifecycle/transaction coordination. The audited direct-reference count
is 127, down from 176 at the start of the final migration.

## Preserved systems

Combat, campaign difficulty, heroes, talents, skills, equipment, inventory,
rewards, offline progression, profile, settings, tutorial, bestiary, collections,
achievements, history/telemetry and build presets remain on their validated
production managers. Account-scoped runtime isolation, backup/journal recovery and
legacy save migration must be preserved. No balance or save-format changes are part
of this refactor.

## Validation

Godot 4.7.2 headless import passes. The focused composition test and the new
envelope, settlement, combat-hit, team-service, economy-repository and map-codec
tests pass. Reward, campaign,
talent/equipment and global-combat integration tests also pass. The full
regression baseline was
started after correcting `StorageService.plan_additions`, which previously used an
undeclared `_reservedcurrent_inventory` variable; the corrected code uses
`current_reserve`. Re-run `tools/run_regression.ps1` with the project Godot binary
before merging further architectural batches.

## Legacy audit

No safe deletion was identified from static references alone. Journey controller,
modern design, talent test mode, Stage 6 records, scene navigation, item
definitions and existing ViewModels are still referenced by scenes, tests or
runtime code. Keep them until replacement contracts and affected tests are
migrated. Do not apply the `Backup local da árvore de talentos` stash blindly.

## Next migration batches

1. Add explicit repository contracts around remaining persistence-heavy managers.
2. Migrate secondary Views/ViewModels to `AppServices` with standalone fallbacks.
3. Extract combat and reward coordination only where deterministic tests cover
   event ordering and transaction rollback.
4. Re-audit references before any deletion.
5. Run regression, auth isolation and live account switch fixtures, then update
   this handoff and `docs/TECHNICAL/UI_ARCHITECTURE.md`.
