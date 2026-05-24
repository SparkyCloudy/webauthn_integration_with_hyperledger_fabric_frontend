import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:siakad_web/core/services/service_provider.dart'
    show ServiceProvider;
import '../../../features/auth/presentation/stores/auth_store.dart'
    show AuthStore;
import '../route_middleware.dart';

class TryRestoreSession extends RouteMiddleware {
  @override
  FutureOr<String?> call(BuildContext context, GoRouterState state) {
    final authStore = ServiceProvider.injector.get<AuthStore>();

    // Since our SharedPreferences are initialized before runApp and
    // AuthStore loads synchronously, the session is already restored if it exists.
    final isLoggedIn = authStore.state.user != null;

    if (!isLoggedIn) {
      return '/auth';
    }
    return null;
  }
}
