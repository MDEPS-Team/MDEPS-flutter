import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mdeps_flutter/gro/ui/gro_ui_extensions.dart';
import 'package:mdeps_flutter/pto/ui/pto_ui_extensions.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  group('Localized date helpers', () {
    final leapDay = DateTime.utc(2024, 2, 29, 5, 7);
    final firstDayOfYear = DateTime.utc(2027, 1, 1, 0, 0);

    for (final (locale, fixture, date, expected) in [
      (
        const Locale('en'),
        'leap day',
        leapDay,
        (
          'Feb 29, 2024',
          'Feb 29',
          'Thursday, 29 February 2024',
          '05:07',
          'Feb 29, 2024',
        ),
      ),
      (
        const Locale('es'),
        'leap day',
        leapDay,
        (
          '29 feb 2024',
          '29 feb',
          'Jueves, 29 febrero 2024',
          '5:07',
          '29 feb 2024',
        ),
      ),
      (
        const Locale('en'),
        'first day of the year at midnight',
        firstDayOfYear,
        (
          'Jan 1, 2027',
          'Jan 1',
          'Friday, 1 January 2027',
          '00:00',
          'Jan 01, 2027',
        ),
      ),
      (
        const Locale('es'),
        'first day of the year at midnight',
        firstDayOfYear,
        ('1 ene 2027', '1 ene', 'Viernes, 1 enero 2027', '0:00', '01 ene 2027'),
      ),
    ]) {
      testWidgets('formats $fixture for ${locale.languageCode}', (
        tester,
      ) async {
        late BuildContext localized;
        await tester.pumpWidget(
          Localizations(
            locale: locale,
            delegates: GlobalMaterialLocalizations.delegates,
            child: Builder(
              builder: (context) {
                localized = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final actual = (
          localized.formatMediumDate(date),
          localized.formatShortDate(date),
          localized.formatLongDate(date),
          localized.formatTime(date),
          formatGroTargetDate(localized, date),
        );

        expect(actual, expected);
      });
    }
  });
}
