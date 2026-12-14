// Architecture checks of ARQ-01-APP §8 and D-36, run by the CI from the
// repository root: `dart run tool/check_architecture.dart`.
//
// The dependency rule itself is enforced by pub (each package can only import
// what its pubspec declares). This script adds what pub cannot see:
// identifiers in code, forbidden platform APIs, `playTurn` overrides, the
// logger outside the aspects, imports from layer 3 into layer 4, the audio
// library outside its adapter (D-150), what each role of the app may import
// from the domain (#374), tests that
// build what they test instead of using a Testing API (D-176) and test
// helpers that could reach production (Martin, cap. 28, p. 253), and ARB
// files that repeat a key (#284).
import 'dart:convert';
import 'dart:io';

import 'arb_duplicate_keys.dart';

/// The variants the team's tools know (D-130): one entry per variant, with
/// its `gameId`, the prefix of its main classes (`dart`: rules, factory and
/// module), its `folder` in `packages/hexa_variants/lib/src/` and its bundled
/// `levels` (or null), forbidden in the engine, the use cases and the generic
/// parts of the app.
const _registry = 'tools/variants.json';

final _variants = [
  for (final variant
      in (jsonDecode(File(_registry).readAsStringSync())
              as Map<String, Object?>)['variants']!
          as List<Object?>)
    variant! as Map<String, Object?>,
];

/// Identifiers that only a variant may use (RNF-02, RNF-07). They come from
/// [_registry], so a variant registered there is forbidden in the engine and
/// the use cases without anyone listing it here.
final _variantIds = [
  'hexa_variants',
  for (final variant in _variants)
    for (final key in ['dart', 'gameId', 'folder']) variant[key]! as String,
];

/// Identifiers that only a topology may use (RNF-04).
const _shapeIds = [
  'HexCoord',
  'HexTopology',
  'SquareCoord',
  'TriCoord',
  'CubeCoord',
  'HexBoard',
  'hexa_topologies',
];

/// APIs that layers 1 and 2 cannot use: platform libraries, the system clock
/// and unseeded randomness (ARQ-01-APP §2, RN-COM-43).
final _forbiddenApis = <String, RegExp>{
  'dart:io': RegExp(r'''['"]dart:io['"]'''),
  'dart:ui': RegExp(r'''['"]dart:ui['"]'''),
  'dart:html': RegExp(r'''['"]dart:html['"]'''),
  'dart:ffi': RegExp(r'''['"]dart:ffi['"]'''),
  'package:flutter': RegExp(r'''['"]package:flutter'''),
  'DateTime.now': RegExp(r'(?<![A-Za-z0-9_])DateTime\s*\.\s*now\b'),
  'Random': RegExp(r'(?<![A-Za-z0-9_$])Random\s*[.(]'),
};

/// Packages each layer 1 and 2 package may declare (ARQ-01-APP §3.1).
const _allowedDependencies = <String, Set<String>>{
  'hexa_engine': {},
  'hexa_topologies': {'hexa_engine'},
  'hexa_variants': {'hexa_engine'},
  'hexa_application': {'hexa_engine'},
  // The shared doubles and Testing APIs (D-56, D-176): never a variant nor a
  // topology, or they would leak into the engine tests (RNF-02, RNF-04).
  'hexa_test_support': {'hexa_engine', 'hexa_application', 'test'},
  // The Mothers of the variants (D-177): they build variant states on real
  // and fake topologies, so they may see both.
  'hexa_variants_test_support': {
    'hexa_engine',
    'hexa_test_support',
    'hexa_topologies',
    'hexa_variants',
  },
};

/// Development dependencies allowed in layers 1 and 2: `test`, the shared
/// doubles, and the topologies for the variant tests only.
const _allowedDevDependencies = <String, Set<String>>{
  'hexa_engine': {'test', 'hexa_test_support'},
  'hexa_topologies': {'test', 'hexa_test_support'},
  'hexa_variants': {
    'test',
    'hexa_test_support',
    'hexa_topologies',
    'hexa_variants_test_support',
  },
  'hexa_application': {'test', 'hexa_test_support'},
  'hexa_test_support': {},
  'hexa_variants_test_support': {},
};

/// D-177: all the shared test code (doubles, Testing APIs and Mothers) lives
/// in `testing/`, apart from the production code of `packages/`.
const _testingFolder = 'testing';

