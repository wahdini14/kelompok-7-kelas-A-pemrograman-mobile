import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../models/job_category.dart';

/// Chip kategori horizontal yang bisa digeser.
/// [selected] bernilai null berarti "Semua".
class CategoryFilterChips extends StatelessWidget {
  final JobCategory? selected;
  final ValueChanged<JobCategory?> onChanged;

  const CategoryFilterChips({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _chip('Semua', null),
          for (final category in JobCategory.values) ...[
            const SizedBox(width: 8),
            _chip(category.label, category),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, JobCategory? value) {
    final isSelected = value == selected;

    return Material(
      color: isSelected ? AppColors.seeker : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: isSelected ? AppColors.seeker : const Color(0xFFE4E6F4),
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => onChanged(value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}