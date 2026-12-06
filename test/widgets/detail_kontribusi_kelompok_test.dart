import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:collab/models/contribution.dart';
import 'package:collab/models/group.dart';
import 'package:collab/screens/detail_kontribusi_kelompok.dart';
import 'package:collab/utils/theme.dart';

const _group = Group(
  id: 'g1',
  name: 'Kelompok Test Tekber',
  inviteCode: 'ABC123',
  lecturerCode: 'DSN123',
  myRole: MemberRole.member,
);

Contribution _score(String id, String name) => Contribution(
  userId: id,
  fullName: name,
  taskPoints: 0,
  meetingsAttended: 0,
  peerAvg: 3,
  validationsGiven: 0,
  contributionPct: 100 / 3,
  fairSharePct: 100 / 3,
  needsAttention: false,
);

void main() {
  testWidgets(
    'jumlah anggota mengikuti data skor walau grup tanpa daftar anggota',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: collabTheme,
          home: DetailKontribusiKelompokScreen(
            group: _group,
            scores: [
              _score('u1', 'Maria Arum Test 1'),
              _score('u2', 'Akhtar Ibrahim'),
              _score('u3', 'Farel Rizantha Test 1'),
            ],
          ),
        ),
      );

      // Grup dari tab Kontribusi belum memuat daftar anggota, jadi jumlah
      // anggota harus diambil dari baris RPC kontribusi.
      expect(find.text('0 anggota'), findsNothing);
      expect(find.text('100% ÷ 3 anggota'), findsOneWidget);

      await tester.tap(find.text('Komposisi'));
      await tester.pumpAndSettle();

      expect(find.text('3'), findsOneWidget);
      expect(find.text('anggota'), findsOneWidget);
    },
  );
}
