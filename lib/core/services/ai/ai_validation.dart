import '../../models/quiz.dart';
import '../../utils/id_gen.dart';
import '../../utils/json_x.dart';
import 'ai_service.dart';

/// ---------------------------------------------------------------------------
/// Validation gate for everything an AI produces.
///
/// Both the on-device engine and the remote provider emit the *same* JSON
/// contract and both are parsed here. That means the mock path exercises the
/// exact code that will run in production — no surprise the day the real
/// endpoint is switched on.
///
/// Rules enforced:
///   * required fields present and correctly typed
///   * durations / times inside sane bounds (no 9-hour "blocks", no 03:00 starts)
///   * day offsets within the plan window
///   * quiz answer index inside the option list
///   * anything unusable is dropped, and if too much is dropped we throw so the
///     caller can fall back rather than render garbage.
/// ---------------------------------------------------------------------------
class AiValidation {
  const AiValidation._();

  static const int minBlockMinutes = 15;
  static const int maxBlockMinutes = 120;

  /// Earliest / latest a generated block may start (minutes from midnight).
  static const int earliestStart = 5 * 60;
  static const int latestStart = 23 * 60;

  static const int maxTasksPerDay = 12;
  static const int maxTasks = 400;

  /// Parses the plan contract:
  /// ```json
  /// {
  ///   "strategy": "…",
  ///   "dailyGoalMinutes": 200,
  ///   "tasks": [
  ///     {"dayOffset":0,"subject":"Biology","topic":"Cell Structure",
  ///      "startMinutes":540,"durationMinutes":45,"kind":"focus"}
  ///   ]
  /// }
  /// ```
  static PlanDraft planFromJson(
    Map<String, dynamic> json, {
    required int windowDays,
    required Set<String> knownSubjects,
    String generatedBy = 'on-device',
  }) {
    final Map<String, dynamic> root =
        json.containsKey('data') ? JsonX.map(json['data']) : json;

    final String strategy = JsonX.str(root['strategy']).trim();
    final int dailyGoal = JsonX.integer(root['dailyGoalMinutes'], 0);

    final List<Map<String, dynamic>> rawTasks = JsonX.mapList(root['tasks']);
    if (rawTasks.isEmpty) {
      throw const AiValidationException('plan contained no tasks');
    }

    // Lower-cased lookup so the model may return "biology" for "Biology".
    final Map<String, String> subjectLookup = <String, String>{
      for (final String s in knownSubjects) s.toLowerCase().trim(): s,
    };

    final Map<int, int> perDayCount = <int, int>{};
    final List<TaskDraft> tasks = <TaskDraft>[];
    int rejected = 0;

    for (final Map<String, dynamic> raw in rawTasks) {
      if (tasks.length >= maxTasks) break;

      final int dayOffset = JsonX.integer(raw['dayOffset'], -1);
      if (dayOffset < 0 || dayOffset >= windowDays) {
        rejected++;
        continue;
      }

      final int count = perDayCount[dayOffset] ?? 0;
      if (count >= maxTasksPerDay) {
        rejected++;
        continue;
      }

      final String rawSubject =
          JsonX.str(raw['subject'] ?? raw['subjectName']).trim();
      if (rawSubject.isEmpty) {
        rejected++;
        continue;
      }
      // Snap to a real subject when possible; otherwise keep the model's label
      // but only if the user actually has no matching subject.
      final String subject =
          subjectLookup[rawSubject.toLowerCase()] ?? rawSubject;

      final String topic = JsonX.str(raw['topic'], 'Review').trim();
      if (topic.isEmpty || topic.length > 80) {
        rejected++;
        continue;
      }

      final int start = JsonX.integer(raw['startMinutes'], -1);
      if (start < earliestStart || start > latestStart) {
        rejected++;
        continue;
      }

      int duration = JsonX.integer(raw['durationMinutes'], 0);
      if (duration < minBlockMinutes) {
        rejected++;
        continue;
      }
      if (duration > maxBlockMinutes) duration = maxBlockMinutes;

      tasks.add(
        TaskDraft(
          dayOffset: dayOffset,
          subjectName: subject,
          topic: topic,
          startMinutes: start,
          durationMinutes: duration,
          kind: JsonX.str(raw['kind'], 'focus'),
        ),
      );
      perDayCount[dayOffset] = count + 1;
    }

    if (tasks.isEmpty) {
      throw const AiValidationException('every task failed validation');
    }

    // Salvage vs. reject. Dropping a few bad blocks out of many is normal and
    // the plan is still worth showing; but if only a small fraction survived,
    // the response is junk and the caller should fall back to the on-device
    // engine rather than render a threadbare schedule.
    //
    // Expressed as a floor on survivors rather than a ratio against rejects,
    // so that e.g. 10 good + 11 marginal tasks still yields a usable plan.
    final int usableFloor = (rawTasks.length * 0.25).ceil();
    if (tasks.length < usableFloor) {
      throw AiValidationException(
        'only ${tasks.length} of ${rawTasks.length} tasks survived validation '
        '($rejected rejected) — response unusable',
      );
    }

    // Overlap resolution: sort each day and push any collision forward.
    tasks.sort((TaskDraft a, TaskDraft b) {
      final int byDay = a.dayOffset.compareTo(b.dayOffset);
      return byDay != 0 ? byDay : a.startMinutes.compareTo(b.startMinutes);
    });

    final List<TaskDraft> resolved = <TaskDraft>[];
    int? currentDay;
    int cursor = 0;
    for (final TaskDraft t in tasks) {
      if (currentDay != t.dayOffset) {
        currentDay = t.dayOffset;
        cursor = 0;
      }
      final int start = t.startMinutes < cursor ? cursor : t.startMinutes;
      if (start > latestStart) continue;
      resolved.add(
        TaskDraft(
          dayOffset: t.dayOffset,
          subjectName: t.subjectName,
          topic: t.topic,
          startMinutes: start,
          durationMinutes: t.durationMinutes,
          kind: t.kind,
        ),
      );
      cursor = start + t.durationMinutes + 5;
    }

    final int computedGoal = _medianDailyMinutes(resolved);

    return PlanDraft(
      strategy: strategy.isEmpty
          ? 'A balanced schedule weighted toward your hardest subjects, with '
              'revision blocks in the final stretch before exam day.'
          : strategy,
      dailyGoalMinutes: dailyGoal > 0 ? dailyGoal : computedGoal,
      tasks: resolved,
      generatedBy: generatedBy,
    );
  }

