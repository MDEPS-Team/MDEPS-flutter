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
