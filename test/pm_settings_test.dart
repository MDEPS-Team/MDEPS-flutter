import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mdeps_flutter/core/app_settings.dart';
import 'package:mdeps_flutter/core/infrastructure/railway_api_client.dart';
import 'package:mdeps_flutter/pm/domain/profile_models.dart';
import 'package:mdeps_flutter/pm/infrastructure/railway_profile_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('AppSettings', () {
    test(
      'initializes to Spanish and light theme with no saved settings',
      () async {
        final settings = AppSettings();
        addTearDown(settings.dispose);

        await settings.initialize();

        expect(settings.locale, const Locale('es'));
        expect(settings.darkStudio, isFalse);
      },
    );

    test(
      'notifies and persists both theme changes, ignoring repeated values',
      () async {
        final settings = AppSettings();
        final restored = AppSettings();
        addTearDown(settings.dispose);
        addTearDown(restored.dispose);
        await settings.initialize();
        final changes = <bool>[];
        settings.addListener(() => changes.add(settings.darkStudio));

        settings.setDarkStudio(true);
        settings.setDarkStudio(true);
        await pumpEventQueue();
        await restored.initialize();

        expect(settings.darkStudio, isTrue);
        expect(restored.darkStudio, isTrue);

        settings.setDarkStudio(false);
        await pumpEventQueue();
        await restored.initialize();

        expect(changes, [true, false]);
        expect(settings.darkStudio, isFalse);
        expect(restored.darkStudio, isFalse);
      },
    );
  });

  group('Profile settings', () {
    test(
      'defaults to UTC+1 and preserves other preferences on theme change',
      () {
        final passwordUpdatedAt = DateTime.utc(2026, 1, 12);
        final defaults = ProfileOperationalPrefs(
          passwordLastUpdatedAt: passwordUpdatedAt,
        );

        final dark = defaults.copyWith(darkStudioTheme: true);

        expect(defaults.darkStudioTheme, isFalse);
        expect(dark.darkStudioTheme, isTrue);
        expect(dark.timezoneKey, 'utc_plus_1');
        expect(dark.methodology, defaults.methodology);
        expect(dark.digest, defaults.digest);
        expect(dark.workspace, same(defaults.workspace));
        expect(dark.passwordLastUpdatedAt, passwordUpdatedAt);
      },
    );

    for (final (label, response, enabled) in [
      ('missing fields', '{"userId":17}', false),
      ('darkMode flag', '{"darkMode":true,"theme":"light"}', true),
      (
        'case-insensitive dark theme',
        '{"darkMode":false,"theme":"DARK"}',
        true,
      ),
    ]) {
      test('loads remote settings with $label', () async {
        final api = RailwayApiClient(
          client: MockClient((_) async => http.Response(response, 200)),
        );
        addTearDown(api.dispose);
        final service = RailwayUserSettingsService(api);

        final settings = await service.fetch(17);

        expect(settings, isNotNull);
        expect(settings?.language, 'es');
        expect(settings?.prefs.timezoneKey, 'utc_plus_1');
        expect(settings?.prefs.darkStudioTheme, enabled);
      });
    }
  });
}