/// The packages only tests may depend on (Martin, cap. 28, p. 253).
final _testOnlyPackages = _testOnlyFolders.keys.toSet();

/// The folder of [package]: `testing/` for the shared test code (D-177),
/// `packages/` for the rest.
String _dirOf(String package) =>
    _testOnlyFolders[package] ?? 'packages/$package';

/// The packages of [_testingFolder], with their folder (D-177).
const _testOnlyFolders = {
  _sharedDoubles: '$_testingFolder/$_sharedDoubles',
  'hexa_variants_test_support': '$_testingFolder/hexa_variants_test_support',
};

/// The shared doubles and Testing APIs (D-56, D-176): the one `lib/` of
/// `testing/` that may build what a test exercises, and use `package:test`.
const _sharedDoubles = 'hexa_test_support';

/// D-176: only a Testing API builds what a test exercises. A test that builds
/// a use case, a `GameCubit` or a `GameEngine` (also `GameEngine.paused` and
/// the `.new` tear-offs) is coupled to their constructors (Martin, cap. 28,
/// p. 252). Type arguments may nest one level (`GameEngine<A, B<C>>(`), and a
/// type inside another one's arguments (`isA<GameEngine<A, B>>()`) is not a
/// construction.
final _builtByTestApis = RegExp(
  r'(?<![A-Za-z0-9_$])(\w*UseCase|GameCubit|GameEngine)'
  r'(\s*<[^()<>]*(<[^()<>]*>[^()<>]*)*>)?\s*(\(|\.\s*(paused|new)\b)',
);

/// Where the Testing APIs of each package and of the app live (D-176). The
/// shared ones, in `testing/hexa_test_support/lib/src/api/`, are in the
/// `lib/` of [_sharedDoubles], which the rule skips.
const _testApiFolder = '/test/support/';

/// The test files that still build what they test (D-176). The list may only
/// shrink, and it must be empty at delivery (#174).
const _testApiPending = 'tool/test_api_pending.txt';

/// Imports that only tests may have (Martin, cap. 28, p. 253): the shared
/// doubles, the test libraries, or a relative path into a `test/` folder,
/// anywhere in the directive (a conditional import names several URIs).
/// pub does not stop these: in the workspace, every dev dependency is in the
/// package config, so a `lib/` that imports one still compiles.
/// The test-only packages come from [_testOnlyFolders], so a new one of
/// `testing/` is caught as soon as it is registered.
final _testOnlyImport = RegExp(
  r'''^\s*(import|export|part)\b.*?['"]'''
  '''(package:(${_testOnlyFolders.keys.join('|')}|'''
  r'''test|test_api|matcher|flutter_test|bloc_test|mocktail|fake_async)/|'''
  r'''(\.\./)+([^'"]*/)?(test|testing)/|file:[^'"]*/(test|testing)/)''',
);

/// D-150: the one file that may call the audio library; the rest of the app
/// goes through `AudioFacade`.
const _audioAdapter = 'app/lib/frameworks/audio/audioplayers_device.dart';

final _audioLibraryImport = RegExp(
  r'''^\s*(import|export)\b.*?['"]package:audioplayers''',
);

final _failures = <String>[];

