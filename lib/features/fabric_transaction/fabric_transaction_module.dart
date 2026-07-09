import 'package:auto_injector/auto_injector.dart';
import 'package:siakad_web/core/crypto/webauthn_service.dart' show WebAuthnService;
import 'package:siakad_web/core/di/base_module.dart';
import 'package:siakad_web/core/services/service_provider.dart';

import 'data/datasources/fabric_transaction_remote_data_source.dart';
import 'data/repositories/fabric_transaction_repository_impl.dart';
import 'domain/repositories/fabric_transaction_repository.dart';
import 'domain/usecases/offline_sign_and_submit_usecase.dart';
import 'presentation/stores/fabric_transaction_store.dart';

class FabricTransactionModule implements BaseModule {
  FabricTransactionModule() {
    _i.addInjector(ServiceProvider.injector);

    _i.add<WebAuthnService>(WebAuthnService.new);
    _i.add<FabricTransactionRemoteDataSource>(FabricTransactionRemoteDataSourceImpl.new);
    _i.add<FabricTransactionRepository>(FabricTransactionRepositoryImpl.new);

    _i.commit();

    _export.add<OfflineSignAndSubmitUseCase>(
      () => OfflineSignAndSubmitUseCase(_i.get(), _i.get()),
    );
    _export.add<FabricTransactionStore>(
      () => FabricTransactionStore(_i.get(), _export.get()),
    );

    _export.commit();
  }

  final AutoInjector _export = AutoInjector(tag: 'FabricTransactionModule');
  final AutoInjector _i = AutoInjector(tag: '_internal_FabricTransactionModule');

  @override
  T get<T>() => _export.get<T>();

  @override
  void dispose() {
    _i.dispose();
    _export.disposeRecursive();
    _export.dispose();
  }
}
