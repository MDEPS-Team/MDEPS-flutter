# Checklist manual de QA

## Preparación y registro

Ejecutar en Android y Windows con cuentas de pruebas y datos identificables, por ejemplo `QA-<fecha>-<caso>`. Registrar commit, plataforma, versión del sistema, conectividad, resultado y evidencia sin credenciales.

Cada casilla inicia pendiente y solo se marca tras comprobar el resultado. Usar estados PASS, FAIL, BLOCKED o N/A. Este documento define pruebas; no declara que se hayan ejecutado.

| ID | Plataforma / build | Estado | Resultado observado / evidencia |
| --- | --- | --- | --- |
| Completar por caso | Pendiente | Pendiente | Captura o pasos del fallo sin credenciales. |

Para probar offline, autenticar primero y cargar datos con red. Cerrar completamente la app antes de comprobar persistencia; navegar no prueba recarga desde disco.

## Sign In y sesión

- [ ] **AUTH-01 — Credenciales válidas.** Ingresar username y contraseña correctos. Esperado: dashboard del usuario y fin del indicador de carga.
- [ ] **AUTH-02 — Credenciales inválidas.** Usar contraseña incorrecta. Esperado: error y permanencia en Sign In, sin sesión nueva.
- [ ] **AUTH-03 — Campos vacíos.** Enviar username o contraseña vacíos. Esperado: impedir acceso y permitir corregir.
- [ ] **AUTH-04 — Sin red.** Intentar login nuevo sin conexión. Esperado: error comprensible, sin carga indefinida.
- [ ] **AUTH-05 — Restauración.** Iniciar sesión, cerrar completamente y abrir. Esperado: restaurar la sesión persistida. Revisar aparte si el servidor acepta el token; restaurar no valida su vigencia.
- [ ] **AUTH-06 — Logout.** Cerrar sesión en Perfil y reiniciar. Esperado: Sign In, sin restauración automática de la sesión cerrada.
- [ ] **AUTH-07 — Biometría Android.** Seguir [SETUP_GUIDE.md, sección 8](../SETUP_GUIDE.md#8-probar-autenticación-biométrica-en-android). Esperado: huella válida o credencial permitida abre el perfil local; cancelar o no tener perfil no abre sesión. Comprobar operaciones remotas aparte.
- [ ] **AUTH-08 — Correo como identificador.** Probar el correo de la cuenta guardada. Esperado: resolver el username persistido. En instalación nueva, registrar el límite de usar la parte anterior a `@`; no asumir login universal por correo.
- [ ] **AUTH-09 — Recuperación (BLOCKED para cambio remoto).** Recorrer correo, código y nueva contraseña. Esperado actual: validaciones locales y navegación; no se envía correo ni se verifica código o actualiza contraseña en Railway. No marcar un cambio remoto como PASS por llegar a la pantalla final.

## Sign Up

- [ ] **REG-01 — Registro válido.** Completar datos personales, contacto, profesión y rol con correo único; aceptar términos. Esperado: crear cuenta y poder acceder con las credenciales resultantes.
- [ ] **REG-02 — Datos obligatorios.** Avanzar con campos requeridos vacíos en cada paso. Esperado: errores visibles sin perder los datos anteriores.
- [ ] **REG-03 — Correo inválido.** Usar formato inválido. Esperado: impedir avanzar hasta corregirlo.
- [ ] **REG-04 — Contraseña.** Probar menos de ocho caracteres, contraseña débil y confirmación distinta. Esperado: rechazo según `PasswordPolicy`; la longitud mínima por sí sola no garantiza aceptación.
- [ ] **REG-05 — Términos.** No aceptarlos e intentar avanzar. Esperado: validación. Abrir términos y volver debe mantener el borrador.
- [ ] **REG-06 — Duplicado o fallo de red.** Registrar cuenta existente o desconectar. Esperado: error visible, sin éxito falso y con opción de corregir/reintentar.
- [ ] **REG-07 — Roles.** Probar Project Leader y Enterprise Owner. Esperado: conservar el rol en la identidad, sin asumir permisos remotos adicionales.

## Perfil

- [ ] **PM-01 — Identidad.** Abrir Perfil. Esperado: nombre, correo y rol del usuario activo, sin identidad de otra cuenta.
- [ ] **PM-02 — Correo.** Editar correo válido y guardar. Esperado: persistencia local tras reiniciar; revisar respuesta de `/profiles` por separado.
- [ ] **PM-03 — Avatar.** Elegir imagen y cancelar una segunda selección. Esperado: conservar la primera al cancelar y reiniciar; la referencia es local.
- [ ] **PM-04 — Preferencias.** Cambiar idioma, zona horaria, metodología y resumen. Esperado: aplicar y conservar selecciones; revisar `/user-settings` aparte.
- [ ] **PM-05 — Tema.** Alternar Dark Studio. Esperado: aplicar al resto de la app y conservarlo tras reiniciar.
- [ ] **PM-06 — Offline.** Cambiar una preferencia sin red y reiniciar. Esperado: conservarla localmente. Reconectar no demuestra que se haya enviado automáticamente.
- [ ] **PM-07 — Cambio de usuario.** Entrar con otra cuenta. Esperado: proyectos/riesgos separados por usuario. Registrar si preferencias o avatar se comparten: varias claves de SharedPreferences son globales.

## Proyectos y tareas Kanban

- [ ] **PTO-01 — Crear iniciativa.** Usar nombre único, descripción, estado y gate no feriado. Esperado: aparecer en la lista y abrir detalle con los datos elegidos.
- [ ] **PTO-02 — Validación y cancelar.** Crear sin nombre; después completar y descartar. Esperado: no guardar incompletos ni al cancelar.
- [ ] **PTO-03 — Persistencia.** Reiniciar tras crear. Esperado: encontrar la iniciativa en SQLite. Con red, verificar Railway aparte; verla localmente no demuestra respaldo remoto.
- [ ] **PTO-04 — Buscar y filtrar.** Buscar nombre QA y alternar estados. Esperado: lista consistente y estado vacío comprensible.
- [ ] **PTO-05 — Edición general de proyecto (BLOCKED en la UI actual).** Controlador y repositorio exponen `updateProject`, pero no hay formulario general en las pantallas inspeccionadas. No marcar PASS. Cuando exista, cambiar nombre, descripción y estado, guardar y verificar persistencia local/remota.
- [ ] **KB-01 — Crear tarea.** Elegir proyecto, título, responsable, prioridad, puntos y fecha. Esperado: tarjeta con esos datos en su columna correspondiente.
- [ ] **KB-02 — Validación.** Crear sin título o proyecto. Esperado: impedir guardado y permitir corregir.
- [ ] **KB-03 — Editar estado.** Mover por To Do, In Progress, Review y Done con los controles disponibles. Esperado: una sola tarjeta en la columna nueva y contadores actualizados; Done significa completada.
- [ ] **KB-04 — Deshacer.** Mover y usar Undo. Esperado: recuperar estado anterior y persistirlo al reiniciar.
- [ ] **KB-05 — Edición general de tarea (BLOCKED en la UI actual).** No hay formulario para reabrir título, descripción o responsable. Registrar la limitación; crear otra tarjeta no es editar. Cuando exista, cambiar campos y comprobar persistencia y sincronización.
- [ ] **KB-06 — Evidencia Android.** Capturar foto para una tarea desde el detalle de proyecto. Esperado: controlar permiso, mostrar miniatura y mantener referencia tras reiniciar. Rechazar permiso debe permitir volver sin cerrar la app.
- [ ] **KB-07 — Offline.** Con datos cargados, desconectar y crear o mover tarjetas. Esperado: conservar cambios localmente. Registrar al reactivar con red: no existe cola automática que garantice envío y una descarga puede sobrescribirlos.
- [ ] **KB-08 — Filtros.** Alternar proyecto y buscar título o responsable. Esperado: tarjetas y contadores coherentes con cada filtro.
- [ ] **PTO-06 — Borrado de datos QA.** Borrar tarjeta y confirmar borrado de iniciativa de pruebas. Esperado: actualizar listas y relaciones locales. Si falla DELETE remoto, registrar posible reaparición tras descargar.

Apoyo automatizado: `flutter test test/sqlite_repositories_test.dart test/railway_sync_test.dart`. Usa transporte simulado y no reemplaza las pruebas de UI.

## Gobernanza, riesgos y feriados

- [ ] **GRO-01 — Crear riesgo.** Agregar título y descripción en proyecto QA. Esperado: asociación correcta, severidad/estado visibles y persistencia al reiniciar.
- [ ] **GRO-02 — Matriz.** Abrir la pantalla de riesgos del proyecto. Esperado: lista de riesgos activos con severidad y estado coherentes; la pantalla actual no ofrece una matriz numérica editable de probabilidad por impacto ni filtros propios. Registrar BLOCKED si se exige ese comportamiento adicional.
- [ ] **GRO-03 — Resolver y deshacer.** Deslizar riesgo y usar Undo. Esperado: retirar/restaurar condición activa e indicadores. Repetir sin Undo y reiniciar para comprobar resolución.
- [ ] **GRO-04 — Separación.** Abrir riesgos de dos proyectos. Esperado: evitar asociaciones cruzadas y comprobar `segment` si se revisa Railway.
- [ ] **GRO-05 — Hito normal.** Programar título y fecha no feriada, por ejemplo `2026-12-10`. Esperado: guardar y mostrar en la línea de tiempo.
- [ ] **HOL-01 — Gate feriado.** Elegir `2026-12-25` al crear una iniciativa con catálogo cargado. Esperado: mostrar Navidad y bloquear hasta cambiar fecha.
- [ ] **HOL-02 — Nuevo hito feriado.** Seleccionar `2026-12-08` o `2026-12-25`. Esperado: nombre del feriado y Save deshabilitado; fecha no feriada y título válido permiten guardar.
- [ ] **HOL-03 — Hito existente.** Usar fixture local de hito ya guardado en feriado. Esperado: indicador con nombre. No crearlo mediante el formulario que debe bloquearlo.
- [ ] **HOL-04 — Caché persistente.** Cargar con red, cerrar completamente, desconectar y entrar con perfil local. Esperado: detectar mediante `gro_public_holidays_2026_PE`, no solo por memoria.
- [ ] **HOL-05 — Sin caché ni red.** Usar AVD de pruebas limpio sin conexión. Esperado actual: catálogo vacío; registrar que puede permitir fechas que normalmente se bloquearían.
- [ ] **HOL-06 — Otro año.** Elegir fecha fuera de 2026. Esperado actual: no asumir detección; GRO carga 2026/PE. Registrar BLOCKED si se exige validar otros años.
- [ ] **HOL-07 — Hora y parsing.** Ejecutar `flutter test test/public_holiday_test.dart`. Esperado: detectar feriados con distintas horas, validar caché con HTTP simulado y comprobar bloqueo del diálogo.

Consultar [arquitectura](ARCHITECTURE.md) para interpretar los límites offline y [configuración](../SETUP_GUIDE.md) para preparar feriados y biometría. Adjuntar los fallos encontrados antes de considerar una entrega aprobada.
