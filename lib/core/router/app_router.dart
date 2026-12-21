import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/pending_approval_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/presentation/suspended_screen.dart';
import '../../features/booking/presentation/booking_detail_screen.dart';
import '../../features/catalog/presentation/catalog_screen.dart';
import '../../features/catalog/presentation/material_detail_screen.dart';
import '../../features/collector/presentation/collector_active_jobs_screen.dart';
import '../../features/collector/presentation/collector_earnings_screen.dart';
import '../../features/collector/presentation/collector_job_detail_screen.dart';
import '../../features/collector/presentation/collector_jobs_screen.dart';
import '../../features/collector/presentation/collector_weigh_screen.dart';
import '../../features/estimate/presentation/estimate_screen.dart';
import '../../features/gallery/presentation/dev_gallery_screen.dart';
import '../../features/home/presentation/customer_home_screen.dart';
import '../../features/pickups/presentation/pickups_screen.dart';
import '../../features/pickups/presentation/receipt_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/request/presentation/request_screen.dart';
import '../../features/shell/presentation/collector_shell.dart';
import '../../features/shell/presentation/customer_shell.dart';
import '../../domain/inputs/booking_item_input.dart';
import '../di/providers.dart';
import '../error/app_failure.dart';
import '../widgets/widgets.dart';
import 'routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = RouterRefreshNotifier();
  ref.listen(authSessionProvider, (_, __) => refresh.notify());
  ref.listen(authControllerProvider, (_, __) => refresh.notify());
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.customerHome,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      return routeRedirect(
        isLoading: auth.isLoading,
        profile: auth.valueOrNull,
        path: state.matchedLocation,
      );
    },
    errorBuilder: (context, state) => PaperScaffold(
      child: ErrorState(
        failure: const AppFailure(
          code: 'ROUTE_NOT_FOUND',
          message: 'That page does not exist.',
          isRetryable: false,
        ),
        onRetry: () => context.go(AppRoutes.customerHome),
      ),
    ),
    routes: [
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(path: AppRoutes.signup, builder: (_, __) => const SignUpScreen()),
      GoRoute(
          path: AppRoutes.pending,
          builder: (_, __) => const PendingApprovalScreen()),
      GoRoute(
          path: AppRoutes.suspended,
          builder: (_, __) => const SuspendedScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) =>
            CustomerShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.customerHome,
                builder: (_, __) => const CustomerHomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.catalog,
                builder: (_, __) => const CatalogScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.pickups,
                builder: (_, __) => const PickupsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.customerProfile,
                builder: (_, __) => const ProfileScreen()),
          ]),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) =>
            CollectorShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.collectorJobs,
                builder: (_, __) => const CollectorJobsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.collectorActive,
                builder: (_, __) => const CollectorActiveJobsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.collectorEarnings,
                builder: (_, __) => const CollectorEarningsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: AppRoutes.collectorProfile,
                builder: (_, __) => const ProfileScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '${AppRoutes.catalog}/:materialId',
        builder: (_, state) => MaterialDetailScreen(
            materialId: state.pathParameters['materialId']!),
      ),
      GoRoute(
        path: AppRoutes.estimate,
        builder: (_, state) => EstimateScreen(
          initialItems: _initialItemsFrom(state.extra),
        ),
      ),
      GoRoute(
        path: AppRoutes.request,
        builder: (_, state) => RequestPickupScreen(
          initialItems: _initialItemsFrom(state.extra),
        ),
      ),
      GoRoute(
        path: '${AppRoutes.pickups}/:bookingId',
        builder: (_, state) =>
            BookingDetailScreen(bookingId: state.pathParameters['bookingId']!),
      ),
      GoRoute(
        path: '${AppRoutes.pickups}/:bookingId/receipt',
        builder: (_, state) =>
            ReceiptScreen(bookingId: state.pathParameters['bookingId']!),
      ),
      GoRoute(
        path: '${AppRoutes.collectorJobs}/:bookingId',
        builder: (_, state) => CollectorJobDetailScreen(
            bookingId: state.pathParameters['bookingId']!),
      ),
      GoRoute(
        path: '${AppRoutes.collectorActive}/:bookingId',
        builder: (_, state) =>
            CollectorWeighScreen(bookingId: state.pathParameters['bookingId']!),
      ),
      if (kDebugMode)
        GoRoute(
            path: AppRoutes.devGallery,
            builder: (_, __) => const DevGalleryScreen()),
    ],
  );
});

List<BookingItemInput>? _initialItemsFrom(Object? extra) =>
    extra is List<BookingItemInput> ? extra : null;

class RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}
