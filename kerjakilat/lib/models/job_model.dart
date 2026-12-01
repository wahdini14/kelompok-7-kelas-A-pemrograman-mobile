import 'package:cloud_firestore/cloud_firestore.dart';

import 'job_category.dart';
import 'job_duration.dart';

/// Data pekerjaan yang dibaca dari Firestore (koleksi "jobs").
class JobModel {
  static const String statusOpen = 'open'; // aktif
  static const String statusClosed = 'closed'; // ditutup
  static const String statusAssigned = 'assigned'; // ditugaskan
  static const String statusDone = 'done'; // selesai

  final String id;
  final String employerId;

  /// Nama pemberi kerja (disalin saat posting). Kosong pada data lama.
  final String employerName;
  final String title;
  final JobCategory category;
  final String description;
  final String location;
  final int wage;
  final int durationValue;
  final DurationUnit durationUnit;
  final String status;
  final DateTime createdAt;
  final String assignedApplicantId;
  final String assignedApplicantName;

  const JobModel({
    required this.id,
    required this.employerId,
    required this.employerName,
    required this.title,
    required this.category,
    required this.description,
    required this.location,
    required this.wage,
    required this.durationValue,
    required this.durationUnit,
    required this.status,
    required this.createdAt,
        this.assignedApplicantId = '',
        this.assignedApplicantName = '',
  });

  factory JobModel.fromMap(String id, Map<String, dynamic> map) {
    // Data lama menyimpan durasi di "durationDays" (selalu dalam hari).
    final value = (map['durationValue'] as num?)?.toInt();
    final legacyDays = (map['durationDays'] as num?)?.toInt();

    final int durationValue;
    final DurationUnit durationUnit;
    if (value != null) {
      durationValue = value;
      durationUnit = DurationUnit.fromValue(map['durationUnit'] as String?);
    } else {
      durationValue = legacyDays ?? 1;
      durationUnit = DurationUnit.day;
    }

    // createdAt kosong sebentar setelah posting (menunggu waktu server),
    // dianggap "sekarang" agar pekerjaan baru langsung tampil di paling atas.
    final created = map['createdAt'];

    return JobModel(
      id: id,
      employerId: (map['employerId'] ?? '') as String,
      employerName: (map['employerName'] ?? '') as String,
      title: (map['title'] ?? '') as String,
      category: JobCategory.fromValue((map['category'] ?? '') as String),
      description: (map['description'] ?? '') as String,
      location: (map['location'] ?? '') as String,
      wage: (map['wage'] as num?)?.toInt() ?? 0,
      durationValue: durationValue,
      durationUnit: durationUnit,
      status: (map['status'] ?? statusOpen) as String,
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
      assignedApplicantId: (map['assignedApplicantId'] ?? '') as String,
      assignedApplicantName: (map['assignedApplicantName'] ?? '') as String,
    );
  }

  /// Contoh: "2 hari", "3 jam".
  String get durationText => formatDuration(durationValue, durationUnit);

  /// Nama yang ditampilkan; "Pemberi Kerja" untuk data lama tanpa nama.
  String get employerDisplayName =>
      employerName.isEmpty ? 'Pemberi Kerja' : employerName;
}