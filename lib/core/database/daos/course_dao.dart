import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'course_dao.g.dart';

/// Data access methods for enrolled Moodle courses and visibility settings.
@DriftAccessor(tables: [Courses])
class CourseDao extends DatabaseAccessor<AppDatabase> with _$CourseDaoMixin {
  CourseDao(super.db);

  Stream<List<Course>> watchAllCourses() {
    return (select(courses)..orderBy([(c) => OrderingTerm.asc(c.fullname)]))
        .watch();
  }

  Stream<List<Course>> watchVisibleCourses() {
    return (select(courses)
          ..where((c) => c.isHidden.equals(false))
          ..orderBy([(c) => OrderingTerm.asc(c.fullname)]))
        .watch();
  }

  Future<Set<int>> getHiddenCourseIds() async {
    final rows = await (select(courses)
          ..where((c) => c.isHidden.equals(true)))
        .get();
    return rows.map((c) => c.courseId).toSet();
  }

  Future<void> upsertCourse({
    required int courseId,
    required String fullname,
    required String shortname,
    DateTime? endDate,
    required DateTime updatedAt,
  }) async {
    final existing = await (select(courses)
          ..where((c) => c.courseId.equals(courseId)))
        .getSingleOrNull();

    await into(courses).insertOnConflictUpdate(
      CoursesCompanion.insert(
        courseId: Value(courseId),
        fullname: fullname,
        shortname: shortname,
        endDate: Value(endDate),
        isHidden: Value(existing?.isHidden ?? false),
        updatedAt: updatedAt,
      ),
    );
  }

  Future<void> setCourseHidden(int courseId, bool isHidden) async {
    await (update(courses)..where((c) => c.courseId.equals(courseId))).write(
      CoursesCompanion(isHidden: Value(isHidden)),
    );
  }
}
