import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Rules that hold at zero violations today. Each test fails with the
/// offending paths; a deliberate exception goes into the test's allow-list
/// with its reason.
void main() {
  const gen = 'lib/app/common/gen';

  bool isGenerated(String path) =>
      path.startsWith('$gen/') ||
      path.endsWith('.gr.dart') ||
      path.endsWith('.freezed.dart');

  List<File> dartFiles(String root) =>
      Directory(root)
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .where((file) => !isGenerated(file.path))
          .toList();

  List<String> offenders(
    String root,
    bool Function(File file, String source) breaks,
  ) => [
    for (final file in dartFiles(root))
      if (breaks(file, file.readAsStringSync())) file.path,
  ];

  void expectNone(List<String> paths) =>
      expect(paths, isEmpty, reason: paths.join('\n'));

  const presentation = 'lib/app/features/presentation';

  test('core is portable: no app imports, relative imports only', () {
    expectNone(
      offenders(
        'lib/core',
        (_, source) => source.contains('package:app_architecture/'),
      ),
    );
  });

  test('core tests never use app code, so removing an example keeps them', () {
    expectNone(
      offenders(
        'test/core',
        (_, source) => source.contains('package:app_architecture/app/'),
      ),
    );
  });

  test('presentation never reaches past repositories', () {
    expectNone(
      offenders(presentation, (_, source) => source.contains('/datasources/')),
    );
  });

  test('data never imports presentation', () {
    expectNone(
      offenders(
        'lib/app/features/data',
        (_, source) => source.contains('/presentation/'),
      ),
    );
  });

  test('common imports features only from the wiring files', () {
    // Wiring has to know every feature: DI, routes and app start.
    const wiring = ['/get_it/', '/router/', '/functions/'];
    expectNone(
      offenders(
        'lib/app/common',
        (file, source) =>
            !wiring.any(file.path.contains) &&
            source.contains('/app/features/'),
      ),
    );
  });

  test('a cubit never touches the UI', () {
    const uiCalls = [
      'BuildContext',
      'AppSnackBar',
      'NoNetworkBanner',
      'context.router',
      'Navigator.',
      'showDialog',
      'showModalBottomSheet',
      'AppLocalizations',
      'l10n',
    ];
    expectNone(
      offenders(
        presentation,
        (file, source) =>
            file.path.contains('/cubit/') && uiCalls.any(source.contains),
      ),
    );
  });

  test('each feature has exactly one cubit and one state', () {
    final cubitFolders = Directory(presentation)
        .listSync(recursive: true)
        .whereType<Directory>()
        .where((dir) => dir.path.endsWith('/cubit'));
    final broken = [
      for (final folder in cubitFolders)
        if (folder
                .listSync()
                .whereType<File>()
                .map((f) => f.path)
                .where((path) => !isGenerated(path))
                .toList()
            case final files
            when files.where((f) => f.endsWith('_cubit.dart')).length != 1 ||
                files.where((f) => f.endsWith('_state.dart')).length != 1 ||
                files.length != 2)
          folder.path,
    ];
    expectNone(broken);
  });

  test('app models and cubit states are freezed, never Equatable', () {
    // Core value types stay hand-written so core needs no build step.
    expectNone(
      offenders(
        'lib/app',
        (file, source) =>
            source.contains('package:equatable/') ||
            ((file.path.contains('/data/models/') ||
                    (file.path.contains('/cubit/') &&
                        file.path.endsWith('_state.dart'))) &&
                !source.contains('@freezed')),
      ),
    );
  });

  test('features declare no private widget classes', () {
    final privateWidget = RegExp(
      r'class _\w+ extends (StatelessWidget|StatefulWidget)',
    );
    expectNone(
      offenders(
        'lib/app/features',
        (_, source) => privateWidget.hasMatch(source),
      ),
    );
  });

  test('colors come from AppColors only', () {
    expectNone(
      offenders(
        'lib/app',
        (file, source) =>
            !file.path.endsWith('app_colors.dart') &&
            source.contains('Color(0x'),
      ),
    );
  });

  test('assets, icons and fonts are reached through flutter_gen', () {
    final literal = RegExp(r'''['"]assets/|\bIcons\.|fontFamily:\s*['"]''');
    expectNone(offenders('lib', (_, source) => literal.hasMatch(source)));
  });

  group('flutter_gen registry', () {
    /// Generated asset path → its access in code:
    /// `assets/icons/wifi_off.svg` → `Assets.icons.wifiOff`.
    Map<String, String> generatedAssets() {
      String camelCase(String name) => name.replaceAllMapped(
        RegExp('_(.)'),
        (match) => match.group(1)!.toUpperCase(),
      );
      final getter = RegExp(
        r"get (\w+) =>\s*(?:const [\w.]+\()?'(assets/[^']+)'",
      );
      return {
        for (final match in getter.allMatches(
          File('$gen/assets.gen.dart').readAsStringSync(),
        ))
          if (match.group(2)!.split('/') case [_, ...final folders, _])
            match.group(2)!: [
              'Assets',
              ...folders.map(camelCase),
              match.group(1)!,
            ].join('.'),
      };
    }

    test('every file in assets/ is generated or a declared font', () {
      final generated = generatedAssets();
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final density = RegExp(r'/\d+(\.\d+)?x/');
      final files = Directory('assets').listSync(recursive: true);
      expectNone([
        for (final file in files.whereType<File>())
          if (!file.uri.pathSegments.last.startsWith('.') &&
              !generated.containsKey(file.path.replaceFirst(density, '/')) &&
              !pubspec.contains('asset: ${file.path}'))
            file.path,
      ]);
    });

    test('every generated asset and font is used in lib/', () {
      final lib = [
        for (final file in dartFiles('lib')) file.readAsStringSync(),
      ].join('\n');
      final fonts = RegExp(r'static const String (\w+) =').allMatches(
        File('$gen/fonts.gen.dart').readAsStringSync(),
      );
      expectNone([
        for (final access in [
          ...generatedAssets().values,
          for (final font in fonts) 'FontFamily.${font.group(1)}',
        ])
          if (!RegExp('${RegExp.escape(access)}\\b').hasMatch(lib)) access,
      ]);
    });
  });

  group('localization', () {
    const arbDir = 'lib/app/common/l10n';

    Map<String, Object?> arb(String locale) =>
        jsonDecode(File('$arbDir/app_$locale.arb').readAsStringSync())
            as Map<String, Object?>;

    /// Locale → its ARB messages, `@` metadata left out.
    Map<String, Map<String, String>> translations() => {
      for (final file in Directory(arbDir).listSync().whereType<File>())
        if (RegExp(r'app_(\w+)\.arb$').firstMatch(file.path) case final match?)
          match.group(1)!: {
            for (final MapEntry(:key, :value) in arb(match.group(1)!).entries)
              if (!key.startsWith('@')) key: value! as String,
          },
    };

    test('every language has the keys and placeholders of English', () {
      final english = arb('en');
      List<String> placeholders(String key) => switch (english['@$key']) {
        {'placeholders': final Map<String, Object?> declared} => [
          ...declared.keys,
        ],
        _ => const [],
      };
      final all = translations();
      expectNone([
        for (final MapEntry(key: locale, value: messages) in all.entries)
          for (final key in {...all['en']!.keys, ...messages.keys})
            if (!all['en']!.containsKey(key) || !messages.containsKey(key))
              '$locale: $key is not in both app_en.arb and app_$locale.arb'
            else
              for (final name in placeholders(key))
                if (!RegExp('\\{$name[,}]').hasMatch(messages[key]!))
                  '$locale: $key does not use {$name}',
      ]);
    });

    test('every message is used in lib/', () {
      final lib = [
        for (final file in dartFiles('lib')) file.readAsStringSync(),
      ].join('\n');
      expectNone([
        for (final key in translations()['en']!.keys)
          if (!RegExp('\\.$key\\b').hasMatch(lib)) key,
      ]);
    });

    test('user-facing text comes from l10n, never a literal', () {
      final literal = RegExp(
        r'''Text\(\s*['"]|\b(title|tooltip|label|labelText|hintText|semanticLabel|semanticsLabel):\s*['"]''',
      );
      expectNone(
        offenders(
          'lib/app',
          (file, source) =>
              !file.path.contains('/data/') && literal.hasMatch(source),
        ),
      );
    });
  });

  test('one-sided layout is directional, so RTL mirrors it', () {
    final physical = RegExp(
      r'EdgeInsets\.only\([^)]*\b(left|right):'
      r'|Positioned\([^)]*\b(left|right):'
      r'|Alignment\.(centerLeft|centerRight|topLeft|topRight|bottomLeft|bottomRight)\b',
    );
    expectNone(offenders('lib', (_, source) => physical.hasMatch(source)));
  });

  test('navigation goes through auto_route, never Navigator', () {
    expectNone(
      offenders(
        'lib',
        (_, source) =>
            source.contains('Navigator.of(') ||
            source.contains('Navigator.push'),
      ),
    );
  });

  test('every view is a route registered in the router', () {
    final router = File(
      'lib/app/common/router/app_router.dart',
    ).readAsStringSync();
    final views = dartFiles(
      presentation,
    ).where((file) => file.path.endsWith('_view.dart'));
    final broken = [
      for (final view in views)
        if (RegExp(r'class (\w+)View ').firstMatch(view.readAsStringSync())
            case final match?
            when !view.readAsStringSync().contains('@RoutePage()') ||
                !router.contains('${match.group(1)}Route.page'))
          view.path,
    ];
    expectNone(broken);
  });

  test('storage packages are imported only by the storage layer', () {
    const storagePackages = [
      'package:hive_ce',
      'package:flutter_secure_storage',
    ];
    expectNone(
      offenders(
        'lib',
        (file, source) =>
            !file.path.startsWith('lib/core/cache/') &&
            !file.path.startsWith('lib/core/auth/') &&
            storagePackages.any(source.contains),
      ),
    );
  });

  test('everything resolved through getIt is registered', () {
    final locator = File(
      'lib/app/common/get_it/service_locator.dart',
    ).readAsStringSync();
    final registered = {
      for (final match in RegExp(r'register\w+<(\w+)>').allMatches(locator))
        match.group(1),
    };
    expectNone([
      for (final file in dartFiles('lib/app'))
        for (final match in RegExp(
          r'getIt<(\w+)>\(\)',
        ).allMatches(file.readAsStringSync()))
          if (!registered.contains(match.group(1)))
            '${file.path}: ${match.group(1)}',
    ]);
  });

  test('every session participant is in the reset list', () {
    final locator = File(
      'lib/app/common/get_it/service_locator.dart',
    ).readAsStringSync();
    final resetList =
        RegExp(
          r'SessionManager\(\s*\(\)\s*=>\s*\[([^\]]*)\]',
        ).firstMatch(locator)?.group(1) ??
        '';
    final participant = RegExp(
      r'class (\w+)[^{]*implements[^{]*\bResettable\b',
    );
    final missing = [
      for (final file in dartFiles('lib/app'))
        for (final match in participant.allMatches(file.readAsStringSync()))
          if (!resetList.contains('getIt<${match.group(1)}>()'))
            '${file.path}: ${match.group(1)}',
    ];
    expectNone(missing);
  });
}
