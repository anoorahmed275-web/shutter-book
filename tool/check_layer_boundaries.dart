// Boundary check for the SQLite/drift cutover (Phase 2B, Step 5).
//
// Fails (non-zero exit) if:
//   - lib/screens/ or lib/widgets/ imports drift, sqflite, sqlite3, or
//     anything under lib/data/
//   - lib/domain/ imports drift, sqflite, sqlite3, or anything under
//     lib/data/
//
// The UI layer must only ever reach the persistence layer through
// lib/controllers/ (Riverpod providers over the domain repository
// interfaces); lib/domain/ must stay pure Dart with no persistence
// dependency at all — see lib/domain/repositories/*.dart.
//
// Run with:
//   dart run tool/check_layer_boundaries.dart
//
// Exit 0 = clean. Exit 1 = violations found, printed to stderr.

import 'dart:io';

import 'package:path/path.dart' as p;

const _forbiddenPackagePrefixes = ['package:drift', 'package:sqflite', 'package:sqlite3'];

Future<void> main() async {
  final violations = <String>[
    ..._scan(['lib/screens', 'lib/widgets']),
    ..._scan(['lib/domain']),
  ];

  if (violations.isEmpty) {
    stdout.writeln(
      'Boundary check passed: lib/screens/, lib/widgets/, and lib/domain/ contain no '
      'drift/sqflite/sqlite3 imports and no imports reaching into lib/data/.',
    );
    await stdout.flush();
    exit(0);
  }

  stderr.writeln('Boundary check FAILED — persistence layer leaked into a UI/domain file:');
  for (final violation in violations) {
    stderr.writeln('  $violation');
  }
  await stderr.flush();
  exit(1);
}

List<String> _scan(List<String> dirPaths) {
  final violations = <String>[];
  final importRegExp = RegExp(r'''^\s*import\s+['"]([^'"]+)['"]''');

  for (final dirPath in dirPaths) {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) continue;

    for (final entity in dir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;

      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final match = importRegExp.firstMatch(lines[i]);
        if (match == null) continue;
        final importPath = match.group(1)!;
        final lineNumber = i + 1;

        final isForbiddenPackage =
            _forbiddenPackagePrefixes.any((prefix) => importPath.startsWith(prefix));
        final isDataPackageImport = importPath.startsWith('package:shutterbook/data/');

        var isDataRelativeImport = false;
        if (!importPath.startsWith('package:') && !importPath.startsWith('dart:')) {
          // Resolve to an ABSOLUTE path before checking — the scan roots
          // (e.g. 'lib/domain') are passed in relative, so a naive
          // relative join+normalize can produce a path like
          // 'lib/data/local/app_database.dart' with no leading slash,
          // which a '/lib/data/' substring check would silently miss.
          final resolved = p
              .normalize(p.absolute(p.join(entity.parent.path, importPath)))
              .replaceAll('\\', '/');
          isDataRelativeImport = resolved.contains('/lib/data/');
        }

        if (isForbiddenPackage || isDataPackageImport || isDataRelativeImport) {
          violations.add("${entity.path}:$lineNumber: import '$importPath';");
        }
      }
    }
  }
  return violations;
}
