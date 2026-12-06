# Release builds are shrunk by R8. Keep what is created by reflection.

# WorkManager (pulled in by Google Mobile Ads / Play services) builds its Room
# database by reflection (WorkDatabase_Impl). Without this the release app
# crashed on start: "Failed to create an instance of androidx.work.impl.WorkDatabase".
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**

# Google Play Billing (in_app_purchase).
-keep class com.android.billingclient.** { *; }
-dontwarn com.android.billingclient.**

# Kakao SDK models are parsed by reflection (Gson).
-keep class com.kakao.sdk.**.model.* { <fields>; }
-keep interface com.kakao.sdk.**.*Api
-dontwarn com.kakao.sdk.**
