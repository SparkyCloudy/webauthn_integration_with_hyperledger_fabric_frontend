import '../entities/proposal_prep_response_entity.dart';
import '../entities/endorsement_response_entity.dart';
import '../entities/transaction_submit_result_entity.dart';
import '../entities/commit_status_entity.dart';

abstract class FabricTransactionRepository {
  Future<ProposalPrepResponseEntity> prepareProposal({
    required String transactionName,
    required List<String> args,
  });

  Future<EndorsementResponseEntity> endorseProposal({
    required String unsignedProposalBase64,
    required String signatureHex,
  });

  Future<TransactionSubmitResultEntity> submitTransaction({
    required String unsignedTransactionBase64,
    required String signatureHex,
  });

  Future<CommitStatusEntity> confirmCommit({
    required String unsignedCommitBase64,
    required String signatureHex,
  });
}
