import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/di/providers.dart';
import 'core/error/app_failure.dart';
import 'core/router/app_router.dart';
import 'core/router/routes.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/widgets.dart';
import 'features/auth/presentation/startup_gate.dart';

class SmartKabariApp extends ConsumerStatefulWidget {
  const SmartKabariApp({super.key});

  @override
  ConsumerState<SmartKabariApp> createState() => _SmartKabariAppState();
}

class _SmartKabariAppState extends ConsumerState<SmartKabariApp> {
  @override
  Widget build(BuildContext context) {
    // A password-recovery deep link exchanged by Supabase raises the recovery
    // flag and opens the set-new-password screen without a rebuild loop.
    ref.listen(passwordRecoveryEventsProvider, (_, __) {
      ref.read(passwordRecoveryActiveProvider.notifier).state = true;
      ref.read(appRouterProvider).go(AppRoutes.resetPassword);
    });

    final auth = ref.watch(authControllerProvider);
    final settings = ref.watch(settingsControllerProvider);
    final themeMode = themeModeFor(settings.themePreference);

    // Only the initial session/profile load blocks the router. Later loading
    // states (sign-in, sign-up, profile refresh) must keep the current screen
    // mounted so form input and mapped error messages survive.
    if (auth.isLoading && !auth.hasValue && !auth.hasError) {
      return MaterialApp(
        title: 'SmartKabari',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: const StartupGate(),
      );
    }

    if (auth.hasError && !auth.hasValue) {
      final error = auth.error;
      final failure = error is AppFailure
          ? error
          : const AppFailure(
              code: 'STARTUP',
              message: 'We could not load your account. Check your connection.',
              isRetryable: true,
            );
      return MaterialApp(
        title: 'SmartKabari',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: PaperScaffold(
          child: ErrorState(
            failure: failure,
            onRetry: () => ref.read(authControllerProvider.notifier).refresh(),
          ),
        ),
      );
    }

    return MaterialApp.router(
      title: 'SmartKabari',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
