import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:keep_screen_on/keep_screen_on.dart';
import 'features/sms_sync/sms_sync_service.dart';
import 'app/app_restart.dart';
import 'app/artha.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode) {
    await KeepScreenOn.turnOn();
  }

  // Start loading the custom font, then wait for it before the first frame.
  // Without this the UI briefly renders with the default font on launch.
  GoogleFonts.workSansTextTheme();
  await GoogleFonts.pendingFonts().timeout(
    const Duration(seconds: 5),
    onTimeout: () => <void>[],
  );

  await SmsSyncService.instance.initializeIfEnabled();

  runApp(
    const AppRestart(
      child: ProviderScope(
        child: ArthaApp(),
      ),
    ),
  );
}