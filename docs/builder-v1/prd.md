# PRD: Builder v1

## Objective
Provide a non-developer UI for editing the existing mobile wedding invitation sections, previewing changes live, and exporting project files for developer application.

## Users
- Non-developer wedding invitation owner/editor.
- Developer who applies exported files and verifies build/test output.

## In Scope
- Separate Flutter builder entrypoint: `lib/builder/main_builder.dart`.
- Top toggle: `청첩장` and `링크 공유`.
- `청첩장`: left mobile invitation live preview; right conversation-flow section list + selected editor.
- `링크 공유`: left simulated OG/share-card preview; right OG metadata editor.
- Existing section families only.
- Conversation-flow section reorder, enable/disable, message edit/add/remove/reorder, image/media edit/add/remove/reorder.
- Intro/announcement editable as first-screen shell, not freely reorderable in v1.
- OG metadata editable as metadata, not an in-page reorderable section.
- Export generated `lib/config/wedding_config.dart`, generated `lib/repository/local_datasource.generated.dart`, normalized assets, and internal backup project file.

## Out of Scope
- New arbitrary section types.
- Automatic deployment.
- Real crawler-based OG validation.
- Public multi-user persistence/cloud storage.
- Production `/builder` route.

## Success Criteria
- Default invitation behavior is unchanged after foundational refactor.
- Non-developer can complete the v1 editing flow without seeing JSON or Dart.
- Exported package can be applied by a developer and passes `flutter analyze`, `flutter test`, and `dart run tool/generate_index_html.dart`.
