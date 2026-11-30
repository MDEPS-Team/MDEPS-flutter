import 'package:flutter_test/flutter_test.dart';
import 'package:mdeps_flutter/iam/domain/iam_models.dart';

typedef _ProfileFields = ({
  String id,
  String username,
  String email,
  String name,
  String role,
  String? avatarPath,
});

_ProfileFields _fields(User user) => (
  id: user.id,
  username: user.username,
  email: user.email,
  name: user.name,
  role: user.role,
  avatarPath: user.avatarPath,
);

void main() {
  group('User profile copyWith', () {
    const user = User(
      id: '17',
      username: 'ana.ops',
      email: 'ana@example.com',
      name: 'Ana Núñez',
      role: 'Project Leader',
      avatarPath: 'avatar:blue',
    );

    test('an unchanged copy preserves all fields with distinct identity', () {
      final copy = user.copyWith();

      expect(_fields(copy), _fields(user));
      expect(copy, isNot(same(user)));
      expect(copy == user, isFalse);
      expect({copy, user}, hasLength(2));
    });

    for (final (field, update, expected)
        in <(String, User Function(User), _ProfileFields)>[
          (
            'username',
            (user) => user.copyWith(username: 'ana.pm'),
            (
              id: '17',
              username: 'ana.pm',
              email: 'ana@example.com',
              name: 'Ana Núñez',
              role: 'Project Leader',
              avatarPath: 'avatar:blue',
            ),
          ),
          (
            'email',
            (user) => user.copyWith(email: 'ana.pm@example.com'),
            (
              id: '17',
              username: 'ana.ops',
              email: 'ana.pm@example.com',
              name: 'Ana Núñez',
              role: 'Project Leader',
              avatarPath: 'avatar:blue',
            ),
          ),
          (
            'name',
            (user) => user.copyWith(name: 'Ana Rivas'),
            (
              id: '17',
              username: 'ana.ops',
              email: 'ana@example.com',
              name: 'Ana Rivas',
              role: 'Project Leader',
              avatarPath: 'avatar:blue',
            ),
          ),
          (
            'role',
            (user) => user.copyWith(role: 'Enterprise Owner'),
            (
              id: '17',
              username: 'ana.ops',
              email: 'ana@example.com',
              name: 'Ana Núñez',
              role: 'Enterprise Owner',
              avatarPath: 'avatar:blue',
            ),
          ),
          (
            'avatarPath',
            (user) => user.copyWith(avatarPath: 'avatar:green'),
            (
              id: '17',
              username: 'ana.ops',
              email: 'ana@example.com',
              name: 'Ana Núñez',
              role: 'Project Leader',
              avatarPath: 'avatar:green',
            ),
          ),
        ]) {
      test('updates only $field and preserves the original profile', () {
        final before = _fields(user);

        final copy = update(user);

        expect(_fields(copy), expected);
        expect(_fields(user), before);
      });
    }

    test('a null avatar update keeps an existing avatar', () {
      final copy = user.copyWith(avatarPath: null);

      expect(copy.avatarPath, 'avatar:blue');
    });
  });
}
