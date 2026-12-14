import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/app_providers.dart';

/// Displays enrolled courses and allows toggling visibility per course.
class CourseVisibilitySection extends ConsumerWidget {
  const CourseVisibilitySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final coursesAsync = ref.watch(allCoursesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 10),
          child: Text(
            'Mata kuliah',
            style: theme.textTheme.titleSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: coursesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'Gagal memuat mata kuliah',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.error,
                  ),
                ),
              ),
              data: (courses) {
                if (courses.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Belum ada mata kuliah',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    for (var i = 0; i < courses.length; i++) ...[
                      SwitchListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        secondary: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: !courses[i].isHidden
                                ? colors.primaryContainer
                                : colors.surfaceContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.menu_book_outlined,
                            size: 18,
                            color: !courses[i].isHidden
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                        ),
                        value: !courses[i].isHidden,
                        title: Text(
                          courses[i].fullname,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: courses[i].shortname.isNotEmpty &&
                                courses[i].shortname != courses[i].fullname
                            ? Text(
                                courses[i].shortname,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              )
                            : null,
                        onChanged: (visible) async {
                          final courseId = courses[i].courseId;
                          await ref
                              .read(appDatabaseProvider)
                              .courseDao
                              .setCourseHidden(courseId, !visible);
                          final notifications =
                              ref.read(notificationServiceProvider);
                          if (!visible) {
                            await notifications
                                .cancelNotificationsForCourse(courseId);
                          } else {
                            await notifications
                                .rescheduleAllUpcomingNotifications();
                          }
                        },
                      ),
                      if (i < courses.length - 1) const Divider(),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
