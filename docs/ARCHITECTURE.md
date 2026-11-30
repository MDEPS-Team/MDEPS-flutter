# Arquitectura de Vantage PMO

## Organización por bounded contexts

El código agrupa cinco capacidades de negocio y un núcleo transversal. Los nombres abreviados corresponden a los directorios existentes.

| Directorio | Alcance | Puntos de entrada |
| --- | --- | --- |
| `lib/iam/` | Identidad, registro, login, recuperación con validación local, sesión y biometría local. | `IamController`, `RegistrationController`, `RemoteAuthRepository`, `LocalAuthBiometricAuthenticator`. |
| `lib/pm/` | Perfil, avatar, idioma y preferencias operativas. | `ProfileController`, `InMemoryProfileRepository`, `RailwayProfileService`, `RailwayUserSettingsService`. |
| `lib/pto/` | Proyectos, iniciativas, tareas, Kanban y evidencia. | `PtoController`, `KanbanController`, `SqliteProjectRepository`, `RailwayPtoService`. |
| `lib/gro/` | Riesgos, hitos, políticas y feriados. | `GroController`, `GovernanceHubController`, `SqliteRiskRepository`, `SqliteMilestoneRepository`, `PublicHolidayExternalService`. |
| `lib/ass/` | Métricas, gráficos y reportes del portafolio. | `AnalyticsController`, `RailwayAnalyticsService`, `PortfolioReportExporter`. |
| `lib/core/` | Composición, HTTP, navegación, tema, localización y UI compartida. | `AppServices`, `AppScope`, `RailwayApiClient`, `AppSettings`. |

### Capas existentes

- `domain/`: modelos, enums, contratos y políticas de negocio.
- `application/`: controladores, estado derivado, casos de uso y exportadores.
- `data/`: repositorios concretos y persistencia local.
- `infrastructure/`: adaptadores HTTP y servicios externos.
- `ui/`: pantallas y widgets. GRO también usa `presentation/widgets/` para el indicador de feriados.

No todos los contextos necesitan todas las carpetas. Los archivos `in_memory_auth_repository.dart`, `in_memory_profile_repository.dart`, `in_memory_project_repository.dart` e `in_memory_gro_repositories.dart` conservan nombres históricos, aunque contienen acceso remoto, SharedPreferences o SQLite.

## Composición y dependencias

`lib/main.dart` inicializa Flutter y SQLite de escritorio antes de crear `VantagePmoApp`. `lib/core/app_scope.dart` construye repositorios y controladores, permite inyectar dependencias de pruebas y los expone mediante `AppScope`.

```text
main.dart -> VantagePmoApp -> AppServices / AppScope
                                |
Pantallas -> controladores -> contratos y repositorios
                                |                 |
                         almacenamiento local   adaptadores HTTP
                                                   |
                                           Railway / Nager.Date
```

PM y ASS derivan métricas de proyectos, tareas, riesgos e hitos. GRO usa los proyectos para asociar riesgos y PTO recibe repositorios de GRO para coordinar datos de una iniciativa. Estas dependencias se conectan explícitamente en `AppServices`; no son microservicios dentro de Flutter.

Al activar un usuario se inicializan ajustes, preferencias, proyectos, riesgos, hitos, perfil remoto y resumen analítico. Las bases locales cambian con el usuario; algunas preferencias y el catálogo de feriados usan claves globales de SharedPreferences y no tienen el mismo aislamiento.

## Persistencia offline-first y sincronización con Railway

### Almacenamiento

| Datos | Mecanismo |
| --- | --- |
| Proyectos y tareas | `PtoDatabase`, archivo `pto_database.db`, identificadores locales y `remote_id`. |
| Riesgos e hitos | `GroDatabase`, archivo `gro_database.db`; riesgos con `remote_id`, hitos locales. |
| Tokens, identidad, avatar y preferencias | SharedPreferences; guardar la referencia al avatar no sube la imagen al backend. |
| Feriados | Caché de memoria y JSON en SharedPreferences por año/país. |
| Evidencia fotográfica | Referencia local asociada a una tarea; no hay carga de imágenes a Railway en este flujo. |

Las bases se crean bajo el directorio de bases de datos, dentro de `mdeps/<usuario_sanitizado>/`. `AppServices` habilita datos demo por defecto con `seedDemoData: true`; ver registros iniciales no certifica una descarga del servidor.

