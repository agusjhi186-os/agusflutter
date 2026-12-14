import 'dart:convert';

import 'local_storage_factory.dart';

/// Penyimpanan akun lokal (localStorage di web) sebagai fallback ketika
/// backend tidak tersedia atau belum memiliki endpoint register.
///
/// Catatan: ini bukan pengganti database produksi. Password disimpan sebagai
/// hash demo, bukan hash kriptografis yang kuat.
class LocalAuthStore {
  static const String _accountsKey = 'solevault_accounts';
  static const String _sessionKey = 'solevault_session';

  static List<Map<String, dynamic>> accounts() {
    final raw = localStorageRead(_accountsKey);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    } catch (error) {
      logErrorToConsole('Gagal membaca daftar akun lokal: $error');
    }
    return <Map<String, dynamic>>[];
  }

  static void _saveAccounts(List<Map<String, dynamic>> accounts) {
    localStorageWrite(_accountsKey, jsonEncode(accounts));
  }

  static Map<String, dynamic>? findByEmail(String email) {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final account in accounts()) {
      final storedEmail = account['email'];
      if (storedEmail is String &&
          storedEmail.trim().toLowerCase() == normalized) {
        return account;
      }
    }
    return null;
  }

  /// Menyimpan akun baru. Mengembalikan data publik user, atau null jika email
  /// sudah terdaftar.
  static Map<String, dynamic>? register({
    required String username,
    required String email,
    required String password,
  }) {
    final normalized = email.trim().toLowerCase();
    final list = accounts();
    if (list.any((account) {
      final storedEmail = account['email'];
      return storedEmail is String &&
          storedEmail.trim().toLowerCase() == normalized;
    })) {
      return null;
    }

    var nextId = 1;
    for (final account in list) {
      final rawId = account['id'];
      final id = rawId is num ? rawId.toInt() : 0;
      if (id >= nextId) nextId = id + 1;
    }

    final displayName = username.trim().isEmpty
        ? normalized.split('@').first
        : username.trim();
    final account = <String, dynamic>{
      'id': nextId,
      'username': displayName,
      'email': normalized,
      'passwordHash': _hashPassword(normalized, password),
    };
    list.add(account);
    _saveAccounts(list);

    return <String, dynamic>{
      'id': account['id'],
      'username': account['username'],
      'email': account['email'],
    };
  }

  static Map<String, dynamic>? login({
    required String email,
    required String password,
  }) {
    final account = findByEmail(email);
    if (account == null) return null;

    final expected = account['passwordHash'];
    if (expected is! String || expected.isEmpty) return null;

    final storedEmail = account['email'];
    final actual = _hashPassword(
      storedEmail is String ? storedEmail : email,
      password,
    );
    if (expected != actual) return null;

    return <String, dynamic>{
      'id': account['id'],
      'username': account['username'],
      'email': account['email'],
    };
  }

  static void saveSession(Map<String, dynamic> user) {
    localStorageWrite(_sessionKey, jsonEncode(user));
  }

  static Map<String, dynamic>? readSession() {
    final raw = localStorageRead(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (error) {
      logErrorToConsole('Gagal membaca sesi lokal: $error');
    }
    return null;
  }

  static void clearSession() {
    localStorageRemove(_sessionKey);
  }

  /// Hash demo (bukan kriptografis) supaya password tidak disimpan mentah.
  static String _hashPassword(String email, String password) {
    final input = '${email.trim().toLowerCase()}\u0000$password';
    var hash = 5381;
    for (var round = 0; round < 3; round++) {
      for (final unit in input.codeUnits) {
        hash = ((hash * 33) ^ unit) & 0xFFFFFFFF;
      }
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
