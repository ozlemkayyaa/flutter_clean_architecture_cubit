# Guides

The general Flutter guides this architecture is built on. Each file is a
word-for-word copy of one of the owner's Claude Code skills
(`~/.claude/skills/<name>/SKILL.md`). `tool/apply_template.dart` copies this
folder into every project made from the template, so a teammate who does not
have the skills installed (and their Claude) can still read the same rules. The
front matter at the top of each file says when to read it.

**This project's rules come first.** The guides are written for any Cubit +
get_it + auto_route app. Where a guide and [CLAUDE.md](../CLAUDE.md) disagree,
follow CLAUDE.md. Its section
[Deliberate differences from the general Flutter skills](../CLAUDE.md#deliberate-differences-from-the-general-flutter-skills)
lists the differences. For example, the transport type is `NetworkResult` (not
`ApiResponseModel`), the tokens are `AppPadding` / `AppRadius`, freezed is
used for models and states with hand-written `ApiValue` parsing (no
json_serializable), and localization is Flutter's gen-l10n, not
easy_localization.

## Layout

The folders follow the layers in `lib/app/features/`:

```
docs/
├── architecture/   how the app is put together across layers
├── data/           data/: the backend and what is stored on the device
├── presentation/   presentation/: screens, widgets and routes
└── quality/        tests, leaks and races, refactors, audits
```

## Which guide when

| Folder | Guide | Read it when you are |
|---|---|---|
| architecture | [flutter-clean-architecture](architecture/flutter-clean-architecture.md) | adding a feature, cubit, repository, model or get_it registration |
| architecture | [flutter-codegen](architecture/flutter-codegen.md) | changing `build.yaml` or `scripts/generate.sh`, or considering freezed / json_serializable / flutter_gen |
| architecture | [flutter-app-update-gate](architecture/flutter-app-update-gate.md) | adding a forced / optional store update, or reviewing an existing version check |
| data | [flutter-api-integration](data/flutter-api-integration.md) | binding a screen to a real endpoint, or catching up after the API changed |
| data | [flutter-local-storage](data/flutter-local-storage.md) | adding a cache key, a preference, offline data or anything to do with tokens |
| presentation | [flutter-navigation](presentation/flutter-navigation.md) | adding a route, tabs or deep links, or changing the splash / session-end flow |
| presentation | [flutter-widget-architecture](presentation/flutter-widget-architecture.md) | building a screen or shared widget, changing the theme, or checking jank / accessibility / RTL |
| presentation | [figma-to-flutter](presentation/figma-to-flutter.md) | turning a Figma frame, screenshot or mockup into a screen or component |
| quality | [flutter-code-audit](quality/flutter-code-audit.md) | preparing a release or a handover and want a whole-repo findings report |
| quality | [flutter-lifecycle-safety](quality/flutter-lifecycle-safety.md) | chasing a leak, an emit after close, a stale response, or data left over after logout |
| quality | [flutter-refactor](quality/flutter-refactor.md) | cleaning up a feature that has drifted from the conventions |
| quality | [flutter-testing](quality/flutter-testing.md) | writing a test, extending the fakes in `test/support/`, or pinning a rule in `conventions_test.dart` |

## Refreshing the copies

The skills are the source. Change them there, not here. These copies stay as
they were when the template was applied, so refresh them when the skills change.

With the skills installed, run this from the repository root:

```bash
while read -r folder name; do
  cp "$HOME/.claude/skills/$name/SKILL.md" "docs/$folder/$name.md"
done <<'EOF'
architecture flutter-clean-architecture
architecture flutter-codegen
architecture flutter-app-update-gate
data flutter-api-integration
data flutter-local-storage
presentation flutter-navigation
presentation flutter-widget-architecture
presentation figma-to-flutter
quality flutter-code-audit
quality flutter-lifecycle-safety
quality flutter-refactor
quality flutter-testing
EOF
```

Without the skills, copy `docs/` from the latest template repository instead.

A new guide goes into the folder of the layer it is about, with a line in the
list above and a row in the table.
