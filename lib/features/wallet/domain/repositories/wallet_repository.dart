import '../../data/models/wallet_backup_request_model.dart';

abstract class WalletRepository {
  Future<void> backupWallet(WalletBackupRequestModel request);
}
