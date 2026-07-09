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

@JS('siakadWebAuthn.decryptPrivateKey')
external JSPromise<JSString> _jsDecryptPrivateKey(JSString paramsJsonString);

@JS('siakadWebAuthn.signData')
external JSPromise<JSString> _jsSignData(JSString dataBase64);

@JS('siakadWebAuthn.clearPrivateKey')
external JSPromise<JSString> _jsClearPrivateKey();

@JS('siakadWebAuthnDebug.setApiUrl')
external void _jsSetApiUrl(JSString apiUrl);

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

  Future<String> decryptPrivateKey(String paramsJsonString) async {
    final result = await _jsDecryptPrivateKey(paramsJsonString.toJS).toDart;
    return result.toDart;
  }

  Future<String> signData(String dataBase64) async {
    final result = await _jsSignData(dataBase64.toJS).toDart;
    return result.toDart;
  }

  Future<String> clearPrivateKey() async {
    final result = await _jsClearPrivateKey().toDart;
    return result.toDart;
  }

  void setApiUrl(String apiUrl) {
    try {
      _jsSetApiUrl(apiUrl.toJS);
    } catch (_) {
      // Ignore if debug helper not loaded
    }
  }
}
