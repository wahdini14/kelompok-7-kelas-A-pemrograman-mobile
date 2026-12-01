import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';

/// Kartu sapaan kuning di Beranda Pencari Kerja.
class GreetingCard extends StatelessWidget {
  final String greeting; // contoh: "Halo, Suci!"
  final String summary;

  const GreetingCard({
    super.key,
    required this.greeting,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFF4A3500);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE9A5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  greeting,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Pencari Kerja',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.seeker,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            summary,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: Color(0xFF6B5A2A),
            ),
          ),
        ],
      ),
    );
  }
}