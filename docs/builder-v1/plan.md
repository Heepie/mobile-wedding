# RALPLAN: Builder v1 for Mobile Wedding Invitation

## Scope
Build a first-stage non-developer builder for the existing Flutter mobile wedding invitation project, in worktree:

`/Users/heepie/Documents/dev/study/mobile-wedding/.worktrees/feature/builder_v1`

The builder must let users edit existing invitation sections through UI clicks/forms, preview changes live, and export files for a developer to apply. It must not introduce automatic deployment in v1.

## RALPLAN-DR Summary

### Principles
1. Preserve the existing invitation rendering path unless a change is required for builder/export support.
2. Keep generated output deterministic and reviewable; generated files should be separated from hand-maintained logic.
3. Hide all machine formats from non-developer users; JSON/project files are internal save/restore/export artifacts only.
4. Limit v1 to existing section types and existing visual components to avoid scope creep.
5. Lock behavior with tests before changing data-generation boundaries.

### Decision Drivers
1. **No side effects:** the default invitation must behave the same after the foundational refactor.
2. **Section mutability:** users must reorder conversation-flow sections, toggle sections, and add/remove/reorder messages/images inside editable existing sections. Intro/announcement and OG metadata are editable shell/metadata areas, not freely reorderable in v1 unless a separate composition refactor is approved.
3. **Export handoff:** output must be easy for a developer to copy into the repo and verify.

### Viable Options

#### Option A — Generate `wedding_config.dart` + `local_datasource.generated.dart` from builder state
Pros:
- Minimal changes to existing runtime architecture.
- Directly matches the user's expectation that selected UI settings become Dart files.
- Exported diff remains familiar to the current project.
- No runtime JSON loading needed in production invitation.

Cons:
- Builder and generator must understand Dart code templates.
- Some duplicated concepts between UI state and generated Dart.
- Less flexible for future server/Firebase service mode.

#### Option B — Refactor production app to load `wedding_document.json` at runtime
Pros:
- Cleaner data-driven architecture.
- Future Firebase/service mode is easier.
- Builder preview and production app can share exactly the same document.

Cons:
- Larger refactor and higher side-effect risk.
- Changes production loading path and asset behavior.
- More migration work for current `WeddingConfig`/OG generation.

#### Option C — Separate external builder that only exports patched source files, no app refactor
Pros:
- Fastest apparent UI development.
- Production app initially untouched.

Cons:
- Cannot safely support section reorder/message count/image count changes without generating `local_datasource.dart` logic.
- High risk of overwriting hand-maintained code.
- Harder to test behavior preservation.

### Chosen Approach
Use **Option A** with a narrow foundational refactor:

- Keep production invitation compile-time/static.
- Split hand-maintained datasource wrapper from generated conversation flow.
- Add a typed internal builder project model only for the builder/export pipeline.
- Export deterministic Dart and asset files.

## Architecture Decision Record

### Decision
Implement Builder v1 as a Flutter-native builder surface in the same repo, backed by a typed internal `InvitationProject` model, with deterministic export to:

- `lib/config/wedding_config.dart` as an explicitly generated compatibility file with a generated-file header
- `lib/repository/local_datasource.generated.dart` as an explicitly generated conversation-flow file
- uploaded assets copied into already-declared asset directories or, if `assets/images/generated/` is used, a required `pubspec.yaml` asset entry/update
- internal backup file such as `wedding_builder_project.json`

Production runtime should use:

- fixed wrapper: `lib/repository/local_datasource.dart`
- generated flow: `lib/repository/local_datasource.generated.dart`
- explicitly generated compatibility config: `lib/config/wedding_config.dart`
- existing rendering widgets and content/conversation models.

`wedding_config.dart` remains the public API because existing code and `tool/generate_index_html.dart` depend on its static constants. In v1, it is no longer treated as hand-maintained after builder export; the file header and README must say builder exports overwrite it. A wrapper/value split can be considered later, but is not chosen for v1 because it would require broader tool changes and static-constant forwarding work.

