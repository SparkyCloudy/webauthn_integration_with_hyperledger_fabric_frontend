import 'dart:convert' show jsonDecode;
import 'package:siakad_web/features/wallet/domain/entities/wallet_entity.dart' show WalletEntity;
import 'package:siakad_web/features/fabric_transaction/domain/usecases/offline_sign_and_submit_usecase.dart'
    show OfflineSignAndSubmitUseCase;

import '../../domain/entities/asset.dart';
import '../../domain/repositories/asset_repository.dart';
import '../models/asset_model.dart';

class AssetRepositoryImpl implements AssetRepository {
  final OfflineSignAndSubmitUseCase _offlineSignAndSubmitUseCase;

  AssetRepositoryImpl(this._offlineSignAndSubmitUseCase);

  @override
  Future<List<Asset>> getAllAssets({
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    final response = await _offlineSignAndSubmitUseCase.call(
      transactionName: 'GetAllAssets',
      args: [],
      wallet: wallet,
      authOptions: authOptions,
    );

    final payloadStr = response.payload;
    if (payloadStr.isEmpty) return [];

    try {
      final decoded = jsonDecode(payloadStr);
      if (decoded is List) {
        return decoded
            .map((item) => AssetModel.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
      }
    } catch (_) {
      // Return empty list on parse error or if backend returns non-JSON status
    }
    return [];
  }

  @override
  Future<void> initLedger({
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    await _offlineSignAndSubmitUseCase.call(
      transactionName: 'InitLedger',
      args: [],
      wallet: wallet,
      authOptions: authOptions,
    );
  }

  @override
  Future<void> createAsset({
    required String id,
    required String color,
    required int size,
    required String owner,
    required int appraisedValue,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    await _offlineSignAndSubmitUseCase.call(
      transactionName: 'CreateAsset',
      args: [
        id,
        color,
        size.toString(),
        owner,
        appraisedValue.toString(),
      ],
      wallet: wallet,
      authOptions: authOptions,
    );
  }

  @override
  Future<void> transferAsset({
    required String id,
    required String newOwner,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    await _offlineSignAndSubmitUseCase.call(
      transactionName: 'TransferAsset',
      args: [id, newOwner],
      wallet: wallet,
      authOptions: authOptions,
    );
  }

  @override
  Future<void> deleteAsset({
    required String id,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    await _offlineSignAndSubmitUseCase.call(
      transactionName: 'DeleteAsset',
      args: [id],
      wallet: wallet,
      authOptions: authOptions,
    );
  }
}
