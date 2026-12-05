import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';

class SmartKabariApp extends StatelessWidget {
  const SmartKabariApp({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp.router(
      title: 'SmartKabari',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: AppRouter.router);
}
