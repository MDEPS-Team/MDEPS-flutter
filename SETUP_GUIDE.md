# Guía de configuración y ejecución — MDEPS Flutter

Esta guía permite descargar la rama `main`, preparar el entorno y ejecutar la aplicación en Windows Desktop o Android.

## 1. **Requisitos previos**

### Requisitos generales

- **Git** para clonar y actualizar el repositorio.
- **Flutter estable compatible con Dart `^3.13.5`**. Esto significa Dart `>=3.13.5 <4.0.0`.
- Versión recomendada para reproducir el entorno del proyecto: **Flutter 3.47.7 stable** o una versión estable posterior que incluya un Dart compatible.
- **Android Studio** o **Visual Studio Code** con las extensiones de Flutter y Dart.
- Conexión a Internet durante la instalación de dependencias y para consumir los servicios remotos.

Comprueba el entorno antes de continuar:

```powershell
flutter --version
dart --version
flutter doctor -v
```

Corrige los errores obligatorios mostrados por `flutter doctor` para la plataforma que vas a utilizar.

### Herramientas para Windows Desktop

- Windows 10 u 11.
- **Visual Studio 2022** — no confundir con Visual Studio Code.
- Workload de Visual Studio: **Desktop development with C++**.
- Componentes C++, CMake y Windows SDK sugeridos por `flutter doctor`.
- Modo para desarrolladores de Windows habilitado.

### Herramientas para Android

- Android Studio con Android SDK, Platform Tools y Command-line Tools.
- JDK 17. El proyecto compila código Android con Java/JVM 17.
- Un emulador configurado o un dispositivo físico con depuración USB.
- NDK `28.2.13676358` cuando Gradle lo solicite.

### Descargar la rama `main`

```powershell
git clone <URL_DEL_REPOSITORIO>
cd mdeps_flutter
git checkout main
git pull origin main
```

Si el repositorio ya existe localmente:

```powershell
git checkout main
git pull origin main
```

## 2. **Instalación de dependencias**

Desde la raíz de `mdeps_flutter`, ejecuta:

```powershell
flutter clean
flutter pub get
```

Verifica que las dependencias y el código sean válidos:

```powershell
dart analyze
flutter test
```

No edites manualmente los archivos generados dentro de `windows/flutter/`, `android/app/src/main/java/io/flutter/plugins/` ni `pubspec.lock` para corregir imports. Flutter los actualiza a partir de `pubspec.yaml`.

### Falsos errores en imports después de `flutter pub get`

Si la aplicación compila pero el editor sigue mostrando imports rojos, reinicia el Dart Analysis Server:

- **Android Studio:** presiona `Ctrl + Shift + A`, busca **Restart Dart Analysis Server** y ejecuta la acción. Si no aparece, cierra y vuelve a abrir el proyecto después de `flutter pub get`.
- **Visual Studio Code:** presiona `Ctrl + Shift + P` y ejecuta **Dart: Restart Analysis Server**.

Si el problema continúa:

```powershell
flutter clean
flutter pub get
dart analyze
```

Después reinicia el IDE. No borres código ni cambies versiones de paquetes solo por un falso error visual del editor.

## 3. **Ejecución en Windows Desktop**

### Activar el Modo para desarrolladores

Los plugins Flutter crean symlinks durante la compilación. Windows debe permitirlos.

1. Abre **Configuración**.
2. Entra en **Privacidad y seguridad > Para desarrolladores**.
3. Activa **Modo para desarrolladores**.
4. Acepta la confirmación de Windows.
5. Cierra y vuelve a abrir la terminal y el IDE.

También puedes abrir directamente esa pantalla con:

```powershell
start ms-settings:developers
```

Habilita Windows Desktop y comprueba el dispositivo:

```powershell
flutter config --enable-windows-desktop
flutter doctor -v
flutter devices
```

Ejecuta la aplicación:

```powershell
flutter run -d windows
```

Durante la primera compilación puede aparecer:

```text
Nuget.exe not found, trying to download...
```

Este mensaje es normal. Flutter descarga NuGet automáticamente para compilar los plugins nativos. Mantén la conexión a Internet y espera a que finalice; no cierres la compilación.

