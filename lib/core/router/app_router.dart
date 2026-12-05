import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/presentation/pending_approval_screen.dart';
import '../../features/auth/presentation/suspended_screen.dart';
import '../../features/home/presentation/customer_home_screen.dart';
import '../../features/catalog/presentation/catalog_screen.dart';
import '../../features/catalog/presentation/material_detail_screen.dart';
import '../../features/estimate/presentation/estimate_screen.dart';
import '../../features/request/presentation/request_screen.dart';
import '../../features/pickups/presentation/pickups_screen.dart';
import '../../features/pickups/presentation/receipt_screen.dart';
import '../../features/booking/presentation/booking_detail_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/collector/presentation/collector_jobs_screen.dart';
import '../../features/collector/presentation/collector_job_detail_screen.dart';
import '../../features/collector/presentation/collector_active_jobs_screen.dart';
import '../../features/collector/presentation/collector_weigh_screen.dart';
import '../../features/collector/presentation/collector_earnings_screen.dart';
import 'routes.dart';

abstract final class AppRouter {
  static final router = GoRouter(initialLocation: AppRoutes.login, routes: [
    GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
    GoRoute(path: AppRoutes.signup, builder: (_, __) => const SignUpScreen()),
    GoRoute(
        path: AppRoutes.pending,
        builder: (_, __) => const PendingApprovalScreen()),
    GoRoute(
        path: AppRoutes.suspended, builder: (_, __) => const SuspendedScreen()),
    GoRoute(
        path: AppRoutes.customerHome,
        builder: (_, __) => const CustomerHomeScreen()),
    GoRoute(path: AppRoutes.catalog, builder: (_, __) => const CatalogScreen()),
    GoRoute(
        path: '${AppRoutes.catalog}/:materialId',
        builder: (_, s) =>
            MaterialDetailScreen(materialId: s.pathParameters['materialId']!)),
    GoRoute(
        path: AppRoutes.estimate, builder: (_, __) => const EstimateScreen()),
    GoRoute(
        path: AppRoutes.request,
        builder: (_, __) => const RequestPickupScreen()),
    GoRoute(path: AppRoutes.pickups, builder: (_, __) => const PickupsScreen()),
    GoRoute(
        path: '${AppRoutes.pickups}/:bookingId',
        builder: (_, s) =>
            BookingDetailScreen(bookingId: s.pathParameters['bookingId']!)),
    GoRoute(
        path: '${AppRoutes.pickups}/:bookingId/receipt',
        builder: (_, s) =>
            ReceiptScreen(bookingId: s.pathParameters['bookingId']!)),
    GoRoute(
        path: AppRoutes.customerProfile,
        builder: (_, __) => const ProfileScreen()),
    GoRoute(
        path: AppRoutes.collectorJobs,
        builder: (_, __) => const CollectorJobsScreen()),
    GoRoute(
        path: '${AppRoutes.collectorJobs}/:bookingId',
        builder: (_, s) => CollectorJobDetailScreen(
            bookingId: s.pathParameters['bookingId']!)),
    GoRoute(
        path: AppRoutes.collectorActive,
        builder: (_, __) => const CollectorActiveJobsScreen()),
    GoRoute(
        path: '${AppRoutes.collectorActive}/:bookingId',
        builder: (_, s) =>
            CollectorWeighScreen(bookingId: s.pathParameters['bookingId']!)),
    GoRoute(
        path: AppRoutes.collectorEarnings,
        builder: (_, __) => const CollectorEarningsScreen()),
    GoRoute(
        path: AppRoutes.collectorProfile,
        builder: (_, __) => const ProfileScreen())
  ]);
}
