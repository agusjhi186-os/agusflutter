import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:solevault/services/local_auth_store.dart';
import 'package:solevault/services/local_storage_factory.dart';

void main() {
  setUp(() {
    localStorageRemove('solevault_accounts');
    localStorageRemove('solevault_session');
  });

  test('akun yang didaftarkan bisa login kembali', () {
    final registered = LocalAuthStore.register(
      username: 'Budi',
      email: 'Budi@Example.com',
      password: 'rahasia123',
    );
    expect(registered, isNotNull);

    final user = LocalAuthStore.login(
      email: '  budi@example.com ',
      password: 'rahasia123',
    );
    expect(user, isNotNull);
    expect(user!['email'], 'budi@example.com');
  });

  test('password salah ditolak', () {
    LocalAuthStore.register(
      username: 'Budi',
      email: 'budi@example.com',
      password: 'rahasia123',
    );

    expect(
      LocalAuthStore.login(email: 'budi@example.com', password: 'salah'),
      isNull,
    );
  });

  test('spasi pada password dipertahankan (tidak di-trim)', () {
    LocalAuthStore.register(
      username: 'Budi',
      email: 'budi@example.com',
      password: '  spasi  ',
    );

    expect(
      LocalAuthStore.login(email: 'budi@example.com', password: '  spasi  '),
      isNotNull,
    );
    expect(
      LocalAuthStore.login(email: 'budi@example.com', password: 'spasi'),
      isNull,
    );
  });

  test('data akun lokal yang rusak tidak melempar error', () {
    localStorageWrite(
      'solevault_accounts',
      jsonEncode([
        {'id': 'x', 'email': 123, 'passwordHash': true},
        {'id': 2, 'email': 'ok@example.com'},
      ]),
    );

    expect(
      LocalAuthStore.login(email: 'ok@example.com', password: 'apa saja'),
      isNull,
    );
    expect(LocalAuthStore.findByEmail('tidak-ada@example.com'), isNull);

    // Mendaftar akun baru tetap berhasil dan tidak bentrok dengan id lama.
    final registered = LocalAuthStore.register(
      username: 'Baru',
      email: 'baru@example.com',
      password: 'rahasia123',
    );
    expect(registered?['id'], 3);
  });
}