### Drivers
- Faithful live preview can reuse the actual Flutter widgets.
- Generated flow supports section order and message/image cardinality changes.
- Generated file separation minimizes accidental edits and conflicts.

### Alternatives Considered
- Runtime JSON document in production app: rejected for v1 because it increases production refactor risk.
- External React/Vite builder: rejected for v1 because duplicating Flutter preview fidelity is costly, though it may still be viable later if productizing the builder as a separate service.
- Directly overwrite `local_datasource.dart`: rejected because it mixes generated and hand-maintained code.

### Consequences
- Builder v1 has some code-generation complexity.
- A future service/Firebase mode may later migrate from generated Dart to runtime documents.
- Tests must treat generated Dart as a first-class artifact.

### Follow-ups
- Decide whether v2 should store project state in Firebase/Firestore and render from remote config.
- Decide whether v2 should keep Dart export compatibility or move to runtime JSON entirely.

## Section Model

V1 supports only existing section families:

1. Intro/announcement
2. Greeting + wedding gallery
3. Date/venue/map
4. Account/copyable text
5. Groom history
6. Bride history
7. Attraction/hobby media
8. Ending/footer
9. Link sharing/OG metadata

Allowed operations:

- Reorder **conversation-flow sections** that are currently generated by `LocalDataSource` (greeting/gallery, date/map, account, groom history, bride history, attraction/hobby, final photo/end trigger).
- Edit but do not freely reorder production shell sections in v1: `Announcement` remains the first-screen shell and link-sharing/OG remains metadata, not an in-page section. This is an explicit v1 boundary to avoid a larger `MainScreen` composition refactor. If full intro/interleaving reorder becomes mandatory, that is a separate Phase 1b composition refactor before builder UI.
- Toggle section enabled/disabled.
- Edit messages/questions/answers.
- Add/remove/reorder messages inside a section where the existing UI uses chat bubbles.
- Add/remove/reorder images/media inside section galleries.
- Edit account rows.
- Edit profile/share metadata.

Not in v1:

- Arbitrary new visual section type.
- Automatic deployment.
- Real crawler-based OG validation.
- Public multi-user storage.

## Proposed File/Module Changes

### Foundation/refactor
- `lib/repository/local_datasource.dart`
  - Convert to stable wrapper.
  - Import generated flow builder from `local_datasource.generated.dart`.
  - Keep public methods: `getConversationList()`, `getImagePathsForCache()`.

- `lib/repository/local_datasource.generated.dart`
  - Generated or initially hand-created generated-style file containing current conversation flow.
  - Header clearly says generated and owns section order/message/media flow.
  - Uses `WeddingConfig` for textual/asset constants where appropriate.

- `test/conversation_snapshot_test.dart`
  - Snapshot default conversation list before/after wrapper split.
  - Compare content type, sender, delay, text, media paths, map links, account rows.

### Builder project model
- `lib/builder/model/invitation_project.dart`
- `lib/builder/model/invitation_section.dart`
- `lib/builder/model/invitation_media.dart`
- `lib/builder/model/share_preview.dart`
  - Typed model backing the UI.
  - JSON serialization only for internal save/restore/export, never as user-facing editor.

### Builder preview/adapters
- `lib/builder/adapter/project_to_conversation_adapter.dart`
  - Converts builder state into `ConversationWithDelay` for live preview.
  - Mirrors generated datasource semantics.

- `lib/builder/adapter/project_to_config_exporter.dart`
  - Produces `wedding_config.dart` content.

- `lib/builder/adapter/project_to_datasource_exporter.dart`
  - Produces `local_datasource.generated.dart` content.

