import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Contract for all routing middlewares.
abstract class RouteMiddleware {
  /// Processes the navigation request.
  /// Returns a [String] path to redirect to, or [null] to continue to the next middleware.
  FutureOr<String?> call(BuildContext context, GoRouterState state);
}

/// Orchestrates an array of [RouteMiddleware] instances.
class MiddlewareHandler {
  final List<RouteMiddleware> middlewares;

  MiddlewareHandler(this.middlewares);

  /// Executes the middleware chain sequentially.
  /// Returns the first redirect path encountered, or [null] if all middlewares pass.
  FutureOr<String?> handle(BuildContext context, GoRouterState state) async {
    for (final middleware in middlewares) {
      final redirectPath = await middleware.call(context, state);
      if (redirectPath != null) {
        return redirectPath;
      }
    }
    return null;
  }
}
