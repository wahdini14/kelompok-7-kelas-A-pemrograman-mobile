import 'package:cloud_firestore/cloud_firestore.dart';

/// Data lamaran yang dibaca dari Firestore (koleksi "job_applications").
///
/// ID dokumen dibuat dari "jobId_applicantId", sehingga satu pencari kerja
/// hanya bisa melamar satu kali untuk pekerjaan yang sama.
class ApplicationModel {
  static const String statusNew = 'new'; // belum ditinjau (Dilamar)
  static const String statusAccepted = 'accepted'; // Diterima
  static const String statusRejected = 'rejected'; // Ditolak
  static const String statusDone = 'done'; // pekerjaan sudah Selesai

  final String id;
  final String jobId;
  final String employerId;
  final String applicantId;
  final String applicantName;
  final String jobTitle;
  final String status;
  final DateTime createdAt;

  // Disalin dari data pekerjaan saat melamar, supaya halaman
  // "Lamaran Saya" tidak perlu membaca dokumen pekerjaan satu per satu.
  // Kosong/0 pada data lama.
  final String employerName;
  final String jobLocation;
  final int wage;

  const ApplicationModel({
    required this.id,
    required this.jobId,
    required this.employerId,
    required this.applicantId,
    required this.applicantName,
    required this.jobTitle,
    required this.status,
    required this.createdAt,
    this.employerName = '',
    this.jobLocation = '',
    this.wage = 0,
  });

  /// Membuat ID dokumen lamaran. Contoh: "abc123_uidSuci".
  static String idFor(String jobId, String applicantId) =>
      '${jobId}_$applicantId';

  factory ApplicationModel.fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];

    return ApplicationModel(
      id: id,
      jobId: (map['jobId'] ?? '') as String,
      employerId: (map['employerId'] ?? '') as String,
      applicantId: (map['applicantId'] ?? '') as String,
      applicantName: (map['applicantName'] ?? '') as String,
      jobTitle: (map['jobTitle'] ?? '') as String,
      status: (map['status'] ?? statusNew) as String,
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
      employerName: (map['employerName'] ?? '') as String,
      jobLocation: (map['jobLocation'] ?? '') as String,
      wage: (map['wage'] as num?)?.toInt() ?? 0,
    );
  }

  /// Nama yang ditampilkan; "Pemberi Kerja" untuk data lama tanpa nama.
  String get employerDisplayName =>
      employerName.isEmpty ? 'Pemberi Kerja' : employerName;

  /// Lamaran yang masih berjalan (belum ditolak dan belum selesai).
  bool get isActive => status == statusNew || status == statusAccepted;
}
