import 'package:flutter/material.dart';

import 'package:collab/utils/theme_context.dart';

/// Tipografi kit M3 untuk beranda, diturunkan dari textTheme & colorScheme.
class HomeText {
  HomeText(ThemeData theme) : _cs = theme.colorScheme, _tt = theme.textTheme;

  final ColorScheme _cs;
  final TextTheme _tt;

  /// Judul halaman besar.
  TextStyle get pageTitle => (_tt.titleLarge ?? const TextStyle()).copyWith(
    fontWeight: FontWeight.w700,
    color: _cs.onSurface,
  );

  /// Judul section.
  TextStyle get section => (_tt.titleMedium ?? const TextStyle()).copyWith(
    fontWeight: FontWeight.w700,
    color: _cs.onSurface,
  );

  TextStyle get headline =>
      (_tt.bodyLarge ?? const TextStyle()).copyWith(color: _cs.onSurface);

  TextStyle get supporting => (_tt.bodyMedium ?? const TextStyle()).copyWith(
    color: _cs.onSurfaceVariant,
  );

  /// Judul kartu (nama kelompok, angka utama).
  TextStyle get cardTitle => (_tt.titleSmall ?? const TextStyle()).copyWith(
    fontWeight: FontWeight.w700,
    color: _cs.onSurface,
  );

  /// Teks keterangan kecil.
  TextStyle get meta => (_tt.bodySmall ?? const TextStyle()).copyWith(
    color: _cs.onSurfaceVariant,
  );

  /// Label pill/chip.
  TextStyle get label => (_tt.labelMedium ?? const TextStyle()).copyWith(
    fontWeight: FontWeight.w500,
    color: _cs.onSurfaceVariant,
  );

  TextStyle get trailing => (_tt.labelMedium ?? const TextStyle()).copyWith(
    fontWeight: FontWeight.w500,
    color: _cs.onSurfaceVariant,
  );
}

extension HomeTextContext on BuildContext {
  HomeText get homeText => HomeText(Theme.of(this));
}

/// Judul section seperti contoh kit: teks saja, tanpa kalimat penjelas.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Text(
        text,
        style: tt.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: cs.onSurface,
        ),
      ),
    );
  }
}

/// "List item" kit (2 line, Leading=Monogram): inisial, judul, satu baris pendek.
class MonogramTile extends StatelessWidget {
  const MonogramTile({
    super.key,
    required this.initial,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final String initial;
  final String title;
  final String subtitle;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.colors;
    final tt = context.textTheme;
    final label = trailing;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: const RoundedRectangleBorder(),
      onTap: onTap,
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: cs.primaryContainer,
        child: Text(
          initial.characters.first.toUpperCase(),
          style: tt.bodyLarge?.copyWith(
            color: cs.onPrimaryContainer,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      title: Text(
        title,
        style: tt.bodyLarge?.copyWith(color: cs.onSurface),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        subtitle,
        style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
      ),
      trailing: label == null
          ? null
          : Text(
              label,
              style: tt.labelMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: cs.onSurfaceVariant,
              ),
            ),
    );
  }
}
