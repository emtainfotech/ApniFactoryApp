# Flutter Wrapper & Engine
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.example.apni_factory.MainActivity { *; }
-dontwarn io.flutter.embedding.**
-ignorewarnings

# Custom WorkManager & Notification receivers in com.app.apnifactory
-keep class com.app.apnifactory.** { *; }
-keepclassmembers class com.app.apnifactory.** { *; }

# Gson / JSON serialization models (PayU, PhonePe, flutter_local_notifications)
-keepattributes Signature
-keepattributes *Annotation*
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep class com.google.gson.stream.** { *; }

# PayU Checkout Pro SDK
-keep class com.payu.** { *; }
-keep class in.payu.** { *; }
-keep class com.payubiz.** { *; }
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}

# PhonePe SDK
-keep class com.phonepe.** { *; }

# Flutter Local Notifications scheduled payload TypeToken & GSON
-keep class com.dexterous.flutterlocalnotifications.models.** { *; }
-keep class com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver { *; }
-keep class com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver { *; }
-keep class com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver { *; }

# Enumerations & Parcelables (required by Android & payment gateways)
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}
-keepclassmembers class * implements android.os.Parcelable {
    public static final ** CREATOR;
}
