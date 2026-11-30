import 'package:flutter_test/flutter_test.dart';
import 'package:mdeps_flutter/gro/data/in_memory_gro_repositories.dart';
import 'package:mdeps_flutter/gro/domain/gro_models.dart';
import 'package:mdeps_flutter/pto/data/in_memory_project_repository.dart';
import 'package:mdeps_flutter/pto/domain/pto_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('initial data is seeded for the authenticated user', () async {
    final ptoDatabase = PtoDatabase(inMemory: true);
    final groDatabase = GroDatabase(inMemory: true);
    final projects = SqliteProjectRepository(ptoDatabase);
    final risks = SqliteRiskRepository(groDatabase);
    final milestones = SqliteMilestoneRepository(groDatabase);
    await projects.initializeForUser('owner-1', 'Authenticated Owner');
    await risks.initializeForUser('owner-1');
    await milestones.initializeForUser('owner-1');

    expect(projects.projects, isNotEmpty);
    expect(
      projects.tasks.where((task) => task.assignee == 'Authenticated Owner'),
      isNotEmpty,
    );
    expect(
      projects.tasks.where(
        (task) => task.assignee?.contains('Alejandro') ?? false,
      ),
      isEmpty,
    );
    expect(risks.risks, isNotEmpty);
    expect(milestones.milestones, isNotEmpty);
    projects.dispose();
    risks.dispose();
    milestones.dispose();
    await ptoDatabase.close();
    await groDatabase.close();
  });

  test('projects and tasks persist in SQLite with cascade delete', () async {
    final database = PtoDatabase(inMemory: true);
    final repository = SqliteProjectRepository(database, seed: false);
    await repository.initializeForUser('user-1', 'Ana Rivas');

    final projectId = await repository.insertProject(
      const Project(
        id: 0,
        name: 'Local project',
        description: 'Offline-first',
        status: ProjectStatus.planning,
      ),
    );
    await repository.insertTask(
      Task(
        id: 0,
        projectId: projectId,
        title: 'Attach evidence',
        isCompleted: false,
        evidencePhotoPath: '/cache/evidence.jpg',
        assignee: 'Ana Rivas',
      ),
    );

    expect(repository.tasks.single.evidencePhotoPath, '/cache/evidence.jpg');
    expect(repository.tasks.single.assignee, 'Ana Rivas');

    await repository.deleteProject(projectId);
    expect(repository.projects, isEmpty);
    expect(repository.tasks, isEmpty);
    repository.dispose();
    await database.close();
  });

  test(
    'risks and milestones persist using the exact GRO repositories',
    () async {
      final database = GroDatabase(inMemory: true);
      final risks = SqliteRiskRepository(database, seed: false);
      final milestones = SqliteMilestoneRepository(database, seed: false);
      await risks.initializeForUser('user-2');
      await milestones.initializeForUser('user-2');

      await risks.insertRisk(
        const Risk(
          id: 0,
          projectId: 7,
          title: 'Offline risk',
          description: 'Stored locally',
          severity: RiskSeverity.high,
          status: RiskStatus.identified,
        ),
      );
      await milestones.insertMilestone(
        Milestone(
          id: 0,
          projectId: 7,
          title: 'Local gate',
          targetDate: DateTime(2027, 1, 15),
          isReached: false,
        ),
      );

      expect(risks.risksOf(7).single.severity, RiskSeverity.high);
      expect(
        milestones.milestonesOf(7).single.targetDate,
        DateTime(2027, 1, 15),
      );
      risks.dispose();
      milestones.dispose();
      await database.close();
    },
  );
}
