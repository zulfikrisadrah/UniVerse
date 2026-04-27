# Flutter rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Hive rules
-keep class com.google.android.gms.** { *; }
-keep class com.google.firebase.** { *; }
-keep class com.google.firestore.** { *; }

# Keep your models and adapters
-keep class com.example.university_life_simulator.models.** { *; }
-keep class com.example.university_life_simulator.services.** { *; }
-keep class * extends dev.hivedb.hive.TypeAdapter { *; }
-keep class * extends io.realm.RealmObject { *; }

# Firebase rules
-keepattributes Signature, Exceptions, *Annotation*
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
