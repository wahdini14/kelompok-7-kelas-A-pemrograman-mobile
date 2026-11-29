import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/job_category.dart';
import '../models/job_model.dart';
import 'job_service.dart';

/// Pengelola data Beranda Pencari Kerja.
/// Memantau semua pekerjaan terbuka, lalu menerapkan pencarian,
/// filter kategori, dan batas tampilan. Tampilan cukup membaca hasilnya.
class SeekerHomeController extends ChangeNotifier {
  SeekerHomeController({required this._jobService}) {
    start();
  }

  /// Jumlah pekerjaan yang ditampilkan sebelum menekan "Lihat semua".
  static const int previewCount = 5;

  final JobService _jobService;
  StreamSubscription<List<JobModel>>? _subscription;

  List<JobModel> _jobs = const [];
  bool _loaded = false;
  bool _hasError = false;

  String _query = '';
  JobCategory? _category; // null = Semua
  bool _showAll = false;

  /// Mulai (atau mulai ulang) memantau data. Juga dipakai tombol "Coba lagi".
  void start() {
    _subscription?.cancel();
    _loaded = false;
    _hasError = false;
    notifyListeners();

    _subscription = _jobService.watchOpenJobs().listen(
      (jobs) {
        _jobs = jobs;
        _loaded = true;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Gagal memuat daftar pekerjaan: $error');
        _hasError = true;
        notifyListeners();
      },
    );
  }

  // ---------- Status ----------

  bool get isLoading => !_hasError && !_loaded;
  bool get hasError => _hasError;

  /// Ada pekerjaan terbuka (sebelum pencarian dan filter)?
  bool get hasAnyJobs => _jobs.isNotEmpty;

  // ---------- Pencarian dan filter ----------

  JobCategory? get category => _category;
  bool get showAll => _showAll;

  void setQuery(String value) {
    final trimmed = value.trim();
    if (trimmed == _query) return;
    _query = trimmed;
    notifyListeners();
  }

  void setCategory(JobCategory? category) {
    _category = category;
    notifyListeners();
  }

  void toggleShowAll() {
    _showAll = !_showAll;
    notifyListeners();
  }

  // ---------- Hasil ----------

  /// Pekerjaan yang cocok dengan pencarian (judul) dan kategori.
  List<JobModel> get filteredJobs {
    final q = _query.toLowerCase();
    return _jobs.where((job) {
      final categoryOk = _category == null || job.category == _category;
      final queryOk = q.isEmpty || job.title.toLowerCase().contains(q);
      return categoryOk && queryOk;
    }).toList();
  }

  /// Pekerjaan yang benar-benar ditampilkan (dibatasi kecuali "Lihat semua").
  List<JobModel> get visibleJobs {
    final list = filteredJobs;
    return _showAll ? list : list.take(previewCount).toList();
  }

  /// Tombol "Lihat semua" hanya perlu muncul jika hasil lebih dari batas.
  bool get canExpand => filteredJobs.length > previewCount;

  /// Jumlah pekerjaan yang diposting hari ini.
  int get newTodayCount {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    return _jobs.where((j) => !j.createdAt.isBefore(startOfDay)).length;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}