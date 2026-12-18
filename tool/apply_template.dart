// Copies this template into a project created with `flutter create`.
//
//   flutter create --org com.example --platforms=ios,android my_app
//   dart run tool/apply_template.dart ../my_app
//
// It copies lib/, test/, assets/, config/, scripts/, .vscode/, docs/, the CI
// workflow (.github/workflows/; the template's own contributing, security and
// issue files stay behind) and the root config files (.gitattributes and
// l10n.yaml included), appends
// the template's section of .gitignore, puts the template's `flutter:` (assets,
// fonts, localization) and `flutter_gen:` sections into pubspec.yaml, rewrites
// `package:<template>/` to the target's package name, names the root widgets
// after the app (`my_app` → `MyApp`, `MyErrorApp`), adds the template's
// dependencies with `flutter pub add` (very_good_analysis replaces
// flutter_lints; the unused cupertino_icons goes), patches the Android
// manifest (INTERNET permission, no auto backup of the token store) and the
// iOS Info.plist (the app's languages), adapts the code to the target's
// language version with `dart fix` and `dart format`, and regenerates the
// router, the freezed parts, the asset registries and the localizations.
//
// A target whose lib/ already holds more than the default main.dart is
// refused unless --force is given. --skip-pub copies files only.
import 'dart:io';

const List<String> _directories = [
  'lib',
  'test',
  'assets',
  'config',
  'scripts',
  '.vscode',
  '.github/workflows',
  'docs',
];
const List<String> _files = [
  '.gitattributes',
  'analysis_options.yaml',
  'build.yaml',
  'CLAUDE.md',
  'l10n.yaml',
];

/// The line in the template's .gitignore where its own rules start. Everything
/// from it down is appended to the target's .gitignore; Flutter's defaults
/// above it already come with `flutter create`.
const String _gitignoreMarker = '# ---- Template rules';
const Set<String> _textExtensions = {
  '.dart',
  '.yaml',
  '.yml',
  '.md',
  '.json',
  '.sh',
};

Future<void> main(List<String> args) async {
  final force = args.contains('--force');
  final skipPub = args.contains('--skip-pub');
  final paths = args.where((arg) => !arg.startsWith('--')).toList();
  if (paths.length != 1) {
    _fail(
      'Usage: dart run tool/apply_template.dart <target> [--force] [--skip-pub]',
    );
  }

  final template = File.fromUri(Platform.script).parent.parent;
  final target = Directory(paths.single).absolute;
  final templatePubspec = File('${template.path}/pubspec.yaml');
  final targetPubspec = File('${target.path}/pubspec.yaml');
  if (!targetPubspec.existsSync()) {
    _fail(
      '${target.path} has no pubspec.yaml. '
      'Create it with `flutter create` first.',
    );
  }

  final templateLines = templatePubspec.readAsLinesSync();
  final templateName = _packageName(templateLines);
  final targetName = _packageName(targetPubspec.readAsLinesSync());
  final rename = _Rename(templateName, targetName);
  if (template.resolveSymbolicLinksSync() ==
      target.resolveSymbolicLinksSync()) {
    _fail('Target is the template itself.');
  }

  final targetLib = Directory('${target.path}/lib');
  final existing = targetLib.existsSync()
      ? targetLib
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => !file.path.endsWith('lib/main.dart'))
            .toList()
      : <File>[];
  if (existing.isNotEmpty && !force) {
    _fail(
      'lib/ of ${target.path} is not a fresh `flutter create` lib '
      '(${existing.length} extra files). Re-run with --force to overwrite.',
    );
  }

  final defaultWidgetTest = File('${target.path}/test/widget_test.dart');
  if (defaultWidgetTest.existsSync()) defaultWidgetTest.deleteSync();

  var copied = 0;
  for (final name in _directories) {
    final source = Directory('${template.path}/$name');
    if (!source.existsSync()) continue;
    for (final file in source.listSync(recursive: true).whereType<File>()) {
      if (file.path.endsWith('.DS_Store')) continue;
      final relative = file.path.substring(template.path.length + 1);
      _copy(file, File('${target.path}/${rename.path(relative)}'), rename);
      copied++;
    }
  }
  for (final name in _files) {
    final source = File('${template.path}/$name');
    if (!source.existsSync()) continue;
    _copy(source, File('${target.path}/$name'), rename);
    copied++;
  }
  if (!Platform.isWindows) {
    await _run('chmod', ['+x', 'scripts/generate.sh'], target);
  }
  _log(
    'Copied $copied files: package:$templateName/ → package:$targetName/, '
    'MainApp → ${rename.appClass}, MainErrorApp → ${rename.errorAppClass}',
  );

  _patchAndroidManifest(target);
  _patchInfoPlist(template, target);
  _patchGitignore(template, target);
  _patchPubspec(templateLines, targetPubspec);

  if (skipPub) {
    _log('Skipped pub add and code generation (--skip-pub).');
    return;
  }

  final dependencies = _section(templateLines, 'dependencies');
  final devDependencies = _section(templateLines, 'dev_dependencies');
  await _run('flutter', [
    'pub',
    'add',
    for (final entry in dependencies.entries) '${entry.key}:${entry.value}',
    for (final entry in devDependencies.entries)
      'dev:${entry.key}:${entry.value}',
  ], target);
  for (final MapEntry(key: package, value: section)
      in _replacedPackages.entries) {
    if (!_section(
      targetPubspec.readAsLinesSync(),
      section,
    ).containsKey(package)) {
      continue;
    }
    _dropCommentAbove(targetPubspec, package);
    await _run('flutter', ['pub', 'remove', package], target);
  }
  // The target's SDK constraint comes from its own `flutter create`, so the
  // copied code is adapted to that language version: the rewritten package
  // name changes import order, and newer lints may offer fixes.
  await _run('dart', ['fix', '--apply'], target);
  await _run('dart', ['format', 'lib', 'test'], target);
  await _run('dart', ['run', 'build_runner', 'build'], target);

  _log('''
Done. Next, in ${target.path}:
  flutter analyze && hottest
  flutter run --dart-define-from-file=config/development.json
development.json uses the public JSONPlaceholder demo API; set your own
API_BASE_URL in config/*.json (production.json is empty until you do).
New features copy the Example flow ("The Example flow" in CLAUDE.md).''');
}

