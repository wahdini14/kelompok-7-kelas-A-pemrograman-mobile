import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/job_category.dart';
import '../../models/user_role.dart';
import '../../services/session_notifier.dart';
import '../../widgets/employer/section_header.dart';
import '../../widgets/profile_sheet.dart';
import '../../widgets/seeker/category_filter_chips.dart';
import '../../widgets/seeker/greeting_card.dart';
import '../../widgets/seeker/job_search_bar.dart';
import '../../widgets/seeker/seeker_bottom_nav.dart';

/// Beranda Pencari Kerja.
/// Tahap 1: struktur tampilan. Daftar pekerjaan dari Firestore di Tahap 2.
class JobSeekerHome extends StatefulWidget {
  const JobSeekerHome({super.key});

  @override
  State<JobSeekerHome> createState() => _JobSeekerHomeState();
}

class _JobSeekerHomeState extends State<JobSeekerHome> {
  final _searchController = TextEditingController();

  JobCategory? _category; // null = Semua
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Mengambil nama depan dari nama lengkap: "Suci Rahma" menjadi "Suci".
  String _firstName(String name) => name.trim().split(RegExp(r'\s+')).first;

  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$feature belum tersedia.')));
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<SessionNotifier>().profile;

    // Profil kosong berarti sedang keluar; router segera memindahkan halaman.
    if (profile == null) return const Scaffold();

    final name = _firstName(profile.fullName);
    final greeting = name.isEmpty ? 'Halo!' : 'Halo, $name!';

    // Pesan kosong berbeda jika pengguna sedang mencari atau memfilter
    final emptyMessage = (_query.isEmpty && _category == null)
        ? 'Belum ada pekerjaan tersedia.'
        : 'Tidak ada pekerjaan yang cocok.';

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4FC),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baris atas: logo dan lonceng
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    const Icon(Icons.bolt_rounded,
                        color: AppColors.seeker, size: 22),
                    const SizedBox(width: 6),
                    const Text(
                      'KerjaKilat',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.seeker,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => _comingSoon('Notifikasi'),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(color: const Color(0xFFE4E6F4)),
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: AppColors.textDark,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GreetingCard(
                  greeting: greeting,
                  // Diganti jumlah pekerjaan baru dari Firestore di Tahap 2
                  summary: 'Temukan pekerjaan harian yang cocok untukmu.',
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: JobSearchBar(
                  controller: _searchController,
                  onChanged: (value) =>
                      setState(() => _query = value.trim()),
                  onFilterTap: () => _comingSoon('Filter lanjutan'),
                ),
              ),
              const SizedBox(height: 14),
              CategoryFilterChips(
                selected: _category,
                onChanged: (c) => setState(() => _category = c),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SectionHeader(
                  title: 'Pekerjaan Terbaru',
                  actionText: 'Lihat semua',
                  color: AppColors.seeker,
                  onActionTap: () => _comingSoon('Halaman semua pekerjaan'),
                ),
              ),
              const SizedBox(height: 10),
              // Diganti daftar pekerjaan dari Firestore di Tahap 2.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _EmptyBox(message: emptyMessage),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SeekerBottomNav(
        currentIndex: 0,
        onTap: (index) {
          switch (index) {
            case 0:
              break; // sudah di Beranda
            case 1:
              _comingSoon('Halaman lamaran');
            case 2:
              _comingSoon('Halaman pesan');
            case 3:
              showProfileSheet(
                context,
                fullName: profile.fullName,
                role: UserRole.jobSeeker,
              );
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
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