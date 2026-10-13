import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app_restart.dart';
import 'app/artha.dart';
import 'features/sms_sync/sms_sync_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Render the UI first. Everything awaited before `runApp` sits on the boot
  // path: if it hangs or throws, `runApp` is never reached and the native
  // launch screen stays on screen forever, silently, which looks like the app
  // freezing on the splash. Keep the boot path synchronous and start optional
  // background services only after the first frame is up.
  runApp(
    const AppRestart(
      child: ProviderScope(
        child: ArthaApp(),
      ),
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_startBackgroundServices());
  });
}

/// Brings up services that are not required to draw the first frame.
Future<void> _startBackgroundServices() async {
  try {
    await SmsSyncService.instance.initializeIfEnabled();
  } catch (_) {
    // SMS auto-sync is optional. A failure here must never stop the app from
    // starting; it will be retried the next time the app launches.
  }
}
