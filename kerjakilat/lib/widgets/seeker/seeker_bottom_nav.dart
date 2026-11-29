import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';

/// Navigasi bawah Pencari Kerja: Beranda, Lamaran, Pesan, Profil.
class SeekerBottomNav extends StatelessWidget {
  /// 0 = Beranda, 1 = Lamaran, 2 = Pesan, 3 = Profil
  final int currentIndex;
  final ValueChanged<int> onTap;

  const SeekerBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _item(0, Icons.home_rounded, 'Beranda'),
              _item(1, Icons.assignment_turned_in_outlined, 'Lamaran'),
              _item(2, Icons.chat_bubble_outline_rounded, 'Pesan'),
              _item(3, Icons.person_outline_rounded, 'Profil'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int index, IconData icon, String label) {
    final active = index == currentIndex;
    final color = active ? AppColors.seeker : const Color(0xFF9CA0B5);

    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}