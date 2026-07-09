import 'package:flutter_triple/flutter_triple.dart';
import 'package:logger/logger.dart' show Logger;
import 'package:siakad_web/core/network/http_client_exception.dart' show HttpClientException;
import 'package:siakad_web/features/wallet/domain/entities/wallet_entity.dart' show WalletEntity;
import '../../domain/entities/transaction_submit_response_entity.dart';
import '../../domain/usecases/offline_sign_and_submit_usecase.dart';

class FabricTxHistoryItem {
  final String txId;
  final String transactionName;
  final DateTime timestamp;
  final String status;
  final String payload;

  FabricTxHistoryItem({
    required this.txId,
    required this.transactionName,
    required this.timestamp,
    required this.status,
    required this.payload,
  });
}

class FabricTransactionState {
  final String progressText;
  final TransactionSubmitResponseEntity? lastResponse;
  final List<FabricTxHistoryItem> history;

  FabricTransactionState({
    this.progressText = '',
    this.lastResponse,
    this.history = const [],
  });

  FabricTransactionState copyWith({
    String? progressText,
    TransactionSubmitResponseEntity? lastResponse,
    List<FabricTxHistoryItem>? history,
    bool clearLastResponse = false,
  }) {
    return FabricTransactionState(
      progressText: progressText ?? this.progressText,
      lastResponse: clearLastResponse ? null : (lastResponse ?? this.lastResponse),
      history: history ?? this.history,
    );
  }
}

class FabricTransactionStore extends Store<FabricTransactionState> {
  final Logger _logger;
  final OfflineSignAndSubmitUseCase _offlineSignAndSubmitUseCase;

  FabricTransactionStore(this._logger, this._offlineSignAndSubmitUseCase)
      : super(FabricTransactionState());

  Future<void> submit({
    required String transactionName,
    required List<String> args,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    setLoading(true);
    update(state.copyWith(progressText: 'Initializing...', clearLastResponse: true));

    try {
      final response = await _offlineSignAndSubmitUseCase.call(
        transactionName: transactionName,
        args: args,
        wallet: wallet,
        authOptions: authOptions,
        onProgress: (progress) {
          _logger.i('Fabric Tx progress: $progress');
          update(state.copyWith(progressText: progress));
        },
      );

      final newHistoryItem = FabricTxHistoryItem(
        txId: response.transactionId ?? 'TX-${DateTime.now().millisecondsSinceEpoch}',
        transactionName: transactionName,
        timestamp: DateTime.now(),
        status: response.status,
        payload: response.payload,
      );

      update(
        state.copyWith(
          lastResponse: response,
          history: [newHistoryItem, ...state.history],
        ),
      );
    } catch (e) {
      // Surface the chaincode/backend message cleanly (e.g. "Asset asset1 does
      // not exist") instead of the wrapped exception's toString().
      final message = e is HttpClientException ? e.message : e.toString();
      _logger.e('Fabric Tx failed: $message');
      setError(Exception(message));
      update(state.copyWith(progressText: 'Failed: $message'));
    } finally {
      setLoading(false);
    }
  }
}
