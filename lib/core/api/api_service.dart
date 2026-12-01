import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class ApiService {
  final http.Client? client;
  ApiService({http.Client? client}) : client = client ?? http.Client();

  Future<http.Response> _request(String path, {Map<String, String>? headers}) async {
    final url = Uri.parse('${AppConfig.apiBaseUrl}$path');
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
    final effectiveHeaders = headers..addAll({'Content-Type': 'application/json'});
    final res = await _request(path, headers: effectiveHeaders, body: jsonEncode(body));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return res.body;
    }
    throw Exception('Error ${res.statusCode}: ${res.body}');
  }
}