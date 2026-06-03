import 'package:logger/logger.dart' show Logger;

import '../../../../core/network/http_client.dart' show HttpClient;
import '../models/passkey_summary_dto.dart' show PasskeySummaryDto;

abstract class PasskeyRemoteDataSource {
  Future<List<PasskeySummaryDto>> listPasskeys();
  Future<void> deletePasskey(String credentialId);
  Future<void> updatePasskeyLabel(String credentialId, String deviceLabel);
}

class PasskeyRemoteDataSourceImpl implements PasskeyRemoteDataSource {
  final Logger _logger;
  final HttpClient _httpClient;

  PasskeyRemoteDataSourceImpl(this._logger, this._httpClient);

  @override
  Future<List<PasskeySummaryDto>> listPasskeys() async {
    _logger.i('GET /me/passkeys');
    final response = await _httpClient.get('/me/passkeys');
    if (response is List) {
      return response
          .map((e) => PasskeySummaryDto.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (response is Map && response['items'] is List) {
      return (response['items'] as List)
          .map((e) => PasskeySummaryDto.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  @override
  Future<void> deletePasskey(String credentialId) async {
    _logger.i('DELETE /me/passkeys/$credentialId');
    await _httpClient.delete('/me/passkeys/$credentialId');
  }

  @override
  Future<void> updatePasskeyLabel(String credentialId, String deviceLabel) async {
    _logger.i('PUT /me/passkeys/$credentialId');
    await _httpClient.put(
      '/me/passkeys/$credentialId',
      data: {'device_label': deviceLabel},
    );
  }
}
