import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/display_format.dart';
import '../../models/application_model.dart';
import '../employer/applicant_tile.dart';

/// Tampilan tiap status lamaran dari sisi Pencari Kerja:
/// label, warna label, dan warna avatar.
class ApplicationStatusStyle {
  final String label;
  final Color badgeBg;
  final Color badgeText;

  const ApplicationStatusStyle(this.label, this.badgeBg, this.badgeText);

  static ApplicationStatusStyle of(String status) => switch (status) {
        ApplicationModel.statusAccepted => const ApplicationStatusStyle(
            'Diterima', Color(0xFFDDF3EC), Color(0xFF0E7A60)),
        ApplicationModel.statusDone => const ApplicationStatusStyle(
            'Selesai', Color(0xFFEDEFF5), Color(0xFF4A4F63)),
        ApplicationModel.statusRejected => const ApplicationStatusStyle(
            'Ditolak', Color(0xFFFDE2E4), Color(0xFFB3261E)),
        _ => const ApplicationStatusStyle(
            'Dilamar', Color(0xFFFDE9A5), Color(0xFF7A5B00)),
      };
}

/// Kartu satu lamaran di halaman "Lamaran Saya" (A5).
class ApplicationCard extends StatelessWidget {
  final ApplicationModel application;
  final VoidCallback? onTap;

  /// Bintang yang sudah KAMU berikan untuk lamaran ini (null = belum menilai).
  final int? myStars;

  /// Tombol tambahan di bawah kartu, misalnya "Konfirmasi Selesai"
  /// atau "Beri Nilai". Null = tanpa tombol.
  final Widget? action;

  const ApplicationCard({
    super.key,
    required this.application,
    this.onTap,
    this.myStars,
    this.action,
  });

  /// Keterangan di baris bawah kartu, sesuai status.
  String get _note => switch (application.status) {
        ApplicationModel.statusAccepted => 'Diterima · hubungi lewat chat',
        ApplicationModel.statusDone => myStars == null
            ? 'Selesai · belum dinilai'
            : 'Selesai · dinilai $myStars bintang',
        ApplicationModel.statusRejected => 'Posisi sudah terisi',
        _ => 'Dilamar ${timeAgo(application.createdAt)} · menunggu tinjauan',
      };

  @override
  Widget build(BuildContext context) {
    final style = ApplicationStatusStyle.of(application.status);
    final subtitle = application.jobLocation.isEmpty
        ? application.employerDisplayName
        : '${application.employerDisplayName} · ${application.jobLocation}';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 1.5,
      shadowColor: Colors.black.withValues(alpha: 0.15),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar inisial pemberi kerja, warnanya mengikuti status
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: style.badgeBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ApplicantTile.initialsOf(application.employerDisplayName),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: style.badgeText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          application.jobTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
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
                  const SizedBox(width: 8),
                  _StatusBadge(style: style),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    application.wage > 0 ? formatRupiah(application.wage) : '-',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.seeker,
                    ),
                  ),
                ],
              ),
              if (action != null) ...[
                const SizedBox(height: 12),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol lebar berwarna lembut di dalam kartu (desain A9 & A12).
class CardActionButton extends StatelessWidget {
  final String label;
  final Widget icon;
  final VoidCallback? onPressed;

  const CardActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 40,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: icon,
        label: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        style: TextButton.styleFrom(
          backgroundColor: AppColors.seekerLight,
          foregroundColor: AppColors.seeker,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final ApplicationStatusStyle style;

  const _StatusBadge({required this.style});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: style.badgeBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        style.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: style.badgeText,
        ),
      ),
    );
  }
}
