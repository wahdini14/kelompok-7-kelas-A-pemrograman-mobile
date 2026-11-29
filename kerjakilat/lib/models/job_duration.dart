/// Satuan durasi pekerjaan beserta batas maksimalnya.
enum DurationUnit {
  hour('hour', 'jam', 24),
  day('day', 'hari', 90),
  week('week', 'minggu', 12);

  const DurationUnit(this.value, this.label, this.maxValue);

  /// Nilai yang disimpan di database.
  final String value;

  /// Nama yang ditampilkan ke pengguna.
  final String label;

  /// Durasi terbesar yang diizinkan untuk satuan ini.
  final int maxValue;

  static DurationUnit fromValue(String? value) {
    return DurationUnit.values.firstWhere(
      (u) => u.value == value,
      orElse: () => DurationUnit.day,
    );
  }
}

/// Contoh: formatDuration(2, DurationUnit.day) menghasilkan "2 hari".
String formatDuration(int amount, DurationUnit unit) {
  return '$amount ${unit.label}';
}