- `lib/builder/adapter/project_asset_exporter.dart`
  - Normalizes uploaded files into safe asset paths.
  - Preferred v1 path: put generated files under already declared folders such as `assets/images/main/generated/` only after updating `pubspec.yaml`, or add `assets/images/generated/` to `pubspec.yaml` as part of the foundational refactor.
  - Export validation must prove all generated asset paths are included by Flutter assets.

### Builder UI
- `lib/builder/main_builder.dart`
  - Separate Flutter entrypoint for the builder. Run with `flutter run -t lib/builder/main_builder.dart -d chrome` or build a separate builder artifact.
  - Do not add a public `/builder` route to the production invitation in v1.

- `lib/builder/screen/builder_screen.dart`
  - Top toggle: `청첩장` / `링크 공유`.

- `lib/builder/widget/invitation_builder_tab.dart`
  - Left: mobile preview.
  - Right: section list + selected editor.

- `lib/builder/widget/share_builder_tab.dart`
  - Left: simulated share card preview.
  - Right: OG editor.

- `lib/builder/widget/section_list_panel.dart`
- `lib/builder/widget/section_editor_panel.dart`
- `lib/builder/widget/media_picker_field.dart`
- `lib/builder/widget/export_button.dart`

### Routing / entrypoint
- `lib/router/app_router.dart`
  - Do not expose `/builder` in production invitation for v1.

- `lib/builder/main_builder.dart`
  - Separate builder entrypoint owns builder routing/screens.
  - This avoids public route side effects in the shipped invitation.

### Tooling
- `tool/generate_index_html.dart`
  - Keep current behavior for v1 export compatibility.
  - Improve only if necessary to handle generated config reliably.

## Phased Plan

### Phase 0 — Test baseline repair and behavior lock
1. Replace or fix the stale template `test/widget_test.dart`; it currently expects counter-app behavior and cannot be used as a gate.
2. Add locale-safe test setup for widgets using Korean `DateFormat` by initializing `initializeDateFormatting('ko_KR')` in tests where needed.
3. Add tests that serialize the current default conversation behavior.
4. Add test helpers to normalize `ConversationWithDelay` to plain comparable maps.
5. Run `flutter test` and `flutter analyze` before refactor.

Acceptance:
- The repaired baseline test suite passes against current implementation before the datasource split.

### Phase 1 — Generated datasource boundary
1. Add `assets/images/generated/` or the selected generated asset directory to `pubspec.yaml` before any exported asset can target it.
2. Move current conversation list into `local_datasource.generated.dart` with generated-file header.
3. Keep `local_datasource.dart` as a stable wrapper.
4. Preserve `getImagePathsForCache()` behavior.
5. Run snapshot tests to confirm no behavior drift.

Acceptance:
- No production UI behavior changes.
- Existing app compiles.
- Snapshot test passes.

### Phase 2 — Builder model and default project importer
1. Define typed project/section/media models.
2. Create default project from existing `WeddingConfig`/generated flow semantics.
3. Ensure the default project can round-trip to internal JSON and back.

Acceptance:
- Default project represents all current editable content.
- JSON is internal but tested for save/load.

### Phase 3 — Live preview adapter
1. Implement project-to-conversation adapter.
2. Add a preview repository/viewmodel path that accepts builder state instead of static datasource.
3. Reuse existing widgets wherever possible.

Acceptance:
- Builder preview renders current invitation from default project.
- Editing state updates preview without touching production generated files.

### Phase 4 — Builder UI
1. Add separate builder entrypoint `lib/builder/main_builder.dart`; do not add production `/builder` route in v1.
2. Implement top toggle.
3. Implement `청첩장` tab with mobile preview and section editor.
4. Implement `링크 공유` tab with simulated share-card preview and OG editor.
5. Implement media selection and in-memory preview.

Acceptance:
- Non-developer can change section order, visibility, messages, images/media lists, account rows, and OG fields through UI.
- No JSON/code is exposed in normal flow.

