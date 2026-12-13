import 'package:flutter_test/flutter_test.dart';
import 'package:kala/core/models/lms_models.dart';
import 'package:kala/core/services/task_filter_engine.dart';

void main() {
  const engine = TaskFilterEngine();
  const course = LmsCourse(
    courseId: 101,
    fullname: 'Struktur Data',
    shortname: 'IF-47-01',
  );

  group('TaskFilterEngine - material and ungraded forum exclusion', () {
    test('excludes 100% of passive materials and ungraded forums', () {
      const payload = LmsSyncPayload(
        course: course,
        modules: [
          LmsCourseModule(id: 1, modName: 'resource', instance: 11, name: 'Slide Pertemuan 1.pdf'),
          LmsCourseModule(id: 2, modName: 'folder', instance: 12, name: 'Kumpulan Referensi'),
          LmsCourseModule(id: 3, modName: 'page', instance: 13, name: 'Silabus Kuliah'),
          LmsCourseModule(id: 4, modName: 'url', instance: 14, name: 'Link Zoom'),
          LmsCourseModule(id: 5, modName: 'book', instance: 15, name: 'Modul Praktikum'),
          LmsCourseModule(id: 6, modName: 'label', instance: 16, name: 'Minggu 1'),
          LmsCourseModule(id: 7, modName: 'subsection', instance: 17, name: 'Subbagian Materi'),
          LmsCourseModule(id: 8, modName: 'forum', instance: 18, name: 'Announcements'),
          LmsCourseModule(id: 9, modName: 'forum', instance: 19, name: 'Forum Diskusi Umum'),
        ],
        gradeItems: [
          LmsGradeItem(id: 901, itemType: 'course', itemName: 'Course total', gradeMax: 100),
          LmsGradeItem(id: 902, itemType: 'category', itemName: 'Tugas Category', gradeMax: 100),
          // Even if a blacklisted module appears with a grade item, it must be rejected.
          LmsGradeItem(
            id: 903,
            itemType: 'mod',
            itemModule: 'resource',
            itemInstance: 11,
            itemNumber: 0,
            cmid: 1,
            gradeMax: 10,
          ),
          // Non-zero itemnumber on a mod item must not produce duplicate tasks.
          LmsGradeItem(
            id: 904,
            itemType: 'mod',
            itemModule: 'workshop',
            itemInstance: 77,
            itemNumber: 1,
            cmid: 77,
            itemName: 'Workshop Assessment',
            gradeMax: 20,
          ),
        ],
      );

      final resultDefault = engine.filterAndBuildTasks(payload);
      expect(resultDefault, isEmpty);

      final resultWithPractice = engine.filterAndBuildTasks(
        payload,
        includeUngradedPractice: true,
      );
      expect(resultWithPractice, isEmpty);
    });
  });

  group('TaskFilterEngine - graded activity inclusion', () {
    test(
      'includes all graded mod types (assign, quiz, vpl, h5pactivity, hvp, forum, etc.) and manual_grade even without deadlines',
      () {
        const modTypes = [
          'assign',
          'quiz',
          'vpl',
          'h5pactivity',
          'hvp',
          'workshop',
          'lesson',
          'scorm',
          'lti',
          'forum',
          'data',
          'glossary',
        ];

        final modules = <LmsCourseModule>[];
        final gradeItems = <LmsGradeItem>[];
        for (var i = 0; i < modTypes.length; i++) {
          final mod = modTypes[i];
          final cmid = 100 + i;
          final instance = 200 + i;
          modules.add(
            LmsCourseModule(
              id: cmid,
              modName: mod,
              instance: instance,
              name: 'Graded $mod',
              url: 'https://lms.telkomuniversity.ac.id/mod/$mod/view.php?id=$cmid',
            ),
          );
          gradeItems.add(
            LmsGradeItem(
              id: 300 + i,
              itemName: 'Graded $mod',
              itemType: 'mod',
              itemModule: mod,
              itemInstance: instance,
              itemNumber: 0,
              cmid: cmid,
              gradeMax: 100,
            ),
          );
        }

        // Manual gradebook item (e.g. offline presentation).
        gradeItems.add(
          const LmsGradeItem(
            id: 999,
            itemName: 'Presentasi Kelompok',
            itemType: 'manual',
            gradeMax: 50,
          ),
        );

        final payload = LmsSyncPayload(
          course: course,
          modules: modules,
          gradeItems: gradeItems,
        );

        final tasks = engine.filterAndBuildTasks(payload);

        expect(tasks, hasLength(modTypes.length + 1));

        for (var i = 0; i < modTypes.length; i++) {
          final mod = modTypes[i];
          final task = tasks.firstWhere((t) => t.moduleType == mod);
          expect(task.externalUid, 'moodle:101:$mod:${200 + i}');
          expect(task.courseId, 101);
          expect(task.courseName, 'Struktur Data');
          expect(task.cmid, 100 + i);
          expect(task.isGraded, isTrue);
          expect(task.gradeMax, 100);
          expect(task.deadline, isNull);
          expect(task.lmsStatus, 'pending');
          expect(task.isAutoCompleted, isFalse);
        }

        final manualTask = tasks.firstWhere((t) => t.moduleType == 'manual_grade');
        expect(manualTask.externalUid, 'moodle:101:manual:999');
        expect(manualTask.title, 'Presentasi Kelompok');
        expect(manualTask.cmid, isNull);
        expect(manualTask.isGraded, isTrue);
        expect(manualTask.gradeMax, 50);
        expect(manualTask.deadline, isNull);
        expect(manualTask.lmsStatus, 'pending');
      },
    );
  });

  group('TaskFilterEngine - deadline resolution priority', () {
    test('resolves assign.dueDate > quiz.timeClose > module.dates > calendarEvent > null', () {
      const assignDue = 1797353940; // 2026-12-15T16:59:00Z
      const quizClose = 1797440340;
      const moduleDateDue = 1797526740;
      const calendarStart = 1797613140;

      const payload = LmsSyncPayload(
        course: course,
        modules: [
          LmsCourseModule(
            id: 10,
            modName: 'assign',
            instance: 10,
            name: 'Tugas 1',
            dates: [
              LmsModuleDate(label: 'Opened:', timestamp: 1797000000, dataId: 'allowsubmissionsfromdate'),
              LmsModuleDate(label: 'Due:', timestamp: moduleDateDue, dataId: 'duedate'),
            ],
          ),
          LmsCourseModule(
            id: 11,
            modName: 'quiz',
            instance: 11,
            name: 'Kuis 1',
            dates: [
              LmsModuleDate(label: 'Closes:', timestamp: moduleDateDue, dataId: 'timeclose'),
            ],
          ),
          LmsCourseModule(
            id: 12,
            modName: 'vpl',
            instance: 12,
            name: 'VPL Modul 3',
            dates: [
              LmsModuleDate(label: 'Opened:', timestamp: 1797000000, dataId: 'timeopen'),
              LmsModuleDate(label: 'Due:', timestamp: moduleDateDue, dataId: 'duedate'),
            ],
          ),
          LmsCourseModule(
            id: 13,
            modName: 'h5pactivity',
            instance: 13,
            name: 'H5P Latihan',
          ),
          LmsCourseModule(
            id: 14,
            modName: 'forum',
            instance: 14,
            name: 'Forum Tanpa Tenggat',
            dates: [
              LmsModuleDate(label: 'Opened:', timestamp: 1797000000, dataId: 'timeopen'),
            ],
          ),
        ],
        gradeItems: [
          LmsGradeItem(id: 1, itemType: 'mod', itemModule: 'assign', itemInstance: 10, itemNumber: 0, cmid: 10, gradeMax: 100),
          LmsGradeItem(id: 2, itemType: 'mod', itemModule: 'quiz', itemInstance: 11, itemNumber: 0, cmid: 11, gradeMax: 100),
          LmsGradeItem(id: 3, itemType: 'mod', itemModule: 'vpl', itemInstance: 12, itemNumber: 0, cmid: 12, gradeMax: 100),
          LmsGradeItem(id: 4, itemType: 'mod', itemModule: 'h5pactivity', itemInstance: 13, itemNumber: 0, cmid: 13, gradeMax: 100),
          LmsGradeItem(id: 5, itemType: 'mod', itemModule: 'forum', itemInstance: 14, itemNumber: 0, cmid: 14, gradeMax: 100),
        ],
        assignments: [
          LmsAssignDetail(id: 10, cmid: 10, courseId: 101, name: 'Tugas 1', dueDate: assignDue),
        ],
        quizzes: [
          LmsQuizDetail(id: 11, cmid: 11, courseId: 101, name: 'Kuis 1', timeClose: quizClose),
        ],
        calendarEvents: [
          LmsCalendarEvent(id: 501, name: 'Tugas 1 due', courseId: 101, moduleName: 'assign', instance: 10, cmid: 10, timeStart: calendarStart, eventType: 'due'),
          LmsCalendarEvent(id: 502, name: 'VPL due', courseId: 101, moduleName: 'vpl', instance: 12, cmid: 12, timeStart: calendarStart, eventType: 'due'),
          LmsCalendarEvent(id: 503, name: 'H5P open', courseId: 101, moduleName: 'h5pactivity', instance: 13, cmid: 13, timeStart: 1797000000, eventType: 'open'),
          LmsCalendarEvent(id: 504, name: 'H5P close', courseId: 101, moduleName: 'h5pactivity', instance: 13, cmid: 13, timeStart: calendarStart, eventType: 'close'),
        ],
      );

      final tasks = engine.filterAndBuildTasks(payload);
      final byUid = {for (final t in tasks) t.externalUid: t};

      expect(
        byUid['moodle:101:assign:10']!.deadline,
        DateTime.fromMillisecondsSinceEpoch(assignDue * 1000, isUtc: true),
      );
      expect(
        byUid['moodle:101:quiz:11']!.deadline,
        DateTime.fromMillisecondsSinceEpoch(quizClose * 1000, isUtc: true),
      );
      expect(
        byUid['moodle:101:vpl:12']!.deadline,
        DateTime.fromMillisecondsSinceEpoch(moduleDateDue * 1000, isUtc: true),
      );
      expect(
        byUid['moodle:101:h5pactivity:13']!.deadline,
        DateTime.fromMillisecondsSinceEpoch(calendarStart * 1000, isUtc: true),
      );
      expect(byUid['moodle:101:forum:14']!.deadline, isNull);
    });
  });

  group('TaskFilterEngine - status, completion, and HTML stripping', () {
    test('resolves locked, graded, submitted, and pending states with clean HTML stripping', () {
      const payload = LmsSyncPayload(
        course: course,
        modules: [
          LmsCourseModule(
            id: 21,
            modName: 'assign',
            instance: 21,
            name: 'Tugas Terkunci',
            userVisible: false,
            availabilityInfo:
                'Not available unless: <ul><li>The activity <strong>Pre-Test</strong> is marked complete &amp; passed</li></ul>',
            description: '<p>Kerjakan di <b>VPL</b><br/>Format: &quot;ZIP&quot; &nbsp; maksimal 5MB &#9999999;.</p>',
          ),
          LmsCourseModule(
            id: 22,
            modName: 'quiz',
            instance: 22,
            name: 'Kuis Bernilai',
          ),
          LmsCourseModule(
            id: 23,
            modName: 'assign',
            instance: 23,
            name: 'Tugas Sudah Dikumpulkan',
          ),
          LmsCourseModule(
            id: 24,
            modName: 'quiz',
            instance: 24,
            name: 'Kuis Selesai Belum Dinilai',
          ),
          LmsCourseModule(
            id: 25,
            modName: 'hvp',
            instance: 25,
            name: 'H5P Selesai via Completion',
          ),
          LmsCourseModule(
            id: 26,
            modName: 'vpl',
            instance: 26,
            name: 'VPL Belum Lulus (state 3)',
          ),
        ],
        gradeItems: [
          LmsGradeItem(id: 201, itemType: 'mod', itemModule: 'assign', itemInstance: 21, itemNumber: 0, cmid: 21, gradeMax: 100, gradeRaw: null),
          LmsGradeItem(id: 202, itemType: 'mod', itemModule: 'quiz', itemInstance: 22, itemNumber: 0, cmid: 22, gradeMax: 100, gradeRaw: 87.5),
          LmsGradeItem(id: 203, itemType: 'mod', itemModule: 'assign', itemInstance: 23, itemNumber: 0, cmid: 23, gradeMax: 100),
          LmsGradeItem(id: 204, itemType: 'mod', itemModule: 'quiz', itemInstance: 24, itemNumber: 0, cmid: 24, gradeMax: 100),
          LmsGradeItem(id: 205, itemType: 'mod', itemModule: 'hvp', itemInstance: 25, itemNumber: 0, cmid: 25, gradeMax: 10),
          LmsGradeItem(id: 206, itemType: 'mod', itemModule: 'vpl', itemInstance: 26, itemNumber: 0, cmid: 26, gradeMax: 100),
        ],
        assignments: [
          LmsAssignDetail(id: 23, cmid: 23, courseId: 101, name: 'Tugas Sudah Dikumpulkan', isSubmitted: true),
        ],
        quizzes: [
          LmsQuizDetail(id: 24, cmid: 24, courseId: 101, name: 'Kuis Selesai Belum Dinilai', isFinished: true),
        ],
        completionStates: [
          LmsCompletionState(cmid: 25, modName: 'hvp', instance: 25, state: 2),
          LmsCompletionState(cmid: 26, modName: 'vpl', instance: 26, state: 3),
        ],
      );

      final tasks = engine.filterAndBuildTasks(payload);
      final byUid = {for (final t in tasks) t.externalUid: t};

      final locked = byUid['moodle:101:assign:21']!;
      expect(locked.lmsStatus, 'locked');
      expect(locked.isAutoCompleted, isFalse);
      expect(locked.lockReason, isNot(contains('<')));
      expect(locked.lockReason, contains('Pre-Test'));
      expect(locked.lockReason, contains('& passed'));
      expect(
        locked.description,
        'Kerjakan di VPL\nFormat: "ZIP" maksimal 5MB &#9999999;.',
      );

      final graded = byUid['moodle:101:quiz:22']!;
      expect(graded.lmsStatus, 'graded');
      expect(graded.gradeRaw, 87.5);
      expect(graded.isAutoCompleted, isTrue);

      final submittedAssign = byUid['moodle:101:assign:23']!;
      expect(submittedAssign.lmsStatus, 'submitted');
      expect(submittedAssign.isAutoCompleted, isTrue);

      final finishedQuiz = byUid['moodle:101:quiz:24']!;
      expect(finishedQuiz.lmsStatus, 'submitted');
      expect(finishedQuiz.isAutoCompleted, isTrue);

      final completedHvp = byUid['moodle:101:hvp:25']!;
      expect(completedHvp.lmsStatus, 'submitted');
      expect(completedHvp.isAutoCompleted, isTrue);

      final failedVpl = byUid['moodle:101:vpl:26']!;
      expect(failedVpl.lmsStatus, 'pending');
      expect(failedVpl.isAutoCompleted, isFalse);
    });
  });

  group('TaskFilterEngine - includeUngradedPractice toggle', () {
    test('hides ungraded assign/quiz/vpl/workshop by default and reveals them when toggled on', () {
      const payload = LmsSyncPayload(
        course: course,
        modules: [
          LmsCourseModule(id: 31, modName: 'assign', instance: 31, name: 'Latihan Mandiri Assign'),
          LmsCourseModule(id: 32, modName: 'quiz', instance: 32, name: 'Try Out Kuis'),
          LmsCourseModule(id: 33, modName: 'vpl', instance: 33, name: 'Latihan Coding VPL'),
          LmsCourseModule(id: 34, modName: 'workshop', instance: 34, name: 'Latihan Workshop'),
          LmsCourseModule(id: 35, modName: 'forum', instance: 35, name: 'Announcements'),
          LmsCourseModule(id: 36, modName: 'resource', instance: 36, name: 'Slide.pdf'),
          LmsCourseModule(id: 37, modName: 'assign', instance: 37, name: 'Tugas Graded'),
        ],
        gradeItems: [
          // gradeMax == 0 counts as ungraded practice
          LmsGradeItem(id: 301, itemType: 'mod', itemModule: 'assign', itemInstance: 31, itemNumber: 0, cmid: 31, gradeMax: 0),
          LmsGradeItem(id: 307, itemType: 'mod', itemModule: 'assign', itemInstance: 37, itemNumber: 0, cmid: 37, gradeMax: 100),
        ],
      );

      final defaultTasks = engine.filterAndBuildTasks(payload);
      expect(defaultTasks.map((t) => t.externalUid).toList(), ['moodle:101:assign:37']);

      final withPractice = engine.filterAndBuildTasks(
        payload,
        includeUngradedPractice: true,
      );
      expect(withPractice, hasLength(5));
      expect(
        withPractice.map((t) => t.moduleType).toSet(),
        {'assign', 'quiz', 'vpl', 'workshop'},
      );
      final practiceOnly = withPractice.where((t) => !t.isGraded).toList();
      expect(practiceOnly, hasLength(4));
      for (final task in practiceOnly) {
        expect(task.isGraded, isFalse);
      }
    });
  });
}
