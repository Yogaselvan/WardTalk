# ML Kit text recognition: we only use the Latin script, so the optional
# Chinese/Devanagari/Japanese/Korean recognisers are not bundled.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit finds its components by class name at runtime, so R8 must not
# rename or strip them (otherwise the translation plugin fails to start).
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class com.google.android.gms.common.** { *; }
-keep class com.google.firebase.components.** { *; }
-keep class com.google_mlkit_** { *; }
