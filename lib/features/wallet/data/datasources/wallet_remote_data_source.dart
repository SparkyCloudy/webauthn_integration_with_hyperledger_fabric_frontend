import 'package:logger/logger.dart' show Logger;
import 'package:siakad_web/core/network/http_client.dart' show HttpClient;

import '../models/wallet_backup_request_model.dart'
    show WalletBackupRequestModel;

abstract class WalletRemoteDataSource {
  Future<void> backupWallet(WalletBackupRequestModel request);
}

class WalletRemoteDataSourceImpl implements WalletRemoteDataSource {
  final Logger _logger;
  final HttpClient _httpClient;

  WalletRemoteDataSourceImpl(this._logger, this._httpClient);

  @override
  Future<void> backupWallet(WalletBackupRequestModel request) async {
    _logger.i('Backing up wallet for credential: ${request.credentialId}');
    await _httpClient.post(
      '/wallet/backup',
      data: request.toJson(),
    );
  }
}