  static int _medianDailyMinutes(List<TaskDraft> tasks) {
    final Map<int, int> perDay = <int, int>{};
    for (final TaskDraft t in tasks) {
      perDay[t.dayOffset] = (perDay[t.dayOffset] ?? 0) + t.durationMinutes;
    }
    if (perDay.isEmpty) return 120;
    final List<int> values = perDay.values.toList()..sort();
    return values[values.length ~/ 2];
  }

  /// Parses the quiz contract:
  /// ```json
  /// {"questions":[{"prompt":"…","options":["a","b","c","d"],
  ///               "correctIndex":2,"explanation":"…"}]}
  /// ```
  static List<QuizQuestion> quizFromJson(
    Map<String, dynamic> json, {
    required String subject,
    required int requested,
  }) {
    final Map<String, dynamic> root =
        json.containsKey('data') ? JsonX.map(json['data']) : json;

    final List<Map<String, dynamic>> raw =
        JsonX.mapList(root['questions'] ?? root['items']);
    if (raw.isEmpty) {
      throw const AiValidationException('quiz contained no questions');
    }

    final List<QuizQuestion> valid = <QuizQuestion>[];
    final Set<String> seenPrompts = <String>{};

    for (final Map<String, dynamic> item in raw) {
      if (valid.length >= requested) break;

      final QuizQuestion q = QuizQuestion(
        id: JsonX.str(item['id'], IdGen.next('q')),
        subject: JsonX.str(item['subject'], subject),
        topic: JsonX.str(item['topic']),
        prompt: JsonX.str(item['prompt'] ?? item['question']).trim(),
        options: JsonX.strList(item['options'] ?? item['choices'])
            .map((String o) => o.trim())
            .toList(),
        correctIndex: JsonX.integer(item['correctIndex'] ?? item['answer'], -1),
        explanation: JsonX.str(item['explanation']).trim(),
      );

      if (q.validate() != null) continue;
      final String fingerprint = q.prompt.toLowerCase();
      if (!seenPrompts.add(fingerprint)) continue;

      valid.add(q);
    }

    if (valid.isEmpty) {
      throw const AiValidationException('no question passed validation');
    }
    return valid;
  }

  /// Explanations are free text, so validation is about safety of display:
  /// non-empty, not absurdly long, and stripped of stray markdown fences.
  static String explanationFromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> root =
        json.containsKey('data') ? JsonX.map(json['data']) : json;

    String text = JsonX.str(root['explanation'] ?? root['text']).trim();
    if (text.startsWith('```')) {
      text = text.replaceAll(RegExp(r'^```[a-zA-Z]*\n?'), '').replaceAll('```', '').trim();
    }
    if (text.isEmpty) {
      throw const AiValidationException('empty explanation');
    }
    if (text.length > 1200) {
      text = '${text.substring(0, 1200).trimRight()}…';
    }
    return text;
  }
}
