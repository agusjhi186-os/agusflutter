import 'dart:math';

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/produk_model.dart';
import '../services/auth_service.dart';
import '../services/order_store.dart';

/// Warna tombol utama gelap sesuai panduan desain SOLEVAULT.
const Color _kInk = Color(0xFF18181B);

const List<String> _ukuranSepatu = ['38', '39', '40', '41', '42', '43', '44'];
const List<String> _metodePembayaran = ['Transfer Bank', 'E-Wallet', 'COD'];

const Map<String, IconData> _ikonPembayaran = {
  'Transfer Bank': Icons.account_balance_outlined,
  'E-Wallet': Icons.wallet_outlined,
  'COD': Icons.local_shipping_outlined,
};

/// Format angka menjadi rupiah, mis. 595000 -> "Rp 595.000".
String _formatRupiah(int nilai) {
  final digits = nilai.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final sisa = digits.length - i;
    buffer.write(digits[i]);
    if (sisa > 1 && sisa % 3 == 1) buffer.write('.');
  }
  return 'Rp $buffer';
}

/// Nomor pesanan unik, mis. "SV-20261213-9F3A".
String _buatNomorPesanan() {
  final now = DateTime.now();
  final tanggal = '${now.year}'
      '${now.month.toString().padLeft(2, '0')}'
      '${now.day.toString().padLeft(2, '0')}';
  final acak =
      Random().nextInt(0x10000).toRadixString(16).toUpperCase().padLeft(4, '0');
  return 'SV-$tanggal-$acak';
}

/// Modal "Detail Pesanan" yang terbuka saat tombol "Pesan Sekarang" diklik.
///
/// Berisi detail produk, pilihan ukuran & jumlah, data pengiriman, metode
/// pembayaran, serta ringkasan total. Setelah dikonfirmasi, pesanan disimpan
/// ke localStorage ("solevault_orders") dan modal menampilkan status sukses.
class OrderDetailDialog extends StatefulWidget {
  const OrderDetailDialog({super.key, required this.produk, this.user});

  final ProdukModel produk;

  /// User yang sedang login (opsional). Dipakai untuk mengisi nama penerima
  /// dan menandai pesanan sebagai milik user tersebut.
  final AuthUser? user;

  @override
  State<OrderDetailDialog> createState() => _OrderDetailDialogState();
}

class _OrderDetailDialogState extends State<OrderDetailDialog> {
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _alamatController = TextEditingController();

  String? _ukuran;
  String _metode = _metodePembayaran.first;
  int _qty = 1;

