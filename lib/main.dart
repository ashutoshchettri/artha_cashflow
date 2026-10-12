import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keep_screen_on/keep_screen_on.dart';

import 'app/app_restart.dart';
import 'app/artha.dart';

void main() async {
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
}