void main() {
  // D-177: `packages/` is production code only, and each package of it has
  // its allowed dependencies here, so a new one cannot skip the check and a
  // test-only one cannot come back.
  for (final dir in _packageDirs('')) {
    final name = dir.split('/').last;
    if (_testOnlyPackages.contains(name)) {
      _failures.add('$dir: test code lives in $_testingFolder/ (D-177)');
    } else if (!_allowedDependencies.containsKey(name)) {
      _failures.add(
        '$dir: add it to the allowed dependencies of '
        'tool/check_architecture.dart (ARQ-01-APP §3.1)',
      );
    }
  }
  for (final package in _allowedDependencies.keys) {
    _checkPubspec(package);
    for (final file in _dartFiles('${_dirOf(package)}/lib')) {
      _checkForbiddenApis(file);
    }
  }

  for (final dir in ['packages/hexa_engine/lib', 'packages/hexa_engine/test']) {
    for (final file in _dartFiles(dir)) {
      _checkIdentifiers(file, [..._variantIds, ..._shapeIds], 'RNF-02/RNF-04');
    }
  }
  for (final file in _dartFiles('packages/hexa_application/lib')) {
    _checkIdentifiers(file, [..._variantIds, ..._shapeIds], 'RNF-07');
    _checkLogger(file);
  }
  for (final file in _dartFiles('app/lib')) {
    _checkAudioLibrary(file);
  }
  for (final dir in [
    'app/lib/adapters/presentation/game',
    'app/lib/frameworks/ui/board',
    'app/lib/frameworks/ui/game',
  ]) {
    if (!Directory(dir).existsSync()) {
      _failures.add('$dir: generic app folder missing (RNF-03)');
      continue;
    }
    for (final file in _dartFiles(dir)) {
      _checkIdentifiers(file, _variantIds, 'RNF-03');
    }
  }
  // What each role of the app may import from the domain (#374).
  _checkRoleFixtures();
  _failures.addAll([
    for (final failure in _roleImportFailures(Directory('app/lib')))
      'app/lib/$failure',
  ]);
  for (final path in [
    'app/lib/config/registries.dart',
    'app/lib/config/variant_module.dart',
  ]) {
    final file = File(path);
    if (!file.existsSync()) {
      _failures.add('$path: generic app file missing (RNF-03)');
      continue;
    }
    _checkIdentifiers(file, _variantIds, 'RNF-03');
  }
  for (final file in _dartFiles('packages/hexa_variants/lib')) {
    _checkPlayTurn(file);
  }
  for (final file in _dartFiles('app/lib/adapters')) {
    _checkAdapterImports(file);
    // RNF-10: presenters and gateways do not log either; only the adapter
    // that implements IMetrics may use ILogger.
    if (!_slash(file.path).contains('/adapters/metrics/')) _checkLogger(file);
  }
  for (final file in _dartFiles('${_dirOf(_sharedDoubles)}/lib')) {
    _checkIdentifiers(file, [..._variantIds, ..._shapeIds], 'RNF-02/RNF-04');
  }
  _checkTestApis();
  _checkTestHelpersStayInTests();
  _checkArbParity();
  _checkVariantRegistry();

  if (_failures.isEmpty) {
    stdout.writeln('OK: architecture rules hold (ARQ-01-APP §8, D-36)');
    return;
  }
  for (final failure in _failures) {
    stderr.writeln('ERROR: $failure');
  }
  exitCode = 1;
}

/// The domain packages: what the role matrix below decides on.
const _domainPackages = {'hexa_engine', 'hexa_topologies', 'hexa_variants'};

/// What each role of the app may import from the domain (#374, ARQ-01-APP
/// §8). The dependency rule says which layer a file may see; this matrix
/// says which part of the domain its responsibility needs: widgets show the
/// presentation models of layer 3, presenters run the commands of layer 2,
/// mappers, codecs and repositories translate data, and the composition
/// root assembles everything.
///
/// The first folder of `app/lib/` that holds a file gives its role, so a
/// more specific folder goes first. A file in no folder of the matrix fails,
/// so a new folder cannot skip the check.
final _appRoles = <({String folder, String role, Set<String> forbidden})>[
  // Cell shapes to pixels for the board, one per topology (D-92): geometry,
  // never a variant.
  (
    folder: 'frameworks/ui/topologies/',
    role: 'a topology layout',
    forbidden: {'hexa_variants'},
  ),
  // Widgets only show presentation models (T-34, T-35).
  (folder: 'frameworks/ui/', role: 'a widget', forbidden: _domainPackages),
  // Drivers move data to a framework and never run a rule.
  (
    folder: 'frameworks/',
    role: 'a driver',
    forbidden: {'hexa_topologies', 'hexa_variants'},
  ),
  // The presenter and the projection of a variant build its moves and read
  // its state (T-35); they stay generic in the cell shape.
  for (final variant in _variants)
    (
      folder: 'adapters/presentation/${variant['folder']}/',
      role: 'a variant presenter',
      forbidden: {'hexa_topologies'},
    ),
  (
    folder: 'adapters/presentation/',
    role: 'a presenter',
    forbidden: {'hexa_topologies', 'hexa_variants'},
  ),
  (
    folder: 'adapters/repositories/',
    role: 'a repository',
    forbidden: {'hexa_topologies', 'hexa_variants'},
  ),
  (
    folder: 'adapters/gateways/',
    role: 'a gateway',
    forbidden: {'hexa_topologies', 'hexa_variants'},
  ),
  (
    folder: 'adapters/metrics/',
    role: 'a metrics adapter',
    forbidden: _domainPackages,
  ),
  // Translation between the domain and data (ARQ-03 §5).
  (folder: 'adapters/mappers/', role: 'a mapper', forbidden: const {}),
  (folder: 'adapters/codecs/', role: 'a codec', forbidden: const {}),
  // The composition root assembles every layer (ARQ-01-APP §6). It is not
  // skipped: the other checks of this script still read it.
  (folder: 'config/', role: 'the composition root', forbidden: const {}),
  (folder: 'main.dart', role: 'the composition root', forbidden: const {}),
];

