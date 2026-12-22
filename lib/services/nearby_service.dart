import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../models/service_center.dart';

class NearbyService {
  static const apiKey = String.fromEnvironment('GEOAPIFY_API_KEY');

  // Get user's GPS location.
  Future<Position> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Enable GPS and try again.');
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Allow location in phone settings, then retry.');
    }

    if (permission == LocationPermission.denied) {
      throw Exception('Location permission is required.');
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  // Get nearby service centers using Geoapify.
  Future<List<ServiceCenter>> nearby(double lat, double lon) async {
    if (apiKey.isEmpty) {
      throw Exception('Geoapify API key is missing.');
    }

    final uri = Uri.https('api.geoapify.com', '/v2/places', {
      'categories': 'service.vehicle.repair.car,commercial.vehicle',
      'filter': 'circle:$lon,$lat,5000',
      'bias': 'proximity:$lon,$lat',
      'limit': '100',
      'apiKey': apiKey,
    });

    final response = await http.get(uri).timeout(const Duration(seconds: 30));

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw Exception('Invalid or restricted API key.');
    }

    if (response.statusCode == 429) {
      throw Exception('API limit reached. Try again later.');
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Nearby service unavailable (HTTP ${response.statusCode}).',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    final features = data['features'];

    if (features is! List) {
      throw Exception('Invalid response from Geoapify.');
    }

    final elements = <Map<String, dynamic>>[];

    for (final feature in features) {
      final properties = feature['properties'];

      if (properties is! Map) continue;

      final categories = properties['categories'] as List? ?? [];
      final source = properties['datasource'];
      final raw = source is Map ? source['raw'] : null;
      final shop = raw is Map ? raw['shop'] : null;

      String? type;

      if (shop == 'tyres') {
        type = 'tyres';
      } else if (shop == 'car_parts') {
        type = 'car_parts';
      } else if (shop == 'car_repair' ||
          categories.contains('service.vehicle.repair.car')) {
        type = 'car_repair';
      }

      if (type == null) continue;

      elements.add({
        'type': 'geoapify',
        'id': properties['place_id'],
        'lat': properties['lat'],
        'lon': properties['lon'],
        'tags': {'name': properties['name'], 'shop': type},
      });
    }

    return parse({'elements': elements}, lat, lon);
  }

  // Reuse the existing model and distance calculation.
  static List<ServiceCenter> parse(
    Map<String, dynamic> json,
    double lat,
    double lon,
  ) {
    return ServiceCenter.parseNearby(json, lat, lon);
  }
}
