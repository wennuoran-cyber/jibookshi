import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// json-server 선택 동기화 전용 REST 클라이언트.
/// 모든 요청은 짧은 타임아웃을 가지며, 실패해도 호출측(Provider)에서 조용히 무시한다.
class ApiService {
  static const Duration _timeout = Duration(seconds: 3);

  static String get baseUrl {
    const envBase = String.fromEnvironment('API_BASE');
    if (envBase.isNotEmpty) return envBase;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static const Map<String, String> _json = {'Content-Type': 'application/json'};

  Future<List<Map<String, dynamic>>> list(String resource) async {
    final res = await http.get(Uri.parse('$baseUrl/$resource')).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('GET $resource ${res.statusCode}');
    final List data = jsonDecode(utf8.decode(res.bodyBytes));
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> create(String resource, Map<String, dynamic> body) async {
    final res = await http
        .post(Uri.parse('$baseUrl/$resource'), headers: _json, body: jsonEncode(body))
        .timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('POST $resource ${res.statusCode}');
    }
  }

  Future<void> update(String resource, Object id, Map<String, dynamic> body) async {
    final res = await http
        .put(Uri.parse('$baseUrl/$resource/$id'), headers: _json, body: jsonEncode(body))
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception('PUT $resource/$id ${res.statusCode}');
  }

  Future<void> remove(String resource, Object id) async {
    await http.delete(Uri.parse('$baseUrl/$resource/$id')).timeout(_timeout);
  }
}
