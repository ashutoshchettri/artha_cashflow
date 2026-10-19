import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/app/splash_screen.dart';

/// Advances past the fade-out of the splash so the outgoing child is removed.
Future<void> _settleSwitch(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
}

/// Every visible part of the splash must sit on the horizontal centre line.
void _expectHorizontallyCentred(WidgetTester tester, double centre) {
  for (final finder in <Finder>[
    find.byType(Image),
    find.text('Artha'),
    find.text('Your money. Your clarity.'),
    find.byType(CircularProgressIndicator),
  ]) {
    expect(
      tester.getRect(finder).center.dx,
      closeTo(centre, 0.5),
      reason: 'expected $finder to be centred horizontally',
    );
  }
}

void main() {
  testWidgets('splash is shown on launch, then the app is revealed', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashGate(
          duration: Duration(milliseconds: 300),
          child: Text('app-content'),
        ),
      ),
    );

    // The splash owns the first frame; the app content is not built yet.
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Artha'), findsOneWidget);
    expect(find.text('app-content'), findsNothing);

    // Still on the splash just before the timer fires.
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('app-content'), findsNothing);

    // Once the hold is over the splash fades out and the app fades in.
    await tester.pump(const Duration(milliseconds: 150));
    await _settleSwitch(tester);

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('app-content'), findsOneWidget);
  });

  testWidgets('splash is shown again on every launch', (tester) async {
    for (var launch = 1; launch <= 2; launch++) {
      await tester.pumpWidget(
        MaterialApp(
          home: SplashGate(
            key: ValueKey('launch-$launch'),
            duration: const Duration(milliseconds: 100),
            child: const Text('app-content'),
          ),
        ),
      );

      expect(
        find.byType(SplashScreen),
        findsOneWidget,
        reason: 'launch $launch must start on the splash',
      );
      expect(find.text('app-content'), findsNothing);

      await tester.pump(const Duration(milliseconds: 120));
      await _settleSwitch(tester);

      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text('app-content'), findsOneWidget);
    }
  });

  // Regression: Scaffold hands its body loose width constraints, so a bare
  // Column shrink-wraps and the whole splash drifts to the left edge.
  testWidgets('splash content is centred horizontally', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pump(const Duration(milliseconds: 500));

    final centre = tester.getRect(find.byType(SplashScreen)).center.dx;
    _expectHorizontallyCentred(tester, centre);
  });

  testWidgets('splash content is centred on a phone-sized screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2745); // 412 x 915 logical
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pump(const Duration(milliseconds: 500));

    final centre = tester.getRect(find.byType(SplashScreen)).center.dx;
    _expectHorizontallyCentred(tester, centre);
  });
}
