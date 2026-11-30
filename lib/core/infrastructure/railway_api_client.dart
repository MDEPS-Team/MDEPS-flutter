import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class RailwayApiException implements Exception {
  const RailwayApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Shared Railway transport. Authentication endpoints opt out explicitly;
/// every other request receives the locally persisted Bearer token.
class RailwayApiClient {
  RailwayApiClient({http.Client? client, this.preferences})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  static const baseUrl =
      'https://mdeps-back-end-production-1d49.up.railway.app/api/v1';
  static const accessTokenKey = 'access_token';

  final http.Client _client;
  final SharedPreferences? preferences;
  final bool _ownsClient;

  Future<http.Response> get(
    String path, {
    Map<String, Object?> query = const {},
    bool authenticated = true,
  }) => _send('GET', path, query: query, authenticated: authenticated);

  Future<http.Response> post(
    String path, {
    Object? body,
    bool authenticated = true,
  }) => _send('POST', path, body: body, authenticated: authenticated);

  Future<http.Response> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<http.Response> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<http.Response> delete(String path) => _send('DELETE', path);

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, Object?> query = const {},
    Object? body,
    bool authenticated = true,
  }) async {
    final normalized = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalized').replace(
      queryParameters: query.isEmpty
          ? null
          : {
              for (final entry in query.entries)
                if (entry.value != null) entry.key: '${entry.value}',
            },
    );
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };
    if (authenticated) {
      final prefs = preferences ?? await SharedPreferences.getInstance();
      final token = prefs.getString(accessTokenKey)?.trim();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);
    late final http.Response response;
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 20));
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const RailwayApiException(
        'The server took too long to respond. Check your connection.',
      );
    } on http.ClientException {
      throw const RailwayApiException(
        'Could not connect to Railway. Check your internet connection.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RailwayApiException(
        _errorMessage(response),
        statusCode: response.statusCode,
      );
    }
    return response;
  }

  static Map<String, dynamic> decodeObject(String body) {
    if (body.trim().isEmpty) return const {};
    final value = jsonDecode(body);
    if (value is Map<String, dynamic>) return value;
    return const {};
  }

  static List<Map<String, dynamic>> decodeList(String body) {
    if (body.trim().isEmpty) return const [];
    final value = jsonDecode(body);
    final Object? source = value is List
        ? value
        : value is Map<String, dynamic>
        ? value['items'] ?? value['content'] ?? value['data']
        : null;
    if (source is! List) return const [];
    return source.whereType<Map<String, dynamic>>().toList();
  }

  static String _errorMessage(http.Response response) {
    try {
      final json = decodeObject(response.body);
      for (final key in const ['detail', 'title', 'message', 'error']) {
        final value = json[key]?.toString().trim();
        if (value != null && value.isNotEmpty) return value;
      }
    } on Object {
      // Fall through to the stable HTTP message for non-JSON responses.
    }
    return 'Railway request failed (HTTP ${response.statusCode}).';
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}