  String? _error;
  Map<String, dynamic>? _order;
  bool _selesai = false;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    if (user != null) _namaController.text = user.username;
  }

  @override
  void dispose() {
    _namaController.dispose();
    _alamatController.dispose();
    super.dispose();
  }

  int get _subtotal => widget.produk.hargaAngka * _qty;

  void _ubahQty(int delta) {
    final next = _qty + delta;
    if (next < 1 || next > 10) return;
    setState(() => _qty = next);
  }

  void _konfirmasi() {
    final nama = _namaController.text.trim();
    final alamat = _alamatController.text.trim();

    String? error;
    if (_ukuran == null) {
      error = 'Pilih ukuran sepatu terlebih dahulu.';
    } else if (nama.isEmpty) {
      error = 'Nama penerima wajib diisi.';
    } else if (alamat.isEmpty) {
      error = 'Alamat pengiriman wajib diisi.';
    }

    if (error != null) {
      setState(() => _error = error);
      return;
    }

    final produk = widget.produk;
    final order = <String, dynamic>{
      'orderNumber': _buatNomorPesanan(),
      'createdAt': DateTime.now().toIso8601String(),
      'productName': produk.nama,
      'productImage': produk.imageUrl,
      'badge': produk.badge,
      'unitPrice': produk.hargaAngka,
      'originalPrice': produk.hargaCoretAngka,
      'size': 'EU $_ukuran',
      'qty': _qty,
      'subtotal': _subtotal,
      'shippingCost': 0,
      'total': _subtotal,
      'recipient': nama,
      'address': alamat,
      'paymentMethod': _metode,
      'status': 'Berhasil',
      'userEmail': widget.user?.email,
      'userName': widget.user?.username,
    };

    OrderStore.save(order);
    setState(() {
      _order = order;
      _selesai = true;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.9;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 560, maxHeight: maxHeight),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: kGold.withValues(alpha: 0.45)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 30,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SingleChildScrollView(
              child: _selesai ? _tampilanSukses() : _tampilanForm(),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Form pemesanan
  // ---------------------------------------------------------------------------

  Widget _tampilanForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _headerProduk(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _label('Ukuran Sepatu (EU)'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final ukuran in _ukuranSepatu)
                    _chipPilihan(
                      label: 'EU $ukuran',
                      selected: _ukuran == ukuran,
                      onTap: () => setState(() {
                        _ukuran = ukuran;
                        _error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(child: _SectionLabel('Jumlah')),
                  _pengaturQty(),
                ],
              ),
              const Divider(height: 30),
              _label('Data Pengiriman'),
              const SizedBox(height: 10),
              TextField(
                controller: _namaController,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  label: 'Nama Penerima',
                  hint: 'Nama lengkap penerima',
                  icon: Icons.person_outline,
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _alamatController,
                maxLines: 2,
                decoration: _inputDecoration(
                  label: 'Alamat Pengiriman',
                  hint: 'Jalan, kota, kode pos',
                  icon: Icons.location_on_outlined,
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              const SizedBox(height: 18),
              _label('Metode Pembayaran'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final metode in _metodePembayaran)
                    _chipPilihan(
                      label: metode,
                      icon: _ikonPembayaran[metode],
                      selected: _metode == metode,
                      onTap: () => setState(() => _metode = metode),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              _ringkasanHarga(),
              if (_error != null) ...[
                const SizedBox(height: 14),
                _kotakPesan(
                  text: _error!,
                  color: const Color(0xFFD64545),
                  icon: Icons.error_outline,
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _konfirmasi,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kInk,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.shopping_bag_outlined, size: 19),
                  label: const Text(
                    'Konfirmasi Pesanan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pesanan akan tersimpan di perangkat ini (solevault_orders).',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.withValues(alpha: 0.8),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _headerProduk() {
    final produk = widget.produk;
    final badgeTextColor =
        produk.badgeColor.computeLuminance() > 0.5 ? Colors.black : Colors.white;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2A2E33), kDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(bottom: BorderSide(color: kDarkBorder)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 68,
              height: 68,
              child: Image.network(
                produk.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: kDarkSurface,
                  child: const Icon(Icons.shopping_bag, color: kGold),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: produk.badgeColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        produk.badge,
                        style: TextStyle(
                          color: badgeTextColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'DETAIL PESANAN',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 10,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  produk.nama,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (produk.hargaCoret != null) ...[
                      Text(
                        produk.hargaCoret!,
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      produk.harga,
                      style: const TextStyle(
                        color: kGold,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  produk.deskripsi,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tutup',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _pengaturQty() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE1E4E8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _tombolQty(Icons.remove, _qty > 1 ? () => _ubahQty(-1) : null),
          SizedBox(
            width: 36,
            child: Text(
              '$_qty',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: kDark,
              ),
            ),
          ),
          _tombolQty(Icons.add, _qty < 10 ? () => _ubahQty(1) : null),
        ],
      ),
    );
  }

  Widget _tombolQty(IconData icon, VoidCallback? onPressed) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      color: kDark,
      disabledColor: const Color(0xFFB8BEC5),
      splashRadius: 18,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: EdgeInsets.zero,
    );
  }

  Widget _ringkasanHarga() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E8EC)),
      ),
      child: Column(
        children: [
          _barisRingkasan('Harga satuan', _formatRupiah(widget.produk.hargaAngka)),
          const SizedBox(height: 6),
          _barisRingkasan('Jumlah', '× $_qty'),
          const SizedBox(height: 6),
          _barisRingkasan('Subtotal', _formatRupiah(_subtotal)),
          const SizedBox(height: 6),
          _barisRingkasan('Ongkos kirim', 'Gratis', valueColor: kGold),
          const Divider(height: 18),
          Row(
            children: [
              const Text(
                'Total Pembayaran',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                  color: kDark,
                ),
              ),
              const Spacer(),
              Text(
                _formatRupiah(_subtotal),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: kDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _barisRingkasan(String label, String value, {Color? valueColor}) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? kDark,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Tampilan sukses
  // ---------------------------------------------------------------------------

  Widget _tampilanSukses() {
    final order = _order!;
    final total = (order['total'] as num?)?.toInt() ?? 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2A2E33), kDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border(bottom: BorderSide(color: kDarkBorder)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: kGold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kGold.withValues(alpha: 0.5)),
                ),
                child: const Icon(Icons.receipt_long, color: kGold),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SOLEVAULT',
                      style: TextStyle(
                        color: kGold,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    Text(
                      'Ringkasan Pesanan',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Tutup',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white70),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: kGold.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                    border: Border.all(color: kGold, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: kDark,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Pesanan Berhasil!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Terima kasih, pesananmu sudah kami terima dan tersimpan.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: kDark,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text(
                      'NOMOR PESANAN',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      order['orderNumber'] as String? ?? '-',
                      style: const TextStyle(
                        color: kGold,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF5BD68A).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF5BD68A).withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: Color(0xFF2E9E5B),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Status: ${order['status']}',
                      style: const TextStyle(
                        color: Color(0xFF2E9E5B),
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _barisDetail('Produk', order['productName'] as String? ?? '-'),
              _barisDetail('Ukuran', order['size'] as String? ?? '-'),
              _barisDetail('Jumlah', '${order['qty']} pasang'),
              _barisDetail(
                'Penerima',
                order['recipient'] as String? ?? '-',
              ),
              _barisDetail(
                'Pembayaran',
                order['paymentMethod'] as String? ?? '-',
              ),
              const Divider(height: 22),
              Row(
                children: [
                  const Text(
                    'Total Pembayaran',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: kDark,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatRupiah(total),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      color: kDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kInk,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Selesai',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _barisDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 12.5),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: kDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Komponen kecil
  // ---------------------------------------------------------------------------

  Widget _label(String text) => _SectionLabel(text);

  Widget _chipPilihan({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? kGold : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? kGold : const Color(0xFFD8DCE1),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: selected ? kDark : const Color(0xFF6B7280),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? kDark : const Color(0xFF3F444A),
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: kDark),
      hintStyle: const TextStyle(color: Colors.black38),
      prefixIcon: Icon(icon, color: kGold),
      filled: true,
      fillColor: const Color(0xFFF7F8FA),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE1E4E8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: kGold, width: 1.6),
      ),
    );
  }

  Widget _kotakPesan({
    required String text,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: kDark,
      ),
    );
  }
}
