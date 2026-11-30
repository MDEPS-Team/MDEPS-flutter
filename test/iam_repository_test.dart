import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mdeps_flutter/iam/data/in_memory_auth_repository.dart';
import 'package:mdeps_flutter/iam/application/iam_controllers.dart';
import 'package:mdeps_flutter/iam/domain/biometric_authenticator.dart';
import 'package:mdeps_flutter/iam/domain/iam_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('sign-in respects token and profile fallback rules', () async {
    late Map<String, dynamic> sent;
    final repository = RemoteAuthRepository(
      client: MockClient((request) async {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        expect(request.url.path, '/api/v1/authentication/sign-in');
        return http.Response(
          jsonEncode({
            'token': 'preferred-token',
            'accessToken': 'ignored-token',
            'username': 'ana.maria',
            'id': '42',
          }),
          200,
        );
      }),
    );

    final user = await repository.login(
      const Credentials(username: '  submitted-user  ', password: 'secret'),
    );
    final prefs = await SharedPreferences.getInstance();

    expect(sent, {'username': 'submitted-user', 'password': 'secret'});
    expect(user.name, 'Ana Maria');
    expect(user.role, 'Project Leader');
    expect(prefs.getString('access_token'), 'preferred-token');
    expect(prefs.getString('refresh_token'), 'preferred-token');
    expect(prefs.getString('profile_user_username'), 'ana.maria');
    repository.dispose();
  });

  test(
    'sign-in translates the email field to the registered username',
    () async {
      SharedPreferences.setMockInitialValues({
        'profile_user_username': 'fioreallapasco',
        'profile_user_email': 'fioreallapasco@gmail.com',
      });
      late Map<String, dynamic> sent;
      final repository = RemoteAuthRepository(
        client: MockClient((request) async {
          sent = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'token': 'token',
              'username': 'fioreallapasco',
              'id': 27,
            }),
            200,
          );
        }),
      );

      final user = await repository.login(
        const Credentials(
          username: 'fioreallapasco@gmail.com',
          password: 'Secret#2026',
        ),
      );

      expect(sent['username'], 'fioreallapasco');
      expect(sent['password'], 'Secret#2026');
      expect(user.email, 'fioreallapasco@gmail.com');
      repository.dispose();
    },
  );

  test(
    'sign-in derives the username from email on a device without a profile',
    () async {
      late String sentUsername;
      final repository = RemoteAuthRepository(
        client: MockClient((request) async {
          sentUsername =
              (jsonDecode(request.body) as Map<String, dynamic>)['username']
                  as String;
          return http.Response(
            jsonEncode({'token': 'token', 'username': sentUsername, 'id': 28}),
            200,
          );
        }),
      );

      await repository.login(
        const Credentials(
          username: 'usuario.antiguo@empresa.pe',
          password: 'Secret#2026',
        ),
      );

      expect(sentUsername, 'usuario.antiguo');
      repository.dispose();
    },
  );

  test('sign-up sends the exact DTO and automatically signs in', () async {
    final requests = <http.Request>[];
    final repository = RemoteAuthRepository(
      client: MockClient((request) async {
        requests.add(request);
        expect(
          request.url.path,
          anyOf(
            '/api/v1/authentication/sign-up',
            '/api/v1/authentication/sign-in',
          ),
        );
        if (request.url.path.endsWith('sign-up')) return http.Response('', 204);
        return http.Response(
          jsonEncode({'accessToken': 'registered-token', 'username': 'ana'}),
          200,
        );
      }),
    );
    final draft = RegistrationDraft(
      firstName: 'Ana',
      lastName: 'Rivas',
      birthDay: '7',
      birthMonth: '3',
      birthYear: '1992',
      email: ' ana@example.com ',
      password: 'Secret#2026',
      confirmPassword: 'Secret#2026',
      role: PmoRole.enterpriseOwner,
    );

    await repository.register(draft);

    expect(requests, hasLength(2));
    expect(requests.first.url.path, '/api/v1/authentication/sign-up');
    expect(requests.last.url.path, '/api/v1/authentication/sign-in');
    expect(jsonDecode(requests.first.body), {
      'fullName': 'Ana Rivas',
      'username': 'ana',
      'role': 'Enterprise Owner',
      'dateOfBirth': '1992-03-07',
      'email': 'ana@example.com',
      'password': 'Secret#2026',
      'confirmPassword': 'Secret#2026',
    });
    expect(jsonDecode(requests.last.body), {
      'username': 'ana',
      'password': 'Secret#2026',
    });
    repository.dispose();
  });

  test(
    'sign-up exposes a duplicate account response instead of hiding it',
    () async {
      final repository = RemoteAuthRepository(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'title': 'The username or email is already taken.',
              'status': 409,
            }),
            409,
          ),
        ),
      );
      final controller = RegistrationController(repository);
      controller.update(
        (_) => const RegistrationDraft(
          firstName: 'Ana',
          lastName: 'Rivas',
          birthDay: '7',
          birthMonth: '3',
          birthYear: '1992',
          email: 'ana@example.com',
          phone: '999999999',
          password: 'Secret#2026',
          confirmPassword: 'Secret#2026',
          acceptedTerms: true,
          position: 'PM',
          specialty: 'Technology',
          experience: ExperienceRange.y4to7,
          role: PmoRole.enterpriseOwner,
        ),
      );

      controller.next();
      controller.next();
      controller.next();
      controller.next();
      await pumpEventQueue();

      expect(controller.submitErrorKey, 'reg_error_account_exists');
      controller.dispose();
      repository.dispose();
    },
  );

  test('logout removes only tokens and preserves profile', () async {
    SharedPreferences.setMockInitialValues({
      'access_token': 'access',
      'refresh_token': 'refresh',
      'profile_user_id': '1',
      'profile_user_username': 'ana',
      'profile_user_email': 'ana@example.com',
      'profile_user_name': 'Ana',
      'profile_user_role': 'Project Leader',
      'profile_avatar_uri': 'avatar:blue',
    });
    final repository = RemoteAuthRepository(
      client: MockClient((_) async => http.Response('', 500)),
    );
    expect(await repository.restoreSession(), isTrue);

    await repository.clearSession();
    final prefs = await SharedPreferences.getInstance();

    expect(prefs.containsKey('access_token'), isFalse);
    expect(prefs.containsKey('refresh_token'), isFalse);
    expect(prefs.getString('profile_user_name'), 'Ana');
    expect(prefs.getString('profile_avatar_uri'), 'avatar:blue');
    repository.dispose();
  });

  test('biometric sign in unlocks an existing local profile', () async {
    SharedPreferences.setMockInitialValues({
      'profile_user_id': '1',
      'profile_user_username': 'ana',
      'profile_user_email': 'ana@example.com',
      'profile_user_name': 'Ana',
      'profile_user_role': 'Project Leader',
    });
    final repository = RemoteAuthRepository(
      client: MockClient((_) async => http.Response('', 500)),
    );
    final controller = IamController(repository, _ApprovedBiometrics());

    await controller.signInWithBiometrics();

    expect(controller.isAuthenticated, isTrue);
    expect(controller.user?.name, 'Ana');
    controller.dispose();
    repository.dispose();
  });
}

class _ApprovedBiometrics implements BiometricAuthenticator {
  @override
  Future<bool> authenticate() async => true;
}
