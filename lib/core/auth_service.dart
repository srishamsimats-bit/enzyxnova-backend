import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Manages the current EnzyXNova login session.
class AuthService {
  AuthService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _tokenKey = 'enzy_token';
  static const String _userIdKey = 'enzy_user_id';
  static const String _nameKey = 'enzy_name';
  static const String _emailKey = 'enzy_email';
  static const String _institutionKey = 'enzy_institution';
  static const String _researchAreaKey = 'enzy_research_area';
  static const String _userTypeKey = 'enzy_user_type';

  static bool isLoggedIn = false;
  static String? token;
  static int? userId;
  static String? name;
  static String? email;
  static String? institution;
  static String? researchArea;
  static String? userType;

  static Future<void> restoreSession() async {
    try {
      final savedToken = await _storage.read(key: _tokenKey);
      final savedUserId = await _storage.read(key: _userIdKey);

      if (savedToken == null ||
          savedToken.isEmpty ||
          savedUserId == null ||
          int.tryParse(savedUserId) == null) {
        await _clearSavedSession();
        return;
      }

      token = savedToken;
      userId = int.parse(savedUserId);
      name = await _storage.read(key: _nameKey);
      email = await _storage.read(key: _emailKey);
      institution = await _storage.read(key: _institutionKey);
      researchArea = await _storage.read(key: _researchAreaKey);
      userType = await _storage.read(key: _userTypeKey);
      isLoggedIn = true;
    } catch (_) {
      _clearMemorySession();
      await _clearSavedSession();
    }
  }

  static Future<void> logIn({
    required String token,
    required int userId,
    required String name,
    required String email,
    String? institution,
    String? researchArea,
    String? userType,
    bool remember = false,
  }) async {
    isLoggedIn = true;
    AuthService.token = token;
    AuthService.userId = userId;
    AuthService.name = name;
    AuthService.email = email;
    AuthService.institution = institution;
    AuthService.researchArea = researchArea;
    AuthService.userType = userType;

    if (remember) {
      try {
        await _storage.write(key: _tokenKey, value: token);
        await _storage.write(key: _userIdKey, value: userId.toString());
        await _storage.write(key: _nameKey, value: name);
        await _storage.write(key: _emailKey, value: email);
        await _storage.write(key: _institutionKey, value: institution);
        await _storage.write(key: _researchAreaKey, value: researchArea);
        await _storage.write(key: _userTypeKey, value: userType);
      } catch (_) {
        await _clearSavedSession();
        rethrow;
      }
    } else {
      await _clearSavedSession();
    }
  }

  static Future<void> updateProfile({
    String? name,
    String? institution,
    String? researchArea,
    String? userType,
  }) async {
    if (name != null) AuthService.name = name;
    AuthService.institution = institution;
    AuthService.researchArea = researchArea;
    if (userType != null) AuthService.userType = userType;

    if (isLoggedIn) {
      await _storage.write(key: _nameKey, value: AuthService.name);
      await _storage.write(
          key: _institutionKey, value: AuthService.institution);
      await _storage.write(
          key: _researchAreaKey, value: AuthService.researchArea);
      await _storage.write(key: _userTypeKey, value: AuthService.userType);
    }
  }

  static Future<void> logOut() async {
    _clearMemorySession();
    await _clearSavedSession();
  }

  static void _clearMemorySession() {
    isLoggedIn = false;
    token = null;
    userId = null;
    name = null;
    email = null;
    institution = null;
    researchArea = null;
    userType = null;
  }

  static Future<void> _clearSavedSession() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userIdKey);
    await _storage.delete(key: _nameKey);
    await _storage.delete(key: _emailKey);
    await _storage.delete(key: _institutionKey);
    await _storage.delete(key: _researchAreaKey);
    await _storage.delete(key: _userTypeKey);
  }
}
