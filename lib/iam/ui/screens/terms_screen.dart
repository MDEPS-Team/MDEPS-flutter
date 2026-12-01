import 'package:flutter/material.dart';
import 'package:mdeps_flutter/core/l10n/l10n.dart';
import 'package:mdeps_flutter/core/theme/vx_colors.dart';

/// Label of the buttons that open [TermsScreen].
String termsLinkLabel(BuildContext context) => context.languageCode == 'es'
    ? 'Leer Términos y Condiciones'
    : 'Read Terms and Conditions';

/// Title of the terms and privacy policy in the active language.
String termsTitle(BuildContext context) => context.languageCode == 'es'
    ? 'Términos y Condiciones y Política de Privacidad'
    : 'Terms of Service and Privacy Policy';

Future<void> openTerms(BuildContext context) => Navigator.of(context).push<void>(
  MaterialPageRoute(fullscreenDialog: true, builder: (_) => const TermsScreen()),
);

/// Modal shown during sign-up. Returns true only if the user accepts.
Future<bool> askTermsAcceptance(BuildContext context) async {
  final accepted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const TermsAcceptanceDialog(),
  );
  return accepted ?? false;
}

/// Articles of the terms with the accept / reject actions.
class TermsAcceptanceDialog extends StatelessWidget {
  const TermsAcceptanceDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.vx;
    final es = context.languageCode == 'es';
    return Dialog(
      backgroundColor: p.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                termsTitle(context),
                style: TextStyle(color: p.ink, fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                es
                    ? 'Lee los artículos. Para crear tu cuenta debes aceptarlos.'
                    : 'Read the articles. You must accept them to create your account.',
                style: TextStyle(color: p.muted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: p.line),
              const Flexible(
                child: Scrollbar(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: _TermsArticles(),
                  ),
                ),
              ),
              Divider(height: 1, color: p.line),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.ink,
                  foregroundColor: p.surface,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(es ? 'Acepto los Términos' : 'I accept the Terms'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  es ? 'No acepto' : 'I do not accept',
                  style: TextStyle(color: p.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TermsArticles extends StatelessWidget {
  const _TermsArticles();

  @override
  Widget build(BuildContext context) {
    final p = context.vx;
    final es = context.languageCode == 'es';
    final sections = es ? _sectionsEs : _sectionsEn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          es ? 'Última actualización: 30 de noviembre de 2026' : 'Last updated: November 30, 2026',
          style: TextStyle(color: p.muted, fontSize: 12),
        ),
        for (final (heading, body) in sections) ...[
          const SizedBox(height: 16),
          Text(
            heading,
            style: TextStyle(color: p.ink, fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(body, style: TextStyle(color: p.ink, fontSize: 14, height: 1.45)),
        ],
      ],
    );
  }
}

/// Terms of Service and Privacy Policy, reachable from sign-up and profile.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.vx;
    final es = context.languageCode == 'es';
    return Scaffold(
      backgroundColor: p.surface,
      appBar: AppBar(
        backgroundColor: p.surface,
        foregroundColor: p.ink,
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: es ? 'Cerrar' : 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          termsTitle(context),
          maxLines: 2,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: _TermsArticles(),
      ),
    );
  }
}

const _sectionsEs = <(String, String)>[
  ('Artículo 1. Objeto', 'Vantage PMO es una aplicación desarrollada por el equipo MDEPS como trabajo académico de la UPC para gestionar proyectos, tareas, riesgos, hitos e indicadores.'),
  ('Artículo 2. Aceptación', 'Al crear una cuenta declaras haber leído y aceptado estos términos y la política de privacidad.'),
  ('Artículo 3. Cuenta', 'Debes registrar datos veraces, proteger tus credenciales y usar el rol que te corresponde (líder de proyecto o dueño de empresa).'),
  ('Artículo 4. Uso permitido', 'Solo para fines profesionales o académicos lícitos. No cargues información sin autorización de su titular ni intentes acceder a datos ajenos.'),
  ('Artículo 5. Datos que tratamos', 'Nombre, correo y usuario, fecha de nacimiento, rol, datos de perfil y la información de proyectos que registres. La contraseña se almacena en el servidor de forma cifrada (hash).'),
  ('Artículo 6. Finalidad', 'Crear y autenticar tu cuenta y prestar las funciones de la aplicación. No vendemos tus datos ni los usamos para publicidad.'),
  ('Artículo 7. Protección de datos', 'El tratamiento se rige por la Ley N.° 29733, Ley de Protección de Datos Personales, y su reglamento (D.S. 016-2024-JUS). Puedes solicitar el acceso, rectificación, cancelación u oposición sobre tus datos escribiendo a u202211881@upc.edu.pe.'),
  ('Artículo 8. Almacenamiento', 'La información se guarda en tu dispositivo y en servidores de un proveedor de nube (Railway), que pueden estar fuera del Perú. Las fotos de evidencia se guardan en tu dispositivo.'),
  ('Artículo 9. Servicios externos', 'La aplicación consulta los feriados del Perú en el servicio público Nager.Date. Solo envía el año y el código de país; como en toda conexión a internet, el proveedor recibe tu dirección IP.'),
  ('Artículo 10. Permisos del dispositivo', 'La cámara se usa para tomar evidencias. La biometría es opcional y la gestiona el sistema operativo: la app no recibe ni almacena tu huella. En el dispositivo se guarda lo necesario para mantener tu sesión.'),
  ('Artículo 11. Disponibilidad y responsabilidad', 'Es una versión académica, sin garantía de disponibilidad. No la uses como único registro de información crítica.'),
  ('Artículo 12. Cambios y contacto', 'Los cambios a estos términos se publicarán en la aplicación. Para consultas escribe a u202211881@upc.edu.pe.'),
];

const _sectionsEn = <(String, String)>[
  ('Article 1. Purpose', 'Vantage PMO is an application built by the MDEPS team as an academic project at UPC to manage projects, tasks, risks, milestones and indicators.'),
  ('Article 2. Acceptance', 'By creating an account you confirm that you have read and accepted these terms and the privacy policy.'),
  ('Article 3. Account', 'You must register truthful data, protect your credentials and use the role that applies to you (project leader or enterprise owner).'),
  ('Article 4. Permitted use', 'Lawful professional or academic purposes only. Do not upload information without its owner\'s authorization or try to access other people\'s data.'),
  ('Article 5. Data we process', 'Name, email and username, date of birth, role, profile data and the project information you record. Your password is stored on the server as a hash.'),
  ('Article 6. Why we process it', 'To create and authenticate your account and provide the features of the application. We do not sell your data or use it for advertising.'),
  ('Article 7. Data protection', 'Processing is governed by Peru\'s Law No. 29733 on Personal Data Protection and its regulation (D.S. 016-2024-JUS). You may request access, rectification, cancellation or objection by writing to u202211881@upc.edu.pe.'),
  ('Article 8. Storage', 'Information is stored on your device and on a cloud provider\'s servers (Railway), which may be outside Peru. Evidence photos are stored on your device.'),
  ('Article 9. External services', 'The application queries Peru\'s public holidays from the Nager.Date public service. It only sends the year and country code; as with any internet connection, the provider receives your IP address.'),
  ('Article 10. Device permissions', 'The camera is used to capture evidence. Biometrics are optional and handled by the operating system: the app never receives or stores your fingerprint. What is needed to keep you signed in is stored on the device.'),
  ('Article 11. Availability and liability', 'This is an academic version with no availability guarantee. Do not use it as the only record of critical information.'),
  ('Article 12. Changes and contact', 'Changes to these terms will be published in the application. For questions write to u202211881@upc.edu.pe.'),
];
