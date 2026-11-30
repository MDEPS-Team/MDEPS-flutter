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

## Web: Firebase Hosting

### Condiciones previas

Existen archivos en `web/`, pero no `firebase.json`, `.firebaserc` ni `database_initializer.dart`. El arranque usa `Platform.*` sin protección Web y hay rutas de SQLite/archivos nativos. Primero se debe completar y comprobar la adaptación descrita en [arquitectura](ARCHITECTURE.md#flutter-web-y-soporte-condicional-por-plataforma).

Los pasos siguientes describen el procedimiento una vez que la app funcione en navegador; no certifican que el estado actual esté listo. Firebase sirve archivos Web y la API continúa en Railway.

### Build y prueba local

```powershell
flutter pub get
flutter build web --release
```

La salida está en `build/web/`. Comprobar que el comando termine correctamente y la app funcione bajo HTTP. Un build exitoso no detecta necesariamente accesos a `Platform` que fallan en ejecución. Probar login, perfil, persistencia y las funciones que usaban archivos o biometría.

### Configuración inicial

Con Node.js/npm, una cuenta autorizada y el proyecto Firebase de destino definido:

```powershell
npm install -g firebase-tools
firebase login
firebase init hosting
```

Seleccionar el proyecto correcto, indicar `build/web` como directorio público, habilitar reescritura SPA hacia `index.html` y rechazar la sustitución del `index.html` generado. No activar despliegue automático por GitHub para este flujo manual.

El asistente crea `firebase.json` y `.firebaserc`. Ejemplo mínimo de Hosting para revisar antes de publicar:

```json
{
  "hosting": {
    "public": "build/web",
    "ignore": ["firebase.json", "**/.*", "**/node_modules/**"],
    "rewrites": [{ "source": "**", "destination": "/index.html" }]
  }
}
```

Estos archivos de configuración se versionan cuando se implemente Hosting. `build/web/` es salida generada y permanece fuera de Git. Comprueba el proyecto activo con `firebase use` antes de publicar.

### Verificación y despliegue

Primero probar la salida con el emulador local:

```powershell
firebase emulators:start --only hosting
```

Abrir la URL local indicada, probar navegación y recarga, inspeccionar consola y red, y detener con `Ctrl+C`. El origen local y el dominio final pueden requerir permisos CORS distintos en Railway; verificar también el origen de producción.

Cuando build, QA y destino estén confirmados, publicar con:

```powershell
flutter build web --release
firebase deploy --only hosting
```

Si falla el build, detenerse sin publicar una salida anterior. Abrir la URL devuelta por Firebase y repetir login, recarga de rutas y APIs. Registrar commit y resultado. No se ha ejecutado ningún deploy como parte de esta documentación.

Referencia: [inicio rápido oficial de Firebase Hosting](https://firebase.google.com/docs/hosting/quickstart).
