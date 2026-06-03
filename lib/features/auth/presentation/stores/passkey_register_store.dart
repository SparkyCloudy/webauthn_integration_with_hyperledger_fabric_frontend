import 'package:flutter_triple/flutter_triple.dart' show Store;
import 'package:logger/logger.dart' show Logger;

import '../../domain/entities/webauthn_failure.dart';
import '../../domain/usecases/passkey_usecases.dart'
    show IsPasskeySupportedUseCase, RegisterPasskeyUseCase;

class PasskeyRegisterState {
  final bool completed;
  final int attempts;

  const PasskeyRegisterState({this.completed = false, this.attempts = 0});

  PasskeyRegisterState copyWith({bool? completed, int? attempts}) =>
      PasskeyRegisterState(
        completed: completed ?? this.completed,
        attempts: attempts ?? this.attempts,
      );
}

class PasskeyRegisterStore extends Store<PasskeyRegisterState> {
  static const _maxAttempts = 3;

  final Logger _logger;
  final RegisterPasskeyUseCase _register;
  final IsPasskeySupportedUseCase _isSupported;

  PasskeyRegisterStore(this._logger, this._register, this._isSupported)
    : super(const PasskeyRegisterState());

  bool get isSupported => _isSupported();
  int get maxAttempts => _maxAttempts;
  int get remaining => _maxAttempts - state.attempts;

  Future<bool> register({required String label}) async {
    if (!isSupported) {
      setError(const WebAuthnNotSupported('Browser unsupported'));
      return false;
    }
    if (state.attempts >= _maxAttempts) {
      setError(
        const WebAuthnBackendRejected('Max attempts reached for this session'),
      );
      return false;
    }

    setLoading(true);
    try {
      await _register(label: label);
      update(state.copyWith(completed: true));
      _logger.i('Passkey registration succeeded');
      return true;
    } on WebAuthnFailure catch (e) {
      _logger.w('Passkey registration failed: $e');
      update(state.copyWith(attempts: state.attempts + 1));
      setError(e);
      return false;
    } catch (e) {
      _logger.e('Unexpected passkey registration error: $e');
      update(state.copyWith(attempts: state.attempts + 1));
      setError(WebAuthnUnknown(e.toString()));
      return false;
    } finally {
      setLoading(false);
    }
  }

  void reset() => update(const PasskeyRegisterState());
}
