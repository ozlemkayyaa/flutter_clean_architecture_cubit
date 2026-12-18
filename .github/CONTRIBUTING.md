# Contributing

Bug reports, questions and suggestions are welcome as [issues](https://github.com/ozlemkayyaa/flutter_clean_architecture_cubit/issues).

## Before a pull request

The template is opinionated: [`README.md`](../README.md) gives the reason for each decision and [`CLAUDE.md`](../CLAUDE.md) lists the rules. For anything larger than a small fix, open an issue first, so the approach is agreed on before you write the code.

Some pieces are left to the app on purpose and are out of scope here: a sign-in screen, a crash reporter, Firebase, a store version gate in code, and versions for other state management libraries.

## Setup

```bash
flutter pub get
dart pub global activate hottest
```

Use the Flutter version pinned in [`workflows/ci.yml`](workflows/ci.yml): a newer stable changes the formatter and the lints.

## Checks

CI runs these on every pull request, and all of them must pass:

```bash
./scripts/generate.sh        # must leave no diff
dart format lib test tool
flutter analyze
hottest
```

## Changes

- Follow the rules in `CLAUDE.md`, and keep `CLAUDE.md`, `README.md` and `README.tr.md` in step with the code.
- A fix or a feature comes with a test. Shared fakes live in `test/support/`.
- Copy goes into every ARB file.
- Generated files are committed and never edited by hand.
