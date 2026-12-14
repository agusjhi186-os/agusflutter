import 'dart:convert';

import 'local_storage_factory.dart';

/// Penyimpanan pesanan di localStorage dengan key "solevault_orders".
///
/// Setiap pesanan disimpan sebagai objek JSON di dalam satu list, sehingga
/// riwayat pesanan tetap ada setelah halaman di-refresh atau browser dibuka
/// kembali di perangkat yang sama.
class OrderStore {
  static const String ordersKey = 'solevault_orders';

  /// Semua pesanan yang tersimpan, terbaru di urutan terakhir.
  static List<Map<String, dynamic>> all() {
    final raw = localStorageRead(ordersKey);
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
      logErrorToConsole('Gagal membaca daftar pesanan: $error');
    }
    return <Map<String, dynamic>>[];
  }

  /// Menambahkan satu pesanan ke riwayat lalu menyimpannya kembali.
  static void save(Map<String, dynamic> order) {
    final orders = all()..add(order);
    localStorageWrite(ordersKey, jsonEncode(orders));
  }

  /// Pesanan milik user yang sedang login (dicocokkan lewat email).
  static List<Map<String, dynamic>> ordersForUser(String email) {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return <Map<String, dynamic>>[];
    return all().where((order) {
      final orderEmail = (order['userEmail'] as String?)?.toLowerCase();
      return orderEmail == normalized;
    }).toList();
  }
}
