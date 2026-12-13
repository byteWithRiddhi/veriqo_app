import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:veriqo_app/models/auth_models.dart';

/// Shared HTTP client wrapping Flask `/api/v1` JSON conventions,
/// Bearer token headers, timeouts, and structured error parsing.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 12),
  }) : _client = httpClient ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  Future<Map<String, dynamic>> get(
    String url, {
    String? accessToken,
  }) async {
    return _send(
      () => _client.get(
        Uri.parse(url),
        headers: _headers(accessToken: accessToken),
      ),
    );
  }

  Future<Map<String, dynamic>> post(
    String url, {
    Map<String, dynamic>? body,
    String? accessToken,
  }) async {
    return _send(
      () => _client.post(
        Uri.parse(url),
        headers: _headers(accessToken: accessToken, hasBody: true),
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
  }

  Future<Map<String, dynamic>> put(
    String url, {
    Map<String, dynamic>? body,
    String? accessToken,
  }) async {
    return _send(
      () => _client.put(
        Uri.parse(url),
        headers: _headers(accessToken: accessToken, hasBody: true),
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
  }

  Future<Map<String, dynamic>> delete(
    String url, {
    String? accessToken,
  }) async {
    return _send(
      () => _client.delete(
        Uri.parse(url),
        headers: _headers(accessToken: accessToken),
      ),
    );
  }

  Map<String, String> _headers({String? accessToken, bool hasBody = false}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (hasBody) {
      headers['Content-Type'] = 'application/json';
    }
    if (accessToken != null && accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }
    return headers;
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() requestFn,
  ) async {
    try {
      final response = await requestFn().timeout(timeout);
      final dynamic decoded = response.body.isNotEmpty
          ? jsonDecode(response.body)
          : <String, dynamic>{};

      if (decoded is! Map<String, dynamic>) {
        throw ApiException(
          code: 'INVALID_RESPONSE',
          message: 'Unexpected response format from server.',
          statusCode: response.statusCode,
        );
      }

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          decoded['success'] != false) {
        return decoded;
      }

      final errorObj = decoded['error'];
      if (errorObj is Map<String, dynamic>) {
        final rawDetails = errorObj['details'];
        throw ApiException(
          code: errorObj['code'] as String? ?? 'API_ERROR',
          message:
              errorObj['message'] as String? ??
              'Request failed (${response.statusCode}).',
          statusCode: response.statusCode,
          details: rawDetails is Map<String, dynamic>
              ? rawDetails
              : const {},
        );
      }

      throw ApiException(
        code: 'HTTP_${response.statusCode}',
        message: 'Server returned status ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        code: 'TIMEOUT',
        message:
            'Server took too long to respond. Verify your Flask server and Wi-Fi connection.',
      );
    } on SocketException {
      throw const ApiException(
        code: 'NETWORK_UNAVAILABLE',
        message:
            'Could not reach the Veriqo server. Check your LAN IP or use Offline Demo Mode.',
      );
    } on http.ClientException catch (e) {
      throw ApiException(
        code: 'NETWORK_UNAVAILABLE',
        message:
            'Network connection error (${e.message}). Check your server URL or use Offline Demo Mode.',
      );
    } on FormatException {
      throw const ApiException(
        code: 'INVALID_JSON',
        message: 'Server returned an unreadable response.',
      );
    }
  }
}
