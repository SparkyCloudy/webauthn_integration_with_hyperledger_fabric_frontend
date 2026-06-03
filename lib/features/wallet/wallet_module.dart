import 'package:auto_injector/auto_injector.dart';
import 'package:siakad_web/core/di/base_module.dart';
import 'package:siakad_web/core/services/service_provider.dart';

import 'data/datasources/wallet_remote_data_source.dart';
import 'data/repositories/wallet_repository_impl.dart';
import 'domain/repositories/wallet_repository.dart';
import 'domain/usecases/wallet_usecases.dart';
import 'domain/usecases/get_wallet_usecase.dart';

class WalletModule implements BaseModule {
  WalletModule() {
    _i.addInjector(ServiceProvider.injector);

    _i.add<WalletRemoteDataSource>(WalletRemoteDataSourceImpl.new);
    _i.add<WalletRepository>(WalletRepositoryImpl.new);

    _i.commit();

    _export.add<BackupWalletUseCase>(() => BackupWalletUseCase(_i.get()));
    _export.add<GetWalletUseCase>(() => GetWalletUseCase(_i.get()));

    _export.commit();
  }

  final AutoInjector _export = AutoInjector(tag: 'WalletModule');
  final AutoInjector _i = AutoInjector(tag: '_internal_WalletModule');

  @override
  T get<T>() => _export.get<T>();

  @override
  void dispose() {
    _i.dispose();
    _export.disposeRecursive();
    _export.dispose();
  }
}
