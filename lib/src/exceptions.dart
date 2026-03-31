/// Exception thrown by the Mainlayer SDK when an API error occurs.
class MainlayerException implements Exception {
  /// The HTTP status code returned by the API, if available.
  final int? statusCode;

  /// A machine-readable error code from the Mainlayer API (e.g. `not_found`,
  /// `unauthorized`, `payment_failed`).
  final String? errorCode;

  /// A human-readable description of the error.
  final String message;

  const MainlayerException({
    required this.message,
    this.statusCode,
    this.errorCode,
  });

  @override
  String toString() {
    final parts = <String>['MainlayerException: $message'];
    if (statusCode != null) parts.add('(HTTP $statusCode)');
    if (errorCode != null) parts.add('[code: $errorCode]');
    return parts.join(' ');
  }
}

/// Thrown when the provided API key is missing or invalid.
class MainlayerAuthException extends MainlayerException {
  const MainlayerAuthException({
    required super.message,
    super.statusCode,
    super.errorCode,
  });
}

/// Thrown when the requested resource is not found.
class MainlayerNotFoundException extends MainlayerException {
  const MainlayerNotFoundException({
    required super.message,
    super.statusCode,
    super.errorCode,
  });
}

/// Thrown when a payment attempt fails.
class MainlayerPaymentException extends MainlayerException {
  const MainlayerPaymentException({
    required super.message,
    super.statusCode,
    super.errorCode,
  });
}

/// Thrown when the caller exceeds the API rate limit.
class MainlayerRateLimitException extends MainlayerException {
  const MainlayerRateLimitException({
    required super.message,
    super.statusCode,
    super.errorCode,
  });
}

/// Thrown for unexpected network or serialisation errors.
class MainlayerNetworkException extends MainlayerException {
  const MainlayerNetworkException({
    required super.message,
    super.statusCode,
    super.errorCode,
  });
}
