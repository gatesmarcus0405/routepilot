import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/stop.dart';

class GeocodingService {
  GeocodingService({String? apiKey, http.Client? client})
    : _apiKey = apiKey ?? const String.fromEnvironment('GOOGLE_MAPS_API_KEY'),
      _client = client ?? http.Client();

  final String _apiKey;
  final http.Client _client;

  Future<Stop> geocodeStop(Stop stop) async {
    if (_apiKey.isEmpty) {
      throw const GeocodingException('Google Maps API key is missing.');
    }

    final Uri uri = Uri.https(
      'maps.googleapis.com',
      '/maps/api/geocode/json',
      <String, String>{'address': stop.address, 'key': _apiKey},
    );

    final http.Response response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw GeocodingException('Google returned HTTP ${response.statusCode}.');
    }

    final Map<String, dynamic> data =
        jsonDecode(response.body) as Map<String, dynamic>;

    final String status = data['status'] as String? ?? 'UNKNOWN_ERROR';

    if (status != 'OK') {
      final String message =
          data['error_message'] as String? ?? 'No matching address found.';

      throw GeocodingException('$status: $message');
    }

    final List<dynamic> results =
        data['results'] as List<dynamic>? ?? <dynamic>[];

    if (results.isEmpty) {
      throw const GeocodingException('No matching address was found.');
    }

    final Map<String, dynamic> firstResult =
        results.first as Map<String, dynamic>;

    final Map<String, dynamic> geometry =
        firstResult['geometry'] as Map<String, dynamic>;

    final Map<String, dynamic> location =
        geometry['location'] as Map<String, dynamic>;

    final double latitude = (location['lat'] as num).toDouble();
    final double longitude = (location['lng'] as num).toDouble();

    return stop.copyWith(latitude: latitude, longitude: longitude);
  }

  Future<List<Stop>> geocodeStops(List<Stop> stops) async {
    final List<Stop> geocodedStops = <Stop>[];

    for (final Stop stop in stops) {
      geocodedStops.add(await geocodeStop(stop));
    }

    return geocodedStops;
  }

  void dispose() {
    _client.close();
  }
}

class GeocodingException implements Exception {
  const GeocodingException(this.message);

  final String message;

  @override
  String toString() => message;
}