/// Copies [source] to [destination], applying [rename] to text files.
void _copy(File source, File destination, _Rename rename) {
  destination.parent.createSync(recursive: true);
  final extension = source.path.contains('.')
      ? source.path.substring(source.path.lastIndexOf('.'))
      : '';
  if (!_textExtensions.contains(extension)) {
    source.copySync(destination.path);
    return;
  }
  destination.writeAsStringSync(rename.text(source.readAsStringSync()));
}

/// What differs between the template and the target: the package name, and
/// the root widgets, which carry the app's name. `shop` gives
/// `shop_app.dart` / `ShopApp` / `ShopErrorApp`; a trailing `_app` in
/// the package name is not repeated (`demo_app` → `DemoApp`).
final class _Rename {
  _Rename(this.templatePackage, this.targetPackage)
    : _base = targetPackage.endsWith('_app')
          ? targetPackage.substring(0, targetPackage.length - 4)
          : targetPackage;

  final String templatePackage;
  final String targetPackage;
  final String _base;

  String get _pascal => _base
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join();

  String get appClass => '${_pascal}App';

  String get errorAppClass => '${_pascal}ErrorApp';

  String path(String relative) => relative.replaceFirstMapped(
    RegExp(r'main_(error_)?app(_test)?\.dart$'),
    (match) => '${_base}_${match[1] ?? ''}app${match[2] ?? ''}.dart',
  );

  String text(String source) => source
      .replaceAll('package:$templatePackage/', 'package:$targetPackage/')
      .replaceAll('main_error_app.dart', '${_base}_error_app.dart')
      .replaceAll('main_app.dart', '${_base}_app.dart')
      .replaceAll(RegExp(r'\bMainErrorApp\b'), errorAppClass)
      .replaceAll(RegExp(r'\bMainApp\b'), appClass);
}

/// Release builds need INTERNET in the main manifest (flutter create puts it
/// only in debug/profile). Auto backup restores the secure-storage values to
/// a device whose Keystore cannot decrypt them, so it is turned off.
void _patchAndroidManifest(Directory target) {
  final manifest = File(
    '${target.path}/android/app/src/main/AndroidManifest.xml',
  );
  if (!manifest.existsSync()) return;
  var xml = manifest.readAsStringSync();
  if (!xml.contains('android.permission.INTERNET')) {
    xml = xml.replaceFirstMapped(
      RegExp('<manifest[^>]*>'),
      (match) =>
          '${match[0]}\n    <uses-permission android:name="android.permission.INTERNET" />',
    );
  }
  if (!xml.contains('android:allowBackup')) {
    xml = xml.replaceFirst(
      '<application',
      '<application\n        android:allowBackup="false"',
    );
  }
  manifest.writeAsStringSync(xml);
  _log('Patched AndroidManifest.xml (INTERNET, allowBackup="false").');
}

/// Packages `flutter create` adds that the template does not use, with their
/// pubspec section: very_good_analysis replaces flutter_lints, and icons are
/// SVGs, so the Cupertino icon font would only be dead weight in the bundle.
const _replacedPackages = {
  'flutter_lints': 'dev_dependencies',
  'cupertino_icons': 'dependencies',
};

