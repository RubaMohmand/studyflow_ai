# StudyFlow AI — app-specific ProGuard/R8 rules.
#
# The Flutter Gradle plugin already contributes the keeps its engine needs, so
# this file only covers this app's own requirements.

# Keep annotations used for reflection by plugins.
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable

# shared_preferences and other Flutter plugins are reached via the plugin
# registrant; keep their entry points.
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.plugin.** { *; }

# TODO(production): when Firebase / RevenueCat / AdMob are added, their
# artifacts ship consumer rules automatically. If you hit a runtime
# ClassNotFoundException after enabling minification, add the keep here and
# note why rather than disabling minification wholesale.
