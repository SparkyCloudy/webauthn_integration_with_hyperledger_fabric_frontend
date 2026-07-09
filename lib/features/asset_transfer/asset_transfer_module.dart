import 'package:auto_injector/auto_injector.dart';
import 'package:siakad_web/core/di/base_module.dart';
import 'package:siakad_web/core/services/service_provider.dart';
import 'package:siakad_web/features/fabric_transaction/fabric_transaction_module.dart' show FabricTransactionModule;

import 'data/repositories/asset_repository_impl.dart';
import 'domain/repositories/asset_repository.dart';
import 'domain/usecases/asset_usecases.dart';
import 'presentation/stores/asset_transfer_store.dart';

class AssetTransferModule implements BaseModule {
  final FabricTransactionModule _txModule = FabricTransactionModule();

  AssetTransferModule() {
    _i.addInjector(ServiceProvider.injector);

    _i.add<AssetRepository>(() => AssetRepositoryImpl(_txModule.get()));

    _i.commit();

    _export.add<GetAllAssetsUseCase>(() => GetAllAssetsUseCase(_i.get()));
    _export.add<InitLedgerUseCase>(() => InitLedgerUseCase(_i.get()));
    _export.add<CreateAssetUseCase>(() => CreateAssetUseCase(_i.get()));
    _export.add<TransferAssetUseCase>(() => TransferAssetUseCase(_i.get()));
    _export.add<DeleteAssetUseCase>(() => DeleteAssetUseCase(_i.get()));
    _export.add<AssetTransferStore>(
      () => AssetTransferStore(
        _export.get(),
        _export.get(),
        _export.get(),
        _export.get(),
        _export.get(),
      ),
    );

    _export.commit();
  }

  final AutoInjector _export = AutoInjector(tag: 'AssetTransferModule');
  final AutoInjector _i = AutoInjector(tag: '_internal_AssetTransferModule');

  @override
  T get<T>() => _export.get<T>();

  @override
  void dispose() {
    _i.dispose();
    _export.disposeRecursive();
    _export.dispose();
    _txModule.dispose();
  }
}
