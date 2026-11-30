import 'package:flutter/foundation.dart';
import 'package:mdeps_flutter/pm/domain/profile_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences-backed profile preferences, retained under the historical
/// filename to avoid an import-only migration.
class InMemoryProfileRepository extends ChangeNotifier
    implements ProfileRepository {
  ProfileOperationalPrefs _prefs = ProfileOperationalPrefs();

  static const _timezone = 'profile_time_zone';
  static const _methodology = 'profile_methodology';
  static const _frequency = 'profile_summary_frequency';
  static const _darkMode = 'profile_dark_mode';

  Future<void> initialize() async {
    final store = await SharedPreferences.getInstance();
    _prefs = _prefs.copyWith(
      timezoneKey: store.getString(_timezone) ?? _prefs.timezoneKey,
      methodology: ProfileMethodology.values.firstWhere(
        (value) => value.name == store.getString(_methodology),
        orElse: () => _prefs.methodology,
      ),
      digest: ProfileDigestFrequency.values.firstWhere(
        (value) => value.name == store.getString(_frequency),
        orElse: () => _prefs.digest,
      ),
      darkStudioTheme: store.getBool(_darkMode) ?? _prefs.darkStudioTheme,
    );
    notifyListeners();
  }

  @override
  ProfileOperationalPrefs get operationalPrefs => _prefs;

  @override
  Future<void> saveOperationalPrefs(ProfileOperationalPrefs prefs) async {
    _prefs = prefs;
    final store = await SharedPreferences.getInstance();
    await Future.wait([
      store.setString(_timezone, prefs.timezoneKey),
      store.setString(_methodology, prefs.methodology.name),
      store.setString(_frequency, prefs.digest.name),
      store.setBool(_darkMode, prefs.darkStudioTheme),
    ]);
    notifyListeners();
  }
}