/// Follow only public re-exports of an imported facade. An adapter may
/// privately import the engine without exposing it to its consumers.
final _libraryDirective = RegExp(
  r'''^[ \t]*(import|export)\s+([^;]+);''',
  multiLine: true,
);
final _libraryUri = RegExp(r'''['"]([^'"]+)['"]''');

Iterable<String> _uris(String directive) =>
    _libraryUri.allMatches(directive).map((m) => m.group(1)!);

/// The domain packages that [name], imported from [from], brings into a file
/// of the app in [appLibrary]: the package itself, or what the files of the
/// app it names re-export, by a relative path or a `package:hexablock_app`
/// URI, however many re-exports away.
Set<String> _exposedDomains(
  Uri appLibrary,
  Map<Uri, List<String>> exportsOf,
  Uri from,
  String name,
  Set<Uri> seen,
) {
  final uri = Uri.parse(name);
  if (uri.scheme == 'package') {
    final package = uri.pathSegments.first;
    if (_domainPackages.contains(package)) return {package};
    if (package != 'hexablock_app') return const {};
  } else if (uri.hasScheme) {
    return const {};
  }
  final local = uri.hasScheme
      ? appLibrary.resolve(uri.pathSegments.skip(1).join('/'))
      : from.resolveUri(uri);
  if (!local.toString().startsWith(appLibrary.toString()) || !seen.add(local)) {
    return const {};
  }
  final exports = exportsOf.putIfAbsent(local, () {
    final file = File.fromUri(local);
    if (!file.existsSync()) return const [];
    return [
      for (final match in _libraryDirective.allMatches(
        _codeLines(file).join('\n'),
      ))
        if (match.group(1) == 'export') ..._uris(match.group(2)!),
    ];
  });
  return {
    for (final next in exports)
      ..._exposedDomains(appLibrary, exportsOf, local, next, seen),
  };
}

/// The imports of the files of [appLibrary] that their role in [_appRoles]
/// forbids, as `<path>:<line>: <message>` with the path from [appLibrary].
List<String> _roleImportFailures(Directory appLibrary) {
  final root = appLibrary.absolute.uri;
  final exportsOf = <Uri, List<String>>{};
  final failures = <String>[];
  for (final file in _dartFiles(appLibrary.path)) {
    final path = _slash(
      file.absolute.uri.toString().substring(root.toString().length),
    );
    final role = _appRoles
        .where((r) => path == r.folder || path.startsWith(r.folder))
        .firstOrNull;
    if (role == null) {
      failures.add(
        '$path:1: no role in the matrix of tool/check_architecture.dart '
        '(#374, ARQ-01-APP §8)',
      );
      continue;
    }
    if (role.forbidden.isEmpty) continue;
    final source = _codeLines(file).join('\n');
    for (final directive in _libraryDirective.allMatches(source)) {
      final line =
          '\n'.allMatches(source.substring(0, directive.start)).length + 1;
      for (final name in _uris(directive.group(2)!)) {
        final exposed = _exposedDomains(
          root,
          exportsOf,
          file.absolute.uri,
          name,
          {},
        ).intersection(role.forbidden);
        for (final domain in exposed) {
          failures.add(
            '$path:$line: ${role.role} cannot import or re-export '
            'package:$domain through $name (#374, ARQ-01-APP §8)',
          );
        }
      }
    }
  }
  return failures;
}

