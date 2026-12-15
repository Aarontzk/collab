import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:collab/screens/get_started_screen.dart';
import 'package:collab/utils/theme.dart';

void main() {
  testWidgets('judul tampil dan Mulai memanggil onStart', (tester) async {
    var started = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: collabTheme,
        home: GetStartedScreen(onStart: () => started++),
      ),
    );
    for (final line in ['Kerja', 'Kelompok', 'Jadi Adil']) {
      expect(find.text(line), findsOneWidget);
    }
    await tester.tap(find.text('Mulai'));
    expect(started, 1);
  });
}
