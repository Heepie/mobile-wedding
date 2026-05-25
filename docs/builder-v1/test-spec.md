# Test Spec: Builder v1

## Phase 0/1 Regression
- Repair stale widget test and locale setup.
- Add conversation snapshot tests that normalize `ConversationWithDelay` and compare sender, delay, content type, text, media paths, map links, and copyable rows.
- Confirm snapshot passes before and after splitting `local_datasource.generated.dart`.

## Builder Model
- Project serialization round-trip preserves all editable fields.
- Default project represents existing `WeddingConfig` + generated datasource semantics.

## Preview Adapter
- Default project preview matches default generated conversation snapshot.
- Reordering conversation-flow sections changes preview order only for those sections.
- Toggling a section excludes/includes it.
- Adding/removing/reordering messages/images updates preview.

## Exporters
- Dart string/list escaping handles quotes, newlines, emoji, and Korean text.
- Generated `wedding_config.dart` preserves static API used by runtime and OG generator.
- Generated `local_datasource.generated.dart` compiles.
- Generated asset paths are safe and covered by `pubspec.yaml`.

## Widget/UI
- Top toggle switches `청첩장` / `링크 공유`.
- Section editor updates mobile preview.
- OG editor updates simulated share-card preview.
- Normal user flow does not expose JSON/code.

## Smoke Verification
After applying an export to a clean worktree, run:
- `flutter analyze`
- `flutter test`
- `dart run tool/generate_index_html.dart`
- Optional: `flutter build web --release`