/// A small `app/lib/` with the imports the role matrix must allow and the
/// ones it must refuse, and the `<path>:<line>` of each refusal (#374). The
/// check runs on it first, so a change that blinds the matrix fails the CI
/// even while the app itself is clean.
final _roleFixtures = <String, String>{
  // Allowed: the composition root and a mapper see every layer, a variant
  // presenter sees its variant, a widget sees layer 2 and a presentation
  // model that exports no domain.
  'config/wiring.dart': "import 'package:hexa_variants/hexa_variants.dart';",
  'adapters/mappers/level_mapper.dart':
      "import 'package:hexa_variants/hexa_variants.dart';",
  'adapters/presentation/${_variants.first['folder']}/presenter.dart':
      "import 'package:hexa_variants/hexa_variants.dart';\n"
      "import 'package:hexa_engine/hexa_engine.dart';",
  'adapters/presentation/game/models.dart':
      "export 'package:hexa_application/hexa_application.dart' show GameKey;",
  'frameworks/ui/clean_screen.dart':
      "import 'package:hexa_application/hexa_application.dart';\n"
      "import '../../adapters/presentation/game/models.dart';",
  'frameworks/ui/topologies/layout.dart':
      "import 'package:hexa_topologies/hexa_topologies.dart';",
  // Refused: an alias, a relative path to a re-export, a package URI to
  // the same re-export, a presenter, a driver and a repository that reach
  // what their role does not need, and a file without a role.
  'frameworks/ui/alias_screen.dart':
      "import 'package:hexa_variants/hexa_variants.dart' as variants;",
  'adapters/presentation/game/leak.dart':
      "export 'package:hexa_topologies/hexa_topologies.dart';",
  'frameworks/ui/relative_screen.dart':
      '// A comment line keeps the line number honest.\n'
      "import '../../adapters/presentation/game/leak.dart';",
  'frameworks/ui/package_screen.dart':
      "import 'package:hexablock_app/adapters/presentation/game/leak.dart';",
  'adapters/presentation/home/home_cubit.dart':
      "import 'package:hexa_variants/hexa_variants.dart' show FitStars;",
  'frameworks/persistence/driver.dart':
      "import 'package:hexa_topologies/hexa_topologies.dart';",
  'adapters/repositories/repository.dart':
      "import 'package:hexa_variants/hexa_variants.dart';",
  'unknown/thing.dart': '',
};

/// The `<path>:<line>` the matrix must refuse in [_roleFixtures].
const _roleFixtureRefusals = {
  'frameworks/ui/alias_screen.dart:1',
  'adapters/presentation/game/leak.dart:1',
  'frameworks/ui/relative_screen.dart:2',
  'frameworks/ui/package_screen.dart:1',
  'adapters/presentation/home/home_cubit.dart:1',
  'frameworks/persistence/driver.dart:1',
  'adapters/repositories/repository.dart:1',
  'unknown/thing.dart:1',
};

/// Runs the role matrix on [_roleFixtures] and fails if it allows or
/// refuses anything else than [_roleFixtureRefusals] (#374).
void _checkRoleFixtures() {
  final temp = Directory.systemTemp.createTempSync('role_fixtures_');
  try {
    for (final MapEntry(:key, :value) in _roleFixtures.entries) {
      File('${temp.path}/$key')
        ..createSync(recursive: true)
        ..writeAsStringSync(value);
    }
    final refused = {
      for (final failure in _roleImportFailures(temp))
        failure.substring(0, failure.indexOf(': ')),
    };
    final wrong = refused
        .difference(_roleFixtureRefusals)
        .union(_roleFixtureRefusals.difference(refused));
    for (final fixture in wrong) {
      _failures.add(
        'tool/check_architecture.dart: the role matrix misjudges its '
        'fixture $fixture (#374)',
      );
    }
  } finally {
    temp.deleteSync(recursive: true);
  }
}

void _checkIdentifiers(File file, List<String> ids, String rule) {
  final lines = _codeLines(file);
  for (final id in ids) {
    final pattern = id.contains(RegExp('[-_]'))
        ? RegExp('(?<![A-Za-z0-9_-])${RegExp.escape(id)}(?![A-Za-z0-9_-])')
        : RegExp('(?<![A-Za-z0-9])${RegExp.escape(id)}');
    for (final (number, line) in lines.indexed) {
      if (pattern.hasMatch(line)) {
        _fail(file, number, '`$id` cannot appear here ($rule)');
      }
    }
  }
}

void _checkForbiddenApis(File file) {
  for (final (number, line) in _codeLines(file).indexed) {
    for (final MapEntry(key: name, value: pattern) in _forbiddenApis.entries) {
      if (pattern.hasMatch(line)) {
        _fail(file, number, '`$name` is not allowed in layers 1 and 2');
      }
    }
  }
}

/// D-36: `playTurn` is the Template Method; a variant only implements the
/// steps. A name not preceded by `.` is a declaration (or a bare call), and
/// neither belongs in a variant.
void _checkPlayTurn(File file) {
  final declaration = RegExp(r'(?<![.\w])playTurn\s*[(<]');
  for (final (number, line) in _codeLines(file).indexed) {
    if (declaration.hasMatch(line)) {
      _fail(file, number, 'variants must not declare `playTurn` (D-36)');
    }
  }
}

