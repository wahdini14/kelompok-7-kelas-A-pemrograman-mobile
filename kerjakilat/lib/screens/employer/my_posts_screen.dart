
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/job_model.dart';
import '../../models/application_model.dart';
import '../../services/job_service.dart';
import '../../services/application_service.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/display_format.dart';
import '../../services/rating_service.dart';
import '../../widgets/rating/confirm_done_dialog.dart';
import '../../widgets/rating/rating_sheet.dart';
import '../../widgets/employer/employer_bottom_nav.dart';

class MyPostsScreen extends StatefulWidget {
  const MyPostsScreen({super.key});

  @override
  State<MyPostsScreen> createState() => _MyPostsScreenState();
}

class _MyPostsScreenState extends State<MyPostsScreen> {
  String _selectedFilter = 'Semua';

  /// Penilaian yang sudah diberikan akun ini: idLamaran -> bintang.
  Stream<Map<String, int>>? _givenRatings;

  /// Lamaran pekerja yang ditugaskan untuk [jobId]
  /// (status diterima, atau sudah selesai). Null jika belum ada.
  ApplicationModel? _workerFor(String jobId, List<ApplicationModel> apps) {
    for (final a in apps) {
      if (a.jobId == jobId &&
          (a.status == ApplicationModel.statusAccepted ||
              a.status == ApplicationModel.statusDone)) {
        return a;
      }
    }
    return null;
  }

  final List<String> _filters = [
    'Semua',
    'Aktif',
    'Ditugaskan',
    'Selesai',
  ];

