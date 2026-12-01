import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/application_model.dart';
import '../../models/rating_model.dart';
import '../../models/seeker_profile.dart';
import '../../models/user_model.dart';
import '../../models/user_role.dart';
import '../../routes/seeker_tabs.dart';
import '../../services/application_service.dart';
import '../../services/profile_service.dart';
import '../../services/rating_service.dart';
import '../../services/session_notifier.dart';
import '../../widgets/employer/applicant_tile.dart';
import '../../widgets/seeker/seeker_bottom_nav.dart';
import '../../widgets/state_boxes.dart';

/// Halaman "Profil Saya" Pencari Kerja (A8).
/// Data profil dan statistik lamaran diperbarui otomatis dari Firestore.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Stream<SeekerProfile>? _profileStream;
  Stream<List<ApplicationModel>>? _applicationsStream;
  Stream<RatingSummary>? _ratingStream;

  @override
  void initState() {
    super.initState();
    _startStreams();
  }

  void _startStreams() {
    final uid = context.read<SessionNotifier>().profile?.uid;
    if (uid == null) return;
    final profileService = context.read<ProfileService>();
    _profileStream = profileService.watchSeekerProfile(uid);
    // Pastikan profil publik ada (untuk akun yang dibuat sebelum fitur ini)
    profileService.syncPublicProfile(uid).catchError(
        (Object e) => debugPrint('Gagal memperbarui profil publik: $e'));
    _applicationsStream =
        context.read<ApplicationService>().watchMyApplications(uid);
    _ratingStream = context.read<RatingService>().watchSummaryFor(uid);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Menjalankan penyimpanan dan menampilkan error jika gagal.
  Future<void> _save(Future<void> Function() action) async {
    try {
      await action();
    } on ProfileException catch (e) {
      if (mounted) _showMessage(e.message);
    }
  }

  // ---------------- Aksi ----------------

  Future<void> _editProfile(SeekerProfile profile) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _EditProfileSheet(profile: profile),
    );
  }

  Future<void> _addSkill(SeekerProfile profile) async {
    final skill = await _askText(
      title: 'Tambah keahlian',
      hint: 'Contoh: Jaga anak',
    );
    if (skill == null) return;
    if (!mounted) return;
    final service = context.read<ProfileService>();
    await _save(() => service.addSkill(profile.uid, skill));
  }

  Future<void> _removeSkill(SeekerProfile profile, String skill) async {
    final service = context.read<ProfileService>();
    await _save(() => service.removeSkill(profile.uid, skill));
  }

  Future<void> _addExperience(SeekerProfile profile) async {
    final experience = await showModalBottomSheet<WorkExperience>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const _ExperienceSheet(),
    );
    if (experience == null) return;
    if (!mounted) return;
    final service = context.read<ProfileService>();
    await _save(() => service.addExperience(profile.uid, experience));
  }

  Future<void> _removeExperience(
      SeekerProfile profile, WorkExperience experience) async {
    final ok = await _confirm(
      title: 'Hapus pengalaman?',
      message: '"${experience.title}" akan dihapus dari profilmu.',
      action: 'Hapus',
    );
    if (!ok || !mounted) return;
    final service = context.read<ProfileService>();
    await _save(() => service.removeExperience(profile.uid, experience));
  }

  Future<void> _logout() async {
    final ok = await _confirm(
      title: 'Keluar dari akun?',
      message: 'Kamu perlu masuk lagi untuk melihat lamaran dan pesan.',
      action: 'Keluar',
    );
    if (!ok || !mounted) return;
    await context.read<SessionNotifier>().logout();
  }

  /// Dialog berisi satu kolom isian. Hasilnya null jika dibatalkan.
  Future<String?> _askText({required String title, required String hint}) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        void submit() {
          final text = controller.text.trim();
          if (text.isNotEmpty) Navigator.of(dialogContext).pop(text);
        }

        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 30,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: hint),
            onSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(onPressed: submit, child: const Text('Simpan')),
          ],
        );
      },
    );
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _Palette.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // ---------------- Tampilan ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4FC),
      body: StreamBuilder<SeekerProfile>(
        stream: _profileStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            debugPrint('Gagal memuat profil: ${snapshot.error}');
            return Center(
              child: ErrorBox(
                onRetry: () => setState(_startStreams),
              ),
            );
          }
          final profile = snapshot.data;
          if (profile == null) {
            return const Center(
              child: LoadingBox(color: AppColors.seeker),
            );
          }
          return _buildContent(profile);
        },
      ),
      bottomNavigationBar: SeekerBottomNav(
        currentIndex: 3,
        onTap: (index) => openSeekerTab(context, index),
      ),
    );
  }

  Widget _buildContent(SeekerProfile profile) {
    final topPadding = MediaQuery.paddingOf(context).top;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Stack(
          children: [
            // Latar biru di bagian atas
            Container(
              height: 170 + topPadding,
              decoration: const BoxDecoration(
                color: AppColors.seeker,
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
                  _ProfileCard(
                    profile: profile,
                    applicationsStream: _applicationsStream,
                    ratingStream: _ratingStream,
                    onEdit: () => _editProfile(profile),
                  ),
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
              _SectionCard(
                title: 'Keahlian',
                onAdd: () => _addSkill(profile),
                child: profile.skills.isEmpty
                    ? const _EmptyHint(
                        'Belum ada keahlian. Tambahkan supaya pemberi kerja '
                        'tahu kemampuanmu.')
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final skill in profile.skills)
                            _SkillChip(
                              label: skill,
                              onDelete: () => _removeSkill(profile, skill),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Pengalaman Kerja',
                onAdd: () => _addExperience(profile),
                child: profile.experiences.isEmpty
                    ? const _EmptyHint('Belum ada pengalaman kerja.')
                    : Column(
                        children: [
                          for (var i = 0; i < profile.experiences.length; i++)
                            _ExperienceTile(
                              experience: profile.experiences[i],
                              // Warna ikon bergantian: ungu, kuning, ...
                              highlight: i.isOdd,
                              onDelete: () => _removeExperience(
                                  profile, profile.experiences[i]),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 52,
                child: TextButton.icon(
                  onPressed: _logout,
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFFDE2E4),
                    foregroundColor: _Palette.red,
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
    );
  }
}

class _Palette {
  static const Color red = Color(0xFFB3261E);
  static const Color yellowBg = Color(0xFFFDE9A5);
  static const Color yellowText = Color(0xFF7A5B00);
}

/// Kartu putih utama: avatar, nama, statistik, tombol Ubah Profil.
class _ProfileCard extends StatelessWidget {
  final SeekerProfile profile;
  final Stream<List<ApplicationModel>>? applicationsStream;
  final Stream<RatingSummary>? ratingStream;
  final VoidCallback onEdit;

  const _ProfileCard({
    required this.profile,
    required this.applicationsStream,
    required this.ratingStream,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            backgroundColor: AppColors.seekerLight,
            child: Text(
              ApplicantTile.initialsOf(profile.fullName),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.seeker,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            profile.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            profile.subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.seekerLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Akun ${UserRole.jobSeeker.label}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.seeker,
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Statistik dihitung dari data lamaran
          StreamBuilder<List<ApplicationModel>>(
            stream: applicationsStream,
            builder: (context, snapshot) {
              final list = snapshot.data;
              String count(bool Function(ApplicationModel) test) =>
                  list == null ? '-' : '${list.where(test).length}';

              return Row(
                children: [
                  _StatBox(
                    value: count(
                        (a) => a.status == ApplicationModel.statusDone),
                    label: 'Pekerjaan selesai',
                  ),
                  const SizedBox(width: 8),
                  // Rata-rata bintang dari pemberi kerja, contoh "4,8"
                  StreamBuilder<RatingSummary>(
                    stream: ratingStream,
                    builder: (context, ratingSnapshot) => _StatBox(
                      value: ratingSnapshot.data?.display ?? '-',
                      label: 'Penilaian',
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatBox(
                    value: count((a) => a.isActive),
                    label: 'Lamaran aktif',
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: onEdit,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.seeker,
                side: const BorderSide(color: AppColors.seeker, width: 1.4),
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
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;

  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4FC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.seeker,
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
}

/// Kartu bagian (Keahlian / Pengalaman Kerja) dengan tombol "+ Tambah".
class _SectionCard extends StatelessWidget {
  final String title;
  final VoidCallback onAdd;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.onAdd,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9EAF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              TextButton(
                onPressed: onAdd,
                style: TextButton.styleFrom(foregroundColor: AppColors.seeker),
                child: const Text(
                  '+ Tambah',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;

  const _EmptyHint(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
    );
  }
}

class _SkillChip extends StatelessWidget {
  final String label;
  final VoidCallback onDelete;

  const _SkillChip({required this.label, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return InputChip(
      label: Text(label),
      labelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.seeker,
      ),
      backgroundColor: AppColors.seekerLight,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      deleteIcon: const Icon(Icons.close_rounded, size: 16),
      deleteIconColor: AppColors.seeker,
      onDeleted: onDelete,
    );
  }
}

class _ExperienceTile extends StatelessWidget {
  final WorkExperience experience;
  final bool highlight;
  final VoidCallback onDelete;

  const _ExperienceTile({
    required this.experience,
    required this.highlight,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final details = [experience.place, experience.period]
        .where((t) => t.trim().isNotEmpty)
        .join(' · ');

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: highlight ? _Palette.yellowBg : AppColors.seekerLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.work_outline_rounded,
              size: 18,
              color: highlight ? _Palette.yellowText : AppColors.seeker,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  experience.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                if (details.isNotEmpty)
                  Text(
                    details,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textGrey),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            visualDensity: VisualDensity.compact,
            tooltip: 'Hapus',
            icon: const Icon(Icons.delete_outline_rounded,
                size: 20, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}

// ---------------- Form bawah (bottom sheet) ----------------

/// Kolom isian bergaya sama untuk form profil.
class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;

  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

/// Kerangka bottom sheet: judul, isi, tombol simpan, dan jarak keyboard.
class _SheetFrame extends StatelessWidget {
  final String title;
  final List<Widget> fields;
  final bool saving;
  final VoidCallback onSave;

  const _SheetFrame({
    required this.title,
    required this.fields,
    required this.saving,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Supaya form tidak tertutup keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 16),
              ...fields,
              const SizedBox(height: 4),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: saving ? null : onSave,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.seeker,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: Colors.white),
                        )
                      : const Text('Simpan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Form "Ubah Profil": nama, pekerjaan utama (headline), dan kota.
class _EditProfileSheet extends StatefulWidget {
  final SeekerProfile profile;

  const _EditProfileSheet({required this.profile});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _headline = TextEditingController(text: widget.profile.headline);
  late final _city = TextEditingController(text: widget.profile.city);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _headline.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.length < 3) {
      setState(() => _error = 'Nama lengkap minimal 3 huruf.');
      return;
    }

    final service = context.read<ProfileService>();
    final session = context.read<SessionNotifier>();
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await service.updateBasicInfo(
        widget.profile.uid,
        fullName: name,
        headline: _headline.text.trim(),
        city: _city.text.trim(),
      );

      // Perbarui juga data sesi, supaya nama di halaman lain ikut berubah
      final old = session.profile;
      if (old != null) {
        session.setProfile(UserModel(
          uid: old.uid,
          fullName: name,
          phone: old.phone,
          email: old.email,
          role: old.role,
        ));
      }
      if (mounted) Navigator.of(context).pop();
    } on ProfileException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Ubah Profil',
      saving: _saving,
      onSave: _submit,
      fields: [
        _Field(controller: _name, label: 'Nama lengkap', hint: 'Nama kamu'),
        _Field(
          controller: _headline,
          label: 'Pekerjaan utama',
          hint: 'Contoh: Pekerja serabutan',
        ),
        _Field(controller: _city, label: 'Kota', hint: 'Contoh: Gowa'),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _error!,
              style: const TextStyle(color: _Palette.red, fontSize: 13),
            ),
          ),
      ],
    );
  }
}

/// Form "Tambah Pengalaman Kerja". Mengembalikan WorkExperience saat disimpan.
class _ExperienceSheet extends StatefulWidget {
  const _ExperienceSheet();

  @override
  State<_ExperienceSheet> createState() => _ExperienceSheetState();
}

class _ExperienceSheetState extends State<_ExperienceSheet> {
  final _title = TextEditingController();
  final _place = TextEditingController();
  final _period = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _period.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Nama pekerjaan wajib diisi.');
      return;
    }
    Navigator.of(context).pop(WorkExperience(
      title: title,
      place: _place.text.trim(),
      period: _period.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Tambah Pengalaman Kerja',
      saving: false,
      onSave: _submit,
      fields: [
        _Field(
          controller: _title,
          label: 'Pekerjaan',
          hint: 'Contoh: Asisten rumah tangga',
        ),
        _Field(
          controller: _place,
          label: 'Tempat / pemberi kerja',
          hint: 'Contoh: Keluarga Pak Hasan',
        ),
        _Field(
          controller: _period,
          label: 'Periode',
          hint: 'Contoh: 2024–sekarang',
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _error!,
              style: const TextStyle(color: _Palette.red, fontSize: 13),
            ),
          ),
      ],
    );
  }
}
