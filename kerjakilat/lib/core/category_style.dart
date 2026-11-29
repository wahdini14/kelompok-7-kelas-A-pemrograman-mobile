import 'package:material_ui/material_ui.dart';

import '../models/job_category.dart';

/// Ikon dan warna tiap kategori pekerjaan.
/// Dipakai di kartu pekerjaan dan halaman detail.
extension JobCategoryStyle on JobCategory {
  IconData get icon => switch (this) {
        JobCategory.household => Icons.home_outlined,
        JobCategory.construction => Icons.construction_rounded,
        JobCategory.transport => Icons.local_shipping_outlined,
        JobCategory.shop => Icons.storefront_outlined,
        JobCategory.other => Icons.work_outline_rounded,
      };

  /// Warna latar kotak ikon.
  Color get tintColor => switch (this) {
        JobCategory.household => const Color(0xFFE8EAFB),
        JobCategory.construction => const Color(0xFFFFE9D6),
        JobCategory.transport => const Color(0xFFDDF3EC),
        JobCategory.shop => const Color(0xFFFDE9A5),
        JobCategory.other => const Color(0xFFEDEFF5),
      };

  /// Warna ikon.
  Color get iconColor => switch (this) {
        JobCategory.household => const Color(0xFF5060E0),
        JobCategory.construction => const Color(0xFFC2570C),
        JobCategory.transport => const Color(0xFF109276),
        JobCategory.shop => const Color(0xFF7A5B00),
        JobCategory.other => const Color(0xFF5B6073),
      };
}