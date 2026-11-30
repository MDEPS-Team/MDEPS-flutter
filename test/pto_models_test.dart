import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mdeps_flutter/core/infrastructure/railway_api_client.dart';
import 'package:mdeps_flutter/pto/domain/pto_models.dart';
import 'package:mdeps_flutter/pto/infrastructure/railway_pto_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

RailwayPtoService _service(MockClientHandler handle) {
  final client = MockClient(handle);
  addTearDown(client.close);
  return RailwayPtoService(RailwayApiClient(client: client));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Railway project JSON', () {
    test(
      'parses a project and keeps its remote ID separate from the local ID',
      () async {
        final service = _service(
          (_) async => http.Response(
            '{"items":[{"id":"42","name":"Atlas","description":"  Reporting  ",'
            '"status":"IN_PROGRESS","progress":80}]}',
            200,
          ),
        );

        final records = await service.fetchProjects(17);

        expect(records, hasLength(1));
        final record = records.single;
        expect(record.remoteId, 42);
        expect(record.project.id, 0);
        expect(record.project.name, 'Atlas');
        expect(record.project.description, 'Reporting');
        expect(record.project.status, ProjectStatus.inProgress);
      },
    );

    test(
      'defaults optional fields and discards entries missing required data',
      () async {
        final service = _service(
          (_) async => http.Response(
            '['
            '{"id":7,"name":"Atlas","description":null},'
            '{"id":8,"name":"Boreal","description":123,"status":"unknown"},'
            '{"id":"x","name":"Invalid ID"},'
            '{"name":"Missing ID"},'
            '{"id":9,"name":"  "},'
            '{"id":10}'
            ']',
            200,
          ),
        );

        final records = await service.fetchProjects(17);

        expect(records.map((record) => record.remoteId), [7, 8]);
        expect(records.map((record) => record.project.description), [
          '',
          '123',
        ]);
        expect(records.map((record) => record.project.status), [
          ProjectStatus.planning,
          ProjectStatus.planning,
        ]);
      },
    );

    test(
      'encodes the create payload and parses the returned project',
      () async {
        late http.Request createRequest;
        final service = _service((request) async {
          createRequest = request;
          return http.Response(
            '{"id":42,"name":"Atlas","description":"Launch rollout","status":"At Risk"}',
            201,
          );
        });
        const project = Project(
          id: 3,
          name: 'Atlas',
          description: 'Launch rollout',
          status: ProjectStatus.atRisk,
        );

        final record = await service.createProject(project, 17);

        expect(createRequest.method, 'POST');
        expect(createRequest.url.path, endsWith('/projects'));
        expect(jsonDecode(createRequest.body), {
          'name': 'Atlas',
          'category': 'PMO',
          'description': 'Launch rollout',
          'progress': 0,
          'status': 'At Risk',
          'userId': 17,
          'teamMembers': [],
          'milestones': [],
        });
        expect(record.remoteId, 42);
        expect(record.project.status, ProjectStatus.atRisk);
      },
    );

    test('rejects a create response without a usable project ID', () async {
      final service = _service(
        (_) async => http.Response('{"name":"Atlas"}', 201),
      );
      const project = Project(
        id: 0,
        name: 'Atlas',
        description: '',
        status: ProjectStatus.planning,
      );

      await expectLater(
        service.createProject(project, 17),
        throwsA(isA<RailwayApiException>()),
      );
    });
  });
  group('Collaboration task transitions', () {
    const pending = Task(
      id: 9,
      projectId: 3,
      title: 'Review delivery plan',
      isCompleted: false,
      assignee: 'Ana',
    );

    test('advances from pending through review and completes at Done', () {
      final inProgress = pending.movedTo(pending.effectiveStatus.next!);
      final review = inProgress.movedTo(inProgress.effectiveStatus.next!);
      final completed = review.movedTo(review.effectiveStatus.next!);

      expect(pending.effectiveStatus, TaskStatus.todo);
      expect(inProgress.effectiveStatus, TaskStatus.inProgress);
      expect(inProgress.isCompleted, isFalse);
      expect(review.effectiveStatus, TaskStatus.review);
      expect(review.isCompleted, isFalse);
      expect(completed.effectiveStatus, TaskStatus.done);
      expect(completed.isCompleted, isTrue);
      expect(completed.effectiveStatus.next, isNull);
      expect(completed.id, pending.id);
      expect(completed.projectId, pending.projectId);
      expect(completed.title, pending.title);
      expect(completed.assignee, pending.assignee);
    });

    test('moving a completed task back to pending clears completion', () {
      final completed = pending.movedTo(TaskStatus.done);

      final reopened = completed.movedTo(TaskStatus.todo);

      expect(completed.isCompleted, isTrue);
      expect(reopened.isCompleted, isFalse);
      expect(reopened.effectiveStatus, TaskStatus.todo);
    });

    for (final (status, completed, expected) in [
      ('Pending', false, TaskStatus.todo),
      ('In Progress', false, TaskStatus.inProgress),
      ('Completed', false, TaskStatus.done),
      ('In Progress', true, TaskStatus.done),
    ]) {
      test('decodes "$status" with completed=$completed', () async {
        final service = _service(
          (_) async => http.Response(
            jsonEncode([
              {
                'id': 9,
                'project': 'Atlas',
                'title': 'Review delivery plan',
                'status': status,
                'completed': completed,
              },
            ]),
            200,
          ),
        );

        final record = (await service.fetchTasks()).single;

        expect(record.task.effectiveStatus, expected);
        expect(record.task.isCompleted, expected == TaskStatus.done);
      });
    }

    test(
      'sends the accepted API labels and completion when moving a task',
      () async {
        final updates = <(String, Object?, Object?, Object?)>[];
        final service = _service((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          updates.add((
            request.url.path,
            body['status'],
            body['completed'],
            body['progress'],
          ));
          return http.Response('', 204);
        });

        await service.updateTask(42, pending, 'Atlas');
        final inProgress = pending.movedTo(TaskStatus.inProgress);
        await service.updateTask(42, inProgress, 'Atlas');
        await service.updateTask(
          42,
          inProgress.movedTo(TaskStatus.done),
          'Atlas',
        );

        const path = '/api/v1/collaboration-tasks/42';
        expect(updates, [
          (path, 'To Do', false, 0),
          (path, 'In Progress', false, 0),
          (path, 'Done', true, 100),
        ]);
      },
    );
  });
  group('Project name matching', () {
    test(
      'removes surrounding whitespace while preserving internal spacing',
      () {
        const project = Project(
          id: 3,
          name: ' \tAtlas  PMO\n ',
          description: '',
          status: ProjectStatus.planning,
        );

        final key = projectNameMatchKey(project.name);

        expect(key, 'atlas  pmo');
        expect(key, isNot(projectNameMatchKey('Atlas PMO')));
        expect(project.name, ' \tAtlas  PMO\n ');
      },
    );

    test(
      'matches project and collaboration names without case sensitivity',
      () {
        final projectKey = projectNameMatchKey(' Atlas PMO ');

        final sameProjectKey = projectNameMatchKey('aTLAs pmo');
        final otherProjectKey = projectNameMatchKey('Atlas PMO East');

        expect(sameProjectKey, projectKey);
        expect(otherProjectKey, isNot(projectKey));
      },
    );

    test('a whitespace-only name has an empty match key', () {
      final key = projectNameMatchKey(' \t\n ');

      expect(key, isEmpty);
    });
  });
}
