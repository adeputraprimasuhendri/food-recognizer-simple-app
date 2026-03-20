# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# TFLite Flutter
-keep class org.tensorflow.lite.** { *; }
-keep class com.tfliteflutter.** { *; }
-keep class com.google.mlkit.** { *; }

# Firebase
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class com.google.android.datatransport.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# Support for dynamic model downloading
-keep class com.google.firebase.ml.modeldownloader.** { *; }

# Google Play Core (for deferred components)
-dontwarn com.google.android.play.core.**

# ML Kit Text Recognition (ignore variants if not used)
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# TFLite GPU
-dontwarn org.tensorflow.lite.gpu.**

# Ignore warnings
-dontwarn okio.**
-dontwarn javax.annotation.**
-dontwarn com.google.errorprone.annotations.**
-dontwarn org.checkerframework.**
-dontwarn sun.misc.Unsafe
-dontwarn com.google.j2objc.annotations.**

