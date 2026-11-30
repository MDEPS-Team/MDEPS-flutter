import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mdeps_flutter/ass/application/analytics_controller.dart';
import 'package:mdeps_flutter/gro/domain/gro_models.dart';
import 'package:mdeps_flutter/pto/domain/pto_models.dart';

void main() {
  group('Analytics portfolio percentages', () {
    test(
      'combines task and milestone completion, keeping health in whole percent',
      () {
        final controller = _analytics(
          projects: [
            _project(1, ProjectStatus.inProgress),
            _project(2, ProjectStatus.atRisk),
            _project(3, ProjectStatus.completed),
          ],
          tasks: [
            _task(1, completed: true),
            _task(2, completed: true),
            _task(3, completed: true),
            _task(4, completed: false),
            _task(5, projectId: 999, completed: false),
          ],
          milestones: [
            _milestone(1, reached: true),
            _milestone(2, projectId: 2, reached: false),
            _milestone(3, projectId: 3, reached: true),
            _milestone(4, projectId: 3, reached: false),
          ],
        );

        final summary = controller.state;

        expect(summary.totalProjects, 3);
        expect(summary.completedTasks, 3);
        expect(summary.openTasks, 1);
        expect(summary.operativeEfficiency, 75);
        expect(summary.globalProgress, 0.625);
        expect(summary.projectsOnTrack, 1);
        expect(summary.portfolioHealthPercent, 33);
        expect(summary.schedulePerformanceIndex, closeTo(1, 0.000001));
        expect(summary.costPerformanceIndex, closeTo(0.995, 0.000001));
      },
    );

    test('uses the milestone completion rate when no tasks exist', () {
      final controller = _analytics(
        projects: [_project(1, ProjectStatus.inProgress)],
        milestones: [
          _milestone(1, reached: true),
          _milestone(2, reached: false),
          _milestone(3, reached: false),
        ],
      );

      final summary = controller.state;

      expect(summary.operativeEfficiency, 0);
      expect(summary.globalProgress, closeTo(0.333333, 0.000001));
      expect(summary.schedulePerformanceIndex, closeTo(0.94, 0.000001));
    });

    test('reports full task progress and a percentage-point trend without milestones', () {
      final controller = _analytics(
        projects: [_project(1, ProjectStatus.inProgress)],
        tasks: [_task(1, completed: true), _task(2, completed: true)],
      );

      final summary = controller.state;

      expect(summary.operativeEfficiency, 100);
      expect(summary.globalProgress, 1);
      expect(summary.efficiencyTrend, [0.2, 0.4, 0.6, 0.8, 1]);
      expect(summary.efficiencyDeltaPercent, 80);
      expect(summary.portfolioHealthPercent, 100);
      expect(summary.schedulePerformanceIndex, closeTo(1.05, 0.000001));
      expect(summary.costPerformanceIndex, closeTo(1.04, 0.000001));
    });

    test(
      'caps capacity at 100 percent and flags overload for the tagged domain',
      () {
        final controller = _analytics(
          projects: [
            _project(1, ProjectStatus.inProgress, description: '[domains=api]'),
          ],
          tasks: [
            _task(1, completed: false),
            _task(2, completed: false),
            _task(3, completed: false),
            _task(4, completed: false),
          ],
        );

        final summary = controller.state;
        final rows = {
          for (final row in summary.capacityRows) row.labelKey: row,
        };

        expect(rows['ass_capacity_api']?.loadPercent, 100);
        expect(rows['ass_capacity_api']?.overload, isTrue);
        expect(rows['ass_capacity_backend']?.loadPercent, 0);
        expect(rows['ass_capacity_backend']?.overload, isFalse);
        expect(summary.operativeEfficiency, 0);
      },
    );
  });
  group('Empty portfolio metrics', () {
    test('returns finite zero percentages for progress, delivery, health and capacity', () {
      final controller = _analytics();

      final summary = controller.state;

      expect(summary.totalProjects, 0);
      expect(summary.openTasks, 0);
      expect(summary.completedTasks, 0);
      expect(summary.globalProgress, 0);
      expect(summary.operativeEfficiency, 0);
      expect(summary.efficiencyDeltaPercent, 0);
      expect(summary.efficiencyTrend, [0, 0, 0, 0, 0]);
      expect(summary.portfolioHealthPercent, 0);
      expect(summary.capacityRows, hasLength(4));
      expect(summary.capacityRows.map((row) => row.loadPercent), [0, 0, 0, 0]);
      expect(summary.capacityRows.any((row) => row.overload), isFalse);
      expect(summary.topRiskInsight, isNull);
    });

    test(
      'preserves the existing budget floors and finite performance indices',
      () {
        final controller = _analytics();

        final summary = controller.state;

        expect(summary.schedulePerformanceIndex, 0.85);
        expect(summary.costPerformanceIndex, 0.86);
        expect(summary.budgetTotalUsd, 80000);
        expect(summary.budgetCommittedPercent, 55);
        expect(summary.budgetSlices.map((slice) => slice.percent), [
          0,
          0,
          0,
          100,
        ]);
      },
    );
  });
}

AnalyticsController _analytics({
  List<Project> projects = const [],
  List<Task> tasks = const [],
  List<Milestone> milestones = const [],
}) {
  final projectRepository = _Projects(projects, tasks);
  final riskRepository = _Risks();
  final milestoneRepository = _Milestones(milestones);
  final controller = AnalyticsController(
    projectRepository: projectRepository,
    riskRepository: riskRepository,
    milestoneRepository: milestoneRepository,
  );
  addTearDown(projectRepository.dispose);
  addTearDown(riskRepository.dispose);
  addTearDown(milestoneRepository.dispose);
  addTearDown(controller.dispose);
  return controller;
}

Project _project(int id, ProjectStatus status, {String description = ''}) =>
    Project(
      id: id,
      name: 'Project $id',
      description: description,
      status: status,
    );

Task _task(int id, {int projectId = 1, required bool completed}) => Task(
  id: id,
  projectId: projectId,
  title: 'Task $id',
  isCompleted: completed,
);

Milestone _milestone(int id, {int projectId = 1, required bool reached}) =>
    Milestone(
      id: id,
      projectId: projectId,
      title: 'Gate $id',
      targetDate: DateTime.utc(2020, 1, 1),
      isReached: reached,
    );

class _Projects extends Fake with ChangeNotifier implements ProjectRepository {
  _Projects(this.projects, this.tasks);

  @override
  final List<Project> projects;

  @override
  final List<Task> tasks;
}

class _Risks extends Fake with ChangeNotifier implements RiskRepository {
  @override
  List<Risk> get risks => const [];
}

class _Milestones extends Fake
    with ChangeNotifier
    implements MilestoneRepository {
  _Milestones(this.milestones);

  @override
  final List<Milestone> milestones;
}
