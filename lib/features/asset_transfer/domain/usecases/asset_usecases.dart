import 'package:siakad_web/features/wallet/domain/entities/wallet_entity.dart' show WalletEntity;
import '../entities/asset.dart';
import '../repositories/asset_repository.dart';

class GetAllAssetsUseCase {
  final AssetRepository _repository;
  GetAllAssetsUseCase(this._repository);

  Future<List<Asset>> call({
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) =>
      _repository.getAllAssets(wallet: wallet, authOptions: authOptions);
}

class InitLedgerUseCase {
  final AssetRepository _repository;
  InitLedgerUseCase(this._repository);

  Future<void> call({
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) =>
      _repository.initLedger(wallet: wallet, authOptions: authOptions);
}

class CreateAssetUseCase {
  final AssetRepository _repository;
  CreateAssetUseCase(this._repository);

  Future<void> call({
    required String id,
    required String color,
    required int size,
    required String owner,
    required int appraisedValue,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) =>
      _repository.createAsset(
        id: id,
        color: color,
        size: size,
        owner: owner,
        appraisedValue: appraisedValue,
        wallet: wallet,
        authOptions: authOptions,
      );
}

class TransferAssetUseCase {
  final AssetRepository _repository;
  TransferAssetUseCase(this._repository);

  Future<void> call({
    required String id,
    required String newOwner,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) =>
      _repository.transferAsset(
        id: id,
        newOwner: newOwner,
        wallet: wallet,
        authOptions: authOptions,
      );
}

class DeleteAssetUseCase {
  final AssetRepository _repository;
  DeleteAssetUseCase(this._repository);

  Future<void> call({
    required String id,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) =>
      _repository.deleteAsset(
        id: id,
        wallet: wallet,
        authOptions: authOptions,
      );
}
