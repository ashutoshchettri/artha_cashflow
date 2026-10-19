import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:artha_cashflow/features/settings/permission_page.dart';

const _permissionsChannel = MethodChannel(
  'flutter.baseflow.com/permissions/methods',
);
const _notificationAccessChannel = MethodChannel('artha/notifications');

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

/// Answers permission_handler's platform channel. [statusValue] follows
/// PermissionStatus.value (0 = denied, 1 = granted).
void _mockRuntimePermissions(int statusValue) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_permissionsChannel, (call) async {
        switch (call.method) {
          case 'checkPermissionStatus':
            return statusValue;
          case 'openAppSettings':
            return true;
          default:
            return null;
        }
      });
}

/// Answers the app's notification-access channel.
void _mockNotificationAccess({required bool granted, List<String>? calls}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_notificationAccessChannel, (call) async {
        calls?.add(call.method);
        switch (call.method) {
          case 'isNotificationAccessGranted':
            return granted;
          case 'openNotificationAccessSettings':
            return true;
          default:
            return null;
        }
      });
}

Widget _app() => const MaterialApp(home: PermissionPage());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_permissionsChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_notificationAccessChannel, null);
  });

  testWidgets('lists the access Artha manages', (tester) async {
    await _withPlatform(TargetPlatform.android, () async {
      _mockRuntimePermissions(0);
      _mockNotificationAccess(granted: false);

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      expect(find.text('Permissions'), findsOneWidget);
      expect(find.text('SMS messages'), findsOneWidget);
      expect(find.text('Notification access'), findsOneWidget);
      expect(find.text('Files and storage'), findsOneWidget);

      // The button sits below the fold on the default test surface.
      await tester.scrollUntilVisible(
        find.text('Open system settings'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Open system settings'), findsOneWidget);
    });
  });

  testWidgets('reads notification access rather than sending notifications', (
    tester,
  ) async {
    await _withPlatform(TargetPlatform.android, () async {
      _mockRuntimePermissions(1);
      _mockNotificationAccess(granted: false);

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      expect(find.text('Notification access'), findsOneWidget);
      expect(find.text('Not allowed'), findsOneWidget);
    });
  });

  testWidgets('shows every permission as allowed when all are granted', (
    tester,
  ) async {
    await _withPlatform(TargetPlatform.android, () async {
      _mockRuntimePermissions(1);
      _mockNotificationAccess(granted: true);

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      expect(find.text('Allowed'), findsNWidgets(3));
    });
  });

  testWidgets('tapping notification access opens the system settings screen', (
    tester,
  ) async {
    await _withPlatform(TargetPlatform.android, () async {
      _mockRuntimePermissions(1);

      final calls = <String>[];
      _mockNotificationAccess(granted: false, calls: calls);

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      calls.clear();
      await tester.tap(find.text('Notification access'));
      await tester.pumpAndSettle();

      expect(calls, contains('openNotificationAccessSettings'));
    });
  });

  testWidgets('marks access that does not exist on this platform', (
    tester,
  ) async {
    await _withPlatform(TargetPlatform.iOS, () async {
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      expect(find.text('Not available on this device'), findsNWidgets(3));
    });
  });
}
