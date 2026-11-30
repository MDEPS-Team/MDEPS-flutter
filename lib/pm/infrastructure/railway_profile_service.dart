import 'package:mdeps_flutter/core/infrastructure/railway_api_client.dart';
import 'package:mdeps_flutter/iam/domain/iam_models.dart';
import 'package:mdeps_flutter/pm/domain/profile_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RailwayProfileService {
  RailwayProfileService(this._api);

  static const profileResourceIdKey = 'profile_resource_id';

  final RailwayApiClient _api;

  Future<User?> fetchProfile(User localUser) async {
    Map<String, dynamic>? json;
    try {
      final response = await _api.get('/profiles/user/${localUser.id}');
      json = RailwayApiClient.decodeObject(response.body);
    } on RailwayApiException catch (error) {
      if (error.statusCode != 404 || localUser.email.trim().isEmpty) rethrow;
      final response = await _api.get(
        '/profiles',
        query: {'email': localUser.email},
      );
      final list = RailwayApiClient.decodeList(response.body);
      json = list.firstOrNull ?? RailwayApiClient.decodeObject(response.body);
    }
    if (json.isEmpty) return null;
    final profileId = _asInt(json['id']);
    if (profileId != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(profileResourceIdKey, profileId);
    }
    return localUser.copyWith(
      name: _text(json['name']) ?? localUser.name,
      email: _text(json['email']) ?? localUser.email,
      role: _text(json['role']) ?? localUser.role,
    );
  }

  Future<User> updateProfile(User user) async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getInt(profileResourceIdKey);
    if (id == null) {
      final fetched = await fetchProfile(user);
      id = prefs.getInt(profileResourceIdKey);
      if (fetched != null) user = fetched;
    }
    if (id == null) return user;
    final response = await _api.patch(
      '/profiles/$id',
      body: {'name': user.name, 'email': user.email, 'role': user.role},
    );
    final json = RailwayApiClient.decodeObject(response.body);
    return user.copyWith(
      name: _text(json['name']) ?? user.name,
      email: _text(json['email']) ?? user.email,
      role: _text(json['role']) ?? user.role,
    );
  }
}

class RailwayUserSettingsService {
  RailwayUserSettingsService(this._api);

  final RailwayApiClient _api;

  Future<({ProfileOperationalPrefs prefs, String language})?> fetch(
    int userId,
  ) async {
    final response = await _api.get(
      '/user-settings',
      query: {'userId': userId},
    );
    final json = RailwayApiClient.decodeObject(response.body);
    if (json.isEmpty) return null;
    return (
      prefs: ProfileOperationalPrefs(
        timezoneKey: _text(json['timeZone']) ?? 'utc_plus_1',
        methodology: _methodology(_text(json['methodology'])),
        digest: _frequency(_text(json['summaryFrequency'])),
        darkStudioTheme:
            json['darkMode'] == true ||
            _text(json['theme'])?.toLowerCase() == 'dark',
      ),
      language: _text(json['language']) ?? 'es',
    );
  }

  Future<void> update({
    required int userId,
    required ProfileOperationalPrefs prefs,
    required String language,
  }) async {
    await _api.put(
      '/user-settings',
      body: {
        'userId': userId,
        'timeZone': prefs.timezoneKey,
        'methodology': prefs.methodology.name,
        'summaryFrequency': prefs.digest.name,
        'darkMode': prefs.darkStudioTheme,
        'language': language,
        'theme': prefs.darkStudioTheme ? 'dark' : 'light',
      },
    );
  }
}

String? _text(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

int? _asInt(Object? value) => value is int ? value : int.tryParse('$value');

ProfileMethodology _methodology(String? value) =>
    value?.toLowerCase() == 'waterfall'
    ? ProfileMethodology.waterfall
    : ProfileMethodology.hybrid;

ProfileDigestFrequency _frequency(String? value) =>
    value?.toLowerCase() == 'weekly'
    ? ProfileDigestFrequency.weekly
    : ProfileDigestFrequency.daily;
