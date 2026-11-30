# Vantage PMO — Flutter

Aplicación de gestión de portafolios y proyectos desarrollada con Flutter. Reúne autenticación, perfil, iniciativas, tareas Kanban, riesgos, hitos y analítica, con traducciones al español e inglés y tema Dark Studio.

Los proyectos, tareas, riesgos e hitos usan SQLite local por usuario. Los adaptadores HTTP integran Railway y el catálogo público de feriados Nager.Date. El guardado local permite trabajar ante fallos de red; no existe una cola que reenvíe automáticamente las operaciones pendientes.

## Bounded contexts

| Directorio | Responsabilidad |
| --- | --- |
| `lib/iam/` | Identity and Access Management: Sign In, Sign Up, recuperación, sesión y acceso biométrico local. |
| `lib/pm/` | Profile Management: identidad, avatar, idioma y preferencias operativas. |
| `lib/pto/` | Proyectos y tareas: iniciativas, Kanban, evidencia fotográfica y reportes de proyecto. |
| `lib/gro/` | Gobernanza: riesgos, hitos, políticas y validación de feriados. |
| `lib/ass/` | Analítica, gráficos y exportación de reportes del portafolio. |
| `lib/core/` | Composición de servicios, cliente HTTP, navegación, tema, localización y UI compartida. |

`core` es soporte transversal para los cinco contextos de negocio. Los archivos históricos `in_memory_*.dart` contienen implementaciones persistentes; su nombre no implica almacenamiento exclusivamente en memoria.

## Ejecución rápida

Desde la raíz del repositorio, con Flutter disponible en `PATH`:

```powershell
flutter pub get
flutter devices
flutter run -d windows
# Alternativa: flutter run -d <ID_ANDROID>
```

Consulta [SETUP_GUIDE.md](SETUP_GUIDE.md) para preparar Windows, Android, permisos y servicios. La presencia de `web/` no garantiza soporte Web: el arranque y otras rutas todavía usan APIs nativas.

## Verificación local

```powershell
dart analyze
flutter test
```

La suite cubre IAM, repositorios SQLite, transporte HTTP simulado, feriados y widgets. No demuestra disponibilidad del backend de producción ni sustituye las pruebas manuales en dispositivos.
