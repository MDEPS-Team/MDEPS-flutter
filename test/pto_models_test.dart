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
}
