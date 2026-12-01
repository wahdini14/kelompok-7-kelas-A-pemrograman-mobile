import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/rating_model.dart';
import '../../models/user_role.dart';
import '../../services/rating_service.dart';
import '../../services/session_notifier.dart';
import '../chat/chat_list_view.dart';

/// Pilihan kesan yang bisa diketuk.
class RatingTags {
  /// Pencari Kerja menilai Pemberi Kerja.
  static const List<String> forEmployer = [
    'Tepat waktu',
    'Ramah',
    'Jelas instruksinya',
    'Bayar sesuai',
  ];

  /// Pemberi Kerja menilai pekerja.
  static const List<String> forWorker = [
    'Tepat waktu',
    'Rapi',
    'Ramah',
    'Jujur',
  ];
}

/// Siapa yang dinilai, untuk pekerjaan apa.
class RatingTarget {
  final String applicationId;
  final String jobId;
  final String jobTitle;
  final String rateeId;
  final String rateeName;

  /// Teks kecil di atas nama, contoh: "Beri nilai untuk".
  final String caption;

  /// Teks di bawah nama, contoh: "Angkat barang pindahan · Rp180.000".
  final String subtitle;
  final List<String> tags;

  const RatingTarget({
    required this.applicationId,
    required this.jobId,
    required this.jobTitle,
    required this.rateeId,
    required this.rateeName,
    required this.caption,
    required this.subtitle,
    required this.tags,
  });
}

/// Lembar "Beri Nilai" dari bawah layar (desain A11 / B13).
/// Warna mengikuti peran pengguna yang login.
/// Mengembalikan true jika penilaian berhasil dikirim.
Future<bool> showRatingSheet(BuildContext context, RatingTarget target) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _RatingSheet(target: target),
  );
  return result ?? false;
}

class _RatingSheet extends StatefulWidget {
  final RatingTarget target;

  const _RatingSheet({required this.target});

  @override
  State<_RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends State<_RatingSheet> {
  final _comment = TextEditingController();
  final Set<String> _tags = {};
  int _stars = 0;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final profile = context.read<SessionNotifier>().profile;
    if (profile == null) return;
    if (_stars == 0) {
      setState(() => _error = 'Pilih jumlah bintang dulu.');
      return;
    }
    final service = context.read<RatingService>();
    final t = widget.target;

    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await service.submit(
        applicationId: t.applicationId,
        jobId: t.jobId,
        jobTitle: t.jobTitle,
        raterId: profile.uid,
        raterName: profile.fullName,
        rateeId: t.rateeId,
        stars: _stars,
        // Urutan kesan mengikuti urutan pilihan
        tags: [for (final tag in t.tags) if (_tags.contains(tag)) tag],
        comment: _comment.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on RatingException catch (e) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final role =
        context.read<SessionNotifier>().profile?.role ?? UserRole.jobSeeker;
    final accent = AppColors.forRole(role);
    final t = widget.target;

    return Padding(
      // Supaya tidak tertutup keyboard saat mengetik komentar
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pegangan
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9EBF5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Kepala: avatar + nama
              Row(
                children: [
                  InitialsAvatar(name: t.rateeName, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.caption,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textGrey)),
                        Text(
                          t.rateeName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(t.subtitle,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textGrey)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // Bintang
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFECEEF5)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 1; i <= 5; i++)
                          IconButton(
                            onPressed: _sending
                                ? null
                                : () => setState(() {
                                      _stars = i;
                                      _error = null;
                                    }),
                            iconSize: 38,
                            tooltip: '$i bintang',
                            icon: Icon(
                              Icons.star_rounded,
                              color: i <= _stars
                                  ? const Color(0xFFF5B301)
                                  : const Color(0xFFE9EBF5),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      _stars == 0
                          ? 'Ketuk bintang untuk menilai'
                          : '$_stars dari 5 · ${RatingModel.labelFor(_stars)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Apa yang paling berkesan?',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in t.tags)
                    FilterChip(
                      label: Text(tag),
                      selected: _tags.contains(tag),
                      showCheckmark: false,
                      onSelected: (on) => setState(() {
                        if (on) {
                          _tags.add(tag);
                        } else {
                          _tags.remove(tag);
                        }
                      }),
                      selectedColor: accent,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _tags.contains(tag)
                            ? Colors.white
                            : AppColors.textDark,
                      ),
                      side: BorderSide(
                        color: _tags.contains(tag)
                            ? accent
                            : const Color(0xFFE4E6F0),
                      ),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _comment,
                maxLength: 300,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Komentar (opsional)',
                  hintText: 'Ceritakan pengalamanmu…',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    style:
                        const TextStyle(color: Color(0xFFB3261E), fontSize: 13),
                  ),
                ),
              const SizedBox(height: 4),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _sending ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: Colors.white),
                        )
                      : const Text(
                          'Kirim Penilaian',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed:
                      _sending ? null : () => Navigator.of(context).pop(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textDark,
                    side: const BorderSide(color: Color(0xFFE4E6F0)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Nanti saja',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
