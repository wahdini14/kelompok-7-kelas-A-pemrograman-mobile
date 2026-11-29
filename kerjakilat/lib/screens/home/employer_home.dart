import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../services/session_notifier.dart';
import '../../widgets/employer/employer_bottom_nav.dart';
import '../../widgets/employer/employer_header.dart';
import '../../widgets/employer/post_job_card.dart';
import '../../widgets/employer/section_header.dart';

/// Beranda (dashboard) Pemberi Kerja.
/// Tahap 1: struktur tampilan. Data Firestore ditambahkan di tahap berikutnya.
class EmployerHome extends StatelessWidget {
  const EmployerHome({super.key});

  /// Mengambil nama depan dari nama lengkap: "Rina Putri" menjadi "Rina".
  String _firstName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.first;
  }

  void _comingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$feature belum tersedia.')));
  }

  /// Sementara: menu Profil menampilkan data singkat dan tombol Keluar,
  /// sampai halaman Profil yang sebenarnya dibuat.
  void _openProfileSheet(BuildContext context) {
    final session = context.read<SessionNotifier>();
    final profile = session.profile;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?.fullName ?? '',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pemberi Kerja',
                  style: TextStyle(fontSize: 13, color: AppColors.textGrey),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.employer,
                      side: const BorderSide(color: AppColors.employer),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Keluar'),
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      session.logout();
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<SessionNotifier>().profile;
    final name = profile == null ? '' : _firstName(profile.fullName);
    final greeting = name.isEmpty ? 'Halo!' : 'Halo, $name!';

    // Tombol "Tawarkan pekerjaan" disambungkan ke Form B4 saat form itu dibuat.
    void openJobForm() => _comingSoon(context, 'Form tawarkan pekerjaan');

    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F4),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Angka statistik masih 0; dihubungkan ke Firestore di Tahap 2.
            EmployerHeader(
              greeting: greeting,
              newApplicants: 0,
              activeJobs: 0,
              doneJobs: 0,
              onBellTap: () => _comingSoon(context, 'Notifikasi'),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PostJobCard(onTap: openJobForm),
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: 'Pelamar Terbaru',
                    actionText: 'Lihat semua',
                    onActionTap: () => _comingSoon(context, 'Halaman lamaran'),
                  ),
                  const SizedBox(height: 10),
                  // Diganti daftar pelamar dari Firestore di Tahap 3.
                  const _EmptyBox(message: 'Belum ada pelamar.'),
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: 'Postingan Aktif',
                    actionText: 'Kelola',
                    onActionTap: () =>
                        _comingSoon(context, 'Halaman kelola postingan'),
                  ),
                  const SizedBox(height: 10),
                  // Diganti daftar pekerjaan dari Firestore di Tahap 4.
                  const _EmptyBox(
                    message: 'Kamu belum memiliki postingan pekerjaan.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: openJobForm,
        tooltip: 'Tawarkan pekerjaan',
        backgroundColor: AppColors.employer,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: EmployerBottomNav(
        currentIndex: 0,
        onTap: (index) {
          switch (index) {
            case 0:
              break; // sudah di Beranda
            case 1:
              _comingSoon(context, 'Halaman postingan');
            case 2:
              _comingSoon(context, 'Halaman pesan');
            case 3:
              _openProfileSheet(context);
          }
        },
      ),
    );
  }
}

/// Kotak putih berisi teks untuk keadaan data kosong.
class _EmptyBox extends StatelessWidget {
  final String message;

  const _EmptyBox({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
      ),
    );
  }
}