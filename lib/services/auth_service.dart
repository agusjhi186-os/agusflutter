import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'http_client_factory.dart';
import 'local_auth_store.dart';
import 'local_storage_factory.dart';

class AuthUser {
  final int id;
  final String username;
  final String email;

  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawUsername = json['username'];
    final rawEmail = json['email'];
    return AuthUser(
      id: rawId is num ? rawId.toInt() : 0,
      username: rawUsername is String && rawUsername.isNotEmpty
          ? rawUsername
          : 'Pengguna',
      email: rawEmail is String ? rawEmail : '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'id': id, 'username': username, 'email': email};
  }
}

class AuthResult {
  final bool success;
  final String message;
  final AuthUser? user;

  /// Detail teknis singkat (URL, status HTTP, pesan error) untuk ditampilkan
  /// di UI saat mode development.
  final String? details;

  const AuthResult({
    required this.success,
    required this.message,
    this.user,
    this.details,
  });
}

class AuthService {
  static final http.Client _client = createHttpClient();

  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Memulihkan sesi yang masih aktif (misalnya setelah halaman di-refresh).
  static Future<AuthUser?> currentUser() async {
    try {
      final response = await _client
          .get(Uri.parse('$apiBaseUrl/api/me'))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final body = _decode(response);
        final user = body?['user'];
        if (user is Map<String, dynamic>) {
          LocalAuthStore.saveSession(user);
          return AuthUser.fromJson(user);
        }
      } else {
        logErrorToConsole(
          'GET /api/me gagal (status ${response.statusCode}): ${response.body}',
        );
      }
    } catch (error) {
      logErrorToConsole('GET /api/me error: $error');
    }

