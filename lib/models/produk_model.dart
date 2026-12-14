import 'package:flutter/material.dart';

/// Data satu produk di katalog SoleVault.
class ProdukModel {
  final String nama;
  final String deskripsi;
  final String harga;
  final String? hargaCoret;
  final String badge;
  final Color badgeColor;
  final String imageUrl;

  const ProdukModel({
    required this.nama,
    required this.deskripsi,
    required this.harga,
    this.hargaCoret,
    required this.badge,
    required this.badgeColor,
    required this.imageUrl,
  });

  /// Harga final sebagai angka, hasil parsing teks seperti "Rp 595.000".
  int get hargaAngka => _parseRupiah(harga);

  /// Harga sebelum diskon (jika ada) sebagai angka.
  int? get hargaCoretAngka {
    final coret = hargaCoret;
    if (coret == null) return null;
    return _parseRupiah(coret);
  }

  static int _parseRupiah(String teks) {
    return int.tryParse(teks.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }
}
