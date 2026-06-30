// Smoke test dasar: aplikasi dapat dibangun & menampilkan splash.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ba_project/main.dart';

void main() {
  testWidgets('App boots and shows splash with logo', (WidgetTester tester) async {
    await tester.pumpWidget(const BaApp());

    // Frame pertama menampilkan splash (logo + loader) sebelum AuthBloc selesai.
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
