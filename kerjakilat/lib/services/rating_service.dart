import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/rating_model.dart';

/// Pesan error penilaian yang aman ditampilkan ke pengguna.
class RatingException implements Exception {
  final String message;
  const RatingException(this.message);

  @override
  String toString() => message;
}

/// Urusan data penilaian. Dipakai oleh Pencari Kerja DAN Pemberi Kerja.
class RatingService {
  RatingService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _ratings =>
      _db.collection('ratings');

  /// Menyimpan penilaian. Hanya bisa dilakukan sekali per pekerjaan.
  Future<void> submit({
    required String applicationId,
    required String jobId,
    required String jobTitle,
    required String raterId,
    required String raterName,
    required String rateeId,
    required int stars,
    required List<String> tags,
    required String comment,
  }) async {
    if (stars < 1 || stars > 5) {
      throw const RatingException('Pilih 1 sampai 5 bintang dulu.');
    }
    final ref = _ratings.doc(RatingModel.idFor(applicationId, raterId));
    try {
      await ref.set({
        'applicationId': applicationId,
        'jobId': jobId,
        'jobTitle': jobTitle,
        'raterId': raterId,
        'raterName': raterName,
        'rateeId': rateeId,
        'stars': stars,
        'tags': tags,
        'comment': comment.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const RatingException(
          'Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const RatingException(
            'Penilaian tidak bisa dikirim. Mungkin kamu sudah pernah menilai '
            'pekerjaan ini, atau pekerjaannya belum selesai.');
      }
      throw RatingException('Gagal mengirim penilaian (${e.code}).');
    }
  }

  /// Penilaian yang sudah DIBERIKAN oleh [raterId].
  /// Hasil: idLamaran → jumlah bintang. Dipakai untuk menandai kartu
  /// "dinilai 5 bintang" atau menampilkan tombol "Beri Nilai".
  Stream<Map<String, int>> watchGivenBy(String raterId) {
    return _ratings
        .where('raterId', isEqualTo: raterId)
        .snapshots()
        .map((snapshot) => {
              for (final doc in snapshot.docs)
                (doc.data()['applicationId'] ?? '') as String:
                    ((doc.data()['stars'] as num?)?.toInt() ?? 0),
            });
  }

  /// Ringkasan penilaian yang DITERIMA oleh [rateeId] (rata-rata & jumlah).
  Stream<RatingSummary> watchSummaryFor(String rateeId) {
    return _ratings
        .where('rateeId', isEqualTo: rateeId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return const RatingSummary(0, 0);
      final total = snapshot.docs.fold<int>(
          0, (acc, doc) => acc + ((doc.data()['stars'] as num?)?.toInt() ?? 0));
      return RatingSummary(total / snapshot.docs.length, snapshot.docs.length);
    });
  }

  /// Semua penilaian yang DITERIMA oleh [rateeId], terbaru di atas.
  /// Dipakai halaman Profil Pelamar (rata-rata, ulasan terakhir, dll.).
  Future<List<RatingModel>> fetchReceived(String rateeId) async {
    try {
      final snapshot = await _ratings
          .where('rateeId', isEqualTo: rateeId)
          .get()
          .timeout(const Duration(seconds: 15));
      final list = snapshot.docs
          .map((doc) => RatingModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } on TimeoutException {
      throw const RatingException('Koneksi lambat atau terputus.');
    } on FirebaseException catch (e) {
      throw RatingException('Gagal memuat penilaian (${e.code}).');
    }
  }
}
