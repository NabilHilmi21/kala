import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';

/// Single-row horizontal filter bar with a course sheet trigger and module pills.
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
    (type: 'manual_grade', label: 'Nilai'),
  ];

  Course? get _selectedCourse {
    if (selectedCourseId == null) return null;
    for (final course in courses) {
      if (course.courseId == selectedCourseId) return course;
    }
    return null;
  }

  String _courseChipLabel(Course? course) {
    if (course == null) return 'Mata kuliah';
    if (course.shortname.trim().isNotEmpty) return course.shortname.trim();
    return course.fullname.trim();
  }

  Future<void> _showCourseSheet(BuildContext context) async {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.65,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mata kuliah',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        _CourseSheetOption(
                          title: 'Semua mata kuliah',
                          selected: selectedCourseId == null,
                          scheme: scheme,
                          onTap: () {
                            onCourseSelected(null);
                            Navigator.of(sheetContext).pop();
                          },
                        ),
                        for (final course in courses) ...[
                          const SizedBox(height: 6),
                          _CourseSheetOption(
                            title: course.fullname.trim().isNotEmpty
                                ? course.fullname.trim()
                                : course.shortname.trim(),
                            subtitle: course.shortname.trim().isNotEmpty &&
                                    course.shortname.trim() !=
                                        course.fullname.trim()
                                ? course.shortname.trim()
                                : null,
                            selected: selectedCourseId == course.courseId,
                            scheme: scheme,
                            onTap: () {
                              onCourseSelected(course.courseId);
                              Navigator.of(sheetContext).pop();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selectedCourse = _selectedCourse;
    final hasSelectedCourse = selectedCourse != null;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Row(
        children: [
          if (courses.isNotEmpty) ...[
            ActionChip(
              avatar: Icon(
                Icons.tune_rounded,
                size: 18,
                color: hasSelectedCourse
                    ? scheme.onSecondaryContainer
                    : scheme.onSurfaceVariant,
              ),
              label: Text(_courseChipLabel(selectedCourse)),
              onPressed: () => _showCourseSheet(context),
              shape: const StadiumBorder(),
              side: hasSelectedCourse
                  ? BorderSide.none
                  : BorderSide(color: scheme.outlineVariant),
              backgroundColor: hasSelectedCourse
                  ? scheme.secondaryContainer
                  : scheme.surfaceContainerLowest,
              labelStyle: theme.textTheme.labelLarge?.copyWith(
                color: hasSelectedCourse
                    ? scheme.onSecondaryContainer
                    : scheme.onSurface,
                fontWeight:
                    hasSelectedCourse ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 8),
          ],
          for (var i = 0; i < _moduleOptions.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            FilterChip(
              label: Text(_moduleOptions[i].label),
              selected: selectedModuleType == _moduleOptions[i].type,
              onSelected: (selected) {
                final type = _moduleOptions[i].type;
                if (type == null) {
                  onModuleTypeSelected(null);
                } else {
                  onModuleTypeSelected(selected ? type : null);
                }
              },
              showCheckmark: false,
              shape: const StadiumBorder(),
              side: selectedModuleType == _moduleOptions[i].type
                  ? BorderSide.none
                  : BorderSide(color: scheme.outlineVariant),
              backgroundColor: scheme.surfaceContainerLowest,
              selectedColor: scheme.secondaryContainer,
              labelStyle: theme.textTheme.labelLarge?.copyWith(
                color: selectedModuleType == _moduleOptions[i].type
                    ? scheme.onSecondaryContainer
                    : scheme.onSurfaceVariant,
                fontWeight: selectedModuleType == _moduleOptions[i].type
                    ? FontWeight.w600
                    : FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CourseSheetOption extends StatelessWidget {
  const _CourseSheetOption({
    required this.title,
    this.subtitle,
    required this.selected,
    required this.scheme,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final ColorScheme scheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      tileColor:
          selected ? scheme.secondaryContainer : scheme.surfaceContainer,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      title: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: selected ? scheme.onSecondaryContainer : scheme.onSurface,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: selected
                    ? scheme.onSecondaryContainer.withValues(alpha: 0.85)
                    : scheme.onSurfaceVariant,
              ),
            ),
      trailing: selected
          ? Icon(
              Icons.check_rounded,
              color: scheme.onSecondaryContainer,
            )
          : null,
    );
  }
}
