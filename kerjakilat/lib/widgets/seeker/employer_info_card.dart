import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../models/rating_model.dart';
import '../employer/applicant_tile.dart';

/// Kartu pemberi kerja di halaman detail: avatar, nama, jumlah pekerjaan
/// selesai, dan tombol pesan.
class EmployerInfoCard extends StatelessWidget {
  final String name;

  /// Jumlah pekerjaan selesai. Null = belum tersedia (tidak ditampilkan).
  final int? completedJobs;

  /// Penilaian dari para pekerja. Null atau 0 ulasan = tidak ditampilkan.
  final RatingSummary? rating;
  final VoidCallback onMessage;

  const EmployerInfoCard({
    super.key,
    required this.name,
    required this.completedJobs,
    this.rating,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    final parts = <String>[
      'Pemberi kerja',
      if (rating != null && rating!.count > 0)
        '★ ${rating!.display} (${rating!.count})',
      if (completedJobs != null) '$completedJobs pekerjaan selesai',
    ];
    final subtitle = parts.join(' · ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar inisial
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFDE9A5),
            ),
            child: Text(
              ApplicantTile.initialsOf(name),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF7A5B00),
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
                    fontSize: 14,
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
          const SizedBox(width: 10),
          // Tombol pesan
          Material(
            color: AppColors.seekerLight,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onMessage,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.chat_bubble_outline_rounded,
                    color: AppColors.seeker, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}