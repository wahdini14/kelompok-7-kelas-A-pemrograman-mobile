import 'package:cloud_firestore/cloud_firestore.dart';

/// Satu penilaian setelah pekerjaan selesai (koleksi "ratings").
///
/// ID dokumen: "idLamaran_uidPenilai", sehingga setiap orang hanya bisa
/// menilai satu kali per pekerjaan.
///   - Pencari Kerja menilai Pemberi Kerja
///   - Pemberi Kerja menilai Pencari Kerja (pekerja)
class RatingModel {
  final String id;
  final String applicationId;
  final String jobId;
  final String jobTitle;
  final String raterId;
  final String raterName;
  final String rateeId;
  final int stars; // 1–5
  final List<String> tags;
  final String comment;
  final DateTime createdAt;

  const RatingModel({
    required this.id,
    required this.applicationId,
    required this.jobId,
    required this.jobTitle,
    required this.raterId,
    required this.raterName,
    required this.rateeId,
    required this.stars,
    required this.tags,
    required this.comment,
    required this.createdAt,
  });

  static String idFor(String applicationId, String raterId) =>
      '${applicationId}_$raterId';

  factory RatingModel.fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];
    final rawTags = map['tags'];
    return RatingModel(
      id: id,
      applicationId: (map['applicationId'] ?? '') as String,
      jobId: (map['jobId'] ?? '') as String,
      jobTitle: (map['jobTitle'] ?? '') as String,
      raterId: (map['raterId'] ?? '') as String,
      raterName: (map['raterName'] ?? '') as String,
      rateeId: (map['rateeId'] ?? '') as String,
      stars: (map['stars'] as num?)?.toInt() ?? 0,
      tags: rawTags is List ? rawTags.whereType<String>().toList() : const [],
      comment: (map['comment'] ?? '') as String,
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
    );
  }

  /// Arti jumlah bintang, contoh: 4 → "Bagus".
  static String labelFor(int stars) => switch (stars) {
        1 => 'Buruk',
        2 => 'Kurang',
        3 => 'Cukup',
        4 => 'Bagus',
        5 => 'Sangat bagus',
        _ => 'Pilih bintang',
      };
}

/// Ringkasan penilaian yang diterima seseorang (untuk statistik profil).
class RatingSummary {
  final double average;
  final int count;

  const RatingSummary(this.average, this.count);

  /// Contoh: "4,8". Tanda "-" jika belum pernah dinilai.
  String get display =>
      count == 0 ? '-' : average.toStringAsFixed(1).replaceAll('.', ',');
}
