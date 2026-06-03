import 'package:logger/logger.dart' show Logger;
import 'package:siakad_web/core/network/http_client.dart' show HttpClient;
import 'package:siakad_web/core/network/http_client_exception.dart' show HttpClientException;

import '../models/wallet_backup_request_model.dart'
    show WalletBackupRequestModel;
import '../models/wallet_model.dart' show WalletModel;

abstract class WalletRemoteDataSource {
  Future<void> backupWallet(WalletBackupRequestModel request);
  Future<WalletModel?> getWallet();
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

  @override
  Future<WalletModel?> getWallet() async {
    _logger.i('Fetching Fabric wallet info');
    try {
      final response = await _httpClient.get('/fabric/wallet');
      if (response == null) return null;
      final map = Map<String, dynamic>.from(response);
      if (map.containsKey('data') && map['data'] != null) {
        return WalletModel.fromJson(Map<String, dynamic>.from(map['data']));
      }
      return WalletModel.fromJson(map);
    } on HttpClientException catch (e) {
      if (e.statusCode == 404) {
        _logger.w('Fabric wallet not found (404)');
        return null;
      }
      rethrow;
    }
  }
}
