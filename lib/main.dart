import 'dart:async';
import 'package:keep_screen_on/keep_screen_on.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app_restart.dart';
import 'app/artha.dart';
import 'features/sms_sync/sms_sync_service.dart';

void main() async{
  WidgetsFlutterBinding.ensureInitialized();

  if (kDebugMode) {
    await KeepScreenOn.turnOn();
  }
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

Future<void> _startBackgroundServices() async {
  try {
    await SmsSyncService.instance.initializeIfEnabled();
  } catch (_) {
  }
}
