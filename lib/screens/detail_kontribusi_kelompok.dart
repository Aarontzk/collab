import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:collab/models/contribution.dart';
import 'package:collab/models/group.dart';
import 'package:collab/models/task.dart';
import 'package:collab/screens/detail_kontribusi_anggota.dart';
import 'package:collab/screens/pratinjau_laporan_kontribusi.dart';
import 'package:collab/utils/contribution_math.dart';
import 'package:collab/utils/theme.dart';
import 'package:collab/utils/theme_context.dart';
import 'package:collab/widgets/collab_ui.dart';
import 'package:collab/widgets/contribution_chart.dart';
import 'package:collab/widgets/contribution_nav_bar.dart';
import 'package:collab/widgets/member_avatar.dart';

/// Halaman Kontribusi satu kelompok: porsi adil, grafik skor, dan komposisi.
class DetailKontribusiKelompokScreen extends StatefulWidget {
  const DetailKontribusiKelompokScreen({
    super.key,
    required this.group,
    required this.scores,
    this.tasks = const [],
    this.totalMeetings = 0,
    this.onTabSelected,
  });

  final Group group;

  /// Hasil RPC `contribution_scores(gid)`, sudah urut skor menurun.
  final List<ContributionScore> scores;

  /// Semua tugas kelompok, untuk rincian di halaman detail anggota.
  final List<Task> tasks;

  /// Jumlah rapat kelompok, untuk tabel "Hadir x/y" di laporan.
  final int totalMeetings;

  /// Kalau diisi, tab lain di navigasi bawah meneruskan indeksnya.
  final ValueChanged<int>? onTabSelected;

  @override
  State<DetailKontribusiKelompokScreen> createState() =>
      _DetailKontribusiKelompokScreenState();
}

class _DetailKontribusiKelompokScreenState
    extends State<DetailKontribusiKelompokScreen> {
  int _tab = 0;

  ContributionTotals get _totals => ContributionTotals.of(widget.scores);

  /// Jumlah anggota diambil dari hasil RPC kontribusi supaya sama di semua
  /// jalur masuk (daftar kelompok maupun tab Kontribusi di dalam kelompok).
  /// `group.studentCount` bisa 0 kalau objek grup belum membawa daftar anggota.
  int get _memberCount {
    final count = _totals.memberCount;
    return count > 0 ? count : widget.group.studentCount;
  }

  double get _fairShare {
    final fair = _totals.fairShare;
    if (fair > 0) return fair;
    final count = _memberCount;
    return count == 0 ? 0 : 100 / count;
  }

  int get _attentionCount =>
      widget.scores.where((score) => score.needsAttention).length;

  Future<void> _showExport() async {
    final days = await showCollabSheet<int>(
      context,
      builder: (_) => _ExportSheet(group: widget.group),
    );
    if (days == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PratinjauLaporanKontribusiScreen(
          group: widget.group,
          scores: widget.scores,
          tasks: widget.tasks,
          periodDays: days,
          totalMeetings: widget.totalMeetings,
        ),
      ),
    );
  }

  Future<void> _showFormula() => showCollabSheet<void>(
    context,
    scrollable: true,
    builder: (_) => _FormulaSheet(
      memberCount: _memberCount,
      fairShare: _fairShare,
    ),
  );

  void _openMember(ContributionScore score) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailKontribusiAnggotaScreen(
          group: widget.group,
          scores: widget.scores,
          score: score,
          tasks: widget.tasks,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Text(
          widget.group.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        titleTextStyle: tt.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: cs.primary,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kontribusi',
                  style: tt.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _showExport,
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Ekspor PDF'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: cs.onSurface,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: const StadiumBorder(),
                  side: BorderSide(color: cs.outlineVariant),
                  textStyle: tt.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _FairShareCard(
            fairShare: _fairShare,
            warning: warningOf(_fairShare),
            memberCount: _memberCount,
            attentionCount: _attentionCount,
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _showFormula,
              style: FilledButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: tt.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Cara Menghitung Skor'),
            ),
          ),
          const SizedBox(height: 16),
          _SegmentTabs(
            value: _tab,
            onChanged: (value) => setState(() => _tab = value),
          ),
          const SizedBox(height: 16),
          if (_tab == 0)
            ..._perMember()
          else
            _CompositionTab(
              scores: widget.scores,
              memberCount: _memberCount,
              fairShare: _fairShare,
            ),
        ],
      ),
      bottomNavigationBar: widget.onTabSelected == null
          ? null
          : ContributionNavBar(onSelected: widget.onTabSelected),
    );
  }

  List<Widget> _perMember() {
    if (widget.scores.isEmpty) {
      return const [
        NoteBox(
          'Skor kontribusi belum bisa dihitung. Selesaikan tugas, hadiri '
          'rapat, atau isi peer review dulu.',
        ),
      ];
    }
    return [
      _ChartCard(
        scores: widget.scores,
        totals: _totals,
        onTapMember: _openMember,
      ),
      const SizedBox(height: 16),
      _MemberListCard(
        group: widget.group,
        scores: widget.scores,
        totals: _totals,
        totalMeetings: widget.totalMeetings,
        onTapMember: _openMember,
      ),
    ];
  }
}

