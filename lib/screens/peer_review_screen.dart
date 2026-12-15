import 'package:flutter/material.dart';
import 'package:collab/utils/app_roles.dart';
import 'package:collab/utils/theme_context.dart';

import 'package:collab/models/group.dart';
import 'package:collab/services/peer_review_service.dart';
import 'package:collab/services/supabase_service.dart';
import 'package:collab/utils/dates.dart';
import 'package:collab/utils/theme.dart';
import 'package:collab/widgets/collab_ui.dart';
import 'package:collab/widgets/common_widgets.dart';
import 'package:collab/widgets/member_avatar.dart';

/// Hasil yang dikembalikan oleh bottom sheet "Nilai teman".
class ReviewResult {
  const ReviewResult({
    required this.rating,
    required this.highlights,
    required this.comment,
  });

  final int rating;
  final Set<String> highlights;
  final String comment;
}

/// Data tab Review: penilaian yang sudah saya beri minggu ini + feedback
/// anonim yang saya terima dari minggu-minggu sebelumnya.
class _ReviewsData {
  const _ReviewsData({required this.given, required this.feedback});

  final Map<String, GivenReview> given;
  final List<ReceivedFeedback> feedback;
}

/// Tab Review: beri nilai teman tiap minggu dan lihat feedback anonim.
///
/// Penilaian dibaca dari tabel `peer_reviews` lewat [PeerReviewService].
/// Hanya review minggu ini yang bisa diisi/diubah (aturan RLS di
/// `supabase/schema.sql`), minggu lalu terkunci dan tetap tampil sebagai
/// riwayat lewat RPC `my_peer_feedback`.
class PeerReviewScreen extends StatefulWidget {
  const PeerReviewScreen({
    super.key,
    required this.group,
    required this.members,
    this.service,
    this.myUserId,
  });

  final Group group;
  final List<Member> members;

  /// Diganti pada tes. Bawaan: [PeerReviewService] dengan Supabase.
  final PeerReviewService? service;

  /// Diganti pada tes. Bawaan: user yang sedang login.
  final String? myUserId;

  @override
  State<PeerReviewScreen> createState() => _PeerReviewScreenState();
}

class _PeerReviewScreenState extends State<PeerReviewScreen> {
  late final PeerReviewService _service = widget.service ?? PeerReviewService();
  late final String _me = widget.myUserId ?? currentUserId;
  late Future<_ReviewsData> _data = _load();

  /// Minggu feedback yang dipilih. null = minggu terbaru.
  DateTime? _pickedWeek;

  Future<_ReviewsData> _load() async {
    final results = await Future.wait([
      _service.fetchGivenThisWeek(widget.group.id),
      _service.fetchMyFeedback(widget.group.id),
    ]);
    return _ReviewsData(
      given: results[0] as Map<String, GivenReview>,
      feedback: results[1] as List<ReceivedFeedback>,
    );
  }

  void _reload() {
    setState(() {
      _data = _load();
    });
  }

  /// Teman yang bisa dinilai: mahasiswa lain, tanpa diri sendiri dan dosen.
  List<Member> get _peers => [
    for (final m in widget.members)
      if (m.role.isStudent && m.userId != _me) m,
  ];

  int _reviewedCountOf(Map<String, GivenReview> given) =>
      _peers.where((m) => given[m.userId] != null).length;

