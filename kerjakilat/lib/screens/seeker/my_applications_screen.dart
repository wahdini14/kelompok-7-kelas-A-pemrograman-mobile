import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/display_format.dart';
import '../../models/application_model.dart';
import '../../routes/seeker_tabs.dart';
import '../../services/application_service.dart';
import '../../services/profile_service.dart';
import '../../services/rating_service.dart';
import '../../services/session_notifier.dart';
import '../../widgets/chat/open_chat.dart';
import '../../widgets/rating/confirm_done_dialog.dart';
import '../../widgets/rating/rating_sheet.dart';
import '../../widgets/seeker/application_card.dart';
import '../../widgets/seeker/seeker_bottom_nav.dart';
import '../../widgets/state_boxes.dart';

/// Halaman "Lamaran Saya" (A5).
/// Menampilkan semua lamaran milik Pencari Kerja yang sedang login,
/// bisa difilter per status. Data diperbarui otomatis dari Firestore.
class MyApplicationsScreen extends StatefulWidget {
  /// true jika dibuka tepat setelah mengirim lamaran
  /// (menampilkan kotak hijau "Lamaran terkirim").
  final bool justSent;

  const MyApplicationsScreen({super.key, this.justSent = false});

  @override
  State<MyApplicationsScreen> createState() => _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends State<MyApplicationsScreen> {
  Stream<List<ApplicationModel>>? _stream;

  /// Penilaian yang sudah kamu berikan: idLamaran -> jumlah bintang.
  Stream<Map<String, int>>? _ratingsStream;

  /// ID lamaran yang sedang diproses (tombolnya dinonaktifkan sementara).
  String? _busyId;

  /// Status yang dipilih di chip filter. null = Semua.
  String? _filter;

  late bool _showSentBanner = widget.justSent;

  // Urutan chip filter: (label, status)
  static const List<(String, String?)> _filters = [
    ('Semua', null),
    ('Dilamar', ApplicationModel.statusNew),
    ('Diterima', ApplicationModel.statusAccepted),
    ('Selesai', ApplicationModel.statusDone),
    ('Ditolak', ApplicationModel.statusRejected),
  ];

  @override
  void initState() {
    super.initState();
    _stream = _createStream();
    final uid = context.read<SessionNotifier>().profile?.uid;
    if (uid != null) {
      _ratingsStream = context.read<RatingService>().watchGivenBy(uid);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// A9 → A10: konfirmasi pekerjaan selesai & upah sudah diterima,
  /// lalu langsung lanjut ke lembar penilaian (A11).
  Future<void> _confirmDone(ApplicationModel application) async {
    final service = context.read<ApplicationService>();
    final profileService = context.read<ProfileService>();
    final confirmed = await showConfirmDoneDialog(
      context,
      message: 'Konfirmasi bahwa pekerjaan ${application.jobTitle} untuk '
          '${application.employerDisplayName} sudah selesai dan upahnya '
          'sudah kamu terima.',
      wage: application.wage,
      checkboxLabel: 'Saya sudah menerima pembayaran',
      accent: AppColors.seeker,
      accentLight: AppColors.seekerLight,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busyId = application.id);
    try {
      await service.confirmDoneBySeeker(application);
    } on ApplicationException catch (e) {
      if (mounted) {
        setState(() => _busyId = null);
        _showMessage(e.message);
      }
      return;
    }
    // Jumlah "pekerjaan selesai" di profil publik ikut diperbarui
    profileService.syncPublicProfile(application.applicantId).catchError(
        (Object e) => debugPrint('Gagal memperbarui profil publik: $e'));
    if (!mounted) return;
    setState(() => _busyId = null);
    await _rate(application);
  }

  /// A11: lembar penilaian untuk pemberi kerja.
  /// "Nanti saja" → kartu tetap menampilkan tombol "Beri Nilai" (A12).
  Future<void> _rate(ApplicationModel application) async {
    final wage =
        application.wage > 0 ? ' · ${formatRupiah(application.wage)}' : '';
    final sent = await showRatingSheet(
      context,
      RatingTarget(
        applicationId: application.id,
        jobId: application.jobId,
        jobTitle: application.jobTitle,
        rateeId: application.employerId,
        rateeName: application.employerDisplayName,
        caption: 'Beri nilai untuk',
        subtitle: '${application.jobTitle}$wage',
        tags: RatingTags.forEmployer,
      ),
    );
    if (sent && mounted) _showMessage('Terima kasih atas penilaianmu!');
  }

  /// Tombol di bawah kartu sesuai status lamaran.
  Widget? _actionFor(ApplicationModel application, int? myStars) {
    final busy = _busyId == application.id;
    if (application.status == ApplicationModel.statusAccepted) {
      return CardActionButton(
        label: 'Konfirmasi Selesai & Sudah Dibayar',
        icon: const Icon(Icons.check_rounded, size: 18),
        onPressed: busy ? null : () => _confirmDone(application),
      );
    }
    if (application.status == ApplicationModel.statusDone && myStars == null) {
      return CardActionButton(
        label: 'Beri Nilai',
        icon: const Icon(Icons.star_rounded, size: 18, color: Color(0xFFF5B301)),
        onPressed: busy ? null : () => _rate(application),
      );
    }
    return null;
  }

  Stream<List<ApplicationModel>>? _createStream() {
    final profile = context.read<SessionNotifier>().profile;
    if (profile == null) return null;
    return context.read<ApplicationService>().watchMyApplications(profile.uid);
  }

  /// Memuat ulang data (tombol "Coba lagi").
  void _startStream() {
    setState(() => _stream = _createStream());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4FC),
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<Map<String, int>>(
          stream: _ratingsStream,
          builder: (context, ratingSnapshot) {
            final myRatings = ratingSnapshot.data ?? const <String, int>{};
            return StreamBuilder<List<ApplicationModel>>(
          stream: _stream,
          builder: (context, snapshot) {
            final all = snapshot.data ?? const <ApplicationModel>[];
            final shown = _filter == null
                ? all
                : all.where((a) => a.status == _filter).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              children: [
                _Header(count: all.length),
                const SizedBox(height: 14),
                _FilterChips(
                  filters: _filters,
                  selected: _filter,
                  onChanged: (value) => setState(() => _filter = value),
                ),
                const SizedBox(height: 14),
                if (_showSentBanner) ...[
                  _SentBanner(
                    onClose: () => setState(() => _showSentBanner = false),
                  ),
                  const SizedBox(height: 12),
                ],
                ..._buildList(snapshot, shown, all.isNotEmpty, myRatings),
              ],
            );
          },
            );
          },
        ),
      ),
      bottomNavigationBar: SeekerBottomNav(
        currentIndex: 1,
        onTap: (index) {
          if (index != 1) openSeekerTab(context, index);
        },
      ),
    );
  }

  /// Isi daftar: memuat, gagal, kosong, atau kartu-kartu lamaran.
  List<Widget> _buildList(
    AsyncSnapshot<List<ApplicationModel>> snapshot,
    List<ApplicationModel> shown,
    bool hasAny,
    Map<String, int> myRatings,
  ) {
    if (snapshot.hasError) {
      debugPrint('Gagal memuat lamaran: ${snapshot.error}');
      return [ErrorBox(onRetry: _startStream)];
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const [LoadingBox(color: AppColors.seeker)];
    }
    if (shown.isEmpty) {
      return [
        EmptyBox(
          message: hasAny
              ? 'Tidak ada lamaran dengan status ini.'
              : 'Kamu belum melamar pekerjaan apa pun.\n'
                  'Cari pekerjaan di Beranda lalu tekan "Lamar Pekerjaan".',
        ),
      ];
    }

    return [
      for (final application in shown) ...[
        ApplicationCard(
          application: application,
          myStars: myRatings[application.id],
          action: _actionFor(application, myRatings[application.id]),
          // Membuka Ruang Chat dengan pemberi kerja.
          // Detail pekerjaan bisa dibuka dari kartu di atas chat.
          onTap: () => openChatForApplication(context, application),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}

/// Judul halaman dan jumlah lamaran.
class _Header extends StatelessWidget {
  final int count;

  const _Header({required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Lamaran Saya',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.seekerLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count lamaran',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.seeker,
            ),
          ),
        ),
      ],
    );
  }
}

/// Deretan chip filter status yang bisa digeser ke samping.
class _FilterChips extends StatelessWidget {
  final List<(String, String?)> filters;
  final String? selected;
  final ValueChanged<String?> onChanged;

  const _FilterChips({
    required this.filters,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (label, status) in filters) ...[
            _Chip(
              label: label,
              active: status == selected,
              onTap: () => onChanged(status),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _Chip({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppColors.seeker : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.seeker : const Color(0xFFE4E6F4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : AppColors.textDark,
          ),
        ),
      ),
    );
  }
}

/// Kotak hijau "Lamaran terkirim" setelah melamar.
class _SentBanner extends StatelessWidget {
  final VoidCallback onClose;

  const _SentBanner({required this.onClose});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF0E7A60);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFDDF3EC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_outline_rounded, color: green, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Lamaran terkirim.\n',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: 'Pemberi kerja akan meninjau profilmu.'),
                ],
              ),
              style: TextStyle(fontSize: 12.5, color: green, height: 1.4),
            ),
          ),
          IconButton(
            onPressed: onClose,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close_rounded, color: green, size: 18),
          ),
        ],
      ),
    );
  }
}
