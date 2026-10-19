import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/features/settings/wallet_notifications_page.dart';

const _channel = MethodChannel('artha/notifications');

/// Runs [body] with [defaultTargetPlatform] forced to [platform], restoring it
/// afterwards (the widget-test binding asserts the override is unset).
Future<void> _withPlatform(
  TargetPlatform platform,
  Future<void> Function() body,
) async {
  debugDefaultTargetPlatformOverride = platform;
  try {
    await body();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

/// Answers the app's notification-access channel. [granted] is read on every
/// call so a test can flip it between pumps, as if the user toggled access on
/// the system settings screen.
void _mockNotificationAccess(
  bool Function() granted, {
  List<String>? calls,
  Map<String, dynamic>? status,
}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, (call) async {
        calls?.add(call.method);
        switch (call.method) {
          case 'isNotificationAccessGranted':
            return granted();
          case 'getWalletNotificationStatus':
            return status;
          case 'getSupportedWalletPackages':
            return [
              {'package': 'com.f1soft.esewa', 'name': 'eSewa'},
              {'package': 'com.khalti.khalti', 'name': 'Khalti'},
            ];
          case 'getEnabledWalletPackages':
            return <String>[];
          case 'openNotificationAccessSettings':
            return true;
          default:
            return null;
        }
      });
}

Widget _app() =>
    const ProviderScope(child: MaterialApp(home: WalletNotificationsPage()));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  testWidgets(
    'renders wallet switches without the ListTile background assertion',
    (tester) async {
      await _withPlatform(TargetPlatform.android, () async {
        _mockNotificationAccess(() => false);

        await tester.pumpWidget(_app());
        await tester.pumpAndSettle();

        expect(find.text('Wallet notifications'), findsOneWidget);
        expect(find.byType(SwitchListTile), findsNWidgets(2));
        expect(
          find.text('Notification access is not allowed.'),
          findsOneWidget,
        );

        // The card's DecoratedBox must not hide the tile's ink; a missing
        // Material wrapper surfaces here as a Flutter framework error.
        expect(tester.takeException(), isNull);
      });
    },
  );

  testWidgets('re-checks notification access when the app resumes', (
    tester,
  ) async {
    await _withPlatform(TargetPlatform.android, () async {
      var granted = false;
      _mockNotificationAccess(() => granted);

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      expect(find.text('Notification access is not allowed.'), findsOneWidget);
      expect(find.text('Allow'), findsOneWidget);

      // The user taps Allow, grants access on the system screen, and comes
      // back to the app.
      granted = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('Notification access is allowed.'), findsOneWidget);
      expect(find.text('Allow'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('shows the listener diagnostics reported by the platform', (
    tester,
  ) async {
    await _withPlatform(TargetPlatform.android, () async {
      _mockNotificationAccess(
        () => true,
        status: {
          'connected': true,
          'lastQueuedAt': DateTime.now()
              .subtract(const Duration(minutes: 3))
              .millisecondsSinceEpoch,
          'queuedTotal': 7,
          'pending': 2,
        },
      );

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      expect(find.textContaining('Live reading is active'), findsOneWidget);
      expect(
        find.textContaining('Last wallet notification seen 3m ago'),
        findsOneWidget,
      );
      expect(find.textContaining('7 read in total'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('tapping Allow opens the notification access settings screen', (
    tester,
  ) async {
    await _withPlatform(TargetPlatform.android, () async {
      final calls = <String>[];
      _mockNotificationAccess(() => false, calls: calls);

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      calls.clear();
      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();

      expect(calls, contains('openNotificationAccessSettings'));
      expect(tester.takeException(), isNull);
    });
  });
}
