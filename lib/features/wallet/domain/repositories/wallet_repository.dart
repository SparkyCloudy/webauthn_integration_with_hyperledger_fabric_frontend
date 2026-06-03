import '../../data/models/wallet_backup_request_model.dart';
import '../entities/wallet_entity.dart' show WalletEntity;

abstract class WalletRepository {
  Future<void> backupWallet(WalletBackupRequestModel request);
  Future<WalletEntity?> getWallet();
}