    // Fallback: pulihkan sesi yang tersimpan di localStorage.
    final localSession = LocalAuthStore.readSession();
    if (localSession != null) return AuthUser.fromJson(localSession);
    return null;
  }

  static Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    AuthResult? serverResult;
    // Email dinormalisasi; password TIDAK di-trim (spasi bagian dari password).
    final normalizedEmail = email.trim().toLowerCase();

    try {
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/api/login'),
            headers: _jsonHeaders,
            body: jsonEncode({'email': normalizedEmail, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      final body = _decode(response);
      final message = body?['message'] as String?;

      if (response.statusCode == 200 && body?['success'] == true) {
        final userJson = body?['user'];
        if (userJson is Map<String, dynamic>) {
          final user = AuthUser.fromJson(userJson);
          LocalAuthStore.saveSession(userJson);
          return AuthResult(
            success: true,
            message: message ?? 'Login berhasil.',
            user: user,
          );
        }
      }

      logErrorToConsole(
        'Login API gagal (status ${response.statusCode}): ${response.body}',
      );
      serverResult = AuthResult(
        success: false,
        message: message ?? 'Login gagal. Periksa email dan password Anda.',
        details:
            'POST $apiBaseUrl/api/login → HTTP ${response.statusCode}: ${response.body}',
      );
    } catch (error, stackTrace) {
      logErrorToConsole('Login API error: $error\n$stackTrace');
      serverResult = AuthResult(
        success: false,
        message:
            'Tidak dapat terhubung ke server. Pastikan backend berjalan di $apiBaseUrl.',
        details: 'POST $apiBaseUrl/api/login → $error',
      );
    }

    // Fallback: akun yang pernah didaftarkan saat backend tidak tersedia.
    // Dibungkus try/catch agar data lokal yang rusak tidak membuat dialog
    // login menggantung di status loading.
    try {
      final localUser = LocalAuthStore.login(
        email: normalizedEmail,
        password: password,
      );
      if (localUser != null) {
        LocalAuthStore.saveSession(localUser);
        return AuthResult(
          success: true,
          message: 'Login berhasil (akun lokal). Selamat datang kembali!',
          user: AuthUser.fromJson(localUser),
        );
      }
    } catch (error, stackTrace) {
      logErrorToConsole('Login lokal error: $error\n$stackTrace');
    }

    return serverResult;
  }

  static Future<AuthResult> register({
    required String username,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    AuthResult? serverResult;
    // Email dinormalisasi; password TIDAK di-trim.
    final normalizedEmail = email.trim().toLowerCase();

    try {
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/api/register'),
            headers: _jsonHeaders,
            body: jsonEncode({
              'username': username.trim(),
              'email': normalizedEmail,
              'password': password,
              'confirmPassword': confirmPassword,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final body = _decode(response);
      final message = body?['message'] as String?;

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          body?['success'] == true) {
        final userJson = body?['user'];
        AuthUser? user;
        if (userJson is Map<String, dynamic>) {
          user = AuthUser.fromJson(userJson);
        }

        // Simpan juga kredensialnya di localStorage supaya user tetap bisa
        // login walau data user di server hilang (server restart).
        final localUser = LocalAuthStore.register(
          username: username,
          email: normalizedEmail,
          password: password,
        );
        final existingLocal = LocalAuthStore.findByEmail(normalizedEmail);
        final activeUser =
            user ??
            (localUser != null
                ? AuthUser.fromJson(localUser)
                : existingLocal != null
                ? AuthUser.fromJson(existingLocal)
                : null);
        if (activeUser != null) {
          LocalAuthStore.saveSession(activeUser.toJson());
        }

        return AuthResult(
          success: true,
          message: message ?? 'Akun berhasil dibuat.',
          user: activeUser,
        );
      }

      // Email sudah terdaftar di server: jangan buat akun lokal duplikat.
      if (response.statusCode == 409) {
        return AuthResult(
          success: false,
          message: message ?? 'Email sudah terdaftar. Silakan masuk.',
        );
      }

      // Kesalahan validasi dari server: tampilkan pesannya apa adanya.
      if (response.statusCode == 400) {
        return AuthResult(
          success: false,
          message: message ?? 'Data pendaftaran tidak valid.',
        );
      }

      logErrorToConsole(
        'Register API gagal (status ${response.statusCode}): ${response.body}',
      );
      serverResult = AuthResult(
        success: false,
        message: message ?? 'Gagal membuat akun. Coba lagi.',
        details:
            'POST $apiBaseUrl/api/register → HTTP ${response.statusCode}: ${response.body}',
      );
    } catch (error, stackTrace) {
      logErrorToConsole('Register API error: $error\n$stackTrace');
      serverResult = AuthResult(
        success: false,
        message:
            'Tidak dapat terhubung ke server. Pastikan backend berjalan di $apiBaseUrl.',
        details: 'POST $apiBaseUrl/api/register → $error',
      );
    }

    // Fallback: simpan akun baru di localStorage agar pendaftaran tetap
    // berhasil meskipun backend mati / endpoint register belum tersedia.
    final localUser = LocalAuthStore.register(
      username: username,
      email: normalizedEmail,
      password: password,
    );
    if (localUser != null) {
      LocalAuthStore.saveSession(localUser);
      return AuthResult(
        success: true,
        message: 'Akun berhasil dibuat (disimpan lokal). Selamat datang di SoleVault!',
        user: AuthUser.fromJson(localUser),
      );
    }

    // Gagal karena email sudah ada di penyimpanan lokal.
    if (LocalAuthStore.findByEmail(normalizedEmail) != null) {
      return const AuthResult(
        success: false,
        message: 'Email sudah terdaftar. Silakan masuk.',
      );
    }

    return serverResult;
  }

  static Future<bool> logout() async {
    // Hapus sesi lokal lebih dulu supaya UI tetap keluar walau server mati.
    LocalAuthStore.clearSession();

    try {
      final response = await _client
          .post(Uri.parse('$apiBaseUrl/api/logout'), headers: _jsonHeaders)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        logErrorToConsole(
          'Logout API gagal (status ${response.statusCode}): ${response.body}',
        );
      }
      return response.statusCode == 200;
    } catch (error) {
      logErrorToConsole('Logout API error: $error');
      // Sesi lokal sudah dihapus, jadi logout tetap dianggap berhasil.
      return true;
    }
  }

  static Map<String, dynamic>? _decode(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
