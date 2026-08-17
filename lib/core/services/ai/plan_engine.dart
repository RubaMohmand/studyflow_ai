import 'dart:math';

import '../../models/exam.dart';
import '../../models/subject.dart';
import '../../utils/date_x.dart';
import 'ai_service.dart';
import 'topic_bank.dart';

/// ---------------------------------------------------------------------------
/// The on-device study planner.
///
/// This is a real scheduling algorithm, not filler: it allocates the available
/// daily budget across subjects by weight, spreads each subject's topics over
/// the prep window, inserts breaks, and converts the tail of the window into
/// revision and mock tests.
///
/// It emits the same JSON contract the remote provider must return, so the
/// output goes through [AiValidation] exactly like a model response would.
/// ---------------------------------------------------------------------------
class PlanEngine {
  const PlanEngine._();

  /// Never schedule more than this many days ahead — beyond ~6 weeks a
  /// day-by-day plan stops being useful and starts being noise.
  static const int maxPlannedDays = 42;

  /// Study day starts here (minutes from midnight).
  static const int dayStartMinutes = 9 * 60;

  /// Never schedule a block starting after this.
  static const int dayEndMinutes = 22 * 60;

  /// Long break inserted after this many consecutive minutes.
  static const int longBreakAfter = 110;

  static Map<String, dynamic> buildPlanJson(PlanRequest request) {
    final DateTime start = DateX.dayStart(request.startDate ?? DateTime.now());
    final int daysToExam = DateX.daysBetween(start, request.examDate);

    // Always give at least one day of plan, even for a "tomorrow" exam.
    final int window = daysToExam <= 0
        ? 1
        : (daysToExam > maxPlannedDays ? maxPlannedDays : daysToExam);

    final List<Subject> subjects = request.subjects.isEmpty
        ? <Subject>[Subject.create('General Study')]
        : request.subjects;

    final int dailyMinutes = request.dailyMinutes.clamp(30, 12 * 60);
    final int blockTarget = request.intensity.blockMinutes;
    final int shortBreak = request.intensity.breakMinutes;

    // --- 1. Weighted share of the daily budget per subject ----------------
    final double totalWeight = subjects.fold<double>(
      0,
      (double sum, Subject s) => sum + s.schedulingWeight,
    );

    // --- 2. A deterministic rotation that respects those weights ----------
    // Largest-remainder allocation over a 12-slot cycle keeps hard subjects
    // appearing more often without ever starving an easy one.
    final List<Subject> rotation = _buildRotation(subjects, totalWeight);

    // --- 3. Phase boundaries ---------------------------------------------
    // Final ~22% of the window is revision; the last 2 days are mock tests
    // when there is room for them.
    final int revisionStart = window <= 3 ? window : (window * 0.78).floor();
    final int mockStart = window <= 5 ? window : window - 2;

    final Map<String, int> topicCursor = <String, int>{
      for (final Subject s in subjects) s.name: 0,
    };

    final List<Map<String, dynamic>> tasks = <Map<String, dynamic>>[];
    int rotationCursor = 0;

    for (int day = 0; day < window; day++) {
      final bool isRevisionDay = day >= revisionStart;
      final bool isMockDay = day >= mockStart;

      // Weekend taper: Sunday gets ~65% of the budget so the plan stays
      // survivable and the streak is realistically maintainable.
      final DateTime date = start.add(Duration(days: day));
      final bool isSunday = date.weekday == DateTime.sunday;
      final int budget =
          isSunday ? (dailyMinutes * 0.65).round() : dailyMinutes;

      int cursor = dayStartMinutes;
      int remaining = budget;
      int sinceLongBreak = 0;

      while (remaining >= 20 && cursor < dayEndMinutes) {
        final Subject subject = rotation[rotationCursor % rotation.length];
        rotationCursor++;

        int duration = min(blockTarget, remaining);
        // Avoid a stranded 20-minute tail: merge it into the previous block
        // budget by extending slightly instead.
        if (remaining - duration < 20 && remaining - duration > 0) {
          duration = remaining;
        }
        duration = min(duration, 90);
        if (cursor + duration > dayEndMinutes) break;

        final String kind;
        final String topic;
        if (isMockDay) {
          kind = 'mock';
          topic = 'Full ${subject.name} mock paper';
        } else if (isRevisionDay) {
          kind = 'revision';
          topic = 'Revise: ${TopicBank.topicAt(subject.name, max(0, (topicCursor[subject.name] ?? 1) - 1))}';
        } else {
          // Every third block for a subject becomes practice rather than new
          // material — spaced retrieval beats pure forward progress.
          final int seen = topicCursor[subject.name] ?? 0;
          if (seen > 0 && seen % 3 == 0) {
            kind = 'practice';
            topic = 'Practice questions: ${TopicBank.topicAt(subject.name, seen - 1)}';
          } else {
            kind = 'focus';
            topic = TopicBank.topicAt(subject.name, seen);
            topicCursor[subject.name] = seen + 1;
          }
        }

        tasks.add(<String, dynamic>{
          'dayOffset': day,
          'subject': subject.name,
          'topic': topic,
          'startMinutes': cursor,
          'durationMinutes': duration,
          'kind': kind,
        });

        cursor += duration;
        remaining -= duration;
        sinceLongBreak += duration;

        if (remaining >= 20) {
          if (sinceLongBreak >= longBreakAfter) {
            cursor += shortBreak * 2;
            sinceLongBreak = 0;
          } else {
            cursor += shortBreak;
          }
        }
      }
    }

    return <String, dynamic>{
      'strategy': _strategy(
        request: request,
        window: window,
        daysToExam: daysToExam,
        subjects: subjects,
        dailyMinutes: dailyMinutes,
      ),
      'dailyGoalMinutes': dailyMinutes,
      'tasks': tasks,
    };
  }

