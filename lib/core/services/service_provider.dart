import 'package:auto_injector/auto_injector.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logger/web.dart' show PrettyPrinter, Logger, Level;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:google_sign_in_web/google_sign_in_web.dart' as web;
import '../network/dio_http_client.dart' show DioHttpClient;
import '../network/http_client.dart' show HttpClient;

import 'package:siakad_web/features/auth/presentation/stores/auth_store.dart'
    show AuthStore;
import 'package:siakad_web/features/admin_user_management/presentation/stores/admin_user_management_store.dart'
    show AdminUserManagementStore;

// --- Main Service Provider ---
class ServiceProvider {
  static final AutoInjector injector = AutoInjector(tag: 'ServiceProvider');

  static Future<void> _setup() async {
    injector.addSingleton<DotEnv>(() => dotenv);
    await dotenv.load(fileName: ".env");

    injector.addSingleton<Logger>(
      () => Logger(
        printer: PrettyPrinter(
          colors: false,
          noBoxingByDefault: true,
          excludeBox: {Level.error: false},
        ),
      ),
    );
    injector.addSingleton<web.GoogleSignInPlugin>(
      () => GoogleSignInPlatform.instance as web.GoogleSignInPlugin,
    );
    injector.addInstance<SharedPreferencesWithCache>(
      await SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(),
      ),
    );
    injector.addSingleton<HttpClient>(
      () => DioHttpClient(injector.get(), injector.get()),
    );

    // Global Stores
    injector.addSingleton<AuthStore>(AuthStore.new);
    injector.addSingleton<AdminUserManagementStore>(
      AdminUserManagementStore.new,
    );

    injector.commit();
  }

  static Future<void> initialize() async {
    await _setup();
    await ServiceProvider.injector.get<web.GoogleSignInPlugin>().init(
      InitParameters(clientId: dotenv.env['GOOGLE_CLIENT_ID']!),
    );
  }
}
