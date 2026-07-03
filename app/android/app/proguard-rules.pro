# Flutter
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }

# Tuya / ThingClips
-keep class com.thingclips.**{*;}
-dontwarn com.thingclips.**
-keep class com.alibaba.fastjson.**{*;}
-dontwarn com.alibaba.fastjson.**
-keep class com.thingclips.smart.mqttclient.mqttv3.** { *; }

# OkHttp & Okio
-keep class okhttp3.** { *; }
-keep class okio.** { *; }

# Matter SDK
-keep class chip.** { *; }
-dontwarn chip.**

# Play Core
-dontwarn com.google.android.play.core.**

# Agora
-keep class io.agora.** { *; }

# Razorpay
-keep class com.razorpay.** { *; }
-dontwarn com.razorpay.**

-dontwarn java.lang.invoke.StringConcatFactory
