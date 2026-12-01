import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/session_notifier.dart';
import '../../widgets/employer/applicant_tile.dart';

/// Halaman "Ubah Profil" Pemberi Kerja: nama lengkap dan alamat utama.
/// Nomor HP hanya ditampilkan (tidak bisa diubah di sini).
/// Rute: /home/employer/profile/edit
class EditEmployerProfileScreen extends StatefulWidget {
  const EditEmployerProfileScreen({super.key});

  @override
  State<EditEmployerProfileScreen> createState() =>
      _EditEmployerProfileScreenState();
}

class _EditEmployerProfileScreenState extends State<EditEmployerProfileScreen> {
  late final TextEditingController _name;
  final TextEditingController _address = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final profile = context.read<SessionNotifier>().profile;
    _name = TextEditingController(text: profile?.fullName ?? '');
    _loadAddress(profile?.uid);
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  /// Alamat tidak ada di data sesi, jadi diambil dari dokumen "users".
  Future<void> _loadAddress(String? uid) async {
    if (uid == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 15));
      final address = snapshot.data()?['address'];
      if (address is String) _address.text = address;
    } catch (e) {
      debugPrint('Gagal memuat alamat: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final session = context.read<SessionNotifier>();
    final old = session.profile;
    if (old == null) return;

    final name = _name.text.trim();
    final address = _address.text.trim();
    if (name.length < 3) {
      setState(() => _error = 'Nama lengkap minimal 3 huruf.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await FirebaseFirestore.instance.collection('users').doc(old.uid).update({
        'fullName': name,
        'address': address,
        'updatedAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 15));

      // Perbarui data sesi supaya nama di halaman lain ikut berubah
      session.setProfile(UserModel(
        uid: old.uid,
        fullName: name,
        phone: old.phone,
        email: old.email,
        role: old.role,
      ));

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Profil diperbarui.')));
      context.pop();
    } on TimeoutException {
      _fail('Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      _fail('Gagal menyimpan profil (${e.code}).');
    } catch (_) {
      _fail('Terjadi kesalahan. Silakan coba lagi.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.read<SessionNotifier>().profile;
    final phone = profile?.phone ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          color: AppColors.textDark,
          tooltip: 'Kembali',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home/employer/profile');
            }
          },
        ),
        title: const Text(
          'Ubah Profil',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.employer),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: const Color(0xFFFDE9A5),
                    child: Text(
                      ApplicantTile.initialsOf(_name.text),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF7A5B00),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE3ECE7)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _field(
                        controller: _name,
                        label: 'Nama lengkap',
                        hint: 'Nama kamu',
                        maxLength: 50,
                        capitalization: TextCapitalization.words,
                        onChanged: (_) => setState(() {}),
                      ),
                      _field(
                        controller: _address,
                        label: 'Alamat utama',
                        hint: 'Contoh: Tamalanrea, Makassar',
                        maxLength: 100,
                        capitalization: TextCapitalization.words,
                      ),
                      TextField(
                        controller: TextEditingController(
                            text: phone.isEmpty ? '-' : phone),
                        enabled: false,
                        decoration: InputDecoration(
                          labelText: 'Nomor HP',
                          helperText: 'Nomor HP tidak bisa diubah di sini.',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: Color(0xFFB3261E),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.employer,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Simpan',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required int maxLength,
    required TextCapitalization capitalization,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        maxLength: maxLength,
        textCapitalization: capitalization,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          counterText: '',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}