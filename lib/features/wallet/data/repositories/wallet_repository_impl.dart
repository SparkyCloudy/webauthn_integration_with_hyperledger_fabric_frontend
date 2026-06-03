import '../../domain/entities/wallet_entity.dart' show WalletEntity;
import '../../domain/repositories/wallet_repository.dart';
import '../datasources/wallet_remote_data_source.dart';
import '../models/wallet_backup_request_model.dart';

class WalletRepositoryImpl implements WalletRepository {
  final WalletRemoteDataSource remoteDataSource;

  WalletRepositoryImpl(this.remoteDataSource);

  @override
  Future<void> backupWallet(WalletBackupRequestModel request) async {
    await remoteDataSource.backupWallet(request);
  }

  @override
  Future<WalletEntity?> getWallet() async {
    return remoteDataSource.getWallet();
  }
}
