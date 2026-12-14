import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:solevault/main.dart';

void main() {
  testWidgets('Landing page menampilkan brand dan tombol Masuk',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SoleVaultApp());
    await tester.pump();

    expect(find.text('SOLEVAULT'), findsWidgets);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
