import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/user_role.dart';
import '../../services/application_service.dart';
import '../../services/employer_dashboard_controller.dart';
import '../../models/rating_model.dart';
import '../../services/job_service.dart';
import '../../services/rating_service.dart';
import '../../services/session_notifier.dart';
import '../../widgets/employer/applicant_tile.dart';
import '../../widgets/employer/employer_bottom_nav.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Halaman "Profil" Pemberi Kerja: identitas, statistik, info kontak, Keluar.
/// Rute: /home/employer/profile
class EmployerProfileScreen extends StatelessWidget {
  const EmployerProfileScreen({super.key});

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
      child: _EmployerProfileView(
        fullName: profile.fullName,
        phone: profile.phone,
      ),
    );
  }
}

class _EmployerProfileView extends StatelessWidget {
  final String fullName;
  final String phone;

  const _EmployerProfileView({required this.fullName, required this.phone});

  static const Color _red = Color(0xFFB3261E);
  static const Color _greenLight = Color(0xFFDDF3EC);

  void _onTab(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/home/employer');
      case 1:
        context.go('/home/employer/my-posts');
      case 2:
        context.go('/home/employer/messages');
      case 3:
        break; // sudah di halaman ini
    }
  }

  Future<void> _logout(BuildContext context) async {
    final session = context.read<SessionNotifier>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
            'Kamu perlu masuk lagi untuk melihat pelamar dan pesan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) await session.logout();
  }

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<EmployerDashboardController>();
    final topPadding = MediaQuery.paddingOf(context).top;

    // Angka tampil "-" selama data dimuat atau jika gagal dimuat
    final ready = !dash.isLoading && !dash.hasError;
    final done = ready ? dash.doneJobCount : null;
    final posted = ready ? dash.activeJobCount + dash.doneJobCount : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F4),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              Container(
                height: 150 + topPadding,
                decoration: const BoxDecoration(
                  color: AppColors.employer,
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(28)),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16, topPadding + 16, 16, 0),
                child: Column(
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Profil Saya',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildProfileCard(context, posted, done),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _card(
                  title: 'Info pemberi kerja',
                  child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(context.read<SessionNotifier>().profile?.uid)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final address = snapshot.data?.data()?['address'];
                      return Column(
                        children: [
                          _infoRow('Nomor HP', phone.isEmpty ? '-' : phone),
                          if (address is String && address.trim().isNotEmpty)
                            _infoRow('Alamat utama', address.trim()),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                _card(
                  title: 'Ulasan dari pekerja',
                  child: const Text(
                    'Belum ada ulasan.',
                    style: TextStyle(fontSize: 13, color: AppColors.textGrey),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 52,
                  child: TextButton.icon(
                    onPressed: () => _logout(context),
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFFFDE2E4),
                      foregroundColor: _red,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text(
                      'Keluar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/home/employer/new-job'),
        tooltip: 'Tawarkan pekerjaan',
        backgroundColor: AppColors.employer,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: EmployerBottomNav(
        currentIndex: 3,
        onTap: (index) => _onTab(context, index),
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, int? posted, int? done) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: const Color(0xFFFDE9A5),
            child: Text(
              ApplicantTile.initialsOf(fullName),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Color(0xFF7A5B00),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _greenLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Akun ${UserRole.employer.label}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.employer,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _statBox(posted == null ? '-' : '$posted', 'Diposting'),
              const SizedBox(width: 8),
              _statBox(done == null ? '-' : '$done', 'Selesai'),
              const SizedBox(width: 8),
              // Rata-rata bintang dari para pekerja, contoh "4,8"
              StreamBuilder<RatingSummary>(
                stream: context.read<RatingService>().watchSummaryFor(
                    context.read<SessionNotifier>().profile?.uid ?? ''),
                builder: (context, snapshot) =>
                    _statBox(snapshot.data?.display ?? '-', 'Penilaian'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: () => context.push('/home/employer/profile/edit'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.employer,
                side: const BorderSide(color: AppColors.employer, width: 1.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Ubah Profil',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.employer,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE3ECE7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}