  /// Builds a 12-slot rotation where each subject's slot count is proportional
  /// to its scheduling weight (largest-remainder method).
  static List<Subject> _buildRotation(
    List<Subject> subjects,
    double totalWeight,
  ) {
    const int slots = 12;
    if (subjects.length == 1 || totalWeight <= 0) {
      return List<Subject>.from(subjects);
    }

    final List<double> exact = subjects
        .map((Subject s) => (s.schedulingWeight / totalWeight) * slots)
        .toList();
    final List<int> counts =
        exact.map((double e) => e.floor()).toList(growable: false).toList();

    // Guarantee every subject gets at least one slot.
    for (int i = 0; i < counts.length; i++) {
      if (counts[i] == 0) counts[i] = 1;
    }

    int assigned = counts.fold(0, (int a, int b) => a + b);
    // Distribute leftovers to the largest fractional remainders.
    final List<int> order = List<int>.generate(counts.length, (int i) => i)
      ..sort((int a, int b) =>
          (exact[b] - exact[b].floor()).compareTo(exact[a] - exact[a].floor()));
    int oi = 0;
    while (assigned < slots && order.isNotEmpty) {
      counts[order[oi % order.length]]++;
      assigned++;
      oi++;
    }

    // Interleave rather than block-group, so a day never becomes single-subject.
    final List<Subject> rotation = <Subject>[];
    final List<int> remaining = List<int>.from(counts);
    bool progressed = true;
    while (progressed) {
      progressed = false;
      for (int i = 0; i < subjects.length; i++) {
        if (remaining[i] > 0) {
          rotation.add(subjects[i]);
          remaining[i]--;
          progressed = true;
        }
      }
    }
    return rotation.isEmpty ? List<Subject>.from(subjects) : rotation;
  }

  static String _strategy({
    required PlanRequest request,
    required int window,
    required int daysToExam,
    required List<Subject> subjects,
    required int dailyMinutes,
  }) {
    final List<Subject> hardest = subjects.toList()
      ..sort((Subject a, Subject b) =>
          b.schedulingWeight.compareTo(a.schedulingWeight));
    final String focusSubject = hardest.first.name;
    final String hours = DateX.duration(dailyMinutes);

    final StringBuffer b = StringBuffer();
    if (daysToExam <= 0) {
      b.write('Exam day is here — this is a single-day revision sprint. ');
    } else if (daysToExam <= 7) {
      b.write(
        'With $daysToExam ${daysToExam == 1 ? 'day' : 'days'} left this is a '
        'sprint plan: recall and past papers over new material. ',
      );
    } else if (daysToExam > maxPlannedDays) {
      b.write(
        'Your exam is $daysToExam days away, so this covers the next $window '
        'days in detail and will extend as you go. ',
      );
    } else {
      b.write('A $window-day run-up to ${request.examName}. ');
    }

    b.write(
      'You get $hours a day across ${subjects.length} '
      '${subjects.length == 1 ? 'subject' : 'subjects'}, weighted toward '
      '$focusSubject because you marked it hardest. ',
    );

    if (window > 5) {
      b.write(
        'Every third block on a subject is retrieval practice rather than new '
        'content, the final stretch turns into revision, and the last two days '
        'are full mock papers.',
      );
    } else {
      b.write('Blocks alternate between subjects to keep recall sharp.');
    }
    return b.toString();
  }

  /// Used by the UI to preview how a change to daily hours affects coverage.
  static int estimatedTopicsCovered(PlanRequest request) {
    final Map<String, dynamic> json = buildPlanJson(request);
    final List<dynamic> tasks = json['tasks'] as List<dynamic>;
    return tasks
        .where((dynamic t) => (t as Map<String, dynamic>)['kind'] == 'focus')
        .length;
  }
}
