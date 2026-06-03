import '../../domain/entities/wallet_entity.dart';
import '../../domain/repositories/wallet_repository.dart';

class GetWalletUseCase {
  final WalletRepository _repository;
  GetWalletUseCase(this._repository);

  Future<WalletEntity?> call() => _repository.getWallet();
}
