import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:siakad_web/core/services/service_provider.dart'
    show ServiceProvider;
import 'package:siakad_web/features/auth/presentation/stores/auth_store.dart'
    show AuthStore;
import '../route_middleware.dart';

class RoleBasedRedirect extends RouteMiddleware {
  @override
  FutureOr<String?> call(BuildContext context, GoRouterState state) {
    final authStore = ServiceProvider.injector.get<AuthStore>();
    final user = authStore.state.user;

    if (user != null) {
      if (!user.isEnrollmentCompleted) {
        return '/enrollment';
      }
      return '/dashboard';
    }
    return null;
  }
}
