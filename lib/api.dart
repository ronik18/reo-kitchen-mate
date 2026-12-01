import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class KitchenApi extends ChangeNotifier {
  KitchenApi({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;
  final _storage = const FlutterSecureStorage();
  static const base = String.fromEnvironment('KITCHEN_API_URL');
  String? _token;
  bool get signedIn => _token != null;
  Future<void> restore() async { _token = await _storage.read(key: 'kitchen_session'); notifyListeners(); }
  Future<Map<String,dynamic>> request(String method, String path, [Map<String,dynamic>? body]) async {
    if (base.isEmpty) throw StateError('KITCHEN_API_URL is not configured');
    final uri = Uri.parse('$base/api/kitchen-mate/v1$path');
    final req = http.Request(method, uri);
    req.headers['Content-Type'] = 'application/json';
    if (_token != null) req.headers['Authorization'] = 'Bearer $_token';
    if (body != null) req.body = jsonEncode(body);
    final response = await http.Response.fromStream(await _client.send(req).timeout(const Duration(seconds:15)));
    final parsed = jsonDecode(response.body) as Map<String,dynamic>;
    if (response.statusCode == 401 && _token != null) { await signOut(localOnly:true); }
    if (response.statusCode < 200 || response.statusCode >= 300) throw Exception(parsed['detail'] ?? 'Request failed (${response.statusCode})');
    return parsed;
  }
  Future<void> signIn(Map<String,dynamic> result) async {
    _token = result['token'] as String;
    await _storage.write(key:'kitchen_session',value:_token);
    notifyListeners();
  }
  Future<void> signOut({bool localOnly=false}) async {
    if (!localOnly && _token != null) { try { await request('POST','/auth/logout'); } catch (_) {} }
    _token=null; await _storage.delete(key:'kitchen_session'); notifyListeners();
  }
}
