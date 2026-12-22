import '../lib/models/service_center.dart';

void main() {
  final results = ServiceCenter.parseNearby(
    {
      'elements': [
        {
          'type': 'way',
          'id': 1,
          'center': {'lat': 31.21, 'lon': 29.91},
          'tags': {'shop': 'tyres', 'name': 'Tyre shop'},
        },
        {
          'type': 'node',
          'id': 2,
          'lat': 31.20,
          'lon': 29.90,
          'tags': {'shop': 'car_repair', 'name': 'Garage'},
        },
        {
          'type': 'node',
          'id': 3,
          'tags': {'shop': 'car_parts'},
        },
        {
          'type': 'node',
          'id': 4,
          'lat': 31.2,
          'lon': 29.9,
          'tags': {'shop': 'cafe'},
        },
      ],
    },
    31.2,
    29.9,
  );
  assert(results.length == 2);
  print('PASS: invalid and unrelated data ignored');
  assert(results.first.name == 'Garage' && results.first.distanceKm == 0);
  assert(results.last.distanceKm > 1 && results.last.distanceKm < 2);
  print('PASS: coordinates, haversine distance and nearest-first sorting');
  assert(results.first.matches(' GAR ', 'Repair'));
  assert(!results.first.matches('GAR', 'Tyres'));
  assert(results.last.matches('', 'All'));
  print('PASS: name and category filter');
  assert(ServiceCenter.parseNearby({'elements': []}, 31.2, 29.9).isEmpty);
  print('PASS: empty API data');
}
