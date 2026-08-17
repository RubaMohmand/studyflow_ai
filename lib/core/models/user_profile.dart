import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;

import '../utils/json_x.dart';

@immutable
class UserProfile {
  const UserProfile({
    this.uid = '',
    this.name = 'Student',
    this.avatarEmoji = '🎯',
    this.xp = 0,
    this.streakDays = 0,
    this.longestStreak = 0,
    this.lastStudyDayKey = '',
    this.dailyGoalMinutes = 180,
    this.onboardingComplete = false,
    this.activeExamId,
    this.preferredExamType = '',
    this.notificationsEnabled = true,
    this.hapticsEnabled = true,
    this.themeMode = ThemeMode.dark,
  });

  final String uid;
  final String name;
  final String avatarEmoji;
  final int xp;
  final int streakDays;
  final int longestStreak;

  /// `yyyy-MM-dd` of the last day with recorded study time. Drives the streak.
  final String lastStudyDayKey;

  final int dailyGoalMinutes;
  final bool onboardingComplete;
  final String? activeExamId;
  final String preferredExamType;
  final bool notificationsEnabled;
  final bool hapticsEnabled;
  final ThemeMode themeMode;

  // --- Gamification -------------------------------------------------------

  /// Levels get progressively longer: L1 0-499, L2 500-1199, L3 1200-2099 ...
  int get level {
    int lvl = 1;
    int required = 500;
    int remaining = xp;
    while (remaining >= required) {
      remaining -= required;
      lvl++;
      required += 200;
    }
    return lvl;
  }

  int get xpIntoLevel {
    int required = 500;
    int remaining = xp;
    while (remaining >= required) {
      remaining -= required;
      required += 200;
    }
    return remaining;
  }

  int get xpForNextLevel {
    int required = 500;
    int remaining = xp;
    while (remaining >= required) {
      remaining -= required;
      required += 200;
    }
    return required;
  }

  double get levelProgress =>
      xpForNextLevel == 0 ? 0 : xpIntoLevel / xpForNextLevel;

  String get title => switch (level) {
        1 => 'Getting started',
        2 => 'Consistent',
        3 => 'Focused',
        4 => 'Disciplined',
        5 => 'Relentless',
        _ => 'Exam ready',
      };

  UserProfile copyWith({
    String? uid,
    String? name,
    String? avatarEmoji,
    int? xp,
    int? streakDays,
    int? longestStreak,
    String? lastStudyDayKey,
    int? dailyGoalMinutes,
    bool? onboardingComplete,
    String? activeExamId,
    bool clearActiveExam = false,
    String? preferredExamType,
    bool? notificationsEnabled,
    bool? hapticsEnabled,
    ThemeMode? themeMode,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      xp: xp ?? this.xp,
      streakDays: streakDays ?? this.streakDays,
      longestStreak: longestStreak ?? this.longestStreak,
      lastStudyDayKey: lastStudyDayKey ?? this.lastStudyDayKey,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      activeExamId:
          clearActiveExam ? null : (activeExamId ?? this.activeExamId),
      preferredExamType: preferredExamType ?? this.preferredExamType,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'uid': uid,
        'name': name,
        'avatarEmoji': avatarEmoji,
        'xp': xp,
        'streakDays': streakDays,
        'longestStreak': longestStreak,
        'lastStudyDayKey': lastStudyDayKey,
        'dailyGoalMinutes': dailyGoalMinutes,
        'onboardingComplete': onboardingComplete,
        'activeExamId': activeExamId,
        'preferredExamType': preferredExamType,
        'notificationsEnabled': notificationsEnabled,
        'hapticsEnabled': hapticsEnabled,
        'themeMode': themeMode.name,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        uid: JsonX.str(json['uid']),
        name: JsonX.str(json['name'], 'Student'),
        avatarEmoji: JsonX.str(json['avatarEmoji'], '🎯'),
        xp: JsonX.integer(json['xp']),
        streakDays: JsonX.integer(json['streakDays']),
        longestStreak: JsonX.integer(json['longestStreak']),
        lastStudyDayKey: JsonX.str(json['lastStudyDayKey']),
        dailyGoalMinutes: JsonX.integer(json['dailyGoalMinutes'], 180),
        onboardingComplete: JsonX.flag(json['onboardingComplete']),
        activeExamId: json['activeExamId'] == null
            ? null
            : JsonX.str(json['activeExamId']),
        preferredExamType: JsonX.str(json['preferredExamType']),
        notificationsEnabled: JsonX.flag(json['notificationsEnabled'], true),
        hapticsEnabled: JsonX.flag(json['hapticsEnabled'], true),
        themeMode: _parseThemeMode(JsonX.str(json['themeMode'], 'dark')),
      );

  static ThemeMode _parseThemeMode(String raw) => switch (raw) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      };
}
