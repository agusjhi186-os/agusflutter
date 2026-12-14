import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:solevault/models/produk_model.dart';
import 'package:solevault/services/order_store.dart';
import 'package:solevault/widgets/order_detail_dialog.dart';

const ProdukModel _produk = ProdukModel(
  nama: 'AeroRun Crimson',
  deskripsi: 'Sepatu lari ringan dengan bantalan responsif harian.',
  harga: 'Rp 595.000',
  hargaCoret: 'Rp 850.000',
  badge: '-30%',
  badgeColor: Color(0xFFFF0000),
  imageUrl: 'https://example.com/sepatu.png',
);

Future<void> _pumpDialog(WidgetTester tester) async {
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(
        body: OrderDetailDialog(produk: _produk),
      ),
    ),
  );
  await tester.pump();
}

void _setLayarBesar(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('menampilkan detail produk dan validasi ukuran', (tester) async {
    _setLayarBesar(tester);
    await _pumpDialog(tester);

    expect(find.text('AeroRun Crimson'), findsOneWidget);
    expect(find.text('-30%'), findsOneWidget);
    expect(find.text('Rp 850.000'), findsOneWidget);
    expect(find.text('Rp 595.000'), findsWidgets);
    expect(find.text('EU 38'), findsOneWidget);
    expect(find.text('EU 44'), findsOneWidget);

    await tester.ensureVisible(find.text('Konfirmasi Pesanan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi Pesanan'));
    await tester.pump();

    expect(find.text('Pilih ukuran sepatu terlebih dahulu.'), findsOneWidget);
  });

  testWidgets('konfirmasi menghitung total dan menyimpan pesanan',
      (tester) async {
    _setLayarBesar(tester);
    await _pumpDialog(tester);

    final sebelum = OrderStore.all().length;

    // Pilih ukuran dan naikkan jumlah menjadi 2.
    await tester.tap(find.text('EU 40'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    // 2 x Rp 595.000 tampil di Subtotal dan Total Pembayaran.
    expect(find.text('Rp 1.190.000'), findsNWidgets(2));

    await tester.enterText(find.byType(TextField).at(0), 'Budi Santoso');
    await tester.enterText(
      find.byType(TextField).at(1),
      'Jl. Merdeka 1, Jakarta',
    );
    await tester.tap(find.text('COD'));
    await tester.pump();

    await tester.ensureVisible(find.text('Konfirmasi Pesanan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi Pesanan'));
    await tester.pumpAndSettle();

    expect(find.text('Pesanan Berhasil!'), findsOneWidget);
    expect(find.textContaining('SV-'), findsOneWidget);

    final semua = OrderStore.all();
    expect(semua.length, sebelum + 1);
    final order = semua.last;
    expect(order['productName'], 'AeroRun Crimson');
    expect(order['size'], 'EU 40');
    expect(order['qty'], 2);
    expect(order['subtotal'], 1190000);
    expect(order['total'], 1190000);
    expect(order['paymentMethod'], 'COD');
    expect(order['recipient'], 'Budi Santoso');
  });
}
