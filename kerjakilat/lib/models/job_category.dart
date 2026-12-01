/// Kategori pekerjaan (sesuai pilihan chip di form).
enum JobCategory {
  household('household', 'Rumah Tangga'),
  construction('construction', 'Bangunan'),
  transport('transport', 'Angkut'),
  shop('shop', 'Jaga Toko'),
  other('other', 'Lainnya');

  const JobCategory(this.value, this.label);

  /// Nilai yang disimpan di database.
  final String value;

  /// Nama yang ditampilkan ke pengguna.
  final String label;

  static JobCategory fromValue(String value) {
    return JobCategory.values.firstWhere(
      (c) => c.value == value,
      orElse: () => JobCategory.other,
    );
  }
}