### Lectura al activar el usuario

```text
Usuario autenticado o restaurado
  -> abrir SQLite del usuario
  -> cargar filas locales en los repositorios
  -> intentar GET de proyectos/tareas y luego riesgos
       -> éxito: insertar/actualizar filas por remote_id y recargar
       -> fallo: conservar los datos locales
  -> cargar hitos locales, perfil/preferencias y resumen analítico
```

Los proyectos también pueden coincidir por nombre normalizado al importar. Las tareas se asocian al proyecto por nombre y los riesgos usan el nombre como `segment`. Los identificadores local y remoto no son intercambiables. El refresco inserta o actualiza, pero no elimina automáticamente filas locales ausentes de la respuesta.

### Escritura de proyectos, tareas y riesgos

```text
Acción -> controlador -> insertar/actualizar SQLite
                           |
                           +-> intentar POST/PUT en Railway
                                -> éxito: guardar remote_id si se creó
                                -> fallo: conservar cambio local
                           |
                           +-> recargar listas y notificar a la UI
```

La eliminación intenta primero DELETE remoto si conoce `remote_id` y después borra localmente incluso si falla la red. Los hitos no tienen un adaptador remoto equivalente. ASS combina cálculos locales con un resumen remoto cuando está disponible.

### Límites del respaldo remoto

No existe outbox, cola persistente de reintentos, sincronizador en segundo plano, resolución de conflictos ni tombstones de borrado. Recuperar la conexión o llamar a `syncFromRemote()` no garantiza subir cambios pendientes: ese método descarga datos. Una edición posterior puede intentar crear un registro que aún no tenga `remote_id`.

Una descarga puede sobrescribir ediciones locales; un borrado cuyo DELETE falló puede reaparecer. La caché permite continuidad local, pero no garantiza un respaldo completo ni convergencia entre dispositivos. Verifica local y remoto por separado en QA.

Los tokens están en SharedPreferences y restaurar la sesión no valida su vigencia con el servidor. La biometría desbloquea el perfil local; no renueva credenciales remotas.

La recuperación de contraseña es un flujo de UI con validaciones locales de correo, formato de código y política de contraseña. El repositorio no envía correos, no verifica un código con Railway ni cambia la contraseña remota.

## Flutter Web y soporte condicional por plataforma

### Estado actual

No existe `database_initializer.dart`. La inicialización vive en `lib/main.dart`: importa `dart:io`, evalúa `Platform.isWindows`, `Platform.isLinux` y `Platform.isMacOS`, ejecuta `sqfliteFfiInit()` y asigna `databaseFactoryFfi`. Android usa el plugin nativo de `sqflite`.

Ese acceso a `Platform` no está protegido por `kIsWeb`. Los repositorios PTO/GRO crean directorios con `dart:io`; avatar, evidencia y exportación de proyectos también acceden a archivos nativos. Tener `web/` no significa que estos flujos funcionen en navegador.

El uso actual de `kIsWeb` en `password_recovery_screen.dart` se limita a una decisión de UI; no inicializa una base Web ni adapta los demás módulos.

### Papel de database_initializer.dart y kIsWeb en una adaptación futura

Para habilitar Web se necesitaría extraer la inicialización a una fachada como `lib/core/infrastructure/database_initializer.dart` y seleccionar implementaciones mediante imports o exports condicionales. Esa ruta es una propuesta, no un archivo ya entregado.

```text
main -> initializeDatabase() [fachada propuesta]
           -> implementación IO: sqflite nativo o FFI de escritorio
           -> implementación Web: persistencia compatible con navegador
```

`kIsWeb`, de `package:flutter/foundation.dart`, permite evitar `Platform.*` en Web, ocultar biometría no soportada o presentar alternativas de exportación. No convierte `File`, FFI ni plugins nativos en APIs compatibles; las dependencias y accesos nativos también requieren separación condicional.

Antes de anunciar soporte Web, se debe implementar almacenamiento para navegador, adaptar archivos/avatares/evidencias/exportación, revisar plugins y comprobar CORS para Railway y Nager.Date desde el origen de Hosting. Esta documentación no incorpora esas implementaciones.

Referencia: [Flutter Web FAQ: dart:io, Platform e imports condicionales](https://docs.flutter.dev/platform-integration/web/faq).