/// `flutter create` explains each package in a comment above it, which
/// `pub remove` leaves behind.
void _dropCommentAbove(File pubspec, String package) {
  final lines = pubspec.readAsLinesSync();
  final end = lines.indexWhere(
    (line) => line.trimLeft().startsWith('$package:'),
  );
  if (end == -1) return;
  var start = end;
  while (start > 0 && lines[start - 1].trimLeft().startsWith('#')) {
    start--;
  }
  lines.removeRange(start, end);
  pubspec.writeAsStringSync('${lines.join('\n')}\n');
}

/// iOS reads the app's languages from `CFBundleLocalizations`; they are the
/// template's ARB files. A target that already lists its own keeps them.
void _patchInfoPlist(Directory template, Directory target) {
  final plist = File('${target.path}/ios/Runner/Info.plist');
  if (!plist.existsSync()) return;
  final xml = plist.readAsStringSync();
  if (xml.contains('CFBundleLocalizations')) return;
  final arbFile = RegExp(r'app_(\w+)\.arb$');
  final languages = [
    for (final file in Directory(
      '${template.path}/lib/app/common/l10n',
    ).listSync())
      if (arbFile.firstMatch(file.path) case final match?) match.group(1)!,
  ]..sort();
  final entries = languages.map((code) => '\t\t<string>$code</string>');
  plist.writeAsStringSync(
    xml.replaceFirst(
      '<dict>',
      '<dict>\n\t<key>CFBundleLocalizations</key>\n\t<array>\n'
          '${entries.join('\n')}\n\t</array>',
    ),
  );
  _log('Patched Info.plist (CFBundleLocalizations: ${languages.join(', ')}).');
}

/// Appends the template's section of .gitignore (from [_gitignoreMarker]
/// down) to the target's .gitignore. A target that already has the section
/// (a re-run with --force) is left as it is.
void _patchGitignore(Directory template, Directory target) {
  final lines = File('${template.path}/.gitignore').readAsLinesSync();
  final start = lines.indexWhere((line) => line.startsWith(_gitignoreMarker));
  if (start == -1) {
    _log('Template .gitignore has no "$_gitignoreMarker" line; skipped.');
    return;
  }
  final gitignore = File('${target.path}/.gitignore');
  final existing = gitignore.existsSync() ? gitignore.readAsStringSync() : '';
  if (existing.contains(_gitignoreMarker)) return;
  final section = lines.sublist(start).join('\n').trimRight();
  final base = existing.trimRight();
  gitignore.writeAsStringSync(
    base.isEmpty ? '$section\n' : '$base\n\n$section\n',
  );
  _log('Added the template rules to .gitignore.');
}

/// Replaces the target's `flutter:` and `flutter_gen:` sections with the
/// template's, so the copied assets and fonts are bundled and generated. A
/// re-run with --force replaces them again.
void _patchPubspec(List<String> templateLines, File targetPubspec) {
  const sections = {'flutter', 'flutter_gen'};
  List<String> linesOf(List<String> pubspec, {required bool inSections}) {
    final result = <String>[];
    String? key;
    for (final line in pubspec) {
      key = RegExp(r'^([^\s#][^:]*):').firstMatch(line)?.group(1) ?? key;
      if (sections.contains(key) == inSections) result.add(line);
    }
    return result;
  }

  final kept = linesOf(targetPubspec.readAsLinesSync(), inSections: false);
  final added = linesOf(templateLines, inSections: true);
  targetPubspec.writeAsStringSync(
    '${kept.join('\n').trimRight()}\n\n${added.join('\n').trimRight()}\n',
  );
  _log('Added the assets, fonts and flutter_gen settings to pubspec.yaml.');
}

String _packageName(List<String> pubspec) {
  for (final line in pubspec) {
    final match = RegExp(r'^name:\s*(\w+)').firstMatch(line);
    if (match != null) return match.group(1)!;
  }
  _fail('pubspec.yaml has no name.');
}

/// Hosted dependencies of a top-level pubspec [header] as name → constraint.
/// SDK entries (`flutter: sdk: flutter`) have no inline constraint and are
/// skipped.
Map<String, String> _section(List<String> pubspec, String header) {
  final result = <String, String>{};
  var inSection = false;
  for (final line in pubspec) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    if (!line.startsWith(' ')) {
      inSection = line.trim() == '$header:';
      continue;
    }
    final match = RegExp(r'^  ([a-z0-9_]+):\s+(\S+)\s*$').firstMatch(line);
    if (inSection && match != null) result[match.group(1)!] = match.group(2)!;
  }
  return result;
}

Future<void> _run(
  String executable,
  List<String> args,
  Directory directory,
) async {
  _log('\$ $executable ${args.join(' ')}');
  final process = await Process.start(
    executable,
    args,
    workingDirectory: directory.path,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );
  final code = await process.exitCode;
  if (code != 0) _fail('$executable exited with $code.');
}

void _log(String message) => stdout.writeln(message);

Never _fail(String message) {
  stderr.writeln(message);
  exit(1);
}
