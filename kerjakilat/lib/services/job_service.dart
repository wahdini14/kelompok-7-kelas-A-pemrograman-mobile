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
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => JobModel.fromMap(doc.id, doc.data()))
          .toList();
      // Diurutkan di aplikasi supaya tidak perlu membuat indeks Firestore
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Menyimpan pekerjaan baru milik pengguna yang sedang login.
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

    final jobRef = _db.collection('jobs').doc(jobId);

    // Dua dokumen disimpan bersamaan: berhasil semua atau gagal semua.
    final batch = _db.batch();
    batch.set(jobRef, {
      'employerId': user.uid,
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

    try {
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
}