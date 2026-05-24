import 'package:auto_injector/auto_injector.dart';
import 'package:siakad_web/core/di/base_module.dart';
import 'package:siakad_web/core/services/service_provider.dart';

import 'data/datasources/auth_local_data_source.dart';
import 'data/datasources/auth_remote_data_source.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'domain/repositories/auth_repository.dart';
import 'domain/usecases/auth_usecases.dart';

class AuthModule implements BaseModule {
  AuthModule() {
    // Inherit global services
    _i.addInjector(ServiceProvider.injector);

    // Data Sources
    _i.add<AuthLocalDataSource>(AuthLocalDataSourceImpl.new);
    _i.add<AuthRemoteDataSource>(AuthRemoteDataSourceImpl.new);

    // Repository
    _i.add<AuthRepository>(AuthRepositoryImpl.new);

    _i.commit();

    // Use Cases (Exported)
    _export.add<GetCachedUserUseCase>(() => GetCachedUserUseCase(_i.get()));
    _export.add<SignOutUseCase>(() => SignOutUseCase(_i.get()));
    _export.add<ListenAuthEventsUseCase>(
      () => ListenAuthEventsUseCase(_i.get()),
    );
    _export.add<AttemptLightweightAuthUseCase>(
      () => AttemptLightweightAuthUseCase(_i.get()),
    );
    _export.add<CacheAccessTokenUseCase>(
      () => CacheAccessTokenUseCase(_i.get()),
    );
    _export.add<IsEnrollmentCompletedUseCase>(
      () => IsEnrollmentCompletedUseCase(_i.get()),
    );
    _export.add<MarkEnrollmentCompletedUseCase>(
      () => MarkEnrollmentCompletedUseCase(_i.get()),
    );
    _export.add<ClearCacheUseCase>(() => ClearCacheUseCase(_i.get()));
    _export.add<GetWebButtonUseCase>(() => GetWebButtonUseCase(_i.get()));
    _export.add<AuthenticateWithBackendUseCase>(
      () => AuthenticateWithBackendUseCase(_i.get()),
    );
    _export.add<SubmitEnrollmentUseCase>(
      () => SubmitEnrollmentUseCase(_i.get()),
    );
    _export.add<GetCurrentUserUseCase>(
      () => GetCurrentUserUseCase(_i.get()),
    );

    _export.commit();
  }

  final AutoInjector _export = AutoInjector(tag: 'AuthModule');
  final AutoInjector _i = AutoInjector(tag: '_internal_AuthModule');

  @override
  T get<T>() => _export.get<T>();

  @override
  void dispose() {
    _i.dispose();
    _export.disposeRecursive();
    _export.dispose();
  }
}