/// RNF-10: only the aspects log and measure. `ILogger` and `IMetrics` are
/// declared among the ports and used by the aspects; a use case that
/// mentions either is logging or measuring by itself.
void _checkLogger(File file) {
  final path = _slash(file.path);
  if (path.contains('/lib/src/aspects/') || path.contains('/lib/src/ports/')) {
    return;
  }
  final port = RegExp(r'(?<![A-Za-z0-9_])(ILogger|IMetrics)(?![A-Za-z0-9_])');
  for (final (number, line) in _codeLines(file).indexed) {
    if (port.firstMatch(line) case final match?) {
      _fail(file, number, 'only the aspects may use `${match[1]}` (RNF-10)');
    }
  }
}

/// D-292: layer 3 cannot import layer 4 or persistence/platform framework
/// packages. Drivers that need Drift, shared_preferences, or
/// flutter_secure_storage live in `app/lib/frameworks/` and implement layer 3
/// storage interfaces there.
void _checkAdapterImports(File file) {
  final forbidden = RegExp(
    r'''^\s*(import|export)\s+['"]([^'"]*/)?frameworks/|'''
    r'''^\s*(import|export)\s+['"]package:(drift|shared_preferences|flutter_secure_storage|flutter/)''',
  );
  for (final (number, line) in _codeLines(file).indexed) {
    if (forbidden.hasMatch(line)) {
      _fail(
        file,
        number,
        'layer 3 cannot import layer 4 or storage/platform frameworks (D-292)',
      );
    }
  }
}

/// Every layer 1 and 2 pubspec only declares the packages it may import.
void _checkPubspec(String package) {
  final pubspec = File('${_dirOf(package)}/pubspec.yaml');
  final sections = _topLevelKeys(pubspec.readAsLinesSync());
  for (final (section, allowed) in [
    ('dependencies', _allowedDependencies[package]!),
    ('dev_dependencies', _allowedDevDependencies[package]!),
  ]) {
    for (final dependency in sections[section] ?? const <String>[]) {
      if (!allowed.contains(dependency)) {
        _failures.add(
          '${pubspec.path}: `$dependency` is not allowed in $section '
          '(ARQ-01-APP §3.1)',
        );
      }
    }
  }
}

/// D-176: a test says what happens; building what it tests is the job of its
/// Testing API. Every Dart file of a `test/` folder counts, helpers included,
/// except the Testing APIs in `test/support/`. The files in [_testApiPending]
/// are the ones the migration of #174 has not reached yet: one that already
/// follows the rule must leave the list, so the list can only shrink.
void _checkTestApis() {
  final pending = {
    for (final line in File(_testApiPending).readAsLinesSync())
      if (line.trim().isNotEmpty && !line.trimLeft().startsWith('#'))
        line.trim(),
  };
  final tests = <String>{};
  // The shared test code of `testing/` builds nothing a test exercises
  // either: only the Testing APIs do (D-176, D-177).
  for (final dir in [
    ..._packageDirs('test'),
    'app/test',
    for (final MapEntry(key: package, value: folder)
        in _testOnlyFolders.entries) ...[
      '$folder/test',
      if (package != _sharedDoubles) '$folder/lib',
    ],
  ]) {
    for (final file in _dartFiles(dir)) {
      final path = _slash(file.path);
      if (path.contains(_testApiFolder)) continue;
      tests.add(path);
      if (pending.contains(path)) continue;
      for (final (number, line) in _codeLines(file).indexed) {
        if (_builtByTestApis.firstMatch(line) case final match?) {
          _fail(
            file,
            number,
            'a test cannot build `${match[1]}`: use its Testing API (D-176)',
          );
        }
      }
    }
  }
  for (final path in pending) {
    if (!tests.contains(path)) {
      _failures.add('$_testApiPending: $path is not in a test folder (D-176)');
    } else if (!_codeLines(File(path)).any(_builtByTestApis.hasMatch)) {
      _failures.add(
        '$path follows the Testing API rule now: remove it from '
        '$_testApiPending (D-176)',
      );
    }
  }
}

