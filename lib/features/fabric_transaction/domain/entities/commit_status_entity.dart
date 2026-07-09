/// On-ledger commit status of a transaction, returned after the client signs
/// and submits the commit-status request (the third offline signature).
class CommitStatusEntity {
  final bool successful;
  final String code; // Fabric TxValidationCode name, e.g. VALID, MVCC_READ_CONFLICT
  final int blockNumber;
  final String transactionId;

  CommitStatusEntity({
    required this.successful,
    required this.code,
    required this.blockNumber,
    required this.transactionId,
  });
}
