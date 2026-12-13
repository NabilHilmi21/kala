import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme.dart';

/// Quick horizontal filter rows for enrolled courses and activity module types.
class DashboardFilterBar extends StatelessWidget {
  const DashboardFilterBar({
    super.key,
    required this.courses,
    required this.selectedCourseId,
    required this.onCourseSelected,
    required this.selectedModuleType,
    required this.onModuleTypeSelected,
  });

  final List<Course> courses;
  final int? selectedCourseId;
  final ValueChanged<int?> onCourseSelected;
  final String? selectedModuleType;
  final ValueChanged<String?> onModuleTypeSelected;

  static const List<({String? type, String label})> _moduleOptions = [
    (type: null, label: 'Semua'),
    (type: 'assign', label: 'Tugas'),
    (type: 'quiz', label: 'Kuis'),
    (type: 'vpl', label: 'VPL'),
    (type: 'h5p', label: 'H5P'),
    (type: 'forum', label: 'Forum'),
    (type: 'manual_grade', label: 'Nilai Manual'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.kalaColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _buildChip(
                theme: theme,
                colors: colors,
                label: 'Semua Mata Kuliah',
                selected: selectedCourseId == null,
                onSelected: (_) => onCourseSelected(null),
              ),
              for (final course in courses) ...[
                const SizedBox(width: 8),
                _buildChip(
                  theme: theme,
                  colors: colors,
                  label: course.shortname.isNotEmpty
                      ? course.shortname
                      : course.fullname,
                  selected: selectedCourseId == course.courseId,
                  onSelected: (selected) =>
                      onCourseSelected(selected ? course.courseId : null),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (var i = 0; i < _moduleOptions.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _buildChip(
                  theme: theme,
                  colors: colors,
                  label: _moduleOptions[i].label,
                  selected: selectedModuleType == _moduleOptions[i].type,
                  onSelected: (selected) {
                    final type = _moduleOptions[i].type;
                    if (type == null) {
                      onModuleTypeSelected(null);
                    } else {
                      onModuleTypeSelected(selected ? type : null);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChip({
    required ThemeData theme,
    required KalaSemanticColors colors,
    required String label,
    required bool selected,
    required ValueChanged<bool> onSelected,
  }) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      selectedColor: theme.colorScheme.primaryContainer,
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      side: BorderSide(
        color: selected ? theme.colorScheme.primary : colors.border,
      ),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected
            ? theme.colorScheme.onPrimaryContainer
            : theme.colorScheme.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}
