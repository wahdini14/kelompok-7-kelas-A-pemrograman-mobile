import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/category_style.dart';
import '../../core/display_format.dart';
import '../../models/job_model.dart';

/// Header biru halaman detail: tombol, ikon kategori, judul, dan status.
class JobDetailHeader extends StatelessWidget {
  final JobModel job;
  final VoidCallback onBack;
  final VoidCallback onBookmark;

  const JobDetailHeader({
    super.key,
    required this.job,
    required this.onBack,
    required this.onBookmark,
  });

  /// Teks dan warna label status pekerjaan.
  (String, Color) get _status {
    switch (job.status) {
      case JobModel.statusOpen:
        return ('Masih dibuka', const Color(0xFF22A05D));
      case JobModel.statusDone:
        return ('Selesai', const Color(0xFF6B7080));
      default:
        return ('Ditutup', const Color(0xFFC0392B));
    }
  }

  @override
  Widget build(BuildContext context) {
    final (statusText, statusColor) = _status;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.seeker,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baris atas: kembali, judul halaman, bookmark
              Row(
                children: [
                  _RoundButton(
                      icon: Icons.chevron_left_rounded, onTap: onBack),
                  const Expanded(
                    child: Text(
                      'Detail Pekerjaan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  _RoundButton(
                      icon: Icons.bookmark_border_rounded, onTap: onBookmark),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Kotak putih berisi ikon kategori
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(job.category.icon,
                        color: AppColors.seeker, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${job.category.label} · '
                          'Diposting ${timeAgo(job.createdAt)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Label status pekerjaan
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusText,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol bulat transparan di header.
class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.2),
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}