// Smoke test — replaces the stale, non-compiling default Flutter
// counter-app boilerplate that shipped with this project (it asserted a
// '0'/'1' counter and a '+' icon that have never existed in ShutterBook;
// see the Phase 1 audit's F10 finding). Boots the real app against the
// same in-memory drift database helper the repository tests use
// (`test/data/local/test_database.dart`), confirming the app starts,
// opens SQLite, and routes Splash -> Login on a fresh install with no
// session — with no Hive involved anywhere.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shutterbook/app.dart';
import 'package:shutterbook/controllers/database_providers.dart';
import 'package:shutterbook/screens/auth/login_screen.dart';

import 'data/local/test_database.dart';

void main() {
  testWidgets('fresh install boots to Login (no session, no Hive)', (tester) async {
    final db = openTestDatabase();
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const ShutterBookApp(),
      ),
    );

    // Splash's async gate (open the database, read the persisted session)
    // needs to settle before routing happens.
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
