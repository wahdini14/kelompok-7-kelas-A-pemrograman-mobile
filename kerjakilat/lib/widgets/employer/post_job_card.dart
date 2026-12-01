import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';

/// Kartu kuning "Tawarkan pekerjaan baru".
class PostJobCard extends StatelessWidget {
  final VoidCallback onTap;

  const PostJobCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFF4A3500);

    return Material(
      color: const Color(0xFFFDE9A5),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.add_rounded,
                    color: AppColors.employer, size: 26),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tawarkan pekerjaan baru',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Isi formulir 1 menit, langsung tayang ke pekerja terdekat.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: Color(0xFF6B5A2A),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: textColor, size: 24),
            ],
          ),
        ),
      ),
    );
  }
}