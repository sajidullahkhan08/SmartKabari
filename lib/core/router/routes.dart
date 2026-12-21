import '../../domain/enums.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/profile.dart';

abstract final class AppRoutes {
  static const welcome = '/welcome',
      walkthrough = '/walkthrough',
      login = '/login',
      signup = '/signup',
      verifyEmail = '/verify-email',
      forgotPassword = '/forgot-password',
      resetPassword = '/reset-password',
      pending = '/pending',
      suspended = '/suspended',
      admin = '/admin',
      activity = '/activity',
      support = '/support',
      help = '/help',
      privacy = '/privacy',
      terms = '/terms';
  static const customerHome = '/customer/home',
      catalog = '/customer/catalog',
      estimate = '/customer/estimate',
      request = '/customer/request',
      pickups = '/customer/pickups',
      customerAddresses = '/customer/addresses',
      customerProfile = '/customer/profile';
  static const collectorJobs = '/collector/jobs',
      collectorActive = '/collector/active',
      collectorEarnings = '/collector/earnings',
      collectorProfile = '/collector/profile',
      devGallery = '/dev/gallery';
  static String materialDetail(String id) => '$catalog/$id';
  static String pickupDetail(String id) => '$pickups/$id';
  static String receipt(String id) => '${pickupDetail(id)}/receipt';
  static String collectorJobDetail(String id) => '$collectorJobs/$id';
  static String collectorWeigh(String id) => '$collectorActive/$id';
  static String walkthroughFor(UserRole role) =>
      '$walkthrough?role=${role == UserRole.collector ? 'collector' : 'customer'}';
}

extension ProfileHomeRoute on Profile {
  String get homeRoute => switch (accountStatus) {
        AccountStatus.pending => AppRoutes.pending,
        AccountStatus.suspended => AppRoutes.suspended,
        AccountStatus.active => role == UserRole.collector
            ? AppRoutes.collectorJobs
            : AppRoutes.customerHome,
      };
}

/// Pure routing gate so the redirect matrix is unit-testable.
///
/// Returns the location to redirect to, or `null` to stay on [path].
String? routeRedirect({
  required bool isLoading,
  required Profile? profile,
  required String path,
  bool recoveryActive = false,
  bool isAdmin = false,
  bool adminLoading = false,
  AppSettings settings = AppSettings.fallback,
}) {
  const signedOutAuthPages = {
    AppRoutes.login,
    AppRoutes.signup,
    AppRoutes.verifyEmail,
    AppRoutes.forgotPassword,
  };
  const signedInRedirectPages = {
    AppRoutes.forgotPassword,
    AppRoutes.resetPassword,
  };

  if (isLoading) return null;

  // A recovery session must not reach normal app screens until a new
  // password is chosen (or the user cancels back to sign-in).
  if (recoveryActive) {
    return path == AppRoutes.resetPassword ? null : AppRoutes.resetPassword;
  }

  if (profile == null) {
    if (path == AppRoutes.welcome || path == AppRoutes.walkthrough) return null;
    if (!settings.welcomeSeen) return AppRoutes.welcome;
    return signedOutAuthPages.contains(path) ||
            path == AppRoutes.help ||
            path == AppRoutes.privacy ||
            path == AppRoutes.terms
        ? null
        : AppRoutes.login;
  }
  if (profile.accountStatus == AccountStatus.pending) {
    return path == AppRoutes.pending ? null : AppRoutes.pending;
  }
  if (profile.accountStatus == AccountStatus.suspended) {
    return path == AppRoutes.suspended ? null : AppRoutes.suspended;
  }
  if (path == AppRoutes.welcome ||
      path == AppRoutes.pending ||
      path == AppRoutes.suspended ||
      signedOutAuthPages.contains(path) ||
      signedInRedirectPages.contains(path)) {
    return profile.homeRoute;
  }

  // First-run role-aware walkthrough, one per role.
  if (!settings.walkthroughSeenFor(profile.role == UserRole.collector)) {
    return path == AppRoutes.walkthrough
        ? null
        : AppRoutes.walkthroughFor(profile.role);
  }
  if (path == AppRoutes.walkthrough) return profile.homeRoute;

  // The admin console is an in-app route that never appears for ordinary
  // users. Server RPCs re-check public.is_admin() on every call.
  if (path == AppRoutes.admin || path.startsWith('${AppRoutes.admin}/')) {
    if (adminLoading) return null;
    return isAdmin ? null : profile.homeRoute;
  }

  final wantsCollector = path.startsWith('/collector');
  final wantsCustomer = path.startsWith('/customer');
  if (profile.role == UserRole.customer && wantsCollector) {
    return AppRoutes.customerHome;
  }
  if (profile.role == UserRole.collector && wantsCustomer) {
    return AppRoutes.collectorJobs;
  }
  return null;
}
