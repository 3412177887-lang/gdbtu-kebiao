import '../models/course.dart';

class MergeConflict {
  final CourseItem manualCourse;
  final CourseItem syncedCourse;
  final List<int> overlappingWeeks;

  const MergeConflict({
    required this.manualCourse,
    required this.syncedCourse,
    required this.overlappingWeeks,
  });
}

class SmartMergeResult {
  final List<CourseItem> mergedCourses;
  final int syncedCount;
  final int preservedManualCount;
  final int preservedEditedCount;
  final List<MergeConflict> conflicts;

  const SmartMergeResult({
    required this.mergedCourses,
    required this.syncedCount,
    required this.preservedManualCount,
    required this.preservedEditedCount,
    required this.conflicts,
  });
}

class MergeService {
  /// Smart merge:
  /// 1. Replaces untouched synced courses with freshly fetched school courses.
  /// 2. Preserves ALL manual courses (`source == CourseSource.manual`).
  /// 3. Preserves user edits / hidden flags on previously synced courses whose
  ///    stable fingerprint (`id`) still exists in the fresh sync.
  /// 4. Ignores exempted courses (`exemptCourseNames`) during conflict checks.
  static SmartMergeResult smartMerge({
    required List<CourseItem> existing,
    required List<CourseItem> incomingSynced,
    List<String> exemptCourseNames = const [],
  }) {
    final existingById = <String, CourseItem>{
      for (final c in existing) c.id: c,
    };

    final manualCourses = existing
        .where((c) => c.source == CourseSource.manual && !c.isHidden)
        .toList();

    final mergedSynced = <CourseItem>[];
    var preservedEditedCount = 0;

    for (final fresh in incomingSynced) {
      final prev = existingById[fresh.id];
      if (prev != null &&
          prev.source == CourseSource.synced &&
          (prev.isEditedByUser || prev.isHidden)) {
        mergedSynced.add(prev.copyWith(courseType: fresh.courseType));
        preservedEditedCount++;
      } else {
        mergedSynced.add(fresh);
      }
    }

    // Detect conflicts between preserved manual courses and visible non-exempt synced courses
    final conflicts = <MergeConflict>[];
    for (final manual in manualCourses) {
      for (final synced in mergedSynced) {
        if (synced.isHidden || exemptCourseNames.contains(synced.name)) {
          continue;
        }
        if (manual.dayOfWeek != synced.dayOfWeek) continue;
        final periodOverlap = manual.startPeriod <= synced.endPeriod &&
            synced.startPeriod <= manual.endPeriod;
        if (!periodOverlap) continue;

        final commonWeeks = manual.weeks
            .where((w) => synced.weeks.contains(w))
            .toList()
          ..sort();
        if (commonWeeks.isNotEmpty) {
          conflicts.add(
            MergeConflict(
              manualCourse: manual,
              syncedCourse: synced,
              overlappingWeeks: commonWeeks,
            ),
          );
        }
      }
    }

    final merged = <CourseItem>[...mergedSynced, ...manualCourses]
      ..sort((a, b) {
        if (a.dayOfWeek != b.dayOfWeek) {
          return a.dayOfWeek.compareTo(b.dayOfWeek);
        }
        if (a.startPeriod != b.startPeriod) {
          return a.startPeriod.compareTo(b.startPeriod);
        }
        return a.name.compareTo(b.name);
      });

    return SmartMergeResult(
      mergedCourses: merged,
      syncedCount: incomingSynced.length,
      preservedManualCount: manualCourses.length,
      preservedEditedCount: preservedEditedCount,
      conflicts: conflicts,
    );
  }
}
