import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/app_settings.dart';
import 'package:smartkabari/domain/models/profile.dart';

Profile _profile(UserRole role, AccountStatus status) => Profile(
      id: 'user-1',
      fullName: 'Test User',
      phone: '03001234567',
      city: 'Islamabad',
      role: role,
      accountStatus: status,
    );

void main() {
  group('Profile.homeRoute', () {
    test('active customers go home and active collectors go to jobs', () {
      expect(_profile(UserRole.customer, AccountStatus.active).homeRoute,
          AppRoutes.customerHome);
      expect(_profile(UserRole.collector, AccountStatus.active).homeRoute,
          AppRoutes.collectorJobs);
    });

    test('pending and suspended accounts go to their gates', () {
      expect(_profile(UserRole.customer, AccountStatus.pending).homeRoute,
          AppRoutes.pending);
      expect(_profile(UserRole.collector, AccountStatus.suspended).homeRoute,
          AppRoutes.suspended);
    });
  });

  group('routeRedirect', () {
    test('waits while the session is loading', () {
      expect(
        routeRedirect(
            isLoading: true, profile: null, path: AppRoutes.customerHome),
        isNull,
      );
    });

    test('sends signed-out users to login except auth pages', () {
      expect(
        routeRedirect(
            isLoading: false, profile: null, path: AppRoutes.customerHome),
        AppRoutes.login,
      );
      expect(
        routeRedirect(isLoading: false, profile: null, path: AppRoutes.signup),
        isNull,
      );
      expect(
        routeRedirect(
            isLoading: false, profile: null, path: AppRoutes.verifyEmail),
        isNull,
      );
      expect(
        routeRedirect(
            isLoading: false, profile: null, path: AppRoutes.forgotPassword),
        isNull,
      );
      expect(
        routeRedirect(
            isLoading: false, profile: null, path: AppRoutes.resetPassword),
        AppRoutes.login,
      );
    });

    test('locks a recovery session on the reset-password page', () {
      final active = _profile(UserRole.customer, AccountStatus.active);
      expect(
        routeRedirect(
          isLoading: false,
          profile: active,
          path: AppRoutes.customerHome,
          recoveryActive: true,
        ),
        AppRoutes.resetPassword,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: active,
          path: AppRoutes.resetPassword,
          recoveryActive: true,
        ),
        isNull,
      );
    });

    test('hides the admin route from ordinary users and allows admins', () {
      final active = _profile(UserRole.customer, AccountStatus.active);
      expect(
        routeRedirect(
          isLoading: false,
          profile: active,
          path: AppRoutes.admin,
        ),
        AppRoutes.customerHome,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: active,
          path: AppRoutes.admin,
          adminLoading: true,
        ),
        isNull,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: active,
          path: AppRoutes.admin,
          isAdmin: true,
        ),
        isNull,
      );
    });

    test('moves signed-in users away from auth pages', () {
      expect(
        routeRedirect(
          isLoading: false,
          profile: _profile(UserRole.customer, AccountStatus.active),
          path: AppRoutes.login,
        ),
        AppRoutes.customerHome,
      );
    });

    test('locks pending and suspended accounts on their gates', () {
      final pending = _profile(UserRole.collector, AccountStatus.pending);
      final suspended = _profile(UserRole.collector, AccountStatus.suspended);

      expect(
        routeRedirect(
            isLoading: false, profile: pending, path: AppRoutes.customerHome),
        AppRoutes.pending,
      );
      expect(
        routeRedirect(
            isLoading: false, profile: pending, path: AppRoutes.pending),
        isNull,
      );
      expect(
        routeRedirect(
            isLoading: false,
            profile: suspended,
            path: AppRoutes.collectorJobs),
        AppRoutes.suspended,
      );
      expect(
        routeRedirect(
            isLoading: false, profile: suspended, path: AppRoutes.suspended),
        isNull,
      );
    });

    test('returns active users from the gates to their home', () {
      expect(
        routeRedirect(
          isLoading: false,
          profile: _profile(UserRole.customer, AccountStatus.active),
          path: AppRoutes.pending,
        ),
        AppRoutes.customerHome,
      );
    });

    test('sends signed-out first run to the welcome chooser', () {
      const firstRun = AppSettings();
      expect(
        routeRedirect(
          isLoading: false,
          profile: null,
          path: AppRoutes.customerHome,
          settings: firstRun,
        ),
        AppRoutes.welcome,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: null,
          path: AppRoutes.login,
          settings: firstRun,
        ),
        AppRoutes.welcome,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: null,
          path: AppRoutes.welcome,
          settings: firstRun,
        ),
        isNull,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: null,
          path: AppRoutes.walkthrough,
          settings: firstRun,
        ),
        isNull,
      );
    });

    test('keeps the pre-Phase-1 signed-out behaviour with fallback settings',
        () {
      expect(
        routeRedirect(
          isLoading: false,
          profile: null,
          path: AppRoutes.customerHome,
        ),
        AppRoutes.login,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: null,
          path: AppRoutes.help,
        ),
        isNull,
      );
    });

    test('signed-in users get a role walkthrough they have not seen yet', () {
      const customerFirstRun = AppSettings(welcomeSeen: true);
      const collectorFirstRun = AppSettings(welcomeSeen: true);
      final customer = _profile(UserRole.customer, AccountStatus.active);
      final collector = _profile(UserRole.collector, AccountStatus.active);

      expect(
        routeRedirect(
          isLoading: false,
          profile: customer,
          path: AppRoutes.customerHome,
          settings: customerFirstRun,
        ),
        AppRoutes.walkthroughFor(UserRole.customer),
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: customer,
          path: AppRoutes.walkthrough,
          settings: customerFirstRun,
        ),
        isNull,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: collector,
          path: AppRoutes.collectorJobs,
          settings: collectorFirstRun,
        ),
        AppRoutes.walkthroughFor(UserRole.collector),
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: collector,
          path: AppRoutes.walkthrough,
          settings: collectorFirstRun,
        ),
        isNull,
      );
      // The collector's seen flag does not skip the customer walkthrough.
      expect(
        routeRedirect(
          isLoading: false,
          profile: customer,
          path: AppRoutes.customerHome,
          settings: const AppSettings(collectorWalkthroughSeen: true),
        ),
        AppRoutes.walkthroughFor(UserRole.customer),
      );
    });

    test('seen walkthrough stays seen and leaves the route to home', () {
      final customer = _profile(UserRole.customer, AccountStatus.active);
      final collector = _profile(UserRole.collector, AccountStatus.active);
      const ready = AppSettings(
        welcomeSeen: true,
        customerWalkthroughSeen: true,
        collectorWalkthroughSeen: true,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: customer,
          path: AppRoutes.customerHome,
          settings: ready,
        ),
        isNull,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: customer,
          path: AppRoutes.walkthrough,
          settings: ready,
        ),
        AppRoutes.customerHome,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: collector,
          path: AppRoutes.walkthrough,
          settings: ready,
        ),
        AppRoutes.collectorJobs,
      );
    });

    test('pending and suspended gates still win over the walkthrough', () {
      final pending = _profile(UserRole.collector, AccountStatus.pending);
      expect(
        routeRedirect(
          isLoading: false,
          profile: pending,
          path: AppRoutes.collectorJobs,
          settings: const AppSettings(),
        ),
        AppRoutes.pending,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: pending,
          path: AppRoutes.pending,
          settings: const AppSettings(),
        ),
        isNull,
      );
    });

    test('keeps roles inside their own shell', () {
      expect(
        routeRedirect(
          isLoading: false,
          profile: _profile(UserRole.customer, AccountStatus.active),
          path: AppRoutes.collectorJobs,
        ),
        AppRoutes.customerHome,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: _profile(UserRole.collector, AccountStatus.active),
          path: AppRoutes.pickups,
        ),
        AppRoutes.collectorJobs,
      );
      expect(
        routeRedirect(
          isLoading: false,
          profile: _profile(UserRole.customer, AccountStatus.active),
          path: AppRoutes.pickups,
        ),
        isNull,
      );
    });
  });

  group('enums', () {
    test('booking status wires and labels round-trip', () {
      expect(BookingStatus.fromWire('in_progress'), BookingStatus.inProgress);
      expect(BookingStatus.inProgress.wire, 'in_progress');
      expect(BookingStatus.requested.label, 'Looking for a kabariwala');
      expect(BookingStatus.completed.label, 'Completed');
    });

    test('terminal flags mark completed and cancelled only', () {
      expect(BookingStatus.completed.isTerminal, isTrue);
      expect(BookingStatus.cancelled.isTerminal, isTrue);
      expect(BookingStatus.weighed.isTerminal, isFalse);
    });
  });
}
