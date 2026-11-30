import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mdeps_flutter/core/infrastructure/railway_api_client.dart';
import 'package:mdeps_flutter/pto/domain/pto_models.dart';
import 'package:mdeps_flutter/pto/infrastructure/railway_pto_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'authenticated Railway requests include the persisted Bearer token',
    () async {
      SharedPreferences.setMockInitialValues({'access_token': 'session-token'});
      final api = RailwayApiClient(
        client: MockClient((request) async {
          expect(request.headers['authorization'], 'Bearer session-token');
          expect(request.url.path, '/api/v1/projects');
          expect(request.url.queryParameters['userId'], '42');
          return http.Response('[]', 200);
        }),
      );

      await api.get('/projects', query: {'userId': 42});
      api.dispose();
    },
  );

  test('collaboration task sends the entered title and project name', () async {
    SharedPreferences.setMockInitialValues({'access_token': 'token'});
    late Map<String, dynamic> sent;
    final api = RailwayApiClient(
      client: MockClient((request) async {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'id': 9,
            'project': sent['project'],
            'title': sent['title'],
            'completed': false,
            'status': 'To Do',
            'priority': 'P2',
          }),
          201,
        );
      }),
    );
    final service = RailwayPtoService(api);

    final created = await service.createTask(
      const Task(
        id: 0,
        projectId: 3,
        title: 'Validar integración bancaria',
        isCompleted: false,
      ),
      'ERP Perú',
    );

    expect(sent['title'], 'Validar integración bancaria');
    expect(sent['project'], 'ERP Perú');
    expect(created.remoteId, 9);
    api.dispose();
  });
}
