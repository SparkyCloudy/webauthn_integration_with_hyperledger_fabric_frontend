import 'package:go_router/go_router.dart';
import 'package:siakad_web/features/admin_user_management/presentation/admin_user_management_page.dart'
    show AdminUserManagementPage;
import 'package:siakad_web/features/auth/presentation/auth_page.dart';
import 'package:siakad_web/features/auth/presentation/security_portal_page.dart'
    show SecurityPortalPage;
import 'package:siakad_web/features/dashboard/presentation/pages/dashboard_page.dart';
import 'route_middleware.dart';
import 'middlewares/role_based_redirect.dart';
import 'middlewares/try_restore_session.dart';
import 'middlewares/role_access_guard.dart';
import 'package:siakad_web/features/asset_transfer/presentation/asset_transfer_page.dart'
    show AssetTransferPage;

final _unauthenticatedMiddleware = MiddlewareHandler([RoleBasedRedirect()]);

final _authenticatedMiddleware = MiddlewareHandler([
  TryRestoreSession(),
  RoleAccessGuard(),
]);

/// Centralized routing configuration using GoRouter.
final GoRouter appRouter = GoRouter(
  initialLocation: '/auth',
  routes: [
    ShellRoute(
      redirect: (context, state) =>
          _unauthenticatedMiddleware.handle(context, state),
      builder: (context, state, child) => child,
      routes: [
        GoRoute(
          path: '/auth',
          name: 'auth',
          builder: (context, state) => const AuthPage(),
        ),
      ],
    ),
    ShellRoute(
      redirect: (context, state) =>
          _authenticatedMiddleware.handle(context, state),
      builder: (context, state, child) => child,
      routes: [
        GoRoute(
          path: '/admin/user-management',
          name: 'admin_user_management',
          builder: (context, state) => const AdminUserManagementPage(),
        ),
        GoRoute(
          path: '/dashboard',
          name: 'dashboard',
          builder: (context, state) => const DashboardPage(),
        ),
        GoRoute(
          path: '/profile/security',
          name: 'security_portal',
          builder: (context, state) => const SecurityPortalPage(),
        ),
        GoRoute(
          path: '/assets',
          name: 'asset_transfer',
          builder: (context, state) => const AssetTransferPage(),
        ),
      ],
    ),
  ],
);
