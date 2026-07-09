import 'package:logger/logger.dart' show Logger;
import 'package:siakad_web/core/network/http_client.dart' show HttpClient;

import '../models/proposal_prep_request.dart' show ProposalPrepRequest;
import '../models/proposal_prep_response.dart' show ProposalPrepResponse;
import '../models/endorsement_request.dart' show EndorsementRequest;
import '../models/endorsement_response.dart' show EndorsementResponse;
import '../models/transaction_submit_request.dart' show TransactionSubmitRequest;
import '../models/transaction_submit_response.dart' show TransactionSubmitResponse;
import '../models/commit_status_request.dart' show CommitStatusRequest;
import '../models/commit_status_response.dart' show CommitStatusResponse;

abstract class FabricTransactionRemoteDataSource {
  Future<ProposalPrepResponse> prepareProposal(ProposalPrepRequest request);
  Future<EndorsementResponse> endorseProposal(EndorsementRequest request);
  Future<TransactionSubmitResponse> submitTransaction(TransactionSubmitRequest request);
  Future<CommitStatusResponse> confirmCommit(CommitStatusRequest request);
}

class FabricTransactionRemoteDataSourceImpl implements FabricTransactionRemoteDataSource {
  final Logger _logger;
  final HttpClient _httpClient;

  FabricTransactionRemoteDataSourceImpl(this._logger, this._httpClient);

  @override
  Future<ProposalPrepResponse> prepareProposal(ProposalPrepRequest request) async {
    _logger.i('Preparing Fabric transaction proposal for: ${request.transactionName}');
    final response = await _httpClient.post(
      '/fabric/transactions/prepare-proposal',
      data: request.toJson(),
    );
    final map = Map<String, dynamic>.from(response);
    if (map.containsKey('data') && map['data'] != null) {
      return ProposalPrepResponse.fromJson(Map<String, dynamic>.from(map['data']));
    }
    return ProposalPrepResponse.fromJson(map);
  }

  @override
  Future<EndorsementResponse> endorseProposal(EndorsementRequest request) async {
    _logger.i('Submitting Fabric transaction proposal for endorsement');
    final response = await _httpClient.post(
      '/fabric/transactions/endorse',
      data: request.toJson(),
    );
    final map = Map<String, dynamic>.from(response);
    if (map.containsKey('data') && map['data'] != null) {
      return EndorsementResponse.fromJson(Map<String, dynamic>.from(map['data']));
    }
    return EndorsementResponse.fromJson(map);
  }

  @override
  Future<TransactionSubmitResponse> submitTransaction(TransactionSubmitRequest request) async {
    _logger.i('Submitting signed Fabric transaction to orderer');
    final response = await _httpClient.post(
      '/fabric/transactions/submit',
      data: request.toJson(),
    );
    final map = Map<String, dynamic>.from(response);
    if (map.containsKey('data') && map['data'] != null) {
      return TransactionSubmitResponse.fromJson(Map<String, dynamic>.from(map['data']));
    }
    return TransactionSubmitResponse.fromJson(map);
  }

  @override
  Future<CommitStatusResponse> confirmCommit(CommitStatusRequest request) async {
    _logger.i('Confirming Fabric transaction commit status');
    final response = await _httpClient.post(
      '/fabric/transactions/commit-status',
      data: request.toJson(),
    );
    final map = Map<String, dynamic>.from(response);
    if (map.containsKey('data') && map['data'] != null) {
      return CommitStatusResponse.fromJson(Map<String, dynamic>.from(map['data']));
    }
    return CommitStatusResponse.fromJson(map);
  }
}
