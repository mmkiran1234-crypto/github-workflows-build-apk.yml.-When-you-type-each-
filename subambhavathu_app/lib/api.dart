import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';

class ApiResult {
  final bool success;
  final String message;
  ApiResult(this.success, this.message);
}

class Api {
  static Future<ApiResult> post(String file, Map<String, String> body) async {
    try {
      final r = await http
          .post(Uri.parse('${AppConfig.baseUrl}/$file'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(body))
          .timeout(const Duration(seconds: 25));
      final j = jsonDecode(r.body);
      return ApiResult(j['success'] == true, (j['message'] ?? '').toString());
    } catch (_) {
      return ApiResult(false,
          'Could not connect. Please check your internet or call us.');
    }
  }

  static Future<List<dynamic>> getList(String file, String key,
      [Map<String, String>? query]) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/$file')
        .replace(queryParameters: query);
    final r = await http.get(uri).timeout(const Duration(seconds: 25));
    final j = jsonDecode(r.body);
    if (j['success'] != true) throw Exception('failed');
    return (j[key] as List<dynamic>?) ?? [];
  }
}
