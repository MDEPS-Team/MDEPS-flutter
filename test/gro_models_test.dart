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
  group('Milestone.isOverdueAt', () {
    final reference = DateTime.utc(2026, 7, 15, 12);

    for (final (label, target, reached, overdue) in [
      (
        'an unreached milestone yesterday',
        DateTime.utc(2026, 7, 14, 23, 59),
        false,
        true,
      ),
      (
        'an unreached milestone later today',
        DateTime.utc(2026, 7, 15, 13),
        false,
        false,
      ),
      (
        'an unreached milestone exactly at its deadline',
        reference,
        false,
        false,
      ),
      (
        'an unreached milestone earlier today',
        DateTime.utc(2026, 7, 15, 11),
        false,
        true,
      ),
      (
        'an unreached milestone scheduled for tomorrow',
        DateTime.utc(2026, 7, 16),
        false,
        false,
      ),
      (
        'a reached milestone with a past deadline',
        DateTime.utc(2026, 7, 1),
        true,
        false,
      ),
    ]) {
      test('evaluates $label', () {
        final milestone = Milestone(
          id: 1,
          projectId: 3,
          title: 'Architecture gate',
          targetDate: target,
          isReached: reached,
        );

        final isOverdue = milestone.isOverdueAt(reference);

        expect(isOverdue, overdue);
      });
    }
  });
}