### Phase 5 — Export package
1. Generate `wedding_config.dart` with a generated-file header and stable `WeddingConfig` API compatible with current code and `tool/generate_index_html.dart`.
2. Generate `local_datasource.generated.dart`.
3. Export normalized images under the v1 generated asset directory and ensure `pubspec.yaml` includes that directory.
4. Include internal `wedding_builder_project.json` for later re-open.
5. Create zip download.

Acceptance:
- Developer can unzip/copy files into repo.
- `flutter analyze`, `flutter test`, and `dart run tool/generate_index_html.dart` pass after applying export.

### Phase 6 — Documentation
1. Update README with builder v1 workflow.
2. Document what users can and cannot edit.
3. Document developer apply/verify steps.

Acceptance:
- README explains user flow and developer handoff clearly.

## Verification Plan

### Unit tests
- Conversation snapshot before/after generated split.
- Builder project serialization round-trip.
- Project-to-conversation adapter output for default project.
- Exporter output contains required fields/imports/paths.
- Asset filename normalization handles Korean names, spaces, duplicate names, and extension preservation.

### Widget tests
- Builder top toggle switches between `청첩장` and `링크 공유`.
- Section editor updates preview state.
- Section reorder changes preview conversation order.
- OG editor updates share-card preview.

### Integration/manual smoke
- Run builder, edit sample fields, export zip.
- Apply exported files to clean worktree.
- Run:
  - `flutter analyze`
  - `flutter test`
  - `dart run tool/generate_index_html.dart`
  - optional `flutter build web --release`

## Risks and Mitigations

1. Risk: generated datasource diverges from builder preview adapter.
   - Mitigation: test both from same default project fixtures where possible.

2. Risk: source code generation emits invalid Dart for quotes/newlines/emoji.
   - Mitigation: centralized Dart string/list literal escaping tests.

3. Risk: image upload handling is hard in Flutter Web.
   - Mitigation: keep v1 simple: browser file picker, in-memory object/bytes state, export zip; defer persistent cloud storage.

4. Risk: exposing builder UI in production invitation is undesirable.
   - Mitigation: v1 uses a separate builder entrypoint (`lib/builder/main_builder.dart`) and does not add a production `/builder` route.

5. Risk: intro is structurally outside conversation while user expects it as a reorderable section.
   - Mitigation: v1 clearly labels intro as editable first-screen shell, not a reorderable chat-flow section. If user requires full intro interleaving, add a separate `MainScreen` composition refactor before builder UI.

## Execution Staffing Guidance

Available agent-type roster:
- `explore`: repo lookup and code mapping
- `planner`: sequencing and task breakdown
- `architect`: architecture and boundary review
- `critic`: risk/quality challenge
- `executor`: implementation
- `test-engineer`: test coverage and fixtures
- `verifier`: final evidence review
- `writer`: README/user guide

Recommended execution:
- Default durable follow-up: `$ultragoal` using this plan.
- Parallel option: `$ultragoal` + `$team`.
  - Lane 1 executor: test baseline repair + generated datasource split + generated asset/pubspec setup.
  - Lane 2 executor/designer: separate builder entrypoint + builder model + UI skeleton.
  - Lane 3 test-engineer: exporter and snapshot test harness.
  - Lane 4 writer: README after implementation stabilizes.
- `$ralph` fallback: use only if single-owner persistent implementation/verification is intentionally preferred.

## Team Verification Path
1. Each lane reports changed files and tests.
2. Integrator runs full analyze/test/export smoke.
3. Verifier checks default behavior preservation and export acceptance criteria.
4. Writer updates docs from verified behavior only.

## Product-facing Goal-Mode Follow-up Suggestions
- `$ultragoal`: recommended default for durable sequential implementation of this plan.
- `$team`: use with `$ultragoal` if parallel delivery is wanted.
- `$ralph`: explicit fallback for single-owner completion loop.
## RALPLAN Terminal Status

- Status: complete
- Architect review: APPROVE
- Critic review: APPROVE
- Consensus gate: complete

