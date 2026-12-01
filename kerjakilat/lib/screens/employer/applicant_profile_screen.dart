import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/application_model.dart';
import '../../models/job_model.dart';
import '../../services/application_service.dart';
import '../../services/job_service.dart';
import '../../widgets/employer/applicant_tile.dart';

/// Hasil pemuatan: lamaran, profil pelamar (bisa kosong), dan pekerjaannya.
class _Loaded {
  final ApplicationModel application;
  final Map<String, dynamic>? profile;
  final JobModel? job;

  const _Loaded(this.application, this.profile, this.job);
}

/// Halaman detail profil pelamar (hanya baca) untuk Pemberi Kerja.
class ApplicantProfileScreen extends StatefulWidget {
  final String applicationId;

  const ApplicantProfileScreen({super.key, required this.applicationId});

  @override
  State<ApplicantProfileScreen> createState() => _ApplicantProfileScreenState();
}

class _ApplicantProfileScreenState extends State<ApplicantProfileScreen> {
  late final Future<_Loaded> _future;
  bool _busy = false;

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_Loaded> _load() async {
    final applicationService = context.read<ApplicationService>();
    final jobService = context.read<JobService>();

    final application =
        await applicationService.fetchApplication(widget.applicationId);
    if (application == null) {
      throw const JobException('Lamaran tidak ditemukan.');
    }

    // Profil dan pekerjaan yang gagal dimuat tidak menghentikan halaman
    Map<String, dynamic>? profile;
    try {
      profile =
          await applicationService.fetchApplicantProfile(application.applicantId);
    } catch (_) {
      profile = null;
    }

    JobModel? job;
    try {
      job = await jobService.watchJob(application.jobId).first;
    } catch (_) {
      job = null;
    }

    return _Loaded(application, profile, job);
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
      if (!mounted) return;
      _snack(success);
      context.pop();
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

  // ---------- Pembaca data profil (semua opsional) ----------

  String? _text(Map<String, dynamic>? map, String key) {
    final value = map?[key];
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  num? _number(Map<String, dynamic>? map, String key) {
    final value = map?[key];
    return value is num ? value : null;
  }

  List<String> _stringList(Map<String, dynamic>? map, String key) {
    final value = map?[key];
    if (value is! List) return const [];
    return value.whereType<String>().where((s) => s.trim().isNotEmpty).toList();
  }

  String _formatDecimal(num value) =>
      value.toStringAsFixed(1).replaceAll('.', ',');

  /// "2 thn" atau "5 bln" dari tanggal bergabung.
  String? _joinedText(Map<String, dynamic>? profile) {
    final created = profile?['createdAt'];
    if (created is! Timestamp) return null;
    final days = DateTime.now().difference(created.toDate()).inDays;
    if (days >= 365) return '${days ~/ 365} thn';
    if (days >= 30) return '${days ~/ 30} bln';
    return 'Baru';
  }

  String? _dateText(dynamic value) {
    if (value is! Timestamp) return null;
    final d = value.toDate();
    return '${d.day} ${_months[d.month - 1]}';
  }

  // ---------- Tampilan ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F4),
      body: FutureBuilder<_Loaded>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.employer),
            );
          }
          if (snapshot.hasError || snapshot.data == null) {
            final error = snapshot.error;
            final message = error is JobException
                ? error.message
                : 'Gagal memuat profil. Periksa koneksi internet lalu coba lagi.';
            return _buildError(message);
          }
          return _buildContent(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildError(String message) {
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textGrey),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(_Loaded data) {
    final application = data.application;
    final profile = data.profile;
    final canAccept = data.job != null && data.job!.status == JobModel.statusOpen;

    final skills = _stringList(profile, 'skills');
    final review = profile?['lastReview'];
    final experience = profile?['experience'];

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _buildHeader(application, profile),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    if (skills.isNotEmpty) _buildSkills(skills),
                    if (review is Map<String, dynamic>) _buildReview(review),
                    if (experience is List && experience.isNotEmpty)
                      _buildExperience(experience),
                    if (profile == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          'Profil lengkap pelamar belum tersedia.',
                          style: TextStyle(
                              fontSize: 12.5, color: AppColors.textGrey),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _buildBottomBar(application, canAccept),
      ],
    );
  }

  Widget _buildHeader(
      ApplicationModel application, Map<String, dynamic>? profile) {
    final headline = _text(profile, 'headline');
    final city = _text(profile, 'city');
    final subtitle = [headline, city].whereType<String>().join(' · ');

    final rating = _number(profile, 'ratingAverage');
    final ratingCount = _number(profile, 'ratingCount')?.toInt();
    final verified = profile?['phoneVerified'] == true;

    final stats = <MapEntry<String, String>>[
      if (_number(profile, 'completedJobs') != null)
        MapEntry('${_number(profile, 'completedJobs')!.toInt()}',
            'Pekerjaan selesai'),
      if (_number(profile, 'onTimeRate') != null)
        MapEntry('${_number(profile, 'onTimeRate')!.round()}%', 'Tepat waktu'),
      if (_joinedText(profile) != null)
        MapEntry(_joinedText(profile)!, 'Bergabung'),
    ];

    return Stack(
      children: [
        Container(height: 150, color: AppColors.employer),
        SafeArea(
          bottom: false,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: Colors.white,
                  tooltip: 'Kembali',
                ),
              ),
              const SizedBox(height: 24),
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Transform.translate(
                      offset: const Offset(0, -34),
                      child: Container(
                        width: 84,
                        height: 84,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFDDF3EC),
                        ),
                        child: Text(
                          ApplicantTile.initialsOf(application.applicantName),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppColors.employer,
                          ),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -22),
                      child: Column(
                        children: [
                          Text(
                            application.applicantName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 12.5, color: AppColors.textGrey),
                            ),
                          ],
                          if (rating != null || verified) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (rating != null)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.star_rounded,
                                          size: 16, color: Color(0xFFF5B800)),
                                      const SizedBox(width: 3),
                                      Text(
                                        _formatDecimal(rating),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      if (ratingCount != null)
                                        Text(
                                          ' ($ratingCount ulasan)',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textGrey),
                                        ),
                                    ],
                                  ),
                                if (verified)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDDF3EC),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Nomor terverifikasi',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.employer,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (stats.isNotEmpty)
                      Transform.translate(
                        offset: const Offset(0, -8),
                        child: Row(
                          children: [
                            for (var i = 0; i < stats.length; i++) ...[
                              if (i > 0) const SizedBox(width: 8),
                              Expanded(child: _statBox(stats[i])),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statBox(MapEntry<String, String> stat) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            stat.key,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.employer,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            stat.value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }

  Widget _section({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildSkills(List<String> skills) {
    return _section(
      title: 'Keahlian',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final skill in skills)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFDDF3EC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                skill,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.employer,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReview(Map<String, dynamic> review) {
    final name = _text(review, 'reviewerName') ?? 'Pemberi kerja';
    final text = _text(review, 'text');
    if (text == null) return const SizedBox.shrink();
    final date = _dateText(review['createdAt']);

    return _section(
      title: 'Ulasan terakhir',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFDE9A5),
            ),
            child: Text(
              ApplicantTile.initialsOf(name),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFF7A5B00),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  date == null ? name : '$name · $date',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '"$text"',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExperience(List<dynamic> items) {
    final entries = items.whereType<Map<String, dynamic>>().toList();
    if (entries.isEmpty) return const SizedBox.shrink();

    return _section(
      title: 'Pengalaman',
      child: Column(
        children: [
          for (final item in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDF3EC),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.work_outline_rounded,
                        size: 20, color: AppColors.employer),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _text(item, 'title') ?? '-',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        if (_text(item, 'detail') != null)
                          Text(
                            _text(item, 'detail')!,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textGrey),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(ApplicationModel application, bool canAccept) {
    final isNew = application.status == ApplicationModel.statusNew;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE9EDF2))),
      ),
      child: SafeArea(
        top: false,
        child: isNew
            ? Row(
                children: [
                  OutlinedButton(
                    onPressed: () => _snack('Fitur pesan belum tersedia.'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(52, 50),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Icon(Icons.chat_bubble_outline_rounded,
                        size: 20, color: AppColors.textGrey),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : () => _reject(application),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFB3261E),
                        side: const BorderSide(color: Color(0xFFE5C3C0)),
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: (_busy || !canAccept)
                          ? null
                          : () => _accept(application),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.employer,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Terima Pelamar'),
                    ),
                  ),
                ],
              )
            : Text(
                application.status == ApplicationModel.statusAccepted
                    ? 'Pelamar ini sudah kamu terima.'
                    : 'Pelamar ini sudah kamu tolak.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textGrey,
                ),
              ),
      ),
    );
  }
}