import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mdeps_flutter/core/ui/widgets/empty_state_view.dart';
import 'package:mdeps_flutter/core/ui/widgets/section_header.dart';

void main() {
  group('EmptyStateView', () {
    testWidgets('displays title and description', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmptyStateView(
              title: 'No hay proyectos',
              description: 'Crea tu primer proyecto.',
            ),
          ),
        ),
      );

      expect(find.text('No hay proyectos'), findsOneWidget);
      expect(find.text('Crea tu primer proyecto.'), findsOneWidget);
      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    });

    testWidgets('displays optional action', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmptyStateView(
              title: 'Sin resultados',
              action: ElevatedButton(
                onPressed: () {},
                child: const Text('Reintentar'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Reintentar'), findsOneWidget);
    });
  });

  group('SectionHeader', () {
    testWidgets('displays title and subtitle', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SectionHeader(
              title: 'Mis proyectos',
              subtitle: 'Consulta tus iniciativas',
            ),
          ),
        ),
      );

      expect(find.text('Mis proyectos'), findsOneWidget);
      expect(find.text('Consulta tus iniciativas'), findsOneWidget);
    });

    testWidgets('displays trailing widget', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SectionHeader(title: 'Proyectos', trailing: Icon(Icons.add)),
          ),
        ),
      );

      expect(find.byIcon(Icons.add), findsOneWidget);
    });
  });
}
