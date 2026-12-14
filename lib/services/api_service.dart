import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/url.dart';
import '../core/auth_service.dart';
import '../core/models.dart';

/// Thrown for any non-2xx response or network failure.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Handles all EnzyXNova backend API requests.
class ApiService {
  static Uri _u(String path) => Url.endpoint(path);

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (AuthService.token != null)
          'Authorization': 'Bearer ${AuthService.token}',
      };

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    http.Response res;

    try {
      final uri = _u(path);

      switch (method) {
        case 'POST':
          res = await http
              .post(uri, headers: _headers, body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 20));
        case 'PUT':
          res = await http
              .put(uri, headers: _headers, body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 20));
        case 'DELETE':
          res = await http
              .delete(uri, headers: _headers)
              .timeout(const Duration(seconds: 20));
        default:
          res = await http
              .get(uri, headers: _headers)
              .timeout(const Duration(seconds: 20));
      }
    } catch (_) {
      throw ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }

    Map<String, dynamic> decoded;

    try {
      decoded =
          res.body.isEmpty ? {} : jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        'The server sent back something unreadable.',
        statusCode: res.statusCode,
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        (decoded['error'] ?? 'Something went wrong (${res.statusCode}).')
            .toString(),
        statusCode: res.statusCode,
      );
    }

    return decoded;
  }

  static Future<List<dynamic>> _sendList(String path) async {
    http.Response res;

    try {
      res = await http
          .get(_u(path), headers: _headers)
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      throw ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      Map<String, dynamic> decoded = {};

      try {
        decoded = jsonDecode(res.body) as Map<String, dynamic>;
      } catch (_) {
        // Fall through to generic message.
      }

      throw ApiException(
        (decoded['error'] ?? 'Something went wrong (${res.statusCode}).')
            .toString(),
        statusCode: res.statusCode,
      );
    }

    return jsonDecode(res.body) as List<dynamic>;
  }

  // ---------------------------------------------------------------------
  // Authentication
  // ---------------------------------------------------------------------

  static Future<void> signup({
    required String name,
    required String email,
    required String password,
    String? institution,
    String? researchArea,
    String? userType,
  }) async {
    final data = await _send('POST', '/signup', body: {
      'name': name,
      'email': email,
      'password': password,
      if (institution != null && institution.isNotEmpty)
        'institution': institution,
      if (researchArea != null && researchArea.isNotEmpty)
        'researchArea': researchArea,
      if (userType != null) 'userType': userType,
    });

    await _applySession(data);
  }

  static Future<void> login({
    required String email,
    required String password,
    bool remember = false,
  }) async {
    final data = await _send(
      'POST',
      '/login',
      body: {'email': email, 'password': password},
    );

    await _applySession(data, remember: remember);
  }

  static Future<void> _applySession(
    Map<String, dynamic> data, {
    bool remember = false,
  }) async {
    final user = (data['user'] as Map).cast<String, dynamic>();

    await AuthService.logIn(
      token: data['token'].toString(),
      userId: int.parse(user['id'].toString()),
      name: (user['name'] ?? '').toString(),
      email: (user['email'] ?? '').toString(),
      institution: user['institution']?.toString(),
      researchArea: user['researchArea']?.toString(),
      userType: user['userType']?.toString(),
      remember: remember,
    );
  }

  static Future<void> logout() async {
    try {
      await _send('POST', '/logout');
    } catch (_) {
      // Best-effort. Local session is cleared by the calling screen.
    }
  }

  // ---------------------------------------------------------------------
  // Profile
  // ---------------------------------------------------------------------

  static Future<void> updateProfile({
    String? name,
    String? institution,
    String? researchArea,
    String? userType,
  }) async {
    final userId = AuthService.userId;

    if (userId == null) {
      throw ApiException('You are not signed in.');
    }

    final data = await _send('PUT', '/profile/$userId', body: {
      if (name != null) 'name': name,
      'institution': institution,
      'researchArea': researchArea,
      if (userType != null) 'userType': userType,
    });

    final user = (data['user'] as Map).cast<String, dynamic>();

    await AuthService.updateProfile(
      name: user['name']?.toString(),
      institution: user['institution']?.toString(),
      researchArea: user['researchArea']?.toString(),
      userType: user['userType']?.toString(),
    );
  }

  // ---------------------------------------------------------------------
  // Analyses (history)
  // ---------------------------------------------------------------------

  static Future<String?> saveAnalysis({
    required ProteinSummary protein,
    required Map<String, ModuleResult> modules,
    required String inputType,
  }) async {
    final userId = AuthService.userId;

    if (userId == null) return null;

    try {
      final data = await _send('POST', '/analyses', body: {
        'userId': userId,
        'inputType': inputType,
        'protein': protein.toJson(),
        'results': modules.map((id, m) => MapEntry(id, m.toJson())),
      });

      return (data['analysis'] as Map)['id']?.toString();
    } catch (_) {
      return null;
    }
  }

  static Future<List<AnalysisRecord>> listAnalyses() async {
    final userId = AuthService.userId;

    if (userId == null) return const [];

    final list = await _sendList('/analyses/$userId');

    return list
        .map((e) => AnalysisRecord.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<AnalysisResult> analysisDetail(String analysisCode) async {
    final data = await _send('GET', '/analyses/detail/$analysisCode');
    return AnalysisResult.fromJson(data);
  }

  static Future<void> deleteAnalysis(String analysisCode) =>
      _send('DELETE', '/analyses/$analysisCode');

  // ---------------------------------------------------------------------
  // Saved proteins
  // ---------------------------------------------------------------------

  static Future<void> saveProtein({
    required String name,
    required String pdbId,
    required String organism,
    required String enzymeClass,
  }) async {
    final userId = AuthService.userId;

    if (userId == null) {
      throw ApiException('You are not signed in.');
    }

    await _send('POST', '/saved_proteins', body: {
      'userId': userId,
      'name': name,
      'pdbId': pdbId,
      'organism': organism,
      'enzymeClass': enzymeClass,
    });
  }

  static Future<List<SavedProtein>> listSavedProteins() async {
    final userId = AuthService.userId;

    if (userId == null) return const [];

    final list = await _sendList('/saved_proteins/$userId');

    return list
        .map((e) => SavedProtein.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<void> deleteSavedProtein(int id) =>
      _send('DELETE', '/saved_proteins/$id');

  // ---------------------------------------------------------------------
  // Reports
  // ---------------------------------------------------------------------

  static Future<void> saveReport({
    String? analysisCode,
    required String title,
    required String proteinName,
    String format = 'PDF',
    String? size,
  }) async {
    final userId = AuthService.userId;

    if (userId == null) {
      throw ApiException('You are not signed in.');
    }

    await _send('POST', '/reports', body: {
      'userId': userId,
      if (analysisCode != null) 'analysisCode': analysisCode,
      'title': title,
      'proteinName': proteinName,
      'format': format,
      if (size != null) 'size': size,
    });
  }

  static Future<List<ReportFile>> listReports() async {
    final userId = AuthService.userId;

    if (userId == null) return const [];

    final list = await _sendList('/reports/$userId');

    return list
        .map((e) => ReportFile.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  static Future<void> deleteReport(int id) => _send('DELETE', '/reports/$id');

  // ---------------------------------------------------------------------
  // Dashboard
  // ---------------------------------------------------------------------

  static Future<Map<String, dynamic>> dashboard() async {
    final userId = AuthService.userId;

    if (userId == null) {
      throw ApiException('You are not signed in.');
    }

    return _send('GET', '/dashboard/$userId');
  }
}
