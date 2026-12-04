# ML Kit text recognition: only the bundled Latin model is shipped. The
# plugin references the optional Chinese/Devanagari/Japanese/Korean models
# (compileOnly), which R8 must not require.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit discovers its components by reflection at startup
# (MlKitInitProvider → ComponentDiscovery → no-arg constructors). Without
# these rules R8 strips the constructors and text recognition (receipt
# scanning) fails in release builds only.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }
-dontwarn com.google.firebase.components.**
