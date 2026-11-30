import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mdeps_flutter/gro/domain/gro_models.dart';
import 'package:mdeps_flutter/gro/domain/public_holiday.dart';
import 'package:mdeps_flutter/gro/infrastructure/public_holiday_external_service.dart';
import 'package:mdeps_flutter/gro/ui/widgets/gro_dialogs.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _responseJson = '''
[
  {"date":"2026-01-01","localName":"Año Nuevo","name":"New Year's Day"},
  {"date":"2026-04-02","localName":"Jueves Santo","name":"Maundy Thursday"},
  {"date":"2026-04-03","localName":"Viernes Santo","name":"Good Friday"},
  {"date":"2026-04-05","localName":"Domingo Santo","name":"Easter Sunday"},
  {"date":"2026-05-01","localName":"Día del Trabajo","name":"Labour Day"},
  {"date":"2026-06-07","localName":"Batalla de Arica y Día de la Bandera","name":"Battle of Arica and Flag Day"},
  {"date":"2026-06-29","localName":"Día de San Pedro y San Pablo","name":"Saint Peter and Saint Paul"},
  {"date":"2026-07-23","localName":"Día de la Fuerza Aérea","name":"Air Force Day"},
  {
    "date": "2026-07-28",
    "localName": "Fiestas Patrias",
    "name": "Independence Day"
  },
  {
    "date": "2026-07-29",
    "localName": "Fiestas Patrias",
    "name": "Independence Day"
  },
  {"date":"2026-08-06","localName":"Batalla de Junin","name":"Battle of Junin"},
  {"date":"2026-08-30","localName":"Santa Rosa de Lima","name":"Santa Rosa de Lima"},
  {"date":"2026-10-08","localName":"Combate de Angamos","name":"Battle of Angamos"},
  {"date":"2026-11-01","localName":"Día de Todos los Santos","name":"All Saints Day"},
  {"date":"2026-12-08","localName":"Inmaculada Concepción","name":"Immaculate Conception"},
  {"date":"2026-12-09","localName":"Batalla de Ayacucho","name":"Battle of Ayacucho"},
  {"date":"2026-12-25","localName":"Navidad","name":"Christmas Day"}
]
''';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('parses the Nager.Date public holiday response', () {
    final holidays = PublicHolidayExternalService.parseResponse(_responseJson);

    expect(holidays, hasLength(17));
    expect(holidays.first.date, DateTime(2026, 1, 1));
    expect(holidays.first.localName, 'Año Nuevo');
    expect(holidays.last.date, DateTime(2026, 12, 25));
    expect(holidays.last.localName, 'Navidad');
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
      'Fiestas Patrias',
    );
  });

  test('detects the December 2026 Peru public holidays by calendar date', () {
    final holidays = [
      PublicHoliday(
        date: DateTime(2026, 12, 8),
        localName: 'Inmaculada Concepción',
        name: 'Immaculate Conception',
      ),
      PublicHoliday(
        date: DateTime(2026, 12, 25),
        localName: 'Navidad',
        name: 'Christmas Day',
      ),
    ];

    expect(
      MilestoneHolidayPolicy.holidayOnDate(
        DateTime(2026, 12, 8, 23, 59),
        holidays,
      )?.localName,
      'Inmaculada Concepción',
    );
    expect(
      MilestoneHolidayPolicy.holidayOnDate(
        DateTime(2026, 12, 25, 8),
        holidays,
      )?.localName,
      'Navidad',
    );
  });

  test('validates every holiday returned by the PE/2026 API payload', () {
    final holidays = PublicHolidayExternalService.parseResponse(_responseJson);

    for (final holiday in holidays) {
      final detected = MilestoneHolidayPolicy.holidayOnDate(
        holiday.date.add(const Duration(hours: 15)),
        holidays,
      );
      expect(detected?.localName, holiday.localName);
    }
  });

  testWidgets('new milestone dialog names the holiday and blocks Save', (
    tester,
  ) async {
    final holiday = PublicHoliday(
      date: DateTime(2026, 12, 25),
      localName: 'Navidad',
      name: 'Christmas Day',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddMilestoneDialog(holidayLookup: (_) async => holiday),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Cierre anual');
    await tester.pump();

    expect(find.text('Navidad'), findsOneWidget);
    final save = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Save'),
    );
    expect(save.onPressed, isNull);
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
      expect(fetched, hasLength(17));

      final offline = PublicHolidayExternalService(
        client: MockClient((_) async => http.Response('', 503)),
      );
      final cached = await offline.getPublicHolidays();
      offline.dispose();

      expect(cached, hasLength(17));
      expect(cached.first.date, DateTime(2026, 1, 1));
      expect(cached.last.date, DateTime(2026, 12, 25));
    },
  );
}
