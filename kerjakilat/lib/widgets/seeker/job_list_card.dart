import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/category_style.dart';
import '../../models/job_category.dart';

/// Kartu pekerjaan di daftar "Pekerjaan Terbaru".
/// Semua isinya diberikan lewat parameter (dari Firestore di Tahap 2).
class JobListCard extends StatelessWidget {
  final String title;
  final JobCategory category;
  final String postedAgo; // contoh: "10 mnt lalu"
  final String location;
  final String duration; // contoh: "2 hari"
  final String wage; // contoh: "Rp150.000"
  final String? distance; // null = tidak ditampilkan
  final VoidCallback? onTap;

  const JobListCard({
    super.key,
    required this.title,
    required this.category,
    required this.postedAgo,
    required this.location,
    required this.duration,
    required this.wage,
    this.distance,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 1.5,
      shadowColor: Colors.black.withValues(alpha: 0.15),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Kotak ikon kategori
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: category.tintColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(category.icon,
                        color: category.iconColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${category.label} · $postedAgo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (distance != null) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.place_outlined,
                        size: 14, color: AppColors.textGrey),
                    const SizedBox(width: 2),
                    Text(
                      distance!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(child: _Pill(text: location)),
                        const SizedBox(width: 8),
                        _Pill(text: duration),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    wage,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.seeker,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Label abu-abu kecil (lokasi, durasi).
class _Pill extends StatelessWidget {
  final String text;

  const _Pill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F2F8),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, color: Color(0xFF5B6073)),
      ),
    );
  }
}