/// Martin (cap. 28, p. 253): test code never reaches production. No `lib/`
/// of the app or of `packages/` imports a test helper, and the test-only
/// packages of `testing/` are only ever a `dev_dependency` of the app and of
/// `packages/` (D-177).
void _checkTestHelpersStayInTests() {
  for (final dir in ['app/lib', ..._packageDirs('lib')]) {
    for (final file in _dartFiles(dir)) {
      for (final (number, line) in _codeLines(file).indexed) {
        if (!_testOnlyImport.hasMatch(line)) continue;
        _fail(file, number, 'production code cannot import test code');
      }
    }
  }
  for (final dir in ['.', 'app', ..._packageDirs('')]) {
    final pubspec = File('$dir/pubspec.yaml');
    if (!pubspec.existsSync()) continue;
    final sections = _topLevelKeys(pubspec.readAsLinesSync());
    for (final section in ['dependencies', 'dependency_overrides']) {
      for (final package in _testOnlyPackages) {
        if (sections[section]?.contains(package) ?? false) {
          _failures.add(
            '${_slash(pubspec.path)}: `$package` can only be a '
            'dev_dependency (Martin, cap. 28, p. 253)',
          );
        }
      }
    }
  }
  // Every package of `testing/` is test code with its own allowed
  // dependencies, so a new one cannot skip the pubspec check (D-177).
  final testing = Directory(_testingFolder);
  if (!testing.existsSync()) return;
  for (final package in testing.listSync().whereType<Directory>()) {
    final name = package.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    if (!_testOnlyPackages.contains(name) ||
        !_allowedDependencies.containsKey(name)) {
      _failures.add(
        '$_testingFolder/$name: add it to the test-only packages and to the '
        'allowed dependencies of tool/check_architecture.dart (D-177)',
      );
    }
  }
}

/// The [subfolder] of every package in `packages/` (the package itself when
/// it is empty).
List<String> _packageDirs(String subfolder) => [
  for (final package in Directory('packages').listSync())
    if (package is Directory)
      [_slash(package.path), if (subfolder.isNotEmpty) subfolder].join('/'),
];

void _checkAudioLibrary(File file) {
  if (_slash(file.path) == _audioAdapter) return;
  final lines = _codeLines(file);
  for (var i = 0; i < lines.length; i++) {
    if (_audioLibraryImport.hasMatch(lines[i])) {
      _fail(file, i, 'only $_audioAdapter imports audioplayers (D-150)');
    }
  }
}

/// RNF-50: every ARB file of a folder has the same keys, and none repeats a
/// key, which `jsonDecode` would drop without a warning (#284).
void _checkArbParity() {
  final app = Directory('app');
  if (!app.existsSync()) return;
  final byFolder = <String, Map<String, Set<String>>>{};
  for (final entity in app.listSync(recursive: true)) {
    final path = _slash(entity.path);
    if (entity is! File || !path.endsWith('.arb') || path.contains('/build/')) {
      continue;
    }
    final source = entity.readAsStringSync();
    for (final (:key, :line, :firstLine) in duplicateArbKeys(source)) {
      _fail(entity, line - 1, 'repeated key `$key`, first at line $firstLine');
    }
    // Only the top-level messages count: the `@key` metadata gen-l10n reads
    // has nested keys (`description`) that are not messages.
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      _failures.add('$path: not valid JSON (${error.message})');
      continue;
    }
    final keys = switch (decoded) {
      final Map<String, Object?> arb =>
        arb.keys.where((key) => !key.startsWith('@')).toSet(),
      _ => <String>{},
    };
    byFolder.putIfAbsent(entity.parent.path, () => {})[path] = keys;
  }
  for (final files in byFolder.values) {
    final all = files.values.expand((keys) => keys).toSet();
    for (final MapEntry(key: path, value: keys) in files.entries) {
      final missing = all.difference(keys);
      if (missing.isNotEmpty) {
        _failures.add('$path: missing keys ${missing.join(', ')} (RNF-50)');
      }
    }
  }
}

/// Keys of each top-level section of a pubspec (two-space indentation).
Map<String, List<String>> _topLevelKeys(List<String> lines) {
  final sections = <String, List<String>>{};
  String? current;
  for (final line in lines) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    final top = RegExp(r'^([A-Za-z_]+):').firstMatch(line);
    if (top != null) {
      current = top.group(1);
      continue;
    }
    final child = RegExp(r'^  ([A-Za-z0-9_]+):').firstMatch(line);
    if (current != null && child != null) {
      sections.putIfAbsent(current, () => []).add(child.group(1)!);
    }
  }
  return sections;
}

