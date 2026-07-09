import 'package:siakad_web/core/crypto/webauthn_service.dart' show WebAuthnService;
import 'package:siakad_web/features/wallet/domain/entities/wallet_entity.dart' show WalletEntity;
import '../entities/transaction_submit_response_entity.dart';
import '../repositories/fabric_transaction_repository.dart';

class OfflineSignAndSubmitUseCase {
  final FabricTransactionRepository _repository;
  final WebAuthnService _webAuthnService;

  OfflineSignAndSubmitUseCase(this._repository, this._webAuthnService);

  Future<TransactionSubmitResponseEntity> call({
    required String transactionName,
    required List<String> args,
    required WalletEntity wallet,
    required Map<String, dynamic> authOptions,
    void Function(String status)? onProgress,
  }) async {
    try {
      // Step 1: Prepare proposal
      onProgress?.call('Preparing proposal...');
      final proposalPrep = await _repository.prepareProposal(
        transactionName: transactionName,
        args: args,
      );

      // Step 2: Decrypt private key (biometric popup happens here)
      onProgress?.call('Decrypting private key (requires authentication)...');
      final encryptedPrivateKeyMap = {
        'ciphertext': wallet.encryptedPrivateKey?.ciphertext,
        'iv': wallet.encryptedPrivateKey?.iv,
        'tag': wallet.encryptedPrivateKey?.tag,
      };
      final encryptedDekMap = {
        'ciphertext': wallet.encryptedDek?.ciphertext,
        'iv': wallet.encryptedDek?.iv,
        'tag': wallet.encryptedDek?.tag,
      };

      await _webAuthnService.decryptPrivateKey(
        authOptions: authOptions,
        encryptedPrivateKey: encryptedPrivateKeyMap,
        encryptedDek: encryptedDekMap,
        webauthnCredentialId: wallet.webauthnCredentialId ?? '',
        enrollmentId: wallet.enrollmentId,
      );

      // Step 3: Sign the proposal using the inner proposal_bytes
      // (NOT the full ProposedTransaction wrapper — the peer verifies against these inner bytes)
      onProgress?.call('Signing proposal...');
      final proposalSignatureHex = await _webAuthnService.signData(
        proposalPrep.proposalBytesForSigningBase64,
      );

      // Step 4: Endorse proposal
      onProgress?.call('Endorsing proposal...');
      final endorsement = await _repository.endorseProposal(
        unsignedProposalBase64: proposalPrep.unsignedProposalBase64,
        signatureHex: proposalSignatureHex,
      );

      // Step 5: Sign the transaction using the inner Envelope.payload
      // (NOT the full PreparedTransaction wrapper)
      onProgress?.call('Signing transaction...');
      final transactionSignatureHex = await _webAuthnService.signData(
        endorsement.transactionBytesForSigningBase64,
      );

      // Step 6: Submit transaction to the orderer (async — returns the commit
      // material needed to confirm the on-ledger commit in the next step)
      onProgress?.call('Submitting transaction...');
      final submitResult = await _repository.submitTransaction(
        unsignedTransactionBase64: endorsement.unsignedTransactionBase64,
        signatureHex: transactionSignatureHex,
      );

      // Step 7: Sign the commit-status request (third offline signature —
      // Fabric's commit-status check is a separately signed gateway call)
      onProgress?.call('Signing commit confirmation...');
      final commitSignatureHex = await _webAuthnService.signData(
        submitResult.commitBytesForSigningBase64,
      );

      // Step 8: Confirm the on-ledger commit status (VALID/INVALID)
      onProgress?.call('Confirming commit...');
      final commitStatus = await _repository.confirmCommit(
        unsignedCommitBase64: submitResult.unsignedCommitBase64,
        signatureHex: commitSignatureHex,
      );

      onProgress?.call('Transaction completed successfully!');
      return TransactionSubmitResponseEntity(
        status: commitStatus.successful ? 'SUCCESS' : commitStatus.code,
        payload: submitResult.payload,
        transactionId: endorsement.transactionId,
      );
    } finally {
      // Clear key from memory in all cases
      await _webAuthnService.clearPrivateKey();
    }
  }
}
