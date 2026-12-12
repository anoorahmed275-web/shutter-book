# R8 rules for release builds.

# Google Play Billing (in_app_purchase_android).
-keep class com.android.vending.billing.** { *; }

# Flutter references Play Core (deferred components) which this app doesn't use.
-dontwarn com.google.android.play.core.**

# flutter_local_notifications stores scheduled reminders with Gson, which
# needs generic type info and its model classes kept under R8.
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.dexterous.** { *; }
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
