import 'package:cloud_firestore/cloud_firestore.dart';

/// Data lamaran yang dibaca dari Firestore (koleksi "job_applications").
class ApplicationModel {
  static const String statusNew = 'new'; // belum ditinjau
  static const String statusAccepted = 'accepted';
  static const String statusRejected = 'rejected';

  final String id;
  final String jobId;
  final String employerId;
  final String applicantId;
  final String applicantName;
  final String jobTitle;
  final String status;
  final DateTime createdAt;

  const ApplicationModel({
    required this.id,
    required this.jobId,
    required this.employerId,
    required this.applicantId,
    required this.applicantName,
    required this.jobTitle,
    required this.status,
    required this.createdAt,
  });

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
    );
  }
}