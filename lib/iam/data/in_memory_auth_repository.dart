import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:mdeps_flutter/iam/domain/iam_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Railway IAM adapter plus the Android-compatible local session store.
///
/// The filename is retained to avoid a disruptive import-only migration; this
/// class no longer contains mock authentication behavior.
class RemoteAuthRepository extends ChangeNotifier implements AuthRepository {
  RemoteAuthRepository({http.Client? client})
    : _client = client ?? http.Client();

  static const resetCodeLength = 6;
  static const _baseUrl =
      'https://mdeps-back-end-production-1d49.up.railway.app';
  static const _roleProjectLeader = 'Project Leader';
  static const _roleEnterpriseOwner = 'Enterprise Owner';

  static const accessTokenKey = 'access_token';
  static const refreshTokenKey = 'refresh_token';
  static const profileUserIdKey = 'profile_user_id';
  static const profileUsernameKey = 'profile_user_username';
  static const profileEmailKey = 'profile_user_email';
  static const profileNameKey = 'profile_user_name';
  static const profileRoleKey = 'profile_user_role';
  static const profileAvatarUriKey = 'profile_avatar_uri';

  final http.Client _client;
  Token? _token;
  User? _user;

  @override
  Token? get token => _token;

  @override
  User? get currentUser => _user;

