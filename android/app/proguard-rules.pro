# Flutter engine/JNI boundary. Plugin implementations are reached through the
# generated registrant; do not keep every plugin or its SDK dependencies.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.common.** { *; }

# Keep JNI / Native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep GeneratedPluginRegistrant
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }

# Firebase, Google Play Services and ML Kit supply their own consumer rules.
# Package-wide -keep rules here prevent R8 shrinking, optimization and obfuscation.

# Play Core Keep & Suppress Rules (Flutter Engine deferred components / Play feature delivery)
-dontwarn com.google.android.play.core.**

# ML Kit Text Recognition Keep & Suppress Rules (optional script recognizers)
-dontwarn com.google.mlkit.vision.text.**

# Preserve annotations and line numbers for Crashlytics
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses
-keepattributes SourceFile,LineNumberTable
