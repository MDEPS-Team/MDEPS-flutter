import 'package:flutter_test/flutter_test.dart';
import 'package:mdeps_flutter/gro/domain/gro_models.dart';

void main() {
  group('Risk severity classification', () {
    for (final (severity, escalated) in [
      (RiskSeverity.low, false),
      (RiskSeverity.medium, false),
      (RiskSeverity.high, true),
      (RiskSeverity.critical, true),
    ]) {
      test('classifies a ${severity.name} risk for escalation', () {
        final risk = Risk(
          id: 2,
          projectId: 3,
          title: 'Backup restoration',
          description: 'Restoration exceeded the recovery time objective',
          severity: severity,
          status: RiskStatus.identified,
        );

        final needsEscalation = risk.isHighOrCritical;

        expect(needsEscalation, escalated);
        expect(risk.isActive, isTrue);
      });
    }

    test(
      'resolution deactivates a critical risk while retaining its severity',
      () {
        const risk = Risk(
          id: 2,
          projectId: 3,
          title: 'Backup restoration',
          description: '',
          severity: RiskSeverity.critical,
          status: RiskStatus.mitigating,
        );

        final resolved = risk.copyWith(status: RiskStatus.resolved);

        expect(resolved.isActive, isFalse);
        expect(resolved.isHighOrCritical, isTrue);
        expect(risk.isActive, isTrue);
      },
    );
  });
}
