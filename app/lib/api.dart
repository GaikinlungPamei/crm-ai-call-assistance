import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Talks to the FastAPI backend. Keeps the server address and login token on the phone.
class Api {
  Api._();
  static final Api instance = Api._();

  /// Emulator reaches the PC at 10.0.2.2. A real phone needs the PC's Wi-Fi IP.
  static const defaultServer = 'http://10.0.2.2:8000';

  String server = defaultServer;
  String? token;
  String? email;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    server = p.getString('server') ?? defaultServer;
    token = p.getString('token');
    email = p.getString('email');
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('server', server);
    if (token != null) {
      await p.setString('token', token!);
      await p.setString('email', email ?? '');
    } else {
      await p.remove('token');
      await p.remove('email');
    }
  }

  bool get loggedIn => token != null;

  Future<void> login(String serverUrl, String userEmail, String password) async {
    server = serverUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final data = await _send('POST', '/auth/login', body: {'email': userEmail, 'password': password}, auth: false);
    token = data['token'] as String;
    email = data['email'] as String;
    await _save();
  }

  Future<void> logout() async {
    token = null;
    email = null;
    await _save();
  }

  Future<Map<String, dynamic>> stats() async => Map<String, dynamic>.from(await _send('GET', '/stats'));

  Future<List<Map<String, dynamic>>> leads({String? status, String? q}) async {
    final params = <String, String>{};
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (q != null && q.isNotEmpty) params['q'] = q;
    final query = params.isEmpty ? '' : '?${Uri(queryParameters: params).query}';
    final data = await _send('GET', '/leads$query') as List;
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> lead(int id) async => Map<String, dynamic>.from(await _send('GET', '/leads/$id'));

  Future<Map<String, dynamic>> call(int id) async => Map<String, dynamic>.from(await _send('POST', '/leads/$id/call'));

  Future<void> consent(int id, {required bool callOk, required bool whatsappOk}) async {
    await _send('POST', '/leads/$id/consent?call_ok=$callOk&whatsapp_ok=$whatsappOk');
  }

  /// Upload a CSV of leads (same as the web portal's Upload CSV).
  Future<Map<String, dynamic>> uploadCsv(String fileName, List<int> bytes) async {
    final req = http.MultipartRequest('POST', Uri.parse('$server/leads/upload'));
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    http.Response res;
    try {
      res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 60)));
    } catch (_) {
      throw ApiError('Cannot reach the server at $server. Check the address and that the backend is running.');
    }
    final data = res.body.isEmpty ? null : jsonDecode(res.body);
    if (res.statusCode == 401) {
      await logout();
      throw ApiError('Session expired. Log in again.', loggedOut: true);
    }
    if (res.statusCode >= 400) {
      throw ApiError(data is Map && data['detail'] != null ? data['detail'].toString() : 'Upload failed (${res.statusCode})');
    }
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> batchStatus() async => Map<String, dynamic>.from(await _send('GET', '/calls/batch'));

  Future<Map<String, dynamic>> startBatch({int limit = 20}) async =>
      Map<String, dynamic>.from(await _send('POST', '/calls/batch?limit=$limit'));

  Future<void> stopBatch() async => _send('POST', '/calls/batch/stop');

  Future<dynamic> _send(String method, String path, {Object? body, bool auth = true}) async {
    final uri = Uri.parse('$server$path');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (auth && token != null) headers['Authorization'] = 'Bearer $token';

    http.Response res;
    try {
      res = method == 'GET'
          ? await http.get(uri, headers: headers).timeout(const Duration(seconds: 20))
          : await http
              .post(uri, headers: headers, body: body == null ? null : jsonEncode(body))
              .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw ApiError('Cannot reach the server at $server. Check the address and that the backend is running.');
    }

    final text = res.body;
    final data = text.isEmpty ? null : jsonDecode(text);
    if (res.statusCode == 401 && auth) {
      await logout();
      throw ApiError('Session expired. Log in again.', loggedOut: true);
    }
    if (res.statusCode >= 400) {
      final detail = data is Map && data['detail'] != null ? data['detail'].toString() : 'Error ${res.statusCode}';
      throw ApiError(detail);
    }
    return data;
  }
}

class ApiError implements Exception {
  ApiError(this.message, {this.loggedOut = false});
  final String message;
  final bool loggedOut;
  @override
  String toString() => message;
}
