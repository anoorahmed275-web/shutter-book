# R8 rules for release builds.

# Google Play Billing (in_app_purchase_android).
-keep class com.android.vending.billing.** { *; }

# Flutter references Play Core (deferred components) which this app doesn't use.
-dontwarn com.google.android.play.core.**
