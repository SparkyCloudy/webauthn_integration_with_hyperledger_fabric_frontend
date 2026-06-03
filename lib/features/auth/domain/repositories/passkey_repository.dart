import '../entities/passkey_summary.dart' show PasskeySummary;

abstract class PasskeyRepository {
  Future<List<PasskeySummary>> list();
  Future<void> delete(String credentialId);
  Future<void> rename(String credentialId, String newLabel);
}