Iterable<File> _dartFiles(String path) sync* {
  final dir = Directory(path);
  if (!dir.existsSync()) return;
  for (final entity in dir.listSync(recursive: true)) {
    if (entity is File && entity.path.endsWith('.dart')) yield entity;
  }
}

/// The lines of a Dart file with comments blanked out and line numbers kept.
/// String contents are kept: an identifier in a string literal still counts.
List<String> _codeLines(File file) {
  final source = file.readAsStringSync();
  final out = StringBuffer();
  var i = 0;
  String? quote;
  var raw = false;
  while (i < source.length) {
    if (quote != null) {
      if (source.startsWith(quote, i)) {
        out.write(quote);
        i += quote.length;
        quote = null;
      } else if (!raw && source[i] == r'\' && i + 1 < source.length) {
        out.write(source.substring(i, i + 2));
        i += 2;
      } else {
        out.write(source[i]);
        i++;
      }
    } else if (source.startsWith('//', i)) {
      final end = source.indexOf('\n', i);
      i = end == -1 ? source.length : end;
    } else if (source.startsWith('/*', i)) {
      final end = source.indexOf('*/', i + 2);
      final comment = source.substring(i, end == -1 ? source.length : end + 2);
      out.write('\n' * '\n'.allMatches(comment).length);
      i += comment.length;
    } else if (source.startsWith("'''", i) || source.startsWith('"""', i)) {
      raw = _isRawPrefix(source, i);
      quote = source.substring(i, i + 3);
      out.write(quote);
      i += 3;
    } else if (source[i] == "'" || source[i] == '"') {
      raw = _isRawPrefix(source, i);
      quote = source[i];
      out.write(quote);
      i++;
    } else {
      out.write(source[i]);
      i++;
    }
  }
  return out.toString().split('\n');
}

/// Whether the string literal starting at [index] is raw (`r'...'`), where a
/// backslash is not an escape.
bool _isRawPrefix(String source, int index) =>
    index > 0 &&
    source[index - 1] == 'r' &&
    (index < 2 || !RegExp('[A-Za-z0-9_\$]').hasMatch(source[index - 2]));

void _fail(File file, int index, String message) {
  _failures.add('${_slash(file.path)}:${index + 1}: $message');
}

String _slash(String path) => path.replaceAll(r'\', '/');

/// The registry of variants matches the variant folders, the folders of
/// bundled levels and the closed list of the contract (D-130, SEC-API-06), so
/// a new variant cannot be left out of the checks above or of the contract.
void _checkVariantRegistry() {
  String field(Map<String, Object?> variant, String key) =>
      variant[key]! as String;
  final folders = {for (final v in _variants) field(v, 'folder')};
  final games = {for (final v in _variants) field(v, 'gameId')};
  final byLevels = {
    for (final v in _variants)
      if (v['levels'] != null) field(v, 'gameId'),
  };
  _sameSet(
    'folders of packages/hexa_variants/lib/src/',
    _subdirectories('packages/hexa_variants/lib/src'),
    folders,
  );
  _sameSet(
    'folders of app/assets/levels/',
    _subdirectories('app/assets/levels'),
    byLevels,
  );
  final schema = jsonDecode(
    File('docs/contracts/schemas/common.schema.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final defs = schema[r'$defs']! as Map<String, Object?>;
  _sameSet('gameId enum of the contract', _enumOf(defs, 'gameId'), games);
  _sameSet(
    'levelGameId enum of the contract',
    _enumOf(defs, 'levelGameId'),
    byLevels,
  );
}

Set<String> _subdirectories(String path) => {
  for (final entity in Directory(path).listSync())
    if (entity is Directory) _slash(entity.path).split('/').last,
};

Set<String> _enumOf(Map<String, Object?> defs, String name) => {
  ...((defs[name]! as Map<String, Object?>)['enum']! as List<Object?>)
      .cast<String>(),
};

void _sameSet(String what, Set<String> found, Set<String> registered) {
  final unregistered = found.difference(registered);
  final missing = registered.difference(found);
  if (unregistered.isNotEmpty) {
    _failures.add(
      '$what: ${unregistered.join(', ')} not in $_registry (D-130)',
    );
  }
  if (missing.isNotEmpty) {
    _failures.add(
      '$what: ${missing.join(', ')} of $_registry not found (D-130)',
    );
  }
}
