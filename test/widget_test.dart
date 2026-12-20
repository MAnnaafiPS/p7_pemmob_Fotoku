import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foto_ku/main.dart';

void main() {
  testWidgets('Halaman utama menampilkan galeri kosong', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Belum ada foto. Tekan tombol +'), findsOneWidget);
    expect(find.byIcon(Icons.add_a_photo), findsOneWidget);
    expect(find.byIcon(Icons.note_alt_outlined), findsOneWidget);
  });
}
