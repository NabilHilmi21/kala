import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/app_providers.dart';

/// Displays enrolled courses and allows toggling visibility per course.
class CourseVisibilitySection extends ConsumerWidget {
  const CourseVisibilitySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final coursesAsync = ref.watch(allCoursesProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Visibilitas Mata Kuliah',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Mata kuliah nonaktif disembunyikan dari Dashboard dan dilewati saat sinkronisasi.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            coursesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Gagal memuat daftar mata kuliah.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
              data: (courses) {
                if (courses.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      'Belum ada mata kuliah tersinkronisasi.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    for (var i = 0; i < courses.length; i++) ...[
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: !courses[i].isHidden,
                        title: Text(
                          courses[i].fullname,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: courses[i].shortname.isNotEmpty &&
                                courses[i].shortname != courses[i].fullname
                            ? Text(courses[i].shortname)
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
          ],
        ),
      ),
    );
  }
}
