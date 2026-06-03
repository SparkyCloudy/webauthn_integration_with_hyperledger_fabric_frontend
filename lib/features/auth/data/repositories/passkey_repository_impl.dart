import '../../domain/entities/passkey_summary.dart' show PasskeySummary;
import '../../domain/repositories/passkey_repository.dart'
    show PasskeyRepository;
import '../datasources/passkey_remote_data_source.dart'
    show PasskeyRemoteDataSource;

class PasskeyRepositoryImpl implements PasskeyRepository {
  final PasskeyRemoteDataSource _remote;

  PasskeyRepositoryImpl(this._remote);

  @override
  Future<List<PasskeySummary>> list() async {
    final dtos = await _remote.listPasskeys();
    return dtos.map((e) => e.toEntity()).toList();
  }

  @override
  Future<void> delete(String credentialId) =>
      _remote.deletePasskey(credentialId);

  @override
  Future<void> rename(String credentialId, String newLabel) =>
      _remote.updatePasskeyLabel(credentialId, newLabel);
}
