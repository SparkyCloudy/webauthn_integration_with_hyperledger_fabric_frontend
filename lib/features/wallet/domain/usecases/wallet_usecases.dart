import '../../data/models/wallet_backup_request_model.dart';
import '../repositories/wallet_repository.dart';

class BackupWalletUseCase {
  final WalletRepository _repository;

  BackupWalletUseCase(this._repository);

  Future<void> call(WalletBackupRequestModel request) async {
    return _repository.backupWallet(request);
  }
}
