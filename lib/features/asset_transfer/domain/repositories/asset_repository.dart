import 'package:siakad_web/features/wallet/domain/entities/wallet_entity.dart' show WalletEntity;
import '../entities/asset.dart';

abstract class AssetRepository {
  Future<List<Asset>> getAllAssets({
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  });

  Future<void> initLedger({
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  });

  Future<void> createAsset({
    required String id,
    required String color,
    required int size,
    required String owner,
    required int appraisedValue,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  });

  Future<void> transferAsset({
    required String id,
    required String newOwner,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  });

  Future<void> deleteAsset({
    required String id,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  });
}
