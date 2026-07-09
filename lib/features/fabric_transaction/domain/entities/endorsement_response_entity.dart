class EndorsementResponseEntity {
  final String unsignedTransactionBase64;
  final String transactionBytesForSigningBase64;
  final String digestHex;
  final String transactionId;

  EndorsementResponseEntity({
    required this.unsignedTransactionBase64,
    required this.transactionBytesForSigningBase64,
    required this.digestHex,
    required this.transactionId,
  });
}
