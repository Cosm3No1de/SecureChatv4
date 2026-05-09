# Evita que se ofusquen las clases de Flutter y sus plugins nativos
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Específicos para seguridad (Local Auth / Biometría)
-keep class androidx.biometric.** { *; }

# Ignorar las clases faltantes de Google Play Split Install (reclamadas por Flutter Engine)
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
