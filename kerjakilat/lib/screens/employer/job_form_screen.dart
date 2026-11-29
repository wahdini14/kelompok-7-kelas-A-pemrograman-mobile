import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/input_formatters.dart';
import '../../core/job_validators.dart';
import '../../core/validators.dart';
import '../../models/job_category.dart';
import '../../models/job_duration.dart';
import '../../services/job_service.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_error_box.dart';
import '../../widgets/employer/category_chips.dart';
import '../../widgets/primary_button.dart';

/// Form "Tawarkan Pekerjaan" untuk Pemberi Kerja.
class JobFormScreen extends StatefulWidget {
  const JobFormScreen({super.key});

  @override
  State<JobFormScreen> createState() => _JobFormScreenState();
}

class _JobFormScreenState extends State<JobFormScreen> {
  static const Color _green = AppColors.employer;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _locationController = TextEditingController();
  final _wageController = TextEditingController();
  final _durationController = TextEditingController();
  final _contactController = TextEditingController();

  // ID pekerjaan dibuat sekali di awal (lihat JobService.newJobId)
  late final String _jobId;

  JobCategory? _category;
  DurationUnit _durationUnit = DurationUnit.day;
  bool _showCategoryError = false;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _jobId = context.read<JobService>().newJobId();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _locationController.dispose();
    _wageController.dispose();
    _durationController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home/employer');
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_loading) return;
    setState(() => _error = null);

    // 1. Validasi semua isian dan kategori
    final formOk = _formKey.currentState!.validate();
    if (_category == null) setState(() => _showCategoryError = true);
    if (!formOk || _category == null) return;

    setState(() => _loading = true);
    final service = context.read<JobService>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    try {
      // 2. Simpan ke Firestore
      await service.createJob(
        jobId: _jobId,
        title: _titleController.text,
        category: _category!,
        description: _descController.text,
        location: _locationController.text,
        wage: parseRupiah(_wageController.text)!,
        durationValue: int.parse(_durationController.text.trim()),
        durationUnit: _durationUnit,
        contactPhoneInput: _contactController.text,
      );

      // 3. Kembali ke Beranda
      messenger.showSnackBar(
        const SnackBar(content: Text('Pekerjaan berhasil diposting.')),
      );
      router.pop();
    } on JobException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      debugPrint('Posting pekerjaan gagal: $e');
      if (mounted) setState(() => _error = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F4),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppTextField(
                        label: 'Judul pekerjaan',
                        hint: 'Contoh: Tukang cat pagar',
                        controller: _titleController,
                        accentColor: _green,
                        textCapitalization: TextCapitalization.sentences,
                        maxLength: 80,
                        validator: JobValidators.title,
                        enabled: !_loading,
                      ),
                      const SizedBox(height: 16),
                      CategoryChips(
                        selected: _category,
                        enabled: !_loading,
                        errorText: _showCategoryError
                            ? 'Pilih salah satu kategori.'
                            : null,
                        onChanged: (c) => setState(() {
                          _category = c;
                          _showCategoryError = false;
                        }),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Deskripsi tugas',
                        hint: 'Jelaskan apa yang harus dikerjakan, alat yang '
                            'disediakan, dan jam kerja.',
                        controller: _descController,
                        accentColor: _green,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 4,
                        maxLines: 4,
                        maxLength: 500,
                        validator: JobValidators.description,
                        enabled: !_loading,
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Lokasi',
                        hint: 'Contoh: Jl. Perintis Kemerdekaan, Tamalanrea',
                        controller: _locationController,
                        accentColor: _green,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 120,
                        validator: JobValidators.location,
                        enabled: !_loading,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppTextField(
                              label: 'Upah (Rp)',
                              hint: '150.000',
                              controller: _wageController,
                              accentColor: _green,
                              keyboardType: TextInputType.number,
                              inputFormatters: [ThousandsSeparatorFormatter()],
                              validator: JobValidators.wage,
                              enabled: !_loading,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppTextField(
                              label: 'Durasi',
                              hint: '1',
                              controller: _durationController,
                              accentColor: _green,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(2),
                              ],
                              // Batas durasi mengikuti satuan yang dipilih
                              validator: (v) =>
                                  JobValidators.duration(v, _durationUnit),
                              enabled: !_loading,
                              suffixWidget: _UnitPicker(
                                unit: _durationUnit,
                                enabled: !_loading,
                                onChanged: (u) =>
                                    setState(() => _durationUnit = u),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Nomor kontak untuk pekerjaan ini',
                        hint: '08xx-xxxx-xxxx',
                        controller: _contactController,
                        accentColor: _green,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        validator: Validators.phone,
                        enabled: !_loading,
                        onSubmitted: _submit,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Hanya terlihat oleh pelamar yang kamu terima.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Bagian bawah: pesan error (jika ada) dan tombol posting
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_error != null) ...[
                    AuthErrorBox(message: _error!),
                    const SizedBox(height: 10),
                  ],
                  PrimaryButton(
                    label: 'Posting Pekerjaan',
                    color: _green,
                    loading: _loading,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Bagian atas: tombol kembali dan judul di tengah.
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          InkWell(
            onTap: _loading ? null : _goBack,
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
          const Expanded(
            child: Text(
              'Tawarkan Pekerjaan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
          const SizedBox(width: 42), // penyeimbang agar judul tepat di tengah
        ],
      ),
    );
  }
}

/// Menu kecil di dalam kolom Durasi untuk memilih jam, hari, atau minggu.
class _UnitPicker extends StatelessWidget {
  final DurationUnit unit;
  final bool enabled;
  final ValueChanged<DurationUnit> onChanged;

  const _UnitPicker({
    required this.unit,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<DurationUnit>(
      enabled: enabled,
      tooltip: 'Pilih satuan durasi',
      initialValue: unit,
      onSelected: onChanged,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (context) => DurationUnit.values
          .map((u) => PopupMenuItem<DurationUnit>(
                value: u,
                child: Text(u.label),
              ))
          .toList(),
      child: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              unit.label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.employer,
              ),
            ),
            const Icon(Icons.arrow_drop_down_rounded,
                color: AppColors.employer, size: 22),
          ],
        ),
      ),
    );
  }
}