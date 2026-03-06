import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiService {
  // Android Emulator -> 10.0.2.2
  static const String baseUrl = "http://10.0.2.2:3000";
  // Gerçek telefon:
  // static const String baseUrl = "http://192.168.1.20:3000";

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _kToken = "token";
  static const String _kUserId = "userId";

  // ✅ PDF endpoint URL'leri
  static String noteViewUrl(int id) => "$baseUrl/notes/$id/view";
  static String noteDownloadUrl(int id) => "$baseUrl/notes/$id/download";

  static Map<String, dynamic> _decodeJson(String body) {
    if (body.trim().isEmpty) return {};
    return jsonDecode(body) as Map<String, dynamic>;
  }

  static Future<Map<String, String>> _jsonHeaders({bool auth = false}) async {
    final headers = <String, String>{"Content-Type": "application/json"};

    if (auth) {
      final token = await getToken();
      // ✅ token yoksa header EKLEME (Bearer null olmasın)
      if (token == null || token.isEmpty) {
        throw Exception("Önce giriş yapmalısın");
      }
      headers["Authorization"] = "Bearer $token";
    }

    return headers;
  }

  // ---- Token/User ----
  static Future<void> saveToken(String token) =>
      _storage.write(key: _kToken, value: token);

  static Future<String?> getToken() => _storage.read(key: _kToken);

  static Future<void> saveUserId(int id) =>
      _storage.write(key: _kUserId, value: id.toString());

  static Future<int?> getUserId() async {
    final v = await _storage.read(key: _kUserId);
    if (v == null) return null;
    return int.tryParse(v);
  }

  static Future<void> logout() async {
    await _storage.delete(key: _kToken);
    await _storage.delete(key: _kUserId);
  }

  // ---- AUTH ----
  static Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse("$baseUrl/auth/register"),
      headers: await _jsonHeaders(),
      body: jsonEncode({"name": name, "email": email, "password": password}),
    );

    final data = _decodeJson(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) return;

    throw Exception(data["message"] ?? "Register failed (${res.statusCode})");
  }

  static Future<void> login({
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse("$baseUrl/auth/login"),
      headers: await _jsonHeaders(),
      body: jsonEncode({"email": email, "password": password}),
    );

    final data = _decodeJson(res.body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final token = data["token"];
      if (token == null) throw Exception("Token gelmedi");
      await saveToken(token);

      final user = data["user"];
      if (user != null && user["id"] != null) {
        await saveUserId(user["id"]);
      }
      return;
    }

    throw Exception(data["message"] ?? "Login failed (${res.statusCode})");
  }

  // ---- NOTES ----
  static Future<List<dynamic>> getNotes({String sort = "new"}) async {
    final res = await http.get(
      Uri.parse("$baseUrl/notes?sort=$sort"),
      headers: await _jsonHeaders(),
    );

    final data = _decodeJson(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return (data["notes"] as List<dynamic>? ?? []);
    }

    throw Exception(data["message"] ?? "Notes failed (${res.statusCode})");
  }

  static Future<Map<String, dynamic>> uploadNote({
    required String title,
    required String description,
    required int categoryId,
    required PlatformFile file,
  }) async {
    // ✅ sadece PDF seçilmiş mi?
    final name = file.name.toLowerCase();
    final ext = (file.extension ?? "").toLowerCase();
    final isPdf = name.endsWith(".pdf") || ext == "pdf";
    if (!isPdf) throw Exception("Sadece PDF yükleyebilirsin");

    final token = await getToken();
    if (token == null || token.isEmpty) throw Exception("Önce giriş yapmalısın");

    final request = http.MultipartRequest(
      "POST",
      Uri.parse("$baseUrl/notes"),
    );

    request.headers["Authorization"] = "Bearer $token";
    request.fields["title"] = title;
    request.fields["description"] = description;
    request.fields["category_id"] = categoryId.toString();

    final bytes = file.bytes ?? await File(file.path!).readAsBytes();
    final filename = name.endsWith(".pdf") ? file.name : "${file.name}.pdf";

    request.files.add(
      http.MultipartFile.fromBytes("file", bytes, filename: filename),
    );

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();
    final data = body.trim().isEmpty ? {} : jsonDecode(body);

    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      return (data as Map<String, dynamic>);
    }

    final msg = (data is Map && data["message"] != null)
        ? data["message"].toString()
        : "Upload failed (${streamed.statusCode})";
    throw Exception(msg);
  }

  static Future<bool> toggleLike(int noteId) async {
    final res = await http.post(
      Uri.parse("$baseUrl/notes/$noteId/like"),
      headers: await _jsonHeaders(auth: true),
    );

    final data = _decodeJson(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data["liked"] == true;
    }

    throw Exception(data["message"] ?? "Like failed (${res.statusCode})");
  }

  static Future<void> deleteNote(int noteId) async {
    final res = await http.delete(
      Uri.parse("$baseUrl/notes/$noteId"),
      headers: await _jsonHeaders(auth: true),
    );

    final data = _decodeJson(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) return;

    throw Exception(data["message"] ?? "Delete failed (${res.statusCode})");
  }
  static Future<Map<String, dynamic>> rateNote({
    required int noteId,
    required int rating,
  }) async {
    final res = await http.post(
      Uri.parse("$baseUrl/notes/$noteId/rate"),
      headers: await _jsonHeaders(auth: true),
      body: jsonEncode({"rating": rating}),
    );

    final data = _decodeJson(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data;
    }

    throw Exception(data["message"] ?? "Rating failed (${res.statusCode})");
  }
}
