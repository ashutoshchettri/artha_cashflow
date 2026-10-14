import 'package:artha_cashflow/app/app_lock_gate.dart';
import 'package:artha_cashflow/app/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('AppLockGate shows splash screen when lock is disabled', (tester) async {
    SharedPreferences.setMockInitialValues({'app_lock_enabled': false});

    await tester.pumpWidget(
      const MaterialApp(
        home: AppLockGate(
          child: Text('main-content'),
        ),
      ),
    );

    await tester.pump();

    // Splash screen is shown when app lock is disabled
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('main-content'), findsNothing);

    // Advance past splash duration and switcher animation
    await tester.pump(const Duration(milliseconds: 1900));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('main-content'), findsOneWidget);
  });

  testWidgets('AppLockGate skips splash screen when lock is enabled', (tester) async {
    SharedPreferences.setMockInitialValues({'app_lock_enabled': true});

    await tester.pumpWidget(
      const MaterialApp(
        home: AppLockGate(
          child: Text('main-content'),
        ),
      ),
    );

    await tester.pump();

    // Splash screen must NOT be shown when lock is enabled
    expect(find.byType(SplashScreen), findsNothing);
    // Directly renders the unlock lock screen
    expect(find.text('Unlock Artha'), findsOneWidget);
    expect(find.text('main-content'), findsNothing);
  });
}
