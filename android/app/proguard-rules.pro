# R8 keep rules for the app.

# ML Kit text recognition ships one option class per script (Chinese, Japanese,
# Korean, Devanagari...), but the plugin only references the Chinese one. R8
# resolves the whole group from the textual metadata and complains that the
# other scripts are missing, which fails `flutter build apk --release`.
# We only ever ask for the Chinese model, so ignoring them is safe.
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
-dontwarn com.google.mlkit.vision.text.telugu.**
-dontwarn com.google.mlkit.vision.text.tamil.**
-dontwarn com.google.mlkit.vision.text.bengali.**
-dontwarn com.google.mlkit.vision.text.gujarati.**
-dontwarn com.google.mlkit.vision.text.kannada.**
-dontwarn com.google.mlkit.vision.text.malayalam.**
-dontwarn com.google.mlkit.vision.text.oriya.**
-dontwarn com.google.mlkit.vision.text.punjabi.**
-dontwarn com.google.mlkit.vision.text.telugu.**

# Keep the recognizer entry points and their option builders: they are created
# reflectively inside the plugin's flavour dispatch.
-keep class com.google.mlkit.** { *; }
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.mlkit.vision.text.chinese.** { *; }
-keep class com.google.mlkit.common.sdkinternal.** { *; }
-keep class com.google.mlkit.common.internal.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text** { *; }

# ML Kit wires its components through a small annotation-driven injector. R8's
# full mode strips the annotations and the generated bindings, which surfaces at
# startup as "Unsatisfied dependency for component ... ExecutorSelector".
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-keep class com.google.mlkit.common.internal.model.** { *; }
-keep class com.google.mlkit.vision.common.internal.** { *; }
