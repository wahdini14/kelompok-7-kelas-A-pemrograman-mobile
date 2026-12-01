import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';

/// Kartu kecil postingan aktif: judul, info pelamar dan durasi, upah.
class JobPostCard extends StatelessWidget {
  final String title;
  final String info; // contoh: "3 pelamar · 2 hari"
  final String wage; // contoh: "Rp150.000"
  final VoidCallback? onTap;

  const JobPostCard({
    super.key,
    required this.title,
    required this.info,
    required this.wage,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 1.5,
      shadowColor: Colors.black.withValues(alpha: 0.15),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                info,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textGrey,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                wage,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.employer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}