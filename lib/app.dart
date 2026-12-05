import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/login_screen.dart';

class SmartKabariApp extends StatelessWidget {
  const SmartKabariApp({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp(
      title: 'SmartKabari',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const LoginScreen());
}
