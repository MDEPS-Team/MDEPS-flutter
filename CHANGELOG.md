# Changelog

Resumen de capacidades presentes en el código. No implica creación de tag, publicación de APK ni despliegue Web.

## [1.0.0]

Versión de `pubspec.yaml`: `1.0.0+1`. Fecha de publicación no registrada en el repositorio.

### Funcionalidades

- **IAM:** registro por pasos y Sign In conectados a Railway, flujo de recuperación con validaciones locales, sesión persistente y acceso local mediante biometría o credencial del dispositivo.
- **Perfil:** identidad, correo, avatar local, idioma español/inglés, tema Dark Studio y preferencias operativas; adaptadores remotos de perfil y ajustes.
- **Proyectos y tareas:** creación de iniciativas, búsqueda y filtros, detalle de proyecto y Kanban con creación, movimiento, deshacer y eliminación de tareas.
- **Evidencia y reportes:** captura de evidencia asociada a tareas y generación/exportación PDF según capacidades de plataforma.
- **Gobernanza:** riesgos por proyecto, severidad y estado, resolución con deshacer, hitos, línea de tiempo y políticas.
- **Feriados:** Nager.Date Perú/2026, caché en memoria/SharedPreferences, indicadores y bloqueo de nuevos hitos/gates cuando se detecta feriado.
- **Analítica:** métricas y gráficos locales, resumen remoto de Railway y exportación de reportes.
- **Persistencia:** SQLite por usuario para proyectos, tareas, riesgos e hitos; escritura local e intentos de respaldo remoto para proyectos, tareas y riesgos.

### Documentación

- [README](README.md): descripción, contextos y requisitos de SDK.
- [Configuración](SETUP_GUIDE.md): entorno, endpoints, feriados y pruebas biométricas Android.
- [Arquitectura](docs/ARCHITECTURE.md): organización, almacenamiento, flujo remoto y condiciones para Web.
- [QA manual](docs/QA_CHECKLIST.md): autenticación, perfil, proyectos, Kanban, riesgos y feriados.
- [Compilación y despliegue](docs/DEPLOYMENT.md): APK Android y procedimiento condicionado de Firebase Hosting.

### Límites conocidos

- Sin cola persistente de reintentos ni resolución de conflictos: reconectar no garantiza subir cambios offline; una descarga puede sobrescribirlos o recuperar borrados no aplicados remotamente.
- Recuperación de contraseña sin integración remota: el flujo no envía correos, no comprueba códigos con el servidor ni cambia la contraseña real.
- Los hitos y archivos de evidencia/avatar no tienen un flujo equivalente de respaldo remoto completo.
- La UI no ofrece formularios de edición general de proyectos/tareas; permite acciones específicas como mover estados y adjuntar evidencia.
- GRO carga feriados de 2026/PE; sin caché ni red no garantiza detección y no consulta otros años automáticamente.
- Web requiere adaptar inicialización, APIs nativas y plugins. Firebase Hosting aún no está configurado.
- Android release conserva firma debug e identificador de ejemplo; requiere configuración adicional antes de distribución formal.
