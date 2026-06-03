import 'package:auto_injector/auto_injector.dart';
import 'package:siakad_web/core/crypto/webauthn_service.dart'
    show WebAuthnService;
import 'package:siakad_web/core/di/base_module.dart';
import 'package:siakad_web/core/services/service_provider.dart';

import 'data/datasources/auth_local_data_source.dart';
import 'data/datasources/auth_remote_data_source.dart';
import 'data/datasources/passkey_remote_data_source.dart';
import 'data/datasources/webauthn_remote_data_source.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'data/repositories/passkey_repository_impl.dart';
import 'data/repositories/webauthn_repository_impl.dart';
import 'domain/repositories/auth_repository.dart';
import 'domain/repositories/passkey_repository.dart';
import 'domain/repositories/webauthn_repository.dart';
import 'domain/usecases/auth_usecases.dart';
import 'domain/usecases/passkey_usecases.dart';
import 'presentation/stores/passkey_manage_store.dart' show PasskeyManageStore;
import 'presentation/stores/passkey_register_store.dart'
    show PasskeyRegisterStore;

class AuthModule implements BaseModule {
  AuthModule() {
    // Inherit global services
    _i.addInjector(ServiceProvider.injector);

    // Data Sources
    _i.add<AuthLocalDataSource>(AuthLocalDataSourceImpl.new);
    _i.add<AuthRemoteDataSource>(AuthRemoteDataSourceImpl.new);
    _i.add<WebAuthnRemoteDataSource>(WebAuthnRemoteDataSourceImpl.new);
    _i.add<PasskeyRemoteDataSource>(PasskeyRemoteDataSourceImpl.new);

    // WebAuthn service (browser-side ceremony wrapper)
    _i.add<WebAuthnService>(WebAuthnService.new);

    // Repositories
    _i.add<AuthRepository>(AuthRepositoryImpl.new);
    _i.add<WebAuthnRepository>(WebAuthnRepositoryImpl.new);
    _i.add<PasskeyRepository>(PasskeyRepositoryImpl.new);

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
    _export.add<GetCurrentUserUseCase>(() => GetCurrentUserUseCase(_i.get()));

    // Passkey use cases
    _export.add<IsPasskeySupportedUseCase>(
      () => IsPasskeySupportedUseCase(_i.get()),
    );
    _export.add<RegisterPasskeyUseCase>(() => RegisterPasskeyUseCase(_i.get()));
    _export.add<SignInWithPasskeyUseCase>(
      () => SignInWithPasskeyUseCase(_i.get()),
    );
    _export.add<ListPasskeysUseCase>(() => ListPasskeysUseCase(_i.get()));
    _export.add<DeletePasskeyUseCase>(() => DeletePasskeyUseCase(_i.get()));
    _export.add<RenamePasskeyUseCase>(() => RenamePasskeyUseCase(_i.get()));
    _export.add<GetWebAuthnAuthenticationOptionsUseCase>(
      () => GetWebAuthnAuthenticationOptionsUseCase(_i.get()),
    );
    _export.add<GenerateEnrollmentKeysUseCase>(
      () => GenerateEnrollmentKeysUseCase(_i.get()),
    );
    _export.add<DerivePrfKeyAndEncryptDekUseCase>(
      () => DerivePrfKeyAndEncryptDekUseCase(_i.get()),
    );

    // Passkey stores (created per-page, scoped to this module's lifetime)
    _export.add<PasskeyRegisterStore>(
      () => PasskeyRegisterStore(_i.get(), _export.get(), _export.get()),
    );
    _export.add<PasskeyManageStore>(
      () => PasskeyManageStore(
        _i.get(),
        _export.get(),
        _export.get(),
        _export.get(),
        _export.get(),
        _export.get(),
      ),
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
