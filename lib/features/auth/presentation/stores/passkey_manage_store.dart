import 'package:flutter_triple/flutter_triple.dart' show Store;
import 'package:logger/logger.dart' show Logger;

import '../../domain/entities/passkey_summary.dart' show PasskeySummary;
import '../../domain/entities/webauthn_failure.dart';
import '../../domain/usecases/passkey_usecases.dart'
    show
        DeletePasskeyUseCase,
        IsPasskeySupportedUseCase,
        ListPasskeysUseCase,
        RegisterPasskeyUseCase,
        RenamePasskeyUseCase;

class PasskeyManageState {
  final List<PasskeySummary> items;
  final bool initialLoaded;

  const PasskeyManageState({this.items = const [], this.initialLoaded = false});

  PasskeyManageState copyWith({
    List<PasskeySummary>? items,
    bool? initialLoaded,
  }) => PasskeyManageState(
    items: items ?? this.items,
    initialLoaded: initialLoaded ?? this.initialLoaded,
  );
}

class PasskeyManageStore extends Store<PasskeyManageState> {
  final Logger _logger;
  final ListPasskeysUseCase _listUseCase;
  final DeletePasskeyUseCase _deleteUseCase;
  final RegisterPasskeyUseCase _registerUseCase;
  final IsPasskeySupportedUseCase _isSupported;
  final RenamePasskeyUseCase _renameUseCase;

  PasskeyManageStore(
    this._logger,
    this._listUseCase,
    this._deleteUseCase,
    this._registerUseCase,
    this._isSupported,
    this._renameUseCase,
  ) : super(const PasskeyManageState());

  bool get isSupported => _isSupported();

  Future<void> load() async {
    setLoading(true);
    try {
      final items = await _listUseCase();
      update(state.copyWith(items: items, initialLoaded: true));
    } catch (e) {
      _logger.e('Failed to load passkeys: $e');
      setError(Exception(e.toString()));
    } finally {
      setLoading(false);
    }
  }

  Future<bool> registerAnother(String label) async {
    if (!isSupported) {
      setError(const WebAuthnNotSupported('Browser unsupported'));
      return false;
    }
    setLoading(true);
    try {
      await _registerUseCase(label: label);
      await load();
      return true;
    } on WebAuthnFailure catch (e) {
      _logger.w('Add passkey failed: $e');
      setError(e);
      return false;
    } catch (e) {
      _logger.e('Add passkey unexpected error: $e');
      setError(WebAuthnUnknown(e.toString()));
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> delete(PasskeySummary item) async {
    if (state.items.length <= 1) {
      setError(
        Exception(
          'Cannot delete the only passkey. Register a new one first.',
        ),
      );
      return false;
    }
    setLoading(true);
    try {
      await _deleteUseCase(item.credentialId);
      final next = state.items
          .where((e) => e.credentialId != item.credentialId)
          .toList();
      update(state.copyWith(items: next));
      return true;
    } catch (e) {
      _logger.e('Delete passkey failed: $e');
      setError(Exception(e.toString()));
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> rename(PasskeySummary item, String newLabel) async {
    if (newLabel.trim().isEmpty) {
      setError(Exception('Label cannot be empty.'));
      return false;
    }
    setLoading(true);
    try {
      await _renameUseCase(item.credentialId, newLabel.trim());
      // Optimistic UI updates
      final next = state.items.map((e) {
        if (e.credentialId == item.credentialId) {
          return PasskeySummary(
            credentialId: e.credentialId,
            label: newLabel.trim(),
            createdAt: e.createdAt,
            lastUsedAt: e.lastUsedAt,
            isCurrent: e.isCurrent,
          );
        }
        return e;
      }).toList();
      update(state.copyWith(items: next));
      return true;
    } catch (e) {
      _logger.e('Rename passkey failed: $e');
      setError(Exception(e.toString()));
      return false;
    } finally {
      setLoading(false);
    }
  }
}
