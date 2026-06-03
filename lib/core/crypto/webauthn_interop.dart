import 'dart:js_interop';

@JS('siakadWebAuthn.isSupported')
external bool _jsIsSupported();

@JS('siakadWebAuthn.create')
external JSPromise<JSString> _jsCreate(JSString optionsJsonString);

@JS('siakadWebAuthn.get')
external JSPromise<JSString> _jsGet(JSString optionsJsonString);

@JS('siakadWebAuthn.generateEnrollmentKeysAndCsr')
external JSPromise<JSString> _jsGenerateEnrollmentKeysAndCsr(JSString commonName);

@JS('siakadWebAuthn.derivePrfKeyAndEncryptDek')
external JSPromise<JSString> _jsDerivePrfKeyAndEncryptDek(JSString paramsJsonString);

class WebAuthnInterop {
  const WebAuthnInterop();

  bool isSupported() {
    try {
      return _jsIsSupported();
    } catch (_) {
      return false;
    }
  }

  Future<String> createCredential(String optionsJsonString) async {
    final result = await _jsCreate(optionsJsonString.toJS).toDart;
    return result.toDart;
  }

  Future<String> getCredential(String optionsJsonString) async {
    final result = await _jsGet(optionsJsonString.toJS).toDart;
    return result.toDart;
  }

  Future<String> generateEnrollmentKeysAndCsr(String commonName) async {
    final result = await _jsGenerateEnrollmentKeysAndCsr(commonName.toJS).toDart;
    return result.toDart;
  }

  Future<String> derivePrfKeyAndEncryptDek(String paramsJsonString) async {
    final result = await _jsDerivePrfKeyAndEncryptDek(paramsJsonString.toJS).toDart;
    return result.toDart;
  }
}
