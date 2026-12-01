import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/display_format.dart';
import '../../models/job_model.dart';
import '../../services/application_service.dart';
import '../../services/employer_dashboard_controller.dart';
import '../../services/job_service.dart';
import '../../services/session_notifier.dart';
import '../../widgets/employer/applicant_tile.dart';
import '../../widgets/employer/employer_bottom_nav.dart';
import '../../widgets/employer/employer_header.dart';
import '../../widgets/employer/job_post_card.dart';
import '../../widgets/employer/post_job_card.dart';
import '../../widgets/employer/section_header.dart';
import '../employer/my_posts_screen.dart';

/// Beranda (dashboard) Pemberi Kerja.
/// Membuat pengelola data (satu kali) lalu menampilkan tampilannya.
class EmployerHome extends StatelessWidget {
  const EmployerHome({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<SessionNotifier>().profile;

    // Profil kosong berarti sedang keluar; router segera memindahkan halaman.
    if (profile == null) return const Scaffold();

    return ChangeNotifierProvider<EmployerDashboardController>(
      create: (_) => EmployerDashboardController(
        jobService: context.read<JobService>(),
        applicationService: context.read<ApplicationService>(),
        employerId: profile.uid,
      ),
      child: _EmployerHomeView(fullName: profile.fullName),
    );
  }
}

class _EmployerHomeView extends StatelessWidget {
  final String fullName;

  const _EmployerHomeView({required this.fullName});

  // Jumlah maksimal postingan yang ditampilkan di Beranda
  static const int _maxJobsOnHome = 4;

  /// Mengambil nama depan dari nama lengkap: "Rina Putri" menjadi "Rina".
  String _firstName(String name) => name.trim().split(RegExp(r'\s+')).first;

  void _comingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$feature belum tersedia.')));
  }

  /// Sementara: menu Profil menampilkan data singkat dan tombol Keluar,
  /// sampai halaman Profil yang sebenarnya dibuat.
  void _openProfileSheet(BuildContext context) {
    final session = context.read<SessionNotifier>();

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
                  fullName,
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
    final dash = context.watch<EmployerDashboardController>();
    final name = _firstName(fullName);
    final greeting = name.isEmpty ? 'Halo!' : 'Halo, $name!';

    // Angka tampil "–" selama data dimuat atau jika gagal dimuat
    final ready = !dash.isLoading && !dash.hasError;

    // Membuka Form Tawarkan Pekerjaan
    void openJobForm() => context.push('/home/employer/new-job');

    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F4),
      body: SingleChildScrollView(
        child: Column(
          children: [
            EmployerHeader(
              greeting: greeting,
              newApplicants: ready ? dash.newApplicantCount : null,
              activeJobs: ready ? dash.activeJobCount : null,
              doneJobs: ready ? dash.doneJobCount : null,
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
                  _buildApplicants(context, dash),
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: 'Postingan Aktif',
                    actionText: 'Kelola',
                    onActionTap: () =>
                        _comingSoon(context, 'Halaman kelola postingan'),
                  ),
                  const SizedBox(height: 10),
                  _buildJobs(context, dash),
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
              break;

            case 1:
              context.push('/home/employer/my-posts');
              break;

            case 2:
              context.push('/home/employer/messages');
              break;

            case 3:
              _openProfileSheet(context);
              break;
          }
        },
      ),
    );
  }

  /// Bagian "Pelamar Terbaru": memuat, gagal, kosong, atau daftar.
  Widget _buildApplicants(
      BuildContext context, EmployerDashboardController dash) {
    if (dash.isLoading) return const _LoadingBox();
    if (dash.hasError) return _ErrorBox(onRetry: dash.start);

    final applications = dash.recentApplications;
    if (applications.isEmpty) {
      return const _EmptyBox(message: 'Belum ada pelamar.');
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          for (var i = 0; i < applications.length; i++) ...[
            ApplicantTile(
              name: applications[i].applicantName,
              subtitle: 'melamar ${applications[i].jobTitle} · '
                  '${timeAgo(applications[i].createdAt)}',
              // Rating belum ada: tidak ditampilkan
              colorIndex: i,
              onTap: () => _comingSoon(context, 'Detail lamaran'),
            ),
            if (i < applications.length - 1)
              const Divider(height: 1, color: Color(0xFFF0F1F6)),
          ],
        ],
      ),
    );
  }

  /// Bagian "Postingan Aktif": memuat, gagal, kosong, atau kartu dua kolom.
  Widget _buildJobs(BuildContext context, EmployerDashboardController dash) {
    if (dash.isLoading) return const _LoadingBox();
    if (dash.hasError) return _ErrorBox(onRetry: dash.start);

    final jobs = dash.activeJobs.take(_maxJobsOnHome).toList();
    if (jobs.isEmpty) {
      return const _EmptyBox(message: 'Kamu belum memiliki postingan pekerjaan.');
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Dua kolom dengan jarak 12 di tengah
        final cardWidth = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final JobModel job in jobs)
              SizedBox(
                width: cardWidth,
                child: JobPostCard(
                  title: job.title,
                  info: '${dash.applicantCountFor(job.id)} pelamar · '
                      '${job.durationText}',
                  wage: formatRupiah(job.wage),
                  onTap: () => _comingSoon(context, 'Halaman detail pekerjaan'),
                ),
              ),
          ],
        );
      },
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

/// Kotak putih berisi indikator loading.
class _LoadingBox extends StatelessWidget {
  const _LoadingBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: AppColors.employer,
          ),
        ),
      ),
    );
  }
}

/// Kotak pesan gagal memuat dengan tombol "Coba lagi".
class _ErrorBox extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorBox({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            'Gagal memuat data. Periksa koneksi internet lalu coba lagi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFFB3261E)),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Coba lagi',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFFB3261E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}