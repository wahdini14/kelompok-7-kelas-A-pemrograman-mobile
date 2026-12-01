import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/seeker_profile.dart';

/// Pesan error profil yang aman ditampilkan ke pengguna.
class ProfileException implements Exception {
  final String message;
  const ProfileException(this.message);

  @override
  String toString() => message;
}

/// Urusan data halaman Profil (dokumen "users/{uid}" yang privat
/// dan salinan publiknya di "public_profiles/{uid}").
class ProfileService {
  ProfileService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  /// Memantau profil [uid]. Tampilan ikut berubah saat data disimpan.
  Stream<SeekerProfile> watchSeekerProfile(String uid) {
    return _userDoc(uid).snapshots().map(
          (snapshot) => SeekerProfile.fromMap(uid, snapshot.data() ?? {}),
        );
  }

  /// Menyimpan nama, headline, dan kota (dari form "Ubah Profil").
  Future<void> updateBasicInfo(
    String uid, {
    required String fullName,
    required String headline,
    required String city,
  }) {
    return _run(uid, () => _userDoc(uid).update({
          'fullName': fullName,
          'headline': headline,
          'city': city,
        }));
  }

  /// Menambah satu keahlian. arrayUnion: tidak akan tersimpan dobel.
  Future<void> addSkill(String uid, String skill) {
    return _run(uid, () => _userDoc(uid).update({
          'skills': FieldValue.arrayUnion([skill]),
        }));
  }

  Future<void> removeSkill(String uid, String skill) {
    return _run(uid, () => _userDoc(uid).update({
          'skills': FieldValue.arrayRemove([skill]),
        }));
  }

  Future<void> addExperience(String uid, WorkExperience experience) {
    return _run(uid, () => _userDoc(uid).update({
          'experiences': FieldValue.arrayUnion([experience.toMap()]),
        }));
  }

  /// Menghapus pengalaman. Firestore mencocokkan isi map yang sama persis.
  Future<void> removeExperience(String uid, WorkExperience experience) {
    return _run(uid, () => _userDoc(uid).update({
          'experiences': FieldValue.arrayRemove([experience.toMap()]),
        }));
  }

  /// Menyalin data profil yang boleh dilihat orang lain ke
  /// "public_profiles/{uid}". Nomor HP dan email TIDAK ikut disalin,
  /// sehingga dokumen "users" tetap privat.
  ///
  /// Formatnya mengikuti halaman Profil Pelamar (sisi Pemberi Kerja):
  /// experience = [{title, detail}], contoh detail: "Keluarga Pak Hasan · 2024–sekarang".
  Future<void> syncPublicProfile(String uid) async {
    final snapshot =
        await _userDoc(uid).get().timeout(const Duration(seconds: 15));
    final profile = SeekerProfile.fromMap(uid, snapshot.data() ?? {});

    // Jumlah pekerjaan yang sudah selesai (untuk Profil Pelamar)
    final done = await _db
        .collection('job_applications')
        .where('applicantId', isEqualTo: uid)
        .where('status', isEqualTo: 'done')
        .count()
        .get()
        .timeout(const Duration(seconds: 15));

    await _db.collection('public_profiles').doc(uid).set({
      'fullName': profile.fullName,
      'headline': profile.headline,
      'city': profile.city,
      'skills': profile.skills,
      'experience': [
        for (final e in profile.experiences)
          {
            'title': e.title,
            'detail': [e.place, e.period]
                .where((text) => text.trim().isNotEmpty)
                .join(' · '),
          },
      ],
      'completedJobs': done.count ?? 0,
      // Tanggal daftar, untuk statistik "Bergabung"
      if (snapshot.data()?['createdAt'] != null)
        'createdAt': snapshot.data()!['createdAt'],
      'updatedAt': FieldValue.serverTimestamp(),
    }).timeout(const Duration(seconds: 15));
  }

  /// Menjalankan [action] dengan batas waktu dan pesan error yang jelas,
  /// lalu memperbarui profil publik [uid].
  Future<void> _run(String uid, Future<void> Function() action) async {
    try {
      await action().timeout(const Duration(seconds: 15));
      await syncPublicProfile(uid);
    } on TimeoutException {
      throw const ProfileException(
          'Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      throw ProfileException('Gagal menyimpan profil (${e.code}).');
    }
  }
}
