# UI architecture: MVVM + Services + Repository/Provider

Adopt incrementally for new and refactored Beastbound interfaces. Do not rewrite the combat engine solely to match UI architecture.

- View: Godot scenes and Control scripts own layout, textures, input widgets, animation, focus and navigation. They forward user actions and render state/signals.
- ViewModel: RefCounted presentation state, form validation and user-facing feedback. No scene tree, Control references or file I/O. Dependencies injected by composition.
- Services: AuthManager coordinates account operations and session lifecycle; domain rules remain independent of presentation.
- Repository/Provider: AuthProvider defines the identity data contract; MockAuthProvider implements local development identity data; SessionRepository owns local session file operations; AccountStorage resolves account namespaces and migration.
- Flow: View -> ViewModel -> Service -> Repository/Provider. Results and signals return to View.
- Do not retain passwords in observable state or log credentials. Local mock only; real backend will need async calls and server-issued sessions.
- Existing V4 login uses explicit preview behavior until safe account-scoped gameplay bootstrap is complete. The ViewModel can accept AuthManager in isolated tests, but production screen composition intentionally does not inject it yet.
- Keep existing save paths and gameplay unchanged until the account bootstrap is verified. No multi-account gameplay in this commit.
- Tests: existing UI preview, auth foundation, account storage, new login ViewModel test. Runtime checks pending.

## Profile and settings
ProfileViewModel owns overview retrieval, identity feedback and count/time formatting. SettingsViewModel owns presentation commands, state signals, settings feedback, backup path normalization and logout delegation. Views retain layout, navigation, native dialogs and volume debounce timer. Existing domain managers remain services; no save format or art changes. Focused tests added; execution pending.

## Inventory and heroes — first extraction
InventoryViewModel centralizes storage queries, protected selection, capacity preview and lock toggles. HeroesViewModel owns roster commands, queries and signal forwarding. Existing scene controllers retain layouts and gesture state. Inventory transaction/confirmation orchestration and equipment detail projections still require separate refactoring. Focused tests authored, not executed.

## Inventory commands and transfer
InventoryViewModel now owns discard snapshots and confirmation revalidation, withdrawal, expansion and equipment toggles. EquipmentTransferViewModel owns target queries, preview formatting and the transfer command; RewardManager remains authoritative. Confirmations cannot change storage between preview and commit. Visual overlays and navigation remain in views. Focused and integration execution pending.

## Talent presentation commands
TalentViewModel owns investment availability, loadout edits, automatic/manual mode and reset delegation. Preview is read-only at the command boundary. Talent catalog and HeroRoster continue to own rules and persistence; the scene retains layout and selection visuals. Added focused stale discard confirmation tests. Execution pending.

## Forge, missions and bonds
ForgeViewModel centralizes command delegation, compatibility, recipe/material formatting and disassembly protection. MissionsViewModel owns live action resolution, mission queries, claim and reset presentation. BondViewModel owns partner defaults, pair validity, roster queries and bonus formatting. Existing UI animations, confirmation stages, navigation and domain services remain. Test execution pending.

## Bestiary, records and presets
BestiaryViewModel owns catalog and overview queries and labels. RecordsViewModel owns achievement/objective, collection and combat history queries, filter normalization and report comparison text. PresetsViewModel delegates preset commands and formatting to the existing build presets service. Views retain dialog and widget state. Existing persistence formats remain unchanged. Execution pending.

## Map and HUD
MapViewModel owns phase selection, difficulty commands and replacement decisions; MapProgression and GameManager remain authoritative. HudViewModel centralizes mission badge, energy countdown, experience ratio and active stage presentation. Views retain dialogs, textures and navigation. Existing battle and progression rules unchanged; execution pending.

## Adventure
AdventureViewModel delegates manual skills and chest commands, and presents live statistics, currency and chest countdowns. Combat UI still owns animations, sprites, health bars and feedback; combat simulation and reward rules unchanged. Execution pending.

## Consolidation: signal lifetime and secondary dialogs
Heroes and Bestiary presentation models disconnect previous dependencies before reconfiguration. AutoLootViewModel delegates rule validation and saving, restores previous in-memory rules on failed persistence, and owns default rule creation. OfflineReturnViewModel presents report summaries and delegates claims. Widget layout and modal lifecycle remain in views. Runtime validation pending.

## Progression overlay and hero details
ProgressionEventViewModel owns pending event queries, acknowledgement commands and difficulty transitions. The overlay keeps the display queue and navigation. Hero details shares BondViewModel for profile and bond queries instead of duplicating direct manager access. Existing UI behavior retained; execution pending.

## Domain services: first extraction
StorageService plans additions and quantity changes without persistence or signals. EnergyService calculates regeneration deterministically from supplied state and time. DropService resolves drop rolls independently of the random source. HeroLoadoutService validates equipped skills. RewardManager and HeroRoster retain public contracts, mutation, save and signal ordering. Focused domain tests added; execution pending.

## Composition root and migration status

`AppServices` (`scripts/core/application_services.gd`) is the runtime composition
root for the existing autoload services. It binds the engine-owned managers once
after autoload initialization and exposes them by stable service name. It does not
own manager state, persistence, or business rules. Views migrated to it retain a
fallback to the legacy path so standalone scenes and fixtures remain compatible.

The persistent shell, combat view, profile view, transfer modal, Bestiário,
Configurações, registros e Ferreiro now resolve their primary dependencies through
`AppServices` via the small `ServiceAccess` adapter where appropriate. Remaining `/root/...` lookups are tracked as
incremental migration work for managers and secondary views; removing them all in
one pass would change lifecycle ordering and is not safe without dedicated tests.

The first audit also found and corrected a production parse error in
`StorageService.plan_additions`: the reserve snapshot now correctly uses the
`current_reserve` argument. No save schema or gameplay rule was changed.

## Domain extraction batch 2

`SaveEnvelopeProvider` now owns envelope encoding, SHA-256 validation and
legacy envelope decoding, while `SaveManager` retains atomic publication,
journaling, snapshots and recovery ordering. `RewardSettlementService` plans
currency and storage additions atomically; `RewardManager` remains the
mutation, persistence and signal authority. `CombatHitService` resolves a
hit with an injected bond modifier service while `CombatManager` retains
combat state and lifecycle ordering. `HeroTeamService` validates membership,
uniqueness and team limits while `HeroRoster` retains profiles, persistence
and signals. These extractions do not change save schemas, balance parameters or
UI layout. Focused service and integration tests pass. Remaining direct
autoload lookups are tracked as incremental migration work; no legacy
implementation was deleted without a replacement contract and coverage.
