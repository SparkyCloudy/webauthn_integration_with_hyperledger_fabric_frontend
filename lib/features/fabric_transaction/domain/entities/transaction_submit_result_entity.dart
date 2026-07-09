/// Result of delivering a signed transaction to the orderer (async submit).
/// Carries the chaincode payload plus the commit material the client must sign
/// to confirm the on-ledger commit status in a follow-up step.
class TransactionSubmitResultEntity {
  final String payload;
  final String unsignedCommitBase64;
  final String commitBytesForSigningBase64;
  final String transactionId;

  TransactionSubmitResultEntity({
    required this.payload,
    required this.unsignedCommitBase64,
    required this.commitBytesForSigningBase64,
    required this.transactionId,
  });
}