  Future<void> _rate(
    Member member,
    GivenReview? existing,
    int weekNumber,
  ) async {
    final result = await showRateMemberSheet(
      context,
      member: member,
      weekNumber: weekNumber,
      initialRating: existing?.score,
      initialComment: existing?.comment,
    );
    if (result == null || !mounted) return;

    try {
      if (existing == null) {
        await _service.submitReview(
          groupId: widget.group.id,
          revieweeId: member.userId,
          score: result.rating,
          comment: result.comment,
        );
      } else {
        await _service.updateReview(
          groupId: widget.group.id,
          revieweeId: member.userId,
          score: result.rating,
          comment: result.comment,
        );
      }
      if (!mounted) return;
      showMessage(
        context,
        existing == null
            ? 'Penilaian untuk ${member.fullName} terkirim'
            : 'Penilaian untuk ${member.fullName} diperbarui',
      );
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AsyncView<_ReviewsData>(
        future: _data,
        onRetry: _reload,
        builder: (context, data) {
          final now = DateTime.now();
          final currentWeek = DateTime.parse(weekStartUtc(now));

          // Minggu yang punya feedback + minggu ini, terbaru dulu.
          final weeks = <DateTime>{
            currentWeek,
            for (final f in data.feedback) DateTime.parse(f.weekStart),
          }.toList()..sort((a, b) => b.compareTo(a));

          // Nomor minggu dihitung dari kelompok dibuat. Kalau data lama belum
          // punya created_at, pakai minggu tertua yang diketahui.
          final anchor = widget.group.createdAt ?? weeks.last;
          int weekNumber(DateTime weekStart) =>
              weekNumberSince(anchor, weekStart);

          final selectedWeek = _pickedWeek ?? currentWeek;
          final feedbacks = [
            for (final f in data.feedback)
              if (_isSameDay(DateTime.parse(f.weekStart), selectedWeek)) f,
          ];
          final total = _peers.length;
          final reviewed = _reviewedCountOf(data.given);
          final isStudent = widget.group.myRole.isStudent;

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: TabPageList(
              children: [
                if (!isStudent)
                  const TabSection(
                    title: 'Review',
                    child: NoteBox(
                      'Peer review diisi oleh mahasiswa anggota kelompok. '
                      'Rekap skornya ada di tab Kontribusi.',
                    ),
                  )
                else ...[
                  SummaryCard(
                    icon: Icons.reviews_outlined,
                    title: 'Review minggu ke-${weekNumber(currentWeek)}',
                    value: '$reviewed/$total',
                    caption: 'teman sudah kamu nilai',
                    progress: total == 0 ? null : reviewed / total,
                    trailing: _DeadlineChip(closeAt: weekEndLocal(now)),
                    footer: const NoteBox(
                      'Penilaianmu anonim. Teman hanya melihat bintang dan komentar.',
                      icon: Icons.vpn_key_outlined,
                    ),
                  ),
                  TabSection(
                    title: 'Beri nilai teman',
                    child: _peers.isEmpty
                        ? const NoteBox(
                            'Belum ada teman lain di kelompok ini yang bisa dinilai.',
                          )
                        : _MemberRatingList(
                            members: _peers,
                            given: data.given,
                            onRate: (member) => _rate(
                              member,
                              data.given[member.userId],
                              weekNumber(currentWeek),
                            ),
                          ),
                  ),
                  TabSection(
                    title: 'Feedback untukmu',
                    trailing: DropdownPill<DateTime>(
                      label: 'Minggu ${weekNumber(selectedWeek)}',
                      items: [
                        for (final week in weeks)
                          (week, 'Minggu ${weekNumber(week)}'),
                      ],
                      onSelected: (week) => setState(() => _pickedWeek = week),
                    ),
                    child: feedbacks.isEmpty
                        ? const NoteBox(
                            'Belum ada feedback untuk minggu ini. Feedback dari '
                            'teman akan muncul di sini tanpa nama.',
                          )
                        : Column(
                            children: [
                              for (final item in feedbacks)
                                _FeedbackCard(item: item),
                            ],
                          ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ------------------------- BOTTOM SHEET -------------------------

/// Menampilkan bottom sheet "Nilai `nama`" dan mengembalikan [ReviewResult]
/// saat user menekan "Kirim penilaian" (null jika dibatalkan).
///
/// [initialRating] dan [initialComment] diisi kalau penilaian minggu ini sudah
/// ada, supaya nilainya bisa diubah tanpa mengetik ulang.
Future<ReviewResult?> showRateMemberSheet(
  BuildContext context, {
  required Member member,
  required int weekNumber,
  int? initialRating,
  String? initialComment,
}) {
  return showModalBottomSheet<ReviewResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.colors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => RateMemberSheet(
      member: member,
      weekNumber: weekNumber,
      initialRating: initialRating,
      initialComment: initialComment,
    ),
  );
}

class RateMemberSheet extends StatefulWidget {
  const RateMemberSheet({
    super.key,
    required this.member,
    required this.weekNumber,
    this.initialRating,
    this.initialComment,
  });

  final Member member;
  final int weekNumber;
  final int? initialRating;
  final String? initialComment;

  @override
  State<RateMemberSheet> createState() => _RateMemberSheetState();
}

class _RateMemberSheetState extends State<RateMemberSheet> {
  static const _highlightOptions = [
    'Tepat waktu',
    'Komunikatif',
    'Kualitas kerja',
    'Aktif di rapat',
  ];

  static const _ratingLabels = {
    1: 'Sangat kurang',
    2: 'Kurang',
    3: 'Cukup',
    4: 'Baik',
    5: 'Sangat baik',
  };

  late int _rating = widget.initialRating ?? 0;
  final Set<String> _highlights = {};
  late final _commentController = TextEditingController(
    text: widget.initialComment,
  );

  bool get _isEditing => widget.initialRating != null;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop(
      ReviewResult(
        rating: _rating,
        highlights: _highlights,
        comment: _commentController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MemberAvatar(
                  name: widget.member.fullName,
                  avatarUrl: widget.member.avatarUrl,
                  radius: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nilai ${widget.member.fullName}',
                        style: context.text.stat.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Review minggu ke-${widget.weekNumber} · anonim',
                        style: context.text.meta,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Center(
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(5, (i) {
                      final filled = i < _rating;
                      return IconButton(
                        onPressed: () => setState(() => _rating = i + 1),
                        iconSize: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        constraints: const BoxConstraints(),
                        tooltip: '${i + 1} bintang',
                        icon: Icon(
                          filled
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: filled
                              ? ItsColors.yellow
                              : context.colors.outlineVariant,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _rating == 0
                        ? 'Ketuk bintang untuk menilai'
                        : _ratingLabels[_rating]!,
                    style: context.text.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _rating == 0
                          ? context.colors.onSurfaceVariant
                          : context.colors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Yang menonjol (opsional)',
              style: TextStyle(
                fontFamily: AppFonts.text,
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: context.colors.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: _highlightOptions.map((label) {
                final selected = _highlights.contains(label);
                return FilterChip(
                  label: Text(label),
                  selected: selected,
                  showCheckmark: true,
                  selectedColor: context.colors.secondaryContainer,
                  backgroundColor: context.colors.card,
                  side: BorderSide(
                    color: selected
                        ? context.colors.secondaryContainer
                        : context.colors.outlineVariant,
                  ),
                  shape: const StadiumBorder(),
                  labelStyle: TextStyle(
                    color: selected
                        ? context.colors.onSecondaryContainer
                        : context.colors.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                  onSelected: (v) => setState(() {
                    v ? _highlights.add(label) : _highlights.remove(label);
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _commentController,
              maxLines: 3,
              minLines: 2,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Komentar (opsional)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _rating == 0 ? null : _submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52),
                    ),
                    child: Text(
                      _isEditing ? 'Simpan perubahan' : 'Kirim penilaian',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------- KOMPONEN -------------------------

/// Chip kuning "Tutup Min, 23.59" di kartu ringkasan.
class _DeadlineChip extends StatelessWidget {
  const _DeadlineChip({required this.closeAt});

  final DateTime closeAt;

  @override
  Widget build(BuildContext context) {
    final label = 'Tutup ${formatDayTime(closeAt).replaceAll(':', '.')}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: context.colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: context.text.label.copyWith(
          color: context.colors.onTertiaryContainer,
        ),
      ),
    );
  }
}

/// Daftar anggota + status penilaian minggu ini.
class _MemberRatingList extends StatelessWidget {
  const _MemberRatingList({
    required this.members,
    required this.given,
    required this.onRate,
  });

  final List<Member> members;
  final Map<String, GivenReview> given;
  final ValueChanged<Member> onRate;

  @override
  Widget build(BuildContext context) {
    return OutlinedList(
      children: [
        for (final member in members)
          _MemberRatingTile(
            member: member,
            review: given[member.userId],
            onRate: () => onRate(member),
          ),
      ],
    );
  }
}

class _MemberRatingTile extends StatelessWidget {
  const _MemberRatingTile({
    required this.member,
    required this.review,
    required this.onRate,
  });

  final Member member;
  final GivenReview? review;
  final VoidCallback onRate;

  @override
  Widget build(BuildContext context) {
    final score = review?.score;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: MemberAvatar(name: member.fullName, avatarUrl: member.avatarUrl),
      title: Text(
        member.fullName,
        style: context.text.rowTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: score == null
          ? Text('Belum dinilai', style: context.text.meta)
          : Padding(
              padding: const EdgeInsets.only(top: 2),
              child: _StarRow(score: score, size: 20),
            ),
      trailing: score == null
          ? FilledButton(
              onPressed: onRate,
              style: FilledButton.styleFrom(
                backgroundColor: context.colors.secondaryContainer,
                foregroundColor: context.colors.onSecondaryContainer,
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: const TextStyle(
                  fontFamily: AppFonts.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Beri nilai'),
            )
          : TextButton(
              onPressed: onRate,
              style: TextButton.styleFrom(
                foregroundColor: context.colors.onSurfaceVariant,
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                backgroundColor: context.colors.surfaceContainerHigh,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontFamily: AppFonts.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check, size: 16),
                  SizedBox(width: 4),
                  Text('Sudah'),
                ],
              ),
            ),
    );
  }
}

class _StarRow extends StatelessWidget {
  const _StarRow({required this.score, required this.size});

  final int score;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (i) => Icon(
          i < score ? Icons.star_rounded : Icons.star_border_rounded,
          size: size,
          color: i < score ? ItsColors.yellow : context.colors.outlineVariant,
        ),
      ),
    );
  }
}

/// Satu kartu feedback anonim yang diterima.
class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.item});

  final ReceivedFeedback item;

  @override
  Widget build(BuildContext context) {
    final comment = item.comment?.trim();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.inset,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.colors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StarRow(score: item.score, size: 20),
              const Spacer(),
              Text('Anonim', style: context.text.meta),
            ],
          ),
          if (comment != null && comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(comment, style: context.text.body),
          ],
        ],
      ),
    );
  }
}
