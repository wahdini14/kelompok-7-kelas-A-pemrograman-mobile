import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';

/// Judul bagian dengan tautan di kanan, contoh: "Pelamar Terbaru | Lihat semua".
/// Jika [actionText] atau [onActionTap] kosong, tautan tidak ditampilkan.
/// Warna tautan bisa diatur; bawaannya hijau (Pemberi Kerja).
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onActionTap;
  final Color color;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionText,
    this.onActionTap,
    this.color = AppColors.employer,
  });

  @override
  Widget build(BuildContext context) {
    final hasAction = actionText != null && onActionTap != null;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        if (hasAction)
          InkWell(
            onTap: onActionTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Text(
                actionText!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          )
        else
          // Menjaga tinggi baris tetap sama saat tautan tidak ada
          const SizedBox(height: 32),
      ],
    );
  }
}