La configuración de SQLite Desktop ya está incluida en `lib/main.dart`. Antes de `runApp(...)`, la aplicación ejecuta `sqfliteFfiInit()` y asigna `databaseFactoryFfi` en Windows, Linux y macOS. No es necesario añadir esa inicialización nuevamente.

Si Windows muestra un error de symlinks, confirma que el Modo para desarrolladores esté activo y vuelve a ejecutar:

```powershell
flutter clean
flutter pub get
flutter run -d windows
```

## 4. **Ejecución en Android (Emulador o Dispositivo Físico)**

### Preparar un emulador

1. Abre Android Studio.
2. Ve a **Tools > Device Manager**.
3. Crea o inicia un dispositivo virtual con una imagen Android compatible.
4. Comprueba que Flutter lo detecte:

```powershell
flutter devices
```

### Preparar un dispositivo físico

1. Activa las opciones de desarrollador y la depuración USB en el teléfono.
2. Conecta el dispositivo y acepta la autorización de depuración.
3. Comprueba la conexión:

```powershell
adb devices
flutter devices
```

Ejecuta la aplicación seleccionando el identificador mostrado por `flutter devices`:

```powershell
flutter run -d <ID_DEL_DISPOSITIVO>
```

### Instalar el NDK `28.2.13676358`

Si Gradle informa que no encuentra esa versión del NDK:

1. Abre Android Studio.
2. Ve a **Tools > SDK Manager**.
3. Abre la pestaña **SDK Tools**.
4. Marca **Show Package Details**.
5. Expande **NDK (Side by side)**.
6. Selecciona exactamente **28.2.13676358**.
7. Presiona **Apply** y espera a que termine la instalación.
8. Vuelve a la raíz del proyecto y ejecuta:

```powershell
flutter clean
flutter pub get
flutter run
```

Android usa `FlutterFragmentActivity`, requerido por `local_auth`, y Java/JVM 17. No cambies `MainActivity` a `FlutterActivity`.

### Permisos en tiempo de ejecución

La aplicación puede solicitar los siguientes accesos cuando se use cada función:

- **Cámara:** para capturar evidencia fotográfica de una tarea. Debe aceptarse el permiso de cámara.
- **Galería:** el avatar se selecciona mediante el selector de fotos del sistema. Android puede mostrar una confirmación de acceso a la imagen elegida; no se requiere acceso general a todos los archivos.
- **Biometría, huella o credencial del dispositivo:** para el acceso local cuando ya existe un perfil guardado. El dispositivo debe tener una huella, rostro, PIN, patrón o contraseña configurados.

Los permisos Android declarados por el proyecto son `INTERNET`, `CAMERA` y `USE_BIOMETRIC`. Si un permiso se rechaza permanentemente, habilítalo desde **Ajustes > Aplicaciones > mdeps_flutter > Permisos**.

## 5. **Conexión a servicios y pruebas rápidas**

No se necesita un archivo `.env`, claves privadas ni iniciar servidores locales. La aplicación ya apunta a:

- Backend IAM en Railway: `https://mdeps-back-end-production-1d49.up.railway.app`
- API pública de feriados Nager.Date: `https://date.nager.at/api/v3/PublicHolidays/2026/PE`

Nager.Date no requiere API key. Los feriados se guardan en caché local para que Governance pueda seguir funcionando si la consulta remota falla.

### Flujo básico de verificación

1. Inicia la aplicación en Windows o Android.
2. Crea una cuenta mediante **Sign-Up** o usa una cuenta existente mediante **Sign-In**.
3. Cierra y vuelve a abrir la aplicación para comprobar la persistencia de sesión.
4. Crea o modifica un proyecto y una tarea. Reinicia la aplicación y verifica que los datos continúen disponibles desde SQLite.
5. Abre el detalle de una tarea y captura una evidencia fotográfica. Confirma que la miniatura se muestre y permanezca asociada a la tarea.
6. Abre **Governance > Milestones**. Los hitos cuya fecha coincida con un feriado nacional muestran un indicador discreto con el nombre del feriado.
7. En un dispositivo con seguridad configurada, cierra sesión y prueba el acceso biométrico con el perfil local guardado.
8. Como verificación técnica final, ejecuta:

```powershell
dart analyze
flutter test
```

Si Sign-In, Sign-Up o los feriados no cargan, comprueba primero la conexión a Internet y que una red corporativa, proxy o firewall no esté bloqueando Railway o `date.nager.at`.
