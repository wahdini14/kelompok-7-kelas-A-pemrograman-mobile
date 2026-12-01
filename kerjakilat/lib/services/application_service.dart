import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/application_model.dart';
import '../models/job_model.dart';
import '../models/user_model.dart';
import 'job_service.dart' show JobException;

/// Pesan error lamaran (sisi Pencari Kerja) yang aman ditampilkan ke pengguna.
class ApplicationException implements Exception {
  final String message;
  const ApplicationException(this.message);

  @override
  String toString() => message;
}

/// Urusan data lamaran.
class ApplicationService {
  ApplicationService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  /// Memantau lamaran yang masuk ke pekerjaan milik [employerId].
  /// Terbaru di paling atas. Daftar diperbarui otomatis saat data berubah.
  Stream<List<ApplicationModel>> watchEmployerApplications(String employerId) {
    return _db
        .collection('job_applications')
        .where('employerId', isEqualTo: employerId)
        .snapshots()
        .map(_toSortedApplications);
  }

  /// Memantau lamaran untuk satu pekerjaan (layar Daftar Pelamar).
  Stream<List<ApplicationModel>> watchJobApplications({
    required String jobId,
    required String employerId,
  }) {
    return _db
        .collection('job_applications')
        .where('employerId', isEqualTo: employerId)
        .where('jobId', isEqualTo: jobId)
        .snapshots()
        .map(_toSortedApplications);
  }

  // ===================== Sisi Pencari Kerja =====================

  /// Memantau semua lamaran yang dikirim oleh [applicantId] (layar Lamaran Saya).
  /// Terbaru di paling atas.
  Stream<List<ApplicationModel>> watchMyApplications(String applicantId) {
    return _db
        .collection('job_applications')
        .where('applicantId', isEqualTo: applicantId)
        .snapshots()
        .map(_toSortedApplications);
  }

  /// Memantau lamaran [applicantId] untuk satu pekerjaan.
  /// Hasilnya null jika belum pernah melamar.
  Stream<ApplicationModel?> watchApplication(String jobId, String applicantId) {
    return _db
        .collection('job_applications')
        .doc(ApplicationModel.idFor(jobId, applicantId))
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data();
      if (data == null) return null;
      return ApplicationModel.fromMap(snapshot.id, data);
    });
  }

  /// Mengirim lamaran [applicant] untuk [job].
  /// ID dokumen "jobId_uidPelamar" mencegah lamaran dobel.
  /// Data pekerjaan yang perlu ditampilkan disalin ke dokumen lamaran.
  Future<void> apply({
    required JobModel job,
    required UserModel applicant,
  }) async {
    if (job.status != JobModel.statusOpen) {
      throw const ApplicationException('Pekerjaan ini sudah tidak menerima pelamar.');
    }

    final ref = _db
        .collection('job_applications')
        .doc(ApplicationModel.idFor(job.id, applicant.uid));

    try {
      final existing = await ref.get().timeout(const Duration(seconds: 15));
      if (existing.exists) {
        throw const ApplicationException('Kamu sudah melamar pekerjaan ini.');
      }

      await ref.set({
        'jobId': job.id,
        'employerId': job.employerId,
        'employerName': job.employerName,
        'applicantId': applicant.uid,
        'applicantName': applicant.fullName,
        'jobTitle': job.title,
        'jobLocation': job.location,
        'wage': job.wage,
        'status': ApplicationModel.statusNew,
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ApplicationException(
          'Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const ApplicationException(
            'Akun ini tidak diizinkan mengirim lamaran.');
      }
      throw ApplicationException('Gagal mengirim lamaran (${e.code}).');
    }
  }

  /// Pencari Kerja mengonfirmasi pekerjaan sudah selesai DAN upah sudah
  /// diterima (layar A10). Lamaran berubah dari "accepted" menjadi "done".
  Future<void> confirmDoneBySeeker(ApplicationModel application) async {
    if (application.status != ApplicationModel.statusAccepted) {
      throw const ApplicationException(
          'Hanya lamaran yang sudah diterima yang bisa dikonfirmasi selesai.');
    }
    try {
      await _db
          .collection('job_applications')
          .doc(application.id)
          .update({
        'status': ApplicationModel.statusDone,
        'seekerConfirmedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ApplicationException(
          'Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      throw ApplicationException('Gagal mengonfirmasi selesai (${e.code}).');
    }
  }

  // ===================== Bersama =====================

  List<ApplicationModel> _toSortedApplications(
      QuerySnapshot<Map<String, dynamic>> snapshot) {
    final list = snapshot.docs
        .map((doc) => ApplicationModel.fromMap(doc.id, doc.data()))
        .toList();
    // Diurutkan di aplikasi supaya tidak perlu membuat indeks Firestore
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Menerima pelamar: lamaran menjadi "accepted" dan pekerjaan menjadi
  /// "assigned". Dua dokumen diubah bersamaan (berhasil semua atau gagal semua).
  Future<void> acceptApplication(ApplicationModel application) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const JobException('Sesi login berakhir. Silakan masuk lagi.');
    }

    try {
      final jobRef = _db.collection('jobs').doc(application.jobId);
      final appRef = _db.collection('job_applications').doc(application.id);

      final jobSnapshot = await jobRef.get();
      final jobData = jobSnapshot.data();
      if (jobData == null || jobData['employerId'] != user.uid) {
        throw const JobException(
            'Pekerjaan tidak ditemukan atau bukan milik akun ini.');
      }
      if (jobData['status'] != JobModel.statusOpen) {
        throw const JobException(
            'Pekerjaan ini sudah tidak aktif, pelamar tidak bisa diterima.');
      }

      final batch = _db.batch();
      batch.update(appRef, {
        'status': ApplicationModel.statusAccepted,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.update(jobRef, {
        'status': JobModel.statusAssigned,
        'assignedApplicantId': application.applicantId,
        'assignedApplicantName': application.applicantName,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const JobException(
          'Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      throw JobException('Gagal menerima pelamar (${e.code}).');
    }
  }

  /// Menolak pelamar: lamaran menjadi "rejected".
  Future<void> rejectApplication(ApplicationModel application) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const JobException('Sesi login berakhir. Silakan masuk lagi.');
    }
    if (application.employerId != user.uid) {
      throw const JobException('Lamaran ini bukan milik akun ini.');
    }

    try {
      await _db
          .collection('job_applications')
          .doc(application.id)
          .update({
        'status': ApplicationModel.statusRejected,
        'updatedAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const JobException(
          'Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      throw JobException('Gagal menolak pelamar (${e.code}).');
    }
  }

  /// Mengambil satu lamaran (null jika tidak ada).
  Future<ApplicationModel?> fetchApplication(String applicationId) async {
    try {
      final snapshot = await _db
          .collection('job_applications')
          .doc(applicationId)
          .get()
          .timeout(const Duration(seconds: 15));
      final data = snapshot.data();
      if (data == null) return null;
      return ApplicationModel.fromMap(snapshot.id, data);
    } on TimeoutException {
      throw const JobException(
          'Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      throw JobException('Gagal memuat lamaran (${e.code}).');
    }
  }

  /// Mengambil data profil pelamar dari koleksi "users".
  Future<Map<String, dynamic>?> fetchApplicantProfile(
      String applicantId) async {
    try {
      final snapshot = await _db
          .collection('public_profiles')
          .doc(applicantId)
          .get()
          .timeout(const Duration(seconds: 15));
      return snapshot.data();
    } on TimeoutException {
      throw const JobException('Koneksi lambat atau terputus.');
    } on FirebaseException catch (e) {
      throw JobException('Gagal memuat profil (${e.code}).');
    }
  }
}