import 'package:flutter/foundation.dart';

/// Override alamat backend saat build/run:
/// `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000`
const String _apiBaseUrlOverride = String.fromEnvironment('API_BASE_URL');

/// Alamat backend yang dipakai seluruh request autentikasi.
///
/// Prioritas:
/// 1. `API_BASE_URL` dari `--dart-define` (dipakai untuk staging/produksi).
/// 2. Saat berjalan di web: origin halaman jika backend tampaknya satu origin
///    (port 3000 atau HTTPS di belakang reverse proxy).
/// 3. Fallback dinamis ke host halaman + port 3000, sehingga aplikasi tetap
///    menemukan backend walau dev server Flutter berjalan di port acak.
/// 4. Di luar web: `http://localhost:3000`.
String get apiBaseUrl {
  final override = _apiBaseUrlOverride.trim();
  if (override.isNotEmpty) return _withoutTrailingSlash(override);

  if (!kIsWeb) return 'http://localhost:3000';

  final base = Uri.base;
  final host = base.host.isNotEmpty ? base.host : 'localhost';

  // Backend berjalan di origin yang sama (port 3000 atau di belakang proxy).
  if ((base.hasPort && base.port == 3000) || base.scheme == 'https') {
    return _withoutTrailingSlash(base.origin);
  }

  return 'http://$host:3000';
}

String _withoutTrailingSlash(String value) {
  return value.endsWith('/') ? value.substring(0, value.length - 1) : value;
}
