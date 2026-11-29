import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mdeps_flutter/gro/domain/gro_models.dart';
import 'package:mdeps_flutter/gro/domain/public_holiday.dart';
import 'package:mdeps_flutter/gro/infrastructure/public_holiday_external_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _responseJson = '''
[
  {
    "date": "2026-07-28",
    "localName": "Día de la Independencia",
    "name": "Independence Day"
  },
  {
    "date": "2026-07-29",
    "localName": "Fiestas Patrias",
    "name": "Independence Day Holiday"
  }
]
''';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('parses the Nager.Date public holiday response', () {
    final holidays = PublicHolidayExternalService.parseResponse(_responseJson);

    expect(holidays, hasLength(2));
    expect(holidays.first.date, DateTime(2026, 7, 28));
    expect(holidays.first.localName, 'Día de la Independencia');
    expect(holidays.first.name, 'Independence Day');
  });

  test('detects when a milestone falls on a public holiday', () {
    final milestone = Milestone(
      id: 1,
      projectId: 9,
      title: 'Production gate',
      targetDate: DateTime(2026, 7, 28, 16, 30),
      isReached: false,
    );
    final holidays = PublicHolidayExternalService.parseResponse(_responseJson);

    expect(
      MilestoneHolidayPolicy.fallsOnPublicHoliday(milestone, holidays),
      isTrue,
    );
    expect(
      MilestoneHolidayPolicy.holidayFor(milestone, holidays)?.localName,
      'Día de la Independencia',
    );
  });

  test(
    'uses the PE/2026 endpoint and falls back to persistent cache',
    () async {
      late Uri requestedUri;
      final online = PublicHolidayExternalService(
        client: MockClient((request) async {
          requestedUri = request.url;
          return http.Response(_responseJson, 200);
        }),
      );
      final fetched = await online.getPublicHolidays();
      online.dispose();

      expect(
        requestedUri.toString(),
        'https://date.nager.at/api/v3/PublicHolidays/2026/PE',
      );
      expect(fetched, hasLength(2));

      final offline = PublicHolidayExternalService(
        client: MockClient((_) async => http.Response('', 503)),
      );
      final cached = await offline.getPublicHolidays();
      offline.dispose();

      expect(cached, hasLength(2));
      expect(cached.first.date, DateTime(2026, 7, 28));
    },
  );
}
