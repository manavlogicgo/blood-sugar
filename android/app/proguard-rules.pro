# Release builds only: R8 removes code that nothing seems to use. The Flutter
# Gradle plugin picks this file up by itself.

# Lines of the app's Kotlin code stay readable in Crashlytics.
-keepattributes SourceFile,LineNumberTable

# WorkManager 2.7 (from Google Mobile Ads) makes its database and its input
# mergers by name. Since Android Gradle Plugin 9 a rule for a class no longer
# keeps its constructor, and the rules of these libraries are older. Without
# this the release app crashes at the start: "Failed to create an instance of
# androidx.work.impl.WorkDatabase".
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class * extends androidx.work.InputMerger { <init>(); }
-keep class * extends androidx.work.ListenableWorker {
    <init>(android.content.Context, androidx.work.WorkerParameters);
}
