# Firestore data model

Everything is namespaced under the signed-in uid, which makes the security
rule a single ownership check (see `firestore.rules`) and makes account
deletion a single subtree delete.

```
users/{uid}
├─ name, avatarEmoji, xp, streakDays, longestStreak, lastStudyDayKey
├─ dailyGoalMinutes, activeExamId, preferredExamType
├─ notificationsEnabled, hapticsEnabled, themeMode
├─ entitlement: { pro: bool, productId, expiresAt }   ← server-written only
├─ createdAt, updatedAt
│
├─ exams/{examId}
│    name, type, date, dailyMinutes, intensity, createdAt
│    subjects: [ { id, name, difficulty, accentIndex, confidence } ]
│
├─ plans/{planId}
│  ├─ examId, examName, createdAt, dailyGoalMinutes, strategy, generatedBy
│  └─ tasks/{taskId}
│       dayKey, subjectId, subjectName, topic,
│       startMinutes, durationMinutes, kind, accentIndex,
│       completed, completedAt, actualMinutes
│
├─ sessions/{sessionId}          ← append-only
│    startedAt, minutes, subjectId, subjectName, topic,
│    taskId, completedFully, xpEarned
│
├─ quizzes/{attemptId}           ← append-only
│    subject, total, correct, takenAt, xpEarned
│
└─ meta/usage                    ← server-written only
     day: "2026-08-14", plan: 1, quiz: 2, explanation: 0
```

## Why it is shaped this way

**Tasks are a subcollection, not an array on the plan.** A 6-week plan is
200–400 tasks. Keeping them inline would mean rewriting the whole document on
every checkbox tap and would eventually hit the 1 MiB document limit. As a
subcollection, completing a task is a single small write.

**Sessions and quizzes are append-only.** Streaks, total hours and readiness
are all derived from these logs. Making them immutable (`allow update, delete:
if false`) means history cannot be rewritten to fake a streak, and it keeps
aggregation cheap and idempotent.

**`entitlement` and `meta/usage` are server-only.** These decide what costs you
money. They are written by Cloud Functions using the Admin SDK, which bypasses
rules; the client may read them as a cache. The client-side counter in
`UsageTracker` exists to keep the UI honest and avoid pointless network calls —
it is explicitly *not* a security boundary.

**`dayKey` is a `yyyy-MM-dd` string.** Sortable lexicographically, comparable
without timezone maths, and directly usable as a query filter and a map key.

## Indexes

The default single-field indexes cover the app's queries. Add composite
indexes only if you introduce cross-field queries, e.g.:

```
users/{uid}/plans/{planId}/tasks   dayKey ASC, startMinutes ASC
users/{uid}/sessions               startedAt DESC
```

## Offline behaviour

The app is local-first: `LocalStore` (SharedPreferences) is written
synchronously and is the source of truth on device; `SyncStore` mirrors those
writes upward and is allowed to fail silently. If you enable Firestore, also
turn on its own persistence so reads work offline:

```dart
FirebaseFirestore.instance.settings = const Settings(
  persistenceEnabled: true,
  cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
);
```

## Deleting an account

Firestore does not delete subcollections when a parent document is deleted.
Use the Firebase "Delete User Data" extension, or a Cloud Function that
recursively deletes `users/{uid}` on `auth.user().onDelete()`.