  void _onTab(int index) {
    switch (index) {
      case 0:
        context.go('/home/employer');
      case 1:
        break; // sudah di halaman ini
      case 2:
        context.go('/home/employer/messages');
      case 3:
        context.go('/home/employer/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (userId == null) {
      return const Scaffold(
        body: Center(
          child: Text('Silakan login terlebih dahulu'),
        ),
      );
    }

    final jobService = context.read<JobService>();
    final applicationService = context.read<ApplicationService>();
    _givenRatings ??= context.read<RatingService>().watchGivenBy(userId);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FC),
            appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              color: const Color(0xFF202124),
              tooltip: 'Kembali',
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home/employer');
                }
              },
            ),
            title: const Text(
          'Postingan Saya',
          style: TextStyle(
            color: Color(0xFF202124),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: StreamBuilder<List<JobModel>>(
        stream: jobService.watchEmployerJobs(userId),
        builder: (context, jobSnapshot) {
          if (jobSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (jobSnapshot.hasError) {
            return const Center(
              child: Text('Gagal memuat postingan'),
            );
          }

          final jobs = jobSnapshot.data ?? [];

          return StreamBuilder<List<ApplicationModel>>(
            stream: applicationService.watchEmployerApplications(userId),
            builder: (context, applicationSnapshot) {
              if (applicationSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (applicationSnapshot.hasError) {
                return const Center(
                  child: Text('Gagal memuat data pelamar'),
                );
              }

              final applications = applicationSnapshot.data ?? [];

              final filteredJobs = jobs.where((job) {
                final hasAcceptedApplicant =
                    _workerFor(job.id, applications) != null;

                switch (_selectedFilter) {
                  case 'Aktif':
                    return job.status == JobModel.statusOpen &&
                        !hasAcceptedApplicant;

                  case 'Ditugaskan':
                    return hasAcceptedApplicant &&
                        job.status != JobModel.statusDone;

                  case 'Selesai':
                    return job.status == JobModel.statusDone;

                  default:
                    return true;
                }
              }).toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFilterSection(jobs, applications),

                  Expanded(
                    child: filteredJobs.isEmpty
                        ? _buildEmptyState()
                        : StreamBuilder<Map<String, int>>(
                            stream: _givenRatings,
                            builder: (context, ratingSnapshot) {
                              final given = ratingSnapshot.data ??
                                  const <String, int>{};
                              return ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: filteredJobs.length,
                                itemBuilder: (context, index) {
                                  final job = filteredJobs[index];

                                  final jobApplications = applications
                                      .where((application) =>
                                          application.jobId == job.id)
                                      .toList();

                                  final worker =
                                      _workerFor(job.id, applications);

                                  return _buildJobCard(
                                    job: job,
                                    applicantCount: jobApplications.length,
                                    worker: worker,
                                    workerStars: worker == null
                                        ? null
                                        : given[worker.id],
                                    jobService: jobService,
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              );
             },
          );
        },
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
        currentIndex: 1,
        onTap: _onTab,
      ),
    );
  }
  Widget _buildFilterSection(
    List<JobModel> jobs,
    List<ApplicationModel> applications,
  ) {
    final activeCount = jobs.where((job) {
      final hasAccepted = applications.any(
        (application) =>
            application.jobId == job.id &&
            application.status == ApplicationModel.statusAccepted,
      );

      return job.status == JobModel.statusOpen && !hasAccepted;
    }).length;

    final assignedCount = jobs.where((job) {
      final hasAccepted = applications.any(
        (application) =>
            application.jobId == job.id &&
            application.status == ApplicationModel.statusAccepted,
      );

      return hasAccepted && job.status != JobModel.statusDone;
    }).length;

    final doneCount = jobs
        .where((job) => job.status == JobModel.statusDone)
        .length;

    final allCount = jobs.length;

    final counts = {
      'Semua': allCount,
      'Aktif': activeCount,
      'Ditugaskan': assignedCount,
      'Selesai': doneCount,
    };

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        vertical: 16,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: _filters.map((filter) {
            final selected = _selectedFilter == filter;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(
                  '$filter (${counts[filter]})',
                ),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _selectedFilter = filter;
                  });
                },
                selectedColor: const Color(0xFF2563EB),
                backgroundColor: const Color(0xFFF1F3F5),
                labelStyle: TextStyle(
                  color: selected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildJobCard({
    required JobModel job,
    required int applicantCount,
    required ApplicationModel? worker,
    required int? workerStars,
    required JobService jobService,
  }) {
    final isDone = job.status == JobModel.statusDone;
    final hasAcceptedApplicant = worker != null;

    final statusText = isDone
        ? 'Selesai'
        : hasAcceptedApplicant
            ? 'Ditugaskan'
            : 'Aktif';

    final statusColor = isDone
        ? Colors.grey
        : hasAcceptedApplicant
            ? Colors.orange
            : Colors.green;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE9EDF2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  job.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF202124),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            job.category.toString().split('.').last,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Colors.grey,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  job.location,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                size: 16,
                color: Colors.grey,
              ),
              const SizedBox(width: 4),
              Text(
                'Rp ${job.wage}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.people_outline,
                size: 16,
                color: Colors.grey,
              ),
              const SizedBox(width: 4),
              Text(
                '$applicantCount Pelamar',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.push(
                    '/home/employer/my-posts/${job.id}/applicants',
                  ),
                  child: const Text('Lihat Pelamar'),
                ),
              ),
              const SizedBox(width: 8),
              // B11: pekerjaan berjalan -> tandai selesai & sudah dibayar
              if (worker != null && !isDone)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _markJobDone(job, worker, jobService),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.employer,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text(
                      'Tandai Selesai',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              // B14: sudah selesai tapi pekerja belum dinilai
              if (worker != null && isDone && workerStars == null)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _rateWorker(job, worker),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.employer,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.star_rounded,
                        size: 18, color: Color(0xFFF5B301)),
                    label: const Text('Beri Nilai'),
                  ),
                ),
            ],
          ),
          if (worker != null && isDone && workerStars != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.star_rounded,
                    size: 16, color: Color(0xFFF5B301)),
                const SizedBox(width: 4),
                Text(
                  '${worker.applicantName} dinilai $workerStars bintang',
                  style: const TextStyle(fontSize: 12.5, color: Colors.grey),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.work_outline,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum Ada Postingan',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Postingan lowongan kerja kamu akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// B11 -> B12 -> B13: konfirmasi selesai & sudah dibayar,
  /// tandai selesai, lalu langsung beri nilai pekerja.
  Future<void> _markJobDone(
    JobModel job,
    ApplicationModel worker,
    JobService jobService,
  ) async {
    final confirmed = await showConfirmDoneDialog(
      context,
      message: 'Konfirmasi bahwa ${worker.applicantName} sudah menyelesaikan '
          '${job.title} dan upahnya sudah kamu bayar.',
      wage: job.wage,
      checkboxLabel: 'Saya sudah membayar upah',
      accent: AppColors.employer,
      accentLight: AppColors.employerLight,
    );
    if (!confirmed || !mounted) return;

    try {
      await jobService.markJobDone(job.id, applicationId: worker.id);
    } on JobException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }
    if (!mounted) return;
    await _rateWorker(job, worker);
  }

  /// B13: lembar penilaian untuk pekerja.
  /// "Nanti saja" -> kartu menampilkan tombol "Beri Nilai" (B14).
  Future<void> _rateWorker(JobModel job, ApplicationModel worker) async {
    final sent = await showRatingSheet(
      context,
      RatingTarget(
        applicationId: worker.id,
        jobId: job.id,
        jobTitle: job.title,
        rateeId: worker.applicantId,
        rateeName: worker.applicantName,
        caption: 'Pekerjaan selesai · beri nilai untuk',
        subtitle: '${job.title} · ${formatRupiah(job.wage)}',
        tags: RatingTags.forWorker,
      ),
    );
    if (sent && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            const SnackBar(content: Text('Terima kasih atas penilaianmu!')));
    }
  }
}
