import 'dart:convert';

import 'package:http/http.dart' as http;

import 'exceptions.dart';

/// Internal HTTP wrapper that injects authentication headers and handles
/// common error responses from the Mainlayer API.
class MainlayerHttpClient {
  static const String _baseUrl = 'https://api.mainlayer.xyz';
  static const Duration _defaultTimeout = Duration(seconds: 30);

  final String _apiKey;
  final http.Client _inner;

  MainlayerHttpClient({
    required String apiKey,
    http.Client? client,
  })  : _apiKey = apiKey,
        _inner = client ?? http.Client();

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'User-Agent': 'mainlayer-dart/0.1.0',
      };

  Uri _uri(String path, [Map<String, String?>? queryParams]) {
    final filtered = <String, String>{};
    queryParams?.forEach((k, v) {
      if (v != null) filtered[k] = v;
    });
    return Uri.parse('$_baseUrl$path').replace(
      queryParameters: filtered.isEmpty ? null : filtered,
    );
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String?>? queryParams,
  }) async {
    final response = await _inner
        .get(_uri(path, queryParams), headers: _headers)
        .timeout(_defaultTimeout);
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _inner
        .post(
          _uri(path),
          headers: _headers,
          body: jsonEncode(body),
        )
        .timeout(_defaultTimeout);
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _inner
        .put(
          _uri(path),
          headers: _headers,
          body: jsonEncode(body),
        )
        .timeout(_defaultTimeout);
    return _handleResponse(response);
  }

  Future<void> delete(String path) async {
    final response = await _inner
        .delete(_uri(path), headers: _headers)
        .timeout(_defaultTimeout);
    _handleResponseVoid(response);
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    final statusCode = response.statusCode;

    if (statusCode >= 200 && statusCode < 300) {
      if (response.body.isEmpty) return {};
      try {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        throw MainlayerException(
          message: 'Failed to parse API response.',
          statusCode: statusCode,
        );
      }
    }

    _throwForStatus(statusCode, response.body);
  }

  void _handleResponseVoid(http.Response response) {
    final statusCode = response.statusCode;
    if (statusCode >= 200 && statusCode < 300) return;
    _throwForStatus(statusCode, response.body);
  }

  Never _throwForStatus(int statusCode, String body) {
    String message = 'An unexpected error occurred.';
    String? errorCode;

    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      message = json['message'] as String? ??
          json['error'] as String? ??
          message;
      errorCode = json['code'] as String? ?? json['error_code'] as String?;
    } catch (_) {
      // Use default message if body is not valid JSON.
    }

    switch (statusCode) {
      case 401:
      case 403:
        throw MainlayerAuthException(
          message: message,
          statusCode: statusCode,
          errorCode: errorCode,
        );
      case 404:
        throw MainlayerNotFoundException(
          message: message,
          statusCode: statusCode,
          errorCode: errorCode,
        );
      case 402:
        throw MainlayerPaymentException(
          message: message,
          statusCode: statusCode,
          errorCode: errorCode,
        );
      case 429:
        throw MainlayerRateLimitException(
          message: message,
          statusCode: statusCode,
          errorCode: errorCode,
        );
      default:
        throw MainlayerException(
          message: message,
          statusCode: statusCode,
          errorCode: errorCode,
        );
    }
  }

  /// Releases the underlying HTTP client.
  void close() => _inner.close();
}
