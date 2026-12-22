import 'dart:math' as math;

class ServiceCenter {
  final String id, name, category;
  final double latitude, longitude, distanceKm;

  const ServiceCenter({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
  });

  bool matches(String search, String filter) =>
      (filter == 'All' || category == filter) &&
      name.toLowerCase().contains(search.trim().toLowerCase());
  static List<ServiceCenter> parseNearby(
    Map<String, dynamic> json,
    double lat,
    double lon,
  ) {
    final result = <ServiceCenter>[];
    for (final raw in json['elements'] as List) {
      final item = raw as Map<String, dynamic>;
      final tags = item['tags'] as Map<String, dynamic>? ?? {};
      final center = item['center'] as Map<String, dynamic>? ?? item;
      final y = center['lat'], x = center['lon'];
      if (y is! num || x is! num) continue;
      final category = switch (tags['shop']) {
        'car_repair' => 'Repair',
        'tyres' => 'Tyres',
        'car_parts' => 'Parts',
        _ => null,
      };
      if (category == null) continue;
      result.add(
        ServiceCenter(
          id: '${item['type']}/${item['id']}',
          name: tags['name']?.toString() ?? 'Unnamed $category shop',
          category: category,
          latitude: y.toDouble(),
          longitude: x.toDouble(),
          distanceKm: distance(lat, lon, y.toDouble(), x.toDouble()),
        ),
      );
    }
    result.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return result;
  }

  // Haversine formula: approximate great-circle distance in kilometers.
  static double distance(double lat1, double lon1, double lat2, double lon2) {
    double radians(double d) => d * math.pi / 180;
    final dLat = radians(lat2 - lat1), dLon = radians(lon2 - lon1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(radians(lat1)) *
            math.cos(radians(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    return 6371 * 2 * math.asin(math.sqrt(a.clamp(0, 1)));
  }
}
