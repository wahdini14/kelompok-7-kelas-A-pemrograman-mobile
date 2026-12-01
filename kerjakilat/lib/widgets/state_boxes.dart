import 'package:material_ui/material_ui.dart';

import '../core/app_colors.dart';

/// Kotak putih berisi teks untuk keadaan data kosong.
class EmptyBox extends StatelessWidget {
  final String message;

  const EmptyBox({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
      ),
    );
  }
}

/// Kotak putih berisi indikator loading.
class LoadingBox extends StatelessWidget {
  final Color color;

  const LoadingBox({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(strokeWidth: 3, color: color),
        ),
      ),
    );
  }
}

/// Kotak pesan gagal memuat dengan tombol "Coba lagi".
class ErrorBox extends StatelessWidget {
  final VoidCallback onRetry;

  const ErrorBox({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFB3261E);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            'Gagal memuat data. Periksa koneksi internet lalu coba lagi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: red),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Coba lagi',
              style: TextStyle(fontWeight: FontWeight.w700, color: red),
            ),
          ),
        ],
      ),
    );
  }
}