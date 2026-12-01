import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/display_format.dart';
import '../../models/application_model.dart';
import '../../models/job_model.dart';
import '../../models/rating_model.dart';
import '../../services/application_service.dart';
import '../../services/job_service.dart';
import '../../services/profile_service.dart';
import '../../services/rating_service.dart';
import '../../services/session_notifier.dart';
import '../../widgets/chat/open_chat.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/seeker/detail_info_card.dart';
import '../../widgets/seeker/employer_info_card.dart';
import '../../widgets/seeker/job_detail_header.dart';
import '../../widgets/state_boxes.dart';

/// Halaman Detail Pekerjaan (A4).
/// Membaca satu dokumen pekerjaan dari Firestore secara langsung,
/// sehingga perubahan (misalnya status) tampil tanpa menyegarkan.
class JobDetailScreen extends StatefulWidget {
  final String jobId;

  const JobDetailScreen({super.key, required this.jobId});

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  late Stream<JobModel?> _jobStream;

  @override
  void initState() {
    super.initState();
    _jobStream = context.read<JobService>().watchJob(widget.jobId);
  }

  /// Memuat ulang data (tombol "Coba lagi").
  void _retry() {
    setState(() {
      _jobStream = context.read<JobService>().watchJob(widget.jobId);
    });
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home/job_seeker');
    }
  }

  /// Tombol pesan di kartu pemberi kerja: membuka chat jika sudah melamar.
  Future<void> _openChat(JobModel job) async {
    final uid = context.read<SessionNotifier>().profile?.uid;
    if (uid == null) return;
    final applications = context.read<ApplicationService>();

    ApplicationModel? application;
    try {
      application = await applications.watchApplication(job.id, uid).first;
    } catch (e) {
      debugPrint('Gagal mengecek lamaran: $e');
    }
    if (!mounted) return;

    if (application == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
            content: Text(
                'Lamar pekerjaan ini dulu untuk mengirim pesan ke pemberi kerja.')));
      return;
    }
    await openChatForApplication(context, application);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<JobModel?>(
      stream: _jobStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _MessageView(
            onBack: _goBack,
            child: ErrorBox(onRetry: _retry),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _MessageView(
            onBack: _goBack,
            child: const LoadingBox(color: AppColors.seeker),
          );
        }

        final job = snapshot.data;
        if (job == null) {
          return _MessageView(
            onBack: _goBack,
            child: const EmptyBox(
              message: 'Pekerjaan tidak ditemukan atau sudah dihapus.',
            ),
          );
        }

        return _buildContent(job);
      },
    );
  }

  Widget _buildContent(JobModel job) {
    final wage = formatRupiah(job.wage);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4FC),
      body: SingleChildScrollView(
        child: Column(
          children: [
            JobDetailHeader(
              job: job,
              onBack: _goBack,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: Column(
                children: [
                  // Empat kartu informasi, dua kolom
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: DetailInfoCard(
                            label: 'LOKASI',
                            value: job.location.isEmpty ? '-' : job.location,
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Menggantikan "Jarak" sampai fitur lokasi tersedia
                        Expanded(
                          child: DetailInfoCard(
                            label: 'KATEGORI',
                            value: job.category.label,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: DetailInfoCard(
                            label: 'DURASI',
                            value: job.durationText,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DetailInfoCard(
                            label: 'UPAH',
                            value: wage,
                            valueColor: AppColors.seeker,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DescriptionCard(description: job.description),
                  const SizedBox(height: 14),
                  // Kartu pemberi kerja
                  _EmployerSection(
                    job: job,
                    onMessage: () => _openChat(job),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Bagian bawah yang tetap terlihat saat halaman digulir
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Upah',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textGrey,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      wage,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.seeker,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(child: _ApplyButton(job: job)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol "Lamar Pekerjaan".
/// Memantau apakah pengguna sudah melamar pekerjaan ini, lalu
/// menyesuaikan tulisan dan fungsi tombolnya.
class _ApplyButton extends StatefulWidget {
  final JobModel job;

  const _ApplyButton({required this.job});

  @override
  State<_ApplyButton> createState() => _ApplyButtonState();
}

class _ApplyButtonState extends State<_ApplyButton> {
  Stream<ApplicationModel?>? _myApplication;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<SessionNotifier>().profile;
    if (profile != null) {
      _myApplication = context
          .read<ApplicationService>()
          .watchApplication(widget.job.id, profile.uid);
    }
  }

  Future<void> _apply() async {
    final profile = context.read<SessionNotifier>().profile;
    if (profile == null) return;
    final service = context.read<ApplicationService>();
    final profileService = context.read<ProfileService>();

    setState(() => _sending = true);
    try {
      await service.apply(job: widget.job, applicant: profile);
      // Profil publik diperbarui supaya pemberi kerja bisa melihat profil
      // pelamar. Tidak ditunggu: kegagalannya tidak membatalkan lamaran.
      profileService.syncPublicProfile(profile.uid).catchError(
          (Object e) => debugPrint('Gagal memperbarui profil publik: $e'));
      if (!mounted) return;
      // Pindah ke Lamaran Saya dan tampilkan kotak "Lamaran terkirim"
      context.go('/home/job_seeker/applications?sent=1');
    } on ApplicationException catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOpen = widget.job.status == JobModel.statusOpen;

    return StreamBuilder<ApplicationModel?>(
      stream: _myApplication,
      builder: (context, snapshot) {
        final alreadyApplied = snapshot.data != null;
        final checking = snapshot.connectionState == ConnectionState.waiting;

        final String label;
        final VoidCallback? onPressed;
        if (alreadyApplied) {
          label = 'Lihat Lamaran Saya';
          onPressed = () => context.go('/home/job_seeker/applications');
        } else if (!isOpen) {
          // Pekerjaan yang tidak terbuka tidak bisa dilamar
          label = 'Pekerjaan Ditutup';
          onPressed = null;
        } else {
          label = 'Lamar Pekerjaan';
          // Tunggu sampai status lamaran selesai dicek
          onPressed = checking ? null : _apply;
        }

        return PrimaryButton(
          label: label,
          color: AppColors.seeker,
          loading: _sending,
          onPressed: onPressed,
        );
      },
    );
  }
}

/// Kartu pemberi kerja beserta jumlah pekerjaan yang sudah diselesaikannya.
/// Jumlahnya dihitung satu kali saat halaman dibuka.
class _EmployerSection extends StatefulWidget {
  final JobModel job;
  final VoidCallback onMessage;

  const _EmployerSection({required this.job, required this.onMessage});

  @override
  State<_EmployerSection> createState() => _EmployerSectionState();
}

class _EmployerSectionState extends State<_EmployerSection> {
  late final Future<int> _completedCount;
  late final Stream<RatingSummary> _rating = context
      .read<RatingService>()
      .watchSummaryFor(widget.job.employerId);

  @override
  void initState() {
    super.initState();
    _completedCount =
        context.read<JobService>().countCompletedJobs(widget.job.employerId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: _completedCount,
      builder: (context, snapshot) {
        return StreamBuilder<RatingSummary>(
          stream: _rating,
          builder: (context, ratingSnapshot) => EmployerInfoCard(
            name: widget.job.employerDisplayName,
            // Null saat masih dihitung atau gagal: jumlah tidak ditampilkan
            completedJobs: snapshot.hasData ? snapshot.data : null,
            rating: ratingSnapshot.data,
            onMessage: widget.onMessage,
          ),
        );
      },
    );
  }
}

/// Kartu putih berisi deskripsi pekerjaan.
class _DescriptionCard extends StatelessWidget {
  final String description;

  const _DescriptionCard({required this.description});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Deskripsi Pekerjaan',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              fontSize: 13,
              height: 1.55,
              color: Color(0xFF4A4F63),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tampilan sederhana (memuat, gagal, tidak ditemukan) dengan tombol kembali.
class _MessageView extends StatelessWidget {
  final VoidCallback onBack;
  final Widget child;

  const _MessageView({required this.onBack, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4FC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: onBack,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFE4E6F4)),
                  ),
                  child: const Icon(Icons.chevron_left_rounded,
                      color: AppColors.textDark, size: 26),
                ),
              ),
              const SizedBox(height: 24),
              child,
            ],
          ),
        ),
      ),
    );
  }
}