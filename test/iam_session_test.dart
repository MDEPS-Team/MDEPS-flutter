import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mdeps_flutter/iam/application/iam_controllers.dart';
import 'package:mdeps_flutter/iam/data/in_memory_auth_repository.dart';
import 'package:mdeps_flutter/iam/domain/iam_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('IAM session serialization', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test(
      'maps the sign-in JSON and restores its token pair and user',
      () async {
        SharedPreferences.setMockInitialValues({
          RemoteAuthRepository.profileAvatarUriKey: 'avatar:blue',
        });
        late http.Request signInRequest;
        final signingIn = RemoteAuthRepository(
          client: MockClient((request) async {
            signInRequest = request;
            return http.Response(
              '{"accessToken":"access-test","refreshToken":"refresh-test",'
              '"userId":17,"username":"ana.ops","email":"ana@example.com",'
              '"fullName":"Ana Núñez","role":"Enterprise Owner"}',
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );
        final restoring = RemoteAuthRepository(
          client: MockClient((_) async => throw StateError('Restore is local')),
        );
        final session = IamController(restoring);
        addTearDown(signingIn.dispose);
        addTearDown(restoring.dispose);
        addTearDown(session.dispose);

        await signingIn.login(
          const Credentials(username: 'ana.ops', password: 'Example#2026'),
        );
        final restored = await session.restoreSession();

        expect(signInRequest.method, 'POST');
        expect(jsonDecode(signInRequest.body), {
          'username': 'ana.ops',
          'password': 'Example#2026',
        });
        expect(restored, isTrue);
        expect(session.isAuthenticated, isTrue);
        expect(session.isLoading, isFalse);
        expect(restoring.token?.accessToken, 'access-test');
        expect(restoring.token?.refreshToken, 'refresh-test');
        expect(
          session.user,
          isA<User>()
              .having((user) => user.id, 'id', '17')
              .having((user) => user.username, 'username', 'ana.ops')
              .having((user) => user.email, 'email', 'ana@example.com')
              .having((user) => user.name, 'name', 'Ana Núñez')
              .having((user) => user.role, 'role', 'Enterprise Owner')
              .having((user) => user.avatarPath, 'avatarPath', 'avatar:blue'),
        );
      },
    );

    test(
      'restores the saved user when persisted token data is incomplete',
      () async {
        SharedPreferences.setMockInitialValues({
          RemoteAuthRepository.accessTokenKey: 'access-test',
          RemoteAuthRepository.refreshTokenKey: '  ',
          RemoteAuthRepository.profileUserIdKey: '17',
          RemoteAuthRepository.profileUsernameKey: 'ana.ops',
        });
        final repository = RemoteAuthRepository(
          client: MockClient((_) async => throw StateError('Restore is local')),
        );
        final session = IamController(repository);
        addTearDown(repository.dispose);
        addTearDown(session.dispose);

        final restored = await session.restoreSession();

        expect(restored, isFalse);
        expect(session.isAuthenticated, isFalse);
        expect(repository.token, isNull);
        expect(
          session.user,
          isA<User>()
              .having((user) => user.username, 'username', 'ana.ops')
              .having((user) => user.name, 'name fallback', 'PMO User')
              .having((user) => user.avatarPath, 'avatarPath', isNull),
        );
      },
    );
  });
}
