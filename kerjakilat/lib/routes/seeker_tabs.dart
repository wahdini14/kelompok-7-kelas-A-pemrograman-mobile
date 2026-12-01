import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Pindah antar-tab navigasi bawah Pencari Kerja.
/// 0 = Beranda, 1 = Lamaran, 2 = Pesan, 3 = Profil.
///
/// Dipakai oleh semua halaman yang punya SeekerBottomNav,
/// supaya perpindahan tab cukup diatur di satu tempat.
void openSeekerTab(BuildContext context, int index) {
  switch (index) {
    case 0:
      context.go('/home/job_seeker');
    case 1:
      context.go('/home/job_seeker/applications');
    case 2:
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            const SnackBar(content: Text('Halaman pesan belum tersedia.')));
    case 3:
      context.go('/home/job_seeker/profile');
  }
}
