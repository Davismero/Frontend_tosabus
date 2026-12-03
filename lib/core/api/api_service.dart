import 'dart:convert';

import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class ApiService {
  final http.Client? client;
  ApiService({http.Client? client}) : client = client ?? http.Client();

  Future<http.Response> _request(
    String path, {
    String method = 'GET',
    Map<String, String>? headers,
    Object? body,
  }) async {
    final url = Uri.parse('${AppConfig.apiBaseUrl}$path');
    if (method.toUpperCase() == 'POST') {
      return client!.post(
        url,
        headers: headers,
        body: body == null ? null : jsonEncode(body),
      );
    }
    return client!.get(url, headers: headers ?? {});
  }

  Future<List<dynamic>> getList(String path, {Map<String, String>? headers}) async {
    final res = await _request(path, headers: headers);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    throw Exception('Error ${res.statusCode}: ${res.body}');
  }

  Future<String> post(String path, dynamic body,
      {Map<String, String> headers = const {}}) async {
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
}
