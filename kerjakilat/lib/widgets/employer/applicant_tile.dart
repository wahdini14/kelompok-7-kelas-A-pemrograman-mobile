import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';

/// Satu baris pelamar: avatar inisial, nama, keterangan, dan rating (jika ada).
class ApplicantTile extends StatelessWidget {
  final String name;
  final String subtitle; // contoh: "melamar Tukang cat pagar · 1 jam lalu"
  final double? rating; // null = tidak ditampilkan
  final int colorIndex; // memilih warna avatar
  final VoidCallback? onTap;

  const ApplicantTile({
    super.key,
    required this.name,
    required this.subtitle,
    this.rating,
    this.colorIndex = 0,
    this.onTap,
  });

  // Pasangan warna (latar, huruf) untuk avatar
  static const List<List<Color>> _palette = [
    [Color(0xFFE8EAFB), Color(0xFF5060E0)],
    [Color(0xFFDDF3EC), Color(0xFF109276)],
    [Color(0xFFFDE9A5), Color(0xFF7A5B00)],
  ];

  /// "Suci Khairunnisa" menjadi "SK".
  static String initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _palette[colorIndex % _palette.length];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: colors[0]),
              child: Text(
                initialsOf(name),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: colors[1],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textGrey,
                    ),
                  ),
                ],
              ),
            ),
            if (rating != null) ...[
              const SizedBox(width: 8),
              const Icon(Icons.star_rounded,
                  size: 16, color: Color(0xFFF5B800)),
              const SizedBox(width: 2),
              Text(
                rating!.toStringAsFixed(1).replaceAll('.', ','),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}