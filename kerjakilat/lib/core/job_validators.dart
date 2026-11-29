import '../models/job_duration.dart';
import 'input_formatters.dart';

/// Aturan validasi untuk form Tawarkan Pekerjaan.
/// Batasnya sama dengan aturan keamanan Firestore.
class JobValidators {
  JobValidators._();

  static String? title(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Judul pekerjaan wajib diisi.';
    if (v.length < 3) return 'Judul minimal 3 karakter.';
    return null;
  }

  static String? description(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Deskripsi tugas wajib diisi.';
    if (v.length < 10) return 'Deskripsi minimal 10 karakter.';
    return null;
  }

  static String? location(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Lokasi wajib diisi.';
    if (v.length < 5) return 'Lokasi terlalu singkat.';
    return null;
  }

  static String? wage(String? value) {
    final amount = parseRupiah(value ?? '');
    if (amount == null) return 'Upah wajib diisi.';
    if (amount <= 0) return 'Upah harus lebih dari 0.';
    return null;
  }

  /// Batas durasi mengikuti satuan: 24 jam, 90 hari, atau 12 minggu.
  static String? duration(String? value, DurationUnit unit) {
    final amount = int.tryParse((value ?? '').trim());
    if (amount == null) return 'Durasi wajib diisi.';
    if (amount < 1 || amount > unit.maxValue) {
      return 'Durasi 1 sampai ${unit.maxValue} ${unit.label}.';
    }
    return null;
  }
}