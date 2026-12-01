import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../models/job_category.dart';

/// Pilihan kategori berbentuk chip (satu pilihan).
class CategoryChips extends StatelessWidget {
  final JobCategory? selected;
  final ValueChanged<JobCategory> onChanged;
  final bool enabled;
  final String? errorText;

  const CategoryChips({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kategori',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: JobCategory.values.map(_buildChip).toList(),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              errorText!,
              style: const TextStyle(fontSize: 12, color: Color(0xFFB3261E)),
            ),
          ),
      ],
    );
  }

  Widget _buildChip(JobCategory category) {
    final isSelected = category == selected;

    return Material(
      color: isSelected ? AppColors.employer : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: isSelected ? AppColors.employer : const Color(0xFFE4E6F4),
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: enabled ? () => onChanged(category) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            category.label,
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