# =====================================================
# Reglas ProGuard/R8 para Inspiración SUD
# =====================================================

# Mantener los números de línea para depuración de stack traces.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Mantener anotaciones y firmas genéricas (necesario para reflexión).
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes EnclosingMethod
-keepattributes InnerClasses
-keepattributes RuntimeVisibleAnnotations
-keepattributes RuntimeVisibleParameterAnnotations
-keepattributes RuntimeVisibleTypeAnnotations

# Kotlin metadata (necesario para Kotlin reflection).
-keep class kotlin.Metadata { *; }
-keep class kotlin.reflect.** { *; }
-dontwarn kotlin.reflect.**

# =====================================================
# Flutter / Dart
# =====================================================
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }

# =====================================================
# Google Mobile Ads SDK (AdMob)
# =====================================================
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-keep interface com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.gms.ads.**

# Google Play Services (necesario para AdMob).
-keep class com.google.android.gms.** { *; }
-keep interface com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# =====================================================
# AndroidX Startup (origen del crash)
# =====================================================
-keep class androidx.startup.** { *; }
-keep public class * extends androidx.startup.Initializer
-keep public class * extends androidx.startup.InitializationProvider

# =====================================================
# AndroidX WorkManager (lo que falla al crear WorkDatabase)
# =====================================================
-keep class androidx.work.** { *; }
-keep interface androidx.work.** { *; }
-keep class * extends androidx.work.Worker
-keep class * extends androidx.work.ListenableWorker
-keep class * extends androidx.work.CoroutineWorker
-keep class * extends androidx.work.WorkerFactory
-dontwarn androidx.work.**

# =====================================================
# Room / SQLite (usado por WorkDatabase)
# =====================================================
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class * extends androidx.room.Database { *; }
-keep @androidx.room.Entity class *
-keep @androidx.room.Dao class *
-keep class androidx.room.** { *; }
-dontwarn androidx.room.paging.**

# Mantener el sufijo _Impl generado por Room.
-keep class **_Impl { *; }
-keepclassmembers class * {
    @androidx.room.* <methods>;
}

# =====================================================
# AndroidX core / appcompat
# =====================================================
-keep class androidx.core.** { *; }
-dontwarn androidx.core.**
-keep class androidx.appcompat.** { *; }
-dontwarn androidx.appcompat.**

# =====================================================
# Otros plugins de Flutter usados
# =====================================================

# share_plus
-keep class dev.fluttercommunity.plus.share.** { *; }

# url_launcher
-keep class io.flutter.plugins.urllauncher.** { *; }

# path_provider
-keep class io.flutter.plugins.pathprovider.** { *; }

# shared_preferences
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# cached_network_image / flutter_cache_manager
-keep class com.bumptech.glide.** { *; }
-dontwarn com.bumptech.glide.**

# connectivity_plus
-keep class dev.fluttercommunity.plus.connectivity.** { *; }

# package_info_plus
-keep class dev.fluttercommunity.plus.packageinfo.** { *; }

# =====================================================
# Networking (http / OkHttp)
# =====================================================
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn org.conscrypt.**
-dontwarn org.bouncycastle.**
-dontwarn org.openjsse.**

# =====================================================
# Enums (mantener values() y valueOf())
# =====================================================
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Parcelables.
-keepclassmembers class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator CREATOR;
}

# Serializable.
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    !static !transient <fields>;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}

# =====================================================
# Suprimir warnings de clases que faltan
# =====================================================
-dontwarn javax.annotation.**
-dontwarn javax.lang.model.element.**
-dontwarn com.google.errorprone.annotations.**

# Google Play Core (referenciado por Flutter, no usado en este proyecto).
-dontwarn com.google.android.play.core.**