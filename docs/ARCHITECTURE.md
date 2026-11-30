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
