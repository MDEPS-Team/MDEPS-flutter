# Compilación y despliegue

## Android: APK release

### Preparación

Desde la raíz, usa Flutter/Dart compatible con [README.md](../README.md#requisitos-de-flutter-y-dart), Android SDK y JDK 17. `android/app/build.gradle.kts` toma `compileSdk`, `minSdk`, `targetSdk` y `ndkVersion` de Flutter; no fija el NDK numéricamente.

La guía de configuración menciona NDK `28.2.13676358` como referencia. Instala la versión que realmente solicite Flutter/Gradle mediante **Android Studio > SDK Manager > SDK Tools > Show Package Details > NDK (Side by side)**. Otra versión no satisface una solicitud explícita de Gradle.

```powershell
flutter --version
flutter doctor -v
flutter doctor --android-licenses
flutter pub get
dart analyze
flutter test
flutter build apk --release
```

Si algún check falla, corrígelo antes de distribuir. `flutter clean` sirve para problemas con artefactos anteriores; no es obligatorio en cada build.

### Resultado e instalación

El APK universal se genera en `build/app/outputs/flutter-apk/app-release.apk`. Para instalarlo en un dispositivo de pruebas autorizado:

```powershell
adb devices
adb -s <ID_ANDROID> install -r build/app/outputs/flutter-apk/app-release.apk
```

Una instalación previa con otra firma puede impedir actualizar. Conserva los datos necesarios antes de cualquier desinstalación y usa un dispositivo de pruebas compatible con la firma.

Comprueba inicio, login, navegación, persistencia, evidencia y biometría con el [checklist](QA_CHECKLIST.md). Verifica que la red funcione también en release.

### Firma y versión

`pubspec.yaml` declara `1.0.0+1`, usado como nombre y código de versión Android. Actualmente `release` usa `signingConfigs.getByName("debug")`: sirve para pruebas, pero falta configurar una clave propia para distribución formal. El application ID conserva `com.example.mdeps_flutter`.

Antes de publicar, define identificador y firma definitivos según el proceso del equipo; mantén keystores y contraseñas fuera del repositorio. Esta guía no genera claves ni publica una app.

Referencia: [guía oficial de release Android de Flutter](https://docs.flutter.dev/deployment/android).
