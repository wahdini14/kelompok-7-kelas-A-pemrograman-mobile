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

/// Urusan data halaman Profil (dokumen "users/{uid}").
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
    return _run(() => _userDoc(uid).update({
          'fullName': fullName,
          'headline': headline,
          'city': city,
        }));
  }

  /// Menambah satu keahlian. arrayUnion: tidak akan tersimpan dobel.
  Future<void> addSkill(String uid, String skill) {
    return _run(() => _userDoc(uid).update({
          'skills': FieldValue.arrayUnion([skill]),
        }));
  }

  Future<void> removeSkill(String uid, String skill) {
    return _run(() => _userDoc(uid).update({
          'skills': FieldValue.arrayRemove([skill]),
        }));
  }

  Future<void> addExperience(String uid, WorkExperience experience) {
    return _run(() => _userDoc(uid).update({
          'experiences': FieldValue.arrayUnion([experience.toMap()]),
        }));
  }

  /// Menghapus pengalaman. Firestore mencocokkan isi map yang sama persis.
  Future<void> removeExperience(String uid, WorkExperience experience) {
    return _run(() => _userDoc(uid).update({
          'experiences': FieldValue.arrayRemove([experience.toMap()]),
        }));
  }

  /// Menjalankan [action] dengan batas waktu dan pesan error yang jelas.
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ProfileException(
          'Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      throw ProfileException('Gagal menyimpan profil (${e.code}).');
    }
  }
}
