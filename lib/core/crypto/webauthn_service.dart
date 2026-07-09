import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:logger/logger.dart' show Logger;

import 'package:flutter_dotenv/flutter_dotenv.dart' show dotenv;

import '../../features/auth/domain/entities/webauthn_failure.dart';
import 'webauthn_interop.dart' show WebAuthnInterop;

class WebAuthnService {
  final Logger _logger;
  final WebAuthnInterop _interop;

  WebAuthnService(this._logger) : _interop = const WebAuthnInterop() {
    try {
      final api = dotenv.env['API_BASE_URL'] ?? 'http://localhost:8080';
      _interop.setApiUrl(api);
    } catch (e) {
      _logger.w('Failed to set debug API URL: $e');
    }
  }

  bool isSupported() => _interop.isSupported();

  /// Returns the encoded RegistrationResponseJSON (Spring's PublicKeyCredential
  /// representation) ready to embed in the /webauthn/register payload.
  Future<Map<String, dynamic>> createCredential(
    Map<String, dynamic> creationOptions,
  ) async {
    if (!isSupported()) {
      throw const WebAuthnNotSupported('navigator.credentials unavailable');
    }
    final raw = await _interop.createCredential(jsonEncode(creationOptions));
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    if (decoded['ok'] == true) {
      return Map<String, dynamic>.from(decoded['credential'] as Map);
    }
    final errorName = decoded['errorName']?.toString() ?? 'Unknown';
    final errorMessage = decoded['errorMessage']?.toString() ?? '';
    _logger.w('WebAuthn create failed: $errorName — $errorMessage');
    throw mapDomExceptionToFailure(errorName, errorMessage, isRegister: true);
  }

  /// Returns the encoded AssertionResponseJSON ready to send to /login/webauthn.
  Future<Map<String, dynamic>> getCredential(
    Map<String, dynamic> requestOptions,
  ) async {
    if (!isSupported()) {
      throw const WebAuthnNotSupported('navigator.credentials unavailable');
    }
    final raw = await _interop.getCredential(jsonEncode(requestOptions));
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    if (decoded['ok'] == true) {
      return Map<String, dynamic>.from(decoded['credential'] as Map);
    }
    final errorName = decoded['errorName']?.toString() ?? 'Unknown';
    final errorMessage = decoded['errorMessage']?.toString() ?? '';
    _logger.w('WebAuthn get failed: $errorName — $errorMessage');
    throw mapDomExceptionToFailure(errorName, errorMessage, isRegister: false);
  }

  Future<Map<String, dynamic>> generateEnrollmentKeysAndCsr(String commonName) async {
    if (!isSupported()) {
      throw const WebAuthnNotSupported('navigator.credentials unavailable');
    }
    final raw = await _interop.generateEnrollmentKeysAndCsr(commonName);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    if (decoded['ok'] == true) {
      return decoded;
    }
    final errorName = decoded['errorName']?.toString() ?? 'Unknown';
    final errorMessage = decoded['errorMessage']?.toString() ?? '';
    _logger.w('Generate keys and CSR failed: $errorName — $errorMessage');
    throw mapDomExceptionToFailure(errorName, errorMessage, isRegister: true);
  }

  Future<Map<String, dynamic>> derivePrfKeyAndEncryptDek({
    required Map<String, dynamic> authOptions,
    required String dekHex,
  }) async {
    if (!isSupported()) {
      throw const WebAuthnNotSupported('navigator.credentials unavailable');
    }
    final paramsJson = jsonEncode({
      'authOptions': authOptions,
      'dekHex': dekHex,
    });
    final raw = await _interop.derivePrfKeyAndEncryptDek(paramsJson);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    if (decoded['ok'] == true) {
      return decoded;
    }
    final errorName = decoded['errorName']?.toString() ?? 'Unknown';
    final errorMessage = decoded['errorMessage']?.toString() ?? '';
    _logger.w('Derive PRF key and encrypt DEK failed: $errorName — $errorMessage');
    throw mapDomExceptionToFailure(errorName, errorMessage, isRegister: false);
  }

  Future<Map<String, dynamic>> decryptPrivateKey({
    required Map<String, dynamic> authOptions,
    required Map<String, dynamic> encryptedPrivateKey,
    required Map<String, dynamic> encryptedDek,
    required String webauthnCredentialId,
    String? enrollmentId,
  }) async {
    if (!isSupported()) {
      throw const WebAuthnNotSupported('navigator.credentials unavailable');
    }
    final paramsJson = jsonEncode({
      'authOptions': authOptions,
      'encryptedPrivateKey': encryptedPrivateKey,
      'encryptedDek': encryptedDek,
      'webauthnCredentialId': webauthnCredentialId,
      'enrollmentId': enrollmentId,
    });
    final raw = await _interop.decryptPrivateKey(paramsJson);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    if (decoded['ok'] == true) {
      return decoded;
    }
    final errorName = decoded['errorName']?.toString() ?? 'Unknown';
    final errorMessage = decoded['errorMessage']?.toString() ?? '';
    _logger.w('Decrypt private key failed: $errorName — $errorMessage');
    throw mapDomExceptionToFailure(errorName, errorMessage, isRegister: false);
  }

  Future<String> signData(String dataBase64) async {
    if (!isSupported()) {
      throw const WebAuthnNotSupported('navigator.credentials unavailable');
    }
    final raw = await _interop.signData(dataBase64);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    if (decoded['ok'] == true) {
      return decoded['signatureHex'] as String;
    }
    final errorName = decoded['errorName']?.toString() ?? 'Unknown';
    final errorMessage = decoded['errorMessage']?.toString() ?? '';
    _logger.w('Sign data failed: $errorName — $errorMessage');
    throw mapDomExceptionToFailure(errorName, errorMessage, isRegister: false);
  }

  Future<void> clearPrivateKey() async {
    if (!isSupported()) return;
    final raw = await _interop.clearPrivateKey();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    if (decoded['ok'] != true) {
      _logger.w('Clear private key failed: ${decoded['errorMessage']}');
    }
  }
}
