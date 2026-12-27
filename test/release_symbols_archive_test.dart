import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = File('scripts/archive_release_symbols.sh').absolute.path;
  const password = 'synthetic-password-for-symbol-tests-only';
  late Directory workspace;

  Future<ProcessResult> command(
    String executable,
    List<String> arguments, {
    Map<String, String>? environment,
  }) => Process.run(
    executable,
    arguments,
    workingDirectory: workspace.path,
    environment: {
      'TMPDIR': workspace.path.replaceAll('\\', '/'),
      ...?environment,
    },
  );

  setUp(() async {
    workspace = await Directory.systemTemp.createTemp('release_symbols_test');
    for (final directory in ['.', 'shared/cc_core_sdk']) {
      await Directory('${workspace.path}/$directory').create(recursive: true);
      final initialized = await command('git', [
        '-C',
        directory,
        'init',
        '--quiet',
      ]);
      expect(initialized.exitCode, 0, reason: '${initialized.stderr}');
      final committed = await command('git', [
        '-C',
        directory,
        '-c',
        'user.name=Fixture',
        '-c',
        'user.email=fixture@example.invalid',
        'commit',
        '--quiet',
        '--allow-empty',
        '-m',
        'Synthetic symbol fixture',
      ]);
      expect(committed.exitCode, 0, reason: '${committed.stderr}');
    }
    await File(
      '${workspace.path}/pubspec.yaml',
    ).writeAsString('version: 1.2.3+7\n');
    await Directory(
      '${workspace.path}/build/symbols/android',
    ).create(recursive: true);
    await File(
      '${workspace.path}/build/symbols/android/app.android-arm64.symbols',
    ).writeAsString('synthetic-symbol-content');
    await File(
      '${workspace.path}/candidate.aab',
    ).writeAsString('synthetic-artifact');
  });

  tearDown(() => workspace.delete(recursive: true));

  test('archive preserves build metadata and symbols through GPG', () async {
    final result = await command(
      'bash',
      [script, 'android', '7', 'candidate.aab'],
      environment: {'SYMBOLS_ARCHIVE_PASSWORD': password},
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect('${result.stdout}${result.stderr}', isNot(contains(password)));
    final archives = Directory(
      '${workspace.path}/build/symbol-archives',
    ).listSync().whereType<File>().toList();
    expect(archives, hasLength(1));
    expect(archives.single.path, endsWith('.tar.gz.gpg'));
    final keyring = await Directory('${workspace.path}/keyring').create();
    final decrypt = await Process.start('bash', [
      '-c',
      r'exec gpg "$@"',
      'gpg',
      '--homedir',
      keyring.path,
      '--batch',
      '--yes',
      '--pinentry-mode',
      'loopback',
      '--passphrase-fd',
      '0',
      '--output',
      'symbols.tar.gz',
      '--decrypt',
      archives.single.path,
    ], workingDirectory: workspace.path);
    decrypt.stdin.writeln(password);
    await decrypt.stdin.close();
    final errors = decrypt.stderr.transform(utf8.decoder).join();
    final output = decrypt.stdout.drain<void>();
    expect(await decrypt.exitCode, 0, reason: await errors);
    await output;
    final extracted = await command('tar', ['-xzf', 'symbols.tar.gz']);
    expect(extracted.exitCode, 0, reason: '${extracted.stderr}');
    final manifest =
        jsonDecode(await File('${workspace.path}/manifest.json').readAsString())
            as Map<String, dynamic>;
    expect(manifest['platform'], 'android');
    expect(manifest['buildNumber'], '7');
    expect(manifest['version'], '1.2.3');
    expect(manifest['appRevision'], matches(RegExp(r'^[a-f0-9]{40}$')));
    expect(manifest['sdkRevision'], matches(RegExp(r'^[a-f0-9]{40}$')));
    expect((manifest['artifact'] as Map)['sha256'], hasLength(64));
    expect(
      (manifest['symbols'] as Map).keys,
      contains('app.android-arm64.symbols'),
    );
    expect(
      await File('${workspace.path}/app.android-arm64.symbols').readAsString(),
      'synthetic-symbol-content',
    );
  });

  test('missing archive password and missing symbols fail closed', () async {
    final noPassword = await command(
      'bash',
      [script, '--check'],
      environment: {'SYMBOLS_ARCHIVE_PASSWORD': ''},
    );
    expect(noPassword.exitCode, isNot(0));
    await Directory(
      '${workspace.path}/build/symbols/android',
    ).delete(recursive: true);
    final noSymbols = await command(
      'bash',
      [script, 'android', '7', 'candidate.aab'],
      environment: {'SYMBOLS_ARCHIVE_PASSWORD': password},
    );
    expect(noSymbols.exitCode, isNot(0));
    expect(
      Directory('${workspace.path}/build/symbol-archives').existsSync(),
      false,
    );
  });
}
