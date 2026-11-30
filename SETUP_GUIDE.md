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
- NDK requerido por `flutter.ndkVersion`. La versión `28.2.13676358` se conserva como referencia de instalación más abajo; confirma la versión solicitada por tu SDK y Gradle.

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

- Backend de servicios en Railway: `https://mdeps-back-end-production-1d49.up.railway.app`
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

## 6. API de producción en Railway

La base utilizada por `lib/core/infrastructure/railway_api_client.dart` es:

```text
https://mdeps-back-end-production-1d49.up.railway.app/api/v1
```

Las rutas se agregan a esa base. La tabla documenta operaciones consumidas por Flutter; no es un inventario completo del backend ni una comprobación de disponibilidad de producción.

| Recurso | Operaciones utilizadas | Consumidor dentro de `lib/` |
| --- | --- | --- |
| `/authentication` | `POST /authentication/sign-in`, `POST /authentication/sign-up` | `iam/data/in_memory_auth_repository.dart` |
| `/profiles` | `GET /profiles/user/{userId}`; ante 404 y con correo disponible, `GET /profiles?email=...`; `PATCH /profiles/{profileId}` | `pm/infrastructure/railway_profile_service.dart` |
| `/projects` | `GET /projects?userId=...`, `POST /projects`, `PUT /projects/{id}`, `DELETE /projects/{id}` | `pto/infrastructure/railway_pto_service.dart` |
| `/collaboration-tasks` | `GET /collaboration-tasks` con filtro opcional `project`, `POST /collaboration-tasks`, `PUT /collaboration-tasks/{id}`, `DELETE /collaboration-tasks/{id}` | `pto/infrastructure/railway_pto_service.dart` |
| `/risks` | `GET /risks?segment=...`, `POST /risks`, `PUT /risks/{id}`, `DELETE /risks/{id}` | `gro/infrastructure/railway_risk_service.dart` |
| `/analytics` | `GET /analytics/live-summary?userId=...` | `ass/infrastructure/railway_analytics_service.dart` |

Las preferencias también usan `GET /user-settings?userId=...` y `PUT /user-settings` con `userId` en el body mediante el adaptador de PM. La recuperación de contraseña solo valida datos localmente: no consume endpoints de recuperación ni cambia una contraseña en Railway.

El cliente envía JSON y añade `Authorization: Bearer <access_token>` desde SharedPreferences cuando existe un token. Las llamadas de autenticación desactivan ese encabezado. El transporte establece un timeout de 20 segundos al enviar la solicitud y convierte respuestas fuera de 2xx en `RailwayApiException`.

Para diagnosticar errores, identifica ruta, método y estado HTTP sin registrar contraseñas o tokens. Si Railway falla, los datos guardados dependen del flujo local correspondiente; un Sign In nuevo sigue requiriendo el servidor.

## 7. Feriados públicos de Nager.Date

`lib/gro/infrastructure/public_holiday_external_service.dart` implementa `PublicHolidayCatalog` mediante HTTP público sin API key. La consulta predeterminada es:

```text
GET https://date.nager.at/api/v3/PublicHolidays/2026/PE
```

El método acepta `year` y `countryCode`; normaliza el país con `trim().toUpperCase()`. El JSON debe ser una lista con `date`, `localName` y `name` válidos. La comparación usa año, mes y día, sin depender de la hora.

### Caché y fallos de red

1. Busca el catálogo en memoria. Si existe, devuelve esa lista sin HTTP.
2. En una consulta nueva intenta descargarlo con timeout de 10 segundos.
3. Ante 2xx y contenido válido, guarda el catálogo en memoria y el JSON en SharedPreferences, con clave `gro_public_holidays_2026_PE` para los valores predeterminados.
4. Ante timeout, fallo de red, respuesta no exitosa o JSON inválido, intenta leer el JSON persistido.
5. Sin caché utilizable devuelve una lista vacía; la UI no distingue entre calendario vacío y consulta fallida.

No hay TTL ni actualización periódica. El controlador GRO reutiliza la carga durante su vida y llama al catálogo con los valores predeterminados 2026/PE: seleccionar otro año no cambia automáticamente la consulta.

### Comprobación

- Con red, abre Governance y los hitos. Una fecha como `2026-12-25` debe identificarse como Navidad.
- Cierra completamente la app, desconecta la red y vuelve a entrar con el perfil local. Repite para comprobar SharedPreferences; desconectar sin reiniciar solo comprueba memoria.
- Sin datos previos ni red, la lista será vacía. Eso no confirma que una fecha esté libre de feriados.
- Los hitos existentes muestran un indicador. Crear una iniciativa con gate feriado o guardar un nuevo hito en feriado queda bloqueado cuando el catálogo permite detectarlo.

Prueba aislada con respuestas HTTP simuladas:

```powershell
flutter test test/public_holiday_test.dart
```

## 8. Probar autenticación biométrica en Android

### Preparar la huella virtual

1. Inicia un AVD con sensor de huella y una imagen Android compatible con el proyecto.
2. En los ajustes de seguridad de Android, configura PIN, patrón o contraseña de bloqueo.
3. Registra una huella. Cuando Android pida tocar el sensor, abre **More (...) > Extended controls > Fingerprint** del emulador, elige una huella, por ejemplo Finger 1, y pulsa **Touch Sensor** las veces necesarias. Algunas opciones requieren abrir el emulador en una ventana separada.
4. Ejecuta `flutter run -d <ID_ANDROID>` y completa una vez Sign In o Sign Up con red para guardar un perfil local.
5. Cierra sesión desde Perfil para volver a Sign In sin borrar el perfil guardado.

### Casos de prueba

- Pulsa el acceso biométrico en Sign In y envía **Touch Sensor** con la huella registrada: debe abrir la navegación del perfil guardado.
- Cancela el diálogo: debe permanecer en Sign In y permitir otro intento.
- Usa una huella no registrada: Android debe rechazarla sin abrir sesión por ese intento.
- Prueba sin perfil local: debe informar que no hay un perfil guardado disponible.
- Comprueba el respaldo por PIN cuando el sistema lo ofrezca. `LocalAuthBiometricAuthenticator` configura `biometricOnly: false`, por lo que la credencial del dispositivo también es válida.

`MainActivity` extiende `FlutterFragmentActivity` y el manifest declara `USE_BIOMETRIC`. No es un permiso runtime de cámara ni se resuelve con un interruptor de permisos biométricos de la app. El acceso local no crea ni renueva tokens de Railway; después de cerrar sesión las operaciones remotas pueden requerir credenciales nuevamente.

Registra versión Android, AVD, método y resultado. Referencia: [controles extendidos oficiales del emulador Android](https://developer.android.com/studio/run/emulator-extended-controls).
