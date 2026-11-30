import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mdeps_flutter/gro/domain/public_holiday.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PublicHolidayExternalService implements PublicHolidayCatalog {
  PublicHolidayExternalService({http.Client? client})
    : _client = client ?? http.Client();

  static const _baseUrl = 'https://date.nager.at/api/v3/PublicHolidays';
  static const _cachePrefix = 'gro_public_holidays';
  final http.Client _client;
  final Map<String, List<PublicHoliday>> _memoryCache = {};

  @override
  Future<List<PublicHoliday>> getPublicHolidays({
    int year = 2026,
    String countryCode = 'PE',
  }) async {
    final normalizedCountry = countryCode.trim().toUpperCase();
    final cacheKey = '${_cachePrefix}_${year}_$normalizedCountry';
    final memory = _memoryCache[cacheKey];
    if (memory != null) return List.unmodifiable(memory);

    final preferences = await SharedPreferences.getInstance();
    try {
      final response = await _client
          .get(Uri.parse('$_baseUrl/$year/$normalizedCountry'))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final holidays = parseResponse(response.body);
        _memoryCache[cacheKey] = holidays;
        await preferences.setString(cacheKey, response.body);
        return List.unmodifiable(holidays);
      }
    } on Object {
      // Network, timeout and malformed-response failures use the last cache.
    }

    final cachedJson = preferences.getString(cacheKey);
    if (cachedJson == null) return const [];
    try {
      final holidays = parseResponse(cachedJson);
      _memoryCache[cacheKey] = holidays;
      return List.unmodifiable(holidays);
    } on Object {
      return const [];
    }
  }

  static List<PublicHoliday> parseResponse(String responseBody) {
    final decoded = jsonDecode(responseBody);
    if (decoded is! List) {
      throw const FormatException('Expected a JSON array of public holidays.');
    }
    return [
      for (final item in decoded)
        if (item is Map<String, dynamic>) _parseHoliday(item),
    ];
  }

  static PublicHoliday _parseHoliday(Map<String, dynamic> json) {
    final date = DateTime.tryParse(json['date'] as String? ?? '');
    final localName = json['localName'];
    final name = json['name'];
    if (date == null || localName is! String || name is! String) {
      throw const FormatException('Invalid public holiday payload.');
    }
    return PublicHoliday(
      date: DateTime(date.year, date.month, date.day),
      localName: localName,
      name: name,
    );
  }

  void dispose() => _client.close();
}
