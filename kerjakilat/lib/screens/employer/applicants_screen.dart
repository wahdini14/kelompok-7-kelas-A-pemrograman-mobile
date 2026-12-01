import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/display_format.dart';
import '../../models/application_model.dart';
import '../../models/job_model.dart';
import '../../services/application_service.dart';
import '../../services/job_service.dart';
import '../../services/session_notifier.dart';
import '../../widgets/employer/applicant_tile.dart';
import '../../widgets/chat/open_chat.dart';

/// Daftar pelamar untuk satu pekerjaan, dipilah menjadi Baru, Diterima, Ditolak.
class ApplicantsScreen extends StatefulWidget {
  final String jobId;

  const ApplicantsScreen({super.key, required this.jobId});

  @override
  State<ApplicantsScreen> createState() => _ApplicantsScreenState();
}

class _ApplicantsScreenState extends State<ApplicantsScreen> {
  late final Stream<JobModel?> _jobStream;
  late final Stream<List<ApplicationModel>> _applicationsStream;

  String _tab = ApplicationModel.statusNew;
  bool _busy = false;

  // Pasangan warna (latar, huruf) untuk avatar
  static const List<List<Color>> _palette = [
    [Color(0xFFE8EAFB), Color(0xFF5060E0)],
    [Color(0xFFDDF3EC), Color(0xFF109276)],
    [Color(0xFFFDE9A5), Color(0xFF7A5B00)],
  ];

  @override
  void initState() {
    super.initState();
    final employerId = context.read<SessionNotifier>().profile?.uid ?? '';
    _jobStream = context.read<JobService>().watchJob(widget.jobId);
    _applicationsStream = context
        .read<ApplicationService>()
        .watchJobApplications(jobId: widget.jobId, employerId: employerId);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _snack(success);
    } on JobException catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('Terjadi kesalahan. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _accept(ApplicationModel application) async {
    final service = context.read<ApplicationService>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Terima pelamar ini?'),
        content: Text(
          '${application.applicantName} akan ditugaskan dan lowongan ini '
          'tidak lagi menerima pelamar baru.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Terima'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      () => service.acceptApplication(application),
      'Pelamar diterima.',
    );
  }

  Future<void> _reject(ApplicationModel application) async {
    final service = context.read<ApplicationService>();
    await _run(
      () => service.rejectApplication(application),
      'Pelamar ditolak.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F4),
      body: StreamBuilder<JobModel?>(
        stream: _jobStream,
        builder: (context, jobSnapshot) {
          final job = jobSnapshot.data;
          return StreamBuilder<List<ApplicationModel>>(
            stream: _applicationsStream,
            builder: (context, appSnapshot) {
              final all = appSnapshot.data ?? const <ApplicationModel>[];
              int count(String status) =>
                  all.where((a) => a.status == status).length;

              return Column(
                children: [
                  _buildHeader(
                    context,
                    job,
                    count(ApplicationModel.statusNew),
                    count(ApplicationModel.statusAccepted),
                    count(ApplicationModel.statusRejected),
                  ),
                  Expanded(child: _buildBody(job, appSnapshot, all)),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    JobModel? job,
    int baru,
    int diterima,
    int ditolak,
  ) {
    return Container(
      width: double.infinity,
      color: AppColors.employer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: Colors.white,
                    tooltip: 'Kembali',
                  ),
                  const Expanded(
                    child: Text(
                      'Pelamar',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48), // penyeimbang tombol kembali
                ],
              ),
              const SizedBox(height: 8),
              if (job != null) _buildJobSummary(job),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0x26FFFFFF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _tabButton('Baru ($baru)', ApplicationModel.statusNew),
                    _tabButton(
                        'Diterima ($diterima)', ApplicationModel.statusAccepted),
                    _tabButton(
                        'Ditolak ($ditolak)', ApplicationModel.statusRejected),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJobSummary(JobModel job) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            ApplicantTile.initialsOf(job.title),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.employer,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                job.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${formatRupiah(job.wage)} · ${job.durationText}',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tabButton(String label, String status) {
    final selected = _tab == status;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = status),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.employer : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    JobModel? job,
    AsyncSnapshot<List<ApplicationModel>> snapshot,
    List<ApplicationModel> all,
  ) {
    if (snapshot.hasError) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Gagal memuat pelamar. Periksa koneksi internet lalu coba lagi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textGrey),
          ),
        ),
      );
    }
    if (snapshot.connectionState == ConnectionState.waiting && all.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.employer),
      );
    }

    final items = all.where((a) => a.status == _tab).toList();
    final canAccept = job != null && job.status == JobModel.statusOpen;

    final emptyText = switch (_tab) {
      ApplicationModel.statusAccepted => 'Belum ada pelamar yang diterima.',
      ApplicationModel.statusRejected => 'Belum ada pelamar yang ditolak.',
      _ => 'Belum ada pelamar baru.',
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (_tab == ApplicationModel.statusNew && job != null && !canAccept)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Lowongan ini sudah tidak aktif, jadi pelamar baru tidak bisa diterima.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textGrey),
            ),
          ),
        if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              emptyText,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
            ),
          ),
        for (var i = 0; i < items.length; i++)
          _buildCard(items[i], i, canAccept),
        const SizedBox(height: 8),
        const Text(
          'Nomor HP pelamar terlihat setelah kamu menerimanya.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: AppColors.textGrey),
        ),
      ],
    );
  }

  Widget _buildCard(ApplicationModel application, int index, bool canAccept) {
    final colors = _palette[index % _palette.length];
    final isNew = application.status == ApplicationModel.statusNew;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => context.push(
              '/home/employer/my-posts/${widget.jobId}/applicants/${application.id}',
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration:
                      BoxDecoration(shape: BoxShape.circle, color: colors[0]),
                  child: Text(
                    ApplicantTile.initialsOf(application.applicantName),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colors[1],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        application.applicantName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'melamar ${timeAgo(application.createdAt)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => openChatForApplication(
                    context,
                    application,
                    employerName:
                        context.read<SessionNotifier>().profile?.fullName,
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
                  color: AppColors.textGrey,
                  tooltip: 'Pesan',
                ),
              ],
            ),
          ),
          if (isNew) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _reject(application),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB3261E),
                      side: const BorderSide(color: Color(0xFFE5C3C0)),
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed:
                        (_busy || !canAccept) ? null : () => _accept(application),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.employer,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Terima pelamar ini'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}