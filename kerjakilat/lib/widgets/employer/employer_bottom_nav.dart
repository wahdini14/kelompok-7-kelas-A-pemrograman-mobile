import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';

/// Navigasi bawah: Beranda, Postingan, [ruang untuk tombol +], Pesan, Profil.
/// Tombol + dipasang oleh Scaffold sebagai floatingActionButton (docked).
class EmployerBottomNav extends StatelessWidget {
  /// 0 = Beranda, 1 = Postingan, 2 = Pesan, 3 = Profil
  final int currentIndex;
  final ValueChanged<int> onTap;

  const EmployerBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      height: 64,
      padding: EdgeInsets.zero,
      shape: const CircularNotchedRectangle(),
      notchMargin: 6,
      child: Row(
        children: [
          _item(0, Icons.home_rounded, 'Beranda'),
          _item(1, Icons.work_outline_rounded, 'Postingan'),
          const SizedBox(width: 72), // ruang untuk tombol + di tengah
          _item(2, Icons.chat_bubble_outline_rounded, 'Pesan'),
          _item(3, Icons.person_outline_rounded, 'Profil'),
        ],
      ),
    );
  }

  Widget _item(int index, IconData icon, String label) {
    final active = index == currentIndex;
    final color = active ? AppColors.employer : const Color(0xFF9CA0B5);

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