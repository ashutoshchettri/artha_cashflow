import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:keep_screen_on/keep_screen_on.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode) {
    await KeepScreenOn.turnOn();
  }

  runApp(
    const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('Artha'),
        ),
      ),
    ),
  );
}