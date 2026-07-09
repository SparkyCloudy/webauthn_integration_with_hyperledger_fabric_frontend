class TransactionSubmitResponseEntity {
  final String status;
  final String payload;
  final String? transactionId;

  TransactionSubmitResponseEntity({
    required this.status,
    required this.payload,
    this.transactionId,
  });
}