class _FairShareCard extends StatelessWidget {
  const _FairShareCard({
    required this.fairShare,
    required this.warning,
    required this.memberCount,
    required this.attentionCount,
  });

  final double fairShare;
  final double warning;
  final int memberCount;
  final int attentionCount;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.surfaceContainerHigh),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Porsi adil',
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      percentText(fairShare),
                      style: tt.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '100% ÷ $memberCount anggota',
                      style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Batas peringatan',
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      percentText(warning),
                      style: tt.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.error,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '50% × porsi adil',
                      style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (attentionCount > 0) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: cs.surfaceContainerHigh),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 17,
                  color: cs.error,
                ),
                const SizedBox(width: 6),
                Text(
                  '$attentionCount anggota perlu perhatian',
                  style: tt.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.error,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentTabs extends StatelessWidget {
  const _SegmentTabs({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Segment(
              label: 'Per anggota',
              active: value == 0,
              onTap: () => onChanged(0),
            ),
          ),
          Expanded(
            child: _Segment(
              label: 'Komposisi',
              active: value == 1,
              onTap: () => onChanged(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    final radius = BorderRadius.circular(100);
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? cs.secondaryContainer : cs.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (active) ...[
                  Icon(
                    Icons.check,
                    size: 18,
                    color: cs.onSecondaryContainer,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: tt.labelLarge?.copyWith(
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                    color: active ? cs.onSecondaryContainer : cs.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.scores,
    required this.totals,
    required this.onTapMember,
  });

  final List<ContributionScore> scores;
  final ContributionTotals totals;
  final ValueChanged<ContributionScore> onTapMember;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final t = context.text;
    final tt = context.textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.surfaceContainerHigh),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Skor per anggota', style: t.section),
          const SizedBox(height: 2),
          Text(
            'Panjang bar = skor total, warna = asal skornya.',
            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (var i = 0; i < ContributionBarChart.partColors.length; i++)
                _LegendDot(
                  color: ContributionBarChart.partColors[i],
                  label: ContributionBarChart.partLabels[i],
                ),
            ],
          ),
          const SizedBox(height: 12),
          ContributionBarChart(
            scores: scores,
            totals: totals,
            onTapMember: onTapMember,
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _MemberListCard extends StatelessWidget {
  const _MemberListCard({
    required this.group,
    required this.scores,
    required this.totals,
    required this.totalMeetings,
    required this.onTapMember,
  });

  final Group group;
  final List<ContributionScore> scores;
  final ContributionTotals totals;
  final int totalMeetings;
  final ValueChanged<ContributionScore> onTapMember;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final t = context.text;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.surfaceContainerHigh),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Rincian per anggota', style: t.section),
          const SizedBox(height: 4),
          for (final score in scores)
            _MemberSummaryRow(
              score: score,
              avatarUrl: group.members.byId(score.userId)?.avatarUrl,
              fairShare: totals.fairShare,
              totalMeetings: totalMeetings,
              onTap: () => onTapMember(score),
            ),
        ],
      ),
    );
  }
}

class _MemberSummaryRow extends StatelessWidget {
  const _MemberSummaryRow({
    required this.score,
    required this.avatarUrl,
    required this.fairShare,
    required this.totalMeetings,
    required this.onTap,
  });

  final ContributionScore score;
  final String? avatarUrl;
  final double fairShare;
  final int totalMeetings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    final label = scoreLabel(score.contributionPct, fairShare);
    final accent = score.needsAttention ? cs.error : cs.onSurface;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MemberAvatar(
              name: score.fullName,
              avatarUrl: avatarUrl,
              radius: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          score.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        percentText(score.contributionPct),
                        style: tt.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: tt.bodySmall?.copyWith(color: cs.onSurface),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _MetricColumn(
                        label: 'Tugas',
                        value: '${decimalText(score.taskPoints, 1)} poin',
                      ),
                      _MetricColumn(
                        label: 'Hadir',
                        value: totalMeetings > 0
                            ? '${score.meetingsAttended}/$totalMeetings'
                            : '${score.meetingsAttended}',
                      ),
                      _MetricColumn(
                        label: 'Review',
                        value: decimalText(score.peerAvg, 1),
                      ),
                      _MetricColumn(
                        label: 'Validasi',
                        value: '${score.validationsGiven}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompositionTab extends StatelessWidget {
  const _CompositionTab({
    required this.scores,
    required this.memberCount,
    required this.fairShare,
  });

  final List<ContributionScore> scores;
  final int memberCount;
  final double fairShare;

  @override
  Widget build(BuildContext context) {
    if (scores.isEmpty) {
      return const NoteBox(
        'Belum ada skor untuk dibagi. Komposisi muncul setelah ada tugas, '
        'rapat, atau peer review.',
      );
    }
    final cs = context.colors;
    final t = context.text;
    final tt = context.textTheme;
    // palet data grafik
    final palette = [
      cs.primary,
      cs.secondary,
      const Color(0xFF4C9BC7),
      const Color(0xFF5C6FA8),
      cs.secondaryFixedDim,
      ItsColors.yellow,
    ];
    final colors = [
      for (var i = 0; i < scores.length; i++)
        scores[i].needsAttention
            ? cs.error
            : palette[i % palette.length],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.surfaceContainerHigh),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pembagian 100% kelompok', style: t.section),
              const SizedBox(height: 2),
              Text(
                'Gambaran cepat untuk dosen dan ketua.',
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              Center(
                child: SizedBox.square(
                  dimension: 176,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size.square(176),
                        painter: _DonutPainter(
                          values: [
                            for (final score in scores) score.contributionPct,
                          ],
                          colors: colors,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$memberCount',
                            style: tt.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'anggota',
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < scores.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: colors[i],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          scores[i].fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        percentText(scores[i].contributionPct),
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scores[i].needsAttention
                              ? cs.error
                              : cs.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _LabelMeaningCard(fairShare: fairShare),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.values, required this.colors});

  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, value) => sum + value);
    if (total <= 0) return;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - 13,
    );
    const stroke = 22.0;
    const gap = 0.03;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      if (sweep <= 0) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = colors[i];
      canvas.drawArc(
        rect,
        start + gap / 2,
        math.max(0, sweep - gap),
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.colors != colors;
}

class _LabelMeaningCard extends StatelessWidget {
  const _LabelMeaningCard({required this.fairShare});

  final double fairShare;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final t = context.text;
    final tt = context.textTheme;
    final high = fairShare * 1.25;
    final balanced = fairShare * 0.9;
    final warning = warningOf(fairShare);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.surfaceContainerHigh),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Arti label', style: t.section),
          const SizedBox(height: 2),
          Text(
            'Skor dibandingkan dengan porsi adil (${percentText(fairShare)}), '
            'jadi tetap adil berapa pun jumlah anggotanya.',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          _LabelMeaningRow(
            title: 'Kontribusi tinggi',
            rule: '≥ 1,25 × porsi adil',
            range: '≥ ${percentText(high)}',
          ),
          Divider(height: 1, color: cs.surfaceContainerHigh),
          _LabelMeaningRow(
            title: 'Seimbang',
            rule: '0,9 sampai < 1,25 × porsi adil',
            range: '${percentText(balanced)}–${percentText(high - 0.1)}',
          ),
          Divider(height: 1, color: cs.surfaceContainerHigh),
          _LabelMeaningRow(
            title: 'Di bawah rata-rata',
            rule: '0,5 sampai < 0,9 × porsi adil',
            range: '${percentText(warning)}–${percentText(balanced - 0.1)}',
          ),
          Divider(height: 1, color: cs.surfaceContainerHigh),
          _LabelMeaningRow(
            title: 'Perlu perhatian',
            rule: '< 0,5 × porsi adil',
            range: '< ${percentText(warning)}',
          ),
          const SizedBox(height: 12),
          Text(
            'Label hanya alat bantu. Keputusan nilai akhir tetap di dosen.',
            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _LabelMeaningRow extends StatelessWidget {
  const _LabelMeaningRow({
    required this.title,
    required this.rule,
    required this.range,
  });

  final String title;
  final String rule;
  final String range;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  rule,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            range,
            style: tt.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.group});

  final Group group;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  int _days = 0;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SheetTitle(title: 'Ekspor laporan PDF', subtitle: widget.group.name),
        const SizedBox(height: 16),
        Text(
          'Periode',
          style: tt.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        _PeriodRow(
          label: 'Seluruh proyek',
          selected: _days == 0,
          onTap: () => setState(() => _days = 0),
        ),
        _PeriodRow(
          label: '30 hari terakhir',
          selected: _days == 30,
          onTap: () => setState(() => _days = 30),
        ),
        const SizedBox(height: 12),
        const _InfoNote(
          'Laporan mencantumkan tanggal cetak dan catatan bahwa skor adalah '
          'alat bantu penilaian.',
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(_days),
            icon: const Icon(Icons.download_outlined, size: 20),
            label: const Text('Buat PDF'),
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PeriodRow extends StatelessWidget {
  const _PeriodRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 22,
              color: selected ? cs.primary : cs.outlineVariant,
            ),
            const SizedBox(width: 14),
            Text(
              label,
              style: tt.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
                color: cs.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormulaSheet extends StatelessWidget {
  const _FormulaSheet({required this.memberCount, required this.fairShare});

  final int memberCount;
  final double fairShare;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    final warning = warningOf(fairShare);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SheetTitle(
            title: 'Cara menghitung skor',
            subtitle:
                'Skor menunjukkan seberapa besar bagianmu dari total kerja '
                'kelompok.',
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              children: [
                _WeightRow('Porsi tugas', '× 60%', first: true),
                _WeightRow('Porsi kehadiran', '× 15%'),
                _WeightRow('Porsi peer review', '× 15%'),
                _WeightRow('Porsi validasi', '× 10%'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Porsi = nilai anggota ÷ total nilai semua anggota di komponen '
            'itu. Keempat hasilnya dijumlah jadi skor kontribusi.',
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Text(
            'Nilai tiap komponen',
            style: tt.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          const _Bullet('Tugas: ringan 1, sedang 2, berat 3 poin'),
          const _Bullet('Hanya tugas berstatus Disetujui yang dihitung'),
          const _Bullet('Tugas terlambat dikali 0,7'),
          const _Bullet('Peer review yang belum diisi dianggap 3,0'),
          const SizedBox(height: 16),
          Text(
            'Porsi adil dan peringatan',
            style: tt.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          _Bullet(
            'Porsi adil = 100% ÷ jumlah anggota ($memberCount anggota = '
            '${percentText(fairShare)})',
          ),
          _Bullet(
            'Tanda peringatan muncul kalau skor di bawah 50% porsi adil '
            '(${percentText(warning)})',
          ),
          const SizedBox(height: 16),
          const _InfoNote(
            'Skor hanya alat bantu. Keputusan nilai akhir tetap di dosen.',
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Mengerti'),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightRow extends StatelessWidget {
  const _WeightRow(this.label, this.weight, {this.first = false});

  final String label;
  final String weight;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        border: first
            ? null
            : Border(top: BorderSide(color: cs.surfaceContainerHigh)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: tt.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
                color: cs.onSurface,
              ),
            ),
          ),
          Text(
            weight,
            style: tt.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 14,
            child: Text(
              '•',
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 18, color: cs.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle({required this.title, required this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 32,
            height: 4,
            decoration: BoxDecoration(
              color: cs.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: tt.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: cs.onSurface,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}
