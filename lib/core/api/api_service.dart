import 'dart:convert';

import 'package:http/http.dart' as http;
import '../config/app_config.dart';

/// Cliente HTTP base de la app móvil (T-09, T-14, T-15).
class ApiService {
  static String? defaultBearerToken;

  final http.Client client;
  final String? bearerToken;

  ApiService({http.Client? client, this.bearerToken})
      : client = client ?? http.Client();

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final base = Uri.parse('${AppConfig.apiBaseUrl}$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return base;
    }
    return base.replace(queryParameters: queryParameters);
  }

  Map<String, String> _mergeHeaders(Map<String, String>? headers) {
    final merged = <String, String>{...?headers};
    final token = bearerToken ?? defaultBearerToken;
    if (token != null && token.isNotEmpty) {
      merged.putIfAbsent('Authorization', () => 'Bearer $token');
    }
    return merged;
  }

  Future<http.Response> _request(
    String path, {
    String method = 'GET',
    Map<String, String>? headers,
    Map<String, String>? queryParameters,
    Object? body,
  }) async {
    final url = _buildUri(path, queryParameters);
    final effectiveHeaders = _mergeHeaders(headers);
    if (method.toUpperCase() == 'POST') {
      return client.post(
        url,
        headers: effectiveHeaders,
        body: body == null ? null : jsonEncode(body),
      );
    }
    if (method.toUpperCase() == 'PATCH') {
      return client.patch(
        url,
        headers: effectiveHeaders,
        body: body == null ? null : jsonEncode(body),
      );
    }
    if (method.toUpperCase() == 'DELETE') {
      return client.delete(url, headers: effectiveHeaders);
    }
    return client.get(url, headers: effectiveHeaders);
  }

  Future<List<dynamic>> getList(
    String path, {
    Map<String, String>? headers,
    Map<String, String>? queryParameters,
  }) async {
    final res = await _request(
      path,
      headers: headers,
      queryParameters: queryParameters,
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    throw Exception('Error ${res.statusCode}: ${res.body}');
  }

  Future<Map<String, dynamic>> getMap(
    String path, {
    Map<String, String>? headers,
    Map<String, String>? queryParameters,
  }) async {
    final res = await _request(
      path,
      headers: headers,
      queryParameters: queryParameters,
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw Exception('Error ${res.statusCode}: ${res.body}');
  }

  Future<String> post(
    String path,
    dynamic body, {
    Map<String, String> headers = const {},
  }) async {
    final effectiveHeaders = Map<String, String>.from(headers)
      ..addAll({'Content-Type': 'application/json'});
    final res = await _request(
      path,
      method: 'POST',
      headers: effectiveHeaders,
      body: body,
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return res.body;
    }
    throw Exception('Error ${res.statusCode}: ${res.body}');
  }

  Future<String> patch(
    String path,
    dynamic body, {
    Map<String, String> headers = const {},
  }) async {
    final effectiveHeaders = Map<String, String>.from(headers)
      ..addAll({'Content-Type': 'application/json'});
    final res = await _request(
      path,
      method: 'PATCH',
      headers: effectiveHeaders,
      body: body,
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return res.body;
    }
    throw Exception('Error ${res.statusCode}: ${res.body}');
  }

  Future<void> delete(
    String path, {
    Map<String, String>? headers,
  }) async {
    final res = await _request(path, method: 'DELETE', headers: headers);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return;
    }
    throw Exception('Error ${res.statusCode}: ${res.body}');
  }
}
