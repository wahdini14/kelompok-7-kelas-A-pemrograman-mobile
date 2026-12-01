import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';

/// Header hijau Beranda Pemberi Kerja: logo, sapaan, dan tiga kotak statistik.
/// Angka bernilai null tampil sebagai "–" (data sedang dimuat atau gagal dimuat).
class EmployerHeader extends StatelessWidget {
  final String greeting; // contoh: "Halo, Rina!"
  final int? newApplicants; // jumlah pelamar baru
  final int? activeJobs;
  final int? doneJobs;
  final VoidCallback onBellTap;

  const EmployerHeader({
    super.key,
    required this.greeting,
    required this.newApplicants,
    required this.activeJobs,
    required this.doneJobs,
    required this.onBellTap,
  });

  @override
  Widget build(BuildContext context) {
    const color = AppColors.employer;

    final String summary;
    if (newApplicants == null) {
      summary = 'Memuat data...';
    } else if (newApplicants == 0) {
      summary = 'Belum ada pelamar baru.';
    } else {
      summary = '$newApplicants pelamar baru menunggu keputusanmu.';
    }

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: color,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Stack(
        children: [
          // Lingkaran dekoratif kanan atas
          Positioned(
            top: -70,
            right: -60,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 14),
                  // Baris atas: logo, nama aplikasi, label peran, lonceng
                  Row(
                    children: [
                      const Icon(Icons.bolt_rounded,
                          color: Colors.white, size: 22),
                      const SizedBox(width: 6),
                      const Text(
                        'KerjaKilat',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Pemberi Kerja',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: onBellTap,
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    greeting,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    summary,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Tiga kotak statistik
                  Row(
                    children: [
                      Expanded(
                        child: _StatBox(
                            value: activeJobs, label: 'Postingan aktif'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child:
                            _StatBox(value: newApplicants, label: 'Pelamar baru'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatBox(value: doneJobs, label: 'Selesai'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu kotak statistik: angka besar dan keterangan di bawahnya.
class _StatBox extends StatelessWidget {
  final int? value;
  final String label;

  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value == null ? '–' : '$value',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
        ],
      ),
    );
  }
}