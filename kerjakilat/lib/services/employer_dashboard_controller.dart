import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/application_model.dart';
import '../models/job_model.dart';
import 'application_service.dart';
import 'job_service.dart';

/// Pengelola data Beranda Pemberi Kerja.
/// Memantau pekerjaan dan lamaran milik satu akun, lalu menghitung
/// semua angka dari data tersebut. Tampilan cukup membaca hasilnya.
class EmployerDashboardController extends ChangeNotifier {
  EmployerDashboardController({
    required JobService jobService,
    required ApplicationService applicationService,
    required this.employerId,
  })  : _jobService = jobService,
        _applicationService = applicationService {
    start();
  }

  final String employerId;
  final JobService _jobService;
  final ApplicationService _applicationService;

  StreamSubscription<List<JobModel>>? _jobSub;
  StreamSubscription<List<ApplicationModel>>? _appSub;

  List<JobModel> _jobs = const [];
  List<ApplicationModel> _applications = const [];
  bool _jobsLoaded = false;
  bool _appsLoaded = false;
  bool _hasError = false;

  /// Mulai (atau mulai ulang) memantau data. Juga dipakai tombol "Coba lagi".
  void start() {
    _jobSub?.cancel();
    _appSub?.cancel();
    _jobsLoaded = false;
    _appsLoaded = false;
    _hasError = false;
    notifyListeners();

    _jobSub = _jobService.watchEmployerJobs(employerId).listen(
      (jobs) {
        _jobs = jobs;
        _jobsLoaded = true;
        notifyListeners();
      },
      onError: _onError,
    );

    _appSub = _applicationService.watchEmployerApplications(employerId).listen(
      (applications) {
        _applications = applications;
        _appsLoaded = true;
        notifyListeners();
      },
      onError: _onError,
    );
  }

  void _onError(Object error) {
    debugPrint('Gagal memuat data beranda: $error');
    _hasError = true;
    notifyListeners();
  }

  // ---------- Status ----------

  bool get isLoading => !_hasError && (!_jobsLoaded || !_appsLoaded);
  bool get hasError => _hasError;

  // ---------- Statistik ----------

  List<JobModel> get activeJobs =>
      _jobs.where((j) => j.status == JobModel.statusOpen).toList();

  int get activeJobCount => activeJobs.length;

  int get doneJobCount =>
      _jobs.where((j) => j.status == JobModel.statusDone).length;

  int get newApplicantCount => _applications
      .where((a) => a.status == ApplicationModel.statusNew)
      .length;

  // ---------- Daftar ----------

  /// Tiga lamaran terbaru (daftar sudah diurutkan terbaru di atas).
  List<ApplicationModel> get recentApplications =>
      _applications.take(3).toList();

  /// Jumlah pelamar untuk satu pekerjaan.
  int applicantCountFor(String jobId) =>
      _applications.where((a) => a.jobId == jobId).length;

  @override
  void dispose() {
    _jobSub?.cancel();
    _appSub?.cancel();
    super.dispose();
  }
}