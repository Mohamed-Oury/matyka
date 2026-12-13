import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:matyapp_mobile/core/db/local_database.dart';
import 'package:matyapp_mobile/core/providers/auth_provider.dart';
import 'package:matyapp_mobile/core/theme/app_theme.dart';
import 'package:matyapp_mobile/features/auth/login_screen.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('MATYKA login screen uses phone+password without demo accounts', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final testDb = LocalDatabase(customDbPath: inMemoryDatabasePath);
    addTearDown(() async => await testDb.close());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [localDbProvider.overrideWithValue(testDb)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('MATYKA Épices'), findsOneWidget);
    expect(find.text('Numéro de téléphone'), findsOneWidget);
    expect(find.text('Mot de passe'), findsOneWidget);
    expect(find.text('Créer un compte'), findsOneWidget);
    // Ensure demo shortcuts are removed
    expect(find.text('Démo M. Maty'), findsNothing);
    expect(find.text('Démo Testeur (Awa)'), findsNothing);
  });
}