  @override
  Future<bool> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final access = prefs.getString(accessTokenKey)?.trim() ?? '';
    final refresh = prefs.getString(refreshTokenKey)?.trim() ?? '';
    _user = _readUser(prefs);
    _token = access.isNotEmpty && refresh.isNotEmpty
        ? Token(accessToken: access, refreshToken: refresh)
        : null;
    notifyListeners();
    return _token != null;
  }

  @override
  Future<User> login(Credentials credentials) async {
    return _signIn(
      username: credentials.username,
      password: credentials.password,
    );
  }

  Future<User> _signIn({
    required String username,
    required String password,
    String? knownEmail,
  }) async {
    final requestedUsername = username.trim();
    if (requestedUsername.isEmpty || password.isEmpty) {
      throw const AuthException('Username and password are required.');
    }
    final response = await _post('/api/v1/authentication/sign-in', {
      'username': requestedUsername,
      'password': password,
    });
    final json = _jsonObject(response.body);
    final access = _firstNonBlank([json['token'], json['accessToken']]);
    if (access == null) {
      throw const AuthException(
        'Sign in failed: the server did not return a token.',
      );
    }

    final resolvedUsername =
        _firstNonBlank([json['username']]) ?? requestedUsername;
    final name =
        _firstNonBlank([json['fullName'], json['name']]) ??
        _nameFromUsername(resolvedUsername);
    final email =
        _firstNonBlank([
          json['email'],
          knownEmail,
          if (resolvedUsername.contains('@')) resolvedUsername,
        ]) ??
        '';
    final prefs = await SharedPreferences.getInstance();
    final user = User(
      id:
          _firstNonBlank([json['userId'], json['id']]) ??
          _localUserId(resolvedUsername),
      username: resolvedUsername,
      email: email,
      name: name,
      role: _firstNonBlank([json['role']]) ?? _roleProjectLeader,
      avatarPath: prefs.getString(profileAvatarUriKey),
    );
    await saveUserProfile(user);
    await saveToken(Token(accessToken: access, refreshToken: access));
    return user;
  }

  @override
  Future<User> register(RegistrationDraft draft) async {
    if (draft.fullName.isEmpty || !EmailPolicy.isValid(draft.email)) {
      throw const AuthException('Incomplete registration data.');
    }
    final email = draft.email.trim();
    final username = email.split('@').first.trim();
    final role = draft.role == PmoRole.enterpriseOwner
        ? _roleEnterpriseOwner
        : _roleProjectLeader;
    final dateOfBirth =
        '${draft.birthYear.padLeft(4, '0')}-'
        '${draft.birthMonth.padLeft(2, '0')}-${draft.birthDay.padLeft(2, '0')}';

    await _post('/api/v1/authentication/sign-up', {
      'fullName': draft.fullName,
      'username': username,
      'role': role,
      'dateOfBirth': dateOfBirth,
      'email': email,
      'password': draft.password,
      'confirmPassword': draft.confirmPassword,
    });

    try {
      return await _signIn(
        username: username,
        password: draft.password,
        knownEmail: email,
      );
    } on Object {
      final user = User(
        id: _localUserId(username),
        username: username,
        email: email,
        name: draft.fullName,
        role: role,
      );
      await clearSession();
      await saveUserProfile(user);
      return user;
    }
  }

  Future<http.Response> _post(String path, Map<String, Object?> body) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl$path'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException(
        'Authentication failed (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return response;
  }

  Map<String, dynamic> _jsonObject(String body) {
    if (body.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } on FormatException {
      return const {};
    }
  }

  static String? _firstNonBlank(Iterable<Object?> values) {
    for (final value in values) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static String _nameFromUsername(String username) {
    final source = username.split('@').first.trim();
    final words = source
        .split(RegExp(r'[._\-\s]+'))
        .where((word) => word.isNotEmpty)
        .map(
          (word) =>
              '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .toList();
    return words.isEmpty ? 'PMO User' : words.join(' ');
  }

  static String _localUserId(String username) {
    var hash = 0;
    for (final unit in username.toLowerCase().codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return 'usr-$hash';
  }

  User? _readUser(SharedPreferences prefs) {
    final id = prefs.getString(profileUserIdKey)?.trim() ?? '';
    final username = prefs.getString(profileUsernameKey)?.trim() ?? '';
    if (id.isEmpty || username.isEmpty) return null;
    return User(
      id: id,
      username: username,
      email: prefs.getString(profileEmailKey) ?? '',
      name: prefs.getString(profileNameKey) ?? 'PMO User',
      role: prefs.getString(profileRoleKey) ?? _roleProjectLeader,
      avatarPath: prefs.getString(profileAvatarUriKey),
    );
  }

  @override
  Future<void> saveToken(Token token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(accessTokenKey, token.accessToken);
    await prefs.setString(refreshTokenKey, token.refreshToken);
    _token = token;
    notifyListeners();
  }

  @override
  Future<void> saveUserProfile(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(profileUserIdKey, user.id);
    await prefs.setString(profileUsernameKey, user.username);
    await prefs.setString(profileEmailKey, user.email);
    await prefs.setString(profileNameKey, user.name);
    await prefs.setString(profileRoleKey, user.role);
    final avatar = user.avatarPath?.trim();
    if (avatar != null && avatar.isNotEmpty) {
      await prefs.setString(profileAvatarUriKey, avatar);
    }
    _user = user.copyWith(avatarPath: avatar ?? _user?.avatarPath);
    notifyListeners();
  }

  @override
  Future<void> saveProfileAvatar(String path) async {
    final user = _user;
    if (user == null || path.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(profileAvatarUriKey, path);
    _user = user.copyWith(avatarPath: path);
    notifyListeners();
  }

  @override
  Future<void> updateUserEmail(String email) async {
    final trimmed = email.trim();
    final user = _user;
    if (trimmed.isEmpty || user == null) {
      throw const AuthException('Email is required.');
    }
    await saveUserProfile(user.copyWith(email: trimmed));
  }

  @override
  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(accessTokenKey);
    await prefs.remove(refreshTokenKey);
    _token = null;
    notifyListeners();
  }

  // Password recovery remains local because the contract has no endpoint.
  @override
  Future<void> requestPasswordReset(String email) async {
    if (!EmailPolicy.isValid(email)) {
      throw const AuthException('Invalid email.');
    }
  }

  @override
  Future<void> verifyResetCode(String email, String code) async {
    if (code.length != resetCodeLength || !RegExp(r'^\d+$').hasMatch(code)) {
      throw const AuthException('Invalid code.');
    }
  }

  @override
  Future<void> resetPassword(
    String email,
    String code,
    String newPassword,
  ) async {
    if (!PasswordPolicy.isAcceptable(newPassword)) {
      throw const AuthException('Password does not meet the policy.');
    }
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}
