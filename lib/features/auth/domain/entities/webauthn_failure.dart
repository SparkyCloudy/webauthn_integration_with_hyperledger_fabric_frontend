sealed class WebAuthnFailure implements Exception {
  final String messageId;
  final String developerMessage;
  final bool recoverable;

  const WebAuthnFailure({
    required this.messageId,
    required this.developerMessage,
    required this.recoverable,
  });

  @override
  String toString() => '$runtimeType($messageId): $developerMessage';
}

class WebAuthnNotSupported extends WebAuthnFailure {
  const WebAuthnNotSupported(String detail)
    : super(
        messageId: 'passkey.error.notSupported',
        developerMessage: detail,
        recoverable: false,
      );
}

class WebAuthnCancelled extends WebAuthnFailure {
  const WebAuthnCancelled(String detail)
    : super(
        messageId: 'passkey.error.cancelled',
        developerMessage: detail,
        recoverable: true,
      );
}

class WebAuthnAlreadyRegistered extends WebAuthnFailure {
  const WebAuthnAlreadyRegistered(String detail)
    : super(
        messageId: 'passkey.error.alreadyRegistered',
        developerMessage: detail,
        recoverable: true,
      );
}

class WebAuthnNoCredential extends WebAuthnFailure {
  const WebAuthnNoCredential(String detail)
    : super(
        messageId: 'passkey.error.noCredential',
        developerMessage: detail,
        recoverable: true,
      );
}

class WebAuthnSecurityError extends WebAuthnFailure {
  const WebAuthnSecurityError(String detail)
    : super(
        messageId: 'passkey.error.security',
        developerMessage: detail,
        recoverable: false,
      );
}

class WebAuthnChallengeExpired extends WebAuthnFailure {
  const WebAuthnChallengeExpired(String detail)
    : super(
        messageId: 'passkey.error.challengeExpired',
        developerMessage: detail,
        recoverable: true,
      );
}

class WebAuthnBackendRejected extends WebAuthnFailure {
  final int? statusCode;
  final List<dynamic>? backendErrors;
  const WebAuthnBackendRejected(
    String detail, {
    this.statusCode,
    this.backendErrors,
  }) : super(
         messageId: 'passkey.error.backendRejected',
         developerMessage: detail,
         recoverable: true,
       );
}

class WebAuthnNetwork extends WebAuthnFailure {
  const WebAuthnNetwork(String detail)
    : super(
        messageId: 'passkey.error.network',
        developerMessage: detail,
        recoverable: true,
      );
}

class WebAuthnUnknown extends WebAuthnFailure {
  const WebAuthnUnknown(String detail)
    : super(
        messageId: 'passkey.error.unknown',
        developerMessage: detail,
        recoverable: true,
      );
}

WebAuthnFailure mapDomExceptionToFailure(
  String errorName,
  String errorMessage, {
  bool isRegister = false,
}) {
  switch (errorName) {
    case 'NotAllowedError':
      if (isRegister) {
        return WebAuthnCancelled('User cancelled or timeout: $errorMessage');
      }
      return WebAuthnNoCredential(
        'No usable credential or cancelled: $errorMessage',
      );
    case 'InvalidStateError':
      return WebAuthnAlreadyRegistered(
        'Authenticator already registered: $errorMessage',
      );
    case 'SecurityError':
      return WebAuthnSecurityError('Security error: $errorMessage');
    case 'AbortError':
      return WebAuthnCancelled('Ceremony aborted: $errorMessage');
    case 'NotSupportedError':
      return WebAuthnNotSupported(
        'Operation not supported: $errorMessage',
      );
    case 'NoCredential':
      return WebAuthnNoCredential(errorMessage);
    default:
      return WebAuthnUnknown('$errorName: $errorMessage');
  }
}
