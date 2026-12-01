import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/display_format.dart';
import '../../models/user_role.dart';
import '../../services/job_service.dart';
import '../../services/seeker_home_controller.dart';
import '../../services/session_notifier.dart';
import '../../widgets/employer/section_header.dart';
import '../../widgets/profile_sheet.dart';
import '../../widgets/seeker/category_filter_chips.dart';
import '../../widgets/seeker/greeting_card.dart';
import '../../widgets/seeker/job_list_card.dart';
import '../../widgets/seeker/job_search_bar.dart';
import '../../widgets/seeker/seeker_bottom_nav.dart';
import '../../widgets/state_boxes.dart';

/// Beranda Pencari Kerja.
/// Membuat pengelola data (satu kali) lalu menampilkan tampilannya.
class JobSeekerHome extends StatelessWidget {
  const JobSeekerHome({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<SessionNotifier>().profile;

    // Profil kosong berarti sedang keluar; router segera memindahkan halaman.
    if (profile == null) return const Scaffold();

    return ChangeNotifierProvider<SeekerHomeController>(
      create: (_) => SeekerHomeController(
        jobService: context.read<JobService>(),
      ),
      child: _SeekerHomeView(fullName: profile.fullName),
    );
  }
}

class _SeekerHomeView extends StatefulWidget {
  final String fullName;

  const _SeekerHomeView({required this.fullName});

  @override
  State<_SeekerHomeView> createState() => _SeekerHomeViewState();
}

class _SeekerHomeViewState extends State<_SeekerHomeView> {
  final _searchController = TextEditingController();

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

  /// Kalimat ringkas di kartu sapaan, dihitung dari data sebenarnya.
  String _summary(SeekerHomeController home) {
    if (home.hasError) return 'Gagal memuat pekerjaan.';
    if (home.isLoading) return 'Memuat pekerjaan...';
    final count = home.newTodayCount;
    return count == 0
        ? 'Belum ada pekerjaan baru hari ini.'
        : 'Ada $count pekerjaan baru hari ini.';
  }

  @override
  Widget build(BuildContext context) {
    final home = context.watch<SeekerHomeController>();
    final name = _firstName(widget.fullName);
    final greeting = name.isEmpty ? 'Halo!' : 'Halo, $name!';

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
                  summary: _summary(home),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: JobSearchBar(
                  controller: _searchController,
                  onChanged: home.setQuery,
                  onFilterTap: () => _comingSoon('Filter lanjutan'),
                ),
              ),
              const SizedBox(height: 14),
              CategoryFilterChips(
                selected: home.category,
                onChanged: home.setCategory,
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SectionHeader(
                  title: 'Pekerjaan Terbaru',
                  color: AppColors.seeker,
                  // Tautan hanya muncul jika hasil lebih dari 5
                  actionText: home.canExpand
                      ? (home.showAll ? 'Lihat sedikit' : 'Lihat semua')
                      : null,
                  onActionTap: home.canExpand ? home.toggleShowAll : null,
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildJobs(home),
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
              context.go('/home/job_seeker/applications');
            case 2:
              _comingSoon('Halaman pesan');
            case 3:
              showProfileSheet(
                context,
                fullName: widget.fullName,
                role: UserRole.jobSeeker,
              );
          }
        },
      ),
    );
  }

  /// Daftar pekerjaan: memuat, gagal, kosong, atau kartu-kartu pekerjaan.
  Widget _buildJobs(SeekerHomeController home) {
    if (home.isLoading) return const LoadingBox(color: AppColors.seeker);
    if (home.hasError) return ErrorBox(onRetry: home.start);

    final jobs = home.visibleJobs;
    if (jobs.isEmpty) {
      return EmptyBox(
        message: home.hasAnyJobs
            ? 'Tidak ada pekerjaan yang cocok.'
            : 'Belum ada pekerjaan tersedia.',
      );
    }

    return Column(
      children: [
        for (var i = 0; i < jobs.length; i++) ...[
          JobListCard(
            title: jobs[i].title,
            category: jobs[i].category,
            postedAgo: timeAgo(jobs[i].createdAt),
            location: jobs[i].location,
            duration: jobs[i].durationText,
            wage: formatRupiah(jobs[i].wage),
            // Jarak belum ditampilkan: fitur lokasi belum ada
            onTap: () => context.push('/home/job_seeker/job/${jobs[i].id}'),
          ),
          if (i < jobs.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}