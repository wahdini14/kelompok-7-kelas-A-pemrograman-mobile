import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/application_model.dart';

/// Urusan data lamaran.
class ApplicationService {
  ApplicationService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Memantau lamaran yang masuk ke pekerjaan milik [employerId].
  /// Terbaru di paling atas. Daftar diperbarui otomatis saat data berubah.
  Stream<List<ApplicationModel>> watchEmployerApplications(String employerId) {
    return _db
        .collection('job_applications')
        .where('employerId', isEqualTo: employerId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => ApplicationModel.fromMap(doc.id, doc.data()))
          .toList();
      // Diurutkan di aplikasi supaya tidak perlu membuat indeks Firestore
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }
}