import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'home_shell.dart';

class ArthaApp extends StatelessWidget {
  const ArthaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Artha',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const HomeShell(),
    );
  }
}