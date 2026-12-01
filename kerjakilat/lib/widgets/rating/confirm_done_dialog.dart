import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/display_format.dart';

/// Dialog "Pekerjaan sudah selesai?" (desain A10 / B12).
///
/// Tombol "Ya" baru aktif setelah kotak pembayaran dicentang.
/// Mengembalikan true jika pengguna menekan "Ya, Selesai & Beri Nilai".
///
/// Contoh untuk Pencari Kerja:
///   showConfirmDoneDialog(context,
///     message: 'Konfirmasi bahwa pekerjaan ... sudah selesai dan upahnya sudah kamu terima.',
///     wage: 180000, checkboxLabel: 'Saya sudah menerima pembayaran',
///     accent: AppColors.seeker, accentLight: AppColors.seekerLight);
/// Untuk Pemberi Kerja cukup ganti teks dan warnanya (AppColors.employer).
Future<bool> showConfirmDoneDialog(
  BuildContext context, {
  required String message,
  required int wage,
  required String checkboxLabel,
  required Color accent,
  required Color accentLight,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => _ConfirmDoneDialog(
      message: message,
      wage: wage,
      checkboxLabel: checkboxLabel,
      accent: accent,
      accentLight: accentLight,
    ),
  );
  return result ?? false;
}

class _ConfirmDoneDialog extends StatefulWidget {
  final String message;
  final int wage;
  final String checkboxLabel;
  final Color accent;
  final Color accentLight;

  const _ConfirmDoneDialog({
    required this.message,
    required this.wage,
    required this.checkboxLabel,
    required this.accent,
    required this.accentLight,
  });

  @override
  State<_ConfirmDoneDialog> createState() => _ConfirmDoneDialogState();
}

class _ConfirmDoneDialogState extends State<_ConfirmDoneDialog> {
  bool _paid = false;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF1E7A4E);

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: Color(0xFFDDF3EA),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: green, size: 30),
            ),
            const SizedBox(height: 14),
            const Text(
              'Pekerjaan sudah selesai?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.textGrey,
              ),
            ),
            const SizedBox(height: 14),
            // Upah yang disepakati
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: widget.accentLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Upah yang disepakati',
                      style: TextStyle(fontSize: 13, color: AppColors.textGrey),
                    ),
                  ),
                  Text(
                    widget.wage > 0 ? formatRupiah(widget.wage) : '-',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: widget.accent,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            // Wajib dicentang supaya tombol "Ya" aktif
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _paid = !_paid),
              child: Row(
                children: [
                  Checkbox(
                    value: _paid,
                    activeColor: widget.accent,
                    onChanged: (value) => setState(() => _paid = value ?? false),
                  ),
                  Expanded(
                    child: Text(
                      widget.checkboxLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _paid ? () => Navigator.of(context).pop(true) : null,
                style: FilledButton.styleFrom(
                  backgroundColor: widget.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Ya, Selesai & Beri Nilai',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textDark,
                  side: const BorderSide(color: Color(0xFFE4E6F0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Belum',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
