import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:collab/models/group.dart';
import 'package:collab/screens/peer_review_screen.dart';
import 'package:collab/services/peer_review_service.dart';
import 'package:collab/utils/dates.dart';
import 'package:collab/utils/theme.dart';

/// Service palsu: data disimpan di memori, tanpa Supabase.
class _FakePeerReviewService extends PeerReviewService {
  final Map<String, GivenReview> given = {};

  @override
  Future<Map<String, GivenReview>> fetchGivenThisWeek(String groupId) async =>
      Map.of(given);

  @override
  Future<List<ReceivedFeedback>> fetchMyFeedback(String groupId) async => [
    ReceivedFeedback(
      weekStart: weekStartUtc(DateTime.now()),
      score: 5,
      comment: 'Responsif dan selalu bantu.',
    ),
  ];

  @override
  Future<void> submitReview({
    required String groupId,
    required String revieweeId,
    required int score,
    String? comment,
  }) async {
    given[revieweeId] = GivenReview(score: score, comment: comment);
  }

  @override
  Future<void> updateReview({
    required String groupId,
    required String revieweeId,
    required int score,
    String? comment,
  }) async {
    given[revieweeId] = GivenReview(score: score, comment: comment);
  }
}

const _group = Group(
  id: 'g1',
  name: 'Kelompok 15 Tekber',
  inviteCode: 'ABC123',
  lecturerCode: 'DSN123',
  myRole: MemberRole.member,
  createdAt: null,
);

const _members = [
  Member(userId: 'me', fullName: 'Maria Arum', role: MemberRole.member),
  Member(userId: 'u1', fullName: 'Muhammad Azka', role: MemberRole.member),
  Member(userId: 'u2', fullName: 'Aludra Nadia', role: MemberRole.member),
  Member(userId: 'dosen', fullName: 'Dosen Tekber', role: MemberRole.lecturer),
];

Future<void> _pump(WidgetTester tester, _FakePeerReviewService service) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: collabTheme,
      home: PeerReviewScreen(
        group: _group,
        members: _members,
        service: service,
        myUserId: 'me',
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('jumlah yang sudah dinilai mengikuti data review', (
    tester,
  ) async {
    final service = _FakePeerReviewService();
    service.given['u1'] = const GivenReview(score: 4);
    await _pump(tester, service);

    // Diri sendiri dan dosen tidak dihitung, jadi 1 dari 2 teman.
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('teman sudah kamu nilai'), findsOneWidget);
    expect(find.text('Sudah'), findsOneWidget);
    expect(find.text('Beri nilai'), findsOneWidget);
    expect(find.text('Muhammad Azka'), findsOneWidget);
    expect(find.text('Aludra Nadia'), findsOneWidget);
    expect(find.text('Responsif dan selalu bantu.'), findsOneWidget);
  });

  testWidgets('menilai teman menyimpan skor lalu memperbarui progres', (
    tester,
  ) async {
    final service = _FakePeerReviewService();
    service.given['u1'] = const GivenReview(score: 4);
    await _pump(tester, service);

    await tester.tap(find.text('Beri nilai'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('5 bintang'));
    await tester.pump();

    await tester.ensureVisible(find.text('Kirim penilaian'));
    await tester.tap(find.text('Kirim penilaian'));
    await tester.pumpAndSettle();

    expect(service.given['u2']?.score, 5);
    expect(find.text('2/2'), findsOneWidget);
    expect(find.text('Sudah'), findsNWidgets(2));
  });

  testWidgets('teks penilaian sudah ada bisa diubah', (tester) async {
    final service = _FakePeerReviewService();
    service.given['u1'] = const GivenReview(score: 4);
    await _pump(tester, service);

    await tester.tap(find.text('Sudah'));
    await tester.pumpAndSettle();

    expect(find.text('Simpan perubahan'), findsOneWidget);
    expect(find.byTooltip('4 bintang'), findsOneWidget);
  });
}
