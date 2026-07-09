class ProposalPrepResponseEntity {
  final String unsignedProposalBase64;
  final String proposalBytesForSigningBase64;
  final String digestHex;

  ProposalPrepResponseEntity({
    required this.unsignedProposalBase64,
    required this.proposalBytesForSigningBase64,
    required this.digestHex,
  });
}
