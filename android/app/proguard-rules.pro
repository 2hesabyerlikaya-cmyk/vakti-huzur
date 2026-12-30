# ============================================================================
# Vakt-i Beraat — R8 / ProGuard Kod Karartma (Obfuscation) ve Güvenlik Kuralları
# ============================================================================

# 1. Üretim (Release) Sürümünde Tüm Debug / Verbose / Info Loglarını Tamamen Sil
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
-assumenosideeffects class java.io.PrintStream {
    public void print(...);
    public void println(...);
}

# 2. Flutter Engine ve Plugin Kayıt Sınıflarını Koru
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# 3. Uygulama Ana Sınıfı, Veri Modelleri, Widget Provider, BroadcastReceiver ve WorkManager Sınıflarını Koru
-keep class com.berat.vaktiberaat.** { *; }
-keep class es.antonborri.home_widget.** { *; }
-keep class com.baseflow.geolocator.** { *; }

# 4. AndroidX WorkManager (VaktiBeraatWidgetWorker & Reflection) Koruması
-keep class androidx.work.** { *; }
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class * extends androidx.work.Worker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}

# 5. Bildirim Alıcıları (flutter_local_notifications) & Gson / TypeToken Koruması
-keep class com.dexterous.** { *; }
-keep class androidx.core.app.** { *; }
-keep class androidx.media.** { *; }
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod, Exceptions
-keep class com.google.gson.** { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep public class * implements com.google.gson.TypeAdapter
-keep public class * implements com.google.gson.TypeAdapterFactory
-keep public class * implements com.google.gson.JsonSerializer
-keep public class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
-keepclassmembers class * {
    @androidx.annotation.Keep <fields>;
    @androidx.annotation.Keep <methods>;
}

# 6. Google Mobile Ads (AdMob) & Flutter Play Core Deferred Components Uyarılarını Bastır
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.play.core.**
-dontwarn com.google.errorprone.annotations.**
-dontwarn org.codehaus.mojo.animal_sniffer.**
-dontwarn javax.annotation.**
-dontwarn org.conscrypt.**
-dontwarn org.openjsse.**
-dontwarn org.bouncycastle.**
