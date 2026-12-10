// Growth guard for two legacy patterns AGENTS.md forbids in new code:
//   getit      `getIt<...>` / `getIt(...)` outside the composition root
//              (rule IV.2: DI files, page/route entry points, bootstrap)
//   get-find   `Get.find<...Controller>` outside pages (rule I.4: a feature
//              never reaches for another feature's controller)
//
// It is a ratchet, not a ban: `scripts/boundary_baseline.txt` records, per
// file, how many of each already exist. The check fails when a file has MORE
// than its baseline (a new file has a baseline of 0), and says so when a file
// has fewer so the baseline can be lowered.
//
//   dart scripts/check_boundaries.dart            check (CI)
//   dart scripts/check_boundaries.dart --update   rewrite the baseline
//
// Uses `git grep`, so it only looks at tracked files (the cc_core_sdk
// submodule is not searched) and needs no extra tool.
import 'dart:io';

const _baselinePath = 'scripts/boundary_baseline.txt';

const _scope = [
  'lib',
  'modules/*/lib',
  'shared/cc_micro_features/lib',
  'cc_bridge/lib',
];

class _Rule {
  const _Rule(this.id, this.pattern, this.ignoredPath, {this.exemptLine});

  final String id;
  final String pattern;
  final String ignoredPath;

  /// A matching line in a `_sheet.dart` file that is not counted: a sheet is a
  /// screen entry point, so it may build its own controller (rule IV.2).
  final String? exemptLine;
}

const _rules = [
  _Rule(
    'getit',
    r'getIt<|getIt\(',
    // Composition root: DI files, bootstrap, and the screen entry points
    // that build their own controller or bloc.
    r'(/core/di/|di\.module\.dart|di\.config\.dart|/main[a-z_]*\.dart|'
        r'/pages/|_page\.dart|_route|binding|\.g\.dart|\.gr\.dart)',
    exemptLine: r'getIt<[A-Za-z]*Controller>\(\)',
  ),
  _Rule(
    'get-find',
    r'Get\.find<[A-Za-z]*Controller>',
    // The bridge impls are the one place allowed to know concrete controllers.
    r'(/pages/|_page\.dart|\.g\.dart|\.gr\.dart|'
        r'modules/bridge/lib/src/(impl|coordinators)/)',
  ),
];

Future<Map<String, int>> _count(_Rule rule) async {
  final result = await Process.run('git', [
    'grep',
    '-n',
    '-E',
    rule.pattern,
    '--',
    for (final dir in _scope) '$dir/**/*.dart',
  ]);
  // Exit 1 just means "no match anywhere".
  if (result.exitCode > 1) {
    stderr.writeln(result.stderr);
    exit(2);
  }
  final ignored = RegExp(rule.ignoredPath);
  final exempt = rule.exemptLine == null ? null : RegExp(rule.exemptLine!);
  final counts = <String, int>{};
  // Lines look like `path:lineNumber:text`.
  for (final line in (result.stdout as String).split('\n')) {
    final first = line.indexOf(':');
    final second = first < 0 ? -1 : line.indexOf(':', first + 1);
    if (second < 0) continue;
    final path = line.substring(0, first);
    if (ignored.hasMatch('/$path')) continue;
    if (exempt != null &&
        path.endsWith('_sheet.dart') &&
        exempt.hasMatch(line.substring(second + 1))) {
      continue;
    }
    counts.update('${rule.id} $path', (n) => n + 1, ifAbsent: () => 1);
  }
  return counts;
}

Map<String, int> _readBaseline() {
  final file = File(_baselinePath);
  if (!file.existsSync()) return {};
  final baseline = <String, int>{};
  for (final raw in file.readAsLinesSync()) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final parts = line.split(' ');
    baseline['${parts[0]} ${parts.sublist(2).join(' ')}'] = int.parse(parts[1]);
  }
  return baseline;
}

Future<void> main(List<String> args) async {
  final current = <String, int>{};
  for (final rule in _rules) {
    current.addAll(await _count(rule));
  }

  if (args.contains('--update')) {
    final keys = current.keys.toList()..sort();
    final out = StringBuffer(
      '# Existing uses of the patterns checked by check_boundaries.dart:\n'
      '# <rule> <count> <file>. Lower a number when you remove a use; never raise it.\n',
    );
    for (final key in keys) {
      final space = key.indexOf(' ');
      out.writeln(
        '${key.substring(0, space)} ${current[key]} ${key.substring(space + 1)}',
      );
    }
    File(_baselinePath).writeAsStringSync(out.toString());
    stdout.writeln('Baseline written: ${keys.length} files.');
    return;
  }

  final baseline = _readBaseline();
  final grown = <String>[];
  final shrunk = <String>[];
  for (final entry in current.entries) {
    final allowed = baseline[entry.key] ?? 0;
    if (entry.value > allowed) {
      grown.add('${entry.key}: ${entry.value} (allowed $allowed)');
    }
  }
  for (final entry in baseline.entries) {
    final now = current[entry.key] ?? 0;
    if (now < entry.value)
      shrunk.add('${entry.key}: $now (was ${entry.value})');
  }

  if (grown.isNotEmpty) {
    stderr
      ..writeln(
        'New uses of a pattern AGENTS.md forbids (see rules I.4, IV.2):',
      )
      ..writeln(grown.map((l) => '  $l').join('\n'))
      ..writeln(
        'Inject the dependency through the constructor, or go through a '
        '*Provider contract, instead.',
      );
    exit(1);
  }
  if (shrunk.isNotEmpty) {
    stdout
      ..writeln('Fewer legacy uses than the baseline; good. Lower it with')
      ..writeln('  dart scripts/check_boundaries.dart --update')
      ..writeln(shrunk.map((l) => '  $l').join('\n'));
  }
  stdout.writeln(
    'Boundary guard OK (${current.length} files with legacy uses).',
  );
}
