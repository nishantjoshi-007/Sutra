# Flutter-specific ProGuard rules

# Keep Flutter engine
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }

# Keep annotations
-keepattributes *Annotation*

# Keep Gson / JSON serialization (for Dio responses)
-keepattributes Signature
-keepattributes Exceptions

# Workmanager
-keep class androidx.work.** { *; }

# Flutter Secure Storage
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# Home Widget
-keep class es.antonborri.home_widget.** { *; }

# Async Wallpaper
-keep class com.developershouse.async_wallpaper.** { *; }

# Don't obfuscate model classes used with platform channels
-keep class com.nishant.sutra.** { *; }

# Suppress warnings for Play Core split-install classes
# (referenced by Flutter's deferred components engine but not used in this app)
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

# Suppress warnings for OkHttp's optional Conscrypt dependency
-dontwarn org.conscrypt.**
