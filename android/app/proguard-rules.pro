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
