import 'package:flutter/services.dart';

/// Central haptics switch.
///
/// Every call site goes through here so the Profile toggle genuinely silences
/// feedback app-wide, and so the intensity vocabulary stays consistent:
///   selection -> tapping a chip, changing a tab
///   light     -> toggling a checkbox
///   success   -> finishing a task, session or quiz
///   warning   -> destructive confirmation
class Haptics {
  Haptics._();

  static bool enabled = true;

  static Future<void> selection() async {
    if (!enabled) return;
    await HapticFeedback.selectionClick();
  }

  static Future<void> light() async {
    if (!enabled) return;
    await HapticFeedback.lightImpact();
  }

  static Future<void> medium() async {
    if (!enabled) return;
    await HapticFeedback.mediumImpact();
  }

  /// A short double-tap pattern for milestones — reads as celebratory rather
  /// than as a single dull thud.
  static Future<void> success() async {
    if (!enabled) return;
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 90));
    await HapticFeedback.lightImpact();
  }

  static Future<void> warning() async {
    if (!enabled) return;
    await HapticFeedback.heavyImpact();
  }
}
