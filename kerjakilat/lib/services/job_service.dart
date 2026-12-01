import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/validators.dart';
import '../models/job_category.dart';
import '../models/job_duration.dart';
import '../models/job_model.dart';

/// Pesan error yang aman ditampilkan langsung ke pengguna.
class JobException implements Exception {
  final String message;
  const JobException(this.message);

  @override
  String toString() => message;
}

/// Semua urusan data pekerjaan ada di sini.
class JobService {
  JobService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  /// Membuat ID baru untuk pekerjaan. Dipanggil sekali saat form dibuka,
  /// sehingga jika pengguna mencoba posting lagi setelah gagal,
  /// data yang sama ditimpa dan tidak menjadi dobel.
  String newJobId() => _db.collection('jobs').doc().id;

  /// Memantau pekerjaan milik [employerId]. Terbaru di paling atas.
  /// Daftar diperbarui otomatis saat data berubah.
  Stream<List<JobModel>> watchEmployerJobs(String employerId) {
    return _db
        .collection('jobs')
        .where('employerId', isEqualTo: employerId)
        .snapshots()
        .map(_toSortedJobs);
  }

  /// Memantau semua pekerjaan yang masih terbuka (untuk Pencari Kerja).
  /// Terbaru di paling atas. Pekerjaan yang ditutup hilang otomatis.
  Stream<List<JobModel>> watchOpenJobs() {
    return _db
        .collection('jobs')
        .where('status', isEqualTo: JobModel.statusOpen)
        .snapshots()
        .map(_toSortedJobs);
  }

  /// Memantau satu pekerjaan. Hasilnya null jika dokumen tidak ada.
  Stream<JobModel?> watchJob(String jobId) {
    return _db.collection('jobs').doc(jobId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return null;
      return JobModel.fromMap(snapshot.id, data);
    });
  }

  /// Menghitung pekerjaan milik [employerId] yang sudah selesai.
  Future<int> countCompletedJobs(String employerId) async {
    final snapshot = await _db
        .collection('jobs')
        .where('employerId', isEqualTo: employerId)
        .where('status', isEqualTo: JobModel.statusDone)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  /// Mengubah hasil Firestore menjadi daftar JobModel, terbaru di atas.
  /// Diurutkan di aplikasi supaya tidak perlu membuat indeks Firestore.
  List<JobModel> _toSortedJobs(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final list = snapshot.docs
        .map((doc) => JobModel.fromMap(doc.id, doc.data()))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Menyimpan pekerjaan baru milik pengguna yang sedang login.
  /// Nama pemberi kerja diambil dari profil akun dan disalin ke dokumen
  /// pekerjaan agar bisa dilihat Pencari Kerja.
  /// Nomor kontak disimpan terpisah di jobs/{id}/private/contact
  /// agar hanya terlihat oleh pelamar yang diterima.
  Future<void> createJob({
    required String jobId,
    required String title,
    required JobCategory category,
    required String description,
    required String location,
    required int wage,
    required int durationValue,
    required DurationUnit durationUnit,
    required String contactPhoneInput,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const JobException('Sesi login berakhir. Silakan masuk lagi.');
    }

    final contactPhone = Validators.normalizePhone(contactPhoneInput);
    if (contactPhone == null) {
      throw const JobException('Nomor kontak tidak valid.');
    }

    try {
      // Nama pemberi kerja diambil dari profil akun
      final profile = await _db
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(const Duration(seconds: 15));
      final employerName = (profile.data()?['fullName'] ?? '') as String;
      if (employerName.isEmpty) {
        throw const JobException(
            'Data akun tidak ditemukan. Silakan masuk lagi.');
      }

      final jobRef = _db.collection('jobs').doc(jobId);

      // Dua dokumen disimpan bersamaan: berhasil semua atau gagal semua.
      final batch = _db.batch();
      batch.set(jobRef, {
        'employerId': user.uid,
        'employerName': employerName,
        'title': title.trim(),
        'category': category.value,
        'description': description.trim(),
        'location': location.trim(),
        'wage': wage,
        'durationValue': durationValue,
        'durationUnit': durationUnit.value,
        'status': JobModel.statusOpen,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(jobRef.collection('private').doc('contact'), {
        'contactPhone': contactPhone,
      });

      // Tanpa internet, Firestore menunda tulisan tanpa memberi error,
      // jadi kita beri batas waktu agar pengguna tahu.
      await batch.commit().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const JobException(
          'Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const JobException(
            'Akun ini tidak diizinkan memposting pekerjaan.');
      }
      throw JobException('Gagal menyimpan pekerjaan (${e.code}).');
    }
  }

  /// Memperbarui pekerjaan milik pemberi kerja yang sedang login.
  Future<void> updateJob({
    required String jobId,
    required String title,
    required JobCategory category,
    required String description,
    required String location,
    required int wage,
    required int durationValue,
    required DurationUnit durationUnit,
    required String contactPhoneInput,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw const JobException(
        'Sesi login berakhir. Silakan masuk lagi.',
      );
    }

    final contactPhone =
        Validators.normalizePhone(contactPhoneInput);

    if (contactPhone == null) {
      throw const JobException('Nomor kontak tidak valid.');
    }

    try {
      final jobRef = _db.collection('jobs').doc(jobId);
      final jobSnapshot = await jobRef.get();

      if (!jobSnapshot.exists ||
          jobSnapshot.data()?['employerId'] != user.uid) {
        throw const JobException(
          'Pekerjaan tidak ditemukan atau bukan milik akun ini.',
        );
      }

      final batch = _db.batch();

      batch.update(jobRef, {
        'title': title.trim(),
        'category': category.value,
        'description': description.trim(),
        'location': location.trim(),
        'wage': wage,
        'durationValue': durationValue,
        'durationUnit': durationUnit.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.set(
        jobRef.collection('private').doc('contact'),
        {'contactPhone': contactPhone},
        SetOptions(merge: true),
      );

      await batch.commit().timeout(
        const Duration(seconds: 15),
      );
    } on TimeoutException {
      throw const JobException(
        'Koneksi lambat atau terputus.',
      );
    } on FirebaseException catch (e) {
      throw JobException(
        'Gagal memperbarui pekerjaan (${e.code}).',
      );
    }
  }

  /// Menandai pekerjaan sebagai selesai.
  /// Menandai pekerjaan selesai. Lamaran pekerja yang ditugaskan ikut
  /// menjadi "done", supaya pekerja melihat status Selesai dan kedua pihak
  /// bisa saling menilai. [applicationId] boleh diisi jika sudah diketahui.
  Future<void> markJobDone(String jobId, {String? applicationId}) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw const JobException(
        'Sesi login berakhir. Silakan masuk lagi.',
      );
    }

    try {
      final jobRef = _db.collection('jobs').doc(jobId);
      final snapshot = await jobRef.get();

      if (!snapshot.exists ||
          snapshot.data()?['employerId'] != user.uid) {
        throw const JobException(
          'Pekerjaan tidak ditemukan atau bukan milik akun ini.',
        );
      }

      final assignedId =
          (snapshot.data()?['assignedApplicantId'] ?? '') as String;
      final appId = applicationId ??
          (assignedId.isEmpty ? null : '${jobId}_$assignedId');

      final batch = _db.batch();
      batch.update(jobRef, {
        'status': JobModel.statusDone,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (appId != null) {
        batch.update(_db.collection('job_applications').doc(appId), {
          'status': 'done',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } on FirebaseException catch (e) {
      throw JobException(
        'Gagal menyelesaikan pekerjaan (${e.code}).',
      );
    }
  }
}