import 'package:flutter_triple/flutter_triple.dart';
import '../../domain/entities/asset.dart';
import '../../domain/usecases/asset_usecases.dart';
import 'package:siakad_web/features/wallet/domain/entities/wallet_entity.dart' show WalletEntity;

class AssetTransferState {
  final List<Asset> assets;
  final String progressText;

  AssetTransferState({
    this.assets = const [],
    this.progressText = '',
  });

  AssetTransferState copyWith({
    List<Asset>? assets,
    String? progressText,
  }) {
    return AssetTransferState(
      assets: assets ?? this.assets,
      progressText: progressText ?? this.progressText,
    );
  }
}

class AssetTransferStore extends Store<AssetTransferState> {
  final GetAllAssetsUseCase _getAllAssetsUseCase;
  final InitLedgerUseCase _initLedgerUseCase;
  final CreateAssetUseCase _createAssetUseCase;
  final TransferAssetUseCase _transferAssetUseCase;
  final DeleteAssetUseCase _deleteAssetUseCase;

  AssetTransferStore(
    this._getAllAssetsUseCase,
    this._initLedgerUseCase,
    this._createAssetUseCase,
    this._transferAssetUseCase,
    this._deleteAssetUseCase,
  ) : super(AssetTransferState());

  Future<void> load({
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    setLoading(true);
    update(state.copyWith(progressText: 'Fetching ledger state...'));
    try {
      final list = await _getAllAssetsUseCase.call(
        wallet: wallet,
        authOptions: authOptions,
      );
      update(state.copyWith(assets: list, progressText: ''));
    } catch (e) {
      setError(Exception(e.toString()));
      update(state.copyWith(progressText: 'Failed to load: $e'));
    } finally {
      setLoading(false);
    }
  }

  Future<void> initLedger({
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    setLoading(true);
    update(state.copyWith(progressText: 'Initializing ledger...'));
    try {
      await _initLedgerUseCase.call(wallet: wallet, authOptions: authOptions);
      final list = await _getAllAssetsUseCase.call(wallet: wallet, authOptions: authOptions);
      update(state.copyWith(assets: list, progressText: ''));
    } catch (e) {
      setError(Exception(e.toString()));
      update(state.copyWith(progressText: 'Failed to initialize: $e'));
    } finally {
      setLoading(false);
    }
  }

  Future<void> create({
    required String id,
    required String color,
    required int size,
    required String owner,
    required int appraisedValue,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    setLoading(true);
    update(state.copyWith(progressText: 'Creating asset $id...'));
    try {
      await _createAssetUseCase.call(
        id: id,
        color: color,
        size: size,
        owner: owner,
        appraisedValue: appraisedValue,
        wallet: wallet,
        authOptions: authOptions,
      );
      final list = await _getAllAssetsUseCase.call(wallet: wallet, authOptions: authOptions);
      update(state.copyWith(assets: list, progressText: ''));
    } catch (e) {
      setError(Exception(e.toString()));
      update(state.copyWith(progressText: 'Failed to create asset: $e'));
    } finally {
      setLoading(false);
    }
  }

  Future<void> transfer({
    required String id,
    required String newOwner,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    setLoading(true);
    update(state.copyWith(progressText: 'Transferring asset $id to $newOwner...'));
    try {
      await _transferAssetUseCase.call(
        id: id,
        newOwner: newOwner,
        wallet: wallet,
        authOptions: authOptions,
      );
      final list = await _getAllAssetsUseCase.call(wallet: wallet, authOptions: authOptions);
      update(state.copyWith(assets: list, progressText: ''));
    } catch (e) {
      setError(Exception(e.toString()));
      update(state.copyWith(progressText: 'Failed to transfer asset: $e'));
    } finally {
      setLoading(false);
    }
  }

  Future<void> delete({
    required String id,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
  }) async {
    setLoading(true);
    update(state.copyWith(progressText: 'Deleting asset $id...'));
    try {
      await _deleteAssetUseCase.call(
        id: id,
        wallet: wallet,
        authOptions: authOptions,
      );
      final list = await _getAllAssetsUseCase.call(wallet: wallet, authOptions: authOptions);
      update(state.copyWith(assets: list, progressText: ''));
    } catch (e) {
      setError(Exception(e.toString()));
      update(state.copyWith(progressText: 'Failed to delete asset: $e'));
    } finally {
      setLoading(false);
    }
  }
}
