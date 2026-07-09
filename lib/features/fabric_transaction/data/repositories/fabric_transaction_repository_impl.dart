import '../../domain/entities/proposal_prep_response_entity.dart';
import '../../domain/entities/endorsement_response_entity.dart';
import '../../domain/entities/transaction_submit_result_entity.dart';
import '../../domain/entities/commit_status_entity.dart';
import '../../domain/repositories/fabric_transaction_repository.dart';
import '../datasources/fabric_transaction_remote_data_source.dart';
import '../models/proposal_prep_request.dart';
import '../models/endorsement_request.dart';
import '../models/transaction_submit_request.dart';
import '../models/commit_status_request.dart';

class FabricTransactionRepositoryImpl implements FabricTransactionRepository {
  final FabricTransactionRemoteDataSource remoteDataSource;

  FabricTransactionRepositoryImpl(this.remoteDataSource);

  @override
  Future<ProposalPrepResponseEntity> prepareProposal({
    required String transactionName,
    required List<String> args,
  }) async {
    return remoteDataSource.prepareProposal(
      ProposalPrepRequest(transactionName: transactionName, args: args),
    );
  }

  @override
  Future<EndorsementResponseEntity> endorseProposal({
    required String unsignedProposalBase64,
    required String signatureHex,
  }) async {
    return remoteDataSource.endorseProposal(
      EndorsementRequest(
        unsignedProposalBase64: unsignedProposalBase64,
        signatureHex: signatureHex,
      ),
    );
  }

  @override
  Future<TransactionSubmitResultEntity> submitTransaction({
    required String unsignedTransactionBase64,
    required String signatureHex,
  }) async {
    return remoteDataSource.submitTransaction(
      TransactionSubmitRequest(
        unsignedTransactionBase64: unsignedTransactionBase64,
        signatureHex: signatureHex,
      ),
    );
  }

  @override
  Future<CommitStatusEntity> confirmCommit({
    required String unsignedCommitBase64,
    required String signatureHex,
  }) async {
    return remoteDataSource.confirmCommit(
      CommitStatusRequest(
        unsignedCommitBase64: unsignedCommitBase64,
        signatureHex: signatureHex,
      ),
    );
  }
}
